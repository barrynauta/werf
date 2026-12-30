"""Helpers of run 5, writer w1: US-35, Compare."""
import os
import time

import macax
from ui import T, eventually

T0 = 1766000000          # a fixed file date; "newer" is T0 + seconds


def make(x, rel, data=None, at=T0):
    """A file with a fixed date (at: seconds since the epoch)."""
    x.write(rel, data if data is not None else "same words")
    os.utime(x.path(rel), (at, at))


def folders(context, left="home/Left", right="home/Right"):
    context.left, context.right = left, right
    context.ui.mkdir(left, right)
    return context.ui.path(left), context.ui.path(right)


def open_both(context):
    x = context.ui
    x.show(left=x.path(context.left), right=x.path(context.right))


def shared(x, context, n=4):
    """n equal files on both sides, so that the folders look alike."""
    for i in range(n):
        for side in (context.left, context.right):
            make(x, f"{side}/shared{i}.txt")


def state(x):
    return x.state().get("compare") or {}


def button(x):
    return x.get(ident="compare.button")


def click_button(x):
    x.click(button(x))


def marks(x):
    """{name: node} of the marks on screen."""
    out = {}
    for n in x.all(prefix="compare.mark:"):
        out.setdefault(n.ident[len("compare.mark:"):], n)
    return out


def mark_text(x, node):
    return " ".join(x.texts_of(node))


def wait_marks(x, names, timeout=5.0):
    """Waits until exactly these names have a mark."""
    def check():
        got = marks(x)
        assert sorted(got) == sorted(names), sorted(got)
        return got or True
    got = eventually(check, f"the marks are {sorted(names)}", timeout)
    return {} if got is True else got


def is_on(x):
    x.wait_state(lambda s: (s.get("compare") or {}).get("on"), "Compare is on")


def compare_menu(x):
    x.menu("cmd.compare")
    is_on(x)


def gone(x):
    """No marks, and Compare is off."""
    eventually(lambda: not x.all(prefix="compare.mark:"), "the marks are gone")
    x.wait_state(lambda s: not (s.get("compare") or {}).get("on"), "Compare is off")


def only(x, name, here):
    """The fixed start of cmp.only."""
    return T("cmp.only", name=name, folder=here).split(" Click")[0]


def differs(name):
    return T("cmp.differs").split(":")[0].replace("{name}", name)


def assert_only(x, got, name, here):
    text = mark_text(x, got[name])
    assert only(x, name, here) in text, f"mark of {name}: {text!r}"


def assert_differs(x, got, name):
    text = mark_text(x, got[name])
    assert differs(name) in text, f"mark of {name}: {text!r}"


def focus_names(x):
    """(identifier, names) of the element with the keyboard and those around it."""
    el = macax.attr(x.app.el, "AXFocusedUIElement")
    out = []
    for _ in range(8):
        if el is None:
            break
        n = macax.Node(el)
        out.append((n.ident, n.names))
        el = macax.attr(el, "AXParent")
    return out


def focused_mark(x):
    """(name, text) of the mark that has the keyboard, or None. SCREENS 9.2: a mark reached with the keyboard
    draws a line to both rows and shows its text; the state says which has the line (the pointer is kept away)."""
    name = next((m["name"] for m in state(x).get("marks", []) if m.get("line")), None)
    if name is None:
        return None
    node = marks(x).get(name)
    shown = " ".join(t for n in x.all(ident="compare.text") for t in x.texts_of(n))
    return name, " ".join([shown, mark_text(x, node) if node else ""])


def to_marks(x):
    """Next Area from the left pane: the marks are the area between the panes."""
    x.front()
    macax.post_mouse(macax.Quartz.kCGEventMouseMoved, x.point("left:list", 0.3, 0.9))
    x.key("ctrl+cmd+down")
    return eventually(lambda: focused_mark(x), "a mark has the keyboard after Next Area")


def center_y(x, node):
    fx, fy, w, h = x.frame(node)
    return fy + h / 2


def aligned(x, sides):
    """Every mark in view stands at the height of its row. sides: name -> 'left' or 'right' (where the row is)."""
    checked = 0
    for name, node in marks(x).items():
        rows = x.all(ident=f"{sides(name)}:row:{name}")
        if not rows:
            continue
        rx, ry, rw, rh = x.frame(rows[0])
        diff = abs(center_y(x, node) - (ry + rh / 2))
        assert diff <= rh / 2, f"the mark of {name} is {diff} points from its row"
        checked += 1
    return checked


def pause(seconds=0.7):
    time.sleep(seconds)
