"""App steps of US-4 and US-5."""
import json
import os
import time

import macax
from ui import T, eventually
from uisteps import (app_step, copy_running, drag_row, gap, open_bar, place, place_index, places, resize,
                     side_item, side_items, snap, unchanged_files)


def widths(x):
    p = x.state()["panes"]
    return p["left"].get("width"), p["right"].get("width")


def drag_by(x, ident, dx):
    fx, fy, w, h = x.frame(ident)
    start = (fx + w / 2, fy + h / 2)
    x.drag(start, (max(1, start[0] + dx), start[1]))


def base(context, sides=True):
    x = context.ui
    x.write("home/l/l.txt", "l")
    x.write("home/r/r.txt", "r")
    x.show(left=x.path("home/l"), right=x.path("home/r"))


# ================================================================= US-4
@app_step("two panes of equal width")
def us4_1a(context):
    base(context)
    a, b = widths(context.ui)
    assert abs(a - b) <= 2, (a, b)
    context.w0 = (a, b)
    snap(context, "home")


@app_step("the user drags the divider to the right")
def us4_1b(context):
    drag_by(context.ui, "divider", 100)


@app_step("the left pane is wider and the right pane is narrower")
def us4_1c(context):
    x = context.ui
    eventually(lambda: widths(x)[0] > context.w0[0] + 50 and widths(x)[1] < context.w0[1] - 50,
               f"the widths changed from {context.w0}")


@app_step("two panes of unequal width")
def us4_2a(context):
    base(context)
    x = context.ui
    drag_by(x, "divider", 120)
    eventually(lambda: widths(x)[0] - widths(x)[1] > 100, "unequal panes")


@app_step("the user double-clicks on the divider")
def us4_2b(context):
    context.ui.click("divider", count=2)


@app_step("both panes are equally wide")
def us4_2c(context):
    x = context.ui
    eventually(lambda: abs(widths(x)[0] - widths(x)[1]) <= 2, "equal panes")


@app_step("the edge of the sidebar was dragged")
def us4_3a(context):
    x = context.ui
    x.start()
    context.side0 = x.state()["window"]["sidebarWidth"]
    drag_by(x, "sidebar.edge", 80)
    x.wait_state(lambda s: s["window"]["sidebarWidth"] > context.side0 + 40, "a wider sidebar")


@app_step("the user double-clicks on that edge")
def us4_3b(context):
    context.ui.click("sidebar.edge", count=2)


@app_step("the sidebar has the width of the first start")
def us4_3c(context):
    context.ui.wait_state(lambda s: abs(s["window"]["sidebarWidth"] - context.side0) <= 1, "the first width")


@app_step("the user drags the divider as far to the right as the screen goes")
def us4_4a(context):
    base(context)
    context.ui.front()
    fx, fy, w, h = context.ui.frame("divider")
    screen = macax.Quartz.CGDisplayBounds(macax.Quartz.CGMainDisplayID()).size.width
    context.drag = ((fx + w / 2, fy + h / 2), (screen - 2, fy + h / 2))


@app_step("the user lets go")
def us4_4b(context):
    context.ui.drag(*context.drag)


@app_step("the right pane is 280 points wide and still shown")
def us4_4c(context):
    context.ui.wait_state(lambda s: s["panes"]["right"]["shown"] and abs(s["panes"]["right"]["width"] - 280) <= 2,
                          "a right pane of 280 points")


@app_step("a pane of 280 points with the columns name, size, date modified and kind")
def us4_5a(context):
    base(context)
    x = context.ui
    drag_by(x, "divider", 2000)
    x.wait_state(lambda s: abs(s["panes"]["right"]["width"] - 280) <= 2, "a pane of 280 points")


@app_step("the user looks at the list")
def us4_5b(context):
    context.state = context.ui.state()


@app_step("the name column is shown, and at least one of the other columns is not")
def us4_5c(context):
    x = context.ui
    cols = context.state["panes"]["right"]["columns"]
    x.get(ident="right:column:name")
    missing = [c for c in ("size", "changed", "kind") if not x.all(ident=f"right:column:{c}")]
    assert missing, f"all columns are shown ({cols})"


@app_step("two panes, the right one shows folder B")
def us4_6a(context):
    x = context.ui
    x.mkdir("home/A", "home/B")
    x.show(left=x.path("home/A"), right=x.path("home/B"))


@app_step("the user presses the key Cmd-\\ twice")
def us4_6b(context):
    x = context.ui
    x.key("cmd+\\")
    context.one = x.wait_state(lambda s: not s["panes"]["right"]["shown"], "one pane")
    assert not x.all(ident="right:list")
    x.key("cmd+\\")


@app_step("after the first press one pane is shown")
def us4_6c(context):
    assert not context.one["panes"]["right"]["shown"]


@app_step("after the second press the right pane is back and shows folder B")
def us4_6d(context):
    context.ui.get(ident="right:list")
    context.ui.wait_folder("right", context.ui.path("home/B"))


@app_step("the sidebar is shown")
def us4_7a(context):
    x = context.ui
    x.start()
    x.wait_state(lambda s: s["window"]["sidebar"], "the sidebar is shown")


@app_step("the user presses its button in the toolbar")
def us4_7b(context):
    x = context.ui
    x.press(x.get(ident="toolbar:tool.sidebar"))


@app_step("the sidebar is hidden, and the button shows that it is off")
def us4_7c(context):
    x = context.ui
    x.wait_state(lambda s: not s["window"]["sidebar"], "the sidebar is hidden")
    eventually(lambda: T("state.off") in x.get(ident="toolbar:tool.sidebar").names, "the button says off")


def tab_folders(x, side="left"):
    tabs = x.pane(side)["tabs"]
    return [os.path.realpath(t["folder"]) for t in tabs], [t["front"] for t in tabs]


def real(x, *rels):
    return [os.path.realpath(x.path(r)) for r in rels]


def make_tabs(x, side, rels):
    x.go(side, x.path(rels[0]))
    for i, rel in enumerate(rels[1:]):
        x.key("cmd+t")
        x.wait_state(lambda s: len(s["panes"][side]["tabs"]) == i + 2, "a new tab")
        x.go(side, x.path(rel))


@app_step("the left pane has 3 tabs with folders A, B and C, and B is in front")
def us4_8a(context):
    x = context.ui
    x.mkdir("home/A", "home/B", "home/C")
    x.start()
    make_tabs(x, "left", ["home/A", "home/B", "home/C"])
    x.click(x.get(ident="left:tab:2"))
    x.wait_folder("left", x.path("home/B"))


@app_step("the user quits Werf and opens it again")
def us4_8b(context):
    context.ui.restart()


@app_step("the left pane has the tabs A, B and C, and B is in front")
def us4_8c(context):
    x = context.ui
    eventually(lambda: tab_folders(x) == (real(x, "home/A", "home/B", "home/C"), [False, True, False]),
               "the three tabs")


def us4_9a_setup(context):
    x = context.ui
    base(context)
    x.key("cmd+alt+s")
    x.wait_state(lambda s: not s["window"]["sidebar"], "the sidebar is hidden")
    a, b = widths(x)
    drag_by(x, "divider", 0.7 * (a + b) - a)
    eventually(lambda: abs(widths(x)[0] / sum(widths(x)) - 0.7) <= 0.03, "70 percent")
    context.share = widths(x)[0] / sum(widths(x))


@app_step("the sidebar is hidden and the left pane takes 70% of the width of both panes")
def us4_9b(context):
    x = context.ui
    if not x.running():
        us4_9a_setup(context)
        return
    x.wait_state(lambda s: not s["window"]["sidebar"], "the sidebar is still hidden")
    eventually(lambda: abs(widths(x)[0] / sum(widths(x)) - context.share) <= 0.02, "the same share")


@app_step("the second pane is hidden, and its folder was deleted")
def us4_10a(context):
    x = context.ui
    x.mkdir("home/l", "home/up/gone")
    x.show(left=x.path("home/l"), right=x.path("home/up/gone"))
    x.key("cmd+\\")
    x.wait_state(lambda s: not s["panes"]["right"]["shown"], "hidden")
    x.path("home/up/gone").rmdir()


@app_step("the user presses Cmd-\\ once")
def us4_10b(context):
    context.ui.key("cmd+\\")


@app_step("the second pane shows the nearest folder above it that exists")
def us4_10c(context):
    context.ui.wait_folder("right", context.ui.path("home/up"))


@app_step("a wide sidebar and two panes in a window of 1,400 points")
def us4_11a(context):
    x = context.ui
    base(context)
    resize(x, 1400)
    x.wait_state(lambda s: s["window"]["width"] >= 1200, "a wide window")
    drag_by(x, "sidebar.edge", 150)


@app_step("the user makes the window as narrow as it goes")
def us4_11b(context):
    resize(context.ui, 100)


@app_step("each pane is still at least 280 points wide and the sidebar at least 160")
def us4_11c(context):
    x = context.ui

    def ok(s):
        return (s["window"]["width"] <= 800 and s["panes"]["left"]["width"] >= 279
                and s["panes"]["right"]["width"] >= 279 and s["window"]["sidebarWidth"] >= 159)
    x.wait_state(ok, "the smallest window with both panes of 280 and a sidebar of 160")


@app_step("the user runs the command for equal panes in the one bar")
def us4_12a(context):
    x = context.ui
    open_bar(x, ">" + T("cmd.equalPanes"))
    x.says(T("cmd.equalPanes"))
    x.key("return")


@app_step("a tab whose folder is on a disk that is not connected")
def us4_13a(context):
    x = context.ui
    x.disk("usb")
    x.mkdir("usb/in", "home/A", "home/R")
    x.show(right=x.path("home/R"))
    make_tabs(x, "left", ["home/A", "usb/in"])
    x.quit()
    assert x.w.detach("usb", force=True)
    x.path("usb").rmdir()
    x.settings(disks=[])


@app_step("the tab shows the nearest folder that exists, else the home folder, and says so")
def us4_13b(context):
    x = context.ui
    ok = {os.path.realpath(x.root), os.path.realpath(x.home)}
    eventually(lambda: tab_folders(x)[0][1] in ok, "the second tab shows a folder that exists")
    x.says("nearest folder")


@app_step("the other tabs show their own folders")
def us4_13c(context):
    x = context.ui
    assert tab_folders(x)[0][0] == real(x, "home/A")[0], tab_folders(x)
    assert tab_folders(x, "right")[0] == real(x, "home/R"), tab_folders(x, "right")


@app_step("the left pane has one tab, with folder A")
def us4_14a(context):
    x = context.ui
    x.mkdir("home/A", "home/B")
    x.show(left=x.path("home/A"))


@app_step("the user opens a second tab in it and goes to folder B there")
def us4_14b(context):
    x = context.ui
    x.key("cmd+t")
    x.wait_state(lambda s: len(s["panes"]["left"]["tabs"]) == 2, "a second tab")
    x.go("left", x.path("home/B"))


@app_step("the left pane has two tabs, B is in front, and the first tab still shows A")
def us4_14c(context):
    x = context.ui
    eventually(lambda: tab_folders(x) == (real(x, "home/A", "home/B"), [False, True]), "tabs A and B")


@app_step("a folder B in the active pane")
def us4_15a(context):
    x = context.ui
    x.mkdir("home/A/B", "home/R")
    x.show(left=x.path("home/A"), right=x.path("home/R"))


@app_step('the user picks "Open in New Tab" in the right-click menu of B')
def us4_15b(context):
    context.ui.row_menu("left", "B", "cmd.openNewTab")


@app_step("the same pane has one more tab, in front, that shows B")
def us4_15c(context):
    x = context.ui
    eventually(lambda: tab_folders(x) == (real(x, "home/A", "home/A/B"), [False, True]), "a tab with B in front")


@app_step("a folder B in the active pane, and the second pane is hidden")
def us4_16a(context):
    us4_15a(context)
    x = context.ui
    x.key("cmd+\\")
    x.wait_state(lambda s: not s["panes"]["right"]["shown"], "hidden")


@app_step('the user picks "Open in Other Pane" in the right-click menu of B')
def us4_16b(context):
    context.ui.row_menu("left", "B", "cmd.openOtherPane")


@app_step("the second pane is shown with B in a new tab")
def us4_16c(context):
    x = context.ui
    x.get(ident="right:list")
    eventually(lambda: tab_folders(x, "right") == (real(x, "home/R", "home/A/B"), [False, True]),
               "the old tab and a new tab with B in front")


@app_step("its other tabs show their own folders")
def us4_16d(context):
    x = context.ui
    assert tab_folders(x, "right")[0][0] == real(x, "home/R")[0]


# ================================================================= US-5
@app_step("Werf has never run on this Mac, and 1 cloud drive is found")
def us5_1a(context):
    x = context.ui
    x.mkdir("home/My Cloud")
    x.settings(cloud=[{"name": "My Cloud", "folder": str(x.path("home/My Cloud"))}])


@app_step("the places row shows Home, Downloads, Documents, Desktop, Applications and that cloud drive")
def us5_1b(context):
    x = context.ui
    want = [T("places.home"), "Downloads", "Documents", "Desktop", "Applications", "My Cloud"]

    def check():
        got = [text for n, text, node in places(x)]
        return len(got) == 6 and all(w in g for w, g in zip(want, got))
    eventually(check, f"the places {want}")


def folder_in_pane(context, name="work"):
    x = context.ui
    x.write(f"home/p/{name}/inside.txt", "i")
    x.show(left=x.path("home/p"))
    context.folder = name


@app_step("a folder in the active pane that is not a place")
def us5_2a(context):
    folder_in_pane(context)


@app_step("the user drops it between two buttons of the places row")
def us5_2b(context):
    x = context.ui
    row = places(x)
    name = getattr(context, "dragged", context.folder)
    context.count = len(row)
    snap(context, "home")
    drag_row(x, "left", name, gap(x, row[1][2], row[2][2]))


@app_step("the row has a button for the folder at that spot")
def us5_2c(context):
    eventually(lambda: place_index(context.ui, context.folder) == 3, "the folder is button 3")


@app_step("the folder itself has not moved")
def us5_2d(context):
    unchanged_files(context)


@app_step("a folder that is not a place")
def us5_3a(context):
    folder_in_pane(context)


@app_step('the user picks "Add to Places" in its right-click menu')
def us5_3b(context):
    context.ui.row_menu("left", context.folder, "cmd.addPlace")


@app_step("the row has a button for the folder")
def us5_3c(context):
    place(context.ui, context.folder)


def add_places(x, *names):
    for n in names:
        x.write(f"home/p/{n}/inside.txt", n)
    x.show(left=x.path("home/p"))
    for n in names:
        x.row_menu("left", n, "cmd.addPlace")
        place(x, n)


@app_step("a place that the user added")
def us5_4a(context):
    add_places(context.ui, "Mine")


@app_step("the user removes it from the row")
def us5_4b(context):
    x = context.ui
    x.pick(place(x, "Mine"), command="cmd.remove.place", fx=0.5)


@app_step("the button is gone, and the folder and its contents are still on disk")
def us5_4c(context):
    x = context.ui
    eventually(lambda: place_index(x, "Mine") is None, "the button is gone")
    assert x.path("home/p/Mine/inside.txt").read_text() == "Mine"


@app_step("the places row has the buttons A, B and C")
def us5_5a(context):
    add_places(context.ui, "Aaa", "Bbb", "Ccc")


@app_step("the user drags button C to the front")
def us5_5b(context):
    x = context.ui
    first = places(x)[0][2]
    fx, fy, w, h = x.frame(first)
    x.drag(x.point(place(x, "Ccc")), (fx + w * 0.08, fy + h / 2))


@app_step("the order is C, A, B, also after a restart of Werf")
def us5_5c(context):
    x = context.ui

    def check():
        row = [text for n, text, node in places(x)]
        order = [k for text in row for k in ("Aaa", "Bbb", "Ccc") if k in text]
        return order == ["Ccc", "Aaa", "Bbb"] and "Ccc" in row[0]
    eventually(check, "C in front, then A and B")
    x.restart()
    eventually(check, "the same order after a restart")


@app_step("an external disk and a shared location are connected")
def us5_6a(context):
    x = context.ui
    x.disk("usbdisk")
    x.disk("teamshare", kind="shared")


@app_step("the user looks at the sidebar")
def us5_6b(context):
    context.ui.start()


@app_step("the disk is in the section with devices, and the shared location in its own section")
def us5_6c(context):
    x = context.ui
    side_item(x, "devices", "usbdisk")
    side_item(x, "shared", "teamshare")
    assert not any("teamshare" in t for n, t, node in side_items(x, "devices"))
    assert not any("usbdisk" in t for n, t, node in side_items(x, "shared"))


def finder(x, *names, readable=True):
    for n in names:
        x.mkdir(f"home/{n}")
    x.settings(finder={"readable": readable, "favorites": [str(x.path(f"home/{n}")) for n in names],
                       "recent": []})


def favorite_names(x, names):
    return [k for n, text, node in side_items(x, "favorites") for k in names if k in text]


@app_step("Finder has the favorites A, B and C")
def us5_7a(context):
    finder(context.ui, "Favaa", "Favbb", "Favcc")
    context.ui.start()
    side_item(context.ui, "favorites", "Favcc")


@app_step("the user adds D to the favorites in Finder")
def us5_7b(context):
    finder(context.ui, "Favaa", "Favbb", "Favcc", "Favdd")


@app_step("Werf shows A, B, C and D")
def us5_7c(context):
    names = ["Favaa", "Favbb", "Favcc", "Favdd"]
    eventually(lambda: favorite_names(context.ui, names) == names, "the four favorites", 10)


@app_step("the favorites A and B, and a folder in the active pane")
def us5_8a(context):
    x = context.ui
    finder(x, "Favaa", "Favbb")
    folder_in_pane(context, "Newfav")
    context.finder_before = json.dumps(x.test["finder"])


@app_step("the user drags the folder between A and B")
def us5_8b(context):
    x = context.ui
    a, b = side_item(x, "favorites", "Favaa"), side_item(x, "favorites", "Favbb")
    context.line = drag_row(x, "left", "Newfav", gap(x, a, b),
                            probe=lambda: x.state()["window"]["dropLine"])


@app_step("a line shows the spot before the drop")
def us5_8c(context):
    assert context.line == {"in": "favorites", "before": 2}, context.line


@app_step("after the drop the folder is a favorite between A and B")
def us5_8d(context):
    want = ["Favaa", "Newfav", "Favbb"]
    eventually(lambda: favorite_names(context.ui, want) == want, "the order of the favorites")


@app_step("Finder's own list has not changed")
def us5_8e(context):
    # The test folder gives Finder's list; Werf must not write to it, and macOS is never asked.
    assert json.dumps(json.loads(context.ui.path("test.json").read_text())["finder"]) == context.finder_before


@app_step("an own favorite in Werf")
def us5_9a(context):
    x = context.ui
    folder_in_pane(context, "Ownfav")
    x.row_menu("left", "Ownfav", "cmd.addFavorite")
    side_item(x, "favorites", "Ownfav")


@app_step("the user removes it")
def us5_9b(context):
    x = context.ui
    x.pick(side_item(x, "favorites", "Ownfav"), command="cmd.remove.favorite", fx=0.4)


@app_step("it is gone from the sidebar, and the folder is still on disk")
def us5_9c(context):
    x = context.ui
    eventually(lambda: not favorite_names(x, ["Ownfav"]), "gone from the sidebar")
    assert x.path("home/p/Ownfav/inside.txt").exists()


@app_step("Werf has read Finder's favorites before, and now cannot read them")
def us5_10a(context):
    x = context.ui
    finder(x, "Favaa", "Favbb")
    x.start()
    side_item(x, "favorites", "Favbb")
    x.quit()
    finder(x, "Favaa", "Favbb", readable=False)
    x.test["finder"]["favorites"] = []
    x.settings()


@app_step("the sidebar shows the last list it read, and Werf says so")
def us5_10b(context):
    x = context.ui
    eventually(lambda: favorite_names(x, ["Favaa", "Favbb"]) == ["Favaa", "Favbb"], "the last list")
    x.says("cannot be read")


@app_step("the section with recent items is shown")
def us5_11a(context):
    x = context.ui
    x.start()
    x.get(ident="sidebar:recent")


def section_title(x, section):
    node = x.get(ident=f"sidebar:{section}")
    title = [n for n in macax.nodes(node.el) if T(f"side.{section}") in n.names]
    return title[0] if title else node


def hide_section(x, section):
    x.right_click(section_title(x, section), 0.3, 0.5 if x.all(ident=f"sidebar:{section}") else 0.5)
    label = T("cmd.hideSection", section=T(f"side.{section}"))
    item = x.get(text=label, role="AXMenuItem", exact=True)
    x.press(item)
    x.gone(ident=f"sidebar:{section}")


@app_step('the user picks "Hide" in the right-click menu of its title')
def us5_11b(context):
    hide_section(context.ui, "recent")


@app_step("the section is hidden, also after a restart of Werf")
def us5_11c(context):
    x = context.ui
    x.gone(ident="sidebar:recent")
    x.restart()
    time.sleep(1)
    x.get(ident="sidebar:favorites")
    assert not x.all(ident="sidebar:recent"), "the section is back after a restart"


SECTIONS = ("favorites", "cloud", "devices", "shared", "recent")


@app_step("all sections of the sidebar are hidden")
def us5_12a(context):
    x = context.ui
    x.start()
    x.get(ident="sidebar:favorites")
    for section in (*SECTIONS, "sessions", "workspaces", "tags"):
        if x.all(ident=f"sidebar:{section}"):
            hide_section(x, section)


@app_step("the user right-clicks on the empty sidebar and shows the favorites")
def us5_12b(context):
    x = context.ui
    x.right_click(x.get(ident="sidebar"), 0.5, 0.4)
    x.press(x.get(text=T("cmd.showSection", section=T("side.favorites")), role="AXMenuItem", exact=True))


@app_step("the favorites are back")
def us5_12c(context):
    context.ui.get(ident="sidebar:favorites")


@app_step("the user opened 12 folders in Werf")
def us5_13a(context):
    x = context.ui
    for i in range(1, 13):
        x.mkdir(f"home/rec/Dir{i:02}")
    x.start()
    for i in range(1, 13):
        x.go("left", x.path(f"home/rec/Dir{i:02}"))


@app_step("the user looks at the recent items")
def us5_13b(context):
    context.ui.get(ident="sidebar:recent")


@app_step("the last 10 of those folders are shown")
def us5_13c(context):
    x = context.ui
    want = [f"Dir{i:02}" for i in range(12, 2, -1)]

    def check():
        got = [w for n, text, node in side_items(x, "recent") for w in [f"Dir{i:02}" for i in range(1, 13)]
               if w in text]
        return sorted(got) == sorted(want)
    eventually(check, f"the recent folders {want}")


@app_step("a place whose folder does not exist any more")
def us5_14a(context):
    x = context.ui
    add_places(x, "Doomed")
    import shutil
    shutil.rmtree(x.path("home/p/Doomed"))


@app_step("the user looks at the places row")
def us5_14b(context):
    context.ui.get(ident="places")


@app_step("the button is still there and shown as missing")
def us5_14c(context):
    x = context.ui
    eventually(lambda: "folder is missing" in " ".join(x.texts_of(place(x, "Doomed"))), "marked as missing", 10)


@app_step("a file in the active pane")
def us5_15a(context):
    x = context.ui
    x.write("home/p/plain.txt", "p")
    x.show(left=x.path("home/p"))
    context.folder = "plain.txt"


@app_step("no button is added and no file has changed")
def us5_15c(context):
    time.sleep(0.5)
    assert len(places(context.ui)) == context.count
    unchanged_files(context)


@app_step("Werf says that only a folder can be a place")
def us5_15d(context):
    context.ui.says(T("places.onlyFolders"))


@app_step("a folder that is already a favorite")
def us5_16a(context):
    x = context.ui
    finder(x, "Favaa", "Favbb")
    folder_in_pane(context, "Twice")
    x.row_menu("left", "Twice", "cmd.addFavorite")
    side_item(x, "favorites", "Twice")


@app_step("the user drops it between two favorites")
def us5_16b(context):
    x = context.ui
    a, b = side_item(x, "favorites", "Favaa"), side_item(x, "favorites", "Favbb")
    drag_row(x, "left", "Twice", gap(x, a, b))


@app_step("the folder is in the list once, and Werf says so")
def us5_16c(context):
    x = context.ui
    x.says("already a favorite")
    assert favorite_names(x, ["Twice"]) == ["Twice"]


@app_step("favorites.json holds text that is not JSON")
def us5_17a(context):
    x = context.ui
    finder(x, "Favaa")
    x.path("config").mkdir(exist_ok=True)
    x.path("config/favorites.json").write_text("this is not JSON {")


@app_step("Werf runs with Finder's favorites and says that its own list could not be read")
def us5_17b(context):
    x = context.ui
    side_item(x, "favorites", "Favaa")
    x.says("could not read")


@app_step("the broken file is kept under another name")
def us5_17c(context):
    x = context.ui
    kept = [p for p in x.path("config").iterdir() if p.name.startswith("favorites.json.broken")]
    assert kept and kept[0].read_text() == "this is not JSON {", list(x.path("config").iterdir())


def eject_button(x, name):
    node = side_item(x, "devices", name)
    ident = node.ident + ":eject"
    return x.get(ident=ident)


@app_step("an external disk in the sidebar that no program uses")
def us5_18a(context):
    x = context.ui
    x.disk("usb")
    x.start()


@app_step("the user clicks its eject button")
def us5_18b(context):
    x = context.ui
    x.click(eject_button(x, "usb"))


@app_step("the disk is ejected and gone from the sidebar")
def us5_18c(context):
    x = context.ui
    x.wait_seen("ejected")
    eventually(lambda: not [1 for n, t, node in side_items(x, "devices") if "usb" in t], "gone from the sidebar")


@app_step("Werf copies files to an external disk")
def us5_19a(context):
    copy_running(context)


@app_step("the user clicks the eject button of that disk")
def us5_19b(context):
    x = context.ui
    x.click(eject_button(x, "usb"))


@app_step("the disk stays connected, and Werf says that it is still copying")
def us5_19c(context):
    x = context.ui
    x.says("copying to or from it")
    assert not x.seen("ejected")
    side_item(x, "devices", "usb")


@app_step("the copy goes on")
def us_copy_goes_on(context):
    from uisteps import complete
    context.ui.settings(speed=None)
    complete(context)


@app_step("another program has a file open on an external disk")
def us5_20a(context):
    x = context.ui
    x.disk("usb", usedBy="Preview")
    x.start()


@app_step("the disk stays connected, and Werf says that another program uses it")
def us5_20c(context):
    x = context.ui
    x.says("Another program uses it")
    assert not x.seen("ejected")
    side_item(x, "devices", "usb")
