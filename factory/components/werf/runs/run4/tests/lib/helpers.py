"""Shared wording of the steps: requests, choices and checks (ARCHITECTURE 5.8)."""
import os
import shutil

import werf
from werf import MB, sha, content

YESTERDAY = "2026-12-22T10:00:00Z"
TODAY = "2026-12-23T12:00:00Z"


def request(action, items=None, to=None, key="none", source="werf", cut=False, shown=True, **extra):
    r = {"origin": "user", "action": action}
    if items is not None:
        r["items"] = list(items)
    if to is not None:
        r["to"] = to
    if action in ("drop", "paste", "copy", "move"):
        r.update({"key": key, "from": source, "cut": cut, "targetShown": shown})
    r.update(extra)
    return r


def clashes(plan):
    return [s for s in plan.get("steps", []) if s.get("clash")]


def choose(plan, inner):
    """A choice for every clash: merge for two folders where offered, else `inner`."""
    out = {}
    for s in clashes(plan):
        offers = s["clash"].get("offers", [])
        out[str(s["n"])] = "merge" if "merge" in offers else inner
    return out


def plan_ok(w, req, **kw):
    r = w.plan(req, **kw)
    assert r.code == 0 and r.plan, f"no plan: {r}"
    return r.plan


def act(context, req, auto=True):
    """What the app does: make the plan; run it at once when no ghost files are needed."""
    w = context.w
    context.before = w.user_snapshot()
    context.plan_res = w.plan(req)
    context.plan = context.plan_res.plan
    context.res = None
    r = context.plan_res
    assert (r.code == 0 and r.plan) or (r.code == 1 and r.err.strip()), f"no plan and no refusal: {r}"
    if auto and context.plan_res.code == 0 and context.plan and context.plan.get("steps") \
            and not context.plan.get("showGhosts") and not clashes(context.plan):
        context.res = w.run(context.plan)
    return context.plan_res


def run(context, choices=None, plan=None, **kw):
    context.res = context.w.run(plan or context.plan, choices, **kw)
    return context.res


def items_of(res):
    assert res is not None and res.result, f"no result line: {res}"
    return res.result.get("items", [])


def done(res, n=None):
    assert res is not None, "nothing was run; were ghost files shown where none were expected?"
    assert res.code == 0, str(res)
    items = items_of(res)
    assert res.result.get("state") == "finished", str(res)
    assert all(i.get("state") == "done" for i in items), str(res)
    if n is not None:
        assert len(items) == n, str(res)
    return items


def do(w, req, choices=None, now=None):
    """Plan and run in one go (set up)."""
    plan = plan_ok(w, req, now=now)
    res = w.run(plan, choices, now=now)
    assert res.code == 0, str(res)
    return res


def unchanged(context):
    after = context.w.user_snapshot()
    before = context.before
    diff = sorted(k for k in set(after) | set(before) if after.get(k) != before.get(k))
    assert not diff, f"files changed: {diff[:20]}"


def no_temps(w):
    assert not w.temp_names(), f"temporary files of Werf left: {w.temp_names()}"


def attempt(w, req, choices=None):
    """Plan and, when a plan comes out, run it. Gives (exit code of the refusal or run, text)."""
    r = w.plan(req)
    if r.code != 0 or not r.plan:
        return r.code, r.text, r
    res = w.run(r.plan, choices)
    return res.code, r.text + res.text, res


def refused(w, req, codes=(), choices=None, exits=(1,)):
    before = w.user_snapshot()
    code, text, r = attempt(w, req, choices)
    assert code in exits, f"expected exit {exits}: {r}"
    if codes:
        assert any(c in text for c in codes), f"none of the reasons {codes} named: {r}"
    assert w.user_snapshot() == before, "a refused command changed files"
    return text


def trace_of(context, setup):
    """Numbered calls of one plan, taken on the same files that are then set up again."""
    w = context.w
    w.clear()
    req = setup(w)
    plan = plan_ok(w, req)
    res = w.run(plan, choose(plan, "replace") or None, trace=True)
    assert res.calls, f"--trace listed no calls: {res}"
    calls = res.calls
    w.clear()
    return calls


def nth_call(calls, name, nth):
    found = [c for c in calls if c.get("call") == name]
    assert len(found) >= nth, f"fewer than {nth} '{name}' calls in the trace: {calls}"
    return found[nth - 1]["n"]


def find_stop(context, setup, state, last=False):
    """Set up again for each point and stop there, until the files show the wanted state."""
    w = context.w
    calls = trace_of(context, setup)
    order = [c["n"] for c in calls]
    if last:
        order.reverse()
    for n in order:
        w.clear()
        plan = plan_ok(w, setup(w))
        res = w.run(plan, choose(plan, "replace") or None, stop=n)
        assert res.killed, f"--stop-after {n} did not kill: {res}"
        if state(w):
            return n
    raise AssertionError("no stop point leaves the files in the state of the Given")


def old_names(w, under=""):
    return [k for k in w.snapshot(hashes=False) if k.startswith(under) and k.endswith(".old")
            and "/.werf-" in "/" + k]


def big_file(w, rel, mb=100):
    cache = werf.suite_tmp() / f"big-{mb}.bin"
    if not cache.exists():
        cache.write_bytes(content("big", mb * MB))
    w.p(rel).parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(cache, w.p(rel))


def hold_copy(context, setup, nth=1):
    """Start a run in a session and hold it halfway through the nth copied file."""
    w = context.w
    calls = trace_of(context, setup)
    copies = [c for c in calls if c.get("call") == "copy"]
    assert len(copies) >= nth, f"expected {nth} copy calls: {calls}"
    half = max(1, int(copies[nth - 1].get("bytes") or 2 * MB) // 2)
    req = setup(w)
    session = w.session()
    plan = session.plan(req)
    session.held({"do": "run", "plan": plan, "choices": choose(plan, "replace"),
                  "pauseAt": f"{copies[nth - 1]['n']}+{half}"})
    context.session = session
    context.req = req
    return session


def copy_setup(count, mb=4, action="copy", disk="usb"):
    """`count` files in left/, to be copied or moved to the disk."""
    def setup(w):
        items = []
        for i in range(count):
            w.write(f"left/f{i}.bin", size=mb * MB)
            items.append(f"left/f{i}.bin")
        w.mkdir(f"{disk}/in")
        return request(action, items, f"{disk}/in")
    return setup


def session_result(s, value):
    found, got = s.command(value)
    assert found, f"no result after {value}: {got} {s.text()[-1500:]}"
    return found


def undo(context, confirm=False, quiet=30):
    value = {"do": "undo"}
    if confirm:
        value["confirm"] = True
    found, got = context.session.command(value, quiet=quiet)
    context.undo_result = found
    return found


def strings_of(res):
    """Every string of the parsed JSON output, and stderr. Never raw stdout: JSON may write / as \\/."""
    return [x for x in werf.leaves(res.lines) if isinstance(x, str)] + [res.err]


def paths_in(value):
    return [x for x in werf.leaves(value) if isinstance(x, str)]


def entry_for(entries, *places):
    for e in entries:
        texts = paths_in(e)
        if all(any(t == p or t.endswith("/" + p) for t in texts) for p in places):
            return e
    raise AssertionError(f"no entry in the list names {places}: {entries}")


def chmod_locked(w, rel):
    os.chmod(w.p(rel), 0o500)
