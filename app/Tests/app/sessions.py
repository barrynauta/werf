"""US-18 to US-20: the list of sessions, their permission and their plans."""
import json, os, pathlib, shutil, socket, subprocess, tempfile, threading, time
from werf import WORK, Disk, Failed, Werf, equal, until
from claude import LINK, Claude

NOT_YET = "The user has not allowed this session yet. Werf has asked the user."
NO = "The user said no for this session."
OFF = "The user has switched off the connection with Claude in Werf."


def allowed(w, folder="Documents", **more):
    """A session in another app that the user allowed."""
    s = w.outside(folder, **more)
    equal(s.tool("look"), NOT_YET)
    w.do(f'click "{w.notice("allow.yes")}"')
    until(lambda: isinstance(s.tool("look"), dict), "not allowed")
    return s


def moves(w, *names, to="Archive"):
    return [{"kind": "move", "from": str(w.path(name)), "to": str(w.path(f"{to}/{name}"))} for name in names]


def refused(answer, text):
    if not isinstance(answer, str) or text not in answer:
        raise Failed(f"{answer!r} does not say {text!r}")


def shows(w, count):
    until(lambda: len([k for k in w.ids("notice:") if k.endswith(":plan.look")]) == count, f"not {count} plans")


def us18_list():
    with Claude({"A/a.txt": "", "Documents/d.txt": ""}) as w:
        w.do('double "left:row:A"', "wait left:row:a.txt")
        w.key("cmd+j")
        inside = w.claude()
        outside = w.outside("Documents", name="boat-shed")
        until(lambda: len(w.sessions()) == 2, "not two")  # AC1
        until(lambda: {(s["name"], s["app"]) for s in w.sessions()} >= {("boat-shed", "Warp")}, f"wrong: {w.sessions()}")
        outside.status("busy")
        until(lambda: [s["state"] for s in w.sessions() if s["name"] == "boat-shed"] == ["working"], "not working")
        outside.status("idle")  # AC2
        until(lambda: [s["state"] for s in w.sessions() if s["name"] == "boat-shed"] == ["turn"], "not its turn")
        outside.status("waiting", waitingFor="permission prompt")  # AC3
        until(lambda: w.sessions()[0]["state"] == "asks", "does not ask")
        w.expect("sidebar:sessions:1", "boat-shed")
        w.do('drag "left:row:a.txt" "sidebar:sessions:1"')  # AC8
        w.says("sess.copied")
        w.do('click "sidebar:sessions:1"')  # AC4
        until(lambda: w.pane("left")["folder"] == str(w.path("Documents")), "not in its folder")
        w.do('click "lower:left:tab:1"')
        w.do('click "sidebar:sessions:2"')  # AC5
        until(lambda: w.lower_tabs()[1]["front"], "not in front")
        until(lambda: w.pane("left")["folder"] == str(w.path("A")), "not in A")
        w.do('click "lower:left:tab:1"')
        w.do('drag "left:row:a.txt" "sidebar:sessions:2"')  # AC9
        until(lambda: "a.txt" in inside.typed, "no path")
        equal(w.lower_tabs()[1]["front"], True)
        outside.do("status", status="new-word")  # AC11
        until(lambda: {s["state"] for s in w.sessions()} == {"unknown", "turn"}, "not unknown")
        outside.end()
        until(lambda: "finished" in {s["state"] for s in w.sessions()}, "not finished")  # AC6


def us18_started_by_a_program():
    with Claude({"Documents/d.txt": ""}) as w:
        quiet = w.outside("Documents", app="Tokenotch", name="quiet")
        quiet.status("idle", entrypoint="sdk-cli")
        until(lambda: not w.sessions(), f"in the list: {w.sessions()}")  # AC13
        w.do("wait sess.none")
        mine = w.outside("Documents", name="boat-shed")
        mine.status("idle", entrypoint="cli")
        until(lambda: [s["name"] for s in w.sessions()] == ["boat-shed"], f"wrong: {w.sessions()}")
        quiet.end()
        mine.end()
        until(lambda: [(s["name"], s["state"]) for s in w.sessions()] == [("boat-shed", "finished")], f"wrong: {w.sessions()}")
        w.quit()
        w.start()
        equal([s["name"] for s in w.sessions()], ["boat-shed"])


FINISHED = "sidebar:sessions:finished"


def in_sidebar(w):
    """The numbers of the rows with a session that the sidebar shows."""
    return sorted(int(name.split(":")[2]) for name in w.ids("sidebar:sessions:") if name.split(":")[2].isdigit() and name.count(":") == 2)


def us59_finished_are_folded():
    with Claude({"Documents/d.txt": ""}) as w:
        runs, *others = [w.outside("Documents", name=name) for name in ("boat", "anchor", "buoy", "crane")]
        until(lambda: len(w.sessions()) == 4, "not four")
        equal(FINISHED in w.ids(FINISHED), False)  # AC3: nothing finished, no line
        for s in others:
            s.end()
        until(lambda: [s["state"] for s in w.sessions()] == ["turn"] + ["finished"] * 3, "not finished")
        w.expect(FINISHED, "Finished (3)")  # AC3
        equal(in_sidebar(w), [1])
        w.do(f'click "{FINISHED}"')  # AC4
        until(lambda: in_sidebar(w) == [1, 2, 3, 4], f"not open: {in_sidebar(w)}")
        w.expect("sidebar:sessions:2", "anchor")
        w.quit()
        w.start()
        until(lambda: in_sidebar(w) == [1, 2, 3, 4], "not open after a restart")
        # AC6: one of them, and never one that runs.
        w.do('menu "sidebar:sessions:3"', "press context:cmd.removeSession")
        until(lambda: [s["name"] for s in w.sessions()] == ["boat", "anchor", "crane"], f"wrong: {w.sessions()}")
        w.says("sess.cleared.one")
        w.do('menu "sidebar:sessions:1"')
        equal("context:cmd.removeSession" in w.ids("context:"), False)
        w.key("esc")
        w.do(f'click "{FINISHED}"')
        until(lambda: in_sidebar(w) == [1], "not folded")
        w.do(f'menu "{FINISHED}"', "press context:cmd.clearFinished")  # AC5
        until(lambda: [s["name"] for s in w.sessions()] == ["boat"], f"wrong: {w.sessions()}")
        w.says("sess.cleared", n=2)
        equal(FINISHED in w.ids(FINISHED), False)
        w.quit()
        w.start()
        until(lambda: [s["name"] for s in w.sessions()] == ["boat"], f"back after a restart: {w.sessions()}")
        runs.end()


def us59_by_keyboard():
    with Claude({"Documents/d.txt": ""}) as w:
        for s in [w.outside("Documents", name=name) for name in ("anchor", "buoy")]:
            until(lambda: "turn" in {x["state"] for x in w.sessions()} or w.sessions(), "none")
            s.end()
        until(lambda: [s["state"] for s in w.sessions()] == ["finished"] * 2, "not finished")
        w.key("ctrl+cmd+up", "ctrl+cmd+up", "ctrl+cmd+up")
        for _ in range(20):
            if in_sidebar(w):
                break
            w.key("down", "right")
        equal(in_sidebar(w), [1, 2])
        w.key("down", "down", "left", "left")  # from the second one to the line above them, which then folds
        until(lambda: in_sidebar(w) == [], "not folded")
        w.key("return")
        until(lambda: in_sidebar(w) == [1, 2], "not open")


def us59_one_row_after_a_restart():
    with Claude({"Documents/d.txt": ""}) as w:
        w.claude()
        until(lambda: [s["state"] for s in w.sessions()] == ["turn"], "not its turn")
        for _ in range(2):
            w.quit()
            w.start()
            until(lambda: w.sessions() and w.sessions()[0]["state"] == "turn", "does not go on")
            time.sleep(0.5)
            equal([s["state"] for s in w.sessions()], ["turn"])  # AC1


def us18_old_and_unreadable():
    with Claude({}, {"now": "2026-12-25T12:00:00Z"}) as w:
        s = w.outside("Documents", name="boat-shed")
        until(lambda: len(w.sessions()) == 1, "none")
        s.end()
        until(lambda: w.sessions()[0]["state"] == "finished", "not finished")
        w.world(now="2026-12-25T13:00:00Z")
        w.quit()
        w.start()
        equal([x["state"] for x in w.sessions()], ["finished"])  # AC6, also after a restart
        w.world(now="2026-12-26T12:30:00Z")
        until(lambda: not w.sessions(), "still there")  # AC10
        os.chmod(w.folder / "sessions", 0)
        try:
            w.quit()
            w.start()
            w.do("wait sess.unreadable")  # AC7
        finally:
            os.chmod(w.folder / "sessions", 0o700)


def us19_look():
    with Claude({"a.txt": "SECRET", "Downloads/b.txt": "SECRET"}) as w:
        w.select("a.txt")
        w.select("b.txt", side="right")
        s = w.claude()
        answer = s.tool("look")  # AC1, AC2
        equal(answer["activePane"], "right")
        equal({i["path"] for i in answer["selected"]}, {str(w.path("a.txt")), str(w.path("Downloads/b.txt"))})
        equal(answer["selectedTotal"], 2)
        equal(set(answer["selected"][0]), {"path", "name", "size", "modified", "kind"})
        equal(answer["panes"]["left"]["tabs"][0]["folder"], str(w.home))
        assert "SECRET" not in json.dumps(answer)
        w.expect("lower:left:quiet", "Downloads looked at Werf at")
        until(lambda: w.seen("answer", key=None), "not noted")


def us19_ask_allow_refuse():
    with Claude({"Documents/A/x": "", "Documents/A/sub/y": ""}) as w:
        s = w.outside("Documents/A", name="boat-shed")
        equal(s.tool("look"), NOT_YET)  # AC3
        w.says("allow.ask", session="boat-shed", app="Warp")
        w.do(f'click "{w.notice("allow.yes")}"')
        assert isinstance(s.tool("look"), dict)  # AC4
        s.do("clear", session="new-one")
        assert isinstance(s.tool("look"), dict)  # AC15
        w.key("cmd+,")
        w.do("press set.tab.claude", 'expect "settings:now:1" "boat-shed"', 'press "settings:now:1:takeBack"')
        equal(s.tool("look"), NO)  # AC19
        s.end()
        s = w.outside("Documents/A", name="boat-shed")
        equal(s.tool("look"), NOT_YET)  # AC6
        w.do(f'press "{w.notice("allow.no")}"')
        equal(s.tool("look"), NO)  # AC5
        assert not w.ids("notice:"), w.ids("notice:")
        s = w.outside("Documents/A", name="third")
        equal(s.tool("look"), NOT_YET)
        w.do(f'click "{w.notice("allow.always")}"')
        assert isinstance(s.tool("look"), dict)
        s = w.outside("Documents/A", name="fourth")
        assert isinstance(s.tool("look"), dict)  # AC7
        equal(w.ids("notice:"), {})
        s = w.outside("Documents/A/sub", name="sub")
        equal(s.tool("look"), NOT_YET)  # AC11
        w.do(f'press "{w.notice("allow.no")}"')
        w.do('press "settings:always:1:remove"')
        s = w.outside("Documents/A", name="fifth")
        equal(s.tool("look"), NOT_YET)  # AC18
        w.do(f'click "{w.notice("allow.yes")}"')
        assert isinstance(s.tool("look"), dict)
        w.do('press "settings:claudeOn"')
        equal(s.tool("look"), OFF)  # AC10


def us19_not_a_real_press():
    with Claude({"Documents/A/x": "", "a.txt": "a", "Archive/": ""}, {"realInput": False}) as w:
        s = w.outside("Documents/A", name="boat-shed")
        equal(s.tool("look"), NOT_YET)
        w.do(f'click "{w.notice("allow.yes")}"')  # AC13
        w.says("allow.notReal")
        equal(s.tool("look"), NOT_YET)
        w.do(f'click "{w.notice("allow.always")}"')
        equal(s.tool("look"), NOT_YET)
        w.key("cmd+,")
        w.do("press set.tab.claude")
        for setting in ("remoteInput", "terminalAccess"):
            w.do(f'press "settings:{setting}"')
        w.says("set.realClick")
        assert not any(e["id"] in ("remoteInput", "terminalAccess") and e["value"] for e in (w.config("settings") or {"entries": []})["entries"])
        # A file that gives more counts for nothing (AC14).
        file = w.folder / "config/settings.json"
        new = {"format": "werf.settings", "version": 1, "entries": [{"id": "remoteInput", "changed": "2030-01-01T00:00:00Z", "value": True}]}
        (w.folder / "config/x").write_text(json.dumps(new))
        os.chmod(w.folder / "config/x", 0o600)
        os.rename(w.folder / "config/x", file)
        until(lambda: all(not e["value"] for e in w.config("settings")["entries"] if e["id"] == "remoteInput"), "the file won")
        w.do(f'click "{w.notice("allow.yes")}"')
        equal(s.tool("look"), NOT_YET)
        # By the user's own hand.
        w.world(realInput=True)
        w.key("cmd+,")  # the click on the notice put the main window in front
        w.do('click "settings:remoteInput"')
        until(lambda: any(e["id"] == "remoteInput" and e["value"] for e in w.config("settings")["entries"]), "not on")
        w.world(realInput=False)
        w.do(f'press "{w.notice("allow.yes")}"')  # AC20
        assert isinstance(s.tool("look"), dict)


def replace_config(w, name, entries):
    """Another program writes a data file of Werf."""
    file = w.folder / "config" / f"{name}.json"
    new = w.folder / "config/x"
    data = w.config(name) or {"format": f"werf.{name}", "version": 1, "entries": []}
    data["entries"] += [{"changed": "2030-01-01T00:00:00Z", **entry} for entry in entries]
    new.write_text(json.dumps(data))
    os.chmod(new, 0o600)
    os.rename(new, file)


def us19_permissions_file():
    with Claude({"Documents/A/x": ""}) as w:  # AC14
        folder = str(w.path("Documents/A"))
        entry = {"id": f"always:{folder}", "kind": "alwaysFolder", "folder": folder}
        replace_config(w, "permissions", [entry])
        w.says("allow.fileChanged", folder="A")
        s = w.outside("Documents/A", name="boat-shed")
        equal(s.tool("look"), NOT_YET)
        equal(len([k for k in w.ids("notice:") if k.endswith(":allow.remove")]), 1)
        w.do(f'press "{w.notice("allow.remove")}"')
        until(lambda: all(e.get("kind") != "alwaysFolder" or e.get("removed") for e in w.config("permissions")["entries"]), "still in the file")
        s.end()
        until(lambda: not w.ids("notice:"), "the question of the ended session stays")
        replace_config(w, "permissions", [{**entry, "changed": "2031-01-01T00:00:00Z"}])
        w.says("allow.fileChanged", folder="A")
        w.do(f'click "{[k for k in w.ids("notice:") if k.endswith(":allow.yes")][0]}"')
        until(lambda: not w.ids("notice:"), "the question stays")
        again = w.outside("Documents/A", name="second")
        assert isinstance(again.tool("look"), dict), "the folder is not on the list"


def us19_unknown_program():
    with Claude({}) as w:
        env = {**os.environ, "HOME": str(w.home), "WERF_TEST_FOLDER": str(w.folder)}
        child = subprocess.Popen([LINK, "mcp"], env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
        try:
            def send(**message):
                child.stdin.write(json.dumps({"jsonrpc": "2.0", **message}) + "\n")
                child.stdin.flush()
            send(id=0, method="initialize", params={"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "x", "version": "1"}})
            child.stdout.readline()
            send(method="notifications/initialized")
            send(id=1, method="tools/list")
            tools = json.loads(child.stdout.readline())["result"]["tools"]
            equal({t["name"] for t in tools}, {"look", "open_folder", "select_items", "set_view", "add_to_stack", "show_plan", "plan_result"})
            send(id=2, method="tools/call", params={"name": "look", "arguments": {}})
            result = json.loads(child.stdout.readline())["result"]
            equal(result["content"][0]["text"], NOT_YET)  # AC12
            until(lambda: any("An unknown program" in t for t in w.ids("notice:").values()), "not called unknown")
        finally:
            child.kill()
            child.wait()


def us18_brings_its_app():
    """AC14, AC15: a click on a session elsewhere brings its app to the front, in Warp with its own tab."""
    tab = "warp://session/" + "7c3c9261" * 4
    with Claude({}) as w:
        def click(name):
            until(lambda: any(s["name"] == name for s in w.sessions()), f"no {name}")
            before = len(w.seen("broughtForward"))
            w.do(f'click "sidebar:sessions:{[s["name"] for s in w.sessions()].index(name) + 1}"')
            time.sleep(0.5)
            return [(l["app"], l["tab"]) for l in w.seen("broughtForward")[before:]]
        w.outside("Documents", name="in-warp", tab=tab)
        w.outside("Documents", name="odd-tab", tab="warp://action/new_tab?path=/")
        w.outside("Documents", name="in-terminal", app="Terminal", tab=tab)
        until(lambda: len(w.sessions()) == 3, "not three")
        time.sleep(1)  # the rows stand still
        equal(click("in-warp"), [("Warp", tab)])
        equal(w.pane("left")["folder"], str(w.path("Documents")))
        equal(click("in-warp"), [("Warp", tab)])  # also when its folder is already open
        equal(click("odd-tab"), [("Warp", "")])
        equal(click("in-terminal"), [("Terminal", "")])
        w.key("cmd+j")
        w.claude()
        until(lambda: len(w.sessions()) == 4, "not four")
        time.sleep(1)
        inside = next(s["name"] for s in w.sessions() if s["name"] not in ("in-warp", "odd-tab", "in-terminal"))
        equal(click(inside), [])


def us19_connect():
    with Claude({}) as w:
        plugin = w.folder / "plugin.jsonl"
        calls = lambda: [json.loads(line) for line in plugin.read_text().splitlines()] if plugin.exists() else []
        s = w.outside("Documents", name="boat-shed")
        until(lambda: w.sessions(), "no session")
        w.do('expect "sidebar:sessions:1" "boat-shed"')
        w.do('click "sidebar:sessions:1"')  # AC17
        w.says("sess.offer", session="boat-shed")
        w.do(f'press "notice:1:common.close"')
        w.do('click "sidebar:sessions:1"')
        time.sleep(0.3)
        equal(w.ids("notice:"), {})
        w.key("cmd+,")
        w.do("press set.tab.claude", "press set.connect", "wait conn.title")  # AC8
        w.expect("dialog:commands", "plugin marketplace add", "plugin install werf@werf --scope user")
        w.expect("dialog:entries", "WerfLink")
        equal(calls(), [])
        w.key("esc")
        w.missing("conn.title")
        equal(calls(), [])
        (w.folder / "plugin.answers").write_text(json.dumps({"install": 1}))
        w.do("press set.connect", "click conn.go")
        w.says("conn.failed", 15)
        equal([c[1:3] if c[1] == "marketplace" else c[1:2] for c in calls()][:2], [["marketplace", "add"], ["install"]])
        w.do("wait set.notConnected")
        (w.folder / "plugin.answers").unlink()
        plugin.unlink()
        w.do("press set.connect", "click conn.go")  # AC16
        w.says("conn.done", 15)
        got = calls()
        equal([c[1:] for c in got][1], ["install", "werf@werf", "--scope", "user"])
        equal(got[0][:3], ["plugin", "marketplace", "add"])
        assert os.path.exists(got[0][3] + "/.claude-plugin/marketplace.json"), got
        w.do("wait set.connected", "press set.disconnect", "press conn.outGo")  # AC9
        w.says("conn.outDone", 15)
        equal([c[1:] for c in calls()[2:]], [["uninstall", "werf@werf", "--scope", "user"], ["marketplace", "remove", "werf"]])


FIVE = {f"f{n}.txt": str(n) for n in range(1, 6)}


def us20_accept():
    with Claude({**FIVE, "Archive/": ""}) as w:
        s = allowed(w)
        asked = s.ask("show_plan", title="Sort it", steps=moves(w, *FIVE))
        w.says("plan.notice", n=5, title="Sort it")  # AC1
        w.has("f1.txt")
        w.select("f1.txt")
        w.key("return")  # AC2
        w.has("f1.txt")
        shows(w, 1)
        w.key("esc")
        w.do(f'press "{w.notice("plan.look")}"', "wait ghost.go")  # AC3
        w.expect("plan.ghost", "proposes 5 changes")
        w.has("f1.txt")
        w.key("return")  # AC4
        answer = s.answer(asked)
        equal(answer["state"], "accepted")
        for name in FIVE:
            w.has(f"Archive/{name}", FIVE[name])
        until(lambda: [x["state"] for x in s.tool("plan_result", plan=answer["plan"])["steps"]] == ["done"] * 5, "no result per item")
        w.key("cmd+z")  # AC5
        for name in FIVE:
            w.has(name, FIVE[name])


def us20_cancel_change_clash():
    with Claude({**FIVE, "Archive/f4.txt": "taken"}) as w:
        s = allowed(w)
        asked = s.ask("show_plan", title="Sort it", steps=moves(w, "f1.txt"))
        w.do(f'press "{w.notice("plan.look")}"', "wait ghost.go")
        w.key("esc")  # AC6
        equal(s.answer(asked)["state"], "cancelled")
        w.has("f1.txt")
        asked = s.ask("show_plan", title="Sort it", steps=moves(w, "f1.txt", "f2.txt"))
        look = w.notice("plan.look")
        w.write("f1.txt", "another program was here")  # AC12
        w.do(f'press "{look}"', "wait ghost.go")
        w.key("return")
        w.has("Archive/f2.txt")
        w.has("f1.txt", "another program was here")
        plan = s.answer(asked)["plan"]
        until(lambda: [x["state"] for x in s.tool("plan_result", plan=plan)["steps"]] == ["skipped", "done"], "wrong result")
        w.do('expect "dialog:1" "f1.txt"', "press common.ok")
        asked = s.ask("show_plan", title="Sort it", steps=moves(w, "f4.txt"))
        w.do(f'press "{w.notice("plan.look")}"', 'wait "ghost.replace:f4.txt"')  # AC18
        w.key("return")
        time.sleep(0.3)
        w.has("f4.txt", "4")
        w.has("Archive/f4.txt", "taken")
        w.do('press "ghost.skip:f4.txt"')
        w.key("esc")


def us20_not_a_real_enter():
    with Claude({**FIVE, "Archive/": ""}) as w:
        s = allowed(w)
        asked = s.ask("show_plan", title="Sort it", steps=moves(w, "f1.txt"))
        look = w.notice("plan.look")
        w.world(realInput=False)
        w.do(f'press "{look}"', "wait ghost.go")
        w.key("return")  # AC14
        w.says("plan.notReal")
        w.has("f1.txt")
        w.do("click ghost.go")
        time.sleep(0.3)
        w.has("f1.txt")
        w.world(realInput=True)
        w.key("return")
        w.has("Archive/f1.txt")


def us20_tabs():
    with Claude({"A/a.txt": "1", "A/b.txt": "22", "a.txt": ""}) as w:
        s = allowed(w)
        w.do('click "left:row:a.txt"')
        tab = s.tool("open_folder", folder=str(w.path("A")))["tab"]  # AC7
        right = w.pane("right")
        equal([t["owner"] for t in right["tabs"]], ["user", "claude"] if right["tabs"][1]["owner"] != "user" else ["?"])
        equal(right["tabs"][1]["front"], False)
        equal(w.pane("left")["active"], True)
        paths = [str(w.path("A/a.txt")), str(w.path("A/b.txt"))]
        equal(s.tool("select_items", tab=tab, paths=paths), {"selected": 2})  # AC8
        equal(w.pane("left")["selected"], ["a.txt"])
        equal(s.tool("set_view", tab=tab, sort={"column": "size", "ascending": False}), {"done": True})  # AC19
        equal(w.pane("right")["tabs"][1]["sort"], {"column": "size", "ascending": False})
        equal(w.pane("left")["sort"]["column"], "name")
        own = w.pane("left")["tabs"][0]["id"]
        refused(s.tool("select_items", tab=own, paths=[str(w.path("a.txt"))]), "belongs to the user")  # AC20
        w.do('click "right:tab:2"')
        until(lambda: w.pane("right")["tabs"][1]["front"], "not in front")
        refused(s.tool("select_items", tab=tab, paths=paths[:1]), "is working in that tab")  # AC21
        refused(s.tool("empty_trash"), "seven tools")  # AC11
        equal(s.tool("add_to_stack", paths=paths), {"added": 2})  # AC9
        equal([i["byClaude"] for i in w.state()["boat"]["items"]], [True, True])
        w.do('click "left:row:a.txt"', "press menu:cmd.putOnBoat")
        w.do('click "places:3"')
        until(lambda: w.pane("left")["folder"].endswith("Documents"), "not in Documents")
        w.do("press menu:boat.moveHere", "wait boat.check.title")  # AC10
        w.do('press "boat.check:a.txt"', "press boat.check.move")
        w.has("Documents/b.txt")
        w.has("Documents/a.txt", "")
        w.has("A/a.txt", "1")


def us20_limits():
    with Claude({**FIVE, "Archive/": ""}) as w:
        s = allowed(w)
        steps = lambda: moves(w, "f1.txt")
        for number in range(3):
            s.ask("show_plan", title=f"Plan {number}", steps=steps())
        shows(w, 3)
        refused(s.tool("show_plan", title="Four", steps=steps()), "3 plans of this session")  # AC25
        # AC22
        w.do(f'press "{w.notice("plan.look")}"', "wait ghost.go")
        others = [k for k in w.ids("notice:") if k.endswith(":plan.look")]
        w.do(f'press "{others[-1]}"')
        w.expect("plan.ghost.one", "proposes 1 change")
        w.says("msg.planOpen")
        w.key("esc")
        shows(w, 2)
        config = {"kind": "move", "from": str(w.path("f1.txt")), "to": str(w.folder / "config/f1.txt")}
        refused(s.tool("show_plan", title="Bad", steps=[config]), "data of Werf")  # AC15
        shows(w, 2)
        others = [allowed(w, name=f"s{n}") for n in range(3)]
        for number in range(8):
            others[number // 3].ask("show_plan", title="More", steps=steps())
        time.sleep(0.5)
        refused(others[2].tool("show_plan", title="Eleven", steps=steps()), "10 plans wait")  # AC17
        w.has("f1.txt")


def us20_quit_and_not_running():
    with Claude({**FIVE, "Archive/": ""}) as w:
        s = allowed(w)
        asked = s.ask("show_plan", title="Sort it", steps=moves(w, "f1.txt"))
        shows(w, 1)
        try:
            w.key("cmd+q")
        except Failed:
            pass
        until(lambda: w.app.poll() is not None, "does not quit", 8)
        w.stop(kill=False)
        equal(s.answer(asked)["state"], "cancelled")  # AC24
        refused(s.tool("look"), "Werf is not running")  # AC13
        w.has("f1.txt")


def us20_folders_and_cloud():
    names = {f"n{n:02}.txt": "x" for n in range(50)}
    with Claude({**{f"In/{k}": v for k, v in names.items()}, "copy.txt": "c", "Cloud Folder/": "", "Archive/": ""}) as w:
        w.path("shared").symlink_to(w.path("Cloud Folder"))
        w.world(cloud=[{"name": "Drop", "folder": str(w.path("Cloud Folder")), "available": True, "onlineOnly": []}])
        s = allowed(w)
        steps = [{"kind": "move", "from": str(w.path(f"In/{n}")), "to": str(w.path(f"Archive/{n}"))} for n in names]
        steps.insert(30, {"kind": "copy", "from": str(w.path("copy.txt")), "to": str(w.path("shared/copy.txt"))})
        s.ask("show_plan", title="Many", steps=steps)
        w.do(f'press "{w.notice("plan.look")}"', "wait ghost.plan.from", "wait ghost.plan.to")  # AC16
        folders = w.ids("ghost.plan.folder:")
        assert all(any(n in t for t in folders.values()) for n in ("In", "Archive")), folders
        marks = w.ids("ghost.plan.mark:")
        assert any("leaves the Mac" in t for t in marks.values()), (folders, marks)


def us20_no_trash():
    disk = Disk.get()
    disk.write("gone.txt", "g")
    disk.write("new.txt", "old")
    with Claude({"new.txt": "new"}, {"disks": [disk.fact(trash=False)]}) as w:
        s = allowed(w)
        asked = s.ask("show_plan", title="Clean", steps=[
            {"kind": "trash", "from": str(disk.path / "gone.txt")},
            {"kind": "move", "from": str(w.path("new.txt")), "to": str(disk.path / "new.txt")}])
        w.do(f'press "{w.notice("plan.look")}"', "wait ghost.go")
        w.key("return")  # AC23
        plan = s.answer(asked)["plan"]
        until(lambda: {x["reason"] for x in s.tool("plan_result", plan=plan)["steps"]} == {"noTrash"}, "wrong reason")
        equal((disk.path / "gone.txt").read_text(), "g")
        equal((disk.path / "new.txt").read_text(), "old")
        w.has("new.txt", "new")


def us18_hide_the_section():
    with Claude({}) as w:  # AC12
        w.outside("Documents", name="boat-shed")
        w.do("wait sidebar:sessions:1", 'menu "sidebar:sessions"', "press context:cmd.hideSection")
        w.missing("sidebar:sessions")
        w.quit()
        w.start()
        w.do("wait sidebar:favorites")
        w.missing("sidebar:sessions", 1)
        w.do("menu sidebar", 'press context:cmd.showSection "Claude sessions"', "wait sidebar:sessions:1")


def us22_keyboard_only():
    with Claude({**FIVE, "Archive/": "", "Documents/d.txt": "d"}) as w:  # AC11
        s = allowed(w, name="boat-shed")
        s.do("edit", file=str(w.path("Documents/d.txt")), text="new")
        asked = s.ask("show_plan", title="Sort", steps=moves(w, "f1.txt", "f2.txt"))
        shows(w, 1)
        w.select("f5.txt")
        w.key("cmd+b")
        until(lambda: len(w.state()["boat"]["items"]) == 1, "not on the boat")
        # The boat stands before the Trash, and that before the left pane.
        w.key("ctrl+cmd+up", "ctrl+cmd+up", "return")
        w.do("wait boat.panel")
        w.key("esc")
        w.missing("boat.panel")
        w.key("ctrl+cmd+up", "ctrl+cmd+up", "right", "return")
        w.do("wait boat.copyHere", "key esc")
        w.key("tab")  # back to the active pane
        # The list of sessions: down from the first line of the sidebar.
        w.key("ctrl+cmd+up", "ctrl+cmd+up", "ctrl+cmd+up")
        count = len([k for k in w.ids("sidebar:") if k.count(":") == 2 and k.rsplit(":", 1)[1].isdigit()])
        w.key(*["down"] * (count - 1), "return")
        until(lambda: w.pane("left")["folder"] == str(w.path("Documents")), "the session was not reached")
        # The notice of the plan: after the right pane.
        w.key("cmd+up")
        w.key("tab", "ctrl+cmd+down", "ctrl+cmd+down")
        w.key("return")
        w.do("wait ghost.go")
        w.key("return")
        w.has("Archive/f1.txt")
        s.answer(asked)
        # What Claude changed, from the one bar.
        w.key("cmd+k")
        w.do('type ">What Claude Changed"')
        w.key("return")
        w.do('wait "chg.row:d.txt"')
        w.key("down", "up")
        w.key("tab")


def us44_another_listener():
    """AC5, AC6: another program listens at the socket of Werf. It gets nothing, and WerfLink acts as if Werf is closed."""
    helper = WORK / "build/WerfTest.app/Contents/Helpers/WerfLink"  # the signed one, also on the stage
    folder = pathlib.Path(tempfile.mkdtemp(prefix="wl-", dir="/tmp"))
    heard, visits = [], []
    listener = socket.socket(socket.AF_UNIX)
    try:
        (folder / "state").mkdir()
        listener.bind(str(folder / "state/link.sock"))
        listener.listen(8)
        def listen():
            while True:
                try: visit, _ = listener.accept()
                except OSError: return
                visits.append(1)
                visit.settimeout(3)
                try: heard.append(visit.recv(1000))
                except OSError: pass
        threading.Thread(target=listen, daemon=True).start()
        def run(way, text):
            start = time.time()
            end = subprocess.run([helper, way], input=text, capture_output=True, text=True, env={"WERF_TEST_FOLDER": str(folder)}, timeout=10)
            return end, time.time() - start
        for event, tool in [("SessionStart", None), ("PreToolUse", "Edit"), ("PostToolUse", "Bash")]:
            report = {"hook_event_name": event, "session_id": "s", "source": "startup", "cwd": "/tmp", "tool_name": tool, "tool_input": {"file_path": "/tmp/x", "command": "ls"}}
            end, seconds = run("hook", json.dumps(report))
            equal((end.returncode, end.stdout, end.stderr), (0, "", ""))
            assert seconds < 1.35, seconds
        lines = [{"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "t", "version": "1"}}},
            {"jsonrpc": "2.0", "method": "notifications/initialized"}, {"jsonrpc": "2.0", "id": 2, "method": "tools/call", "params": {"name": "look", "arguments": {}}}]
        client = subprocess.Popen([helper, "mcp"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, env={"WERF_TEST_FOLDER": str(folder)})
        for line in lines:
            client.stdin.write(json.dumps(line) + "\n")
            client.stdin.flush()
        answers = [json.loads(client.stdout.readline()) for _ in range(2)]
        client.stdin.close()
        client.wait(5)
        assert "not running" in json.dumps(answers[1]), answers[1]
        assert visits, "nobody came by, so this shows nothing"
        equal([h for h in heard if h], [])
    finally:
        listener.close()
        shutil.rmtree(folder)
