"""US-63 to US-67: one list of all subfolders, the pane that follows, and the small comforts of a list."""
import plistlib, subprocess, time
from werf import TEXTS, Werf, equal, until

P = {"P/a.txt": "one", "P/Sub/a.txt": "two", "P/Sub/Deep/c.txt": "three", "P/.hid/h.txt": "", "Q/q.txt": ""}


def flat(w, folder="P", rows=3):
    w.do(f'double "left:row:{folder}"')
    until(lambda: w.pane("left")["folder"] == str(w.path(folder)), "another folder")
    w.do("press menu:cmd.flatten")
    until(lambda: w.pane("left")["rows"] == rows, "not the files of all folders")


def note(path, *addresses, data=None):
    """What macOS notes on a download."""
    data = data or plistlib.dumps(list(addresses), fmt=plistlib.FMT_BINARY)
    subprocess.run(["/usr/bin/xattr", "-wx", "com.apple.metadata:kMDItemWhereFroms", data.hex(), str(path)], check=True)


def us63_on_and_off():
    """AC1, AC3, AC4, AC5, AC9, AC10."""
    with Werf(P) as w:
        flat(w)
        equal(sorted(set(w.rows())), ["a.txt", "c.txt"])
        w.expect("flat.folder", "Sub")
        w.expect("left:row:c.txt", "c.txt")
        w.write("P/Sub/Deep/new.txt", "new")  # AC9
        until(lambda: w.pane("left")["rows"] == 4, "the new file does not come")
        w.key("shift+cmd+n")  # AC10
        w.says("flat.noNew")
        equal(sorted(i.name for i in w.path("P").iterdir()), [".hid", "Sub", "a.txt"])
        w.do("press menu:cmd.flatten")  # AC3
        until(lambda: w.rows() == ["Sub", "a.txt"], "not the folder itself")
        w.missing("flat.folder", 0)
        w.do("press menu:cmd.flatten")
        until(lambda: w.pane("left")["rows"] == 4, "not on again")
        w.key("cmd+up")  # AC4
        until(lambda: {"P", "Q"} <= set(w.rows()), "not the folder above")
        w.do('double "left:row:P"')
        until(lambda: w.rows() == ["Sub", "a.txt"], "P is still one list")


def us63_right_file():
    """AC2: of two files with one name only the selected one goes."""
    with Werf(P) as w:
        flat(w)
        w.do('click "left:column:size"')
        before = {name: w.path(name).exists() for name in ("P/a.txt", "P/Sub/a.txt")}
        equal(before, {"P/a.txt": True, "P/Sub/a.txt": True})
        w.do('click "left:row:a.txt"')
        until(lambda: w.pane("left")["selected"] == ["a.txt"], "both are selected")
        w.key("cmd+delete")
        until(lambda: w.pane("left")["rows"] == 2, "nothing went")
        equal(w.path("P/a.txt").exists() + w.path("P/Sub/a.txt").exists(), 1)


def us63_left_out():
    """AC6, AC7: a folder that cannot be read or is only online is left out, and nothing is downloaded."""
    with Werf({**P, "Cloud/here.txt": "", "Cloud/Far/f.txt": ""}, start=False) as w:
        w.facts = {"unreadable": [str(w.path("P/Sub/Deep"))],
                   "cloud": [{"name": "C", "folder": str(w.path("Cloud")), "onlineOnly": [{"path": str(w.path("Cloud/Far")), "bytes": 0}]}]}
        w._facts()
        w.start()
        flat(w, rows=2)
        w.says("flat.unread.one", folder="P")
        w.key("cmd+up")
        w.do('wait "left:row:Cloud"')
        flat(w, "Cloud", rows=1)
        w.says("flat.unread.one", folder="C")
        time.sleep(0.5)
        equal(w.seen("download"), [])


def us63_limit():
    """AC8: 20,000 files and a word about the rest."""
    with Werf(start=False) as w:
        for part in range(3):
            place = w.path(f"Many/{part}")
            place.mkdir(parents=True)
            for n in range(7000):
                (place / f"f{n:05}").touch()
        w.start()
        flat(w, "Many", rows=20_000)
        # The number is written as this Mac does it.
        until(lambda: any(words.startswith("Many has more than fits in one list.") for name, words in w.ids("").items() if name.startswith(("message", "notice:"))), "nothing about the rest")


def us64_follows():
    """AC1, AC2, AC3, AC5, AC6."""
    files = {"P/A/a.txt": "", "P/B/b.txt": "", "P/f.txt": "", "Q/q.txt": ""}
    with Werf(files) as w:
        right = lambda: w.pane("right").get("folder")
        shows = lambda name: until(lambda: right() == str(w.path(name)), f"not {name} at the right")
        w.do('double "left:row:P"', "wait left:row:f.txt")
        own = right()
        w.do("press menu:cmd.paneFollows", 'click "left:row:A"')
        shows("P/A")
        equal(w.pane("left")["active"], True)
        w.do('click "left:row:f.txt"', "sleep 0.5")
        shows("P/A")
        w.do('click "left:row:B"')
        shows("P/B")
        w.do('click "right:row:b.txt"')
        w.key("cmd+[")
        until(lambda: right() == own, "Back goes elsewhere")
        time.sleep(0.5)
        equal(right(), own)  # AC5: it stays there
        w.do('click "left:row:A"')
        shows("P/A")
        w.do("press menu:cmd.secondPane", "press menu:cmd.secondPane")  # AC6
        until(lambda: w.pane("right").get("shown"), "no second pane")
        stays = right()
        w.do('click "left:row:B"', "sleep 0.6")
        equal(right(), stays)


def us64_walk_and_ask():
    """AC4, AC7."""
    with Werf({**{f"P/{n}/x{n}.txt": "" for n in range(6)}, "Documents/d.txt": ""}, {"asks": True}) as w:
        until(lambda: w.pane("right")["shown"], "no second pane")
        own = w.pane("right")["folder"]
        w.do("press menu:cmd.paneFollows", 'click "left:row:Documents"', "sleep 0.6")
        equal(w.pane("right")["folder"], own)
        w.do("press menu:cmd.paneFollows", 'double "left:row:P"', 'click "left:row:0"', "press menu:cmd.paneFollows", "sleep 0.5")
        before = len(w.seen("time", what="folderShown"))
        w.key("down", "down", "down", "down", "down")
        until(lambda: w.pane("right")["folder"] == str(w.path("P/5")), "not the last folder")
        assert len(w.seen("time", what="folderShown")) - before < 5, "every folder was opened"


def us66_same_kind():
    with Werf({"a.pdf": "", "b.pdf": "", "c.pdf": "", ".d.pdf": "", "x.txt": "", "y.txt": "", "z.csv": ""}) as w:
        w.expect("menu:cmd.selectSame", "(grey)")
        w.select("a.pdf")
        w.do("press menu:cmd.selectSame")  # AC1, AC3
        until(lambda: sorted(w.pane("left")["selected"]) == ["a.pdf", "b.pdf", "c.pdf"], "not the PDF files")
        w.select("a.pdf", "x.txt")
        w.do("press menu:cmd.selectSame")  # AC2
        until(lambda: sorted(w.pane("left")["selected"]) == ["a.pdf", "b.pdf", "c.pdf", "x.txt", "y.txt"], "not both kinds")


def us67_came_from():
    with Werf(start=False) as w:
        for name in ("invoice 1.pdf", "invoice 2.pdf", "mail.pdf", "broken.pdf", "own.pdf", "far.pdf"):
            w.write(f"G/{name}")
        note(w.path("G/invoice 1.pdf"), "https://cdn.example.net/1", "https://www.harbour.example/orders")
        note(w.path("G/invoice 2.pdf"), "https://tide.example/2")
        note(w.path("G/mail.pdf"), "Ada <ada@example.org>", "Tides", "message:1")
        note(w.path("G/far.pdf"), "https://tide.example/3")
        note(w.path("G/broken.pdf"), data=b"no list")
        w.facts = {"cloud": [{"name": "C", "folder": str(w.path("G")), "onlineOnly": [{"path": str(w.path("G/far.pdf")), "bytes": 3000}]}]}
        w._facts()
        w.start()
        w.do('double "left:row:G"', 'wait "left:row:own.pdf"')
        equal(w.pane("left")["rows"], 6)  # AC6
        assert "source" not in w.pane("left")["columns"], "on at the start"
        w.do('menu "left:column:name"', "press col.source")
        w.do("press menu:cmd.secondPane")
        until(lambda: "source" in w.pane("left")["columns"], "no column")
        w.do("click left:arrange", "press arrange.source")  # AC4
        until(lambda: w.pane("left")["group"] == "source", "not arranged")
        groups = [(g["title"], sorted(g["names"])) for g in w.pane("left")["groups"]]
        equal(groups, [("ada@example.org", ["mail.pdf"]), ("harbour.example", ["invoice 1.pdf"]),
                       ("tide.example", ["far.pdf", "invoice 2.pdf"]), (TEXTS["group.noSource"], ["broken.pdf", "own.pdf"])])
        equal(w.seen("download"), [])  # AC5
        w.do('type "invoice harbour"')  # AC3
        until(lambda: w.rows() == ["invoice 1.pdf"], "not the one invoice")
