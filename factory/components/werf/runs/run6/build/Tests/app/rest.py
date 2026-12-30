"""US-12 to US-14: the keyboard, names, settings and data. See scenarios.py."""
import json, os, stat, subprocess, time
from werf import Werf, Failed, equal, until


def us12_filters():
    files = {f"n{i}.txt": "" for i in range(3)} | {"o1.log": "", "o2.log": "", "De\u0301ja\u0300 vu.txt": "", "box/x": ""}
    with Werf(files) as w:
        w.select("n0.txt", "n1.txt", "n2.txt", "o1.log", "o2.log")
        w.key("cmd+k")
        w.do("type .txt")
        w.key("return", "f5")
        w.has("Downloads/n2.txt")
        time.sleep(0.3)
        equal(sorted(os.listdir(w.path("Downloads"))), ["n0.txt", "n1.txt", "n2.txt"])
        w.key("esc")
        w.do("wait left:row:o1.log", "type déjà")
        until(lambda: len(w.rows()) == 1, "accents")
        w.key("esc")
        w.missing("bar.field")
        w.do("type box", 'double "left:row:box"', "wait left:row:x")
        w.missing("left:pane.filter")
        # AC5, AC7, AC9, AC13
        w.key("shift+cmd+g")
        w.expect("bar.field", "/")
        w.do("type no/such")
        w.key("return")
        w.says("one.noFolder", where=("one.", "message", "notice:"), path="/no/such")
        w.key("esc", "esc")
        w.missing("bar.field")
        w.do("type zzzz")
        w.expect("one.noMatch", "zzzz")
        w.expect("bar.line:1", "Find in files: zzzz")
        w.key("esc", "esc")
        w.key("cmd+k")
        w.do(f'type "{w.home}/n1.txt"')
        w.key("return")
        until(lambda: w.pane("left")["selected"] == ["n1.txt"] and w.pane("left")["folder"] == str(w.home), "not at the file")


def us12_finder_keys():
    with Werf({"a.txt": "a", "b.txt": "b", "box/": ""}) as w:
        w.key("cmd+a")
        until(lambda: len(w.pane("left")["selected"]) == 7, "not all")
        w.select("a.txt")
        w.key("cmd+c")
        w.do('double "left:row:box"')
        until(lambda: w.pane("left")["folder"].endswith("box"), "not in box")
        w.key("cmd+v")
        w.has("box/a.txt", "a")
        w.key("cmd+up")
        w.do("wait left:row:b.txt")
        until(lambda: w.pane("left")["selected"] == ["box"], "the folder it came from is not selected")
        w.select("b.txt")
        w.key("cmd+x")
        w.do('double "left:row:box"', "wait left:row:a.txt")
        w.key("cmd+v")
        w.has("box/b.txt", "b")
        w.gone("b.txt")
        w.key("cmd+t")
        w.do("wait left:tab:2")
        w.key("cmd+w")
        w.missing("left:tab:2")


def us13_cut_and_quit():
    with Werf({"a.txt": "a"}) as w:
        w.select("a.txt")
        w.key("cmd+x")
        w.quit()
        w.has("a.txt", "a")


def us12_all_menus():
    """Every line of the menus has an identifier and a command, and every command a line in the settings."""
    with Werf({"a.txt": ""}) as w:
        lines = w.ids("menu:")
        assert len(lines) > 45, len(lines)
        w.key("cmd+,")
        w.do("wait settings:ghostItems", "press set.tab.keys")
        for command in ("selectAll", "copy", "cut", "paste", "trash", "newFolder", "duplicate", "up", "newTab"):
            w.do(f"wait settings:key:{command}")


def us13_open_and_share():
    files = {"a.txt": "a", "$(touch made-up).txt": "", "New file.txt": "mine", "Tool.app/Contents/Info.plist": ""}
    with Werf(files) as w:
        w.select("a.txt")
        w.key("cmd+down")
        until(lambda: w.seen("opened", path=str(w.path("a.txt"))), "not opened")
        w.do('double "left:row:$(touch made-up).txt"')
        until(lambda: w.seen("opened", path=str(w.path("$(touch made-up).txt"))), "not opened")
        w.do('double "left:row:Tool.app"')
        until(lambda: w.seen("started"), "not started")
        equal(w.pane("left")["folder"], str(w.home))
        w.do('menu "left:row:a.txt"', "press context:cmd.showInFinder")
        until(lambda: w.seen("revealed", path=str(w.path("a.txt"))), "not shown")
        w.do('menu "left:row:a.txt"', "press context:cmd.share")
        until(lambda: w.seen("share", paths=[str(w.path("a.txt"))]), "no share menu")
        # AC2, and the free name
        w.do("menu left:list", "press context:cmd.newTextFile")
        w.has("New file 2.txt", "")
        w.do("wait rename.field")
        w.key("esc")
        equal(w.text("New file.txt"), "mine")
        # AC9
        w.select("a.txt", "New file.txt")
        w.do('menu "left:row:a.txt"', "press context:cmd.copyPath")
        w.says("msg.pathCopied.many", n=2)
        # AC14
        w.select("a.txt")
        w.key("return")
        w.do("wait rename.field", "type x/y")
        w.key("return")
        w.do("wait name.slash")
        w.key("esc")
        w.has("a.txt")


def us13_typing_and_rights():
    with Werf({"a.txt": "a", "b.txt": "b", "ro/": ""}) as w:
        w.select("a.txt")
        w.key("f6")
        w.gone("a.txt")
        w.select("b.txt")
        w.key("return")
        w.do("wait rename.field", "type new")
        w.key("cmd+z")
        time.sleep(0.3)
        w.has("Downloads/a.txt")
        assert not w.path("a.txt").exists()
        w.key("esc")
        w.missing("rename.field")
        os.chmod(w.path("ro"), 0o555)
        w.do('double "left:row:ro"')
        until(lambda: w.pane("left")["folder"].endswith("ro"), "not in ro")
        w.do("menu left:list", "press context:cmd.newFolder")
        w.says("name.failed", where=("name.", "message", "notice:"), folder="ro")
        equal(os.listdir(w.path("ro")), [])
        os.chmod(w.path("ro"), 0o755)


def us14_values_and_restart():
    with Werf({f"{i}.txt": "" for i in range(4)}) as w:
        w.key("cmd+,")
        w.do('click "settings:ghostItems"')
        w.key("cmd+a")
        w.do("type 3")
        w.key("return")
        until(lambda: any(e["id"] == "ghostItems" and e["value"] == 3 for e in (w.config("settings") or {"entries": []})["entries"]), "not saved")
        w.do("press set.tab.keys", 'press "settings:key:secondPane"')
        # Option-Cmd-J is not free: it opens a new Claude tab (NAVIGATION.md), so the old key stays.
        w.key("opt+cmd+j")
        w.expect("set.keys.taken", "⌥⌘J already belongs to New Claude Tab")
        w.expect("settings:key:secondPane", "⌘\\")
        w.do('press "settings:key:secondPane"')
        w.key("cmd+u")
        w.expect("settings:key:secondPane", "⌘U")
        w.key("cmd+w")
        w.missing("settings:key:secondPane")
        w.select("0.txt", "1.txt", "2.txt", "3.txt")
        w.key("f5")
        w.do("wait ghost.copy")
        w.key("esc")
        w.missing("ghost.go")
        w.key("cmd+\\")
        time.sleep(0.2)
        assert w.pane("right")["shown"]
        w.key("cmd+u")
        until(lambda: not w.pane("right")["shown"], "the new key does nothing")
        w.key("cmd+u")
        until(lambda: w.pane("right")["shown"], "the new key does not bring the pane back")
        w.quit()
        w.start()
        w.key("cmd+u")
        until(lambda: not w.pane("right")["shown"], "still shown")


def us14_files():
    with Werf({"box/": ""}) as w:
        w.command("killAtSave", file="places", point="before")
        w.do('menu "left:row:box"', "press context:cmd.addPlace")
        until(lambda: w.app.poll() is not None, "not killed", 8)
        w.stop(kill=False)
        w.start()
        w.expect("places:5", "Applications")
        w.missing("places:6", 0.5)
        # AC14
        w.world(holdSaves=["settings"])
        w.key("cmd+,")
        w.do('click "settings:ghostItems"')
        w.key("cmd+a")
        w.do("type 7")
        w.key("return")
        places = w.config("places") or {"format": "werf.places", "version": 1, "entries": []}
        places["entries"].append({"id": "synced", "name": "Synced", "folder": str(w.path("box")), "changed": "2099-01-01T00:00:00Z"})
        (w.folder / "config/new").write_text(json.dumps(places))
        os.chmod(w.folder / "config/new", 0o600)
        os.rename(w.folder / "config/new", w.folder / "config/places.json")
        until(lambda: any("Synced" in t for t in w.ids("places:").values()), "not read")
        w.expect("settings:ghostItems", "7")
        w.world(holdSaves=[])
        until(lambda: any(e["id"] == "ghostItems" and e["value"] == 7 for e in (w.config("settings") or {"entries": []})["entries"]), "not saved")
        # AC15
        for top in ("config", "state"):
            for folder, _, names in os.walk(w.folder / top):
                equal(stat.S_IMODE(os.stat(folder).st_mode) & 0o077, 0)
                for name in names:
                    equal((name, stat.S_IMODE(os.lstat(os.path.join(folder, name)).st_mode) & 0o077), (name, 0))


def us14_log_and_time():
    with Werf(start=False) as w:
        odd = w.write("odd-zebra-91.txt", "x")
        os.utime(odd, (1777644000, 1777644000))  # 2026-05-01T14:00:00Z
        w.facts = {"now": "2026-05-01T14:10:00Z", "timeZone": "UTC"}
        w._facts()
        w.start()
        w.row("left:row:odd-zebra-91.txt", "14:00")
        w.world(timeZone="Etc/GMT-1")
        w.row("left:row:odd-zebra-91.txt", "15:00")
        w.select("odd-zebra-91.txt")
        w.key("f5")
        w.has("Downloads/odd-zebra-91.txt")
        w.key("return")
        w.do("wait rename.field", "type quokka-17")
        w.key("return")
        w.has("quokka-17.txt")
        w.do("wait left:row:quokka-17.txt")
        w.key("cmd+delete")
        w.gone("quokka-17.txt")
        time.sleep(0.3)
        text = "".join(p.read_text() for p in (w.folder / "state").rglob("*.log*"))
        assert text and "zebra" not in text and "quokka" not in text and str(w.home) not in text, text[-600:]
        for word in ("copy", "rename", "trash"):
            assert word in text, text[-600:]


def us14_labels():
    """Every control has a label that is not only its identifier."""
    with Werf({"a.txt": "", ".hid": "", "box/": ""}) as w:
        bare = [name for name, words in w.ids("").items() if name and not words.strip(" |")]
        bare = [n for n in bare if not n.startswith("_") and n not in ("size", "changed", "kind", "added", "created")]
        equal(bare, [])


def us14_release():
    from werf import WORK
    info = subprocess.run(["plutil", "-p", WORK / "build/Werf.app/Contents/Info.plist"], capture_output=True, text=True).stdout
    assert '"LSMinimumSystemVersion" => "27.0"' in info, info
    subprocess.run(["codesign", "--verify", "--strict", WORK / "build/Werf.app"], check=True)
