"""US-16 and US-17: terminals and Claude in the lower area."""
import json, os, pathlib, subprocess, time
from werf import IS_STAGE, Werf, Failed, equal, until
from claude import Claude, Session


def lower(w):
    return w.state()["lower"]


def tabs(w, half=0):
    return lower(w)["halves"][half]["tabs"]


def screen(w, index=0, half=0):
    until(lambda: len(lower(w)["halves"]) > half and len(tabs(w, half)) > index, "no such tab")
    return "\n".join(tabs(w, half)[index]["text"])


def shell(w, half=0, index=0):
    """Waits until the prompt of a terminal is there."""
    until(lambda: screen(w, index, half).strip(), "no prompt", 10)


def only_terminal(w):
    """The first time Preview and Info stand at the right (SCREENS 8.1). This takes them away."""
    until(lambda: len(lower(w)["halves"]) == 2, "one half")
    w.do('press "lower:right:cmd.closeHalf"')
    until(lambda: len(tabs(w)) == 3, "not joined")
    w.do('click "lower:left:tab:3:close"', 'click "lower:left:tab:2:close"')
    until(lambda: len(tabs(w)) == 1, "not alone")


def pwd(w, folder, index=0):
    until(lambda: tabs(w)[index]["folder"] == str(folder), f"the terminal is not in {folder}")


def us16_opens_and_follows():
    with Werf({"A/a.txt": "", "$(touch x)/b": ""}) as w:
        equal(lower(w)["shown"], False)  # AC1
        w.key("cmd+j")
        until(lambda: lower(w)["shown"], "no lower area")
        shell(w)
        pwd(w, w.home)
        w.do("type pwd", "key return")
        until(lambda: str(w.home) in screen(w).replace("\n", ""), "pwd says nothing")
        # AC3: another folder in the pane, by a click that takes the keyboard to the pane.
        w.do('double "left:row:A"')
        pwd(w, w.path("A"))
        # AC16
        w.key("cmd+up")
        w.do('double "left:row:$(touch x)"')
        pwd(w, w.path("$(touch x)"))
        # AC14: Tab belongs to the shell, and the active pane stays.
        w.do('click "lower:left:content"', "key tab")
        equal(w.pane("left")["active"], True)
        time.sleep(0.3)
        for place in ("", "A", "$(touch x)"):
            assert not (w.home / place / "x").exists(), "a command was run"


def us16_leaves_work_alone():
    with Werf({"A/a.txt": "", "B/b.txt": ""}) as w:
        w.key("cmd+j")
        shell(w)
        w.do('type "sleep 1.5"', "key return")
        until(lambda: tabs(w)[0]["program"] == "sleep", "no program")
        w.do('double "left:row:A"', "wait left:row:a.txt")
        pwd(w, w.home)
        pwd(w, w.path("A"))  # AC4: when the prompt is back
        w.do('click "lower:left:content"', 'type "echo half"')
        until(lambda: "echo half" in screen(w), "not typed")
        w.do('click "places:1"')
        time.sleep(1)
        pwd(w, w.path("A"))  # AC5
        assert "echo half" in tabs(w)[0]["screen"][-1], tabs(w)[0]["screen"]
        # AC6
        w.do('click "lower:left:tab:1:pin"')
        until(lambda: not tabs(w)[0]["follows"], "it still follows")


def us16_tabs_halves_restart():
    with Werf({"A/a.txt": "", "B/b.txt": ""}) as w:
        w.key("cmd+j")
        only_terminal(w)
        shell(w)
        w.do('click "lower:left:content"')
        w.do("type 'sleep 60'".replace("'", '"'), "key return")
        until(lambda: tabs(w)[0]["program"] == "sleep", "no program")
        w.key("cmd+t")  # AC7
        until(lambda: len(tabs(w)) == 2, "no second tab")
        equal(tabs(w)[0]["program"], "sleep")
        first = tabs(w)[0]["pid"]
        w.key("cmd+j")  # AC20
        until(lambda: not lower(w)["shown"], "still shown")
        os.kill(first, 0)
        w.do('click "toolbar:tool.lower"')
        until(lambda: lower(w)["shown"], "not shown")
        w.expect("toolbar:tool.lower", "on")
        w.do('click "toolbar:tool.lower"')  # AC20 with the button
        until(lambda: not lower(w)["shown"], "the button does not hide it")
        w.expect("toolbar:tool.lower", "off")
        w.missing("lower")
        os.kill(first, 0)
        w.do('click "toolbar:tool.lower"')
        until(lambda: lower(w)["shown"], "not shown again")
        # AC15: D9
        w.do('click "lower:left:tab:1:close"', 'expect "low.end.title" "sleep is still running"')
        w.key("return")  # Enter is Cancel
        w.missing("low.end.title")
        equal(len(tabs(w)), 2)
        w.do('click "lower:left:tab:1:close"', "press low.end.go")
        until(lambda: len(tabs(w)) == 1, "the tab is still there")
        w.do('click "lower:left:split"')  # AC8
        until(lambda: len(lower(w)["halves"]) == 2, "one half")
        shell(w, half=1)
        # AC21
        old = lower(w)
        w.do("more lower.edge", "more lower.divider")
        until(lambda: lower(w)["height"] != old["height"] and lower(w)["halves"][0]["width"] != old["halves"][0]["width"], "no new sizes")
        sizes = lower(w)
        w.do('double "left:row:A"', "wait left:row:a.txt")
        time.sleep(0.5)
        w.quit()
        w.start()
        now = lower(w)
        equal((now["height"], [h["width"] for h in now["halves"]]), (sizes["height"], [h["width"] for h in sizes["halves"]]))
        equal([t["folder"] for h in now["halves"] for t in h["tabs"]], [str(w.path("A"))] * 2)
        shell(w)
        w.do('double "lower.edge"')  # AC22
        until(lambda: lower(w)["height"] != sizes["height"], "the height stays")
        w.do('press "lower:right:cmd.closeHalf"')
        until(lambda: len(lower(w)["halves"]) == 1 and len(tabs(w)) == 2, "not joined")


def us16_quit():
    with Werf() as w:
        w.key("cmd+j")
        shell(w)
        w.do('type "sleep 60"', "key return")
        until(lambda: tabs(w)[0]["program"] == "sleep", "no program")
        pid = tabs(w)[0]["pid"]
        w.key("cmd+q")
        w.expect("quit.titleRunning", "Something is still running")
        w.expect("quit.program", "sleep in the terminal tab")
        w.missing("quit.finish", 0)
        w.key("return")  # Cancel
        w.missing("quit.now")
        os.kill(pid, 0)
        w.key("cmd+q")
        try:
            w.do("press quit.now")
        except Failed:
            pass
        until(lambda: w.app.poll() is not None, "does not quit", 10)  # AC24
        time.sleep(0.2)
        try:
            os.kill(pid, 0)
            raise Failed("the shell still runs")
        except ProcessLookupError:
            pass


def us16_other_shell_and_app():
    with Werf({"A/": ""}, {"shell": "/bin/bash", "programs": {"terminals": ["Terminal", "Warp"]}},
              {"settings": [{"id": "terminalApp", "value": "Warp"}]}) as w:
        w.key("cmd+j")
        shell(w)
        w.expect("lower:left:quiet", "bash does not follow")  # AC18
        w.do('press "lower:left:quiet:close"')
        w.missing("lower:left:quiet")
        w.do('menu "left:row:A"', 'expect "context:cmd.openIn" "Open in Warp"', "press context:cmd.openIn")
        until(lambda: w.seen("openedIn", app="Warp", path=str(w.path("A"))), "not opened")  # AC12
        w.world(programs={"terminals": ["Terminal"]})
        w.do("press menu:cmd.openIn")
        w.says("low.appMissing", app="Warp")  # AC13
        w.do('press "notice:1:low.useOther"')
        until(lambda: w.seen("openedIn", app="Terminal"), "not opened in the other one")


def us16_long_output():
    with Werf() as w:
        w.key("cmd+j")
        shell(w)
        w.do('type "seq 1 200000; echo do'  + 'ne"', "key return")
        until(lambda: screen(w).splitlines()[-2:-1] == ["done"] or "\ndone\n" in screen(w), "not done", 20)
        w.do("scrolltop lower:left:content")  # AC19
        first = [line for line in tabs(w)[0]["screen"] if line.strip().isdigit()][0]
        assert 189_900 <= int(first) <= 190_100, first
        w.key("ctrl+cmd+up")  # AC23
        equal(w.pane("left")["active"] or w.pane("right")["active"], True)


def us16_keys():
    """NAVIGATION 5: which keys the program gets, and which Werf keeps."""
    with Werf({"a.txt": "a", "A/": ""}) as w:
        w.select("a.txt")
        w.key("cmd+j")
        shell(w)
        w.do('type "cat -v"', "key return")
        until(lambda: tabs(w)[0]["program"] == "cat", "no program")
        before = (w.pane("left"), sorted(p.name for p in w.home.iterdir()))
        w.key("f5", "f6", "esc", "tab", "return")
        # Esc and Tab as cat -v shows them.
        until(lambda: "^[[15~^[[17~^[" in screen(w), f"the program did not get them: {screen(w)[-300:]!r}")
        for key in ("cmd+z", "cmd+x", "cmd+d", "cmd+b", "cmd+delete", "cmd+opt+delete", "cmd+shift+delete"):
            w.key(key)
        time.sleep(0.3)
        now = (w.pane("left"), sorted(p.name for p in w.home.iterdir()))
        equal(now[1], before[1])
        equal(now[0]["selected"], before[0]["selected"])
        equal(w.state()["boat"]["items"], [])
        w.missing("ghost.go", 0)
        w.do("type marked", "key cmd+a", "key cmd+c")
        w.key("cmd+k")  # the one bar opens over the program
        w.do("wait bar.field")
        w.key("esc")
        w.key("cmd+t")
        until(lambda: len(tabs(w)) == 2 and tabs(w)[1]["front"], "Cmd-T makes no tab here")
        shell(w, index=1)
        w.key("ctrl+tab")
        until(lambda: tabs(w)[0]["front"], "Ctrl-Tab goes to no other tab")
        w.key("ctrl+shift+tab")
        until(lambda: tabs(w)[1]["front"], "Ctrl-Shift-Tab goes to no other tab")
        w.key("cmd+w")  # no program there, so no question
        until(lambda: len(tabs(w)) == 1, "Cmd-W closes no tab here")
        equal(len(w.pane("left")["tabs"]), 1)
        # A notice or another folder never moves the keyboard; ghost files that the user asked for do.
        w.do('click "lower:left:content"', "type zzz")
        until(lambda: "zzz" in screen(w), "the keyboard is not in the terminal")


def us16_window_closed():
    with Claude({"A/a.txt": ""}) as w:
        w.key("cmd+j")
        shell(w)
        w.do('type "sleep 60"', "key return")
        until(lambda: tabs(w)[0]["program"] == "sleep", "no program")
        s = w.claude()
        s.status("busy")
        until(lambda: tabs(w)[1]["state"] == "working", "not working")
        shell_pid = tabs(w)[0]["pid"]
        w.do('click "left:list" 0.5')
        w.key("cmd+w")
        w.missing("left:list")
        os.kill(shell_pid, 0)  # US-16/AC11
        os.kill(s.pid, 0)  # US-17/AC15
        w.do("reopen", "wait left:list")
        until(lambda: [t["program"] for t in tabs(w)][:1] == ["sleep"], "the program is not there")
        equal(tabs(w)[1]["state"], "working")


def us17_session_in_a_tab():
    with Claude({"A/a.txt": "", "A/b b.txt": "", "B/c.txt": ""}) as w:
        w.do('double "left:row:A"', "wait left:row:a.txt")
        w.key("cmd+j")
        shell(w)
        assert not (w.folder / "claude").exists()  # AC2
        s = w.claude()
        equal(s.start["cwd"], str(w.path("A")))  # AC1
        assert s.start["words"][0] == "--session-id" and "--plugin-dir" in s.start["words"], s.start["words"]
        until(lambda: tabs(w)[1]["state"] == "turn", "not its turn")
        # AC5
        w.select("a.txt", "b b.txt")
        w.do('drag "left:row:a.txt" "lower:left:content"')
        until(lambda: "b b.txt'" in s.typed, f"no paths: {s.typed!r}")
        assert s.typed.startswith("\x1b[200~") and "\r" not in s.typed and "\n" not in s.typed, s.typed
        w.has("A/a.txt")
        # AC14
        s.status("busy")
        until(lambda: tabs(w)[1]["state"] == "working", "not working")
        before = s.typed
        w.do('drag "left:row:a.txt" "lower:left:tab:2"')
        until(lambda: s.typed != before, "not placed while it works")
        # AC6
        s.status("waiting", waitingFor="permission prompt")
        until(lambda: tabs(w)[1]["state"] == "asks", "does not ask")
        before = s.typed
        w.do('drag "left:row:a.txt" "lower:left:content"')
        w.says("low.asksCopied")
        equal(s.typed, before)
        # AC16
        s.status("new-word")
        until(lambda: tabs(w)[1]["state"] == "unknown", "not unknown")
        w.do('drag "left:row:a.txt" "lower:left:content"')
        w.says("low.unsureCopied")
        equal(s.typed, before)
        # AC12
        s.status("idle")
        until(lambda: tabs(w)[1]["state"] == "turn", "not its turn")
        w.write("A/odd\nname", "")
        until(lambda: w.pane("left")["rows"] == 3, "no row")
        w.do('click "left:row:a.txt"')
        w.key("cmd+a")
        until(lambda: len(w.pane("left")["selected"]) == 3, "not all selected")
        w.do('drag "left:row:a.txt" "lower:left:content"')
        w.says("low.nameCopied")
        equal(s.typed, before)
        # AC3, AC4
        w.key("cmd+up")
        w.do('double "left:row:B"')
        w.expect("lower:left:quiet", "This session works in A")
        w.do('press "lower:left:quiet:button"')
        until(lambda: len([t for t in tabs(w) if t["kind"] == "claude"]) == 2, "no new session")
        until(lambda: any(t["folder"] == str(w.path("B")) for t in tabs(w)[2:]), "not in B")
        assert s.start["cwd"] == str(w.path("A"))


def us17_stop_and_continue():
    with Claude({"A/a.txt": ""}) as w:
        s = w.claude()
        first = s.start["words"][1]
        until(lambda: tabs(w)[0]["state"] == "turn", "not its turn")
        s.do("clear", session="after-clear")
        time.sleep(1.2)
        w.quit()  # AC13: without a question
        w.start()
        pid = until(lambda: tabs(w)[0]["pid"], "it does not go on by itself")  # AC7
        s = Session(w, pid)
        equal(s.start["words"][:2], ["--resume", "after-clear"])  # AC8, AC11
        assert first != "after-clear"
        # AC9
        s.status("busy")
        until(lambda: tabs(w)[0]["state"] == "working", "not working")
        w.key("cmd+q")
        w.expect("quit.session", "is working in")
        w.key("esc")
        # The session ends by itself: the tab stays.
        s.end()
        w.expect("lower:left:quiet", "This session has ended")
        # US-57/AC3: it ended before Werf did, so it waits for the button.
        w.quit()
        w.start()
        time.sleep(1)
        equal(tabs(w)[0]["pid"], None)
        w.expect("lower:left:quiet", "This session has ended")
        (w.folder / "unknown").write_text("after-clear")
        w.do('click "lower:left:tab:1"')
        w.key("return")
        # US-57/AC6: Claude Code no longer knows it, so a new one begins under the same id, and the tab says so.
        w.expect("lower:left:quiet", "a new one began")
        s = Session(w, until(lambda: tabs(w)[0]["pid"], "no new one"))
        equal(s.start["words"][:2], ["--session-id", "after-clear"])
        until(lambda: tabs(w)[0]["state"] == "turn", "not its turn")
        # Another refusal still asks the user.
        s.end()
        w.expect("lower:left:quiet", "This session has ended")
        (w.folder / "unknown").unlink()
        (w.folder / "broken").write_text("")
        w.do('click "lower:left:tab:1"')
        w.key("return")
        w.expect("lower:left:quiet", "cannot be continued")
        # US-17: what it wrote can be copied.
        w.do('click "lower:left:content"')
        w.key("cmd+a")
        w.key("cmd+c")
        w.key("cmd+t")
        until(lambda: len(tabs(w)) == 2, "no terminal")
        shell(w, index=1)
        w.key("cmd+v")
        until(lambda: "it broke" in "".join(tabs(w)[1]["screen"]), "the error is not copied")


def us57_old_tabs_go_on_when_seen():
    with Claude({"A/a.txt": ""}) as w:
        for _ in range(3):
            w.claude()
        until(lambda: [t["state"] for t in tabs(w)] == ["turn"] * 3, "not their turn")
        w.do('click "lower:left:tab:1"')
        until(lambda: tabs(w)[0]["front"], "not in front")
        time.sleep(0.5)
        began = len(list((w.folder / "claude").iterdir()))
        w.quit()
        w.start()
        until(lambda: tabs(w)[0]["state"] == "turn", "the tab in view does not go on")  # AC1
        time.sleep(1)
        equal([bool(t["pid"]) for t in tabs(w)], [True, False, False])  # AC2
        equal(len(list((w.folder / "claude").iterdir())), began + 1)
        w.do('click "left:row:A"')
        w.key("cmd+j")  # AC1: hidden and shown again, it goes on as before
        w.key("cmd+j")
        equal([bool(t["pid"]) for t in tabs(w)], [True, False, False])
        w.do('click "lower:left:tab:3"')
        until(lambda: tabs(w)[2]["state"] == "turn", "a click does not go on")
        equal(bool(tabs(w)[1]["pid"]), False)
        # AC4: closing old tabs in a row starts none of them.
        w.quit()
        w.start()
        until(lambda: tabs(w)[2]["state"] == "turn", "the last one does not go on")
        began = len(list((w.folder / "claude").iterdir()))
        w.do('click "lower:left:tab:3:close"', 'click "lower:left:tab:2:close"')
        until(lambda: len(tabs(w)) == 1 and tabs(w)[0]["pid"], "the one that is left does not go on")
        until(lambda: tabs(w)[0]["state"] == "turn", "not its turn")
        equal(len(list((w.folder / "claude").iterdir())), began + 1)


def us57_hidden_area():
    with Claude() as w:
        w.claude()
        until(lambda: tabs(w)[0]["state"] == "turn", "not its turn")
        w.key("cmd+j")
        until(lambda: not lower(w)["shown"], "still shown")
        time.sleep(0.5)
        w.quit()
        w.start()
        time.sleep(1)
        equal(tabs(w)[0]["pid"], None)
        w.key("cmd+j")
        until(lambda: tabs(w)[0]["pid"], "it does not go on when the area opens")


def names(w, half=0):
    return [t["title"] for t in lower(w)["halves"][half]["tabs"]]


def us58_drag_a_tab():
    with Werf({"A/a.txt": ""}) as w:
        w.key("cmd+j")
        only_terminal(w)
        shell(w)
        w.do('click "lower:left:content"')
        for n in (1, 2):
            w.key("cmd+t")
            shell(w, index=n)
        for n in (1, 2, 3):
            rename(w, f"t{n}", n)
            w.key("return")
            until(lambda: names(w)[n - 1] == f"t{n}", "no name")
        pids = {t["title"]: t["pid"] for t in tabs(w)}
        w.do('drag "lower:left:tab:1" "lower:left:tab:3" 0.9')  # AC1
        until(lambda: names(w) == ["t2", "t3", "t1"], f"not behind: {names(w)}")
        equal([t["title"] for t in tabs(w) if t["front"]], ["t3"])  # the same tab stays in front
        w.do('drag "lower:left:tab:3" "lower:left:tab:2" 0.1')
        until(lambda: names(w) == ["t2", "t1", "t3"], f"not between: {names(w)}")
        w.do('drag "lower:left:tab:1" "lower:left:tab:1" 0.9')  # AC4: its own place
        w.do('drag "lower:left:tab:1" "left:list"')
        equal(names(w), ["t2", "t1", "t3"])
        # AC2: to the other half, with its program.
        w.do('click "lower:left:split"')
        until(lambda: len(lower(w)["halves"]) == 2, "one half")
        shell(w, half=1)
        w.do('drag "lower:left:tab:2" "lower:right:content"')
        until(lambda: names(w) == ["t2", "t3"] and names(w, 1)[1:] == ["t1"], f"not in the other half: {names(w)} {names(w, 1)}")
        moved = lower(w)["halves"][1]["tabs"][1]
        equal((moved["pid"], moved["front"]), (pids["t1"], True))
        w.do("type pwd", "key return")  # it has the keyboard, and its screen is there
        until(lambda: str(w.home) in "".join(lower(w)["halves"][1]["tabs"][1]["screen"]), "the moved tab has no screen")
        # AC3
        time.sleep(0.5)
        w.quit()
        w.start()
        equal((names(w), names(w, 1)[1:]), (["t2", "t3"], ["t1"]))
        # AC5: the last tab of a half takes the half along.
        w.do('drag "lower:left:tab:1" "lower:right:tab:1" 0.1')
        w.do('drag "lower:left:tab:1" "lower:right:tab:1" 0.1')
        until(lambda: len(lower(w)["halves"]) == 1 and names(w)[:2] == ["t3", "t2"], "the empty half stays")
        # A file still lands on a tab.
        until(lambda: tabs(w)[0]["pid"], "no shell")


def us58_pane_tabs():
    with Werf({"A/a.txt": "", "B/b.txt": ""}) as w:
        for name in "AB":
            w.do(f'menu "left:row:{name}"', "press context:cmd.openNewTab", "wait left:tab:2")
            w.do('click "left:tab:1"', "wait left:row:A")
        def folders():
            return [pathlib.Path(t["folder"]).name for t in w.pane("left")["tabs"]]
        until(lambda: len(folders()) == 3, "no tabs")
        old = folders()
        w.do('drag "left:tab:1" "left:tab:3" 0.9')
        until(lambda: folders() == old[1:] + old[:1], f"not behind: {folders()}")
        equal([t["front"] for t in w.pane("left")["tabs"]], [False, False, True])
        w.do('drag "left:tab:1" "right:list"')
        equal(folders(), old[1:] + old[:1])


def us17_not_installed():
    with Werf() as w:
        w.key("cmd+opt+j")
        w.says("low.noClaudeCode")
        equal(lower(w)["shown"], False)

QUERIES = {
    "where the cursor is": "\x1b[6n", "how it is": "\x1b[5n", "its title": "\x1b]2;touch evil\x07\x1b[21t", "its kind": "\x1b[c\x1b[>c\x1b[=c",
    "its size": "\x1b[18t\x1b[14t", "a colour": "\x1b]10;?\x07\x1b]4;1;?\x07", "a setting": "\x1bP$qm\x1b\\\x1b[?2026$p", "the clipboard": "\x1b]52;c;?\x07",
    "its keys": "\x1b[?u", "a checksum": "\x1b[1;1;1;1;1;1*y", "its version": "\x1b[>q", "Enter": "\x05",
}


# A program that takes the keys itself, as an editor does, and waits for the answer.
ASKS = """stty raw -echo; printf '\\033[6n'; c=; until [ "$c" = R ]; do c=$(dd bs=1 count=1 2>/dev/null); done; stty sane; echo answe''red"""


def us44_a_file_with_queries():
    """AC13: what a file asks of the terminal does not end up at the prompt. A program that asks still gets its answer."""
    with Werf({f"{n}.txt": text for n, text in enumerate(QUERIES.values())} | {"asks": ASKS}) as w:
        w.key("cmd+j")
        shell(w)
        def last():
            return screen(w).rstrip("\n").splitlines()[-1].strip()
        def show():
            prompt, wrong = last(), {}
            for n, name in enumerate(QUERIES):
                w.do("type clear", "key return")
                time.sleep(0.2)
                w.do(f'type "cat {n}.txt; echo do"', f'type "ne{n}"', "key return")
                until(lambda: f"done{n}" in screen(w), f"no end of {name}")
                time.sleep(0.3)
                if last() != prompt: wrong[name] = last()
                w.key("ctrl+c")
            equal(wrong, {})
        show()
        assert not w.path("evil").exists()
        w.do('type "sh asks"', "key return")
        until(lambda: "answered" in screen(w), "a program that reads the keys gets no answer")
        # The shell of macOS before zsh has another way to read a line.
        w.do('type "exec bash --norc"', "key return")
        until(lambda: last().startswith("bash"), screen(w))
        show()


def clip(w, script):
    """Fills the clipboard of the stage, never that of the Mac."""
    if not IS_STAGE:
        raise Failed("only on the stage: elsewhere this would use the clipboard of the Mac")
    code = f'''ObjC.import("AppKit"); const b = $.NSPasteboard.pasteboardWithName("werf-stage-{w.app.pid}"); b.clearContents; {script}; b.types.count'''
    done = subprocess.run(["osascript", "-l", "JavaScript", "-e", code], capture_output=True, text=True)
    assert done.returncode == 0 and int(done.stdout) > 0, done.stderr or "nothing on the clipboard"


IMAGE = '''const i = $.NSImage.imageNamed("NSFolder"); b.setDataForType(i.TIFFRepresentation, "public.tiff")'''


def files(*paths):
    return "b.writeObjects($(" + json.dumps([str(p) for p in paths]) + ".map(p => $.NSURL.fileURLWithPath(p))))"


def titles(w):
    return [t.get("title") for t in tabs(w)]


def rename(w, name, tab=1):
    w.do(f'double "lower:left:tab:{tab}"', 'wait "lower.rename.field"', "key cmd+a", "key delete")
    if name:
        w.do(f"type {name}")


def us54_rename_a_tab():
    with Claude({"A/a.txt": ""}) as w:
        s = w.claude()
        until(lambda: tabs(w)[0]["state"] == "turn", "not its turn")
        equal(titles(w), ["Claude: Home"])
        s.status("idle", name="Status of the project")  # AC1
        until(lambda: titles(w) == ["Status of the project"], "no session name")
        before = s.typed
        rename(w, "Kade")  # AC2
        w.key("return")
        until(lambda: titles(w) == ["Kade"], f"not renamed: {titles(w)}")
        w.missing("lower.rename.field")
        s.status("idle", name="Another name")
        time.sleep(1)
        equal(titles(w), ["Kade"])
        equal(s.typed, before)
        w.do("type x")  # the session has the keyboard again
        until(lambda: s.typed == before + "x", f"no keyboard: {s.typed!r}")
        rename(w, "Wrong")  # AC5
        w.key("esc")
        w.missing("lower.rename.field")
        equal(titles(w), ["Kade"])
        w.quit()  # AC3
        w.start()
        equal(titles(w), ["Kade"])
        rename(w, "")  # AC4
        w.key("return")
        until(lambda: titles(w) == ["Another name"], f"not automatic: {titles(w)}")


def us54_other_ways():
    with Werf({"A/a.txt": ""}) as w:
        w.key("cmd+j")
        shell(w)
        only_terminal(w)
        rename(w, "Server")  # a click somewhere else keeps the name
        w.do('click "left:row:A"')
        until(lambda: titles(w) == ["Server"], f"not renamed: {titles(w)}")
        w.do('double "left:row:A"')
        pwd(w, w.path("A"))
        equal(titles(w), ["Server"])
        # AC6: from the right-click menu.
        w.do('menu "lower:left:tab:1"', 'press "context:cmd.renameTab"', 'wait "lower.rename.field"')
        w.key("return")
        w.missing("lower.rename.field")
        equal(titles(w), ["Server"])
        # From the keyboard alone, with the one bar.
        w.do('click "lower:left:content"')
        w.key("cmd+k")
        w.do('type ">Rename Tab"', 'expect "bar.line:1" "Rename Tab"')
        w.key("return")
        w.do('wait "lower.rename.field"')
        w.key("esc")


def us55_paste_in_claude():
    with Claude({"A/a b.txt": "", "A/c.png": ""}) as w:
        s = w.claude()
        until(lambda: tabs(w)[0]["state"] == "turn", "not its turn")
        w.do('click "lower:left:content"')
        clip(w, IMAGE)  # AC1
        w.key("cmd+v")
        until(lambda: s.typed == "\x16", f"no image key: {s.typed!r}")
        clip(w, files(w.path("A/a b.txt"), w.path("A/c.png")))  # AC2
        w.key("cmd+v")
        until(lambda: "c.png'" in s.typed, f"no paths: {s.typed!r}")
        assert s.typed.startswith("\x16\x1b[200~'") and str(w.path("A/a b.txt")) in s.typed and "\r" not in s.typed, s.typed
        before = s.typed
        clip(w, '''b.setStringForType("plain words", "public.utf8-plain-text"); const i = $.NSImage.imageNamed("NSFolder"); b.setDataForType(i.TIFFRepresentation, "public.tiff")''')
        w.key("cmd+v")  # AC3: text goes before a picture of it
        until(lambda: s.typed == before + "\x1b[200~plain words\x1b[201~", f"no text: {s.typed!r}")
        before = s.typed
        s.status("waiting", waitingFor="permission prompt")  # AC4
        until(lambda: tabs(w)[0]["state"] == "asks", "does not ask")
        clip(w, files(w.path("A/a b.txt")))
        w.key("cmd+v")
        w.says("low.asksCopied.one")
        equal(s.typed, before)


def us55_paste_in_a_terminal():
    with Werf({"A/a b.txt": ""}) as w:
        w.key("cmd+j")
        shell(w)
        w.do('click "lower:left:content"')
        before = screen(w)
        clip(w, IMAGE)  # AC5
        w.key("cmd+v")
        w.says("low.imageOnlyClaude")
        equal(screen(w), before)
        clip(w, files(w.path("A/a b.txt")))  # AC2
        w.key("cmd+v")
        until(lambda: "a b.txt'" in screen(w).replace("\n", ""), "no path")


def calls(w):
    return [(t["call"], t["glowMoves"]) for t in tabs(w)]


def us56_a_tab_that_needs_me():
    with Claude({"A/a.txt": ""}) as w:
        s = w.claude()
        until(lambda: tabs(w)[0]["state"] == "turn", "not its turn")
        equal(calls(w), [(None, None)])  # a session that just started calls nobody
        w.do('click "left:row:A"')
        s.status("waiting", waitingFor="permission prompt")
        until(lambda: calls(w) == [("asks", True)], f"does not glow: {calls(w)}")  # AC1
        w.expect("lower:left:tab:1", "asks you")
        w.do('click "lower:left:content"')
        until(lambda: calls(w) == [("asksHere", None)], f"still glows: {calls(w)}")  # AC2
        w.do('click "left:row:A"')
        until(lambda: calls(w) == [("asks", True)], "does not glow again")
        s.status("busy")
        until(lambda: calls(w) == [(None, None)], "glows without a question")  # AC1
        # AC3: ready behind another tab.
        w.do('click "lower:left:content"')
        w.key("cmd+t")
        until(lambda: len(tabs(w)) == 2 and tabs(w)[1]["front"], "no second tab")
        s.status("idle")
        until(lambda: calls(w)[0] == ("ready", None), f"does not say it is ready: {calls(w)}")
        w.expect("lower:left:tab:1", "your turn")
        w.do('click "lower:left:tab:1"')
        until(lambda: calls(w)[0] == (None, None), "still says it is ready")
        w.do('click "lower:left:tab:2"')
        time.sleep(0.5)
        equal(calls(w)[0], (None, None))
        # AC4
        w.world(reduceMotion=True)
        s.status("waiting", waitingFor="permission prompt")
        until(lambda: calls(w)[0] == ("asks", False), f"moves, or no light: {calls(w)}")
        # The click goes through the light.
        w.do('click "lower:left:tab:1"')
        until(lambda: tabs(w)[0]["front"] and calls(w)[0] == ("asksHere", None), "the tab does not open")


def us56_ready_in_view():
    with Claude({"A/a.txt": ""}) as w:
        s = w.claude()
        s.status("busy")
        until(lambda: tabs(w)[0]["state"] == "working", "not working")
        s.status("idle")
        until(lambda: tabs(w)[0]["state"] == "turn", "not its turn")
        equal(calls(w), [(None, None)])


# US-62


def ws(w):
    return (w.config("workspaces") or {"entries": []})["entries"]


def save_workspace(w, name, number=1):
    w.do('click "side.newWorkspace.aria"', "wait ws.name", f'type "{name}"')
    w.key("return")
    w.do(f"wait sidebar:workspaces:{number}")


def close_tabs(w):
    for _ in range(9):
        if not lower(w)["shown"] or not tabs(w):
            return
        w.do('click "lower:left:tab:1:close"')
        time.sleep(0.3)
        if "low.end.go" in w.ids("low.end.go"):
            w.do("press low.end.go")
        time.sleep(0.3)


def us62_a_project_with_its_tabs():
    with Claude({"Boat/a.txt": "", "Van/v.txt": ""}) as w:
        w.do('double "left:row:Boat"', "wait left:row:a.txt")
        w.key("cmd+j")
        only_terminal(w)
        shell(w)
        w.claude()
        until(lambda: tabs(w)[-1]["state"] == "turn", "not its turn")
        rename(w, "Rig", 2)
        w.key("return")
        until(lambda: names(w)[1] == "Rig", "no name")
        save_workspace(w, "Boat")  # AC1
        w.says("ws.savedOne.tabs" if not w.pane("right")["shown"] else "ws.saved.tabs", name="Boat", left="Boat", right="Downloads", n="2")
        items = ws(w)[0]["items"]
        equal([i["tab"] for i in items], ["terminal", "claude"])
        talk = items[1]["conversation"]
        w.do('click "sidebar:workspaces:1:fold"', 'expect "sidebar:workspaces:1:item:2" "Rig"')
        # AC3: open tabs only come to the front.
        w.do('click "lower:left:tab:1"')
        pids = [t["pid"] for t in tabs(w)]
        w.key("ctrl+cmd+1")
        time.sleep(0.6)
        equal([t["pid"] for t in tabs(w)], pids)
        # AC2: after they were closed, both come back, and the session goes on when it is seen.
        close_tabs(w)
        w.do('click "places:1"', "wait left:row:Van", 'double "left:row:Van"', "wait left:row:v.txt")
        w.key("ctrl+cmd+1")  # AC5
        w.do("wait left:row:a.txt")
        until(lambda: names(w)[-1:] == ["Rig"] and len(tabs(w)) == 2, f"not both: {lower(w)}")
        shell(w)
        pwd(w, w.path("Boat"))
        w.do('click "sidebar:workspaces:1:item:2"')
        until(lambda: tabs(w)[1]["state"] == "turn" and tabs(w)[1]["front"], "the session does not go on")
        equal(ws(w)[0]["items"][1]["conversation"], talk)
        assert any(talk in p.read_text() for p in (w.folder / "claude").rglob("*") if p.is_file()), "another conversation"
        # AC4: kept or not, from the menu of the tab.
        w.do('menu "lower:left:tab:1"', "press context:low.keepIn:1")
        until(lambda: [i["tab"] for i in ws(w)[0]["items"]] == ["claude"], "still kept")
        equal(len(tabs(w)), 2)
        w.do('menu "lower:left:tab:1"', "press context:low.keepIn:1")
        until(lambda: [i["tab"] for i in ws(w)[0]["items"]] == ["claude", "terminal"], "not kept")


def us62_name_folder_and_keys():
    with Werf({"Boat/a.txt": "", "Van/v.txt": ""}) as w:
        w.do('double "left:row:Boat"', "wait left:row:a.txt")
        w.key("cmd+j")
        only_terminal(w)
        shell(w)
        save_workspace(w, "Boat")
        rename(w, "Tides", 1)  # AC6: a new name goes along
        w.key("return")
        until(lambda: ws(w)[0]["items"][0].get("name") == "Tides", "the old name")
        w.do('click "places:1"', "wait left:row:Van", 'double "left:row:Van"', "wait left:row:v.txt")
        time.sleep(0.8)
        equal(ws(w)[0]["items"][0]["folder"], str(w.path("Boat")))  # the terminal went along, the workspace did not
        save_workspace(w, "Van", 2)
        w.key("ctrl+cmd+1")
        w.do("wait left:row:a.txt")
        w.key("ctrl+cmd+2")
        w.do("wait left:row:v.txt")
        w.key("ctrl+cmd+3")  # nothing there
        w.do("press menu:cmd.workspace1", "wait left:row:a.txt")
        w.quit()  # AC7: the folder of a tab went away
        w.path("Boat").rename(w.path("Boat2"))
        w.start()
        w.do('click "sidebar:workspaces:1:fold"', 'expect "sidebar:workspaces:1:item:1" "missing"')
