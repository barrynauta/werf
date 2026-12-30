"""App steps of run 3, writer w1: US-15 (the boat) and US-22."""
import json
import os
import re
import subprocess
import time
from pathlib import Path

import macax
import ui3
import werf
from standin import StandIn
from ui import T, eventually, fixed
from uisteps import app_step, drag_row, set_field, settings_window, side_item, side_items


def real(p):
    return os.path.realpath(str(p))


def screen_has(x, text, timeout=5.0):
    return x.says(text, timeout)


# ---------------------------------------------------------------- the boat: helpers
def put_on_boat(context, folder, names, total):
    """Selects the files in the left pane and presses Cmd-B; waits until the boat holds `total` items."""
    x = context.ui
    if not x.running():
        x.show(left=folder)
    else:
        x.go("left", folder)
    x.select("left", *names)
    x.key("cmd+b")
    ui3.wait_boat(x, lambda b: len(b["items"]) == total, f"the boat holds {total} items", 15)


def make(context, rels, size=None):
    x = context.ui
    out = []
    for rel in rels:
        x.write(rel, rel if size is None else None, size)
        out.append(x.path(rel))
    return out


def boat_names(x):
    return sorted(os.path.basename(p) for p in ui3.boat_paths(x))


def three_on_boat(context):
    """3 items from two folders on the boat."""
    make(context, ["home/a/one.txt", "home/a/two.txt", "home/b/three.txt"])
    x = context.ui
    put_on_boat(context, x.path("home/a"), ["one.txt", "two.txt"], 2)
    put_on_boat(context, x.path("home/b"), ["three.txt"], 3)
    context.originals = {"one.txt": "home/a/one.txt", "two.txt": "home/a/two.txt", "three.txt": "home/b/three.txt"}


def target(context, rel="home/target"):
    x = context.ui
    x.mkdir(rel)
    x.go("left", x.path(rel))
    context.target = rel


def launch(x, key):
    """Picks an item of the menu of "Launch"."""
    x.click(x.get(ident="boat.launch"))

    def find():
        return x.all(ident=key) or x.all(ident=key, menus=True) or \
            [n for n in x.all(role="AXMenuItem", menus=False) if any(m.startswith(T(key)) for m in n.names)]
    item = eventually(find, f"the Launch menu has {T(key)}")[0]
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")
    time.sleep(0.5)


def same_content(context, rel_now, rel_was):
    p = context.ui.path(rel_now)
    assert p.is_file() and p.read_text() == rel_was, f"{rel_now}: {p.exists()}"


def moved_to_target(context, names, timeout=10):
    x = context.ui

    def done():
        for n in names:
            assert x.path(f"{context.target}/{n}").is_file(), f"{n} is not in {context.target}"
            assert not x.path(context.originals[n]).exists(), f"{n} is still at its old place"
        return True
    eventually(done, f"{names} are moved", timeout)
    for n in names:
        same_content(context, f"{context.target}/{n}", context.originals[n])


def panel_row(x, name):
    ui3.open_boat_panel(x)
    return eventually(lambda: ui3.boat_items(x).get(name), f"the row {name} in the panel of the boat")


def shown_missing(x, names):
    ui3.open_boat_panel(x)
    for name in names:
        eventually(lambda: T("boat.missing") in " | ".join(x.texts_of(panel_row(x, name))),
                   f"{name} is marked '{T('boat.missing')}' in the panel")


def close_panel(x):
    if x.all(ident="boat.panel"):
        x.key("escape")
        if x.all(ident="boat.panel"):
            panel = x.get(ident="boat.panel")
            close = [n for n in macax.nodes(panel.el) if n.ident == "common.close"]
            x.press(close[0])
        x.gone(ident="boat.panel")


# ---------------------------------------------------------------- US-15
@app_step("the boat is empty, and 2 files are selected in a pane")
def a1(context):
    x = context.ui
    x.write("home/a/one.bin", size=2_000_000)
    x.write("home/a/two.bin", size=3_000_000)
    x.show(left=x.path("home/a"))
    assert not ui3.boat(x)["items"]
    x.says(T("boat.empty"))
    x.select("left", "one.bin", "two.bin")


@app_step("the user drags them onto the boat")
def a1w(context):
    x = context.ui
    drag_row(x, "left", "one.bin", x.point("boat"))


@app_step("the boat says that it holds 2 items, with their total size")
def a1t(context):
    x = context.ui
    ui3.wait_boat(x, lambda b: len(b["items"]) == 2, "2 items on the boat")
    want = re.escape(T("boat.load", n=2, size="@")).replace("@", r"5([.,]0)?\s*MB")

    def says():
        text = ui3.boat_load_text(x).replace("\u00a0", " ").replace("\u202f", " ")
        assert re.search(want, text), f"the boat says: {text!r}"
        return True
    eventually(says, "the line of the boat says 2 on board, 5 MB")
    assert ui3.boat(x)["bytes"] == 5_000_000, ui3.boat(x)


@app_step("both files are still in their folder")
def a1t2(context):
    x = context.ui
    assert x.path("home/a/one.bin").stat().st_size == 2_000_000
    assert x.path("home/a/two.bin").stat().st_size == 3_000_000


@app_step("2 files in one folder are on the boat")
def a2(context):
    make(context, ["home/a/one.txt", "home/a/two.txt", "home/b/three.txt"])
    put_on_boat(context, context.ui.path("home/a"), ["one.txt", "two.txt"], 2)


@app_step('the user adds 1 file from another folder with "Put on the Boat"')
def a2w(context):
    x = context.ui
    x.go("left", x.path("home/b"))
    x.row_menu("left", "three.txt", "cmd.putOnBoat")


@app_step("the boat holds 3 items")
def a2t(context):
    x = context.ui
    ui3.wait_boat(x, lambda b: len(b["items"]) == 3, "3 items on the boat")
    assert boat_names(x) == ["one.txt", "three.txt", "two.txt"], boat_names(x)
    want = T("boat.load", n=3, size="@").split("@")[0]
    eventually(lambda: want in ui3.boat_load_text(x), f"the boat says {want!r}")


@app_step("3 items are on the boat")
def a3(context):
    three_on_boat(context)
    context.boat_before = sorted(map(real, ui3.boat_paths(context.ui)))


@app_step("the same 3 items are on the boat")
def a3t(context):
    x = context.ui
    ui3.wait_boat(x, lambda b: sorted(real(i["path"]) for i in b["items"]) == context.boat_before,
                  f"the boat holds {context.boat_before}")
    ui3.open_boat_panel(x)
    eventually(lambda: sorted(ui3.boat_items(x)) == ["one.txt", "three.txt", "two.txt"], "3 rows in the panel")


@app_step("3 items from two folders are on the boat, and a third folder is open in the active pane")
def a4(context):
    three_on_boat(context)
    target(context)


@app_step('the user picks "Move here" under "Launch"')
def a4w(context):
    launch(context.ui, "boat.moveHere")


@app_step('the user picks "Move here"')
def a7w(context):
    launch(context.ui, "boat.moveHere")


@app_step("the 3 items are in the third folder")
def a4t(context):
    moved_to_target(context, ["one.txt", "two.txt", "three.txt"])


@app_step("the boat is empty")
def a4t2(context):
    x = context.ui
    ui3.wait_boat(x, lambda b: not b["items"], "the boat is empty")
    x.says(T("boat.empty"))


@app_step("3 items are on the boat, and another folder is open in the active pane")
def a5(context):
    three_on_boat(context)
    target(context)


@app_step('the user picks "Copy here" under "Launch"')
def a5w(context):
    launch(context.ui, "boat.copyHere")


@app_step("the folder has a copy of the 3 items, and the originals are in their place")
def a5t(context):
    x = context.ui
    eventually(lambda: all(x.path(f"{context.target}/{n}").is_file() for n in context.originals), "3 copies", 10)
    time.sleep(0.5)
    for n, rel in context.originals.items():
        same_content(context, f"{context.target}/{n}", rel)
        same_content(context, rel, rel)


@app_step("the 3 items are still on the boat")
def a5t2(context):
    x = context.ui
    time.sleep(1)
    assert sorted(map(real, ui3.boat_paths(x))) == sorted(real(x.path(r)) for r in context.originals.values()), \
        ui3.boat_paths(x)


@app_step('3 items from two folders were moved with "Move here"')
def a6(context):
    three_on_boat(context)
    target(context)
    launch(context.ui, "boat.moveHere")
    moved_to_target(context, ["one.txt", "two.txt", "three.txt"])
    ui3.wait_boat(context.ui, lambda b: not b["items"], "the boat is empty")


@app_step("the 3 items are back in their own folders")
def a6t(context):
    x = context.ui

    def back():
        for n, rel in context.originals.items():
            assert x.path(rel).is_file(), f"{rel} is not back"
            assert not x.path(f"{context.target}/{n}").exists(), f"{n} is still in the target"
        return True
    eventually(back, "all 3 are back", 10)
    for rel in context.originals.values():
        same_content(context, rel, rel)


@app_step("one of them was deleted by another program")
def a7a(context):
    x = context.ui
    os.remove(x.path("home/b/three.txt"))
    context.gone_name = "three.txt"
    target(context)


@app_step("the 2 others are moved")
def a7t(context):
    x = context.ui
    names = [n for n in context.originals if n != context.gone_name]
    moved_to_target(context, names)


@app_step("the third is shown as missing and is named in the result")
def a7t2(context):
    x = context.ui
    eventually(lambda: not x.path(f"{context.target}/three.txt").exists(), "three.txt is not made")
    result_says(x, context.gone_name, "reason.gone")
    ui3.wait_boat(x, lambda b: [(os.path.basename(i["path"]), i["missing"]) for i in b["items"]] ==
                  [("three.txt", True)], "three.txt stays on the boat, missing")
    shown_missing(x, ["three.txt"])


def result_says(x, name, reason):
    """The result names the item with its reason: one line `msg.itemFailed`, or a list that holds both."""
    def named():
        blob = " | ".join(x.screen())
        assert T("msg.itemFailed", name=name, reason=T(reason)) in blob or \
            (T("result.left") in blob and name in blob and T(reason) in blob), blob[-700:]
        return True
    eventually(named, f"the result names {name} with the reason '{T(reason)}'", 8)


def claude_tab(context, name="boat-shed", folder="home/work"):
    """A Claude tab in Werf whose stand-in is at an empty prompt."""
    x = context.ui
    si = context.si
    si.write_config(name=name)
    ui3.new_claude(x)
    s = si.attach()
    s.sname = name
    ui3.wait_screen(x, ">", "the prompt of the stand-in")
    ui3.wait_session(x, name, 10, state="turn")
    return s


def claude_setup(context):
    context.si = StandIn(context.ui)
    context.si.setup(name="boat-shed")
    context.ui.mkdir("home/work")


def two_on_boat(context):
    make(context, ["home/a/one.txt", "home/a/two.txt"])
    put_on_boat(context, context.ui.path("home/a"), ["one.txt", "two.txt"], 2)
    context.sent = sorted(real(context.ui.path(f"home/a/{n}")) for n in ("one.txt", "two.txt"))


def quoted(text):
    return sorted(real(p) for p in re.findall(r"'([^']*)'", text))


def paths_at_prompt(context, s):
    def there():
        got = "".join(k.get("paste", "") + k.get("text", "") for k in s.keys())
        assert quoted(got) == context.sent, f"the prompt got {got!r}"
        return got
    return eventually(there, "the paths stand at the prompt", 10)


@app_step("2 items are on the boat, and one Claude tab is open, with an empty prompt")
def a8(context):
    claude_setup(context)
    two_on_boat(context)
    context.s = claude_tab(context)


@app_step('the user picks "Send to Claude"')
def a8w(context):
    x = context.ui
    subprocess.run(["pbcopy"], input=b"", check=True)
    launch(x, "boat.toClaude")


@app_step("the 2 paths stand at the prompt as text")
def a8t(context):
    paths_at_prompt(context, context.s)
    ui3.wait_screen(context.ui, "two.txt", "the paths are on screen in the tab")


@app_step("nothing is sent until the user presses Enter there")
def a8t2(context):
    x = context.ui
    s = context.s
    time.sleep(1.5)
    assert not s.lines() and not [k for k in s.keys() if k.get("enter")], f"something was sent: {s.keys()}"
    ui3.focus_terminal(x)
    x.key("return")
    eventually(lambda: s.lines() and quoted(s.lines()[0]) == context.sent, "Enter sends the two paths")


@app_step("2 files are on the boat")
def a9(context):
    two_on_boat(context)


@app_step('the user picks "AirDrop"')
def a9w(context):
    launch(context.ui, "boat.airDrop")


@app_step("the AirDrop window of macOS opens with the 2 files")
def a9t(context):
    line = context.ui.wait_seen("airDrop")
    assert sorted(map(real, line["paths"])) == context.sent, line


@app_step("the sidebar is hidden, and 1 file is selected")
def a10(context):
    x = context.ui
    make(context, ["home/a/one.txt", "home/a/two.txt"])
    x.show(left=x.path("home/a"))
    x.menu("cmd.sidebar")
    x.wait_state(lambda s: not s["window"]["sidebar"], "the sidebar is hidden")
    x.select("left", "one.txt")


@app_step('the user picks "Put on the Boat" in the one bar')
def a10w(context):
    x = context.ui
    x.key("cmd+k")
    x.bar_field()
    x.type(">" + T("cmd.putOnBoat"))      # ">" is the one bar's way to a command
    eventually(lambda: x.all(prefix="bar.line:", text=T("cmd.putOnBoat")) or
               x.all(prefix="bar.result:", text=T("cmd.putOnBoat")), "the one bar offers Put on the Boat")
    x.key("return")


@app_step("the file is on the boat, and a message says so")
def a10t(context):
    x = context.ui
    ui3.wait_boat(x, lambda b: [real(i["path"]) for i in b["items"]] == [real(x.path("home/a/one.txt"))],
                  "one.txt is on the boat")
    x.says(T("boat.added", what="one.txt"))


@app_step("the boat holds one small file")
def a11(context):
    x = context.ui
    x.write("home/a/small.bin", size=1000)
    x.write("home/a/large.bin", size=20_000_000)
    put_on_boat(context, x.path("home/a"), ["small.bin"], 1)
    ui3.wait_boat(x, lambda b: b["step"] == 1 and b["bytes"] == 1000, "the boat lies at step 1")


@app_step("the user adds a file that brings the total size into the next step")
def a11w(context):
    x = context.ui
    x.select("left", "large.bin")
    x.key("cmd+b")


@app_step("the boat lies one step deeper")
def a11t(context):
    x = context.ui
    ui3.wait_boat(x, lambda b: b["step"] == 2, "the boat lies at step 2")
    x.get(ident="boat.picture")


@app_step("an item is already on the boat")
def a12(context):
    make(context, ["home/a/one.txt"])
    put_on_boat(context, context.ui.path("home/a"), ["one.txt"], 1)


@app_step("the user drops it there again")
def a12w(context):
    x = context.ui
    drag_row(x, "left", "one.txt", x.point("boat"))
    # the drop has arrived: Werf says that it is there already
    x.says(T("boat.already", what="one.txt"))


@app_step("the boat holds it once")
def a12t(context):
    x = context.ui
    time.sleep(0.5)
    assert [real(p) for p in ui3.boat_paths(x)] == [real(x.path("home/a/one.txt"))], ui3.boat_paths(x)
    want = T("boat.load.one", size="@").split("@")[0]
    assert want in ui3.boat_load_text(x), ui3.boat_load_text(x)


@app_step("the user takes 1 item off the boat")
def a13w(context):
    x = context.ui
    panel_row(x, "two.txt")
    x.press(x.get(ident="boat.item:two.txt:takeOff"))


@app_step("the boat holds 2 items, and all 3 files are still in their folders")
def a13t(context):
    x = context.ui
    ui3.wait_boat(x, lambda b: len(b["items"]) == 2, "2 items on the boat")
    assert boat_names(x) == ["one.txt", "three.txt"], boat_names(x)
    for rel in context.originals.values():
        same_content(context, rel, rel)


@app_step("an item on the boat has the same name as an item in the open folder")
def a14(context):
    x = context.ui
    make(context, ["home/a/same.txt", "home/a/other.txt"])
    x.write("home/target/same.txt", "the old one")
    put_on_boat(context, x.path("home/a"), ["same.txt", "other.txt"], 2)
    target(context)
    context.files_before = x.files("home")


@app_step("ghost files show the clash, and nothing changes before every clash has a choice")
def a14t(context):
    x = context.ui
    go = x.get(ident="ghost.go")
    x.get(ident="left:ghost:same.txt")
    x.get(ident="ghost.replace:same.txt")
    assert not macax.enabled(go.el), "Make it real can be pressed without a choice"
    x.key("return")
    time.sleep(1.5)
    assert x.files("home") == context.files_before, "files changed before the choice"
    assert len(ui3.boat(x)["items"]) == 2, ui3.boat(x)
    x.press(x.get(ident="ghost.keepBoth:same.txt"))
    eventually(lambda: macax.enabled(x.get(ident="ghost.go").el), "Make it real can be pressed after the choice")
    time.sleep(0.5)
    assert x.files("home") == context.files_before, "files changed before Make it real"


@app_step("2 items on an external disk are on the boat")
def a15(context):
    x = context.ui
    x.disk("usb")
    make(context, ["usb/one.txt", "usb/two.txt"])
    put_on_boat(context, x.path("usb"), ["one.txt", "two.txt"], 2)
    x.go("left", x.home)


@app_step("the user ejects the disk")
def a15w(context):
    x = context.ui
    node = side_item(x, "devices", "usb")
    x.click(x.get(ident=node.ident + ":eject"))
    x.wait_seen("ejected")


@app_step("both items stay on the boat, shown as missing")
def a15t(context):
    x = context.ui
    ui3.wait_boat(x, lambda b: len(b["items"]) == 2 and all(i["missing"] for i in b["items"]),
                  "both items are on the boat and missing", 10)
    shown_missing(x, ["one.txt", "two.txt"])


@app_step("2 items are on the boat, and Claude asks a question in its tab")
def a16(context):
    claude_setup(context)
    two_on_boat(context)
    context.s = claude_tab(context)
    context.s.ask("Bash", {"command": "ls"})
    ui3.wait_screen(context.ui, "proceed", "the question is on screen")
    ui3.wait_session(context.ui, "boat-shed", 10, state="asks")


@app_step("the 2 paths are copied, a message says so, and the question is still open")
def a16t(context):
    x = context.ui

    def copied():
        got = subprocess.run(["pbpaste"], stdout=subprocess.PIPE).stdout.decode()
        assert quoted(got) == context.sent, f"the clipboard holds {got!r}"
        return True
    eventually(copied, "the 2 paths are on the clipboard")
    x.says(T("low.asksCopied", session="boat-shed", n=2))
    time.sleep(1)
    s = context.s
    assert not s.keys(), f"keys reached Claude: {s.keys()}"
    assert not s.results("answered"), s.results("answered")
    assert [t["state"] for t in ui3.session_state(x) if t["name"] == "boat-shed"] == ["asks"], ui3.session_state(x)


@app_step("2 items are on the boat, and no Claude tab is open")
def a17(context):
    claude_setup(context)
    two_on_boat(context)
    context.ui.go("left", context.ui.path("home/work"))


@app_step("Werf offers to open a Claude tab in the folder in view, and starts none before the user's yes")
def a17t(context):
    x = context.ui
    x.says(T("boat.noClaude", folder="work"))
    button = x.get(ident=None, prefix="notice:", text=T("boat.openClaude"), role="AXButton")
    time.sleep(2)
    assert not context.si.starts(), context.si.starts()
    assert ui3.tab_count(x, "claude") == 0
    x.click(button)
    start = context.si.wait_start()[0]
    assert real(start["cwd"]) == real(x.path("home/work")), start


@app_step("2 items are on the boat, and two Claude tabs wait at an empty prompt")
def a18(context):
    x = context.ui
    claude_setup(context)
    two_on_boat(context)
    context.s = claude_tab(context, "boat-shed")
    context.s2 = claude_tab(context, "sail-loft")
    # the first Claude tab is used last: it gets the keyboard again, and then a terminal tab stands in front
    def number():
        return [t["pid"] for t in ui3.tabs(x)].index(context.s.pid) + 1
    x.click(ui3.tab_node(x, eventually(number, "the tab of boat-shed")))
    eventually(lambda: ui3.front_tab(x)["pid"] == context.s.pid, "the first Claude tab is in front")
    ui3.focus_terminal(x)
    time.sleep(0.5)
    ui3.new_terminal(x)
    eventually(lambda: ui3.front_tab(x)["kind"] == "terminal", "a terminal tab is in front")


@app_step("the paths stand at the prompt of the tab that was used last, and that tab is in front")
def a18t(context):
    x = context.ui
    paths_at_prompt(context, context.s)
    eventually(lambda: ui3.front_tab(x)["pid"] == context.s.pid, "the tab of boat-shed is in front")


@app_step("a message names the session and the number of items, and nothing is sent")
def a18t2(context):
    x = context.ui
    x.says(T("boat.sent", n=2, session="boat-shed"))
    time.sleep(1)
    assert not context.s.lines() and not context.s2.lines(), (context.s.keys(), context.s2.keys())
    assert not context.s2.keys(), f"the other tab got {context.s2.keys()}"


@app_step("1 of them is in a folder where the user may not delete")
def a19a(context):
    x = context.ui
    context.gone_name = "three.txt"       # "the 2 others" are the other ones
    folder = x.path("home/b")
    os.chmod(folder, 0o555)
    x.extra.append(lambda: os.chmod(folder, 0o755))
    target(context)


@app_step("the third is still on the boat and in its folder, and the result names it with the reason")
def a19t(context):
    x = context.ui
    same_content(context, "home/b/three.txt", "home/b/three.txt")
    ui3.wait_boat(x, lambda b: [os.path.basename(i["path"]) for i in b["items"]] == ["three.txt"],
                  "only three.txt is on the boat")
    assert not x.path(f"{context.target}/three.txt").exists(), "a copy of three.txt is in the target"
    result_says(x, "three.txt", "reason.noAccess")        # the reason of UX SCREENS for this criterion


@app_step("200 items are on the boat")
def a20(context):
    x = context.ui
    names = [f"f{i:03}.txt" for i in range(200)]
    make(context, [f"home/many/{n}" for n in names])
    context.originals = {n: f"home/many/{n}" for n in names}
    x.show(left=x.path("home/many"))
    x.key("cmd+a")
    eventually(lambda: len(x.pane("left")["selected"]) == 200, "200 selected")
    x.key("cmd+b")
    ui3.wait_boat(x, lambda b: len(b["items"]) == 200, "200 items on the boat", 30)
    target(context)


@app_step("the 200 items are in the open folder")
def a20t(context):
    x = context.ui
    # above the number of the settings ghost files come first (rule of phase 1); then Make it real
    eventually(lambda: x.all(ident="ghost.go") or
               len(os.listdir(x.path(context.target))) == 200, "ghost files or the moved items", 15)
    if x.all(ident="ghost.go"):
        x.press(x.get(ident="ghost.go"))
    moved_to_target(context, sorted(context.originals), 30)


# ---------------------------------------------------------------- US-22
@app_step("Terminal is the external terminal")
def b1(context):
    x = context.ui
    x.settings(programs={"terminals": ["Terminal", "iTerm"], "claude": None})
    x.mkdir("home/a/sub")
    x.show(left=x.path("home/a"))
    item = x.context_item(x.row("left", "sub"), "cmd.openIn", fx=0.1)
    assert T("cmd.openIn", app="Terminal") in item.names, item.names
    x.key("escape")


@app_step("the user chooses iTerm in the settings")
def b1w(context):
    x = context.ui
    settings_window(x, "set.tab.claude")
    popup = x.get(ident="settings:terminalApp")
    x.click(popup)
    item = eventually(lambda: x.all(text="iTerm", role="AXMenuItem", exact=True), "iTerm in the list")[0]
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")
    time.sleep(0.5)
    eventually(lambda: "iTerm" in " ".join(x.texts_of(x.get(ident="settings:terminalApp"))) or
               macax.attr(x.get(ident="settings:terminalApp").el, "AXValue") == "iTerm", "the setting shows iTerm")
    x.key("cmd+w")
    x.gone(ident="settings:terminalApp")


@app_step('"Open in" names iTerm and opens it')
def b1t(context):
    x = context.ui
    item = x.context_item(x.row("left", "sub"), "cmd.openIn", fx=0.1)
    assert T("cmd.openIn", app="iTerm") in item.names, f"the menu says {item.names}"
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")
    line = x.wait_seen("openedIn")
    assert line["app"] == "iTerm" and real(line["path"]) == real(x.path("home/a/sub")), line


@app_step("Claude Code, Warp and iTerm are not installed")
def b3(context):
    x = context.ui
    x.settings(programs={"terminals": ["Terminal"], "claude": None}, sessions=str(x.path("no-claude/sessions")))
    make(context, ["home/a/one.txt", "home/a/two.txt"])
    x.mkdir("home/a/sub", "home/b")


def nothing_asks(x):
    assert not x.all(prefix="notice:"), [x.texts_of(n) for n in x.all(prefix="notice:")]
    assert not x.all(ident="dialog"), x.texts_of(x.get(ident="dialog"))


@app_step("the user browses, copies, moves and undoes")
def b3w(context):
    x = context.ui
    start = time.time()
    x.show(left=x.path("home/a"), right=x.path("home/b"))
    nothing_asks(x)
    x.click_row("left", "sub", count=2)
    x.wait_folder("left", x.path("home/a/sub"))
    x.key("cmd+up")
    x.wait_folder("left", x.path("home/a"))
    x.select("left", "one.txt")
    x.key("f5")
    eventually(lambda: x.path("home/b/one.txt").is_file(), "one.txt is copied")
    nothing_asks(x)
    x.select("left", "two.txt")
    x.key("f6")
    eventually(lambda: x.path("home/b/two.txt").is_file() and not x.path("home/a/two.txt").exists(), "two.txt moved")
    nothing_asks(x)
    x.key("cmd+z")
    eventually(lambda: x.path("home/a/two.txt").is_file() and not x.path("home/b/two.txt").exists(), "undone")
    context.took = time.time() - start


@app_step("all of it works, without a question or a wait")
def b3t(context):
    x = context.ui
    time.sleep(1)
    nothing_asks(x)
    assert x.path("home/a/one.txt").read_text() == "home/a/one.txt"
    assert x.path("home/b/one.txt").read_text() == "home/a/one.txt"
    assert x.path("home/a/two.txt").read_text() == "home/a/two.txt"
    x.alive()
    # every action above had its own limit of 5 s; no wait for a program that is not there
    assert context.took < 40, context.took


LOG_PREDICATE = 'subsystem == "be.nauta.werf.test"'


def mac_log(start):
    out = subprocess.run(["/usr/bin/log", "show", "--predicate", LOG_PREDICATE, "--start", start,
                          "--style", "ndjson", "--info"], stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                         universal_newlines=True, timeout=120)
    assert out.returncode == 0, out.stderr
    rows = []
    for line in out.stdout.splitlines():
        try:
            v = json.loads(line)
        except ValueError:
            continue
        if "eventMessage" in v:
            rows.append(v)
    return rows


@app_step("a move failed because the target disk is full")
def b6(context):
    x = context.ui
    x.disk("usb")
    x.mkdir("usb/qztarget")
    x.write("home/qzfolder/qzsecret-name.bin", size=3_000_000)
    context.log_start = time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(time.time() - 1))
    x.settings(speed=0)
    x.show(left=x.path("home/qzfolder"), right=x.path("usb/qztarget"))
    x.settings(fullAfter={"disk": "usb", "bytes": 1000})
    x.select("left", "qzsecret-name.bin")
    x.key("f6")
    x.settings(speed=None)
    x.says(fixed("status.paused"), 10)
    x.menu("cmd.queue")
    x.says(T("queue.pausedFull", disk="usb"), 10)
    assert x.path("home/qzfolder/qzsecret-name.bin").is_file()


@app_step("the user opens the log of macOS for Werf")
def b6w(context):
    time.sleep(3)
    context.log = mac_log(context.log_start)


@app_step("the event is there with the code `diskFull`, without a name or a path")
def b6t(context):
    messages = [r["eventMessage"] for r in context.log]
    hits = [m for m in messages if "diskFull" in m]
    assert hits, f"no line with diskFull in the log of macOS; lines: {messages[-20:]}"
    assert any("kind=move" in m for m in hits), hits
    for r in context.log:
        m = r["eventMessage"]
        for word in ("qzsecret", "qzfolder", "qztarget", str(context.ui.root), context.ui.root.name):
            assert word not in m, f"the log holds {word!r}: {m}"


def everything_named(x, where, bad):
    bad += [f"{where}: {b}" for b in x.app.unlabelled_controls()]
    generic = {"button", "checkbox", "radio button", "pop up button", "menu button", "text field", "group", "image"}
    for node in x.walk():
        ident = node.ident
        if not ident.startswith(("boat", "lower", "sidebar:sessions", "chg.")):
            continue
        if node.role in ("AXButton", "AXRadioButton", "AXCheckBox", "AXPopUpButton", "AXMenuButton", "AXSplitter",
                         "AXTextArea", "AXTextField", "AXSlider"):
            names = [n for n in node.names if n != ident]
            if node.role == "AXTextArea":
                # the value of a terminal is its screen text, not a name
                names = [macax.attr(node.el, a) for a in ("AXDescription", "AXTitle")]
                names = [n for n in names if n]
            if not names or all(str(n).lower() in generic for n in names):
                bad.append(f"{where}: {node.role} {ident} has names {node.names[:3]}")


@app_step("VoiceOver is on")
def b7(context):
    # VoiceOver itself is not switched on in the VM; the test reads what it would read, the accessibility tree
    claude_setup(context)
    two_on_boat(context)
    context.ui.go("left", context.ui.path("home/work"))


@app_step("the user goes through the boat, the lower area, the session list and the changes view")
def b7w(context):
    x = context.ui
    bad = []
    ui3.open_lower(x)
    s = claude_tab(context)
    ui3.new_terminal(x)
    s.tool("Write", file_path=str(x.path("home/work/new.txt")), content="made by claude")
    ui3.open_boat_panel(x)
    for n in ("one.txt", "two.txt"):
        panel_row(x, n)
        x.get(ident=f"boat.item:{n}:takeOff")
    everything_named(x, "boat panel", bad)
    close_panel(x)
    x.get(ident="boat.launch")
    x.get(ident="sidebar:sessions:1")
    everything_named(x, "window", bad)
    x.menu("cmd.changes")
    x.get(ident="chg.row:new.txt", timeout=10)
    everything_named(x, "changes view", bad)
    context.bad = sorted(set(bad))


@app_step("every control has a name that says what it does")
def b7t(context):
    assert not context.bad, f"{len(context.bad)} controls without a name that says it: {context.bad[:20]}"


# ----- AC9
def log_events(text):
    out = []
    for line in text.splitlines():
        i = line.find("{")
        if i < 0:
            continue
        try:
            v = json.loads(line[i:])
        except ValueError:
            continue
        if "kind" in v:
            out.append(v)
    return out


def press_ghost_go(x):
    x.get(ident="ghost.go", timeout=10)
    eventually(lambda: macax.enabled(x.get(ident="ghost.go").el), "Make it real can be pressed")
    x.key("return")
    x.gone(ident="ghost.go", timeout=10)


@app_step("a session was allowed, a plan of it with odd file names was run, and one of its changes was put back")
def b9(context):
    x = context.ui
    claude_setup(context)
    names = ["qzpay 'roll' ünï.txt", "qzslip #1 $(x).pdf"]
    for n in names:
        x.write(f"home/qzfrom/{n}", "qzcontent")
    x.mkdir("home/qzto")
    x.show(left=x.path("home/qzfrom"))
    s = context.si.start("qzebra-quill", x.path("home/qzfrom"), app="Warp")
    look = s.mcp("look", wait=False)
    ui3.answer_notice(x, "allow.yes", text="qzebra-quill")
    s.result(look, 30)                              # "not allowed yet": the yes came after the call
    assert not s.mcp("look")["isError"], "the session is not allowed after the yes"
    steps = [{"kind": "move", "from": real(x.path(f"home/qzfrom/{n}")), "to": real(x.path(f"home/qzto/{n}"))}
             for n in names]
    s.mcp("show_plan", wait=False, title="Qzsalary tidy up", steps=steps)
    n, e = ui3.wait_notice(x, key="plan.look", timeout=15)
    x.click(e["buttons"]["plan.look"])
    press_ghost_go(x)
    eventually(lambda: all(x.path(f"home/qzto/{m}").is_file() for m in names), "the plan has run", 10)
    x.menu("cmd.changes")
    x.press(x.get(ident=f"chg.row:{names[1]}:putBack", timeout=10))
    press_ghost_go(x)
    eventually(lambda: x.path(f"home/qzfrom/{names[1]}").is_file(), "one change is put back", 10)
    context.private = ["qzpay", "qzslip", "qzfrom", "qzto", "qzebra", "Qzsalary", "qzsalary", "qzcontent",
                       "ünï", str(x.root), x.root.name]


@app_step('the user picks "Share log"')
def b9w(context):
    x = context.ui
    out = x.path("home/Documents/shared")
    out.mkdir(parents=True, exist_ok=True)
    x.menu("cmd.shareLog")
    x.says(T("log.about"), 10)
    time.sleep(1)
    x.key("cmd+shift+g")
    time.sleep(0.8)
    x.type(str(out) + "/")
    time.sleep(0.8)
    x.key("return")
    time.sleep(1)
    x.key("return")
    context.shared = eventually(lambda: [p for p in out.rglob("*") if p.is_file() and p.stat().st_size],
                                "the log is saved", 15)


@app_step("the log holds these three events and none of the names, paths or texts")
def b9t(context):
    time.sleep(1)
    blobs = []
    for p in context.shared:
        data = p.read_bytes()
        if data[:2] == b"PK":
            import io
            import zipfile
            with zipfile.ZipFile(io.BytesIO(data)) as z:
                blobs += [z.read(n).decode("utf-8", "replace") for n in z.namelist()]
        else:
            blobs.append(data.decode("utf-8", "replace"))
    text = "\n".join(blobs)
    events = log_events(text)
    seen = [(e.get("kind"), e.get("result"), e.get("code")) for e in events]
    assert any(k == "security" and c == "permissionGiven" for k, r, c in seen), f"no permission given: {seen}"
    assert any(k in ("move", "rename") and r == "done" for k, r, c in seen), f"no run of the plan: {seen}"
    assert any(k == "putBack" and r == "done" for k, r, c in seen), f"no put back: {seen}"
    found = [w for w in context.private if w in text]
    assert not found, f"the log holds {found}: {[l for l in text.splitlines() if any(w in l for w in found)][:5]}"


# ----- AC10
@app_step("a stack file made by a newer version of Werf")
def b10(context):
    x = context.ui
    make(context, ["home/a/one.txt", "home/a/two.txt"])
    p = real(x.path("home/a/one.txt"))
    body = {"format": "werf.stack", "version": 99, "newThing": True,
            "entries": [{"id": p, "path": p, "addedBy": "user", "changed": "2026-12-23T10:00:00Z", "colour": "x"}]}
    x.mkdir("config")
    x.write("config/stack.json", json.dumps(body))
    context.stack_bytes = x.path("config/stack.json").read_bytes()


@app_step("Werf says so, reads it and does not write over it")
def b10t(context):
    x = context.ui
    x.says(fixed("data.newer") or "is from a newer Werf")
    ui3.wait_boat(x, lambda b: [real(i["path"]) for i in b["items"]] == [real(x.path("home/a/one.txt"))],
                  "the item of the file is on the boat")
    x.show(left=x.path("home/a"))
    x.select("left", "two.txt")
    x.key("cmd+b")
    time.sleep(2)
    assert x.path("config/stack.json").read_bytes() == context.stack_bytes, "written over while Werf runs"
    x.quit()
    time.sleep(0.5)
    assert x.path("config/stack.json").read_bytes() == context.stack_bytes, "written over at quit"


# ----- AC11
def focus_chain(x):
    """Identifiers and names of the element with the keyboard and of the elements around it."""
    el = macax.attr(x.app.el, "AXFocusedUIElement")
    out = []
    for _ in range(12):
        if el is None:
            break
        n = macax.Node(el)
        out.append((n.ident, n.role, n.names[:2]))
        el = macax.attr(el, "AXParent")
    return out


def in_terminal(x):
    return any(i.startswith("lower:left:content") for i, _, _ in focus_chain(x)[:1])


def to_area(x, back=0, forward=0):
    """From the terminal (the one area whose keyboard focus the accessibility interface shows) with Previous Area
    or Next Area. Order of UX NAVIGATION: ... boat, Trash, left pane, right pane, lower area, notices, status."""
    for _ in range(back):
        x.key("ctrl+cmd+up")
        time.sleep(0.3)
    for _ in range(forward):
        x.key("ctrl+cmd+down")
        time.sleep(0.3)


def to_terminal(x):
    """Next Area until the keyboard is in the terminal again."""
    for _ in range(14):
        if in_terminal(x):
            return
        x.key("ctrl+cmd+down")
        time.sleep(0.3)
    raise AssertionError(f"Next Area never reaches the terminal; the keyboard is at {focus_chain(x)[:2]}")


@app_step("files are on the boat, and a session's plan waits")
def b11(context):
    x = context.ui
    claude_setup(context)
    two_on_boat(context)
    x.go("left", x.path("home/work"))
    ui3.open_lower(x)
    s = claude_tab(context)
    context.s = s
    s.tool("Write", file_path=str(x.path("home/work/made.txt")), content="made by claude")
    s.tool("Write", file_path=str(x.path("home/work/later.txt")), content="also made")
    x.write("home/work/planned.txt", "p")
    s.mcp("show_plan", wait=False, title="Sort it", steps=[
        {"kind": "rename", "from": real(x.path("home/work/planned.txt")), "to": real(x.path("home/work/sorted.txt"))}])
    ui3.wait_notice(x, key="plan.look", timeout=15)
    ui3.new_terminal(x)
    ui3.real_input(x, True)


@app_step("the user uses only the keyboard")
def b11w(context):
    if "US-33" in context.scenario.feature.tags:
        return keyboard_tour_phase3(context)
    if {"US-35", "US-43"} & set(context.scenario.feature.tags):
        # The marks (US-35), and compare, sync, zip, Git and the lenses (US-43): never the tour of phase 2.
        assert getattr(context, "keyboard_tour", None), \
            "the Given of step 60 must set context.keyboard_tour to the keyboard tour of its story"
        return context.keyboard_tour(context)
    x = context.ui
    done = context.reached = {}
    time.sleep(1)
    to_terminal(x)                                # does nothing when the keyboard is there already

    # 1 Launch: back over right pane, left pane and Trash to the boat; Right to "Launch"; Enter; Copy Here
    to_area(x, back=4)
    x.key("right")
    x.key("return")
    time.sleep(0.6)
    x.type("Copy")
    x.key("return")
    eventually(lambda: x.path("home/work/one.txt").is_file() and x.path("home/work/two.txt").is_file(),
               "Copy Here from the keyboard copies the files into the folder of the active pane", 8)
    done["launch"] = True

    # 2 the notice of the plan: the area after the lower area; Enter on its first button, "Look"
    # Next Area until the notice has the keyboard: phase 3 puts Preview and Info between (US-24/AC6).
    for forward in (1, 2, 3):
        to_terminal(x)
        to_area(x, forward=forward)
        x.key("return")
        time.sleep(1)
        if x.all(ident="ghost.go"):
            break
    press_ghost_go(x)
    eventually(lambda: x.path("home/work/sorted.txt").is_file(), "the plan has run")
    done["notice"] = True

    # 3 the session list: in the sidebar, Up to the top, then Down to the session; Enter is as a click
    # (UX SC12: the folder of the session in the active pane, and its tab in front)
    x.go("left", x.path("home/a"))
    to_terminal(x)
    before = sum(len(side_items(x, s)) for s in ("favorites", "cloud", "devices", "shared"))

    def there():
        return real(x.pane("left")["folder"]) == real(x.path("home/work")) and ui3.front_tab(x)["kind"] == "claude"
    for extra in (0, 1, 2, 3, 4):
        to_area(x, back=5)                        # right pane, left pane, Trash, boat, sidebar
        x.key("up", times=12)
        x.key("down", times=before + extra)
        x.key("return")
        time.sleep(1)
        if there():
            break
        to_terminal(x)
    eventually(there, "Enter on the session in the list shows its folder and brings its tab to the front")
    done["sessions"] = True

    # 4 the changes view: opened through the one bar; Up and Down in the list, Tab to a button, Space
    changes = ("home/work/sorted.txt", "home/work/later.txt", "home/work/made.txt")
    x.key("cmd+k")
    x.bar_field()
    x.type(">What Claude Changed")
    time.sleep(0.5)
    x.key("return")
    x.get(ident="chg.row:later.txt", timeout=10)
    x.key("up", times=4)
    x.key("tab")
    x.key("space")
    press_ghost_go(x)
    eventually(lambda: not all(x.path(p).is_file() for p in changes),
               "Put Back from the keyboard puts a change back")
    done["changes"] = True


@app_step('"Launch", the notice of the plan, the session list and the changes view can all be reached and used')
def b11t(context):
    assert sorted(context.reached) == ["changes", "launch", "notice", "sessions"], context.reached


# ---- US-33/AC4: the keyboard tour of phase 3 (NAVIGATION 6). No mouse after the Given. -------------
# The smallest PNG: 1 x 1 pixel.
PNG = bytes.fromhex("89504e470d0a1a0a0000000d4948445200000001000000010806000000" "1f15c489"
                    "0000000d49444154789c6360000002000100ffff03000006000557bfabd4" "0000000049454e44ae426082")


@app_step("a photo is selected in a pane")
def us33_4a(context):
    x = context.ui
    for name in ("a.png", "b.png", "c.png", "d.png", "e.png", "f.png"):
        x.write(f"home/pics/{name}", PNG)
    x.mkdir("home/other")
    x.show(left=x.path("home/pics"), right=x.path("home/other"))
    x.key("cmd+2")          # a folder of pictures opens as icons the first time (US-29)
    x.click_row("left", "a.png")


def keyboard_tour_phase3(context):
    x = context.ui
    done = context.reached = {}

    def selected():
        return x.pane("left")["selected"]

    def view():
        return x.pane("left").get("view")

    # views: Cmd-1 to Cmd-3, with the keyboard still in the pane
    for key, name in (("cmd+1", "icons"), ("cmd+3", "columns"), ("cmd+2", "list")):
        x.key(key)
        x.wait_state(lambda s: s["panes"]["left"].get("view") == name, f"the view {name}")
    done["views"] = True
    # Arrange has no key: through the one bar
    x.key("cmd+k")
    x.bar_field()
    x.type(">" + T("cmd.arrangeBy") + ": " + T("arrange.kind"))
    time.sleep(0.5)
    x.key("return")
    x.wait_state(lambda s: s["panes"]["left"].get("group") == "kind", "arranged by kind")
    done["arrange"] = True
    # the preview area, and in it the filmstrip: three areas after the left pane
    x.key("shift+cmd+p")
    x.wait_state(lambda s: (s.get("preview") or {}).get("area"), "the preview area is shown")
    done["preview"] = True
    before = x.state()["preview"]["path"]
    to_area(x, forward=3)
    x.key("right")
    x.wait_state(lambda s: s["preview"]["path"] != before, "Right goes through the filmstrip")
    done["filmstrip"] = True
    to_area(x, back=3)
    # the Info tab: Cmd-I, then the keyboard goes there and Enter copies a value
    x.key("cmd+i")
    x.wait_state(lambda s: (s.get("info") or {}).get("path"), "the Info tab shows the file")
    subprocess.run(["pbcopy"], input=b"nothing yet", check=True)
    for forward in (3, 4, 5):
        to_area(x, forward=forward)
        x.key("down")
        x.key("return")
        time.sleep(0.8)
        if subprocess.run(["pbpaste"], capture_output=True).stdout != b"nothing yet":
            done["info"] = True
            break
        to_area(x, back=forward)


@app_step("the preview area, the filmstrip, the Info tab, the views and Arrange can all be reached and used")
def us33_4c(context):
    missing = {"preview", "filmstrip", "info", "views", "arrange"} - set(context.reached)
    assert not missing, f"not reached with the keyboard: {sorted(missing)}"
