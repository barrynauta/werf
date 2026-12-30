"""Helpers of writer w6 (run 5): change marks (US-41), the duck (US-42), US-43."""
import datetime as dt
import json
import os
import threading
import time
import zipfile

import macax
from ui import T, eventually


def folder(x, rel, names, age=3600, data=None):
    """Files that are an hour old, so only a later change can mark them."""
    x.mkdir(rel)
    past = time.time() - age
    for n in names:
        p = x.write(f"{rel}/{n}", data if data is not None else f"text of {n}\n")
        os.utime(x.path(f"{rel}/{n}"), (past, past))
    return x.path(rel)


def change(x, rel):
    """What another program does: more bytes at the end of a file (made when it is not there)."""
    with open(x.path(rel), "ab") as fh:
        fh.write(b"changed\n")


class Writer:
    """Another program that keeps writing a file until stop()."""

    def __init__(self, x, rel, every=0.25):
        self.path, self.every = x.path(rel), every
        self.on = threading.Event()
        self.on.set()
        self.last = time.time()
        self.thread = threading.Thread(target=self._run, daemon=True)
        self.thread.start()
        x.extra.append(self.stop)

    def _run(self):
        while self.on.is_set():
            with open(self.path, "ab") as fh:
                fh.write(b".")
            self.last = time.time()
            time.sleep(self.every)

    def stop(self):
        self.on.clear()
        self.thread.join(2)


def marks(x, side="left"):
    """{name: entry} of panes.<side>.marks of the state (5.9, phase 4)."""
    return {m["name"]: m for m in x.pane(side).get("marks") or []}


def dot(x, name, side="left"):
    """The dot in a row (identifier "mark"), or None."""
    row = x.row(side, name)
    hits = [n for n in macax.nodes(row.el) if n.ident == "mark"]
    return hits[0] if hits else None


def row_says(x, name, text, side="left"):
    return any(text.lower() in t.lower() for t in x.texts_of(x.row(side, name)))


def all_rows(x, side="left"):
    return x.rows(side)


def marked_names(x, side="left"):
    """Rows that show a dot on screen."""
    return sorted(n for n in x.rows(side) if dot(x, n, side) is not None)


def leave_and_return(x, rel, side="left"):
    x.go(side, x.home)
    x.go(side, x.path(rel))


def visit(x, rel, side="left"):
    """A first visit and away again: Werf has the time of the last visit."""
    x.show(left=x.path(rel))
    x.wait_rows(side, lambda n: len(n) > 0, "the folder is in view")
    time.sleep(1.2)
    x.go(side, x.home)
    time.sleep(1.2)          # what changes now is later than the visit, also in whole seconds


def hold(x, combo, check, what):
    """A key with modifiers held down while check() is waited for, then let go."""
    Q = macax.Quartz
    parts = combo.split("+")
    flags = 0
    for m in parts[:-1]:
        flags |= macax.MODS[m]
    code = macax.KEYCODES[parts[-1]]

    def post(down, f):
        ev = Q.CGEventCreateKeyboardEvent(None, code, down)
        Q.CGEventSetFlags(ev, f)
        Q.CGEventPost(Q.kCGHIDEventTap, ev)

    x.front()
    post(True, flags)
    try:
        return eventually(check, what, 4)
    finally:
        post(False, flags)
        time.sleep(0.05)
        macax.release_modifiers()
        time.sleep(0.3)


def bar(x, words, want=None):
    """An action through the one bar: ">words", Enter."""
    x.key("cmd+k")
    x.bar_field()
    x.type(">" + words)
    time.sleep(0.5)
    x.key("return")
    time.sleep(0.5)


def make_zip(path, entries):
    with zipfile.ZipFile(path, "w") as z:
        for name, data in entries.items():
            z.writestr(name, data)


def now_iso(offset=0):
    return (dt.datetime.now(dt.timezone.utc) + dt.timedelta(seconds=offset)).strftime("%Y-%m-%dT%H:%M:%SZ")


def data_file(x, rel, kind, entries):
    path = x.path(rel)
    path.parent.mkdir(parents=True, exist_ok=True)
    os.chmod(path.parent, 0o700)
    path.write_text(json.dumps({"format": f"werf.{kind}", "version": 1, "entries": entries}))
    os.chmod(path, 0o600)


def read_entries(x, rel):
    return json.loads(x.path(rel).read_text())["entries"]


def pane_frame(x, side="left"):
    return x.frame(x.get(ident=f"{side}:list"))


def swipe_y(point, dy, steps=30):
    """A two-finger swipe up or down: continuous pixel events with the phases of a gesture; dy < 0 goes down."""
    Q = macax.Quartz
    macax.post_mouse(Q.kCGEventMouseMoved, point)
    time.sleep(0.05)
    for i in range(steps + 1):
        phase = 1 if i == 0 else 4 if i == steps else 2
        ev = Q.CGEventCreateScrollWheelEvent2(None, Q.kCGScrollEventUnitPixel, 1, int(dy), 0, 0)
        Q.CGEventSetFlags(ev, 0)
        Q.CGEventSetIntegerValueField(ev, Q.kCGScrollWheelEventIsContinuous, 1)
        Q.CGEventSetIntegerValueField(ev, Q.kCGScrollWheelEventScrollPhase, phase)
        Q.CGEventPost(Q.kCGHIDEventTap, ev)
        time.sleep(0.016)
