"""A small driver for native macOS apps through the accessibility interface, for behave UI steps (step 60).

What Playwright is for a web build, this is for a Mac app: start it, find controls by what a person sees
(role and visible name), press them, type, read text and wait for it. It reads the app from outside, as
a screen reader does, so the suite stays black-box and never needs the build's code.

Needs: pyobjc-framework-ApplicationServices and pyobjc-framework-Quartz in the suite's virtual environment,
and Accessibility permission for the program that runs the suite (System Settings, Privacy and Security,
Accessibility: the terminal, granted once by a person). Without it every call fails with a clear message.

Copied into tests/work/support/ by the engine when build.yaml says tests.ui_driver: macos-ax (22 Dec 2026).
"""
import os
import subprocess
import time
from pathlib import Path

import ApplicationServices as AX
import Quartz

NAME_ATTRS = ("AXTitle", "AXDescription", "AXValue", "AXPlaceholderValue", "AXLabel", "AXHelp")


class AXError(RuntimeError):
    pass


def trusted():
    return bool(AX.AXIsProcessTrusted())


def require_trust():
    if not trusted():
        raise AXError("no Accessibility permission for this process: a person grants it once in System Settings, "
                      "Privacy and Security, Accessibility, for the terminal that runs the suite")


def attr(el, name):
    err, val = AX.AXUIElementCopyAttributeValue(el, name, None)
    return val if err == 0 else None


def set_attr(el, name, value):
    return AX.AXUIElementSetAttributeValue(el, name, value) == 0


def action(el, name):
    return AX.AXUIElementPerformAction(el, name) == 0


def activation_policy(pid):
    """0: a regular app with a Dock icon, 1: an accessory (menu bar only) app."""
    from AppKit import NSRunningApplication
    from Foundation import NSDate, NSRunLoop
    NSRunLoop.currentRunLoop().runUntilDate_(NSDate.dateWithTimeIntervalSinceNow_(0.05))
    app = NSRunningApplication.runningApplicationWithProcessIdentifier_(pid)
    return None if app is None else app.activationPolicy()


def role(el):
    return attr(el, "AXRole") or ""


def names(el):
    """The texts a person or a screen reader sees for an element."""
    out = []
    for a in NAME_ATTRS:
        v = attr(el, a)
        if isinstance(v, str) and v.strip():
            out.append(v.strip())
    return out


def children(el):
    return list(attr(el, "AXChildren") or [])


def walk(el, depth=60):
    """Every element under el, breadth first."""
    queue, seen = [(el, 0)], 0
    while queue:
        cur, d = queue.pop(0)
        yield cur
        seen += 1
        if d < depth:
            queue.extend((c, d + 1) for c in children(cur))


class App:
    """One running app. Start it with App.launch(bundle, env) so the scenario's test settings reach it."""

    def __init__(self, pid, proc=None):
        require_trust()
        self.pid, self.proc = pid, proc
        self.el = AX.AXUIElementCreateApplication(pid)

    @classmethod
    def launch(cls, bundle, env=None, args=(), wait=10.0):
        """Starts the app's executable directly, so env reaches it (open -a would drop it)."""
        bundle = Path(bundle)
        exe = bundle / "Contents/MacOS" / _executable(bundle)
        proc = subprocess.Popen([str(exe), *args], env={**os.environ, **(env or {})},
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        app = cls(proc.pid, proc)
        t0 = time.time()
        while time.time() - t0 < wait:
            if attr(app.el, "AXRole"):
                return app
            time.sleep(0.1)
        raise AXError(f"{bundle.name} did not answer the accessibility interface within {wait} s")

    def quit(self, timeout=5.0):
        if self.proc and self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout)
            except subprocess.TimeoutExpired:
                self.proc.kill()

    # ---------- finding ----------
    def roots(self):
        """The app's windows, its menu bar and its menu bar extra (a status item lives there)."""
        out = list(attr(self.el, "AXWindows") or [])
        for a in ("AXMenuBar", "AXExtrasMenuBar"):
            v = attr(self.el, a)
            if v is not None:
                out.append(v)
        return out or [self.el]

    def find_all(self, name=None, role_=None, exact=False):
        hits = []
        for r in self.roots():
            for el in walk(r):
                if role_ and role(el) != role_:
                    continue
                if name is not None:
                    ns = names(el)
                    if not (name in ns if exact else any(name.lower() in n.lower() for n in ns)):
                        continue
                hits.append(el)
        return hits

    def find(self, name=None, role_=None, exact=False, timeout=5.0):
        """The first element with this visible name (and role), waiting up to timeout seconds."""
        t0 = time.time()
        while True:
            hits = self.find_all(name, role_, exact)
            if hits:
                return hits[0]
            if time.time() - t0 > timeout:
                raise AXError(f"no element {role_ or ''} named {name!r} after {timeout} s")
            time.sleep(0.15)

    def wait_text(self, text, timeout=5.0):
        """Waits until some element shows text. Never read once at the moment of an action (step 60, point 5)."""
        return self.find(text, timeout=timeout)

    def wait_gone(self, text, timeout=5.0):
        t0 = time.time()
        while self.find_all(text):
            if time.time() - t0 > timeout:
                raise AXError(f"{text!r} still shown after {timeout} s")
            time.sleep(0.15)

    def texts(self):
        """Every visible text of the app, in tree order: for asserting what a view shows."""
        return [n for r in self.roots() for el in walk(r) for n in names(el)]

    # ---------- acting ----------
    def press(self, el_or_name, role_=None, timeout=5.0):
        el = self.find(el_or_name, role_, timeout=timeout) if isinstance(el_or_name, str) else el_or_name
        if AX.AXUIElementPerformAction(el, "AXPress") != 0:
            click(el)
        return el

    def set_text(self, el_or_name, text, role_="AXTextField", timeout=5.0):
        el = self.find(el_or_name, role_, timeout=timeout) if isinstance(el_or_name, str) else el_or_name
        AX.AXUIElementSetAttributeValue(el, "AXFocused", True)
        if AX.AXUIElementSetAttributeValue(el, "AXValue", text) != 0:
            type_text(text)
        return el

    # ---------- accessibility check (FOC-R82 style) ----------
    def unlabelled_controls(self):
        """Controls a screen reader cannot name: the native counterpart of the axe check of a web build."""
        ctrl = {"AXButton", "AXCheckBox", "AXRadioButton", "AXPopUpButton", "AXMenuButton", "AXTextField",
                "AXSlider", "AXComboBox", "AXLink", "AXDisclosureTriangle"}
        chrome = {"AXCloseButton", "AXMinimizeButton", "AXZoomButton", "AXFullScreenButton",   # the window's own buttons
                  "AXIncrementArrow", "AXDecrementArrow", "AXIncrementPage", "AXDecrementPage"}   # and a scroll bar's
        out = []
        for r in self.roots():
            for el in walk(r):
                if role(el) in ctrl and attr(el, "AXSubrole") not in chrome and not names(el):
                    x, y = center(el)
                    out.append(f"{role(el)} at {x:.0f},{y:.0f}")
        return out


def _executable(bundle):
    import plistlib
    with open(bundle / "Contents/Info.plist", "rb") as fh:
        return plistlib.load(fh)["CFBundleExecutable"]


def center(el):
    pos, size = attr(el, "AXPosition"), attr(el, "AXSize")
    p, s = AX.AXValueGetValue(pos, AX.kAXValueCGPointType, None)[1], AX.AXValueGetValue(size, AX.kAXValueCGSizeType, None)[1]
    return p.x + s.width / 2, p.y + s.height / 2


def post_mouse(kind, point, button=Quartz.kCGMouseButtonLeft):
    """One mouse event with no modifier: a synthetic shortcut can leave its modifiers flagged in the session."""
    ev = Quartz.CGEventCreateMouseEvent(None, kind, point, button)
    Quartz.CGEventSetFlags(ev, 0)
    Quartz.CGEventPost(Quartz.kCGHIDEventTap, ev)


def click(el):
    x, y = center(el)
    for t in (Quartz.kCGEventLeftMouseDown, Quartz.kCGEventLeftMouseUp):
        post_mouse(t, (x, y))
        time.sleep(0.03)


def drag(start, end, steps=20):
    """Press at start, move to end in small steps, release. Points are screen coordinates."""
    post_mouse(Quartz.kCGEventMouseMoved, start)
    time.sleep(0.2)
    post_mouse(Quartz.kCGEventLeftMouseDown, start)
    time.sleep(0.4)
    for i in range(1, steps + 1):
        post_mouse(Quartz.kCGEventLeftMouseDragged,
             (start[0] + (end[0] - start[0]) * i / steps, start[1] + (end[1] - start[1]) * i / steps))
        time.sleep(0.03)
    time.sleep(0.3)
    post_mouse(Quartz.kCGEventLeftMouseUp, end)


def frame(el):
    """(x, y, width, height) of an element in screen points."""
    pos, size = attr(el, "AXPosition"), attr(el, "AXSize")
    p = AX.AXValueGetValue(pos, AX.kAXValueCGPointType, None)[1]
    s = AX.AXValueGetValue(size, AX.kAXValueCGSizeType, None)[1]
    return p.x, p.y, s.width, s.height


def drag_over(start, via, end, hold=1.2):
    """Press at start, rest at via (a view switches under a held drag), then release at end(), a point
    looked up while the button is still down."""
    def move(a, b, steps=20):
        for i in range(1, steps + 1):
            post_mouse(Quartz.kCGEventLeftMouseDragged,
                       (a[0] + (b[0] - a[0]) * i / steps, a[1] + (b[1] - a[1]) * i / steps))
            time.sleep(0.03)
    post_mouse(Quartz.kCGEventMouseMoved, start)
    time.sleep(0.2)
    post_mouse(Quartz.kCGEventLeftMouseDown, start)
    time.sleep(0.4)
    target = start
    try:
        move(start, via)
        move(via, (via[0] + 2, via[1]), 4)
        time.sleep(hold)
        target = end()
        move(via, target)
        time.sleep(0.5)
    finally:
        post_mouse(Quartz.kCGEventLeftMouseUp, target)


def post_distributed(name):
    """Post a distributed notification, as the test seams for sleep and wake ask."""
    from Foundation import NSDistributedNotificationCenter
    NSDistributedNotificationCenter.defaultCenter().postNotificationName_object_userInfo_deliverImmediately_(
        name, None, None, True)


def _post(event, pid=None):
    if pid is None:
        Quartz.CGEventPost(Quartz.kCGHIDEventTap, event)
    else:
        Quartz.CGEventPostToPid(pid, event)


def right_click(point):
    """A secondary click at a screen point: opens a context menu as a person does. A menu opened with the
    AXShowMenu action can stay on screen after one of its items is pressed and then takes all typing."""
    for t in (Quartz.kCGEventRightMouseDown, Quartz.kCGEventRightMouseUp):
        post_mouse(t, point, Quartz.kCGMouseButtonRight)
        time.sleep(0.05)


def type_text(text, pid=None):
    for ch in text:
        for down in (True, False):
            ev = Quartz.CGEventCreateKeyboardEvent(None, 0, down)
            Quartz.CGEventSetFlags(ev, 0)
            Quartz.CGEventKeyboardSetUnicodeString(ev, len(ch), ch)
            _post(ev, pid)
        time.sleep(0.01)


def type_to(pid, text):
    """Type into one app only, without bringing it to the front."""
    type_text(text, pid)


KEYCODES = {"f5": 96, "f6": 97, "[": 33, "]": 30, "\\": 42, "/": 44, "-": 27, "=": 24,
            "1": 18, "2": 19, "3": 20, "4": 21, "5": 23, "6": 22, "7": 26, "8": 28, "9": 25, "0": 29,
            "return": 36, "escape": 53, "tab": 48, "space": 49, "delete": 51, "up": 126, "down": 125,
            "left": 123, "right": 124, **{c: k for c, k in zip("asdfhgzxcv", (0, 1, 2, 3, 4, 5, 6, 7, 8, 9))},
            "b": 11, "q": 12, "w": 13, "e": 14, "r": 15, "y": 16, "t": 17, "o": 31, "u": 32, "i": 34, "p": 35,
            "l": 37, "j": 38, "k": 40, "n": 45, "m": 46, ",": 43, ".": 47}
MODS = {"cmd": Quartz.kCGEventFlagMaskCommand, "shift": Quartz.kCGEventFlagMaskShift,
        "alt": Quartz.kCGEventFlagMaskAlternate, "ctrl": Quartz.kCGEventFlagMaskControl}


def key(combo, pid=None):
    """A key or a shortcut, for example 'return', 'cmd+shift+space' (a global hotkey such as quick capture)."""
    parts = combo.lower().split("+")
    flags = 0
    for m in parts[:-1]:
        flags |= MODS[m]
    code = KEYCODES[parts[-1]]
    for down in (True, False):
        ev = Quartz.CGEventCreateKeyboardEvent(None, code, down)
        Quartz.CGEventSetFlags(ev, flags)
        _post(ev, pid)
        time.sleep(0.02)
    if flags and pid is None:
        release_modifiers()


def release_modifiers():
    ev = Quartz.CGEventCreate(None)
    Quartz.CGEventSetType(ev, Quartz.kCGEventFlagsChanged)
    Quartz.CGEventSetFlags(ev, 0)
    Quartz.CGEventPost(Quartz.kCGHIDEventTap, ev)


def key_to(pid, combo):
    """A key sent to one app only, without bringing it to the front."""
    key(combo, pid)


# ---------- generic additions (step 60) ----------
_BULK = ("AXRole", "AXIdentifier", "AXChildren") + NAME_ATTRS


class Node:
    """One element with what was read of it in one call."""

    def __init__(self, el):
        self.el = el
        err, vals = AX.AXUIElementCopyMultipleAttributeValues(el, _BULK, 0, None)
        d = dict(zip(_BULK, vals)) if err == 0 and vals is not None else {}
        s = lambda v: v.replace("\u00a0", " ").replace("\u202f", " ").strip() if isinstance(v, str) else ""
        self.role = s(d.get("AXRole"))
        self.ident = s(d.get("AXIdentifier"))
        kids = d.get("AXChildren")
        try:
            self.kids = list(kids) if kids is not None and not isinstance(kids, str) else []
        except TypeError:
            self.kids = []
        self.names = [s(d.get(a)) for a in NAME_ATTRS if s(d.get(a))]


def nodes(el, limit=20000):
    """Breadth first, each element read with one bulk call."""
    queue, n = [el], 0
    while queue and n < limit:
        cur = Node(queue.pop(0))
        n += 1
        yield cur
        queue.extend(cur.kids)


def enabled(el):
    return bool(attr(el, "AXEnabled"))


def focus_app(pid):
    """Bring one app to the front, so that keys and the mouse reach it."""
    from AppKit import NSRunningApplication
    set_attr(AX.AXUIElementCreateApplication(pid), "AXFrontmost", True)
    app = NSRunningApplication.runningApplicationWithProcessIdentifier_(pid)
    if app is not None:
        app.activateWithOptions_(2)


def click_point(point, count=1, mods=()):
    """A left click (count 2: a double click), with modifier keys held."""
    flags = 0
    for m in mods:
        flags |= MODS[m]
    post_mouse(Quartz.kCGEventMouseMoved, point)
    time.sleep(0.05)
    for n in range(1, count + 1):
        for kind in (Quartz.kCGEventLeftMouseDown, Quartz.kCGEventLeftMouseUp):
            ev = Quartz.CGEventCreateMouseEvent(None, kind, point, Quartz.kCGMouseButtonLeft)
            Quartz.CGEventSetFlags(ev, flags)
            Quartz.CGEventSetIntegerValueField(ev, Quartz.kCGMouseEventClickState, n)
            Quartz.CGEventPost(Quartz.kCGHIDEventTap, ev)
            time.sleep(0.04)
    if flags:
        release_modifiers()
