"""Run 2: decision D22 and its criteria (core, through the CLI)."""
import os
import re

from behave import given, when, then

from helpers import TODAY, choose, do, plan_ok, request
from werf import TAG_ATTR, dicts, get_xattr, leaves, set_tag

LAST_YEAR = 1735689600  # 2025-01-01T00:00:00Z
ISO_TODAY = re.compile(r"^2026-12-23T1[23]:\d\d")


def old_folder(w, rel):
    """Tag and date a folder; call after its content is written."""
    path = w.p(rel)
    set_tag(path)
    os.utime(path, (LAST_YEAR, LAST_YEAR))
    tag = get_xattr(path, TAG_ATTR)
    assert tag, f"the harness could not tag {rel}"
    return tag


def session_run(context, req):
    s = context.session or context.w.session(now=TODAY)
    context.session = s
    plan = s.plan(req)
    found, _ = s.run(plan, choose(plan, "replace") or None)
    assert found and found.get("state") == "finished", s.text()[-2000:]


def assert_restored(w, rel, tag):
    path = w.p(rel)
    assert path.is_dir(), f"{rel} is not back"
    assert get_xattr(path, TAG_ATTR) == tag, f"tag of {rel}: {get_xattr(path, TAG_ATTR)}"
    assert abs(path.stat().st_mtime - LAST_YEAR) < 1, f"date of {rel}: {path.stat().st_mtime}"


# ---- US-7/AC23 --------------------------------------------------------------
@given("a file without a tag, and a disk that cannot keep rights")
def g_no_tag(context):
    context.w.disk("usb")
    context.w.options += ["--cannot-keep", "rights", "usb"]
    os.chmod(context.w.write("left/a.txt", "plain"), 0o600)


@when("the user copies the file to that disk")
def w_copy(context):
    plan = plan_ok(context.w, request("copy", ["left/a.txt"], "usb"))
    context.res = context.w.run(plan)


@then("the copy has the same content, and nothing is named as lost")
def t_nothing_lost(context):
    assert context.res.code == 0 and context.res.result, str(context.res)
    assert context.w.read("usb/a.txt") == b"plain"
    items = context.res.result["items"]
    assert items and all(i["state"] == "done" and not i["notKept"] for i in items), str(context.res)


# ---- US-9/AC21 --------------------------------------------------------------
@given("the user merged a folder into another one by a move, and the folder that went had a Finder tag "
       "and a modification date of last year")
def g_merged(context):
    context.w.write("left/d/mine.txt", "mine")
    context.w.write("right/d/theirs.txt", "theirs")
    context.dir_tags = {"left/d": old_folder(context.w, "left/d")}
    session_run(context, request("move", ["left/d"], "right"))
    assert not context.w.there("left/d"), "the merge left the folder that went"


@then("the folder is back with its files, its tag and its modification date")
def t_restored(context):
    assert context.w.read("left/d/mine.txt") == b"mine"
    assert context.w.read("right/d/theirs.txt") == b"theirs"
    assert not context.w.there("right/d/mine.txt")
    assert_restored(context.w, "left/d", context.dir_tags["left/d"])


@given("a merge by a move removed a tagged folder of last year that held another one")
def g_merged_nested(context):
    context.w.write("left/d/sub/mine.txt", "mine")
    context.w.write("right/d/sub/theirs.txt", "theirs")
    context.dir_tags = {rel: old_folder(context.w, rel) for rel in ("left/d/sub", "left/d")}
    session_run(context, request("move", ["left/d"], "right"))
    assert not context.w.there("left/d"), "the merge left the folder that went"


@then("both removed folders are back with their tags and modification dates")
def t_restored_nested(context):
    assert context.w.read("left/d/sub/mine.txt") == b"mine"
    for rel, tag in context.dir_tags.items():
        assert_restored(context.w, rel, tag)
    assert context.w.read("right/d/sub/theirs.txt") == b"theirs"
    assert not context.w.there("right/d/sub/mine.txt")


# ---- US-9/AC22 --------------------------------------------------------------
@given("the user moved a file and pressed Cmd-Z")
def g_moved_undone(context):
    context.w.write("left/a.txt", "the file")
    context.w.mkdir("right")
    session_run(context, request("move", ["left/a.txt"], "right"))
    found, _ = context.session.command({"do": "undo"})
    assert found and context.w.there("left/a.txt"), context.session.text()[-2000:]


@given("the user copied a file and pressed Cmd-Z")
def g_copied_undone(context):
    context.w.write("left/a.txt", "the file")
    context.w.mkdir("right")
    session_run(context, request("copy", ["left/a.txt"], "right"))
    found, _ = context.session.command({"do": "undo"})
    assert found and not context.w.there("right/a.txt"), context.session.text()[-2000:]


def assert_two_entries(context):
    assert len(context.entries) == 2, context.entries
    for e in context.entries:
        assert any(str(v).endswith("a.txt") for v in leaves(e)), e
        assert any(ISO_TODAY.match(str(v)) for v in leaves(e)), e
    # one of the two is the undo: it says so, or its places or kind differ from those of the first
    first, second = [{k: v for k, v in e.items() if k not in ("id", "time", "changed", "fingerprint")}
                     for e in context.entries]
    assert first != second or any("undo" in str(v).lower() for e in context.entries for v in leaves(e)), \
        f"two entries alike, none is marked as the undo: {context.entries}"


@then("the list has the move and the undo, each with its time")
def t_two(context):
    assert_two_entries(context)


@then("the list has the copy and the undo, each with its time")
def t_two_copy(context):
    assert_two_entries(context)


# ---- D22: the helper file ._name of exFAT ------------------------------------
@given('a tagged file "{path:q}"')
def g_tagged(context, path):
    set_tag(context.w.write(path, "picture"))


@given('a disk "{name:q}" in exFAT')
def g_exfat(context, name):
    context.w.disk(name, fs="ExFAT")


@then('the Trash list names "{name:q}" and no helper file of it')
def t_no_helper(context, name):
    assert context.res.code == 0, str(context.res)
    texts = [str(v) for v in leaves(context.res.lines)]
    assert any(t == name or t.endswith("/" + name) for t in texts), str(context.res)
    assert not any(t.split("/")[-1].startswith("._") for t in texts), str(context.res)
    # the helper is not counted: no size in the list is more than the 7 bytes of the file
    sizes = [v for d in dicts(context.res.lines) for k, v in d.items()
             if any(w in k.lower() for w in ("size", "bytes", "total"))
             and not any(w in k.lower() for w in ("free", "capacity"))
             and isinstance(v, (int, float)) and not isinstance(v, bool)]
    # 5.8 says "sizes" and fixes no field name: the 7 bytes may stand in any number.
    numbers = [v for v in leaves(context.res.lines) if isinstance(v, (int, float)) and not isinstance(v, bool)]
    assert len(b"picture") in numbers and all(v <= len(b"picture") for v in sizes), str(context.res)


@then('no item of the plan or the result is a helper file, and "{path:q}" keeps its tag')
def t_merge_helper(context, path):
    assert context.res.code == 0, str(context.res)
    texts = [str(v) for v in leaves((context.plan["steps"], context.res.result["items"]))]
    texts += [str(v) for s in context.plan["steps"] for v in leaves(s)]
    texts += [str(v) for i in context.res.result["items"] for v in leaves(i)]
    assert not any(t.split("/")[-1].startswith("._") for t in texts), str(context.res)
    assert get_xattr(context.w.p(path), TAG_ATTR), path
    helper = os.path.join(os.path.dirname(path), "._" + os.path.basename(path))
    assert not context.w.there(helper), helper


@when("the Trash is listed")
def w_trash_list(context):
    assert context.res.code == 0, str(context.res)
    context.res = context.w.cli("trash", "list")
