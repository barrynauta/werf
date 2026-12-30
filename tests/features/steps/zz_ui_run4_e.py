"""Screen steps of run 4, writer E: features/corner_run4_ui.feature."""
import json
import os
import plistlib
import time

import macax
import ui3
import ui4_e as u4
from standin import StandIn
from ui import T, eventually
from uisteps import app_step, drag_row, settings_window

SERVER_HOW = ("in the preview", "with the space bar", "as an icon")


# ------------------------------------------------------------------ nothing connects
def pointing_file(context, name, body):
    x = context.ui
    context.server = u4.CountingServer(x)
    context.file = name
    x.write(f"home/Documents/{name}", body.replace("URL", context.server.url))
    x.write("home/Documents/zz-other.txt", "other")


@app_step('a "web page file" that points to a counting server on 127.0.0.1')
def g_web(context):
    pointing_file(context, "page.html",
                  '<html><head><link rel="stylesheet" href="URL/a.css"><script src="URL/a.js"></script>'
                  '<meta http-equiv="refresh" content="0; url=URL/go"></head><body><p>Words</p>'
                  '<img src="URL/p.png"><iframe src="URL/f.html"></iframe></body></html>')


@app_step('a "mail file" that points to a counting server on 127.0.0.1')
def g_mail(context):
    pointing_file(context, "letter.eml",
                  "From: a@example.org\r\nTo: b@example.org\r\nSubject: Hello\r\nMIME-Version: 1.0\r\n"
                  "Content-Type: text/html; charset=utf-8\r\n\r\n"
                  '<html><body><p>Words</p><img src="URL/p.png"></body></html>\r\n')


@app_step('a "SVG picture" that points to a counting server on 127.0.0.1')
def g_svg(context):
    pointing_file(context, "picture.svg",
                  '<?xml version="1.0"?><?xml-stylesheet type="text/css" href="URL/a.css"?>\n'
                  '<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200">'
                  '<rect width="100" height="100" fill="red"/><image href="URL/p.png" width="50" height="50"/></svg>')


@app_step('a "Markdown file" that points to a counting server on 127.0.0.1')
def g_md(context):
    pointing_file(context, "note.md", "# Title\n\n![picture](URL/p.png)\n\n<img src=\"URL/q.png\">\n\n[link](URL/l)\n")


@app_step('a "code file" that points to a counting server on 127.0.0.1')
def g_code(context):
    pointing_file(context, "code.swift", 'import Foundation\n// URL/a\nlet u = "URL/b"\n')


@app_step('it is shown "in the preview"')
def w_preview(context):
    x = context.ui
    x.show(left=x.path("home/Documents"))
    u4.open_preview(x)
    x.click_row("left", context.file)
    eventually(lambda: str(u4.preview(x).get("path", "")).endswith(context.file)
               and u4.preview(x).get("shows") not in (None, "none"), "the preview shows the file", 8)
    context.shown = u4.preview(x)


@app_step('it is shown "with the space bar"')
def w_space(context):
    x = context.ui
    x.show(left=x.path("home/Documents"))
    x.click_row("left", context.file)
    x.key("space")
    x.get(ident="quicklook", timeout=8)


@app_step('it is shown "as an icon"')
def w_icon(context):
    x = context.ui
    x.show(left=x.path("home/Documents"))
    u4.set_view(x, "icons")
    u4.item(x, "left", context.file)


@app_step("the server counts 0 connections")
def t_zero(context):
    time.sleep(3.0)  # thumbnails and pages are drawn after the first frame
    context.ui.alive()
    assert context.server.count == 0, f"{context.server.count} connections were made"


# ------------------------------------------------------------------ keys in the preview
def snapshot(context):
    time.sleep(0.6)
    return context.ui.files("home", ".werf-test-trash")


@app_step("a file is selected in the active pane, and the keyboard is in the preview")
def g_keyboard(context):
    x = context.ui
    x.write("home/Documents/a.txt", "first line\nsecond line\n")
    x.write("home/Documents/b.txt", "other")
    x.write("home/Downloads/keep.txt", "keep")
    x.show(left=x.path("home/Documents"), right=x.path("home/Downloads"))
    u4.open_preview(x)
    # something to paste and something to undo, so that Cmd-V and Cmd-Z have work if they are taken
    x.click_row("left", "b.txt")
    x.key("cmd+d")
    eventually(lambda: len(os.listdir(x.path("home/Documents"))) == 3, "the copy is made")
    x.key("cmd+c")
    x.click_row("left", "a.txt")
    eventually(lambda: str(u4.preview(x).get("path", "")).endswith("a.txt"), "the preview shows a.txt")
    x.click(x.get(ident="lower:right:preview.content"))
    eventually(lambda: u4.focused_in(x, "lower:right:preview"), "the keyboard is in the preview")
    context.snap = snapshot(context)


def press_in_preview(context, combo):
    x = context.ui
    assert u4.focused_in(x, "lower:right:preview"), "the keyboard is not in the preview"
    x.key(combo)
    time.sleep(1.2)


for _label, _combo in (("Cmd-X", "cmd+x"), ("Cmd-D", "cmd+d"), ("Cmd-B", "cmd+b"), ("Cmd-Backspace", "cmd+delete"),
                       ("Backspace", "delete"), ("F5", "f5"), ("F6", "f6"), ("Cmd-V", "cmd+v"), ("Cmd-Z", "cmd+z"),
                       ("Option-Cmd-Backspace", "alt+cmd+delete")):
    def _make(combo):
        def press(context):
            press_in_preview(context, combo)
        return press
    app_step(f'the user presses "{_label}" in the preview')(_make(_combo))


@app_step("every file and the Trash are as before, and the keyboard is still in the preview")
def t_keys(context):
    x = context.ui
    after = snapshot(context)
    assert after == context.snap, f"changed: {sorted(set(after.items()) ^ set(context.snap.items()))}"
    st = x.state()
    boat = (st.get("boat") or {}).get("items") or []
    assert not boat, f"put on the boat: {boat}"
    assert not x.all(ident="ghost.go"), "a plan of a copy or move is shown"
    assert not x.all(ident="dialog"), f"a dialog is shown: {u4.dialog_text(x)}"
    assert u4.focused_in(x, "lower:right:preview"), "the keyboard left the preview"


# ------------------------------------------------------------------ no Trash
def no_trash(context, view):
    x = context.ui
    x.disk("usb", trash=False)
    x.write("usb/in/precious.txt", "precious")
    x.show(left=x.path("usb/in"))
    u4.set_view(x, view)
    u4.click_item(x, "left", "precious.txt")
    x.wait_selected("left", ["precious.txt"])
    context.precious = x.path("usb/in/precious.txt")


@app_step('a file on a disk without a Trash is selected in a pane that shows "icons"')
def g_nt_icons(context):
    no_trash(context, "icons")


@app_step('a file on a disk without a Trash is selected in a pane that shows "columns"')
def g_nt_columns(context):
    no_trash(context, "columns")


@app_step("the user presses Cmd-Backspace")
def w_cmd_bs(context):
    context.ui.key("cmd+delete")


@app_step("Werf says that the disk has no Trash, asks nothing, and the file is unchanged")
def t_nt(context):
    x = context.ui
    x.says(u4.NO_TRASH_PART)
    time.sleep(0.5)
    assert not x.all(ident="dialog"), f"a dialog asks: {u4.dialog_text(x)}"
    assert context.precious.read_text() == "precious"


# ------------------------------------------------------------------ ghost files
def ghosts_in(context, view, count=2, clash=1, side_view=True):
    x = context.ui
    names = [f"f{n:02}.txt" for n in range(count)]
    for n in names:
        x.write(f"home/src/{n}", f"new {n}")
    for n in names[:clash]:
        x.write(f"home/dst/{n}", f"old {n}")
    x.mkdir("home/dst")
    x.show(left=x.path("home/src"), right=x.path("home/dst"))
    if side_view:
        u4.set_view(x, view, "right")
        x.make_active("left")
    x.key("cmd+a")
    x.wait_selected("left", names)
    time.sleep(0.5)
    context.snap = x.files("home")
    context.names = names
    x.key("f5")
    x.get(ident="ghost.go", timeout=10)
    eventually(lambda: u4.ghosts(x), "ghost files are in view", 8)


@app_step('ghost files of a copy stand in a pane that shows "icons"')
def g_gh_icons(context):
    ghosts_in(context, "icons")


@app_step('ghost files of a copy stand in a pane that shows "columns"')
def g_gh_columns(context):
    ghosts_in(context, "columns")


@app_step("no file was made or changed")
def t_nofile(context):
    x = context.ui
    x.gone(ident="ghost.go")
    time.sleep(0.8)
    assert not u4.ghosts(x), "ghost files are still shown"
    after = x.files("home")
    assert after == context.snap, f"changed: {sorted(set(after.items()) ^ set(context.snap.items()))}"


@app_step("ghost files of a copy stand in the pane, for a test of Esc")
def g_gh_list(context):
    ghosts_in(context, "list", side_view=False)


@app_step("the user presses Esc on them")
def w_esc(context):
    context.ui.key("escape")


@app_step("the ghost files leave the screen, and nothing on disk has changed")
def t_esc(context):
    t_nofile(context)


@app_step("ghost files of 11 files are in view")
def g_gh11(context):
    ghosts_in(context, "list", count=11, clash=1, side_view=False)
    x = context.ui
    x.key("alt+a")
    x.key("alt+r")
    eventually(lambda: macax.enabled(x.get(ident="ghost.go").el), "Make it real can be pressed")


@app_step("another program changes one of the sources before Enter")
def w_change(context):
    context.changed = context.names[5]
    context.ui.write(f"home/src/{context.changed}", "changed by another program, and longer")


@app_step("that ghost file is marked as changed")
def t_marked(context):
    x = context.ui

    def marked():
        return [n for n in u4.ghosts(x) if n.ident.endswith(":" + context.changed)
                and any(u4.CHANGED_ROW in t for t in x.texts_of(n))]
    eventually(marked, f"the ghost file {context.changed} says it is changed", 6)


@app_step("Enter copies the other 10 files and lists the changed one as skipped")
def t_enter(context):
    x = context.ui
    x.key("return")
    others = [n for n in context.names if n != context.changed]

    def done():
        for n in others:
            assert x.path(f"home/dst/{n}").read_text() == f"new {n}", n
        return True
    eventually(done, "the other 10 files are copied", 15)
    time.sleep(1.0)
    assert not x.path(f"home/dst/{context.changed}").exists(), "the changed file was copied"

    def listed():  # D7: "These items were left alone:" with the name, inside that message
        for n in x.all(ident="dialog") + x.all(ident="message") + x.all(prefix="notice:"):
            said = " | ".join(x.texts_of(n))
            if context.changed in said and any(w in said.lower() for w in ("left alone", "items are done", "skipped")):
                return True
        return False
    try:
        eventually(listed, f"{context.changed} is listed as skipped (D7)", 6)
    except AssertionError as e:
        raise AssertionError(f"{e}; messages: {[t for t in x.screen() if ' ' in t and 'bytes' not in t][-40:]}")


# ------------------------------------------------------------------ pinned items another program added
def targets(x):
    script = x.write("home/Documents/run.command", "#!/bin/sh\necho no\n")
    os.chmod(x.path("home/Documents/run.command"), 0o755)
    app = x.path("home/Applications/Thing.app/Contents")
    (app / "MacOS").mkdir(parents=True, exist_ok=True)
    (app / "MacOS/Thing").write_text("#!/bin/sh\nexit 0\n")
    os.chmod(app / "MacOS/Thing", 0o755)
    with open(app / "Info.plist", "wb") as fh:
        plistlib.dump({"CFBundleExecutable": "Thing", "CFBundleIdentifier": "org.example.thing",
                       "CFBundlePackageType": "APPL"}, fh)
    return x.path("home/Documents/run.command"), x.path("home/Applications/Thing.app")


def added(context, **item):
    x = context.ui
    x.mkdir("home/Documents")
    u4.write_workspaces(x, [u4.workspace("Boat shed", x.path("home/Documents"), [{"id": "91aa", "note": "", **item}])])
    x.start()
    u4.ws_node(x, "Boat shed")


@app_step('another program added a pinned "script" to a workspace')
def g_script(context):
    script, _ = targets(context.ui)
    context.target = os.path.realpath(script)
    added(context, path=context.target)


@app_step('another program added a pinned "app" to a workspace')
def g_app(context):
    _, app = targets(context.ui)
    context.target = os.path.realpath(app)
    added(context, path=context.target)


def address(context, url):
    context.target = url
    added(context, url=url)


@app_step('another program added the pinned address "https://example.org/a/long/path?q=1" to a workspace')
def g_https(context):
    address(context, "https://example.org/a/long/path?q=1")


@app_step('another program added the pinned address "file:///etc/hosts" to a workspace')
def g_file(context):
    address(context, "file:///etc/hosts")


@app_step('another program added the pinned address "x-evil-scheme://run/this" to a workspace')
def g_evil(context):
    address(context, "x-evil-scheme://run/this")


@app_step('the user does "open by double click" on it')
def w_dbl(context):
    x = context.ui
    x.click(u4.ws_item(x, "Boat shed"), count=2)


@app_step('the user does "Open All" on it')
def w_openall(context):
    u4.open_all(context.ui, "Boat shed")


@app_step('the user does "one click" on it')
def w_one(context):
    x = context.ui
    x.click(u4.ws_item(x, "Boat shed"))


def nothing_started(x):
    return [s for s in x.seen() if s.get("seen") in ("opened", "started", "openedUrl", "openedIn")]


def asks_and_cancels(context):
    x = context.ui
    head = u4.NOT_YOURS.format(name="Boat shed")
    x.says(head, 8)
    text = u4.dialog_text(x) or " ".join(x.screen())
    assert context.target in text.replace("\u200b", ""), f"the whole target is not shown: {text[:600]}"
    assert not nothing_started(x), f"opened before the yes: {nothing_started(x)}"
    x.key("return")
    x.gone(text=head)


@app_step("Werf shows its whole path and asks first, and Enter cancels")
def t_asks_path(context):
    asks_and_cancels(context)


@app_step("Werf shows the whole address and asks first, and Enter cancels")
def t_asks_url(context):
    asks_and_cancels(context)


@app_step("nothing was opened or started")
def t_nothing(context):
    time.sleep(1.0)
    assert not nothing_started(context.ui), nothing_started(context.ui)


@app_step("nothing was opened or started, and the item shows as missing")
def t_missing(context):
    x = context.ui
    time.sleep(1.0)
    assert not nothing_started(x), nothing_started(x)
    node = u4.ws_item(x, "Boat shed")
    eventually(lambda: any(u4.MISSING in t.lower() for t in x.texts_of(u4.ws_item(x, "Boat shed"))),
               f"the item says it is missing (it says {x.texts_of(node)})", 4)


@app_step("the user pinned a file, and another program then changed its path in the workspaces file to a script")
def g_changed(context):
    x = context.ui
    script, _ = targets(x)
    x.write("home/Documents/plan.txt", "plan")
    u4.write_workspaces(x, [u4.workspace("Boat shed", x.path("home/Documents"))])
    x.show(left=x.path("home/Documents"))
    u4.ws_node(x, "Boat shed")
    fx, fy, w, h = x.frame(u4.ws_node(x, "Boat shed"))
    x.row("left", "plan.txt")
    drag_row(x, "left", "plan.txt", (fx + w / 2, fy + h / 2))

    def pinned():
        items = u4.read_workspaces(x)["entries"][0]["items"]
        return items if any(str(i.get("path", "")).endswith("plan.txt") for i in items) else None
    eventually(pinned, "plan.txt is pinned", 6)
    time.sleep(1.0)
    data = u4.read_workspaces(x)
    context.target = os.path.realpath(script)
    for i in data["entries"][0]["items"]:
        if str(i.get("path", "")).endswith("plan.txt"):
            i["path"] = context.target
    data["entries"][0]["changed"] = "2026-12-23T13:00:00Z"
    u4.write_workspaces(x, data["entries"])
    time.sleep(2.0)


@app_step('the user picks "Open All" on that workspace')
def w_picks(context):
    u4.open_all(context.ui, "Boat shed")


# ------------------------------------------------------------------ the workspaces file
@app_step('the workspace "Boat shed" is in the sidebar')
def g_boatshed(context):
    x = context.ui
    x.write("home/Documents/plan.txt", "plan")
    u4.write_workspaces(x, [u4.workspace("Boat shed", x.path("home/Documents"),
                                         [{"id": "91aa", "path": str(x.path("home/Documents/plan.txt")), "note": ""}])])
    x.start()
    u4.ws_node(x, "Boat shed")


@app_step("another program added unknown fields to its entry and to one of its pinned items")
def g_unknown(context):
    x = context.ui
    data = u4.read_workspaces(x)
    e = data["entries"][0]
    e["laterField"] = {"keep": 1}
    e["items"][0]["laterItemField"] = "keep me"
    e["changed"] = "2026-12-23T13:00:00Z"
    u4.write_workspaces(x, data["entries"])
    time.sleep(2.0)


@app_step("the user renames the workspace")
def w_rename(context):
    x = context.ui
    x.pick(u4.ws_node(x, "Boat shed"), "cmd.renameWorkspace", fx=0.4)
    x.says("Name of the workspace")
    x.key("cmd+a")
    x.type("Slipway")
    x.key("return")
    u4.ws_node(x, "Slipway")


@app_step("the unknown fields are still in the workspaces file")
def t_unknown(context):
    x = context.ui

    def check():
        e = u4.read_workspaces(x)["entries"][0]
        assert e["name"] == "Slipway", e
        return e
    e = eventually(check, "the new name is saved", 6)
    assert e.get("laterField") == {"keep": 1}, e
    assert e["items"][0].get("laterItemField") == "keep me", e


@app_step("Werf runs with a workspaces file of a newer version")
def g_newer(context):
    x = context.ui
    x.mkdir("home/Documents")
    u4.write_workspaces(x, [u4.workspace("Boat shed", x.path("home/Documents"), later="x")], version=99)
    context.ws_bytes = u4.ws_path(x).read_bytes()
    x.show(left=x.path("home/Documents"))


@app_step("the user tries to add a workspace")
def w_add(context):
    x = context.ui
    x.menu("cmd.saveWorkspace")
    time.sleep(1.0)
    if x.all(text="Name of the workspace"):
        x.key("cmd+a")
        x.type("Second")
        x.key("return")
    time.sleep(1.0)


@app_step("Werf says that the file is from a newer version, and the file is byte for byte the same")
def t_newer(context):
    x = context.ui
    x.says(u4.NEWER_PART)
    assert u4.ws_path(x).read_bytes() == context.ws_bytes, "the newer file was changed"


HALF = '{"format":"werf.workspaces","version":1,"entries":[{"id":"half-written-7","name":"Half'


@app_step("another program writes half of a new workspaces file")
def w_half(context):
    u4.ws_path(context.ui).write_text(HALF)
    time.sleep(2.5)


@app_step('"Boat shed" is still in the sidebar, and the half written text is kept')
def t_half(context):
    x = context.ui
    u4.ws_node(x, "Boat shed")
    x.alive()
    folder = u4.ws_path(x).parent

    def kept():
        return [p.name for p in folder.iterdir() if p.is_file() and HALF in p.read_text(errors="replace")]
    eventually(kept, f"the half written text is in a file of {sorted(p.name for p in folder.iterdir())}", 6)


# ------------------------------------------------------------------ widening access
def log_lines(x):
    out = []
    for path in sorted((x.root / "state/log").glob("*.log")):
        for line in path.read_text(errors="replace").splitlines():
            try:
                out.append(json.loads(line))
            except ValueError:
                pass
    return out


def given_lines(x):
    return [v for v in log_lines(x) if v.get("kind") == "security" and v.get("code") == "permissionGiven"]


def outside_session(context):
    x = context.ui
    x.write("home/Documents/A/secret-plan.txt", "x")
    si = StandIn(x)
    si.setup(name="boat-shed")
    x.start()
    context.s = si.start("boat-shed", x.path("home/Documents/A"), app="Warp")
    ui3.wait_session(x, "boat-shed", 15)
    time.sleep(1.0)
    r = context.s.mcp("look")
    assert r.get("isError"), f"answered without a yes: {r}"
    ui3.wait_notice(x, key="allow.yes", timeout=8)


def claude_settings_tab(context):
    x = context.ui
    x.start()
    settings_window(x, "set.tab.claude")


def access(context, give):
    context.give = give
    time.sleep(0.5)
    context.given_before = len(given_lines(context.ui))


@app_step('Werf runs, and the access "a session may look" is not given')
def g_a_look(context):
    outside_session(context)
    access(context, lambda: ui3.answer_notice(context.ui, "allow.yes"))


@app_step('Werf runs, and the access "always allow for this folder" is not given')
def g_a_always(context):
    outside_session(context)
    access(context, lambda: ui3.answer_notice(context.ui, "allow.always"))


def switch(context, ident):
    x = context.ui
    x.settings(realInput=True)
    claude_settings_tab(context)
    x.get(ident=ident)
    access(context, lambda: x.click(x.get(ident=ident)))


@app_step('Werf runs, and the access "remote input may confirm" is not given')
def g_a_remote(context):
    switch(context, "settings:remoteInput")


@app_step('Werf runs, and the access "terminal programs have Full Disk Access" is not given')
def g_a_fda(context):
    switch(context, "settings:terminalAccess")


@app_step('Werf runs, and the access "the connection of Claude" is not given')
def g_a_conn(context):
    x = context.ui
    si = StandIn(x)
    si.setup(name="boat-shed")
    x.settings(realInput=True)
    claude_settings_tab(context)
    x.press(x.get(ident="set.connect"))
    x.get(ident="dialog:commands")

    def give():
        x.click(x.get(ident="conn.go"))
        x.says(T("set.connected"), 15)
    access(context, give)


@app_step("the user gives that access")
def w_give(context):
    context.give()


@app_step('the log has a line of kind "security" with the code "permissionGiven"')
def t_log(context):
    x = context.ui
    context.lines = eventually(lambda: given_lines(x)[context.given_before:],
                               f"a new security line permissionGiven (security lines: "
                               f"{[v for v in log_lines(x) if v.get('kind') == 'security']})", 8)


@app_step("the line holds no name and no path")
def t_noname(context):
    for line in context.lines:
        assert set(line) <= {"time", "kind", "result", "count", "code", "ms"}, line
        text = json.dumps(line)
        for word in ("/", "boat-shed", "Documents", "secret", "werf@"):
            assert word not in text, line


# ------------------------------------------------------------------ state files
@app_step("a session was allowed and changed a file, a copy was made and Werf was closed")
def g_state(context):
    x = context.ui
    target = x.path("home/Documents/A/work.txt")
    x.write("home/Documents/A/work.txt", "before")
    x.write("home/src/c.txt", "c")
    x.mkdir("home/dst")
    si = StandIn(x)
    si.setup(name="boat-shed")
    x.start()
    s = si.start("boat-shed", x.path("home/Documents/A"), app="Warp")
    ui3.wait_session(x, "boat-shed", 15)
    time.sleep(1.0)
    s.mcp("look")
    ui3.answer_notice(x, "allow.always")
    time.sleep(0.5)
    common = {"tool_name": "Write", "tool_input": {"file_path": str(target), "content": "after"}, "tool_use_id": "t1"}
    s.hook("PreToolUse", **common)
    target.write_text("after, written by the session")
    s.hook("PostToolUse", tool_response={}, **common)
    s.end_turn()
    s.close()  # sessions.json keeps a session with its end time (5.3)
    time.sleep(2.0)
    x.show(left=x.path("home/src"), right=x.path("home/dst"))
    x.select("left", "c.txt")
    x.key("f5")
    eventually(lambda: x.path("home/dst/c.txt").exists() or x.all(ident="ghost.go"), "the copy starts", 6)
    if x.all(ident="ghost.go"):
        x.click(x.get(ident="ghost.go"))
    eventually(lambda: x.path("home/dst/c.txt").exists(), "the copy is made", 8)
    time.sleep(1.5)
    x.quit()


def versioned(context, name):
    path = context.ui.root / "state" / name
    assert path.exists(), f"no {name} in {sorted(p.name for p in (context.ui.root / 'state').iterdir())}"
    text = path.read_text()
    values = []
    try:
        values.append(json.loads(text))
    except ValueError:
        for line in text.splitlines():
            values.append(json.loads(line))
    assert any(isinstance(v, dict) and type(v.get("version")) is int for v in values), \
        f"no integer field version in {name}: {text[:500]}"


for _name in ("moves.jsonl", "versions/changes.jsonl", "sessions.json", "access.json"):
    def _make_v(name):
        def check(context):
            versioned(context, name)
        return check
    app_step(f'the state file "{_name}" exists and holds a version')(_make_v(_name))


# ------------------------------------------------------------------ outside changes in icons and columns
def shows_as(context, view):
    x = context.ui
    x.write("home/Documents/stays.txt", "s")
    x.write("home/Documents/goes.txt", "g")
    x.show(left=x.path("home/Documents"))
    u4.set_view(x, view)
    u4.item(x, "left", "goes.txt")


@app_step('a pane shows a folder as "icons"')
def g_pane_icons(context):
    shows_as(context, "icons")


@app_step('a pane shows a folder as "columns"')
def g_pane_columns(context):
    shows_as(context, "columns")


@app_step("another program makes one file there and removes another")
def w_outside(context):
    x = context.ui
    os.remove(x.path("home/Documents/goes.txt"))
    x.write("home/Documents/new.txt", "n")
    context.changed_at = time.time()


@app_step("the view shows the new file and not the removed one within 2 seconds")
def t_outside(context):
    x = context.ui

    def check():
        return u4.item_nodes(x, "left", "new.txt") and not u4.item_nodes(x, "left", "goes.txt")
    eventually(check, "new.txt is shown and goes.txt is not", max(0.5, context.changed_at + 2.0 - time.time()) + 0.5, 0.1)


# ------------------------------------------------------------------ names for VoiceOver
def folder_of_pictures(x):
    for n in range(6):
        u4.png(x.path(f"home/Pictures4/p{n}.png"), colour=(40 * n, 100, 150))
    for n in range(4):
        x.write(f"home/Pictures4/t{n}.txt", "t")
    x.show(left=x.path("home/Pictures4"))


@app_step('the phase 3 view "preview area" is open')
def v_preview(context):
    x = context.ui
    x.write("home/Documents/a.md", "# T\n\ntext")
    x.show(left=x.path("home/Documents"))
    u4.open_preview(x)
    x.click_row("left", "a.md")
    x.get(ident="lower:right:preview.content")


@app_step('the phase 3 view "filmstrip" is open')
def v_film(context):
    x = context.ui
    folder_of_pictures(x)
    u4.open_preview(x)
    u4.click_item(x, "left", "p1.png")
    eventually(lambda: x.all(prefix="lower:right:preview.film:"), "the filmstrip is shown", 8)


@app_step('the phase 3 view "Info tab" is open')
def v_info(context):
    x = context.ui
    x.write("home/Documents/a.txt", "a")
    x.show(left=x.path("home/Documents"))
    x.click_row("left", "a.txt")
    x.menu("cmd.getInfo")
    x.get(ident="info", timeout=8)


@app_step('the phase 3 view "icons" is open')
def v_icons(context):
    x = context.ui
    folder_of_pictures(x)
    u4.set_view(x, "icons")
    u4.item(x, "left", "p1.png")


@app_step('the phase 3 view "columns" is open')
def v_columns(context):
    x = context.ui
    x.write("home/Documents/Sub/a.txt", "a")
    x.show(left=x.path("home/Documents"))
    u4.set_view(x, "columns")
    u4.click_item(x, "left", "Sub")


@app_step('the phase 3 view "tags menu" is open')
def v_tags(context):
    x = context.ui
    x.write("home/Documents/a.txt", "a")
    x.show(left=x.path("home/Documents"))
    x.click_row("left", "a.txt")
    x.row_menu("left", "a.txt", "cmd.tags")
    x.get(ident="tags.new")


@app_step('the phase 3 view "workspaces" is open')
def v_ws(context):
    g_boatshed(context)
    u4.ws_item(context.ui, "Boat shed")


@app_step('the phase 3 view "settings Look" is open')
def v_look(context):
    x = context.ui
    x.start()
    settings_window(x, None)
    x.press(eventually(lambda: [n for n in x.all(text="Look", exact=True)
                                if n.role in ("AXButton", "AXRadioButton", "AXTab")], "the tab Look")[0])
    eventually(lambda: x.all(prefix="settings:theme:"), "the themes are shown")


@app_step('the phase 3 view "Open All question" is open')
def v_openall(context):
    g_script(context)
    u4.open_all(context.ui, "Boat shed")
    context.ui.says(u4.NOT_YOURS.format(name="Boat shed"), 8)
