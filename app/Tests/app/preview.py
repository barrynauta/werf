"""US-24, US-25 and US-27: the preview area, Markdown and code, and files that are only online."""
import json, os, subprocess, time
from things import Server, photo, png, sound
from werf import IS_STAGE, TEXTS, Failed, Werf, equal, until


def look(w):
    return w.state()["preview"]


def shows(w, path, kind=None, seconds=5):
    """Waits until the preview shows this file, and gives its state."""
    path = str(w.path(path)) if path else None
    return until(lambda: (p := look(w))["path"] == path and (kind is None or p["shows"] == kind) and p, f"no preview of {path} as {kind}", seconds)


def floats(w, path, kind=None):
    path = str(w.path(path))
    return until(lambda: (q := w.state()["quickLook"]) and q["path"] == path and (kind is None or q["shows"] == kind) and q, f"no Quick Look of {path} as {kind}")


def drive(w, *files, name="Drive", **more):
    """A cloud drive that holds Cloud/, with these files only online: (name, bytes)."""
    return {"cloud": [{"name": name, "folder": str(w.path("Cloud")), "available": True, "onlineOnly": [{"path": str(w.path(n)), "bytes": b} for n, b in files], **more}]}


def downloads(w):
    return [line["path"].rsplit("/", 1)[1] for line in w.seen("download", result="started")]


MD = """# Plan

Some **bold** words.

- one
- two

- [ ] open
- [x] done

| a | b |
|---|---|
| 1 | 2 |

```swift
let x = 1
```
"""


def us24_follows():
    """The Preview tab at the bottom, the only place of a preview in the window (D45)."""
    with Werf({"a.txt": "one", "b.txt": "two", "disk.dmg": "\0\1", "F/1": "", "Downloads/c.txt": "three"}) as w:
        equal(look(w)["area"], False)
        w.missing("toolbar:tool.preview", 0)
        w.key("shift+cmd+p")  # AC1
        until(lambda: look(w)["area"], "no preview")
        equal((look(w)["path"], look(w)["shows"]), (None, "none"))  # AC23
        w.do("wait lower:right:preview:look.nothing")
        w.select("a.txt")
        shows(w, "a.txt", "text")
        w.key("down")  # AC4
        equal(shows(w, "b.txt", "text")["text"], "two")
        w.key("up")
        shows(w, "a.txt")
        w.select("c.txt", side="right")  # AC5
        shows(w, "Downloads/c.txt")
        wide = {side: w.pane(side)["width"] for side in ("left", "right")}
        for name in ("disk.dmg", "F", "b.txt"):  # AC26
            w.do(f'click "left:row:{name}"')
            shows(w, name)
            equal((look(w)["area"], {side: w.pane(side)["width"] for side in wide}), (True, wide))
        w.write("b.txt", "new words")  # AC19
        until(lambda: look(w).get("text") == "new words", "the old text stays", 2)
        w.path("b.txt").unlink()  # AC20
        shows(w, None, seconds=3)
        w.quit()  # AC13
        w.start()
        w.select("a.txt")
        shows(w, "a.txt", "text")
        w.key("cmd+j")  # AC2
        until(lambda: not look(w)["area"], "still there")
        w.quit()
        w.start()
        equal(look(w)["area"], False)


def us24_photos_and_strip():
    with Werf({f"Mix/t{n}.txt": "" for n in range(4)}, start=False) as w:
        for n in range(6):
            png(w.path(f"Mix/p{n}.png"), 60 + n, 40)
        for n in range(5):
            png(w.path(f"Half/p{n}.png"))
            w.write(f"Half/t{n}.txt")
        for n in range(4):
            png(w.path(f"Few/p{n}.png"))
        w.start()
        w.key("shift+cmd+p")
        w.do('double "left:row:Mix"', 'click "left:item:p2.png"')
        strip = shows(w, "Mix/p2.png", "picture")["filmstrip"]  # AC3, AC8
        equal((strip["names"], strip["marked"]), ([f"p{n}.png" for n in range(6)], "p2.png"))
        until(lambda: look(w)["filmstrip"]["drawn"].count("thumbnail") >= 4, "no thumbnails")
        w.do('click "lower:right:preview.film:p3.png"')  # AC9
        equal(shows(w, "Mix/p3.png", "picture")["filmstrip"]["marked"], "p3.png")
        equal(w.pane("left")["selected"], ["p3.png"])
        # US-33/AC4: the strip with the keys.
        w.key("ctrl+cmd+down", "ctrl+cmd+down", "ctrl+cmd+down", "right")
        shows(w, "Mix/p4.png")
        w.key("left", "left")
        shows(w, "Mix/p2.png")
        w.key("tab")
        # The keys are for the pane again.
        w.key("right")
        shows(w, "Mix/p3.png")
        for folder in ("Half", "Few"):  # AC10
            w.do('click "places:1"', f'double "left:row:{folder}"', 'click "left:row:p1.png"')
            equal(shows(w, f"{folder}/p1.png", "picture")["filmstrip"]["names"], [])


def us24_kinds():
    with Werf({"x.qqq": "\0\1", "words.qqq": "Mind the tide.\n", "d.pdf": "%PDF-1.4 broken", "F/1": "", "F/2": ""}, start=False) as w:
        w.path("bad.jpg").write_bytes(b"\xff\xd8\xff\xe0 broken")
        sound(w.path("s.wav"))
        w.start()
        w.key("shift+cmd+p")
        w.select("words.qqq")
        until(lambda: look(w)["area"], "no area")
        w.select("x.qqq")
        shows(w, "x.qqq", "none")  # AC11
        w.select("words.qqq")  # an ending that nobody knows, but text
        shows(w, "words.qqq", "text")
        for name in ("bad.jpg", "d.pdf"):  # AC25
            w.select(name)
            shows(w, name, "cannot")
            w.do("wait lower:right:preview:look.cannot")
        w.select("F")  # AC23
        shows(w, "F")
        w.select("s.wav")  # AC16
        shows(w, "s.wav", "quickLook")
        time.sleep(0.6)
        equal(look(w)["playing"], False)
        w.do("press lower:right:preview:look.play")
        until(lambda: look(w)["playing"], "it does not play")
        w.do("press lower:right:preview:look.play")
        until(lambda: not look(w)["playing"], "it does not stop")
        w.select("F", "words.qqq")  # AC22
        shows(w, "words.qqq")
        w.do("wait lower:right:preview")
        w.expect("lower:right:preview.name", "2 selected", "words.qqq")


def us24_first_tabs():
    with Werf({"a.txt": "one", "b.txt": "two"}) as w:
        w.key("cmd+j")
        until(lambda: len(w.state()["lower"]["halves"]) == 2, "one half")  # AC6
        halves = w.state()["lower"]["halves"]
        equal([[t["kind"] for t in h["tabs"]] for h in halves], [["terminal"], ["preview", "info"]])
        equal([halves[1]["tabs"][0][k] for k in ("folder", "program", "pid", "state")], [None] * 4)
        for name in ("a.txt", "b.txt"):  # AC7
            w.select(name)
            shows(w, name)
            tab = w.state()["lower"]["halves"][1]["tabs"][0]
            equal((tab["path"], tab["shows"]), (str(w.path(name)), "text"))
        w.do("wait lower:right:preview", "wait lower:right:preview.content")


def us24_quick_from_file_to_file():
    """AC27: the end of the last look, which macOS tells late, does not close the next one."""
    with Werf({f"{n}.csv": f"{n},b\n1,2\n" for n in "ab"}) as w:

        def stands(n):
            path = str(w.path(f"{n}.csv"))
            until(lambda: w.state()["quickLookPanel"] == path, f"macOS does not show {n}: {w.state()['quickLookPanel']}")
            time.sleep(0.4)
            state = w.state()
            equal(((state["quickLook"] or {}).get("path"), state["quickLookPanel"]), (path, path))  # it stays

        for n in "abab":
            w.do(f'click "left:row:{n}.csv"')
            w.key("space")
            stands(n)
            w.do("key space", "key space")  # closed, and open again before macOS is ready with the first
            stands(n)
            other = "b" if n == "a" else "a"
            w.do("key space", "key down" if n == "a" else "key up", "key space")
            stands(other)
            w.key("space")
            until(lambda: w.state()["quickLook"] is None and w.state()["quickLookPanel"] is None, "Quick Look stays")
        if IS_STAGE:  # the window of macOS has a close button of its own
            for n in "ab":
                w.do(f'click "left:row:{n}.csv"')
                w.key("space")
                stands(n)
                w.do("closelook")
                until(lambda: w.state()["quickLook"] is None, "Werf does not see that the user closed it")


def us24_nothing_connects():
    """AC15 and US-25/AC4: no kind of file makes a connection, in the area, as a thumbnail or with the space bar."""
    with Werf(start=False) as w, Server() as server:
        far = f"{server.url}/x.png"
        w.write("Web/page.html", f'<html><body>Dear sailor<img src="{far}"><script src="{server.url}/s.js"></script><iframe src="{server.url}/f"></iframe></body></html>')
        w.write("Web/mail.eml", f'From: a@b.c\nSubject: Tides\nMIME-Version: 1.0\nContent-Type: text/html\n\n<p>Dear harbour</p><img src="{far}">')
        w.write("Web/drawing.svg", f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="80" height="60"><rect width="80" height="60" fill="red"/><image xlink:href="{far}" href="{far}" width="20" height="20"/><style>@import url({server.url}/c.css);</style></svg>')
        w.write("Web/page.md", f'# Far\n\n![the far mast]({far})\n\n<script src="{server.url}/s.js"></script>\n<img src="{far}">\n\n[link]({server.url}/link)\n')
        w.write("Web/code.swift", f'let mast = "{far}" // {far}\n')
        w.write("Web/plain.txt", far)
        w.write("letter.html", f'<html><body>Letter<img src="{far}"></body></html>')
        subprocess.run(["/usr/bin/textutil", "-convert", "docx", w.path("letter.html"), "-output", w.path("Web/letter.docx")], check=True, capture_output=True)
        w.write("Web/link.webloc", f'<?xml version="1.0"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0"><dict><key>URL</key><string>{server.url}/w</string></dict></plist>')
        w.start()
        w.do('double "left:row:Web"', "wait left:row:page.md")
        kinds = {"page.html": "text", "mail.eml": "text", "drawing.svg": "picture", "page.md": "page", "code.swift": "code", "plain.txt": "text", "letter.docx": None, "link.webloc": None}
        for name, kind in kinds.items():  # the floating window first, while the area is hidden
            w.do(f'click "left:row:{name}"')
            w.key("space")
            seen = floats(w, f"Web/{name}")
            if name in ("page.html", "mail.eml", "page.md", "code.swift", "drawing.svg"):
                floats(w, f"Web/{name}", kind)
            time.sleep(0.3)
            w.key("space")
            until(lambda: w.state()["quickLook"] is None, "Quick Look stays")
        w.key("shift+cmd+p")
        for name, kind in kinds.items():
            w.do(f'click "left:row:{name}"')
            seen = shows(w, f"Web/{name}", kind)
            if name in ("page.html", "mail.eml"):
                assert "Dear" in seen["text"], seen
                w.do("wait lower:right:preview:look.asText")
            if name == "page.md":
                assert "the far mast" in seen["text"] and "<script" in seen["text"], seen["text"]
                equal(seen["pictures"], [{"name": "x.png", "drawn": False}])
            time.sleep(0.3)
        w.key("cmd+1")  # the thumbnails
        w.do("wait left:item:drawing.svg")
        time.sleep(2)
        equal(server.count, 0)
        assert not [p for p in w.seen("previewed") if p["by"] == "quickLook" and p["path"].endswith((".svg", ".html", ".eml", ".md", ".swift"))]


def us24_compare():
    with Werf({"A/n.txt": "new words", "Downloads/n.txt": "old words", "Cloud/m.txt": "x", "Downloads/m.txt": "here"}, start=False) as w:
        photo(w.path("A/p.jpg"))
        photo(w.path("Downloads/p.jpg"), seed=2)
        w.facts = drive(w, ("Cloud/m.txt", 2_000_000))
        w._facts()
        w.start()
        w.do('double "left:row:A"', 'click "left:row:p.jpg"')  # AC18
        w.key("f5")
        w.do("wait ghost.compare", "press ghost.compare", "wait compare.title")
        pair = until(lambda: look(w)["compare"], "no pair")
        equal(pair, [str(w.path("A/p.jpg")), str(w.path("Downloads/p.jpg"))])
        w.do("wait compare.new:preview.content", "wait compare.old:preview.content", "wait compare.size", "wait compare.changed", "wait compare.folder")
        w.missing("compare.noContents")
        w.key("esc", "esc")
        w.do("gone compare.title")
        w.key("esc")
        w.do('click "places:1"', 'double "left:row:Cloud"', 'click "left:row:m.txt"')  # AC17
        w.key("f5")
        w.do("wait ghost.compare", "press ghost.compare", "wait compare.title")
        until(lambda: look(w)["compare"], "no pair")
        w.do("wait compare.new:preview:look.onlineOnly", "wait compare.old:preview.content")
        time.sleep(0.5)
        equal(downloads(w), [])


def us25_markdown():
    with Werf({"a.md": MD, "b.md": "# Two\n", "Web/x.txt": "", "run.command": "#!/bin/sh\ntouch started\n"}, start=False) as w:
        png(w.path("Web/mast.png"))
        png(w.path("out.png"))
        w.write("Web/p.md", f"![mast](mast.png) ![out](../out.png) ![far](cloud.png)\n\n[site](https://example.org/harbour)\n\n[start]({w.path('run.command').as_uri()})\n")
        png(w.path("Web/cloud.png"))
        w.path("run.command").chmod(0o755)
        w.facts = {"cloud": [{"name": "D", "folder": str(w.path("Web")), "available": True, "onlineOnly": [{"path": str(w.path("Web/cloud.png")), "bytes": 100}]}]}
        w._facts()
        w.start()
        w.key("shift+cmd+p")
        w.select("a.md")
        page = shows(w, "a.md", "page")  # AC1
        equal(set(page["blocks"]), {"heading", "bold", "list", "table", "taskList", "code"})
        assert not any(sign in page["text"] for sign in ("**", "# ", "|", "```", "[x]")), page["text"]
        w.do('click "lower:right:preview:look.plain"')  # AC3
        until(lambda: (p := look(w))["plain"] and "**bold**" in p["text"], "not plain")
        w.do('click "lower:right:preview:look.plain"')
        until(lambda: not look(w)["plain"], "still plain")
        w.do('click "lower:right:preview:look.plain"')
        w.select("b.md")
        equal(shows(w, "b.md", "page")["plain"], False)
        w.do('double "left:row:Web"', 'click "left:row:p.md"')  # AC5, AC12, AC13
        page = shows(w, "Web/p.md", "page")
        equal({p["name"]: p["drawn"] for p in page["pictures"]}, {"mast.png": True, "out.png": False, "cloud.png": False})
        assert "out" in page["text"] and "far" in page["text"]
        equal((downloads(w), w.seen("openedUrl")), ([], []))


def us25_code():
    code = {"a.swift": "// note\nlet a = \"text\"\n", "b.py": "# note\ndef f():\n    return 'text'\n", "c.sh": "# note\nif true; then echo 'text'; fi\n"}
    with Werf({**code, "d.txt": "caf"}, start=False) as w:
        w.path("big.swift").write_text("let a = 1 // one\n" * 180_000)
        w.path("latin.txt").write_bytes("Zeeën en café\n".encode("latin-1") * 20)
        w.path("README").write_text("Read this first")
        w.start()
        w.key("shift+cmd+p")
        for name in code:  # AC2
            w.select(name)
            shows(w, name, "code")
            colours = until(lambda: look(w)["colours"], f"no colours in {name}")
            equal(len(set(colours.values())), 3)
        w.select("big.swift")  # AC7
        shows(w, "big.swift", "text")
        equal(look(w)["colours"], None)
        w.do("wait lower:right:preview:look.tooLargeForColour")
        w.key("space")  # AC9
        big = floats(w, "big.swift", "text")
        equal((big["cut"], len(big["text"])), (False, 17 * 180_000))
        w.key("space")
        w.select("latin.txt")  # AC14
        assert "Zeeën en café" in shows(w, "latin.txt", "text")["text"]
        w.select("README")
        equal(shows(w, "README", "text")["text"], "Read this first")
        w.do('click "lower:right:preview.content"')  # AC8
        w.key("cmd+a", "cmd+c")
        w.do('click "left:row:d.txt"')
        w.do('click "lower:left:content"')
        time.sleep(1.2)
        w.key("cmd+v")
        until(lambda: "Read this first" in "".join(w.state()["lower"]["halves"][0]["tabs"][0]["text"]), "not on the clipboard")


def us25_online_is_only_looked_at():
    with Werf({"Cloud/a.md": "# Far"}, start=False) as w:  # AC10
        w.facts = drive(w, ("Cloud/a.md", 10_000))
        w._facts()
        w.start()
        w.do('double "left:row:Cloud"', 'click "left:row:a.md"')
        w.key("space")
        floats(w, "Cloud/a.md", "facts")
        w.do("wait quicklook", 'expect quicklook.name "a.md"', "wait look.onlineOnly")
        time.sleep(3)
        equal(downloads(w), [])


def us27_small_and_large():
    with Werf({"Cloud/a.txt": "small", "Cloud/b.txt": "past", "Cloud/c.txt": "big", "Cloud/d.txt": "mid"}, start=False) as w:
        w.facts = drive(w, ("Cloud/a.txt", 2_000_000), ("Cloud/b.txt", 2_000_000), ("Cloud/c.txt", 50_000_000), ("Cloud/d.txt", 2_000_000))
        w._facts()
        w.start()
        w.key("shift+cmd+p")
        w.do('double "left:row:Cloud"', 'click "left:row:a.txt"')
        shows(w, "Cloud/a.txt", "facts")
        equal(shows(w, "Cloud/a.txt", "text")["text"], "small")  # AC1
        w.key("down", "down")  # AC2
        shows(w, "Cloud/c.txt", "facts")  # AC3
        w.do("wait lower:right:preview:look.isOnline", 'expect lower:right:preview:look.download "50"')
        time.sleep(1.5)
        equal(downloads(w), ["a.txt"])
        w.do("click lower:right:preview:look.download")  # AC4
        equal(shows(w, "Cloud/c.txt", "text")["text"], "big")
        equal(downloads(w), ["a.txt", "c.txt"])
        w.key("cmd+,")  # AC8
        w.do("press set.tab.lists")
        w.do('click "settings:previewLimitMB"')
        w.key("cmd+a")
        w.do("type 1")
        w.key("return")
        until(lambda: any(e.get("value") == 1 for e in (w.config("settings") or {"entries": []})["entries"] if e["id"] == "previewLimitMB"), "not saved")
        w.key("cmd+w")
        w.do('click "left:row:d.txt"', "wait lower:right:preview:look.download")
        time.sleep(1.5)
        equal(downloads(w), ["a.txt", "c.txt"])


def us27_asks_after_a_hundred():
    with Werf({f"Cloud/{n}.txt": n for n in "abcdef"} | {f"More/{n}.txt": n for n in "ab"}, start=False) as w:
        w.facts = drive(w, *((f"Cloud/{n}.txt", 6_000_000) for n in "abcdef"))
        w._facts()
        (w.folder / "config/settings.json").write_text(json.dumps({"format": "werf.settings", "version": 1, "entries": [
            {"id": "previewFolderMB", "value": 10, "changed": "2025-01-01T00:00:00Z"}]}))
        w.start()
        w.key("shift+cmd+p")
        w.do('double "left:row:Cloud"')
        for name in "ab":
            w.do(f'click "left:row:{name}.txt"')
            shows(w, f"Cloud/{name}.txt", "text")
        w.do('click "left:row:c.txt"', 'expect lower:right:preview:look.askMore "12"')  # AC5
        time.sleep(1.2)
        equal(downloads(w), ["a.txt", "b.txt"])
        w.do("click lower:right:preview:look.askMore.yes")  # AC6
        for name in "cd":
            w.do(f'click "left:row:{name}.txt"')
            shows(w, f"Cloud/{name}.txt", "text")
        w.quit()
        w.start()
        w.world(**drive(w, *((f"Cloud/{n}.txt", 6_000_000) for n in "abcdef")))
        for name in "ab":
            w.do(f'click "left:row:{name}.txt"')
            shows(w, f"Cloud/{name}.txt", "text")
        w.do('click "left:row:e.txt"', "wait lower:right:preview:look.askMore", "click lower:right:preview:look.askMore.no", "wait lower:right:preview:look.stopped")
        w.do('click "left:row:f.txt"', "wait lower:right:preview:look.stopped")
        time.sleep(1.5)
        assert "e.txt" not in downloads(w) and "f.txt" not in downloads(w), downloads(w)


def us27_photos_online():
    with Werf({f"Cloud/p{n}.jpg": "x" for n in range(6)}, start=False) as w:  # AC7, US-29/AC13
        w.facts = drive(w, *((f"Cloud/p{n}.jpg", 20_000_000) for n in range(6)))
        w._facts()
        w.start()
        w.key("shift+cmd+p")
        w.do('double "left:row:Cloud"', 'click "left:item:p1.jpg"')
        strip = shows(w, "Cloud/p1.jpg", "facts")["filmstrip"]
        equal((len(strip["names"]), set(strip["drawn"])), (6, {"icon"}))
        time.sleep(1.5)
        equal((downloads(w), w.seen("previewed")), ([], []))


def us27_keep_and_remove():
    with Werf({"Cloud/a.txt": "a", "Cloud/b.txt": "b", "Cloud/c.txt": "c", "Cloud/new.txt": "n"}, start=False) as w:
        w.facts = drive(w, ("Cloud/a.txt", 100), ("Cloud/b.txt", 100), notUploaded=[str(w.path("Cloud/new.txt"))],
                        fails=[{"path": str(w.path("Cloud/b.txt")), "action": "download"}])
        w._facts()
        w.start()
        w.do('double "left:row:Cloud"', 'menu "left:row:a.txt"', "press context:cmd.keepOffline")  # AC9
        until(lambda: "a.txt" in downloads(w), "not downloaded")
        w.row("left:row:a.txt", "kept")
        w.do('menu "left:row:new.txt"')  # AC14
        until(lambda: "(grey)" in w.words("context:cmd.removeDownload"), "not grey")
        equal(w.do('help "context:cmd.removeDownload"').strip(), TEXTS["cloud.why.notUploaded"])
        w.key("esc")
        w.do('menu "left:row:c.txt"', "press context:cmd.removeDownload")  # AC10
        until(lambda: [l["path"] for l in w.seen("removedDownload")] == [str(w.path("Cloud/c.txt"))], "not removed")
        w.do("wait left:row:c.txt")
        # AC12
        w.key("shift+cmd+p")
        w.do('click "left:row:b.txt"', "wait lower:right:preview:look.downloadFailed")
        shows(w, "Cloud/b.txt", "facts")
        # AC15
        w.select("a.txt", "b.txt", "c.txt")
        w.do('menu "left:row:a.txt"', "press context:cmd.keepOffline", 'expect dialog.item "b.txt"')
        w.key("esc")
        # AC13, AC16
        w.world(**drive(w, ("Cloud/a.txt", 100), ("Cloud/b.txt", 100)), network="offline")
        w.do('click "left:row:b.txt"', "wait lower:right:preview:look.noNetwork")
        count = len(downloads(w))
        w.do('menu "left:row:b.txt"', "press context:cmd.keepOffline")
        time.sleep(0.5)
        equal(len(downloads(w)), count)
        # AC11
        w.world(**drive(w, ("Cloud/a.txt", 100), offers=["remove"]), network="online")
        time.sleep(0.3)
        w.do('menu "left:row:b.txt"')
        until(lambda: "(grey)" in w.words("context:cmd.keepOffline"), "not grey")
        assert TEXTS["cloud.why.drive"].split("}")[1] in w.do('help "context:cmd.keepOffline"')
        w.key("esc")


def link(target):
    """A page that is one link wherever somebody clicks."""
    return f"[{'a place to go to ' * 60}]({target})\n\n" * 8


def us25_links():
    """AC6, AC11: a page opens in the browser, a program is only shown in the pane."""
    with Werf({"n.md": link("https://example.org/a"), "p.md": link("run.command"), "run.command": "#!/bin/sh\n"}) as w:
        w.key("shift+cmd+p")
        w.do('click "left:row:n.md"')
        shows(w, "n.md", "page")
        w.do('click "lower:right:preview.content" 0.3')
        until(lambda: [l["url"] for l in w.seen("openedUrl")] == ["https://example.org/a"], "no browser")
        w.do('click "left:row:p.md"')
        shows(w, "p.md", "page")
        w.do('click "lower:right:preview.content" 0.3')
        until(lambda: w.pane("left")["selected"] == ["run.command"], "not shown")
        time.sleep(0.4)
        equal(w.seen("opened"), [])


def us24_plus_menu_and_old_lower():
    """AC24: the menu of the plus has Preview and Info, and what the lower area held stays."""
    with Werf({"a.txt": "hello"}) as w:
        w.key("cmd+j")
        until(lambda: w.state()["lower"]["shown"], "no lower area")
        before = [t["kind"] for h in w.state()["lower"]["halves"] for t in h["tabs"]]
        w.do('press "lower:left:new"', "wait context:cmd.newPreviewTab", "wait context:cmd.newInfoTab")
        w.key("esc")
        w.quit()
        w.start()
        equal([t["kind"] for h in w.state()["lower"]["halves"] for t in h["tabs"]], before)
