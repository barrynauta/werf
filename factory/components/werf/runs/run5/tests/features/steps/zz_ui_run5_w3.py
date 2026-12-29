"""App steps of US-37: a zip opened like a folder (run 5, writer w3).

The fixtures stand in home/work (the zip, left pane) and home/out (right pane). The Given "the pane shows the
inside of a zip" sets context.zip and context.zip_items; its items are a.txt and b.txt.
"""
import os
import shutil
import subprocess
import time

import macax
import werf
import ui3
import ui4_a
import ui5_w3 as z
from standin import StandIn
from ui import T, eventually
from uisteps import app_step, drag_row

READ_ONLY = "A zip is read only"

PHOTO = ui4_a.png(64, 48, seed=3)


def has_opener(context, names=None, inside=False):
    """context.open_it for "the user opens it"."""
    def go(c):
        z.open_row(c.ui, c.zip.name)
    context.open_it = go


# ---------------------------------------------------------------- AC1 to AC3
@app_step("a folder with Photos.zip in it")
def ac1g(context):
    z.setup(context, [("one.txt", "first"), ("two.txt", "second file"), ("Summer/", None),
                      ("Summer/beach.txt", "sand")])


@app_step("the user double clicks it, or selects it and presses Cmd-Down")
def ac1w(context):
    x = context.ui
    x.click_row("left", "Photos.zip", count=2)
    z.wait_in_zip(x, context.zip)
    x.press(x.get(ident="left:back"))
    z.wait_out_of_zip(x, context.work)
    time.sleep(0.6)
    z.open_row(x, "Photos.zip")


@app_step("the pane shows what is in the zip, with names, sizes and dates, and the path shows Photos.zip as its last part")
def ac1t(context):
    x = context.ui
    z.wait_in_zip(x, context.zip)
    z.wait_rows(x, ["Summer", "one.txt", "two.txt"])
    size = x.part("left", "one.txt", "size")
    assert any(c.isdigit() for c in size), f"size of one.txt: {size!r}"
    changed = x.part("left", "one.txt", "changed")
    assert any(c.isdigit() for c in changed), f"date of one.txt: {changed!r}"

    def last():
        parts = {int(n.ident.rsplit(":", 1)[1]): " ".join(x.texts_of(n)) for n in x.all(prefix="left:path:")}
        return parts and "Photos.zip" in parts[max(parts)]
    eventually(last, "Photos.zip is the last part of the path")


@app_step("the zip has a folder Summer")
def ac2g(context):
    z.setup(context, [("one.txt", "first"), ("Summer/", None), ("Summer/beach.txt", "sand")])
    z.open_inside(context, ["Summer", "one.txt"])


@app_step("the user opens Summer and then goes back")
def ac2w(context):
    x = context.ui
    z.open_row(x, "Summer")
    z.wait_in_zip(x, context.zip, sub="Summer")
    z.wait_rows(x, ["beach.txt"])
    context.saw_summer = True
    x.press(x.get(ident="left:back"))


@app_step("the pane shows Summer, and then the top of the zip again")
def ac2t(context):
    assert context.saw_summer
    z.wait_in_zip(context.ui, context.zip)
    z.wait_rows(context.ui, ["Summer", "one.txt"])


@app_step("the pane shows the top of the zip")
def ac3g(context):
    z.setup(context, [("one.txt", "first"), ("two.txt", "second")])
    z.open_inside(context, ["one.txt", "two.txt"])


@app_step("the user goes one folder up")
def ac3w(context):
    context.ui.key("cmd+up")


@app_step("the pane shows the folder that holds Photos.zip, with the zip selected")
def ac3t(context):
    z.wait_out_of_zip(context.ui, context.work)
    context.ui.wait_selected("left", ["Photos.zip"])


# ---------------------------------------------------------------- AC4: preview
@app_step("a photo in the zip is selected")
def ac4g(context):
    x = context.ui
    z.setup(context, [("beach.png", PHOTO), ("note.txt", "n")])
    z.open_inside(context, ["beach.png", "note.txt"])
    x.click_row("left", "note.txt")
    x.click_row("left", "beach.png")
    x.wait_selected("left", ["beach.png"])


@app_step("the user looks at the preview area, or presses the space bar")
def ac4w(context):
    x = context.ui
    x.key("cmd+shift+p")
    eventually(lambda: ui4_a.pv(x).get("area"), "the preview area is open")
    context.area = ui4_a.wait_pv(x, "beach.png", 8)
    eventually(lambda: ui4_a.pv(x).get("shows") in ("picture", "quickLook"), "the preview shows the picture")
    context.area = ui4_a.pv(x)
    x.key("cmd+shift+p")
    eventually(lambda: not ui4_a.pv(x).get("area"), "the preview area is closed")
    x.click_row("left", "beach.png")
    x.key("space")
    context.quick = ui4_a.wait_pv(x, "beach.png", 8, get=ui4_a.ql)


@app_step("the photo is shown, and the zip has not changed")
def ac4t(context):
    for p in (context.area, context.quick):
        assert p.get("shows") in ("picture", "quickLook"), p
    z.unchanged_zip(context)


# ---------------------------------------------------------------- AC5, AC6: copy out
OUT = [("report.txt", "the report", {"when": (2026, 11, 3, 9, 30, 0)}),
       ("Summer/", None, {"when": (2026, 10, 2, 8, 0, 0)}),
       ("Summer/beach.txt", "sand", {"when": (2026, 10, 1, 14, 20, 0)})]


@app_step("a file and a folder in the zip are selected")
def ac5g(context):
    x = context.ui
    z.setup(context, OUT)
    z.open_inside(context, ["Summer", "report.txt"])
    x.select("left", "Summer", "report.txt")


@app_step("the user copies them to the other pane")
def ac5w(context):
    context.ui.key("f5")


@app_step("both are there with their contents and dates, and the zip has not changed")
def ac5t(context):
    x = context.ui
    out = context.out

    def arrived():
        assert (out / "report.txt").read_text() == "the report"
        assert (out / "Summer/beach.txt").read_text() == "sand"
        for name, when in (("report.txt", (2026, 11, 3, 9, 30, 0)),
                           ("Summer/beach.txt", (2026, 10, 1, 14, 20, 0)),
                           ("Summer", (2026, 10, 2, 8, 0, 0))):
            got = (out / name).stat().st_mtime
            assert abs(got - z.mtime_of(when)) <= 2, f"{name}: date {time.localtime(got)[:6]}, in the zip {when}"
        return True
    eventually(arrived, "both are in the other pane with contents and dates", 8)
    z.unchanged_zip(context)


@app_step("two items were copied out of a zip")
def ac6g(context):
    x = context.ui
    z.setup(context, [("one.txt", "first"), ("two.txt", "second")])
    z.open_inside(context, ["one.txt", "two.txt"])
    x.select("left", "one.txt", "two.txt")
    x.key("f5")
    eventually(lambda: (context.out / "one.txt").read_text() == "first" and
               (context.out / "two.txt").read_text() == "second", "both copies are there", 8)
    time.sleep(0.8)


@app_step("the copies are gone, and the zip has not changed")
def ac6t(context):
    eventually(lambda: not z.everything(context.out), "the other folder is empty again", 8)
    z.unchanged_zip(context)


# ---------------------------------------------------------------- AC7, AC8, AC20, AC28: inside
@app_step("a pane shows the inside of a zip")
@app_step("the pane shows the inside of a zip")
def inside(context):
    x = context.ui
    x.write("home/out/other.txt", "from the other pane")
    z.setup(context, [("a.txt", "alpha"), ("b.txt", "beta")])
    context.zip_items = ["a.txt", "b.txt"]
    z.open_inside(context, context.zip_items)


@app_step("the user opens the right-click menu on an item")
def ac7w(context):
    x = context.ui
    x.click_row("left", "a.txt")
    px, py = z.row_point(x, "left", "a.txt")
    x.front()
    macax.right_click((px, py))
    x.get(ident="context:cmd.copy")


ALLOWED = ("cmd.quickLook", "cmd.copy", "cmd.copyPath", "cmd.getInfo")
R67 = ("cmd.open", "cmd.openWith", "cmd.quickLook", "cmd.rename", "cmd.duplicate", "cmd.cut", "cmd.copy",
       "cmd.paste", "cmd.copyPath", "cmd.zip", "cmd.unzip", "cmd.tags", "cmd.putOnBoat", "cmd.addPlace",
       "cmd.share", "cmd.getInfo", "cmd.trash", "cmd.deleteNow", "cmd.showInFinder", "cmd.openNewTab",
       "cmd.openOtherPane")


@app_step("Quick Look, Copy, Copy Path and Get Info can be picked, and every other entry that WRF-R67 names is grey")
def ac7t(context):
    x = context.ui

    def look():
        state = {}
        for key in R67:
            title = T(key)
            nodes = x.all(ident=f"context:{key}") or \
                [n for n in x.all(role="AXMenuItem") if title in n.names]
            if nodes:
                state[key] = bool(macax.enabled(nodes[0].el))
        for key in ALLOWED:
            assert key in state, f"{T(key)} is not in the menu (has {sorted(state)})"
        return state
    state = eventually(look, "the right-click menu")
    off = [T(k) for k in ALLOWED if not state[k]]
    on = [T(k) for k, v in state.items() if v and k not in ALLOWED]
    x.key("escape")
    assert not off and not on, f"grey but should work: {off}; can be picked but should be grey: {on}"


@app_step("the user drops a file from the other pane on it, copies or moves one to it, pastes, makes a folder, "
          "renames, or presses a key that deletes")
def ac8w(context):
    x = context.ui
    out_before = x.files("home/out", "home/work")
    wrong = context.zip_wrong = []

    def nothing(what):
        try:
            z.says_and_leaves(x, READ_ONLY, 5.0)
        except AssertionError as e:
            wrong.append(f"{what}: no message 'A zip is read only' ({str(e)[:100]})")
            x.key("escape")
        now = x.files("home/out", "home/work")
        if now != out_before:
            wrong.append(f"{what}: files changed {sorted(set(now.items()) ^ set(out_before.items()))[:6]}")
        if not z.pane_zip(x) or sorted(x.rows("left")) != ["a.txt", "b.txt"]:
            wrong.append(f"{what}: the pane shows {x.rows('left')}, zip {z.pane_zip(x)}")
            x.go("left", context.work)
            z.open_inside(context, ["a.txt", "b.txt"])

    def from_right(key):
        x.click_row("right", "other.txt")
        x.wait_selected("right", ["other.txt"])
        x.key(key)

    def in_zip(key):
        x.click_row("left", "a.txt")
        x.wait_selected("left", ["a.txt"])
        x.key(key)

    drag_row(x, "right", "other.txt", z.below_rows(x, "left"))
    nothing("drop")
    from_right("f5")
    nothing("copy (F5)")
    from_right("f6")
    nothing("move (F6)")
    from_right("cmd+c")
    in_zip("cmd+v")
    nothing("paste")
    in_zip("cmd+shift+n")
    nothing("new folder")
    in_zip("return")
    nothing("rename")
    in_zip("cmd+delete")
    nothing("Cmd-Backspace")
    in_zip("cmd+alt+delete")
    nothing("Option-Cmd-Backspace")


@app_step("each time Werf says that a zip is read only, and the zip and the file have not changed")
def ac8t(context):
    z.unchanged_zip(context)
    assert (context.out / "other.txt").read_text() == "from the other pane"
    assert not context.zip_wrong, "; ".join(context.zip_wrong)


# ---------------------------------------------------------------- AC9, AC25: Unzip
@app_step("Photos.zip is selected, and there is no folder Photos")
def ac9g(context):
    x = context.ui
    z.setup(context, [("one.txt", "first"), ("Summer/", None), ("Summer/beach.txt", "sand")])
    x.click_row("left", "Photos.zip")
    x.wait_selected("left", ["Photos.zip"])
    assert not (context.work / "Photos").exists()


@app_step('the user picks "Unzip"')
def ac9w(context):
    z.unzip_row(context)


@app_step("a folder Photos with everything that is in the zip stands next to it, and Cmd-Z takes the folder away")
def ac9t(context):
    x = context.ui
    photos = context.work / "Photos"
    eventually(lambda: z.everything(photos) == ["Summer", "Summer/beach.txt", "one.txt"] and
               (photos / "Summer/beach.txt").read_text() == "sand", "the folder Photos has everything", 8)
    z.unchanged_zip(context)
    time.sleep(0.8)
    x.key("cmd+z")
    eventually(lambda: not photos.exists(), "Cmd-Z takes the folder away", 8)
    z.unchanged_zip(context)


@app_step("a folder Photos is there already")
def ac25g(context):
    x = context.ui
    x.write("home/work/Photos/old.txt", "old")
    z.setup(context, [("one.txt", "first")])


@app_step("the user unzips Photos.zip")
def ac25w(context):
    z.unzip_row(context)


@app_step("everything is in a new folder Photos 2, and the first one has not changed")
def ac25t(context):
    w = context.work
    eventually(lambda: (w / "Photos 2/one.txt").read_text() == "first", "Photos 2 has the item", 8)
    assert z.everything(w / "Photos") == ["old.txt"] and (w / "Photos/old.txt").read_text() == "old"
    assert z.everything(w / "Photos 2") == ["one.txt"]


# ---------------------------------------------------------------- AC10, AC11: damaged, protected
@app_step("a zip that is damaged")
def ac10g(context):
    def build(path):
        z.make_zip(path, [("one.txt", "first" * 200), ("two.txt", "second" * 200)])
        raw = path.read_bytes()
        path.write_bytes(raw[:len(raw) // 2])
    z.setup(context, zip_name="Broken.zip", build=build)
    has_opener(context)


@app_step("Werf says that the zip is damaged, and the pane stays where it was")
def ac10t(context):
    x = context.ui
    x.says(T("zip.damaged", name=context.zip.name), 8)
    z.wait_out_of_zip(x, context.work)


@app_step("a zip in which one of the files, or all of them, is protected with a password")
def ac11g(context):
    x = context.ui
    x.write("home/src/open.txt", "open")
    x.write("home/src/secret.txt", "secret")

    def build(path):
        z.make_zip(path, [("open.txt", "open")])
        subprocess.run(["/usr/bin/zip", "-q", "-j", "-P", "pw", str(path), str(x.path("home/src/secret.txt"))],
                       check=True)
    z.setup(context, zip_name="Mixed.zip", build=build)
    context.all_zip = context.work / "Locked.zip"
    subprocess.run(["/usr/bin/zip", "-q", "-j", "-P", "pw", str(context.all_zip),
                    str(x.path("home/src/open.txt")), str(x.path("home/src/secret.txt"))], check=True)
    x.row("left", "Locked.zip")


@app_step('the user opens it or picks "Unzip"')
def ac11w(context):
    x = context.ui
    before = context.before_zip = x.files("home/work")
    wrong = context.zip_wrong = []
    for name in ("Mixed.zip", "Locked.zip"):
        for how in ("open", "Unzip"):
            x.click_row("left", name)
            if how == "open":
                x.key("cmd+down")
            else:
                x.row_menu("left", name, "cmd.unzip")
            text = T("zip.protected", name=name).split(".zip ", 1)[1].split(".")[0]
            try:
                x.says(f"{name} {text}", 6)
            except AssertionError as e:
                wrong.append(f"{name}, {how}: no message that it is protected ({str(e)[:200]})")
            time.sleep(0.5)
            if z.pane_zip(x) or not z.same(x.pane("left")["folder"], context.work):
                wrong.append(f"{name}, {how}: the pane moved into the zip")
                x.go("left", context.work)
            assert not x.all(text="is empty"), "Werf says that the zip is empty"
            x.key("escape")
            try:  # the next message must be a new one
                x.gone(text=f"{name} {text}", timeout=12)
            except AssertionError:
                x.restart()
                x.go("left", context.work)


@app_step("Werf says that the zip is protected, never that it is empty, the pane stays where it was, "
          "and nothing is written")
def ac11t(context):
    x = context.ui
    assert not context.zip_wrong, "; ".join(context.zip_wrong)
    time.sleep(0.5)
    assert x.files("home/work") == context.before_zip, "something was written"


# ---------------------------------------------------------------- AC12: a zip made to attack
@app_step("a zip made to attack, with an item named ../../evil.txt, one with a whole path, and a link that "
          "points outside")
def ac12g(context):
    x = context.ui
    context.whole = x.path("abs-evil.txt")
    z.setup(context, [("good.txt", "good"), ("../../evil.txt", "evil"), (str(context.whole), "whole"),
                      ("link-out", "../../../outside", {"link": True, "mode": 0o755})], zip_name="Attack.zip")


@app_step("the user unzips it")
def ac12w(context):
    context.before_zip = context.ui.files("home")
    z.unzip_row(context)


@app_step("these three are refused and named, the others are unpacked, and nothing is written outside the new folder")
def ac12t(context):
    x = context.ui
    new = context.work / "Attack"
    eventually(lambda: (new / "good.txt").read_text() == "good", "the good item is unpacked", 8)
    x.says("left out", 8)
    missing = [n for n in ("evil.txt", "abs-evil.txt", "link-out") if not x.all(text=n)]
    time.sleep(0.5)
    assert z.everything(new) == ["good.txt"], f"in the new folder: {z.everything(new)}"
    assert not context.whole.exists(), "the item with a whole path was written there"
    found = [p for p in x.files("home") if p not in context.before_zip and not p.startswith("home/work/Attack")]
    assert not found and not x.path("evil.txt").exists() and not x.path("home/evil.txt").exists(), \
        f"written outside the new folder: {found}"
    assert not missing, f"refused items are not named on screen: {missing}; screen: {x.screen()[:80]}"


# ---------------------------------------------------------------- AC13, AC14
@app_step("a zip that says that its item is 10 MB, while it unpacks to 50 MB")
def ac13g(context):
    z.setup(context, zip_name="Lie.zip", build=lambda p: z.lying_zip(p, "lie.bin", 50_000_000, 10_000_000))


@app_step("the user copies the item out, and then unzips it")
def ac13w(context):
    x = context.ui
    wrong = context.zip_wrong = []
    z.open_inside(context, ["lie.bin"])
    x.click_row("left", "lie.bin")
    x.key("f5")
    try:
        x.says("is larger than the zip says", 10)
    except AssertionError as e:
        wrong.append(f"copy out: {str(e)[:300]}")
    time.sleep(0.5)
    if z.everything(context.out):
        wrong.append(f"copy out left {z.everything(context.out)}")
    x.restart()      # the first message is gone with it, so that the one of "Unzip" is new
    x.go("left", context.work)
    z.unzip_row(context)
    try:
        x.says("is larger than the zip says", 10)
    except AssertionError as e:
        wrong.append(f"Unzip: {str(e)[:300]}")
    time.sleep(0.5)


@app_step("both times Werf stops above 10 MB and says so, and no partial file is left")
def ac13t(context):
    assert not context.zip_wrong, "; ".join(context.zip_wrong)
    assert z.everything(context.work) == ["Lie.zip"], f"left in the folder: {z.everything(context.work)}"
    assert not z.everything(context.out)


@app_step("the items in the zip are larger than the free space of the target")
def ac14g(context):
    x = context.ui
    x.disk("small", size=20)
    x.mkdir("small/z", "small/in")
    work = x.path("small/z")
    z.big_zip(work / "Big.zip", "big.bin", 60_000_000)
    context.zip, context.work, context.out = work / "Big.zip", work, x.path("small/in")
    context.zip_sha = werf.sha(context.zip)
    x.show(left=work, right=context.out)


@app_step("the user copies them out, and then unzips it")
def ac14w(context):
    x = context.ui
    wrong = context.zip_wrong = []
    z.open_inside(context, ["big.bin"])
    x.click_row("left", "big.bin")
    x.key("f5")
    try:
        x.says("has no room for this", 8)
    except AssertionError as e:
        wrong.append(f"copy out: {str(e)[:300]}")
    time.sleep(0.5)
    if z.everything(context.out):
        wrong.append(f"copy out wrote {z.everything(context.out)}")
    x.restart()      # the first message is gone with it, so that the one of "Unzip" is new
    x.go("left", context.work)
    z.unzip_row(context)
    try:
        x.says("has no room for this", 8)
    except AssertionError as e:
        wrong.append(f"Unzip: {str(e)[:300]}")
    time.sleep(0.5)


@app_step("both times it is refused with the reason before anything is written")
def ac14t(context):
    assert not context.zip_wrong, "; ".join(context.zip_wrong)
    assert z.everything(context.work) == ["Big.zip"], f"written: {z.everything(context.work)}"
    assert not z.everything(context.out)
    z.unchanged_zip(context)


# ---------------------------------------------------------------- AC15: 20,000 items
@app_step("a zip with 20,000 items")
def ac15g(context):
    z.setup(context, [(f"item-{i:05d}.txt", b"x") for i in range(20000)], zip_name="Many.zip")
    has_opener(context)


@app_step("the first items are in view within 1 second, and Werf keeps working while the rest is read")
def ac15t(context):
    x = context.ui
    line = x.wait_seen("time", timeout=15, what="zipShown")
    eventually(lambda: x.all(prefix="left:row:item-"), "the first items are in view")
    x.key("tab")
    x.wait_state(lambda s: s["panes"]["right"].get("active"), "Tab still works")
    x.wait_state(lambda s: s["panes"]["left"].get("rows") == 20000, "all 20,000 items", 20)
    x.alive()
    assert line["ms"] <= 1000, f"the first items were in view after {line['ms']} ms (the rest of the step passes)"


# ---------------------------------------------------------------- AC16: a clash
@app_step("the target has an item with the same name")
def ac16g(context):
    x = context.ui
    x.write("home/out/one.txt", "already here")
    z.setup(context, [("one.txt", "from the zip"), ("two.txt", "second")])
    z.open_inside(context, ["one.txt", "two.txt"])


@app_step("the user copies an item out of the zip")
def ac16w(context):
    x = context.ui
    x.click_row("left", "one.txt")
    x.wait_selected("left", ["one.txt"])
    x.key("f5")


@app_step("the ghost files show the clash and wait for a choice, as for any copy")
def ac16t(context):
    x = context.ui
    go = x.get(ident="ghost.go")
    x.get(ident="ghost.replace:one.txt")
    assert not macax.enabled(go.el), "Make it real can be pressed before a choice"
    x.key("return")
    time.sleep(1)
    assert (context.out / "one.txt").read_text() == "already here"
    assert z.everything(context.out) == ["one.txt"]
    z.unchanged_zip(context)


# ---------------------------------------------------------------- AC17: only online
@app_step("a zip of 50 MB that is only online")
def ac17g(context):
    x = context.ui
    work = x.path("home/Cloud")
    z.make_zip(work / "Online.zip", [("one.txt", "first")])
    x.settings(cloud=[{"name": "Cloud", "folder": str(work), "available": True,
                       "onlineOnly": [{"path": str(work / "Online.zip"), "bytes": 50_000_000}]}])
    z.setup(context, zip_name="Online.zip", folder=work, build=lambda p: None)
    has_opener(context)
    context.open_it = lambda c: z.open_row(c.ui, "Online.zip")


@app_step("Werf asks before it downloads the zip, and after a no the pane stays where it was")
def ac17t(context):
    x = context.ui
    eventually(lambda: x.all(text="Download 50 MB first?") or x.all(text="Download 50"), "the question before the download")
    assert not x.seen("download"), f"already downloading: {x.seen('download')}"
    x.press(x.get(ident="common.cancel"))
    x.gone(ident="zip.download.go")
    time.sleep(1)
    z.wait_out_of_zip(x, context.work)
    assert not x.seen("download"), f"a download was started: {x.seen('download')}"


# 'the user opens it' of US-37 is in zz_ui_us01_us03.py and calls context.open_it (AC10, AC15, AC17).


# ---------------------------------------------------------------- AC18, AC19, AC24
@app_step("a zip with two items named same.txt in one folder")
def ac18g(context):
    z.setup(context, [("same.txt", "the first"), ("same.txt", "the second one")], zip_name="Twice.zip")


@app_step("the user opens it and copies both out")
def ac18w(context):
    x = context.ui
    z.open_inside(context)
    x.wait_state(lambda s: s["panes"]["left"].get("rows") == 2, "both items are listed", 8)
    x.make_active("left")
    x.key("cmd+a")
    time.sleep(0.5)
    x.key("f5")


@app_step("both are shown, and same.txt and same 2.txt arrive, each with its own contents")
def ac18t(context):
    out = context.out

    def arrived():
        assert z.everything(out) == ["same 2.txt", "same.txt"], f"arrived: {z.everything(out)}"
        assert sorted([(out / "same.txt").read_text(), (out / "same 2.txt").read_text()]) == \
            ["the first", "the second one"]
        return True
    eventually(arrived, "both arrive with their own contents", 8)


@app_step("a zip from an old Windows program, with the name café.txt in the code page 437")
def ac19g(context):
    z.setup(context, zip_name="Old.zip", build=z.cp437_zip)


@app_step("the user opens the zip and copies the file out")
def ac19w(context):
    x = context.ui
    z.open_inside(context)
    name = "caf\u00e9.txt"
    eventually(lambda: x.pane("left").get("rows") == 1, "one row")
    x.make_active("left")
    x.key("cmd+a")
    eventually(lambda: x.pane("left").get("selected"), "the file is selected")
    context.shown = x.pane("left")["selected"]
    x.key("f5")


@app_step("it is shown and arrives as café.txt")
def ac19t(context):
    import unicodedata
    nfc = [unicodedata.normalize("NFC", n) for n in context.shown]
    assert nfc == ["caf\u00e9.txt"], f"shown as {context.shown}"
    eventually(lambda: [unicodedata.normalize("NFC", n) for n in z.everything(context.out)] == ["caf\u00e9.txt"],
               "it arrives as café.txt", 8)


@app_step("a file changed at 11:17 on this Mac was put in a zip")
def ac24g(context):
    x = context.ui
    x.settings(now="2026-12-20T15:00:00Z")
    src = x.write("home/src/log.txt", "a log")
    stamp = z.mtime_of(z.PNG_WHEN)
    os.utime(src, (stamp, stamp))

    def build(path):
        import zipfile
        with zipfile.ZipFile(path, "w") as f:
            f.write(src, "log.txt")
    z.setup(context, zip_name="Times.zip", build=build)


@app_step("the user looks at it in the zip and copies it out")
def ac24w(context):
    x = context.ui
    z.open_inside(context, ["log.txt"])
    context.shown_in_zip = x.part("left", "log.txt", "changed")
    x.click_row("left", "log.txt")
    x.key("f5")
    eventually(lambda: (context.out / "log.txt").read_text() == "a log", "the file arrives", 8)


@app_step("both show 11:17")
def ac24t(context):
    x = context.ui
    assert "11:17" in context.shown_in_zip, f"in the zip it shows {context.shown_in_zip!r}"
    x.row("right", "log.txt")
    eventually(lambda: "11:17" in x.part("right", "log.txt", "changed"),
               f"the copy shows 11:17")
    got = (context.out / "log.txt").stat().st_mtime
    assert abs(got - z.mtime_of(z.PNG_WHEN)) <= 2, time.localtime(got)[:6]


# ---------------------------------------------------------------- AC20: the zip goes away
@app_step("another program moves the zip away")
def ac20w(context):
    x = context.ui
    x.mkdir("home/elsewhere")
    os.rename(context.zip, x.path("home/elsewhere/moved.zip"))


@app_step("the pane goes to the folder that held it and says so")
def ac20t(context):
    x = context.ui
    z.wait_out_of_zip(x, context.work, timeout=8)
    x.says(T("zip.gone", name=context.zip.name).split(".zip ", 1)[0] + ".zip is gone", 8)


# ---------------------------------------------------------------- AC21: the unpacked previews
@app_step("a photo from a zip was shown in the preview")
def ac21g(context):
    x = context.ui
    z.setup(context, [("beach.png", PHOTO)])
    z.open_inside(context, ["beach.png"])
    ui4_a.open_area(x)
    x.click_row("left", "beach.png")
    ui4_a.wait_pv(x, "beach.png", 8)
    eventually(lambda: ui4_a.pv(x).get("shows") in ("picture", "quickLook"), "the photo is shown")


@app_step("the folder for unpacked previews is empty")
def ac21t(context):
    folder = context.ui.path("state/preview")
    eventually(lambda: not folder.exists() or not z.everything(folder),
               f"state/preview is empty (has {z.everything(folder) if folder.exists() else []})", 8)


# ---------------------------------------------------------------- AC22: the mark of a download
@app_step("a zip with the mark that macOS gives a download holds a program")
def ac22g(context):
    z.setup(context, [("tool.sh", "#!/bin/sh\necho hello\n", {"mode": 0o755})], zip_name="Prog.zip")
    context.mark = "0083;6946b1c0;Safari;"
    subprocess.run(["xattr", "-w", "com.apple.quarantine", context.mark, str(context.zip)], check=True)
    context.zip_sha = werf.sha(context.zip)


@app_step("the user copies the program out, and then unzips it")
def ac22w(context):
    x = context.ui
    z.open_inside(context, ["tool.sh"])
    x.click_row("left", "tool.sh")
    x.key("f5")
    eventually(lambda: (context.out / "tool.sh").read_text().endswith("hello\n"), "the copy arrives", 8)
    x.go("left", context.work)
    z.unzip_row(context)
    eventually(lambda: (context.work / "Prog/tool.sh").read_text().endswith("hello\n"), "Unzip is done", 8)
    time.sleep(0.5)


@app_step("both times it has the same mark, so macOS checks it before it starts, and it may still be run")
def ac22t(context):
    for p in (context.out / "tool.sh", context.work / "Prog/tool.sh"):
        got = z.xattr(p)
        assert got and got.split(";")[1:] == context.mark.split(";")[1:], f"{p.name}: mark {got!r}"
        assert os.access(p, os.X_OK), f"{p}: cannot be run (rights {oct(p.stat().st_mode & 0o777)})"


# ---------------------------------------------------------------- AC23: a drag with Cmd, then Move
@app_step("an item in a zip is selected")
def ac23g(context):
    x = context.ui
    z.setup(context, [("one.txt", "first"), ("two.txt", "second")])
    z.open_inside(context, ["one.txt", "two.txt"])
    x.click_row("left", "one.txt")
    x.wait_selected("left", ["one.txt"])


@app_step("the user drags it to the other pane with Cmd held, and then presses the key for Move")
def ac23w(context):
    x = context.ui
    z.cmd_drag(x, z.row_point(x, "left", "one.txt"), z.below_rows(x, "right"))
    end = time.time() + 3
    while time.time() < end and not (context.out / "one.txt").exists():
        if x.all(ident="ghost.go"):
            break
        time.sleep(0.2)
    if x.all(ident="ghost.go"):
        x.key("return")
    time.sleep(1)
    context.copied = (context.out / "one.txt").exists()
    x.click_row("left", "one.txt")
    x.wait_selected("left", ["one.txt"])
    x.key("f6")


@app_step("the drag makes a copy, the move is refused with the reason, and the zip has not changed")
def ac23t(context):
    x = context.ui
    x.says(READ_ONLY, 6)
    assert context.copied and (context.out / "one.txt").read_text() == "first", "the drag made no copy"
    time.sleep(0.5)
    assert z.everything(context.out) == ["one.txt"]
    z.unchanged_zip(context)
    z.wait_in_zip(x, context.zip)
    assert sorted(x.rows("left")) == ["one.txt", "two.txt"]


# ---------------------------------------------------------------- AC26: cancel
@app_step("a zip of 2 GB is being unpacked")
def ac26g(context):
    x = context.ui
    z.setup(context, zip_name="Huge.zip", build=lambda p: z.big_zip(p, "huge.bin", 2_000_000_000))
    x.settings(speed=40_000_000)
    z.unzip_row(context)

    def partly():
        for base, _, names in os.walk(context.work):
            for n in names:
                if n != "Huge.zip" and os.path.getsize(os.path.join(base, n)) > 1_000_000:
                    return True
    eventually(partly, "a part of the item is written", 10, 0.1)
    x.settings(speed=0)


@app_step("the user cancels it")
def ac26w(context):
    x = context.ui
    if not x.all(ident="queue.cancel"):
        x.menu("cmd.queue")

    def button():
        hits = x.all(ident="queue.cancel") or \
            [n for n in x.all(text=T("queue.cancel"), role="AXButton") if n.ident.startswith("queue")] or \
            [n for q in x.all(ident="queue:1") for n in macax.nodes(q.el)
             if n.role == "AXButton" and any(t.startswith("Cancel") for t in n.names)]
        return hits
    x.press(eventually(button, "the Cancel button of the run")[0])
    x.settings(speed=None)


@app_step("the new folder is gone and no partial file is left")
def ac26t(context):
    eventually(lambda: z.everything(context.work) == ["Huge.zip"],
               f"only the zip is left (has {z.everything(context.work)})", 8)
    time.sleep(1)
    assert z.everything(context.work) == ["Huge.zip"], z.everything(context.work)
    z.unchanged_zip(context)


# ---------------------------------------------------------------- AC27: a terminal that follows
def front(x):
    return ui3.front_tab(x)


@app_step("a terminal tab follows the pane")
def ac27g(context):
    x = context.ui
    z.setup(context, [("Summer/", None), ("Summer/beach.txt", "sand")])
    ui3.new_terminal(x)
    ui3.wait_prompt(x)
    eventually(lambda: front(x).get("follows") is True and z.same(front(x)["folder"], context.work),
               "the tab follows the pane", 10, 0.3)


@app_step("the user opens a zip in the pane")
def ac27w(context):
    x = context.ui
    z.open_row(x, context.zip.name)
    z.wait_in_zip(x, context.zip)
    z.open_row(x, "Summer")
    z.wait_in_zip(x, context.zip, sub="Summer")
    time.sleep(1.5)


@app_step("the terminal stays in the folder that holds the zip")
def ac27t(context):
    x = context.ui
    t = front(x)
    assert z.same(t["folder"], context.work), t["folder"]
    ui3.run_in_terminal(x, "pwd")
    ui3.wait_screen(x, lambda s: any(line.strip().endswith("/home/work") for line in s.splitlines()), "pwd answers")


# ---------------------------------------------------------------- AC28: quit and open again
@app_step("the pane shows the folder that holds the zip, with the zip selected")
def ac28t(context):
    z.wait_out_of_zip(context.ui, context.work, timeout=10)
    context.ui.wait_selected("left", [context.zip.name])


# ---------------------------------------------------------------- AC29: a zip is no place
@app_step("the user puts it on the boat, sends it to Claude, or drags it to another app")
def ac29w(context):
    x = context.ui
    wrong = context.zip_wrong = []

    def refused(what):
        try:
            x.says("Copy the item out first", 5)
        except AssertionError as e:
            wrong.append(f"{what}: Werf does not say to copy it out first ({str(e)[:150]})")
        time.sleep(0.5)
        if ui3.boat_paths(x):
            wrong.append(f"{what}: on the boat: {ui3.boat_paths(x)}")
        x.key("escape")
        x.gone(text="Copy the item out first", timeout=12)  # the next message must be a new one

    def pick_again():
        x.click_row("left", "one.txt")
        x.wait_selected("left", ["one.txt"])

    pick_again()
    x.key("cmd+b")
    refused("Put on the Boat (Cmd-B)")

    boat = x.get(ident="boat")
    drag_row(x, "left", "one.txt", x.point(boat))
    refused("drag to the boat")

    # Claude: an item dragged to a Claude tab is how one item is sent
    si = StandIn(x)
    si.setup(name="boat-shed")
    ui3.new_claude(x)
    session = si.attach()
    ui3.wait_screen(x, ">", "the prompt of the stand-in")
    pick_again()
    drag_row(x, "left", "one.txt", x.point(x.get(ident="lower:left:content")))
    refused("drag to the Claude tab")
    pasted = [k for k in session.keys() if "one.txt" in (k.get("paste", "") + k.get("text", ""))]
    if pasted:
        wrong.append(f"Claude got {pasted}")

    x.mkdir("home/page")
    pick_again()
    x.send("dragOut", into=str(x.path("home/page")), reports="copy")
    refused("drag to another app")
    if z.everything(x.path("home/page")):
        wrong.append(f"another app got {z.everything(x.path('home/page'))}")


@app_step("nothing is put or sent, and Werf says to copy it out first")
def ac29t(context):
    assert not context.zip_wrong, "; ".join(context.zip_wrong)
    z.unchanged_zip(context)


# ---------------------------------------------------------------- AC30: a double click
@app_step("a file in a zip")
def ac30g(context):
    z.setup(context, [("note.txt", "a note"), ("two.txt", "2")])
    z.open_inside(context, ["note.txt", "two.txt"])


@app_step("the user double clicks it")
def ac30w(context):
    context.ui.click_row("left", "note.txt", count=2)


@app_step("it is shown in Quick Look, and no other app starts")
def ac30t(context):
    x = context.ui
    ui4_a.wait_pv(x, "note.txt", 8, get=ui4_a.ql)
    time.sleep(1)
    assert not x.seen("opened") and not x.seen("started"), x.seen("opened") + x.seen("started")


# ---------------------------------------------------------------- AC31: a zip made by Finder
@app_step("a zip made by Finder, with its own extra items for tags and icons")
def ac31g(context):
    x = context.ui
    x.write("home/src/Photos/a.txt", "a")
    x.write("home/src/Photos/sub/b.txt", "b")
    for p in ("home/src/Photos/a.txt", "home/src/Photos/sub/b.txt"):
        subprocess.run(["xattr", "-w", "com.apple.metadata:_kMDItemUserTags", '("Red\n6")', str(x.path(p))],
                       check=True)

    def build(path):
        import zipfile
        # as "Compress" of Finder does it
        subprocess.run(["ditto", "-c", "-k", "--sequesterRsrc", str(x.path("home/src/Photos")), str(path)],
                       check=True)
        with zipfile.ZipFile(path, "a") as f:
            f.writestr("._a.txt", "x")
            f.writestr("__MACOSX/._sub", "x")
            names = f.namelist()
        assert any(n.startswith("__MACOSX/") for n in names), names
    z.setup(context, build=build)


@app_step("the user opens it and unzips it")
def ac31w(context):
    x = context.ui
    z.open_inside(context)
    x.wait_rows("left", lambda r: "a.txt" in r, "the zip is listed", 8)
    context.listed = x.rows("left")
    z.open_row(x, "sub")
    z.wait_in_zip(x, context.zip, sub="sub")
    x.wait_rows("left", lambda r: "b.txt" in r, "the folder sub is listed")
    context.listed += x.rows("left")
    x.go("left", context.work)
    z.unzip_row(context)


@app_step("neither the list nor the new folder has an item __MACOSX or one that starts with ._")
def ac31t(context):
    new = context.work / "Photos"
    eventually(lambda: (new / "sub/b.txt").read_text() == "b", "Unzip is done", 8)
    time.sleep(0.5)
    bad = [n for n in context.listed if n == "__MACOSX" or n.startswith("._")]
    assert not bad, f"listed: {context.listed}"
    have = z.everything(new)
    bad = [n for n in have if "__MACOSX" in n or os.path.basename(n).startswith("._")]
    assert not bad and have == ["a.txt", "sub", "sub/b.txt"], f"in the new folder: {have}"
