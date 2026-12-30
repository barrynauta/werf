"""Fixtures and helpers for the preview scenarios (US-24, US-25; writer A of run 4)."""
import http.server
import os
import random
import struct
import subprocess
import threading
import time
import zipfile
import zlib
from pathlib import Path

import macax
from ui import T, eventually

FIXTURES = Path(__file__).resolve().parent.parent / "support" / "fixtures"


def png(width=64, height=48, seed=1, noise=False):
    """A real PNG; noise=True does not compress, so the size is about width*height*3."""
    rnd = random.Random(seed)
    if noise:
        rows = b"".join(b"\x00" + rnd.randbytes(width * 3) for _ in range(height))
    else:
        colour = bytes(rnd.randrange(256) for _ in range(3))
        rows = (b"\x00" + colour * width) * height

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(rows, 0 if noise else 6)) + chunk(b"IEND", b""))


def counting_server(context):
    hits = []  # one per connection, whatever is asked on it

    class Server(http.server.ThreadingHTTPServer):
        def get_request(self):
            got = super().get_request()
            hits.append(got[1])
            return got

    class Handler(http.server.BaseHTTPRequestHandler):
        timeout = 2

        def do_GET(self):
            self.send_response(404)
            self.end_headers()

        def log_message(self, *a):
            pass

    server = Server(("127.0.0.1", 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    context.ui.extra.append(server.shutdown)
    context.hits = hits
    return f"http://127.0.0.1:{server.server_port}"


def docx(path, url):
    """A small Word file whose picture is linked from url."""
    ns = 'xmlns="http://schemas.openxmlformats.org/package/2006/relationships"'
    rel = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
    with zipfile.ZipFile(path, "w") as z:
        z.writestr("[Content_Types].xml",
                   '<?xml version="1.0"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
                   '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
                   '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.'
                   'wordprocessingml.document.main+xml"/></Types>')
        z.writestr("_rels/.rels", f'<?xml version="1.0"?><Relationships {ns}><Relationship Id="r1" '
                                  f'Type="{rel}/officeDocument" Target="word/document.xml"/></Relationships>')
        z.writestr("word/_rels/document.xml.rels",
                   f'<?xml version="1.0"?><Relationships {ns}><Relationship Id="img1" Type="{rel}/image" '
                   f'Target="{url}" TargetMode="External"/></Relationships>')
        z.writestr("word/document.xml",
                   '<?xml version="1.0"?><w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/'
                   '2006/main" xmlns:r="' + rel + '" xmlns:v="urn:schemas-microsoft-com:vml"><w:body>'
                   '<w:p><w:r><w:t>Word words here</w:t></w:r></w:p>'
                   '<w:p><w:r><w:pict><v:shape style="width:100pt;height:80pt"><v:imagedata r:id="img1"/></v:shape>'
                   '</w:pict></w:r></w:p></w:body></w:document>')


# ---------------------------------------------------------------- the preview
def pv(x):
    return x.state().get("preview") or {}


def ql(x):
    return x.state().get("quickLook")


def open_area(x):
    x.start()
    if not pv(x).get("area"):
        x.key("cmd+shift+p")
    eventually(lambda: pv(x).get("area"), "the preview area is open")
    x.get(ident="preview")


def button_on(x):
    """'on' or 'off' as the toolbar button says it."""
    names = x.get(ident="toolbar:tool.preview").names
    hits = [n for n in names if n in ("on", "off")]
    assert hits, names
    return hits[0]


def wait_pv(x, name, timeout=5.0, get=pv):
    def check():
        p = get(x)
        return p if p and str(p.get("path") or "").endswith("/" + name) else None
    return eventually(check, f"the preview shows {name}", timeout, 0.15)


def item(x, name, side="left", mods=()):
    """Click a file in a pane, in the list (row) or as an icon (a folder of pictures shows as icons)."""
    def find():
        return x.all(ident=f"{side}:row:{name}") or x.all(ident=f"{side}:item:{name}")
    node = eventually(find, f"{name} in the {side} pane")[0]
    if node.ident.startswith(f"{side}:row:"):
        x.click_row(side, name, mods=mods)
    else:
        x.click(node, mods=mods)


def pick(x, name, side="left"):
    item(x, name, side)
    return wait_pv(x, name)


def folder(context, files, open_preview=True):
    """home/pv with these files (name: bytes or str), shown in the left pane, the preview open."""
    x = context.ui
    x.mkdir("home/pv")
    for name, data in files.items():
        x.write(f"home/pv/{name}", data)
    x.show(left=x.path("home/pv"))
    if open_preview:
        open_area(x)
    if files:
        eventually(lambda: x.all(prefix="left:row:") or x.all(prefix="left:item:"), "the folder is listed", 10)


def downloads(x):
    return [l for l in x.seen() if l.get("seen") == "download"]


def times(x, what):
    return [l["ms"] for l in x.seen("time") if l.get("what") == what]


def hold_down(seconds):
    """The down arrow held, with the repeats that the keyboard sends."""
    q = macax.Quartz
    end = time.time() + seconds
    repeat = 0
    while time.time() < end:
        ev = q.CGEventCreateKeyboardEvent(None, macax.KEYCODES["down"], True)
        q.CGEventSetFlags(ev, 0)
        q.CGEventSetIntegerValueField(ev, q.kCGKeyboardEventAutorepeat, repeat)
        q.CGEventPost(q.kCGHIDEventTap, ev)
        time.sleep(0.4 if not repeat else 0.035)
        repeat = 1
    ev = q.CGEventCreateKeyboardEvent(None, macax.KEYCODES["down"], False)
    q.CGEventSetFlags(ev, 0)
    q.CGEventPost(q.kCGHIDEventTap, ev)


def click_text(x, ident, text):
    """Clicks the middle of a piece of text inside a text area."""
    node = x.get(ident=ident)
    for n in macax.nodes(node.el):
        value = macax.attr(n.el, "AXValue")
        if isinstance(value, str) and text in value:
            start = len(value[:value.index(text)].encode("utf-16-le")) // 2
            AX = macax.AX
            rng = AX.AXValueCreate(AX.kAXValueCFRangeType, (start, len(text)))
            err, box = AX.AXUIElementCopyParameterizedAttributeValue(n.el, "AXBoundsForRange", rng, None)
            if err == 0:
                r = AX.AXValueGetValue(box, AX.kAXValueCGRectType, None)[1]
                x.front()
                macax.click_point((r.origin.x + r.size.width / 2, r.origin.y + r.size.height / 2))
                time.sleep(0.3)
                return
            if n.role == "AXLink":
                x.click(n)
                return
    raise AssertionError(f"no text {text!r} to click in {ident}: {x.texts_of(node)}")


def pasteboard():
    return subprocess.run(["pbpaste"], capture_output=True, text=True, env={**os.environ, "LANG": "en_US.UTF-8"}).stdout
