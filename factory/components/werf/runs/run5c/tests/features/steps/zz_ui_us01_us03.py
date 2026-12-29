"""App steps of US-1 to US-3."""
import http.server
import os
import re
import shutil
import subprocess
import threading
import time

import macax
import werf
from ui import T, eventually, fixed
from uisteps import (app_step, clash, drag_row, filter_text, open_bar, place, row_names, snap, unchanged_files)


# ================================================================= US-1
@app_step("the user has not changed the sort order of Downloads")
def us1_1a(context):
    pass  # a fresh test folder


@app_step("Downloads holds a file added 2 days ago and a file added 1 minute ago")
def us1_1b(context):
    x = context.ui
    x.write("home/Downloads/a-older.txt", "old")
    time.sleep(1.2)   # the date added is set by the disk: the order of making gives the order of adding
    x.write("home/Downloads/z-newer.txt", "new")
    # the date modified is the other way round, so a list sorted by it would not pass
    now = time.time()
    os.utime(x.path("home/Downloads/z-newer.txt"), (now - 9 * 86400, now - 9 * 86400))
    x.mkdir("home/Downloads/folder")


@app_step("the user opens Downloads with a click on its place")
def us1_1c(context):
    x = context.ui
    x.start()
    x.press(place(x, "Downloads"))
    x.wait_folder("left", x.path("home/Downloads"))


@app_step("the file added 1 minute ago is the first file of the list, below the folders")
def us1_1d(context):
    context.ui.wait_rows("left", lambda r: r == ["folder", "z-newer.txt", "a-older.txt"],
                         "folder, newest, older")


DRIVES = ("pCloud Drive", "Dropbox", "Google Drive")


@app_step("the apps of 3 cloud drives, one of them pCloud Drive, have their folders on the Mac")
def us1_8a(context):
    x = context.ui
    for d in DRIVES:
        x.write(f"home/{d}/in {d}.txt", d)
    x.settings(cloud=[{"name": d, "folder": str(x.path(f"home/{d}")), "available": True} for d in DRIVES])


@app_step("the user opens Werf")
def us_open(context):
    context.ui.start()


@app_step("the sidebar shows 3 cloud drives, and a click on each one opens its top folder")
def us1_8b(context):
    from uisteps import side_item, side_items
    x = context.ui
    eventually(lambda: len(side_items(x, "cloud")) == 3, "3 cloud drives in the sidebar")
    for d in DRIVES:
        x.press(side_item(x, "cloud", d))
        x.wait_folder("left", x.path(f"home/{d}"))


def _cloud(context, files, available=True, **more):
    x = context.ui
    x.mkdir("home/Cloud")
    online = []
    for name, is_online in files:
        p = x.write(f"home/Cloud/{name}", size=1500)
        if is_online:
            online.append({"path": str(p), "bytes": 1500})
    x.settings(cloud=[{"name": "Cloud", "folder": str(x.path("home/Cloud")), "available": available,
                       "onlineOnly": online}], **more)


@app_step("a cloud folder with 1 file that is only online and 1 file that is on the Mac")
def us1_9a(context):
    _cloud(context, [("online.txt", True), ("local.txt", False)])


@app_step("the user opens that folder")
def us1_9b(context):
    x = context.ui
    if "US-41" in context.scenario.feature.tags:
        return open_of_given(context)
    x.show(left=x.path("home/Cloud"))


@app_step("the first file has the mark for online only and the second has not")
def us1_9c(context):
    x = context.ui
    eventually(lambda: x.marked("left", "online.txt"), "online.txt has the cloud mark")
    assert not x.marked("left", "local.txt"), "local.txt has the cloud mark"


@app_step("the first file is still online only on disk")
def us_still_online(context):
    x = context.ui
    time.sleep(0.5)
    assert not x.seen("download"), f"a download was started: {x.seen('download')}"


@app_step("a cloud drive in the sidebar whose folder is not available, because its app does not run")
def us1_10a(context):
    x = context.ui
    x.settings(cloud=[{"name": "Sleeping Drive", "folder": str(x.path("home/gone-drive")), "available": False}])
    x.start()


@app_step("the user clicks on that drive")
def us1_10b(context):
    from uisteps import side_item
    x = context.ui
    x.click(side_item(x, "cloud", "Sleeping Drive"))


@app_step("the sidebar shows the drive as unavailable, and Werf still runs")
def us1_10c(context):
    x = context.ui
    x.says(T("side.driveUnavailable"))
    x.alive()
    x.state()


@app_step("the second pane is hidden, and a drop needs ghost files in a folder that is not in view")
def us1_12a(context):
    x = context.ui
    x.write("home/src/file.txt", "f")
    x.write("home/Documents/file.txt", "old")    # a name clash: the drop needs ghost files
    x.show(left=x.path("home/src"))
    x.key("cmd+\\")
    x.wait_state(lambda s: not s["panes"]["right"]["shown"], "the second pane is hidden")


@app_step("the user drops the file on the place of that folder")
def us1_12b(context):
    x = context.ui
    drag_row(x, "left", "file.txt", x.point(place(x, "Documents")))


@app_step("the second pane comes back and shows that folder with the ghost files")
def us1_12c(context):
    x = context.ui
    x.wait_folder("right", x.path("home/Documents"))
    x.get(ident="right:ghost:file.txt")
    assert x.path("home/Documents/file.txt").read_text() == "old", "the file is replaced before Enter"
    assert x.path("home/src/file.txt").exists(), "the file left before Enter"


# ================================================================= US-2
WORDS = "notice period"


def _search_files(x, files):
    x.settings(search={"mode": "fixed", "files": [{"path": str(x.path(r)), "text": t} for r, t in files]})


def _make_found(x, files):
    for rel, text in files:
        x.write(rel, text)
    _search_files(x, files)


def results(x):
    out = {}
    for n in x.all(prefix="bar.result:"):
        tail = n.ident.split(":")[1]
        if tail.isdigit():
            out.setdefault(int(tail), " ".join(x.texts_of(n)))
    return [out[k] for k in sorted(out)]


def bar_line(x, text):
    return eventually(lambda: [n for n in x.all(prefix="bar.line:")
                               if text.lower() in " ".join(x.texts_of(n)).lower()], f"a line {text!r}")[0]


def find_in_files(context, words, folder="home/open", wait=True):
    x = context.ui
    x.mkdir(folder) if folder.startswith("home") else None
    x.show(left=x.path(folder))
    open_bar(x, words)
    x.press(bar_line(x, "Find in files"))
    if wait:
        x.wait_seen("search")


@app_step('a text file named a7.txt in a subfolder of the open folder, with the words "notice period" in it, '
          'indexed by Spotlight')
def us2_1a(context):
    _make_found(context.ui, [("home/open/sub/a7.txt", f"The {WORDS} is one month.")])


@app_step('the user types "notice period" in the one bar and picks "Find in files"')
def us2_1b(context):
    find_in_files(context, WORDS)


@app_step("a7.txt is in the results with its folder")
def us2_1c(context):
    x = context.ui
    eventually(lambda: any("a7.txt" in r and "sub" in r for r in results(x)), "a7.txt with its folder")


@app_step("a file that matches is outside the open folder")
def us2_2a(context):
    _make_found(context.ui, [("home/elsewhere/far.txt", WORDS)])


@app_step("the results show the open folder only")
def us2_2b(context):
    x = context.ui
    find_in_files(context, WORDS)
    x.says("Nothing found")
    assert not any("far.txt" in r for r in results(x)), results(x)


@app_step("the user switches the search to the whole Mac")
def us2_2c(context):
    x = context.ui
    other = x.all(text=T("one.scope.mac"), exact=True)
    # one switch: it shows the scope in hand, and a press changes it
    x.press(other[0] if other else x.get(ident="bar.scope"))
    x.says(T("one.scope.mac"))


@app_step("that file is in the results")
def us2_2d(context):
    x = context.ui
    eventually(lambda: any("far.txt" in r for r in results(x)), "far.txt in the results")


@app_step("2 PDF files and 1 text file match the words, and one PDF was changed in the last 7 days")
def us2_3a(context):
    x = context.ui
    _make_found(x, [("home/open/old.pdf", WORDS), ("home/open/new.pdf", WORDS), ("home/open/note.txt", WORDS)])
    past = time.time() - 40 * 86400
    os.utime(x.path("home/open/old.pdf"), (past, past))


def _menu_choice(x, ident, text):
    """Open a menu above the results and take an item; a press while another menu still closes is repeated."""
    time.sleep(0.8)
    x.press(x.get(ident=ident))
    for attempt in range(2):
        try:
            item = eventually(lambda: [n for n in macax.nodes(x.app.el)
                                       if n.role == "AXMenuItem" and text in n.names], f"the item {text}", 2)[0]
            break
        except AssertionError:
            if attempt:
                raise
            x.press(x.get(ident=ident))
    x.press(item)


@app_step("the user limits the search to PDF files changed in the last 7 days")
def us2_3b(context):
    x = context.ui
    find_in_files(context, WORDS)
    eventually(lambda: len(results(x)) == 3, "3 results")
    _menu_choice(x, "bar.kind", T("one.kind.pdf"))
    _menu_choice(x, "bar.date", T("one.date.week"))


@app_step("the results show only that one PDF file")
def us2_3c(context):
    x = context.ui
    eventually(lambda: len(results(x)) == 1 and "new.pdf" in results(x)[0], "only new.pdf")


@app_step("a result in the one bar")
def us2_4a(context):
    _make_found(context.ui, [("home/open/sub/found.txt", WORDS)])
    context.found = ("home/open/sub", "found.txt")
    find_in_files(context, WORDS)
    eventually(lambda: any("found.txt" in r for r in results(context.ui)), "found.txt in the results")


@app_step("the user presses Enter on it")
def us2_4b(context):
    context.ui.key("return")


@app_step("the active pane shows the folder of that file with the file selected")
def us2_4c(context):
    x = context.ui
    folder, name = context.found
    x.wait_folder("left", x.path(folder))
    x.wait_selected("left", [name])


@app_step("a typed text that matches 5 items in the open folder")
def us2_5a(context):
    x = context.ui
    for i in range(5):
        x.write(f"home/open/rep{i}.txt", "x")
    x.write("home/open/other.txt", "x")
    x.show(left=x.path("home/open"))


@app_step("the one bar shows the matches")
def us2_5b(context):
    x = context.ui
    filter_text(x, "rep")
    x.says("5 match")


@app_step('the line "Find in files" is under them')
def us2_5c(context):
    x = context.ui
    line = bar_line(x, "Find in files")
    count = x.says("5 match")
    assert x.frame(line)[1] > x.frame(count)[1], "the line is not under the matches"


@app_step("a connection monitor that counts the network connections of Werf")
def us2_6a(context):
    _make_found(context.ui, [("home/open/a.txt", WORDS)])
    context.ui.show(left=context.ui.path("home/open"))


@app_step("the user runs 5 searches")
def us2_6b(context):
    x = context.ui
    for i in range(5):
        open_bar(x, f"notice {i}")
        x.press(bar_line(x, "Find in files"))
        eventually(lambda: len(x.seen("search")) >= i + 1, "the search ran")
        x.key("escape")
        x.gone(ident="bar.field")


@app_step("the monitor counts 0 connections of Werf")
def us2_6c(context):
    time.sleep(1)
    assert len(context.ui.seen("search")) >= 5
    assert not context.ui.seen("connection"), context.ui.seen("connection")


@app_step("the open folder is on a disk that Spotlight does not index")
def us2_7a(context):
    x = context.ui
    x.disk("usb", indexed=False)
    x.write("usb/d/a.txt", WORDS)
    x.show(left=x.path("usb/d"))


@app_step('the user picks "Find in files"')
def us2_pick(context):
    x = context.ui
    words = getattr(context, "words", WORDS)
    if getattr(context, "searched", False):
        return
    if not x.running():
        x.mkdir("home/open")
        x.show(left=x.path("home/open"))
    open_bar(x, words)
    x.press(bar_line(x, "Find in files"))
    x.wait_seen("search")


@app_step("Werf says that this disk is not indexed")
def us2_7c(context):
    context.ui.says("does not index")


@app_step("Spotlight gives no answer for 10 seconds")
def us2_8a(context):
    x = context.ui
    x.write("home/open/abc.txt", "x")
    x.mkdir("home/open/sub")
    x.clock()
    x.settings(search={"mode": "silent"})
    context.silent = True


@app_step("after 10 seconds Werf says that Spotlight does not answer")
def us2_8b(context):
    x = context.ui
    x.says("Searching")
    x.clock(9)
    x.quiet("Spotlight does not answer", 1.0)
    x.clock(11)
    x.says("Spotlight does not answer")


@app_step("filter, go to folder and commands in the one bar work")
def us2_8c(context):
    x = context.ui
    x.key("escape")
    x.gone(ident="bar.field")
    filter_text(x, "abc")
    x.wait_rows("left", lambda r: r == ["abc.txt"], "the filtered list")
    x.key("escape")
    x.go("left", x.path("home/open/sub"))
    open_bar(x, ">Hide Sidebar")
    x.says(T("cmd.sidebar"))
    x.key("return")
    x.wait_state(lambda s: not s["window"]["sidebar"], "the sidebar is hidden")


@app_step("no file matches the words")
def us2_9a(context):
    context.words = "xyzzy plugh"


@app_step("Werf says that nothing was found and shows the words it searched for")
def us2_9b(context):
    x = context.ui
    x.says("Nothing found")

    def message():  # the words stand in the message, not only in the field where they were typed
        return [n for n in x.all(text="Nothing found")
                if n.ident != "bar.field" and any("xyzzy plugh" in t for t in n.names)]
    eventually(message, "the message holds 'Nothing found' and the words", 8)


@app_step("a file named made-up.txt that does not hold the text below")
def us2_10a(context):
    _make_found(context.ui, [("home/open/made-up.txt", "nothing of the kind")])


INJECTION = 'x" || kMDItemFSName == "*'


@app_step('the user searches for: x" || kMDItemFSName == "*')
def us2_10b(context):
    find_in_files(context, INJECTION)


@app_step("the text is searched as plain words, and made-up.txt is not in the results")
def us2_10c(context):
    x = context.ui
    got = x.wait_seen("search")
    assert got.get("words") == INJECTION, got
    x.says("Nothing found")
    assert not any("made-up.txt" in r for r in results(x)), results(x)


@app_step("250 files match the words")
def us2_11a(context):
    _make_found(context.ui, [(f"home/open/m{i:03}.txt", WORDS) for i in range(250)])


@app_step("200 results are shown, and Werf says that there are 50 more")
def us2_11b(context):
    x = context.ui
    eventually(lambda: results(x), "results")
    x.says("50 more", timeout=10)
    x.front()
    for _ in range(205):      # a long list may only hold the rows in view: walk down to its end
        macax.key("down")
    time.sleep(1)
    idents = {n.ident for n in x.all(prefix="bar.result:")}
    assert "bar.result:200" in idents, f"there is no result 200: {sorted(idents)[-5:]}"
    assert "bar.result:201" not in idents, "more than 200 results are shown"


@app_step("a result whose file was deleted after the search")
def us2_12a(context):
    x = context.ui
    _make_found(x, [("home/open/sub/gone.txt", WORDS)])
    find_in_files(context, WORDS)
    eventually(lambda: any("gone.txt" in r for r in results(x)), "gone.txt in the results")
    os.remove(x.path("home/open/sub/gone.txt"))


@app_step("Werf says that the file is gone, and the pane keeps its folder")
def us2_12b(context):
    x = context.ui
    x.says("is gone")
    x.wait_folder("left", x.path("home/open"))


@app_step("a result that is an online only file")
def us2_13a(context):
    x = context.ui
    p = x.write("home/open/cloudfile.txt", WORDS)
    x.settings(cloud=[{"name": "Cloud", "folder": str(x.path("home/open")),
                       "onlineOnly": [{"path": str(p), "bytes": 500}]}])
    _search_files(x, [("home/open/cloudfile.txt", WORDS)])


@app_step("the results are shown")
def us2_13b(context):
    find_in_files(context, WORDS)
    eventually(lambda: results(context.ui), "results")


@app_step("the result has the mark for online only")
def us2_13c(context):
    x = context.ui
    node = x.get(ident="bar.result:1")

    def marked():
        inside = list(macax.nodes(x.get(ident="bar.result:1").el))
        return any(n.ident == "onlineOnly" or T("item.onlineOnly.aria") in " ".join(n.names) for n in inside)
    eventually(marked, "the result has the cloud mark")


@app_step("the file is still online only on disk")
def us2_13d(context):
    us_still_online(context)


def quicklook(x, name):
    """The Quick Look window shows the file: the element of 5.9, or a second window that names it."""
    def check():
        for n in x.all(ident="quicklook"):
            if any(name in t for t in x.texts_of(n)):
                return True
        wins = macax.attr(x.app.el, "AXWindows") or []
        if len(wins) > 1:
            for w in wins:
                if any(name in t for n in macax.nodes(w) if not n.ident.startswith(("left:", "right:"))
                       for t in n.names) and not any(n.ident == "left:list" for n in macax.nodes(w)):
                    return True
        return False
    eventually(check, f"Quick Look shows {name}")


def quicklook_closed(x):
    def check():
        return not x.all(ident="quicklook") and len(macax.attr(x.app.el, "AXWindows") or []) == 1
    eventually(check, "Quick Look is closed")


def _select_one(context, rel, data=None, size=None, **test):
    x = context.ui
    x.write(f"home/q/{rel}", data, size)
    if test:
        x.settings(**test)
    x.show(left=x.path("home/q"))
    x.select("left", rel)
    context.ql_name = context.name = rel
    context.file = x.path(f"home/q/{rel}")


PDF = (b"%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n"
       b"3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n")


@app_step("a found PDF file is selected in the active pane")
def us2_14a(context):
    _select_one(context, "found.pdf", PDF)


@app_step("the user presses the space bar")
def us2_space(context):
    context.ui.key("space")


@app_step("the Quick Look window shows that file")
def us2_14c(context):
    quicklook(context.ui, context.ql_name)


@app_step("the space bar closes it again")
def us2_14d(context):
    context.ui.key("space")
    quicklook_closed(context.ui)


@app_step("a selected file that is only online")
def us2_15a(context):
    x = context.ui
    p = x.path("home/q/far.txt")
    # The date is set before Werf starts: the scenario is about what Quick Look shows, not about a later change.
    x.write("home/q/far.txt", "x" * 1500)
    os.utime(p, (1709640000, 1709640000))  # 5 March 2024
    x.settings(cloud=[{"name": "Cloud", "folder": str(x.path("home/q")),
                       "onlineOnly": [{"path": str(p), "bytes": 1500}]}])
    x.show(left=x.path("home/q"))
    x.select("left", "far.txt")
    context.ql_name = context.name = "far.txt"
    context.file = p


@app_step("its name, size and date are shown")
def us2_15b(context):
    x = context.ui
    quicklook(x, "far.txt")
    x.says(T("look.onlineOnly"))

    def window():
        nodes = x.all(ident="quicklook")
        if nodes:
            return [t for n in nodes for t in x.texts_of(n)]
        return [t for w in (macax.attr(x.app.el, "AXWindows") or [])
                if not any(n.ident == "left:list" for n in macax.nodes(w)) for n in macax.nodes(w) for t in n.names]
    # name, size and date, all inside the Quick Look window (the file is dated 5 March 2024)
    eventually(lambda: any("far.txt" in t for t in window()) and any("KB" in t for t in window())
               and re.search(r"2024|(?<!\d)0?5[./-]0?3[./-]24|(?<!\d)0?3/0?5/24", " ".join(window())),
               "name, size and date in Quick Look")


@app_step("a selected web page file that points to a picture on a test server")
def us2_16a(context):
    hits = []

    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            hits.append(self.path)
            self.send_response(404)
            self.end_headers()

        def log_message(self, *a):
            pass

    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    context.ui.extra.append(server.shutdown)
    context.hits = hits
    url = f"http://127.0.0.1:{server.server_port}/pixel.png"
    _select_one(context, "page.html", f"<html><body>marker-words<img src='{url}'></body></html>")


@app_step("the text of the file is shown")
def us2_16b(context):
    x = context.ui
    x.says(T("look.asText"))
    x.says("marker-words")


@app_step("the test server counts 0 connections")
def us2_16c(context):
    time.sleep(1.5)
    assert not context.hits, context.hits


@app_step("a selected file")
def us_selected_file(context):
    _select_one(context, "sel.txt", "hello")


@app_step('the user picks "Quick Look" in the right-click menu')
def us2_17b(context):
    context.ui.row_menu("left", context.ql_name, "cmd.quickLook")


# ================================================================= US-3
@app_step("Werf has never run on this Mac")
def us3_1a(context):
    for name in ("config", "state"):     # 5.9: empty means that Werf has never run
        folder = context.ui.path(name)
        assert not folder.exists() or not os.listdir(folder), name


@app_step("one window shows two panes side by side, each with a folder")
def us3_1b(context):
    x = context.ui
    assert len(macax.attr(x.app.el, "AXWindows") or []) == 1
    left, right = x.get(ident="left:list"), x.get(ident="right:list")
    assert x.frame(right)[0] >= x.frame(left)[0] + x.frame(left)[2] - 2, "the panes are not side by side"
    panes = x.state()["panes"]
    for side in ("left", "right"):
        assert panes[side]["shown"] and os.path.isdir(panes[side]["folder"]), panes[side]


def _two_panes(context, left=("l1.txt", "l2.txt"), right=("r1.txt", "r2.txt", "r3.txt")):
    x = context.ui
    for n in left:
        x.write(f"home/l/{n}", n)
    for n in right:
        x.write(f"home/r/{n}", n)
    x.show(left=x.path("home/l"), right=x.path("home/r"))


@app_step("an item is selected in the left pane")
def us3_2a(context):
    _two_panes(context)
    context.ui.select("left", "l1.txt")


@app_step("the user selects 2 items in the right pane")
def us3_2b(context):
    context.ui.select("right", "r1.txt", "r2.txt")


@app_step("the left pane still has 1 selected item and the right pane has 2")
def us3_2c(context):
    context.ui.wait_selected("left", ["l1.txt"])
    context.ui.wait_selected("right", ["r1.txt", "r2.txt"])


@app_step("the left pane is active")
def us3_3a(context):
    x = context.ui
    if not x.running():
        _two_panes(context)
    x.make_active("left")


@app_step("the user presses Tab")
def us3_3b(context):
    context.ui.key("tab")


@app_step("the right pane has the coloured header and the bold title")
def us3_3c(context):
    context.ui.wait_state(lambda s: s["panes"]["right"]["active"] and s["panes"]["right"]["headerColoured"]
                          and not s["panes"]["left"]["headerColoured"]
                          and s["panes"]["right"]["titleBold"] and not s["panes"]["left"]["titleBold"],
                          "the right pane is marked active")


@app_step("the left pane is shown at 70% strength, or stronger where the contrast of 4.5 to 1 needs it")
def us3_3d(context):
    context.ui.wait_state(lambda s: 70 <= s["panes"]["left"]["strength"] < 100, "the left pane is dimmed")


def path_part(x, side, n):
    """Part n of the path; the parts behind the three dots are reached through that button."""
    hits = x.all(ident=f"{side}:path:{n}")
    if hits:
        return hits[0]
    x.press(x.get(ident=f"{side}:pane.pathMore"))
    return eventually(lambda: x.all(role="AXMenuItem"), "the menu of the hidden parts")[n - 1]


@app_step("the active pane shows a folder 4 levels deep")
def us3_4a(context):
    x = context.ui
    x.disk("usb")        # the path starts at the disk itself: disk, a, b, c
    x.mkdir("usb/a/b/c")
    x.show(left=x.path("usb/a/b/c"))


@app_step("the user clicks on the second part of the path")
def us3_4b(context):
    x = context.ui
    x.click(path_part(x, "left", 2))


@app_step("the pane shows that folder, and the breadcrumbs end with it, highlighted")
def us3_4c(context):
    x = context.ui
    x.wait_folder("left", x.path("usb/a"))
    x.wait_state(lambda s: s["panes"]["left"]["pathHighlight"] == 2, "part 2 is highlighted")
    x.gone(ident="left:path:3")


@app_step("the user went from folder A to B to C in one tab of the left pane and opened D in the right pane")
def us3_5a(context):
    x = context.ui
    x.mkdir("home/A", "home/B", "home/C", "home/D")
    x.show(right=x.path("home/D"))
    for n in "ABC":
        x.go("left", x.path(f"home/{n}"))


@app_step("the user presses Cmd-[")
def us3_5c(context):
    context.ui.key("cmd+[")


@app_step("the left pane shows B, and the right pane still shows D")
def us3_5d(context):
    x = context.ui
    x.wait_folder("left", x.path("home/B"))
    x.wait_folder("right", x.path("home/D"))


@app_step("a new tab in which only one folder was opened")
def us3_6a(context):
    x = context.ui
    x.start()
    x.key("cmd+t")
    x.wait_state(lambda s: len(s["panes"]["left"]["tabs"]) == 2, "a second tab")


@app_step("the user looks at the buttons Back and Forward")
def us3_6b(context):
    x = context.ui
    context.buttons = [x.get(ident="left:back"), x.get(ident="left:forward")]


@app_step("both are grey")
def us3_6c(context):
    for b in context.buttons:
        assert not macax.enabled(b.el), f"{b.ident} can be pressed"


def _sortable(context):
    x = context.ui
    x.write("home/s/a.txt", size=3000)
    x.write("home/s/b.txt", size=100)
    x.write("home/s/c.txt", size=2000)
    x.write("home/s2/z.txt", size=1)
    x.show(left=x.path("home/s"))


BY_SIZE = (["a.txt", "c.txt", "b.txt"], ["b.txt", "c.txt", "a.txt"])


@app_step("a list sorted by name")
def us3_7a(context):
    _sortable(context)
    context.ui.wait_rows("left", lambda r: r == ["a.txt", "b.txt", "c.txt"], "sorted by name")


@app_step("the user clicks on the header of the size column")
def us3_7b(context):
    x = context.ui
    x.click(x.get(ident="left:column:size"))


@app_step("the list is sorted by size")
def us3_7c(context):
    x = context.ui
    x.wait_state(lambda s: s["panes"]["left"]["sort"]["column"] == "size", "sorted by size")
    x.wait_rows("left", lambda r: r in BY_SIZE, "the rows in order of size")


@app_step("after a restart of Werf this folder is still sorted by size, and another folder by name")
def us3_7d(context):
    x = context.ui
    x.restart()
    x.go("left", x.path("home/s"))
    x.wait_state(lambda s: s["panes"]["left"]["sort"]["column"] == "size", "still sorted by size")
    x.go("left", x.path("home/s2"))
    x.wait_state(lambda s: s["panes"]["left"]["sort"]["column"] == "name", "another folder by name")


@app_step("a list sorted by size")
def us3_8a(context):
    x = context.ui
    _sortable(context)
    x.click(x.get(ident="left:column:size"))
    x.wait_rows("left", lambda r: r in BY_SIZE, "sorted by size")
    context.order = x.rows("left")


@app_step("the user clicks on the header of the size column again")
def us3_8b(context):
    x = context.ui
    time.sleep(0.6)
    x.click(x.get(ident="left:column:size"))


@app_step("the order is reversed")
def us3_8c(context):
    context.ui.wait_rows("left", lambda r: r == context.order[::-1], "the reversed order")


@app_step("a folder that shows name, size, date modified and kind")
def us3_9a(context):
    x = context.ui
    _sortable(context)
    x.key("cmd+\\")    # one pane, so that there is room for one more column
    x.wait_state(lambda s: s["panes"]["left"]["columns"] == ["name", "size", "changed", "kind"], "4 columns")


@app_step("the user switches on date added for this pane")
def us3_9b(context):
    x = context.ui
    x.pick(x.get(ident="left:column:name"), text=T("col.added"), fx=0.5)


@app_step("the list shows the column date added")
def us3_9c(context):
    x = context.ui
    x.wait_state(lambda s: "added" in s["panes"]["left"]["columns"], "the column added")
    x.get(ident="left:column:added")


@app_step("the same folder shows it again after a restart of Werf")
def us3_9d(context):
    x = context.ui
    x.restart()
    x.go("left", x.path("home/s"))
    x.wait_state(lambda s: "added" in s["panes"]["left"]["columns"], "still the column added")


@app_step("a folder with a subfolder of 5,000 files")
def us3_10a(context):
    x = context.ui
    x.mkdir("home/big/sub")
    for i in range(5000):
        (x.path("home/big/sub") / f"f{i}").write_bytes(b"0123456789")
    x.settings(holdCounting=[str(x.path("home/big/sub"))])


@app_step("the user opens the folder")
def us3_10b(context):
    x = context.ui
    if "US-41" in context.scenario.feature.tags:
        return open_of_given(context)
    x.show(left=x.path("home/big"))


@app_step("the names are shown while the size of the subfolder still has the mark for counting")
def us3_10c(context):
    x = context.ui
    eventually(lambda: "counting" in x.part("left", "sub", "size"), "the mark for counting")


@app_step("when the count ends, the size of the subfolder is shown")
def us3_10d(context):
    x = context.ui
    x.settings(holdCounting=[])
    eventually(lambda: "B" in x.part("left", "sub", "size") and "counting" not in x.part("left", "sub", "size"),
               "the size of the subfolder", 10)


@app_step("a folder with a subfolder, and folder sizes on")
def us3_11a(context):
    x = context.ui
    x.write("home/fs/sub/f.bin", size=5000)
    x.show(left=x.path("home/fs"))
    eventually(lambda: "KB" in x.part("left", "sub", "size"), "the size of the subfolder")


@app_step("the user switches folder sizes off")
def us3_11b(context):
    context.ui.menu("cmd.folderSizes")


@app_step("the subfolder is shown without a size")
def us3_11c(context):
    x = context.ui

    def none():
        row = x.row("left", "sub")
        return not any("KB" in t for t in x.texts_of(row))
    eventually(none, "no size at the subfolder")


@app_step("a folder with 1 hidden and 3 other files, and hidden files off")
def us3_12a(context):
    x = context.ui
    for n in (".hidden", "a", "b", "c"):
        x.write(f"home/h/{n}", n)
    x.show(left=x.path("home/h"))
    x.wait_rows("left", lambda r: r == ["a", "b", "c"], "3 files")


@app_step("the user presses the button for hidden files")
def us3_12b(context):
    x = context.ui
    x.press(x.get(ident="toolbar:tool.hidden"))


@app_step("the list shows 4 files, and the button shows that hidden files are on")
def us3_12c(context):
    x = context.ui
    x.wait_rows("left", lambda r: sorted(r) == [".hidden", "a", "b", "c"], "4 files")
    eventually(lambda: T("state.on") in x.get(ident="toolbar:tool.hidden").names, "the button says on")


@app_step("a folder on a local disk is open")
def us3_13a(context):
    x = context.ui
    x.write("home/w/rename.txt", "1")
    x.write("home/w/delete.txt", "2")
    x.show(left=x.path("home/w"))


@app_step("another program makes a file in it, renames a second one and deletes a third")
def us3_13b(context):
    x = context.ui
    w = x.path("home/w")
    subprocess.run(["/bin/sh", "-c", 'cd "$1" && echo n > made.txt && mv rename.txt renamed.txt && rm delete.txt',
                    "sh", str(w)], check=True)


@app_step("the list shows the three changes within 2 seconds")
def us3_13c(context):
    context.ui.wait_rows("left", lambda r: sorted(r) == ["made.txt", "renamed.txt"], "the three changes",
                         timeout=2.0)


def _many(folder, count, ext=".txt"):
    folder.mkdir(parents=True, exist_ok=True)
    for i in range(count):
        os.close(os.open(folder / f"f{i:06}{ext}", os.O_CREAT | os.O_WRONLY, 0o644))


def times(x, what):
    return [t["ms"] for t in x.seen("time") if t.get("what") == what]


def next_time(x, what, action, timeout=10):
    before = len(times(x, what))
    action()
    return eventually(lambda: times(x, what)[before:], f"a time line {what}", timeout)[-1]


@app_step("two folders of 1,000 items were open when Werf was closed")
def us3_14a(context):
    x = context.ui
    _many(x.path("home/m1"), 1000)
    _many(x.path("home/m2"), 1000)
    x.show(left=x.path("home/m1"), right=x.path("home/m2"))
    x.quit()
    context.ready_before = len(times(x, "ready"))


# "the user opens Werf" is above


@app_step("the user can select an item within 2 seconds")
def us3_14b(context):
    x = context.ui
    ms = eventually(lambda: times(x, "ready")[context.ready_before:], "a ready time")[-1]
    x.wait_folder("left", x.path("home/m1"))
    x.select("left", "f000000.txt")
    assert ms <= 2000, f"ready after {ms} ms"


@app_step("a folder of 10,000 items and a folder of 20,000 items")
def us3_15a(context):
    x = context.ui
    _many(x.path("home/ten"), 10000)
    _many(x.path("home/twenty"), 20000)
    x.start()


@app_step("the user opens each one")
def us3_15b(context):
    x = context.ui
    context.ms = [next_time(x, "folderShown", lambda: x.go("left", x.path(f"home/{n}")), 15)
                  for n in ("ten", "twenty")]


@app_step("the names and dates of the first are shown within 1 second and those of the second within 3 seconds")
def us3_15c(context):
    assert context.ms[0] <= 1000 and context.ms[1] <= 3000, context.ms


@app_step("a click in the second shows its selection within 200 milliseconds")
def us3_15d(context):
    x = context.ui
    ms = next_time(x, "selected", lambda: x.click_row("left", "f000001.txt"))
    assert ms <= 200, ms


@app_step("the user did not give Werf Full Disk Access")
def us3_16a(context):
    x = context.ui
    x.mkdir("home/before/secret")
    x.settings(protected=[str(x.path("home/before/secret"))])
    x.show(left=x.path("home/before"))


@app_step("the user opens a folder that macOS protects")
def us3_16b(context):
    x = context.ui
    x.click_row("left", "secret", count=2)


@app_step("the user types the path of the protected folder in the one bar and presses Enter")
def us3_16b_bar(context):
    x = context.ui
    x.key("cmd+shift+g")
    x.bar_field()
    x.key("cmd+a")
    x.type(str(x.path("home/before/secret")))
    time.sleep(0.3)
    x.key("return")


@app_step("Werf says why it cannot show the folder, with a button that opens the system setting")
def us3_16c(context):
    x = context.ui
    x.says("macOS protects it")
    x.press(x.get(text=T("common.openPrivacy"), role="AXButton"))
    x.wait_seen("systemSetting", which="fullDiskAccess")


@app_step("the pane keeps the folder it showed")
def us3_16d(context):
    context.ui.wait_folder("left", context.ui.path("home/before"))


@app_step("a folder on an external disk is open in the left pane")
def us3_17a(context):
    x = context.ui
    x.disk("usb")
    x.mkdir("usb/in")
    x.show(left=x.path("usb/in"))


@app_step("the disk is ejected")
def us3_17b(context):
    x = context.ui
    assert x.w.detach("usb", force=True)
    x.path("usb").rmdir()
    x.settings(disks=[])


@app_step("the left pane shows the nearest folder above it that exists, else the home folder, and says so")
def us3_17c(context):
    x = context.ui
    ok = {os.path.realpath(x.root), os.path.realpath(x.home)}
    x.wait_state(lambda s: os.path.realpath(s["panes"]["left"]["folder"]) in ok, "a folder that exists")
    x.says("nearest folder")


@app_step("a folder of 100,000 items")
def us3_18a(context):
    _many(context.ui.path("home/huge"), 100000, "")


def in_view(context):
    """US-41: "not marked" only counts when the file of the Given is in view in the left pane."""
    if "US-41" not in context.scenario.feature.tags or context.scenario.name.startswith("US-41 AC7"):
        return
    name = getattr(context, "in_view", None)
    assert name, "the Given of step 60 must set context.in_view to a file that must be in view"
    context.ui.row("left", name)


def open_of_given(context):
    assert getattr(context, "open_it", None), "the Given of step 60 must set context.open_it to open its folder"
    context.open_it(context)
    in_view(context)


@app_step("the user opens it")
def us3_18b(context):
    x = context.ui
    if "US-20" in context.scenario.feature.tags:  # the same text for the notice of a plan (zz_ui_run3_w4.py)
        context.open_it(context)
        return
    if "US-24" in context.scenario.feature.tags:  # AC6: the lower area
        if not x.running():
            x.start()
        x.key("cmd+j")
        return
    if {"US-29", "US-30", "US-37", "US-41", "US-42"} & set(context.scenario.feature.tags):  # the thing of the Given
        assert getattr(context, "open_it", None), "the Given of step 60 must set context.open_it to open its folder or zip"
        context.open_it(context)
        in_view(context)
        return
    x.start()
    x.key("cmd+shift+g")
    x.bar_field()
    x.key("cmd+a")
    x.type(str(x.path("home/huge")))
    x.key("return")


@app_step("all 100,000 items are in the list, and Werf still runs")
def us3_18c(context):
    x = context.ui
    x.wait_state(lambda s: s["panes"]["left"].get("rows") == 100000, "100000 rows", timeout=60)
    x.alive()


@app_step("a list sorted by size with 2 selected items")
def us3_19a(context):
    x = context.ui
    _sortable(context)
    x.click(x.get(ident="left:column:size"))
    x.wait_rows("left", lambda r: r in BY_SIZE, "sorted by size")
    context.order = x.rows("left")
    x.select("left", "b.txt", "c.txt")


@app_step("another program changes the size of one of them so that its place in the order changes")
def us3_19b(context):
    x = context.ui
    x.path("home/s/b.txt").write_bytes(b"x" * 10000)
    x.wait_rows("left", lambda r: r != context.order, "the order changed", timeout=5)


@app_step("the same 2 items are still selected")
def us3_19c(context):
    context.ui.wait_selected("left", ["b.txt", "c.txt"])


@app_step("a folder with 3 online only files of 10 MB each")
def us3_20a(context):
    x = context.ui
    files = [x.write(f"home/cl/sub/o{i}.bin", size=1000) for i in range(3)]
    x.settings(cloud=[{"name": "Cloud", "folder": str(x.path("home/cl")),
                       "onlineOnly": [{"path": str(p), "bytes": 10_000_000} for p in files]}])


@app_step("Werf counts the size of the folder")
def us3_20b(context):
    x = context.ui
    x.show(left=x.path("home/cl"))


@app_step("the size shown is 30 MB, and the 3 files are still online only on disk")
def us3_20c(context):
    x = context.ui
    eventually(lambda: x.part("left", "sub", "size").replace(",", ".").replace("30.0", "30").startswith("30 MB"), "30 MB", 10)
    assert not x.seen("download"), x.seen("download")


@app_step("the folder that Back leads to was deleted")
def us3_21a(context):
    x = context.ui
    x.mkdir("home/p/q", "home/other")
    x.show(left=x.path("home/p/q"))
    x.go("left", x.path("home/other"))
    x.path("home/p/q").rmdir()


@app_step("the pane shows the nearest folder above it that exists, and says so")
def us3_21b(context):
    x = context.ui
    x.wait_folder("left", x.path("home/p"))
    x.says("is gone")


@app_step("a folder that holds the folders B and D and the files a.txt and c.txt")
def us3_23a(context):
    x = context.ui
    x.mkdir("home/o/B", "home/o/D")
    x.write("home/o/a.txt", size=100)
    x.write("home/o/c.txt", size=200)
    x.show(left=x.path("home/o"))


@app_step("the user sorts the list by name, by size and by date, each also reversed")
def us3_23b(context):
    x = context.ui
    context.orders = []
    for column in ("name", "size", "changed"):
        for turn in (0, 1):
            before = x.state()["panes"]["left"]["sort"]
            time.sleep(0.6)
            x.click(x.get(ident=f"left:column:{column}"))
            x.wait_state(lambda s: s["panes"]["left"]["sort"] != before and
                         s["panes"]["left"]["sort"]["column"] == column, f"sorted again by {column}")
            time.sleep(0.3)
            context.orders.append((column, turn, x.rows("left")))


@app_step("B and D stand above a.txt and c.txt every time")
def us3_23c(context):
    assert len(context.orders) == 6
    for column, turn, rows in context.orders:
        assert sorted(rows[:2]) == ["B", "D"] and sorted(rows[2:]) == ["a.txt", "c.txt"], context.orders


@app_step("an exFAT disk with one file photo.jpg that has a Finder tag, and hidden files on")
def us3_24a(context):
    x = context.ui
    x.disk("card", fs="ExFAT")
    werf.set_tag(x.write("card/photo.jpg", size=500))
    assert (x.path("card") / "._photo.jpg").exists(), "the fixture has no ._ file"


@app_step("the user opens that disk")
def us3_24b(context):
    x = context.ui
    x.show(left=x.path("card"))
    x.key("cmd+shift+.")


@app_step("the list shows photo.jpg and no item ._photo.jpg")
def us3_24c(context):
    x = context.ui
    x.write("card/.probe", "p")  # a hidden file of our own: its row shows that hidden files are on
    rows = x.wait_rows("left", lambda r: "photo.jpg" in r and ".probe" in r, "photo.jpg, with hidden files on")
    assert "._photo.jpg" not in rows, rows
