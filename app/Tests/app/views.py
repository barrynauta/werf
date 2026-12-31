"""US-26, US-28 to US-32 and US-34: Info, folding, icons and columns, groups, tags, themes, workspaces."""
import json, os, plistlib, subprocess, time
from claude import Claude
from preview import drive, look, shows
from sessions import allowed
from things import Server, photo, png
from werf import TEXTS, Disk, Failed, Werf, equal, until


def tags_on(path):
    """The tags on the disk, as Finder reads them."""
    answer = subprocess.run(["/usr/bin/xattr", "-px", "com.apple.metadata:_kMDItemUserTags", str(path)], capture_output=True, text=True)
    return [tag.split("\n")[0] for tag in plistlib.loads(bytes.fromhex(answer.stdout))] if answer.returncode == 0 else []


def tag(path, *names):
    data = plistlib.dumps(list(names), fmt=plistlib.FMT_BINARY).hex()
    subprocess.run(["/usr/bin/xattr", "-wx", "com.apple.metadata:_kMDItemUserTags", data, str(path)], check=True)


def info(w):
    return w.state()["info"]


def front(w, half):
    return next(t for t in w.state()["lower"]["halves"][half]["tabs"] if t["front"])


# US-26


def us26_info():
    with Werf({"a.txt": "x" * 1000, "b.txt": "x" * 2000, "c.txt": "x" * 3000, "F/one/x.bin": "x" * 5000, "F/y.bin": "x" * 100}, start=False) as w:
        w.facts = {"holdCounting": [str(w.home / "F")], "metadata": {str(w.home / "a.txt"): {"kMDItemAcquisitionModel": "Harbour Cam 2", "kMDItemPixelWidth": 640, "kMDItemWhereFroms": ["https://example.org/a.txt"]}}}
        w._facts()
        w.start()
        w.do('menu "left:row:a.txt"', "press context:cmd.getInfo")  # AC6
        until(lambda: w.state()["lower"]["shown"], "no lower area")
        equal(front(w, 1)["kind"], "info")
        until(lambda: info(w)["path"] == str(w.path("a.txt")), "another file")
        equal((info(w)["size"], info(w)["counting"]), (1000, False))
        for field in ("size", "created", "changed", "added", "opened", "kind", "path", "tags", "rights"):  # AC1
            w.do(f"wait info.value:{field}")
        w.expect("info.value:path", str(w.path("a.txt")))
        w.do("press info.copy:size")  # AC3; a terminal of the app pastes from the clipboard of the stage, never of the Mac
        w.says("info.copied", field="Size")
        w.do('click "lower:left:content"', "sleep 1")
        w.key("cmd+v")
        until(lambda: "1 KB" in "".join(w.state()["lower"]["halves"][0]["tabs"][0]["text"]), "another value")
        w.do("press info.meta", 'expect info.value:kMDItemAcquisitionModel "Harbour Cam 2"', 'expect info.value:kMDItemPixelWidth "640"', 'expect info.value:kMDItemWhereFroms "https://example.org/a.txt"')  # AC2, AC10
        w.write("a.txt", "x" * 1500)  # AC13
        until(lambda: info(w)["size"] == 1500, "the old size", 2.5)
        w.select("a.txt", "b.txt", "c.txt")  # AC4
        until(lambda: info(w)["size"] == 6500, "not the total")
        w.do('expect info.value:size "3 items"')
        w.select("F")  # AC5
        until(lambda: info(w)["counting"], "no mark")
        w.world(holdCounting=[])
        until(lambda: info(w)["size"] == 5100 and not info(w)["counting"], "not counted")
        w.write("F/z.bin", "x" * 50)
        until(lambda: info(w)["size"] == 5150, "not counted again")


def us26_one_half_and_folder():
    with Werf({"a.txt": "x"}) as w:
        w.key("cmd+j")
        until(lambda: len(w.state()["lower"]["halves"]) == 2, "one half")
        w.do('press "lower:right:cmd.closeHalf"')
        for number in (3, 2):
            w.do(f'click "lower:left:tab:{number}:close"')
        until(lambda: len(w.state()["lower"]["halves"][0]["tabs"]) == 1, "more tabs")
        w.do('click "left:row:a.txt"')
        w.key("cmd+i")  # AC7, AC8
        until(lambda: front(w, 0)["kind"] == "info", "no Info tab")
        equal([t["kind"] for t in w.state()["lower"]["halves"][0]["tabs"]], ["terminal", "info"])
        until(lambda: info(w)["path"] == str(w.path("a.txt")), "another file")
        w.do('menu "left:list"', "press context:cmd.getInfo")  # AC9
        until(lambda: info(w)["path"] == str(w.home), "not the folder")


def us26_online_and_without_index():
    disk = Disk.get()
    disk.write("a.txt", "abc")
    with Werf({"Cloud/m.txt": "x"}, start=False) as w:
        w.facts = {**drive(w, ("Cloud/m.txt", 5_000_000)), "disks": [disk.fact(indexed=False)]}
        w._facts()
        w.start()
        w.do('double "left:row:Cloud"', 'click "left:row:m.txt"')
        w.key("cmd+i")
        until(lambda: info(w)["size"] == 5_000_000, "not the full size")  # AC11
        w.do("wait info.value:changed")
        time.sleep(0.5)
        equal(w.seen("download"), [])
        w.do('click "sidebar:devices:2"', "wait left:row:a.txt", 'click "left:row:a.txt"')
        until(lambda: info(w)["size"] == 3, "another file")
        w.do("press info.meta", "wait info.noIndex", "wait info.value:kind")  # AC12


# US-28


def us28_folding():
    with Claude({"F/a.txt": "", "G/x": ""}) as w:
        w.quit()
        w.facts = {**w.facts, "finder": {"readable": True, "favorites": [str(w.path("F"))], "recent": []}}
        w._facts()
        w.start()
        w.do("wait sidebar:devices:1", 'expect "sidebar:devices:title" "Devices, open"', 'click "sidebar:devices:title"')  # AC1
        w.missing("sidebar:devices:1")
        w.expect("sidebar:devices:title", "Devices, folded")
        equal(w.state()["folded"], ["devices"])
        w.quit()  # AC3
        w.start()
        equal(w.state()["folded"], ["devices"])
        w.do('click "sidebar:devices:title"', "wait sidebar:devices:1")  # AC2
        # AC4: up from the first line stands its title.
        w.key("ctrl+cmd+up", "ctrl+cmd+up", "ctrl+cmd+up", "up", "left")
        until(lambda: w.state()["folded"] == ["favorites"], "not folded")
        w.key("right")
        until(lambda: w.state()["folded"] == [], "not open")
        w.do('click "sidebar:favorites:title"')
        w.missing("sidebar:favorites:1")
        w.do('drag "left:row:G" "sidebar:favorites:title"')  # AC8
        w.do("wait sidebar:favorites:2")
        equal((w.state()["folded"], w.path("G").is_dir()), ([], True))
        w.do('click "sidebar:favorites:title"')
        w.do('hold "left:row:G" "sidebar:favorites:title"', "sleep 1.3")  # AC6
        equal(w.state()["folded"], [])
        w.do("drop")
        w.do('click "sidebar:sessions:title"')  # AC7
        s = w.outside(name="boat-shed")
        s.status("idle")
        w.do('expect "sidebar:sessions:title" "1 waiting"')


def us28_rows():
    with Werf({"a.txt": ""}) as w:
        low = float(w.do('frame "left:row:a.txt"').split()[3])
        equal((w.state()["rowHeight"], low), (26, 26.0))
        w.key("cmd+,")
        w.do("press set.tab.look", "press set.rows.comfortable")
        until(lambda: w.state()["rowHeight"] == 34, "still compact")
        w.key("cmd+w")
        until(lambda: float(w.do('frame "left:row:a.txt"').split()[3]) == 34, "the rows stay")
        w.quit()
        w.start()
        equal(w.state()["rowHeight"], 34)


# US-29


def view(w, side="left"):
    return w.pane(side)["view"]


def us29_views():
    with Werf({"A/B/C/c.txt": "deep", "A/B/b.txt": "", "A/a.txt": "", "s1.txt": "x", "s2.txt": "x" * 20, "s3.txt": "x" * 9, "Downloads/d.txt": ""}) as w:
        w.expect("left:view:list", "on")
        w.do('click "left:view:icons"', "wait left:item:s1.txt")  # AC1
        w.expect("left:view:icons", "on")
        w.expect("left:view:list", "off")
        equal((view(w), view(w, "right")), ("icons", "list"))  # AC2
        w.key("cmd+3")
        w.do("wait left:column:1:item:s1.txt")
        equal(view(w), "columns")
        w.expect("left:arrange", "(grey)")  # US-30/AC9
        equal(w.do('help "left:arrange"').strip(), TEXTS["arrange.notColumns"])
        w.key("cmd+2")
        w.do("wait left:row:s1.txt", 'click "left:column:size"', 'click "left:column:size"')  # AC12
        order = until(lambda: (r := w.rows()) and r.index("s2.txt") < r.index("s3.txt") < r.index("s1.txt") and r, "not by size")
        w.key("cmd+1")
        w.do("wait left:item:s1.txt")
        names = [n.split(":", 2)[2] for n in w.ids("left:item:") if n.count(":") == 2]
        assert names.index("s2.txt") < names.index("s3.txt") < names.index("s1.txt"), names
        w.do('click "left:item:A"')  # AC8
        w.key("right", "left", "down", "up", "return")
        w.do("wait rename.field")
        w.key("esc", "cmd+down")
        until(lambda: w.pane("left")["folder"] == str(w.path("A")), "not opened")
        w.key("cmd+up")
        w.quit()  # AC3
        w.start()
        w.do("wait left:item:s1.txt")
        equal((view(w), view(w, "right")), ("icons", "list"))
        before = w.pane("left")["iconSize"]  # AC7
        w.do("more left:iconSize")
        until(lambda: w.pane("left")["iconSize"] > before, "the same size")
        size = w.pane("left")["iconSize"]
        time.sleep(0.6)
        w.quit()
        w.start()
        equal(w.pane("left")["iconSize"], size)


def us29_first_view():
    with Werf({f"Nine/t{n}.txt": "" for n in range(4)} | {f"Ten/t{n}.txt": "" for n in range(5)}, start=False) as w:
        for n in range(5):
            png(w.path(f"Nine/p{n}.png"))
            png(w.path(f"Ten/p{n}.png"))
        for n in range(4):
            png(w.path(f"Four/p{n}.png"))
        w.start()
        for folder, wanted in (("Nine", "icons"), ("Ten", "list"), ("Four", "list")):  # AC4, AC5
            w.do('click "places:1"', f'double "left:row:{folder}"')
            until(lambda: w.pane("left")["folder"] == str(w.path(folder)) and w.pane("left")["rows"] > 3, "not there")
            equal(view(w), wanted)
        # AC6
        w.do('click "places:1"', 'menu "left:row:Nine"', "press context:cmd.openOtherPane", 'double "left:row:Nine"')
        until(lambda: w.pane("left")["folder"] == w.pane("right")["folder"], "not twice")
        w.do('click "left:view:list"')
        until(lambda: view(w) == "list", "no list")
        equal(view(w, "right"), "icons")


def us29_columns():
    with Werf({"A/B/C/c.txt": "deep", "A/B/b.txt": "", "A/a.txt": "", "x.txt": "", "Downloads/d.txt": ""}) as w:
        w.key("cmd+3")
        w.do('click "left:column:1:item:A"', "wait left:column:2:item:B")  # AC9
        opened = lambda: [p[len(str(w.home)):] for p in w.pane("left")["columnsOpen"]]
        equal(opened(), ["", "/A"])
        w.key("right")  # AC10
        until(lambda: w.pane("left")["selected"] == ["B"], "not in the next column")
        w.key("down")
        until(lambda: w.pane("left")["selected"] == ["a.txt"], "not down")
        w.key("left")
        until(lambda: w.pane("left")["selected"] == ["A"], "not back")
        w.key("right", "right", "right")
        until(lambda: w.pane("left")["selected"] == ["c.txt"], "not three deep")
        equal((opened(), w.pane("left")["folder"]), (["", "/A", "/A/B", "/A/B/C"], str(w.path("A/B/C"))))
        w.key("f5")  # AC14
        w.has("Downloads/c.txt", "deep")
        w.do('click "right:row:d.txt"')  # AC11
        w.key("f5")
        w.has("A/B/C/d.txt")
        w.do('drag "right:row:d.txt" "left:column:3:item:b.txt"')  # AC16
        w.has("A/B/d.txt")
        w.do('click "left:column:4:item:c.txt"')
        subprocess.run(["rm", "-rf", w.path("A")], check=True)  # AC21
        until(lambda: opened() == [""], "the columns stay")


def us29_narrow_columns():
    with Werf({"A/B/C/D/x.txt": ""}) as w:  # AC20
        w.key("cmd+3")
        for _ in range(20):
            w.do("less divider")
        assert w.pane("left")["width"] <= 300, w.pane("left")["width"]
        w.do('click "left:column:1:item:A"')
        w.key("right", "right", "right", "right")
        until(lambda: w.pane("left")["selected"] == ["x.txt"], "not there")
        pane = [float(x) for x in w.do('frame "left:list"').split()]
        for name in ("left:column:4:item:D", "left:column:5:item:x.txt"):
            x, _, width, _ = [float(v) for v in w.do(f'frame "{name}"').split()]
            assert x >= pane[0] - 1 and x + width <= pane[0] + pane[2] + 1 and width > 90, (name, x, width, pane)

        def left(name):
            # What is out of view is not there at all.
            return float(w.do(f'frame "{name}"').split()[0]) if name in w.ids(name) else -1e6
        w.do('wheel "left:list" 9')  # the first folders come back by scrolling
        until(lambda: left("left:column:1:item:A") >= pane[0] - 1, "column 1 does not come back")
        w.key("up")  # what the user scrolled to stays until the columns change
        w.do('wheel "left:list" 9', "sleep 0.5")
        assert left("left:column:1:item:A") >= pane[0] - 1, "column 1 went away again"
        w.do('wheel "left:list" -9')
        until(lambda: pane[0] - 1 <= left("left:column:5:item:x.txt") <= pane[0] + pane[2], "column 5 does not come back")


def us29_ghosts_and_drags():
    files = {f"Many/f{n:02}.txt": "" for n in range(12)}
    with Werf({**files, "Downloads/In/z.txt": ""}) as w:
        w.do('double "right:row:In"')
        w.key("cmd+1")
        w.do("wait right:item:z.txt", 'double "left:row:Many"', "wait left:row:f00.txt")
        w.key("cmd+a", "f5")  # AC15
        until(lambda: len([k for k in w.ids("right:ghost:") if k.count(":") == 2]) == 12, "no ghosts")
        w.key("return")
        until(lambda: len(list(w.path("Downloads/In").iterdir())) == 13, "not copied")
        w.key("cmd+1")
        w.do('drag "left:item:f00.txt" "right:list"')  # AC16: names that are there ask first
        w.do("wait ghost.current")
        w.key("esc")


# US-30


def groups(w):
    return [(g["title"], g["names"]) for g in w.pane("left")["groups"]]


def us30_groups():
    with Werf({"G/F1/": "", "G/F2/": "", "G/a.txt": "x" * 10_000, "G/b.txt": "x" * 5_000_000, "G/p.png": "x"}, facts={"now": "2026-06-20T12:00:00Z", "timeZone": "Europe/Brussels"}, start=False) as w:
        with open(w.path("G/big.txt"), "wb") as file:
            file.truncate(2_000_000_000)
        days = {"t1": "2026-06-20 09:00", "t2": "2026-06-19 09:00", "t3": "2026-06-15 09:00", "t4": "2026-06-01 09:00", "t5": "2026-03-10 09:00", "t6": "2025-05-05 09:00"}
        for name, day in days.items():
            place = w.write(f"G/D/{name}")
            stamp = time.mktime(time.strptime(day, "%Y-%m-%d %H:%M"))
            os.utime(place, (stamp, stamp))
        w.start()
        w.do('double "left:row:G"', "wait left:row:big.txt")
        equal((w.pane("left")["group"], groups(w)), ("none", []))  # AC1
        def arrange(by):
            w.do("click left:arrange", f"press arrange.{by}")
            until(lambda: w.pane("left")["group"] == by, "not arranged")
        arrange("kind")  # AC2, AC4
        kinds = groups(w)
        equal(kinds[0][1], ["D", "F1", "F2"])
        assert len(kinds) == 3 and ["a.txt", "b.txt", "big.txt"] in [n for _, n in kinds], kinds
        w.expect("left:group:1", kinds[0][0])
        w.do('click "left:row:F2"')  # AC8
        w.key("down")
        equal(w.pane("left")["selected"], [kinds[1][1][0]])
        w.do('click "left:column:size"', 'click "left:column:size"')  # AC7
        until(lambda: ["big.txt", "b.txt", "a.txt"] in [n for _, n in groups(w)], "not by size")
        arrange("size")  # AC5
        equal([n for _, n in groups(w)][0], sorted(["D", "F1", "F2"], key=[n for _, n in groups(w)][0].index))
        equal([n for _, n in groups(w)][1:], [["big.txt"], ["b.txt"], ["a.txt", "p.png"]])
        w.quit()  # AC6
        w.start()
        until(lambda: w.pane("left")["group"] == "size", "the grouping does not come back")
        w.do('double "left:row:D"')
        until(lambda: w.pane("left")["rows"] == 6, "not there")
        equal(w.pane("left")["group"], "none")
        arrange("date")  # AC3
        equal([n for _, n in groups(w)], [[f"t{n}"] for n in range(1, 7)])
        assert groups(w)[4][0] == "March 2026" and groups(w)[5][0] == "2025", groups(w)


# US-31


def us31_tags():
    with Werf({f"{n}.txt": n for n in "abcd"}, start=False) as w:
        tag(w.path("a.txt"), "Red\n6")
        tag(w.path("b.txt"), "Red\n6", "Work\n0")
        w.facts = {"finderTags": [{"name": "Red", "color": 6}, {"name": "Blue", "color": 4}],
                   "search": {"mode": "fixed", "files": [{"path": str(w.path("a.txt")), "text": ""}, {"path": str(w.path("c.txt")), "text": ""}]}}
        w._facts()
        w.start()
        w.row("left:row:a.txt", "Tags: Red")  # AC1
        w.select("c.txt", "d.txt")  # AC2
        w.do('menu "left:row:c.txt"', "press context:cmd.tags", 'expect "tags:Red" "off"', 'press "tags:Red"')
        until(lambda: tags_on(w.path("c.txt")) == tags_on(w.path("d.txt")) == ["Red"], "not tagged")
        w.key("esc")
        w.missing("tags")
        w.select("a.txt", "b.txt")
        w.do('menu "left:row:a.txt"', "press context:cmd.tags")
        w.expect("tags:Red", "on")
        w.expect("tags:Work", "some")  # AC10
        w.do('press "tags:Work"')
        until(lambda: set(tags_on(w.path("a.txt"))) == {"Red", "Work"}, "not on both")
        w.key("esc")
        w.do('click "left:row:b.txt"')  # AC3
        w.do('menu "left:row:b.txt"', "press context:cmd.tags", 'press "tags:Red"')
        until(lambda: tags_on(w.path("b.txt")) == ["Work"], "still red")
        w.do('click "tags.new"', "type Harbour")  # AC4
        w.key("return")
        until(lambda: "Harbour" in tags_on(w.path("b.txt")), "no new tag")
        w.key("esc")
        w.select("a.txt", "b.txt", "c.txt")  # AC5
        before = [tags_on(w.path(f"{n}.txt")) for n in "abc"]
        w.do('menu "left:row:a.txt"', "press context:cmd.tags", 'press "tags:Blue"')
        until(lambda: all("Blue" in tags_on(w.path(f"{n}.txt")) for n in "abc"), "not blue")
        w.key("esc", "cmd+z")
        until(lambda: [tags_on(w.path(f"{n}.txt")) for n in "abc"] == before, "not as before")
        w.do('menu "left:column:name"', "press col.tags")  # AC6
        w.row("left:row:a.txt", "tags=Red")
        w.do("click left:arrange", "press arrange.tag")  # AC9
        found = until(lambda: groups(w), "no groups")
        assert sum("a.txt" in names for _, names in found) == 2, found
        # AC11
        w.do("click left:arrange", "press arrange.none", "sleep 0.6")
        subprocess.run(["/usr/bin/chflags", "uchg", w.path("d.txt")], check=True)
        try:
            w.select("c.txt", "d.txt")
            w.do('menu "left:row:c.txt"', "press context:cmd.tags", 'press "tags:Blue"')
            until(lambda: "Blue" in tags_on(w.path("c.txt")), "c.txt has no tag")
            until(lambda: any("d.txt" in v for v in {**w.ids("dialog"), **w.ids("message"), **w.ids("notice")}.values()), "d.txt is not named")
            assert "Blue" not in tags_on(w.path("d.txt"))
            said = " ".join({**w.ids("dialog"), **w.ids("message"), **w.ids("notice")}.values())
            assert TEXTS["reason.locked"] in said or TEXTS["reason.noAccess"] in said, said
        finally:
            subprocess.run(["/usr/bin/chflags", "nouchg", w.path("d.txt")], check=True)
        w.key("esc", "esc")
        equal(w.ids("sidebar:tags"), {})  # AC7
        w.do("menu sidebar", 'press context:cmd.showSection "Tags"', 'expect "sidebar:tags:1" "Red"')
        w.do('click "sidebar:tags:1"', "wait bar.result:1")  # AC8
        w.expect("bar.field", "Red")
        assert any("a.txt" in v for v in w.ids("bar.result:").values()), w.ids("bar.result:")


# US-32


def theme(w):
    return w.state()["theme"]


def us32_themes():
    with Werf({"a.txt": "", "Downloads/b.txt": ""}, facts={"appearance": {"dark": True, "accent": "#0A63D8"}}) as w:
        equal((theme(w)["name"], theme(w)["dark"]), ("harbour", True))  # AC1
        assert theme(w)["contrast"] >= 4.5, theme(w)["contrast"]
        w.world(appearance={"dark": False, "accent": "#0A63D8"})  # AC4
        time.sleep(0.5)
        equal((theme(w)["name"], theme(w)["dark"], theme(w)["tokens"]["window"]), ("harbour", True, "#17222F"))
        place = w.do('frame "left:row:a.txt"')
        w.key("cmd+,")
        w.do("press set.tab.look")
        for name, dark, window in (("night", True, "#131315"), ("drydock", False, "#FFFDF9"), ("system", False, "#FFFFFF")):  # AC2, AC5
            w.do(f'press "settings:theme:{name}"')
            now = until(lambda: (t := theme(w))["name"] == name and t, "another theme", 1)
            equal((now["dark"], now["tokens"]["window"]), (dark, window))
            time.sleep(0.6)
            assert theme(w)["contrast"] >= 4.5, (name, theme(w)["contrast"])
        equal(w.do('frame "left:row:a.txt"'), place)
        w.world(appearance={"dark": True, "accent": "#33AA33"})  # AC3
        until(lambda: theme(w)["dark"] and theme(w)["tokens"]["accent"] != "#4C9DFF", "does not follow", 2)
        time.sleep(0.6)
        assert theme(w)["contrast"] >= 4.5, theme(w)["contrast"]
        w.quit()
        w.start()
        equal(theme(w)["name"], "system")


def us32_own_picture():
    """The copy that Werf keeps stands in its state folder; the picture is chosen in ModelTests."""
    with Werf({"F/x": ""}) as w:
        w.quit()
        busy = png(w.folder / "config/pictures/sidebar.jpg", 400, 900, lambda x, y: (255, 255, 255) if (x // 8 + y // 8) % 2 else (0, 0, 0))
        settings = w.config("settings") or {"format": "werf.settings", "version": 1, "entries": []}
        for name in ("harbour", "system", "night", "drydock"):  # AC5, AC6
            settings["entries"] = [{"id": "theme", "value": name, "changed": "2025-01-01T00:00:00Z"}, {"id": "ownPicture", "value": True, "changed": "2025-01-01T00:00:00Z"}]
            (w.folder / "config/settings.json").write_text(json.dumps(settings))
            w.start()
            now = until(lambda: (t := theme(w))["ownPicture"] and t, "no picture")
            assert now["contrast"] >= 4.5, (name, now["contrast"])
            if name == "drydock":  # AC8
                w.key("cmd+,")
                w.do("press set.tab.look", "press set.picture.remove")
                until(lambda: not theme(w)["ownPicture"], "the picture stays")
            w.quit()


# US-34


def ws(w):
    return (w.config("workspaces") or {"entries": []})["entries"]


def save(w, name):
    w.do('click "side.newWorkspace.aria"', "wait ws.name", f'type "{name}"')
    w.key("return")
    w.do("wait sidebar:workspaces:1")


def us34_workspaces():
    with Werf({"Plans/p.txt": "p", "Photos/f.jpg": "f", "Other/o.txt": ""}) as w:
        w.do('double "left:row:Plans"', "wait left:row:p.txt", 'double "places:1"')
        w.do('click "places:1"', "wait left:row:Photos", 'menu "left:row:Photos"', "press context:cmd.openOtherPane", "wait right:row:f.jpg", 'double "left:row:Plans"', "wait left:row:p.txt")
        save(w, "Boat shed")  # AC1
        w.expect("sidebar:workspaces:1", "Boat shed")
        w.do('click "places:2"')
        until(lambda: w.pane("left")["folder"] == str(w.path("Downloads")), "not elsewhere")
        w.do('click "sidebar:workspaces:1"')  # AC2
        until(lambda: (w.pane("left")["folder"], w.pane("right")["folder"]) == (str(w.path("Plans")), str(w.path("Photos"))), "not there")
        w.key("cmd+[")
        until(lambda: w.pane("left")["folder"] == str(w.path("Downloads")), "Back does not return")
        w.do('click "places:1"', "wait left:row:Other")
        w.select("Other")  # AC4
        w.do('drag "left:row:Other" "sidebar:workspaces:1"')
        until(lambda: len(ws(w)[0]["items"]) == 1, "not pinned")
        w.do('double "left:row:Plans"', "wait left:row:p.txt", 'drag "left:row:p.txt" "sidebar:workspaces:1"')
        until(lambda: len(ws(w)[0]["items"]) == 2, "not pinned")
        assert w.path("Plans/p.txt").exists() and w.path("Other").is_dir()
        w.missing("sidebar:workspaces:1:item:1")
        w.do('click "sidebar:workspaces:1:fold"', "wait sidebar:workspaces:1:item:2")
        w.do('click "places:2"', 'click "sidebar:workspaces:1:item:2"')  # AC5
        until(lambda: w.pane("left")["folder"] == str(w.path("Plans")) and w.pane("left")["selected"] == ["p.txt"], "not shown")
        w.do('click "sidebar:workspaces:1:item:1"')
        until(lambda: w.pane("left")["folder"] == str(w.path("Other")), "not opened")
        with Server() as server:  # AC6
            w.do('menu "sidebar:workspaces:1"', "press context:cmd.addUrl", "wait ws.url", 'type "ftp://x"')
            w.key("return")
            w.do("wait ws.urlWrong")  # AC15
            w.key("cmd+a")
            w.do(f'type "{server.url}/page"')
            w.key("return")
            until(lambda: len(ws(w)[0]["items"]) == 3, "not pinned")
            time.sleep(0.3)
            equal((server.count, w.seen("openedUrl")), (0, []))
            w.do('menu "sidebar:workspaces:1:item:2"', "press context:cmd.editNote", "wait ws.note", 'type "latest version"')  # AC8
            w.key("return")
            w.do('expect "sidebar:workspaces:1:item:2" "latest version"')
            w.do('menu "sidebar:workspaces:1"', "press context:cmd.openAll")  # AC7
            until(lambda: [l["url"] for l in w.seen("openedUrl")] == [f"{server.url}/page"], "no page")
            until(lambda: any(l["path"].endswith("p.txt") for l in w.seen("opened")), "no file")
            equal(server.count, 0)
        w.key("cmd+k")  # AC9
        w.do("type boat", 'expect "bar.line:1" "Boat shed"', 'press "bar.line:1"')
        until(lambda: w.pane("left")["folder"] == str(w.path("Plans")), "the bar does not open it")
        w.quit()  # AC3
        w.start()
        w.do("wait sidebar:workspaces:1:item:3")
        # AC10
        w.do('click "places:2"', 'menu "sidebar:workspaces:1"', "press context:cmd.useFolders")
        until(lambda: ws(w)[0]["left"] == str(w.path("Downloads")), "the old folder")
        # AC11, AC13
        w.path("Plans/p.txt").rename(w.path("p2.txt"))
        w.do('expect "sidebar:workspaces:1:item:2" "missing"')
        w.do('menu "sidebar:workspaces:1:item:2"', "press context:cmd.unpin")
        until(lambda: len(ws(w)[0]["items"]) == 2, "still pinned")
        w.do('menu "sidebar:workspaces:1"', "press context:cmd.renameWorkspace", "wait ws.name", 'type "Shed two"')
        w.key("return")
        w.do('expect "sidebar:workspaces:1" "Shed two"')
        w.do('menu "sidebar:workspaces:1"', "press context:cmd.removeWorkspace")
        w.missing("sidebar:workspaces:1")
        assert w.path("Other").is_dir() and w.path("p2.txt").exists()


def workspace(w, *items, left="A", right="B", name="Boat shed"):
    entry = {"id": "w1", "name": name, "left": str(w.path(left)), "right": str(w.path(right)) if right else None, "changed": "2025-01-01T00:00:00Z",
             "items": [{"id": f"i{n}", ("url" if "://" in item else "path"): item, "note": ""} for n, item in enumerate(items)]}
    (w.folder / "config/workspaces.json").write_text(json.dumps({"format": "werf.workspaces", "version": 1, "entries": [entry]}))


def us34_gone_hidden_and_keys():
    with Werf({"A/In/a.txt": "", "B/b.txt": "", "one.txt": "1"}, start=False) as w:
        workspace(w, str(w.path("one.txt")), left="A/In")
        w.start()
        w.key("cmd+\\")  # AC14
        until(lambda: not w.pane("right")["shown"], "the second pane stays")
        subprocess.run(["rm", "-rf", w.path("A/In")], check=True)
        w.do('click "sidebar:workspaces:1"')  # AC12
        until(lambda: w.pane("right").get("folder") == str(w.path("B")), "no second pane")
        until(lambda: w.pane("left")["folder"] == str(w.path("A")), "not the nearest")
        w.says("ws.folderGone", folder="In")
        # AC18
        w.do('click "left:list"')
        w.key("ctrl+cmd+up", "ctrl+cmd+up", "ctrl+cmd+up", "right", "down", "return")
        until(lambda: w.pane("left")["selected"] == ["one.txt"], "the item is not shown")


def us34_foreign_and_many():
    with Werf({"A/a": "", "B/b": "", "run.sh": "#!/bin/sh\n", **{f"m{n}.txt": "" for n in range(12)}}, start=False) as w:
        workspace(w, str(w.path("run.sh")), "file:///etc/hosts", "https://example.org/")  # AC17
        w.start()
        w.do('menu "sidebar:workspaces:1"', "press context:cmd.openAll", "wait ws.notYours", f'expect dialog:1 "{w.path("run.sh")}"')
        time.sleep(0.4)
        equal((w.seen("opened"), w.seen("openedUrl")), ([], []))
        w.key("esc")
        w.do('menu "sidebar:workspaces:1"', "press context:cmd.openAll", "wait ws.notYours", "press ws.openThese")
        until(lambda: w.seen("opened") and w.seen("openedUrl"), "not opened")
        time.sleep(0.4)
        equal([l["url"] for l in w.seen("openedUrl")], ["https://example.org/"])
        assert not any("hosts" in json.dumps(l) for l in w.seen() if l["seen"].startswith("opened"))
        count = len(w.seen("opened"))
        w.do('click "left:row:m0.txt"', 'shiftclick "left:row:m9.txt"', 'drag "left:row:m3.txt" "sidebar:workspaces:1"')  # AC16
        until(lambda: len(ws(w)[0]["items"]) == 13, "not pinned")
        w.do('menu "sidebar:workspaces:1"', "press context:cmd.openAll", "wait ws.openMany")
        time.sleep(0.3)
        equal(len(w.seen("opened")), count)
        w.do("press ws.openAll")
        until(lambda: len(w.seen("opened")) == count + 11, "not all")


def us34_folder_and_page_in_the_sidebar():
    """AC4: several files at once, one that is there already; the order by a drag; one pane; AC3 of US-33: names."""
    with Werf({"one.txt": "1", "two.txt": "2", "B/x": ""}) as w:
        w.key("cmd+\\")
        until(lambda: not w.pane("right")["shown"], "still two")
        save(w, "Alone")
        equal(ws(w)[0]["right"], None)
        w.select("one.txt", "two.txt")
        w.do('drag "left:row:one.txt" "sidebar:workspaces:1"')
        until(lambda: len(ws(w)[0]["items"]) == 2, "not both")
        w.says("ws.pinned.many", what="2 items", name="Alone")
        w.do('drag "left:row:one.txt" "sidebar:workspaces:1"')
        w.says("ws.already.many", what="2 items", name="Alone")
        equal(len(ws(w)[0]["items"]), 2)
        w.do('click "side.newWorkspace.aria"', "wait ws.name", 'type "Alone"')
        w.key("return")
        time.sleep(0.4)
        equal(len(ws(w)), 1)


def us33_every_control_has_a_name():
    """AC3: no control without a name in VoiceOver, in every view."""
    with Werf({"A/a.txt": "", "m.md": "# M", "s.txt": ""}) as w:
        w.do('click "left:row:m.md"')
        w.key("shift+cmd+p", "cmd+j")
        for key in ("cmd+1", "cmd+3", "cmd+2"):
            w.key(key)
            time.sleep(0.3)
            bare = [n for n, words in w.ids().items() if not words.strip() and n.split(":")[-1].startswith(("cmd", "tool", "new", "close"))]
            equal(bare, [])


def us33_keyboard_only():
    """AC4: phase 3 without the pointer."""
    with Werf({"A/a.txt": "", "Pictures/": "", "m.md": "# Head\n\n[page](https://example.org/)", "z.txt": "z"}, start=False) as w:
        for n in range(6):
            png(w.path(f"Pictures/p{n}.png"))
        w.start()
        w.do('front left:list')
        w.key("cmd+a", "down", "cmd+i")
        until(lambda: w.state()["lower"]["shown"] and info(w)["path"], "no Info")
        w.key("shift+cmd+p")
        while not w.pane("left")["selected"][0].endswith(".md"):  # the area comes with the first file
            w.key("down")
        until(lambda: w.state()["preview"]["area"], "no preview area")
        w.key("cmd+1", "cmd+3", "cmd+2", "shift+cmd+p", "cmd+j")
        until(lambda: not w.state()["lower"]["shown"] and view(w) == "list", "not back")
        w.key("cmd+k")
        w.do("type Arrange", "wait bar.line:1")
        w.key("esc")


def us33_settings_and_log():
    """AC5, AC6, AC9: wrong values, a log without names, the settings of a version before."""
    old = {"settings": [{"id": "confirmQuit", "value": False}, {"id": "rowHeight", "value": "huge"}, {"id": "iconSize", "value": 9000}, {"id": "previewLimitMB", "value": -4},
                        {"id": "theme", "value": "pink"}, {"id": "madeUp", "value": 7}]}
    with Werf({"secret-name.md": "# x"}, config=old) as w:
        equal((w.state()["rowHeight"], theme(w)["name"]), (26, "harbour"))
        assert 48 <= w.pane("left")["iconSize"] <= 256
        w.do('click "left:row:secret-name.md"')
        w.key("shift+cmd+p", "cmd+i", "cmd+1")
        look(w)
        time.sleep(0.5)
        w.quit()
        text = "".join(p.read_text() for p in (w.folder / "state/log").iterdir())
        assert "secret-name" not in text and "/home" not in text, text[-500:]
        assert any(e["id"] == "madeUp" for e in w.config("settings")["entries"])


def us29_drives_and_lost_columns():
    """AC13: online only photos keep their icons; AC21: the nearest folder and a message."""
    with Werf({"Cloud/": "", "A/B/C/c.txt": ""}, start=False) as w:
        for n in range(6):
            png(w.path(f"Cloud/p{n}.png"))
        w.facts = drive(w, *[(f"Cloud/p{n}.png", 900_000) for n in range(6)])
        w._facts()
        w.start()
        w.do('double "left:row:Cloud"', "wait left:item:p0.png")
        time.sleep(1.5)
        equal((view(w), w.seen("download")), ("icons", []))
        w.key("cmd+up", "cmd+3")
        w.do('click "left:column:1:item:A"', "wait left:column:2:item:B")
        w.key("right", "right", "right")
        until(lambda: w.pane("left")["selected"] == ["c.txt"], "not there")
        subprocess.run(["rm", "-rf", w.path("A/B")], check=True)
        until(lambda: w.pane("left")["folder"] == str(w.path("A")), "not the nearest")
        assert any("B" in v or "C" in v for v in {**w.ids("message"), **w.ids("notice:")}.values()), "no message"


def us32_picture_choice():
    """AC10 is in ModelTests; here the buttons of the settings, by the keyboard too."""
    with Werf({"a": ""}) as w:
        w.key("cmd+,")
        w.do("press set.tab.look", "wait set.picture.choose")
        w.expect("set.picture.remove", "(grey)")


def us34_session_view():
    """US-29/AC18: a session changes the view of its own tab only."""
    with Claude({"A/a.txt": ""}) as w:
        s = allowed(w)
        tab = s.tool("open_folder", folder=str(w.path("A")))["tab"]
        equal(s.tool("set_view", tab=tab, view="icons"), {"done": True})
        w.do("click right:tab:2", "wait right:item:a.txt")
        equal((view(w), view(w, "right")), ("list", "icons"))
        mine = w.pane("left")["tabs"][0]["id"]
        answer = s.tool("set_view", tab=mine, view="columns")
        assert answer != {"done": True}, answer
        equal(view(w), "list")
