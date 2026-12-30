"""App steps of run 6: US-48 (an action changes files only after Enter) and US-52 (the plugins of the repository).
"""
import json
import os
import shutil
import subprocess
import time

import macax
import plugins as P
import ui3
import ui6 as U
from ui import T, eventually
from uisteps import app_step, run6_step

NAME = U.name_of("madeup")
THREE = ("a.txt", "b.txt", "c.txt")
NEW = ("x.txt", "y.txt", "z.txt")


def action(context, answers=None, names=("a.txt",), pid="madeup", more=(), **kw):
    """An approved action plugin with its answers, Werf on a folder with these files, nothing run yet."""
    x = context.ui
    kw.setdefault("kinds", [P.action("go", "Made up action")])
    U.files(context, *names, *more)
    U.install(context, pid, answers=answers, **kw)
    U.open_app(context)
    U.approve(context, pid)
    context.pid, context.sel = pid, tuple(names)
    context.act = lambda: (U.keep(context), U.run_action(context, pid, context.sel))
    return x


def rename_three(context):
    x = context.ui
    U.files(context, *THREE)
    action(context, answers=U.renames(x, zip(THREE, NEW)), names=THREE)
    _after_rename(context)


def ghosts_in_view(context):
    context.act()
    U.wait_ghosts(context.ui)


def press_enter(context):
    context.ui.key("return")


def names_in(context, rel=U.FOLDER):
    return sorted(n for n in os.listdir(context.ui.path(rel)) if not n.startswith("."))


def wait_names(context, want, rel=U.FOLDER, timeout=10):
    eventually(lambda: names_in(context, rel) == sorted(want),
               f"{rel} holds {sorted(want)} (holds {names_in(context, rel)})", timeout)


@app_step("an approved action plugin for `pdf`, and two PDF files are selected")
def a1g(context):
    action(context, names=("one.pdf", "two.pdf"), kinds=[P.action("go", "Made up action", types=("pdf",))])
    context.ui.select("left", "one.pdf", "two.pdf")


@app_step("the user opens the right-click menu, and the one bar with `>`")
def a1w(context):
    x = context.ui
    node = x.row("left", "one.pdf")
    fx, fy, w, h = x.frame(node)
    x.right_click(node, fx=min(60, w / 3) / w)
    context.in_menu = " ".join(x.texts_of(x.get(ident=U.item_ident("madeup"))))
    x.key("escape")
    context.in_bar = U.bar_actions(x, "Made up")


@app_step("the action stands in both, with its own title")
def a1t(context):
    assert "Made up action" in context.in_menu, context.in_menu
    assert any("Made up action" in l for l in context.in_bar), context.in_bar


@app_step("the action asks for one line of text")
def a2g(context):
    action(context, kinds=[P.action("go", "Made up action", asks="Your label")])


@app_step("the user picks it")
def a2w(context):
    context.act()


@app_step("the one bar opens with its label; Esc closes it, nothing is sent and no process starts")
def a2t(context):
    x = context.ui
    field = x.get(ident="bar.input")
    hint = T("plug.input.hint", label="Your label")
    eventually(lambda: any("Your label" in t for t in x.texts_of(x.get(ident="bar.input"))),
               f"the field says {hint!r}: {x.texts_of(field)}")
    x.key("escape")
    x.gone(ident="bar.input")
    time.sleep(1.0)
    assert not U.started(x) and not U.calls(x), (x.seen("pluginStarted"), x.seen("pluginCall"))


@app_step("an action plugin answers with a plan that renames three files")
def a3g(context):
    rename_three(context)


@app_step("the answer comes")
def a_answer(context):
    context.act()
    eventually(lambda: U.calls(context.ui, context.pid), "the call ends", 15)


@app_step("the ghost files show the three new names and the name of the plugin, and nothing has changed yet")
def a3t(context):
    x = context.ui
    U.wait_ghosts(x)
    x.says(T("plug.ghost", name=NAME, n=3), 8)
    for n in NEW:
        eventually(lambda: x.all(ident=f"left:ghost:{n}") or x.all(text=n), f"the ghost {n}")
    U.nothing_changed(context)


@app_step("the ghost files of that plan are in view")
def a4g(context):
    rename_three(context)
    ghosts_in_view(context)


@app_step("the user presses Enter, and then Cmd-Z")
def a4w(context):
    """Also US-48 AC19; context.after_run checks the folder between the two keys."""
    x = context.ui
    if not x.all(ident="ghost.go"):
        ghosts_in_view(context)
    press_enter(context)
    context.after_run()
    time.sleep(1.0)
    x.key("cmd+z")


@app_step("the three files get their new names, the list of recent moves names the plugin, and Cmd-Z gives all three their old names in one step")
def a4t(context):
    x = context.ui
    wait_names(context, THREE)
    U.nothing_changed(context)
    assert context.moves and NAME in context.moves, f"the list of recent moves: {context.moves}"


def _after_rename(context):
    x = context.ui

    def run():
        wait_names(context, NEW)
        x.says(T("plug.done", name=NAME, n=3).split(".")[0], 8)
        x.menu("cmd.recentMoves")
        context.moves = " ".join(x.texts_of(x.get(ident="moves:1")))
        x.key("escape")
        if x.all(ident="moves"):
            x.menu("cmd.recentMoves")
    context.after_run = run


@app_step("the ghost files of a plan of a plugin are in view")
def a5g(context):
    rename_three(context)
    ghosts_in_view(context)


@app_step("a program sends Enter")
def a5w(context):
    x = context.ui
    x.settings(realInput=False)
    x.key("return")


@app_step("it is refused with the reason, and the plan stays open")
def a5t(context):
    x = context.ui
    x.says(T("plug.notReal").split(":")[0], 8)
    time.sleep(0.7)
    assert x.all(ident="ghost.go"), "the plan is closed"
    U.nothing_changed(context)


@app_step("nothing has changed")
def a6t(context):
    U.nothing_changed(context, 1.0)


@app_step("a plan of a plugin renames a file to a name that is already in the folder")
def a7g(context):
    x = context.ui
    U.files(context, "a.txt", "taken.txt")
    action(context, answers=U.renames(x, [("a.txt", "taken.txt")]), more=("taken.txt",))


@app_step("the ghost files show")
def a7w(context):
    ghosts_in_view(context)


@app_step("the clash is marked and waits for a choice")
def a7t(context):
    x = context.ui
    x.says(T("ghost.choose.one"), 8)
    x.get(ident="ghost.skip:taken.txt") if x.all(ident="ghost.skip:taken.txt") else x.says(T("ghost.skip"), 8)
    U.nothing_changed(context)


@app_step("a plan of a plugin moves items to the Trash on a disk without a Trash")
def a10g(context):
    x = context.ui
    x.disk("usb", trash=False)
    x.mkdir("usb/w")
    U.files(context, "keep-1.txt", "keep-2.txt", folder="usb/w")
    steps = [{"kind": "trash", "from": p} for p in U.paths(x, "keep-1.txt", "keep-2.txt", folder="usb/w")]
    U.install(context, "madeup", answers=U.plan(steps), kinds=[P.action("go", "Made up action")])
    U.open_app(context, folder="usb/w")
    U.approve(context, "madeup")
    U.keep(context, "usb/w")
    U.run_action(context, "madeup", ("keep-1.txt", "keep-2.txt"))
    U.wait_ghosts(x)


@app_step("nothing is deleted or replaced, and Werf lists what it left")
def a10t(context):
    x = context.ui
    x.gone(ident="ghost.go", timeout=10)
    U.says_all(x, "keep-1.txt", "keep-2.txt")
    eventually(lambda: x.all(ident="dialog") or x.all(prefix="notice:"), "a list of what stayed is shown")
    U.nothing_changed(context, 1.0)


@app_step("the ghost files of a plan of a plugin are in view, and one of its files is changed by another program")
def a11g(context):
    rename_three(context)
    ghosts_in_view(context)
    context.ui.write("home/w/b.txt", "changed by another program, and longer than before\n")
    time.sleep(1.0)


@app_step("that file is skipped and listed, and the others run")
def a11t(context):
    x = context.ui
    wait_names(context, ["x.txt", "b.txt", "z.txt"])
    eventually(lambda: (x.all(ident="dialog") or x.all(prefix="notice:") or x.all(ident="message"))
               and x.all(text="b.txt"), "b.txt is listed as skipped")


@app_step("an action plugin answers with two new files in its fresh folder")
def a12g(context):
    action(context, args=["--files", "new-1.txt,new-2.txt"])


@app_step("the answer comes, and the user presses Enter")
def a12w(context):
    x = context.ui
    ghosts_in_view(context)
    x.says(T("plug.files", name=NAME, n=2, folder="").rstrip(), 8)
    context.ghosts = U.all_ghosts(x)
    context.fresh_before = U.fresh_files(context)
    context.kept_files = names_in(context)
    press_enter(context)


@app_step("the ghost files show both in the folder of the active pane, Enter places them there and the fresh folder is gone, and Cmd-Z moves them to the Trash")
def a12t(context):
    x = context.ui
    assert context.ghosts == ["new-1.txt", "new-2.txt"], context.ghosts
    assert context.kept_files == ["a.txt"], f"placed before Enter: {context.kept_files}"
    wait_names(context, ["a.txt", "new-1.txt", "new-2.txt"])
    U.fresh_gone(context)
    time.sleep(1.0)
    x.key("cmd+z")
    wait_names(context, ["a.txt"])
    trash = x.path(".werf-test-trash")
    eventually(lambda: sorted(p.name for p in trash.rglob("new-*")) == ["new-1.txt", "new-2.txt"],
               "both are in the Trash")


@app_step("the ghost files of a `files` answer are in view")
def a13g(context):
    action(context, args=["--files", "new-1.txt,new-2.txt"])
    ghosts_in_view(context)


@app_step("nothing is placed, and the fresh folder is gone")
def a13t(context):
    U.nothing_changed(context, 1.0)
    U.fresh_gone(context)


@app_step("Werf is ended with KILL and started again")
def a15w(context):
    x = context.ui
    assert U.fresh_files(context), "no fresh folder while the plan is open"
    x.app.proc.kill()
    x.app.proc.wait(10)
    x.start()


@app_step("an action plugin answers with a text")
def a16g(context):
    action(context, answers={"werf.action.go": {"answer": "text", "text": "Twelve pages"}})


@app_step("a notice shows the text in quotes with the name of the plugin, and nothing changes")
def a16t(context):
    x = context.ui
    U.notice(x, T("plug.says", name=NAME, text="Twelve pages"), key="common.close")
    U.no_ghosts(x)
    U.nothing_changed(context)


@app_step('an action plugin answers "cannot" with a reason')
def a17g(context):
    action(context, answers={"werf.action.go": {"answer": "cannot", "reason": "no pages here"}})


@app_step("a notice shows the reason in quotes, nothing changes, and it does not count as a fault")
def a17t(context):
    x = context.ui
    U.notice(x, T("plug.cannot", name=NAME, reason="no pages here"), key="common.close")
    U.nothing_changed(context)
    assert not x.seen("pluginFault"), x.seen("pluginFault")
    assert U.plugin(x, "madeup").get("faults") == 0


@app_step("an action that needs the folder of the other pane, and the second pane is hidden")
def a18g(context):
    x = action(context, answers={"werf.action.go": {"answer": "text", "text": "done"}}, args=["--log-calls"],
               kinds=[P.action("go", "Made up action", target=True, answers=("text",))])
    x.key("cmd+\\")
    x.wait_state(lambda s: not s["panes"]["right"].get("shown"), "the second pane is hidden")


@app_step("the user picks the action")
def a18w(context):
    context.act()


@app_step("the second pane comes back first, and its folder is sent")
def a18t(context):
    x = context.ui
    st = x.wait_state(lambda s: s["panes"]["right"].get("shown"), "the second pane is back")
    x.says("done", 10)
    sent = P.noted(context.w, "madeup", "calls.jsonl")[-1]["arguments"].get("otherFolder")
    assert sent and U.real(sent) == U.real(st["panes"]["right"]["folder"]), (sent, st["panes"]["right"]["folder"])


@app_step("a plan of a plugin makes a folder in the active pane and moves the selected items into it")
def a19g(context):
    x = context.ui
    U.files(context, "a.txt", "b.txt")
    new = os.path.join(U.real(x.path(U.FOLDER)), "sorted")
    a, b = U.paths(x, "a.txt", "b.txt")
    steps = [{"kind": "makeFolder", "to": new}, {"kind": "move", "from": a, "to": new + "/a.txt"},
             {"kind": "move", "from": b, "to": new + "/b.txt"}]
    action(context, answers=U.plan(steps), names=("a.txt", "b.txt"))

    def run():
        eventually(lambda: names_in(context) == ["sorted"] and names_in(context, "home/w/sorted") == ["a.txt", "b.txt"],
                   "the folder is made and filled", 10)
        context.was_filled = True
    context.after_run = run


@app_step("the folder is made and filled, and Cmd-Z brings the items back and removes the empty folder")
def a19t(context):
    assert context.was_filled
    wait_names(context, ["a.txt", "b.txt"])
    U.nothing_changed(context)


@app_step("an action plugin for `pdf`, and a PDF and a text file are selected")
def a20g(context):
    action(context, names=("one.pdf", "a.txt"), kinds=[P.action("go", "Made up action", types=("pdf",))])
    context.ui.select("left", "one.pdf", "a.txt")


@run6_step("the user opens the right-click menu")
def a20w(context):
    x = context.ui
    node = x.row("left", "one.pdf")
    fx, fy, w, h = x.frame(node)
    x.right_click(node, fx=min(60, w / 3) / w)
    x.get(ident="context:cmd.copyPath")


@app_step("the action is not there")
def a20t(context):
    x = context.ui
    assert not x.all(ident=U.item_ident("madeup")), "the action is offered"
    assert not x.all(text="Made up action", role="AXMenuItem"), "the action is offered"
    x.key("escape")


# ---------------------------------------------------------------- US-52
def own(context, *keys, names=(), approve=True):
    """Plugins of the repository put in place by their install steps; Werf open on home/w."""
    x = context.ui
    x.mkdir(U.FOLDER)
    context.own = {k: P.install_own(context, k) for k in keys}
    U.open_app(context)
    if approve:
        U.approve(context, *[pid for pid, _ in context.own.values()])
    return x


def tool_name(context, key, title):
    manifest = context.own[key][1]
    return P.tool_of(manifest, title).split(".")[2]


def run_own(context, key, title, names):
    U.run_action(context, context.own[key][0], names, tool_name(context, key, title))


def type_pattern(context, pattern):
    x = context.ui
    x.get(ident="bar.input")
    x.type(pattern)
    x.key("return")


@app_step("the three plugins are put in the plugins folder by their install steps, and are waiting")
def o1g(context):
    own(context, "rename", "pdf", "notes", approve=False)


@app_step("the user approves each of them")
def o1w(context):
    x = context.ui
    context.sheets = {}
    for key, (pid, _) in context.own.items():
        U.open_approval(x, pid)
        context.sheets[key] = U.approval_text(x)
        x.click(x.get(ident="plug.ok.go"))
        x.gone(ident="dialog:approve")
        U.wait_plugin(x, pid, "on")


@app_step("each approval screen shows the text of the contained level; PDF Merge and Split and Note Facts also say that they read contents")
def o1t(context):
    for key, sheet in context.sheets.items():
        assert T("plug.ok.contained") in sheet, f"{key}: {sheet}"
        assert (T("plug.ok.contents") in sheet) == (key != "rename"), f"{key}: {sheet}"


@app_step("Rename by Pattern is on, and `a.jpg`, `b.jpg` and `c.jpg` are selected in that order in the list")
def o2g(context):
    U.files(context, "a.jpg", "b.jpg", "c.jpg")
    x = own(context, "rename")
    x.select("left", "a.jpg", "b.jpg", "c.jpg")


@app_step("the user picks it and types `Trip {{n}}`")
def o2w(context):
    x = context.ui
    U.keep(context)
    run_own(context, "rename", T("own.rename.title"), ("a.jpg", "b.jpg", "c.jpg"))
    type_pattern(context, "Trip {n}")
    U.wait_ghosts(x)


@app_step("the ghost files show `Trip 1.jpg`, `Trip 2.jpg` and `Trip 3.jpg`; Enter renames them, and Cmd-Z gives back the old names")
def o2t(context):
    x = context.ui
    for n in (1, 2, 3):
        eventually(lambda: x.all(ident=f"left:ghost:Trip {n}.jpg") or x.all(text=f"Trip {n}.jpg"), f"ghost {n}")
    U.nothing_changed(context)
    x.key("return")
    wait_names(context, ["Trip 1.jpg", "Trip 2.jpg", "Trip 3.jpg"])
    assert x.path("home/w/Trip 1.jpg").read_text() == "content of a.jpg\n"
    assert x.path("home/w/Trip 3.jpg").read_text() == "content of c.jpg\n"
    time.sleep(1.0)
    x.key("cmd+z")
    wait_names(context, ["a.jpg", "b.jpg", "c.jpg"])


@app_step("`a.txt` was last changed on 29 Dec 2026")
def o3g(context):
    import datetime as dt
    p = U.files(context, "a.txt")[0]
    t = dt.datetime(2026, 12, 29, 12, 0, tzinfo=dt.timezone.utc).timestamp()
    os.utime(p, (t, t))
    own(context, "rename")


@app_step("the user renames it with `{{date}} {{name}}`")
def o3w(context):
    run_own(context, "rename", T("own.rename.title"), ("a.txt",))
    type_pattern(context, "{date} {name}")
    U.wait_ghosts(context.ui)


@app_step("the ghost file shows `2026-12-29 a.txt`")
def o3t(context):
    x = context.ui
    eventually(lambda: x.all(ident="left:ghost:2026-12-29 a.txt") or x.all(text="2026-12-29 a.txt"), "the ghost")


@app_step("two selected files")
def o4g(context):
    U.files(context, "a.jpg", "b.jpg")
    x = own(context, "rename")
    x.select("left", "a.jpg", "b.jpg")


@app_step("the user types a pattern without `{{n}}`, such as `Trip`")
def o4w(context):
    U.keep(context)
    run_own(context, "rename", T("own.rename.title"), ("a.jpg", "b.jpg"))
    type_pattern(context, "Trip")
    U.wait_ghosts(context.ui)


@app_step("the ghost files mark the clash, and it waits for a choice")
def o4t(context):
    x = context.ui
    eventually(lambda: x.all(text=T("ghost.choose.one")) or x.all(text="already exist"), "a clash waits")
    U.nothing_changed(context)


@app_step("Rename by Pattern is picked")
def o5g(context):
    U.files(context, "a.jpg")
    own(context, "rename")
    U.keep(context)
    run_own(context, "rename", T("own.rename.title"), ("a.jpg",))
    context.ui.get(ident="bar.input")


@app_step("the user types a pattern with `/`")
def o5w(context):
    type_pattern(context, "x/y")


@app_step("a notice says why it cannot, and nothing changes")
def o5t(context):
    """US-52 AC5 (pattern) and AC8 (PDF)."""
    x = context.ui
    U.notice(x, context.reason if hasattr(context, "reason") else T("own.rename.slash"))
    U.no_ghosts(x)
    U.nothing_changed(context)
    assert not x.seen("pluginFault"), x.seen("pluginFault")


@app_step("PDF Merge and Split is on, and two PDFs of 2 and 3 pages are selected")
def o6g(context):
    x = context.ui
    U.pdf(x.path("home/w/one.pdf"), [101, 102])
    U.pdf(x.path("home/w/two.pdf"), [201, 202, 203])
    own(context, "pdf")
    x.select("left", "one.pdf", "two.pdf")


@app_step("the user picks Merge PDFs, and presses Enter")
def o6w(context):
    x = context.ui
    run_own(context, "pdf", T("own.pdf.merge"), ("one.pdf", "two.pdf"))
    U.wait_ghosts(x)
    merged = T("own.pdf.merged") + ".pdf"
    context.ghost = bool(x.all(ident=f"left:ghost:{merged}"))
    context.early = x.path(f"home/w/{merged}").exists()
    x.key("return")


@app_step("a ghost file `Merged.pdf` stands in the folder of the active pane, and after Enter it has 5 pages in the order of the list")
def o6t(context):
    x = context.ui
    assert context.ghost and not context.early, (context.ghost, context.early)
    path = x.path("home/w/Merged.pdf")
    eventually(path.is_file, "Merged.pdf is placed", 10)
    assert U.pdf_widths(path) == [101, 102, 201, 202, 203], U.pdf_widths(path)


@app_step("one PDF of 3 pages is selected")
def o7g(context):
    x = context.ui
    U.pdf(x.path("home/w/three.pdf"), [201, 202, 203])
    own(context, "pdf")
    x.select("left", "three.pdf")


@app_step("the user picks Split PDF into Pages, presses Enter and then Cmd-Z")
def o7w(context):
    x = context.ui
    run_own(context, "pdf", T("own.pdf.split"), ("three.pdf",))
    U.wait_ghosts(x)
    x.key("return")
    eventually(lambda: len(names_in(context)) == 4, f"three files appear: {names_in(context)}", 10)
    context.made = [n for n in names_in(context) if n != "three.pdf"]
    context.pages = [U.pdf_widths(x.path(f"home/w/{n}")) for n in context.made]
    time.sleep(1.0)
    x.key("cmd+z")


@app_step("three files with its name and the numbers 1 to 3 appear, and Cmd-Z moves them to the Trash")
def o7t(context):
    x = context.ui
    for i, n in enumerate(context.made, 1):
        assert "three" in n and str(i) in n, context.made
    assert context.pages == [[201], [202], [203]], context.pages
    wait_names(context, ["three.pdf"])
    trash = x.path(".werf-test-trash")
    eventually(lambda: all(list(trash.rglob(n)) for n in context.made), "they are in the Trash")


@app_step("a protected or damaged PDF is selected")
def o8g(context):
    x = context.ui
    x.write("home/w/bad.pdf", "%PDF-1.4\nthis is not a PDF\n")
    own(context, "pdf")
    x.select("left", "bad.pdf")
    context.reason = T("own.pdf.locked", name="bad.pdf")


@app_step("the user picks Merge PDFs")
def o8w(context):
    U.keep(context)
    run_own(context, "pdf", T("own.pdf.merge"), ("bad.pdf",))


def note_text(kind, date):
    return f"---\ntype: {kind}\ndate: {date}\n---\n\n# note\n"


NOTES = {"b.md": ("meeting", "2026-03-05"), "a.md": ("idea", "2026-07-01"), "c.md": ("log", "2025-12-31")}


@app_step("Note Facts is on, and a folder of Markdown notes with `type` and `date` in their front matter")
def o9g(context):
    for n, (kind, date) in NOTES.items():
        context.ui.write(f"home/w/{n}", note_text(kind, date))
    own(context, "notes")


def note_columns(context):
    x = context.ui
    pid, manifest = context.own["notes"]
    ids = {k["title"]: f"plugin:{pid}.{k['name']}" for k in manifest["kinds"] if k["kind"] == "column"}
    context.cols = ids
    x.key("cmd+\\")   # one pane: a table does not make the cells of a column that is out of view
    x.wait_state(lambda s: not s["panes"]["right"].get("shown"), "the second pane is hidden")
    for title in (T("own.notes.type"), T("own.notes.date")):
        U.switch_column(x, title, ids[title])
    return ids


def wait_cell(x, name, ident, want, timeout=8):
    try:
        eventually(lambda: want in U.cell(x, name, ident), f"the cell of {name} is {want!r}", timeout)
    except AssertionError as e:
        lines = [l for l in x.seen() if str(l.get("seen", "")).startswith("plugin")]
        raise AssertionError(f"{e}; the cell holds {U.cell(x, name, ident)!r}; the plugin: {lines[-8:]}")


@app_step("the user switches on the columns Type and Date and clicks the header Date")
def o9w(context):
    x = context.ui
    ids = note_columns(context)
    x.click(x.get(ident="left:column:" + ids[T("own.notes.date")]))


@app_step("each note shows its type and date, and the list is sorted by that date")
def o9t(context):
    x = context.ui
    type_id, date_id = context.cols[T("own.notes.type")], context.cols[T("own.notes.date")]
    for n, (kind, date) in NOTES.items():
        wait_cell(x, n, type_id, kind)
        eventually(lambda: date[:4] in U.cell(x, n, date_id), f"the date of {n}: {U.cell(x, n, date_id)!r}")
    order = sorted(NOTES, key=lambda n: NOTES[n][1])
    x.wait_rows("left", lambda r: r in (order, order[::-1]), "the list is sorted by the date")


@app_step("a note without front matter, and a text file")
def o10g(context):
    context.ui.write("home/w/plain.md", "# no front matter\n")
    context.ui.write("home/w/a.txt", "text\n")
    context.ui.write("home/w/with.md", note_text("meeting", "2026-03-05"))
    own(context, "notes")


@app_step("the columns Type and Date are on")
def o10w(context):
    note_columns(context)


@app_step("both have empty cells")
def o10t(context):
    x = context.ui
    wait_cell(x, "with.md", context.cols[T("own.notes.type")], "meeting")
    time.sleep(1.0)
    for n in ("plain.md", "a.txt"):
        for ident in context.cols.values():
            assert U.cell(x, n, ident) in ("", "–", "-"), f"{n}: {U.cell(x, n, ident)!r}"


@app_step("a folder of 1,000 notes with 30 rows in view")
def o11g(context):
    base = context.ui.path("home/w")
    base.mkdir(parents=True, exist_ok=True)
    for i in range(1000):
        (base / f"n{i:04d}.md").write_text(note_text("meeting", "2026-03-05"))
    own(context, "notes")


@app_step("the columns of Note Facts are on")
def o11w(context):
    note_columns(context)


@app_step("Note Facts can read those 30 notes and no others")
def o11t(context):
    """What the plugin can read is what the profile of its start names; the items of a call are the rows in view."""
    x = context.ui
    pid = context.own["notes"][0]
    wait_cell(x, "n0000.md", context.cols[T("own.notes.type")], "meeting", 10)
    time.sleep(2.0)
    some, full = U.visible_rows(x)
    for call in U.calls(x, pid):
        assert len(full) <= call["items"] <= len(some) + 1, f"asked for {call['items']}; in view {len(full)} to {len(some)}"
    assert U.calls(x, pid), "no call"
    assert all(s.get("sandboxed") and s.get("level") == "contained" for s in U.started(x, pid)), U.started(x, pid)
