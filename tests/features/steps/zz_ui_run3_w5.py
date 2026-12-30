"""US-21 (the changes view and putting back) and the accessibility scenarios of the new main views of phase 2."""
import json
import os
import re
import time
from pathlib import Path

import macax
import ui3
import werf
from standin import StandIn
from ui import NOW, T, eventually, fixed
from uisteps import app_step, settings_window

GB = 1_000_000_000
BIG = 99_000_000


# ---------------------------------------------------------------- helpers
def standin(context, **setup):
    if getattr(context, "si", None) is None:
        context.si = StandIn(context.ui)
        context.si.setup(name="boat-shed", **setup)
    return context.si


def folder_a(x):
    p = x.path("home/Documents/A")
    p.mkdir(parents=True, exist_ok=True)
    return p


def tab_session(context, folder=None):
    """A Claude tab of Werf in `folder`, with the stand-in in it."""
    x = context.ui
    folder = folder or folder_a(x)
    si = standin(context)
    x.show(left=folder)
    ui3.new_claude(x)
    context.folder = folder
    context.s = si.attach()
    ui3.wait_session(x, "boat-shed", 10)
    return context.s


def outside_session(context, folder=None):
    """A stand-in outside Werf; its hooks reach the running app."""
    x = context.ui
    folder = folder or folder_a(x)
    si = standin(context)
    x.start()
    context.folder = folder
    context.s = si.start("boat-shed", folder, app="Warp")
    eventually(lambda: context.s.results("SessionStart") or
               [r for r in context.s.results("hook") if r.get("event") == "SessionStart"],
               "the SessionStart report is sent", 15)
    return context.s


def tool(s, name, timeout=60, **fields):
    """A tool use; returns (its pre and post hook results, the exit code of the command)."""
    done = s.tool(name, timeout=timeout, **fields)
    hooks = [r for r in s.results("hook") if r.get("id") == done["id"]]
    assert len(hooks) == 2 and all(h.get("code") == 0 for h in hooks), f"hooks of {name}: {hooks}"
    assert done.get("exit") in (None, 0), f"the command failed: {done}"
    return hooks


def edit(s, path, content):
    return tool(s, "Edit", file_path=str(path), content=content)


def make(s, path, content):
    return tool(s, "Write", file_path=str(path), content=content)


def bash(s, command):
    return tool(s, "Bash", command=command, run=True)


def file_with(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")
    return path


def read(path):
    try:
        return path.read_text(encoding="utf-8")
    except FileNotFoundError:
        return None


def wait_content(path, content, timeout=10):
    eventually(lambda: read(path) == content, f"{path.name} holds {content!r} (now {read(path)!r})", timeout)


def in_trash(x, content):
    top = x.path(werf.TRASH)
    for p in top.rglob("*") if top.exists() else []:
        if p.is_file() and read(p) == content:
            return p
    return None


def open_changes(x):
    x.menu("cmd.changes")
    eventually(lambda: x.all(prefix="chg."), "the changes view is open", 8)


def row(x, name, timeout=8):
    try:
        return x.get(ident=f"chg.row:{name}", timeout=timeout)
    except AssertionError as e:
        raise AssertionError(f"{e}; on screen: {x.screen()[:120]}")


def row_text(x, name):
    return " ".join(x.texts_of(row(x, name)))


def put_back_item(x, name):
    node = row(x, name)
    if not x.all(ident=f"chg.row:{name}:putBack"):
        x.click(node, fx=0.2)
    x.click(x.get(ident=f"chg.row:{name}:putBack"))


def put_everything(x):
    x.click(x.get(ident="chg.all"))


def run_ghosts(x):
    x.get(ident="ghost.go", timeout=10)
    time.sleep(0.7)
    x.key("return")


def versions(x):
    """The files under versions/ in the state folder, without the list of changes."""
    top = x.path("state/versions")
    out = []
    for folder, _, names in os.walk(top):
        out += [Path(folder) / n for n in names if n != "changes.jsonl"]
    return out


def head(path, n=64):
    try:
        with open(path, "rb") as fh:
            return fh.read(n)
    except OSError:
        return b""


def has_version(x, marker):
    return [p for p in versions(x) if head(p).startswith(marker.encode())]


def wait_version(x, marker):
    return eventually(lambda: has_version(x, marker), f"an earlier version with {marker!r} is kept", 10)


def run_plan(context, steps):
    """A plan of the session, looked at and accepted with the user's own Enter."""
    x, s = context.ui, context.s
    s.mcp("show_plan", wait=False, title="Tidy", steps=steps)
    ui3.answer_notice(x, "plan.look")
    run_ghosts(x)
    for st in steps:
        source = Path(st["from"])
        eventually(lambda: not source.exists(), f"the plan took {source.name} away", 10)


def quiet_line(x):
    def find():
        nodes = x.all(ident="lower:left:quiet") or x.all(ident="lower:right:quiet")
        return " ".join(t for n in nodes for t in x.texts_of(n))
    try:
        return eventually(find, "a quiet line in the lower area", 8)
    except AssertionError as e:
        raise AssertionError(f"{e}; on screen: {x.screen()[:120]}")


# ---------------------------------------------------------------- AC1, AC4
@app_step("a session changed 1 text file and made 1 with its own file editing, and moved 1 with a plan in Werf")
def g_three(context):
    x = context.ui
    a = folder_a(x)
    file_with(a / "text.txt", "old text\n")
    file_with(a / "move.txt", "the moved one\n")
    x.mkdir("home/Documents/B")
    s = tab_session(context)
    edit(s, a / "text.txt", "new text\n")
    make(s, a / "made.txt", "made by the session\n")
    run_plan(context, [{"kind": "move", "from": str(a / "move.txt"), "to": str(x.path("home/Documents/B/move.txt"))}])


@app_step("a session changed 1 file and made 1 with its own file editing, and moved 1 with a plan in Werf")
def g_three_again(context):
    g_three(context)


@app_step("the user opens the changes of that session")
def w_open(context):
    open_changes(context.ui)


@app_step("the 3 items are listed, each with what happened to it")
def t_three(context):
    x = context.ui
    for name, what in (("text.txt", T("chg.kind.changed")), ("made.txt", T("chg.kind.made")),
                       ("move.txt", fixed("chg.kind.moved"))):
        eventually(lambda: what in row_text(x, name), f"{name} says {what!r}: {row_text(x, name)!r}", 8)


@app_step('the user picks "Put everything back" and presses Enter')
def w_all_enter(context):
    x = context.ui
    open_changes(x)
    put_everything(x)
    context.ghosts = True
    if getattr(context, "no_trash", False):
        # Without a Trash the plan may hold nothing to run: Enter when there are ghost files.
        try:
            x.get(ident="ghost.go", timeout=5)
        except AssertionError:
            context.ghosts = False
            return
    run_ghosts(x)


@app_step("the changed file has its old content, and the moved file is in its old folder")
def t_old(context):
    x, a = context.ui, context.folder
    wait_content(a / "text.txt", "old text\n")
    wait_content(a / "move.txt", "the moved one\n")
    assert not x.path("home/Documents/B/move.txt").exists(), "the moved file is still in the new folder too"


@app_step("the new file and the version that was replaced are in the Trash")
def t_trash(context):
    x, a = context.ui, context.folder
    eventually(lambda: not (a / "made.txt").exists(), "the new file left its folder", 8)
    assert in_trash(x, "made by the session\n"), "the new file is not in the Trash"
    assert in_trash(x, "new text\n"), "the replaced version is not in the Trash"


# ---------------------------------------------------------------- AC2
@app_step("a session changed 2 lines of a text file")
def g_two_lines(context):
    a = folder_a(context.ui)
    file_with(a / "lines.txt", "first\nalpha before\nmiddle\nbravo before\nlast\n")
    s = tab_session(context)
    edit(s, a / "lines.txt", "first\nalpha after\nmiddle\nbravo after\nlast\n")


@app_step("the user picks that file in the changes view")
def w_pick_file(context):
    x = context.ui
    open_changes(x)
    x.click(row(x, "lines.txt"), fx=0.2)


@app_step("the old and the new lines are shown")
def t_lines(context):
    x = context.ui
    for ident, words in (("chg.before", ("alpha before", "bravo before")), ("chg.now", ("alpha after", "bravo after"))):
        def check():
            text = " ".join(t for n in x.all(ident=ident) for t in x.texts_of(n))
            return all(w in text for w in words)
        try:
            eventually(check, f"{ident} shows {words}", 8)
        except AssertionError as e:
            raise AssertionError(f"{e}; on screen: {x.screen()[:150]}")


# ---------------------------------------------------------------- AC3, AC5, AC11
def changed_one(context):
    a = folder_a(context.ui)
    file_with(a / "text.txt", "old text\n")
    s = tab_session(context)
    edit(s, a / "text.txt", "new text\n")
    wait_content(a / "text.txt", "new text\n")


@app_step("a session changed a file")
def g_changed(context):
    changed_one(context)


@app_step('the user picks "Put back" for it')
def w_put_back_it(context):
    open_changes(context.ui)
    put_back_item(context.ui, "text.txt")


@app_step("ghost files show what will change")
def t_ghosts(context):
    x = context.ui
    x.get(ident="ghost.go", timeout=10)
    eventually(lambda: [n for side in ("left", "right") for n in x.all(prefix=f"{side}:ghost:")
                        if "text.txt" in n.ident], "a ghost file of text.txt is shown", 8)
    assert read(context.folder / "text.txt") == "new text\n", "the file changed before Enter"


@app_step("after Enter the file has its old content")
def t_after_enter(context):
    run_ghosts(context.ui)
    wait_content(context.folder / "text.txt", "old text\n")


@app_step("a session deleted a file in its folder with the command `rm`")
def g_rm(context):
    a = folder_a(context.ui)
    file_with(a / "gone.txt", "do not lose me\n")
    s = tab_session(context)
    bash(s, "rm gone.txt")
    assert not (a / "gone.txt").exists()


@app_step("the user puts it back")
def w_put_it_back(context):
    x = context.ui
    open_changes(x)
    put_back_item(x, "gone.txt")
    run_ghosts(x)


@app_step("the file is there again with its content")
def t_there_again(context):
    wait_content(context.folder / "gone.txt", "do not lose me\n")


@app_step("a change was put back")
def g_put_back(context):
    x = context.ui
    changed_one(context)
    open_changes(x)
    put_back_item(x, "text.txt")
    run_ghosts(x)
    wait_content(context.folder / "text.txt", "old text\n")
    time.sleep(1)


@app_step("the file is as the session had left it")
def t_as_left(context):
    wait_content(context.folder / "text.txt", "new text\n")


# ---------------------------------------------------------------- AC6
@app_step("a session deleted a file with a command")
def g_deleted(context):
    g_rm(context)


@app_step('the file has the words "probably this session"')
def t_probably(context):
    x = context.ui
    eventually(lambda: T("chg.probably") in row_text(x, "gone.txt"),
               f"the row says {T('chg.probably')!r}: {row_text(x, 'gone.txt')!r}", 8)


# ---------------------------------------------------------------- AC7, AC16
@app_step("a session starts in the home folder")
def g_home(context):
    tab_session(context, context.ui.path("home"))


@app_step("the user looks at Werf")
def w_looks(context):
    context.ui.alive()


def check_quiet(context, why):
    x = context.ui
    want = (fixed("low.noKeep").rstrip(":"), T(why))
    eventually(lambda: all(w in quiet_line(x) for w in want),
               f"the quiet line says {want}: {quiet_line(x)!r}", 8)


@app_step("a quiet line says that files deleted by a command cannot be brought back there")
def t_quiet_home(context):
    check_quiet(context, "low.why.home")


@app_step("the setting for the copy before a command is off")
def g_keep_off(context):
    x = context.ui
    data = {"format": "werf.settings", "version": 1,
            "entries": [{"id": "keepCopy", "changed": NOW, "value": False}]}
    x.mkdir("config")
    x.write("config/settings.json", json.dumps(data))


@app_step("a session starts in a folder")
def w_starts(context):
    tab_session(context)


@app_step("a quiet line says that files deleted by a command cannot be brought back")
def t_quiet_off(context):
    check_quiet(context, "low.why.off")


# ---------------------------------------------------------------- AC8
@app_step("a session changed a file, and after that the user changed it too")
def g_both(context):
    changed_one(context)
    time.sleep(1.1)
    file_with(context.folder / "text.txt", "text of the user\n")


@app_step('the user picks "Put back"')
def w_put_back(context):
    open_changes(context.ui)
    put_back_item(context.ui, "text.txt")


@app_step('both versions are shown with two choices, "Keep mine" and "Put the old one back", '
          'and nothing changes before the user picks one')
def t_both(context):
    x = context.ui
    x.get(ident="chg.row:text.txt:mine")
    x.get(ident="chg.row:text.txt:old")
    x.says(T("chg.both", name="text.txt", session="boat-shed"))
    for label in ("chg.mine", "chg.old"):
        x.says(T(label))
    x.says("text of the user")
    x.says("old text")
    time.sleep(2)
    assert read(context.folder / "text.txt") == "text of the user\n", "the file changed before a choice"


# ---------------------------------------------------------------- AC9, AC10
def big_change(context, s, name="big.txt", size=150_000_000):
    p = context.folder / name
    with open(p, "wb") as fh:
        fh.write(b"big old\n")
        fh.truncate(size)
    edit(s, p, "small now\n")


@app_step("a session changed a file of 150 MB")
def g_big(context):
    s = tab_session(context)
    big_change(context, s)


@app_step("the file is listed, and it says that there is no earlier version and why")
def t_no_version(context):
    x = context.ui
    want = fixed("chg.noVersion.size")
    eventually(lambda: want in row_text(x, "big.txt") and re.search(r"\b100([.,]0)? MB\b", row_text(x, "big.txt")),
               f"the row says {want!r} and 100 MB: {row_text(x, 'big.txt')!r}", 8)
    x.click(x.get(ident="chg.row:big.txt"))
    time.sleep(0.5)
    assert not x.all(ident="chg.row:big.txt:putBack"), "Put Back is offered without an earlier version"


@app_step("1 of 3 changes cannot be put back")
def g_one_of_three(context):
    a = folder_a(context.ui)
    file_with(a / "one.txt", "one old\n")
    file_with(a / "two.txt", "two old\n")
    s = tab_session(context)
    edit(s, a / "one.txt", "one new\n")
    edit(s, a / "two.txt", "two new\n")
    big_change(context, s)


@app_step('the user picks "Put everything back"')
def w_all(context):
    x = context.ui
    open_changes(x)
    for n in ("one.txt", "two.txt", "big.txt"):
        row(x, n)
    put_everything(x)


@app_step("Werf names that item before the user presses Enter")
def t_named(context):
    x = context.ui
    x.get(ident="ghost.go", timeout=10)
    x.says(T("chg.cannot", n=1, m=3))
    # the name outside the rows and columns of the panes, which list every file anyway
    def named():
        # the panes and the rows of the changes view list every file anyway
        lists = [n for side in ("left", "right") for n in x.all(ident=f"{side}:list")]
        rows = [n for n in x.all(prefix="chg.row:") if n.ident.count(":") == 1]
        inside = [t for n in lists + rows for t in x.texts_of(n)]
        return sum("big.txt" in t for t in x.screen()) > sum("big.txt" in t for t in inside)
    try:
        eventually(named, "Werf names big.txt", 6)
    except AssertionError as e:
        raise AssertionError(f"{e}; on screen: {x.screen()[:150]}")
    assert read(context.folder / "one.txt") == "one new\n", "a file changed before Enter"


# ---------------------------------------------------------------- AC12, AC22
def old_change(context):
    x = context.ui
    a = folder_a(x)
    file_with(a / "text.txt", "old text of long ago\n")
    x.clock()
    s = outside_session(context)
    edit(s, a / "text.txt", "new text\n")
    wait_version(x, "old text of long ago")


def check_gone(context, timeout):
    x = context.ui
    eventually(lambda: not has_version(x, "old text of long ago"), "the earlier version is removed", timeout)
    listed = x.all(ident="menu:cmd.changes", menus=True) or \
        x.all(text=T("cmd.changes"), role="AXMenuItem", exact=True, menus=True)
    assert listed, "the menu has no command for the changes"
    if macax.enabled(listed[0].el):
        x.menu("cmd.changes")
        x.says(T("chg.empty", days=7))
        assert not x.all(ident="chg.row:text.txt"), "the change is still listed"


@app_step("a session changed a file 8 days ago")
def g_8_days(context):
    x = context.ui
    old_change(context)
    x.quit()
    x.clock(8 * 86400)


@app_step("that change and its earlier version are gone")
def t_gone(context):
    check_gone(context, 10)


@app_step("a session changed a file, and the Mac then sleeps for 8 days")
def g_sleeps(context):
    x = context.ui
    old_change(context)
    x.send("sleep")
    x.clock(8 * 86400)


@app_step("the Mac wakes with Werf still open")
def w_wakes(context):
    context.ui.send("wake")


@app_step("within 1 hour the change and its earlier version are gone")
def t_within_hour(context):
    # 5.9: `wake` runs the hourly check within 1 second
    context.ui.clock(3600)
    check_gone(context, 10)


# ---------------------------------------------------------------- AC13
def big_file(a, i):
    p = a / f"f{i:02d}.bin"
    with open(p, "wb") as fh:
        fh.write(f"MARK{i:02d}\n".encode())
        fh.truncate(BIG)
    return p


def version_bytes(x):
    total = 0
    for p in versions(x):
        try:
            total += p.stat().st_size
        except OSError:
            pass
    return total


@app_step("the earlier versions take almost 1 GB")
def g_almost(context):
    x = context.ui
    a = folder_a(x)
    files = [big_file(a, i) for i in range(10)]
    x.clock()
    s = tab_session(context)
    for i, p in enumerate(files):
        x.clock(60)
        edit(s, p, "small\n")
        wait_version(x, f"MARK{i:02d}")
    kept = [i for i in range(10) if has_version(x, f"MARK{i:02d}")]
    assert kept == list(range(10)), f"kept before the limit: {kept}"


@app_step("a session changes another file that brings them above it")
def w_above(context):
    x = context.ui
    p = big_file(context.folder, 10)
    x.clock(60)
    edit(context.s, p, "small\n")


@app_step("the oldest versions are removed first, and the total is at most 1 GB")
def t_oldest(context):
    x = context.ui
    eventually(lambda: not has_version(x, "MARK00") and version_bytes(x) <= GB,
               f"the oldest is removed and the total is at most 1 GB (now {version_bytes(x)})", 20)
    kept = [i for i in range(11) if has_version(x, f"MARK{i:02d}")]
    assert kept and kept == list(range(kept[0], 11)), f"not the oldest first, kept: {kept}"
    assert len(kept) >= 9, f"more was removed than needed, kept: {kept}"


# ---------------------------------------------------------------- AC14, AC21
@app_step("a session changed a file, so there is an earlier version")
def g_version(context):
    x = context.ui
    changed_one(context)
    wait_version(x, "old text")


@app_step('the user removes the file with "Delete now"')
def w_delete_now(context):
    x = context.ui
    x.select("left", "text.txt")
    x.key("cmd+alt+delete")
    x.press(x.get(ident="delete.go"))
    eventually(lambda: not (context.folder / "text.txt").exists(), "the file is deleted", 8)


@app_step("the earlier version is gone as well")
def t_version_gone(context):
    x = context.ui
    eventually(lambda: not has_version(x, "old text"), "the earlier version is removed", 10)


@app_step("a session's plan put a file in the Trash after it had changed that file")
def g_plan_trash(context):
    x = context.ui
    changed_one(context)
    wait_version(x, "old text")
    run_plan(context, [{"kind": "trash", "from": str(context.folder / "text.txt")}])
    assert in_trash(x, "new text\n"), "the file is not in the Trash"


@app_step("the user empties the Trash in Werf")
def w_empty(context):
    x = context.ui
    time.sleep(1)
    assert has_version(x, "old text"), "the earlier version was already gone before the Trash was emptied"
    x.menu("cmd.emptyTrash")
    x.press(x.get(ident="empty.go"))
    eventually(lambda: not in_trash(x, "new text\n"), "the Trash is emptied", 10)


@app_step("the earlier version of that file is gone as well")
def t_version_gone_trash(context):
    t_version_gone(context)


# ---------------------------------------------------------------- AC15
@app_step("a plan of a session ran in Werf, and Werf was restarted after it")
def g_restart(context):
    x = context.ui
    a = folder_a(x)
    file_with(a / "p1.txt", "one\n")
    file_with(a / "p2.txt", "two\n")
    x.mkdir("home/Documents/B", "home/Documents/C")
    tab_session(context)
    run_plan(context, [{"kind": "move", "from": str(a / "p1.txt"), "to": str(x.path("home/Documents/B/p1.txt"))},
                       {"kind": "move", "from": str(a / "p2.txt"), "to": str(x.path("home/Documents/C/p2.txt"))}])
    time.sleep(1)
    x.restart()


@app_step("the user puts its changes back")
def w_back_after_restart(context):
    x = context.ui
    open_changes(x)
    row(x, "p1.txt")
    put_everything(x)
    run_ghosts(x)


@app_step("the items are in their old folders")
def t_old_folders(context):
    x, a = context.ui, context.folder
    wait_content(a / "p1.txt", "one\n")
    wait_content(a / "p2.txt", "two\n")
    assert not x.path("home/Documents/B/p1.txt").exists() and not x.path("home/Documents/C/p2.txt").exists()


# ---------------------------------------------------------------- AC17
@app_step("a command runs while the user makes a file in the same folder")
def g_meanwhile(context):
    a = folder_a(context.ui)
    file_with(a / "gone.txt", "removed by the command\n")
    s = tab_session(context)
    tag = s.tool("Bash", wait=False, command="sleep 4; rm gone.txt", run=True)
    time.sleep(2)
    assert (a / "gone.txt").exists(), "the command ended too early"
    file_with(a / "mine.txt", "made by the user\n")
    eventually(lambda: [r for r in s.results("tool_done") if r.get("id") == tag], "the command ends", 30)


@app_step('the file has the words "probably this session", so the user can leave it out')
def t_probably_mine(context):
    x = context.ui
    eventually(lambda: T("chg.probably") in row_text(x, "mine.txt"),
               f"the row says {T('chg.probably')!r}: {row_text(x, 'mine.txt')!r}", 8)
    assert (context.folder / "mine.txt").exists()


# ---------------------------------------------------------------- AC19
@app_step("a session moved a file in its folder with the command `mv`")
def g_mv(context):
    a = folder_a(context.ui)
    file_with(a / "before.txt", "moved by mv\n")
    s = tab_session(context)
    bash(s, "mv before.txt after.txt")


@app_step("the file is at its old place with its content, and what stood at the new place is in the Trash")
def t_mv(context):
    x, a = context.ui, context.folder
    wait_content(a / "before.txt", "moved by mv\n")
    eventually(lambda: not (a / "after.txt").exists(), "nothing stands at the new place", 8)
    trashed = x.path(f"{werf.TRASH}/after.txt")
    eventually(lambda: read(trashed) == "moved by mv\n", "what stood at the new place is in the Trash", 8)


# ---------------------------------------------------------------- AC20
@app_step("a session changed 1 file and made 1 on a disk without a Trash")
def g_no_trash(context):
    x = context.ui
    standin(context)
    x.disk("usb", trash=False)
    folder = x.path("usb/proj")
    file_with(folder / "kept.txt", "old on usb\n")
    s = tab_session(context, folder)
    edit(s, folder / "kept.txt", "new on usb\n")
    make(s, folder / "fresh.txt", "made on usb\n")
    context.no_trash = True


@app_step("both files are unchanged, and Werf lists them with the reason")
def t_no_trash(context):
    x, a = context.ui, context.folder
    time.sleep(2)
    assert read(a / "kept.txt") == "new on usb\n", f"the changed file: {read(a / 'kept.txt')!r}"
    assert read(a / "fresh.txt") == "made on usb\n", f"the new file: {read(a / 'fresh.txt')!r}"

    def listed():
        inside = [t for side in ("left", "right") for n in x.all(ident=f"{side}:list") for t in x.texts_of(n)]
        rest = list(x.screen())
        for t in inside:
            if t in rest:
                rest.remove(t)
        blob = " | ".join(rest)
        return "kept.txt" in blob and "fresh.txt" in blob and "has no Trash" in blob
    try:
        eventually(listed, "Werf lists both files with the reason (no Trash)", 8)
    except AssertionError as e:
        raise AssertionError(f"{e}; ghost files offered: {context.ghosts}; on screen: {x.screen()[:200]}")


# ---------------------------------------------------------------- AC23
@app_step("a session in a folder of 20,000 items")
def g_20000(context):
    x = context.ui
    big = x.path("home/Documents/Big")
    big.mkdir(parents=True)
    for i in range(20_000):
        os.close(os.open(big / f"i{i:05d}", os.O_CREAT | os.O_WRONLY, 0o644))
    outside_session(context, big)


@app_step("the session runs 20 commands one after another")
def w_20(context):
    context.added = []
    for i in range(20):
        hooks = bash(context.s, f"echo {i} >> i00000")
        context.added.append(sum(h["ms"] for h in hooks))


@app_step("Werf adds at most 1 second to 19 of them, and never more than 2 seconds")
def t_20(context):
    x, added = context.ui, context.added
    print(f"added ms per command: {added}")
    assert sum(ms > 1000 for ms in added) <= 1 and max(added) <= 2000, f"added ms per command: {added}"
    # the time counts only when Werf did keep something of these commands
    eventually(lambda: versions(x), "Werf kept an earlier version of the changed file", 10)


# US-21/AC24 to AC26 (run 6h, D47): of a large folder only the repository that a command works in is copied.
def large_folder(x):
    big = x.path("home/Documents/Big")
    for repo in ("one", "two"):
        file_with(big / repo / ".git/HEAD", "ref")
        file_with(big / repo / f"{repo}.txt", f"text of {repo}")
    file_with(big / "loose.txt", "loose")
    for i in range(20_100):
        if i % 300 == 0:
            (big / f"d{i // 300:03d}").mkdir()
        os.close(os.open(big / f"d{i // 300:03d}/i{i:05d}", os.O_CREAT | os.O_WRONLY, 0o644))
    return big


@app_step("a session in a folder of more than 20,000 items with 2 Git repositories in it")
def g_21_24(context):
    context.big = large_folder(context.ui)
    outside_session(context, context.big)


@app_step("the session goes to one of them with `cd` and deletes a file there, in one command")
def w_21_24(context):
    bash(context.s, "cd two && rm two.txt")
    assert read(context.big / "two/two.txt") is None


@app_step('the file is listed once, and "Put back" brings it back with its content')
def t_21_24(context):
    x = context.ui
    open_changes(x)
    row(x, "two.txt")
    rows = [n for n in x.all(prefix="chg.row:two.txt") if n.ident.count(":") == 1]
    assert len(rows) == 1, rows
    put_back_item(x, "two.txt")
    run_ghosts(x)
    eventually(lambda: read(context.big / "two/two.txt") == "text of two", "the file is back", 8)


@app_step("a command of the session deletes a file outside the repository that it works in")
def w_21_25(context):
    bash(context.s, "cd one && rm ../loose.txt")
    assert read(context.big / "loose.txt") is None


@app_step("the file is listed, and it says that there is no earlier version")
def t_21_25(context):
    x = context.ui
    open_changes(x)
    x.click(row(x, "loose.txt"), fx=0.2)
    x.says(T("chg.noVersion.none"))
    assert not x.all(ident="chg.row:loose.txt:putBack")


@app_step("a folder of more than 20,000 items that is not a Git repository")
def g_21_26(context):
    context.big = large_folder(context.ui)
    standin(context)


@app_step("a session starts in it")
def w_21_26(context):
    x = context.ui
    x.show(left=context.big)
    ui3.new_claude(x)
    context.s = context.si.attach()


@app_step("a quiet line says that what a command deletes can be brought back only inside the Git repository that it works in")
def t_21_26(context):
    context.ui.says(T("low.keepsRepository"), 10)


# ---------------------------------------------------------------- accessibility, phase 2
@app_step('the phase 2 view "{name}" is open')
def a11y_phase2(context, name):
    x = context.ui
    a = folder_a(x)
    file_with(a / "a.txt", "old a\n")
    file_with(a / "b.txt", "old b\n")
    if name == "boat panel":
        x.show(left=a)
        x.select("left", "a.txt", "b.txt")
        x.menu("cmd.putOnBoat")
        ui3.wait_boat(x, lambda b: len(b["items"]) == 2, "2 items are on the boat")
        ui3.open_boat_panel(x)
        x.get(ident="boat.item:a.txt")
    else:
        s = tab_session(context)
        if name == "lower area with a terminal tab and a Claude tab":
            if not ui3.tab_count(x, "terminal"):
                ui3.new_terminal(x)
            x.get(ident="lower:left:tab:2")
        elif name == "session list":
            x.get(ident="sidebar:sessions:1")
        elif name == "changes":
            edit(s, a / "a.txt", "new a\n")
            open_changes(x)
            row(x, "a.txt")
            x.click(row(x, "a.txt"), fx=0.2)
        elif name == "settings Terminal and Claude":
            settings_window(x, "set.tab.claude")
            x.says(T("set.keepCopy"))
        elif name == "plan notice":
            s.mcp("show_plan", wait=False, title="Tidy",
                  steps=[{"kind": "trash", "from": str(a / "b.txt")}])
            ui3.wait_notice(x, key="plan.look")
        else:
            raise AssertionError(f"no view {name!r}")
    time.sleep(0.5)
