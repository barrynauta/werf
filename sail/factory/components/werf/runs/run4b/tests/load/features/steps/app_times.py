"""The times of section 7 for phase 1 (decision Q2), from the time lines of 5.9, 20 runs each."""
import json
import os
import time

from behave import given, step, then, when

from ui import eventually

RUNS = 20


def many(folder, count):
    folder.mkdir(parents=True, exist_ok=True)
    for i in range(count):
        os.close(os.open(folder / f"{'abcdefghij'[i % 10]}{i:06}", os.O_CREAT | os.O_WRONLY, 0o644))


def times(x, what):
    return [t["ms"] for t in x.seen("time") if t.get("what") == what]


def measure(x, what, action, timeout=30):
    before = len(times(x, what))
    action()
    return eventually(lambda: times(x, what)[before:], f"a time line {what}", timeout, 0.05)[-1]


def go(x, folder):
    x.key("cmd+shift+g")
    x.bar_field()
    x.key("cmd+a")
    x.type(str(folder))
    x.key("return")


@given("a test folder whose two panes hold 1,000 items each")
def g1(context):
    x = context.ui
    many(x.path("home/p1"), 1000)
    many(x.path("home/p2"), 1000)
    x.show(left=x.path("home/p1"), right=x.path("home/p2"))
    x.quit()


@when("the app is started 20 times")
def w1(context):
    x = context.ui
    before = len(times(x, "ready"))
    for i in range(RUNS):
        x.start()
        eventually(lambda: len(times(x, "ready")) > before + i, "a ready time", 20)
        x.wait_state(lambda s: s["panes"]["left"].get("rows") == 1000 and s["panes"]["right"].get("rows") == 1000,
                     "both panes show their 1,000 items", 15)
        x.quit()
    context.ms = {"ready": times(x, "ready")[before:]}


@then('19 of the 20 "{what}" times are at most {limit:d} ms')
def t_limit(context, what, limit):
    got = sorted(context.ms[what])
    assert len(got) == RUNS, got
    assert got[18] <= limit, got


@given("a test folder with a folder of 10,000 items")
def g2(context):
    many(context.ui.path("home/big"), 10000)


@given("a test folder with a folder of 20,000 items")
def g3(context):
    many(context.ui.path("home/big"), 20000)


@when("the folder is opened 20 times")
def w2(context):
    x = context.ui
    x.start()
    out = []
    for _ in range(RUNS):
        go(x, x.home)
        x.wait_folder("left", x.home, 15)
        out.append(measure(x, "folderShown", lambda: go(x, x.path("home/big"))))
        x.wait_folder("left", x.path("home/big"), 15)
    context.ms = {"folderShown": out}


@when("one letter is typed in the one bar 20 times")
def w3(context):
    x = context.ui
    x.show(left=x.path("home/big"))
    bars, filters = [], []
    for i in range(RUNS):
        before = len(times(x, "filterShown"))
        bars.append(measure(x, "barShown", lambda: x.type("abcdefghij"[i % 10])))
        filters.append(eventually(lambda: times(x, "filterShown")[before:], "a filterShown time")[-1])
        x.key("escape")
        x.gone(ident="bar.field")
    context.ms = {"barShown": bars, "filterShown": filters}


@given("a test folder with {count:d} files and one name clash in the target")
def g4(context, count):
    x = context.ui
    many(x.path("home/src"), count)
    x.write(f"home/dst/a{0:06}", "old")
    x.show(left=x.path("home/src"), right=x.path("home/dst"))


@when("a copy of them is asked for 20 times")
def w4(context):
    x = context.ui
    out = []
    x.key("cmd+a")
    for _ in range(RUNS):
        out.append(measure(x, "ghostsShown", lambda: x.key("f5")))
        x.key("escape")
        x.gone(ident="ghost.go")
    context.ms = {"ghostsShown": out}


@given("a test folder with a folder of 20,000 items and 2,000 runs in the queue")
def g5(context):
    x = context.ui
    many(x.path("home/big"), 20000)
    x.disk("usb")
    x.mkdir("usb/in")
    many_files = [x.write(f"home/q/f{n:04}.bin", size=1000) for n in range(2000)]
    x.settings(speed=0)  # a copy between two disks is held, so every run stays in the queue
    x.start()
    for f in many_files:
        x.send("drop", **{"from": "finder", "items": [{"file": str(f)}], "onto": {"folder": str(x.path("usb/in"))}})
    context.queued = 2000
    assert arrived(x) == 0, f"{arrived(x)} runs were not held"


def arrived(x):
    return sum(1 for p in x.path("usb/in").iterdir() if p.name.endswith(".bin") and not p.name.startswith("."))


@when("the folder is opened and a row is clicked 20 times")
def w5(context):
    x = context.ui
    shown, selected = [], []
    for i in range(RUNS):
        go(x, x.home)
        x.wait_folder("left", x.home, 15)
        shown.append(measure(x, "folderShown", lambda: go(x, x.path("home/big"))))
        x.wait_folder("left", x.path("home/big"), 15)
        name = eventually(lambda: x.rows("left"), "rows", 15)[1 + i % 5]
        selected.append(measure(x, "selected", lambda: x.click_row("left", name)))
    context.ms = {"folderShown": shown, "selected": selected}
    if getattr(context, "queued", 0):
        # the queue was full all along: nothing had arrived, and afterwards every one of the 2,000 does
        assert arrived(x) == 0, f"{arrived(x)} runs ran while timing"
        x.settings(speed=None)
        eventually(lambda: arrived(x) == context.queued, "all 2,000 queued runs are done, so all were queued", 600, 1)


@given("a test folder with a folder of 100,000 items")
def g6(context):
    many(context.ui.path("home/huge"), 100000)


@when("the folder is opened")
def w6(context):
    x = context.ui
    x.start()
    go(x, x.path("home/huge"))


@then("all 100,000 items are in the pane and the app still answers")
def t6(context):
    x = context.ui
    x.wait_state(lambda s: s["panes"]["left"].get("rows") == 100000, "100000 rows", 90)
    x.alive()
