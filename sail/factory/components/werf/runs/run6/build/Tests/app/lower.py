"""US-16 and US-17: terminals and Claude in the lower area."""
import os, time
from werf import Werf, Failed, equal, until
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
        equal(tabs(w)[0]["state"], "ended")
        equal(len(list((w.folder / "claude").iterdir())), 1)
        w.expect("lower:left:quiet", "stopped when Werf quit")  # AC7
        w.do('press "lower:left:continue"')
        pid = until(lambda: tabs(w)[0]["pid"], "it does not start")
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
        (w.folder / "unknown").write_text("after-clear")
        w.do('click "lower:left:content"')
        w.key("return")
        w.expect("lower:left:quiet", "cannot be continued")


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
