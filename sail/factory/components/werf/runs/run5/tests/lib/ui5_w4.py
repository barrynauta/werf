"""Helpers of writer 4 of run 5: zips, the boat's "Zip Here", the queue, drags with a held key."""
import os
import stat
import subprocess
import time
import zipfile
from pathlib import Path

import macax
import ui3
import werf
from ui import T, eventually, fixed

PARTIAL = ".werf-"


def real(p):
    return os.path.realpath(str(p))


def in_folder(x, rel):
    """Names in a folder of the test folder, without what macOS makes."""
    return sorted(n for n in os.listdir(x.path(rel)) if n not in werf.JUNK and n != ".DS_Store")


def no_partial(x, *rels):
    left = [n for rel in rels for n in os.listdir(x.path(rel)) if n.startswith(PARTIAL)]
    assert not left, f"partial files are left: {left}"


def zips_in(x, rel):
    return [n for n in in_folder(x, rel) if n.lower().endswith(".zip")]


def zip_names(path):
    """{name in NFC: bytes} of the files of a zip."""
    import unicodedata
    with zipfile.ZipFile(path) as z:
        return {unicodedata.normalize("NFC", i.filename): z.read(i) for i in z.infolist() if not i.is_dir()}


def wait_zip(x, rel, timeout=10.0):
    """Waits until the zip exists under its own name and can be read."""
    def check():
        with zipfile.ZipFile(x.path(rel)) as z:
            assert z.testzip() is None
        return True
    eventually(check, f"{rel} is there", timeout)
    return x.path(rel)


def big(x, rel, size):
    """A sparse file of any size (no space is used)."""
    p = x.path(rel)
    p.parent.mkdir(parents=True, exist_ok=True)
    with open(p, "wb") as fh:
        fh.truncate(size)
    return p


def zip_menu(x, side, name):
    """Right click on a selected row and pick "Zip"."""
    row = x.row(side, name)
    fx, fy, w, h = x.frame(row)
    x.right_click(row, fx=min(60, w / 3) / w)
    item = x.get(ident="context:cmd.zip")
    assert macax.enabled(item.el), "Zip is grey in the right-click menu"
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")
    time.sleep(0.5)


def boat_zip(x):
    """Launch, then Zip."""
    x.click(x.get(ident="boat.launch"))
    x.press(x.get(ident="boat.zip"))


def on_boat(x, folder, *names):
    """Puts files of a folder on the boat with Cmd-B."""
    before = len(ui3.boat(x)["items"])
    x.go("left", folder)
    x.select("left", *names)
    x.key("cmd+b")
    ui3.wait_boat(x, lambda b: len(b["items"]) == before + len(names), f"{names} are on the boat", 15)


def bar_command(x, text):
    """One bar with ">text"; gives the first line."""
    x.key("cmd+k")
    x.bar_field()
    x.key("cmd+a")
    x.type(">" + text)
    time.sleep(0.5)
    return x.get(ident="bar.line:1")


def queue_row(x):
    return x.get(ident="queue:1")


def queue_text(x):
    return " ".join(x.texts_of(queue_row(x)))


def queue_button(x, key):
    """A button of the queue: by its identifier, else by its text inside the queue."""
    def find():
        hits = x.all(prefix=key)
        if hits:
            return hits[0]
        for node in x.all(ident="queue") + x.all(ident="queue:1"):
            for n in macax.nodes(node.el):
                if n.role == "AXButton" and (T(key) in n.names or any(s.startswith(T(key) + " ") for s in n.names)):
                    return n
    return eventually(find, f"the button {T(key)} in the queue")


def show_queue(x):
    if not x.all(ident="queue"):
        x.menu("cmd.queue")
    return x.get(ident="queue")


def show_moves(x):
    if not x.all(ident="moves"):
        x.key("cmd+alt+z")
    x.get(ident="moves")
    return x.get(ident="moves:1")


def move_button(x, key, name):
    """"Put Back" of the newest entry."""
    def find():
        row = x.get(ident="moves:1")
        for n in macax.nodes(row.el):
            if n.role == "AXButton" and (n.ident.startswith(key) or T(key) in n.names
                                         or any(T(key + ".aria", name=name) == s for s in n.names)):
                return n
        for n in x.all(role="AXButton"):
            if n.ident.startswith(key) or T(key + ".aria", name=name) in n.names or T(key) in n.names:
                return n
    return eventually(find, f"the button {T(key)}")


def drag_with(x, side, name, to, mod):
    """Drag a row to a point while Option or Cmd is held."""
    code, flag = {"option": (58, macax.MODS["alt"]), "cmd": (55, macax.MODS["cmd"])}[mod]
    q = macax.Quartz
    x.row(side, name)
    fx, fy, w, h = x.frame(x.row(side, name))
    start = (fx + min(60, w / 3), fy + h / 2)

    def mouse(kind, point, flags):
        ev = q.CGEventCreateMouseEvent(None, kind, point, q.kCGMouseButtonLeft)
        q.CGEventSetFlags(ev, flags)
        q.CGEventPost(q.kCGHIDEventTap, ev)

    def modifier(down):
        ev = q.CGEventCreateKeyboardEvent(None, code, down)
        q.CGEventSetType(ev, q.kCGEventFlagsChanged)
        q.CGEventSetFlags(ev, flag if down else 0)
        q.CGEventPost(q.kCGHIDEventTap, ev)

    x.front()
    mouse(q.kCGEventMouseMoved, start, 0)
    time.sleep(0.2)
    mouse(q.kCGEventLeftMouseDown, start, 0)
    time.sleep(0.4)
    held = False
    try:
        for i in range(1, 21):
            mouse(q.kCGEventLeftMouseDragged,
                  (start[0] + (to[0] - start[0]) * i / 20, start[1] + (to[1] - start[1]) * i / 20),
                  flag if held else 0)
            time.sleep(0.03)
            if i == 5:
                modifier(True)
                held = True
        mouse(q.kCGEventLeftMouseDragged, (to[0] + 1, to[1]), flag)
        time.sleep(0.6)
    finally:
        mouse(q.kCGEventLeftMouseUp, to, flag if held else 0)
        time.sleep(0.1)
        modifier(False)
        macax.release_modifiers()
    time.sleep(0.5)


def focused(x):
    el = macax.attr(x.app.el, "AXFocusedUIElement")
    return macax.Node(el) if el is not None else None


def focus_path(x):
    """Identifiers of the control with the keyboard and of what holds it."""
    el = macax.attr(x.app.el, "AXFocusedUIElement")
    out = []
    for _ in range(14):
        if el is None:
            break
        ident = macax.attr(el, "AXIdentifier")
        if ident:
            out.append(str(ident))
        el = macax.attr(el, "AXParent")
    return out


def alike(x, root="home/c"):
    """Two folders that look alike: 4 same names, one only left, one only right, one that differs."""
    import shutil
    for n in ("a.txt", "b.txt", "c.txt", "d.txt"):
        x.write(f"{root}/L/{n}", f"same {n}")
    x.mkdir(f"{root}/R")
    for n in ("a.txt", "b.txt", "c.txt", "d.txt"):
        shutil.copy2(x.path(f"{root}/L/{n}"), x.path(f"{root}/R/{n}"))
    x.write(f"{root}/L/left.txt", "only left")
    x.write(f"{root}/R/right.txt", "only right")
    x.write(f"{root}/L/d.txt", "d is longer on the left")
    old = time.time() - 86_400  # the one on the right is older, so Replace is no open choice
    os.utime(x.path(f"{root}/R/d.txt"), (old, old))
    return f"{root}/L", f"{root}/R"


def compare_on(x):
    x.press(x.get(ident="compare.button"))
    x.wait_state(lambda s: (s.get("compare") or {}).get("on") and s["compare"].get("marks"), "the marks are in view")
    eventually(lambda: x.all(prefix="compare.mark:"), "a mark is on the divider")


def make_same_ghosts(x):
    """Make the Same, from the active pane, up to the plan."""
    x.menu("cmd.makeSame")
    x.get(ident="sync.toRight")
    x.key("return")
    x.wait_state(lambda s: s.get("sync"), "the plan of the sync is in view")
    x.get(ident="ghost.go")


def dialog_says(x, part, timeout=8.0):
    def check():
        said = [t for n in x.all(ident="dialog") for t in x.texts_of(n)] or x.screen()
        return said if any(part in t for t in said) else None
    return eventually(check, f"a question that says {part!r}", timeout)


def make_git(x, rel, args_list):
    """Runs git commands in a folder of the test folder, with a home of its own."""
    folder = x.path(rel)
    folder.mkdir(parents=True, exist_ok=True)
    env = {**os.environ, "HOME": str(x.home), "GIT_CONFIG_NOSYSTEM": "1", "GIT_AUTHOR_NAME": "t",
           "GIT_AUTHOR_EMAIL": "t@example.invalid", "GIT_COMMITTER_NAME": "t",
           "GIT_COMMITTER_EMAIL": "t@example.invalid"}
    for args in args_list:
        r = subprocess.run(["git", "-C", str(folder), *args], capture_output=True, text=True, env=env, timeout=30)
        assert r.returncode == 0, f"git {args}: {r.stderr}"


def script(x, rel, body):
    p = x.write(rel, "#!/bin/sh\n" + body + "\n")
    os.chmod(p, 0o755)
    return p


def git_column_on(x):
    """The column Git of the active pane, by the one bar or the menu bar."""
    import ui4_c
    x.front()
    try:
        ui4_c.submenu_press(x, "menu:cmd.columns", "col.git")
    except AssertionError:
        hits = x.all(ident="menu:col.git", menus=True)
        assert hits, "no menu item for the column Git"
        macax.AX.AXUIElementPerformAction(hits[0].el, "AXPress")
        time.sleep(0.5)
