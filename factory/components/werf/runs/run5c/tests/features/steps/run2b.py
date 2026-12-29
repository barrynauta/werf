"""Run 2b: recovery with one damaged journal. Written by the operator after a check by hand (O2)."""
import json

from behave import given, when, then

import werf
from helpers import plan_ok, request


def journals(w):
    return {p: p.read_bytes() for p in w.p("state/journal").glob("*.jsonl")}


@given("a move of 2 files and a copy of 2 files that were both killed halfway")
def g_two(context):
    w = context.w
    for n in "1234":
        w.write(f"left/{n}.txt", f"text {n}")
    w.p("right").mkdir()
    twin = werf.World()
    for n in "1234":
        twin.write(f"left/{n}.txt", f"text {n}")
    twin.p("right").mkdir()
    calls = {}
    for action, items in (("move", ["left/1.txt", "left/2.txt"]), ("copy", ["left/3.txt", "left/4.txt"])):
        calls[action] = twin.run(plan_ok(twin, request(action, items, "right")), trace=True).calls
        assert calls[action], f"--trace listed no calls for the {action}"
    twin.close()
    halfway = calls["move"][len(calls["move"]) // 2]["n"]
    after_copy = next(c["n"] for c in calls["copy"] if c.get("call") in ("copy", "clone"))
    assert w.run(plan_ok(w, request("move", ["left/1.txt", "left/2.txt"], "right")), stop=halfway).killed
    before = journals(w)
    assert len(before) == 1, before
    context.move, context.move_bytes = next(iter(before.items()))
    assert w.run(plan_ok(w, request("copy", ["left/3.txt", "left/4.txt"], "right")), stop=after_copy).killed
    others = [p for p in journals(w) if p != context.move]
    assert len(others) == 1, others
    context.copy_run = others[0].stem
    assert list(w.p("right").glob(".werf-*.partial")), "the stop left no temporary file, so this proves nothing"


@given('the journal of the move is damaged by "{damage}"')
def g_damage(context, damage):
    lines = context.move_bytes.decode().splitlines()
    assert len(lines) >= 3, lines
    if damage == "a cut line inside":
        lines[1] = lines[1][:20]
    elif damage == "a newer version":
        head = json.loads(lines[0])
        assert "version" in head, head.keys()
        head["version"] = 99
        lines[0] = json.dumps(head)
    else:
        lines[0] = lines[0][:20]
    context.damaged = ("\n".join(lines) + "\n").encode()
    context.move.write_bytes(context.damaged)


@then("the copy is recovered and leaves no temporary file")
def t_copy(context):
    runs = [r["run"] for r in context.res.of_type("result")]
    assert context.copy_run in runs, f"{context.copy_run} is not in {runs}: {context.res}"
    left = [str(p) for p in context.w.p("right").glob(".werf-*")]
    assert not left, left


@then("no file of the move is lost")
def t_move(context):
    w = context.w
    for n in "12":
        places = [d for d in ("left", "right") if w.there(f"{d}/{n}.txt")]
        assert places, f"{n}.txt is gone"
        assert all(w.read(f"{d}/{n}.txt") == f"text {n}".encode() for d in places), places


@then("the damaged journal is kept under another name")
def t_kept(context):
    assert not context.move.exists(), "it still stands in the way under its old name"
    same = [p for p in context.w.p("state").rglob("*") if p.is_file() and p.read_bytes() == context.damaged]
    assert len(same) == 1, f"kept copies: {same}"


@then("a second recovery has nothing to do")
def t_again(context):
    before = context.w.user_snapshot()
    res = context.w.recover()
    assert res.code == 0, str(res)
    assert not [r for r in res.of_type("result") if r["items"]], str(res)
    assert context.w.user_snapshot() == before
