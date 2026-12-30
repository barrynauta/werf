"""Screen helpers for views, groups and the sidebar (US-28 to US-30)."""
import os
import struct
import time
import zlib

import macax
from ui import eventually

# phase 3 texts of step 4 (specs/ux/texts.json); lib/texts.json holds those of phases 1 and 2
NOT_COLUMNS = "Columns cannot be arranged. Pick icons or list."
COMFORTABLE = "Comfortable"
TAB_LOOK = "Look"
ONE_WAITS = "1 waiting"


def png(colour=(30, 90, 200), size=16):
    def chunk(k, d):
        return struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
    raw = b"".join(b"\x00" + bytes(colour) * size for _ in range(size))
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))


def pane(x, side="left"):
    return x.pane(side)


def wait_view(x, side, view, timeout=5.0):
    x.wait_state(lambda s: s["panes"][side].get("view") == view, f"the {side} pane shows {view}", timeout)


def set_view(x, view, side="left"):
    x.make_active(side)
    x.press(x.get(ident=f"{side}:view:{view}"))
    wait_view(x, side, view)


def on(x, side, view):
    """The view control of the active pane marks this view."""
    node = x.get(ident=f"{side}:view:{view}")
    return "on" in [n.lower() for n in x.texts_of(node)] or str(macax.attr(node.el, "AXValue")) in ("1", "on")


def open_folder(x, folder, side="left"):
    if not x.running():
        x.start()
    x.go(side, folder)


def items(x, side="left"):
    """{name: node} of the icons of a pane."""
    pre = f"{side}:item:"
    return {n.ident[len(pre):]: n for n in x.all(prefix=pre)}


def item(x, name, side="left"):
    return x.get(ident=f"{side}:item:{name}")


def column_items(x, side="left"):
    """[(column, name, node)]"""
    out = []
    for n in x.all(prefix=f"{side}:column:"):
        parts = n.ident.split(":", 4)
        if len(parts) == 5 and parts[2].isdigit() and parts[3] == "item":
            out.append((int(parts[2]), parts[4], n))
    return out


def column_item(x, name, side="left", timeout=5.0):
    return eventually(lambda: [(c, node) for c, n, node in column_items(x, side) if n == name],
                      f"{name} in a column", timeout)[0]


def click_node(x, node, mods=()):
    a, b, w, h = x.frame(node)
    x.front()
    macax.click_point((a + min(40, w / 2), b + h / 2), 1, mods)
    time.sleep(0.3)


def click_column(x, name, side="left"):
    click_node(x, column_item(x, name, side)[1])
    eventually(lambda: name in x.pane(side).get("selected", []), f"{name} is selected")


def folders_open(x, side="left"):
    return [os.path.basename(p.rstrip("/")) for p in x.pane(side).get("columnsOpen", [])]


def walk_columns(x, names, side="left"):
    """Click one after the other in the columns."""
    for n in names:
        click_column(x, n, side)


def order(x, side, view):
    """Names in the order on screen: rows of a list, icons row by row, the first column."""
    if view == "list":
        return x.rows(side)
    if view == "icons":
        found = [(round(x.frame(n)[1]), x.frame(n)[0], name) for name, n in items(x, side).items()]
    else:
        col = column_items(x, side)
        first = min(c for c, _, _ in col)
        found = [(round(x.frame(n)[1]), 0, name) for c, name, n in col if c == first]
    out = []
    for _, _, name in sorted(found):
        if name not in out:
            out.append(name)
    return out


def groups(x, side="left"):
    """[(title, [names])] from the state."""
    out = []
    for g in x.pane(side).get("groups") or []:
        if isinstance(g, dict):
            title = g.get("title") or g.get("name")
            names = g.get("names") or g.get("items") or []
        else:
            title, names = g[0], g[1]
        out.append((title, [n if isinstance(n, str) else n.get("name") for n in names]))
    return out


def arrange(x, by, side="left"):
    """by: none, kind, date, size, tag: the Arrange button and its menu."""
    x.make_active(side)
    x.press(x.get(ident=f"{side}:arrange"))

    def find():
        return [n for n in x.all(ident=f"arrange.{by}", menus=False) if n.role == "AXMenuItem"] or \
            [n for n in x.all(ident=f"arrange.{by}", menus=True) if n.role == "AXMenuItem"]
    node = eventually(find, f"the menu of Arrange has {by}")[0]
    macax.AX.AXUIElementPerformAction(node.el, "AXPress")
    time.sleep(0.4)
    if x.all(role="AXMenu"):
        x.key("escape")
    x.wait_state(lambda s: (s["panes"][side].get("group") or "none") == by, f"arranged by {by}", 10)


def section_title(x, section):
    return x.get(ident=f"sidebar:{section}:title")


def folded_mark(x, section):
    text = " ".join(x.texts_of(section_title(x, section))).lower()
    return "open" not in text


def is_folded(x, section):
    return section in (x.state().get("folded") or [])


def section_entries(x, section):
    pre = f"sidebar:{section}:"
    return [n for n in x.all(prefix=pre) if n.ident[len(pre):].isdigit()]


def fold(x, section, want=True):
    if is_folded(x, section) != want:
        x.click(section_title(x, section))
    eventually(lambda: is_folded(x, section) == want, f"{section} folded={want}")
