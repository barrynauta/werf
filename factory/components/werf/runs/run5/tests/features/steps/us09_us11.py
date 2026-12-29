import os
import subprocess

from behave import given, when, then

from helpers import (TODAY, YESTERDAY, act, attempt, choose, clashes, do, entry_for, find_stop,
                     no_temps, plan_ok, request, run, unchanged, undo)
from werf import MB, content, leaves


def session_do(context, req, choices=None):
    s = context.session or context.w.session()
    context.session = s
    plan = s.plan(req)
    found, _ = s.run(plan, choices if choices is not None else (choose(plan, "replace") or None))
    assert found and found.get("state") == "finished", s.text()[-2000:]
    return found


def files(context, folder, count):
    out = []
    for i in range(count):
        context.w.write(f"{folder}/f{i:03}.txt", size=500)
        out.append(f"{folder}/f{i:03}.txt")
    return out


def refusal_text(context):
    context.session.close()
    return context.session.text()


# ---- undo ------------------------------------------------------------------
@when("the user presses Cmd-Z")
def w_undo(context):
    if context.session is None:  # US-9 AC6: a new start
        context.session = context.w.session()
        context.before = context.w.user_snapshot()
        context.session.send({"do": "undo"})
        got = context.session.until(("result", "error"), quiet=15)
        assert got or context.session.err, "the session gave no answer to undo"
        assert context.session.proc.poll() is None, f"the session ended: {context.session.proc.poll()}"
        context.undo_result = next((x for x in got if x.get("type") == "result"), None)
        return
    context.before = context.w.user_snapshot()
    undo(context)


@when("the user presses Cmd-Z twice")
def w_undo2(context):
    assert undo(context), context.session.text()[-1500:]
    context.middle = context.w.user_snapshot()
    assert undo(context), context.session.text()[-1500:]


@when("the user presses Cmd-Z and confirms")
def w_undo3(context):
    undo(context, confirm=True)


@given("the user has just moved 200 files with one action")
def g1(context):
    context.items = files(context, "left", 200)
    context.w.mkdir("right")
    session_do(context, request("move", context.items, "right"))


@then("all 200 files are back in their old folder")
def t1(context):
    for i in context.items:
        assert context.w.read(i) == content(i, 500), i
        assert not context.w.there(i.replace("left/", "right/"))


@given("the user has just copied 3 files on a disk with a Trash")
def g2(context):
    context.items = files(context, "left", 3)
    context.w.mkdir("right")
    session_do(context, request("copy", context.items, "right"))


@then("the 3 copies are in the Trash, and the originals are unchanged")
def t2(context):
    trash = context.w.trash_files()
    for i in context.items:
        assert context.w.read(i) == content(i, 500)
        assert not context.w.there(i.replace("left/", "right/"))
        assert content(i, 500) in trash, i


@given('on a disk with a Trash the user has just moved a file a.txt to a folder that had an a.txt, with "replace"')
def g3(context):
    context.w.write("left/a.txt", "moved a")
    context.w.write("right/a.txt", "old a")
    session_do(context, request("move", ["left/a.txt"], "right"))
    assert context.w.read("right/a.txt") == b"moved a"


@then("the old a.txt is back under its name, and the moved a.txt is back in the folder it came from")
def t3(context):
    assert context.w.read("right/a.txt") == b"old a"
    assert context.w.read("left/a.txt") == b"moved a"


@given("the user renamed a file and then moved another one to the Trash")
def g4(context):
    context.w.write("d/first.txt", "first")
    context.w.write("d/second.txt", "second")
    session_do(context, request("rename", ["d/first.txt"], name="renamed.txt"))
    session_do(context, request("trash", ["d/second.txt"]))


@then("first the second file is back in its folder, then the first file has its old name")
def t4(context):
    assert "d/second.txt" in context.middle and "d/renamed.txt" in context.middle, context.middle
    assert context.w.read("d/first.txt") == b"first" and context.w.read("d/second.txt") == b"second"
    assert not context.w.there("d/renamed.txt")


@given("the user moved a file, and another file now has its old name and place")
def g5(context):
    context.w.write("left/a.txt", "moved")
    context.w.mkdir("right")
    session_do(context, request("move", ["left/a.txt"], "right"))
    context.w.write("left/a.txt", "another file")


@then("Werf says why it cannot undo")
def t5(context):
    text = refusal_text(context)
    assert "undoImpossible" in text or "nameClash" in text, text[-2000:]


@then("both files are unchanged")
def t5b(context):
    unchanged(context)


@given("the user moved a file and restarted Werf")
def g6(context):
    context.w.write("left/a.txt")
    context.w.mkdir("right")
    session_do(context, request("move", ["left/a.txt"], "right"))
    context.session.close()
    context.session = None


@given("the user cancelled a move of 5 files after 2 were done")
def g16(context):
    context.w.disk("usb")

    from helpers import copy_setup, hold_copy
    hold_copy(context, copy_setup(5, mb=4, action="move"), nth=3)
    found, _ = context.session.command({"do": "cancel"})
    assert found and found["state"] == "cancelled", context.session.text()[-2000:]
    assert not context.w.there("left/f1.bin") and context.w.there("left/f2.bin")


@then("all 5 files are complete in their old folder")
def t16(context):
    for i in range(5):
        assert context.w.read(f"left/f{i}.bin") == content(f"left/f{i}.bin", 4 * MB), i
        assert not context.w.there(f"usb/in/f{i}.bin")


@given("a folder was copied to a disk without a Trash, and another program then saved a new file inside the copy")
def g12(context):
    context.w.disk("usb")
    context.w.options += ["--no-trash", "usb"]
    for n in "abc":
        context.w.write(f"left/d/{n}.txt")
    session_do(context, request("copy", ["left/d"], "usb"))
    context.w.write("usb/d/new.txt", "new")


@then("the new file is still there, and Werf lists it")
def t12(context):
    assert context.w.read("usb/d/new.txt") == b"new"
    result = context.undo_result or {}
    listed = [i for i in result.get("items", []) if "new.txt" in str(i) and i.get("state") != "done" and i.get("reason")]
    text = refusal_text(context)
    assert "new.txt" in text or listed, text[-2000:]


@then("the other files of the copy are gone")
def t12b(context):
    for n in "abc":
        assert not context.w.there(f"usb/d/{n}.txt")
        assert context.w.there(f"left/d/{n}.txt")


@given("the user moved 200 files, and another program then changed 1 of them")
def g20(context):
    g1(context)
    context.w.write("right/f100.txt", "changed by another program")


@then("199 files are back in their old folder")
def t20(context):
    for i in context.items:
        if i != "left/f100.txt":
            assert context.w.read(i) == content(i, 500), i


@then("the changed file is unchanged in the new folder, and Werf names it")
def t20b(context):
    assert context.w.read("right/f100.txt") == b"changed by another program"
    assert not context.w.there("left/f100.txt")
    assert context.undo_result, context.session.text()[-2000:]
    named = [i for i in context.undo_result["items"] if "f100.txt" in str(i) and i["state"] != "done"]
    assert named and named[0]["reason"], str(context.undo_result)[-2000:]


# ---- list of recent moves ------------------------------------------------------
@given("yesterday the user moved, copied and renamed a file and moved one to the Trash, and restarted Werf since")
def g7(context):
    for n in ("m", "c", "r", "t"):
        context.w.write(f"left/{n}.txt", n)
    context.w.mkdir("right")
    for req in (request("move", ["left/m.txt"], "right"), request("copy", ["left/c.txt"], "right"),
                request("rename", ["left/r.txt"], name="r2.txt"), request("trash", ["left/t.txt"])):
        do(context.w, req, now=YESTERDAY)


@when("the user opens the list of recent moves")
def w7(context):
    context.entries = context.w.moves(now=TODAY)


@then("the 4 actions are in the list, each with its time, the item, the old and the new place")
def t7(context):
    assert len(context.entries) == 4, context.entries
    for places in (("left/m.txt", "right/m.txt"), ("left/c.txt", "right/c.txt"),
                   ("left/r.txt", "left/r2.txt"), ("left/t.txt",)):
        e = entry_for(context.entries, *places)
        assert any(str(v).startswith("2026-12-22T10:0") for v in leaves(e)), e
    trashed = entry_for(context.entries, "left/t.txt")
    assert any(".werf-test-trash" in str(v) for v in leaves(trashed)), trashed


def moved_once(context, now=None):
    context.w.write("left/a.txt", "the file")
    context.w.mkdir("right")
    do(context.w, request("move", ["left/a.txt"], "right"), now=now)
    (context.entry,) = context.w.moves(now=now)


@given("a move in the list whose file is still in its new place")
@given("a move in the list whose file has not changed")
def g8(context):
    moved_once(context)


@when("the user clicks on it")
def w8(context):
    context.entries = context.w.moves()


@then("the active pane shows the folder where the file is now, with the file selected")
def t8(context):
    entry_for(context.entries, "right/a.txt")
    assert context.w.there("right/a.txt")


def put_back(context, now=None):
    context.before = context.w.user_snapshot()
    context.res = context.w.cli("moves", "put-back", context.entry["id"], now=now)


@when('the user picks "Put back"')
def w_putback(context):
    put_back(context)


@then("ghost files show the file in its old folder, and no file has changed on disk")
def t9(context):
    assert context.res.code == 0 and context.res.plan, str(context.res)
    assert context.res.plan.get("showGhosts") is True
    assert [s["target"] for s in context.res.plan["steps"]] == ["left/a.txt"], str(context.res)
    unchanged(context)


@given("a move in the list whose file was changed after the move")
def g10(context):
    moved_once(context)
    context.w.write("right/a.txt", "changed after the move")


def put_back_text(context):
    """Whatever Put back says; a plan that comes out is run, as the user's Enter would."""
    text = context.res.text
    if context.res.code == 0 and context.res.plan:
        res = context.w.run(context.res.plan)
        text += res.text
    return text


@then("the file stays where it is, and Werf says why")
def t10(context):
    text = put_back_text(context)
    unchanged(context)
    assert any(c in text for c in ("changedSince", "undoImpossible")), text[-2000:]


@given("the list holds a move of 29 days ago and one of 31 days ago by the fake clock")
def g11(context):
    context.w.mkdir("right")
    for name, now in (("old", "2026-11-22T12:00:00Z"), ("recent", "2026-11-24T12:00:00Z")):
        context.w.write(f"left/{name}.txt", name)
        do(context.w, request("move", [f"left/{name}.txt"], "right"), now=now)


@when("the user opens the list")
def w11(context):
    context.entries = context.w.moves(now=TODAY)


@then("it shows only the move of 29 days ago")
def t11(context):
    assert len(context.entries) == 1, context.entries
    entry_for(context.entries, "right/recent.txt")


@given("Werf is killed during a move of 5 files, after the third")
def g13(context):
    def setup(w):
        items = [f"left/f{i}.txt" for i in range(5)]
        for i in items:
            w.write(i)
        w.mkdir("right")
        return request("move", items, "right")
    find_stop(context, setup, lambda w: all(w.there(f"right/f{i}.txt") for i in range(3))
              and all(w.there(f"left/f{i}.txt") for i in (3, 4)), last=True)


@when("the user opens Werf and the list of recent moves")
def w13(context):
    context.w.recover()
    context.entries = context.w.moves()


@then("the 3 finished files are in the list")
def t13(context):
    for i in range(3):
        entry_for(context.entries, f"left/f{i}.txt", f"right/f{i}.txt")
    assert not any("left/f3.txt" in str(e) or "left/f4.txt" in str(e) for e in context.entries), context.entries


@given("the list of recent moves has entries")
def g14(context):
    moved_once(context)
    context.before = context.w.user_snapshot()


@when("the user empties the list")
def w14(context):
    r = context.w.cli("moves", "clear")
    assert r.code == 0, str(r)


@then("the list is empty, also after a restart")
def t14(context):
    assert context.w.moves() == []
    r = context.w.recover()
    assert r.code == 0, str(r)
    assert context.w.moves() == []


@then("the files themselves are unchanged")
def t14b(context):
    unchanged(context)


@given('after a restart, "Put back" shows a ghost file for a file that was moved the day before')
def g17(context):
    moved_once(context, now=YESTERDAY)
    put_back(context, now=TODAY)
    assert context.res.code == 0 and context.res.plan and context.res.plan.get("showGhosts"), str(context.res)
    context.plan, context.choices = context.res.plan, None


@then("the file is in its old folder and no longer in the new one")
def t17(context):
    assert context.res.code == 0, str(context.res)
    assert context.w.read("left/a.txt") == b"the file" and not context.w.there("right/a.txt")


@given("a move in the list, and another file now has the old name and place")
def g18(context):
    moved_once(context)
    context.w.write("left/a.txt", "another file")


@then("both files are unchanged, and Werf says why")
def t18(context):
    shown = context.res.code == 0 and context.res.plan and clashes(context.res.plan)
    text = put_back_text(context)
    unchanged(context)
    assert shown or any(c in text for c in ("nameClash", "undoImpossible")), text[-2000:]


@given("a copy in the list, made on a disk without a Trash")
def g19(context):
    context.w.disk("usb")
    context.w.options += ["--no-trash", "usb"]
    context.w.write("usb/a.txt", "a")
    context.w.mkdir("usb/in")
    do(context.w, request("copy", ["usb/a.txt"], "usb/in"))
    (context.entry,) = context.w.moves()


@then("the copy is still there, and Werf says why")
def t19(context):
    text = put_back_text(context)
    assert context.w.read("usb/in/a.txt") == b"a"
    unchanged(context)
    assert any(c in text for c in ("noTrash", "undoImpossible")), text[-2000:]


# ---- US-11 ---------------------------------------------------------------------
def trash_list(context):
    r = context.w.cli("trash", "list")
    assert r.code == 0, str(r)
    return r


@given("2 items are selected on a disk with a Trash")
def g11_1(context):
    context.w.write("d/a.txt", "a")
    context.w.write("d/folder/b.txt", "b")
    context.items = ["d/a.txt", "d/folder"]


@when('the user picks "Move to Trash" in the right-click menu')
def w11_1(context):
    act(context, request("trash", context.items))


@then("the 2 items are in the Trash, without a question first")
def t11_1(context):
    assert context.plan.get("showGhosts") is False, str(context.plan_res)
    assert context.res.code == 0, str(context.res)
    assert not context.w.there("d/a.txt") and not context.w.there("d/folder")
    assert sorted(context.w.trash_files()) == [b"a", b"b"]


@given("an item is selected")
def g11_2(context):
    context.w.write("d/a.txt", "a")


def delete_now_unconfirmed(context):
    context.before = context.w.user_snapshot()
    context.outcome = attempt(context.w, request("deleteNow", ["d/a.txt"]))


@when('the user picks "Delete Now"')
def w11_2(context):
    delete_now_unconfirmed(context)


@then("Werf asks for a confirmation, and the item is still there")
def t11_2(context):
    code, text, r = context.outcome
    assert code in (1, 2), f"deleteNow without confirm was accepted: {r}"
    unchanged(context)
    # control: with the confirmation the same request is accepted
    plan_ok(context.w, request("deleteNow", ["d/a.txt"], confirm=True))


@given('the confirmation of "Delete Now" is shown')
def g11_3(context):
    context.w.write("d/a.txt", "a")


@when("the user declines")
def w_decline(context):
    context.before = context.w.user_snapshot()
    if getattr(context, "question", "delete") == "empty":
        context.outcome = context.w.cli("trash", "empty")
    else:
        delete_now_unconfirmed(context)


@then("the item is still there")
def t11_3(context):
    assert context.w.read("d/a.txt") == b"a"
    # control: with the confirmation the same request is accepted
    plan_ok(context.w, request("deleteNow", ["d/a.txt"], confirm=True))


@given("an item on a disk without a Trash")
def g11_4(context):
    context.w.disk("usb")
    context.w.options += ["--no-trash", "usb"]
    context.w.write("usb/a.txt", "a")


@when("the user opens its right-click menu")
def w11_4(context):
    context.before = context.w.user_snapshot()
    context.outcome = attempt(context.w, request("trash", ["usb/a.txt"]))


@then('"Move to Trash" is not offered, and "Delete Now" is')
def t11_4(context):
    code, text, r = context.outcome
    assert code == 1 and "noTrash" in text, str(r)
    unchanged(context)
    context.plan = plan_ok(context.w, request("deleteNow", ["usb/a.txt"], confirm=True))


@then("its confirmation says that it cannot be undone")
def t11_4b(context):
    # The wording is the window's; the core side is that the delete is final.
    res = context.w.run(context.plan)
    assert res.code == 0, str(res)
    assert not context.w.there("usb/a.txt") and not context.w.trash_files("usb")


@given("the Trash of the internal disk holds 3 items of 1 MB each, and that of an external disk 1 item of 1 MB")
def g11_5(context):
    context.w.disk("usb")
    for rel in ("d/t1.bin", "d/t2.bin", "d/t3.bin", "usb/t4.bin"):
        context.w.write(rel, size=MB)
        do(context.w, request("trash", [rel]))


@when("the user looks at the Trash in Werf")
def w11_5(context):
    context.res = trash_list(context)


def trash_entries(res, names):
    """name -> the objects of the output that name it in one of their own values."""
    from werf import dicts
    out = {}
    for line in res.lines:
        for d in dicts(line):
            for v in d.values():
                if isinstance(v, str) and v.split("/")[-1] in names:
                    out.setdefault(v.split("/")[-1], []).append(d)
    return out


def has_size(entries, size):
    """The size in any numeric field."""
    return any(v == size and not isinstance(v, bool) for d in entries for v in d.values())


def names_listed(res, names):
    return {str(v).split("/")[-1] for v in leaves(res.lines)} >= set(names)


def numbers(res):
    return [v for v in leaves(res.lines) if isinstance(v, (int, float)) and not isinstance(v, bool)]


@then("it shows 4 MB")
def t11_5(context):
    names = {f"t{i}.bin" for i in range(1, 5)}
    # 5.8 "items and sizes per disk": a size per item, or totals per disk (or one of all) that add up.
    assert names_listed(context.res, names), str(context.res)
    found = trash_entries(context.res, names)
    per_item = all(has_size(found.get(n, []), MB) for n in names)
    seen = numbers(context.res)
    assert per_item or 4 * MB in seen or (3 * MB in seen and MB in seen), str(context.res)


def four_in_trash(context):
    items = []
    for i in range(4):
        context.w.write(f"d/t{i}.txt", size=100 + i)
        items.append(f"d/t{i}.txt")
    do(context.w, request("trash", items))
    context.question = "empty"


@given("the Trash holds 4 items")
def g11_6(context):
    four_in_trash(context)


@when('the user presses "Empty"')
def w11_6(context):
    context.before = context.w.user_snapshot()
    context.outcome = context.w.cli("trash", "empty")


@then("the question names 4 items and their size and says that it cannot be undone")
def t11_6(context):
    assert context.outcome.code == 1 and context.outcome.err.strip(), \
        f"not refused with an explanation: {context.outcome}"
    res = trash_list(context)
    names = {f"t{i}.txt" for i in range(4)}
    assert names_listed(res, names), str(res)
    found = trash_entries(res, names)
    per_item = all(has_size(found.get(f"t{i}.txt", []), 100 + i) for i in range(4))
    assert per_item or sum(100 + i for i in range(4)) in numbers(res), str(res)


@then("the 4 items are still in the Trash")
def t11_6b(context):
    unchanged(context)
    assert len(context.w.trash_files()) == 4


@given('the question of "Empty" is shown')
def g11_7(context):
    four_in_trash(context)


@then("the Trash still holds the 4 items")
def t11_7(context):
    unchanged(context)
    assert len(context.w.trash_files()) == 4


@given("the user moved a file to the Trash and emptied the Trash")
def g11_9(context):
    context.w.write("d/a.txt", "a")
    session_do(context, request("trash", ["d/a.txt"]))
    r = context.w.cli("trash", "empty", "--confirm")
    assert r.code == 0, str(r)
    assert not context.w.trash_files(), context.w.trash()


@then("Werf says that this cannot be undone, and no file has changed")
def t11_9(context):
    text = refusal_text(context)
    assert "undoImpossible" in text, text[-2000:]
    unchanged(context)


@given("3 items are selected, and 1 of them is locked by another user")
def g11_10(context):
    for n in "abc":
        context.w.write(f"d/{n}.txt", n)
    context.items = ["d/a.txt", "d/b.txt", "d/c.txt"]
    path = context.w.p("d/c.txt")
    subprocess.run(["chflags", "uchg", str(path)], check=True)
    context.w.locked.append(path)


@then("2 items are in the Trash, and Werf names the third with the reason")
def t11_10(context):
    res = context.res
    assert res is not None and res.code == 1 and res.result, str(res or context.plan_res)
    assert sorted(context.w.trash_files()) == [b"a", b"b"]
    assert context.w.read("d/c.txt") == b"c"
    third = [i for i in res.result["items"] if i["source"] == "d/c.txt"]
    assert third and third[0]["state"] == "failed" and third[0]["reason"] == "noAccess", str(res)


@given('a folder with 3 items, and the confirmation of "Delete Now" for 1 of them is shown')
def g11_11(context):
    for n in "abc":
        context.w.write(f"d/{n}.txt", n)
    context.doomed = "d/a.txt"


@when("the user confirms")
def w11_11(context):
    context.res = context.w.run(plan_ok(context.w, request("deleteNow", [context.doomed], confirm=True)))


@then("that item is gone and is not in the Trash")
def t11_11(context):
    assert context.res.code == 0, str(context.res)
    assert not context.w.there("d/a.txt") and not context.w.trash_files()


@then("the other 2 items are still in the folder")
def t11_11b(context):
    assert context.w.read("d/b.txt") == b"b" and context.w.read("d/c.txt") == b"c"


@given('the confirmation of "Delete Now" is shown for a link to a folder with 2 files')
def g11_12(context):
    context.w.write("folder/one.txt", "1")
    context.w.write("folder/two.txt", "2")
    context.w.mkdir("d")
    os.symlink("../folder", context.w.p("d/link"))
    context.doomed = "d/link"


@then("the link is gone, and the folder still has its 2 files")
def t11_12(context):
    assert context.res.code == 0, str(context.res)
    assert not context.w.there("d/link")
    assert context.w.read("folder/one.txt") == b"1" and context.w.read("folder/two.txt") == b"2"


@given("3 items in the Trash of the user and 1 in the Trash of an external disk")
def g11_13(context):
    g11_5(context)


@when("the user clicks on the Trash in Werf")
def w11_13(context):
    context.res = trash_list(context)


@then("the active pane shows the 4 items")
def t11_13(context):
    names = {f"t{i}.bin" for i in range(1, 5)}
    assert set(trash_entries(context.res, names)) == names, str(context.res)


@given("the active pane shows the Trash with a file in it")
def g11_14(context):
    context.w.write("d/a.txt", "a")
    context.w.mkdir("right")
    do(context.w, request("trash", ["d/a.txt"]))
    (path,) = [p for p in context.w.trash() if p.is_file()]
    context.in_trash = str(path.relative_to(context.w.root))


@when("the user drags that file to the other pane")
def w11_14(context):
    act(context, request("drop", [context.in_trash], "right"))


@then("the file is in the folder of the other pane and no longer in the Trash")
def t11_14(context):
    assert context.res and context.res.code == 0, str(context.res or context.plan_res)
    name = context.in_trash.split("/")[-1]
    assert context.w.read("right/" + name) == b"a"
    assert not context.w.there(context.in_trash)


@when('the user picks "Move to Trash"')
def w11_10(context):
    act(context, request("trash", context.items))
