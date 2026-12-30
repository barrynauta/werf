"""US-6 to US-11: copies, the queue, undo, other apps, the Trash. See scenarios.py."""
import json, os, time
from werf import Werf, Disk, Failed, equal, until

LONG = "x" * 300_000


def two(w, disk, **facts):
    """The left pane shows home, the right one the disk."""
    w.key("tab")
    w.do('click "sidebar:devices:2"')
    until(lambda: w.pane("right")["folder"] == str(disk.path), "the disk is not open")
    w.key("tab")
    until(lambda: w.pane("left")["active"], "left is not active")


def us06_drags():
    disk = Disk.get()
    with Werf({"a.txt": "a", "b.txt": "b", "c.txt": "c", "d.txt": "d", "B/": ""}, {"disks": [disk.fact()]}) as w:
        w.do('drag "left:row:a.txt" "right:list" 0.5 0.8')
        w.gone("a.txt")
        w.has("Downloads/a.txt")
        w.missing("left:row:a.txt")
        w.do('drag "left:row:b.txt" "left:row:B"')
        w.has("B/b.txt")
        w.gone("b.txt")
        w.missing("left:row:b.txt")
        w.do('optdrag "left:row:c.txt" "left:row:B"')
        w.has("B/c.txt")
        w.has("c.txt")
        # AC18
        w.do('hold "left:row:d.txt" "right:list" 0.5 0.8')
        w.key("esc")
        time.sleep(1)  # macOS lets the picture of the drag fly back first.
        two(w, disk)
        w.do('drag "left:row:c.txt" "right:list" 0.5 0.8')
        until(lambda: (disk.path / "c.txt").exists(), "not copied")
        w.has("c.txt")
        w.select("d.txt")
        w.do('cmddrag "left:row:d.txt" "right:list" 0.5 0.8')
        until(lambda: (disk.path / "d.txt").exists(), "not moved")
        w.gone("d.txt")


def us06_merge_and_skip():
    files = {f"box/{i}": "new" for i in range(4)} | {f"Downloads/box/{i}": "old" for i in range(3)} | {"Downloads/box/z": ""}
    with Werf(files) as w:
        w.select("box")
        w.key("f6")
        w.do('press "ghost.merge:box"')
        w.do('expect "ghost.forAll" "For all 3"', "press ghost.forAll", "press ghost.skip")
        until(lambda: "(grey)" not in w.words("ghost.go"), "still grey")
        w.key("return")
        w.has("Downloads/box/3", "new")
        w.expect("result.left", "left alone")
        equal(sorted(os.listdir(w.path("box"))), ["0", "1", "2"])
        w.do("press common.ok")


def us06_hidden_same_changed():
    with Werf({"a.txt": "a"} | {f"many/n{i:02}": "" for i in range(11)}) as w:
        w.key("cmd+\\")
        until(lambda: not w.pane("right")["shown"], "still shown")
        w.select("a.txt")
        w.key("f6")
        w.expect("ghost.move.one", "1 item would move to Downloads")
        w.has("a.txt")
        w.key("esc")
        w.missing("ghost.go")
        # AC20: the same folder twice.
        w.do('click "right:list"', 'click "places:1"', "wait right:row:a.txt")
        w.select("a.txt")
        w.key("f5")
        w.says("msg.alreadyHere", name="a.txt", folder="Home")
        equal(w.ids("right:ghost:"), {})
        # AC16, AC22
        w.do('click "places:1"', 'double "left:row:many"', "wait left:row:n00")
        w.key("cmd+a", "f5")
        w.do("wait ghost.copy")
        w.write("many/n03", "changed since")
        w.expect("right:ghost:n03", "changed, will be skipped")
        w.do('click "right:list"', 'click "places:3"')
        w.expect("ghost.outOfView", "The plan for Home")
        w.key("return")
        time.sleep(0.4)
        equal([p.name for p in w.path("Downloads").iterdir()], [])
        w.do("wait ghost.copy")
        w.key("return")
        w.has("n10")
        assert not w.path("n03").exists()
        w.do("wait dialog")
        assert any("it has changed since" in words for words in w.ids("dialog").values()) or any("changed" in words for words in w.ids("notice:").values())


def us06_disk_without_trash():
    disk = Disk.get()
    disk.write("a.txt", "old")
    disk.write("box/old")
    disk.write("Photo.jpg", "old")
    with Werf({"a.txt": "new", "box/new": "", "photo.jpg": "new"}, {"disks": [disk.fact(trash=False)]}) as w:
        two(w, disk)
        w.select("a.txt")
        w.key("f5")
        w.do('press "ghost.replace:a.txt"')
        w.expect("ghost.noTrash", "gone for good")
        w.key("esc")
        w.missing("ghost.go")
        w.select("box")
        w.key("f5")
        w.expect("ghost.folderNoTrash", "Stick has no Trash")
        choices = w.ids("ghost.")
        assert "ghost.replace:box" not in choices, choices
        for choice in ("merge", "skip", "keepBoth"):
            assert f"ghost.{choice}:box" in choices, choices
        w.key("esc")
        w.missing("ghost.go")
        w.select("photo.jpg")
        w.key("f5")
        w.do("wait ghost.choose.one", "wait right:ghost:photo.jpg")
        # AC26
        w.do("type ar")
        w.key("return")
        time.sleep(0.3)
        equal((disk.path / "Photo.jpg").read_text(), "old")
        w.key("esc")
        # US-11/AC4
        w.do('click "right:list"', 'menu "right:row:a.txt"', "wait context:cmd.deleteNow")
        assert "context:cmd.trash" not in w.ids("context:")
        w.do("press context:cmd.deleteNow")
        w.expect("delete.bodyNoTrash", "Stick has no Trash")
        w.do("press common.cancel")
        w.missing("dialog")


def us06_folder_in_itself_name():
    with Werf({"a/a/x": "", "f/new": "", "Downloads/f/old": ""}) as w:
        w.do('double "left:row:a"', 'click "right:list"', 'click "places:1"', "wait right:row:a", 'click "left:row:a"')
        w.key("f6")
        w.expect("ghost.sourceInside", "so it cannot be replaced")
        assert "ghost.replace:a" not in w.ids("ghost.")
        w.key("esc")
        w.missing("ghost.go")
        # AC27
        w.do('click "places:1"', "wait left:row:f", 'click "right:list"', 'click "places:2"', "wait right:row:f", 'click "left:row:f"')
        w.key("f5")
        w.do('press "ghost.replace:f"')
        w.key("return")
        w.has("Downloads/f/new")
        assert not w.path("Downloads/f/old").exists()
        equal(w.trash(), ["f"])


def us06_no_network():
    disk = Disk.get()
    with Werf({"far.txt": ""}, start=False) as w:
        w.facts = {"disks": [disk.fact()], "network": "offline",
                   "cloud": [{"name": "C", "folder": str(w.home), "onlineOnly": [{"path": str(w.home / "far.txt"), "bytes": 3000}]}]}
        w._facts()
        w.start()
        two(w, disk)
        w.select("far.txt")
        w.key("f6")
        until(lambda: any("could not be downloaded" in t for s in ("notice:", "dialog", "message") for t in w.ids(s).values()), "nothing said")
        w.has("far.txt")
        assert not (disk.path / "far.txt").exists()


def us08_pause_and_go_on():
    disk = Disk.get()
    files = {f"{i}.txt": LONG for i in range(3)} | {"z.txt": ""}
    with Werf(files, {"disks": [disk.fact()], "speed": 400_000}) as w:
        two(w, disk)
        w.select("0.txt", "1.txt", "2.txt")
        w.key("f5")
        w.do("wait status.copying", "press status.showQueue", "wait queue:1")
        w.do("press queue.pause")
        w.do("wait queue.goOn")
        time.sleep(0.4)
        before = w.words("queue:1")
        time.sleep(1.2)
        equal(w.words("queue:1"), before)
        # AC11: another folder and a rename go on in the meantime.
        w.do('click "left:row:z.txt"')
        w.key("return")
        w.do("wait rename.field", "type new")
        w.key("return")
        w.has("new.txt")
        w.do("press queue.goOn")
        w.world(speed=None)
        until(lambda: all((disk.path / f"{i}.txt").exists() and (disk.path / f"{i}.txt").read_text() == LONG for i in range(3)), "not complete", 10)


def us08_cancel_and_undo():
    disk = Disk.get()
    files = {f"{i}.txt": LONG for i in range(5)}
    with Werf(files, {"disks": [disk.fact()], "speed": 600_000}) as w:
        two(w, disk)
        w.key("cmd+a")
        w.select(*files)
        w.key("f6")
        until(lambda: (disk.path / "1.txt").exists() and not w.path("1.txt").exists(), "not two done", 10)
        w.world(speed=0)
        w.do("press status.showQueue", "press queue.cancel")
        w.says("queue.cancelled", where=("notice:", "message", "queue"))
        left = sorted(p.name for p in w.home.iterdir() if p.suffix == ".txt")
        there = sorted(p.name for p in disk.path.iterdir() if not p.name.startswith("."))
        equal(sorted(left + there), sorted(files))
        assert not [p for p in disk.path.iterdir() if "werf" in p.name.lower() and p.name != ".werf-test-trash"]
        w.world(speed=None)
        w.key("cmd+z")
        until(lambda: all(w.text(n) == LONG for n in files), "not all back", 8)


def us08_quit_question():
    disk = Disk.get()
    files = {f"{i}.txt": LONG for i in range(3)}
    with Werf(files, {"disks": [disk.fact()], "speed": 0}) as w:
        two(w, disk)
        w.select(*files)
        w.key("f5")
        w.do("wait status.copying")
        w.command("logOut")
        w.expect("quit.title", "Werf is still copying")
        w.do("press common.cancel")
        w.missing("dialog")
        w.key("cmd+q")
        w.do("wait quit.now", "press quit.finish")
        w.do("wait msg.quitting")
        # AC13
        w.do('click "left:row:0.txt"')
        w.key("f5")
        w.says("msg.quitting", where=("msg.", "message", "notice:"))
        # AC12
        w.world(fullAfter={"disk": "Stick", "bytes": 1000}, speed=None)
        w.do("wait quit.finish")
        w.expect("quit.full", "Stick is full")
        w.world(fullAfter=None)
        try:
            w.do("press quit.finish")
        except Failed:
            pass  # On the stage the app can end before the driver inside it answers. The next line looks at the end.
        until(lambda: w.app.poll() is not None, "does not end", 10)
        for name in files:
            equal((disk.path / name).read_text(), LONG)
        equal(w.seen()[-1], {"seen": "ended"})


def us08_quit_now_and_crash():
    disk = Disk.get()
    files = {f"{i}.txt": LONG for i in range(3)}
    with Werf(files, {"disks": [disk.fact()], "speed": 500_000}) as w:
        two(w, disk)
        w.select(*files)
        w.key("f5")
        until(lambda: (disk.path / "0.txt").exists(), "no first", 8)
        w.world(speed=0)
        w.key("cmd+q")
        try:
            w.do("press quit.now")
        except Failed:
            pass  # On the stage the app can end before the driver inside it answers.
        until(lambda: w.app.poll() is not None, "does not end", 8)
        w.stop(kill=False)
        equal(sorted(p.name for p in disk.path.iterdir() if not p.name.startswith(".")), ["0.txt"])
        equal([p.name for p in disk.path.iterdir() if p.name.startswith(".werf") and p.name != ".werf-test-trash"], [])
        w.start()
        two(w, disk)
        w.select("1.txt", "2.txt")
        w.key("f5")
        w.do("wait status.copying")
        w.stop()
        w.facts.pop("speed")
        w._facts()
        w.start()
        w.expect("recover.title", "Werf stopped in the middle")
        w.do("press common.ok")
        w.missing("dialog")


def us08_notifications_and_window():
    disk = Disk.get()
    files = {f"{i}.txt": LONG for i in range(3)}
    now = "2026-05-01T10:00:{:02}Z"
    with Werf(files, {"disks": [disk.fact()], "speed": 0, "inFront": False, "now": now.format(0)}) as w:
        two(w, disk)
        w.select(*files)
        w.key("f5")
        w.do("wait status.copying")
        for second in (5, 10, 15):
            w.world(now=now.format(second))
        w.world(speed=None)
        until(lambda: w.seen("notification"), "no notification", 8)
        equal([l["text"] for l in w.seen("notification")], ["Done: 3 items."])
        # AC4 and AC18
        w.world(speed=0)
        w.do('click "left:list" 0.5')
        for name in files:
            (disk.path / name).unlink()
        w.select(*files)
        w.key("f5")
        w.do("wait status.copying")
        w.key("cmd+w")
        w.missing("left:list")
        for second in (30, 45):
            w.world(now=now.format(second))
        w.world(fullAfter={"disk": "Stick", "bytes": 0}, speed=None)
        until(lambda: any("paused" in l["text"] for l in w.seen("notification")), "no notice of the pause", 8)


def us08_short_run_is_silent():
    disk = Disk.get()
    now = "2026-05-01T10:00:{:02}Z"
    with Werf({"a.txt": LONG}, {"disks": [disk.fact()], "speed": 0, "inFront": False, "now": now.format(0)}) as w:
        two(w, disk)
        w.select("a.txt")
        w.key("f5")
        w.do("wait status.copying")
        w.world(now=now.format(5))
        w.world(speed=None)
        until(lambda: (disk.path / "a.txt").exists(), "not copied", 8)
        w.missing("status.copying")
        time.sleep(0.5)
        equal(w.seen("notification"), [])


def us08_disk_pulled():
    disk = Disk.get("Pulled")
    with Werf({"a.txt": LONG}, {"disks": [disk.fact()], "speed": 0}) as w:
        two(w, disk)
        w.select("a.txt")
        w.key("f5")
        w.do("wait status.copying")
        disk.detach()
        w.world(disks=[], speed=None)
        until(lambda: any("the disk was removed" in t for s in ("notice:", "dialog", "message", "result.") for t in w.ids(s).values()), "nothing said", 8)
        equal(w.text("a.txt"), LONG)
    disk.attach()


def us09_undo_refusals():
    with Werf({"a.txt": "a", "b.txt": "b", "c.txt": "c"}) as w:
        w.select("a.txt")
        w.key("return")
        w.do("wait rename.field", "type z")
        w.key("return")
        w.has("z.txt")
        w.select("b.txt")
        w.key("cmd+delete")
        w.gone("b.txt")
        w.key("cmd+z")
        w.has("b.txt")
        w.key("cmd+z")
        w.has("a.txt")
        w.select("c.txt")
        w.key("f6")
        w.gone("c.txt")
        w.write("c.txt", "other")
        w.key("cmd+z")
        w.says("undo.failed", where=("undo.", "notice:", "message"), reason="its old place is taken by another item")
        equal(w.text("c.txt"), "other")
        equal(w.text("Downloads/c.txt"), "c")
        # AC18
        w.key("opt+cmd+z")
        w.do("wait moves:1", 'press "moves:1"', "press moves.putBack")
        w.says("moves.notNow", where=("moves.", "notice:", "message", "dialog"), name="c.txt")
        # AC6
        w.quit()
        w.start()
        w.key("cmd+z")
        w.says("msg.undoNothing")


def us09_moves_later():
    with Werf({"a.txt": "a", "b.txt": "b", "c.txt": "c"}, {"now": "2026-05-01T21:59:00Z", "timeZone": "Europe/Brussels"}) as w:
        w.select("a.txt")
        w.key("f6")
        w.gone("a.txt")
        w.world(now="2026-05-03T10:00:00Z")
        w.select("b.txt")
        w.key("f5")
        w.has("Downloads/b.txt")
        time.sleep(0.5)  # the run ends just after the file is there; before that Werf rightly asks (6.11)
        w.quit()
        w.start()
        w.key("opt+cmd+z")
        w.do("wait moves:2")
        w.row("moves:2", "23:59")
        w.world(timeZone="Asia/Karachi")
        w.row("moves:2", "02:59")
        # AC8
        w.do('press "moves:2"', "press moves.show", "wait left:row:a.txt")
        until(lambda: w.pane("left")["selected"] == ["a.txt"], "not selected")
        # AC10
        w.write("Downloads/a.txt", "changed later")
        if "moves:2" not in w.ids("moves:"):
            w.key("opt+cmd+z")
        w.do("wait moves:2", 'press "moves:2"', "press moves.putBack")
        w.says("moves.notNow", where=("moves.", "notice:", "message", "dialog"), name="a.txt")
        # AC11
        w.world(now="2026-06-01T10:00:00Z")
        if "moves" not in w.ids("moves"):
            w.key("opt+cmd+z")
        w.missing("moves:2")
        w.expect("moves:1", "b.txt")
        # AC14
        w.do("press moves.emptyButton", "press forget.go")
        w.do("wait moves.empty")
        w.has("Downloads/b.txt")


def us09_no_trash():
    disk = Disk.get()
    with Werf({"box/x": "x"}, {"disks": [disk.fact(trash=False)]}) as w:
        two(w, disk)
        w.select("box")
        w.key("f5")
        until(lambda: (disk.path / "box/x").exists(), "not copied")
        disk.write("box/later", "")
        w.key("opt+cmd+z")
        w.do('wait "moves:1"', 'press "moves:1"', "press moves.putBack")
        w.says("moves.notNow", where=("moves.", "notice:", "message", "dialog"), name="box")
        w.do("press common.close") if "common.close" in w.ids("common.close") else w.key("esc")
        w.key("cmd+z")
        w.expect("undoCopy.title", "Delete the copies?")
        w.do("press undoCopy.go")
        until(lambda: not (disk.path / "box/x").exists(), "still there")
        assert (disk.path / "box/later").exists()
        until(lambda: any("it was added later" in t or "later" in t for s in ("notice:", "dialog", "result.") for t in w.ids(s).values()), "not listed")


def us10_drops():
    with Werf({"mine.txt": "m", "given/f.txt": "f", "given/o.txt": "o", "given/mine.txt": "x"}) as w:
        def drop(*items, sender="other", onto=None):
            w.command("drop", **{"from": sender, "app": "Mail", "items": list(items), "onto": onto or {"pane": "left"}})
        drop({"file": str(w.path("given/f.txt"))}, sender="finder")
        w.has("f.txt")
        w.gone("given/f.txt")
        drop({"file": str(w.path("given/o.txt"))})
        w.has("o.txt")
        w.has("given/o.txt")
        drop({"promise": "mail.pdf", "content": "pdf"}, onto={"place": "Documents"})
        w.has("Documents/mail.pdf", "pdf")
        drop({"promise": "never.pdf", "delivers": False})
        w.says("msg.nothingArrived", app="Mail")
        assert not [n for n in os.listdir(w.home) if n.startswith(".") or n == "never.pdf"], os.listdir(w.home)
        drop({"file": str(w.path("given/mine.txt"))}, sender="finder")
        w.do("wait left:ghost:mine.txt")
        equal(w.text("mine.txt"), "m")
        w.key("esc")
        w.missing("ghost.go")
        drop({"promise": "../../made-up.txt", "content": "up"})
        w.has("made-up.txt", "up")
        drop({"url": "https://example.com/"})
        w.says("msg.notAFile")


def us10_drag_out():
    with Werf(start=False) as w:
        far = w.write("far.txt", "far")
        w.write("a.txt", "a")
        out = w.write("out/")
        w.facts = {"cloud": [{"name": "C", "folder": str(w.home), "onlineOnly": [{"path": str(far), "bytes": 3}]}]}
        w._facts()
        w.start()
        w.select("a.txt", "far.txt")
        w.command("dragOut", into=str(out), reports="move")
        w.has("out/a.txt")
        w.has("out/far.txt")
        w.has("a.txt")
        w.key("opt+cmd+z")
        w.do("wait moves.empty")
        equal([l["result"] for l in w.seen("download")], ["started", "done"])
        other = w.write("other.txt", "far")
        w.world(network="offline", cloud=[{"name": "C", "folder": str(w.home), "onlineOnly": [{"path": str(other), "bytes": 4}]}])
        w.do("wait left:row:other.txt")
        w.key("esc")  # the panel of the moves lies over the row
        w.missing("moves")
        w.select("other.txt")
        w.command("dragOut", into=str(out), reports="copy")
        w.says("msg.downloadFailed", name="other.txt")


def us11_trash_folder():
    disk = Disk.get()
    (disk.path / ".werf-test-trash").mkdir(exist_ok=True)
    disk.write(".werf-test-trash/old", "x" * 1_000_000)
    with Werf({n: "x" * 1_000_000 for n in "abc"} | {"e": ""}, {"disks": [disk.fact()]}) as w:
        w.select("a", "b", "c")
        w.do('menu "left:row:a"', "press context:cmd.trash")
        w.gone("c")
        w.expect("sidebar:trash", "4 items, 4")
        w.do("press trash.emptyButton")
        w.expect("empty.body", "4 items (4")
        w.do("press common.cancel")
        w.missing("dialog")
        equal(len(w.trash()), 3)
        w.do('click "sidebar:trash" 0.3')
        until(lambda: sorted(w.rows()) == ["a", "b", "c", "old"], "not the four")
        w.do('drag "left:row:a" "right:list" 0.5 0.8')
        w.has("Downloads/a")
        equal(w.trash(), ["b", "c"])
        # AC8: what comes later stays.
        w.do("press trash.emptyButton", "wait empty.go")
        os.rename(w.path("e"), w.folder / ".werf-test-trash/e")
        time.sleep(0.5)
        w.do("press empty.go")
        until(lambda: w.trash() == ["e"], "not only e")


def us11_locked_and_link():
    with Werf({n: "" for n in "abc"} | {"real/x": "", "real/y": ""}) as w:
        os.symlink(w.path("real"), w.path("link"))
        os.chflags(w.path("b"), 2)
        w.select("a", "b", "c")
        w.key("cmd+delete")
        w.gone("c")
        assert w.path("b").exists()
        until(lambda: any(" b " in f" {t} " or "b " in t for t in w.ids("notice:").values()), "b is not named")
        os.chflags(w.path("b"), 0)
        w.select("link")
        w.key("opt+cmd+delete")
        w.do("press delete.go")
        w.gone("link")
        equal(sorted(os.listdir(w.path("real"))), ["x", "y"])
