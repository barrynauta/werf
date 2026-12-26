"""The app side of the suite: one WerfTest.app per scenario in its own test folder (ARCHITECTURE 5.9).

Controls are found by the identifiers of 5.9 and by the texts of step 4 (lib/texts.json, a copy of the spec).
"""
import datetime as dt
import json
import os
import signal
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "support"))
sys.path.insert(0, str(HERE))

import macax  # noqa: E402
import werf  # noqa: E402

TEXTS = json.loads((HERE / "texts.json").read_text(encoding="utf-8"))
WAIT = 5.0
NOW = "2026-12-23T12:00:00Z"


def T(key, **kw):
    """A text of step 4, filled in."""
    out = TEXTS[key]
    for k, v in kw.items():
        out = out.replace("{%s}" % k, str(v))
    return out


def fixed(key):
    """The part of a text before its first placeholder."""
    return TEXTS[key].split("{")[0].strip()


def eventually(check, what, timeout=WAIT, every=0.15):
    """Waits until check() gives a true value and returns it; fails with what and the last error."""
    end = time.time() + timeout
    last = None
    while True:
        try:
            value = check()
            if value:
                return value
            last = value
        except (AssertionError, macax.AXError, OSError, KeyError, IndexError, TypeError, ValueError) as e:
            last = repr(e)
        if time.time() > end:
            raise AssertionError(f"{what}: not so after {timeout} s (last: {last})")
        time.sleep(every)


def bundle():
    path = os.environ.get("APP_BUNDLE")
    if not path:
        raise RuntimeError("APP_BUNDLE is not set")
    p = Path(path)
    if not p.is_absolute():
        p = HERE.parent / p
    return p.resolve()


class UI:
    """The test folder and the running app of one scenario."""

    def __init__(self, world):
        self.w = world
        self.root = world.root
        self.home = self.root / "home"
        for name in ("Downloads", "Documents", "Desktop", "Applications"):
            (self.home / name).mkdir(parents=True, exist_ok=True)
        self.test = {}
        self.app = None
        self.do_id = 0
        self.extra = []          # things to stop after the scenario

    # ---------- the test folder ----------
    def path(self, rel):
        """A path below the test folder; 'home/x' or a disk name."""
        return self.root / rel

    def write(self, rel, data=None, size=None):
        return self.w.write(rel, data, size)

    def mkdir(self, *rels):
        self.w.mkdir(*rels)

    def disk(self, name, fs="APFS", size=60, listed=True, **fields):
        """A mounted disk image inside the test folder, told to the app as an external disk."""
        self.w.disk(name, fs, size)
        if listed:
            entry = {"name": name, "path": str(self.path(name)), "kind": "external", **fields}
            self.settings(disks=self.test.get("disks", []) + [entry])
        return self.path(name)

    def settings(self, **fields):
        """Writes test.json as a whole, by a rename; waits until a running app has read it."""
        for k, v in fields.items():
            if v is None:
                self.test.pop(k, None)
            else:
                self.test[k] = v
        seen = len(self.seen("test"))
        tmp = self.root / "test.json.new"
        tmp.write_text(json.dumps(self.test))
        os.replace(tmp, self.root / "test.json")
        if self.running():
            eventually(lambda: len(self.seen("test")) > seen, "the app read test.json")

    # ---------- seen.jsonl, do.jsonl ----------
    def seen(self, kind=None):
        try:
            text = (self.root / "seen.jsonl").read_text(encoding="utf-8", errors="replace")
        except FileNotFoundError:
            return []
        out = []
        for line in text.splitlines():
            try:
                v = json.loads(line)
            except ValueError:
                continue
            if kind is None or v.get("seen") == kind:
                out.append(v)
        return out

    def wait_seen(self, kind, timeout=WAIT, **match):
        def check():
            hits = [x for x in self.seen(kind) if all(x.get(k) == v for k, v in match.items())]
            return hits[-1] if hits else None
        return eventually(check, f"a seen line {kind} {match}", timeout)

    def send(self, do, timeout=10.0, **fields):
        self.do_id += 1
        ident = str(self.do_id)
        with open(self.root / "do.jsonl", "a", encoding="utf-8") as fh:
            fh.write(json.dumps({"id": ident, "do": do, **fields}) + "\n")

        def answer():
            for x in self.seen():
                if x.get("id") == ident and x.get("seen") in ("done", "error"):
                    return x
        got = eventually(answer, f"the app answers the command {do}", timeout, 0.05)
        assert got["seen"] == "done", f"the app refused {do}: {got}"
        return got

    def state(self):
        return self.send("state")["state"]

    def pane(self, side):
        return self.state()["panes"][side]

    def active(self):
        panes = self.state()["panes"]
        return "right" if panes["right"].get("shown") and panes["right"].get("active") else "left"

    @staticmethod
    def other(side):
        return "right" if side == "left" else "left"

    def wait_state(self, check, what, timeout=WAIT):
        def go():
            st = self.state()
            return st if check(st) else None
        return eventually(go, what, timeout, 0.2)

    def wait_folder(self, side, folder, timeout=WAIT):
        want = os.path.realpath(str(folder))
        return self.wait_state(lambda s: os.path.realpath(s["panes"][side].get("folder", "")) == want,
                               f"the {side} pane shows {want}", timeout)

    def wait_selected(self, side, names, timeout=WAIT):
        want = sorted(names)
        return self.wait_state(lambda s: sorted(s["panes"][side].get("selected", [])) == want,
                               f"the {side} pane has selected {want}", timeout)

    # ---------- the app ----------
    def running(self):
        return self.app is not None and self.app.proc.poll() is None

    def start(self, wait_window=True):
        if self.running():
            return self.app
        if not (self.root / "test.json").exists():
            self.settings()
        self.app = macax.App.launch(bundle(), args=["--test-folder", str(self.root)])
        if wait_window:
            eventually(lambda: self.all(ident="left:list"), "the window with the left pane is shown", 10)
            macax.focus_app(self.app.pid)
            time.sleep(0.3)
        return self.app

    def restart(self):
        self.quit()
        return self.start()

    def quit(self):
        """A normal quit by Cmd-Q; kill when that does not end it."""
        if self.running():
            self.key("cmd+q")
            try:
                self.app.proc.wait(5)
            except Exception:
                self.app.quit()

    def close(self):
        try:
            if self.app is not None:
                self.app.quit()
        finally:
            for stop in self.extra:
                try:
                    stop()
                except Exception:
                    pass
            macax.release_modifiers()

    def ended(self, timeout=WAIT):
        eventually(lambda: self.app.proc.poll() is not None, "Werf ends", timeout)

    def alive(self):
        assert self.running(), f"Werf does not run any more (exit {self.app.proc.poll()})"

    # ---------- finding ----------
    def roots(self):
        el = self.app.el
        out = list(macax.attr(el, "AXWindows") or [])
        for a in ("AXExtrasMenuBar",):
            v = macax.attr(el, a)
            if v is not None:
                out.append(v)
        for child in macax.children(el):
            if macax.role(child) == "AXMenu":
                out.append(child)
        return out

    def walk(self, menus=False):
        roots = self.roots()
        if menus:
            bar = macax.attr(self.app.el, "AXMenuBar")
            if bar is not None:
                roots.append(bar)
        for r in roots:
            yield from macax.nodes(r)

    def all(self, ident=None, text=None, role=None, prefix=None, exact=False, menus=False):
        hits = []
        for n in self.walk(menus):
            if ident is not None and n.ident != ident:
                continue
            if prefix is not None and not n.ident.startswith(prefix):
                continue
            if role is not None and n.role != role:
                continue
            if text is not None:
                if not (text in n.names if exact else any(text.lower() in x.lower() for x in n.names)):
                    continue
            hits.append(n)
        return hits

    def get(self, ident=None, text=None, role=None, timeout=WAIT, **kw):
        return eventually(lambda: self.all(ident, text, role, **kw),
                          f"a control ident={ident} text={text!r} role={role}", timeout)[0]

    def gone(self, ident=None, text=None, timeout=WAIT, **kw):
        eventually(lambda: not self.all(ident, text, **kw), f"ident={ident} text={text!r} is gone", timeout)

    def texts_of(self, node):
        """Every text of an element and what is inside it."""
        el = node.el if isinstance(node, macax.Node) else node
        return [x for n in macax.nodes(el) for x in n.names]

    def screen(self):
        return [x for n in self.walk() for x in n.names]

    def says(self, text, timeout=WAIT):
        """Waits until the text is on screen (part of one element, without regard to case)."""
        try:
            return eventually(lambda: self.all(text=text), f"Werf says {text!r}", timeout)[0]
        except AssertionError as e:
            raise AssertionError(f"{e}; on screen: {self.screen()[:150]}")

    def quiet(self, text, seconds=1.0):
        end = time.time() + seconds
        while time.time() < end:
            assert not self.all(text=text), f"{text!r} is shown"
            time.sleep(0.2)

    # ---------- the lists ----------
    def rows(self, side):
        """Names of the rows of a pane in the order on screen."""
        lst = self.get(ident=f"{side}:list")
        pre = f"{side}:row:"
        found = []
        for n in macax.nodes(lst.el):
            if n.ident.startswith(pre):
                name = n.ident[len(pre):]
                if name not in found:
                    found.append((macax.frame(n.el)[1], name))
        out = []
        for _, name in sorted(found, key=lambda x: x[0]):
            if name not in out:
                out.append(name)
        return out

    def row(self, side, name, timeout=WAIT):
        return self.get(ident=f"{side}:row:{name}", timeout=timeout)

    def wait_rows(self, side, check, what, timeout=WAIT):
        def go():
            names = self.rows(side)
            return (names,) if check(names) else None
        return eventually(go, what, timeout, 0.25)[0]

    def part(self, side, name, ident):
        """The texts of one part of a row: size, changed, created, added, kind, onlineOnly."""
        row = self.row(side, name)
        hits = [n for n in macax.nodes(row.el) if n.ident == ident]
        assert hits, f"row {name} has no part {ident}: {self.texts_of(row)}"
        return " ".join(x for n in hits for x in self.texts_of(n))

    def marked(self, side, name, ident="onlineOnly"):
        row = self.row(side, name)
        return any(n.ident == ident for n in macax.nodes(row.el))

    # ---------- mouse ----------
    def front(self):
        macax.focus_app(self.app.pid)

    def point(self, what, fx=0.5, fy=0.5):
        if isinstance(what, str):
            what = self.get(ident=what)
        el = what.el if isinstance(what, macax.Node) else what
        x, y, w, h = macax.frame(el)
        return x + w * fx, y + h * fy

    def frame(self, what):
        if isinstance(what, str):
            what = self.get(ident=what)
        return macax.frame(what.el if isinstance(what, macax.Node) else what)

    def click(self, what, count=1, mods=(), fx=0.5):
        self.front()
        macax.click_point(self.point(what, fx), count, mods)
        time.sleep(0.2)

    def click_row(self, side, name, mods=(), count=1):
        self.row(side, name)
        x, y, w, h = self.frame(self.row(side, name))
        self.front()
        macax.click_point((x + min(60, w / 3), y + h / 2), count, mods)
        time.sleep(0.2)

    def select(self, side, *names):
        self.click_row(side, names[0])
        for n in names[1:]:
            self.click_row(side, n, mods=("cmd",))
        self.wait_selected(side, names)

    def press(self, what=None, ident=None, text=None):
        """Press a control: by AXPress, else by a click."""
        if what is None:
            what = self.get(ident=ident, text=text)
        self.front()
        if macax.AX.AXUIElementPerformAction(what.el, "AXPress") != 0:
            macax.click(what.el)
        time.sleep(0.2)

    def right_click(self, what, fx=0.5, fy=0.5):
        self.front()
        macax.right_click(self.point(what, fx, fy))
        time.sleep(0.4)

    def context_item(self, what, command=None, text=None, fx=0.2):
        """Right click and give the item of the menu, by identifier context:cmd.x or by its text."""
        self.right_click(what, fx)
        if command:
            return self.get(ident=f"context:{command}")
        return self.get(text=text, role="AXMenuItem", exact=True)

    def pick(self, what, command=None, text=None, fx=0.2):
        item = self.context_item(what, command, text, fx)
        macax.AX.AXUIElementPerformAction(item.el, "AXPress")
        time.sleep(0.4)

    def row_menu(self, side, name, command):
        self.click_row(side, name)
        row = self.row(side, name)
        x, y, w, h = self.frame(row)
        self.right_click(row, fx=min(60, w / 3) / w)
        item = self.get(ident=f"context:{command}")
        macax.AX.AXUIElementPerformAction(item.el, "AXPress")
        time.sleep(0.4)

    def menu(self, command):
        """An item of the menu bar by identifier menu:cmd.x, else by the text of the command."""
        self.front()

        def find():
            return self.all(ident=f"menu:{command}", menus=True) or \
                self.all(text=T(command), role="AXMenuItem", exact=True, menus=True)
        item = eventually(find, f"the menu has {command}")[0]
        macax.AX.AXUIElementPerformAction(item.el, "AXPress")
        time.sleep(0.4)

    def drag(self, start, end):
        self.front()
        macax.drag(start, end)
        time.sleep(0.4)

    # ---------- keyboard ----------
    def key(self, combo, times=1):
        self.front()
        for _ in range(times):
            macax.key(combo)
            time.sleep(0.15)

    def type(self, text):
        self.front()
        macax.type_text(text)
        time.sleep(0.2)

    # ---------- the one bar, going somewhere ----------
    def bar_field(self):
        return self.get(ident="bar.field")

    def bar_open(self):
        return bool(self.all(ident="bar.field"))

    def make_active(self, side):
        if not self.pane(self.other(side)).get("shown") or self.active() == side:
            return
        self.key("tab")
        self.wait_state(lambda s: s["panes"][side].get("active"), f"the {side} pane is active")

    def go(self, side, folder):
        """Show a folder in a pane: the one bar with its path (US-12)."""
        self.make_active(side)
        if os.path.realpath(self.pane(side).get("folder", "")) == os.path.realpath(str(folder)):
            return
        self.key("cmd+shift+g")
        self.bar_field()
        self.key("cmd+a")
        self.type(str(folder))
        time.sleep(0.3)
        self.key("return")
        self.wait_folder(side, folder)
        self.gone(ident="bar.field")

    def show(self, left=None, right=None):
        """Both panes on their folders, the left pane active."""
        self.start()
        if right is not None:
            self.go("right", right)
        if left is not None:
            self.go("left", left)
        self.make_active("left")

    # ---------- time ----------
    def clock(self, seconds=0, base=None):
        """Sets or moves the clock of test.json."""
        now = dt.datetime.fromisoformat((base or self.test.get("now") or NOW).replace("Z", "+00:00"))
        now += dt.timedelta(seconds=seconds)
        self.settings(now=now.strftime("%Y-%m-%dT%H:%M:%SZ"))

    # ---------- files ----------
    def files(self, *tops):
        """What is in the given folders (default: home), with contents."""
        out = {}
        for top in tops or ("home",):
            base = self.path(top)
            for folder, dirs, names in os.walk(base):
                dirs[:] = [d for d in dirs if d not in werf.JUNK and d != werf.TRASH]
                for name in dirs + names:
                    if name in werf.JUNK or name.startswith("._"):
                        continue
                    full = Path(folder) / name
                    rel = os.path.relpath(full, self.root)
                    if full.is_dir() and not full.is_symlink():
                        out[rel] = "dir"
                    elif full.is_symlink():
                        out[rel] = "link:" + os.readlink(full)
                    else:
                        out[rel] = werf.sha(full)
        return out


def kill(pid):
    try:
        os.kill(pid, signal.SIGKILL)
    except OSError:
        pass
