"""US-60, a third pane at the bottom, and US-26/AC14 (run 6f). The real app, by mouse and keyboard."""
import os
import subprocess
import time

import ui3
from AppKit import NSFont, NSFontAttributeName
from Foundation import NSAttributedString
from ui import eventually
from uisteps import app_step

TWO = [["terminal"], ["preview", "info"]]
THREE = [["terminal"], ["preview"], ["info"]]


def kinds(x):
    return [[t["kind"] for t in h["tabs"]] for h in ui3.halves(x)]


def fronts(x):
    return [next((t["kind"] for t in h["tabs"] if t.get("front")), None) for h in ui3.halves(x)]


def widths(x):
    return [h["width"] for h in ui3.halves(x)]


def are(x, want):
    eventually(lambda: kinds(x) == want, f"the panes hold {want}", 6, 0.2)


def button(x, half):
    """The one button of the third pane, which stands in the last pane."""
    node = x.get(ident=f"lower:{half}:tool.third")
    assert len(x.all(ident=f"lower:{half}:tool.third")) == 1
    others = [n.ident for n in x.walk() if n.ident.endswith("tool.third") and n.ident != node.ident]
    assert not others, others
    return node


def open_three(context):
    x = context.ui
    x.write("home/Documents/a.txt", "words\n")
    x.show(left=x.path("home/Documents"))
    ui3.open_lower(x)
    are(x, TWO)
    x.click(button(x, "right"))
    are(x, THREE)


def running(marker):
    return subprocess.run(["pgrep", "-f", marker], capture_output=True, text=True).stdout.split()


def drag_third(x, by):
    ex, ey, ew, eh = x.frame(x.get(ident="lower.thirdEdge"))
    x.drag((ex + ew / 2, ey + eh / 2), (ex + ew / 2 + by, ey + eh / 2))


@app_step("the lower area has a terminal in the first pane, and the tabs Preview and Info in the second")
def g1(context):
    x = context.ui
    x.start()
    ui3.open_lower(x)
    are(x, TWO)


@app_step("the user clicks the button at the right end of the lower area")
def w1(context):
    x = context.ui
    node = button(x, "right")
    context.off = x.texts_of(node)
    bx, _, bw, _ = x.frame(node)
    lx, _, lw, _ = x.frame(x.get(ident="lower"))
    assert lx + lw - (bx + bw) < 30, "the button is not at the right end"
    x.click(node)


@app_step("a third pane opens there with Info, Preview stays in the second, and the button shows that it is on")
def t1(context):
    x = context.ui
    are(x, THREE)
    one, two, three = (x.frame(x.get(ident=f"lower:{h}:content")) for h in ("left", "right", "third"))
    assert one[0] < two[0] < three[0] and abs(one[1] - three[1]) < 3, (one, two, three)
    assert x.texts_of(button(x, "third")) != context.off, f"the button looks the same: {context.off}"


@app_step("the third pane is open")
def g2(context):
    open_three(context)
    context.front = fronts(context.ui)[1]


@app_step("the user clicks the button again")
def w2(context):
    x = context.ui
    x.click(button(x, "third"))


@app_step("the third pane closes, its tabs stand behind those of the second pane, and the same tab as before is in front there")
def t2(context):
    x = context.ui
    are(x, TWO)
    assert fronts(x)[1] == context.front, fronts(x)


@app_step("the lower area opens with three panes")
def t3(context):
    x = context.ui
    eventually(lambda: ui3.lower_shown(x), "the lower area is in view")
    are(x, THREE)


@app_step("a program runs in a tab of the third pane")
def g4(context):
    x = context.ui
    open_three(context)
    x.press(ident="lower:third:new")
    x.press(eventually(lambda: x.all(ident="context:cmd.newTerminal"), "the plus menu has a terminal")[0])
    are(x, [["terminal"], ["preview"], ["info", "terminal"]])
    ui3.wait_prompt(x, 2)
    context.marker = f"sleep {7100 + os.getpid() % 800}"
    x.extra.append(lambda: subprocess.run(["pkill", "-f", context.marker]))
    ui3.run_in_terminal(x, context.marker, "third")
    context.pids = eventually(lambda: running(context.marker), "the program runs")


@app_step("the user closes that pane with the button")
def w4(context):
    x = context.ui
    x.click(button(x, "third"))


@app_step("the program goes on, in a tab of the second pane")
def t4(context):
    x = context.ui
    are(x, [["terminal"], ["preview", "info", "terminal"]])
    time.sleep(1)
    assert running(context.marker) == context.pids, "the program ended or started again"
    assert ui3.tabs(x, 1)[2].get("program") == "sleep", ui3.tabs(x, 1)[2]


@app_step("the user drags its edge and starts Werf again")
def w5(context):
    x = context.ui
    before = widths(x)[2]
    drag_third(x, -120)
    eventually(lambda: widths(x)[2] > before + 60, f"the third pane is wider than {before}")
    context.widths = widths(x)
    x.restart()


@app_step("it has the new width, and a double click on the edge gives it a quarter of the width again")
def t5(context):
    x = context.ui
    eventually(lambda: len(widths(x)) == 3 and abs(widths(x)[2] - context.widths[2]) <= 2, f"the width {context.widths}")
    x.click(x.get(ident="lower.thirdEdge"), count=2)
    whole = x.frame(x.get(ident="lower"))[2]
    eventually(lambda: abs(widths(x)[2] - max(whole / 4, 240)) <= 4, f"a quarter of {whole}")


@app_step("the three panes have the same tabs as before")
def t6(context):
    are(context.ui, THREE)


@app_step("the lower area has three panes")
def g7(context):
    open_three(context)


@app_step("the user closes the first one, or the last tab of one")
def w7(context):
    x = context.ui
    x.press(ident="lower:left:cmd.closeHalf")
    context.first = eventually(lambda: kinds(x) if len(kinds(x)) == 2 else None, "two panes are left")
    context.shell = ui3.tabs(x, 0)
    x.press(ident="lower:right:tab:1:close")


@app_step("the others stay, and its tabs, if any, go to the pane next to it")
def t7(context):
    x = context.ui
    assert context.first == [["terminal", "preview"], ["info"]], context.first
    are(x, [["terminal", "preview"]])
    pid = lambda tabs: [t["pid"] for t in tabs if t["kind"] == "terminal"]
    assert pid(ui3.tabs(x, 0)) == pid(context.shell) != [None], "another shell"


@app_step("the Info tab stands in a pane of the smallest width")
def g26(context):
    x = context.ui
    open_three(context)
    drag_third(x, 600)
    eventually(lambda: widths(x)[2] <= 242, "the smallest width")


@app_step("the user selects a file with a long date")
def w26(context):
    x = context.ui
    p = x.write("home/Documents/b.txt", "words\n") or x.path("home/Documents/b.txt")
    when = time.mktime((2026, 9, 30, 11, 22, 33, 0, 0, -1))   # a Wednesday: the longest day and month
    os.utime(x.path("home/Documents/b.txt"), (when, when))
    x.click_row("left", "b.txt")
    eventually(lambda: str(x.state()["info"].get("path")).endswith("/b.txt"), "Info shows b.txt")


@app_step("the whole date can be read, over more lines")
def t26(context):
    """macOS gives the whole text also when it is cut on screen, so the room is measured."""
    x = context.ui
    node = eventually(lambda: [n for n in x.all(ident="info.value:changed") if any("September" in t for t in n.names)],
                      "the date of the change")[0]
    text = max(node.names, key=lambda t: ("September" in t, len(t)))
    _, _, width, height = x.frame(node)
    font = NSFont.preferredFontForTextStyle_options_("NSFontTextStyleBody", {})
    whole = NSAttributedString.alloc().initWithString_attributes_(text, {NSFontAttributeName: font})
    need = whole.boundingRectWithSize_options_context_((width, 1000), 1, None).size.height
    line = whole.boundingRectWithSize_options_context_((10000, 1000), 1, None).size.height
    context.measured = (text, width, height, need, line)
    assert need > 2 * line, f"the date is not long enough for this check: {context.measured}"
    assert height >= need - 2, f"the date is cut: {context.measured}"
