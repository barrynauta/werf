"""Shared by the app step files: registering steps, taking over shared step texts, common set-ups."""
import os
import subprocess
import time
import unicodedata
from pathlib import Path

from behave import step, then

import macax
import ui as uimod
import werf
from ui import T, eventually, fixed



APP = {}


def app_step(text):
    """A step of an app scenario. Where an API step has the same text, the app's version takes over in app
    scenarios only (the API one stays for run 1): apply_overrides() does that once all steps are loaded,
    whatever order the step files were loaded in."""
    def decorate(func):
        if text in APP:
            raise RuntimeError(f"two app steps with the text {text!r}")
        APP[text] = func
        step(text)(func)
        return func
    return decorate


def run6_step(text):
    """A step text that an older story already uses: in the scenarios of US-44 to US-53 this function runs,
    in all others the older one."""
    def decorate(func):
        older = APP[text]

        def both(context, *a, **kw):
            tags = set(context.scenario.effective_tags)
            mine = any(f"US-{n}" in tags for n in range(44, 54))
            return (func if mine else older)(context, *a, **kw)
        APP[text] = both
        return func
    return decorate


def app_then(text):
    """The Then of a step text that is also a Given: it only looks, and does nothing to reach the state."""
    def decorate(func):
        func.then_only = True
        then(text)(func)
        return func
    return decorate


def apply_overrides(registry):
    """registry: the one of the runner (behave loads the step files into its own)."""
    for matchers in registry.steps.values():
        for m in matchers:
            app = APP.get(m.pattern)
            if app is not None and m.func is not app and not getattr(m.func, "then_only", False):
                def both(context, *a, _app=app, _api=m.func, **kw):
                    return (_app if getattr(context, "is_ui", False) else _api)(context, *a, **kw)
                m.func = both


def u(context):
    return context.ui


def put(context, rel, data=None, size=None):
    return context.ui.write(rel, data, size)


def row_names(context, side="left"):
    return context.ui.rows(side)


def snap(context, *tops):
    context.files_before = context.ui.files(*tops)
    context.tops = tops


def unchanged_files(context):
    time.sleep(0.7)
    after = context.ui.files(*context.tops)
    assert after == context.files_before, \
        f"changed: {sorted(set(after.items()) ^ set(context.files_before.items()))[:20]}"


def places(x):
    """[(n, name, node)] of the places row."""
    out = []
    for node in x.all(prefix="places:"):
        tail = node.ident.split(":")[1]
        if tail.isdigit() and int(tail) not in [o[0] for o in out]:
            out.append((int(tail), " ".join(x.texts_of(node)), node))
    return sorted(out, key=lambda o: o[0])


def place_index(x, name):
    for n, text, node in places(x):
        if name in text:
            return n
    return None


def place(x, name):
    return eventually(lambda: [node for n, text, node in places(x) if name in text], f"a place {name}")[0]


def side_items(x, section):
    out = {}
    for node in x.all(prefix=f"sidebar:{section}:"):
        parts = node.ident.split(":")
        if len(parts) == 3 and parts[2].isdigit():
            out.setdefault(int(parts[2]), (" ".join(x.texts_of(node)), node))
    return [(n, out[n][0], out[n][1]) for n in sorted(out)]


def side_item(x, section, name):
    return eventually(lambda: [node for n, text, node in side_items(x, section) if name in text],
                      f"{name} in the sidebar section {section}")[0]


def drag_row(x, side, name, to, probe=None, esc=False):
    """Drag a row to a screen point. probe() is called while the button is still down."""
    x.row(side, name)
    fx, fy, w, h = x.frame(x.row(side, name))
    start = (fx + min(60, w / 3), fy + h / 2)
    x.front()
    macax.post_mouse(macax.Quartz.kCGEventMouseMoved, start)
    time.sleep(0.2)
    macax.post_mouse(macax.Quartz.kCGEventLeftMouseDown, start)
    time.sleep(0.4)
    result = None
    try:
        for i in range(1, 21):
            macax.post_mouse(macax.Quartz.kCGEventLeftMouseDragged,
                             (start[0] + (to[0] - start[0]) * i / 20, start[1] + (to[1] - start[1]) * i / 20))
            time.sleep(0.03)
        macax.post_mouse(macax.Quartz.kCGEventLeftMouseDragged, (to[0] + 1, to[1]))
        time.sleep(0.5)
        if probe:
            result = probe()
        if esc:
            macax.key("escape")
            time.sleep(0.3)
    finally:
        macax.post_mouse(macax.Quartz.kCGEventLeftMouseUp, to)
    time.sleep(0.5)
    return result


def gap(x, left_node, right_node):
    """The point between two buttons or lines, 10% into the second one."""
    ax, ay, aw, ah = x.frame(left_node)
    bx, by, bw, bh = x.frame(right_node)
    if abs(by - ay) < ah / 2:
        return bx + bw * 0.08, by + bh / 2
    return bx + bw / 2, by + bh * 0.08


def open_bar(x, text=""):
    x.key("cmd+k")
    x.bar_field()
    if text:
        x.type(text)


def filter_text(x, text):
    """Typing in a pane opens the one bar with the text and filters the list."""
    x.type(text[0])
    x.bar_field()
    if len(text) > 1:
        x.type(text[1:])


def copy_running(context, files=(("big.bin", 4_000_000),), speed=0, disk=True, key="f5", **test):
    """A copy from home/src to a disk, held or slowed by test.json."""
    x = context.ui
    if "usb" not in x.w.disks:
        x.disk("usb")
    x.mkdir("home/src", "usb/in")
    for name, size in files:
        x.write(f"home/src/{name}", size=size)
    if not x.test.get("now") and "now" in test:
        x.clock()
        test.pop("now")
    x.settings(speed=speed, **test)
    x.show(left=x.path("home/src"), right=x.path("usb/in"))
    x.key("cmd+a")
    x.wait_selected("left", sorted(os.listdir(x.path("home/src"))))
    x.key(key)
    context.copy_files = [n for n, _ in files]
    eventually(lambda: x.all(text="Copying") or x.all(text="Moving") or x.all(ident="queue"),
               "a run is shown as running")


def complete(context, names=None):
    x = context.ui

    def check():
        for n in names or context.copy_files:
            assert werf.sha(x.path(f"usb/in/{n}")) == werf.sha(x.path(f"home/src/{n}")), n
        return True
    eventually(check, "every file is complete in the target", 15)


def clash(context, names=("a.txt", "b.txt")):
    """F5 of files whose names exist in the other pane: ghost files with choices."""
    x = context.ui
    for n in names:
        x.write(f"home/src/{n}", f"new {n}")
        x.write(f"home/dst/{n}", f"old {n}")
    x.show(left=x.path("home/src"), right=x.path("home/dst"))
    x.select("left", *names)
    snap(context, "home")
    x.key("f5")
    x.get(ident="ghost.go")


def choose_all(x):
    x.key("alt+a")
    x.key("alt+r")
    eventually(lambda: macax.enabled(x.get(ident="ghost.go").el), "Make it real can be pressed")


def settings_window(x, tab=None):
    x.key("cmd+,")
    eventually(lambda: x.all(prefix="settings:") or x.all(text=T("set.tab.general")), "the settings window")
    if tab:
        x.press(eventually(lambda: [n for n in x.all(text=T(tab), exact=True)
                                    if n.role in ("AXButton", "AXRadioButton", "AXTab")], f"the tab {tab}")[0])
        time.sleep(0.5)


def set_field(x, node, value):
    x.click(node)
    x.key("cmd+a")
    x.type(value)
    x.key("tab")
    time.sleep(0.5)


def ghost_field(x):
    return eventually(lambda: [n for n in x.all(prefix="settings:") if "ghost" in n.ident.lower()
                               and n.role in ("AXTextField", "AXComboBox")] or
                      [n for n in x.all(role="AXTextField") if any("ghost" in t.lower() for t in n.names)],
                      "the field for the number of items before ghost files")[0]


def window(x):
    return macax.attr(x.app.el, "AXMainWindow") or macax.attr(x.app.el, "AXWindows")[0]


def resize(x, width, height=800):
    AX = macax.AX
    win = window(x)
    AX.AXUIElementSetAttributeValue(win, "AXPosition", AX.AXValueCreate(AX.kAXValueCGPointType, (0, 40)))
    AX.AXUIElementSetAttributeValue(win, "AXSize", AX.AXValueCreate(AX.kAXValueCGSizeType, (width, height)))
    time.sleep(0.7)


def focused_value(x):
    el = macax.attr(x.app.el, "AXFocusedUIElement")
    assert el is not None, "no control has the keyboard"
    return el
