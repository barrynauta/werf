"""US-1 to US-5: places, finding, panes, window, sidebar. See scenarios.py."""
import json, os, time
from werf import Werf, Disk, Failed, equal, until


def open_place(w, n):
    w.do(f'click "places:{n}"')


def us01_downloads_newest_first():
    with Werf({"Downloads/old.txt": "", "Downloads/box/": ""}) as w:
        time.sleep(1.1)
        w.write("Downloads/new.txt")
        open_place(w, 2)
        until(lambda: len(w.rows()) == 3 and w.rows()[:2] == ["box", "new.txt"], "not newest first")


def us01_drops_and_clouds():
    with Werf(start=False) as w:
        for name in ("pCloud", "iCloud", "Other"):
            w.write(f"clouds/{name}/{name}.txt")
        w.write("a.txt", "a")
        w.write("b.txt", "b")
        w.write("clouds/iCloud/far.txt", "far")
        clouds = [{"name": n, "folder": str(w.path(f"clouds/{n}")), "available": n != "Other",
                   "onlineOnly": [{"path": str(w.path("clouds/iCloud/far.txt")), "bytes": 3000}] if n == "iCloud" else []}
                  for n in ("iCloud", "pCloud", "Other")]
        w.facts = {"cloud": clouds}
        w._facts()
        w.start()
        # US-5/AC1 and US-1/AC2: a drive has a button at the first start.
        w.expect("places:6", "iCloud")
        w.do('drag "left:row:a.txt" "places:7"')
        w.has("clouds/pCloud/a.txt", "a")
        w.gone("a.txt")
        w.expect("message", "a.txt moved to pCloud")
        equal(w.pane("left")["folder"], str(w.home))
        # AC7
        w.key("cmd+z")
        w.has("a.txt", "a")
        # AC8, AC9
        w.do('click "sidebar:cloud:1"', 'wait "left:row:far.txt"')
        w.do('wait onlineOnly')
        w.do('click "sidebar:cloud:2"', 'wait "left:row:pCloud.txt"')
        w.missing("onlineOnly")
        # AC10
        w.expect("sidebar:cloud:3", "not available")
        w.do('click "sidebar:cloud:3"')
        w.says("side.driveUnavailable.help", drive="Other")
        # AC11
        open_place(w, 1)
        w.do("wait left:row:a.txt", 'drag "left:row:a.txt" "places:1"')
        w.says("msg.alreadyHere", name="a.txt", folder="Home")
        # AC5
        w.write("clouds/pCloud/a.txt", "old")
        w.do('drag "left:row:a.txt" "places:7"', 'wait "right:ghost:a.txt"', "wait right:tab:2")
        equal(w.text("clouds/pCloud/a.txt"), "old")
        w.key("esc")
        w.missing("ghost.cancel")


def us01_into_itself_and_hidden_pane():
    with Werf({"box/in/x.txt": "", "a.txt": "new", "Documents/a.txt": "old"}) as w:
        w.select("box")
        w.command("drop", **{"from": "finder", "items": [{"file": str(w.path("box"))}], "onto": {"folder": str(w.path("box/in"))}})
        w.says("msg.intoItself")
        w.key("cmd+\\")
        until(lambda: not w.pane("right")["shown"], "still shown")
        w.do('drag "left:row:a.txt" "places:3"', 'wait "right:ghost:a.txt"')
        equal(w.pane("right")["folder"], str(w.home / "Documents"))
        equal(w.text("Documents/a.txt"), "old")


def us01_other_disk_and_eleven():
    disk = Disk.get()
    files = {f"many/n{i:02}": "" for i in range(11)} | {"a.txt": "a"}
    with Werf(files, start=False) as w:
        w.facts = {"disks": [disk.fact()]}
        w._facts()
        (w.folder / "config/places.json").write_text(json.dumps({"format": "werf.places", "version": 1, "entries": [
            {"id": "one", "name": "Stick", "folder": str(disk.path), "changed": "2026-01-01T00:00:00Z"},
            {"id": "two", "name": "Docs", "folder": str(w.home / "Documents"), "changed": "2026-01-01T00:00:00Z"}]}))
        w.start()
        w.expect("places:1", "Stick")
        w.do('drag "left:row:a.txt" "places:1"')
        until(lambda: (disk.path / "a.txt").exists(), "not copied")
        w.has("a.txt")
        w.do('double "left:row:many"', "wait left:row:n00")
        w.key("cmd+a")
        w.do('drag "left:row:n00" "places:2"')
        until(lambda: len(w.ids("right:ghost:")) == 11, "no eleven")
        equal(list((w.home / "Documents").iterdir()), [])


def us02_scope_kind_and_more():
    with Werf(start=False) as w:
        files = []
        for i in range(250):
            files.append({"path": str(w.write(f"Documents/many/m{i:03}.txt")), "text": "bulk"})
        for name in ("one.pdf", "two.pdf", "three.txt"):
            files.append({"path": str(w.write(f"Documents/{name}", "x")), "text": "notice period"})
        os.utime(w.path("Documents/two.pdf"), (1.6e9, 1.6e9))
        files.append({"path": str(w.write("Downloads/out.txt", "x")), "text": "elsewhere"})
        made = str(w.write("Documents/made-up.txt"))
        files.append({"path": made})
        w.facts = {"search": {"mode": "fixed", "files": files}}
        w._facts()
        w.start()
        open_place(w, 3)
        w.do("wait left:row:one.pdf", 'type "notice period"')
        w.expect("bar.line:1", "Find in files: notice period")
        w.do('press "bar.line:1"', "wait bar.result:3")
        w.do("press bar.kind", 'press "one.kind.pdf"')
        w.missing("bar.result:3")
        w.do("press bar.date", 'press "one.date.week"')
        w.missing("bar.result:2")
        w.expect("bar.result:1", "one.pdf")
        w.key("esc", "esc")
        w.missing("bar.field")
        # AC2, AC4: the whole Mac, and Enter goes to the folder.
        w.do("type elsewhere", 'press "bar.line:1"')
        w.expect("one.nothingFolder", "elsewhere")
        w.do("press bar.scope")
        w.expect("bar.result:1", "out.txt")
        w.key("return")
        until(lambda: w.pane("left")["selected"] == ["out.txt"], "not selected")
        # AC11
        open_place(w, 3)
        w.do("wait left:row:many", "type bulk", 'press "bar.line:1"', "wait bar.result:5")
        w.expect("one.more", "50 more")
        w.key("esc", "esc")


def us02_plain_words():
    with Werf(start=False) as w:
        w.facts = {"search": {"mode": "fixed", "files": [{"path": str(w.write("made-up.txt"))}, {"path": str(w.write("gone word.txt"))}]}}
        w._facts()
        w.start()
        w.key("cmd+k")
        w.do("type x", """type "'* || kMDItemFSName == '*" """)
        w.do('press "bar.line:1"', "wait one.nothingFolder")
        query = w.seen("search")[-1]
        equal(query["words"], "x'* || kMDItemFSName == '*")
        w.key("esc", "esc")
        w.missing("bar.field")
        w.do("type gone", 'press "bar.line:1"', 'wait bar.result:1')
        os.remove(w.path("gone word.txt"))
        w.key("return")
        w.says("one.fileGone", where=("message", "notice:", "one."), name="gone word.txt")
        equal(w.pane("left")["folder"], str(w.home))


def us02_silent_and_not_indexed():
    disk = Disk.get()
    disk.write("d.txt")
    facts = {"search": {"mode": "silent"}, "now": "2026-05-01T10:00:00Z", "disks": [disk.fact(indexed=False)]}
    with Werf({"a.txt": ""}, facts) as w:
        w.do("type a", 'press "bar.line:1"')
        w.do("wait bar.scope")
        w.expect("one.searching", "Searching")
        w.world(now="2026-05-01T10:00:11Z")
        w.expect("one.noAnswer", "Spotlight does not answer")
        w.key("esc", "esc")
        w.do('click "sidebar:devices:2"', 'wait "left:row:d.txt"', "type xyz", 'press "bar.line:1"')
        w.expect("one.notIndexed", "Spotlight does not index Stick")


def us02_online_result():
    with Werf(start=False) as w:
        far = str(w.write("far.txt", "far"))
        w.facts = {"search": {"mode": "fixed", "files": [{"path": far, "text": "harbour"}]},
                   "cloud": [{"name": "C", "folder": str(w.home), "onlineOnly": [{"path": far, "bytes": 3000}]}]}
        w._facts()
        w.start()
        w.do("wait left:row:far.txt", "type harbour", 'press "bar.line:1"', "wait bar.result:1")
        until(lambda: any("online" in words.lower() for name, words in w.ids("").items() if name.startswith(("bar.result:1", "onlineOnly"))), "no mark")
        equal(w.seen("download"), [])


def us02_quick_look():
    page = "<html><body>Hello page<img src='http://127.0.0.1:9/x.png'></body></html>"
    with Werf({"page.html": page, "far.txt": "", "plain.txt": "plain words"}, start=False) as w:
        w.facts = {"cloud": [{"name": "C", "folder": str(w.home), "onlineOnly": [{"path": str(w.home / "far.txt"), "bytes": 3000}]}]}
        w._facts()
        w.start()
        w.select("plain.txt")
        w.key("space")
        w.do("wait quicklook")
        w.key("space")
        w.missing("quicklook")
        w.select("far.txt")
        w.key("space")
        w.do("wait quicklook")
        w.do("wait look.onlineOnly")
        w.key("space")
        w.missing("quicklook")
        equal(w.seen("download"), [])
        time.sleep(0.5)  # the closing panel fades
        w.select("page.html")
        w.do('menu "left:row:page.html"', "press context:cmd.quickLook", "wait quicklook")
        w.expect("quicklook.text", "Hello page")


def us03_path_back_sort():
    with Werf({"A/B/C/D/x.txt": "", "A/B/big.txt": "12345", "A/B/small.txt": "1", "A/B/b/": ""}) as w:
        for name in "ABCD":
            w.do(f'double "left:row:{name}"')
            w.do('wait "left:row:' + {"A": "B", "B": "C", "C": "D", "D": "x.txt"}[name] + '"')
        parts = w.ids("left:path:")
        b = next(n for n, words in parts.items() if words.split(" | ")[0].strip() == "B")
        w.do(f'click "{b}"', "wait left:row:C")
        equal(w.pane("left")["pathHighlight"], int(b.split(":")[2]))
        w.key("cmd+[")
        w.do("wait left:row:x.txt")
        w.key("cmd+[")
        w.do("wait left:row:D")
        w.key("cmd+]")
        w.do("wait left:row:x.txt", f'click "{b}"' if b in w.ids("left:path:") else "key cmd+[")
        w.do('click "places:1"', "wait left:row:A", 'double "left:row:A"', "wait left:row:B", 'double "left:row:B"', "wait left:row:small.txt")
        w.do('click "left:column:size"')
        until(lambda: w.pane("left")["sort"]["column"] == "size", "not by size")
        up = [r for r in w.rows() if r.endswith("txt")]
        w.do('click "left:column:size"')
        until(lambda: [r for r in w.rows() if r.endswith("txt")] == up[::-1], "not reversed")
        equal(w.rows()[:2], ["b", "C"] if w.rows()[0] == "b" else ["C", "b"])
        # AC9: a column of this folder; both stay after a restart.
        w.do('right "left:column:size"', 'press "col.added"')
        until(lambda: "added" in w.pane("left")["columns"], "no column")
        order = w.pane("left")["sort"]
        w.quit()
        w.start()
        w.do("wait left:row:small.txt")
        equal(w.pane("left")["sort"], order)
        assert "added" in w.pane("left")["columns"]
        w.do('click "places:1"', "wait left:row:A")
        equal(w.pane("left")["sort"], {"column": "name", "ascending": True})
        # AC6
        w.key("cmd+t")
        w.do("wait left:tab:2")
        w.expect("left:back", "(grey)")
        w.expect("left:forward", "(grey)")


def us03_active_pane():
    with Werf({"a.txt": "", "Downloads/b.txt": "", "Downloads/c.txt": ""}) as w:
        w.select("a.txt")
        w.select("b.txt", "c.txt", side="right")
        equal(w.pane("left")["selected"], ["a.txt"])
        w.do('click "left:row:a.txt"')
        w.key("tab")
        until(lambda: w.pane("right")["active"], "not active")
        state = w.state()["panes"]
        assert state["right"]["titleBold"] and state["right"]["headerColoured"] and state["right"]["strength"] == 100
        assert not state["left"]["titleBold"] and 70 <= state["left"]["strength"] < 100, state["left"]


def us03_sizes_hidden_outside():
    with Werf({"box/x": "12345", "box/y": "12345", ".hid": "", "a": "", "b": ""}, start=False) as w:
        w.facts = {"holdCounting": [str(w.home / "box")]}
        w._facts()
        w.start()
        w.row("left:row:box", "counting")
        w.world(holdCounting=[])
        w.row("left:row:box", "10 bytes")
        w.key("cmd+k")
        w.do('type ">folder siz"', "wait bar.line:1")
        w.key("return")
        until(lambda: "bytes" not in w.do('row "left:row:box"'), "size is shown")
        w.do("press toolbar:tool.hidden", 'wait "left:row:.hid"')
        w.expect("toolbar:tool.hidden", "on")
        w.write("new")
        os.rename(w.path("a"), w.path("renamed"))
        os.remove(w.path("b"))
        w.do("wait left:row:new 2", "wait left:row:renamed 2")
        w.missing("left:row:b", 1)
        w.missing("left:row:a", 1)


def us03_protected():
    with Werf({"box/secret/x": ""}, start=False) as w:
        w.facts = {"protected": [str(w.home / "box/secret")]}
        w._facts()
        w.start()
        w.do('double "left:row:box"', "wait left:row:secret", 'double "left:row:secret"')
        w.says("msg.noAccess", folder="secret")
        equal(w.pane("left")["folder"], str(w.home / "box"))
        w.do("press common.openPrivacy")
        until(lambda: w.seen("systemSetting", which="fullDiskAccess"), "no setting")


def us03_protected_by_path():
    with Werf({"box/secret/x": ""}, start=False) as w:
        w.facts = {"protected": [str(w.home / "box/secret")]}
        w._facts()
        w.start()
        w.key("shift+cmd+g")
        w.do(f'type "{str(w.home)[1:]}/box/secret"')
        w.key("return")
        w.says("msg.noAccess", folder="secret")
        equal(w.pane("left")["folder"], str(w.home))
        w.do("press common.openPrivacy")
        until(lambda: w.seen("systemSetting", which="fullDiskAccess"), "no setting")


def us03_gone_folders():
    disk = Disk.get("Gone")
    disk.write("in/x.txt")
    with Werf({"A/B/x.txt": ""}, {"disks": [disk.fact()]}) as w:
        w.do('double "left:row:A"', "wait left:row:B", 'double "left:row:B"', "wait left:row:x.txt", 'click "places:1"', "wait left:row:A")
        os.remove(w.path("A/B/x.txt"))
        os.rmdir(w.path("A/B"))
        w.key("cmd+[")
        until(lambda: w.pane("left")["folder"] == str(w.home / "A"), "not in A")
        w.says("msg.folderGone", folder="B")
        w.do('click "sidebar:devices:2"', "wait left:row:in", 'double "left:row:in"', "wait left:row:x.txt")
        w.world(disks=[])
        until(lambda: w.pane("left")["folder"] == str(disk.folder), "not above the disk")
        w.says("msg.diskGone", disk="Gone")


def us03_exfat_and_selection():
    disk = Disk.get("Card", "ExFAT", "20m")
    photo = disk.write("photo.jpg", "x")
    import subprocess
    subprocess.run(["xattr", "-w", "com.apple.metadata:_kMDItemUserTags", "Red", str(photo)], check=True)
    assert (disk.path / "._photo.jpg").exists()
    with Werf({"a": "1", "b": "22", "c": "333"}, {"disks": [disk.fact()]}) as w:
        w.do("press toolbar:tool.hidden", 'click "left:column:size"')
        w.select("a", "b")
        w.write("a", "1" * 99)
        until(lambda: [r for r in w.rows() if r in "abc"][-1] == "a", "a did not move")
        equal(sorted(w.pane("left")["selected"]), ["a", "b"])
        w.do('click "sidebar:devices:2"', "wait left:row:photo.jpg")
        assert not [r for r in w.rows() if r.startswith("._")], w.rows()


def us03_online_size():
    with Werf(start=False) as w:
        items = [{"path": str(w.write(f"box/{i}")), "bytes": 10_000_000} for i in range(3)]
        w.facts = {"cloud": [{"name": "C", "folder": str(w.home), "onlineOnly": items}]}
        w._facts()
        w.start()
        w.row("left:row:box", "30", "0 MB")
        equal(w.seen("download"), [])


def us04_divider():
    with Werf() as w:
        w.do('hold "divider" "right:list" 0.4', "drop")
        until(lambda: w.pane("left")["width"] > w.pane("right")["width"] + 50, "not wider")
        w.do("double divider")
        until(lambda: abs(w.pane("left")["width"] - w.pane("right")["width"]) <= 1, "not equal")
        w.do('drag "divider" "right:list" 0.99')
        until(lambda: w.pane("right")["width"] == 280, "not 280")
        columns = w.ids("right:column:")
        assert "right:column:name" in columns and len(columns) < 4, columns
        w.key("cmd+k")
        w.do('type ">equal"', "wait bar.line:1")
        w.key("return")
        until(lambda: abs(w.pane("left")["width"] - w.pane("right")["width"]) <= 1, "not equal")
        first = w.state()["window"]["sidebarWidth"]
        w.do('drag "sidebar.edge" "left:list" 0.2')
        until(lambda: w.state()["window"]["sidebarWidth"] > first + 20, "sidebar not wider")
        w.do('double "sidebar.edge"')
        until(lambda: w.state()["window"]["sidebarWidth"] == first, "sidebar not as at first")
        w.do("press toolbar:tool.sidebar")
        w.missing("sidebar")
        w.expect("toolbar:tool.sidebar", "off")


def us04_narrow_window():
    with Werf() as w:
        w.do('drag "sidebar.edge" "left:list" 0.3')
        w.quit()
        place = next(p for p in w.folder.rglob("window.json"))
        layout = json.loads(place.read_text())
        text = json.dumps(layout)
        print("     ", text[:600]) if os.environ.get("WERF_SHOW") else None
        def narrow(value):
            if isinstance(value, dict):
                return {k: 300 if k == "width" and "height" in value else narrow(v) for k, v in value.items()}
            return [narrow(v) for v in value] if isinstance(value, list) else value
        assert narrow(layout) != layout, text
        place.write_text(json.dumps(narrow(layout)))
        w.start()
        state = w.state()
        assert state["window"]["sidebarWidth"] >= 160, state["window"]
        for side in ("left", "right"):
            assert state["panes"][side]["shown"] and state["panes"][side]["width"] >= 280, state["panes"][side]


def us04_tabs():
    with Werf({"A/a": "", "B/b": "", "C/c": ""}) as w:
        w.do('menu "left:row:B"', "press context:cmd.openNewTab", "wait left:tab:2", "wait left:row:b")
        equal([os.path.basename(t["folder"]) for t in w.pane("left")["tabs"]], ["home", "B"])
        w.do('click "left:tab:1"', "wait left:row:C")
        w.key("cmd+\\")
        until(lambda: not w.pane("right")["shown"], "still shown")
        w.do('menu "left:row:C"', "press context:cmd.openOtherPane", "wait right:row:c")
        equal([os.path.basename(t["folder"]) for t in w.pane("right")["tabs"]], ["Downloads", "C"])
        w.do('click "left:tab:2"', "wait left:row:b")
        w.key("cmd+w")
        w.missing("left:tab:2")
        w.do("wait left:row:C")


def us04_restart_with_gone_folder():
    with Werf({"A/a": "", "B/b/x": "", "C/c": ""}) as w:
        for name in "AB":
            w.do('click "places:1"', f"wait left:row:{name}", f'menu "left:row:{name}"', "press context:cmd.openNewTab", f"wait left:row:{name.lower()}")
        w.do('double "left:row:b"', "wait left:row:x")
        w.quit()
        os.remove(w.path("B/b/x"))
        os.rmdir(w.path("B/b"))
        w.start()
        w.says("msg.folderGone", folder="b")
        equal(w.pane("left")["folder"], str(w.home / "B"))
        equal([os.path.basename(t["folder"]) for t in w.pane("left")["tabs"]], ["home", "home", "B"])
        # US-4/AC10
        w.key("cmd+\\")
        until(lambda: not w.pane("right")["shown"], "still shown")
        (w.home / "Downloads").rmdir()
        w.key("cmd+\\")
        until(lambda: w.pane("right").get("folder") == str(w.home), "not the nearest folder")


def us05_finder_and_sections():
    with Werf({f"f{i:02}/x": "" for i in range(12)} | {"FA/": "", "FB/": ""}, start=False) as w:
        w.facts = {"finder": {"readable": True, "favorites": [str(w.home / "FA")], "recent": []}}
        w._facts()
        w.start()
        w.expect("sidebar:favorites:1", "FA")
        w.world(finder={"readable": True, "favorites": [str(w.home / "FA"), str(w.home / "FB")], "recent": []})
        w.expect("sidebar:favorites:2", "FB")
        # AC8: between A and B.
        w.do('hold "left:row:f00" "sidebar:favorites:2" 0.5 0.05')
        until(lambda: w.state()["window"]["dropLine"] == {"in": "favorites", "before": 2}, "no line")
        w.do("drop")
        w.expect("sidebar:favorites:2", "f00")
        w.expect("sidebar:favorites:3", "FB")
        # AC16
        w.do('drag "left:row:f00" "sidebar:favorites:3" 0.5 0.95')
        w.says("side.favoriteAlready", name="f00")
        # AC9
        w.do('menu "sidebar:favorites:2"', "press context:cmd.remove.favorite")
        w.missing("sidebar:favorites:3")
        assert w.path("f00").is_dir()
        # AC10
        w.world(finder={"readable": False, "favorites": [], "recent": []})
        w.says("side.favoritesOld", where=("side.", "sidebar", "message", "notice:"))
        w.expect("sidebar:favorites:2", "FB")
        # AC11, AC12
        w.do('menu "sidebar:recent"', "press context:cmd.hideSection")
        w.missing("sidebar:recent")
        for section in ("favorites", "devices"):
            w.do(f'menu "sidebar:{section}"', "press context:cmd.hideSection")
            w.missing(f"sidebar:{section}")
        w.do("menu sidebar", 'press context:cmd.showSection "Favorites"', "wait sidebar:favorites:2")
        w.quit()
        w.start()
        w.missing("sidebar:recent", 1)
        w.do("wait sidebar:favorites")


def us05_recent_ten():
    with Werf({f"f{i:02}/x": "" for i in range(12)}) as w:
        for i in range(12):
            w.do(f'double "left:row:f{i:02}"', "wait left:row:x", 'click "places:1"', "wait left:row:f00")
        def rows():
            return {k: v for k, v in w.ids("sidebar:recent:").items() if k.rsplit(":", 1)[1].isdigit()}
        until(lambda: len(rows()) == 10, "not ten")
        names = [words.split(" | ")[0] for words in rows().values()]
        assert "f11" in names and "f01" not in names, names


def us05_missing_and_broken():
    with Werf({"P/": ""}, start=False) as w:
        w.facts = {"finder": {"readable": True, "favorites": [str(w.home / "P")], "recent": []}}
        w._facts()
        (w.folder / "config/places.json").write_text(json.dumps({"format": "werf.places", "version": 1, "entries": [
            {"id": "a", "name": "Lost", "folder": str(w.home / "lost"), "changed": "2026-01-01T00:00:00Z"}]}))
        (w.folder / "config/favorites.json").write_text("no json at all")
        w.start()
        w.expect("places:1", "Lost, folder is missing")
        w.expect("sidebar:favorites:1", "P")
        w.says("data.broken", what="favorites")
        kept = [p for p in (w.folder / "config").iterdir() if p.name.startswith("favorites") and p.read_text() == "no json at all"]
        equal(len(kept), 1)
        assert kept[0].name != "favorites.json"


def us05_eject():
    disk = Disk.get()
    disk.write("d.txt", "d" * 1000)
    with Werf({"a.txt": "a" * 100000, "file.txt": ""}, {"disks": [disk.fact(usedBy="Word")], "speed": 0}) as w:
        w.do('drag "left:row:file.txt" "places:1" 0.02')
        w.says("places.onlyFolders")
        w.do('press "sidebar:devices:2:eject"')
        w.says("side.ejectOther", disk="Stick")
        w.world(disks=[disk.fact()])
        w.key("tab")
        w.do('click "sidebar:devices:2"', "wait right:row:d.txt")
        w.select("a.txt")
        w.key("f5")
        w.do("wait status.showQueue")
        w.do('press "sidebar:devices:2:eject"')
        w.says("side.ejectBusy", disk="Stick")
        equal(w.seen("ejected"), [])
        w.world(speed=None)
        until(lambda: (disk.path / "a.txt").exists(), "not copied")
        until(lambda: not w.ids("status.copying"), "still runs")
        time.sleep(0.3)
        w.do('press "sidebar:devices:2:eject"')
        until(lambda: w.seen("ejected", disk="Stick"), "not ejected")
        w.missing("sidebar:devices:2")
        w.says("side.ejected", disk="Stick")
