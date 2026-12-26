import os

from behave import given, when, then

from helpers import act, attempt, clashes, done, plan_ok, request, run, unchanged
from werf import get_xattr, run_quiet

QUARANTINE = "com.apple.quarantine"


def names(w, folder):
    return sorted(p.name for p in w.p(folder).iterdir() if p.name != ".DS_Store" and p.name != ".werf-test-trash")


def pane(context):
    context.w.mkdir("pane")


# ---- US-10 ---------------------------------------------------------------------
@given("a file in Finder on the same disk as the folder of the active pane")
def g3(context):
    pane(context)
    context.w.write("finder/x.txt", "x")


@when("the user drags it into that pane")
def w3(context):
    act(context, request("drop", ["finder/x.txt"], "pane", source="finder"))


@then("the file is in the folder of the pane and no longer in the first one")
def t3(context):
    done(context.res, 1)
    assert context.w.read("pane/x.txt") == b"x" and not context.w.there("finder/x.txt")


@given("a file that an application other than Finder offers, on the same disk as the folder of the pane")
def g4(context):
    pane(context)
    context.w.write("app/x.txt", "x")


@when("the user drags it into the pane")
def w4(context):
    act(context, request("drop", ["app/x.txt"], "pane", source="other"))


@then("a copy is in the folder of the pane")
def t4(context):
    done(context.res, 1)
    assert context.w.read("pane/x.txt") == b"x"


@then("the original is still in its place")
def t4b(context):
    assert context.w.read("app/x.txt") == b"x"


@given("a file from Finder whose name is already in the folder of the pane")
def g10(context):
    context.w.write("finder/x.txt", "new")
    context.w.write("pane/x.txt", "old")


@when("the user drops it in the pane")
def w10(context):
    act(context, request("drop", ["finder/x.txt"], "pane", source="finder"))


@then("a ghost file with the clash is shown, and no file has changed on disk")
def t10(context):
    assert context.plan and context.plan.get("showGhosts") is True and len(clashes(context.plan)) == 1
    unchanged(context)


@given("a browser offers a file that gets the download mark of macOS")
def g12(context):
    pane(context)
    path = context.w.write("downloaded/x.bin")
    run_quiet(["xattr", "-w", QUARANTINE, "0083;6942a000;Chrome;", str(path)])
    context.mark = get_xattr(path, QUARANTINE)


@when("the user drops it in a pane")
def w12(context):
    act(context, request("drop", ["downloaded/x.bin"], "pane", source="other"))


@then("the file in the folder has the download mark")
def t12(context):
    done(context.res, 1)
    assert get_xattr(context.w.p("pane/x.bin"), QUARANTINE) is not None, "no download mark"


@given("the user copied a file in Finder with Cmd-C")
def g14(context):
    pane(context)
    context.w.write("finder/x.txt", "x")


@when("the user presses Cmd-V in a pane")
def w14(context):
    context.pair = ("finder/x.txt", "pane/x.txt")
    act(context, request("paste", ["finder/x.txt"], "pane", source="finder"))


# "the file is in both folders" is defined with the steps of US-1.


# ---- US-13 ----------------------------------------------------------------------
@given("a folder without an item named as a new folder would be")
def g1(context):
    context.w.mkdir("d")


@when('the user picks "New Folder" in the right-click menu of the empty space')
def w1(context):
    context.res = context.w.run(plan_ok(context.w, request("makeFolder", to="d")))


@then("a new folder is in the list, and its name is ready to be typed")
def t1(context):
    (item,) = done(context.res, 1)
    (name,) = names(context.w, "d")
    assert context.w.p("d/" + name).is_dir() and item["target"] == "d/" + name, str(context.res)


@given("a folder that already has an item with the name of a new text file")
def g2(context):
    context.w.mkdir("probe", "d")
    done(context.w.run(plan_ok(context.w, request("makeFile", to="probe"))), 1)
    (context.default,) = names(context.w, "probe")
    context.w.write("d/" + context.default, "the first item")


@when('the user picks "New Text File"')
def w2(context):
    context.res = context.w.run(plan_ok(context.w, request("makeFile", to="d")))


@then("a new empty file with a free name is there, and the first item is unchanged")
def t2(context):
    done(context.res, 1)
    assert context.w.read("d/" + context.default) == b"the first item"
    (new,) = [n for n in names(context.w, "d") if n != context.default]
    assert context.w.read("d/" + new) == b""


@given("the files a.txt and b.txt in one folder")
def g7(context):
    context.w.write("d/a.txt", "a")
    context.w.write("d/b.txt", "b")


@when("the user renames a.txt to b.txt")
def w7(context):
    context.before = context.w.user_snapshot()
    context.reason = "nameClash"
    context.outcome = attempt(context.w, request("rename", ["d/a.txt"], name="b.txt"))


@then("Werf refuses it with the reason")
def t7(context):
    code, text, r = context.outcome
    assert code == 1 and context.reason in text, str(r)


@then("both files have their old name and content")
def t7b(context):
    unchanged(context)


@given("a selected file a.txt")
def g8(context):
    context.w.write("d/a.txt", "the content")


@when('the user picks "Duplicate"')
def w8(context):
    act(context, request("duplicate", ["d/a.txt"]))


@then("the folder has a.txt and a copy with a free name and the same content")
def t8(context):
    done(context.res, 1)
    found = names(context.w, "d")
    assert len(found) == 2 and "a.txt" in found, found
    assert all(context.w.read("d/" + n) == b"the content" for n in found)


@given("a folder in which the user may not write")
def g10_13(context):
    context.w.mkdir("locked")
    os.chmod(context.w.p("locked"), 0o500)


@when('the user picks "New Folder"')
def w10_13(context):
    context.before = context.w.user_snapshot()
    context.outcome = attempt(context.w, request("makeFolder", to="locked"))


@then("Werf says why it cannot, and the folder is unchanged")
def t10_13(context):
    code, text, r = context.outcome
    assert code == 1 and "noAccess" in text, str(r)
    unchanged(context)


@given('the user picked "Cut" for a file')
def g12_13(context):
    context.w.write("one/x.txt", "x")
    context.w.mkdir("two")


@when('the user picks "Paste" in another folder on the same disk')
def w12_13(context):
    act(context, request("paste", ["one/x.txt"], "two", cut=True))


@then("the file is only in the second folder")
def t12_13(context):
    done(context.res, 1)
    assert context.w.read("two/x.txt") == b"x" and not context.w.there("one/x.txt")


@given('the user picked "Cut" for a file and never pasted it')
def g13(context):
    context.w.write("one/x.txt", "x")
    context.session = context.w.session()


@when("the user quits Werf")
def w13(context):
    context.code, _ = context.session.close()


@then("the file is still in its folder")
def t13(context):
    assert context.code == 0 and context.w.read("one/x.txt") == b"x"


@given("a file whose name is being typed")
def g14_13(context):
    context.w.write("d/a.txt", "a")


@when('the user types a name with a "/" and presses Enter')
def w14_13(context):
    context.before = context.w.user_snapshot()
    context.reason = "nameInvalid"
    context.outcome = attempt(context.w, request("rename", ["d/a.txt"], name="x/y.txt"))


@then("the file has its old name and place")
def t14_13(context):
    unchanged(context)


@given('the user picked "Copy" for a file')
def g18(context):
    context.w.write("one/x.txt", "x")
    context.w.mkdir("two")


@when('the user picks "Paste" in another folder')
def w18(context):
    act(context, request("paste", ["one/x.txt"], "two"))


@then("the file is in both folders with the same content")
def t18(context):
    done(context.res, 1)
    assert context.w.read("one/x.txt") == context.w.read("two/x.txt") == b"x"
