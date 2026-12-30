"""App steps of writer 4, run 5: US-38 (make a zip), corner_run5_ui, corner_review_ui, corner_run5_a11y."""
import email.message
import json
import os
import re
import shutil
import signal
import subprocess
import tempfile
import time
import unicodedata
import zipfile
from pathlib import Path

from behave import use_step_matcher

import macax
import ui3
import ui4_a
import ui4_c
import ui4_e
import ui5_w5 as g5
import ui5_w4 as h
import werf
from ui import T, eventually, fixed
from uisteps import (app_step, clash, copy_running, complete, drag_row, ghost_field, set_field,
                     settings_window, snap, unchanged_files)

use_step_matcher("parse")


def dump(context, why):
    """What is on screen, to reports/w4-dump.txt, when a step of this file fails."""
    try:
        x = context.ui
        path = Path(__file__).resolve().parents[2] / "reports"
        path.mkdir(exist_ok=True)
        with open(path / "w4-dump.txt", "a", encoding="utf-8") as fh:
            fh.write(f"\n### {context.scenario.name} | {why[:300]}\n")
            for n in x.walk():
                if n.ident or n.names:
                    fh.write(f"{n.role} {n.ident} {n.names[:3]}\n")
            el = macax.attr(x.app.el, "AXFocusedUIElement")
            if el is not None:
                f = macax.Node(el)
                fh.write(f"FOCUS {f.role} {f.ident!r} {f.names[:3]}\n")
            fh.write("STATE " + json.dumps(x.state())[:1500] + "\n")
            fh.write("FILES " + str(sorted(x.files("home", "usb"))) + "\n")
    except Exception as e:  # a note must not hide the failure
        pass


def wstep(text):
    def decorate(func):
        def run(context, *a, **kw):
            try:
                return func(context, *a, **kw)
            except Exception as e:
                dump(context, f"{text}: {e!r}")
                raise
        app_step(text)(run)
        return func
    return decorate


def z(x, *rels):
    """Shows home/z in the left pane."""
    x.mkdir("home/z")
    x.show(left=x.path("home/z"))


# ================================================================= US-38
@wstep("the file Plan.pdf is selected")
def a1(context):
    x = context.ui
    x.write("home/z/Plan.pdf", "%PDF-1.4 plan")
    z(x)
    x.select("left", "Plan.pdf")


@wstep('the user picks "Zip" in the right-click menu')
def a1w(context):
    h.zip_menu(context.ui, "left", "Plan.pdf")


@wstep("Plan.zip stands in the same folder and holds the file, and Plan.pdf is still there")
def a1t(context):
    x = context.ui
    p = h.wait_zip(x, "home/z/Plan.zip")
    assert h.zip_names(p) == {"Plan.pdf": b"%PDF-1.4 plan"}, h.zip_names(p)
    assert x.path("home/z/Plan.pdf").read_text() == "%PDF-1.4 plan"
    x.row("left", "Plan.zip")
    h.no_partial(x, "home/z")


@wstep("three items are selected, one of them a folder")
def a2(context):
    x = context.ui
    x.write("home/z/one.txt", "1")
    x.write("home/z/two.txt", "2")
    x.write("home/z/Three/inner.txt", "3")
    z(x)
    x.select("left", "one.txt", "two.txt", "Three")
    context.zip_on = "one.txt"


@wstep('the user picks "Zip"')
def a2w(context):
    x = context.ui
    h.zip_menu(x, "left", context.zip_on)
    context.zip_picked = True


@wstep("Archive.zip with all three stands in the same folder, with its name ready to be changed")
def a2t(context):
    x = context.ui
    p = h.wait_zip(x, "home/z/Archive.zip")
    assert h.zip_names(p) == {"one.txt": b"1", "two.txt": b"2", "Three/inner.txt": b"3"}, h.zip_names(p)
    x.get(text=T("rename.field.aria", name="Archive.zip"))
    el = h.focused(x)
    assert el is not None and el.role == "AXTextField", f"the keyboard is on {el and (el.role, el.names)}"
    assert any("Archive" in n for n in el.names), el.names


@wstep("a zip that Werf made of a folder with files, a program and a name with an accent")
def a3(context):
    x = context.ui
    stamp = time.mktime((2025, 3, 4, 11, 17, 20, 0, 0, -1))
    x.write("home/z/Stuff/a.txt", "alpha")
    x.write("home/z/Stuff/sub/b.txt", "beta")
    x.write("home/z/Stuff/tool.sh", "#!/bin/sh\nexit 0\n")
    x.write("home/z/Stuff/Café crème.txt", "accent")
    os.chmod(x.path("home/z/Stuff/tool.sh"), 0o755)
    for f in x.path("home/z/Stuff").rglob("*"):
        if f.is_file():
            os.utime(f, (stamp, stamp))
    z(x)
    x.select("left", "Stuff")
    h.zip_menu(x, "left", "Stuff")
    context.zip = h.wait_zip(x, "home/z/Stuff.zip")


@wstep("it is unpacked with the program ditto of macOS")
def a3w(context):
    context.out = context.ui.path("unpacked")
    r = subprocess.run(["/usr/bin/ditto", "-x", "-k", str(context.zip), str(context.out)], capture_output=True, text=True)
    assert r.returncode == 0, r.stderr


def tree(base):
    out = {}
    for f in Path(base).rglob("*"):
        if f.is_file() and f.name != ".DS_Store" and not f.name.startswith("._"):
            out[unicodedata.normalize("NFC", str(f.relative_to(base)))] = f
    return out


@wstep("the contents, names, dates and the right to run the program are the same")
def a3t(context):
    src = tree(context.ui.path("home/z/Stuff"))
    base = context.out / "Stuff" if (context.out / "Stuff").is_dir() else context.out
    got = tree(base)
    assert sorted(src) == sorted(got), (sorted(src), sorted(got))
    for name, f in src.items():
        assert f.read_bytes() == got[name].read_bytes(), name
        assert abs(f.stat().st_mtime - got[name].stat().st_mtime) <= 2.0, \
            (name, f.stat().st_mtime, got[name].stat().st_mtime)
    assert os.access(got["tool.sh"], os.X_OK), "tool.sh cannot be run"
    assert not os.access(got["a.txt"], os.X_OK), "a.txt got the right to run"


def two_on_boat(context):
    x = context.ui
    x.write("home/a/one.txt", "1")
    x.write("home/b/two.txt", "2")
    x.mkdir("home/z")
    x.show(left=x.path("home/a"))
    h.on_boat(x, x.path("home/a"), "one.txt")
    h.on_boat(x, x.path("home/b"), "two.txt")


@wstep("files from two folders are on the boat")
def a4(context):
    two_on_boat(context)
    context.ui.go("left", context.ui.path("home/z"))


@wstep('the user picks "Launch" and then "Zip"')
def a4w(context):
    h.boat_zip(context.ui)


@wstep("Archive.zip with all of them stands in the folder of the active pane, and the boat keeps its load")
def a4t(context):
    x = context.ui
    p = h.wait_zip(x, "home/z/Archive.zip")
    assert h.zip_names(p) == {"one.txt": b"1", "two.txt": b"2"}, h.zip_names(p)
    time.sleep(0.7)
    names = sorted(os.path.basename(q) for q in ui3.boat_paths(x))
    assert names == ["one.txt", "two.txt"], names


@wstep("a zip was made")
def a5(context):
    x = context.ui
    x.write("home/z/Plan.pdf", "plan")
    z(x)
    x.select("left", "Plan.pdf")
    h.zip_menu(x, "left", "Plan.pdf")
    h.wait_zip(x, "home/z/Plan.zip")
    x.row("left", "Plan.zip")


@wstep("the zip is gone and the files are still there")
def a5t(context):
    x = context.ui
    eventually(lambda: not x.path("home/z/Plan.zip").exists(), "the zip is gone", 10)
    assert x.path("home/z/Plan.pdf").read_text() == "plan"
    x.wait_rows("left", lambda r: r == ["Plan.pdf"], "the pane shows the file only")


@wstep("a zip of 2 GB is being made")
def a6(context):
    x = context.ui
    h.big(x, "home/z/big.bin", 2_000_000_000)
    x.settings(speed=0)
    z(x)
    x.select("left", "big.bin")
    h.zip_menu(x, "left", "big.bin")
    eventually(lambda: x.all(ident="queue") or x.all(ident="status", text="big") or
               [n for n in os.listdir(x.path("home/z")) if n.startswith(".werf-")], "the zip is running", 10)
    context.zip_dir = "home/z"


@wstep("no zip and no partial file is left")
def a6t(context):
    x = context.ui
    eventually(lambda: not [n for n in os.listdir(x.path("home/z")) if n.startswith(".werf-")],
               "no partial file is left", 10)
    x.settings(speed=None)
    time.sleep(1.5)
    assert not h.zips_in(x, "home/z"), h.in_folder(x, "home/z")
    h.no_partial(x, "home/z")
    assert x.path("home/z/big.bin").stat().st_size == 2_000_000_000


@wstep("items are selected in a pane")
def a7(context):
    x = context.ui
    x.write("home/z/one.txt", "1")
    x.write("home/z/two.txt", "2")
    z(x)
    x.select("left", "one.txt", "two.txt")


@wstep("the user types >zip in the one bar and presses Enter")
def a7w(context):
    x = context.ui
    x.key("cmd+k")
    x.bar_field()
    x.type(">zip")
    time.sleep(0.7)
    x.key("return")


@wstep("the zip is made")
def a7t(context):
    x = context.ui
    p = h.wait_zip(x, "home/z/Archive.zip")
    assert h.zip_names(p) == {"one.txt": b"1", "two.txt": b"2"}, h.zip_names(p)


@wstep("Plan.zip is there already")
def a8(context):
    x = context.ui
    x.write("home/z/Plan.pdf", "new plan")
    with zipfile.ZipFile(x.path("home/z/Plan.zip"), "w") as f:
        f.writestr("old.txt", "old")
    context.old_sha = werf.sha(x.path("home/z/Plan.zip"))


@wstep("the user zips Plan.pdf")
def a8w(context):
    x = context.ui
    z(x)
    x.select("left", "Plan.pdf")
    h.zip_menu(x, "left", "Plan.pdf")


@wstep("the new one is Plan 2.zip, and the first is unchanged")
def a8t(context):
    x = context.ui
    p = h.wait_zip(x, "home/z/Plan 2.zip")
    assert h.zip_names(p) == {"Plan.pdf": b"new plan"}
    assert werf.sha(x.path("home/z/Plan.zip")) == context.old_sha


@wstep("the boat holds two files named notes.txt from two folders")
def a9(context):
    x = context.ui
    x.write("home/a/notes.txt", "from a")
    x.write("home/b/notes.txt", "from b, longer")
    x.mkdir("home/z")
    x.show(left=x.path("home/a"))
    h.on_boat(x, x.path("home/a"), "notes.txt")
    h.on_boat(x, x.path("home/b"), "notes.txt")
    x.go("left", x.path("home/z"))


@wstep("the user zips the load")
def a9w(context):
    h.boat_zip(context.ui)


@wstep("notes.txt and notes 2.txt are in the zip, each with its own contents")
def a9t(context):
    x = context.ui
    p = h.wait_zip(x, "home/z/Archive.zip")
    got = h.zip_names(p)
    assert sorted(got) == ["notes 2.txt", "notes.txt"], sorted(got)
    assert sorted(got.values()) == [b"from a", b"from b, longer"], got


@wstep("the disk gets full while a zip is made")
def a10(context):
    x = context.ui
    x.disk("usb")
    x.write("usb/src/big.bin", os.urandom(3_000_000))
    x.show(left=x.path("usb/src"))
    x.select("left", "big.bin")
    x.settings(fullAfter={"disk": "usb", "bytes": 100_000})


@wstep("the user waits for the end")
def a10w(context):
    x = context.ui
    h.zip_menu(x, "left", "big.bin")


@wstep("Werf says why it stopped, and no partial file is left")
def a10t(context):
    x = context.ui
    eventually(lambda: x.all(ident="status.paused") or x.all(text="is full") or x.all(text="no room"),
               "the zip stops", 10)
    if not (x.all(text="is full") or x.all(text="no room")):
        h.show_queue(x)  # "why" stands in Copies and Moves (queue.pausedFull)
    eventually(lambda: x.all(text="is full") or x.all(text="no room"), "Werf says that the disk is full", 10)
    eventually(lambda: not [n for n in os.listdir(x.path("usb/src")) if n.startswith(".werf-")],
               "no partial file is left", 10)
    assert not h.zips_in(x, "usb/src"), h.in_folder(x, "usb/src")


@wstep("one of the selected files cannot be read")
def a11(context):
    x = context.ui
    x.write("home/z/open.txt", "o")
    x.write("home/z/locked.txt", "l")
    os.chmod(x.path("home/z/locked.txt"), 0)
    x.extra.append(lambda: os.chmod(x.path("home/z/locked.txt"), 0o644))
    z(x)
    x.select("left", "open.txt", "locked.txt")
    context.zip_on = "open.txt"


@wstep("no zip is made, and Werf names the file")
def a11t(context):
    x = context.ui
    x.says(T("zip.unread", name="locked.txt"), 10)
    time.sleep(0.5)
    assert not h.zips_in(x, "home/z"), h.in_folder(x, "home/z")
    h.no_partial(x, "home/z")


@wstep("a selected folder holds a link to a folder outside it")
def a12(context):
    x = context.ui
    x.write("home/outside/secret.txt", "secret")
    x.write("home/z/Box/in.txt", "in")
    os.symlink("../../outside", x.path("home/z/Box/link"))
    z(x)
    x.select("left", "Box")
    context.zip_on = "Box"


@wstep("the link is in the zip as a link, and nothing behind it is")
def a12t(context):
    x = context.ui
    p = h.wait_zip(x, "home/z/Box.zip")
    with zipfile.ZipFile(p) as f:
        infos = {i.filename.rstrip("/"): i for i in f.infolist()}
        assert not [n for n in infos if "secret" in n or "/link/" in n], sorted(infos)
        link = next((i for n, i in infos.items() if n.endswith("link")), None)
        assert link is not None, sorted(infos)
        assert (link.external_attr >> 16) & 0o170000 == 0o120000, f"not a link: {link.external_attr >> 16:o}"
        assert f.read(link) == b"../../outside", f.read(link)


@wstep("one of the files changes while the zip is made")
def a13(context):
    x = context.ui
    x.write("home/z/big.bin", os.urandom(3_000_000))
    x.write("home/z/small.txt", "s")
    x.settings(speed=0)
    z(x)
    x.select("left", "big.bin", "small.txt")
    h.zip_menu(x, "left", "big.bin")
    eventually(lambda: [n for n in os.listdir(x.path("home/z")) if n.startswith(".werf-")] or x.all(ident="queue"),
               "the zip is running", 10)
    time.sleep(0.7)
    with open(x.path("home/z/big.bin"), "ab") as fh:
        fh.write(b"changed")


@wstep("the zip step reaches the end")
def a13w(context):
    context.ui.settings(speed=None)


@wstep("no zip is made, no partial file is left, and Werf names the file that changed")
def a13t(context):
    x = context.ui
    x.says(T("zip.changed", name="big.bin"), 10)
    time.sleep(0.5)
    assert not h.zips_in(x, "home/z"), h.in_folder(x, "home/z")
    h.no_partial(x, "home/z")


@wstep("the boat holds items that Claude put there")
def a14(context):
    context.execute_steps('Given 1 item of the user and 1 item with the mark "Claude" are on the boat')


@wstep("Werf names those items first, and the user can leave them out")
def a14t(context):
    x = context.ui
    x.says(T("boat.check.title.one"), 8)
    ticks = eventually(lambda: x.all(prefix="boat.check:"), "the ticks of the list")
    order = sorted(ticks, key=lambda n: x.frame(n)[1])
    assert order[0].ident == "boat.check:theirs.txt", [n.ident for n in order]
    assert not h.zips_in(x, "home/Documents/B"), "a zip was made before the answer"
    x.click(x.get(ident="boat.check:theirs.txt"))
    x.click(x.get(ident="boat.check.zip"))
    eventually(lambda: h.zips_in(x, "home/Documents/B"), "the zip is made", 10)
    names = h.zips_in(x, "home/Documents/B")
    p = h.wait_zip(x, f"home/Documents/B/{names[0]}")
    assert list(h.zip_names(p)) == ["mine.txt"], h.zip_names(p)


@wstep("one item on the boat is no longer there")
def a15(context):
    x = context.ui
    two_on_boat(context)
    x.go("left", x.path("home/z"))
    os.remove(x.path("home/b/two.txt"))
    time.sleep(1.0)


@wstep("no zip is made before the user has seen which item is missing and picks to go on without it")
def a15t(context):
    x = context.ui
    h.dialog_says(x, T("zip.missing.title.one"))
    h.dialog_says(x, "two.txt")
    time.sleep(1.0)
    assert not h.zips_in(x, "home/z"), h.in_folder(x, "home/z")
    x.press(x.get(ident="zip.missing.go"))
    eventually(lambda: h.zips_in(x, "home/z"), "the zip is made", 10)
    p = h.wait_zip(x, f"home/z/{h.zips_in(x, 'home/z')[0]}")
    assert h.zip_names(p) == {"one.txt": b"1"}, h.zip_names(p)


def online_to_zip(context):
    x = context.ui
    p = x.write("home/cloud/far.bin", size=2_000_000)
    x.settings(cloud=[{"name": "Cloud", "folder": str(x.path("home/cloud")),
                       "onlineOnly": [{"path": str(p), "bytes": 2_000_000}]}])
    x.show(left=x.path("home/cloud"))
    x.select("left", "far.bin")


@wstep("one of the selected files is only online")
def a16(context):
    online_to_zip(context)
    context.zip_on = "far.bin"


@wstep("Werf says how much must be downloaded and asks first; after a no nothing is downloaded and no zip is made")
def a16t(context):
    x = context.ui
    eventually(lambda: [t for t in x.screen() if re.match(r"Download 2([,.]0)? MB first\?", t)],
               "the question names the size", 8)
    assert not ui4_a.downloads(x), ui4_a.downloads(x)
    x.press(x.get(ident="common.cancel"))
    x.gone(ident="zip.download.go")
    time.sleep(1.0)
    assert not ui4_a.downloads(x), ui4_a.downloads(x)
    assert not h.zips_in(x, "home/cloud"), h.in_folder(x, "home/cloud")
    h.no_partial(x, "home/cloud")


@wstep("the question before a zip is open because {why}")
def q1(context, why):
    x = context.ui
    if why == "a file must be downloaded":
        online_to_zip(context)
        h.zip_menu(x, "left", "far.bin")
        x.get(ident="zip.download.go")
        context.zip_dir = "home/cloud"
    elif why == "an item on the boat is gone":
        a15(context)
        h.boat_zip(x)
        x.get(ident="zip.missing.go")
        context.zip_dir = "home/z"
    else:
        raise AssertionError(f"unknown reason {why}")


@wstep("the question is gone, nothing is downloaded and no zip is made")
def q2(context):
    x = context.ui
    x.gone(ident="zip.download.go")
    x.gone(ident="zip.missing.go")
    x.gone(ident="common.cancel")
    time.sleep(1.0)
    assert not ui4_a.downloads(x), ui4_a.downloads(x)
    assert not h.zips_in(x, context.zip_dir), h.in_folder(x, context.zip_dir)


# ================================================================= review: queue and list of moves
THREE = (("f0.bin", 100_000), ("f1.bin", 100_000), ("f2.bin", 100_000))


@wstep("a copy of 3 files to another disk is running and held")
def r1(context):
    copy_running(context, files=THREE, speed=20_000)
    h.show_queue(context.ui)


@wstep("the user presses pause in the queue")
def r1w(context):
    x = context.ui
    x.press(h.queue_button(x, "queue.pause"))


@wstep("the amount copied stays the same, and the button offers to go on")
def r1t(context):
    x = context.ui
    h.queue_button(x, "queue.goOn")
    x.says(T("queue.paused"))
    time.sleep(1.0)
    before = (h.queue_text(x), h.in_folder(x, "usb/in"))
    time.sleep(6.0 - 1.0)
    after = (h.queue_text(x), h.in_folder(x, "usb/in"))
    assert before == after, f"the copy goes on while paused: {before} -> {after}"
    assert not all(x.path(f"usb/in/{n}").exists() for n, _ in THREE)


@wstep("the user presses go on in the queue")
def r1w2(context):
    x = context.ui
    x.press(h.queue_button(x, "queue.goOn"))
    h.queue_button(x, "queue.pause")
    x.settings(speed=None)


@wstep("the 3 files are in the target with the content of their source")
def r1t2(context):
    complete(context)
    h.no_partial(context.ui, "usb/in")


@wstep("a move of 5 files to another disk is running and held after 2 files")
def r2(context):
    files = tuple((f"f{i}.bin", 200_000) for i in range(5))
    x = context.ui
    x.disk("usb")
    x.mkdir("usb/in")
    for n, size in files:
        x.write(f"home/src/{n}", os.urandom(size))
    context.shas = {n: werf.sha(x.path(f"home/src/{n}")) for n, _ in files}
    copy_running(context, files=(), speed=100_000, key="f6")
    eventually(lambda: (x.path("usb/in/f0.bin").exists() and x.path("usb/in/f1.bin").exists()), "2 files are moved",
               15, 0.05)
    x.settings(speed=0)
    time.sleep(0.5)
    h.show_queue(x)


@wstep("the user presses cancel on that run in the queue on screen")
def r2w(context):
    x = context.ui
    x.press(h.queue_button(x, "queue.cancel"))


@wstep("2 files are in the target, 3 are unchanged in their old folder, and no temporary file is left")
def r2t(context):
    x = context.ui
    eventually(lambda: not [n for n in os.listdir(x.path("usb/in")) if n.startswith(".werf-")],
               "no temporary file is left", 10)
    x.settings(speed=None)
    time.sleep(1.5)
    assert h.in_folder(x, "usb/in") == ["f0.bin", "f1.bin"], h.in_folder(x, "usb/in")
    assert h.in_folder(x, "home/src") == ["f2.bin", "f3.bin", "f4.bin"], h.in_folder(x, "home/src")
    for n in ("f2.bin", "f3.bin", "f4.bin"):
        assert werf.sha(x.path(f"home/src/{n}")) == context.shas[n], n
    h.no_partial(x, "usb/in", "home/src")


def moved(context, name="m.txt"):
    x = context.ui
    x.write(f"home/src/{name}", "content")
    x.mkdir("home/dst", "home/elsewhere")
    x.show(left=x.path("home/src"), right=x.path("home/dst"))
    x.select("left", name)
    x.key("f6")
    eventually(lambda: x.path(f"home/dst/{name}").exists() and not x.path(f"home/src/{name}").exists(), "moved")
    x.row("right", name)


@wstep("the app has moved a file, which is still in its new place")
def r3(context):
    moved(context)
    x = context.ui
    x.go("right", x.path("home/elsewhere"))
    x.go("left", x.path("home/elsewhere"))


@wstep("the user clicks on that entry in the list on screen")
def r3w(context):
    x = context.ui
    row = h.show_moves(x)
    x.click(row)


@wstep("the active pane shows the folder of the file, and the file is selected")
def r3t(context):
    x = context.ui
    def check():
        st = x.state()
        side = "right" if st["panes"]["right"].get("active") else "left"
        p = st["panes"][side]
        return os.path.realpath(p["folder"]) == h.real(x.path("home/dst")) and p["selected"] == ["m.txt"]
    eventually(check, "the active pane shows the folder with the file selected")


@wstep("the app has moved a file, which has not changed since")
def r4(context):
    moved(context)
    h.show_moves(context.ui)


@wstep('the user presses "Put Back" on that entry')
def r4w(context):
    x = context.ui
    h.show_moves(x)
    snap(context, "home")
    x.key("down")
    time.sleep(0.4)
    x.press(h.move_button(x, "moves.putBack", "m.txt"))


@wstep("ghost files on screen show the file in its old folder, and nothing on disk has changed")
def r4t(context):
    x = context.ui
    x.get(ident="ghost.go")
    node = eventually(lambda: x.all(ident="left:ghost:m.txt") + x.all(ident="right:ghost:m.txt"), "a ghost file")[0]
    side = node.ident.split(":")[0]
    x.wait_folder(side, x.path("home/src"))
    unchanged_files(context)


@wstep("a move in the list, and {why}")
def r5(context, why):
    moved(context)
    x = context.ui
    if why == "the file was changed after the move":
        x.write("home/dst/m.txt", "content changed after the move")
    elif why == "another file now has the old name":
        x.write("home/src/m.txt", "another file")
    else:
        raise AssertionError(why)
    time.sleep(1.0)
    h.show_moves(x)


@wstep("no file has changed, and a message on screen says why")
def r5t(context):
    x = context.ui
    x.says("m.txt stays where it is")
    said = [t for t in x.screen() if "stays where it is" in t]
    assert any(len(t.split("stays where it is:")[-1].strip(" .")) > 3 for t in said), f"no reason: {said}"
    unchanged_files(context)


@wstep("the app has made moves that stand in its list of recent moves")
def r6(context):
    moved(context)
    x = context.ui
    h.show_moves(x)


@wstep("the user empties the list on screen and restarts Werf")
def r6w(context):
    x = context.ui
    snap(context, "home")
    x.press(x.get(ident="moves.emptyButton"))
    time.sleep(0.6)
    # a question, when there is one
    for ident in ("moves.emptyGo", "common.ok"):
        hits = x.all(ident=ident)
        if hits:
            x.press(hits[0])
            break
    else:
        dialog = x.all(ident="dialog")
        if dialog:
            hits = [n for n in macax.nodes(dialog[0].el) if n.role == "AXButton" and "Empty List" in " ".join(n.names)]
            x.press(hits[0])
    x.says(T("moves.empty"))
    x.restart()


@wstep("the list is empty, and the files are unchanged")
def r6t(context):
    x = context.ui
    x.key("cmd+alt+z")
    x.get(ident="moves")
    x.says(T("moves.empty"))
    assert not x.all(ident="moves:1"), x.texts_of(x.get(ident="moves:1"))
    unchanged_files(context)


# ================================================================= review: keyboard, menus, clash, drag
@wstep("a file and a folder are selected in turn in a pane")
def r7(context):
    x = context.ui
    x.write("home/k/file.txt", "f")
    x.write("home/k/Folder/inside.txt", "i")
    x.show(left=x.path("home/k"))


def line_run(x, command, disabled):
    line = h.bar_command(x, T(command).replace("…", ""))
    said = " ".join(x.texts_of(line))
    if T(command).replace("…", "").lower() not in said.lower():
        disabled.append(f"{command}: the first line is {said!r}")
    elif macax.attr(line.el, "AXEnabled") is False:
        disabled.append(f"{command}: grey")
    x.key("return")
    x.gone(ident="bar.field")


@wstep('the user runs "New Folder", "Rename", "Duplicate", "Copy Path" and "Move to Trash" with the keyboard only')
def r7w(context):
    x = context.ui
    context.disabled, context.done = [], []
    k = x.path("home/k")

    def listing():
        return set(os.listdir(k)) - werf.JUNK - {".DS_Store"}

    def keyboard_select(name):
        x.wait_rows("left", lambda r: name in r, f"{name} is listed")
        x.key("escape")
        for _ in range(len(x.rows("left"))):
            x.key("up")
        for _ in range(len(x.rows("left")) + 1):
            if x.pane("left").get("selected") == [name]:
                return
            x.key("down")
        raise AssertionError(f"the arrows do not select {name}: {x.pane('left').get('selected')}")

    for target, renamed in (("file.txt", "file-r.txt"), ("Folder", "Folder-r")):
        # New Folder
        keyboard_select(target)
        before = listing()
        line_run(x, "cmd.newFolder", context.disabled)
        new = eventually(lambda: listing() - before, "a new folder").pop()
        eventually(lambda: h.focused(x).role == "AXTextField", "the name of the new folder is being typed")
        x.key("return")
        x.gone(text=T("rename.field.aria", name=new))
        context.done.append("new folder")
        # Rename
        keyboard_select(target)
        line_run(x, "cmd.rename", context.disabled)
        x.get(text=T("rename.field.aria", name=target))
        x.key("cmd+a")
        x.type(renamed)
        x.key("return")
        eventually(lambda: (k / renamed).exists() and not (k / target).exists(), f"{target} is renamed")
        # Duplicate
        keyboard_select(renamed)
        before = listing()
        line_run(x, "cmd.duplicate", context.disabled)
        eventually(lambda: listing() - before, f"{renamed} is duplicated", 10)
        # Copy Path
        keyboard_select(renamed)
        subprocess.run(["pbcopy"], input="nothing", text=True)
        line_run(x, "cmd.copyPath", context.disabled)
        eventually(lambda: ui4_a.pasteboard().strip("'").endswith("/home/k/" + renamed),
                   f"the path of {renamed} is on the clipboard")
        # Move to Trash
        keyboard_select(renamed)
        line_run(x, "cmd.trash", context.disabled)
        eventually(lambda: not (k / renamed).exists(), f"{renamed} is in the Trash", 10)
        assert x.path(f"{werf.TRASH}/{renamed}").exists(), "not in the Trash"


@wstep("every line of these actions was enabled, and each action was done")
def r7t(context):
    assert not context.disabled, context.disabled
    assert context.done == ["new folder", "new folder"]


@wstep("a pane shows a folder without an item named as a new folder would be")
def r8(context):
    x = context.ui
    x.write("home/n/a.txt", "a")
    x.show(left=x.path("home/n"))
    x.row("left", "a.txt")


@wstep('the user picks "New Folder" in the menu of the empty space')
def r8w(context):
    x = context.ui
    x.right_click("left:list", 0.5, 0.8)
    item = x.get(ident="context:cmd.newFolder")
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")
    time.sleep(0.5)


@wstep("the name field of the new folder has the keyboard, with the whole name selected")
def r8t(context):
    x = context.ui
    new = eventually(lambda: [n for n in os.listdir(x.path("home/n"))
                              if x.path(f"home/n/{n}").is_dir()], "a new folder")[0]
    x.get(text=T("rename.field.aria", name=new))

    def check():
        el = macax.attr(x.app.el, "AXFocusedUIElement")
        value = str(macax.attr(el, "AXValue"))
        chosen = str(macax.attr(el, "AXSelectedText"))
        return value == new and chosen == new
    eventually(check, f"the field with {new!r} has the keyboard and all of it is selected")


@wstep("ghost files with a name clash between an older and a newer file")
def r9(context):
    x = context.ui
    x.write("home/src/a.txt", "the newer one, longer")
    x.write("home/dst/a.txt", "older")
    old = time.time() - 86_400
    os.utime(x.path("home/dst/a.txt"), (old, old))
    x.show(left=x.path("home/src"), right=x.path("home/dst"))
    x.select("left", "a.txt")
    snap(context, "home")
    x.key("f5")
    x.get(ident="ghost.go")


@wstep('the user picks "Compare" at that clash')
def r9w(context):
    x = context.ui
    x.press(eventually(lambda: x.all(prefix="ghost.compare"), "the button Compare at the clash")[0])


@wstep("size and date of both are on screen, the newer one is marked, and no file has changed")
def r9t(context):
    x = context.ui
    for key in ("compare.title", "compare.size", "compare.changed", "compare.newer"):
        x.says(T(key))
    said = x.screen()
    assert any("5 bytes" in t for t in said), f"the size of the older one is not shown: {said[:80]}"
    assert any("21 bytes" in t for t in said), f"the size of the newer one is not shown: {said[:80]}"
    assert len([t for t in said if "2026" in t or "oday" in t or "esterday" in t]) >= 2, \
        f"the two dates are not shown: {said[:120]}"
    assert len([t for t in said if T("compare.newer") == t.strip()]) == 1, \
        f"not exactly one is marked as newer: {[t for t in said if 'newer' in t]}"
    unchanged_files(context)


@wstep("a file in a pane and a folder on the {disk} disk")
def r10(context, disk):
    x = context.ui
    x.write("home/d/drag.txt", "drag me")
    if disk == "same":
        x.mkdir("home/d/B")
        x.show(left=x.path("home/d"))
        context.target = "home/d/B"
    else:
        x.disk("usb")
        x.mkdir("usb/in")
        x.show(left=x.path("home/d"), right=x.path("usb/in"))
        context.target = "usb/in"


def wrap_both_folders(context):
    """"the file is in both folders" is US-10's step text too: in this drag scenario it looks at the drag."""
    for matchers in context._runner.step_registry.steps.values():
        for m in matchers:
            if m.pattern == "the file is in both folders" and not getattr(m.func, "drag_aware", False):
                def aware(ctx, *a, _old=m.func, **kw):
                    if getattr(ctx, "drag_result", False):
                        return dropped(ctx, "in both folders")
                    return _old(ctx, *a, **kw)
                aware.drag_aware = True
                m.func = aware


@wstep("the user drags the file onto the folder with {modifier} held")
def r10w(context, modifier):
    x = context.ui
    wrap_both_folders(context)
    context.drag_result = True
    if context.target == "home/d/B":
        fx, fy, w, hh = x.frame(x.row("left", "B"))
        to = (fx + 50, fy + hh / 2)
    else:
        fx, fy, w, hh = x.frame("right:list")
        to = (fx + w / 2, fy + hh * 0.6)
    h.drag_with(x, "left", "drag.txt", to, modifier.lower())


def dropped(context, result):
    x = context.ui
    there = x.path(f"{context.target}/drag.txt")
    src = x.path("home/d/drag.txt")
    eventually(lambda: there.exists() and there.read_text() == "drag me", "the file is in the folder", 10)
    time.sleep(1.0)
    if result == "in both folders":
        assert src.exists() and src.read_text() == "drag me", "the source is gone"
    elif result == "only in the folder":
        assert not src.exists(), "the source is still there"
    else:
        raise AssertionError(result)


@wstep("the file is only in the folder")
def r10t2(context):
    dropped(context, "only in the folder")


CASES = {
    "of US-1/AC11 holds": ("a file in the active pane and a place for the folder that the file is already in",
                           "the user drops the file on that place",
                           "Werf says that the file is already in that folder"),
    "of US-1/AC13 holds": ("the user drags a folder over a place inside that same folder",
                           "the user drops it there", "Werf says that a folder cannot go into itself"),
    "of US-6/AC20 holds": None,
    "of US-9/AC5 holds": None,
}


@wstep("the case that {case}")
def r11(context, case):
    x = context.ui
    context.case, context.case_steps = case, CASES[case]
    if case == "of US-6/AC20 holds":
        x.write("home/s/a.txt", "a")
        x.show(left=x.path("home/s"), right=x.path("home/s"))
        x.select("left", "a.txt")
        snap(context, "home")
    elif case == "of US-9/AC5 holds":
        moved(context)
        x.write("home/src/m.txt", "another file")
        time.sleep(1.0)
        snap(context, "home")
    else:
        context.execute_steps("Given " + context.case_steps[0])


@wstep("the user does what the criterion says")
def r11w(context):
    if context.case == "of US-6/AC20 holds":
        context.ui.key("f5")
    elif context.case == "of US-9/AC5 holds":
        context.ui.key("cmd+z")
    else:
        context.execute_steps("When " + context.case_steps[1])


@wstep("a message on screen says what the criterion names")
def r11t(context):
    x = context.ui
    if context.case == "of US-6/AC20 holds":
        x.says(T("msg.alreadyHere", name="a.txt", folder="s"))
        assert not x.all(ident="ghost.go"), "ghost files are shown"
        unchanged_files(context)
    elif context.case == "of US-9/AC5 holds":
        x.says("Cannot undo this: its old place is taken")
        unchanged_files(context)
    else:
        context.execute_steps("Then " + context.case_steps[2])


# ================================================================= review: Trash, a11y, settings
def full_trash(context):
    x = context.ui
    x.disk("usb")
    for i in range(3):
        x.write(f"{werf.TRASH}/item{i}.bin", size=1_000_000)
    x.write(f"usb/{werf.TRASH}/ext.bin", size=1_000_000)
    x.start()


@wstep("the Trash holds 3 items of 1 MB on the internal disk and 1 item of 1 MB on an external disk")
def r12(context):
    full_trash(context)


def open_trash(x):
    if not x.all(ident="trash.emptyButton"):
        node = eventually(lambda: x.all(prefix="sidebar:trash:") or x.all(ident="sidebar:trash"),
                          "the Trash in the sidebar")[-1]
        x.click(node)


@wstep('the user picks "Empty"')
def r12w(context):
    x = context.ui
    open_trash(x)
    eventually(lambda: macax.enabled(x.get(ident="trash.emptyButton").el), "Empty can be pressed", 10)
    x.press(x.get(ident="trash.emptyButton"))
    x.get(ident="empty.go")


@wstep('the question holds the whole text "empty.body" with 4 items, 4 MB and both disks')
def r12t(context):
    x = context.ui
    wanted = [T("empty.body", n=4, size=s, disks=T("empty.disks")) for s in ("4 MB", "4,0 MB", "4.0 MB")]
    said = h.dialog_says(x, "deleted")
    assert any(w in t for w in wanted for t in said), f"wanted {wanted[0]!r}, said {said}"
    for i in range(3):
        assert x.path(f"{werf.TRASH}/item{i}.bin").exists(), "deleted before the answer"


@wstep("the user opens the Trash in the sidebar of the app")
def r13(context):
    open_trash(context.ui)


@wstep('it shows the text "trash.size" with 4 items and 4 MB')
def r13t(context):
    x = context.ui
    wanted = [T("trash.size", n=4, size=s) for s in ("4 MB", "4,0 MB", "4.0 MB")]
    eventually(lambda: any(w in t for w in wanted for t in x.screen()),
               f"{wanted[0]!r} is shown", 10)


@wstep("the views with ghost files, the queue, the list of recent moves, the Trash and the settings open in turn")
def r14(context):
    x = context.ui
    x.mkdir("home/v/dst", "usb_unused")
    for n in ("a.txt", "b.txt"):
        x.write(f"home/v/src/{n}", n)
        x.write(f"home/v/dst/{n}", "old")
    x.write(f"{werf.TRASH}/old.txt", "t")
    x.show(left=x.path("home/v/src"), right=x.path("home/v/dst"))


BUTTONS = ("hidden", "sidebar", "places", "secondPane")


def on_off(x):
    out = {}
    for i in BUTTONS:
        names = x.get(ident=f"toolbar:tool.{i}").names
        hits = [s for s in names if s in (T("state.on"), T("state.off"))]
        out[i] = hits[0] if hits else None
    return out


@wstep("the accessibility test runs on each, with the toolbar buttons off and on")
def r14w(context):
    x = context.ui
    context.bad, context.states = [], []

    def check(where):
        time.sleep(0.6)
        context.bad += [f"{where}: {b}" for b in x.app.unlabelled_controls()]

    def round_of_views(tag):
        context.states.append(on_off(x))
        check(f"window {tag}")
        # ghost files (a name clash), with the second pane shown or not
        x.select("left", "a.txt", "b.txt")
        x.key("f5")
        if x.all(ident="ghost.go") or eventually(lambda: x.all(ident="ghost.go"), "ghost files"):
            check(f"ghost files {tag}")
        x.key("escape")
        x.gone(ident="ghost.go")
        x.menu("cmd.queue")
        x.get(ident="queue")
        check(f"queue {tag}")
        x.key("escape")
        x.gone(ident="queue")
        x.key("cmd+alt+z")
        x.get(ident="moves")
        check(f"recent moves {tag}")
        x.key("escape")
        x.gone(ident="moves")
        if x.all(prefix="sidebar:trash"):
            open_trash(x)
            x.get(ident="trash.emptyButton")
            check(f"Trash {tag}")
            x.go("left", x.path("home/v/src"))
        settings_window(x)
        check(f"settings {tag}")
        x.key("cmd+w")
        x.front()
        time.sleep(0.5)

    round_of_views("as started")
    for i in BUTTONS:
        x.press(x.get(ident=f"toolbar:tool.{i}"))
        time.sleep(0.4)
    # ghost files need the other pane: bring it back for the views, after its button was read
    context.states.append(on_off(x))
    check("window, buttons switched")
    if not x.pane("right").get("shown"):
        x.press(x.get(ident="toolbar:tool.secondPane"))
        time.sleep(0.4)
    x.make_active("left")
    round_of_views("switched")


@wstep("each control has a VoiceOver label, and each toolbar button says on or off")
def r14t(context):
    assert not context.bad, context.bad[:25]
    for state in context.states:
        assert all(state.values()), f"a button says neither on nor off: {state}"
    assert any(context.states[0][i] != s[i] for s in context.states[1:] for i in BUTTONS), context.states


@wstep('Werf is killed after it saves the settings, at the point "after"')
def r15(context):
    x = context.ui
    x.start()
    x.send("killAtSave", file="settings", point="after")
    settings_window(x, "set.tab.general")
    set_field(x, ghost_field(x), "3")
    x.ended(10)


@wstep("the user starts Werf again after that end")
def r15w(context):
    context.ui.start()


@wstep("the settings are those after the change, complete")
def r15t(context):
    x = context.ui
    data = json.loads(x.path("config/settings.json").read_text())
    assert data["format"] == "werf.settings", data
    settings_window(x, "set.tab.general")
    eventually(lambda: str(macax.attr(ghost_field(x).el, "AXValue")) == "3", "the field shows 3")


# ================================================================= review: D31
@wstep('a text file "note.zzqx" is in the folder in view, and the preview area is open')
def d1(context):
    ui4_a.folder(context, {"note.zzqx": "these words are plain text\n", "other.txt": "o"})


@wstep('the user clicks "note.zzqx"')
def d1w(context):
    ui4_a.item(context.ui, "note.zzqx")


@wstep('the preview shows the words of "note.zzqx" as text')
def d1t(context):
    x = context.ui
    p = ui4_a.wait_pv(x, "note.zzqx")

    def check():
        p = ui4_a.pv(x)
        return p.get("shows") in ("text", "code") and "these words are plain text" in (p.get("text") or "")
    eventually(check, f"the words are shown as text: {ui4_a.pv(x)}")


@wstep('the workspace Boat shed with nothing of "one.txt" and "two.txt" pinned')
def d2(context):
    context.execute_steps("Given the left pane shows Plans and the right pane shows Photos")
    x = context.ui
    x.write("home/Projects/Plans/one.txt", "1")
    x.write("home/Projects/Plans/two.txt", "2")
    ui4_c.ws_save(x, x.path("home/Projects/Plans"), x.path("home/Photos"))


@wstep('the user pins "one.txt" and "two.txt" together')
def d2w(context):
    x = context.ui
    x.select("left", "one.txt", "two.txt")
    ui4_c.ws_menu(x, "cmd.pinSelected")


@wstep('Werf says that they "are pinned" in Boat shed')
def d2t(context):
    context.ui.says("are pinned in Boat shed")


@wstep('Werf says that they "are already in" Boat shed')
def d2t2(context):
    context.ui.says("are already in Boat shed")


# ================================================================= corner: marks and keys
@wstep("the marks of Compare are in view, and a mark has the keyboard")
def k1(context):
    x = context.ui
    left, right = h.alike(x)
    x.show(left=x.path(left), right=x.path(right))
    h.compare_on(x)
    x.select("left", "a.txt")
    x.key("ctrl+cmd+down")
    eventually(lambda: mark_in_focus(x),
               "Next Area goes from the left pane to a mark, which then shows its line (NAVIGATION 2 and 7)", 5)
    context.files_before = x.files("home", werf.TRASH)
    context.tops = ("home", werf.TRASH)
    subprocess.run(["pbcopy"], input=str(x.path(left + "/b.txt")), text=True)


KEYS = {"Cmd-Backspace": "cmd+delete", "Backspace": "delete", "F6": "f6", "Cmd-V": "cmd+v", "Cmd-X": "cmd+x",
        "Cmd-B": "cmd+b", "Option-Cmd-Backspace": "cmd+alt+delete"}


@wstep('the user presses "{key}" on the mark')
def k1w(context, key):
    context.ui.key(KEYS[key])
    time.sleep(0.5)


@wstep("every file and the Trash are as before")
def k1t(context):
    x = context.ui
    time.sleep(1.0)
    x.alive()
    unchanged_files(context)
    assert not x.all(ident="ghost.go"), "ghost files are shown"
    assert not ui3.boat_paths(x), ui3.boat_paths(x)


def mark_in_focus(x):
    """The mark with the keyboard: its line is drawn to both rows (SCREENS 9.2); the mouse is not on a mark."""
    marks = (x.state().get("compare") or {}).get("marks") or []
    return next((m["name"] for m in marks if m.get("line")), None)


@wstep("the user presses the down arrow and then Tab")
def k2w(context):
    x = context.ui
    context.first = mark_in_focus(x)
    x.key("down")
    time.sleep(0.5)
    context.second = mark_in_focus(x)
    x.key("tab")
    time.sleep(0.5)
    context.after_tab = mark_in_focus(x)


@wstep("the down arrow moved the keyboard to the next mark, then Tab to the active pane, and no file has changed")
def k2t(context):
    x = context.ui
    assert context.first and context.second and context.first != context.second, (context.first, context.second)
    marks = (x.state().get("compare") or {}).get("marks") or []
    order = [m["name"] for m in sorted(marks, key=lambda m: m["y"])]
    assert order.index(context.second) > order.index(context.first), (order, context.first, context.second)
    assert context.after_tab is None, f"a mark still has the keyboard: {context.after_tab}"
    assert x.state()["panes"]["left"]["active"]
    # the keys reach the active pane again: an arrow moves the selection there
    before = x.pane("left").get("selected")
    x.key("down")
    eventually(lambda: x.pane("left").get("selected") != before or len(before) == 0, "the pane has the keyboard")
    unchanged_files(context)


@wstep("the marks of Compare are in view, a lens stays on, and ghost files of a sync are in view")
def k3(context):
    x = context.ui
    left, right = h.alike(x)
    x.show(left=x.path(left), right=x.path(right))
    h.compare_on(x)
    g5.pick_lens(x, "size")
    x.wait_state(lambda s: (s.get("lens") or {}).get("stays"), "the lens stays on")
    snap(context, "home")
    h.make_same_ghosts(x)


def layers(x):
    s = x.state()
    return (bool(s.get("sync")), bool(s.get("lens")), bool((s.get("compare") or {}).get("on")))


@wstep("the user presses Esc three times")
def k3w(context):
    x = context.ui
    context.layers = [layers(x)]
    for _ in range(3):
        x.key("escape")
        time.sleep(0.8)
        context.layers.append(layers(x))


@wstep("after each press exactly one of them is gone, in that order, and no file has changed")
def k3t(context):
    want = [(True, True, True), (False, True, True), (False, False, True), (False, False, False)]
    assert context.layers == want, f"(ghost files, lens, marks) after each press: {context.layers}"
    unchanged_files(context)


@wstep("the keyboard is in a terminal tab")
def k4(context):
    x = context.ui
    x.write("home/t/a.txt", "a")
    x.show(left=x.path("home/t"))
    ui3.open_lower(x)
    ui3.focus_terminal(x)
    ui3.wait_prompt(x)


TYPED = {"Option-1": ("alt+1", "¡"), "Option-2": ("alt+2", "™"), "Option-3": ("alt+3", "£")}


@wstep('the user presses "{key}" in the terminal')
def k4w(context, key):
    x = context.ui
    combo, context.char = TYPED[key]
    assert context.char not in ui3.screen_text(x)
    x.key(combo)


@wstep("the terminal holds the typed character, and no lens is on")
def k4t(context):
    x = context.ui
    ui3.wait_screen(x, context.char, f"the terminal shows {context.char}", timeout=5)
    assert not x.state().get("lens"), x.state().get("lens")


# ================================================================= corner: zips that could connect
def pages(url):
    png = f"{url}/p.png"
    html = f'<html><head><link rel="stylesheet" href="{url}/s.css"></head><body><p>Web words</p>' \
           f'<img src="{png}"><script src="{url}/j.js"></script></body></html>'
    svg = f'<?xml version="1.0"?><svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" ' \
          f'width="100" height="100"><style>@import url({url}/s.css);</style><rect width="50" height="50" fill="red"/>' \
          f'<image xlink:href="{png}" width="40" height="40"/></svg>'
    md = f"# Title\n\nMark words ![pic]({png})\n\n<img src=\"{png}\">\n"
    m = email.message.EmailMessage()
    m["From"], m["To"], m["Subject"], m["Date"] = "a@example.invalid", "b@example.invalid", "Mail words", \
        "Tue, 22 Dec 2026 10:00:00 +0000"
    m.set_content("Mail body words")
    m.add_alternative(html, subtype="html")
    code = f'#!/usr/bin/env python3\n# see {url}/code\nURL = "{png}"\n'
    return {"web page file": ("page.html", html), "SVG picture": ("picture.svg", svg),
            "Markdown file": ("text.md", md), "mail file": ("mail.eml", m.as_string()),
            "code file": ("code.py", code)}


def zip_of(x, rel, files):
    p = x.path(rel)
    p.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(p, "w") as f:
        for name, data in files.items():
            f.writestr(name, data)
    return p


def open_zip(x, name, side="left"):
    x.click_row(side, name)
    x.key("cmd+down")
    x.wait_state(lambda s: s["panes"][side].get("zip"), f"the pane shows the inside of {name}")


@wstep('a zip with a "{kind}" that points to a counting server on 127.0.0.1')
def n1(context, kind):
    x = context.ui
    context.server = ui4_e.CountingServer(x)
    url = context.server.url
    name, data = pages(url)[kind]
    zip_of(x, "home/z/net.zip", {name: data, "zz.txt": "z"})
    z(x)
    context.inside = [name]


@wstep("it is previewed in the preview area and with the space bar")
def n1w(context):
    x = context.ui
    name = context.inside[0]
    open_zip(x, "net.zip")
    ui4_a.open_area(x)
    x.click_row("left", name)
    ui4_a.wait_pv(x, name, 10)
    context.area = eventually(lambda: ui4_a.pv(x) if ui4_a.pv(x).get("shows") not in (None, "none") else None,
                              "the preview area draws it", 10)
    x.key("space")
    context.quick = eventually(lambda: ui4_a.ql(x) if (ui4_a.ql(x) or {}).get("shows") not in (None, "none")
                               else None, "Quick Look draws it", 10)
    time.sleep(2.0)


@wstep("both previews are drawn")
def n1t(context):
    for what, p in (("preview area", context.area), ("space bar", context.quick)):
        assert p.get("shows") in ("picture", "page", "code", "text", "quickLook"), (what, p.get("shows"), p)
        assert str(p.get("path", "")).endswith("/" + context.inside[0]), (what, p.get("path"))


@wstep("a zip with a web page, an SVG picture and a mail that point to a counting server on 127.0.0.1")
def n2(context):
    x = context.ui
    context.server = ui4_e.CountingServer(x)
    url = context.server.url
    p = pages(url)
    files = dict(p[k] for k in ("web page file", "SVG picture", "mail file"))
    zip_of(x, "home/z/net.zip", files)
    z(x)
    context.inside = list(files)


@wstep("the zip is opened in a pane that shows icons")
def n2w(context):
    x = context.ui
    open_zip(x, "net.zip")
    x.key("cmd+1")
    x.wait_state(lambda s: s["panes"]["left"].get("view") == "icons", "the pane shows icons")


@wstep("the icons of the three items are drawn")
def n2t(context):
    x = context.ui
    for name in context.inside:
        node = x.get(ident=f"left:item:{name}")
        _, _, w, hh = x.frame(node)
        assert w > 10 and hh > 10, (name, w, hh)
    time.sleep(3.0)


# ================================================================= corner: git
def switch_git_on(x):
    h.git_column_on(x)


@wstep("a repository whose settings include a file that names a filter program")
def g1(context):
    x = context.ui
    marker = x.path("filter-ran")
    prog = h.script(x, "bin/filter.sh", f'touch "{marker}"\ncat')
    x.write("home/r/.gitattributes", "*.txt filter=mine\n")
    x.write("home/r/a.txt", "aaaa\n")
    x.write("home/r/b.txt", "bbbb\n")
    g5.use_git(x)
    repo = x.path("home/r")
    g5.git(repo, "init", "-q", "-b", "main")
    g5.git(repo, "add", ".")
    g5.git(repo, "commit", "-q", "-m", "one")
    x.write("home/r/.git/extra.cfg", f'[filter "mine"]\n\tclean = {prog}\n\tsmudge = {prog}\n')
    with open(x.path("home/r/.git/config"), "a") as fh:
        fh.write("[include]\n\tpath = extra.cfg\n")
    assert not marker.exists()
    context.marker = marker


@wstep("the user opens it with the column Git on after a tracked file changed")
def g1w(context):
    x = context.ui
    x.write("home/r/a.txt", "cccc\n")
    os.utime(x.path("home/r/a.txt"), (time.time() + 5, time.time() + 5))
    x.show(left=x.path("home/r"))
    switch_git_on(x)


@wstep("the changed file says Changed, and the filter program never started")
def g1t(context):
    x = context.ui
    eventually(lambda: T("git.changed") in x.part("left", "a.txt", "git"), "a.txt says Changed", 10)
    time.sleep(1.5)
    assert not context.marker.exists(), "the filter program of the repository was started"


@wstep("a stand-in for git that {misbehaves}")
def g2(context, misbehaves):
    x = context.ui
    if misbehaves == "ends with an error":
        body = 'echo "fatal: broken" >&2\nexit 128'
    elif misbehaves == "prints lines of nonsense":
        body = 'i=0\nwhile [ $i -lt 200 ]; do echo "@@ nonsense $i \\377\\001 ??"; i=$((i+1)); done\nexit 0'
    else:
        raise AssertionError(misbehaves)
    prog = h.script(x, "bin/git", body)
    x.settings(programs={"terminals": ["Terminal"], "claude": None, "git": str(prog)})
    x.write("home/r/a.txt", "a")
    x.write("home/r/sub/b.txt", "b")
    repo = x.path("home/r")
    g5.git(repo, "init", "-q", "-b", "main")
    g5.git(repo, "add", ".")
    g5.git(repo, "commit", "-q", "-m", "one")
    x.show(left=x.path("home/r"))


@wstep("the user switches the column Git on")
def g2w(context):
    switch_git_on(context.ui)


@wstep("the line at the bottom says that git did not answer as it should, and the list still works")
def g2t(context):
    x = context.ui
    x.says(T("git.failed"), 12)
    assert x.seen("git"), "the stand-in was never started"
    x.click_row("left", "a.txt")
    x.wait_selected("left", ["a.txt"])
    x.click_row("left", "sub")
    x.key("cmd+down")
    x.wait_folder("left", x.path("home/r/sub"))
    x.row("left", "b.txt")


# ================================================================= corner: odd names and broken zips
ODD = "evil\u202etxt.\nexe.pdf"


@wstep("a zip with a name that holds a direction override and a line break")
def o1(context):
    x = context.ui
    zip_of(x, "home/z/odd.zip", {ODD: "x", "zz.txt": "z"})
    z(x)


@wstep("the user opens the zip in a pane")
def o1w(context):
    open_zip(context.ui, "odd.zip")


@wstep("the name is shown with these characters made visible")
def o1t(context):
    x = context.ui
    rows = eventually(lambda: [n for n in x.all(prefix="left:row:") if "evil" in n.ident], "the row of the odd name")
    texts = [t for t in x.texts_of(rows[0]) if "evil" in t]
    assert texts, x.texts_of(rows[0])
    for t in texts:
        assert "\u202e" not in t and "\n" not in t, f"the characters are passed on as they are: {t!r}"
    bare = ODD.replace("\u202e", "").replace("\n", "")
    assert all(t != bare and t != ODD.replace("\u202e", "").replace("\n", " ") for t in texts), \
        f"the characters are left out, not made visible: {texts!r}"


@wstep("another program replaces the zip with a damaged one")
def o2(context):
    x = context.ui
    st = x.pane("left")
    path = Path(st.get("zip") or "")
    assert path.name.endswith(".zip"), st
    x.mkdir("home/out")
    x.go("right", x.path("home/out"))
    x.make_active("left")
    name = eventually(lambda: x.rows("left"), "rows in the zip")[0]
    x.click_row("left", name)
    context.zip_path = path
    bad = path.parent / "bad.tmp"
    bad.write_bytes(b"PK\x03\x04 this is not a zip any more" * 20)
    os.replace(bad, path)
    context.out_before = x.files("home")


@wstep("the user copies an item out of it to the other pane")
def o2w(context):
    x = context.ui
    time.sleep(1.0)
    context.still_in_zip = bool(x.pane("left").get("zip"))
    if context.still_in_zip:
        x.key("f5")
        time.sleep(1.0)
        if x.all(ident="ghost.go"):
            x.press(x.get(ident="ghost.go"))


@wstep("Werf does not crash, says that the zip is damaged, and nothing is written")
def o2t(context):
    x = context.ui
    x.alive()
    x.says(T("zip.damaged", name=context.zip_path.name), 8)
    time.sleep(1.0)
    x.alive()
    assert x.files("home") == context.out_before, sorted(set(x.files("home").items()) ^ set(context.out_before.items()))


# ================================================================= corner: Make the Same with a terminal
@wstep("two folders that differ, and the keyboard is in a terminal tab")
def m1(context):
    x = context.ui
    left, right = h.alike(x)
    context.left, context.right = left, right
    x.show(left=x.path(left), right=x.path(right))
    ui3.open_lower(x)
    ui3.focus_terminal(x)
    ui3.wait_prompt(x)
    time.sleep(1.0)
    context.screen = ui3.screen(x)


@wstep('the user picks "Make the Same" in the menu and presses Enter twice')
def m1w(context):
    x = context.ui
    x.menu("cmd.makeSame")
    x.get(ident="sync.toRight")
    x.key("return")
    x.get(ident="ghost.go")
    time.sleep(0.5)
    x.key("return")


@wstep("the shell received no Enter, and the sync ran")
def m1t(context):
    x = context.ui
    for n in ("left.txt", "d.txt"):
        eventually(lambda: x.path(f"{context.right}/{n}").exists() and
                   x.path(f"{context.right}/{n}").read_bytes() == x.path(f"{context.left}/{n}").read_bytes(),
                   f"{n} is the same on the right", 10)
    time.sleep(1.0)
    strip = lambda s: [l.rstrip() for l in s if l.strip()]
    assert strip(ui3.screen(x)) == strip(context.screen), (strip(context.screen), strip(ui3.screen(x)))


@wstep("Werf is killed and started again")
def kk(context):
    x = context.ui
    macax_pid = x.app.pid
    os.kill(macax_pid, signal.SIGKILL)
    x.app.proc.wait(10)
    x.start()


# ================================================================= accessibility of the views of phase 4
@wstep('the phase 4 view "{view}" is open')
def v1(context, view):
    x = context.ui
    if view in ("marks of Compare", "plan of Make the Same"):
        left, right = h.alike(x)
        x.show(left=x.path(left), right=x.path(right))
        h.compare_on(x)
        if view == "plan of Make the Same":
            h.make_same_ghosts(x)
    elif view == "inside a zip":
        zip_of(x, "home/z/in.zip", {"a.txt": "a", "Sub/b.txt": "b"})
        z(x)
        open_zip(x, "in.zip")
        x.row("left", "a.txt")
    elif view == "column Git with a lens on":
        x.write("home/r/a.txt", "a")
        x.write("home/r/sub/b.txt", "b")
        g5.use_git(x)
        g5.git(x.path("home/r"), "init", "-q", "-b", "main")
        g5.git(x.path("home/r"), "add", ".")
        g5.git(x.path("home/r"), "commit", "-q", "-m", "one")
        x.write("home/r/a.txt", "changed")
        x.show(left=x.path("home/r"))
        switch_git_on(x)
        eventually(lambda: T("git.changed") in x.part("left", "a.txt", "git"), "a.txt says Changed", 10)
        g5.pick_lens(x, "size")
        x.wait_state(lambda s: s.get("lens"), "a lens is on")
    else:
        raise AssertionError(view)
    time.sleep(0.5)
