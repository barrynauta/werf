"""US-37 and US-38: looking into a zip, copying out of it, Unzip and Zip."""
import hashlib, json, os, pathlib, re, struct, subprocess, time, warnings, zipfile
from claude import Claude
from compare import opens
from preview import drive, downloads
from things import photo
from werf import TEXTS, Disk, Failed, Werf, equal, until

DATE = (2026, 3, 5, 11, 17, 0)


def make(w, name, items, date=DATE):
    """A zip of (name, content) in this order; the test makes it, so two items can have one name."""
    place = w.path(name)
    place.parent.mkdir(parents=True, exist_ok=True)
    with warnings.catch_warnings(), zipfile.ZipFile(place, "w", zipfile.ZIP_DEFLATED) as zip:
        warnings.simplefilter("ignore")
        for item, content in items:
            info = zipfile.ZipInfo(item, date)
            info.external_attr = (0o120755 if isinstance(content, pathlib.Path) else 0o100755 if item.endswith(".sh") else 0o100644) << 16
            info.compress_type = zipfile.ZIP_DEFLATED
            zip.writestr(info, str(content) if isinstance(content, pathlib.Path) else content)
    return place


def sum_of(place):
    return hashlib.sha256(place.read_bytes()).hexdigest()


def enter(w, name, *rows):
    w.do(f'wait "left:row:{name}"', f'double "left:row:{name}"')
    until(lambda: w.pane("left")["zip"] == str(w.path(name)), f"{name} is not open: {w.ids('message')} {w.ids('notice')}")
    for row in rows:
        w.do(f'wait "left:row:{row}"')


def left(w):
    return w.pane("left")


def nothing_new(w, folder, *names):
    """Also no partial file."""
    equal(sorted(n for n in os.listdir(w.path(folder)) if n != ".DS_Store"), sorted(names))


ITEMS = [("letter.txt", "Dear harbour master"), ("Summer/", ""), ("Summer/two.txt", "two"), ("Summer/deep/three.txt", "three")]


def us37_look_copy_undo():
    with Werf(start=False) as w:
        photo(w.path("p.jpg"), 300, 200)
        place = make(w, "Photos.zip", [*ITEMS, ("dory.jpg", w.path("p.jpg").read_bytes()), ("run.sh", "#!/bin/sh\n")])
        before = sum_of(place)
        w.start()
        enter(w, "Photos.zip", "letter.txt", "Summer", "dory.jpg")  # AC1
        assert w.seen("time", what="zipShown")
        w.row("left:row:letter.txt", "19 bytes", "5 Mar 2026, 11:17")  # AC24
        assert any(text.startswith("Photos.zip") for name, text in w.ids("left:path:").items()), w.ids("left:path:")
        w.do('double "left:row:Summer"', "wait left:row:two.txt")  # AC2
        w.key("cmd+up")
        w.do("wait left:row:dory.jpg", 'double "left:row:Summer"', "wait left:row:two.txt", "press left:back", "wait left:row:dory.jpg")
        w.select("dory.jpg")  # AC4
        w.key("shift+cmd+p")
        until(lambda: w.state()["preview"]["shows"] == "picture", "no picture in the preview")
        w.key("space")
        until(lambda: (w.state()["quickLook"] or {}).get("shows") in ("picture", "quickLook"), "no picture in Quick Look")
        w.key("esc")
        w.do('double "left:row:letter.txt"')  # AC30
        until(lambda: (w.state()["quickLook"] or {}).get("shows") == "text", "not in Quick Look")
        equal(w.seen("opened"), [])
        w.key("esc", "shift+cmd+p")
        w.select("letter.txt", "Summer")  # AC5
        w.key("f5")
        w.has("Downloads/letter.txt", "Dear harbour master")
        w.has("Downloads/Summer/deep/three.txt", "three")
        equal(time.localtime(os.stat(w.path("Downloads/letter.txt")).st_mtime)[:5], DATE[:5])
        w.key("cmd+z")  # AC6
        w.gone("Downloads/letter.txt")
        w.gone("Downloads/Summer")
        w.key("cmd+up")  # AC3
        until(lambda: left(w)["zip"] is None and left(w)["selected"] == ["Photos.zip"], "the zip is not selected")
        w.key("cmd+down")
        until(lambda: left(w)["zip"], "Cmd-Down does not open the zip")
        equal(sum_of(place), before)
        w.quit()  # AC21, AC28
        equal(list((w.folder / "state/preview").glob("*")) if (w.folder / "state/preview").exists() else [], [])
        w.start()
        until(lambda: left(w)["folder"] == str(w.home) and left(w)["selected"] == ["Photos.zip"], "not in the folder that holds the zip")


def us37_read_only():
    with Claude({"Downloads/x.txt": "x"}) as w:
        place = make(w, "Photos.zip", ITEMS)
        before = sum_of(place)
        enter(w, "Photos.zip", "letter.txt")
        w.do('click "left:row:letter.txt"')
        menu = w.do('menu "left:row:letter.txt"', 'wait context:cmd.copy', 'ids "context:"')  # AC7
        lines = dict(line.split("\t", 1) for line in menu.splitlines() if "\t" in line)
        on = sorted(name for name, text in lines.items() if "(grey)" not in text and name.startswith("context:cmd."))
        equal(on, ["context:cmd.copy", "context:cmd.copyAcross", "context:cmd.copyPath", "context:cmd.getInfo", "context:cmd.quickLook"])
        w.key("esc")
        def refused(*steps):
            w.do(*steps)
            w.says("zip.readOnly")
            until(lambda: not w.ids("message") or w.ids("message").get("message") is None or True, "")
            equal(sum_of(place), before)
        w.do('click "left:row:letter.txt"')
        for step in ("key cmd+delete", "key f6", "key return", "key cmd+shift+n", "press menu:cmd.putOnBoat"):  # AC8, AC23, AC29
            refused(step)
        equal(w.state()["boat"]["items"], [])
        w.do('drag "right:row:x.txt" "left:list" 0.5 0.8')
        w.says("zip.readOnly")
        w.has("Downloads/x.txt", "x")
        w.do('click "right:row:x.txt"')
        w.key("cmd+c", "tab", "cmd+v")
        w.says("zip.readOnly")
        w.key("tab")
        for key in ("f5", "f6"):
            w.key(key)
            w.says("zip.readOnly")
        w.has("Downloads/x.txt", "x")
        w.do('cmddrag "left:row:letter.txt" "right:list" 0.5 0.8')  # AC23
        w.has("Downloads/letter.txt", "Dear harbour master")
        w.do('drag "left:row:letter.txt" boat')
        time.sleep(0.3)
        equal(w.state()["boat"]["items"], [])
        s = w.outside("Documents", name="boat-shed")
        s.status("idle")
        w.do("wait sidebar:sessions:1", 'drag "left:row:letter.txt" "sidebar:sessions:1"')
        w.says("zip.readOnly")
        w.do('click "left:row:letter.txt"')
        w.write("Else/", "")
        w.command("dragOut", into=str(w.path("Else")), reports="copy")
        time.sleep(0.3)
        nothing_new(w, "Else")
        equal(sum_of(place), before)
        place.rename(w.path("Moved.zip"))  # AC20
        until(lambda: left(w)["zip"] is None and left(w)["folder"] == str(w.home), "still in the zip")
        w.says("zip.gone", name="Photos.zip")


def us37_unzip():
    with Werf(start=False) as w:
        place = make(w, "Photos.zip", [*ITEMS, ("__MACOSX/._letter.txt", "x"), ("._icon", "x"), ("run.sh", "#!/bin/sh\necho hi\n")])
        subprocess.run(["/usr/bin/xattr", "-w", "com.apple.quarantine", "0081;66000000;Safari;", str(place)], check=True)
        w.start()
        enter(w, "Photos.zip", "letter.txt")  # AC31
        equal(sorted(w.rows()), ["Summer", "letter.txt", "run.sh"])
        w.select("run.sh")  # AC22
        w.key("f5")
        w.has("Downloads/run.sh")
        w.key("cmd+up")
        w.do('menu "left:row:Photos.zip"', "press context:cmd.unzip")  # AC9
        w.has("Photos/Summer/deep/three.txt", "three")
        w.says("zip.unpacked", name="Photos.zip", folder="Photos")
        nothing_new(w, "Photos", "letter.txt", "Summer", "run.sh")
        for name in ("Downloads/run.sh", "Photos/run.sh"):
            mark = subprocess.run(["/usr/bin/xattr", "-p", "com.apple.quarantine", str(w.path(name))], capture_output=True, text=True).stdout
            assert "Safari" in mark and os.access(w.path(name), os.X_OK), (name, mark)
        w.do('click "left:row:Photos.zip"')
        w.key("cmd+k")  # AC25
        w.do('type ">unzip"', "wait bar.line:1")
        w.key("return")
        w.has("Photos 2/letter.txt", "Dear harbour master")
        w.key("cmd+z")
        w.gone("Photos 2")
        w.key("cmd+z")
        w.gone("Photos")
        w.has("Photos.zip")


def us37_damaged_and_protected():
    with Werf({"in/a.txt": "secret", "in/b.txt": "b"}, start=False) as w:
        w.write("bad.zip", "no zip at all" * 20)
        whole = make(w, "cut.zip", ITEMS).read_bytes()
        w.path("cut.zip").write_bytes(whole[: len(whole) // 2])
        for name, *files in (("all.zip", "a.txt", "b.txt"), ("one.zip", "a.txt")):
            subprocess.run(["/usr/bin/zip", "-q", "-P", "x", str(w.path(name)), *files], cwd=w.path("in"), check=True)
        subprocess.run(["/usr/bin/zip", "-q", str(w.path("one.zip")), "b.txt"], cwd=w.path("in"), check=True)
        w.start()
        before = sorted(os.listdir(w.home))
        for name, key in (("bad.zip", "zip.damaged"), ("cut.zip", "zip.damaged"), ("all.zip", "zip.protected"), ("one.zip", "zip.protected")):  # AC10, AC11
            w.do(f'double "left:row:{name}"')
            w.says(key, name=name)
            equal((left(w)["zip"], left(w)["folder"]), (None, str(w.home)))
            w.do(f'click "left:row:{name}"', "press menu:cmd.unzip")
            time.sleep(0.4)
            w.says(key, name=name)
        equal(sorted(n for n in os.listdir(w.home) if n != ".DS_Store"), before)
        log = "".join(p.read_text() for p in (w.folder / "state/log").iterdir())
        assert "zipDamaged" in log and "bad.zip" not in log and str(w.home) not in log, log[-800:]  # US-43/AC6


def us37_hostile():
    with Werf(start=False) as w:
        make(w, "evil.zip", [("good.txt", "good"), ("../../evil.txt", "evil"), ("/tmp/werf-evil.txt", "evil"), ("out", pathlib.Path("../../../outside"))])
        # A zip that says 10 MB and unpacks to 50 MB.
        place = make(w, "larger.zip", [("big.bin", b"\0" * 50_000_000)])
        data = place.read_bytes().replace(struct.pack("<I", 50_000_000), struct.pack("<I", 10_000_000))
        place.write_bytes(data)
        w.start()
        w.do("wait left:row:evil.zip", 'click "left:row:evil.zip"', "press menu:cmd.unzip")  # AC12
        w.has("evil/good.txt", "good")
        until(lambda: len([k for k in w.ids("dialog:")]) == 3, f"not three: {w.ids('dialog')}")
        assert all(any(part in text for text in w.ids("dialog").values()) for part in ("evil.txt", "out")), w.ids("dialog")
        w.key("esc")  # on a small screen the list of three covers the rows
        nothing_new(w, "evil", "good.txt")
        assert not os.path.exists("/tmp/werf-evil.txt") and not list(w.folder.rglob("evil.txt"))
        enter(w, "larger.zip", "big.bin")  # AC13
        w.select("big.bin")
        w.key("f5")
        w.says("zip.larger", name="big.bin")
        nothing_new(w, "Downloads")
        w.key("cmd+up")
        w.do('click "left:row:larger.zip"', "press menu:cmd.unzip")
        time.sleep(0.5)
        w.says("zip.larger", name="big.bin")
        equal(os.path.exists(w.path("larger")), False)


def us37_names_clash_and_room():
    disk = Disk.get()
    with Werf({"Downloads/same.txt": "old"}, start=False) as w:
        make(w, "two.zip", [("same.txt", "one"), ("same.txt", "two")])
        place = make(w, "old.zip", [("cafX.txt", "coffee")])
        place.write_bytes(place.read_bytes().replace(b"cafX.txt", b"caf\x82.txt"))
        big = make(w, "big.zip", [("big.bin", b"\0" * 200_000_000)])
        (disk.path / "big.zip").write_bytes(big.read_bytes())
        w.facts = {"disks": [disk.fact()]}
        w._facts()
        w.start()
        enter(w, "two.zip", "same.txt", "same 2.txt")
        w.select("same.txt")  # AC16
        w.key("f5")
        w.do('wait "ghost.replace:same.txt"')
        w.key("esc")
        w.path("Downloads/same.txt").unlink()
        w.key("cmd+a", "f5")  # AC18
        w.has("Downloads/same.txt", "one")
        w.has("Downloads/same 2.txt", "two")
        w.key("cmd+up")
        enter(w, "old.zip")  # AC19
        until(lambda: [n.replace("é", "é") for n in w.rows()] == ["café.txt"], f"{w.rows()}")
        w.key("cmd+a", "f5")
        w.has("Downloads/café.txt", "coffee")
        w.key("cmd+up")
        w.do('click "left:row:big.zip"')
        w.key("tab")
        w.do('click "sidebar:devices:2"')
        until(lambda: w.pane("right")["folder"] == str(disk.path), "not on the disk")
        w.do('click "right:row:big.zip"', "press menu:cmd.unzip")  # AC14
        w.says("zip.noRoom", disk="Stick", size="200,0 MB") if re.search(r"\d,\d+ MB", w.do('row "right:row:big.zip"')) else w.says("zip.noRoom", disk="Stick")
        w.key("tab")
        enter(w, "big.zip", "big.bin")
        w.select("big.bin")
        w.key("f5")
        time.sleep(0.5)
        w.says("zip.noRoom", disk="Stick")
        equal([n for n in os.listdir(disk.path) if not n.startswith(".")], ["big.zip"])


def us37_online_terminal_setting():
    with Werf(start=False) as w:
        make(w, "Cloud/Far.zip", ITEMS)
        make(w, "Near.zip", ITEMS)
        w.facts = {**drive(w, ("Cloud/Far.zip", 50_000_000))}
        w._facts()
        w.start()
        w.do('double "left:row:Cloud"', "wait left:row:Far.zip", 'double "left:row:Far.zip"', "wait zip.download.go")  # AC17
        w.key("return")  # Enter is Cancel
        w.missing("zip.download.go")
        equal((left(w)["zip"], w.seen("download")), (None, []))
        w.do('double "left:row:Far.zip"', "press zip.download.go", "wait left:row:letter.txt")
        equal(downloads(w), ["Far.zip"])
        w.do('click "places:1"')
        w.key("cmd+j")  # AC27
        tab = lambda: w.state()["lower"]["halves"][0]["tabs"][0]
        until(lambda: w.state()["lower"]["halves"][0]["tabs"], "no tab")
        until(lambda: tab()["pid"] and tab()["follows"], "no terminal")
        w.do('click "left:row:Near.zip"')
        enter(w, "Near.zip", "letter.txt")
        time.sleep(0.6)
        equal(tab()["folder"], str(w.home))
        w.key("cmd+j", "cmd+up")
        w.key("cmd+,")  # US-43/AC5
        w.do("press set.tab.lists", "press settings:zipInWerf")
        w.key("cmd+w")
        w.do("sleep 0.4")
        assert "left:row:Near.zip" in w.ids("left:row:"), (left(w)["folder"], w.ids("left:"))
        w.do('double "left:row:Near.zip"')
        until(lambda: [line["path"] for line in w.seen("opened")] == [str(w.path("Near.zip"))], "not given to macOS")
        equal(left(w)["zip"], None)


def us37_many():
    with Werf(start=False) as w:
        make(w, "many.zip", [(f"item {n:05}.txt", "x") for n in range(20_000)])
        w.start()
        enter(w, "many.zip")  # AC15
        until(lambda: left(w)["rows"] == 20_000, "not all there")
        ms = w.seen("time", what="zipShown")[0]["ms"]
        assert ms < 1000, ms
        # The time counts from this press, not from the opening of the folder before it.
        w.do('click "places:1"', 'wait "left:row:many.zip"', "sleep 1.5")
        enter(w, "many.zip")
        until(lambda: len(w.seen("time", what="zipShown")) == 2, "no second time")
        ms = w.seen("time", what="zipShown")[1]["ms"]
        assert ms < 1000, ms


def us37_cancel():
    with Werf(start=False) as w:
        make(w, "big.zip", [(f"f{n}", os.urandom(200_000)) for n in range(20)])
        w.facts = {"speed": 1_000_000}
        w._facts()
        w.start()
        w.do("wait left:row:big.zip", 'click "left:row:big.zip"', "press menu:cmd.unzip", "wait status.showQueue", "sleep 0.8")  # AC26
        w.do("press status.showQueue", "press queue.cancel")
        w.says("queue.cancelled", where=("notice:", "message", "queue"))
        equal((os.path.exists(w.path("big")), [n for n in os.listdir(w.home) if ".werf" in n]), (False, []))


# US-38


def inside(place):
    with zipfile.ZipFile(place) as zip:
        equal(zip.testzip(), None)
        return {info.filename: zip.read(info).decode() for info in zip.infolist() if not info.is_dir()}


def us38_make():
    with Werf({"Plan.txt": "plan", "b.txt": "b", "F/c.txt": "c", "F/café.txt": "x", "F/.DS_Store": "no", "Else/secret": "s"}, start=False) as w:
        w.write("F/run.sh", "#!/bin/sh\n").chmod(0o755)
        os.utime(w.path("F/c.txt"), (1_770_000_000, 1_770_000_000))
        os.symlink(w.path("Else"), w.path("F/link"))
        w.start()
        w.do('menu "left:row:Plan.txt"', "press context:cmd.zip")  # AC1
        w.has("Plan.zip")
        w.says("zip.made", name="Plan.zip")
        equal((inside(w.path("Plan.zip")), w.text("Plan.txt")), ({"Plan.txt": "plan"}, "plan"))
        w.key("cmd+z")  # AC5
        w.gone("Plan.zip")
        w.select("Plan.txt")
        w.key("cmd+k")  # AC7
        w.do('type ">zip"', "wait bar.line:1")
        w.key("return")
        w.has("Plan.zip")
        first = sum_of(w.path("Plan.zip"))
        w.select("Plan.txt")
        w.do("press menu:cmd.zip")  # AC8
        w.has("Plan 2.zip")
        equal(sum_of(w.path("Plan.zip")), first)
        w.select("Plan.txt", "b.txt", "F")
        w.do("press menu:cmd.zip", "wait rename.field")  # AC2
        w.has("Archive.zip")
        w.key("esc")
        w.write("out/", "")
        subprocess.run(["/usr/bin/ditto", "-xk", str(w.path("Archive.zip")), str(w.path("out"))], check=True)  # AC3, AC12
        equal(sorted(os.listdir(w.path("out/F"))), sorted(os.listdir(w.path("F")))[1:] if ".DS_Store" == sorted(os.listdir(w.path("F")))[0] else sorted(os.listdir(w.path("F"))))
        equal((w.text("out/F/c.txt"), os.access(w.path("out/F/run.sh"), os.X_OK), os.readlink(w.path("out/F/link"))), ("c", True, str(w.path("Else"))))
        assert abs(os.stat(w.path("out/F/c.txt")).st_mtime - 1_770_000_000) <= 2


def us38_boat():
    with Claude({"A/notes.txt": "a", "B/notes.txt": "b", "C/": "", "D/gone.txt": "g"}) as w:
        for folder in ("A", "B"):
            w.do(f'double "left:row:{folder}"', "wait left:row:notes.txt")
            w.select("notes.txt")
            w.do("press menu:cmd.putOnBoat")
            w.key("cmd+up")
            w.do("wait left:row:A")
        w.do('double "left:row:C"')
        until(lambda: left(w)["folder"].endswith("/C"), "not in C")
        w.do("press menu:boat.zip")  # AC4, AC9
        w.has("C/Archive.zip")
        equal(inside(w.path("C/Archive.zip")), {"notes.txt": "a", "notes 2.txt": "b"})
        equal(len(w.state()["boat"]["items"]), 2)
        w.key("esc")
        w.path("A/notes.txt").unlink()  # AC15
        until(lambda: any(i["missing"] for i in w.state()["boat"]["items"]), "not missing")
        w.do("press menu:boat.zip", "wait zip.missing.go")
        assert any("notes.txt" in text for text in w.ids("").values())
        equal(sorted(n for n in os.listdir(w.path("C")) if n != ".DS_Store"), ["Archive.zip"])
        w.do("press zip.missing.go")
        until(lambda: len([n for n in os.listdir(w.path("C")) if n.endswith(".zip")]) == 2, "no second zip")
        w.key("esc")
        s = w.outside("D", name="boat-shed")  # AC14
        s.tool("look")
        w.do(f'click "{w.notice("allow.yes")}"')
        s.tool("add_to_stack", paths=[str(w.path("D/gone.txt"))])
        until(lambda: any(i["byClaude"] for i in w.state()["boat"]["items"]), "not on the boat")
        w.do("press menu:boat.zip", "sleep 0.4")
        assert any("gone.txt" in text for text in w.ids("").values())
        equal(len([n for n in os.listdir(w.path("C")) if n.endswith(".zip")]), 2)
        w.key("esc")


def us38_what_goes_wrong():
    disk = Disk.get()
    for name in ("a.bin", "b.bin"):
        (disk.path / name).write_bytes(os.urandom(300_000))
    with Werf({"no.txt": "n", "ok.txt": "o", "Cloud/far.bin": "f"}, start=False) as w:
        w.path("no.txt").chmod(0)
        w.facts = {"disks": [disk.fact()], "fullAfter": {"disk": "Stick", "bytes": 100_000}, **drive(w, ("Cloud/far.bin", 7_000_000))}
        w._facts()
        w.start()
        w.select("no.txt", "ok.txt")  # AC11
        w.do("press menu:cmd.zip")
        w.says("zip.unread", name="no.txt")
        w.do('double "left:row:Cloud"', 'click "left:row:far.bin"', "press menu:cmd.zip", "wait zip.download.go")  # AC16
        w.do("press common.cancel")
        time.sleep(0.3)
        equal((w.seen("download"), os.listdir(w.path("Cloud"))), ([], ["far.bin"]))
        w.do('click "sidebar:devices:2"', "wait left:row:a.bin")
        w.key("cmd+a")
        until(lambda: left(w)["selected"] == ["a.bin", "b.bin"], "not selected")  # else the menu can still be grey
        w.do("press menu:cmd.zip")  # AC10
        w.do("wait status.paused", "press status.showQueue")
        until(lambda: any("Stick is full" in text for text in w.ids("").values()), "nobody says that the disk is full")
        names = lambda: sorted(n for n in os.listdir(disk.path) if not n.startswith(".") or ".partial" in n)
        equal(names(), ["a.bin", "b.bin"])
        w.do("press queue.cancel")
        until(lambda: names() == ["a.bin", "b.bin"], f"{names()}")


def us38_changes_and_cancel():
    with Werf(start=False) as w:
        for name in ("a.bin", "b.bin"):
            w.path(name).write_bytes(os.urandom(600_000))
        w.facts = {"speed": 400_000}
        w._facts()
        w.start()
        names = lambda: sorted(n for n in os.listdir(w.home) if n.endswith((".zip", ".partial")) or ".werf" in n)
        w.select("a.bin", "b.bin")
        w.do("press menu:cmd.zip", "wait status.showQueue", "sleep 0.5", "press status.showQueue", "press queue.cancel")  # AC6
        w.says("queue.cancelled", where=("notice:", "message", "queue"))
        equal(names(), [])
        w.key("esc")
        w.select("a.bin", "b.bin")
        w.do("press menu:cmd.zip", "sleep 0.5")
        with open(w.path("b.bin"), "ab") as file:  # AC13
            file.write(b"more")
        w.world(speed=None)
        w.says("zip.changed", name="b.bin")
        equal(names(), [])
