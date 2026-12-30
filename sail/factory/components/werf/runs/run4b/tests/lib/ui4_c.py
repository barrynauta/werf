"""Screen helpers for US-31 (tags) and US-34 (workspaces). Identifiers of ARCHITECTURE 5.9."""
import json
import os
import plistlib
import subprocess
import time

import macax
from ui import T, eventually
from uisteps import side_item, side_items

TAGS = "com.apple.metadata:_kMDItemUserTags"
NAME = "Boat shed"


def real(p):
    return os.path.realpath(str(p))


# ---------------------------------------------------------------- tags on disk (as Finder writes them)
def set_tags(path, *tags):
    """tags: "Red\\n6" is a name with Finder's colour number."""
    data = plistlib.dumps(list(tags), fmt=plistlib.FMT_BINARY)
    subprocess.run(["xattr", "-wx", TAGS, data.hex(), str(path)], check=True)


def tags(path):
    got = subprocess.run(["xattr", "-px", TAGS, str(path)], capture_output=True, text=True)
    if got.returncode != 0:
        return []
    return sorted(t.split("\n")[0] for t in plistlib.loads(bytes.fromhex("".join(got.stdout.split()))))


def wait_tags(path, want, timeout=5.0):
    eventually(lambda: tags(path) == sorted(want), f"{os.path.basename(str(path))} has the tags {want}, has "
               f"{tags(path)}", timeout)


def open_tags(x, side, name):
    """The tags menu of the selection, by a right click on a selected row."""
    row = x.row(side, name)
    fx, fy, w, h = x.frame(row)
    x.right_click(row, fx=min(60, w / 3) / w)
    item = x.get(ident="context:cmd.tags")
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")
    x.get(ident="tags.new")


def close_tags(x):
    if x.all(ident="tags.new"):
        x.press(x.get(ident="common.close"))
    x.gone(ident="tags.new")


# ---------------------------------------------------------------- menus with a submenu
def submenu_press(x, parent, ident):
    """Press the item `ident` below the menu bar item `parent` (menu:cmd.columns, col.tags)."""
    x.front()

    def find():
        for top in x.all(ident=parent, menus=True):
            hits = [n for n in macax.nodes(top.el) if n.ident == ident]
            if hits:
                return hits[0]
    item = eventually(find, f"{parent} has {ident}")
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")
    time.sleep(0.5)


# ---------------------------------------------------------------- workspaces
def entries(x):
    return json.loads(x.path("config/workspaces.json").read_text())["entries"]


def saved(x, check, what, timeout=5.0):
    return eventually(lambda: check(entries(x)) and entries(x), f"workspaces.json: {what}", timeout)


def ws_node(x, name=NAME):
    return side_item(x, "workspaces", name)


def ws_names(x):
    return [text for _, text, _ in side_items(x, "workspaces")]


def ws_click(x, name=NAME):
    x.click(ws_node(x, name))


def ws_menu(x, command, name=NAME):
    x.pick(ws_node(x, name), command=command, fx=0.5)


def ws_save(x, left, right, name=NAME):
    """Both panes on their folders, then "Save as Workspace" from the menu bar."""
    x.show(left=left, right=right)
    x.menu("cmd.saveWorkspace")
    x.get(ident="ws.name")
    x.type(name)
    x.key("return")
    x.gone(ident="ws.name")
    ws_node(x, name)
    saved(x, lambda es: any(e.get("name") == name for e in es), f"{name} is saved")


def ws_pin(x, *names, side="left", ws=NAME):
    before = len(next(e for e in entries(x) if e["name"] == ws).get("items") or [])
    x.select(side, *names)
    ws_menu(x, "cmd.pinSelected", ws)
    saved(x, lambda es: len(next(e for e in es if e["name"] == ws).get("items") or []) == before + len(names),
          f"{names} pinned")


def ws_add_url(x, url, ws=NAME):
    ws_menu(x, "cmd.addUrl", ws)
    x.get(ident="ws.url")
    x.click(x.get(ident="ws.url"))
    x.key("cmd+a")
    x.type(url)
    x.press(x.get(ident="ws.add"))


def ws_items(x, name=NAME):
    """[(text, node)] of the pinned items in view under a workspace."""
    node = ws_node(x, name)
    pre = node.ident + ":item:"
    found = {}
    for n in x.all(prefix=pre):
        tail = n.ident[len(pre):]
        if tail.isdigit():
            found.setdefault(int(tail), (" ".join(x.texts_of(n)), n))
    return [found[k] for k in sorted(found)]


def unfold(x, name=NAME):
    node = ws_node(x, name)
    if not ws_items(x, name):
        x.press(x.get(ident=node.ident + ":fold"))


def ws_item(x, text, name=NAME):
    unfold(x, name)
    return eventually(lambda: [n for t, n in ws_items(x, name) if text in t], f"a pinned item {text}")[0]


def item_menu(x, text, command, name=NAME):
    x.pick(ws_item(x, text, name), command=command, fx=0.5)


def side_click(x, node):
    x.click(node)


def launched(x):
    """What Werf opened, started or gave to the browser."""
    return [s for s in x.seen() if s.get("seen") in ("opened", "started", "openedUrl")]


def focus_ident(x):
    el = macax.attr(x.app.el, "AXFocusedUIElement")
    return macax.Node(el).ident if el is not None else ""


def focus_chain(x):
    el = macax.attr(x.app.el, "AXFocusedUIElement")
    out = []
    for _ in range(12):
        if el is None:
            break
        n = macax.Node(el)
        out.append((n.ident, n.role, n.names[:1]))
        el = macax.attr(el, "AXParent")
    return out


def in_sidebar(x):
    return any(i.startswith("sidebar") for i, _, _ in focus_chain(x))


def make_app(x, rel="home/Applications/Tool.app"):
    x.write(f"{rel}/Contents/Info.plist", plistlib.dumps(
        {"CFBundleExecutable": "tool", "CFBundleIdentifier": "be.example.tool", "CFBundlePackageType": "APPL"}))
    x.write(f"{rel}/Contents/MacOS/tool", "#!/bin/sh\nexit 0\n")
    os.chmod(x.path(f"{rel}/Contents/MacOS/tool"), 0o755)
    return x.path(rel)


__all__ = [n for n in dir() if not n.startswith("__")]
