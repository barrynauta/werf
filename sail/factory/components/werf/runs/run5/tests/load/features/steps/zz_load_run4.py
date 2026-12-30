"""Load steps of run 4, writer E: preview, views, grouping, a held key, scrolling (ARCHITECTURE section 7)."""
import os
import shutil
import subprocess
import time

from behave import given, then, when

import macax
import ui3
import ui4_e as u4
from ui import eventually

RUNS = 20


def times(x, what):
    return [t["ms"] for t in x.seen("time") if t.get("what") == what]


def measure(x, what, action, timeout=30):
    before = len(times(x, what))
    action()
    return eventually(lambda: times(x, what)[before:], f"a time line {what}", timeout, 0.05)[-1]


def photos(folder, count, noise_side=None):
    folder.mkdir(parents=True, exist_ok=True)
    first = folder / "p000000.png"
    u4.png(first, 64, 64)
    for i in range(1, count):
        shutil.copyfile(first, folder / f"p{i:06}.png")


def with_preview(x, folder):
    """Start, open the preview, show the folder, and quit: the next start has both."""
    x.show(left=folder)
    u4.open_preview(x)
    u4.set_view(x, "list")
    time.sleep(1.0)
    x.quit()


@given('a test folder with a local "photo of 5 MB"')
def g_photo(context):
    x = context.ui
    u4.png(x.path("home/one/photo.png"), 1300, 1300, noise=True)
    x.write("home/one/other.txt", "other")
    context.file = "photo.png"


@given('a test folder with a local "Markdown file of 100 KB"')
def g_markdown(context):
    x = context.ui
    x.write("home/one/long.md", ("# Title\n\nSome *words* with a [link](https://example.org) and `code`.\n\n" * 1400)[:100_000])
    x.write("home/one/other.txt", "other")
    context.file = "long.md"


@when("it is selected 20 times, the first one right after the start")
def w_select(context):
    x = context.ui
    with_preview(x, x.path("home/one"))
    x.start()
    x.wait_folder("left", x.path("home/one"), 15)
    out = []
    for _ in range(RUNS):
        out.append(measure(x, "previewShown", lambda: x.click_row("left", context.file)))
        measure(x, "previewShown", lambda: x.click_row("left", "other.txt"))
        time.sleep(0.3)
    context.ms = {"previewShown": out}


def switch(context, view):
    x = context.ui
    x.show(left=x.path("home/big"))
    other = "list" if view != "list" else "icons"
    out = []
    for _ in range(RUNS):
        x.press(x.get(ident=f"left:view:{other}"))
        x.wait_state(lambda s: s["panes"]["left"].get("view") == other, f"the view is {other}", 30)
        time.sleep(1.0)
        button = x.get(ident=f"left:view:{view}")
        out.append(measure(x, "viewShown", lambda: x.press(button)))
        time.sleep(0.5)
    context.ms = {"viewShown": out}


for _view in ("icons", "list", "columns"):
    def _make(view):
        def step_(context):
            switch(context, view)
        return step_
    when(f'the view is switched to "{_view}" 20 times')(_make(_view))


@when("the folder is arranged by date 20 times")
def w_arrange(context):
    x = context.ui
    x.show(left=x.path("home/big"))

    def choose(key):
        x.press(x.get(ident="left:arrange"))
        item = eventually(lambda: x.all(ident=key, menus=True), f"the menu has {key}", 8)[0]
        macax.AX.AXUIElementPerformAction(item.el, "AXPress")

    out = []
    for _ in range(RUNS):
        out.append(measure(x, "grouped", lambda: choose("arrange.date")))
        time.sleep(0.5)
        choose("arrange.none")
        x.wait_state(lambda s: s["panes"]["left"].get("group") in ("none", None), "not arranged", 30)
        time.sleep(0.5)
    context.ms = {"grouped": out}


@given("a test folder with a folder of 1,000 photos, and the preview is open")
def g_thousand(context):
    x = context.ui
    photos(x.path("home/photos"), 1000)
    with_preview(x, x.path("home/photos"))
    x.start()
    x.wait_folder("left", x.path("home/photos"), 15)


@when("the down arrow is held for 5 seconds and let go, 20 times")
def w_held(context):
    try:
        held(context)
    except Exception as e:  # behave names no message for an error
        import traceback
        raise AssertionError(traceback.format_exc()[-1500:]) from e


def held(context):
    x = context.ui
    context.longest, context.after = [], []
    for i in range(RUNS):
        x.click_row("left", eventually(lambda: x.rows("left")[1:], "rows", 15)[0])
        time.sleep(0.5)
        selected, shown = len(times(x, "selected")), None
        u4.hold_key(x, "down", 5.0)
        released = len(times(x, "previewShown"))
        time.sleep(1.0)
        got = times(x, "selected")[selected:]
        assert got, "no selected time line during the hold"
        context.longest.append(max(got))
        shown = times(x, "previewShown")[released:]
        # no line after the release: the preview already showed the photo that is selected
        context.after.append(shown[-1] if shown else 0)
        state = x.state()
        assert state["preview"]["path"].endswith(state["panes"]["left"]["selected"][0]), \
            f"the preview shows {state['preview']['path']}, selected {state['panes']['left']['selected']}"
        x.go("left", x.home)
        x.go("left", x.path("home/photos"))


@then('in all 20 holds the longest "selected" time is at most 200 ms')
def t_held(context):
    assert len(context.longest) == RUNS and max(context.longest) <= 200, context.longest


@then('in all 20 holds the "previewShown" time after letting go is at most 500 ms')
def t_after(context):
    assert len(context.after) == RUNS and max(context.after) <= 500, context.after


@given("a test folder with a folder of 20,000 photos, shown as icons")
def g_scroll(context):
    x = context.ui
    photos(x.path("home/photos"), 20000)
    x.show(left=x.path("home/photos"))
    u4.set_view(x, "icons")
    time.sleep(2.0)


def rss_mb(pid):
    return int(subprocess.check_output(["ps", "-o", "rss=", "-p", str(pid)]).split()[0]) / 1024


@when("the pane is scrolled from top to bottom 20 times")
def w_scroll(context):
    x = context.ui
    # the pane is where the items are, whatever view it is in
    items = eventually(lambda: x.all(prefix="left:item:") or x.all(prefix="left:row:"), "items in the left pane", 20)
    point = x.point(items[min(8, len(items) - 1)])
    context.gaps, context.memory = [], []

    def scroll_bar():
        for n in x.all(role="AXScrollBar"):
            bx, by, bw, bh = x.frame(n)
            sa = macax.attr(n.el, "AXParent")
            ax, ay, aw, ah = macax.frame(sa)
            if bh > bw and ax <= point[0] <= ax + aw and ay <= point[1] <= ay + ah:
                return n.el
    bar = eventually(scroll_bar, "the scroll bar of the pane", 10)
    assert bar is not None, "the pane has no scroll bar"
    x.front()
    for _ in range(RUNS):
        macax.set_attr(bar, "AXValue", 0.0)
        time.sleep(0.7)
        before = len(times(x, "scrollGap"))
        for n in range(600):
            u4.scroll(point, -6000)
            time.sleep(0.016)
            if n % 25 == 0 and (macax.attr(bar, "AXValue") or 0) >= 0.999:
                break
        context.gaps += [max(eventually(lambda: times(x, "scrollGap")[before:], "a scrollGap line", 8))]
        context.memory.append(rss_mb(x.app.proc.pid))
        x.alive()
    context.end = macax.attr(bar, "AXValue")


@then('the longest "scrollGap" time of the 20 scrolls is at most 200 ms')
def t_gap(context):
    assert len(context.gaps) == RUNS and max(context.gaps) <= 200, context.gaps
    assert context.end >= 0.99, f"the scrolls did not reach the bottom (at {context.end})"


@then("the memory of Werf stays below 500 MB")
def t_memory(context):
    assert max(context.memory) < 500, f"MB: {[round(m) for m in context.memory]}"


@given("a test folder with a folder of 20,000 items, 200 items on the boat and 2,000 runs in the queue")
def g_all(context):
    x = context.ui
    for folder, count in (("home/big", 20000), ("home/stack", 200)):
        x.path(folder).mkdir(parents=True, exist_ok=True)
        for i in range(count):
            os.close(os.open(x.path(folder) / f"{'abcdefghij'[i % 10]}{i:06}", os.O_CREAT | os.O_WRONLY, 0o644))
    x.disk("usb")
    x.mkdir("usb/in")
    queued = [x.write(f"home/q/f{n:04}.bin", size=1000) for n in range(2000)]
    x.settings(speed=0)  # copies between two disks are held, so every run stays in the queue
    x.show(left=x.path("home/stack"))
    x.key("cmd+a")
    eventually(lambda: len(x.pane("left")["selected"]) == 200, "200 selected", 15)
    x.key("cmd+b")
    ui3.wait_boat(x, lambda b: len(b["items"]) == 200, "200 items on the boat", 30)
    for f in queued:
        x.send("drop", **{"from": "finder", "items": [{"file": str(f)}], "onto": {"folder": str(x.path("usb/in"))}})
    context.queued = 2000
