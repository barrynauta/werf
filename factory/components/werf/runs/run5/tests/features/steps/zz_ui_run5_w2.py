"""Screen steps of US-36, "Make the Same"."""
import os
import re
import time

import macax
import ui5_w2 as w
from ui import T, eventually
from uisteps import app_step, snap


def left(name):
    return f"{w.LEFT}/{name}"


def right(name):
    return f"{w.RIGHT}/{name}"


def usb(x, **fields):
    if "usb" not in x.w.disks:
        x.disk("usb", **fields)


def new_and_changed(x):
    """One new file and one changed file, the changed one older on the right."""
    w.folders(x)
    w.put(x, left("new.txt"), "brand new", w.NEW)
    w.put(x, left("changed.txt"), "changed, the newer text", w.NEW)
    w.put(x, right("changed.txt"), "the old text", w.OLD)


def one_extra(x):
    w.folders(x)
    w.put(x, left("same.txt"), "same", w.OLD)
    w.put(x, right("same.txt"), "same", w.OLD)
    w.put(x, left("new.txt"), "brand new", w.NEW)
    w.put(x, right("extra.txt"), "only on the right", w.OLD)


# ---------- AC1 ----------
@app_step("the two folders are open")
def ac1a(context):
    new_and_changed(context.ui)
    w.show(context)


@app_step('the user picks "Make the Same" below "Compare the Two Folders" in the menu, or in the one bar')
def ac1b(context):
    x = context.ui
    item = eventually(lambda: x.all(ident="menu:cmd.compare", menus=True) or
                      x.all(text=T("cmd.compare"), role="AXMenuItem", exact=True, menus=True),
                      "the menu has Compare the Two Folders")[0]
    menu = macax.attr(item.el, "AXParent")
    titles = [macax.attr(c, "AXTitle") or "" for c in macax.children(menu)]
    titles = [t for t in titles if t.strip()]
    at = titles.index(T("cmd.compare"))
    assert titles[at + 1:at + 2] == [T("cmd.makeSame")], f"below Compare the Two Folders: {titles[at:at + 3]}"
    # by the one bar first, closed again, then by the menu
    w.ask(x, "bar")
    x.says(T("sync.title"))
    x.key("escape")
    x.gone(ident="sync.toRight")
    w.ask(x, "menu")


@app_step("Werf asks for the direction, and names both folders with an arrow between them")
def ac1c(context):
    x = context.ui
    x.says(T("sync.title"))
    for ident, a, b in (("sync.toRight", "Source", "Copy"), ("sync.toLeft", "Copy", "Source")):
        text = " ".join(x.texts_of(w.button(x, ident)))
        plain = T(ident, left="Source", right="Copy")
        arrows = [f"{a} → {b}", f"{a} ➔ {b}", plain]
        assert any(s in text for s in arrows), f"{ident} says {text!r}, not the two folders {a} to {b}"
    w.still(x, context)


# ---------- AC2 to AC4 ----------
@app_step("the left folder has a new file and a changed file")
def ac2a(context):
    new_and_changed(context.ui)
    w.show(context)


@app_step("the user picks the direction from left to right")
def ac2b(context):
    w.open_plan(context)


@app_step("the ghost files show one new and one replaced item on the right, with both numbers, and nothing has changed yet")
def ac2c(context):
    x = context.ui
    new = w.ghost_named(x, "new.txt")
    changed = w.ghost_named(x, "changed.txt")
    assert any(T("ghost.row.new") in t for t in new.values()), f"new.txt is not marked new: {new}"
    assert any(T("ghost.row.replaces") in t for t in changed.values()), f"changed.txt is not marked replaces: {changed}"
    x.says(T("sync.line", folder="Copy", n=1, m=1))
    assert not x.all(prefix="left:ghost:"), "ghost files on the left side"
    w.still(x, context)


@app_step("the plan of a sync is in view, and the changed file is older on the right")
def ac3a(context):
    new_and_changed(context.ui)
    w.show(context)
    w.open_plan(context)


@app_step("the right folder has the new and the changed file, with the dates of the left one, and the replaced one is in the Trash")
def ac3c(context):
    x = context.ui
    w.wait_content(x, right("new.txt"), "brand new")
    w.wait_content(x, right("changed.txt"), "changed, the newer text")
    for name in ("new.txt", "changed.txt"):
        eventually(lambda: abs(x.path(right(name)).stat().st_mtime - x.path(left(name)).stat().st_mtime) < 2,
                   f"{name} has the date of the left one")
    w.in_trash(x, "changed.txt", "the old text")


@app_step("the plan of a sync is in view")
def ac4a(context):
    new_and_changed(context.ui)
    w.show(context)
    w.open_plan(context)


@app_step("nothing has changed on either side")
def ac4c(context):
    x = context.ui
    w.plan_gone(x, 5)
    assert not x.all(prefix="right:ghost:"), "ghost files are still shown"
    w.still(x, context)


# ---------- AC5, AC6 ----------
@app_step("the right folder has an item that the left one has not")
def ac5a(context):
    one_extra(context.ui)
    w.show(context)


@app_step("the user makes the right one the same, without more choices")
def ac5b(context):
    x = context.ui
    w.open_plan(context)
    w.enter(x)
    w.plan_gone(x)


@app_step("the item stays, and the plan says that 1 extra item stays")
def ac5c(context):
    x = context.ui
    assert T("sync.extraStay.one") in context.plan_text, f"the plan did not say it: {context.plan_text}"
    w.wait_content(x, right("new.txt"), "brand new")
    assert w.content(x, right("extra.txt")) == "only on the right", "the extra item did not stay"


@app_step('the user switches on "Move extra items to the Trash" and presses Enter')
def ac6b(context):
    x = context.ui
    extra = f"{context.right}/extra.txt"
    w.wait_content(x, extra, "only on the right")
    w.open_plan(context, extras=True)
    context.extra_rows = w.ghosts(x)
    context.plan_text = w.plan_text(x)
    assert x.path(extra).exists(), "the extra item is gone before Enter"
    w.enter(x)


@app_step("the plan showed the item with the number that goes to the Trash before Enter, and after it the item is in the Trash")
def ac6c(context):
    x = context.ui
    assert T("sync.extraGo.one") in context.plan_text, context.plan_text
    assert any("extra.txt" in name for name in context.extra_rows) or "extra.txt" in context.plan_text, \
        f"the plan did not show extra.txt: {context.extra_rows}"
    eventually(lambda: not x.path(right("extra.txt")).exists(), "extra.txt left the right folder", 10)
    w.in_trash(x, "extra.txt", "only on the right")


# ---------- AC7 ----------
@app_step("a file in a subfolder of a subfolder has changed on the left")
def ac7a(context):
    x = context.ui
    w.folders(x, left("one/two"), right("one/two"))
    w.put(x, left("one/two/deep.txt"), "deep, changed now", w.NEW)
    w.put(x, right("one/two/deep.txt"), "deep", w.OLD)
    for rel in ("one/two/still.txt", "one/beside.txt", "top.txt"):
        w.put(x, left(rel), "same", w.OLD)
        w.put(x, right(rel), "same", w.OLD)
    w.show(context)
    context.inodes = {rel: os.stat(x.path(right(rel))).st_ino
                      for rel in ("one/two/still.txt", "one/beside.txt", "top.txt")}


@app_step("the user makes the right folder the same")
def ac7b(context):
    x = context.ui
    w.open_plan(context)
    context.rows = w.ghosts(x)
    w.enter(x)
    w.plan_gone(x)


@app_step("only that file is replaced, and the plan names it with its subfolder")
def ac7c(context):
    x = context.ui
    text = context.plan_text
    assert "deep.txt" in text or any("deep.txt" in n for n in context.rows), f"deep.txt is not in the plan: {text}"
    assert "one/two" in text or "one / two" in text or "one › two" in text or \
        any("one/two" in n for n in context.rows), f"the plan does not name the subfolder: {text}"
    assert T("sync.line", folder="Copy", n=0, m=1) in text, f"the plan line: {text}"
    w.wait_content(x, right("one/two/deep.txt"), "deep, changed now")
    for rel, ino in context.inodes.items():
        assert os.stat(x.path(right(rel))).st_ino == ino, f"{rel} was written again"


# ---------- AC8 ----------
@app_step("a sync has copied, replaced and moved items to the Trash")
def ac8a(context):
    x = context.ui
    one_extra(x)
    w.put(x, left("changed.txt"), "changed, the newer text", w.NEW)
    w.put(x, right("changed.txt"), "the old text", w.OLD)
    w.show(context)
    context.copy_before = x.files(w.RIGHT)
    w.open_plan(context, extras=True)
    w.enter(x)
    w.plan_gone(x)
    w.wait_content(x, right("new.txt"), "brand new")
    w.wait_content(x, right("changed.txt"), "changed, the newer text")
    eventually(lambda: not x.path(right("extra.txt")).exists(), "extra.txt is gone", 10)


@app_step("the right folder is as it was before the sync")
def ac8c(context):
    x = context.ui
    eventually(lambda: x.files(w.RIGHT) == context.copy_before,
               "the right folder holds what it held before the sync", 10)


# ---------- AC9 ----------
@app_step("the two folders are the same, also inside their subfolders")
def ac9a(context):
    x = context.ui
    w.folders(x, left("one/two"), right("one/two"))
    for rel in ("top.txt", "one/a.txt", "one/two/b.txt"):
        w.put(x, left(rel), "same", w.OLD)
        w.put(x, right(rel), "same", w.OLD)
    w.show(context)


@app_step('the user picks "Make the Same" and a direction')
def ac9b(context):
    x = context.ui
    if not hasattr(context, "tops"):
        w.show(context)
    w.ask(x)
    w.direction(x)


@app_step("Werf says that there is nothing to do")
def ac9c(context):
    x = context.ui
    x.says(T("sync.nothing", left="Source", right="Copy"))
    assert not x.all(prefix="right:ghost:"), "ghost files are shown"
    w.still(x, context)


# ---------- AC10 ----------
@app_step("a sync of 100 files is running")
def ac10a(context):
    x = context.ui
    usb(x)
    x.mkdir(w.LEFT, "usb/Copy")
    for i in range(100):
        x.write(f"{w.LEFT}/f{i:03d}.bin", size=1_000 if i < 40 else 1_000_000)
    x.settings(speed=500_000)
    w.show(context, right="usb/Copy")
    w.open_plan(context)
    w.enter(x)


@app_step("the user cancels it after 40")
def ac10b(context):
    x = context.ui
    target = x.path("usb/Copy")

    def done():
        return sorted(n for n in os.listdir(target) if n.startswith("f"))
    eventually(lambda: len(done()) >= 40, "40 files are copied", 20, 0.05)
    x.settings(speed=0)
    context.done = done()
    assert len(context.done) < 100, "the run ended before it could be cancelled"
    if not x.all(ident="queue"):
        x.menu("cmd.queue")
    cancel = eventually(lambda: x.all(ident="queue.cancel") or
                        x.all(text=T("queue.cancel"), role="AXButton"), "the button Cancel of the run")[0]
    x.press(cancel)
    x.says("Cancelled", 10)


@app_step("the 40 files stay, no partial file is left, and Cmd-Z takes the 40 back")
def ac10c(context):
    x = context.ui
    target = x.path("usb/Copy")
    time.sleep(0.7)
    left_now = sorted(n for n in os.listdir(target) if not n.startswith("."))
    assert left_now == [f"f{i:03d}.bin" for i in range(40)], f"in the target: {len(left_now)} items {left_now[-4:]}"
    for n in left_now:
        assert x.path(f"usb/Copy/{n}").read_bytes() == x.path(f"{w.LEFT}/{n}").read_bytes(), f"{n} differs"
    assert not w.temporaries(x, "usb"), f"left: {w.temporaries(x, 'usb')}"
    x.settings(speed=None)
    if x.all(ident="queue"):
        x.key("escape")
    x.key("cmd+z")
    eventually(lambda: not [n for n in os.listdir(target) if not n.startswith(".")], "the 40 are taken back", 15)


# ---------- AC11 ----------
@app_step("a file is newer on the right than on the left")
def ac11a(context):
    x = context.ui
    w.folders(x)
    w.put(x, left("notes.txt"), "from the left", w.OLD)
    w.put(x, right("notes.txt"), "newer, from the right side", w.NEW)
    w.put(x, left("new.txt"), "brand new", w.NEW)
    w.show(context)


@app_step("the user makes the right folder the same from the left")
def ac11b(context):
    w.open_plan(context)


@app_step("the plan marks the file as newer and leaves it out until the user picks Replace for it")
def ac11c(context):
    x = context.ui
    x.says(T("sync.newer.one", folder="Copy"))
    rows = w.ghost_named(x, "notes.txt")
    assert any("newer" in t.lower() for t in rows.values()), f"the row is not marked newer: {rows}"
    assert w.plan(x)["newer"] == 1, w.plan(x)
    assert w.go_enabled(x), "a newer file holds up Enter"
    # without a choice it stays
    w.enter(x)
    w.plan_gone(x)
    w.wait_content(x, right("new.txt"), "brand new")
    time.sleep(0.7)
    assert w.content(x, right("notes.txt")) == "newer, from the right side", "replaced without a choice"
    # and with Replace it goes
    w.open_plan(context)
    rows = w.ghost_named(x, "notes.txt")
    name = next(iter(rows))
    row = x.get(ident=f"right:ghost:{name}")
    word = [n for n in macax.nodes(row.el) if any("newer" in t.lower() for t in n.names)]
    x.click(word[-1] if word else row)
    replace = eventually(lambda: x.all(ident=f"ghost.replace:{name}") or x.all(ident="ghost.replace") or
                         x.all(text=T("ghost.replace"), exact=True, menus=True), "the choice Replace")[0]
    x.press(replace)
    x.wait_state(lambda s: (s.get("sync") or {}).get("changed") == 1, "the file counts as changed after Replace")
    w.enter(x)
    w.wait_content(x, right("notes.txt"), "from the left")
    w.in_trash(x, "notes.txt", "newer, from the right side")


# ---------- AC12, AC13 ----------
@app_step("the right folder is on a volume without a Trash and has an extra item")
def ac12a(context):
    x = context.ui
    usb(x, trash=False)
    x.mkdir(w.LEFT, "usb/Copy")
    w.put(x, left("new.txt"), "brand new", w.NEW)
    w.put(x, "usb/Copy/extra.txt", "only on the right", w.OLD)
    w.show(context, right="usb/Copy")


@app_step("nothing is deleted, and Werf lists the item as left")
def ac12c(context):
    x = context.ui
    w.wait_content(x, "usb/Copy/new.txt", "brand new")
    w.wait_listed(x, "extra.txt")
    assert w.content(x, "usb/Copy/extra.txt") == "only on the right", "the extra item was touched"
    assert "extra.txt" not in w.trash_names(x, "usb")


@app_step("the right folder is on a volume without a Trash, and a file on it has changed")
def ac13a(context):
    x = context.ui
    usb(x, trash=False)
    x.mkdir(w.LEFT, "usb/Copy")
    w.put(x, left("changed.txt"), "changed, the newer text", w.NEW)
    w.put(x, "usb/Copy/changed.txt", "the old text", w.OLD)
    w.show(context, right="usb/Copy")


@app_step("the user makes it the same")
def ac13b(context):
    w.open_plan(context)


@app_step("the plan warns that a replace cannot be undone there, before Enter")
def ac13c(context):
    x = context.ui
    x.says(T("ghost.noTrash", disk="usb"))
    w.still(x, context)


# ---------- AC14 ----------
@app_step("one folder lies inside the other, by its path or through a link")
def ac14a(context):
    x = context.ui
    x.mkdir(f"{w.LEFT}/inner", f"{w.LEFT}/second")
    w.put(x, left("a.txt"), "a", w.OLD)
    w.put(x, left("inner/b.txt"), "b", w.OLD)
    w.put(x, left("second/c.txt"), "c", w.OLD)
    os.symlink(x.path(f"{w.LEFT}/second"), x.path("home/through"))
    w.show(context, right=f"{w.LEFT}/inner")


@app_step('the user picks "Make the Same"')
def ac14b(context):
    w.ask(context.ui)


def refused(context, folder):
    """The refusal, at once or after the direction was picked; then nothing has changed."""
    x = context.ui
    reason = T("sync.inside", folder=folder)
    eventually(lambda: x.all(text=reason) or x.all(ident="sync.toRight"), "a refusal or the question")
    if not x.all(text=reason):
        w.direction(x)
    x.says(reason)
    assert not x.all(ident="ghost.go"), "a plan is shown"
    w.still(x, context)


@app_step("it is refused with the reason, and nothing changes")
def ac14c(context):
    x = context.ui
    refused(context, "inner")
    x.key("escape")
    time.sleep(0.5)
    x.go("right", x.path("home/through"))
    w.ask(x)
    refused(context, "through")


# ---------- AC15 ----------
@app_step("the left folder has a file Notes where the right one has a folder Notes")
def ac15a(context):
    x = context.ui
    w.folders(x, w.LEFT, right("Notes"))
    w.put(x, left("Notes"), "a file called Notes", w.NEW)
    w.put(x, right("Notes/inside.txt"), "inside the folder", w.OLD)
    w.show(context)


@app_step("the user makes the right one the same")
def ac15b(context):
    w.open_plan(context)


@app_step("the plan marks it as a clash that waits for a choice, and Enter does nothing before it")
def ac15c(context):
    x = context.ui
    rows = w.ghost_named(x, "Notes")
    assert any(T("ghost.row.clash") in t for t in rows.values()), f"not marked as a clash: {rows}"
    assert not w.go_enabled(x), "Make it real can be pressed before the choice"
    w.enter(x)
    w.still(x, context, 1.5)
    assert x.all(ident="ghost.go"), "the plan is gone after Enter"


# ---------- AC16 ----------
@app_step("a subfolder on the left cannot be read")
def ac16a(context):
    x = context.ui
    w.folders(x, left("Locked"), right("Locked"))
    w.put(x, left("Locked/fresh.txt"), "new inside", w.NEW)
    w.put(x, left("Locked/kept.txt"), "kept, newer", w.NEW)
    w.put(x, right("Locked/kept.txt"), "kept", w.OLD)
    w.put(x, right("Locked/extra.txt"), "only on the right", w.OLD)
    w.put(x, left("new.txt"), "brand new", w.NEW)
    w.put(x, right("loose.txt"), "a loose extra item", w.OLD)
    x.settings(unreadable=[str(x.path(left("Locked")))])
    w.show(context)


@app_step('the user makes the right folder the same, with "Move extra items to the Trash" on')
def ac16b(context):
    w.open_plan(context, extras=True)


@app_step("the plan names that subfolder as not compared, and nothing in the same subfolder on the right is changed or moved to the Trash")
def ac16c(context):
    x = context.ui
    x.says(T("sync.unread", name="Locked"))
    w.enter(x)
    w.plan_gone(x)
    w.wait_content(x, right("new.txt"), "brand new")
    eventually(lambda: not x.path(right("loose.txt")).exists(), "the other extra item went to the Trash", 10)
    time.sleep(0.7)
    assert sorted(os.listdir(x.path(right("Locked")))) == ["extra.txt", "kept.txt"]
    assert w.content(x, right("Locked/kept.txt")) == "kept"
    assert w.content(x, right("Locked/extra.txt")) == "only on the right"


# ---------- AC17 ----------
@app_step("the left folder has a file of 50 MB that is only online and not on the right")
def ac17a(context):
    x = context.ui
    w.folders(x, "home/Drive/Source", w.RIGHT)
    x.write("home/Drive/Source/big.bin", size=1000)
    x.settings(cloud=[{"name": "Drive", "folder": str(x.path("home/Drive")), "available": True,
                       "onlineOnly": [{"path": str(x.path("home/Drive/Source/big.bin")), "bytes": 50_000_000}],
                       "downloadSpeed": None}])
    w.show(context, left="home/Drive/Source")


@app_step("the plan says how much must be downloaded, and nothing is downloaded before Enter")
def ac17c(context):
    x = context.ui
    after = T("ghost.download", size="")
    eventually(lambda: [t for t in x.screen() if after.strip() in t and re.search(r"\b50([.,]0)? MB", t)],
               "the plan says that 50 MB is downloaded first")
    time.sleep(1)
    assert not x.seen("download"), f"downloaded before Enter: {x.seen('download')}"
    w.still(x, context)


# ---------- AC18 ----------
@app_step("the plan is in view, and another program changes one of its files")
def ac18a(context):
    x = context.ui
    new_and_changed(x)
    w.show(context)
    w.open_plan(context)
    w.put(x, left("new.txt"), "another program wrote this later", w.NEW + 1000)


@app_step("that file is skipped and listed, and the others are done")
def ac18c(context):
    x = context.ui
    w.wait_content(x, right("changed.txt"), "changed, the newer text")
    w.wait_listed(x, "new.txt")
    assert not x.path(right("new.txt")).exists(), "the changed file was copied"


# ---------- AC19 ----------
@app_step("the left folder has a link that points to a folder outside it")
def ac19a(context):
    x = context.ui
    w.folders(x)
    x.mkdir("home/outside")
    w.put(x, "home/outside/secret.txt", "behind the link", w.OLD)
    os.symlink(x.path("home/outside"), x.path(left("away")))
    w.show(context)


@app_step("the link is copied as a link, and nothing behind it is read or copied")
def ac19c(context):
    x = context.ui
    target = x.path(right("away"))
    eventually(lambda: os.path.lexists(target), "away is on the right", 10)
    assert os.path.islink(target), "the link was copied as a folder"
    assert os.readlink(target) == str(x.path("home/outside")), os.readlink(target)
    assert not [n for n in context.rows if "secret" in n], f"the plan goes behind the link: {context.rows}"
    assert "secret.txt" not in context.plan_text
    assert os.listdir(x.path("home/outside")) == ["secret.txt"]


# ---------- AC20 ----------
@app_step("hidden files differ between the two folders, and hidden files are not shown")
def ac20a(context):
    x = context.ui
    w.folders(x)
    w.put(x, left(".secret-a"), "one, newer", w.NEW)
    w.put(x, right(".secret-a"), "one", w.OLD)
    w.put(x, left(".secret-b"), "two", w.NEW)
    w.put(x, left("plain.txt"), "plain", w.NEW)
    w.show(context)
    assert ".secret-a" not in x.rows("left"), "hidden files are shown"


@app_step("the plan counts them and says how many are hidden")
def ac20c(context):
    x = context.ui
    w.wait_plan(x)
    x.says(T("sync.line", folder="Copy", n=2, m=1))
    x.says(T("sync.hidden", n=2))


# ---------- AC21 ----------
@app_step('"Move extra items to the Trash" was on in the last sync')
def ac21a(context):
    x = context.ui
    one_extra(x)
    w.show(context)
    w.open_plan(context, extras=True)
    w.enter(x)
    w.plan_gone(x)
    eventually(lambda: not x.path(right("extra.txt")).exists(), "the first sync ran", 10)


@app_step("the user starts another one")
def ac21b(context):
    x = context.ui
    w.put(x, right("another.txt"), "a new extra item", w.OLD)
    x.row("right", "another.txt")
    x.make_active("left")
    w.open_plan(context)


@app_step("the switch is off")
def ac21c(context):
    x = context.ui
    assert w.plan(x)["extras"] is False, w.plan(x)
    value = macax.attr(x.get(ident="sync.extra").el, "AXValue")
    assert value in (0, False, "0", "off", None), f"the switch has the value {value!r}"
    x.says(T("sync.extraStay.one"))


# ---------- AC22 ----------
@app_step("the plan is in view with extra items for the Trash, and the disk of the left folder is taken out")
def ac22a(context):
    x = context.ui
    usb(x)
    x.mkdir("usb/Source", w.RIGHT)
    w.put(x, "usb/Source/new.txt", "brand new", w.NEW)
    w.put(x, right("extra-1.txt"), "extra one", w.OLD)
    w.put(x, right("extra-2.txt"), "extra two", w.OLD)
    w.show(context, left="usb/Source")
    w.open_plan(context, extras=True)
    snap(context, "home")
    assert x.w.detach("usb"), "the disk image was not detached"
    x.settings(disks=[])


@app_step("nothing is moved to the Trash and nothing is copied, and Werf says that the folder is gone")
def ac22c(context):
    x = context.ui
    x.says(T("sync.sourceGone", folder="Source"), 8)
    w.still(x, context)
    assert not w.trash_names(x), f"in the Trash: {sorted(w.trash_names(x))}"


# ---------- AC23 ----------
@app_step("the plan is in view with an extra item for the Trash, and another program puts an item with that name in the left folder")
def ac23a(context):
    x = context.ui
    one_extra(x)
    w.show(context)
    w.open_plan(context, extras=True)
    w.put(x, left("extra.txt"), "put there by another program", w.NEW)


@app_step("the item stays on the right and is listed as skipped")
def ac23c(context):
    x = context.ui
    w.wait_content(x, right("new.txt"), "brand new")
    w.wait_listed(x, "extra.txt")
    assert w.content(x, right("extra.txt")) == "only on the right", "the item did not stay"
    assert "extra.txt" not in w.trash_names(x)


# ---------- AC24 ----------
@app_step("the left folder has a.txt, and the right one, on a disk that does not tell capitals apart, has A.txt with other contents")
def ac24a(context):
    x = context.ui
    usb(x)
    x.mkdir(w.LEFT, "usb/Copy")
    w.put(x, left("a.txt"), "the contents of the left file", w.NEW)
    w.put(x, "usb/Copy/A.txt", "other contents", w.OLD)
    x.settings(noCaseDisks=["usb"])
    w.show(context, right="usb/Copy")


@app_step('the user makes the right one the same, with "Move extra items to the Trash" on')
def ac24b(context):
    w.open_plan(context, extras=True)


@app_step("the plan shows one replace and no extra item, and after Enter the contents of the left file are there")
def ac24c(context):
    x = context.ui
    p = w.plan(x)
    assert (p["new"], p["changed"], p["extra"]) == (0, 1, 0), p
    x.says(T("sync.line", folder="Copy", n=0, m=1))
    assert not x.all(text="go to the Trash") or x.all(text=T("ghost.toTrash.one")), "an extra item for the Trash"
    assert T("sync.extraGo.one") not in w.plan_text(x)
    w.enter(x)
    w.wait_content(x, "usb/Copy/a.txt", "the contents of the left file")
    names = [n for n in os.listdir(x.path("usb/Copy")) if not n.startswith(".")]
    assert len(names) == 1 and names[0].lower() == "a.txt", names


# ---------- AC25 ----------
@app_step("the right folder has a link Drafts to a folder elsewhere, and the left one has a real folder Drafts")
def ac25a(context):
    x = context.ui
    w.folders(x, left("Drafts"), w.RIGHT)
    x.mkdir("home/elsewhere")
    w.put(x, left("Drafts/plan.txt"), "from the real folder", w.NEW)
    w.put(x, "home/elsewhere/old.txt", "behind the link", w.OLD)
    os.symlink(x.path("home/elsewhere"), x.path(right("Drafts")))
    w.show(context)


@app_step("the link is a clash that waits for a choice, and nothing behind the link is changed")
def ac25c(context):
    x = context.ui
    rows = w.ghost_named(x, "Drafts")
    assert any(T("ghost.row.clash") in t for t in rows.values()), f"not marked as a clash: {rows}"
    assert not w.go_enabled(x), "Make it real can be pressed before the choice"
    w.enter(x)
    w.still(x, context, 1.5)
    assert os.path.islink(x.path(right("Drafts")))
    assert sorted(os.listdir(x.path("home/elsewhere"))) == ["old.txt"]
    assert w.content(x, "home/elsewhere/old.txt") == "behind the link"
