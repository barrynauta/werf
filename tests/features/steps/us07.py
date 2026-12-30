import os
import time

from behave import given, when, then

from helpers import (MB, big_file, choose, clashes, copy_setup, find_stop, hold_copy, items_of,
                     no_temps, nth_call, old_names, plan_ok, request, strings_of, trace_of, unchanged)
from sweep import DISKS, sweep
from werf import TAG_ATTR, content, get_xattr, set_tag, sha


def item(res, source):
    found = [i for i in items_of(res) if i.get("source") == source]
    assert found, f"{source} is not in the result: {res}"
    return found[0]


def last_result(session, got):
    found = [x for x in got if x.get("type") == "result"]
    assert found, f"no result: {session.text()[-2000:]}"
    return found[-1]


@given("a plan that copies a file of 100 MB to another disk")
def g1(context):
    context.w.disk("usb", size=200)

    def setup(w):
        big_file(w, "left/big.bin", 100)
        w.mkdir("usb")
        return request("copy", ["left/big.bin"], "usb")
    context.copy_n = nth_call(trace_of(context, setup), "copy", 1)
    context.plan = plan_ok(context.w, setup(context.w))
    context.hash = sha(context.w.p("left/big.bin"))


@when("`run` is killed after 50 MB with `--stop-after`")
def w1(context):
    res = context.w.run(context.plan, stop=f"{context.copy_n}+{50 * MB}")
    assert res.killed, str(res)


@then("the source has the same content as before")
def t1(context):
    assert sha(context.w.p("left/big.bin")) == context.hash


@then("no file with the final name is in the target")
def t1b(context):
    assert not context.w.there("usb/big.bin")


@given("a run that was killed halfway through a copy")
def g2(context):
    context.w.disk("usb")
    setup = copy_setup(1)
    n = nth_call(trace_of(context, setup), "copy", 1)
    context.plan = plan_ok(context.w, setup(context.w))
    res = context.w.run(context.plan, stop=f"{n}+{2 * MB}")
    assert res.killed, str(res)
    assert context.w.temp_names(), "no temporary file halfway through the copy"


@when("`recover --json` runs")
def w2(context):
    context.res = context.w.recover()


@then("the temporary file is gone from the target")
def t2(context):
    no_temps(context.w)
    assert not context.w.there("usb/in/f0.bin")


@then("the output names the item as not finished, and the exit code is 0")
def t2b(context):
    assert context.res.code == 0, str(context.res)
    found = item(context.res, "left/f0.bin")
    assert found["state"] == "interrupted" and found.get("found") == "cleaned", str(context.res)


@given("plans for a copy, a move, a replace, a merge and an undo, on APFS, on exFAT and on a disk set with `--no-safe-rename`")
def g3(context):
    context.kinds = ["copy", "move", "replace", "merge", "undo"]


@when("each plan is run once per step and killed after that step, and once more killed halfway through a file that is copied, each time followed by `recover`")
def w3(context):
    context.faults, context.points = sweep(context.w, context.kinds)
    same = [f"same-{k}" for k in context.kinds if k in ("move", "replace", "merge")]
    if "copy" in context.kinds or "move" in context.kinds:  # also on one disk, where nothing is copied
        same = sorted(set(same) | {"same-move", "same-replace", "same-merge"})
    if same:
        faults, points = sweep(context.w, same, {"apfs": DISKS["apfs"]})
        context.faults, context.points = context.faults + faults, context.points + points


@then("every file of the start is present with its content, at its old place, its new place or in the Trash, and no final name holds a part of a file. On a disk without a Trash only two files may be gone: the old item of a replace, once the new one is complete under the final name, and a copy that the undo deletes while its original is present")
def t3(context):
    bad = [f for f in context.faults if not f.startswith("temp:")]
    assert context.points > 0 and not bad, f"{len(bad)} faults at {context.points} points:\n" + "\n".join(bad[:25])


@then("no temporary file of Werf is left")
def t_no_temp(context):
    if getattr(context, "faults", None) is not None:
        bad = [f for f in context.faults if f.startswith("temp:")]
        assert not bad, "\n".join(bad[:25])
    else:
        no_temps(context.w)


@given("a run of 5 files of which 2 are done and the third is being copied")
def g4(context):
    context.w.disk("usb")
    hold_copy(context, copy_setup(5), nth=3)


@when("the user cancels the run")
def w4(context):
    found, got = context.session.command({"do": "cancel"})
    assert found, f"no result after cancel: {context.session.text()[-2000:]}"
    context.result = found


@then("the 2 files are in the target")
def t4(context):
    for i in (0, 1):
        assert context.w.read(f"usb/in/f{i}.bin") == context.w.read(f"left/f{i}.bin")


@then("the third has no file in the target, and its source is unchanged")
def t4b(context):
    assert context.result.get("state") == "cancelled", str(context.result)
    assert not context.w.there("usb/in/f2.bin")
    assert context.w.read("left/f2.bin") == content("left/f2.bin", 4 * MB)
    no_temps(context.w)


@given("a run that copies 3 files, for which the target disk had room at the start")
def g5(context):
    context.w.disk("usb", size=60)
    setup = copy_setup(3, mb=8)
    n = nth_call(trace_of(context, setup), "copy", 2)
    req = setup(context.w)
    context.session = context.w.session()
    plan = context.session.plan(req)
    context.pause_before = n - 1
    context.run_command = {"do": "run", "plan": plan, "pauseAt": str(n - 1)}


@given("1 file is done")
def g5b(context):
    context.session.held(context.run_command)
    assert context.w.read("usb/in/f0.bin") == content("left/f0.bin", 8 * MB)


@when("another program fills the target disk")
def w5(context):
    with open(context.w.p("usb/filler"), "wb", buffering=0) as f:
        for size in (MB, 64 * 1024, 4096):
            try:
                while True:
                    f.write(b"x" * size)
            except OSError:
                pass
    context.session.send({"do": "continue"})
    context.got = context.session.until(("result",), quiet=5)


@then('the second item ends as failed with the reason "disk full", and the run is paused')
def t5(context):
    text = context.session.text()
    assert "diskFull" in text, text[-2000:]
    assert '"paused"' in text, text[-2000:]
    found, _ = context.session.command({"do": "cancel"})
    assert found, f"no result after cancel: {context.session.text()[-2000:]}"
    second = [i for i in found["items"] if i["source"] == "left/f1.bin"]
    assert second and second[0]["state"] == "failed" and second[0]["reason"] == "diskFull", str(found)


@then("the first file is in the target, no temporary file is left, and the 3 source files are unchanged")
def t5b(context):
    assert context.w.read("usb/in/f0.bin") == content("left/f0.bin", 8 * MB)
    assert not context.w.there("usb/in/f1.bin")
    no_temps(context.w)
    for i in range(3):
        assert context.w.read(f"left/f{i}.bin") == content(f"left/f{i}.bin", 8 * MB)


@given("a target folder in which the user may not write")
def g6(context):
    context.w.write("left/file.txt", "source")
    context.w.mkdir("locked")
    os.chmod(context.w.p("locked"), 0o500)


@when("`run --json` runs a move of 1 file to it")
def w6(context):
    r = context.w.plan(request("move", ["left/file.txt"], "locked"))
    assert r.code == 0 and r.plan, str(r)
    context.res = context.w.run(r.plan)


@then("the item ends as failed with the reason no access, and the exit code is 1")
def t6(context):
    assert context.res.code == 1, str(context.res)
    found = item(context.res, "left/file.txt")
    assert found["state"] == "failed" and found["reason"] == "noAccess", str(context.res)


@then("the source file is unchanged")
def t6b(context):
    assert context.w.read("left/file.txt") == b"source"


@given("another program makes a file with the final name after the plan was accepted")
def g7(context):
    context.w.write("left/a.txt", "mine")
    context.w.mkdir("right")
    context.session = context.w.session()
    plan = context.session.plan(request("copy", ["left/a.txt"], "right"))
    context.session.held({"do": "run", "plan": plan, "pauseAt": "0"})
    context.w.write("right/a.txt", "of the other program")


@when("the queue reaches that item")
def w7(context):
    found, got = context.session.command({"do": "continue"})
    assert found, f"no result: {context.session.text()[-2000:]}"
    context.result = found


@then("the item is skipped and listed")
def t7(context):
    assert [i["state"] for i in context.result["items"]] == ["skipped"], str(context.result)


@then("the file of the other program is unchanged")
def t7b(context):
    assert context.w.read("right/a.txt") == b"of the other program"
    assert context.w.read("left/a.txt") == b"mine"
    no_temps(context.w)


@given("a folder with 100 files moves to another disk, and all files are copied but not yet deleted")
def g8(context):
    context.w.disk("usb")

    def setup(w):
        for i in range(100):
            w.write(f"left/d/f{i:03}.txt", size=1000)
        w.mkdir("usb")
        return request("move", ["left/d"], "usb")
    calls = trace_of(context, setup)
    n = nth_call(calls, "delete", 1)
    first = next(c for c in calls if c["n"] == n).get("path", "")
    context.changed = "left/d/f050.txt" if not first.endswith("f050.txt") else "left/d/f051.txt"
    req = setup(context.w)
    context.session = context.w.session()
    plan = context.session.plan(req)
    context.session.held({"do": "run", "plan": plan, "pauseAt": str(n - 1)})
    assert context.w.there("usb/d/f099.txt") or context.w.temp_names()


@when("another program saves a new version of 1 file in the source folder")
def w8(context):
    context.w.write(context.changed, "a new version")
    found, got = context.session.command({"do": "continue"})
    assert found, f"no result: {context.session.text()[-2000:]}"
    context.result = found


@then("that new version is still in the source folder at the end of the run")
def t8(context):
    assert context.w.read(context.changed) == b"a new version"


@then("the item ends as failed with the reason that the source changed")
def t8b(context):
    (found,) = context.result["items"]
    assert found["state"] == "failed" and found["reason"] == "changedSince", str(context.result)


@given('a merge by move of a folder with 10 files, of which 3 have the choice "skip"')
def g9(context):
    for i in range(10):
        context.w.write(f"left/d/f{i}.txt", f"new {i}")
    for i in range(3):
        context.w.write(f"right/d/f{i}.txt", f"old {i}")
    r = context.w.plan(request("move", ["left/d"], "right"))
    assert r.code == 0 and r.plan, str(r)
    context.plan, context.choices = r.plan, choose(r.plan, "skip")


@then("the source folder still has exactly those 3 files")
def t9(context):
    assert context.res.code == 0, str(context.res)
    left = sorted(p.name for p in context.w.p("left/d").iterdir() if p.name != ".DS_Store")
    assert left == ["f0.txt", "f1.txt", "f2.txt"], left
    for i in range(3, 10):
        assert context.w.read(f"right/d/f{i}.txt") == f"new {i}".encode(), f"f{i}.txt did not arrive complete"


def replace_without_trash(context):
    context.w.disk("usb")
    context.w.options += ["--no-trash", "usb"]

    def setup(w):
        w.write("left/a.txt", size=4 * MB)
        w.write("usb/a.txt", "the old item")
        return request("copy", ["left/a.txt"], "usb")
    find_stop(context, setup, lambda w: old_names(w, "usb/") and not w.there("usb/a.txt"))


@given("a replace on a disk without a Trash, killed when the old item has its second temporary name")
def g10(context):
    replace_without_trash(context)


@given("another program then makes a file with the final name")
def g10b(context):
    context.w.write("usb/a.txt", "of the other program")


@then("the old item and the file of the other program are both still on the disk")
def t10(context):
    assert context.w.read("usb/a.txt") == b"of the other program"
    kept = [k for k, v in context.w.snapshot().items()
            if v[0] == "file" and context.w.read(k) == b"the old item"]
    assert kept, "the old item is gone"
    context.kept = kept


@then("the output names both with their place")
def t10b(context):
    strings = strings_of(context.res)
    for places in (["usb/a.txt"], context.kept):
        assert any(k in s for k in places for s in strings), f"{places} not named: {context.res}"


@given("a plan with a target outside the folder of `--root`")
def g11(context):
    context.w.write("left/a.txt")
    context.w.mkdir("right")
    plan = plan_ok(context.w, request("copy", ["left/a.txt"], "right"))
    plan["steps"][0]["target"] = "../outside/a.txt"
    context.plan = plan


@when("`run` starts")
def w11(context):
    context.before = context.w.user_snapshot()
    context.res = context.w.run(context.plan)


@then("the exit code is 1, and no file has changed")
def t11(context):
    assert context.res.code == 1, str(context.res)
    unchanged(context)
    assert not list(context.w.outside.iterdir())


@given("the source folder holds a link to a folder outside it")
def g12(context):
    context.w.disk("usb")
    context.w.write("other/keep.txt", "keep")
    context.w.write("left/d/x.txt")
    os.symlink("../../other", context.w.p("left/d/link"))


@when("the folder is moved to another disk")
def w12(context):
    context.res = context.w.run(plan_ok(context.w, request("move", ["left/d"], "usb")))


@then("the link is moved as a link, and the folder it points to is unchanged")
def t12(context):
    assert context.res.code == 0, str(context.res)
    link = context.w.p("usb/d/link")
    assert link.is_symlink() and os.readlink(link) == "../../other"
    assert not context.w.there("left/d")
    assert [p.name for p in context.w.p("other").iterdir()] == ["keep.txt"]
    assert context.w.read("other/keep.txt") == b"keep"


@given("a plan of 2,000 files of 1 KB")
def g13(context):
    items = []
    for i in range(2000):
        context.w.write(f"left/f{i:04}", size=1024)
        items.append(f"left/f{i:04}")
    context.w.mkdir("right")
    context.plan = plan_ok(context.w, request("copy", items, "right"))
    context.choices = None


@then("2,000 files are in the target with the content of their source")
def t13(context):
    assert context.res.code == 0, str(context.res)[-2000:]
    for i in range(2000):
        assert context.w.read(f"right/f{i:04}") == context.w.read(f"left/f{i:04}")


@given("an accepted plan that replaces a.txt in the target")
def g16(context):
    context.w.write("left/a.txt", "source")
    context.w.write("right/a.txt", "old")
    context.session = context.w.session()
    plan = context.session.plan(request("copy", ["left/a.txt"], "right"))
    context.session.held({"do": "run", "plan": plan, "choices": choose(plan, "replace"), "pauseAt": "0"})


@given("another program then saves a new version of that a.txt")
def g16b(context):
    context.w.write("right/a.txt", "a newer version of the old one")


@then("the new version in the target and the source file are both unchanged")
def t16(context):
    assert context.w.read("right/a.txt") == b"a newer version of the old one"
    assert context.w.read("left/a.txt") == b"source"
    no_temps(context.w)


@given("one plan that replaces a file by itself, where the target folder is reached through a link, and one that moves a folder into its own subfolder")
def g17(context):
    context.w.write("left/a.txt", "itself")
    context.w.write("left/d/sub/x.txt")
    os.symlink("left", context.w.p("link"))
    context.requests = [request("copy", ["left/a.txt"], "link"),
                        request("move", ["left/d"], "left/d/sub")]


@when("`run` starts with each plan")
def w17(context):
    context.before = context.w.user_snapshot()
    context.codes = []
    for req in context.requests:
        r = context.w.plan(req)
        if r.code == 0 and r.plan:
            r = context.w.run(r.plan, {"all": "replace"})
        context.codes.append((r.code, str(r), "refusedSource" in r.text))


@then("the exit code is 1 each time, and no file has changed")
def t17(context):
    assert [c[0] for c in context.codes] == [1, 1], context.codes
    assert all(c[2] for c in context.codes), f"refusedSource is not named: {context.codes}"
    unchanged(context)


@given("a file with a modification date of last year, a Finder tag and rights for the user only")
def g18(context):
    context.w.disk("usb")
    path = context.w.write("left/a.txt", "tagged")
    set_tag(path)
    os.chmod(path, 0o600)
    os.utime(path, (1735689600, 1735689600))
    context.tag = get_xattr(path, TAG_ATTR)


@when("it is copied to another APFS disk")
def w18(context):
    context.res = context.w.run(plan_ok(context.w, request("copy", ["left/a.txt"], "usb")))


@then("the copy has the same content, modification date, tag and rights")
def t18(context):
    assert context.res.code == 0, str(context.res)
    path = context.w.p("usb/a.txt")
    assert path.read_bytes() == b"tagged"
    assert abs(path.stat().st_mtime - 1735689600) < 1
    assert get_xattr(path, TAG_ATTR) == context.tag
    assert path.stat().st_mode & 0o777 == 0o600


@given("a file with a Finder tag, and the storage in memory set as a disk that cannot keep tags")
def g19(context):
    # The storage in memory has no door in werfcore-test; the same core rule is reached
    # with --cannot-keep on a real disk (see COVERAGE.md).
    context.w.disk("usb")
    context.w.options += ["--cannot-keep", "tags", "usb"]
    set_tag(context.w.write("left/a.txt", "tagged"))


@when("the file is copied to it")
def w19(context):
    context.res = context.w.run(plan_ok(context.w, request("copy", ["left/a.txt"], "usb")))


@then("the content is complete, and the result of the run names the file and says that its tag was not kept")
def t19(context):
    assert context.res.code == 0, str(context.res)
    assert context.w.read("usb/a.txt") == b"tagged"
    found = item(context.res, "left/a.txt")
    assert found["state"] == "done" and "tag" in str(found["notKept"]).lower(), str(context.res)


@given("a replace on a disk without a Trash that is mounted inside the test folder, killed when the old item has its second temporary name")
def g20(context):
    replace_without_trash(context)
    context.new = content("left/a.txt", 4 * MB)


@given("`recover` ran once while that disk was not mounted")
def g20b(context):
    assert context.w.detach("usb"), "could not detach the disk"
    context.first = context.w.recover()


@when("the disk is mounted again and `recover --json` runs")
def w20(context):
    context.w.attach("usb")
    context.res = context.w.recover()


@then("the final name holds the complete old or the complete new item")
def t20(context):
    assert context.w.there("usb/a.txt"), str(context.res)
    assert context.w.read("usb/a.txt") in (b"the old item", context.new)


@then("no temporary file of Werf is left on that disk")
def t20b(context):
    no_temps(context.w)


def state_of(w):
    out = set()
    for rel, v in w.snapshot().items():
        if v[0] == "file":
            out.add(("trash" if ".werf-test-trash" in rel else rel, v[1]))
    return out


@given("a run that was killed after the old item went to the Trash, and a `recover` that was killed after its first call")
def g21(context):
    w = context.w
    w.disk("usb")

    def setup(w):
        w.write("left/a.txt", size=4 * MB)
        w.write("usb/a.txt", "the old item")
        return request("copy", ["left/a.txt"], "usb")
    n = find_stop(context, setup,
                  lambda w: b"the old item" in w.trash_files("usb") and not w.there("usb/a.txt"))
    res = w.recover()
    assert res.code in (0, 1), str(res)
    context.reference = state_of(w)
    w.clear()
    plan = plan_ok(w, setup(w))
    assert w.run(plan, choose(plan, "replace"), stop=n).killed
    first = w.recover(stop=1)
    assert first.killed, f"recover was not killed after its first call: {first}"


@when("`recover --json` runs again")
def w21(context):
    context.res = context.w.recover()


@then("the files are the same as after a recovery that was not killed")
def t21(context):
    assert state_of(context.w) == context.reference, f"{state_of(context.w)} != {context.reference}"


@given("a file with a Finder tag and a link, and a target disk set with `--cannot-keep tags` and `--cannot-keep links`")
def g22(context):
    context.w.disk("usb")
    context.w.options += ["--cannot-keep", "tags", "usb", "--cannot-keep", "links", "usb"]
    set_tag(context.w.write("left/a.txt", "tagged"))
    context.w.write("left/pointed.txt")
    os.symlink("pointed.txt", context.w.p("left/l"))


@when("both are moved to that disk")
def w22(context):
    context.res = context.w.run(plan_ok(context.w, request("move", ["left/a.txt", "left/l"], "usb")))


@then("the file is only on the target, and the result says that its tag was not kept")
def t22(context):
    assert not context.w.there("left/a.txt") and context.w.read("usb/a.txt") == b"tagged"
    assert "tag" in str(item(context.res, "left/a.txt")["notKept"]).lower(), str(context.res)


@then("the link is still at its old place and ends as failed with the reason cannot keep")
def t22b(context):
    assert context.res.code == 1, str(context.res)
    assert os.readlink(context.w.p("left/l")) == "pointed.txt"
    assert not context.w.there("usb/l")
    found = item(context.res, "left/l")
    assert found["state"] == "failed" and found["reason"] == "cannotKeep", str(context.res)
