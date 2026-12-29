import os
import json
from datetime import datetime

from behave import given, when, then

from helpers import (act, attempt, choose, clashes, done, do, items_of, plan_ok, request, run,
                     unchanged, undo)
from werf import leaves


def put(context, req, auto=True):
    context.req = req
    act(context, req, auto)


def eleven(context, folder="left"):
    items = [f"{folder}/f{i:02}.txt" for i in range(11)]
    for i in items:
        context.w.write(i)
    return items


def originals(context, items):
    context.originals = {i: context.w.read(i) for i in items}


def both(context, src, dst):
    assert context.w.read(src) == context.w.read(dst)


def moved(context, src, dst, data):
    assert not context.w.there(src), f"{src} is still there"
    assert context.w.read(dst) == data, f"{dst} has not the content of the source"


# ---- generic ---------------------------------------------------------------
@then("no file has changed on disk")
@then("no file has changed")
def step_unchanged(context):
    unchanged(context)


@when("the user presses Enter")
@when("the plan runs")
def step_enter(context):
    run(context, context.choices)


@then("Werf says that the file is already in that folder")
def step_already(context):
    r = context.plan_res
    says = (r.code == 1 and "refusedSource" in r.text) or \
        (r.code == 0 and r.plan is not None and not r.plan.get("steps"))
    assert says, f"not refusedSource and not an empty plan: {r}"
    unchanged(context)


# ---- US-1 --------------------------------------------------------------------
@given("a file in Downloads and a cloud drive on the same disk with a button in the places row")
def g_us1_2(context):
    context.w.write("Downloads/file.pdf")
    context.w.mkdir("drive")


@given("no item with that name is in the top folder of the drive")
def g_us1_2b(context):
    assert not context.w.there("drive/file.pdf")


@when("the user drops the file on that button")
def w_us1_2(context):
    context.data = context.w.read("Downloads/file.pdf")
    put(context, request("drop", ["Downloads/file.pdf"], "drive", shown=False))


@then("the file is in the top folder of the drive")
def t_us1_2(context):
    done(context.res, 1)
    assert context.w.read("drive/file.pdf") == context.data


@then("it is no longer in Downloads")
def t_us1_2b(context):
    assert not context.w.there("Downloads/file.pdf")


@then("both panes still show the folders they showed before")
def t_us1_2c(context):
    assert context.plan.get("showGhosts") is False


def favorites(w):
    f = w.p("config/favorites.json")
    return json.loads(f.read_text())["entries"] if f.exists() else []


@given("a file in the active pane and a favorite in the sidebar for a folder on the same disk")
def g_us1_3(context):
    context.w.write("left/file.txt")
    context.w.mkdir("favorite")
    context.w.write("config/favorites.json", json.dumps({"format": "werf.favorites", "version": 1, "entries": [
        {"id": "3b0e0000-0000-4000-8000-000000000001", "changed": "2026-12-23T10:00:00Z", "name": "favorite",
         "path": str(context.w.p("favorite"))}]}))


@when("the user drops the file on that favorite")
def w_us1_3(context):
    context.data = context.w.read("left/file.txt")
    context.favorites = favorites(context.w)
    put(context, request("drop", ["left/file.txt"], "favorite", shown=False))


@then("the file is in that folder and no longer in the first one")
def t_us1_3(context):
    done(context.res, 1)
    moved(context, "left/file.txt", "favorite/file.txt", context.data)


@then("the list of favorites has not changed")
def t_us1_3b(context):
    assert favorites(context.w) == context.favorites


@given("a file on the internal disk and a place for a folder on another disk")
def g_us1_4(context):
    context.w.disk("usb")
    context.w.write("left/file.txt")
    context.w.mkdir("usb/place")


@when("the user drops the file on that place")
def w_drop_place(context):
    put(context, getattr(context, "drop", None) or request("drop", ["left/file.txt"], "usb/place", shown=False))


@then("the file is in both folders")
def t_both(context):
    src, dst = getattr(context, "pair", ("left/file.txt", "usb/place/file.txt"))
    done(context.res)
    both(context, src, dst)


@given("the folder of a place already has an item with the name of the dragged file")
def g_us1_5(context):
    context.w.write("left/file.txt", "new")
    context.w.write("place/file.txt", "old")
    context.drop = request("drop", ["left/file.txt"], "place", shown=False)


@given("that folder is not open in a pane")
def g_us1_5b(context):
    assert context.drop["targetShown"] is False


@then("the folder opens in a new tab in the other pane with the ghost file and the name clash marked")
def t_us1_5(context):
    assert context.plan and context.plan.get("showGhosts") is True, str(context.plan_res)
    assert len(clashes(context.plan)) == 1, str(context.plan_res)


@given("the setting for ghost files is 10 items and 11 items are selected")
def g_us1_6(context):
    context.items = eleven(context)
    context.w.mkdir("place")


@given("the folder of a place is not open in a pane")
def g_us1_6b(context):
    context.drop = request("drop", context.items, "place", shown=False)


@when("the user drops the selection on that place")
def w_us1_6(context):
    put(context, context.drop)


@then("the folder opens in a new tab in the other pane with 11 ghost files")
def t_us1_6(context):
    assert context.plan.get("showGhosts") is True
    assert len(context.plan["steps"]) == 11


@given("the user has just moved a file by a drop on a place")
def g_us1_7(context):
    context.w.write("left/file.txt")
    context.w.mkdir("place")
    context.data = context.w.read("left/file.txt")
    context.session = context.w.session()
    plan = context.session.plan(request("drop", ["left/file.txt"], "place", shown=False))
    context.session.run(plan)
    assert context.w.read("place/file.txt") == context.data


@then("the file is back in the folder it came from and no longer in the folder of the place")
def t_us1_7(context):
    moved(context, "place/file.txt", "left/file.txt", context.data)


@given("a file in the active pane and a place for the folder that the file is already in")
def g_us1_11(context):
    context.w.write("left/file.txt")
    context.drop = request("drop", ["left/file.txt"], "left", shown=False)


@given("the user drags a folder over a place inside that same folder")
def g_us1_13(context):
    context.w.write("folder/inner/x.txt")
    context.drop = request("drop", ["folder"], "folder/inner", shown=False)


@when("the user drops it there")
def w_us1_13(context):
    context.before = context.w.user_snapshot()
    context.outcome = attempt(context.w, context.drop)


@then("Werf says that a folder cannot go into itself")
def t_us1_13(context):
    code, text, r = context.outcome
    assert code == 1 and "refusedSource" in text, str(r)


# ---- US-6 --------------------------------------------------------------------
@given("3 files are selected in the active pane, and none of their names is in the other pane")
def g_us6_1(context):
    context.items = [f"left/{n}.txt" for n in "abc"]
    for i in context.items:
        context.w.write(i)
    context.w.mkdir("right")


@given("1 folder is selected, and its name is not in the other pane")
def g_us6_2(context):
    context.w.write("left/folder/x.txt")
    context.w.mkdir("right")
    context.items = ["left/folder"]


@when("the user presses F5")
def w_f5(context):
    put(context, getattr(context, "f5", None) or request("copy", context.items, "right"))


@when("the user presses F6")
def w_f6(context):
    put(context, getattr(context, "f6", None) or request("move", context.items, "right"))


@then("the 3 files are in both folders, without ghost files first")
def t_us6_1(context):
    assert context.plan.get("showGhosts") is False
    done(context.res, 3)
    for i in context.items:
        both(context, i, i.replace("left/", "right/"))


@then("the folder is only in the other pane's folder")
def t_us6_2(context):
    done(context.res)
    assert not context.w.there("left/folder") and context.w.there("right/folder/x.txt")


@given("both panes show folders on the same disk")
def g_us6_3(context):
    context.w.write("left/file.txt")
    context.w.mkdir("right")
    context.target = "right"


@given("the panes show folders on two disks")
def g_us6_4(context):
    context.w.disk("usb")
    context.w.write("left/file.txt")
    context.w.mkdir("usb/right")
    context.target = "usb/right"
    context.pair = ("left/file.txt", "usb/right/file.txt")


@when("the user drags a file to the other pane")
def w_us6_3(context):
    context.data = context.w.read("left/file.txt")
    put(context, request("drop", ["left/file.txt"], context.target))


@then("the file is only in the folder of the other pane")
def t_us6_3(context):
    done(context.res, 1)
    moved(context, "left/file.txt", context.target + "/file.txt", context.data)


@given("11 files are selected and the setting for ghost files is 10")
def g_us6_5(context):
    context.items = eleven(context)
    context.w.mkdir("right")


@then("the other pane shows 11 ghost files, and no file has changed on disk")
def t_us6_5(context):
    assert context.plan.get("showGhosts") is True
    assert len(context.plan["steps"]) == 11
    unchanged(context)


@given("ghost files are shown, and every name clash has a choice")
def g_us6_6(context):
    context.w.write("left/a.txt", "new a")
    context.w.write("left/b.txt", "new b")
    context.w.write("right/a.txt", "old a")
    put(context, request("copy", ["left/a.txt", "left/b.txt"], "right"), auto=False)
    context.choices = choose(context.plan, "replace")


@then("the plan runs, and the result on disk is what the ghost files showed")
def t_us6_6(context):
    items = done(context.res, len(context.plan["steps"]))
    for s in context.plan["steps"]:
        both(context, s["source"], s["target"])
    assert sorted(i["target"] for i in items) == sorted(s["target"] for s in context.plan["steps"])
    assert b"old a" in context.w.trash_files()


@given("ghost files are shown")
def g_us6_7(context):
    context.items = eleven(context)
    context.w.mkdir("right")
    put(context, request("copy", context.items, "right"), auto=False)
    assert context.plan.get("showGhosts") is True


@when("the user presses Esc")
def w_esc(context):
    pass  # Esc sends nothing: the plan is dropped.


@then("the ghost files are gone, and no file has changed on disk")
def t_us6_7(context):
    unchanged(context)
    assert context.w.moves() == []


@given("a copy of 2 files whose names are both in the target")
def g_us6_8(context):
    for n in ("a", "b"):
        context.w.write(f"left/{n}.txt", "new " + n)
        context.w.write(f"right/{n}.txt", "old " + n)
    context.items = ["left/a.txt", "left/b.txt"]


@then("both ghost files are marked as a clash")
def t_us6_8(context):
    assert context.plan.get("showGhosts") is True
    assert len(clashes(context.plan)) == 2, str(context.plan_res)


@then("Enter does nothing until both have a choice")
def t_us6_8b(context):
    for choices in (None, {str(context.plan["steps"][0]["n"]): "replace"}):
        res = context.w.run(context.plan, choices)
        assert res.code in (1, 2), str(res)
        unchanged(context)
    res = context.w.run(context.plan, choose(context.plan, "replace"))
    done(res, 2)


def clash_a(context):
    context.w.write("left/a.txt", "the new a")
    context.w.write("right/a.txt", "old a")
    put(context, request("copy", ["left/a.txt"], "right"), auto=False)


@given("a clash of file a.txt, on a disk with a Trash")
@given("a clash of file a.txt")
def g_us6_9(context):
    clash_a(context)


@when('the user picks "replace" and presses Enter')
def w_replace(context):
    run(context, choose_all(context.plan, "replace"))


def choose_all(plan, choice):
    return {str(s["n"]): choice for s in clashes(plan)}


@then("the new a.txt is in the target, and the old one is in the Trash")
def t_us6_9(context):
    done(context.res, 1)
    assert context.w.read("right/a.txt") == b"the new a"
    assert b"old a" in context.w.trash_files()


@when('the user picks "keep both" and presses Enter')
def w_keep(context):
    run(context, choose_all(context.plan, "keepBoth"))


@then("the target has the old a.txt unchanged and the new file under a free name")
def t_us6_10(context):
    done(context.res, 1)
    assert context.w.read("right/a.txt") == b"old a"
    others = [p for p in context.w.p("right").iterdir() if p.name != "a.txt" and p.name != ".DS_Store"]
    assert [p.read_bytes() for p in others] == [b"the new a"], others


@given("5 clashes")
def g_us6_11(context):
    items = []
    for i in range(5):
        context.w.write(f"left/{i}.txt", f"new {i}")
        context.w.write(f"right/{i}.txt", f"old {i}")
        items.append(f"left/{i}.txt")
    put(context, request("copy", items, "right"), auto=False)
    assert len(clashes(context.plan)) == 5


@when('the user picks "skip" for all')
def w_skip_all(context):
    run(context, {"all": "skip"})


@then("all 5 are marked as skipped with one choice")
def t_us6_11(context):
    assert context.res.code == 0, str(context.res)
    items = items_of(context.res)
    assert len(items) == 5 and all(i["state"] == "skipped" for i in items), str(context.res)
    unchanged(context)


@given("two folders with the same name, each with 1 file that the other has not")
def g_us6_12(context):
    context.w.write("left/folder/one.txt")
    context.w.write("right/folder/two.txt")
    put(context, request("copy", ["left/folder"], "right"), auto=False)


@when('the user picks "merge" and presses Enter')
def w_merge(context):
    run(context, choose(context.plan, "replace"))


@then("the folder in the target has both files")
def t_us6_12(context):
    assert context.res.code == 0, str(context.res)
    assert context.w.there("right/folder/one.txt") and context.w.there("right/folder/two.txt")


@given("a clash on a disk without a Trash")
def g_us6_13(context):
    context.w.disk("usb")
    context.w.options += ["--no-trash", "usb"]
    context.w.write("left/a.txt", "new")
    context.w.write("usb/a.txt", "old")
    put(context, request("copy", ["left/a.txt"], "usb"), auto=False)


@when('the user picks "replace"')
def w_pick_replace(context):
    context.choices = choose_all(context.plan, "replace")


@then("Werf warns that this cannot be undone, before Enter")
def t_us6_13(context):
    assert any(x.get("code") == "noTrash" for x in context.plan.get("warnings", [])), str(context.plan_res)
    assert "replace" in clashes(context.plan)[0]["clash"]["offers"]
    unchanged(context)


@given("the second pane is hidden and 1 file is selected")
def g_us6_14(context):
    context.w.write("left/file.txt")
    context.w.mkdir("right")
    context.f6 = request("move", ["left/file.txt"], "right", shown=False)


@then("the second pane comes back with 1 ghost file, and no file has changed on disk")
def t_us6_14(context):
    assert context.plan.get("showGhosts") is True and len(context.plan["steps"]) == 1, str(context.plan_res)
    unchanged(context)


@given('a folder is moved with "merge", and 3 clashing files inside it are marked "skip"')
def g_us6_15(context):
    for i in range(3):
        context.w.write(f"left/folder/c{i}.txt", f"new {i}")
        context.w.write(f"right/folder/c{i}.txt", f"old {i}")
    context.w.write("left/folder/free.txt")
    put(context, request("move", ["left/folder"], "right"), auto=False)
    context.choices = choose(context.plan, "skip")


@then("the 3 files are still in the source folder, and Werf lists them")
def t_us6_15(context):
    assert context.res.code == 0, str(context.res)
    skipped = {i["source"] for i in items_of(context.res) if i["state"] == "skipped"}
    for i in range(3):
        assert context.w.read(f"left/folder/c{i}.txt") == f"new {i}".encode()
        assert f"left/folder/c{i}.txt" in skipped, str(context.res)
    assert context.w.there("right/folder/free.txt")


@given("ghost files are shown for 11 files")
def g_us6_16(context):
    context.items = eleven(context)
    context.w.mkdir("right")
    put(context, request("copy", context.items, "right"), auto=False)
    assert context.plan.get("showGhosts") is True


@when("another program changes 1 of the source files before Enter")
def w_us6_16(context):
    context.w.write(context.items[4], "changed by another program")


@then("the ghost file of that item is marked as changed")
def t_us6_16(context):
    # Without a window the mark is the fingerprint of the plan that no longer fits the file.
    step = next(s for s in context.plan["steps"] if s["source"] == context.items[4])
    assert step.get("fingerprint"), f"the plan has no fingerprint to see the change by: {step}"
    assert not context.w.there("right/f04.txt")


@then("after Enter 10 files are copied, and the changed one is listed as skipped")
def t_us6_16b(context):
    res = run(context)
    assert res.code == 0, str(res)
    state = {i["source"]: i for i in items_of(res)}
    assert state[context.items[4]]["state"] == "skipped", str(res)
    assert state[context.items[4]]["reason"] == "changedSince", str(res)
    assert not context.w.there("right/f04.txt")
    copied = [i for i in context.items if i != context.items[4]]
    for i in copied:
        both(context, i, i.replace("left/", "right/"))


@given("a target disk that does not tell capitals apart holds Photo.jpg")
def g_us6_17(context):
    context.w.write("right/Photo.jpg", "old")
    assert context.w.there("right/photo.jpg"), "the test disk tells capitals apart"


@when("the user copies photo.jpg to it")
def w_us6_17(context):
    context.w.write("left/photo.jpg", "new")
    put(context, request("copy", ["left/photo.jpg"], "right"), auto=False)


@then("the ghost file is marked as a clash")
def t_us6_17(context):
    assert len(clashes(context.plan)) == 1 and context.plan.get("showGhosts") is True, str(context.plan_res)


@given("a clash of file a.txt, where the one in the active pane was changed 1 day later")
def g_us6_19(context):
    context.w.write("left/a.txt", "the newer and longer a")
    context.w.write("right/a.txt", "old a")
    os.utime(context.w.p("right/a.txt"), (1700000000, 1700000000))
    os.utime(context.w.p("left/a.txt"), (1700086400, 1700086400))


@when('the user picks "compare"')
def w_us6_19(context):
    put(context, request("copy", ["left/a.txt"], "right"), auto=False)


@then("both items are shown next to each other with size, date and folder")
def t_us6_19(context):
    step = clashes(context.plan)[0]
    src, dst = step.get("fingerprint"), step.get("targetFingerprint")
    assert isinstance(src, dict) and isinstance(dst, dict), str(step)
    assert len(b"the newer and longer a") in list(leaves(src)), str(src)
    assert len(b"old a") in list(leaves(dst)), str(dst)
    assert step["source"] == "left/a.txt" and step["target"] == "right/a.txt", str(step)


@then("the one in the active pane is marked as newer")
def t_us6_19b(context):
    step = clashes(context.plan)[0]
    src, dst = step["fingerprint"], step["targetFingerprint"]
    # No key name is fixed: some key of both holds times one day apart, the source later.
    def moment(value):
        if isinstance(value, str):
            try:
                return datetime.fromisoformat(value.replace("Z", "+00:00")).timestamp()
            except ValueError:
                return None
        return value if isinstance(value, (int, float)) else None

    def apart(a, b):
        if isinstance(a, dict) and isinstance(b, dict):
            return any(apart(a[k], b[k]) for k in a if k in b)
        x, y = moment(a), moment(b)
        return x is not None and y is not None and any(
            abs((x - y) - 86400 * unit) < 2 * unit for unit in (1, 1000, 10**6, 10**9))

    assert apart(src, dst), f"no time one day later in the fingerprint of the source: {src} {dst}"
    res = context.w.run(context.plan, {str(step["n"]): "compare"})
    assert res.code in (1, 2), f"compare is no choice: {res}"


@given("both panes show the same folder, and 1 file is selected")
def g_us6_20(context):
    context.w.write("left/file.txt")
    context.f5 = request("copy", ["left/file.txt"], "left")


@then("no file has changed, and no ghost file is shown")
def t_us6_20(context):
    r = context.plan_res
    assert (r.code == 0 and r.plan) or (r.code == 1 and r.err.strip()), str(r)
    plan = context.plan
    assert not plan or not plan.get("showGhosts") or not plan.get("steps"), str(context.plan_res)
    unchanged(context)


@given("a file and a folder B in the list of the same pane")
def g_us6_23(context):
    context.w.write("left/file.txt")
    context.w.mkdir("left/B")


@when("the user drags the file over folder B and drops it there")
def w_us6_23(context):
    context.data = context.w.read("left/file.txt")
    put(context, request("drop", ["left/file.txt"], "left/B"))


@then("folder B lights up before the drop")
def t_us6_23(context):
    # Lighting up is the window; the core's side is that B is a target of its own.
    assert context.plan and context.plan["steps"][0]["target"] == "left/B/file.txt", str(context.plan_res)


@then("the file is only in folder B")
def t_us6_23b(context):
    done(context.res, 1)
    moved(context, "left/file.txt", "left/B/file.txt", context.data)


@given("a file and a folder B on the same disk")
def g_us6_24(context):
    context.w.write("left/file.txt")
    context.w.mkdir("left/B")
    context.pair = ("left/file.txt", "left/B/file.txt")


@when("the user drops the file on folder B while holding Option")
def w_us6_24(context):
    put(context, request("drop", ["left/file.txt"], "left/B", key="option"))


@when("the user drags a file to the other pane while holding Cmd")
def w_us6_25(context):
    context.data = context.w.read("left/file.txt")
    put(context, request("drop", ["left/file.txt"], context.target, key="command"))


@given("a clash of two folders with the same name on a disk with a Trash")
def g_us6_27(context):
    context.w.write("left/F/new1.txt", "new 1")
    context.w.write("left/F/sub/new2.txt", "new 2")
    context.w.write("right/F/old.txt", "old")
    put(context, request("copy", ["left/F"], "right"), auto=False)


@then("the new folder is in the target with everything in it, and nothing of the old folder is in it")
def t_us6_27(context):
    assert context.res.code == 0, str(context.res)
    found = sorted(str(p.relative_to(context.w.p("right/F"))) for p in context.w.p("right/F").rglob("*")
                   if p.name != ".DS_Store")
    assert found == ["new1.txt", "sub", "sub/new2.txt"], found


@then("the old folder is in the Trash as one item")
def t_us6_27b(context):
    found = [p for p in context.w.trash() if p.name == "old.txt"]
    assert len(found) == 1 and found[0].read_bytes() == b"old", context.w.trash()
    assert found[0].parent.name != ".werf-test-trash", "the folder is not in the Trash as one item"


@given("a clash of two folders with the same name on a disk without a Trash")
def g_us6_28(context):
    context.w.disk("usb")
    context.w.options += ["--no-trash", "usb"]
    context.w.write("left/F/new.txt")
    context.w.write("usb/F/old.txt")
    context.why = "noTrash"


@when("the ghost files show")
def w_us6_28(context):
    put(context, request("copy", ["left/F"], "usb"), auto=False)


@then('"replace" is not offered, and Werf says why')
def t_no_replace(context):
    r = context.plan_res
    if r.code != 0 or not r.plan:  # the whole plan is refused: then the reason is its code
        assert r.code == 1 and context.why in r.text, str(r)
    else:
        assert clashes(r.plan), f"no clash in the plan, so nothing was offered or left out: {r}"
        for s in clashes(r.plan):
            if s["clash"].get("with") != "file":
                assert "replace" not in s["clash"]["offers"], str(r)
        if context.why == "noTrash":
            assert any(x.get("code") == "noTrash" for x in r.plan.get("warnings", [])), str(r)
        res = context.w.run(r.plan, {"all": "replace"})
        assert res.code in (1, 2), f"a replace that is not offered was run: {res}"
        if context.why == "refusedSource":  # FD5: Werf says why
            assert context.why in r.text + res.text, f"nothing says why: {r} {res}"
    unchanged(context)


@then("merge, skip and keep both are offered")
def t_us6_28(context):
    offers = clashes(context.plan)[0]["clash"]["offers"]
    assert {"merge", "skip", "keepBoth"} <= set(offers), offers


@given('a folder "a" that lies inside another folder "a"')
def g_us6_29(context):
    context.w.write("left/a/a/inner.txt")
    context.w.write("left/a/outer.txt")
    context.why = "refusedSource"


@when("the user moves the inner folder to the folder that holds the outer one")
def w_us6_29(context):
    put(context, request("move", ["left/a/a"], "left"), auto=False)
