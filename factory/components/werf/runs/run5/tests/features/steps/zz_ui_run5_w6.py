"""Screen steps of run 5, writer w6: US-41 change marks, US-42 the duck, US-43 the extras."""
import json
import os
import threading
import time

import macax
import macax_b
import ui5_w5 as g
import ui5_w6 as w
from standin import StandIn
from ui import T, eventually, fixed
from uisteps import app_step, drag_row, resize, settings_window


def opener(context, rel, name):
    context.folder_rel = rel
    context.open_it = lambda c: c.ui.go("left", c.ui.path(rel))
    context.in_view = name


def ten(context):
    x = context.ui
    w.folder(x, "home/seen", [f"f{i:02}.txt" for i in range(10)])
    return x


# ================================================================= US-41
@app_step("the user left a folder with 10 items, and another program then added one and changed one")
def c1(context):
    x = ten(context)
    w.visit(x, "home/seen")
    w.change(x, "home/seen/f03.txt")
    w.change(x, "home/seen/new.txt")
    context.changed = ["f03.txt", "new.txt"]
    opener(context, "home/seen", "new.txt")


@app_step("the user opens the folder again")
def c1w(context):
    context.open_it(context)


def shows_marked(x, names):
    def check():
        got = w.marked_names(x)
        assert got == sorted(names), f"dots at {got}, wanted {sorted(names)}"
        state = w.marks(x)
        flagged = sorted(n for n, m in state.items() if m.get("changed"))
        assert flagged == sorted(names), f"the state marks {flagged}"
        return True
    eventually(check, f"only {names} are marked", 4)
    for n in names:
        assert w.row_says(x, n, T("mark.changed.aria")), f"{n} does not say it: {x.texts_of(x.row('left', n))}"


@app_step("the two items are lightly marked, and the others are not")
def c1t(context):
    x = context.ui
    x.wait_rows("left", lambda n: len(n) == 11, "11 rows")
    shows_marked(x, context.changed)


@app_step("marked items are in view")
def c2(context):
    x = ten(context)
    x.settings(now=w.now_iso(2))      # whole seconds: not before the files were made
    w.visit(x, "home/seen")
    w.change(x, "home/seen/f03.txt")
    x.settings(now=w.now_iso(1))
    x.go("left", x.path("home/seen"))
    context.marked_at = time.time()
    eventually(lambda: w.dot(x, "f03.txt") is not None, "f03.txt has its mark", 4)


@app_step("10 seconds pass")
def c2w(context):
    x = context.ui
    time.sleep(3)
    assert w.dot(x, "f03.txt") is not None, "the mark is gone after 3 seconds already"
    x.clock(11)     # the limit of 10 seconds follows `now`; the drawing may follow the real clock


@app_step("the marks have faded away")
def c2t(context):
    x = context.ui
    eventually(lambda: not w.marked_names(x), "no dot is left", 12)


@app_step("6 of the 10 items changed since the last visit")
def c3(context):
    x = ten(context)
    w.visit(x, "home/seen")
    for i in range(6):
        w.change(x, f"home/seen/f{i:02}.txt")
    opener(context, "home/seen", "f00.txt")


@app_step("no item is marked, and a line says that 6 items changed")
def c3t(context):
    x = context.ui
    x.says(T("mark.count", n=6))
    assert not w.marked_names(x), f"items are marked: {w.marked_names(x)}"


def moving(x, name, side="left"):
    m = w.marks(x, side).get(name) or {}
    return bool(m.get("now")) and w.dot(x, name, side) is not None


@app_step("the folder is open, and another program is writing a file in it")
def c4(context):
    x = context.ui
    w.folder(x, "home/live", ["a.txt", "grow.log"])
    x.show(left=x.path("home/live"))
    context.writer = w.Writer(x, "home/live/grow.log")


@app_step("the user looks at the file")
def c4w(context):
    context.ui.row("left", "grow.log")


@app_step("it has a moving mark, which stops 2 seconds after the last change")
def c4t(context):
    x = context.ui
    eventually(lambda: moving(x, "grow.log"), "grow.log has the moving mark", 4)
    assert w.row_says(x, "grow.log", T("mark.now.aria")), x.texts_of(x.row("left", "grow.log"))
    time.sleep(2.5)
    assert moving(x, "grow.log"), "the mark stopped while the file was still written"
    context.writer.stop()
    last = context.writer.last
    time.sleep(max(0, last + 1.0 - time.time()))
    assert (w.marks(x).get("grow.log") or {}).get("now"), "the mark stopped within 1 s of the last change"
    eventually(lambda: not (w.marks(x).get("grow.log") or {}).get("now")
               and not w.row_says(x, "grow.log", T("mark.now.aria")), "the moving mark stops", 3.5)
    assert time.time() - last < 4.5, f"the mark moved {time.time() - last:.1f} s after the last change"


def session(context, cwd):
    x = context.ui
    si = StandIn(x)
    si.setup(name="boat-shed")
    s = si.start("boat-shed", cwd, app="Warp", status="busy")
    s.status("busy")
    return s


@app_step("a Claude session runs in the folder, and a file in a subfolder of it is being written")
def c5(context):
    x = context.ui
    w.folder(x, "home/proj/sub", ["code.py"])
    w.folder(x, "home/proj", ["readme.txt"])
    session(context, x.path("home/proj"))
    x.show(left=x.path("home/proj"))
    x.get(ident="sidebar:sessions:1", timeout=8)
    context.writer = w.Writer(x, "home/proj/sub/code.py")


@app_step("the user looks at that subfolder")
def c5w(context):
    context.ui.row("left", "sub")


@app_step('the moving mark has the text "Claude is writing"')
def c5t(context):
    x = context.ui
    eventually(lambda: moving(x, "sub"), "the subfolder has the moving mark", 6)
    eventually(lambda: w.row_says(x, "sub", T("mark.claude")) or x.all(text=T("mark.claude")),
               "the text Claude is writing", 6)
    assert w.marks(x)["sub"].get("claude"), w.marks(x)["sub"]


@app_step("no Claude session runs in the folder")
def c6(context):
    x = context.ui
    w.folder(x, "home/plain", ["a.txt"])
    x.show(left=x.path("home/plain"))
    context.written = "home/plain/a.txt"


@app_step("the folder of the Claude session is the home folder")
def c10(context):
    x = context.ui
    x.write("home/notes.txt", "n")
    session(context, x.home)
    x.show(left=x.home)
    x.get(ident="sidebar:sessions:1", timeout=8)
    context.written = "home/notes.txt"


@app_step("another program writes a file in it")
def c6w(context):
    context.writer = w.Writer(context.ui, context.written)


def moving_without_claude(context):
    x = context.ui
    name = os.path.basename(context.written)
    eventually(lambda: moving(x, name), f"{name} has the moving mark", 5)
    end = time.time() + 2
    while time.time() < end:
        assert not x.all(text=T("mark.claude")), "Claude is writing is shown"
        assert not any(m.get("claude") for m in w.marks(x).values()), w.marks(x)
        time.sleep(0.3)


@app_step("the moving mark has no text about Claude")
def c6t(context):
    moving_without_claude(context)
    assert not context.ui.all(text="Claude", prefix="left:row:"), "a row speaks of Claude"


@app_step('the text "Claude is writing" is not shown')
def c10t(context):
    moving_without_claude(context)


@app_step("a folder that was never opened in Werf")
def c7(context):
    x = context.ui
    w.folder(x, "home/fresh", ["a.txt", "b.txt", "c.txt"], age=1)
    x.start()
    context.open_it = lambda c: c.ui.go("left", c.ui.path("home/fresh"))
    context.in_view = "a.txt"


@app_step("nothing is marked")
def c7t(context):
    x = context.ui
    x.wait_rows("left", lambda n: len(n) == 3, "the three files")
    time.sleep(1.5)
    assert not w.marked_names(x), w.marked_names(x)
    assert not [m for m in w.marks(x).values() if m.get("changed")], w.marks(x)
    assert not x.all(text=fixed("mark.count") or "changed since your last visit"), "a count of changes is shown"


@app_step("the user quit Werf, and a file changed")
def c8(context):
    x = ten(context)
    w.visit(x, "home/seen")
    x.quit()
    time.sleep(1.2)
    w.change(x, "home/seen/f05.txt")
    context.changed = ["f05.txt"]


@app_step("the user starts Werf and opens the folder")
def c8w(context):
    x = context.ui
    x.start()
    x.go("left", x.path("home/seen"))


@app_step("the file is marked")
def c8t(context):
    shows_marked(context.ui, context.changed)


@app_step('the setting "Reduce motion" of macOS is on')
def c9(context):
    context.ui.settings(reduceMotion=True)


@app_step("a file is being written")
def c9w(context):
    x = context.ui
    w.folder(x, "home/live", ["a.txt", "grow.log"])
    x.show(left=x.path("home/live"))
    x.row("left", "grow.log")
    context.writer = w.Writer(x, "home/live/grow.log")


@app_step("the mark stands still, and VoiceOver can say that the file is changing")
def c9t(context):
    x = context.ui
    eventually(lambda: moving(x, "grow.log"), "grow.log has the mark", 4)
    assert w.row_says(x, "grow.log", T("mark.now.aria")), x.texts_of(x.row("left", "grow.log"))
    frames = set()
    for _ in range(5):
        frames.add(tuple(round(v, 1) for v in x.frame(w.dot(x, "grow.log"))))
        time.sleep(0.2)
    assert len(frames) == 1, f"the mark changes its place or size: {frames}"


@app_step("the user copies a file with Werf into a folder that is not in view")
def c11(context):
    x = context.ui
    w.folder(x, "home/dest", [f"old{i}.txt" for i in range(6)])
    w.visit(x, "home/dest")
    x.write("home/from/copied.txt", "copied by Werf")
    x.write("home/dest/control.txt", "made by another program")
    x.go("left", x.path("home/from"))
    x.send("drop", **{"from": "other", "app": "Mail", "items": [{"file": str(x.path("home/from/copied.txt"))}],
                      "onto": {"folder": str(x.path("home/dest"))}})
    eventually(lambda: x.path("home/dest/copied.txt").is_file(), "the file is copied", 8)
    time.sleep(1)
    opener(context, "home/dest", "copied.txt")


@app_step("the file is not marked")
def c11t(context):
    x = context.ui
    # the file of another program is marked, so marks do work in this folder
    eventually(lambda: w.dot(x, "control.txt") is not None, "control.txt, not made by Werf, is marked", 4)
    assert w.dot(x, "copied.txt") is None, "the file that Werf copied is marked"
    assert not (w.marks(x).get("copied.txt") or {}).get("changed"), w.marks(x)["copied.txt"]


@app_step("the Mac slept, and the time zone changed, between two visits")
def c12(context):
    x = ten(context)
    x.settings(timeZone="Europe/Brussels")
    w.visit(x, "home/seen")
    x.send("sleep")
    x.settings(timeZone="Pacific/Auckland")
    w.change(x, "home/seen/f02.txt")
    w.change(x, "home/seen/added.txt")
    x.send("wake")
    context.changed = ["added.txt", "f02.txt"]
    opener(context, "home/seen", "added.txt")


@app_step("only the items that really changed are marked")
def c12t(context):
    x = context.ui
    x.wait_rows("left", lambda n: len(n) == 11, "11 rows")
    shows_marked(x, context.changed)


@app_step("another program changes 1,000 files in the open folder within 10 seconds")
def c13(context):
    x = context.ui
    names = [f"f{i:04}.txt" for i in range(1000)]
    w.folder(x, "home/busy", names, data="x")
    x.show(left=x.path("home/busy"))
    x.wait_state(lambda s: s["panes"]["left"].get("rows") == 1000, "1000 rows", 10)
    stop = threading.Event()

    def run():
        begin = time.time()
        for i, n in enumerate(names):
            if stop.is_set():
                return
            w.change(x, f"home/busy/{n}")
            time.sleep(max(0, begin + (i + 1) * 0.009 - time.time()))
    context.busy = threading.Thread(target=run, daemon=True)
    context.busy.start()

    def end():
        stop.set()
        context.busy.join(3)
    x.extra.append(end)


@app_step("the user scrolls through the list")
def c13w(context):
    x = context.ui
    point = x.point(x.row("left", "f0008.txt"), fx=0.3)   # on screen: the list may be as high as its items
    before = len([t for t in x.seen("time") if t.get("what") == "scrollGap"])
    x.front()

    def first_row_y():
        hits = x.all(ident="left:row:f0000.txt")
        return round(x.frame(hits[0])[1]) if hits else "out of view"
    context.moved = [("start", 0, first_row_y())]
    direction = -1
    wheel = True
    while context.busy.is_alive():
        if wheel:
            macax_b.scroll(point, direction * 20, steps=40, pause=0.016)    # a mouse wheel
        else:
            w.swipe_y(point, direction * 60, steps=40)                      # two fingers on a trackpad
        time.sleep(0.8)       # the line is written when a scroll ends
        context.moved.append(("wheel" if wheel else "swipe", direction, first_row_y()))
        direction, wheel = -direction, wheel if direction < 0 else not wheel
    time.sleep(1)
    context.gaps = [t["ms"] for t in x.seen("time") if t.get("what") == "scrollGap"][before:]
    # the same wheel once more when the changes are over, to tell a list that cannot be scrolled from one that is held
    macax_b.scroll(point, -20, steps=40, pause=0.016)
    time.sleep(0.8)
    context.moved.append(("wheel after the changes", -1, first_row_y()))


@app_step("the list keeps scrolling without a stop above 100 milliseconds")
def c13t(context):
    assert context.gaps, f"no scrollGap time was written; (device, direction, y of the first row) after the scrolls {context.moved}"
    assert max(context.gaps) <= 100, f"the longest stops of the scrolls (ms): {sorted(context.gaps)[-8:]}"
    context.ui.alive()


@app_step("Werf remembers 5,000 folders")
def c14(context):
    x = context.ui
    base = os.path.realpath(x.home)
    entries = []
    for i in range(5000):      # number 0 was not open for the longest time
        at = f"2026-{1 + i // 1000:02}-01T{(i // 3600) % 24:02}:{(i // 60) % 60:02}:{i % 60:02}Z"
        entries.append({"id": f"{base}/gone/d{i:04}", "view": "list", "lastVisit": at, "changed": at})
    w.data_file(x, "config/folders.json", "folders", entries)
    context.oldest = f"{base}/gone/d0000"
    w.folder(x, "home/onemore", ["qzcontent-one.txt", "qzcontent-two.txt"])


@app_step("the user opens one more")
def c14w(context):
    x = context.ui
    x.show(left=x.path("home/onemore"))
    x.wait_rows("left", lambda n: len(n) == 2, "the two files")
    time.sleep(2)
    x.go("left", x.home)
    time.sleep(1)
    x.quit()


@app_step("the one that was not open for the longest time is forgotten, and no list of the contents of any folder is kept")
def c14t(context):
    x = context.ui
    entries = w.read_entries(x, "config/folders.json")
    ids = [e["id"] for e in entries]
    visited = [e for e in entries if e.get("lastVisit")]
    assert any(i.endswith("/home/onemore") for i in ids), "the new folder is not remembered"
    assert len(visited) <= 5000, f"{len(visited)} folders are remembered"
    assert context.oldest not in ids, "the folder that was not open for the longest time is still remembered"
    assert context.oldest[:-1] + "9" in ids or len(visited) >= 4990, f"only {len(visited)} folders are left"
    for base in ("config", "state"):
        for f in x.path(base).rglob("*"):
            if f.is_file():
                assert b"qzcontent" not in f.read_bytes(), f"{f.relative_to(x.root)} names a file of a folder"


@app_step("a file in it changes")
def c15w(context):
    x = context.ui
    x.wait_rows("left", lambda n: "a.txt" in n, "a.txt")
    x.wait_rows("right", lambda n: "a.txt" in n, "a.txt")
    context.writer = w.Writer(x, "home/f/a.txt")


@app_step("both panes show the same mark")
def c15t(context):
    x = context.ui

    def both():
        got = {}
        for side in ("left", "right"):
            assert moving(x, "a.txt", side), f"no moving mark in the {side} pane: {w.marks(x, side)}"
            m = w.marks(x, side)["a.txt"]
            got[side] = (bool(m.get("changed")), bool(m.get("now")), bool(m.get("claude")),
                         w.row_says(x, "a.txt", T("mark.now.aria"), side))
        assert got["left"] == got["right"], got
        return True
    eventually(both, "the same mark in both panes", 6)


# ================================================================= US-42
def ducks(x):
    return x.state().get("duck") or []


def empty_folder(context, rel="home/empty"):
    x = context.ui
    x.mkdir(rel)
    return x.path(rel)


@app_step("an empty folder")
def d1(context):
    empty_folder(context)
    context.ui.start()
    context.open_it = lambda c: c.ui.go("left", c.ui.path("home/empty"))


@app_step("the duck is there with a line that says that the folder is empty")
def d1t(context):
    x = context.ui
    x.says(T("pane.empty"))
    eventually(lambda: "left" in ducks(x), "the duck is drawn in the left pane")


def held_copy(context):
    x = context.ui
    x.clock()
    x.disk("usb")
    x.mkdir("home/src", "usb/in")
    x.write("home/src/big.bin", size=4_000_000)
    x.settings(speed=0)
    x.show(left=x.path("home/src"), right=x.path("usb/in"))
    x.click_row("left", "big.bin")
    x.key("f5")
    eventually(lambda: x.all(text="Copying") or x.all(ident="queue") or x.state().get("duck") is not None
               and x.all(text="big.bin", prefix="queue"), "the copy is shown as running")


@app_step("a copy that takes longer than 10 seconds")
def d2(context):
    held_copy(context)


def at_progress(x):
    return [d for d in ducks(x) if d in ("queue", "status")]


@app_step("10 seconds have passed")
def d2w(context):
    x = context.ui
    assert not at_progress(x), f"the duck is there at once: {ducks(x)}"
    x.clock(11)


@app_step("the duck stands next to the progress, and it is gone when the copy has ended")
def d2t(context):
    x = context.ui
    eventually(lambda: at_progress(x), f"the duck stands next to the progress", 6)
    x.settings(speed=None)
    eventually(lambda: x.path("usb/in/big.bin").is_file() and x.path("usb/in/big.bin").stat().st_size == 4_000_000,
               "the copy ends", 15)
    eventually(lambda: not at_progress(x), "the duck is gone", 5)


@app_step("a copy that takes 5 seconds")
def d3(context):
    held_copy(context)
    context.ui.clock(5)


@app_step("the user looks at the progress")
def d3w(context):
    x = context.ui
    eventually(lambda: x.all(text="Copying") or x.all(ident="queue"), "the progress is in view")


@app_step("there is no duck")
def d3t(context):
    x = context.ui
    end = time.time() + 2
    while time.time() < end:
        assert not at_progress(x), f"the duck is shown: {ducks(x)}"
        time.sleep(0.3)


def on_the_duck(x, side="left"):
    """A point on the picture: it is 160 points wide and stands above pane.empty (SCREENS 9.5)."""
    texts = [n for n in x.all(text=T("pane.empty")) if n.role in ("AXStaticText", "AXGroup", "AXUnknown")]
    assert texts, "the text of the empty folder is not in view"
    px, py, pw, ph = x.frame(texts[-1])
    lx, ly, lw, lh = w.pane_frame(x, side)
    point = (px + pw / 2, max(py - 45, ly + 10))
    return point


@app_step("the duck in an empty folder")
def d4(context):
    x = context.ui
    empty_folder(context)
    w.folder(x, "home/other", ["drop.txt", "paste.txt"])
    x.show(left=x.path("home/empty"), right=x.path("home/other"))
    x.says(T("pane.empty"))
    eventually(lambda: "left" in ducks(x), "the duck is drawn in the left pane")


def menu_at(x, point):
    x.front()
    macax.right_click(point)
    time.sleep(0.8)
    items = [(" ".join(n.names[:1]), macax.enabled(n.el)) for n in x.all(role="AXMenuItem") if n.names]
    x.key("escape")
    time.sleep(0.4)
    return items


@app_step("the user drops a file on it, right-clicks on it, or pastes")
def d4w(context):
    x = context.ui
    duck = on_the_duck(x)
    rx, ry, rw, rh = w.pane_frame(x, "right")
    context.menu_empty = menu_at(x, (rx + rw / 2, ry + rh * 0.8))
    context.menu_duck = menu_at(x, duck)
    # paste: a file of the other pane, then a click on the duck and Cmd-V
    x.click_row("right", "paste.txt")
    x.key("cmd+c")
    macax.click_point(duck)
    time.sleep(0.4)
    context.active_after_click = x.active()
    x.key("cmd+v")
    context.pasted = eventually(lambda: x.path("home/empty/paste.txt").is_file(), "paste arrives", 5)
    os.remove(x.path("home/empty/paste.txt"))
    x.says(T("pane.empty"), 6)
    # drop: a row of the other pane dragged onto the duck
    duck = on_the_duck(x)
    drag_row(x, "right", "drop.txt", duck)
    context.dropped = eventually(lambda: x.path("home/empty/drop.txt").is_file(), "the drop arrives", 5)


@app_step("the same happens as on empty space without a duck")
def d4t(context):
    assert context.menu_empty, "a right click on empty space gives no menu"
    assert context.menu_duck == context.menu_empty, \
        f"on the duck {context.menu_duck}\non empty space {context.menu_empty}"
    assert context.active_after_click == "left", "a click on the duck does not make its pane active"
    assert context.pasted and context.dropped


@app_step("a folder where a filter leaves nothing, or that holds only hidden files")
def d5(context):
    x = context.ui
    w.folder(x, "home/hidden", [".one", ".two"])
    w.folder(x, "home/some", ["a.txt", "b.txt"])
    x.show(left=x.path("home/hidden"), right=x.path("home/some"))


@app_step("the user looks at the pane")
def d5w(context):
    x = context.ui
    x.says(T("pane.hiddenOnly", n=2))
    context.duck_hidden = ducks(x)
    x.make_active("right")
    x.type("q")
    x.bar_field()
    x.type("zzq")
    time.sleep(0.5)


@app_step("the text says so, and there is no duck")
def d5t(context):
    x = context.ui
    assert "left" not in context.duck_hidden, f"duck in the folder with only hidden files: {context.duck_hidden}"
    x.says(T("pane.noMatch", text="qzzq"))
    time.sleep(0.7)
    assert not ducks(x), f"a duck is drawn: {ducks(x)}"


@app_step("a long copy runs")
def d6(context):
    x = context.ui
    held_copy(context)
    x.clock(11)
    eventually(lambda: at_progress(x), "the duck stands next to the progress", 6)


@app_step("the duck stands still")
def d6t(context):
    # VoiceOver skips the duck (9.5): the tree and the state say that it is there, not whether it moves
    assert at_progress(context.ui), ducks(context.ui)


@app_step("the user goes through an empty folder")
def d7(context):
    x = context.ui
    empty_folder(context)
    x.go("left", x.path("home/empty"))


@app_step("it says that the folder is empty, and does not name the duck")
def d7t(context):
    x = context.ui
    x.says(T("pane.empty"))
    eventually(lambda: "left" in ducks(x), "the duck is drawn")
    named = [t for t in x.screen() if "duck" in t.lower() and "/" not in t]
    assert not named, f"the duck is named: {named}"


THEMES = ("harbour", "system", "night", "drydock")


def narrow_left(x, width=280):
    """The divider dragged until the left pane is about that wide."""
    for _ in range(3):
        have = x.pane("left").get("width")
        if have and abs(have - width) <= 6:
            return have
        fx, fy, fw, fh = x.frame(x.get(ident="divider"))
        start = (fx + fw / 2, fy + fh * 0.6)
        x.drag(start, (start[0] + width - have, start[1]))
        time.sleep(0.5)
    return x.pane("left").get("width")


@app_step("an empty folder in each of the four themes, and in a pane of 280 points")
def d8(context):
    x = context.ui
    empty_folder(context)
    x.show(left=x.path("home/empty"))
    resize(x, 1000, 700)
    context.width = narrow_left(x)
    assert abs(context.width - 280) <= 10, f"the left pane is {context.width} points wide, not 280"


@app_step("the user looks at it")
def d8w(context):
    x = context.ui
    context.seen_themes = []
    for name in THEMES:
        if not x.all(prefix="settings:theme:"):
            settings_window(x, "set.tab.look")
        x.press(x.get(ident=f"settings:theme:{name}"))
        x.wait_state(lambda s: s["theme"]["name"] == name, f"the theme is {name}")
        x.key("cmd+w")
        eventually(lambda: not x.all(prefix="settings:theme:"), "the settings are closed")
        time.sleep(0.6)
        st = x.state()
        text = x.says(T("pane.empty"))
        context.seen_themes.append((name, "left" in (st.get("duck") or []), x.frame(text), w.pane_frame(x),
                                    st["theme"].get("contrast"), st["panes"]["left"].get("width")))


@app_step("the duck is whole, and the text can be read")
def d8t(context):
    wrong = []
    for name, duck, (tx, ty, tw, th), (lx, ly, lw, lh), contrast, width in context.seen_themes:
        if not duck:
            wrong.append(f"{name}: no duck")
        if not (tx >= lx - 1 and tx + tw <= lx + lw + 1 and ty + th <= ly + lh + 1):
            wrong.append(f"{name}: the text {tx, ty, tw, th} is not inside the pane {lx, ly, lw, lh}")
        if ty - ly < 160 * 0.4:
            wrong.append(f"{name}: no room for the duck above the text ({ty - ly} points)")
        if not contrast or contrast < 4.5:
            wrong.append(f"{name}: contrast {contrast}")
    assert len(context.seen_themes) == 4 and not wrong, wrong


# ================================================================= US-43
def two_alike(context, zipped=True, git=False):
    """Two folders with the same names, one file of which differs; a zip on the left."""
    x = context.ui
    w.folder(x, "home/one", ["a.txt", "b.txt", "c.txt"])
    w.folder(x, "home/two", ["a.txt", "b.txt", "c.txt"])
    for n in ("a.txt", "b.txt", "c.txt"):
        os.utime(x.path(f"home/two/{n}"), (os.path.getatime(x.path(f"home/one/{n}")),
                                           os.path.getmtime(x.path(f"home/one/{n}"))))
    if git:
        g.use_git(x)
        repo = x.path("home/one")
        for args in (["init", "-q", "-b", "main"], ["add", "-A"], ["commit", "-q", "-m", "first"]):
            g.git(repo, *args)
    with open(x.path("home/one/b.txt"), "ab") as fh:
        fh.write(b"other contents\n")
    if zipped:
        w.make_zip(x.path("home/one/pack.zip"), {"in.txt": "inside", "sub/more.txt": "more"})
        w.make_zip(x.path("home/two/pack.zip"), {"in.txt": "inside", "sub/more.txt": "more"})
        st = os.stat(x.path("home/one/pack.zip"))
        os.utime(x.path("home/two/pack.zip"), (st.st_atime, st.st_mtime))


def compare_on(x):
    return bool((x.state().get("compare") or {}).get("on"))


def unnamed(x, where, bad):
    time.sleep(0.6)
    bad += [f"{where}: {c}" for c in x.app.unlabelled_controls()]


def named(x, where, bad, **how):
    for n in x.all(**how):
        if n.role in ("AXButton", "AXCheckBox", "AXRadioButton", "AXImage") or "mark" in n.ident:
            says = " ".join(x.texts_of(n)).strip()
            if len(says) < 3:
                bad.append(f"{where}: {n.role} {n.ident} says {says!r}")


@app_step("the user goes through Compare, a sync, a zip, the lenses, the column Git and the marks")
def e3w(context):
    x = context.ui
    bad = []
    two_alike(context, git=True)
    w.visit(x, "home/one")
    w.change(x, "home/one/c.txt")
    x.show(left=x.path("home/one"), right=x.path("home/two"))
    eventually(lambda: w.dot(x, "c.txt") is not None, "the change mark of c.txt", 4)
    named(x, "change mark", bad, ident="mark")
    x.press(x.get(ident="compare.button"))
    eventually(lambda: compare_on(x), "the marks of Compare")
    x.get(ident="compare.mark:b.txt")
    unnamed(x, "compare", bad)
    named(x, "compare", bad, prefix="compare.")
    for lens in ("size", "age", "git"):
        x.get(ident=f"lens:{lens}")
    named(x, "status line", bad, prefix="lens:")
    x.menu("cmd.lensSize")
    x.wait_state(lambda s: (s.get("lens") or {}).get("name") == "size", "the lens Size stays")
    unnamed(x, "lens", bad)
    x.key("escape")
    g.switch_column(x, "left")
    eventually(lambda: x.all(ident="git") or x.all(text=T("git.changed")), "the column Git has a word", 6)
    unnamed(x, "column Git", bad)
    if compare_on(x):
        x.key("escape")
    x.make_active("left")
    x.menu("cmd.makeSame")
    x.says(T("sync.title"))
    unnamed(x, "direction of the sync", bad)
    x.press(eventually(lambda: [n for n in x.all(text=T("sync.show"), exact=True) if n.role == "AXButton"],
                       "Show What Changes")[0])
    x.get(ident="ghost.go")
    unnamed(x, "plan of the sync", bad)
    named(x, "plan of the sync", bad, prefix="sync.")
    named(x, "plan of the sync", bad, prefix="ghost.")
    x.key("escape")
    x.gone(ident="ghost.go")
    x.click_row("left", "pack.zip")
    x.key("cmd+down")
    x.wait_state(lambda s: s["panes"]["left"].get("zip"), "the zip is open")
    unnamed(x, "inside a zip", bad)
    context.bad = sorted(set(bad))


@app_step("two folders are open")
def e4(context):
    x = context.ui
    two_alike(context, git=True)
    x.show(left=x.path("home/one"), right=x.path("home/two"))
    context.keyboard_tour = keyboard_tour


def keyboard_tour(context):
    """No mouse: everything by keys, the one bar and the dialogs."""
    x = context.ui
    done = context.reached = []
    w.bar(x, T("cmd.compare"))
    eventually(lambda: compare_on(x), "Compare from the one bar")
    done.append("compare")
    x.key("escape")
    eventually(lambda: not compare_on(x), "Esc takes the marks away")

    w.bar(x, "Zip")
    # nothing is selected yet: select by the arrows
    x.key("down")
    x.wait_state(lambda s: s["panes"]["left"].get("selected"), "the arrows select a file")
    first = x.pane("left")["selected"][0]
    w.bar(x, "Zip")
    made = os.path.splitext(first)[0] + ".zip"
    eventually(lambda: x.path(f"home/one/{made}").is_file(), f"{made} is made from the one bar", 8)
    done.append("zip")
    time.sleep(0.5)
    x.key("escape")     # the name may stand ready to be changed

    x.wait_rows("left", lambda n: "pack.zip" in n, "pack.zip")
    for _ in range(3):
        x.key("up")
    for _ in range(12):
        if x.pane("left").get("selected") == ["pack.zip"]:
            break
        x.key("down")
    x.wait_selected("left", ["pack.zip"])
    x.key("cmd+down")
    x.wait_state(lambda s: str(s["panes"]["left"].get("zip", "")).endswith("pack.zip"), "Cmd-Down opens the zip")
    x.key("cmd+up")
    x.wait_state(lambda s: not s["panes"]["left"].get("zip"), "Cmd-Up leaves the zip")
    done.append("open zip")

    w.bar(x, T("cmd.lensSize"))
    x.wait_state(lambda s: (s.get("lens") or {}).get("name") == "size", "Lens: Size from the one bar")
    x.key("escape")
    x.wait_state(lambda s: not s.get("lens"), "Esc ends the lens")
    for key, name in (("alt+1", "size"), ("alt+2", "age"), ("alt+3", "git")):
        w.hold(x, key, lambda: (x.state().get("lens") or {}).get("name") == name, f"{key} held shows the lens {name}")
        x.wait_state(lambda s: not s.get("lens"), f"the lens {name} ends with the key")
        done.append(f"lens {name}")

    w.bar(x, T("col.git"))
    eventually(lambda: x.all(text=T("git.new")) or x.all(text=T("git.changed")), "the column Git from the one bar", 8)
    done.append("column Git")

    w.bar(x, T("cmd.makeSame").rstrip("…"))
    x.says(T("sync.title"))
    x.key("return")
    x.get(ident="ghost.go")
    eventually(lambda: macax.enabled(x.get(ident="ghost.go").el), "Enter can run the plan")
    x.key("return")
    eventually(lambda: x.path("home/two/b.txt").read_bytes() == x.path("home/one/b.txt").read_bytes(),
               "the sync from the keyboard", 10)
    done.append("make the same")


@app_step("comparing, making the same, opening and making a zip, the column Git and each lens can all be done")
def e4t(context):
    want = ["compare", "zip", "open zip", "lens size", "lens age", "lens git", "column Git", "make the same"]
    assert sorted(context.reached) == sorted(want), context.reached


@app_step("two folders that look alike with a changed file, and a zip")
def e5(context):
    x = context.ui
    two_alike(context)
    x.settings(now=w.now_iso(2))        # the clock stands still, so the mark does not fade meanwhile
    w.visit(x, "home/one")
    w.change(x, "home/one/c.txt")
    x.settings(now=w.now_iso(1))
    x.show(left=x.path("home/one"), right=x.path("home/two"))
    eventually(lambda: w.dot(x, "c.txt") is not None, "c.txt has its change mark", 4)
    x.get(ident="compare.button")


@app_step('the user switches off the button Compare, the marks for changes and "Open a zip in Werf" in the settings')
def e5w(context):
    x = context.ui
    settings_window(x, "set.tab.lists")
    for ident in ("settings:compareButton", "settings:changeMarks", "settings:zipInWerf"):
        x.click(x.get(ident=ident), fx=0.05 if x.get(ident=ident).role != "AXCheckBox" else 0.5)

    def saved():
        got = {e.get("id"): e.get("value") for e in w.read_entries(x, "config/settings.json")}
        return all(got.get(k) is False for k in ("compareButton", "changeMarks", "zipInWerf"))
    try:
        eventually(saved, "the three settings are saved as off", 6)
    finally:
        x.key("cmd+w")
        eventually(lambda: not x.all(ident="settings:zipInWerf"), "the settings are closed")


@app_step("at once there is no button on the divider and no mark, and a double click on the zip gives it to the app of macOS")
def e5t(context):
    x = context.ui
    eventually(lambda: not x.all(ident="compare.button") and not x.all(prefix="compare.mark:"),
               "no button and no mark of Compare", 3)
    eventually(lambda: not w.marked_names(x), "no change mark", 3)
    x.click_row("left", "pack.zip", count=2)
    eventually(lambda: [s for s in x.seen("opened") if s.get("path", "").endswith("/home/one/pack.zip")],
               "the zip is given to the app of macOS")
    assert not x.pane("left").get("zip"), "Werf opened the zip itself"


ODD = "qzodd 'quill' #1 ünï.zip"


@app_step("opening a zip with an odd name failed")
def e6(context):
    x = context.ui
    x.write(f"home/qzfolder/{ODD}", b"PK\x03\x04 this is not a zip at all")
    x.show(left=x.path("home/qzfolder"))
    x.click_row("left", ODD)
    x.key("cmd+down")
    x.says(fixed("zip.damaged") or "is damaged and cannot be opened")
    x.key("escape")
    context.private = ["qzodd", "qzfolder", "quill", "ünï", str(x.root), x.root.name]


def settings_of(context):
    x = context.ui
    try:
        return {e.get("id"): e.get("value") for e in w.read_entries(x, "config/settings.json")}
    except FileNotFoundError:
        return {}


@app_step("a program sends a press on a setting that gives more access")
def e9(context):
    x = context.ui
    x.write("home/qzsecret/qzname.txt", "n")
    x.show(left=x.path("home/qzsecret"))
    x.settings(realInput=False)
    settings_window(x, "set.tab.claude")
    x.press(x.get(ident="settings:remoteInput"))     # AXPress: what an access tool does


@app_step("Werf refuses it")
def e9w(context):
    x = context.ui
    x.says(T("set.realClick").split(":")[0])
    assert settings_of(context).get("remoteInput") is not True, "the setting is on"


@app_step("the log has a line about the refusal, without a name or a path")
def e9t(context):
    x = context.ui

    def lines():
        out = []
        for f in sorted(x.path("state/log").glob("*.log")):
            for line in f.read_text(errors="replace").splitlines():
                try:
                    out.append((json.loads(line), line))
                except ValueError:
                    pass
        return out

    def refusal():
        return [l for e, l in lines() if e.get("kind") == "security" and e.get("code") == "accessRefused"]
    try:
        got = eventually(refusal, "a security line with the code accessRefused", 6)
    except AssertionError as err:
        security = [l for e, l in lines() if e.get("kind") == "security"]
        raise AssertionError(f"{err}; security lines: {security}")
    for line in got:
        for word in ("qzsecret", "qzname", str(x.root), x.root.name, "remoteInput/"):
            assert word not in line, f"the log line holds {word!r}: {line}"


@app_step("settings and folder memory made by run 4b")
def e8(context):
    x = context.ui
    w.folder(x, "home/plans", ["a.pdf", "b.txt"])
    w.folder(x, "home/photos", ["p.txt"])
    w.folder(x, "home/docs", ["d.txt"])
    w.data_file(x, "config/favorites.json", "favorites", [
        {"id": "f0000000-0000-4000-8000-000000000001", "path": os.path.realpath(x.path("home/plans")),
         "changed": "2026-12-01T10:00:00Z"}])
    w.data_file(x, "config/workspaces.json", "workspaces", [
        {"id": "7d0e0000-0000-4000-8000-000000000001", "name": "Boat shed", "changed": "2026-12-01T10:00:00Z",
         "left": os.path.realpath(x.path("home/plans")), "right": os.path.realpath(x.path("home/photos")),
         "items": []}])
    x.show(left=x.path("home/plans"), right=x.path("home/docs"))   # two folders, so two views
    x.key("cmd+t")
    x.wait_state(lambda s: len(s["panes"]["left"].get("tabs") or []) == 2, "two tabs")
    x.go("left", x.path("home/photos"))
    x.key("cmd+1")
    x.wait_state(lambda s: s["panes"]["left"].get("view") == "icons", "icons")
    places = [" ".join(x.texts_of(n)) for n in x.all(prefix="places:")]
    side = sorted((n.ident, " ".join(x.texts_of(n))) for n in x.all(prefix="sidebar:favorites:")
                  + x.all(prefix="sidebar:workspaces:"))
    assert any("plans" in t for _, t in side) and any("Boat shed" in t for _, t in side), side
    context.was = (places, side, snapshot(x))
    x.quit()
    time.sleep(0.5)
    # run 4b wrote nothing of phase 4: take out what only this version writes
    for base in ("config", "state"):
        for f in x.path(base).rglob("*.json"):
            if f.name not in ("settings.json", "folders.json", "window.json"):
                continue
            data = json.loads(f.read_text())

            def strip(v):
                if isinstance(v, dict):
                    return {k: strip(u) for k, u in v.items() if k not in
                            ("own", "git", "lens", "compare")}
                if isinstance(v, list):
                    return [strip(u) for u in v if u != "git" and not (
                        isinstance(u, dict) and u.get("id") in ("compareButton", "changeMarks", "zipInWerf"))]
                return v
            f.write_text(json.dumps(strip(data)))


def snapshot(x):
    panes = x.state()["panes"]
    keep = {}
    for side in ("left", "right"):
        p = panes[side]
        keep[side] = {"folder": os.path.realpath(p.get("folder", "")), "view": p.get("view"),
                      "columns": p.get("columns"), "sort": p.get("sort"),
                      "tabs": [os.path.realpath(t["folder"]) for t in p.get("tabs") or []]}
    return keep


@app_step("all places, favorites, tabs, workspaces and views are as they were")
def e8t(context):
    x = context.ui
    places, side, was = context.was

    def same():
        now = snapshot(x)
        assert now == was, f"panes now {now}\nbefore {was}"
        got = sorted((n.ident, " ".join(x.texts_of(n))) for n in x.all(prefix="sidebar:favorites:")
                     + x.all(prefix="sidebar:workspaces:"))
        assert got == side, f"sidebar now {got}\nbefore {side}"
        assert [" ".join(x.texts_of(n)) for n in x.all(prefix="places:")] == places, "the places row differs"
        return True
    eventually(same, "as they were", 6)
