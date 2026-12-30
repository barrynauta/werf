"""App steps of US-17 (Claude in a tab) and US-18 (the list of sessions), run 3."""
import datetime as dt
import os
import re
import shlex
import subprocess
import time

import macax
import ui3
from standin import StandIn
from ui import T, eventually
from uisteps import app_step, drag_row, snap, unchanged_files

ONE, TWO = "boat-shed", "deckhand"
A, B = "home/Documents/harbour", "home/Documents/lighthouse"


# ----------------------------------------------------------------- helpers
def prepare(context, **setup):
    x = context.ui
    x.write(f"{A}/map.txt", "map")
    x.write(f"{B}/log.txt", "log")
    si = StandIn(x)
    si.setup(name=ONE, **setup)
    context.si = si
    return si


def claude_tab(context):
    """Werf with folder A in the left pane and a Claude tab there."""
    x, si = context.ui, context.si
    x.show(left=x.path(A))
    ui3.new_claude(x)
    s = si.attach()
    ui3.wait_session(x, ONE, 10, state="turn")
    context.sess = s
    return s


def set_up_tab(context):
    prepare(context)
    return claude_tab(context)


def real(p):
    return os.path.realpath(str(p))


def claude_tabs(x):
    return [t for _, t in ui3.all_tabs(x) if t.get("kind") == "claude"]


def wait_until_busy(context):
    context.sess.status("busy")
    ui3.wait_session(context.ui, ONE, 10, state="working")


def set_clip(text="nothing copied yet"):
    subprocess.run(["pbcopy"], input=text.encode(), env={**os.environ, "LANG": "en_US.UTF-8"}, check=True)


def clip():
    return subprocess.run(["pbpaste"], stdout=subprocess.PIPE,
                          env={**os.environ, "LANG": "en_US.UTF-8"}).stdout.decode("utf-8")


def check_quoted(text, files):
    """The form of 6.7: each path in single quotes, joined by one space, no line end."""
    assert re.fullmatch(r"'[^']*'( '[^']*')*", text), f"not quoted paths without a line end: {text!r}"
    got = sorted(real(p) for p in shlex.split(text))
    assert got == sorted(real(f) for f in files), f"paths {got}, wanted {[real(f) for f in files]}"
    return True


def wait_clip(files):
    eventually(lambda: check_quoted(clip(), files), "the paths are copied")


def pastes(s):
    return [k["paste"] for k in s.keys() if "paste" in k]


def wait_placed(s, files):
    def go():
        p = pastes(s)
        return p and check_quoted("".join(p), files)
    eventually(go, "the paths stand at the prompt", 8)


def nothing_sent(s):
    time.sleep(1)
    bad = [k for k in s.keys() if k.get("enter") or k.get("esc")]
    assert not bad, f"something was sent: {s.keys()}"


def nothing_placed(s):
    time.sleep(1)
    bad = [k for k in s.keys() if any(f in k for f in ("paste", "text", "enter", "esc"))]
    assert not bad, f"the session got: {bad}"


def drag_to(context, names, node_ident):
    x = context.ui
    target = x.point(x.get(ident=node_ident))
    set_clip()
    drag_row(x, "left", names[0], target)


def session_row(x, name, timeout=5.0):
    def go():
        for _, text, node in ui3.session_rows(x):
            if name in text:
                return text, node
    return eventually(go, f"the session {name} is in the sidebar", timeout, 0.25)


def wait_row_state(x, name, key, timeout=5.0):
    def go():
        text = session_row(x, name, 0.1)[0]
        return text if T(key) in text else None
    return eventually(go, f"the row of {name} says {T(key)!r}", timeout, 0.2)


def drag_to_session(context, name):
    x = context.ui
    target = x.point(session_row(x, name)[1])
    set_clip()
    drag_row(x, "left", "map.txt", target)


def outside(context, name=TWO, folder=B, **config):
    """A stand-in in Warp."""
    x = context.ui
    s = context.si.start(name, x.path(folder), app="Warp", **config)
    return s


def warp_setup(context, **config):
    prepare(context)
    context.ui.show(left=context.ui.path(A))
    context.sess = outside(context, **config)
    context.session_name = TWO
    session_row(context.ui, TWO, 10)


def quiet_text(x):
    return " ".join(x.texts_of(x.get(ident="lower:left:quiet")))


def go_pane(context, folder):
    """The keyboard is in the terminal: back to the list first, then to the folder."""
    x = context.ui
    x.click_row("left", x.rows("left")[0])
    x.go("left", x.path(folder))


def stopped_tab(context):
    """A Claude tab was open when Werf was quit."""
    set_up_tab(context)
    x = context.ui
    x.key("cmd+q")
    x.ended()


def open_again(context):
    x = context.ui
    x.start()
    ui3.open_lower(x)


def continue_button(x):
    return x.get(ident="lower:left:continue", timeout=8)


def press_continue(context):
    x = context.ui
    context.tabs_before = len(claude_tabs(x))
    context.starts_before = len(context.si.starts())
    x.click(continue_button(x))


def resumed_start(context):
    return context.si.wait_start(context.starts_before + 1)[-1]


def dock_click():
    pid = int(subprocess.run(["pgrep", "-x", "Dock"], capture_output=True, text=True).stdout.split()[0])
    dock = macax.AX.AXUIElementCreateApplication(pid)
    item = eventually(lambda: [n for n in macax.nodes(dock) if any(t.startswith("Werf") for t in n.names)],
                      "Werf in the Dock")[0]
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")


# ================================================================= US-17
@app_step("a folder is open in the active pane")
def us17_1a(context):
    prepare(context)
    context.ui.show(left=context.ui.path(A))


@app_step('the user picks "New Claude tab"')
def us17_1b(context):
    context.ui.menu("cmd.newClaude")


@app_step("a tab opens in the lower area with Claude Code in that folder")
def us17_1c(context):
    x = context.ui
    eventually(lambda: ui3.lower_shown(x) and claude_tabs(x), "a Claude tab in the shown lower area", 10)
    start = context.si.wait_start(1)[0]
    assert real(start["cwd"]) == real(x.path(A)), start["cwd"]
    assert "--session-id" in start["argv"] and "--plugin-dir" in start["argv"], start["argv"]
    tab = claude_tabs(x)[0]
    assert real(tab["folder"]) == real(x.path(A)) and tab["front"], tab
    # the tab shows the name of its session (D36)
    eventually(lambda: any(ONE in " ".join(x.texts_of(n)) for n in ui3.tab_nodes(x).values()),
               f"a tab named {ONE!r}")


@app_step("Claude Code is installed, and Werf had no Claude tab")
def us17_2a(context):
    prepare(context)


@app_step("the user opens Werf and its lower area")
def us17_2b(context):
    x = context.ui
    x.start()
    ui3.open_lower(x)


@app_step("no Claude session starts")
def us17_2c(context):
    x = context.ui
    time.sleep(4)
    assert context.si.starts() == [], context.si.starts()
    assert context.si.session_files() == []
    assert not claude_tabs(x), claude_tabs(x)
    assert ui3.tab_count(x) >= 1, "the lower area has no tab at all"


@app_step("a Claude tab runs in folder A")
def us17_3a(context):
    set_up_tab(context)


@app_step("the user opens folder B in the active pane")
def us17_3b(context):
    go_pane(context, B)


@app_step("the session stays in folder A")
def us17_3c(context):
    x, s = context.ui, context.sess
    time.sleep(2)
    assert s.alive() and len(context.si.starts()) == 1, context.si.starts()
    assert real(s.session_file()["cwd"]) == real(x.path(A))
    tabs = claude_tabs(x)
    assert len(tabs) == 1 and real(tabs[0]["folder"]) == real(x.path(A)), tabs


def wait_offer(x):
    def go():
        said = quiet_text(x)
        button = " ".join(x.texts_of(x.get(ident="lower:left:quiet:button", timeout=0.1)))
        return "harbour" in said and T("low.newSession", folder="lighthouse") in button
    eventually(go, "the quiet line offers a new session in B", 8)
    assert T("low.otherFolder", folder="harbour") in quiet_text(x) or \
        re.search(r"This session works in .*harbour\.", quiet_text(x)), quiet_text(x)


@app_step("a quiet line in the tab offers to start a new session in B")
def us17_3d(context):
    wait_offer(context.ui)


@app_step("the quiet line offers a new session in folder B")
def us17_4a(context):
    set_up_tab(context)
    go_pane(context, B)
    wait_offer(context.ui)


@app_step('the user picks "New Session"')
def us17_4b(context):
    context.ui.click(context.ui.get(ident="lower:left:quiet:button"))


@app_step("a new Claude tab runs in B, and the tab in A goes on")
def us17_4c(context):
    x = context.ui
    start = context.si.wait_start(2)[1]
    assert real(start["cwd"]) == real(x.path(B)), start["cwd"]
    eventually(lambda: sorted(real(t["folder"]) for t in claude_tabs(x)) == sorted([real(x.path(A)), real(x.path(B))]),
               "a Claude tab in A and one in B")
    time.sleep(1)
    assert context.sess.alive(), "the session in A ended"


@app_step("a Claude tab waits at its prompt, and 2 files are selected")
def us17_5a(context):
    x = context.ui
    x.write(f"{A}/notes two.txt", "two")
    set_up_tab(context)
    context.names = ["map.txt", "notes two.txt"]
    x.select("left", *context.names)
    snap(context, "home/Documents")


@app_step("the user drags them onto the tab")
def us17_5b(context):
    drag_to(context, context.names, "lower:left:content")


@app_step("the 2 paths stand at the prompt, one per item")
def us17_5c(context):
    x = context.ui
    wait_placed(context.sess, [x.path(f"{A}/{n}") for n in context.names])


@app_step("nothing is sent, and the files are still in their folder")
def us17_5d(context):
    nothing_sent(context.sess)
    unchanged_files(context)


@app_step("Claude asks a question in the tab, such as for a permission")
def us17_6a(context):
    set_up_tab(context)
    context.sess.ask("Bash", {"command": "ls"})
    ui3.wait_session(context.ui, ONE, 10, state="asks")


@app_step("the user drags a file onto the tab")
def us17_6b(context):
    drag_to(context, ["map.txt"], "lower:left:content")


@app_step("the path is copied, a message says so, and the question is still open")
def us17_6c(context):
    x, s = context.ui, context.sess
    x.says(T("low.asksCopied.one", session=ONE))
    wait_clip([x.path(f"{A}/map.txt")])
    nothing_placed(s)
    assert s.session_file()["status"] == "waiting" and not s.results("answered"), s.session_file()
    ui3.wait_session(x, ONE, state="asks")


@app_step("a Claude tab was open when Werf was quit")
def us17_7a(context):
    stopped_tab(context)


@app_step("the user opens Werf again")
def us17_7b(context):
    open_again(context)


def goes_on(context, sid):
    """The one Claude tab runs again in folder A, with this conversation, and nobody pressed a button (D39)."""
    x = context.ui
    argv = context.si.wait_start(2)[-1]["argv"]
    assert "--resume" in argv and argv[argv.index("--resume") + 1] == sid, f"wanted --resume {sid}: {argv}"
    ui3.wait_session(x, ONE, 10, state="turn")
    tabs = claude_tabs(x)
    assert len(tabs) == 1 and real(tabs[0]["folder"]) == real(x.path(A)), tabs
    x.gone(ident="lower:left:continue")
    time.sleep(2)
    assert len(context.si.starts()) == 2, "it started more than once"


@app_step("the tab is there, and the same conversation goes on in it")
def us17_7c(context):
    goes_on(context, context.sess.id)


@app_step("a stopped Claude tab with a button to continue, for its session had ended before Werf was quit (US-57)")
def us17_8a(context):
    # only a session that had ended before the quit stays stopped (D39, US-57/AC3)
    set_up_tab(context)
    x = context.ui
    context.sess.close()
    continue_button(x)
    x.key("cmd+q")
    x.ended()
    open_again(context)
    button = continue_button(x)
    assert any(T("low.continue") in n for n in x.texts_of(button)), x.texts_of(button)
    x.says(T("low.ended"))
    time.sleep(2)
    assert len(context.si.starts()) == 1, "a session that had ended started by itself"


@app_step("the user presses the button")
def us17_8b(context):
    press_continue(context)


@app_step("the same conversation goes on in that tab")
def us17_8c(context):
    x = context.ui
    start = resumed_start(context)
    argv = start["argv"]
    assert "--resume" in argv and argv[argv.index("--resume") + 1] == context.sess.id, argv
    assert real(start["cwd"]) == real(x.path(A)), start["cwd"]
    tabs = eventually(lambda: [t for t in claude_tabs(x) if t.get("state") != "ended"], "the tab runs", 8)
    assert len(claude_tabs(x)) == context.tabs_before == 1, claude_tabs(x)
    assert real(tabs[0]["folder"]) == real(x.path(A))


@app_step("Claude is working in a tab")
def us17_9a(context):
    set_up_tab(context)
    wait_until_busy(context)
    # the keyboard back to the pane: in the lower area Cmd-W closes the tab, not the window (NAVIGATION 3)
    context.ui.click_row("left", "map.txt")


@app_step("the quit question names that session and its folder")
def us17_9b(context):
    x = context.ui
    x.alive()
    x.get(ident="quit.now")
    before, after = T("quit.session", session=ONE, folder="\0").split("\0")

    def named():
        return [n for n in x.screen() if n.startswith(before) and "harbour" in n]
    eventually(named, f"the question says {before!r} + the folder")


@app_step("Claude Code is not installed")
def us17_10a(context):
    x = context.ui
    x.write(f"{A}/map.txt", "map")
    x.write(f"{B}/log.txt", "log")
    si = StandIn(x)
    x.settings(programs={"terminals": ["Terminal"], "claude": None})
    context.si = si
    x.show(left=x.path(A))


@app_step("Werf says that Claude Code is not found, and everything else works")
def us17_10b(context):
    x = context.ui
    x.says(T("low.noClaudeCode"))
    assert not claude_tabs(x), claude_tabs(x)
    x.alive()
    # the files still show and a terminal still works
    x.click_row("left", "map.txt")
    x.go("left", x.path(B))
    x.wait_rows("left", lambda r: r == ["log.txt"], "folder B is shown")
    ui3.new_terminal(x)
    ui3.wait_prompt(x)
    ui3.run_in_terminal(x, "echo $((6*7))-ahoy")
    ui3.wait_screen(x, "42-ahoy", "the terminal runs a command")


@app_step("the user started a new conversation with `/clear` in a Claude tab, and then quit Werf")
def us17_11a(context):
    s = set_up_tab(context)
    x = context.ui
    s.clear()
    eventually(lambda: s.session_file()["sessionId"] != s.id, "a new conversation")
    context.new_id = s.session_file()["sessionId"]
    eventually(lambda: [r for r in s.results("SessionStart") if r["payload"].get("source") == "clear"],
               "the report of /clear reached Werf", 25)
    time.sleep(1)
    x.key("cmd+q")
    x.ended()


@app_step("the newest conversation goes on, not the one from before `/clear`")
def us17_11c(context):
    goes_on(context, context.new_id)


@app_step("a file has a line end in its name")
def us17_12a(context):
    x = context.ui
    context.odd = "bad\nname.txt"
    x.write(f"{A}/{context.odd}", "x")
    set_up_tab(context)


@app_step("the user drags it onto a Claude tab")
def us17_12b(context):
    x = context.ui

    def odd_row():
        return [n for n in x.all(prefix="left:row:bad")]
    row = eventually(odd_row, "the row of the file with a line end")[0]
    name = row.ident[len("left:row:"):]
    drag_to(context, [name], "lower:left:content")


@app_step("its path is copied and not placed at the prompt, and a message says so")
def us17_12c(context):
    x = context.ui
    said = T("low.nameCopied.one", name="\0").split("\0")[1].strip()
    x.says(said)
    wait_clip([x.path(f"{A}/{context.odd}")])
    nothing_placed(context.sess)


@app_step("Claude waits at its prompt with no question open, and nothing else runs")
def us17_13a(context):
    set_up_tab(context)


@app_step("Claude is working in a tab, with no question open")
def us17_14a(context):
    set_up_tab(context)
    wait_until_busy(context)


@app_step("the path stands at the prompt, and the work goes on")
def us17_14b(context):
    x, s = context.ui, context.sess
    wait_placed(s, [x.path(f"{A}/map.txt")])
    nothing_sent(s)
    assert s.alive() and s.session_file()["status"] == "busy", s.session_file()
    ui3.wait_session(x, ONE, state="working")


@app_step("the session goes on, and its tab is there when the window comes back")
def us17_15b(context):
    x, s = context.ui, context.sess
    time.sleep(2)
    x.alive()
    assert s.alive(), "the session ended with the window"
    dock_click()
    eventually(lambda: macax.attr(x.app.el, "AXWindows"), "the window is back", 8)
    ui3.open_lower(x)
    x.get(ident="lower:left:tab:2")
    tabs = claude_tabs(x)
    assert len(tabs) == 1 and tabs[0]["state"] == "working", tabs
    assert s.alive() and len(context.si.starts()) == 1


@app_step("the state of the session in a tab is unknown")
def us17_16a(context):
    set_up_tab(context)
    context.sess.status("pondering")
    ui3.wait_session(context.ui, ONE, 10, state="unknown")
    x = context.ui
    context.copy_message = T("low.unsureCopied.one", session=ONE)
    context.copy_file = x.path(f"{A}/map.txt")


@app_step("the path is copied, and a message says so")
def us17_16b(context):
    context.ui.says(context.copy_message)
    wait_clip([context.copy_file])
    nothing_placed(context.sess)


# ================================================================= US-18
@app_step("one Claude session runs in a Werf tab and one in Warp")
def us18_1a(context):
    set_up_tab(context)
    outside(context)


@app_step("both are listed, each with its folder and state")
def us18_1b(context):
    x = context.ui
    for name, folder in ((ONE, "harbour"), (TWO, "lighthouse")):
        def go():
            text = session_row(x, name, 0.1)[0]
            return text if folder in text and T("sess.turn") in text else None
        eventually(go, f"{name} is listed with {folder} and its state", 8)


@app_step("a session is working")
def us18_2a(context):
    warp_setup(context)
    context.sess.status("busy")
    wait_row_state(context.ui, TWO, "sess.working", 10)


@app_step("the session ends its turn")
def us18_2b(context):
    context.since = time.time()
    context.sess.end_turn()


@app_step("the list shows within 5 seconds that it waits for the user")
def us18_2c(context):
    wait_row_state(context.ui, TWO, "sess.turn", max(0.5, 5 - (time.time() - context.since)))


@app_step("a session in Warp is working, and Claude Code has no connection with Werf")
def us18_3a(context):
    warp_setup(context, hooks=False, start_hook=False)
    context.sess.status("busy")
    wait_row_state(context.ui, TWO, "sess.working", 10)


@app_step("the session asks for a permission")
def us18_3b(context):
    context.since = time.time()
    context.sess.ask("Bash", {"command": "ls"}, hook="none")


@app_step("the list shows within 5 seconds that it waits for the user and asks something")
def us18_3c(context):
    wait_row_state(context.ui, TWO, "sess.asks", max(0.5, 5 - (time.time() - context.since)))


@app_step("a session of the list runs in Warp")
def us18_4a(context):
    warp_setup(context)


@app_step("the user clicks it")
def us18_4b(context):
    x = context.ui
    if "US-27" in context.scenario.feature.tags:  # AC4: the download button in the preview
        x.press(x.get(ident="lower:right:preview:look.download"))
        return
    x.click(session_row(x, context.session_name)[1])


@app_step("its folder opens in the active pane")
def us18_4c(context):
    x = context.ui
    x.wait_folder(x.active(), x.path(B))


@app_step("a session of the list runs in a Werf tab, and another tab is in front")
def us18_5a(context):
    set_up_tab(context)
    x = context.ui
    ui3.new_terminal(x)
    go_pane(context, B)
    assert ui3.front_tab(x)["kind"] == "terminal", ui3.front_tab(x)
    context.session_name = ONE
    session_row(x, ONE)


@app_step("its folder opens in the active pane, and its tab comes to the front")
def us18_5b(context):
    x = context.ui
    x.wait_folder(x.active(), x.path(A))
    eventually(lambda: ui3.front_tab(x)["kind"] == "claude", "the Claude tab is in front")


def ended_session(context, hours):
    x = context.ui
    prepare(context)
    now = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    x.settings(now=now)
    x.show(left=x.path(A))
    s = outside(context)
    wait_row_state(x, TWO, "sess.turn", 10)
    s.close()
    s.proc.wait(20)
    ui3.wait_session(x, TWO, 15, state="finished")
    x.says(T("sess.finishedCount", n=1))
    x.clock(hours * 3600)


@app_step("a session ended 1 hour ago")
def us18_6a(context):
    ended_session(context, 1)


@app_step("it is there as finished, under the line of US-59")
def us18_6b(context):
    x = context.ui
    time.sleep(2)
    line = x.get(ident="sidebar:sessions:finished")
    assert not [t for _, t, _ in ui3.session_rows(x) if TWO in t], "it is not folded at first"
    x.click(line)
    wait_row_state(x, TWO, "sess.finished")


@app_step("the session files cannot be read")
def us18_7a(context):
    x = context.ui
    prepare(context)
    folder = context.si.sessions
    os.chmod(folder, 0)
    x.extra.insert(0, lambda: os.chmod(folder, 0o755))
    x.show(left=x.path(A))


@app_step("one line says that the sessions cannot be read, and the rest of Werf works")
def us18_7b(context):
    x = context.ui
    x.says(T("sess.unreadable"), 8)
    assert len(x.all(text=T("sess.unreadable"), role="AXStaticText")) <= 1, "more than one line"
    assert not ui3.session_nodes(x), ui3.session_rows(x)
    x.go("left", x.path(B))
    x.wait_rows("left", lambda r: r == ["log.txt"], "folder B is shown")
    ui3.new_terminal(x)
    x.alive()


@app_step("a session runs in Warp")
def us18_8a(context):
    warp_setup(context)
    context.copy_message = T("sess.copied", session=TWO, app="Warp")
    context.copy_file = context.ui.path(f"{A}/map.txt")


@app_step("the user drags a file onto it in the sidebar")
def us18_8b(context):
    drag_to_session(context, context.session_name)


@app_step("a session waits at its prompt in a Werf tab that is not in front")
def us18_9a(context):
    set_up_tab(context)
    x = context.ui
    ui3.new_terminal(x)
    assert ui3.front_tab(x)["kind"] == "terminal", ui3.front_tab(x)
    context.session_name = ONE
    session_row(x, ONE)


@app_step("its tab comes to the front with the path at the prompt")
def us18_9b(context):
    x = context.ui
    eventually(lambda: ui3.front_tab(x)["kind"] == "claude", "the Claude tab is in front", 8)
    wait_placed(context.sess, [x.path(f"{A}/map.txt")])
    nothing_sent(context.sess)


@app_step("a session ended more than 24 hours ago")
def us18_10a(context):
    ended_session(context, 25)


@app_step("it is not there")
def us18_10b(context):
    x = context.ui
    eventually(lambda: not [t for _, t, _ in ui3.session_rows(x) if TWO in t], "the session is gone", 8)
    time.sleep(2)
    assert not [t for _, t, _ in ui3.session_rows(x) if TWO in t], ui3.session_rows(x)
    assert TWO not in [s.get("name") for s in ui3.session_state(x)], ui3.session_state(x)
    x.gone(ident="sidebar:sessions:finished")


@app_step("a session file holds a state that Werf does not know")
def us18_11a(context):
    warp_setup(context)
    context.sess.status("pondering")
    busy = outside(context, "lantern", "home/Documents/quay")
    busy.status("busy")
    outside(context, "mooring", "home/Documents/pier")


@app_step("that session is shown as unknown, and the others are right")
def us18_11b(context):
    x = context.ui
    wait_row_state(x, TWO, "sess.unknown", 8)
    wait_row_state(x, "lantern", "sess.working", 8)
    wait_row_state(x, "mooring", "sess.turn", 8)


def section_shown(x):
    return x.all(ident="sidebar:sessions") or x.all(text=T("side.sessions"), exact=True)


@app_step("the section with the sessions is shown")
def us18_12a(context):
    x = context.ui
    x.start()
    eventually(lambda: section_shown(x), "the section with the sessions")


@app_step("the user hides it")
def us18_12b(context):
    x = context.ui
    title = eventually(lambda: x.all(text=T("side.sessions"), exact=True), "the title of the section")[0]
    x.right_click(title, 0.3)
    x.press(x.get(text=T("cmd.hideSection", section=T("side.sessions")), role="AXMenuItem", exact=True))


@app_step('it is gone from the sidebar, also after a restart, and "Show Section" brings it back')
def us18_12c(context):
    x = context.ui

    def gone():
        return not section_shown(x)
    eventually(gone, "the section is gone")
    x.restart()
    x.get(ident="sidebar")
    time.sleep(1.5)
    assert gone(), "the section is back after a restart"
    x.right_click(x.get(ident="sidebar"), 0.5, 0.4)
    x.press(x.get(text=T("cmd.showSection", section=T("side.sessions")), role="AXMenuItem", exact=True))
    eventually(lambda: section_shown(x), "the section is back")


# US-18/AC14 and AC15 (run 6g): a click on a session elsewhere brings its app to the front.
WARP_TAB = "warp://session/" + "0123456789abcdef" * 2


def brought(x):
    return [(l["app"], l["tab"]) for l in x.seen() if l.get("seen") == "broughtForward"]


@app_step("a session of the list runs in a tab of Warp, and its folder is already open")
def g14(context):
    warp_setup(context, tab=WARP_TAB)
    x = context.ui
    x.go("left", x.path(B))
    x.wait_folder("left", x.path(B))
    assert not brought(x)


@app_step("Warp comes to the front with the tab of that session")
def t14(context):
    x = context.ui
    eventually(lambda: brought(x) == [("Warp", WARP_TAB)], f"Warp with its tab: {brought(x)}")
    x.wait_folder("left", x.path(B))


@app_step("a session in Warp whose address of its tab has another form than that of Warp")
def g15(context):
    warp_setup(context, tab="warp://action/new_tab?path=/")


@app_step("Warp comes to the front, and the address is not used")
def t15(context):
    x = context.ui
    eventually(lambda: brought(x), "an app is brought to the front")
    time.sleep(0.5)
    assert brought(x) == [("Warp", "")], brought(x)
