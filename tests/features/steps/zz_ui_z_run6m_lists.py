"""US-63 to US-67 (run 6m): one list of all subfolders, the pane that follows, and the small comforts of a list.
The real app, by mouse and keyboard. The name of this file puts it last, for some texts are those of older stories."""
import os
import plistlib
import subprocess
import time

import macax
import ui4_b
import ui4_c
from ui import T, eventually
from uisteps import APP, app_step, filter_text

NOTE = "com.apple.metadata:kMDItemWhereFroms"
COLUMNS = ("name", "size", "changed", "kind")
LONG = "A long name of a file that says what is in it, and for whom.txt"


def own_step(text):
    """An older story has this text too: here it runs the function below, elsewhere the older one."""
    def decorate(func):
        older = APP.get(text)
        if older is None:
            return app_step(text)(func)

        def both(context, *a, **kw):
            mine = {f"US-{n}" for n in range(63, 68)} & set(context.scenario.effective_tags)
            return (func if mine else older)(context, *a, **kw)
        APP[text] = both
        return func
    return decorate


# ---------------------------------------------------------------- US-63
def flat_rows(x, count, timeout=5):
    x.wait_state(lambda s: s["panes"]["left"]["rows"] == count, f"{count} files stand in one list", timeout)


def project(context):
    x = context.ui
    x.write("home/P/a.txt", "one")
    x.write("home/P/Sub/b.txt", "two")
    x.write("home/P/Sub/Deep/c.txt", "three")
    x.show(left=x.path("home/P"))
    context.own = ["Sub", "a.txt"]
    return x


@app_step("the folder P holds a file, and a subfolder with two files")
def f1_given(context):
    x = context.ui
    for name in ("top.txt", "Sub/one.txt", "Sub/two.txt"):
        x.write(f"home/P/{name}", name)
    x.show(left=x.path("home/P"))


@app_step('the user picks "Show All Files in Subfolders"')
def flat_when(context):
    context.ui.menu("cmd.flatten")


@app_step("the three files stand in one list, and behind the name of each file in a subfolder stands that folder")
def f1_then(context):
    x = context.ui
    flat_rows(x, 3)
    assert sorted(x.rows("left")) == ["one.txt", "top.txt", "two.txt"], x.rows("left")
    assert x.part("left", "one.txt", "flat.folder") == x.part("left", "two.txt", "flat.folder")
    assert "Sub" in x.part("left", "one.txt", "flat.folder")
    assert not x.marked("left", "top.txt", "flat.folder"), "a file of P itself names a folder"


@app_step("two files with the same name from two folders stand in the list, and one is selected")
def f2_given(context):
    x = context.ui
    x.write("home/P/North/a.txt", "north")
    x.write("home/P/South/a.txt", "south")
    x.show(left=x.path("home/P"))
    x.menu("cmd.flatten")
    flat_rows(x, 2)
    rows = [n for n in x.all(ident="left:row:a.txt")]
    assert len(rows) == 2, rows
    south = next(n for n in rows if "South" in x.texts_of(n))
    rx, ry, rw, rh = x.frame(south)
    macax.click_point((rx + 60, ry + rh / 2))
    x.wait_selected("left", ["a.txt"])


@app_step("the user moves it to the Trash")
def f2_when(context):
    context.ui.key("cmd+delete")


@app_step("only the selected file is in the Trash")
def f2_then(context):
    x = context.ui
    eventually(lambda: not x.path("home/P/South/a.txt").exists(), "the selected file is gone")
    flat_rows(x, 1)
    assert x.path("home/P/North/a.txt").read_text() == "north"


@app_step("the list of all files is shown")
def f3_given(context):
    x = project(context)
    x.menu("cmd.flatten")
    flat_rows(x, 3)


@app_step("the user picks the command again")
def f3_when(context):
    context.ui.menu("cmd.flatten")


@app_step("the folder shows its own items as before")
def f3_then(context):
    context.ui.wait_rows("left", lambda r: r == context.own, "the items of P itself")


@own_step("the user opens another folder")
def f4_when(context):
    x = context.ui
    x.write("home/another/z.txt", "z")
    x.write("home/another/In/y.txt", "y")
    x.go("left", x.path("home/another"))


@app_step("that folder shows its own items")
def f4_then(context):
    context.ui.wait_rows("left", lambda r: r == ["In", "z.txt"], "the items of the other folder itself")


@app_step("a hidden folder with files in it, and hidden files are not shown")
def f5_given(context):
    x = context.ui
    x.write("home/P/seen.txt", "s")
    x.write("home/P/.secret/inside.txt", "i")
    x.show(left=x.path("home/P"))


@app_step("the files of the hidden folder are not in the list")
def f5_then(context):
    x = context.ui
    eventually(lambda: any(T("status.flat") in n for n in x.screen()), "the line at the bottom names the list")
    assert x.rows("left") == ["seen.txt"], x.rows("left")


@app_step("a subfolder that Werf cannot read")
def f6_given(context):
    x = context.ui
    x.write("home/P/seen.txt", "s")
    x.write("home/P/Closed/c.txt", "c")
    place = x.path("home/P/Closed")
    place.chmod(0)
    x.extra.append(lambda: place.chmod(0o755))
    x.show(left=x.path("home/P"))


@app_step("the other files are shown, and Werf says that one folder is left out")
def f6_then(context):
    x = context.ui
    x.says(T("flat.unread.one", folder="P"))
    assert x.rows("left") == ["seen.txt"], x.rows("left")


@app_step("a subfolder in a cloud drive that is only online")
def f7_given(context):
    x = context.ui
    x.write("home/Cloud/here.txt", "h")
    x.write("home/Cloud/Far/f.txt", "f")
    folder = os.path.realpath(str(x.path("home/Cloud")))
    x.settings(cloud=[{"name": "Drive", "folder": folder, "onlineOnly": [{"path": f"{folder}/Far", "bytes": 0}]}])
    x.show(left=x.path("home/Cloud"))


@app_step("nothing is downloaded, and Werf says that one folder is left out")
def f7_then(context):
    x = context.ui
    x.says("1 folder in Drive is left out")
    time.sleep(1)
    assert not x.seen("download"), x.seen("download")
    assert x.rows("left") == ["here.txt"], x.rows("left")


@app_step("a folder with more than 20,000 files below it")
def f8_given(context):
    x = context.ui
    for part in range(3):
        place = x.path(f"home/P/{part}")
        place.mkdir(parents=True)
        for n in range(7000):
            (place / f"f{n:05}").touch()
    x.show(left=x.path("home/P"))


@app_step("the first 20,000 are shown, and Werf says that it is not everything")
def f8_then(context):
    x = context.ui
    flat_rows(x, 20_000, 15)
    x.says("P has more than fits in one list")


@app_step("another program makes a file deep in the folder")
def f9_when(context):
    context.ui.write("home/P/Sub/Deep/new.txt", "new")


@app_step("the file comes in the list within 5 seconds")
def f9_then(context):
    context.ui.wait_rows("left", lambda r: "new.txt" in r, "the new file", 5)


@own_step('the user picks "New Folder"')
def f10_when(context):
    x = context.ui
    context.files = x.files("home/P")
    x.key("cmd+shift+n")


@app_step("nothing is made, and Werf says why")
def f10_then(context):
    x = context.ui
    x.says(T("flat.noNew"))
    time.sleep(0.5)
    assert x.files("home/P") == context.files


# ---------------------------------------------------------------- US-64
def following(context, *folders, **test):
    x = context.ui
    for name in folders or ("A", "B"):
        x.write(f"home/P/{name}/in {name}.txt", name)
    x.write("home/P/file.txt", "f")
    x.write("home/Q/q.txt", "q")
    if test:
        x.settings(**test)
    x.show(left=x.path("home/P"), right=x.path("home/Q"))
    x.menu("cmd.paneFollows")
    return x


def pick_folder(x, name):
    x.click_row("left", name)
    x.wait_selected("left", [name])


@app_step("the left pane is active and the other pane follows")
def g1_given(context):
    following(context)


@app_step("the user selects the folder A")
def g1_when(context):
    pick_folder(context.ui, "A")


@app_step("the right pane shows A, and the left pane stays active")
def g1_then(context):
    x = context.ui
    x.wait_folder("right", x.path("home/P/A"))
    x.wait_rows("right", lambda r: r == ["in A.txt"], "what is in A")
    assert x.active() == "left"


@app_step("the right pane shows A because it follows")
def g2_given(context):
    x = following(context)
    pick_folder(x, "A")
    x.wait_folder("right", x.path("home/P/A"))


@own_step("the user selects a file")
def g2_when(context):
    pick_folder(context.ui, "file.txt")


@app_step("the right pane still shows A")
def g2_then(context):
    x = context.ui
    time.sleep(0.8)
    x.wait_folder("right", x.path("home/P/A"))


@app_step("the right pane showed the folder Q and then followed two folders")
def g3_given(context):
    x = following(context)
    for name in ("A", "B"):
        pick_folder(x, name)
        x.wait_folder("right", x.path(f"home/P/{name}"))


@app_step("the user goes Back in the right pane")
def g3_when(context):
    x = context.ui
    x.make_active("right")
    x.key("cmd+[")


@app_step("it shows Q")
def g3_then(context):
    x = context.ui
    x.wait_folder("right", x.path("home/Q"))


@app_step("the other pane follows")
def g4_given(context):
    following(context, *"ABCDEF")


@app_step("the user walks past five folders with the arrow keys and stops")
def g4_when(context):
    x = context.ui
    pick_folder(x, "A")
    x.wait_folder("right", x.path("home/P/A"))
    time.sleep(0.5)
    context.shown = len([t for t in x.seen("time") if t.get("what") == "folderShown"])
    x.front()
    start = time.time()
    for _ in range(5):
        macax.key("down")
    # The pane waits 0.15 seconds for the end of a walk, so a slow virtual Mac would test something else.
    assert time.time() - start < 0.6, f"the five keys took {time.time() - start:.2f} s"


@app_step("only the last folder opens in the other pane")
def g4_then(context):
    x = context.ui
    x.wait_folder("right", x.path("home/P/F"))
    time.sleep(0.5)
    shown = len([t for t in x.seen("time") if t.get("what") == "folderShown"]) - context.shown
    assert shown == 1, f"{shown} folders were opened"


@app_step("the user opens a folder of their own in it")
def g5_when(context):
    x = context.ui
    pick_folder(x, "A")
    x.wait_folder("right", x.path("home/P/A"))
    x.go("right", x.path("home/Q"))


@app_step("it stays there until another folder is selected in the pane that leads")
def g5_then(context):
    x = context.ui
    time.sleep(0.8)
    x.wait_folder("right", x.path("home/Q"))
    pick_folder(x, "B")
    x.wait_folder("right", x.path("home/P/B"))


@app_step("the user hides the second pane")
def g6_when(context):
    x = context.ui
    x.menu("cmd.secondPane")
    x.wait_state(lambda s: not s["panes"]["right"].get("shown"), "the second pane is hidden")


@app_step("following is off, also when the pane comes back")
def g6_then(context):
    x = context.ui
    x.menu("cmd.secondPane")
    stays = x.wait_state(lambda s: s["panes"]["right"].get("shown"), "the second pane is back")["panes"]["right"]["folder"]
    pick_folder(x, "A")
    time.sleep(0.8)
    x.wait_folder("right", stays)


@app_step("the other pane follows, and a folder that macOS would ask about")
def g7_given(context):
    x = context.ui
    x.write("home/Documents/d.txt", "d")
    x.write("home/Q/q.txt", "q")
    x.settings(asks=True)
    x.show(left=x.path("home"), right=x.path("home/Q"))
    x.menu("cmd.paneFollows")


@app_step("the user selects that folder")
def g7_when(context):
    pick_folder(context.ui, "Documents")


@app_step("macOS asks nothing, and the other pane stays as it is")
def g7_then(context):
    x = context.ui
    time.sleep(0.8)
    x.wait_folder("right", x.path("home/Q"))
    assert not any("has not opened Documents" in n for n in x.screen())


# ---------------------------------------------------------------- US-65
def widths(x):
    return {c: round(x.frame(x.get(ident=f"left:column:{c}"))[2]) for c in COLUMNS}


def names(context, *own):
    """The folder Short has the usual widths; the folder of the scenario is opened by the When."""
    x = context.ui
    x.write("home/Short/a.txt", "a")
    for name in own:
        x.write(f"home/Names/{name}", "n")
    x.show(left=x.path("home/Short"))
    context.usual = widths(x)
    context.named = x.path("home/Names")


def open_names(context):
    context.ui.go("left", context.named)


@app_step("a folder with a name that does not fit")
def h1_given(context):
    names(context, "a.txt", LONG)


@app_step("a folder in which all names fit")
def h2_given(context):
    names(context, "b.txt", "c.txt")


@app_step("a name that is longer than the whole pane")
def h3_given(context):
    names(context, "a.txt", "w" * 240 + ".txt")


own_step("the user opens it")(open_names)


@app_step("the other columns are narrower, and the name has the room that they gave")
def h1_then(context):
    x = context.ui
    eventually(lambda: widths(x)["kind"] < context.usual["kind"], "the column Kind is narrower")
    now, usual = widths(x), context.usual
    assert now["size"] == usual["size"], (usual, now)
    given = sum(usual[c] - now[c] for c in COLUMNS if c != "name")
    assert given > 0 and abs(now["name"] - usual["name"] - given) <= 2, (usual, now)


@app_step("every column has its usual width")
def h2_then(context):
    x = context.ui
    x.wait_rows("left", lambda r: r == ["b.txt", "c.txt"], "the folder is open")
    assert widths(x) == context.usual, (context.usual, widths(x))


@own_step("the user opens the folder")
def h3_when(context):
    if "US-67" in context.scenario.effective_tags:
        return context.ui.go("left", context.ui.path("home/G"))
    open_names(context)


@app_step("no column goes away, and the name is shortened in the middle as before")
def h3_then(context):
    # How a name is shortened is drawn, and no text on the screen says it: a person or a picture shows that part.
    x = context.ui
    x.wait_rows("left", lambda r: len(r) == 2, "the folder is open")
    assert x.pane("left")["columns"] == list(COLUMNS), x.pane("left")["columns"]
    now = widths(x)
    assert all(now[c] >= 70 for c in COLUMNS), now
    lx, _, lw, _ = x.frame(x.get(ident="left:list"))
    kx, _, kw, _ = x.frame(x.get(ident="left:column:kind"))
    assert kx + kw <= lx + lw + 1, "a column stands outside the pane"


@app_step("a long name makes the columns narrower")
def h4_given(context):
    names(context, "a.txt", LONG)
    open_names(context)
    eventually(lambda: widths(context.ui)["kind"] < context.usual["kind"], "the column Kind is narrower")


@app_step("a filter hides that name")
def h4_when(context):
    filter_text(context.ui, "a.txt")
    context.ui.wait_rows("left", lambda r: r == ["a.txt"], "only the short name")


@app_step("the columns have their usual width again")
def h4_then(context):
    eventually(lambda: widths(context.ui) == context.usual, f"the usual widths {context.usual}")


# ---------------------------------------------------------------- US-66
PDFS, WORDS = ["a.pdf", "b.pdf", "c.pdf"], ["x.txt", "y.txt"]


def mixed(context, *selected, hidden=False):
    x = context.ui
    for name in PDFS + WORDS + ["z.csv"] + ([".d.pdf"] if hidden else []):
        x.write(f"home/Mix/{name}", "m")
    x.show(left=x.path("home/Mix"))
    x.select("left", *selected)


@app_step("a folder with three PDF files and two text files, and one PDF is selected")
def k1_given(context):
    mixed(context, "b.pdf")


@app_step("one PDF and one text file are selected")
def k2_given(context):
    mixed(context, "a.pdf", "x.txt")


@app_step("hidden files are not shown, and a hidden file has the same kind")
def k3_given(context):
    mixed(context, "a.pdf", hidden=True)


@app_step('the user picks "Select Same Kind"')
def k_when(context):
    context.ui.menu("cmd.selectSame")


@app_step("the three PDF files are selected")
def k1_then(context):
    context.ui.wait_selected("left", PDFS)


@app_step("all PDF files and all text files are selected")
def k2_then(context):
    context.ui.wait_selected("left", PDFS + WORDS)


@app_step("the hidden file is not selected")
def k3_then(context):
    context.ui.wait_selected("left", PDFS)


# ---------------------------------------------------------------- US-67
def download(x, name, *addresses, raw=None):
    """A file with the note that macOS puts on a download."""
    path = x.write(f"home/G/{name}", "g") or x.path(f"home/G/{name}")
    data = raw or plistlib.dumps(list(addresses), fmt=plistlib.FMT_BINARY)
    subprocess.run(["/usr/bin/xattr", "-wx", NOTE, data.hex(), str(x.path(f"home/G/{name}"))], check=True)
    return path


def downloads(context):
    context.ui.show(left=context.ui.path("home/G"))


@app_step("a file that was downloaded from a page of example.org")
def m1_given(context):
    download(context.ui, "a.pdf", "https://files.example.net/a.pdf", "https://www.example.org/page")
    downloads(context)


@app_step("an attachment that came from ada@example.org")
def m2_given(context):
    download(context.ui, "a.pdf", "Ada <ada@example.org>", "Tides", "message:1")
    downloads(context)


@app_step("the user switches the column Came From on")
def m_when(context):
    x = context.ui
    ui4_c.submenu_press(x, "menu:cmd.columns", "col.source")
    # Two panes leave no room for one more column.
    if not x.all(ident="left:column:source"):
        x.menu("cmd.secondPane")
    x.get(ident="left:column:source")


@app_step("it says example.org for that file")
def m1_then(context):
    assert context.ui.part("left", "a.pdf", "source").split()[0] == "example.org", context.ui.part("left", "a.pdf", "source")


@app_step("it says ada@example.org")
def m2_then(context):
    assert "ada@example.org" in context.ui.part("left", "a.pdf", "source")


@app_step("two invoices from two shops")
def m3_given(context):
    download(context.ui, "invoice 1.pdf", "https://cdn.example.net/1", "https://harbour.example/orders")
    download(context.ui, "invoice 2.pdf", "https://tide.example/2")
    downloads(context)


@app_step('the user types "invoice" and the name of one shop as the filter')
def m3_when(context):
    filter_text(context.ui, "invoice harbour")


@app_step("only the invoice of that shop is in the list")
def m3_then(context):
    context.ui.wait_rows("left", lambda r: r == ["invoice 1.pdf"], "the invoice of one shop")


@app_step("files from three sites and files without a source")
def m4_given(context):
    x = context.ui
    for name, site in (("1.pdf", "harbour.example"), ("2.pdf", "tide.example"), ("3.pdf", "anchor.example"), ("4.pdf", "tide.example")):
        download(x, name, f"https://{site}/{name}")
    x.write("home/G/own.txt", "o")
    x.write("home/G/also own.txt", "o")
    downloads(context)


@app_step("the user arranges by Came From")
def m4_when(context):
    ui4_b.arrange(context.ui, "source")


@app_step("each site has its own group, and the files without a source stand last")
def m4_then(context):
    groups = [(t, sorted(n)) for t, n in ((g["title"], g["names"]) for g in context.ui.pane("left")["groups"])]
    assert groups == [("anchor.example", ["3.pdf"]), ("harbour.example", ["1.pdf"]), ("tide.example", ["2.pdf", "4.pdf"]),
                      (T("group.noSource"), ["also own.txt", "own.txt"])], groups


@app_step("a download that is only online")
def m5_given(context):
    x = context.ui
    download(x, "far.pdf", "https://tide.example/far.pdf")
    folder = os.path.realpath(str(x.path("home/G")))
    x.settings(cloud=[{"name": "Drive", "folder": folder, "onlineOnly": [{"path": f"{folder}/far.pdf", "bytes": 3000}]}])
    downloads(context)


@app_step("a file whose note cannot be read as a list")
def m6_given(context):
    download(context.ui, "broken.pdf", raw=b"no list")
    context.ui.write("home/G/b.txt", "b")
    context.ui.show(left=context.ui.path("home"))


@app_step("the folder opens as usual, and that file has no source")
def m6_then(context):
    x = context.ui
    x.wait_rows("left", lambda r: r == ["b.txt", "broken.pdf"], "both files")
    m_when(context)
    assert x.part("left", "broken.pdf", "source").strip() == "", x.part("left", "broken.pdf", "source")
