"""Screen steps of run 4, writer B: views (US-29), groups (US-30), sidebar and rows (US-28)."""
import datetime as dt
import os
import shutil
import subprocess
import time

from behave import step

import macax
import macax_b
import ui3
import ui4_b as v
from standin import StandIn
from ui import T, eventually
from uisteps import app_step, drag_row, settings_window, side_item


def fill(context, rel, names, data=None):
    x = context.ui
    x.mkdir(rel)
    for n in names:
        x.write(f"{rel}/{n}", data if data is not None else
                (v.png() if n.endswith((".png", ".jpg")) else f"text of {n}\n"))
    return x.path(rel)


def names_in(x, rel):
    return sorted(n for n in os.listdir(x.path(rel)) if not n.startswith("."))


def has_opener(context, folder, side="left"):
    context.folder = folder
    context.open_it = lambda c: v.open_folder(c.ui, folder, side)


# ---------------------------------------------------------------- US-29
@app_step("a folder is open as a list")
def a_list(context):
    x = context.ui
    f = fill(context, "home/f", ["a.txt", "b.txt"])
    x.mkdir("home/f/sub")
    x.show(left=f)
    v.wait_view(x, "left", "list")


@app_step("the user picks icons, and then columns")
def picks_views(context):
    x = context.ui
    context.seen_views = []
    for view in ("icons", "columns"):
        v.set_view(x, view)
        if view == "icons":
            v.item(x, "a.txt")
        else:
            v.column_item(x, "a.txt")
        context.seen_views.append((view, v.on(x, "left", view), v.on(x, "left", "list")))


@app_step("the pane shows each view, and the control shows which one is active")
def shows_each(context):
    assert context.seen_views == [("icons", True, False), ("columns", True, False)], context.seen_views


@app_step("the left pane shows icons")
def left_icons(context):
    x = context.ui
    x.show(left=fill(context, "home/l", ["a.txt"]), right=fill(context, "home/r", ["b.txt"]))
    v.set_view(x, "icons")


@app_step("the user looks at the right pane")
def looks_right(context):
    context.ui.make_active("right")


@app_step("it still shows its own view")
def still_own(context):
    x = context.ui
    v.wait_view(x, "right", "list")
    x.get(ident="right:row:b.txt")
    assert x.pane("left")["view"] == "icons"
    assert v.on(x, "right", "list")


@app_step("a folder was left as icons")
def left_as_icons(context):
    x = context.ui
    f = fill(context, "home/f", ["a.txt", "b.txt"])
    x.show(left=f)
    v.set_view(x, "icons")
    x.go("left", x.path("home"))
    context.folder = f


@app_step("the user opens it again after a restart")
def again_after_restart(context):
    x = context.ui
    x.restart()
    x.go("left", context.folder)


@app_step("it shows icons")
def shows_icons(context):
    v.wait_view(context.ui, "left", "icons")
    eventually(lambda: v.items(context.ui), "icons are drawn")


@app_step("a folder that was never opened, with 9 files of which 5 are images")
def nine_files(context):
    f = fill(context, "home/nine", [f"p{i}.png" for i in range(5)] + [f"d{i}.txt" for i in range(4)])
    has_opener(context, f)


@app_step("two folders that were never opened: one with 10 files of which 5 are images, one with 4 files that are all images")
def two_folders(context):
    a = fill(context, "home/ten", [f"p{i}.png" for i in range(5)] + [f"d{i}.txt" for i in range(5)])
    b = fill(context, "home/four", [f"p{i}.png" for i in range(4)])
    context.two = [a, b]


@app_step("the user opens each")
def opens_each(context):
    x = context.ui
    x.start()
    context.views = []
    for f in context.two:
        x.go("left", f)
        time.sleep(1.0)
        context.views.append(x.pane("left")["view"])
        context.rows_seen = len(x.rows("left"))


@app_step("both show a list")
def both_list(context):
    assert context.views == ["list", "list"], context.views


@app_step("the same folder is open in both panes")
def same_both(context):
    x = context.ui
    f = fill(context, "home/f", ["a.txt"])
    x.show(left=f, right=f)


@app_step("the user changes the view in one")
def changes_one(context):
    v.set_view(context.ui, "icons")


@app_step("the other one does not change")
def other_same(context):
    x = context.ui
    time.sleep(0.7)
    assert x.pane("right")["view"] == "list", x.pane("right")
    x.get(ident="right:row:a.txt")


@app_step("a folder is open as icons")
def open_icons(context):
    x = context.ui
    names = [f"f{i:02}.txt" for i in range(30)]
    f = fill(context, "home/f", names)
    x.mkdir("home/f/aaa-sub")
    x.write("home/f/aaa-sub/in.txt", "in")
    x.show(left=f)
    v.set_view(x, "icons")
    v.item(x, "f00.txt")
    context.folder = f


@app_step("the user moves the slider")
def moves_slider(context):
    x = context.ui
    s = x.get(ident="left:iconSize")
    before = x.pane("left")["iconSize"], x.frame(v.item(x, "f00.txt"))[2]
    x.click(s, fx=0.8)
    large = eventually(lambda: x.pane("left")["iconSize"] > before[0] and x.pane("left")["iconSize"],
                       "a larger icon size", 3)
    time.sleep(0.5)
    wide = x.frame(v.item(x, "f00.txt"))[2]
    x.click(x.get(ident="left:iconSize"), fx=0.1)
    small = eventually(lambda: x.pane("left")["iconSize"] < large and x.pane("left")["iconSize"],
                       "a smaller icon size", 3)
    x.click(x.get(ident="left:iconSize"), fx=0.6)
    time.sleep(0.5)
    context.sizes = (before, large, wide, small, x.pane("left")["iconSize"])


@app_step("the thumbnails get larger or smaller at once, and the size is kept")
def size_kept(context):
    x = context.ui
    before, large, wide, small, last = context.sizes
    assert before[0] == 96, before
    assert wide > before[1], (before, wide)
    assert small < large and last != 96, context.sizes
    x.restart()
    x.go("left", context.folder)
    v.wait_view(x, "left", "icons")
    assert x.pane("left")["iconSize"] == last, (x.pane("left")["iconSize"], last)


@app_step("the user presses the four arrow keys, Enter and Cmd-Down")
def four_arrows(context):
    x = context.ui
    v.click_node(x, v.item(x, "f00.txt"))
    x.wait_selected("left", ["f00.txt"])
    pos = {n: x.frame(node)[:2] for n, node in v.items(x).items()}
    trail = []
    for k in ("right", "down", "left", "up"):
        was = x.pane("left")["selected"]
        x.key(k)
        now = eventually(lambda: x.pane("left")["selected"] != was and x.pane("left")["selected"],
                         f"the {k} arrow moves the selection", 3)
        trail.append((k, was[0], now[0]))
    context.trail, context.pos = trail, pos
    x.key("return")
    field = eventually(lambda: [n for n in x.all(role="AXTextField") if "f00.txt" in n.names],
                       "Enter opens the name to rename", 3)
    assert field
    x.key("escape")
    time.sleep(0.3)
    v.click_node(x, v.item(x, "aaa-sub"))
    x.wait_selected("left", ["aaa-sub"])
    x.key("cmd+down")
    x.wait_folder("left", x.path("home/f/aaa-sub"))


@app_step("the selection moves in all four directions, Enter renames and Cmd-Down opens")
def moved_four(context):
    for k, was, now in context.trail:
        (ax, ay), (bx, by) = context.pos[was], context.pos[now]
        ok = {"right": bx > ax and abs(by - ay) < 5, "left": bx < ax and abs(by - ay) < 5,
              "down": by > ay and abs(bx - ax) < 5, "up": by < ay and abs(bx - ax) < 5}[k]
        assert ok, (context.trail, k, (ax, ay), (bx, by))
    assert names_in(context.ui, "home/f")[1].startswith("f00"), "nothing was renamed"


def tree(context):
    """home/c: a/ (b/ (x.txt, y.txt), m.txt), z.txt"""
    x = context.ui
    x.mkdir("home/c/a/b")
    for rel in ("home/c/a/b/x.txt", "home/c/a/b/y.txt", "home/c/a/m.txt", "home/c/z.txt"):
        x.write(rel, rel)
    return x.path("home/c")


def open_columns(context, side="left"):
    x = context.ui
    f = tree(context)
    x.show(**{side: f})
    v.set_view(x, "columns", side)
    return f


@app_step("a folder is open as columns")
def open_as_columns(context):
    open_columns(context)


@app_step("the user selects a folder in it")
def selects_folder(context):
    v.click_column(context.ui, "a")


@app_step("its contents appear in the next column")
def next_column(context):
    x = context.ui
    a = v.column_item(x, "a")
    b = v.column_item(x, "b")
    m = v.column_item(x, "m.txt")
    assert b[0] == m[0] == a[0] + 1, (a[0], b[0], m[0])
    assert x.frame(b[1])[0] > x.frame(a[1])[0]


@app_step("a folder is open as columns, and a folder in it is selected")
def columns_folder_selected(context):
    open_columns(context)
    v.click_column(context.ui, "a")


@app_step("the user presses the right arrow, the down arrow and the left arrow")
def right_down_left(context):
    x = context.ui
    context.sel = []
    for k in ("right", "down", "left"):
        was = x.pane("left").get("selected")
        x.key(k)
        now = eventually(lambda: x.pane("left").get("selected") != was and x.pane("left").get("selected"),
                         f"the {k} arrow moves the selection (was {was})", 3)
        context.sel.append(now)


@app_step("the selection goes into the next column, one item down, and back to the folder")
def went_in(context):
    assert context.sel == [["b"], ["m.txt"], ["a"]], context.sel


@app_step("columns are open three folders deep in the pane that is not active, with a file selected in the third")
def deep_right(context):
    x = context.ui
    left = fill(context, "home/l", ["from.txt"])
    f = tree(context)
    x.show(left=left, right=f)
    v.set_view(x, "columns", "right")
    v.walk_columns(x, ["a", "b", "x.txt"], "right")
    x.click_row("left", "from.txt")
    x.wait_selected("left", ["from.txt"])
    assert x.active() == "left"


@app_step("the user copies a file to that pane with F5")
def f5_to_that(context):
    context.ui.key("f5")


@app_step("it is in the folder of the third column, and the path above names that folder")
def in_third(context):
    x = context.ui
    eventually(lambda: x.path("home/c/a/b/from.txt").is_file(), "the file is in the third folder")
    assert not x.path("home/c/from.txt").exists() and not x.path("home/c/a/from.txt").exists()
    paths = x.all(prefix="right:path:")
    last = max(paths, key=lambda n: int(n.ident.rsplit(":", 1)[1]))
    assert any(t.split(",")[0] == "b" for t in x.texts_of(last)), x.texts_of(last)


@app_step("a folder is sorted by size, largest first")
def sorted_size(context):
    x = context.ui
    x.mkdir("home/f/small-dir", "home/f/zz-dir")
    for name, size in (("a.txt", 100), ("b.txt", 9000), ("c.txt", 3000), ("d.txt", 50000)):
        x.write(f"home/f/{name}", size=size)
    x.show(left=x.path("home/f"))
    for _ in range(3):
        s = x.pane("left")["sort"]
        if s == {"column": "size", "ascending": False}:
            break
        x.press(x.get(ident="left:column:size"))
        time.sleep(0.4)
    assert x.pane("left")["sort"] == {"column": "size", "ascending": False}, x.pane("left")["sort"]
    context.list_order = x.rows("left")


@app_step("the user switches to icons and to columns")
def switch_both(context):
    x = context.ui
    context.orders = {}
    for view in ("icons", "columns"):
        v.set_view(x, view)
        time.sleep(0.7)
        context.orders[view] = v.order(x, "left", view)


@app_step("both have that order, with the folders above the files")
def same_order(context):
    want = context.list_order
    assert set(want[:2]) == {"small-dir", "zz-dir"} and want[2:] == ["d.txt", "b.txt", "c.txt", "a.txt"], want
    assert context.orders == {"icons": want, "columns": want}, (want, context.orders)


@app_step("a folder of photos that are only online")
def online_photos(context):
    x = context.ui
    x.mkdir("home/Cloud")
    online = []
    for i in range(6):
        p = x.write(f"home/Cloud/p{i}.png", v.png())
        online.append({"path": str(p), "bytes": 5000})
    x.settings(cloud=[{"name": "Cloud", "folder": str(x.path("home/Cloud")), "available": True,
                       "onlineOnly": online}])
    context.folder = x.path("home/Cloud")


@app_step("the user opens it as icons")
def opens_as_icons(context):
    x = context.ui
    x.show(left=context.folder)
    if x.pane("left")["view"] != "icons":
        v.set_view(x, "icons")
    time.sleep(3)


@app_step("each photo shows an icon, and all are still online only")
def icons_online(context):
    x = context.ui
    assert not x.seen("download"), x.seen("download")
    drawn = [s for s in x.seen("previewed") if "/Cloud/" in s.get("path", "")]
    assert not drawn, drawn
    mark = T("item.onlineOnly.aria")
    for i in range(6):
        node = v.item(x, f"p{i}.png")
        inner = list(macax.nodes(node.el))
        assert any(n.ident == "onlineOnly" or any(mark in t for t in n.names) for n in inner), \
            f"p{i}.png is not marked online only: {x.texts_of(node)}"


@app_step("columns are open three folders deep, and a file is selected in the last one")
def deep_left(context):
    x = context.ui
    f = tree(context)
    out = fill(context, "home/out", [])
    x.show(left=f, right=out)
    v.set_view(x, "columns")
    v.walk_columns(x, ["a", "b", "x.txt"])
    x.wait_selected("left", ["x.txt"])


@app_step("the file is copied to the folder of the other pane")
def copied_other(context):
    x = context.ui
    eventually(lambda: x.path("home/out/x.txt").is_file(), "x.txt is in the other pane's folder")
    assert x.path("home/c/a/b/x.txt").is_file()


@app_step("a pane with icons, and one with columns")
def icons_and_columns(context):
    x = context.ui
    fill(context, "home/l", [f"l{i:02}.txt" for i in range(12)])
    fill(context, "home/r", [f"r{i:02}.txt" for i in range(12)])
    x.show(left=x.path("home/l"), right=x.path("home/r"))
    v.set_view(x, "icons", "left")
    v.set_view(x, "columns", "right")
    x.make_active("left")


def ghosts(x, side, prefix):
    names = [f"{prefix}{i:02}.txt" for i in range(12)]

    found = set()

    def see():
        for n in x.all(prefix=f"{side}:"):
            if "ghost" in n.ident and n.ident.rsplit(":", 1)[-1] in names:
                found.add(n.ident.rsplit(":", 1)[-1])

    def check():
        see()
        assert found, "no ghost file in view"
        return True
    eventually(check, f"ghost files in the {side} pane")
    at = x.point(f"{side}:list")
    x.front()
    for _ in range(8):                 # a view holds only what is in view (5.9): scroll for the rest
        if len(found) == 12:
            break
        macax_b.scroll(at, -5, steps=3)
        time.sleep(0.3)
        see()
    assert len(found) == 12, f"ghost files seen: {sorted(found)}"


@app_step("the user copies 12 files to it")
def copies_twelve(context):
    x = context.ui
    failed = []
    for src, dst, view in (("left", "right", "columns"), ("right", "left", "icons")):
        x.make_active(src)
        x.key("cmd+a")
        eventually(lambda: len(x.pane(src).get("selected", [])) == 12, "12 selected")
        x.key("f5")
        try:
            x.get(ident="ghost.go")
            ghosts(x, dst, src[0])
            assert x.pane(dst)["view"] == view
            assert len(names_in(x, f"home/{dst[0]}")) == 12, "files were made before Enter"
        except AssertionError as e:
            failed.append(f"{view}: {e}")
        x.key("escape")
        x.gone(ident="ghost.go")
    context.ghost_failed = failed


@app_step("the ghost files stand in that view, before Enter")
def ghosts_stand(context):
    assert not context.ghost_failed, context.ghost_failed


def drag_node(x, node, to):
    a, b, w, h = x.frame(node)
    x.front()
    macax.drag((a + min(40, w / 2), b + min(h / 2, 30)), to)
    time.sleep(0.8)


@app_step("the user drags files out of it to the other pane")
def drags_out(context):
    x = context.ui

    def empty_spot(side):
        a, b, w, h = x.frame(x.get(ident=f"{side}:list"))
        return a + w / 2, b + h - 25
    drag_node(x, v.item(x, "l00.txt"), empty_spot("right"))
    context.moved_icons = eventually(lambda: x.path("home/r/l00.txt").is_file(), "dragged out of the icons")
    time.sleep(0.5)
    drag_node(x, v.column_item(x, "r01.txt", "right")[1], empty_spot("left"))
    eventually(lambda: x.path("home/l/r01.txt").is_file(), "dragged out of the columns")


@app_step("they are moved or copied as from a list")
def as_from_list(context):
    x = context.ui
    # a drag on one disk moves, as from a list
    eventually(lambda: not x.path("home/l/l00.txt").exists() and not x.path("home/r/r01.txt").exists(),
               "both were moved, not copied")


@app_step("a folder of 10,000 items is open as a list")
def ten_thousand(context):
    x = context.ui
    x.mkdir("home/big")
    for i in range(10000):
        open(x.path(f"home/big/f{i:05}.txt"), "w").close()
    x.show(left=x.path("home/big"))
    x.wait_state(lambda s: s["panes"]["left"].get("rows") == 10000, "10000 rows", 60)
    v.wait_view(x, "left", "list")


@app_step("the user switches to icons and to columns, 20 times")
def switches_20(context):
    x = context.ui
    context.ms = {"icons": [], "columns": []}
    for i in range(20):
        for view, combo in (("icons", "cmd+1"), ("columns", "cmd+3")):
            had = len(x.seen("time"))
            x.key(combo)
            line = eventually(lambda: [s for s in x.seen("time")[had:] if s.get("what") == "viewShown"],
                              f"a viewShown time for {view}", 15, 0.05)[0]
            context.ms[view].append(line["ms"])
            v.wait_view(x, "left", view, 15)
            x.key("cmd+2")
            v.wait_view(x, "left", "list", 15)


@app_step("in 19 of 20 times the new view is there within 500 ms; thumbnails may follow")
def within_500(context):
    for view, ms in context.ms.items():
        assert len(ms) == 20 and sorted(ms)[18] <= 500, f"{view}: {ms}"


@app_step("a session that is allowed has opened a tab of its own")
def session_tab(context):
    x = context.ui
    si = StandIn(x)
    si.setup(name="boat-shed")
    x.mkdir("home/s")
    x.write("home/s/one.txt", "1")
    x.show(left=x.path("home"), right=x.path("home/Downloads"))
    ui3.open_lower(x)
    ui3.new_claude(x)
    s = si.attach()
    r = s.mcp("open_folder", folder=str(x.path("home/s")))
    assert not r["isError"], r
    context.session_, context.tab_id = s, r["json"]["tab"]
    context.views_before = {side: x.pane(side)["view"] for side in ("left", "right")}


@app_step("it asks for icons in that tab")
def asks_icons(context):
    r = context.session_.mcp("set_view", tab=context.tab_id, view="icons")
    assert not r["isError"], r


@app_step("the tab shows icons when the user clicks it, and the view of the tabs of the user has not changed")
def tab_icons(context):
    x = context.ui
    st = x.state()
    side = [s for s in ("left", "right") if any(t.get("id") == context.tab_id for t in st["panes"][s].get("tabs", []))]
    assert side, st["panes"]
    side = side[0]
    n = [t.get("id") for t in st["panes"][side]["tabs"]].index(context.tab_id)
    assert st["panes"][side]["view"] == "list", "the tab of the user in that pane changed"
    x.click(x.get(ident=f"{side}:tab:{n + 1}"))
    v.wait_view(x, side, "icons")
    v.item(x, "one.txt", side)
    x.click(x.get(ident=f"{side}:tab:1"))
    v.wait_view(x, side, "list")
    other = x.other(side)
    assert x.pane(other)["view"] == context.views_before[other]


@app_step("a folder of 20,000 photos is open as icons")
def photos_20000(context):
    x = context.ui
    x.mkdir("home/photos")
    data = v.png()
    for i in range(20000):
        with open(x.path(f"home/photos/p{i:05}.png"), "wb") as fh:
            fh.write(data)
    x.show(left=x.path("home/photos"))
    x.wait_state(lambda s: s["panes"]["left"].get("rows") == 20000, "20000 items", 90)
    if x.pane("left")["view"] != "icons":
        v.set_view(x, "icons")
    eventually(lambda: v.items(x), "icons are drawn", 30)


def rss_mb(pid):
    return int(subprocess.check_output(["ps", "-o", "rss=", "-p", str(pid)]).split()[0]) / 1024


@app_step("the user scrolls from top to bottom")
def scrolls(context):
    x = context.ui
    at = x.point(v.item(x, "p00005.png"))      # a point that is on screen: the list may be as high as its items
    print("list frame", x.frame("left:list"), "item", x.frame(v.item(x, "p00005.png")))
    had = len(x.seen("time"))
    context.memory = [rss_mb(x.app.pid)]
    x.front()
    end = time.time() + 150
    context.last_seen = []
    while time.time() < end:
        macax_b.scroll(at, -200, steps=40, pause=0.016)
        context.memory.append(rss_mb(x.app.pid))
        now = sorted(v.items(x))
        context.last_seen.append(now[-1] if now else None)
        if "p19999.png" in now:
            break
    context.reached = "p19999.png" in v.items(x)
    time.sleep(1.0)
    context.gaps = [s["ms"] for s in x.seen("time")[had:] if s.get("what") == "scrollGap"]


@app_step("scrolling goes on without a stop of more than 200 ms, and memory stays below 500 MB")
def smooth(context):
    assert context.reached, (f"the bottom was not reached: {context.last_seen[:5]} ... {context.last_seen[-5:]}; "
                            f"list {context.ui.frame('left:list')}, window {context.ui.frame(macax.attr(context.ui.app.el, 'AXMainWindow'))}")
    assert context.gaps, "no scrollGap line"
    assert max(context.gaps) <= 200, f"longest gap {max(context.gaps)} ms; {context.gaps[:20]}"
    assert max(context.memory) < 500, f"memory {max(context.memory):.0f} MB"


@app_step("a pane of 280 points wide shows columns")
def narrow_columns(context):
    x = context.ui
    x.mkdir("home/d/one/two/three/four")
    x.write("home/d/one/two/three/four/end.txt", "end")
    x.show(left=x.path("home/d"), right=x.path("home/Downloads"))
    v.set_view(x, "columns")
    for _ in range(12):
        if x.pane("left")["width"] <= 281:
            break
        x.menu("cmd.narrowerPane")
    assert 279 <= x.pane("left")["width"] <= 290, x.pane("left")["width"]


@app_step("the user walks four folders deep")
def walks_four(context):
    x = context.ui
    v.click_column(x, "one")
    for name in ("two", "three", "four", "end.txt"):
        x.key("right")
        x.wait_selected("left", [name])
    time.sleep(0.5)


def visible(x, name):
    """Points of the item's width that lie inside the pane."""
    hits = [node for c, n, node in v.column_items(x) if n == name]
    if not hits:
        return 0, 0
    edge, divider = x.frame(x.get(ident="sidebar.edge")), x.frame(x.get(ident="divider"))
    a = edge[0] + edge[2]
    w = divider[0] - a
    ia, _, iw, _ = x.frame(hits[0])
    return max(0, min(a + w, ia + iw) - max(a, ia)), iw


@app_step("the last two columns can be read, and the others are reached by scrolling")
def last_two(context):
    x = context.ui
    last, before, first = visible(x, "end.txt"), visible(x, "four"), visible(x, "one")
    assert last[0] >= min(last[1], 100) - 2 and last[1] > 0, f"the last column: {last}"
    assert before[0] >= 80, f"the column before the last: {before}"
    assert first[0] < 20, f"the first column is still in view: {first}"
    fx, fy, fw, fh = x.frame(v.column_item(x, "end.txt")[1])
    x.front()
    at = (fx + min(fw, 60) / 2, fy + fh * 4)
    print("columns: end", x.frame(v.column_item(x, "end.txt")[1]), "at", at)
    ways = [("lines", lambda: macax_b.scroll_x(at, 10, steps=30)),
            ("pixels", lambda: macax_b.swipe_x(at, 60)),
            ("shift", lambda: macax_b.swipe_x(at, 60, shift=True)),
            ("trackpad", lambda: macax_b.trackpad_x(at, 40)),
            ("lines, other sign", lambda: macax_b.scroll_x(at, -10, steps=30)),
            ("trackpad, other sign", lambda: macax_b.trackpad_x(at, -40)),
            # what a screen reader does to reach something that is scrolled out of view
            ("AXScrollLeftByPage", lambda: [macax.action(n.el, "AXScrollLeftByPage")
                                            for n in x.all(role="AXScrollArea") for _ in range(3)])]
    for name, way in ways:
        way()
        time.sleep(1.0)
        if visible(x, "one")[0] >= 80:
            print("scrolled back by", name)
            return
    bars = [(n.role, n.ident, n.names, x.frame(n)) for n in x.all(role="AXScrollBar")]
    areas = [(n.ident, x.frame(n), list(macax.AX.AXUIElementCopyActionNames(n.el, None)[1] or []))
             for n in x.all(role="AXScrollArea")]
    raise AssertionError(f"scrolling does not bring the first folders back: one {visible(x, 'one')}, "
                         f"end {x.frame(v.column_item(x, 'end.txt')[1])}, at {at}, scroll bars {bars}, scroll areas {areas}")


@app_step("columns are open three folders deep")
def three_deep(context):
    x = context.ui
    open_columns(context)
    v.walk_columns(x, ["a", "b", "x.txt"])


@app_step("another program removes the folder of the second column")
def removes_second(context):
    shutil.rmtree(context.ui.path("home/c/a"))


@app_step("the pane shows the nearest folder that is still there, and says so")
def nearest(context):
    x = context.ui
    x.wait_folder("left", x.path("home/c"))
    x.says(T("msg.folderGone", folder="b")[1:])
    v.column_item(x, "z.txt")


# ---------------------------------------------------------------- US-30
@app_step("a folder that was never grouped")
def never_grouped(context):
    has_opener(context, fill(context, "home/f", ["a.txt", "b.png"]))


@app_step("there are no groups")
def no_groups(context):
    x = context.ui
    x.get(ident="left:row:a.txt") if x.pane("left")["view"] == "list" else v.item(x, "a.txt")
    assert (x.pane("left").get("group") or "none") == "none", x.pane("left")
    assert not x.pane("left").get("groups"), x.pane("left")["groups"]
    assert not x.all(prefix="left:group:")


@app_step("a folder with documents, pictures and folders")
def docs_pictures(context):
    x = context.ui
    f = fill(context, "home/f", ["a.txt", "b.txt", "c.png", "d.png"])
    x.mkdir("home/f/dir1", "home/f/dir2")
    x.show(left=f)


@app_step("the user arranges by kind")
def by_kind(context):
    v.arrange(context.ui, "kind")


def titles_on_screen(x, side="left"):
    heads = sorted(x.all(prefix=f"{side}:group:"), key=lambda n: int(n.ident.rsplit(":", 1)[1]))
    return [" ".join(x.texts_of(n)) for n in heads]


@app_step("each kind has a title with its items under it")
def kind_titles(context):
    x = context.ui
    g = v.groups(x)
    assert [sorted(n) for _, n in g][0] == ["dir1", "dir2"], g
    rest = sorted(sorted(n) for _, n in g[1:])
    assert rest == [["a.txt", "b.txt"], ["c.png", "d.png"]], g
    heads = titles_on_screen(x)
    assert len(heads) == 3, heads
    for (title, names), head in zip(g, heads):
        assert title.lower() in head.lower(), (title, head)
    # every row stands under its own title
    tops = [x.frame(n)[1] for n in sorted(x.all(prefix="left:group:"), key=lambda n: x.frame(n)[1])]
    for i, (_, names) in enumerate(g):
        for name in names:
            y = x.frame(x.row("left", name))[1]
            assert y > tops[i] and (i + 1 == len(tops) or y < tops[i + 1]), (name, y, tops)


DATES = [("today.txt", "2026-06-20T09:00"), ("yest.txt", "2026-06-19T09:00"), ("week.txt", "2026-06-15T09:00"),
         ("month.txt", "2026-06-01T09:00"), ("march.txt", "2026-03-10T09:00"), ("old.txt", "2025-05-05T09:00")]


@app_step("it is 20 June 2026, and there are files changed today, on 19 June, 15 June, 1 June, 10 March 2026 and 5 May 2025")
def june(context):
    x = context.ui
    x.settings(now="2026-06-20T12:00:00Z", timeZone="Europe/Brussels")
    f = fill(context, "home/f", [n for n, _ in DATES])
    for name, when in DATES:
        stamp = dt.datetime.fromisoformat(when + "+02:00").timestamp()
        os.utime(x.path(f"home/f/{name}"), (stamp, stamp))
    x.show(left=f)


@app_step("the user arranges by date")
def by_date(context):
    v.arrange(context.ui, "date")


@app_step("the groups are, from the top: today, yesterday, last 7 days, last 30 days, March 2026 and 2025, each with one file")
def date_groups(context):
    g = v.groups(context.ui)
    assert [n for _, n in g] == [[n] for n, _ in DATES], g
    want = ["today", "yesterday", "7 days", "30 days", "march", "2025"]
    for (title, _), w in zip(g, want):
        assert w in title.lower(), (w, g)


@app_step("a folder with 2 folders and 5 files")
def two_five(context):
    x = context.ui
    x.mkdir("home/f/dir1", "home/f/dir2")
    for name, size in (("a.txt", 10), ("b.png", 2000), ("c.pdf", 3_000_000), ("d.txt", 100), ("e.md", 5)):
        x.write(f"home/f/{name}", size=size)
    x.show(left=x.path("home/f"))


@app_step("the user arranges by date, by size and by kind")
def all_three(context):
    context.grouped = {}
    for by in ("date", "size", "kind"):
        v.arrange(context.ui, by)
        context.grouped[by] = (v.groups(context.ui), titles_on_screen(context.ui))


@app_step("each time the 2 folders are a group of their own at the top")
def folders_top(context):
    for by, (g, heads) in context.grouped.items():
        assert g and sorted(g[0][1]) == ["dir1", "dir2"], (by, g)
        assert heads and g[0][0].lower() in heads[0].lower(), (by, heads)


@app_step("files of 10 KB, 5 MB and 2 GB")
def three_sizes(context):
    x = context.ui
    x.mkdir("home/f")
    for name, size in (("small.bin", 10_000), ("mid.bin", 5_000_000), ("large.bin", 2_000_000_000)):
        with open(x.path(f"home/f/{name}"), "wb") as fh:
            fh.truncate(size)
    x.show(left=x.path("home/f"))


@app_step("the user arranges by size")
def by_size(context):
    v.arrange(context.ui, "size")


@app_step("they are in three groups")
def three_groups(context):
    g = v.groups(context.ui)
    assert [n for _, n in g] == [["large.bin"], ["mid.bin"], ["small.bin"]], g


@app_step("a folder was left arranged by kind")
def left_arranged(context):
    x = context.ui
    f = fill(context, "home/f", ["a.txt", "c.png"])
    x.show(left=f)
    v.arrange(x, "kind")
    x.go("left", x.path("home"))
    context.folder = f


@app_step("it is arranged by kind")
def is_arranged(context):
    x = context.ui
    x.wait_state(lambda s: s["panes"]["left"].get("group") == "kind", "arranged by kind")
    assert len(v.groups(x)) == 2, v.groups(x)
    eventually(lambda: len(x.all(prefix="left:group:")) == 2, "two group titles")


@app_step("a folder is arranged by kind")
def arranged_kind(context):
    x = context.ui
    x.mkdir("home/f")
    for name, size in (("a.txt", 300), ("b.txt", 9000), ("c.txt", 20), ("d.png", 50), ("e.png", 7000), ("f.png", 600)):
        x.write(f"home/f/{name}", size=size)
    x.show(left=x.path("home/f"))
    v.arrange(x, "kind")


@app_step("the user sorts by size")
def sorts_size(context):
    x = context.ui
    x.press(x.get(ident="left:column:size"))
    x.wait_state(lambda s: s["panes"]["left"]["sort"]["column"] == "size", "sorted by size")


@app_step("the items are sorted by size inside each group")
def sorted_in_groups(context):
    x = context.ui
    up = x.pane("left")["sort"]["ascending"]
    g = v.groups(x)
    assert len(g) == 2, g
    for _, names in g:
        sizes = [x.path(f"home/f/{n}").stat().st_size for n in names]
        assert sizes == sorted(sizes, reverse=not up), (g, sizes, up)
    rows = x.rows("left")
    assert rows == [n for _, names in g for n in names], (rows, g)


@app_step("a folder is arranged")
def arranged(context):
    x = context.ui
    x.show(left=fill(context, "home/f", ["a.txt", "b.txt", "c.png", "d.png"]))
    v.arrange(x, "kind")


@app_step("the user goes down with the arrow key past the end of a group")
def past_end(context):
    x = context.ui
    g = v.groups(x)
    context.groups = g
    x.click_row("left", g[0][1][-1])
    x.wait_selected("left", [g[0][1][-1]])
    x.key("down")


@app_step("the selection goes to the first item of the next group")
def next_group(context):
    context.ui.wait_selected("left", [context.groups[1][1][0]])


@app_step("the user looks at the Arrange button")
def looks_arrange(context):
    context.button = context.ui.get(ident="left:arrange")


@app_step("it is grey and says why")
def grey(context):
    x = context.ui
    v.wait_view(x, "left", "columns")

    def check():
        node = x.get(ident="left:arrange")
        assert not macax.enabled(node.el), "the button is not grey"
        texts = x.texts_of(node) + [str(macax.attr(node.el, "AXHelp"))] + x.screen()
        assert any(v.NOT_COLUMNS in t for t in texts), f"no reason on the button: {texts}"
        return True
    eventually(check, "Arrange is grey and says why")


@app_step("the user arranges it by date")
def arranges_date(context):
    x = context.ui
    had = len(x.seen("time"))
    v.arrange(x, "date")
    context.grouped_ms = eventually(lambda: [s["ms"] for s in x.seen("time")[had:] if s.get("what") == "grouped"],
                                    "a grouped time", 15)[0]


@app_step("the groups are there within 1 second")
def one_second(context):
    assert context.grouped_ms <= 1000, f"{context.grouped_ms} ms"
    assert context.ui.all(prefix="left:group:"), "no group title on screen"


# ---------------------------------------------------------------- US-28
@app_step("the section Devices is open")
def devices_open(context):
    x = context.ui
    x.start()
    x.get(ident="sidebar:devices:1")
    assert not v.is_folded(x, "devices")


@app_step("the user clicks its title")
def clicks_title(context):
    x = context.ui
    x.click(v.section_title(x, "devices"))


@app_step("only the title stays, with a sign that it is folded")
def only_title(context):
    x = context.ui
    eventually(lambda: v.is_folded(x, "devices"), "Devices is folded")
    x.gone(ident="sidebar:devices:1")
    v.section_title(x, "devices")
    assert v.folded_mark(x, "devices"), x.texts_of(v.section_title(x, "devices"))


@app_step("the section Devices is folded")
def devices_folded(context):
    x = context.ui
    x.start()
    v.fold(x, "devices")
    x.gone(ident="sidebar:devices:1")


@app_step("its items are back at once")
def items_back(context):
    x = context.ui
    x.get(ident="sidebar:devices:1", timeout=2)
    assert not v.is_folded(x, "devices") and not v.folded_mark(x, "devices")


@app_step("Devices is folded")
def only_devices(context):
    x = context.ui
    x.start()
    v.fold(x, "devices")


@app_step("Devices is folded, and the other sections are open")
def still_folded(context):
    x = context.ui
    eventually(lambda: x.state().get("folded") == ["devices"], "only Devices is folded")
    assert v.folded_mark(x, "devices") and not x.all(ident="sidebar:devices:1")
    for section in ("favorites", "sessions", "recent"):
        assert not v.folded_mark(x, section), section


@app_step("the sidebar has the keyboard, on the title of a section")
def keyboard_on_title(context):
    x = context.ui
    x.start()
    x.get(ident="sidebar:devices:1")

    x.make_active("left")
    x.key("ctrl+cmd+up")                   # the previous area from the left pane: the sidebar
    time.sleep(0.4)
    for _ in range(12):
        x.key("up")
    # Werf does not tell which line has the keyboard: the line whose left arrow folds Devices is its title
    for _ in range(14):
        x.key("left")
        time.sleep(0.4)
        folded = x.state().get("folded") or []
        if folded:
            x.key("right")
            eventually(lambda: not x.state().get("folded"), "the right arrow opens the section again", 3)
            if folded == ["devices"]:
                return
        x.key("down")
    raise AssertionError("the arrows never folded Devices: the sidebar has no keyboard or its titles are not lines")


@app_step("the user presses the left arrow and then the right arrow")
def left_right(context):
    x = context.ui
    x.key("left")
    eventually(lambda: v.is_folded(x, "devices"), "left folds", 3)
    x.gone(ident="sidebar:devices:1")
    x.key("right")


@app_step("the section folds, and then opens")
def opens_again(context):
    x = context.ui
    eventually(lambda: not v.is_folded(x, "devices"), "right opens", 3)
    x.get(ident="sidebar:devices:1")


@app_step("the rows are compact")
def compact(context):
    x = context.ui
    x.show(left=fill(context, "home/l", ["a.txt"]), right=fill(context, "home/r", ["b.txt"]))
    context.heights = x.frame(x.row("left", "a.txt"))[3], x.frame(x.row("right", "b.txt"))[3]
    assert x.state().get("rowHeight") is not None


@app_step("the user picks comfortable in the settings")
def picks_comfortable(context):
    x = context.ui
    context.row_before = x.state()["rowHeight"]
    settings_window(x)
    tab = eventually(lambda: [n for n in x.all(text=v.TAB_LOOK, exact=True)
                              if n.role in ("AXButton", "AXRadioButton", "AXTab")], "the tab Look")[0]
    x.press(tab)
    time.sleep(0.5)
    node = eventually(lambda: [n for n in x.all(text=v.COMFORTABLE)
                               if n.role in ("AXRadioButton", "AXButton", "AXPopUpButton", "AXCheckBox")],
                      "the choice comfortable")[0]
    x.press(node)
    time.sleep(0.5)
    x.key("cmd+w")


@app_step("the rows of both panes are higher at once, and a restart keeps it")
def higher(context):
    x = context.ui

    def heights():
        return x.frame(x.row("left", "a.txt"))[3], x.frame(x.row("right", "b.txt"))[3]
    now = eventually(lambda: all(n > o for n, o in zip(heights(), context.heights)) and heights(),
                     f"higher rows than {context.heights}")
    assert x.state()["rowHeight"] > context.row_before
    x.restart()
    x.go("left", x.path("home/l"))
    x.go("right", x.path("home/r"))
    eventually(lambda: heights() == now, f"the rows are still {now} high")


def title_point(x, section):
    return x.point(v.section_title(x, section))


@app_step("Favorites is folded")
def favorites_folded(context):
    x = context.ui
    fill(context, "home/src", ["drag.txt"])
    x.mkdir("home/src/dragdir", "home/FavOne")
    x.settings(finder={"readable": True, "favorites": [str(x.path("home/FavOne"))], "recent": []})
    x.show(left=x.path("home/src"))
    v.fold(x, "favorites")
    context.favs = len(v.section_entries(x, "favorites"))
    assert context.favs == 0


@app_step("the user drags a file onto its title and waits a second")
def drag_wait(context):
    x = context.ui
    to = title_point(x, "favorites")

    def probe():
        time.sleep(1.0)
        return (v.is_folded(x, "favorites"), len(v.section_entries(x, "favorites")))
    context.probe = drag_row(x, "left", "drag.txt", to, probe=probe, esc=True)


@app_step("the section opens, so that the file can go to a favorite")
def section_opened(context):
    folded, entries = context.probe
    assert not folded and entries >= 1, f"folded={folded}, favorites shown={entries}"


@app_step("the user drags a folder onto its title and lets go at once")
def drag_drop(context):
    x = context.ui
    to = title_point(x, "favorites")
    x.row("left", "dragdir")
    a, b, w, h = x.frame(x.row("left", "dragdir"))
    x.front()
    Q = macax.Quartz
    start = (a + min(60, w / 3), b + h / 2)
    macax.post_mouse(Q.kCGEventMouseMoved, start)
    time.sleep(0.2)
    macax.post_mouse(Q.kCGEventLeftMouseDown, start)
    time.sleep(0.4)
    for i in range(1, 11):
        macax.post_mouse(Q.kCGEventLeftMouseDragged,
                         (start[0] + (to[0] - start[0]) * i / 10, start[1] + (to[1] - start[1]) * i / 10))
        time.sleep(0.02)
    macax.post_mouse(Q.kCGEventLeftMouseUp, to)
    time.sleep(0.8)


@app_step("it is added to the own favorites, as in phase 1, and the section opens")
def added_fav(context):
    x = context.ui
    x.says(T("side.favoriteAdded", name="dragdir"))
    eventually(lambda: not v.is_folded(x, "favorites"), "Favorites opens")
    side_item(x, "favorites", "dragdir")


@app_step("the section of the Claude sessions is folded")
def sessions_folded(context):
    x = context.ui
    si = StandIn(x)
    si.setup(name="boat-shed")
    x.start()
    context.other = si.start("boat-shed", x.path("home/Documents"), app="Warp")
    context.other.status("busy")
    side_item(x, "sessions", "boat-shed")
    v.fold(x, "sessions")
    x.gone(ident="sidebar:sessions:1")


@app_step("a session starts to wait for the user")
def starts_waiting(context):
    context.other.status("waiting", "permission prompt")


@app_step("the title shows that one session waits")
def one_waits(context):
    x = context.ui
    want = v.ONE_WAITS.lower()

    def check():
        texts = x.texts_of(v.section_title(x, "sessions")) + x.all(ident="side.waiting") + []
        flat = []
        for t in texts:
            flat += [t] if isinstance(t, str) else x.texts_of(t)
        assert any(want in t.lower() for t in flat), flat
        return True
    eventually(check, f"the title says {want}", 8)
    assert v.is_folded(x, "sessions")
