"""Screen steps of run 4, writer A: US-24 (preview) and US-25 (Markdown and code)."""
import json
import os
import shutil
import time

import macax
import ui4_a as a
import ui3
from ui import T, eventually, fixed
from uisteps import app_step, app_then

PHOTO = a.png(400, 300)
MD = ("# Big Heading\n\nSome **boldword** here.\n\n- apple\n- pear\n\n| colA | colB |\n|---|---|\n| one | two |\n\n"
      "- [ ] open task\n- [x] done task\n\n```\ncodeline = 1\n```\n")


def _images(n, others, prefix="img"):
    files = {f"{prefix}{i:02d}.png": a.png(200, 150, seed=i) for i in range(1, n + 1)}
    files.update({f"note{i:02d}.txt": f"note {i}" for i in range(1, others + 1)})
    return files


# ---------------------------------------------------------------- the area and its button
@app_step("the lower area is hidden, and a photo is selected")
def s1(context):
    x = context.ui
    x.show(left=x.path("home/Documents"))
    x.write("home/Documents/photo.png", a.png(2000, 1500))
    x.row("left", "photo.png")
    x.click_row("left", "photo.png")
    assert not a.pv(x).get("area"), "a preview is already in view at the first start"
    assert not x.all(ident="lower:right:preview")
    assert not x.all(ident="toolbar:tool.preview"), "the old button is still in the toolbar"
    context.panes = [x.pane(s)["width"] for s in ("left", "right")]


@app_step("the user presses Shift-Cmd-P")
def s2(context):
    context.ui.key("cmd+shift+p")


@app_step("the lower area opens with a preview of that photo, and nothing opens next to the panes")
def s3(context):
    x = context.ui
    area = x.get(ident="lower:right:preview")
    a.wait_pv(x, "photo.png")
    pane = x.frame(x.get(ident="right:list"))
    assert x.frame(area)[1] >= pane[1] + pane[3] - 1, "the preview is not below the panes"
    assert [x.pane(s)["width"] for s in ("left", "right")] == context.panes, "the panes changed"


@app_step("the preview is in view")
def s4(context):
    x = context.ui
    x.show(left=x.path("home/Documents"))
    a.open_area(x)


@app_step("the user quits Werf, opens it again and selects a file")
def s4_restart(context):
    x = context.ui
    x.write("home/Documents/note.txt", "one line\n")
    x.restart()
    x.click_row("left", "note.txt")


@app_step("the preview is in view, and shows that file")
def s4_then(context):
    """US-24/AC13: nothing opens the lower area here."""
    x = context.ui
    x.alive()
    a.wait_pv(x, "note.txt")
    x.get(ident="lower:right:preview")


@app_step("the user selects a photo, then a disk image, then a PDF")
def s26_when(context):
    x = context.ui
    x.write("home/Documents/p.png", a.png(400, 300))
    x.write("home/Documents/q.dmg", os.urandom(4000))
    shutil.copy(a.FIXTURES / "small.pdf", x.path("home/Documents/r.pdf")) if (a.FIXTURES / "small.pdf").exists() \
        else x.write("home/Documents/r.pdf", b"%PDF-1.1\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]"
                     b"/Count 1>>endobj\n3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n")
    context.seen = []
    for name in ("p.png", "q.dmg", "r.pdf"):
        a.pick(x, name)
        time.sleep(1)
        context.seen.append((x.frame(x.get(ident="lower:right:preview")), [x.pane(s)["width"] for s in ("left", "right")],
                             any(T("look.none") in t for t in x.texts_of(x.get(ident="lower:right:preview")))))


@app_step("the preview stays in its place and says for the disk image that there is no preview, and the panes keep their width")
def s26_then(context):
    places, panes, none = zip(*context.seen)
    assert places[0] == places[1] == places[2], places
    assert panes[0] == panes[1] == panes[2], panes
    assert none[1] and not none[0], none


@app_step("the user hides the lower area, quits Werf and opens it again")
def s5(context):
    x = context.ui
    x.key("cmd+j")
    x.gone(ident="lower:right:preview")
    x.restart()


@app_step("there is no preview in the window")
def s6(context):
    x = context.ui
    time.sleep(1)
    assert not x.all(ident="lower:right:preview")
    assert not a.pv(x).get("area")


@app_step("the user selects a photo in the active pane")
def s7(context):
    x = context.ui
    x.write("home/Documents/photo.png", a.png(2000, 1500))
    x.row("left", "photo.png")
    x.click_row("left", "photo.png")


@app_step("the preview shows that photo, as large as fits")
def s8(context):
    x = context.ui
    assert a.wait_pv(x, "photo.png")["shows"] == "picture"
    _, _, aw, ah = x.frame(x.get(ident="lower:right:preview"))
    _, _, cw, ch = x.frame(x.get(ident="lower:right:preview.content"))
    # the photo (4 to 3) is larger than the area: it fills the width or the height
    drawn = min(cw, ch * 4 / 3)
    assert drawn >= aw * 0.85 or ch >= ah * 0.6, f"area {aw}x{ah}, picture {cw}x{ch}"
    assert cw <= aw + 1 and ch <= ah + 1


@app_step("the preview shows the first of 5 files")
def s9(context):
    a.folder(context, {f"f{i}.txt": f"words of file {i}" for i in range(1, 6)})
    a.pick(context.ui, "f1.txt")


@app_step("the user presses the down arrow")
def s10(context):
    context.ui.key("down")


@app_step("the preview shows the second file")
def s11(context):
    p = a.wait_pv(context.ui, "f2.txt")
    assert "words of file 2" in p.get("text", ""), p


@app_step("the pane keeps the keyboard")
def s12(context):
    x = context.ui
    x.key("down")
    x.wait_selected("left", ["f3.txt"])


@app_step("the user makes the other pane active, where another file is selected")
def s13(context):
    x = context.ui
    x.write("home/Documents/mine.txt", "left words")
    x.write("home/Downloads/theirs.txt", "right words")
    x.go("right", x.path("home/Downloads"))
    x.click_row("right", "theirs.txt")
    a.pick(x, "mine.txt")
    x.key("tab")
    x.wait_state(lambda s: s["panes"]["right"].get("active"), "the right pane is active")


@app_step("the preview shows the file of that pane")
def s14(context):
    p = a.wait_pv(context.ui, "theirs.txt")
    assert "right words" in p.get("text", ""), p


# ---------------------------------------------------------------- the lower area
def _halves(x):
    return (x.state().get("lower") or {}).get("halves") or []


@app_step("the lower area was never opened")
def s15(context):
    x = context.ui
    x.show(left=x.path("home/Documents"))
    assert not (x.state().get("lower") or {}).get("shown")


@app_step("the terminal is in the left half, and the tabs Preview and Info are in the right half")
def s16(context):
    x = context.ui

    def check():
        h = _halves(x)
        kinds = [[t["kind"] for t in half["tabs"]] for half in h]
        assert kinds == [["terminal"], ["preview", "info"]], kinds
        return True
    eventually(check, "terminal left, Preview and Info right")
    x.get(ident="lower:right:tab:1")
    x.get(ident="lower:right:tab:2")


@app_step("Preview and Info stand next to each other in the lower area")
def s17(context):
    a.folder(context, {"one.txt": "first words", "two.txt": "second words"})
    x = context.ui
    a.pick(x, "one.txt")
    eventually(lambda: [t["kind"] for h in _halves(x)[1:] for t in h["tabs"] if t["front"]] == ["preview", "info"], "both in view")
    x.make_active("left")
    a.pick(x, "one.txt")


@app_step("the user selects another file")
def s18(context):
    context.ui.click_row("left", "two.txt")


@app_step("both show that file")
def s19(context):
    x = context.ui
    a.wait_pv(x, "two.txt")

    def tab():
        t = [t for h in _halves(x) for t in h["tabs"] if t["kind"] == "preview"][0]
        assert str(t.get("path")).endswith("/two.txt"), t
        return True
    eventually(tab, "the Preview tab shows two.txt")
    eventually(lambda: str(x.state()["info"].get("path")).endswith("/two.txt"), "Info shows two.txt")


@app_step("the user used the lower area in the version before this one, with a terminal in one half")
def s20(context):
    x = context.ui
    x.show(left=x.path("home/Documents"))
    x.key("cmd+j")
    eventually(lambda: len(_halves(x)) == 2, "two halves at the first opening")
    x.click(x.get(ident="lower:right:tab:1"))
    x.menu("cmd.closeHalf")
    eventually(lambda: len(_halves(x)) == 1, "one half")
    # closing a half keeps its tabs: close Preview and Info, the version before had neither
    while len(_halves(x)[0]["tabs"]) > 1:
        kinds = [t["kind"] for t in _halves(x)[0]["tabs"]]
        n = next(i for i, k in enumerate(kinds, 1) if k in ("preview", "info"))
        x.press(ident=f"lower:left:tab:{n}:close")
        eventually(lambda: len(_halves(x)[0]["tabs"]) < len(kinds), "the tab is closed")
    x.quit()
    # The version before kept nothing about phase 3: take out what only this one writes.
    changed = []
    for base in ("state", "config"):
        for f in x.path(base).rglob("window.json"):
            data = json.loads(f.read_text())

            def strip(v):
                if isinstance(v, dict):
                    return {k: strip(w) for k, w in v.items() if k.lower() not in
                            ("preview", "previewarea", "previewwidth", "info", "folded", "foldedsections",
                             "unfolded", "unfoldedworkspaces")}
                if isinstance(v, list):
                    return [strip(w) for w in v]
                return v
            f.write_text(json.dumps(strip(data)))
            changed.append(f)
    assert changed, "Werf kept no window.json"


@app_step("the user opens the new version")
def s21(context):
    context.ui.start()


@app_step("the lower area is as it was left, and Preview and Info can be added with the plus button")
def s22(context):
    x = context.ui

    def left_as_it_was():
        lower = x.state().get("lower") or {}
        assert lower.get("shown"), "the lower area is hidden"
        assert [[t["kind"] for t in h["tabs"]] for h in lower["halves"]] == [["terminal"]], lower
        return True
    eventually(left_as_it_was, "one half with the terminal")
    for command, kind in (("cmd.newPreviewTab", "preview"), ("cmd.newInfoTab", "info")):
        x.press(ident="lower:left:new")
        item = eventually(lambda: x.all(text=T(command), role="AXMenuItem", menus=False)
                          or x.all(ident=f"context:{command}"), f"the plus menu has {command}")[0]
        x.press(item)
        eventually(lambda: any(t["kind"] == kind for h in _halves(x) for t in h["tabs"]), f"a {kind} tab")


# ---------------------------------------------------------------- the filmstrip
def _film(x):
    return a.pv(x).get("filmstrip") or {}


@app_step("a folder with 10 files, of which 6 are images")
def s23(context):
    a.folder(context, _images(6, 4))


@app_step("the user selects one of the images")
def s24(context):
    a.item(context.ui, "img03.png")


@app_step("a strip of thumbnails of the 6 images stands under the photo, with the selected one marked")
def s25(context):
    x = context.ui
    a.wait_pv(x, "img03.png")
    want = [f"img{i:02d}.png" for i in range(1, 7)]
    eventually(lambda: _film(x).get("names") == want and _film(x).get("marked") == "img03.png",
               "a filmstrip of the 6 images with img03 marked")
    thumbs = [x.get(ident=f"lower:right:preview.film:{n}") for n in want]
    cx, cy, cw, ch = x.frame(x.get(ident="lower:right:preview.content"))
    assert all(x.frame(t)[1] >= cy + ch - 2 for t in thumbs), "the strip is not under the photo"


@app_step("the filmstrip is in view")
def s26(context):
    x = context.ui
    a.folder(context, _images(6, 1))
    a.pick(x, "img02.png")
    x.get(ident="lower:right:preview.film:img05.png")


@app_step("the user clicks another thumbnail in it")
def s27(context):
    x = context.ui
    x.click(x.get(ident="lower:right:preview.film:img05.png"))


@app_step("that file is selected in the pane, and the preview shows it")
def s28(context):
    x = context.ui
    x.wait_selected("left", ["img05.png"])
    a.wait_pv(x, "img05.png")


@app_step("a folder with 10 files of which 5 are images, and one with 4 files that are all images")
def s29(context):
    x = context.ui
    for name, data in _images(5, 5).items():
        x.write(f"home/half/{name}", data)
    for name, data in _images(4, 0).items():
        x.write(f"home/four/{name}", data)


@app_step("the user selects an image in each")
def s30(context):
    x = context.ui
    x.show(left=x.path("home/half"))
    a.open_area(x)
    context.strips = []
    for folder in ("half", "four"):
        x.go("left", x.path(f"home/{folder}"))
        a.pick(x, "img02.png")
        time.sleep(1.5)
        context.strips.append((folder, a.pv(x).get("filmstrip"), len(x.all(prefix="lower:right:preview.film:"))))


@app_step("there is no filmstrip")
def s31(context):
    for folder, strip, thumbs in context.strips:
        assert not (strip or {}).get("names") and not thumbs, f"{folder}: a filmstrip {strip}"


# ---------------------------------------------------------------- what is drawn
@app_step("a file that the Mac cannot preview")
def s32(context):
    a.folder(context, {"odd.zzqx": os.urandom(3000), "a.txt": "a"})


@app_step("the user selects it")
def s33(context):
    context.ui.click_row("left", _only(context))


def _only(context):
    """The file the Given of this scenario is about."""
    name = context.scenario.name
    table = {"US-24 AC11 (main)": "odd.zzqx", "US-25 AC1 (main)": "all.md", "US-25 AC4 (main)": "net.md",
             "US-25 AC5 (main)": "pic.md", "US-25 AC7 (main)": "big.py", "US-25 AC12 (corner)": "cloud.md",
             "US-25 AC13 (corner)": "out.md"}
    return table[name]


@app_step("the Preview tab shows its icon, name, size and date, and says that there is no preview")
def s34(context):
    x = context.ui
    p = a.wait_pv(x, "odd.zzqx")
    x.says(T("look.none"))
    assert p["shows"] in ("none", "facts"), p
    words = " ".join(x.texts_of(x.get(ident="lower:right:preview")))
    assert "odd.zzqx" in words and "KB" in words, words
    assert "Today" in words or "2026" in words, words
    x.get(ident="lower:right:preview.content")


@app_step("the user drags the edge at its left and starts Werf again")
def s35(context):
    x = context.ui
    before = a.pv(x)["width"]
    ex, ey, ew, eh = x.frame(x.get(ident="lower.divider"))
    x.drag((ex + ew / 2, ey + eh / 2), (ex + ew / 2 - 120, ey + eh / 2))
    context.width = eventually(lambda: a.pv(x)["width"] if a.pv(x)["width"] > before + 40 else None,
                               f"the area is wider than {before}")
    x.restart()


@app_step("the preview has the new width")
def s36(context):
    x = context.ui

    def check():
        assert abs(a.pv(x)["width"] - context.width) <= 2, f"{a.pv(x)['width']} and was {context.width}"
        return True
    eventually(check, "the new width")


@app_step("a local photo of 5 MB and a Markdown file of 100 KB, and Werf was just started")
def s37(context):
    x = context.ui
    x.write("home/pv/photo.png", a.png(1450, 1150, noise=True))
    x.write("home/pv/read.md", ("# Title\n\nSome words in a line of a note.\n\n" * 2500)[:100_000])
    a.folder(context, {})
    x.restart()
    x.row("left", "photo.png")


@app_step("each is selected 20 times, the first one right after the start")
def s38(context):
    x = context.ui
    context.ms = {"photo.png": [], "read.md": []}
    x.click_row("left", "photo.png")
    for i in range(40):
        name = ("photo.png", "read.md")[i % 2]
        if i:
            x.key("down" if name == "read.md" else "up")
        a.wait_pv(x, name)
        got = eventually(lambda: a.times(x, "previewShown")[sum(map(len, context.ms.values())):],
                         f"a previewShown time for {name}")
        context.ms[name].append(got[-1])


@app_step("in 19 of 20 times the preview is there within 500 ms")
def s39(context):
    for name, ms in context.ms.items():
        assert sum(v <= 500 for v in ms) >= 19, f"{name}: {ms}"


@app_step("a web page file, a mail file, an SVG picture and a Word file that each point to a picture on a test server")
def s40(context):
    x = context.ui
    url = a.counting_server(context)
    x.mkdir("home/pv")
    a.docx(x.path("home/pv/word.docx"), url + "/word.png")
    a.folder(context, {
        "page.html": f"<html><body>page-words<img src='{url}/page.png'></body></html>",
        "letter.eml": ("From: a@example.org\r\nTo: b@example.org\r\nSubject: hello\r\nMIME-Version: 1.0\r\n"
                       "Content-Type: text/html; charset=utf-8\r\n\r\n"
                       f"<html><body>mail-words<img src='{url}/mail.png'></body></html>\r\n"),
        "picture.svg": ("<svg xmlns='http://www.w3.org/2000/svg' width='100' height='100'>"
                        "<rect width='100' height='100' fill='red'/>"
                        f"<image href='{url}/svg.png' width='50' height='50'/></svg>")})


@app_step("the user selects them one after the other, and presses the space bar on each")
def s41(context):
    x = context.ui
    context.shown = {}
    for name in ("page.html", "letter.eml", "picture.svg", "word.docx"):
        p = a.pick(x, name)
        time.sleep(1.0)
        p = a.pv(x)
        words = x.texts_of(x.get(ident="lower:right:preview"))
        x.key("space")
        q = a.wait_pv(x, name, get=a.ql)
        time.sleep(1.0)
        context.shown[name] = (p, a.ql(x), words)
        x.key("space")
        eventually(lambda: not a.ql(x), "Quick Look is closed")


@app_step("the web page and the mail are shown as text, and the SVG and the Word file as a picture of their "
          "contents or with the text that there is no preview")
def s42(context):
    for name, marker in (("page.html", "page-words"), ("letter.eml", "mail-words")):
        p, q, words = context.shown[name]
        for where in (p, q):
            assert where["shows"] == "text" and marker in where.get("text", ""), f"{name}: {where}"
        assert any(T("look.asText") in w for w in words), f"{name}: {words}"
    for name in ("picture.svg", "word.docx"):
        p, q, words = context.shown[name]
        for where in (p, q):
            assert where["shows"] in ("picture", "quickLook") or \
                (where["shows"] in ("none", "cannot") and any(T("look.none") in w or T("look.cannot") in w
                                                              for w in words)), f"{name}: {where} {words}"


@app_step("the preview shows a film with sound")
def s43(context):
    x = context.ui
    x.mkdir("home/pv")
    shutil.copyfile(a.FIXTURES / "film.mp4", x.path("home/pv/film.mp4"))
    a.folder(context, {})
    a.pick(x, "film.mp4")
    x.get(text=T("look.play.aria"))


@app_step("the user does nothing")
def s44(context):
    context.playing = []
    for _ in range(4):
        time.sleep(0.6)
        context.playing.append(a.pv(context.ui).get("playing"))


@app_step("the film does not play by itself")
def s45(context):
    x = context.ui
    assert not any(context.playing), context.playing
    assert x.all(text=T("look.play.aria")) and not x.all(text=T("look.pause.aria"))


@app_step("a copy waits for a choice between two files, and one of them is only online")
def s46(context):
    x = context.ui
    x.write("home/src/both.txt", "o" * 3000)
    x.write("home/dst/both.txt", "local words of the target")
    x.settings(cloud=[{"name": "Cloud", "folder": str(x.path("home/src")),
                       "onlineOnly": [{"path": str(x.path("home/src/both.txt")), "bytes": 3000}]}])
    x.show(left=x.path("home/src"), right=x.path("home/dst"))
    x.select("left", "both.txt")
    x.key("f5")
    x.get(ident="ghost.go")


def _compare(x):
    """The paths of the compare in the state and every text on screen once it is shown."""
    def check():
        st = x.state()
        for p in (st.get("preview"), st.get("quickLook")):
            if p and p.get("compare"):
                return p["compare"]
        d = x.all(ident="dialog")
        return ["(dialog)"] if d else None
    paths = eventually(check, "the two files stand next to each other")
    time.sleep(1.5)
    dialog = x.all(ident="dialog")
    words = x.texts_of(dialog[0]) if dialog else x.screen()
    return paths, words


@app_step("that one shows its facts and an icon, the other one its preview, and nothing is downloaded")
def s47(context):
    x = context.ui
    paths, words = _compare(x)
    assert len(paths) == 2 or paths == ["(dialog)"], paths
    text = " ".join(words)
    assert "local words of the target" in text, f"no preview of the local file: {words}"
    assert "ooooooooo" not in text, "the contents of the online file are shown"
    assert "KB" in text and (T("look.isOnline").split("{")[0].strip() in text or "only online" in text.lower()), words
    assert not a.downloads(x), a.downloads(x)


@app_step("a copy waits for a choice, because a photo with that name exists in the target")
def s48(context):
    x = context.ui
    x.write("home/src/same.png", a.png(300, 200, seed=1))
    x.write("home/dst/same.png", a.png(200, 300, seed=2, noise=True))
    os.utime(x.path("home/src/same.png"), (1709640000, 1709640000))
    os.utime(x.path("home/dst/same.png"), (1700000000, 1700000000))
    x.show(left=x.path("home/src"), right=x.path("home/dst"))
    x.select("left", "same.png")
    x.key("f5")
    x.get(ident="ghost.go")


@app_step("both photos are in view next to each other, with size, dates and folder")
def s49(context):
    x = context.ui
    paths, words = _compare(x)
    dialog = x.all(ident="dialog")
    text = " ".join(words)
    assert "src" in text and "dst" in text, f"the folders are not named: {words}"
    assert "KB" in text, f"no sizes: {words}"
    assert "2024" in text and "2023" in text, f"no dates: {words}"
    root = dialog[0].el if dialog else macax.attr(x.app.el, "AXMainWindow")
    pictures = sorted(macax.frame(n.el) for n in macax.nodes(root)
                      if n.role == "AXImage" and macax.frame(n.el)[2] >= 80 and macax.frame(n.el)[3] >= 80)
    assert len(pictures) >= 2 and pictures[-1][0] >= pictures[0][0] + pictures[0][2] - 2, \
        f"not two pictures next to each other: {pictures} (paths {paths})"


# ---------------------------------------------------------------- outside changes
@app_step("the preview shows a text file")
def s50(context):
    a.folder(context, {"live.txt": "old words"})
    assert "old words" in a.pick(context.ui, "live.txt").get("text", "")


@app_step("another program saves new text in it")
def s51(context):
    context.ui.path("home/pv/live.txt").write_text("brand new words, longer than before")
    context.changed_at = time.time()


@app_step("the preview shows the new text within 2 seconds")
def s52(context):
    x = context.ui
    eventually(lambda: "brand new words" in a.pv(x).get("text", ""), "the new text",
               max(0.5, context.changed_at + 2.3 - time.time()))


@app_step("the preview shows a file")
def s53(context):
    a.folder(context, {"going.txt": "about to go", "stays.txt": "stays"})
    a.pick(context.ui, "going.txt")


@app_step("another program deletes that file")
def s54(context):
    os.remove(context.ui.path("home/pv/going.txt"))


@app_step("the file leaves the list, and the preview says that nothing is selected")
def s55(context):
    x = context.ui
    x.wait_rows("left", lambda r: "going.txt" not in r, "going.txt left the list")
    x.says(T("look.nothing"))
    assert not a.pv(x).get("path"), a.pv(x)


# ---------------------------------------------------------------- many, several, none
@app_step("a folder of 1,000 photos")
def s56(context):
    x = context.ui
    x.mkdir("home/pv")
    pictures = [a.png(640, 480, seed=i) for i in range(20)]
    for i in range(1000):
        x.path(f"home/pv/p{i:04d}.png").write_bytes(pictures[i % 20])
    a.folder(context, {})
    a.pick(x, "p0000.png")


@app_step("the user holds the down arrow for 5 seconds and lets go")
def s57(context):
    x = context.ui
    context.before_times = len(a.times(x, "selected")), len(a.times(x, "previewShown"))
    x.front()
    a.hold_down(5)
    context.released = time.time()


@app_step("each step of the selection is drawn within 200 ms, and within 500 ms after letting go the preview "
          "shows the selected photo")
def s58(context):
    x = context.ui
    time.sleep(1.0)
    st = x.state()
    selected = st["panes"]["left"]["selected"]
    assert len(selected) == 1 and selected[0] > "p0040.png", f"the selection did not move far: {selected}"
    assert str(st["preview"]["path"]).endswith("/" + selected[0]), f"{st['preview']['path']} and {selected}"
    steps = a.times(x, "selected")[context.before_times[0]:]
    assert steps and max(steps) <= 200, f"selected: {len(steps)} steps, longest {max(steps or [None])}"
    shown = a.times(x, "previewShown")[context.before_times[1]:]
    assert shown and shown[-1] <= 500, f"previewShown: {shown[-5:]}"


@app_step("several files are selected")
def s59(context):
    x = context.ui
    a.folder(context, {"a.txt": "words a", "b.txt": "words b", "c.txt": "words c"})
    x.click_row("left", "a.txt")
    x.click_row("left", "c.txt", mods=("cmd",))
    x.click_row("left", "b.txt", mods=("cmd",))
    x.wait_selected("left", ["a.txt", "b.txt", "c.txt"])


@app_step("the user looks at the Preview tab")
@app_step("the user looks at the preview")
def s60(context):
    x = context.ui
    x.get(ident="lower:right:preview")
    time.sleep(0.7)
    if context.scenario.name.startswith("US-24 AC23"):
        x.click_row("left", "Box")
        a.wait_pv(x, "Box")
        context.folder_view = a.pv(x), x.texts_of(x.get(ident="lower:right:preview"))
        x.click_row("left", "Box", mods=("cmd",))
        x.wait_selected("left", [])


@app_step("it shows the file that was selected last, and says how many are selected")
def s61(context):
    x = context.ui
    p = a.wait_pv(x, "b.txt")
    assert p.get("selected") == 3, p
    x.says(T("look.severalShown", n=3, name="b.txt"))


@app_step("a folder is selected, or nothing")
def s62(context):
    x = context.ui
    x.mkdir("home/pv/Box")
    for n in (1, 2, 3):
        x.write(f"home/pv/Box/{n}.txt", "x")
    a.folder(context, {"z.txt": "z"})


@app_step("for a folder it shows icon, name and number of items; for nothing it says so")
def s63(context):
    x = context.ui
    p, words = context.folder_view
    assert p["shows"] == "folder", p
    text = " ".join(words)
    assert "Box" in text and T("common.items", n=3) in text, words
    x.says(T("look.nothing"))


@app_step("a damaged photo and a damaged PDF")
def s64(context):
    a.folder(context, {"bad.jpg": b"\xff\xd8\xff\xe0" + os.urandom(2000), "bad.pdf": b"%PDF-1.4\n" + os.urandom(2000),
                       "good.txt": "good words"})


@app_step("the user selects them")
def s65(context):
    x = context.ui
    context.bad = {}
    for name in ("bad.jpg", "bad.pdf"):
        a.pick(x, name)
        time.sleep(1.5)
        context.bad[name] = a.pv(x), x.texts_of(x.get(ident="lower:right:preview"))


@app_step("the preview says that it cannot show them, and Werf goes on working")
def s66(context):
    x = context.ui
    wrong = {n: (p["shows"], w) for n, (p, w) in context.bad.items()
             if not any(T("look.cannot") in t for t in w)}
    assert not wrong, f"no '{T('look.cannot')}' for {wrong}"
    x.alive()
    assert "good words" in a.pick(x, "good.txt").get("text", "")


# ================================================================= US-25
@app_step("a Markdown file with headings, bold text, a list, a table, a task list and a code block")
def m1(context):
    a.folder(context, {"all.md": MD, "a.txt": "a"})


@app_step("each of them is drawn as such, without the Markdown signs")
def m2(context):
    x = context.ui
    p = a.wait_pv(x, "all.md")
    assert p["shows"] == "page", p
    assert set(p["blocks"]) >= {"heading", "bold", "list", "table", "taskList", "code"}, p["blocks"]
    text = p["text"]
    for word in ("Big Heading", "boldword", "apple", "colA", "open task", "codeline = 1"):
        assert word in text, f"{word} is not drawn: {text!r}"
    for sign in ("# Big", "**", "|---", "[ ]", "[x]", "```", "| one"):
        assert sign not in text, f"the sign {sign!r} is drawn: {text!r}"


@app_step("a Swift, a Python and a shell file")
def m3(context):
    a.folder(context, {"a.swift": '// a comment\nlet name = "a text"\n',
                       "b.py": '# a comment\ndef f():\n    return "a text"\n',
                       "c.sh": '# a comment\nif true; then\n  echo "a text"\nfi\n'})


@app_step("the user selects each of them")
def m4(context):
    x = context.ui
    context.each = {}
    names = ("a.swift", "b.py", "c.sh") if context.scenario.name.startswith("US-25 AC2") else ("latin.txt", "plain")
    for name in names:
        a.pick(x, name)
        time.sleep(1.5)
        context.each[name] = a.pv(x), x.texts_of(x.get(ident="lower:right:preview"))


@app_step("its keywords, texts and comments have different colours")
def m5(context):
    for name, (p, _) in context.each.items():
        c = p.get("colours")
        assert c and len({c.get("keyword"), c.get("text"), c.get("comment")}) == 3 and all(c.values()), f"{name}: {c}"


def _plain_button(x):
    return x.get(ident="lower:right:preview:look.plain")


@app_step("a Markdown file is shown as a page in the preview")
def m6(context):
    a.folder(context, {"one.md": "# First page\n\n**bold**\n", "two.md": "# Second page\n"})
    assert a.pick(context.ui, "one.md")["shows"] == "page"


@app_step('the user clicks the button "Plain text" above it')
def m7(context):
    x = context.ui
    b = _plain_button(x)
    assert T("look.plain") in b.names, b.names
    assert x.frame(b)[1] < x.frame(x.get(ident="lower:right:preview.content"))[1], "the button is not above the page"
    x.click(b)


@app_step("the file is shown as it is written; the same button brings the page back, and the next file starts as a page")
def m8(context):
    x = context.ui

    def plain():
        p = a.pv(x)
        return "# First page" in p.get("text", "") and "**bold**" in p["text"]
    eventually(plain, "the file as it is written")
    x.click(_plain_button(x))
    eventually(lambda: a.pv(x)["shows"] == "page" and "#" not in a.pv(x)["text"], "the page is back")
    x.click(_plain_button(x))
    eventually(plain, "plain again")
    p = a.pick(x, "two.md")
    assert p["shows"] == "page" and not p.get("plain") and "#" not in p["text"], p


@app_step("a Markdown file with a picture on a test server and a piece of HTML that loads a script from it")
def m9(context):
    url = a.counting_server(context)
    a.folder(context, {"net.md": f"# Net\n\n![the far picture]({url}/p.png)\n\n<script src=\"{url}/s.js\"></script>\n",
                       "a.txt": "a"})


@app_step("the place of the picture shows its description, the HTML is shown as text")
def m10(context):
    p = a.wait_pv(context.ui, "net.md")
    time.sleep(1.0)
    p = a.pv(context.ui)
    assert "the far picture" in p["text"], p
    assert "<script" in p["text"], p
    assert not any(q.get("drawn") for q in p.get("pictures") or []), p


@app_step("a Markdown file with a picture from the same folder")
def m11(context):
    a.folder(context, {"pic.md": "# With picture\n\n![the near one](near.png)\n", "near.png": PHOTO})


@app_step("the picture is shown")
def m12(context):
    x = context.ui
    a.wait_pv(x, "pic.md")
    eventually(lambda: [q for q in a.pv(x).get("pictures") or [] if q.get("name") == "near.png" and q.get("drawn")],
               "the picture near.png is drawn")


@app_step("a Markdown file with a link to a web page")
def m13(context):
    a.folder(context, {"web.md": "# Links\n\nSee [the far page](https://example.org/page) now.\n"})
    a.pick(context.ui, "web.md")


@app_step("the user clicks the link")
def m14(context):
    x = context.ui
    time.sleep(0.7)
    assert not [l for l in x.seen() if l.get("seen") in ("openedUrl", "opened", "started")], "opened before the click"
    a.click_text(x, "lower:right:preview.content", "the far page" if "AC6" in context.scenario.name else "the tool")


@app_step("the browser opens that page; nothing opened before the click")
def m15(context):
    x = context.ui
    line = x.wait_seen("openedUrl")
    assert line["url"] == "https://example.org/page", line


@app_step("a code file of 3 MB")
def m16(context):
    a.folder(context, {"big.py": ("def f():\n    return 'text'  # comment\n" * 90000)[:3_000_000], "a.txt": "a"})


@app_step("it is shown as plain text, and says that it is too large for colours")
def m17(context):
    x = context.ui
    a.wait_pv(x, "big.py")
    x.says(T("look.tooLargeForColour"))
    p = a.pv(x)
    assert p["shows"] in ("text", "code") and not p.get("colours") and "def f" in p["text"], \
        {k: v for k, v in p.items() if k != "text"}


@app_step("text in the preview is selected")
def m18(context):
    x = context.ui
    a.folder(context, {"copy.txt": "copy these words"})
    a.pick(x, "copy.txt")
    subprocess_clear()
    x.click(x.get(ident="lower:right:preview.content"))
    x.key("cmd+a")


def subprocess_clear():
    import subprocess
    subprocess.run(["pbcopy"], input=b"nothing yet", check=True)


@app_step("the user presses Cmd-C")
def m19(context):
    context.files_before = context.ui.files("home")
    context.ui.key("cmd+c")


@app_step("that text is on the clipboard, and no file is copied")
def m20(context):
    x = context.ui
    eventually(lambda: a.pasteboard() == "copy these words", "the text is on the clipboard")
    from AppKit import NSPasteboard
    types = list(NSPasteboard.generalPasteboard().types() or [])
    assert "public.file-url" not in types and "NSFilenamesPboardType" not in types, types
    assert x.files("home") == context.files_before


@app_step("a selected Markdown file, and then a code file of 3 MB")
def m21(context):
    a.folder(context, {"a.md": "# Quick page\n\n**bold**\n",
                       "b.py": ("def f():\n    return 1\n" * 150000)[:3_000_000] + "\n# the-very-end\n"}, False)
    context.ui.click_row("left", "a.md")


@app_step("the floating Quick Look shows the first as a page, and the second as plain text that is not cut off")
def m22(context):
    x = context.ui
    q = a.wait_pv(x, "a.md", get=a.ql)
    assert q["shows"] == "page" and "#" not in q["text"], q
    x.key("space")
    eventually(lambda: not a.ql(x), "Quick Look is closed")
    x.click_row("left", "b.py")
    x.key("space")
    q = a.wait_pv(x, "b.py", timeout=10, get=a.ql)
    assert q["shows"] in ("text", "code") and not q.get("colours"), {k: v for k, v in q.items() if k != "text"}
    assert not q.get("cut") and "the-very-end" in q["text"], f"cut: {q.get('cut')}, {len(q['text'])} characters"


@app_step("a Markdown file of 10 KB that is only online")
def m23(context):
    x = context.ui
    x.write("home/pv/far.md", "# Far\n\nsecret-words\n" + "x" * 10_000)
    os.utime(x.path("home/pv/far.md"), (1709640000, 1709640000))  # 5 March 2024
    x.settings(cloud=[{"name": "Cloud", "folder": str(x.path("home/pv")),
                       "onlineOnly": [{"path": str(x.path("home/pv/far.md")), "bytes": 10_240}]}])
    a.folder(context, {}, False)
    x.click_row("left", "far.md")


@app_step("the user presses the space bar and waits 3 seconds")
def m24(context):
    context.ui.key("space")
    time.sleep(3)


@app_step("its name, size and date are shown, and it is still online only")
def m25(context):
    x = context.ui
    q = a.wait_pv(x, "far.md", get=a.ql)
    panel = x.all(ident="quicklook")
    words = x.texts_of(panel[0]) if panel else x.screen()
    text = " ".join(words)
    assert "far.md" in text and "KB" in text and "2024" in text, words
    assert "secret-words" not in text and "secret-words" not in q.get("text", "")
    assert not a.downloads(x), a.downloads(x)
    assert x.marked("left", "far.md"), "the row is no longer marked online only"


@app_step("a Markdown file with a link to a program on this Mac")
def m26(context):
    x = context.ui
    exe = x.path("home/Applications/Tool.app/Contents/MacOS/Tool")
    x.write("home/Applications/Tool.app/Contents/MacOS/Tool", f"#!/bin/sh\ntouch '{x.path('home/ran')}'\n")
    os.chmod(exe, 0o755)
    x.write("home/Applications/Tool.app/Contents/Info.plist",
            '<?xml version="1.0"?><plist version="1.0"><dict><key>CFBundleExecutable</key><string>Tool</string>'
            "<key>CFBundleIdentifier</key><string>org.example.tool</string></dict></plist>")
    a.folder(context, {"run.md": f"# Run\n\nStart [the tool]({x.path('home/Applications/Tool.app').as_uri()}) now.\n"})
    a.pick(x, "run.md")


@app_step("the program does not start; Werf shows it in the active pane")
def m27(context):
    x = context.ui
    x.wait_folder("left", x.path("home/Applications"))
    x.wait_selected("left", ["Tool.app"])
    time.sleep(1)
    assert not x.path("home/ran").exists(), "the program ran"
    assert not [l for l in x.seen() if l.get("seen") in ("started", "opened")], x.seen()[-5:]


@app_step("a Markdown file with a picture that is only online")
def m28(context):
    x = context.ui
    x.write("home/pv/remote.png", PHOTO)
    x.settings(cloud=[{"name": "Cloud", "folder": str(x.path("home/pv")),
                       "onlineOnly": [{"path": str(x.path("home/pv/remote.png")), "bytes": 5000}]}])
    a.folder(context, {"cloud.md": "# Cloud\n\n![the cloudy one](remote.png)\n"})


@app_step("the description of the picture is shown, and nothing is downloaded")
def m29(context):
    x = context.ui
    a.wait_pv(x, "cloud.md")
    time.sleep(2.5)
    p = a.pv(x)
    assert "the cloudy one" in p["text"], p
    assert not any(q.get("drawn") for q in p.get("pictures") or []), p
    assert not a.downloads(x), a.downloads(x)


@app_step("a Markdown file with a picture outside its own folder and the folders in it")
def m30(context):
    context.ui.write("home/outside.png", PHOTO)
    a.folder(context, {"out.md": "# Out\n\n![the outside one](../outside.png)\n"})


@app_step("the description of the picture is shown, and not the picture")
def m31(context):
    x = context.ui
    a.wait_pv(x, "out.md")
    time.sleep(1.0)
    p = a.pv(x)
    assert "the outside one" in p["text"], p
    assert not any(q.get("drawn") for q in p.get("pictures") or []), p


@app_step("a text file that is not in UTF-8, and one without an extension")
def m32(context):
    a.folder(context, {"latin.txt": "café crème in latin one\n".encode("latin-1"), "plain": "words without extension\n"})


@app_step("the text is readable, or the preview says that it cannot show it")
def m33(context):
    for name, want in (("latin.txt", "in latin one"), ("plain", "words without extension")):
        p, words = context.each[name]
        assert want in (p.get("text") or "") or any(T("look.cannot") in w for w in words), f"{name}: {p} {words}"
