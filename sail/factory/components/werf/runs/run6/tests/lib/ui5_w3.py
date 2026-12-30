"""Helpers for US-37 (a zip opened like a folder): zips made in the test folder, and what the screen shows."""
import datetime as dt
import os
import stat
import struct
import subprocess
import time
import warnings
import zipfile
from pathlib import Path

import macax
import Quartz
import werf
from ui import T, eventually

PNG_WHEN = (2026, 12, 20, 11, 17, 0)


def mtime_of(when):
    """A zip holds the time on the clock of this Mac."""
    return time.mktime(dt.datetime(*when).timetuple())


def make_zip(path, entries, when=PNG_WHEN):
    """entries: [(name, data or None for a folder)] or (name, data, {"when":, "mode":, "link":})."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    with warnings.catch_warnings():
        warnings.simplefilter("ignore")  # two items with one name (AC18)
        with zipfile.ZipFile(path, "w") as z:
            for entry in entries:
                name, data = entry[0], entry[1]
                more = entry[2] if len(entry) > 2 else {}
                info = zipfile.ZipInfo(name, more.get("when", when))
                if data is None:
                    info.external_attr = (0o40755 << 16) | 0x10
                    z.writestr(info, b"")
                    continue
                mode = more.get("mode", 0o644)
                kind = stat.S_IFLNK if more.get("link") else stat.S_IFREG
                info.external_attr = (kind | mode) << 16
                info.create_system = 3
                info.compress_type = zipfile.ZIP_DEFLATED
                z.writestr(info, data if isinstance(data, bytes) else data.encode())
    return path


def big_zip(path, name, size):
    """One entry of zeros, written in pieces."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    info = zipfile.ZipInfo(name, PNG_WHEN)
    info.compress_type = zipfile.ZIP_DEFLATED
    info.external_attr = 0o100644 << 16
    info.file_size = size
    block = bytes(1 << 20)
    with zipfile.ZipFile(path, "w") as z:
        with z.open(info, "w", force_zip64=size > 2 ** 31 - 1) as fh:
            left = size
            while left:
                n = min(left, len(block))
                fh.write(block[:n])
                left -= n
    return path


def lying_zip(path, name, real, said):
    """A zip that says `said` bytes for an item that unpacks to `real` bytes."""
    make_zip(path, [(name, bytes(real))])
    raw = Path(path).read_bytes()
    old, new = struct.pack("<I", real), struct.pack("<I", said)
    assert raw.count(old) == 2, f"the size stands {raw.count(old)} times in the zip"
    Path(path).write_bytes(raw.replace(old, new))


def cp437_zip(path):
    """The name café.txt in code page 437, without the flag that says UTF-8."""
    make_zip(path, [("cafX.txt", "from an old program")])
    raw = Path(path).read_bytes()
    assert raw.count(b"cafX.txt") == 2
    Path(path).write_bytes(raw.replace(b"cafX.txt", b"caf\x82.txt"))


# ---------------------------------------------------------------- the pane in a zip
def pane_zip(x, side="left"):
    return x.pane(side).get("zip")


def same(a, b):
    return os.path.realpath(str(a)) == os.path.realpath(str(b))


def wait_in_zip(x, zip_path, side="left", sub="", timeout=8.0):
    def check(s):
        p = s["panes"][side]
        folder = (p.get("folder") or "").rstrip("/")
        return bool(p.get("zip")) and same(p["zip"], zip_path) and \
            (folder.endswith("/" + sub) if sub else folder.endswith(Path(zip_path).name))
    x.wait_state(check, f"the {side} pane shows {sub or 'the top'} of {Path(zip_path).name}", timeout)


def wait_out_of_zip(x, folder, side="left", timeout=8.0):
    x.wait_state(lambda s: not s["panes"][side].get("zip") and same(s["panes"][side].get("folder", ""), folder),
                 f"the {side} pane shows {folder}, not a zip", timeout)


def wait_rows(x, names, side="left", timeout=8.0):
    x.wait_rows(side, lambda r: sorted(r) == sorted(names), f"the rows {sorted(names)}", timeout)


def open_row(x, name, side="left"):
    """Selects a row and opens it with Cmd-Down."""
    x.make_active(side)
    x.click_row(side, name)
    x.wait_selected(side, [name])
    x.key("cmd+down")


def setup(context, entries=None, zip_name="Photos.zip", when=PNG_WHEN, build=None, folder=None):
    """home/work holds the zip, the right pane shows home/out. Sets context.zip, .work, .out, .zip_sha."""
    x = context.ui
    work = x.path("home/work") if folder is None else folder
    work.mkdir(parents=True, exist_ok=True)
    out = x.path("home/out")
    out.mkdir(parents=True, exist_ok=True)
    path = work / zip_name
    if build:
        build(path)
    else:
        make_zip(path, entries, when)
    context.zip, context.work, context.out = path, work, out
    context.zip_sha = werf.sha(path)
    x.show(left=work, right=out)
    x.row("left", zip_name)
    return path


def open_inside(context, names=None):
    x = context.ui
    open_row(x, context.zip.name)
    wait_in_zip(x, context.zip)
    if names is not None:
        wait_rows(x, names)


def unchanged_zip(context):
    assert context.zip.is_file() and werf.sha(context.zip) == context.zip_sha, "the zip changed"


def unzip_row(context, side="left"):
    """"Unzip" of the right-click menu on the zip."""
    context.ui.row_menu(side, context.zip.name, "cmd.unzip")


def everything(folder):
    """Every name below a folder, hidden ones too, without the files of macOS."""
    out = []
    for base, dirs, names in os.walk(folder):
        out += [os.path.relpath(os.path.join(base, n), folder) for n in dirs + names if n != ".DS_Store"]
    return sorted(out)


def says_and_leaves(x, text, timeout=8.0):
    """Waits for a message, then dismisses it, so that the next one is seen as new."""
    x.says(text, timeout)
    x.key("escape")
    x.gone(text=text, timeout=12.0)


# ---------------------------------------------------------------- a drag with Cmd held
def cmd_drag(x, start, end):
    x.front()

    def mouse(kind, point):
        ev = Quartz.CGEventCreateMouseEvent(None, kind, point, Quartz.kCGMouseButtonLeft)
        Quartz.CGEventSetFlags(ev, Quartz.kCGEventFlagMaskCommand)
        Quartz.CGEventPost(Quartz.kCGHIDEventTap, ev)

    def cmd(down):
        ev = Quartz.CGEventCreateKeyboardEvent(None, 55, down)
        Quartz.CGEventSetFlags(ev, Quartz.kCGEventFlagMaskCommand if down else 0)
        Quartz.CGEventPost(Quartz.kCGHIDEventTap, ev)

    mouse(Quartz.kCGEventMouseMoved, start)
    time.sleep(0.2)
    cmd(True)
    try:
        mouse(Quartz.kCGEventLeftMouseDown, start)
        time.sleep(0.4)
        for i in range(1, 21):
            mouse(Quartz.kCGEventLeftMouseDragged,
                  (start[0] + (end[0] - start[0]) * i / 20, start[1] + (end[1] - start[1]) * i / 20))
            time.sleep(0.03)
        time.sleep(0.4)
        mouse(Quartz.kCGEventLeftMouseUp, end)
    finally:
        cmd(False)
        macax.release_modifiers()
    time.sleep(0.6)


def row_point(x, side, name):
    fx, fy, w, h = x.frame(x.row(side, name))
    return fx + min(60, w / 3), fy + h / 2


def below_rows(x, side):
    """A point of the empty space of a list, under its rows."""
    fx, fy, w, h = x.frame(x.get(ident=f"{side}:list"))
    return fx + w / 2, fy + h * 0.75


def xattr(path, name="com.apple.quarantine"):
    r = subprocess.run(["xattr", "-p", name, str(path)], capture_output=True, text=True)
    return r.stdout.strip() if r.returncode == 0 else None


def dialog_texts(x):
    return " ".join(t for n in x.all(ident="dialog") for t in x.texts_of(n))
