"""Screen steps of run 3, writer w2: corner_run3_ui.feature and US-16 (lower area and terminal)."""
import os
import re
import subprocess
import time
from pathlib import Path

import macax
import ui3
from standin import StandIn
from ui import T, eventually
from uisteps import app_step, snap, unchanged_files, drag_row, settings_window


# ---------------------------------------------------------------- helpers
def real(p):
    return os.path.realpath(str(p))


def folder_a(context, *files):
    x = context.ui
    x.mkdir("home/Documents/A")
    for name in files:
        x.write(f"home/Documents/A/{name}", name)
    return x.path("home/Documents/A")


def front(x, half=0):
    return ui3.front_tab(x, half) or {}


def terminal_in(context, folder, right=None):
    """Werf with the left pane on `folder`, the lower area open, a shell at its prompt."""
    x = context.ui
    x.show(left=folder, right=right)
    ui3.open_lower(x)
    eventually(lambda: front(x).get("kind") == "terminal", "a terminal tab is in front", 10, 0.3)
    ui3.wait_prompt(x)


def focus(x, half="left"):
    ui3.focus_terminal(x, half)


def run(x, command, half="left"):
    ui3.run_in_terminal(x, command, half)


def program(x, half=0, tab=None):
    ts = ui3.tabs(x, half)
    t = ts[tab] if tab is not None and len(ts) > tab else front(x, half)
    return t.get("program")


def wait_program(x, name=None, half=0, tab=None):
    return eventually(lambda: (lambda p: p if p and (name is None or p == name) else None)(program(x, half, tab)),
                      f"a program {name or ''} runs in front of the shell", 10, 0.3)


def joined(x, half=0, tab=None):
    """The screen with wrapped lines put together."""
    return "".join(ui3.screen(x, half, tab))


def last_line(x):
    lines = [l.rstrip() for l in ui3.screen(x) if l.strip()]
    return lines[-1] if lines else ""


def pwd_gives(context, want):
    x = context.ui
    focus(x)
    run(x, "clear; pwd")

    def go():
        # A half can be narrow (phase 3 opens with two halves): the path then wraps over lines up to the prompt.
        lines = [l.rstrip("\n") for l in ui3.screen(x) if l.strip()]
        starts = [i for i, l in enumerate(lines) if l.startswith("/")]
        if not starts:
            return False
        out = []
        for line in lines[starts[-1]:]:
            if out and line.rstrip().endswith("%"):
                break
            out.append(line)
        return real("".join(out).strip()) == real(want)
    try:
        eventually(go, f"pwd gives {real(want)}", 8, 0.3)
    except AssertionError as e:
        raise AssertionError(f"{e}; screen: {ui3.screen(x)[-8:]}")


def clipboard(text=None):
    env = {**os.environ, "LANG": "en_US.UTF-8"}
    if text is not None:
        subprocess.run(["pbcopy"], input=text.encode(), check=True, env=env)
        return text
    return subprocess.run(["pbpaste"], capture_output=True, env=env).stdout.decode()


def quoted(path):
    return "'" + str(path).replace("'", "'\\''") + "'"


def size(path):
    try:
        return Path(path).stat().st_size
    except FileNotFoundError:
        return 0


def grows(path, seconds=8):
    before = size(path)
    eventually(lambda: size(path) > before, f"the program goes on writing {path}", seconds, 0.3)


def pids(pattern):
    out = subprocess.run(["pgrep", "-f", pattern], capture_output=True, text=True).stdout
    return [int(p) for p in out.split()]


def dialog(x):
    return x.get(ident="dialog", timeout=8)


def dialog_text(x):
    return " ".join(x.texts_of(dialog(x)))


def setup_standin(context):
    si = StandIn(context.ui)
    si.setup(name="boat-shed")
    context.si = si
    return si


# ================================================================ corner_run3_ui
@app_step("a file is selected in the active pane, and the keyboard is in the terminal")
def k_given(context):
    x = context.ui
    a = folder_a(context, "a.txt", "b.txt", "moved.txt")
    x.mkdir("home/Documents/B")
    x.show(left=a, right=x.path("home/Documents/B"))
    # something that Cmd-Z could undo
    x.select("left", "moved.txt")
    x.key("f6")
    eventually(lambda: x.path("home/Documents/B/moved.txt").exists() and not (a / "moved.txt").exists(),
               "the file was moved before", 8)
    ui3.open_lower(x)
    ui3.wait_prompt(x)
    x.select("left", "a.txt")
    focus(x)
    x.type("zzkb")
    ui3.wait_screen(x, "zzkb", "the keyboard is in the terminal")
    x.key("ctrl+u")
    time.sleep(0.5)
    snap(context, "home/Documents", "home/Downloads", "home/Desktop")


KEYS = {"Cmd-Z": "cmd+z", "Cmd-X": "cmd+x", "Cmd-D": "cmd+d", "Cmd-B": "cmd+b", "Cmd-Backspace": "cmd+delete",
        "F5": "f5", "F6": "f6", "Backspace": "delete"}


def _key_step(name, combo):
    def press(context):
        subprocess.run(["pbcopy"], input=b"untouched", check=True)
        context.ui.key(combo)
        time.sleep(1.0)
    app_step(f'the user presses "{name}" there')(press)


for _name, _combo in KEYS.items():
    _key_step(_name, _combo)


@app_step("every file is where it was, with its content, and the Trash is empty")
def k_then(context):
    x = context.ui
    time.sleep(1.0)
    unchanged_files(context)
    trash = x.path(".werf-test-trash")
    found = [str(p) for p in trash.rglob("*") if p.name != ".DS_Store"] if trash.exists() else []
    assert not found, f"the Trash holds {found}"
    boat = x.state().get("boat") or {}
    assert not boat.get("items"), f"the key put something on the boat: {boat}"
    clip = subprocess.run(["pbpaste"], capture_output=True).stdout
    assert clip == b"untouched", f"the key changed the clipboard: {clip[:200]!r}"
    # the key went to the terminal: it still has the keyboard
    x.type("zzafter")
    ui3.wait_screen(x, "zzafter", "the keyboard is still in the terminal")


@app_step("the keyboard is in the terminal")
def kb_given(context):
    x = context.ui
    setup_standin(context)
    a = folder_a(context, "zebrafile.txt")
    terminal_in(context, a)
    x.wait_state(lambda s: s["panes"]["right"].get("shown") and s["panes"]["left"].get("active"),
                 "two panes, the left one active")
    focus(x)
    x.type("cat zeb")
    ui3.wait_screen(x, "cat zeb", "the typed text is at the prompt")


@app_step("a session asks to see what the user sees")
def kb_when(context):
    x = context.ui
    s = context.si.start("other", x.path("home/Documents/A"), app="Warp")
    s.mcp("look", wait=False)
    ui3.wait_notice(x, key="allow.yes", timeout=10)
    time.sleep(0.8)


@app_step("the keyboard is still in the terminal")
def kb_then(context):
    x = context.ui
    x.type("zzq")
    ui3.wait_screen(x, "cat zebzzq", "what is typed after the notice reaches the terminal")
    assert not x.bar_open(), "the one bar opened: the keyboard had moved to a pane"


@app_step("the keyboard is in the terminal, and a plan of a session waits")
def plan_given(context):
    x = context.ui
    si = setup_standin(context)
    a = folder_a(context, "plan.txt")
    x.mkdir("home/Documents/B")
    x.show(left=a)
    ui3.open_lower(x)
    ui3.new_claude(x)
    context.s = si.attach()
    ui3.new_terminal(x)
    eventually(lambda: front(x).get("kind") == "terminal", "the new terminal tab is in front", 8)
    ui3.wait_prompt(x)
    focus(x)
    x.type("touch entered.txt")
    ui3.wait_screen(x, "touch entered.txt", "half a command is at the prompt")
    context.plan_from = a / "plan.txt"
    context.plan_to = x.path("home/Documents/B/plan.txt")
    context.entered = a / "entered.txt"
    context.s.mcp("show_plan", wait=False, title="Tidy", steps=[
        {"kind": "move", "from": real(context.plan_from), "to": real(context.plan_to)}])
    ui3.wait_notice(x, key="plan.look", timeout=10)


@app_step("the user opens the plan from its notice and presses Enter")
def plan_when(context):
    x = context.ui
    context.line_before = last_line(x)
    ui3.answer_notice(x, "plan.look")
    x.get(ident="ghost.go", timeout=8)
    time.sleep(0.8)
    x.key("return")


@app_step("the plan runs, and the shell of the terminal got no Enter")
def plan_then(context):
    x = context.ui
    eventually(lambda: context.plan_to.exists() and not context.plan_from.exists(), "the plan ran", 10)
    time.sleep(1.0)
    assert not context.entered.exists(), "the shell got Enter: the typed command ran"
    assert last_line(x) == context.line_before, f"the prompt line changed: {context.line_before!r} -> {last_line(x)!r}"


@app_step("a file whose name holds a space and a single quote, and a terminal at an empty prompt")
def quote_given(context):
    x = context.ui
    context.name = "it's here.txt"
    a = folder_a(context, context.name)
    terminal_in(context, a)
    context.file = a / context.name
    context.screen_before = [l.rstrip() for l in ui3.screen(x) if l.strip()]


@app_step("the user drags the file onto the terminal")
def quote_when(context):
    x = context.ui
    drag_row(x, "left", context.name, x.point(ui3.content(x)))


@app_step("the path stands at the prompt in single quotes, and no command was run")
def quote_then(context):
    x = context.ui
    wants = {quoted(context.file), quoted(real(context.file))}
    eventually(lambda: any(joined(x).rstrip().endswith(w) for w in wants),
               f"the prompt ends with {sorted(wants)}; screen {ui3.screen(x)[-6:]}", 8, 0.3)
    time.sleep(1.5)
    now = [l.rstrip() for l in ui3.screen(x) if l.strip()]
    assert any(joined(x).rstrip().endswith(w) for w in wants), f"something came after the path: {now}"
    prompt = context.screen_before[-1]
    assert now[:len(context.screen_before) - 1] == context.screen_before[:-1] and \
        now[len(context.screen_before) - 1].startswith(prompt), f"the screen is not the old one plus the path: {now}"
    assert context.file.exists()


@app_step("a program runs in front of the shell of a terminal tab")
def prog_given(context):
    x = context.ui
    a = folder_a(context, "drag.txt")
    terminal_in(context, a)
    context.got = x.path("got.txt")
    focus(x)
    run(x, f"cat > '{context.got}'")
    wait_program(x, "cat")


@app_step("the user drags a file onto the terminal")
def prog_when(context):
    x = context.ui
    clipboard("werf-sentinel")
    context.name = "drag.txt"
    context.screen_before = ui3.screen(x)
    drag_row(x, "left", context.name, x.point(ui3.content(x)))


@app_step("the path is copied, a message says so, and the program got nothing")
def prog_then(context):
    x = context.ui
    f = x.path("home/Documents/A/drag.txt")
    eventually(lambda: clipboard() in (quoted(f), quoted(real(f))),
               f"the clipboard holds the quoted path; it holds {clipboard()!r}", 8, 0.3)
    x.says(T("low.programCopied.one", program="cat"))
    assert "drag.txt" not in joined(x), f"the path reached the terminal: {ui3.screen(x)[-6:]}"
    # end cat: a first ctrl+d would only flush a part of a line
    focus(x)
    x.key("ctrl+d")
    time.sleep(1.0)
    if program(x):
        x.key("ctrl+d")
    eventually(lambda: not program(x), "cat has ended", 8, 0.3)
    assert size(context.got) == 0, f"the program got {context.got.read_bytes()!r}"


@app_step("the user allowed a session and then took the permission back")
def perm_given(context):
    x = context.ui
    si = setup_standin(context)
    a = folder_a(context, "secretname.txt")
    x.show(left=a)
    x.select("left", "secretname.txt")     # so that `look` of an allowed session gives a name
    context.s = si.start("other", a, app="Warp")
    context.s.mcp("look")
    ui3.answer_notice(x, "allow.yes")
    first = eventually(lambda: (lambda r: r if not r["isError"] else None)(context.s.mcp("look")),
                       "the allowed session may look", 10, 0.5)
    assert "secretname" in first["text"], first["text"][:300]
    settings_window(x, "set.tab.claude")
    x.press(x.get(ident="settings:now:1:takeBack"))
    x.gone(ident="settings:now:1:takeBack")
    x.key("cmd+w")
    time.sleep(0.5)


@app_step("the session asks again, twice")
def perm_when(context):
    context.answers = [context.s.mcp("look"), context.s.mcp("look")]


@app_step("it gets no name and no path, and no notice offers to allow it")
def perm_then(context):
    x = context.ui
    for r in context.answers:
        assert r["isError"], f"the session got an answer: {r['text'][:300]}"
        for secret in ("secretname", str(x.root), real(x.root), "Documents"):
            assert secret not in r["text"], f"the answer holds {secret!r}: {r['text'][:300]}"
    end = time.time() + 2.0
    while time.time() < end:
        offers = [e["texts"] for e in ui3.notices(x).values()
                  if any(k.startswith("allow.yes") or k == "allow.always" for k in e["buttons"])]
        assert not offers, f"a notice offers to allow it: {offers}"
        time.sleep(0.3)


@app_step("a session is allowed")
def allowed_given(context):
    """A Claude tab of Werf: allowed from its start. context.si, context.s; the left pane on home/Documents/A."""
    x = context.ui
    si = setup_standin(context)
    a = folder_a(context, "plan.txt")
    x.show(left=a)
    ui3.open_lower(x)
    ui3.new_claude(x)
    context.s = si.attach()
    r = context.s.mcp("look")
    assert not r["isError"], f"the session may not look: {r['text']}"


@app_step('the session shows a plan that moves a file into the folder ".claude" of the home folder')
def claude_when(context):
    x = context.ui
    x.mkdir("home/.claude")
    context.plan_from = x.path("home/Documents/A/plan.txt")
    context.plan_to = x.path("home/.claude/plan.txt")
    tag = context.s.mcp("show_plan", wait=False, title="Settings", steps=[
        {"kind": "move", "from": real(context.plan_from), "to": real(context.plan_to)}])
    context.answer = context.s.result(tag, 15)


@app_step("the plan is refused, and no notice is shown")
def claude_then(context):
    x = context.ui
    r = context.answer
    state = r["json"].get("state") if isinstance(r.get("json"), dict) else None
    assert r["isError"] or state == "refused", f"the plan was not refused: {r['text'][:300]}"
    if r["isError"]:
        assert r["text"].strip() == T("ans.ownData"), f"refused for another reason: {r['text'][:300]}"
    ui3.no_notice(x, 2.0)
    assert context.plan_from.exists() and not context.plan_to.exists(), "a file was moved"


# ================================================================ US-16
@app_step("Werf runs for the first time")
def u1_given(context):
    context.ui.start()


@app_step("the user looks at the window")
def u1_when(context):
    context.ui.get(ident="left:list")
    time.sleep(0.5)


@app_step("there is no lower area")
def u1_then(context):
    x = context.ui
    assert not ui3.lower_shown(x), ui3.lower(x)
    assert not x.all(ident="lower") and not x.all(prefix="lower:") and not x.all(ident="lower.edge")


@app_step("the lower area is hidden, and a folder is open in the active pane")
def u2_given(context):
    x = context.ui
    context.folder = folder_a(context, "f.txt")
    x.show(left=context.folder)
    assert not ui3.lower_shown(x)


@app_step("the user presses Cmd-J")
def u2_when(context):
    context.ui.key("cmd+j")


@app_step("the lower area opens with a terminal on the left, with the user's own shell in that folder")
def u2_then(context):
    x = context.ui
    eventually(lambda: ui3.lower_shown(x), "the lower area is shown", 8, 0.3)
    eventually(lambda: front(x, 0).get("kind") == "terminal", "a terminal on the left", 8, 0.3)
    x.get(ident="lower:left:tab:1")
    x.get(ident="lower:left:content")
    ui3.wait_prompt(x)
    focus(x)
    run(x, "echo SH:$ZSH_VERSION")
    ui3.wait_screen(x, lambda s: re.search(r"(?m)^SH:\d", s), "the shell is zsh, the shell of the user")
    pwd_gives(context, context.folder)


def two_folders(context):
    """The left pane and a terminal on A; B is a folder in A."""
    a = folder_a(context, "f.txt")
    context.ui.mkdir("home/Documents/A/B")
    context.folder, context.other = a, a / "B"
    context.row = "B"
    terminal_in(context, a)


@app_step("a terminal waits at an empty prompt")
def u3_given(context):
    two_folders(context)


@app_step("the user opens another folder in the active pane")
def u3_when(context):
    x = context.ui
    x.click_row("left", context.row, count=2)
    x.wait_folder("left", context.other)
    time.sleep(1.5)


@app_step("`pwd` in the terminal gives that folder")
def u3_then(context):
    x = context.ui
    eventually(lambda: real(front(x).get("folder", "")) == real(context.other), "the shell is in the folder", 8, 0.3)
    pwd_gives(context, context.other)


@app_step("a command runs in the terminal")
def u4_given(context):
    x = context.ui
    two_folders(context)
    context.got = x.path("typed.txt")
    focus(x)
    run(x, f"cat > '{context.got}'")
    wait_program(x, "cat")
    context.screen_before = [l.rstrip() for l in ui3.screen(x) if l.strip()]


@app_step("nothing is typed into the command")
def u4_then(context):
    x = context.ui
    time.sleep(1.0)
    assert program(x) == "cat", f"the command does not run any more: {program(x)}"
    now = [l.rstrip() for l in ui3.screen(x) if l.strip()]
    assert now == context.screen_before, f"the screen changed: {context.screen_before} -> {now}"


@app_step("the terminal is in the new folder when the prompt is back")
def u4_then2(context):
    x = context.ui
    focus(x)
    x.key("ctrl+d")
    eventually(lambda: not program(x), "the command has ended", 8, 0.3)
    assert size(context.got) == 0, f"the command got {context.got.read_bytes()!r}"
    eventually(lambda: real(front(x).get("folder", "")) == real(context.other), "the shell is in the new folder", 8, 0.3)
    pwd_gives(context, context.other)


@app_step("the user has typed half a command and not pressed Enter")
def u5_given(context):
    x = context.ui
    two_folders(context)
    focus(x)
    x.type("echo half-a-comm")
    ui3.wait_screen(x, "echo half-a-comm", "half a command is at the prompt")
    context.line_before = last_line(x)


@app_step("the typed text is unchanged, and the terminal stays in its folder")
def u5_then(context):
    x = context.ui
    time.sleep(1.0)
    assert last_line(x) == context.line_before, f"{context.line_before!r} -> {last_line(x)!r}"
    assert real(front(x).get("folder", "")) == real(context.folder), front(x).get("folder")
    focus(x)
    x.key("ctrl+u")
    pwd_gives(context, context.folder)


@app_step("a terminal tab is set to stay in its folder")
def u6_given(context):
    x = context.ui
    two_folders(context)
    x.press(x.get(ident="lower:left:tab:1:pin"))
    eventually(lambda: front(x).get("follows") is False, "the tab is pinned", 8, 0.3)


@app_step("`pwd` in that terminal gives the old folder")
def u6_then(context):
    pwd_gives(context, context.folder)


def loop_command(path):
    return f"/bin/sh -c 'while :; do echo x >> \"{path}\"; sleep 1; done'"


@app_step("one terminal tab is open")
def u7_given(context):
    x = context.ui
    terminal_in(context, folder_a(context, "f.txt"))
    context.ticks = x.path("ticks.txt")
    focus(x)
    run(x, loop_command(context.ticks))
    wait_program(x)
    grows(context.ticks)
    context.first_pid = ui3.tabs(x, 0)[0]["pid"]


@app_step("the user opens a second terminal tab")
def u7_when(context):
    ui3.new_terminal(context.ui)


@app_step("both tabs have a shell of their own, and a command in the first one goes on")
def u7_then(context):
    x = context.ui
    eventually(lambda: len(ui3.tabs(x, 0)) == 2, "two tabs", 8, 0.3)
    ui3.wait_prompt(x)
    one, two = ui3.tabs(x, 0)
    assert one["pid"] == context.first_pid and two["pid"] != one["pid"], (one["pid"], two["pid"])
    assert two.get("front") and not two.get("program"), two
    assert one.get("program"), "the first tab has no program any more"
    focus(x)
    run(x, "echo SECOND:$((40+2))")
    ui3.wait_screen(x, lambda s: re.search(r"(?m)^SECOND:42", s), "the second shell works")
    grows(context.ticks)


@app_step("the lower area has one half")
def u8_given(context):
    x = context.ui
    terminal_in(context, folder_a(context, "f.txt"))
    one_half(x)
    assert len(ui3.halves(x)) == 1, ui3.halves(x)


def one_half(x):
    """From phase 3 a first opening has Preview and Info on the right (US-24/AC6): close that half."""
    if len(ui3.halves(x)) == 2 and all(t["kind"] in ("preview", "info") for t in ui3.tabs(x, 1)):
        x.click(x.get(ident="lower:right:tab:1"))  # a part that 5.9 promises; it gives that half the keyboard
        x.menu("cmd.closeHalf")
        eventually(lambda: len(ui3.halves(x)) == 1, "one half", 8, 0.3)
    front_terminal(x)


def front_terminal(x):
    """After closing or splitting, the tab in front is not fixed: bring a terminal tab of the left half up."""
    front = ui3.front_tab(x)
    if front and front["kind"] == "terminal":
        return
    for n, tab in enumerate(ui3.tabs(x, 0), 1):
        if tab["kind"] == "terminal":
            x.click(x.get(ident=f"lower:left:tab:{n}"))
            return


def split(x):
    one_half(x)
    x.press(x.get(ident="lower:left:split"))
    eventually(lambda: len(ui3.halves(x)) == 2, "two halves", 8, 0.3)


@app_step("the user splits it")
def u8_when(context):
    split(context.ui)


@app_step("there are two halves side by side, each with its own tabs")
def u8_then(context):
    x = context.ui
    eventually(lambda: len(ui3.halves(x)) == 2 and all(h["tabs"] for h in ui3.halves(x)),
               f"two halves with tabs: {ui3.halves(x)}", 8, 0.3)
    left = x.frame(x.get(ident="lower:left:content"))
    right = x.frame(x.get(ident="lower:right:content"))
    assert left[0] + left[2] <= right[0] + 2 and abs(left[1] - right[1]) < 3, f"not side by side: {left} {right}"
    x.get(ident="lower:left:tab:1")
    x.get(ident="lower:right:tab:1")
    a = {t["pid"] for t in ui3.tabs(x, 0) if t["kind"] == "terminal"}
    b = {t["pid"] for t in ui3.tabs(x, 1) if t["kind"] == "terminal"}
    assert not a & b, f"the halves share a shell: {a} {b}"


@app_step("two terminal tabs are open in two folders, and nothing runs in them")
def u9_given(context):
    x = context.ui
    two_folders(context)
    focus(x)
    run(x, "cd B")
    eventually(lambda: real(front(x).get("folder", "")) == real(context.other), "tab 1 is in B", 8, 0.3)
    ui3.new_terminal(x)
    eventually(lambda: [real(t.get("folder") or "") for t in ui3.tabs(x, 0)]
               == [real(context.other), real(context.folder)], f"tabs in B and A: {ui3.tabs(x, 0)}", 8, 0.3)
    ui3.wait_prompt(x)
    context.old_pids = [t["pid"] for t in ui3.tabs(x, 0)]
    context.folders = [context.other, context.folder]


@app_step("there are two terminal tabs with a new shell in the same two folders")
def u9_then(context):
    x = context.ui
    eventually(lambda: ui3.lower_shown(x) and len(ui3.tabs(x, 0)) == 2, f"two tabs: {ui3.lower(x)}", 10, 0.3)

    def go():
        ts = ui3.tabs(x, 0)
        return all(t["kind"] == "terminal" and t.get("pid") for t in ts) and \
            [real(t["folder"]) for t in ts] == [real(f) for f in context.folders]
    eventually(go, f"the same folders: {ui3.tabs(x, 0)}", 10, 0.3)
    now = [t["pid"] for t in ui3.tabs(x, 0)]
    assert not set(now) & set(context.old_pids), f"the old shells: {context.old_pids} {now}"
    for n in (1, 2):
        x.click(x.get(ident=f"lower:left:tab:{n}"))
        ui3.wait_prompt(x)
        pwd_gives(context, context.folders[n - 1])


@app_step("a program runs in a terminal tab")
def u10_given(context):
    x = context.ui
    terminal_in(context, folder_a(context, "f.txt"))
    context.marker = f"sleep {6100 + os.getpid() % 800}"
    focus(x)
    run(x, context.marker)
    wait_program(x, "sleep")
    context.pid = eventually(lambda: pids(context.marker), "the program runs")[0]
    context.ui.extra.append(lambda: subprocess.run(["pkill", "-f", context.marker]))
    # the keyboard back to the pane: Cmd-W there closes the window, in the terminal it closes the tab
    x.click_row("left", "f.txt")


@app_step("one question names the program and its tab, and Cancel leaves the program running")
def u10_then(context):
    x = context.ui
    text = dialog_text(x)
    assert T("quit.titleRunning") in text, text
    assert re.search(r"sleep in the terminal tab \S", text), f"program and tab are not named: {text}"
    assert len(x.all(ident="dialog")) == 1 and len(x.all(ident="common.cancel")) == 1, "not one question"
    x.press(x.get(ident="common.cancel"))
    x.gone(ident="dialog")
    time.sleep(1.0)
    x.alive()
    assert program(x) == "sleep" and pids(context.marker), "the program does not run any more"


@app_step("the program goes on, and it is there when the window comes back")
def u11_then(context):
    x = context.ui
    time.sleep(1.0)
    x.alive()
    assert pids(context.marker), "the program has ended"
    pid = int(subprocess.run(["pgrep", "-x", "Dock"], capture_output=True, text=True).stdout.split()[0])
    dock = macax.AX.AXUIElementCreateApplication(pid)
    item = eventually(lambda: [n for n in macax.nodes(dock) if any(t.startswith("Werf") for t in n.names)],
                      "Werf in the Dock")[0]
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")
    eventually(lambda: macax.attr(x.app.el, "AXWindows"), "the window is back", 8)
    eventually(lambda: ui3.lower_shown(x) and program(x) == "sleep", "the program is in its tab", 8, 0.3)
    x.get(ident="lower:left:content")
    ui3.wait_screen(x, context.marker, "the tab shows the command")
    assert pids(context.marker) == [context.pid], "not the same program"


@app_step("the user closes that tab")
def u15_when(context):
    x = context.ui
    x.press(x.get(ident="lower:left:tab:1:close"))


@app_step("Werf names the program and asks before it ends it")
def u15_then(context):
    x = context.ui
    text = dialog_text(x)
    assert T("low.end.title", program="sleep") in text and T("low.end.body") in text, text
    x.get(ident="low.end.go")
    x.get(ident="common.cancel")
    time.sleep(1.0)
    assert pids(context.marker), "the program was ended before the answer"


def choose_warp(context):
    """Werf with Terminal and Warp installed, Warp chosen in the settings; the pane shows a folder with `sub`."""
    x = context.ui
    x.settings(programs={"terminals": ["Terminal", "Warp"], "claude": None})
    a = folder_a(context, "f.txt")
    x.mkdir("home/Documents/A/sub")
    context.sub = a / "sub"
    x.show(left=a)
    settings_window(x, "set.tab.claude")
    popup = x.get(ident="settings:terminalApp")
    x.press(popup)
    item = eventually(lambda: x.all(text="Warp", role="AXMenuItem", exact=True), "Warp in the list")[0]
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")
    time.sleep(0.5)
    eventually(lambda: "Warp" in " ".join(x.texts_of(x.get(ident="settings:terminalApp"))), "Warp is chosen")
    x.key("cmd+w")
    eventually(lambda: not x.all(ident="settings:terminalApp"), "the settings are closed")


@app_step("Warp is chosen as the external terminal")
def u12_given(context):
    choose_warp(context)


def open_in_menu(context):
    x = context.ui
    x.click_row("left", "sub")
    return x.context_item(x.row("left", "sub"), command="cmd.openIn")


@app_step('the user picks "Open in Warp" on a folder')
def u12_when(context):
    x = context.ui
    item = open_in_menu(context)
    assert T("cmd.openIn", app="Warp") in item.names, item.names
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")


@app_step("Warp comes to the front at that folder")
def u12_then(context):
    x = context.ui
    got = x.wait_seen("openedIn", timeout=8)
    assert got["app"] == "Warp" and real(got["path"]) == real(context.sub), got


@app_step("the chosen external terminal is not installed")
def u13_given(context):
    choose_warp(context)
    context.ui.settings(programs={"terminals": ["Terminal"], "claude": None})
    time.sleep(0.5)


@app_step('the user picks "Open in" on a folder')
def u13_when(context):
    item = open_in_menu(context)
    context.menu_names = item.names
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")
    time.sleep(0.5)


@app_step("Werf says so and offers a terminal that is installed")
def u13_then(context):
    x = context.ui
    try:
        x.says(T("low.appMissing", app="Warp"))
    except AssertionError as e:
        raise AssertionError(f"{e}; menu item {context.menu_names}; seen {x.seen('openedIn')}")
    offer = T("low.useOther", app="Terminal")
    eventually(lambda: [n for n in x.all(text=offer, exact=True) if n.role == "AXButton"],
               f"a button {offer!r}")
    assert not [s for s in x.seen("openedIn") if s["app"] == "Warp"], x.seen("openedIn")


@app_step("the shell gets the Tab, and the active pane does not change")
def u14_then(context):
    x = context.ui
    ui3.wait_screen(x, "cat zebrafile.txt", "the shell completed the name: it got the Tab")
    assert x.active() == "left", "the active pane changed"
    assert not x.bar_open()


@app_step("a folder has a name that holds a command, such as `$(touch x)`")
def u16_given(context):
    x = context.ui
    a = folder_a(context, "f.txt")
    x.mkdir("home/Documents/A/$(touch x)")
    context.folder, context.other = a, a / "$(touch x)"
    context.row = "$(touch x)"
    terminal_in(context, a)


@app_step("the user opens it in the active pane while the terminal waits")
def u16_when(context):
    u3_when(context)


@app_step("the terminal is in that folder, and no command was run")
def u16_then(context):
    x = context.ui
    eventually(lambda: real(front(x).get("folder", "")) == real(context.other), "the shell is in the folder", 8, 0.3)
    pwd_gives(context, context.other)
    time.sleep(1.0)
    made = [str(p) for p in x.root.rglob("x") if p.name == "x"]
    assert not made, f"a command ran: {made}"


@app_step("the user's shell is not zsh")
def u18_given(context):
    x = context.ui
    x.settings(shell="/bin/bash")
    x.show(left=folder_a(context, "f.txt"))


@app_step("the user opens a terminal tab")
def u18_when(context):
    ui3.open_lower(context.ui)


@app_step("the shell works, and a quiet line says that it does not follow the folder")
def u18_then(context):
    x = context.ui
    eventually(lambda: front(x).get("kind") == "terminal", "a terminal tab", 8, 0.3)
    ui3.wait_prompt(x)
    focus(x)
    run(x, "echo BASH:$((6*7)):${BASH_VERSION:0:1}")
    ui3.wait_screen(x, lambda s: re.search(r"(?m)^BASH:42:\d", s), "bash works")
    want = T("low.noFollow", shell="bash")
    eventually(lambda: want in " ".join(x.texts_of(x.get(ident="lower:left:quiet"))),
               f"the quiet line says {want!r}", 8, 0.3)


@app_step("a program has written the numbers 1 to 200,000 in a terminal tab, one per line")
def u19_given(context):
    x = context.ui
    terminal_in(context, folder_a(context, "f.txt"))
    focus(x)
    run(x, "seq 1 200000")
    eventually(lambda: "200000" in [l.strip() for l in ui3.screen(x)] and not program(x),
               "all numbers are written", 90, 0.5)


def wheel(x, point, lines, times):
    q = macax.Quartz
    x.front()
    macax.post_mouse(q.kCGEventMouseMoved, point)
    for _ in range(times):
        ev = q.CGEventCreateScrollWheelEvent(None, q.kCGScrollEventUnitLine, 1, lines)
        q.CGEventPost(q.kCGHIDEventTap, ev)
        time.sleep(0.005)


@app_step("the user scrolls to the top")
def u19_when(context):
    x = context.ui
    point = x.point(ui3.content(x))
    last = None
    end = time.time() + 120
    while time.time() < end:
        wheel(x, point, 100, 200)
        time.sleep(1.0)
        now = ui3.screen(x)
        if now == last:
            return
        last = now
    raise AssertionError(f"the top is not reached: {last[:3]}")


@app_step("the first full line there is a number from 189,900 to 190,100")
def u19_then(context):
    x = context.ui
    lines = [l.strip() for l in ui3.screen(x)]
    assert lines and lines[0].isdigit() and 189900 <= int(lines[0]) <= 190100, f"the first lines are {lines[:4]}"


@app_step("the lower area is shown, with a program that runs in its terminal")
def u20_given(context):
    x = context.ui
    terminal_in(context, folder_a(context, "f.txt"))
    context.ticks = x.path("ticks.txt")
    focus(x)
    run(x, loop_command(context.ticks))
    wait_program(x)
    grows(context.ticks)


def lower_button(x):
    return eventually(lambda: x.all(ident="toolbar:tool.lower") or x.all(ident="toolbar:cmd.lowerArea"),
                      "the toolbar button of the lower area")[0]


def is_on(node):
    return str(macax.attr(node.el, "AXValue")) in ("on", "1", "True")


@app_step("the user clicks the button for the lower area in the toolbar")
def u20_when(context):
    x = context.ui
    button = lower_button(x)
    assert is_on(button), f"the button does not show that it is on: {macax.attr(button.el, 'AXValue')!r}"
    x.click(button)


@app_step("the area is hidden, the button shows that it is off")
def u20_then(context):
    x = context.ui
    eventually(lambda: not ui3.lower_shown(x) and not x.all(ident="lower:left:content"), "the area is hidden", 8, 0.3)
    eventually(lambda: not is_on(lower_button(x)), "the button is off")


@app_step("the program goes on")
def u20_then2(context):
    grows(context.ticks)
    context.ui.alive()


def drag_by(x, ident, dx, dy):
    x0, y0 = x.point(ident)
    x.drag((x0, y0), (x0 + dx, y0 + dy))
    time.sleep(0.5)


def height(x):
    return ui3.lower(x)["height"]


def widths(x):
    return [h["width"] for h in ui3.halves(x)]


@app_step("the user made the lower area higher and its left half wider")
def u21_given(context):
    x = context.ui
    terminal_in(context, folder_a(context, "f.txt"))
    split(x)
    h, w = height(x), widths(x)
    drag_by(x, "lower.edge", 0, -100)
    eventually(lambda: height(x) > h + 50, f"the area is higher than {h}: {height(x)}", 8, 0.3)
    drag_by(x, "lower.divider", 120, 0)
    eventually(lambda: widths(x)[0] > w[0] + 60, f"the left half is wider than {w}: {widths(x)}", 8, 0.3)
    context.height, context.widths = height(x), widths(x)
    time.sleep(1.0)


@app_step("the lower area is there with the same height and halves")
def u21_then(context):
    x = context.ui
    eventually(lambda: ui3.lower_shown(x) and len(ui3.halves(x)) == 2, f"two halves: {ui3.lower(x)}", 10, 0.3)
    eventually(lambda: abs(height(x) - context.height) <= 2
               and all(abs(a - b) <= 2 for a, b in zip(widths(x), context.widths)),
               f"height {context.height} and widths {context.widths}; now {height(x)} {widths(x)}", 8, 0.3)


@app_step("the lower area has another height than at the first start")
def u22_given(context):
    x = context.ui
    terminal_in(context, folder_a(context, "f.txt"))
    context.first_height = height(x)
    drag_by(x, "lower.edge", 0, -100)
    eventually(lambda: height(x) > context.first_height + 50,
               f"another height than {context.first_height}: {height(x)}", 8, 0.3)


@app_step("the user double clicks its top edge")
def u22_when(context):
    x = context.ui
    time.sleep(0.8)
    x.click("lower.edge", count=2)


@app_step("it has the height of the first start")
def u22_then(context):
    x = context.ui
    eventually(lambda: abs(height(x) - context.first_height) <= 2,
               f"height {context.first_height}; now {height(x)}", 8, 0.3)


@app_step("the user presses the key for the previous area")
def u23_when(context):
    x = context.ui
    context.screen_before = [l.rstrip() for l in ui3.screen(x) if l.strip()]
    x.key("ctrl+cmd+up")
    time.sleep(0.8)


@app_step("the active pane or the area before the terminal has the keyboard, and the shell got nothing")
def u23_then(context):
    x = context.ui
    # a letter in a pane opens the one bar; in the terminal it would stand at the prompt
    x.type("q")
    x.bar_field()
    time.sleep(0.5)
    now = [l.rstrip() for l in ui3.screen(x) if l.strip()]
    assert now == context.screen_before, f"the shell got something: {context.screen_before} -> {now}"
    x.key("escape")


@app_step("a program runs in a terminal tab, and the quit question is shown")
def u24_given(context):
    u10_given(context)
    context.ui.key("cmd+q")
    context.ui.get(ident="quit.now", timeout=8)


@app_step('the user picks "Quit Now"')
def u24_when(context):
    context.picked = time.time()
    context.ui.press(context.ui.get(ident="quit.now"))


@app_step("the program and Werf have ended within 10 seconds")
def u24_then(context):
    x = context.ui
    left = max(0.5, 10 - (time.time() - context.picked))
    eventually(lambda: x.app.proc.poll() is not None and not pids(context.marker),
               "Werf and the program have ended", left, 0.2)
