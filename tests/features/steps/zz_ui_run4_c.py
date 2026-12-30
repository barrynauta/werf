"""Screen steps of run 4, writer C: US-34 workspaces, US-31 Finder tags, US-33 as safe as the rest."""
import json
import os
import shutil
import stat
import subprocess
import time

import macax
import ui3
import ui4_c as w
from ui import T, eventually, fixed
from uisteps import app_step, drag_row, side_items, app_then

HTTPS = "https://example.org/boat/page"


def real(p):
    return os.path.realpath(str(p))


def in_folder(x, side, folder):
    x.wait_folder(side, folder)


def folders(x):
    return x.path("home/Projects/Plans"), x.path("home/Photos")


def base(context, items=("plan.txt",), dirs=()):
    """The workspace Boat shed (Plans and Photos) made through the app."""
    x = context.ui
    plans, photos = folders(x)
    x.mkdir("home/Projects/Plans", "home/Photos", "home/Documents", "home/Downloads")
    for n in items:
        x.write(f"home/Projects/Plans/{n}", f"content of {n}")
    for d in dirs:
        x.mkdir(f"home/Projects/Plans/{d}")
    x.write("home/Photos/photo.txt", "p")
    w.ws_save(x, plans, photos)
    return x, plans, photos


def elsewhere(x):
    x.go("right", x.path("home/Downloads"))
    x.go("left", x.path("home/Documents"))


def shows_both(x, left, right):
    x.wait_folder("left", left)
    x.wait_folder("right", right)


def home_files(x):
    return x.files("home")


# ---------------------------------------------------------------- US-34
@app_step("the left pane shows Plans and the right pane shows Photos")
def c1(context):
    x = context.ui
    x.mkdir("home/Projects/Plans", "home/Photos")
    x.show(left=x.path("home/Projects/Plans"), right=x.path("home/Photos"))


@app_then("the left pane shows Plans and the right pane shows Photos")
def c1_then(context):
    """US-34/AC2: the click on the workspace brought the folders; only look."""
    x = context.ui
    shows_both(x, x.path("home/Projects/Plans"), x.path("home/Photos"))


@app_step('the user picks "Save as Workspace" and types Boat shed')
def c1w(context):
    x = context.ui
    x.menu("cmd.saveWorkspace")
    x.get(ident="ws.name")
    x.type(w.NAME)
    x.key("return")


@app_step("the sidebar has a section Workspaces with Boat shed in it")
def c1t(context):
    x = context.ui
    x.get(ident="sidebar:workspaces")
    w.ws_node(x)
    x.says(T("side.workspaces"))
    w.saved(x, lambda es: [(e["name"], real(e["left"]), real(e["right"])) for e in es] ==
            [(w.NAME, real(folders(x)[0]), real(folders(x)[1]))], "Boat shed with both folders")


@app_step("the workspace Boat shed exists, and both panes show other folders")
def c2(context):
    x, _, _ = base(context)
    elsewhere(x)


@app_step("the user clicks Boat shed")
def c2w(context):
    w.ws_click(context.ui)


@app_step("Back in each pane returns to the folder that was there")
def c2b(context):
    x = context.ui
    for side, folder in (("left", "home/Documents"), ("right", "home/Downloads")):
        x.make_active(side)
        x.press(x.get(ident=f"{side}:back"))
        x.wait_folder(side, x.path(folder))


@app_step("the workspace Boat shed exists, with a pinned file")
def c3(context):
    x, plans, _ = base(context)
    w.ws_pin(x, "plan.txt")
    context.entry = w.entries(x)[0]


@app_step("Boat shed is in the sidebar, with the same folders and the same pinned file")
def c3t(context):
    x = context.ui
    w.ws_node(x)
    e = w.entries(x)[0]
    assert (e["name"], e["left"], e["right"]) == (w.NAME, context.entry["left"], context.entry["right"]), e
    w.ws_item(x, "plan.txt")
    elsewhere(x)
    w.ws_click(x)
    shows_both(x, *folders(x))


@app_step("the workspace Boat shed is in the sidebar")
def c4(context):
    x, plans, _ = base(context, items=("plan.txt",), dirs=("Drawings",))


@app_step("the user drags a file and a folder from a pane onto it")
def c4w(context):
    x = context.ui
    x.go("left", folders(x)[0])
    x.select("left", "plan.txt", "Drawings")
    context.home = home_files(x)
    fx, fy, wd, h = x.frame(w.ws_node(x))
    drag_row(x, "left", "plan.txt", (fx + wd / 2, fy + h / 2))


@app_step("both are pinned under Boat shed, and both are still in their own folder")
def c4t(context):
    x = context.ui
    w.ws_item(x, "plan.txt")
    w.ws_item(x, "Drawings")
    assert home_files(x) == context.home, "files changed by pinning"


@app_step("Boat shed has a pinned file and a pinned folder")
def c5(context):
    x, plans, _ = base(context, dirs=("Drawings",))
    x.write("home/Projects/Plans/Drawings/d.txt", "d")
    w.ws_pin(x, "plan.txt")
    w.ws_pin(x, "Drawings")
    elsewhere(x)


@app_step("the user clicks the file, and then the folder")
def c5w(context):
    x = context.ui
    w.side_click(x, w.ws_item(x, "plan.txt"))
    x.wait_folder("left", folders(x)[0])
    x.wait_selected("left", ["plan.txt"])
    context.file_shown = True
    w.side_click(x, w.ws_item(x, "Drawings"))


@app_step("the active pane shows the folder of the file with the file selected, and then the pinned folder")
def c5t(context):
    x = context.ui
    assert context.file_shown
    x.wait_folder("left", folders(x)[0] / "Drawings")


@app_step("the workspace Boat shed")
def c6(context):
    base(context)


@app_step('the user picks "Add Web Page" and types an address that starts with https')
def c6w(context):
    w.ws_add_url(context.ui, HTTPS)


@app_step("the address is pinned, and Werf has made no connection")
def c6t(context):
    x = context.ui
    w.saved(x, lambda es: any(i.get("url") == HTTPS for i in es[0].get("items") or []), "the address is pinned")
    w.ws_item(x, "example.org")
    time.sleep(1.5)
    assert not x.seen("connection"), x.seen("connection")
    assert not x.seen("openedUrl"), "the browser got the address at once"


@app_step("Boat shed has a pinned file, an app and a web page")
def c7(context):
    x, plans, _ = base(context)
    w.make_app(x)
    w.ws_pin(x, "plan.txt")
    x.go("left", x.path("home/Applications"))
    name = next(n for n in x.rows("left") if n.startswith("Tool"))
    w.ws_pin(x, name)
    w.ws_add_url(x, HTTPS)
    w.saved(x, lambda es: len(es[0]["items"]) == 3, "three pinned items")


@app_step('the user picks "Open All"')
def c7w(context):
    x = context.ui
    w.ws_menu(x, "cmd.openAll")


@app_step("the file opens in its own app, the app starts, and the browser gets the address")
def c7t(context):
    x = context.ui
    opened = x.wait_seen("opened")
    assert real(opened["path"]) == real(folders(x)[0] / "plan.txt") and not opened.get("with"), opened
    started = x.wait_seen("started")
    assert real(started["path"]) == real(x.path("home/Applications/Tool.app")), started
    assert x.wait_seen("openedUrl")["url"] == HTTPS


@app_step("Boat shed has a pinned file")
def c8(context):
    x, plans, _ = base(context)
    w.ws_pin(x, "plan.txt")
    context.home = home_files(x)


@app_step('the user gives it the note "latest version"')
def c8w(context):
    x = context.ui
    w.item_menu(x, "plan.txt", "cmd.editNote")
    x.click(x.get(ident="ws.note"))
    x.key("cmd+a")
    x.type("latest version")
    x.key("return")
    x.gone(ident="ws.note")


@app_step("the note stands under its name in the sidebar, and the file itself is unchanged")
def c8t(context):
    x = context.ui
    node = w.ws_item(x, "plan.txt")
    eventually(lambda: "latest version" in " ".join(x.texts_of(w.ws_item(x, "plan.txt"))),
               "the note is part of the item in the sidebar")
    assert home_files(x) == context.home, "a file changed"


@app_step("the workspace Boat shed exists")
def c9(context):
    x, _, _ = base(context)
    elsewhere(x)


@app_step("the user types boat in the one bar and picks it")
def c9w(context):
    x = context.ui
    x.key("cmd+k")
    x.bar_field()
    x.type("boat")
    line = eventually(lambda: [n for n in x.all(prefix="bar.line:")
                               if any(w.NAME in t for t in x.texts_of(n))], "a line for Boat shed in the one bar")[0]
    x.press(line)


@app_step("both panes show its folders")
def c9t(context):
    shows_both(context.ui, *folders(context.ui))


@app_step("Boat shed exists, and the panes show two other folders")
def c10(context):
    x, _, _ = base(context)
    elsewhere(x)


@app_step('the user picks "Use These Folders" on it')
def c10w(context):
    w.ws_menu(context.ui, "cmd.useFolders")


@app_step("from then on Boat shed opens those two folders")
def c10t(context):
    x = context.ui
    w.saved(x, lambda es: (real(es[0]["left"]), real(es[0]["right"])) ==
            (real(x.path("home/Documents")), real(x.path("home/Downloads"))), "the new folders")
    x.go("right", folders(x)[1])
    x.go("left", folders(x)[0])
    w.ws_click(x)
    shows_both(x, x.path("home/Documents"), x.path("home/Downloads"))


@app_step("Boat shed has pinned items")
def c11(context):
    x, plans, _ = base(context, items=("plan.txt", "keel.txt"))
    w.ws_pin(x, "plan.txt", "keel.txt")
    context.home = home_files(x)


@app_step("the user renames it, takes one item off, and removes the workspace")
def c11w(context):
    x = context.ui
    w.ws_menu(x, "cmd.renameWorkspace")
    x.get(ident="ws.name")
    x.key("cmd+a")
    x.type("Boat house")
    x.key("return")
    w.ws_node(x, "Boat house")
    w.saved(x, lambda es: es[0]["name"] == "Boat house", "renamed")
    w.item_menu(x, "keel.txt", "cmd.unpin", "Boat house")
    w.saved(x, lambda es: [os.path.basename(i["path"]) for i in es[0]["items"]] == ["plan.txt"], "one item off")
    eventually(lambda: not any("keel.txt" in t for t, _ in w.ws_items(x, "Boat house")), "keel.txt off the list")
    w.ws_menu(x, "cmd.removeWorkspace", "Boat house")


@app_step("each is done, and every file and folder is still where it was")
def c11t(context):
    x = context.ui
    eventually(lambda: w.entries(x) == [] and not side_items(x, "workspaces"), "the workspace is removed")
    assert home_files(x) == context.home, "a file or folder changed"


@app_step("the folder Plans of the workspace was deleted")
def c12(context):
    x, plans, _ = base(context)
    elsewhere(x)
    shutil.rmtree(plans)


@app_step("the user opens the workspace")
def c12w(context):
    w.ws_click(context.ui)


@app_step("that pane shows the nearest folder that is still there and says so, and the other pane shows Photos")
def c12t(context):
    x = context.ui
    shows_both(x, x.path("home/Projects"), x.path("home/Photos"))
    x.says(T("ws.folderGone", folder="Plans"))


@app_step("a pinned file was moved away by another program")
def c13(context):
    x, plans, _ = base(context)
    w.ws_pin(x, "plan.txt")
    elsewhere(x)
    os.rename(plans / "plan.txt", x.path("home/Documents/moved.txt"))


@app_step("the user looks at the workspace")
def c13w(context):
    w.unfold(context.ui)


@app_step("the item is struck through and says that it is missing, and it stays until the user takes it off")
def c13t(context):
    # The line through the text cannot be read from the tree; the word "missing" is checked.
    x = context.ui
    missing = lambda: [t for t, _ in w.ws_items(x) if "plan.txt" in t and T("ws.missing") in t.lower()]
    eventually(missing, f"the item says it is missing: {[t for t, _ in w.ws_items(x)]}", 8)
    w.ws_click(x)
    time.sleep(1)
    assert missing(), "the item went away by itself"
    assert len(w.entries(x)[0]["items"]) == 1, w.entries(x)
    w.item_menu(x, "plan.txt", "cmd.unpin")
    eventually(lambda: not w.ws_items(x), "the item is taken off")
    w.saved(x, lambda es: not es[0].get("items"), "no item left")


@app_step("the second pane is hidden")
def c14(context):
    x, _, _ = base(context)
    elsewhere(x)
    x.press(x.get(ident="toolbar:tool.secondPane"))
    x.wait_state(lambda s: not s["panes"]["right"].get("shown"), "the second pane is hidden")


@app_step("the user opens a workspace with two folders")
def c14w(context):
    w.ws_click(context.ui)


@app_step("the second pane is shown, with its folder")
def c14t(context):
    x = context.ui
    x.wait_state(lambda s: s["panes"]["right"].get("shown"), "the second pane is shown")
    shows_both(x, *folders(x))


@app_step("the user types an address that does not start with http or https")
def c15w(context):
    w.ws_add_url(context.ui, "ftp://example.org/file")


@app_step("it is refused with the reason, and nothing is pinned")
def c15t(context):
    x = context.ui
    x.says(T("ws.urlWrong"))
    time.sleep(0.7)
    assert not w.entries(x)[0].get("items"), w.entries(x)
    x.key("escape")
    assert not w.launched(x), w.launched(x)


@app_step("a workspace with 12 pinned items")
def c16(context):
    names = tuple(f"f{i:02d}.txt" for i in range(12))
    x, plans, _ = base(context, items=names)
    w.ws_pin(x, *names)


@app_step("Werf asks once if it may open 12 items, and opens nothing before a yes")
def c16t(context):
    x = context.ui
    x.says(T("ws.openMany", n=12))
    time.sleep(1.2)
    assert not w.launched(x), f"opened before a yes: {w.launched(x)}"
    x.press(x.get(ident="ws.openAll"))
    eventually(lambda: len(x.seen("opened")) == 12, f"12 items are opened, seen {len(x.seen('opened'))}", 10)
    time.sleep(0.7)
    assert not x.all(text=T("ws.openMany", n=12)) and not x.all(ident="ws.openAll"), "asked a second time"


@app_step("another program added a script to the pinned items of Boat shed, and also an address that starts with file://")
def c17(context):
    x, plans, _ = base(context)
    x.write("home/Documents/evil.sh", "#!/bin/sh\ntouch ran\n")
    os.chmod(x.path("home/Documents/evil.sh"), 0o755)
    path = x.path("config/workspaces.json")
    data = json.loads(path.read_text())
    context.script = real(x.path("home/Documents/evil.sh"))
    data["entries"][0]["items"] = [{"id": "aa-script", "path": context.script, "note": ""},
                                   {"id": "bb-file", "url": "file:///etc/hosts", "note": ""}]
    tmp = path.parent / "other.tmp"
    tmp.write_text(json.dumps(data))
    os.replace(tmp, path)
    eventually(lambda: w.unfold(x) or len(w.ws_items(x)) == 2, "Werf shows what the other program added", 8)


@app_step("Werf names the script with its whole path and asks first; nothing opens before a yes, "
          "and the address is never opened")
def c17t(context):
    x = context.ui
    x.says(T("ws.notYours", name=w.NAME))
    tail = context.script.split("/root/")[1]
    eventually(lambda: any(tail in t and t.startswith("/") for t in x.screen()),
               f"the whole path of the script is shown ({context.script})")
    time.sleep(1.2)
    assert not w.launched(x), f"opened before a yes: {w.launched(x)}"
    x.press(x.get(ident="ws.openThese"))
    eventually(lambda: w.launched(x), "after the yes the script is opened")
    time.sleep(1)
    got = w.launched(x)
    assert all("hosts" not in (s.get("url") or s.get("path") or "") for s in got), got
    assert [real(s["path"]) for s in got] == [context.script], got


@app_step("the sidebar has the keyboard, on a workspace")
def c18(context):
    x, plans, _ = base(context)
    w.ws_pin(x, "plan.txt")
    elsewhere(x)
    # NAVIGATION 2: Previous Area goes left pane, Trash, boat, sidebar. The row in hand is not read from the
    # tree: up to the top of the sidebar (the title Workspaces), one down is Boat shed. The next steps prove it.
    for _ in range(3):
        x.key("ctrl+cmd+up")
        time.sleep(0.3)
    x.key("up", times=12)
    x.key("down")


@app_step("the user presses the right arrow, the down arrow and Enter")
def c18w(context):
    x = context.ui
    x.key("right")
    time.sleep(0.4)
    x.key("down")
    time.sleep(0.4)
    x.key("return")


@app_step("the workspace unfolds, its first item is chosen, and it is shown in the pane")
def c18t(context):
    x = context.ui
    eventually(lambda: w.ws_items(x), "the workspace is unfolded")
    x.wait_folder("left", folders(x)[0])
    x.wait_selected("left", ["plan.txt"])


# ---------------------------------------------------------------- US-31
def tagged(context, files):
    """files: {name: [tags]} in home/tagged, shown in the left pane."""
    x = context.ui
    x.mkdir("home/tagged")
    for name, t in files.items():
        x.write(f"home/tagged/{name}", name)
        if t:
            w.set_tags(x.path(f"home/tagged/{name}"), *t)
    x.show(left=x.path("home/tagged"))
    return x


def tfile(x, name):
    return x.path(f"home/tagged/{name}")


RED, WORK = "Red\n6", "Work\n0"


@app_step("a file with the tag Red from Finder")
def t1(context):
    x = context.ui
    x.mkdir("home/tagged")
    x.write("home/tagged/red.txt", "r")
    w.set_tags(x.path("home/tagged/red.txt"), RED)


@app_step("the user opens its folder")
def t1w(context):
    context.ui.show(left=context.ui.path("home/tagged"))


@app_step("a red mark stands at the file, and pointing at it says Red")
def t1t(context):
    # The colour cannot be read from the tree; the mark and the text of its help are checked.
    x = context.ui
    eventually(lambda: "Red" in x.part("left", "red.txt", "tagMarks"), "the row has a tag mark that says Red")


@app_step("two files are selected")
def t2(context):
    x = tagged(context, {"one.txt": [], "two.txt": []})
    x.select("left", "one.txt", "two.txt")


@app_step("the user picks the tag Red in the right-click menu")
def t2w(context):
    x = context.ui
    w.open_tags(x, "left", "two.txt")
    x.press(x.get(ident="tags:Red"))


@app_step("both have the tag Red, also in Finder")
def t2t(context):
    x = context.ui
    for n in ("one.txt", "two.txt"):
        w.wait_tags(tfile(x, n), ["Red"])


@app_step("a file with the tags Red and Work")
def t3(context):
    x = tagged(context, {"both.txt": [RED, WORK]})
    x.select("left", "both.txt")


@app_step("the user takes Red away")
def t3w(context):
    x = context.ui
    w.open_tags(x, "left", "both.txt")
    x.press(x.get(ident="tags:Red"))


@app_step("the file has only Work")
def t3t(context):
    w.wait_tags(tfile(context.ui, "both.txt"), ["Work"])


@app_step("the user types a new tag name")
def t4w(context):
    x = context.ui
    w.open_tags(x, "left", context.name)
    x.click(x.get(ident="tags.new"))
    x.type("Keel")
    x.key("return")


@app_step("the file has that tag, and Finder shows it")
def t4t(context):
    w.wait_tags(context.file, ["Keel"])


@app_step("the user has just set a tag on three files")
def t5(context):
    x = tagged(context, {"a.txt": [WORK], "b.txt": [], "c.txt": []})
    x.select("left", "a.txt", "b.txt", "c.txt")
    w.open_tags(x, "left", "c.txt")
    x.press(x.get(ident="tags:Red"))
    for n, want in (("a.txt", ["Red", "Work"]), ("b.txt", ["Red"]), ("c.txt", ["Red"])):
        w.wait_tags(tfile(x, n), want)
    w.close_tags(x)


@app_step("the three files have the tags they had before")
def t5t(context):
    x = context.ui
    for n, want in (("a.txt", ["Work"]), ("b.txt", []), ("c.txt", [])):
        w.wait_tags(tfile(x, n), want)


@app_step("the column Tags is off")
def t6(context):
    x = tagged(context, {"a.txt": [WORK], "b.txt": [RED, WORK]})
    cols = x.pane("left")["columns"]
    assert not any("tag" in c.lower() for c in cols), cols


@app_step("the user switches it on")
def t6w(context):
    x = context.ui
    if "US-31 AC7" in context.scenario.name:
        x.pick(x.get(ident="sidebar:favorites:title"), command="cmd.showSection", fx=0.3)
    else:
        w.submenu_press(x, "menu:cmd.columns", "col.tags")


@app_step("the column names the tags of each file")
def t6t(context):
    x = context.ui
    x.wait_state(lambda s: any("tag" in c.lower() for c in s["panes"]["left"]["columns"]), "the column is on")
    x.get(ident="left:column:tags")
    eventually(lambda: "Work" in x.part("left", "a.txt", "tags") and "Red" not in x.part("left", "a.txt", "tags"),
               "a.txt: Work")
    eventually(lambda: all(t in x.part("left", "b.txt", "tags") for t in ("Red", "Work")), "b.txt: Red and Work")


@app_step("the section Tags is off at the first start")
def t7(context):
    x = context.ui
    x.start()
    x.get(ident="sidebar:favorites")
    time.sleep(1)
    assert not x.all(ident="sidebar:tags") and not x.all(prefix="sidebar:tags:"), "the section Tags is in view"


@app_step("it shows the tags that Finder has")
def t7t(context):
    x = context.ui
    names = ["Red", "Orange", "Yellow", "Green", "Blue", "Purple", "Grey"]

    def check():
        shown = " | ".join(t for _, t, _ in side_items(x, "tags"))
        return all(n in shown for n in names)
    eventually(check, f"the seven tags of Finder: {[t for _, t, _ in side_items(x, 'tags')]}")


@app_step("the section Tags is in view")
def t8(context):
    x = context.ui
    for folder, name, t in (("one", "alpha.txt", [RED]), ("two", "beta.txt", [RED]), ("two", "plain.txt", [])):
        x.write(f"home/{folder}/{name}", name)
        if t:
            w.set_tags(x.path(f"home/{folder}/{name}"), *t)
    x.settings(search={"mode": "fixed", "files": [
        {"path": real(x.path(p)), "text": "x"} for p in ("home/one/alpha.txt", "home/two/beta.txt",
                                                          "home/two/plain.txt")]})
    x.show(left=x.path("home/one"))
    x.pick(x.get(ident="sidebar:favorites:title"), command="cmd.showSection", fx=0.3)
    x.get(ident="sidebar:tags:1")


@app_step("the user clicks Red")
def t8w(context):
    x = context.ui
    node = eventually(lambda: [n for _, t, n in side_items(x, "tags") if "Red" in t], "Red in the sidebar")[0]
    x.click(node)


@app_step("the one bar opens with the files that have the tag Red, as the results of a search, each with its folder")
def t8t(context):
    x = context.ui
    x.bar_field()

    def results():
        got = [" ".join(x.texts_of(n)) for n in x.all(prefix="bar.result:")]
        ok = any("alpha.txt" in t and "one" in t for t in got) and any("beta.txt" in t and "two" in t for t in got)
        return ok and not any("plain.txt" in t for t in got)
    eventually(results, f"alpha.txt in one and beta.txt in two: "
               f"{[x.texts_of(n) for n in x.all(prefix='bar.result:')]}")


@app_step("a folder with files that have tags")
def t9(context):
    tagged(context, {"red.txt": [RED], "work.txt": [WORK], "both.txt": [RED, WORK], "none.txt": []})


@app_step("the user arranges by tag")
def t9w(context):
    w.submenu_press(context.ui, "menu:cmd.arrangeBy", "arrange.tag")


@app_step("each tag has a group, files without a tag are last, and a file with the tags Red and Work "
          "stands in both groups")
def t9t(context):
    x = context.ui
    st = x.wait_state(lambda s: s["panes"]["left"].get("groups"), "the pane has groups")
    groups = st["panes"]["left"]["groups"]
    pairs = []
    for g in groups:
        if isinstance(g, dict):
            title = g.get("title") or g.get("name")
            names = next(v for v in g.values() if isinstance(v, list))
        else:
            title, names = g[0], g[1]
        pairs.append((title, sorted(n for n in names)))
    titles = [t for t, _ in pairs]
    assert len(pairs) == 3 and "red" in titles[0].lower() and "work" in titles[1].lower() \
        and "no tag" in titles[2].lower(), pairs
    assert [n for _, n in pairs] == [["both.txt", "red.txt"], ["both.txt", "work.txt"], ["none.txt"]], pairs
    x.get(ident="left:group:1")


@app_step("a selection where one file has Red and the other has not")
def t10(context):
    x = tagged(context, {"red.txt": [RED], "plain.txt": []})
    x.select("left", "red.txt", "plain.txt")


@app_step("the user opens the tags")
def t10w(context):
    w.open_tags(context.ui, "left", "plain.txt")


@app_step("Red shows as partly set, and a click sets it on both")
def t10t(context):
    x = context.ui
    node = x.get(ident="tags:Red")
    said = x.texts_of(node)
    assert any(T("tags.partly.aria", tag="Red") in t or t.lower() in ("mixed", "partly") or "some of" in t
               for t in said), f"Red does not show as partly set: {said}"
    x.press(node)
    for n in ("red.txt", "plain.txt"):
        w.wait_tags(tfile(x, n), ["Red"])


@app_step("a file that may not be changed")
def t11(context):
    x = tagged(context, {"locked.txt": [], "free.txt": []})
    os.chflags(tfile(x, "locked.txt"), stat.UF_IMMUTABLE)
    context.add_cleanup(os.chflags, tfile(x, "locked.txt"), 0)
    x.select("left", "free.txt", "locked.txt")


@app_step("the user sets a tag")
def t11w(context):
    x = context.ui
    w.open_tags(x, "left", "free.txt")
    x.press(x.get(ident="tags:Red"))


@app_step("it is refused with the reason, and the other files of the selection have the tag")
def t11t(context):
    x = context.ui
    w.wait_tags(tfile(x, "free.txt"), ["Red"])
    assert w.tags(tfile(x, "locked.txt")) == []
    said = lambda: [t for t in x.screen() if "locked.txt" in t and len(t) > 20 and "\n" not in t]
    eventually(said, "Werf names the locked file")
    assert any("locked" in t.replace("locked.txt", "").lower() for t in said()), \
        f"the reason given for a locked file is another one: {said()[:1]}"


# ---------------------------------------------------------------- US-33
PNG = bytes.fromhex("89504e470d0a1a0a0000000d4948445200000001000000010806000000" "1f15c489"
                    "0000000d49444154789c6360000002000100ffff03000006000557bfabd4" "0000000049454e44ae426082")
GENERIC = {"button", "checkbox", "radio button", "pop up button", "menu button", "text field", "group", "image",
           "slider"}
CONTROLS = ("AXButton", "AXRadioButton", "AXCheckBox", "AXPopUpButton", "AXMenuButton", "AXSplitter", "AXSlider",
            "AXTextField", "AXDisclosureTriangle")


def named(x, where, bad):
    bad += [f"{where}: {b}" for b in x.app.unlabelled_controls()]
    for n in x.walk():
        if n.role in CONTROLS and n.ident.startswith(("lower:right:preview", "info", "left:view", "left:arrange",
                                                      "left:iconSize", "tags", "settings:")):
            names = [t for t in n.names if t != n.ident]
            if not names or all(t.lower() in GENERIC for t in names):
                bad.append(f"{where}: {n.role} {n.ident} has names {n.names[:3]}")


@app_step("the user goes through the preview, the Info tab, the views, the tags and the themes")
def s3w(context):
    x = context.ui
    bad = []
    for i in range(6):          # a filmstrip needs at least 5 pictures (WRF-R59, WRF-R65)
        x.write(f"home/shots/pic{i}.png", PNG)
    x.go("left", x.path("home/shots"))
    x.key("cmd+2")          # a folder of pictures opens as icons the first time
    x.click_row("left", "pic0.png")
    x.key("shift+cmd+p")
    x.get(ident="lower:right:preview")
    x.get(ident="lower:right:preview.film:pic1.png")
    named(x, "preview and filmstrip", bad)
    x.click_row("left", "pic0.png")
    x.key("cmd+i")
    x.get(ident="info.value:size")
    named(x, "Info tab", bad)
    for view in ("icons", "columns", "list"):
        x.press(x.get(ident=f"left:view:{view}"))
        x.wait_state(lambda s: s["panes"]["left"].get("view") == view, f"view {view}")
        x.get(ident="left:arrange")
        if view == "icons":
            x.get(ident="left:iconSize")
        named(x, view, bad)
    w.open_tags(x, "left", "pic0.png")
    named(x, "tags", bad)
    w.close_tags(x)
    x.key("cmd+,")
    x.press(eventually(lambda: [n for n in x.all(text=T("set.tab.look"), exact=True)
                                if n.role in ("AXButton", "AXRadioButton", "AXTab")], "the tab Look")[0])
    x.get(ident="settings:theme:night")
    named(x, "settings Look", bad)
    context.bad = sorted(set(bad))


def open_tab(x, tab):
    x.press(eventually(lambda: [n for n in x.all(text=T(tab), exact=True)
                                if n.role in ("AXButton", "AXRadioButton", "AXTab")], f"the tab {tab}")[0])
    time.sleep(0.5)


@app_step("the settings are open")
def s5(context):
    x = context.ui
    x.start()
    x.key("cmd+,")
    eventually(lambda: x.all(prefix="settings:") or x.all(text=T("set.tab.look")), "the settings window")


def settings_value(x, name):
    path = x.path("config/settings.json")
    if not path.exists():
        return None
    for e in json.loads(path.read_text())["entries"]:
        if e["id"] == name:
            return e.get("value")
    return None


def number_field(x, name):
    node = x.get(ident=f"settings:{name}")
    if node.role in ("AXTextField", "AXComboBox"):
        return node
    return [n for n in macax.nodes(node.el) if n.role in ("AXTextField", "AXComboBox")][0]


def type_into(x, name, value):
    x.click(number_field(x, name))
    x.key("cmd+a")
    x.type(value)
    x.key("tab")
    time.sleep(0.5)


@app_step("the user looks for the limits of WRF-R19, the theme and the row height")
def s5w(context):
    x = context.ui
    open_tab(x, "set.tab.lists")
    context.wrong = []
    for name, low, high, good, bad in (("previewLimitMB", 0, 1000, 25, "5000"),
                                       ("previewWaitSeconds", 1, 10, 3, "99"),
                                       ("previewFolderMB", 10, 10000, 200, "5")):
        type_into(x, name, bad)
        def reason():
            start, end = T("set.number", min="\0", max="\0").split("\0")[0], str(high)
            return any(t.startswith(start) and t.replace(".", "").replace(",", "").rstrip().endswith(end)
                       for t in (v.rstrip(".") for v in x.screen()))
        try:
            eventually(reason, "the reason", 3)
        except AssertionError:
            context.wrong.append(f"{name}={bad}: no reason shown; {[t for t in x.screen() if 'number' in t]}")
        if str(settings_value(x, name)) == bad:
            context.wrong.append(f"{name}={bad} was saved")
        type_into(x, name, str(good))
        eventually(lambda: settings_value(x, name) == good, f"{name} is saved as {good}")
    open_tab(x, "set.tab.look")
    x.press(x.get(ident="settings:theme:night"))
    eventually(lambda: settings_value(x, "theme") == "night", "the theme is changed")
    x.press(eventually(lambda: x.all(text=T("set.rows.comfortable"), exact=True), "the row height")[0])
    eventually(lambda: settings_value(x, "rowHeight") == "comfortable", "the row height is changed")


@app_step("each can be changed there, and a wrong value is refused with the reason")
def s5t(context):
    assert not context.wrong, context.wrong


@app_step("a preview failed on a file with an odd name")
def s6(context):
    x = context.ui
    name = "qzodd 'quill' #1 ünï.jpg"
    x.write(f"home/qzfolder/{name}", b"\xff\xd8\xff\xe0 this is not a picture")
    x.show(left=x.path("home/qzfolder"))
    x.key("shift+cmd+p")
    x.click_row("left", name)
    x.get(ident="lower:right:preview")
    eventually(lambda: x.state()["preview"].get("path") and x.state()["preview"].get("shows") in ("cannot", "none"),
               f"the preview fails: {x.state()['preview']}", 8)
    context.private = ["qzodd", "qzfolder", "quill", "ünï", str(x.root), x.root.name]


@app_step("the event is in the log, without the name or the path")
def s6t(context):
    time.sleep(1)
    blobs = []
    for p in context.shared:
        data = p.read_bytes()
        if data[:2] == b"PK":
            import io
            import zipfile
            with zipfile.ZipFile(io.BytesIO(data)) as z:
                blobs += [z.read(n).decode("utf-8", "replace") for n in z.namelist()]
        else:
            blobs.append(data.decode("utf-8", "replace"))
    text = "\n".join(blobs)
    events = []
    for line in text.splitlines():
        try:
            events.append(json.loads(line[line.find("{"):]))
        except ValueError:
            pass
    kind = "zipOpen" if "US-43" in context.scenario.feature.tags else "preview"  # ARCHITECTURE 5.3 phase 4
    hits = [e for e in events if e.get("kind") == kind]
    assert any(e.get("result") == "failed" for e in hits), \
        f"no failed {kind} in the log: {sorted({(e.get('kind'), e.get('result')) for e in events})}"
    found = [t for t in context.private if t in text]
    assert not found, f"the log holds {found}"


def rss_mb(x):
    out = subprocess.run(["ps", "-o", "rss=", "-p", str(x.app.pid)], capture_output=True, text=True).stdout
    return int(out.split()[0]) / 1024


@app_step("the preview was open while 2,000 photos went by")
def s8(context):
    x = context.ui
    x.mkdir("home/many")
    for i in range(2000):
        x.write(f"home/many/p{i:04d}.png", PNG)
    x.show(left=x.path("home/many"))
    x.key("cmd+2")
    x.click_row("left", "p0000.png")
    time.sleep(3)
    context.mem_before = rss_mb(x)
    x.key("shift+cmd+p")
    x.wait_state(lambda s: (s.get("preview") or {}).get("area"), "the preview area is shown")
    x.front()
    for _ in range(1999):
        macax.key("down")
    eventually(lambda: x.pane("left")["selected"] == ["p1999.png"], "the last photo is selected", 30)
    time.sleep(1)


@app_step("the user closes the preview area")
def s8w(context):
    x = context.ui
    x.key("cmd+j")
    x.wait_state(lambda s: not (s.get("preview") or {}).get("area"), "the preview area is closed")


@app_step("within a minute the memory of Werf is at most 50 MB above what it was before")
def s8t(context):
    x = context.ui
    end = time.time() + 60
    while True:
        now = rss_mb(x)
        if now <= context.mem_before + 50:
            return
        assert time.time() < end, f"{now:.0f} MB, before {context.mem_before:.0f} MB"
        time.sleep(2)


def config_entries(x, kind):
    path = x.path(f"config/{kind}.json")
    return json.loads(path.read_text())["entries"] if path.exists() else []


@app_step("settings and folder memory made by run 3b")
def s9(context):
    """No app of run 3b is at hand, and 5.3 does not fix the fields of places and tabs: this Werf makes them,
    then everything that phase 3 adds is taken out of the files."""
    x = context.ui
    for d in ("home/alpha", "home/beta", "home/gamma"):
        x.write(f"{d}/f.txt", "f")
    x.show(left=x.path("home/alpha"), right=x.path("home/beta"))
    x.menu("cmd.addPlace")
    x.go("left", x.path("home/gamma"))
    x.menu("cmd.addFavorite")
    x.press(x.get(ident="left:column:size"))
    x.menu("cmd.newTab")
    x.go("left", x.path("home/alpha"))
    time.sleep(1.5)
    context.was = remember(x)
    x.quit()
    for kind in ("folders", "window", "settings"):
        path = x.path(f"config/{kind}.json")
        if not path.exists():
            continue
        data = json.loads(path.read_text())

        def old(o):
            if isinstance(o, dict):
                return {k: old(v) for k, v in o.items() if k not in
                        ("view", "group", "preview", "folded", "unfolded", "iconSize", "rowHeight", "theme",
                         "ownPicture", "previewLimitMB", "previewWaitSeconds", "previewFolderMB")}
            if isinstance(o, list):
                return [old(v) for v in o if not (isinstance(v, dict) and v.get("id") in
                                                  ("theme", "rowHeight", "iconSize"))]
            return o
        path.write_text(json.dumps(old(data)))


def remember(x):
    st = x.state()["panes"]
    left = st["left"]
    return {"places": [t for t in (" ".join(x.texts_of(n)) for n in x.all(prefix="places:"))],
            "favorites": [t for _, t, _ in side_items(x, "favorites")],
            "tabs": [(os.path.basename(t["folder"]), t["front"]) for t in left["tabs"]],
            "right": os.path.basename(st["right"]["folder"]),
            "sort": left["sort"], "columns": left["columns"]}


@app_step("all places, favorites, tabs and views are as they were")
def s9t(context):
    x = context.ui
    x.get(ident="left:list")
    eventually(lambda: remember(x) == context.was, f"as before: {context.was}, now {remember(x)}", 8)
    assert x.pane("left").get("view", "list") == "list", x.pane("left")
