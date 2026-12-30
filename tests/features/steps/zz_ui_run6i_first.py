"""US-61, the first start (run 6i). The real app, by mouse and keyboard."""
import time

import macax
from ui import T, eventually
from uisteps import app_step

NOT_OPENED = "Werf has not opened Downloads yet"


def first(context):
    x = context.ui
    x.write("home/Downloads/x.txt", "x")
    x.write("home/Documents/d.txt", "d")
    x.settings(asks=True)
    return x


def is_closed(x, text):
    eventually(lambda: any(text in n for n in x.screen()), f"the pane says {text!r}", 8)
    assert x.rows("right") == [], x.rows("right")


def open_downloads(context):
    x = first(context)
    x.start()
    is_closed(x, NOT_OPENED)
    x.click(x.get(ident="right:list"))
    x.wait_rows("right", lambda r: r == ["x.txt"], "Downloads is open")


@app_step("Werf does not have Full Disk Access on this Mac yet")
def g1(context):
    first(context)


@app_step("Werf starts for the first time")
def w1(context):
    context.ui.start()


@app_step("the right pane says that Downloads is not opened yet and that a click opens it, and not that Werf cannot open it")
def t1(context):
    x = context.ui
    is_closed(x, NOT_OPENED)
    x.says(T("msg.notOpened", folder="Downloads"))
    assert not any("cannot open Downloads" in n for n in x.screen())


@app_step("that pane with Downloads closed")
def g2(context):
    x = first(context)
    x.start()
    is_closed(x, NOT_OPENED)


@app_step("the user clicks in it")
def w2(context):
    context.ui.click(context.ui.get(ident="right:list"))


@app_step("Downloads opens there")
def t2(context):
    context.ui.wait_rows("right", lambda r: r == ["x.txt"], "Downloads is open")


@app_step("the user opened Downloads in that way")
def g3(context):
    open_downloads(context)


@app_step("the user quits Werf and starts it again")
def w3(context):
    x = context.ui
    x.key("cmd+q")
    x.ended()
    x.start()


@app_step("Downloads is open without a click, and Documents is still left alone")
def t3(context):
    x = context.ui
    x.wait_rows("right", lambda r: r == ["x.txt"], "Downloads is open by itself")
    kept = (x.root / "state/opened.json").read_text().lower()
    assert "downloads" in kept and "documents" not in kept, kept


@app_step("the user opened Downloads in that way, and took the permission away while Werf was closed")
def g4(context):
    open_downloads(context)
    x = context.ui
    x.key("cmd+q")
    x.ended()
    x.settings(protected=[str(x.path("home/Downloads"))])


@app_step("Werf says that it cannot open Downloads, with a button that opens the system setting")
def t4(context):
    x = context.ui
    x.says(T("msg.noAccess", folder="Downloads"))
    x.click(x.get(ident="common.openPrivacy"))
    eventually(lambda: x.seen("systemSetting"), "the system setting opens")


@app_step("Werf is started and in front")
def g5(context):
    context.ui.start()


@app_step('the user picks "About Werf"')
def w5(context):
    x = context.ui
    x.front()
    item = x.all(text="About Werf", role="AXMenuItem", exact=True, menus=True)[0]
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")


@app_step("a window shows the name and the version")
def t5(context):
    x = context.ui
    eventually(lambda: any(n.startswith("Version 0.") for n in x.screen()), "the version is shown", 8)


@app_step('the user picks "Werf Guide" in the menu Help')
def w6(context):
    context.ui.menu("cmd.guide")


@app_step("the guide opens in the browser")
def t6(context):
    x = context.ui
    eventually(lambda: any("/docs/GUIDE.md" in str(l) for l in x.seen()), "the address of the guide is opened")
