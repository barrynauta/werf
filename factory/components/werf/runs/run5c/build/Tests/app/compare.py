"""US-35 and US-36: Compare, the marks on the divider, and "Make the Same"."""
import os, shutil, time
from preview import drive
from work import two
from werf import TEXTS, Disk, Failed, Werf, equal, until

OLD = 1_790_000_000


def age(path, seconds=0):
    os.utime(path, (OLD + seconds, OLD + seconds))


def fill(w, sides):
    """{"L/a.txt": ("text", seconds)}: files with a date that a test knows."""
    for name, (text, seconds) in sides.items():
        age(w.write(name, text), seconds)


def opens(w, side, *names):
    """Opens a folder of the home folder in a pane, and makes that pane the active one."""
    if not w.pane(side)["active"]:
        w.key("tab")
        until(lambda: w.pane(side)["active"], f"{side} is not active")
    w.do('click "places:1"')
    until(lambda: w.pane(side)["folder"] == str(w.home), "not home")
    for name in names:
        w.do(f'double "{side}:row:{name}"')
        until(lambda: w.pane(side)["folder"].endswith("/" + name) and w.pane(side)["active"], f"{name} is not open")


def both(w, left="L", right="R"):
    opens(w, "right", *right.split("/"))
    opens(w, "left", *left.split("/"))


def compared(w):
    return w.state()["compare"]


def marks(w):
    now = compared(w)
    return None if not now or not now["on"] else {m["name"]: m["what"] for m in now["marks"]}


def shows(w, wanted, seconds=5):
    until(lambda: marks(w) == wanted, f"not the marks {wanted}, but {marks(w)}", seconds)


def compare(w):
    w.do("press menu:cmd.compare")
    until(lambda: (compared(w) or {}).get("on"), "no marks")


def plan(w, way=None):
    """Asks for the plan of a sync, and gives its counts."""
    w.do("press menu:cmd.makeSame", "wait sync.show")
    if way:
        w.do(f"press sync.{way}")
    w.do("press sync.show", "wait ghost.go")
    return w.state()["sync"]


LEFT = {"L/both.txt": ("same", 0), "L/also.txt": ("same", 0), "L/third.txt": ("same", 0), "L/only.txt": ("left", 0), "L/plan.txt": ("longer", 50), "L/D/x": ("x", 0)}
RIGHT = {"R/both.txt": ("same", 1), "R/also.txt": ("same", 2), "R/third.txt": ("same", 3), "R/plan.txt": ("old", 0), "R/more.txt": ("m", 0), "R/D/y": ("y", 9)}


def us35_offer_marks_click():
    with Werf(start=False) as w:
        fill(w, {**LEFT, **RIGHT})
        w.start()
        both(w)
        w.do("wait compare.button")  # AC1
        assert compared(w)["offered"] and marks(w) is None
        w.do("click compare.button")
        shows(w, {"only.txt": "onlyLeft", "plan.txt": "differs", "third.txt": "differs", "more.txt": "onlyRight"})  # AC3, AC12, AC13
        assert w.seen("time", what="compared")
        texts = " ".join(w.ids("status").values())
        assert TEXTS["cmp.names"] in texts, texts
        # AC7: every mark stands at its row, and pointing at it draws a line.
        for mark in compared(w)["marks"]:
            side = "right" if mark["what"] == "onlyRight" else "left"
            row = w.do(f'frame "{side}:row:{mark["name"]}"').split()
            spot = w.do(f'frame "compare.mark:{mark["name"]}"').split()
            assert abs(float(row[1]) + float(row[3]) / 2 - float(spot[1]) - float(spot[3]) / 2) <= 1.5, (row, spot)
        w.do('point "compare.mark:plan.txt"', "wait compare.text")
        assert "plan.txt" in w.words("compare.text") and "6 bytes" in w.words("compare.text"), w.words("compare.text")
        equal([m["name"] for m in compared(w)["marks"] if m["line"]], ["plan.txt"])
        w.do('point "left:row:only.txt"', 'click "compare.mark:only.txt"')  # AC8
        w.has("R/only.txt", "left")
        shows(w, {"plan.txt": "differs", "third.txt": "differs", "more.txt": "onlyRight"})
        w.key("cmd+z")
        w.gone("R/only.txt")
        shows(w, {"only.txt": "onlyLeft", "plan.txt": "differs", "third.txt": "differs", "more.txt": "onlyRight"})
        w.write("R/late.txt", "late")  # AC16
        until(lambda: "late.txt" in marks(w), "no mark for the new file", 2)
        w.do("click compare.button")  # AC4
        until(lambda: marks(w) is None, "still marks")
        w.do("click compare.button")
        until(lambda: marks(w), "no marks")
        opens(w, "left")  # AC5
        until(lambda: compared(w) is None, "still compared")


def us35_not_alike():
    with Werf({**{f"A/{n}": "" for n in ("1", "2", "a", "b", "c", "d")}, **{f"B/{n}": "" for n in "12efghij"},
               **{f"C/{n}": "" for n in "12kl"}, "E/x": "", "E/.h": "1", "F/y": "", "F/.h": "22", "F/.i": ""}) as w:
        both(w, "A", "B")  # AC2
        time.sleep(0.5)
        equal((compared(w), w.ids("compare.button")), (None, {}))
        opens(w, "left", "C")  # AC23
        time.sleep(0.5)
        equal(compared(w), None)
        both(w, "E", "F")
        w.key("cmd+k")  # AC6, in the one bar
        w.do('type ">compare"', "wait bar.line:1")
        w.key("return")
        shows(w, {"x": "onlyLeft", "y": "onlyRight"})
        equal(compared(w)["hidden"], 3)  # AC25
        assert "3 hidden items left out" in " ".join(w.ids("status").values())
        w.key("esc")
        until(lambda: compared(w) is None, "Esc does not take the marks away")
        opens(w, "right", "E")  # AC17
        opens(w, "left", "E")
        w.do("press menu:cmd.compare")
        w.says("cmp.sameFolder")
        equal(compared(w), None)


def us35_replace():
    with Werf(start=False) as w:
        fill(w, {"L/a.txt": ("new text", 100), "R/a.txt": ("old", 0), "L/b.txt": ("left", 0), "R/b.txt": ("newer", 100)})
        w.start()
        both(w)
        compare(w)
        w.do("click compare.mark:a.txt", "wait ghost.go")  # AC9
        equal((w.text("R/a.txt"), w.words("ghost.go") != ""), ("old", True))
        w.key("return")  # AC21
        w.has("R/a.txt", "new text")
        equal(w.trash(), ["a.txt"])
        w.key("cmd+z")
        w.has("R/a.txt", "old")
        w.do("click compare.mark:b.txt", "wait ghost.go")  # AC10
        until(lambda: any("b.txt is newer in R" in text for text in w.ids("ghost").values()), f"no warning: {w.ids('ghost')}")
        w.key("return")  # AC22
        time.sleep(0.5)
        equal(w.text("R/b.txt"), "newer")
        w.key("esc")


def us35_keyboard():
    with Werf(start=False) as w:
        fill(w, {"L/a": ("a", 0), "L/b": ("b", 0), "R/c": ("c", 0)})
        w.start()
        both(w)
        compare(w)
        w.key("ctrl+cmd+down")  # AC11
        hand = lambda: [m["name"] for m in compared(w)["marks"] if m["line"]]
        equal(hand(), ["a"])
        assert "a" in w.words("compare.text")
        w.key("down")
        equal(hand(), ["b"])
        w.key("return")
        w.has("R/b", "b")
        w.key("tab")
        until(lambda: w.pane("left")["active"] and not hand(), "not back in the pane")


def us35_unread_online_case():
    disk = Disk.get("Card")
    disk.write("A.txt", "one")
    age(disk.path / "A.txt")
    with Werf(start=False) as w:
        fill(w, {"L/a.txt": ("one", 0), "Cloud/a.txt": ("one", 0), "Cloud/big.bin": ("x", 0), "L/big.bin": ("x", 0), "L/s.txt": ("s", 0), "Cloud/s.txt": ("other", 0)})
        w.facts = {**drive(w, ("Cloud/big.bin", 50_000_000)), "disks": [disk.fact()], "noCaseDisks": ["Card"], "unreadable": [str(w.path("L/s.txt"))]}
        w._facts()
        w.start()
        both(w, "L", "Cloud")
        compare(w)  # AC14, AC15
        shows(w, {"big.bin": "differs"})
        assert "s.txt could not be compared" in " ".join([*w.ids("status").values(), *w.ids("message").values(), *w.ids("notice").values()]), w.ids("status")
        equal(w.seen("download"), [])
        w.do('click "right:list" 0.6', 'click "sidebar:devices:2"')  # AC24
        until(lambda: w.pane("right")["folder"] == str(disk.path), "the disk is not open")
        compare(w)
        assert not any("a.txt" in name.lower() for name in marks(w)), marks(w)


def us35_views_divider_second_pane():
    with Werf(start=False) as w:
        fill(w, {**LEFT, **RIGHT})
        w.start()
        both(w)
        w.key("cmd+1")
        until(lambda: w.pane("left")["view"] == "icons", "no icons")
        compare(w)  # AC20
        equal([w.pane(s)["view"] for s in ("left", "right")], ["list", "list"])
        width = float(w.do("frame left:list").split()[2])
        w.do('drag "compare.mark:only.txt" "right:list" 0.4 0.5')  # AC18
        until(lambda: float(w.do("frame left:list").split()[2]) > width + 40, "the divider did not move")
        equal(os.path.exists(w.path("R/only.txt")), False)
        w.do("press menu:cmd.compare")
        until(lambda: w.pane("left")["view"] == "icons", "not the earlier view")
        w.key("cmd+2")
        w.do("press menu:cmd.secondPane")  # AC26
        until(lambda: not w.pane("right")["shown"], "still two panes")
        compare(w)
        equal((w.pane("right")["shown"], w.pane("right")["folder"]), (True, str(w.path("R"))))


def us35_many():
    with Werf({"L/": "", "R/": ""}, start=False) as w:
        for number in range(10_000):
            w.path(f"L/item {number:05}").touch()
            w.path(f"R/item {number + 5000:05}").touch()
        w.start()
        both(w)
        until(lambda: w.pane("left")["rows"] == 10_000 and w.pane("right")["rows"] == 10_000, "not all there", 10)
        w.do("wait compare.button", "press compare.button")
        ms = until(lambda: w.seen("time", what="compared"), "not compared")[0]["ms"]  # AC19
        assert ms < 1000, ms
        w.do("scroll 2000 10")
        time.sleep(0.3)
        rows = w.ids("left:row:")
        for mark in compared(w)["marks"][:5]:
            if f"left:row:{mark['name']}" in rows:
                row, spot = (w.do(f'frame "{name}{mark["name"]}"').split() for name in ("left:row:", "compare.mark:"))
                if float(row[3]) < 26:
                    continue  # a row at the edge, of which only a part is in view
                assert abs(float(row[1]) + float(row[3]) / 2 - float(spot[1]) - float(spot[3]) / 2) <= 1.5, (row, spot)


# US-36

SYNC = {"L/new.txt": ("new", 5), "L/changed.txt": ("changed", 60), "R/changed.txt": ("old", 0), "L/same": ("s", 0), "R/same": ("s", 0),
        "R/extra.txt": ("e", 0), "L/one/two/deep.txt": ("deep 2", 60), "R/one/two/deep.txt": ("deep", 0), "R/one/two/other": ("o", 0), "L/one/two/other": ("o", 0)}


def us36_plan_enter_undo():
    with Werf(start=False) as w:
        fill(w, SYNC)
        w.start()
        both(w)
        w.do("press menu:cmd.makeSame", "wait sync.toRight")  # AC1
        assert all(name in w.words("sync.toRight") for name in ("L", "R"))
        w.do("press common.cancel")
        w.missing("sync.toRight")
        now = plan(w, "toRight")  # AC2, AC5, AC7, AC21
        equal({k: now[k] for k in ("new", "changed", "extra", "newer", "extras", "hidden")}, {"new": 1, "changed": 2, "extra": 1, "newer": 0, "extras": False, "hidden": 0})
        assert now["from"] == str(w.path("L")) and now["to"] == str(w.path("R"))
        w.expect("sync.line", "R gets 1 new and 2 changed items")
        assert any("1 extra item stays" in text for text in w.ids("sync").values()), w.ids("sync")
        until(lambda: any("deep.txt" in k for k in w.ids("right:")), "the file in the subfolder is not in the plan")
        assert any("one / two" in text for text in w.ids("right:").values()), w.ids("right:")
        w.key("esc")  # AC4
        w.missing("ghost.go")
        equal((w.text("R/changed.txt"), os.path.exists(w.path("R/new.txt"))), ("old", False))
        plan(w, "toRight")
        w.do("press sync.extra")  # AC6
        until(lambda: w.state()["sync"]["extras"], "the switch is off")
        assert any("1 extra item goes to the Trash" in text for text in w.ids("sync").values()), w.ids("sync")
        w.key("return")  # AC3
        w.has("R/new.txt", "new")
        w.has("R/changed.txt", "changed")
        w.has("R/one/two/deep.txt", "deep 2")
        w.gone("R/extra.txt")
        equal([os.stat(w.path(f"R/{n}")).st_mtime for n in ("new.txt", "changed.txt")], [OLD + 5, OLD + 60])
        until(lambda: w.trash() == ["changed.txt", "deep.txt", "extra.txt"], "not in the Trash")
        w.do("press menu:cmd.makeSame", "press sync.toRight", "press sync.show")  # AC9
        w.says("sync.nothing", left="L", right="R")
        w.missing("ghost.go")
        w.key("cmd+z")  # AC8
        w.has("R/extra.txt", "e")
        w.has("R/changed.txt", "old")
        w.has("R/one/two/deep.txt", "deep")
        w.gone("R/new.txt")
        now = plan(w, "toRight")  # AC21
        equal(now["extras"], False)


def us36_newer_clash_hidden_link():
    with Werf(start=False) as w:
        fill(w, {"L/newer.txt": ("left", 0), "R/newer.txt": ("right", 90), "L/.h": ("h", 0), "L/a": ("a", 0), "Else/secret": ("s", 0)})
        os.symlink(w.path("Else"), w.path("L/link"))
        w.start()
        both(w)
        now = plan(w)  # AC11, AC20: the active pane is the right one beforehand
        equal((now["newer"], now["hidden"], now["to"]), (1, 1, str(w.path("R"))))
        w.key("return")
        w.has("R/a", "a")
        w.has("R/.h", "h")
        until(lambda: os.path.islink(w.path("R/link")), "no link")  # AC19
        equal((os.readlink(w.path("R/link")), w.text("R/newer.txt")), (str(w.path("Else")), "right"))
        plan(w)
        w.do('click "right:ghost:newer.txt"', 'wait "ghost.replace:newer.txt"', 'press "ghost.replace:newer.txt"')
        until(lambda: any("1 changed" in text for text in w.ids("sync.line").values()), "Replace is not chosen")
        w.key("return")
        w.has("R/newer.txt", "left")
    with Werf(start=False) as w:
        fill(w, {"L/Notes": ("file", 0), "R/Notes/in": ("in", 0), "L/Drafts/x": ("x", 0), "Else/y": ("y", 0), "L/k": ("k", 0)})
        os.symlink(w.path("Else"), w.path("R/Drafts"))
        w.start()
        both(w)
        plan(w)
        w.do("press sync.extra") if w.ids("sync.extra") else None
        w.key("return")  # AC15, AC25
        time.sleep(0.6)
        equal((w.text("R/Notes/in"), os.path.islink(w.path("R/Drafts")), sorted(os.listdir(w.path("Else"))), os.path.exists(w.path("R/k"))), ("in", True, ["y"], False))


def us36_inside_unread_online():
    with Werf(start=False) as w:
        fill(w, {"L/sub/x": ("x", 0), "L/a": ("a", 0), "R/shut/keep": ("k", 0), "L/shut/new": ("n", 0), "Cloud/big.bin": ("b", 0), "Cloud/a": ("a", 0)})
        w.facts = {**drive(w, ("Cloud/big.bin", 50_000_000)), "unreadable": [str(w.path("L/shut"))]}
        w._facts()
        w.start()
        both(w, "L", "L/sub")  # AC14
        w.do("press menu:cmd.makeSame")
        if w.ids("sync.show"):
            w.do("press sync.show")
        w.says("sync.inside", folder="sub")
        both(w)
        now = plan(w)  # AC16
        equal(now["unread"], ["shut"] if now["unread"] == ["shut"] else [str(w.path("L/shut"))])
        assert any("shut cannot be read" in text for text in w.ids("sync").values()), w.ids("sync")
        if w.ids("sync.extra"):
            w.do("press sync.extra")
        w.key("return")
        w.has("R/a", "a")
        equal(sorted(os.listdir(w.path("R/shut"))), ["keep"])
        both(w, "Cloud", "R")  # AC17
        plan(w)
        assert any("50,0 MB" in text or "50.0 MB" in text for name in ("sync", "ghost") for text in w.ids(name).values()), w.ids("sync")
        equal(w.seen("download"), [])
        w.key("esc")


def us36_without_a_trash():
    disk = Disk.get()
    disk.write("extra.txt", "e")
    disk.write("a.txt", "old")
    age(disk.path / "a.txt")
    with Werf(start=False) as w:
        fill(w, {"L/a.txt": ("newer text", 90)})
        w.facts = {"disks": [disk.fact(trash=False)]}
        w._facts()
        w.start()
        opens(w, "left", "L")
        two(w, disk)
        plan(w, "toRight")
        assert any("no Trash" in text or "cannot be undone" in text for text in w.ids("ghost").values()), w.ids("ghost")  # AC13
        w.do("press sync.extra")
        w.key("return")  # AC12
        # The file is gone for a moment while it is replaced.
        until(lambda: (disk.path / "a.txt").exists() and (disk.path / "a.txt").read_text() == "newer text", "not replaced")
        until(lambda: any("extra.txt" in text for start in ("dialog",) for text in w.ids(start).values()), "extra.txt is not named as left")
        equal((disk.path / "extra.txt").read_text(), "e")


def us36_changes_before_enter():
    with Werf(start=False) as w:
        fill(w, {"L/a": ("a", 0), "L/b": ("b", 0), "R/extra": ("e", 0), "R/gone": ("g", 0)})
        w.start()
        both(w)
        plan(w)
        w.do("press sync.extra")
        w.write("L/b", "b changed")  # AC18
        w.write("L/extra", "back")  # AC23
        w.key("return")
        w.has("R/a", "a")
        w.gone("R/gone")
        until(lambda: any("extra" in text for start in ("dialog",) for text in w.ids(start).values()), "not listed")
        equal((w.text("R/extra"), os.path.exists(w.path("R/b"))), ("e", False))
    disk = Disk.get()
    disk.write("a", "a")
    with Werf({"R/extra": "e"}, {"disks": [disk.fact()]}) as w:  # AC22
        opens(w, "right", "R")
        w.do('click "left:list" 0.6', 'click "sidebar:devices:2"')
        until(lambda: w.pane("left")["folder"] == str(disk.path), "the disk is not open")
        plan(w)
        w.do("press sync.extra")
        disk.detach()
        try:
            w.key("return")
            w.says("sync.sourceGone")
            equal((w.text("R/extra"), os.listdir(w.path("R"))), ("e", ["extra"]))
        finally:
            disk.attach()


def us36_cancel():
    disk = Disk.get()
    with Werf(start=False) as w:
        for number in range(100):
            fill(w, {f"L/f{number:03}": ("x" * 1000, 0)})
        w.facts = {"disks": [disk.fact()], "speed": 40_000}
        w._facts()
        w.start()
        opens(w, "left", "L")
        two(w, disk)
        plan(w)
        w.key("return")
        files = lambda: [n for n in os.listdir(disk.path) if n.startswith("f")]
        until(lambda: len(files()) >= 20, "nothing comes")
        w.do("press status.showQueue", "press queue.cancel")
        w.says("queue.cancelled", where=("notice:", "message", "queue"))
        time.sleep(0.3)
        done = files()
        assert 20 <= len(done) < 100, len(done)
        assert all((disk.path / n).stat().st_size == 1000 for n in done) and not any(".werf" in n and "trash" not in n for n in os.listdir(disk.path)), os.listdir(disk.path)
        w.key("esc")
        w.key("cmd+z")
        until(lambda: files() == [], "the files stay after undo")
