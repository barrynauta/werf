"""Screen helpers of writer E, run 4: preview, views, workspaces, counting server, scrolling."""
import json
import os
import struct
import threading
import time
import zlib
import socketserver
import http.server

import macax
from ui import T, eventually

# texts of phase 3 (ux/texts.json), not in lib/texts.json
NOT_YOURS = "You did not add this to {name}"
OPEN_THESE = "Open"
OPEN_ALL = "Open All"
NO_TRASH_PART = "has no Trash. Nothing has changed."
NEWER_PART = "is from a newer Werf"
CHANGED_ROW = "changed, will be skipped"
MISSING = "missing"
NOW = "2026-12-23T12:00:00Z"


def png(path, width=64, height=64, noise=False, colour=(30, 120, 200)):
    """Writes a PNG; with noise it does not compress, so the size is about width*height*3."""
    path.parent.mkdir(parents=True, exist_ok=True)
    if noise:
        raw = b"".join(b"\0" + os.urandom(width * 3) for _ in range(height))
    else:
        raw = (b"\0" + bytes(colour) * width) * height

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    data = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 1)) + chunk(b"IEND", b""))
    path.write_bytes(data)
    return data


class CountingServer:
    """Listens on 127.0.0.1 and counts every connection that is made."""

    def __init__(self, x):
        self.count = 0
        outer = self

        class Server(socketserver.ThreadingTCPServer):
            daemon_threads = True

            def get_request(self):
                got = super().get_request()
                outer.count += 1
                return got

        class Handler(http.server.BaseHTTPRequestHandler):
            timeout = 2

            def do_GET(self):
                self.send_response(404)
                self.end_headers()

            def log_message(self, *a):
                pass
        self.server = Server(("127.0.0.1", 0), Handler)
        self.url = f"http://127.0.0.1:{self.server.server_address[1]}"
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        x.extra.append(self.stop)

    def stop(self):
        self.server.shutdown()
        self.server.server_close()


def preview(x):
    return x.state().get("preview") or {}


def open_preview(x):
    if not preview(x).get("area"):
        x.key("cmd+shift+p")
    eventually(lambda: preview(x).get("area"), "the preview area is open")


def view_of(x, side="left"):
    return x.pane(side).get("view")


def set_view(x, view, side="left"):
    x.make_active(side)
    if view_of(x, side) != view:
        x.press(x.get(ident=f"{side}:view:{view}"))
    eventually(lambda: view_of(x, side) == view, f"the {side} pane shows {view}", 10)
    time.sleep(0.4)


def item_nodes(x, side, name):
    """The item `name` in whatever view the pane is in."""
    out = x.all(ident=f"{side}:row:{name}") or x.all(ident=f"{side}:item:{name}")
    if out:
        return out
    return [n for n in x.all(prefix=f"{side}:column:") if n.ident.endswith(f":item:{name}")]


def item(x, side, name, timeout=8):
    return eventually(lambda: item_nodes(x, side, name), f"the item {name} in the {side} pane", timeout)[0]


def click_item(x, side, name, count=1):
    node = item(x, side, name)
    fx, fy, w, h = x.frame(node)
    x.front()
    macax.click_point((fx + min(40, w / 2), fy + h / 2), count)
    time.sleep(0.4)


def ghosts(x):
    return x.all(prefix="left:ghost:") + x.all(prefix="right:ghost:")


def focused_in(x, prefix):
    """True when the control with the keyboard, or one above it, has an identifier that starts with prefix."""
    el = macax.attr(x.app.el, "AXFocusedUIElement")
    while el is not None:
        if (macax.attr(el, "AXIdentifier") or "").startswith(prefix):
            return True
        el = macax.attr(el, "AXParent")
    return False


def dialog_text(x):
    nodes = x.all(ident="dialog")
    return " ".join(t for n in nodes for t in x.texts_of(n))


# ---------- workspaces ----------
def entry(ident, **fields):
    return {"id": ident, "changed": NOW, **fields}


def ws_path(x):
    return x.root / "config/workspaces.json"


def write_workspaces(x, entries, version=1):
    path = ws_path(x)
    path.parent.mkdir(parents=True, exist_ok=True)
    os.chmod(path.parent, 0o700)
    tmp = path.with_name("workspaces.json.tmp-suite")
    tmp.write_text(json.dumps({"format": "werf.workspaces", "version": version, "entries": entries}))
    os.chmod(tmp, 0o600)
    os.replace(tmp, path)


def read_workspaces(x):
    return json.loads(ws_path(x).read_text())


def workspace(name, left, items=(), right=None, ident="7d0e0000-0000-4000-8000-000000000001", **more):
    return entry(ident, name=name, left=str(left), right=right and str(right), items=list(items), **more)


def ws_node(x, name, timeout=8):
    def go():
        hits = []
        for n in x.all(prefix="sidebar:workspaces:"):
            parts = n.ident.split(":")
            if len(parts) == 3 and parts[2].isdigit() and any(name in t for t in x.texts_of(n)):
                hits.append(n)
        return hits
    return eventually(go, f"the workspace {name} in the sidebar", timeout)[0]


def ws_item(x, name, n=1):
    node = ws_node(x, name)
    ident = f"{node.ident}:item:{n}"
    if not x.all(ident=ident):
        x.click(x.get(ident=f"{node.ident}:fold"))
    return x.get(ident=ident)


def open_all(x, name):
    node = ws_node(x, name)
    x.pick(node, "cmd.openAll", fx=0.4)


def scroll(point, lines):
    Q = macax.Quartz
    macax.post_mouse(Q.kCGEventMouseMoved, point)
    ev = Q.CGEventCreateScrollWheelEvent(None, Q.kCGScrollEventUnitPixel, 1, lines)
    Q.CGEventPost(Q.kCGHIDEventTap, ev)


def hold_key(x, name, seconds, every=1 / 30):
    """A key held down: one press and then repeats, as the keyboard sends them."""
    Q = macax.Quartz
    x.front()
    code = macax.KEYCODES[name]
    end = time.time() + seconds
    repeat = 0
    try:
        while time.time() < end:
            ev = Q.CGEventCreateKeyboardEvent(None, code, True)
            Q.CGEventSetFlags(ev, 0)
            Q.CGEventSetIntegerValueField(ev, Q.kCGKeyboardEventAutorepeat, repeat)
            Q.CGEventPost(Q.kCGHIDEventTap, ev)
            repeat = 1
            time.sleep(every)
    finally:
        ev = Q.CGEventCreateKeyboardEvent(None, code, False)
        Q.CGEventSetFlags(ev, 0)
        Q.CGEventPost(Q.kCGHIDEventTap, ev)
