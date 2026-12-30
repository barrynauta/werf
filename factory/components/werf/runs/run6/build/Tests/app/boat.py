"""US-15 and parts of US-20 and US-22: the boat."""
import json, os, shutil
from werf import Disk, Failed, Werf, equal, until
from claude import Claude


def boat(w):
    return w.state()["boat"]


def names(w):
    return [os.path.basename(item["path"]) for item in boat(w)["items"]]


def load(w, *wanted):
    until(lambda: sorted(names(w)) == sorted(wanted), f"not on the boat: {wanted}, but {names(w)}")


def put(w, *files):
    w.select(*files)
    w.do("press menu:cmd.putOnBoat")


FILES = {"A/a.txt": "aaa", "A/b.txt": "bb", "B/c.txt": "c", "C/": ""}


def us15_collect_move_undo():
    with Werf(FILES) as w:
        w.do('double "left:row:A"', "wait left:row:a.txt")
        w.select("a.txt", "b.txt")
        w.do('drag "left:row:a.txt" boat')  # AC1
        load(w, "a.txt", "b.txt")
        w.expect("boat.load", "2 on board, 5 bytes")
        w.has("A/a.txt", "aaa")
        w.do('drag "left:row:a.txt" boat')  # AC12
        w.says("boat.already.many")
        w.key("cmd+up")
        w.do('double "left:row:B"', "wait left:row:c.txt")
        put(w, "c.txt")  # AC2
        w.says("boat.added")
        load(w, "a.txt", "b.txt", "c.txt")
        w.quit()
        w.start()  # AC3
        load(w, "a.txt", "b.txt", "c.txt")
        w.key("cmd+up")
        w.do('double "left:row:C"', "wait left:back")
        until(lambda: w.pane("left")["folder"].endswith("/C"), "not in C")
        w.do("press menu:boat.copyHere")  # AC5
        w.has("C/c.txt", "c")
        w.has("B/c.txt", "c")
        load(w, "a.txt", "b.txt", "c.txt")
        w.key("cmd+z")
        w.gone("C/c.txt")
        w.do("press menu:boat.moveHere")  # AC4
        for name in ("a.txt", "b.txt", "c.txt"):
            w.has(f"C/{name}")
        w.gone("B/c.txt")
        load(w)
        w.key("cmd+z")  # AC6
        w.has("A/a.txt", "aaa")
        w.has("B/c.txt", "c")


def us15_missing_clash_and_no_rights():
    with Werf({**FILES, "C/b.txt": "old", "L/locked.txt": "l"}) as w:
        for folder, name in (("A", "a.txt"), ("A", "b.txt"), ("B", "c.txt"), ("L", "locked.txt")):
            w.do(f'double "left:row:{folder}"', f"wait left:row:{name}")
            put(w, name)
            w.key("cmd+up")
            w.do("wait left:row:A")
        load(w, "a.txt", "b.txt", "c.txt", "locked.txt")
        w.path("B/c.txt").unlink()
        os.chmod(w.path("L"), 0o500)
        try:
            w.do('double "left:row:C"', "wait left:row:b.txt", "press menu:boat.moveHere")
            w.do('wait "ghost.replace:b.txt"')  # AC14
            w.has("A/a.txt")
            w.key("return")
            w.has("A/a.txt")
            w.do('press "ghost.replace:b.txt"')
            w.key("return")
            w.has("C/a.txt", "aaa")  # AC7, AC19
            w.has("C/b.txt", "bb")
            w.has("L/locked.txt", "l")
            # The result comes right after the last file.
            until(lambda: sorted(w.ids("dialog:").values()) == ["c.txt", "locked.txt"], "no list of what stayed")
            assert "locked.txt" in names(w), "taken off the boat"
        finally:
            os.chmod(w.path("L"), 0o700)


def us15_folder_that_keeps_its_item():
    """AC19 as it stands: two are moved, the third stays, and the notice names it with the reason."""
    with Werf(FILES) as w:
        for folder, name in (("A", "a.txt"), ("A", "b.txt"), ("B", "c.txt")):
            w.do(f'double "left:row:{folder}"', f"wait left:row:{name}")
            put(w, name)
            w.key("cmd+up")
            w.do("wait left:row:A")
        os.chmod(w.path("B"), 0o500)
        try:
            w.do('double "left:row:C"', "wait pane.empty", "press menu:boat.moveHere")
            w.has("C/a.txt", "aaa")
            w.has("C/b.txt", "bb")
            w.says("msg.itemFailed", name="c.txt", reason="no access to it")
            assert w.path("B/c.txt").exists() and not w.path("C/c.txt").exists()
            until(lambda: names(w) == ["c.txt"], "not alone on the boat")
        finally:
            os.chmod(w.path("B"), 0o700)


def us15_panel_and_airdrop():
    with Werf(FILES) as w:
        w.do('double "left:row:A"', "wait left:row:a.txt")
        put(w, "a.txt", "b.txt")
        load(w, "a.txt", "b.txt")
        w.do('click "boat.picture"', "wait boat.panel", 'press "boat.item:a.txt:takeOff"')  # AC13
        load(w, "b.txt")
        w.has("A/a.txt")
        w.key("esc")
        w.missing("boat.panel")
        w.do("press menu:boat.airDrop")  # AC9
        until(lambda: w.seen("airDrop", paths=[str(w.path("A/b.txt"))]), "no AirDrop")
        w.do("press menu:boat.unload")
        w.says("boat.unloaded")
        load(w)
        w.has("A/b.txt")
        # AC10: without the sidebar, from the one bar.
        w.do("press menu:cmd.sidebar")
        until(lambda: not w.state()["window"]["sidebar"], "the sidebar is still there")
        w.select("a.txt")
        w.key("cmd+k")
        w.do('type ">Put on the Boat"', 'expect "bar.line:1" "Put on the Boat"')
        w.key("return")
        w.says("boat.added")
        load(w, "a.txt")


def us15_deeper_and_disk():
    disk = Disk.get()
    disk.write("d1.txt", "1")
    disk.write("d2.txt", "2")
    with Werf({"small.txt": "s"}, {"disks": [disk.fact()]}) as w:
        with open(w.path("big.bin"), "wb") as file:
            file.truncate(3_000_000_000)
        w.do('wait "left:row:big.bin"')
        put(w, "small.txt")
        until(lambda: boat(w)["step"] == 1, "not step 1")
        put(w, "big.bin")
        until(lambda: boat(w)["step"] > 1, "not deeper")  # AC11
        w.do("press menu:boat.unload", 'click "sidebar:devices:2"' if "sidebar:devices:2" in w.ids("sidebar:devices") else 'click "sidebar:devices:1"', "wait left:row:d1.txt")
        put(w, "d1.txt", "d2.txt")
        load(w, "d1.txt", "d2.txt")
        w.world(disks=[])  # AC15
        until(lambda: [i["missing"] for i in boat(w)["items"]] == [True, True], "not missing")


def us15_two_hundred():
    with Werf({**{f"A/{n:03}.txt": str(n) for n in range(200)}, "C/": ""}) as w:
        w.do('double "left:row:A"', 'wait "left:row:000.txt"')
        w.key("cmd+a")
        w.do("press menu:cmd.putOnBoat")
        until(lambda: len(boat(w)["items"]) == 200, "not 200")
        w.key("cmd+up")
        w.do('double "left:row:C"')
        until(lambda: w.pane("left")["folder"].endswith("/C"), "not in C")
        w.do("press menu:boat.moveHere", "wait ghost.go")
        w.key("return")
        until(lambda: len(list(w.path("C").iterdir())) == 200, "not all moved", 15)  # AC20


def us15_send_to_claude():
    with Claude(FILES) as w:
        w.do('double "left:row:A"', "wait left:row:a.txt")
        put(w, "a.txt", "b.txt")
        w.do("press menu:boat.toClaude")
        w.says("boat.noClaude", folder="A")  # AC17
        equal(w.state()["lower"]["shown"], False)
        w.do(f'press "{w.notice("boat.openClaude")}"')
        from claude import Session
        pid = until(lambda: w.state()["lower"]["shown"] and w.lower_tabs()[0]["pid"], "no tab")
        one = Session(w, pid)
        until(lambda: "b.txt" in one.typed, "no paths", 8)
        w.says("boat.sent", n=2)
        assert "\r" not in one.typed, one.typed
        two = w.claude()
        until(lambda: w.lower_tabs()[1]["state"] == "turn", "not its turn")
        w.do('click "lower:left:tab:1"', 'click "lower:left:content"')
        before = one.typed
        w.do("press menu:boat.toClaude")  # AC8, AC18
        until(lambda: one.typed != before, "not in the last one")
        equal(two.typed, "")
        one.status("waiting", waitingFor="permission prompt")
        until(lambda: w.lower_tabs()[0]["state"] == "asks", "does not ask")
        before = one.typed
        w.do("press menu:boat.toClaude")  # AC16
        w.says("low.asksCopied")
        equal(one.typed, before)


def us22_stack_file_of_a_newer_werf():
    with Werf({"a.txt": ""}, start=False) as w:
        file = w.folder / "config/stack.json"
        text = json.dumps({"format": "werf.stack", "version": 99, "entries": [
            {"id": "x", "changed": "2025-01-01T00:00:00Z", "path": str(w.path("a.txt")), "added": "2025-01-01T00:00:00Z"}]})
        file.write_text(text)
        w.start()
        assert w.ids("notice:"), "it says nothing"
        load(w, "a.txt")
        w.do("press menu:boat.unload")
        equal(file.read_text(), text)
