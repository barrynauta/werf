"""App steps of US-12 to US-14 and of the accessibility scenarios."""
import json
import os
import re
import shutil
import stat
import subprocess
import time
import unicodedata
import uuid

import macax
import werf
from ui import T, TEXTS, eventually
from uisteps import (app_step, choose_all, clash, copy_running, filter_text, ghost_field, open_bar, place,
                     place_index, places, set_field, settings_window, snap, unchanged_files)


def items(context, names, folder="home/f"):
    x = context.ui
    for n in names:
        x.write(f"{folder}/{n}", n)
    x.show(left=x.path(folder))


# ================================================================= US-12
@app_step("a pane is active")
def us12_1a(context):
    items(context, ["a.txt"])


@app_step("the user presses Cmd-K")
def us12_1b(context):
    context.ui.key("cmd+k")


@app_step("the one bar is open over the files, with the cursor in it")
def us12_1c(context):
    x = context.ui
    field = x.bar_field()
    eventually(lambda: macax.attr(x.bar_field().el, "AXFocused"), "the cursor is in the field")
    bx, by, bw, bh = x.frame(field)
    lx, ly, lw, lh = x.frame("left:list")
    assert by < ly + lh and bx + bw > lx, "the bar is not over the files"


@app_step('a folder with 20 items of which 3 have "inv" in their name')
def us12_2a(context):
    items(context, ["inv1.txt", "inv2.txt", "old-inv.txt"] + [f"other{i:02}.txt" for i in range(17)])


@app_step('the user types "inv" in the pane')
def us12_2b(context):
    filter_text(context.ui, "inv")


@app_step("the one bar is open, and the list shows those 3 items")
def us12_2c(context):
    x = context.ui
    x.bar_field()
    x.wait_rows("left", lambda r: sorted(r) == ["inv1.txt", "inv2.txt", "old-inv.txt"], "3 items")


@app_step("5 items are selected, and a filter hides 2 of them")
def us12_3a(context):
    x = context.ui
    names = ["keep1", "keep2", "keep3", "drop1", "drop2"]
    for n in names:
        x.write(f"home/f/{n}", n)
    x.mkdir("home/t")
    x.show(left=x.path("home/f"), right=x.path("home/t"))
    x.key("cmd+a")
    x.wait_selected("left", names)
    filter_text(x, "keep")
    x.key("return")
    x.gone(ident="bar.field")
    x.wait_rows("left", lambda r: len(r) == 3, "the filter keeps 3")


@app_step("the user presses F5")
def us12_3b(context):
    context.ui.key("f5")


@app_step("only the 3 visible items are copied")
def us12_3c(context):
    x = context.ui
    eventually(lambda: sorted(n for n in os.listdir(x.path("home/t")) if n not in werf.JUNK) ==
               ["keep1", "keep2", "keep3"], "3 files copied")
    time.sleep(0.5)
    assert not x.path("home/t/drop1").exists()


@app_step("a filter is active")
def us12_4a(context):
    x = context.ui
    items(context, ["abc", "xyz"])
    filter_text(x, "abc")
    x.wait_rows("left", lambda r: r == ["abc"], "filtered")
    x.key("return")
    x.gone(ident="bar.field")


@app_step("the user presses Esc")
def us12_4b(context):
    context.ui.key("escape")


@app_step("the list shows all items of the folder")
def us12_4c(context):
    context.ui.wait_rows("left", lambda r: sorted(r) == ["abc", "xyz"], "all items")


@app_step("Werf is open")
def us12_5a(context):
    context.ui.start()


@app_step("the user presses Cmd-Shift-G")
def us12_5b(context):
    context.ui.key("cmd+shift+g")


@app_step("the one bar is open with `/` filled in")
def us12_5c(context):
    x = context.ui
    eventually(lambda: macax.attr(x.bar_field().el, "AXValue") == "/", "the field holds /")


def type_path(x, path):
    x.key("cmd+shift+g")
    x.bar_field()
    x.key("cmd+a")
    x.type(str(path))
    time.sleep(0.3)


@app_step("the folder /made-up/target exists")
def us12_6a(context):
    x = context.ui
    x.mkdir("home/made-up/target")
    x.show(left=x.home)


@app_step("the user types its path in the one bar and presses Enter")
def us12_6b(context):
    type_path(context.ui, context.ui.path("home/made-up/target"))
    context.ui.key("return")


@app_step("the active pane shows that folder")
def us12_6c(context):
    context.ui.wait_folder("left", context.ui.path("home/made-up/target"))


@app_step("no folder with the typed path exists")
def us12_7a(context):
    x = context.ui
    x.mkdir("home/start")
    x.show(left=x.path("home/start"))
    type_path(x, x.path("home/made-up/nowhere"))


@app_step("Werf says so, and the pane keeps its folder")
def us12_7b(context):
    x = context.ui
    x.says("There is no folder")
    x.wait_folder("left", x.path("home/start"))


@app_step("the user types `>` and a part of the command that hides it, and presses Enter")
def us12_8a(context):
    x = context.ui
    x.type(">")
    x.bar_field()
    x.type("hide side")
    x.says(T("cmd.sidebar"))
    x.key("return")


@app_step("the sidebar is hidden")
def us12_8b(context):
    context.ui.wait_state(lambda s: not s["window"]["sidebar"], "the sidebar is hidden")


@app_step("a typed text that matches no item, folder or command")
def us12_9a(context):
    items(context, ["a.txt"])
    filter_text(context.ui, "qqzzqq")


@app_step("the one bar shows its result")
def us12_9b(context):
    context.ui.bar_field()


@app_step('it says that nothing matches, and the line "Find in files" is there')
def us12_9c(context):
    x = context.ui
    x.says("Nothing here matches")
    x.says("Find in files")


# The actions of NAVIGATION.md section 3 and of the menus, by their text keys.
ACTIONS = """newTab newFolder newTextFile newMarkdownFile open openWith openNewTab openOtherPane showInFinder quickLook
rename duplicate copyAcross moveAcross addPlace addFavorite share trash deleteNow emptyTrash closeTab undoNone cut
copy paste copyPath selectAll findInFiles hiddenFiles folderSizes columns sortBy reverseSort sidebar sections
placesRow secondPane equalPanes widerPane narrowerPane queue back forward up goToFolder goTrash recentMoves
switchPane nextArea previousArea nextTab previousTab settings shareLog""".split()


@app_step("the list of all actions of the menus and the toolbar in phase 1")
def us12_10a(context):
    items(context, ["a.txt"])
    context.ui.select("left", "a.txt")
    context.actions = [T("cmd." + a) for a in ACTIONS]


@app_step("a test runs each one with the keyboard only")
def us12_10b(context):
    # Every action has its line in the one bar (NAVIGATION 3), and Enter runs the line in hand (US-12/AC8).
    x = context.ui
    missing = []
    for label in context.actions:
        part = label.replace("…", "").strip()
        x.key("cmd+k")
        x.bar_field()
        x.key("cmd+a")
        x.type(">" + part)
        try:
            # the exact line: "Copy" is not "Copy Path"; a key may follow
            # An item with a submenu ("Sort By") stands as one line per choice: "Sort By: Name".
            exact = re.compile(re.escape(part) + r"\s*(…)?\s*([,⌘⌥⌃⇧:].*)?", re.I)
            eventually(lambda: any(exact.fullmatch(t.strip()) for n in x.all(prefix="bar.line:")
                                   for t in x.texts_of(n)), part, 2)
        except AssertionError:
            missing.append(label)
        x.key("escape")
        x.gone(ident="bar.field")
    # and one of them is run, to see that Enter on its line does it
    x.key("cmd+k")
    x.bar_field()
    x.key("cmd+a")
    x.type(">" + T("cmd.selectAll"))
    time.sleep(0.5)
    x.key("return")
    x.wait_state(lambda s: "a.txt" in s["panes"]["left"]["selected"], "Select All ran from the one bar")
    context.missing = missing


@app_step("every action of the list was reached")
def us12_10c(context):
    assert not context.missing, f"not reached with the keyboard: {context.missing}"


@app_step("a folder of 20,000 items")
def us12_11a(context):
    x = context.ui
    x.mkdir("home/big")
    for i in range(20000):
        os.close(os.open(x.path(f"home/big/{'abcdefghij'[i % 10]}{i:05}"), os.O_CREAT, 0o644))
    x.show(left=x.path("home/big"))
    x.wait_state(lambda s: s["panes"]["left"].get("rows") == 20000, "20000 rows", 20)


@app_step("the user types one letter in the one bar")
def us12_11b(context):
    x = context.ui
    context.ms = []
    for i in range(20):
        before = len([t for t in x.seen("time") if t.get("what") == "filterShown"])
        x.type("abcdefghij"[i % 10])
        got = eventually(lambda: [t for t in x.seen("time") if t.get("what") == "filterShown"][before:],
                         "a filterShown time")
        context.ms.append(got[-1]["ms"])
        x.key("escape")
        x.gone(ident="bar.field")


@app_step("the filtered list is shown within 200 milliseconds in 95% of 20 runs")
def us12_11c(context):
    assert sorted(context.ms)[18] <= 200, context.ms


@app_step("a filter is active in the left pane")
def us12_12a(context):
    x = context.ui
    x.mkdir("home/g")
    x.write("home/g/one", "1")
    x.write("home/g/two", "2")
    us12_4a(context)


@app_step("the user opens another folder in that pane")
def us12_12b(context):
    x = context.ui
    x.go("left", x.path("home/g"))


@app_step("the new folder shows all its items")
def us12_12c(context):
    context.ui.wait_rows("left", lambda r: sorted(r) == ["one", "two"], "all items")


@app_step("the user types a path that is a file")
def us12_13a(context):
    x = context.ui
    x.write("home/deep/in/file.txt", "f")
    x.show(left=x.home)
    type_path(x, x.path("home/deep/in/file.txt"))
    context.found = ("home/deep/in", "file.txt")


DEJA = unicodedata.normalize("NFD", "Déjà vu.txt")


@app_step('a folder with a file named "Déjà vu.txt", stored with separate accents')
def us12_14a(context):
    items(context, [DEJA, "other.txt"])


@app_step('the user filters on "déjà"')
def us12_14b(context):
    filter_text(context.ui, unicodedata.normalize("NFC", "déjà"))


@app_step("the file is in the list")
def us12_14c(context):
    context.ui.wait_rows("left", lambda r: [unicodedata.normalize("NFC", n) for n in r] == ["Déjà vu.txt"],
                         "only the file")


@app_step("the shortcuts have not been changed")
def us12_15a(context):
    x = context.ui
    for n in ("a", "c", "x", "back", "new", "dup", "up", "tab"):
        x.write(f"home/keys/{n}/inner/{n}.txt", n)
    x.mkdir("home/keys/paste-c", "home/keys/paste-x")
    x.show()


@app_step("the user presses Cmd-A, Cmd-C, Cmd-X, Cmd-V, Cmd-Backspace, Cmd-Shift-N, Cmd-D, Cmd-Up and Cmd-T, "
          "each in a fresh test folder")
def us12_15b(context):
    x = context.ui
    wrong = []

    def at(n):
        x.go("left", x.path(f"home/keys/{n}/inner"))

    def check(key, fn):
        try:
            fn()
        except AssertionError as e:
            wrong.append(f"{key}: {e}"[:300])

    def select_all():
        at("a")
        x.key("cmd+a")
        x.wait_selected("left", ["a.txt"])

    def copy_paste():
        at("c")
        x.select("left", "c.txt")
        x.key("cmd+c")
        x.go("left", x.path("home/keys/paste-c"))
        x.key("cmd+v")
        eventually(lambda: x.path("home/keys/paste-c/c.txt").exists()
                   and x.path("home/keys/c/inner/c.txt").exists(), "a copy was pasted")

    def cut_paste():
        at("x")
        x.select("left", "x.txt")
        x.key("cmd+x")
        x.go("left", x.path("home/keys/paste-x"))
        x.key("cmd+v")
        eventually(lambda: x.path("home/keys/paste-x/x.txt").exists()
                   and not x.path("home/keys/x/inner/x.txt").exists(), "the file moved")

    def trash():
        at("back")
        x.select("left", "back.txt")
        x.key("cmd+delete")
        eventually(lambda: not x.path("home/keys/back/inner/back.txt").exists(), "in the Trash")

    def new_folder():
        at("new")
        x.key("cmd+shift+n")
        eventually(lambda: x.path(f"home/keys/new/inner/{T('name.newFolder')}").is_dir(), "a new folder")
        x.key("escape")

    def duplicate():
        at("dup")
        x.select("left", "dup.txt")
        x.key("cmd+d")
        eventually(lambda: x.path("home/keys/dup/inner/dup copy.txt").exists(), "a duplicate")

    def up():
        at("up")
        x.key("cmd+up")
        x.wait_folder("left", x.path("home/keys/up"))

    def new_tab():
        at("tab")
        x.key("cmd+t")
        x.wait_state(lambda s: len(s["panes"]["left"]["tabs"]) == 2, "a new tab")

    for key, fn in (("Cmd-A", select_all), ("Cmd-C and Cmd-V", copy_paste), ("Cmd-X and Cmd-V", cut_paste),
                    ("Cmd-Backspace", trash), ("Cmd-Shift-N", new_folder), ("Cmd-D", duplicate),
                    ("Cmd-Up", up), ("Cmd-T", new_tab)):
        check(key, fn)
    context.wrong = wrong


@app_step("each key does its action of WRF-R36")
def us12_15c(context):
    assert not context.wrong, context.wrong


@app_step("each of them is in the settings for shortcuts")
def us12_15d(context):
    x = context.ui
    settings_window(x, "set.tab.keys")
    wanted = ["selectAll", "copy", "cut", "paste", "trash", "newFolder", "duplicate", "up", "newTab"]
    missing = []
    for w in wanted:
        label = T("cmd." + w)
        field = x.all(text=T("set.keys.search"))
        if field:
            x.click(field[0])
            x.key("cmd+a")
            x.type(label)
            time.sleep(0.4)
        # the row of this command, not the search field that holds the same words
        def row(w=w):
            return [n for n in x.all(prefix="settings:key:")
                    if n.ident.split(":", 2)[2].removeprefix("cmd.") == w]
        try:
            eventually(row, f"the shortcut row of {w}", 3)
        except AssertionError:
            missing.append(label)
    assert not missing, f"not in the settings for shortcuts: {missing}"


@app_step("the active pane has two tabs")
def us12_16a(context):
    x = context.ui
    x.mkdir("home/A", "home/B")
    x.show(left=x.path("home/A"))
    x.key("cmd+t")
    x.wait_state(lambda s: len(s["panes"]["left"]["tabs"]) == 2, "two tabs")
    x.go("left", x.path("home/B"))


@app_step("the user presses Cmd-W")
def us12_16b(context):
    context.ui.key("cmd+w")


@app_step("that tab is closed and the other one is in front")
def us12_16c(context):
    x = context.ui
    x.wait_state(lambda s: len(s["panes"]["left"]["tabs"]) == 1 and s["panes"]["left"]["tabs"][0]["front"], "one tab")
    x.wait_folder("left", x.path("home/A"))


# ================================================================= US-13
def one_file(context, name, data="x", folder="home/o"):
    x = context.ui
    x.write(f"{folder}/{name}", data)
    x.show(left=x.path(folder))
    x.select("left", name)
    context.name = name
    context.file = x.path(f"{folder}/{name}")


def same(a, b):
    return os.path.realpath(a) == os.path.realpath(str(b))


def opened(x, path, kind="opened"):
    eventually(lambda: [s for s in x.seen(kind) if same(s["path"], path)], f"{kind}: {path}")


@app_step("a selected text file")
def us13_3a(context):
    one_file(context, "text.txt")


@app_step("the user presses Cmd-Down")
def us13_3b(context):
    context.ui.key("cmd+down")


@app_step("the file is open in its default app")
def us13_3c(context):
    opened(context.ui, context.file)


@app_step("a selected folder")
def us13_4a(context):
    x = context.ui
    x.write("home/o/sub/in.txt", "i")
    x.show(left=x.path("home/o"))
    x.select("left", "sub")


@app_step("the user double-clicks on it")
def us13_4b(context):
    x = context.ui
    time.sleep(0.6)
    x.click_row("left", getattr(context, "target", "sub"), count=2)


@app_step("the pane shows that folder")
def us13_4c(context):
    context.ui.wait_folder("left", context.ui.path("home/o/sub"))


@app_step("a selected file and no ghost files")
def us13_5a(context):
    one_file(context, "plain.txt")


def rename_field(x, name):
    return x.get(text=T("rename.field.aria", name=name))


@app_step("the name of the file is ready to be typed, and the file is not opened")
def us13_5b(context):
    x = context.ui
    rename_field(x, "plain.txt")
    time.sleep(0.5)
    assert not x.seen("opened"), x.seen("opened")


@app_step("ghost files with a choice for every clash are shown in the other pane, and a file is selected "
          "in the active pane")
def us13_6a(context):
    clash(context)
    choose_all(context.ui)


@app_step("the plan runs, and no name is opened for typing")
def us13_6b(context):
    x = context.ui
    eventually(lambda: x.path("home/dst/a.txt").read_text() == "new a.txt"
               and x.path("home/dst/b.txt").read_text() == "new b.txt", "the plan ran")
    for n in ("a.txt", "b.txt"):
        assert not x.all(text=T("rename.field.aria", name=n)), "a name is open for typing"


@app_step("2 selected items")
def us13_9a(context):
    x = context.ui
    x.write("home/o/one.txt", "1")
    x.write("home/o/two.txt", "2")
    x.show(left=x.path("home/o"))
    x.select("left", "one.txt", "two.txt")


@app_step('the user picks "Copy Path" and pastes in a text field')
def us13_9b(context):
    x = context.ui
    subprocess.run("pbcopy </dev/null", shell=True, check=True)
    x.menu("cmd.copyPath")
    x.says("2 paths copied")
    open_bar(x)
    x.key("cmd+a")
    x.key("cmd+v")
    time.sleep(0.5)
    context.pasted = " ".join(x.texts_of(x.bar_field()))  # what stands in the field


@app_step("the text has the 2 full paths")
def us13_9c(context):
    x = context.ui
    for name in ("one.txt", "two.txt"):
        wanted = str(x.path(f"home/o/{name}"))
        assert wanted in context.pasted or os.path.realpath(wanted) in context.pasted, context.pasted


@app_step('the user picks "Share"')
def us13_11a(context):
    context.ui.row_menu("left", context.name, "cmd.share")


@app_step("the share menu of macOS is shown for that file, and nothing was sent")
def us13_11b(context):
    x = context.ui
    got = x.wait_seen("share")
    assert [os.path.realpath(p) for p in got["paths"]] == [os.path.realpath(context.file)], got
    assert not x.seen("connection")


@app_step('the user picked "Cut" for a file and never pasted it')
def us13_13a(context):
    one_file(context, "cut.txt", "c")
    context.ui.key("cmd+x")


@app_step("the user quits Werf")
def us13_13b(context):
    x = context.ui
    x.key("cmd+q")
    if "AC_US-13_AC13" in context.scenario.effective_tags:
        x.ended()
    else:
        # other stories (US-16, US-17, US-20): Werf ends, or it shows the quit question
        eventually(lambda: x.app.proc.poll() is not None or x.all(ident="quit.now"), "Werf ends or asks")


@app_step("the file is still in its folder")
def us13_13c(context):
    assert context.file.read_text() == "c"


@app_step("a file photo.jpg")
def us13_15a(context):
    one_file(context, "photo.jpg")


@app_step('the part "photo" is selected, and ".jpg" is not')
def us13_15b(context):
    x = context.ui
    rename_field(x, "photo.jpg")
    eventually(lambda: macax.attr(macax.attr(x.app.el, "AXFocusedUIElement"), "AXSelectedText") == "photo",
               "the part photo is selected")


ODD = "$(touch made-up).txt"


@app_step('a file named "$(touch made-up).txt"')
def us13_16a(context):
    x = context.ui
    x.write(f"home/o/{ODD}", "x")
    x.show(left=x.path("home/o"))
    context.file = x.path(f"home/o/{ODD}")


@app_step("the user opens it with a double click")
def us13_16b(context):
    context.ui.click_row("left", ODD, count=2)


@app_step("the file is open in its default app, and no file named made-up exists")
def us13_16c(context):
    x = context.ui
    opened(x, context.file)
    time.sleep(0.5)
    from pathlib import Path
    for place_ in (x.root, x.path("home"), x.path("home/o"), Path.home(), Path("/")):
        assert not (place_ / "made-up").exists(), f"made-up exists in {place_}"


@app_step("the user has just moved a file, and is now typing the new name of another file")
def us13_17a(context):
    x = context.ui
    x.write("home/src/moved.txt", "m")
    x.write("home/src/named.txt", "n")
    x.mkdir("home/dst")
    x.show(left=x.path("home/src"), right=x.path("home/dst"))
    x.select("left", "moved.txt")
    x.key("f6")
    eventually(lambda: x.path("home/dst/moved.txt").exists(), "moved")
    x.select("left", "named.txt")
    x.key("return")
    rename_field(x, "named.txt")
    x.type("typed")
    eventually(lambda: macax.attr(macax.attr(x.app.el, "AXFocusedUIElement"), "AXValue") == "typed.txt",
               "the field holds the typed name")


@app_step("the user presses Cmd-Z")
def us13_17b(context):
    context.ui.key("cmd+z")


@app_step("only the typed text changes, and the moved file stays in its new place")
def us13_17c(context):
    x = context.ui
    eventually(lambda: macax.attr(macax.attr(x.app.el, "AXFocusedUIElement"), "AXValue") != "typed.txt",
               "the typed text changed")
    focused = macax.attr(x.app.el, "AXFocusedUIElement")
    assert macax.attr(focused, "AXRole") in ("AXTextField", "AXTextArea"), "the name field is closed or lost the keyboard"
    time.sleep(0.7)
    assert x.path("home/dst/moved.txt").exists() and not x.path("home/src/moved.txt").exists()
    assert x.path("home/src/named.txt").exists()


@app_step("an app in the folder Applications, which on disk is a folder")
def us13_19a(context):
    x = context.ui
    x.write("home/Applications/Fake.app/Contents/Info.plist",
            '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleExecutable</key>'
            '<string>fake</string><key>CFBundlePackageType</key><string>APPL</string></dict></plist>')
    x.write("home/Applications/Fake.app/Contents/MacOS/fake", "#!/bin/sh\n")
    x.show(left=x.path("home/Applications"))
    names = x.wait_rows("left", lambda r: any(n.startswith("Fake") for n in r), "the app")
    context.target = [n for n in names if n.startswith("Fake")][0]


@app_step("the app is started, and the pane keeps its folder")
def us13_19b(context):
    x = context.ui
    opened(x, x.path("home/Applications/Fake.app"), "started")
    x.wait_folder("left", x.path("home/Applications"))


@app_step("a selected file in a pane")
def us13_20a(context):
    one_file(context, "shown.txt")


@app_step('the user picks "Show in Finder" in the right-click menu')
def us13_20b(context):
    context.ui.row_menu("left", context.name, "cmd.showInFinder")


@app_step("a Finder window shows the folder with that file selected")
def us13_20c(context):
    # 5.9: the test build writes what it would ask Finder to show
    opened(context.ui, context.file, "revealed")


# ================================================================= US-14
def key_control(x, command):
    """The control of the shortcut of a command in the settings (settings:key:<command>)."""
    settings_window(x, "set.tab.keys")
    search = x.all(text=T("set.keys.search"))
    if search:
        x.click(search[0])
        x.key("cmd+a")
        x.type(T("cmd." + command))
        time.sleep(0.5)
    hits = eventually(lambda: [n for n in x.all(prefix="settings:key:") if command.lower() in n.ident.lower()],
                      f"the shortcut of {command}")
    return hits[0]


def set_key(x, command, combo):
    x.click(key_control(x, command))
    time.sleep(0.3)
    x.key(combo)
    time.sleep(0.5)


@app_step("the second pane has the key Cmd-\\ as its shortcut")
def us14_1a(context):
    context.ui.start()


@app_step("the user changes it to a free key in the settings")
def us14_1b(context):
    x = context.ui
    set_key(x, "secondPane", "cmd+alt+y")
    x.key("cmd+w")


def press_and_expect(x, combo, shown):
    x.key(combo)
    time.sleep(0.5)
    x.wait_state(lambda s: s["panes"]["right"]["shown"] == shown, f"after {combo} the second pane shown={shown}")


@app_step("the new key hides the second pane, also after a restart")
def us14_1c(context):
    x = context.ui
    press_and_expect(x, "cmd+alt+y", False)
    press_and_expect(x, "cmd+alt+y", True)
    x.restart()
    press_and_expect(x, "cmd+alt+y", False)


@app_step("the old key does nothing")
def us14_1d(context):
    x = context.ui
    press_and_expect(x, "cmd+alt+y", True)
    x.key("cmd+\\")
    time.sleep(1)
    assert x.pane("right")["shown"], "the old key still works"


@app_step("a key that another action already has")
def us14_2a(context):
    context.ui.start()
    context.taken = "cmd+d"


@app_step("the user sets it for the second pane")
def us14_2b(context):
    set_key(context.ui, "secondPane", context.taken)


@app_step("Werf refuses it, names the other action, and the old key still works")
def us14_2c(context):
    x = context.ui
    x.says("already belongs to " + T("cmd.duplicate"))
    x.key("escape")
    x.key("cmd+w")
    press_and_expect(x, "cmd+\\", False)


@app_step("the setting for ghost files is 10 items")
def us14_3a(context):
    x = context.ui
    for i in range(4):
        x.write(f"home/src/g{i}", "g")
    x.mkdir("home/dst")
    x.show(left=x.path("home/src"), right=x.path("home/dst"))


@app_step("the user changes it to 3")
def us14_3b(context):
    x = context.ui
    settings_window(x, "set.tab.general")
    field = ghost_field(x)
    assert macax.attr(field.el, "AXValue") in ("10", 10), macax.attr(field.el, "AXValue")
    set_field(x, field, "3")
    x.key("cmd+w")


@app_step("a copy of 4 items shows ghost files first")
def us14_3c(context):
    x = context.ui
    x.make_active("left")
    x.key("cmd+a")
    x.wait_selected("left", [f"g{i}" for i in range(4)])
    x.key("f5")
    x.get(ident="ghost.go")
    time.sleep(0.3)
    assert not x.path("home/dst/g0").exists()


@app_step("the Mac has no network")
def us14_6a(context):
    context.ui.settings(network="offline")


@app_step("the user browses, copies, moves, filters and undoes on a local disk")
def us14_6b(context):
    x = context.ui
    x.write("home/src/c.txt", "c")
    x.write("home/src/m.txt", "m")
    x.mkdir("home/dst")
    x.show(left=x.path("home/src"), right=x.path("home/dst"))
    context.offline_errors = []
    try:
        x.wait_rows("left", lambda r: r == ["c.txt", "m.txt"], "browse")
        x.select("left", "c.txt")
        x.key("f5")
        eventually(lambda: x.path("home/dst/c.txt").read_text() == "c", "copy")
        x.select("left", "m.txt")
        x.key("f6")
        eventually(lambda: x.path("home/dst/m.txt").exists() and not x.path("home/src/m.txt").exists(), "move")
        filter_text(x, "zz")
        x.wait_rows("left", lambda r: r == [], "filter")
        x.key("escape")
        x.gone(ident="bar.field")
        x.key("cmd+z")
        eventually(lambda: x.path("home/src/m.txt").exists() and not x.path("home/dst/m.txt").exists(), "undo")
    except AssertionError as e:
        context.offline_errors.append(str(e))


@app_step("each action ends with the same result as with a network")
def us14_6c(context):
    assert not context.offline_errors, context.offline_errors
    assert not context.ui.seen("connection"), context.ui.seen("connection")


def unlabelled(x):
    return x.app.unlabelled_controls()


def view(x, name):
    """Brings one main view on screen."""
    x.mkdir("home/v/dst")
    for n in ("a.txt", "b.txt"):
        x.write(f"home/v/src/{n}", n)
        x.write(f"home/v/dst/{n}", "old")
    if name == "quit question" or name == "copies and moves":
        from types import SimpleNamespace
        c = SimpleNamespace(ui=x)
        copy_running(c)
        if name == "quit question":
            x.key("cmd+q")
            x.get(ident="quit.finish")
        else:
            x.menu("cmd.queue")
            x.get(ident="queue")
        return
    x.show(left=x.path("home/v/src"), right=x.path("home/v/dst"))
    if name == "window":
        x.get(ident="places")
        x.get(ident="sidebar")
    elif name == "one bar":
        open_bar(x, "a")
    elif name == "settings":
        settings_window(x)
    elif name.startswith("settings "):
        settings_window(x, "set.tab." + name.split()[1])
    elif name == "ghost files":
        x.select("left", "a.txt", "b.txt")
        x.key("f5")
        x.get(ident="ghost.go")
    elif name == "recent moves":
        x.select("left", "a.txt")
        x.key("cmd+delete")
        x.says("moved to the Trash")
        x.key("cmd+alt+z")
        x.get(ident="moves")
    elif name == "delete question":
        x.select("left", "a.txt")
        x.key("cmd+alt+delete")
        x.get(ident="common.cancel")


@app_step("Werf shows the {name} view")
def a11y_view(context, name):
    view(context.ui, name)
    time.sleep(0.5)


@app_step("every control of the view has a name for VoiceOver")
def a11y_check(context):
    bad = unlabelled(context.ui)
    assert not bad, f"{len(bad)} controls without a name: {bad[:25]}"


@app_step("every control of phase 1")
def us14_8a(context):
    pass


@app_step("the accessibility test runs")
def us14_8b(context):
    x = context.ui
    view(x, "window")
    context.bad = [f"window: {b}" for b in unlabelled(x)]
    context.states = {i: x.get(ident=f"toolbar:tool.{i}").names for i in ("hidden", "sidebar", "places", "secondPane")}
    for name, open_it, close_it in (
            ("one bar", lambda: open_bar(x, "a"), lambda: x.key("escape")),
            ("ghost files", lambda: (x.key("escape"), x.select("left", "a.txt", "b.txt"), x.key("f5"),
                                     x.get(ident="ghost.go")), lambda: x.key("escape")),
            ("settings", lambda: settings_window(x), lambda: x.key("cmd+w"))):
        open_it()
        time.sleep(0.5)
        context.bad += [f"{name}: {b}" for b in unlabelled(x)]
        close_it()


@app_step("each control has a VoiceOver label")
def us14_8c(context):
    assert not context.bad, context.bad[:25]


@app_step("each state that is shown by colour is also shown by a shape or text")
def us14_8d(context):
    # What the tree can show: on and off as a value. Shapes are looked at by the owner (build profile).
    for name, texts in context.states.items():
        assert T("state.on") in texts or T("state.off") in texts, f"the button {name} has no on or off: {texts}"


@app_step("test files with known odd names were copied, renamed and deleted")
def us14_10a(context):
    x = context.ui
    names = ["zq-odd name €.txt", "zq-second'\"quote.txt"]
    for n in names:
        x.write(f"home/zqsrc/{n}", "n")
    x.mkdir("home/zqdst")
    x.show(left=x.path("home/zqsrc"), right=x.path("home/zqdst"))
    x.select("left", names[0])
    x.key("f5")
    eventually(lambda: x.path(f"home/zqdst/{names[0]}").exists(), "copied")
    x.select("left", names[1])
    x.key("return")
    x.type("zq-renamed")
    x.key("return")
    eventually(lambda: x.path("home/zqsrc/zq-renamed.txt").exists(), "renamed")
    x.select("left", names[0])
    x.key("cmd+delete")
    eventually(lambda: not x.path(f"home/zqsrc/{names[0]}").exists(), "deleted")
    time.sleep(1)


@app_step("a person searches the log for those names and paths")
def us14_10b(context):
    x = context.ui
    x.quit()
    logs = list(x.path("state/log").glob("werf*.log"))
    assert logs, "there is no log in state/log"
    context.log = "".join(p.read_text(errors="replace") for p in logs)


@app_step("the log has 0 of them, and it has the kind and the result of each action")
def us14_10c(context):
    log = context.log
    for word in ("zq-", "zqsrc", "zqdst", str(context.ui.root)):
        assert word not in log, f"the log holds {word}"
    events = [json.loads(line) for line in log.splitlines() if line.strip()]
    done = {e.get("kind") for e in events if e.get("result") == "done"}
    for kind in ("copy", "rename", "trash"):
        assert kind in done, f"no done event of kind {kind}: {events[-10:]}"


@app_step("a file changed at 14:00 and the fake clock at 14:10")
def us14_12a(context):
    import calendar
    x = context.ui
    x.settings(now="2026-12-23T14:10:00Z", timeZone="UTC")
    x.write("home/t/f.txt", "f")
    at = calendar.timegm((2026, 12, 23, 14, 0, 0))
    os.utime(x.path("home/t/f.txt"), (at, at))
    x.show(left=x.path("home/t"))
    eventually(lambda: re.search(r"(?<!\d)(14:00|0?2:00\s*[Pp])", x.part("left", "f.txt", "changed")), "14:00")


@app_step("the time zone changes by 1 hour")
def us14_12b(context):
    context.ui.settings(timeZone="Europe/Brussels")


@app_step("the list shows the time of the file in the new zone, right to 1 second")
def us14_12c(context):
    x = context.ui
    eventually(lambda: re.search(r"(?<!\d)(15:00|0?3:00\s*[Pp])", x.part("left", "f.txt", "changed")), "15:00")


@app_step("Werf is killed while it saves the settings")
def us14_13a(context):
    x = context.ui
    x.start()
    x.send("killAtSave", file="settings", point="before")
    settings_window(x, "set.tab.general")
    field = ghost_field(x)
    set_field(x, field, "3")
    x.ended(10)


# "the user opens Werf" is in the first file


@app_step("the settings are those of before or after the change, complete")
def us14_13b(context):
    x = context.ui
    path = x.path("config/settings.json")
    if path.exists():
        data = json.loads(path.read_text())
        assert data["format"] == "werf.settings", data
    settings_window(x, "set.tab.general")
    assert str(macax.attr(ghost_field(x).el, "AXValue")) in ("10", "3")


@app_step("Werf is open and has a changed setting that is not saved yet")
def us14_14a(context):
    x = context.ui
    x.mkdir("home/p/Synced", "home/p/Mine")
    x.show(left=x.path("home/p"))
    x.row_menu("left", "Mine", "cmd.addPlace")
    place(x, "Mine")
    eventually(lambda: "Mine" in x.path("config/places.json").read_text(), "places.json is saved", 10)
    x.settings(holdSaves=["settings"])
    settings_window(x, "set.tab.general")
    set_field(x, ghost_field(x), "3")
    x.key("cmd+w")


@app_step("a sync app replaces places.json with a version that has 1 more place")
def us14_14b(context):
    """The new entry is a copy of Werf's own entry for one folder, pointed at another one, with a new id."""
    x = context.ui
    path = x.path("config/places.json")
    data = json.loads(path.read_text())
    mine = [e for e in data["entries"] if "Mine" in json.dumps(e)][0]
    new = json.loads(json.dumps(mine).replace("Mine", "Synced"))
    new["id"] = str(uuid.uuid4())
    new["changed"] = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    data["entries"].append(new)
    tmp = path.with_suffix(".sync")
    tmp.write_text(json.dumps(data))
    os.replace(tmp, path)


@app_step("Werf reads the file")
def us14_14c(context):
    time.sleep(0.5)


@app_step("the row shows the new place, and the changed setting is still there")
def us14_14d(context):
    x = context.ui
    place(x, "Synced")
    settings_window(x, "set.tab.general")
    assert str(macax.attr(ghost_field(x).el, "AXValue")) == "3"


@app_step("the data folder and the state folder of Werf")
def us14_15a(context):
    x = context.ui
    x.mkdir("home/p/Mine")
    x.show(left=x.path("home/p"))
    x.row_menu("left", "Mine", "cmd.addPlace")
    x.select("left", "Mine")
    x.key("cmd+d")
    eventually(lambda: x.path("home/p/Mine copy").exists(), "a duplicate")
    time.sleep(1)
    x.quit()


@app_step("a test reads the rights of both folders and of their files")
def us14_15b(context):
    x = context.ui
    context.open_rights = []
    context.files = 0
    for top in ("config", "state"):
        for p in [x.path(top), *x.path(top).rglob("*")]:
            if p.is_file():
                context.files += 1
            mode = stat.S_IMODE(p.lstat().st_mode)
            if mode & 0o077:
                context.open_rights.append(f"{p.relative_to(x.root)} {oct(mode)}")


@app_step("only the user can read them")
def us14_15c(context):
    assert context.files, "Werf wrote no file"
    assert not context.open_rights, context.open_rights
