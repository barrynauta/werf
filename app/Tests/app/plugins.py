"""US-46 to US-51 in the app, with the made-up plugin of the tests. The plugins of the repository are in `bundled.py`."""
import base64, json, os, pathlib, shutil, signal, subprocess, time
from things import Server, png
import werf
from werf import IS_SLOW, IS_STAGE, TEXTS, WORK, Failed, equal, until

MADE_UP = WORK / ".build/out/Products" / ("Debug" if IS_STAGE else "Release") / "made-up-plugin"
REAL = True  # every click of these tests comes from a program, so `test.json` has to call it the user's
SENT = False if IS_STAGE else None  # without that word Werf looks itself where a click came from; the stage cannot show it


class Werf(werf.Werf):
    def __init__(self, files=None, facts=None, **more):
        super().__init__(files, {"realInput": REAL, **(facts or {})}, **more)


ACTION = {"kind": "action", "name": "go", "title": "Do It…", "types": ["*"], "target": False, "asks": None, "answers": ["plan", "files", "text"]}
COLUMN = {"kind": "column", "name": "col", "title": "Facts", "types": ["md"], "value": "text"}
PREVIEW = {"kind": "preview", "name": "look", "types": ["xyz"]}
SOURCE = {"kind": "source", "name": "found", "title": "Found", "asks": None}


def install(w, id="made-up", kinds=(ACTION,), answers=None, args=(), folder=None, **manifest):
    """Puts a plugin in the plugins folder, as a user does by hand."""
    place = w.folder / "state/plugins" / (folder or id)
    (place / "bin").mkdir(parents=True, exist_ok=True)
    shutil.copy2(MADE_UP, place / "bin/made-up")
    (place / "answers.json").write_text(json.dumps(answers or {}))
    kinds = [{k: v for k, v in kind.items()} for kind in kinds]
    tools = [word for kind in kinds for word in ("--tool", f"werf.{kind['kind']}.{kind['name']}")]
    data = {
        "format": "werf.plugin", "version": 1, "id": id, "name": "Made Up", "pluginVersion": "1.2", "program": "bin/made-up",
        "arguments": ["--answers", str(place / "answers.json"), "--log-calls", *tools, *map(str, args)], "runtime": None, "level": "contained",
        "contents": False, "writes": [], "about": "Does what a test wants.", "kinds": kinds,
    }
    data.update(manifest)
    (place / "plugin.json").write_text(json.dumps({k: v for k, v in data.items() if v is not Ellipsis}))
    return place


def info(w, id="made-up"):
    return next((one for one in w.state()["plugins"]["list"] if one["id"] == id), None)


def is_now(w, state, id="made-up", seconds=5):
    until(lambda: (info(w, id) or {}).get("state") == state, f"{id} is not {state}: {info(w, id)}", seconds)


def open_tab(w):
    w.key("cmd+,")
    w.do("wait set.tab.general", "press set.tab.plugins", "wait settings:plugins")


def close_tab(w):
    w.key("cmd+w")
    w.missing("settings:plugins")


def approve(w, *ids):
    """The user's own yes, with a real click."""
    open_tab(w)
    for id in ids or ("made-up",):
        w.do(f"wait settings:plugin:{id}:approve", f"click settings:plugin:{id}:approve", "wait plug.ok.go", "click plug.ok.go")
        is_now(w, "on", id)
    close_tab(w)


def ready(w, id="made-up", **more):
    install(w, id, **more)
    approve(w, id)


def calls(w, id="made-up"):
    try:
        return [json.loads(line) for line in (w.folder / f"state/plugin-data/{id}/calls.jsonl").read_text().splitlines()]
    except FileNotFoundError:
        return []


def pick(w, *names, id="made-up", name="go"):
    if names:
        w.select(*names)
    w.do(f"menu left:row:{names[0]}" if names else "menu left:list", f"wait context:plugin:{id}.{name}", f"press context:plugin:{id}.{name}")


def alive(pid):
    return subprocess.run(["/bin/ps", "-g", str(pid), "-o", "pid="], capture_output=True, text=True).stdout.strip() != ""


def us46_waits_and_approves():
    with Werf({"a.txt": "a"}) as w:
        equal(w.state()["plugins"]["list"], [])
        open_tab(w)
        w.do("wait set.pluginsNone")
        close_tab(w)
        install(w)
        time.sleep(0.5)
        equal(w.state()["plugins"]["list"], [])  # nobody looks at the folder until the tab opens (AC12)
        open_tab(w)
        is_now(w, "waiting")
        w.do('expect "settings:plugin:made-up" "Waiting for your yes"', 'row "settings:plugin:made-up"')
        w.do("click settings:plugin:made-up:approve", "wait dialog:approve", "wait plug.ok.go")
        w.expect("plug.ok.title", "Approve Made Up?")
        w.expect("plug.ok.adds", "an action", "Do It…")
        w.expect("plug.ok.contained", TEXTS["plug.ok.contained"])
        w.expect("plug.ok.its", "“Does what a test wants.”")
        w.expect("plug.ok.from", "1.2", str(w.folder / "state/plugins/made-up"))
        w.expect("plug.ok.once", TEXTS["plug.ok.once"])
        for absent in ("plug.ok.contents", "plug.ok.open", "plug.ok.protected"):
            w.missing(absent, 0)
        w.key("return")  # Enter is Cancel (AC7)
        w.missing("plug.ok.go")
        is_now(w, "waiting")
        w.do("click settings:plugin:made-up:approve", "wait plug.ok.go")
        w.world(realInput=SENT)
        w.do("click plug.ok.go")
        w.says("plug.ok.notReal")
        w.do("wait plug.ok.go")
        is_now(w, "waiting")
        w.world(realInput=REAL)
        w.do("press plug.ok.go")  # an access tool is no person (AC6)
        time.sleep(0.3)
        is_now(w, "waiting")
        w.do("click plug.ok.go")
        is_now(w, "on")
        close_tab(w)
        w.select("a.txt")
        w.do("menu left:row:a.txt", "wait context:plugin:made-up.go")
        w.key("esc")
        w.select("a.txt")
        w.key("cmd+k")
        w.do('type ">do it"', "wait bar.line:1")
        w.expect("bar.line:1", "Do It…")
        w.key("esc")
        equal(w.seen("pluginStarted"), [])


def us46_what_the_sheet_says():
    with Werf({"Notes/": ""}) as w:
        install(w, "reader", contents=True, name="Reader")
        install(w, "wide", level="open", writes=[str(w.path("Notes"))], name="Wide")
        install(w, "alone", level="open", name="Alone")
        install(w, "plain", level=..., name="Plain")
        open_tab(w)
        def sheet(id, there, absent):
            w.do(f"wait settings:plugin:{id}:approve", f"click settings:plugin:{id}:approve", "wait plug.ok.go")
            for key in there:
                w.do(f"wait {key}")
            for key in absent:
                w.missing(key, 0)
        sheet("reader", ["plug.ok.contained", "plug.ok.contents", "plug.ok.protected"], ["plug.ok.open"])
        w.key("esc")
        sheet("wide", ["plug.ok.open", "plug.ok.writes", "plug.ok.protected"], ["plug.ok.contained", "plug.ok.writesNone"])
        w.expect("plug.ok.writes", str(w.path("Notes")))
        w.key("esc")
        sheet("alone", ["plug.ok.open", "plug.ok.writesNone"], ["plug.ok.writes"])
        w.key("esc")
        sheet("plain", ["plug.ok.contained"], ["plug.ok.open", "plug.ok.protected"])
        w.key("tab", "tab", "space")  # Cancel first, then Approve; a key of the user is real
        is_now(w, "on", "plain")


def us46_the_sheet_names_the_runtime():
    """What a contained plugin reads besides the items (AC22)."""
    with Werf({"Notes/": ""}) as w:
        # The manifest names a link; the sheet says where that leads.
        os.symlink("/usr/libexec", w.path("Notes/runtime"))
        runtime = {"program": str(w.path("Notes/runtime/path_helper")), "folder": str(w.path("Notes/runtime"))}
        install(w, "contents", runtime=runtime, contents=True, name="Contents")
        install(w, "names", runtime=runtime, name="Names")
        install(w, "open", runtime=runtime, level="open", name="Open")
        install(w, "without", contents=True, name="Without")
        open_tab(w)
        keys = {"plug.ok.contained", "plug.ok.contents", "plug.ok.contentsToo", "plug.ok.runtime"}
        for id, there in {"contents": keys - {"plug.ok.contents"}, "names": {"plug.ok.contained", "plug.ok.runtime"}, "open": set(),
                          "without": {"plug.ok.contained", "plug.ok.contents"}}.items():
            w.do(f"wait settings:plugin:{id}:approve", f"click settings:plugin:{id}:approve", "wait plug.ok.go", *[f"wait {key}" for key in there])
            for key in keys - there:
                w.missing(key, 0)
            if "plug.ok.runtime" in there:
                w.expect("plug.ok.runtime", TEXTS["plug.ok.runtime"].replace("{folder}", ""), "/usr/libexec")
            w.key("esc")
            w.missing("plug.ok.go")


def us46_broken_and_changed():
    with Werf({"a.txt": "a"}) as w:
        place = install(w)
        install(w, "no-program", program="bin/none")
        install(w, "odd-kind", kinds=[{**ACTION, "kind": "dance"}])
        install(w, "home", level="open", writes=[str(w.home)])
        install(w, "made-up", folder="twin")
        approve(w)
        for id, reason in {"no-program": "noProgram", "odd-kind": "badKind", "home": "badWrites", "twin": "sameId"}.items():
            is_now(w, "broken", id)
            equal((info(w, id)["reason"], info(w, id)["why"]), (reason, "pluginBroken"))
        open_tab(w)
        w.do(f'expect "settings:plugin:no-program" "{TEXTS["plug.why.noProgram"]}"')
        close_tab(w)
        with open(place / "bin/made-up", "ab") as file:
            file.write(b"x")
        pick(w, "a.txt")
        w.says("plug.changed", name="Made Up")
        is_now(w, "changed")
        equal(w.seen("pluginStarted"), [])
        w.do('press "notice:1:plug.changed.go"', "wait settings:plugin:made-up:approve")
        shutil.rmtree(place)
        close_tab(w)
        open_tab(w)
        w.missing("settings:plugin:made-up")
        close_tab(w)
        install(w)
        open_tab(w)
        until(lambda: info(w)["state"] in ("waiting", "broken"), "the yes came back")


def us46_a_folder_that_cannot_be_read():
    """A read that fails takes no yes and no data, and the user hears of it (AC21)."""
    with Werf({"a.txt": "a"}) as w:
        ready(w, answers={"werf.action.go": {"answer": "text", "text": "hi"}})
        pick(w, "a.txt")
        w.says("plug.says", name="Made Up", text="hi")
        folder, data = w.folder / "state/plugins", w.folder / "state/plugin-data/made-up/calls.jsonl"
        assert data.exists()
        folder.chmod(0)
        try:
            open_tab(w)
            w.says("plug.unread", reason=TEXTS["reason.noAccess"])
            is_now(w, "on")
        finally:
            folder.chmod(0o700)
        close_tab(w)
        open_tab(w)
        is_now(w, "on")
        until(lambda: not any("list of plugins" in words for words in w.ids("notice:").values()), "the notice stays")
        close_tab(w)
        w.quit()
        w.start()
        is_now(w, "on")
        assert data.exists()


def us47_the_log_says_who_may():
    with Werf({"a.txt": "a"}) as w:
        ready(w)
        open_tab(w)
        def log():
            lines = "".join(p.read_text() for p in sorted((w.folder / "state/log").iterdir())).splitlines()
            return [line["code"] for line in map(json.loads, lines) if line["kind"] == "security"]
        for on, word in ((False, "pluginOff"), (True, "pluginOn")):
            w.do("click settings:plugin:made-up:switch")
            is_now(w, "on" if on else "off")
            until(lambda: log()[-1:] == [word], f"{word} is not in the log: {log()}")
        equal(log(), ["pluginApproved", "pluginOff", "pluginOn"])


def us46_yes_of_another_program():
    with Werf({"a.txt": "a"}, start=False) as w:
        import hashlib
        place = install(w)
        sum = lambda name: "sha256:" + hashlib.sha256((place / name).read_bytes()).hexdigest()
        now = "2026-12-29T10:00:00Z"
        (w.folder / "state/plugins.json").write_text(json.dumps({"format": "werf.plugins", "version": 1, "entries": [{
            "id": "made-up", "changed": now, "state": "on", "manifest": sum("plugin.json"), "program": sum("bin/made-up"), "runtime": None,
            "runtimeVersion": None, "level": "contained", "contents": False, "approvedAt": now, "faults": [], "suspendedBy": None}]}))
        w.start()
        is_now(w, "waiting")


def us47_switches():
    with Werf({"a.txt": "a", "b.md": "b"}) as w:
        text = {"werf.action.go": {"answer": "text", "text": "hello"}}
        ready(w, kinds=[ACTION, COLUMN], answers=text)
        pick(w, "a.txt")
        w.says("plug.says", name="Made Up", text="hello")
        until(lambda: info(w)["running"], "it does not run")
        pid = info(w)["pid"]
        open_tab(w)
        w.do("press settings:plugin:made-up:switch")  # off always works
        is_now(w, "off")
        until(lambda: not alive(pid), "its process still runs")
        w.do("press settings:plugin:made-up:switch")
        w.says("set.realClick")
        is_now(w, "off")
        w.do("click settings:plugin:made-up:switch")
        is_now(w, "on")
        w.key("down", "space")
        is_now(w, "off")
        w.key("space")
        is_now(w, "on")
        w.do("press settings:pluginsOn")
        until(lambda: not w.state()["plugins"]["on"], "still on")
        w.do("press settings:pluginsOn")
        time.sleep(0.3)
        assert not w.state()["plugins"]["on"]
        w.do("click settings:pluginsOn")
        until(lambda: w.state()["plugins"]["on"], "not on again")
        is_now(w, "on")
        w.do("press settings:plugin:made-up:takeBack")
        is_now(w, "waiting")
        close_tab(w)
        w.select("a.txt")
        equal([i for i in w.ids("menu:plugin") or {}], [])


def us47_faults_and_suspended():
    with Werf({"a.txt": "a", "odd ‮name.txt": ""}, {"now": "2026-12-29T10:00:00Z"}) as w:
        ready(w, args=["--crash-after", "1"])
        for time_ in range(2):
            pick(w, "a.txt")
            until(lambda: len(w.seen("pluginFault", code="pluginCrash")) == time_ + 1, w.seen("pluginFault"))
            w.says("plug.fault.msg", name="Made Up", fault=TEXTS["plug.fault.crash"])
            until(lambda: info(w)["faults"] == time_ + 1, "not counted")
        w.world(now="2026-12-29T10:11:00Z")  # the first two are over ten minutes ago (AC12)
        for time_ in range(3):
            is_now(w, "on")
            pick(w, "a.txt")
            until(lambda: len(w.seen("pluginFault")) == time_ + 3, "no fault")
        is_now(w, "suspended")
        w.says("plug.suspended", name="Made Up", fault=TEXTS["plug.fault.crash"])
        equal(w.state()["plugins"]["timers"], 0)
        w.quit()
        w.start()
        is_now(w, "suspended")
        open_tab(w)
        w.do("click settings:plugin:made-up:switch")
        is_now(w, "on")
        equal(info(w)["faults"], 0)
        log = "\n".join(p.read_text() for p in (w.folder / "state/log").iterdir())
        lines = [json.loads(l) for l in log.splitlines() if '"plugin"' in l]
        assert any(l.get("kind") == "plugin" and l.get("code") == "pluginCrash" and l.get("pluginKind") == "action" for l in lines), lines[-3:]
        assert "a.txt" not in log


def us47_time_and_size():
    with Werf({"a.txt": "a", "b.txt": "b"}, {"pluginTimes": {"action": 2}}) as w:
        install(w, "slow", args=["--hang"], name="Slow")
        install(w, "large", args=["--large", "5"], name="Large")
        approve(w, "slow", "large")
        pick(w, "a.txt", id="slow")
        w.says("plug.working", name="Slow")
        w.select("b.txt")  # Werf goes on meanwhile
        w.says("plug.fault.msg", name="Slow", fault="it gave no answer in 2 seconds")
        w.missing("notice:1")
        pick(w, "b.txt", id="large")
        w.says("plug.fault.msg", name="Large", fault=TEXTS["plug.fault.large"])
        until(lambda: not any(p["running"] for p in w.state()["plugins"]["list"]), "one still runs")


def us47_too_many():
    with Werf({"many/": ""}) as w:
        for i in range(5001):
            (w.path("many") / f"{i:04}").touch()
        ready(w)
        w.do("wait left:row:many", "press left:row:many")
        w.key("cmd+down")
        until(lambda: w.pane("left")["rows"] == 5001, "not open", 10)
        w.key("cmd+a", "cmd+k")
        w.do('type ">do it"', "wait bar.line:1")
        w.key("return")
        w.says("plug.tooMany", name="Made Up")
        equal(w.seen("pluginStarted"), [])


def us48_menu_bar_and_line():
    with Werf({"a.pdf": "", "b.pdf": "", "c.txt": ""}) as w:
        asks = {**ACTION, "types": ["pdf"], "asks": "New name"}
        answers = {"werf.action.go": {"answer": "text", "text": "done"}}
        ready(w, kinds=[asks], answers=answers)
        w.select("a.pdf", "c.txt")
        w.do("menu left:row:a.pdf", "wait context:cmd.share")
        w.missing("context:plugin:made-up.go", 0)
        w.key("esc")
        pick(w, "a.pdf", "b.pdf")
        w.do("wait bar.input", 'expect "plug.input.hint" "New name"')
        w.do("type Trip")
        w.key("esc")
        w.missing("bar.input")
        equal(w.seen("pluginStarted"), [])
        pick(w, "a.pdf", "b.pdf")
        w.do("wait bar.input", 'type "Trip {n}"')
        w.key("return")
        w.says("plug.says", name="Made Up", text="done")
        call = calls(w)[-1]["arguments"]
        equal((call["input"], [i["name"] for i in call["items"]], call["folder"], call.get("otherFolder")), ("Trip {n}", ["a.pdf", "b.pdf"], str(w.home), None))
        w.do("press notice:1:common.close")
        # A key of the user's own (NAVIGATION 8).
        w.key("cmd+,")
        w.do("press set.tab.keys", 'wait "settings:key:plugin:made-up.go"', 'press "settings:key:plugin:made-up.go"')
        w.key("cmd+u")
        w.expect("settings:key:plugin:made-up.go", "⌘U")
        w.key("cmd+w")
        w.select("a.pdf")
        w.key("cmd+u")
        w.do("wait bar.input")


def us48_plan():
    with Werf({"a.txt": "a", "b.txt": "b", "c.txt": "c", "taken.txt": "t"}) as w:
        def plan(names):
            return {"werf.action.go": {"answer": "plan", "title": "New names", "steps": [
                {"kind": "rename", "from": str(w.path(f"{old}.txt")), "to": str(w.path(f"{new}.txt"))} for old, new in names.items()]}}
        place = install(w, args=["--places"], answers=plan({"a": "x", "b": "y", "c": "z"}))
        approve(w)
        pick(w, "a.txt", "b.txt", "c.txt")
        w.expect("plug.ghost", "Made Up proposes 3 changes")
        w.do("wait left:ghost:x.txt", "wait left:ghost:y.txt", "wait left:ghost:z.txt", "wait ghost.plan.folder:1")
        w.has("a.txt", "a")
        w.world(realInput=SENT)
        w.key("return")
        w.says("plug.notReal")
        w.has("a.txt", "a")
        w.do("wait left:ghost:x.txt")
        w.world(realInput=REAL)
        w.key("esc")
        w.missing("plug.ghost")
        w.has("a.txt", "a")
        pick(w, "a.txt", "b.txt", "c.txt")
        w.do("wait left:ghost:x.txt")
        w.key("return")
        w.has("x.txt", "a"); w.has("y.txt", "b"); w.has("z.txt", "c")
        w.says("plug.done", n=3, name="Made Up")
        w.key("opt+cmd+z")
        w.expect("moves:1", "Made Up: Do It…")
        w.key("esc", "cmd+z")
        w.has("a.txt", "a"); w.has("b.txt", "b"); w.has("c.txt", "c")
        w.gone("x.txt")


def us48_clash_changed_and_refused():
    with Werf({"a.txt": "a", "b.txt": "b", "c.txt": "c", "taken.txt": "t", "In/": ""}) as w:
        step = lambda kind, old, new: {"kind": kind, "from": str(w.path(old)), "to": str(w.path(new))}
        plan = lambda *steps: {"werf.action.go": {"answer": "plan", "title": "Plan", "steps": list(steps)}}
        # The answers are no part of the fingerprint, so a test can change them.
        place = install(w, answers=plan(step("rename", "a.txt", "taken.txt")))
        approve(w)
        pick(w, "a.txt")
        w.do("wait ghost.choose.one")
        w.key("esc")
        w.do("wait left:row:a.txt")
        def answer(*steps):
            (place / "answers.json").write_text(json.dumps(plan(*steps)))
            subprocess.run(["/bin/kill", "-9", str(pid)]) if (pid := info(w)["pid"]) else None
            until(lambda: not info(w)["running"], "it still runs")
        w.world(now="2026-12-29T10:00:00Z")
        for number, steps in enumerate([[step("rename", "b.txt", "new.txt")], [step("move", "a.txt", "../state/a.txt")], [step("move", "a.txt", ".claude/a.txt")]]):
            w.world(now=f"2026-12-29T{11 + number}:00:00Z")
            answer(*steps)
            before = len(w.seen("pluginFault", code="pluginRule"))
            pick(w, "a.txt")
            until(lambda: len(w.seen("pluginFault", code="pluginRule")) == before + 1, w.seen("pluginFault"))
            w.says("plug.fault.msg", name="Made Up", fault=TEXTS["plug.fault.rule"])
            w.has("a.txt", "a")
            w.missing("plug.ghost.one", 0)
        w.world(now="2026-12-29T20:00:00Z")
        # A folder that the plan makes, filled in the same plan (AC19), and a file that changed meanwhile (AC11).
        answer({"kind": "makeFolder", "to": str(w.path("New"))}, step("move", "a.txt", "New/a.txt"), step("move", "b.txt", "New/b.txt"))
        pick(w, "a.txt", "b.txt")
        w.do("wait left:ghost:New")
        w.write("b.txt", "changed by another")
        w.key("return")
        w.has("New/a.txt", "a")
        w.has("b.txt", "changed by another")
        w.do("wait report.title") if "report.title" in w.ids("report") else None
        w.key("esc", "cmd+z")
        w.has("a.txt", "a")
        w.gone("New")


def us48_files():
    with Werf({"a.txt": "a"}) as w:
        answer = {"werf.action.go": {"answer": "files", "files": [{"file": "1", "name": "One.txt"}, {"file": "2", "name": "Two.txt"}]}}
        ready(w, answers=answer, args=["--make", "1", "--make", "2"])
        fresh = lambda: [p for p in (w.folder / "state/plugin-fresh").iterdir()] if (w.folder / "state/plugin-fresh").exists() else []
        pick(w, "a.txt")
        w.do("wait left:ghost:One.txt", "wait left:ghost:Two.txt")
        w.expect("plug.files", "Made Up made 2 new items for Home")
        equal(len(fresh()), 1)
        w.key("esc")
        until(lambda: not fresh(), "the fresh folder stays")
        w.gone("One.txt")
        pick(w, "a.txt")
        w.do("wait left:ghost:One.txt")
        w.key("return")
        w.has("One.txt", "made 1"); w.has("Two.txt", "made 2")
        until(lambda: not fresh(), "the fresh folder stays")
        w.key("cmd+z")
        w.gone("One.txt"); w.gone("Two.txt")
        equal([n for n in w.trash() if n in ("One.txt", "Two.txt")], ["One.txt", "Two.txt"])
        pick(w, "a.txt")
        w.do("wait left:ghost:One.txt")
        pid = info(w)["pid"]
        w.stop()  # with KILL
        w.start()
        until(lambda: not fresh(), "a crash leaves the fresh folder")
        w.gone("One.txt")
        assert pid is None or not alive(pid)


def us48_text_cannot_and_target():
    with Werf({"a.txt": "a"}) as w:
        target = {**ACTION, "target": True}
        place = install(w, kinds=[target], answers={"werf.action.go": {"answer": "cannot", "reason": "not today"}}, level="open")
        approve(w)
        w.key("cmd+\\")
        until(lambda: not w.pane("right")["shown"], "the second pane is still there")
        pick(w, "a.txt")
        w.says("plug.cannot", name="Made Up", reason="not today")
        assert w.pane("right")["shown"]
        equal(calls(w)[-1]["arguments"]["otherFolder"], w.pane("right")["folder"])
        equal(info(w)["faults"], 0)


def us49_column():
    files = {f"N/{i:04}.md": "x" for i in range(400)} | {"N/a.txt": "", "x.md": "xx"}
    with Werf(files) as w:
        ready(w, kinds=[COLUMN], answers={"werf.column.col": {"values": []}})
        w.do("wait left:row:N", "press left:row:N")
        w.key("cmd+down")
        until(lambda: w.pane("left")["rows"] == 401, "not open")
        time.sleep(0.4)
        equal(w.seen("pluginStarted"), [])  # its column is not on (AC7)
        w.do('menu "left:column:name"', 'press "col.plugin:made-up.col"')
        w.do('wait "left:column:plugin:made-up.col"')
        until(lambda: calls(w), "it was not asked")
        until(lambda: all("waiting" not in m["plugin"].values() for m in w.pane("left")["marks"]), "still waiting")
        first = calls(w)[0]["paths"]
        view = [m["name"] for m in w.pane("left")["marks"] if m["name"].endswith(".md")]
        equal([p.rsplit("/", 1)[1] for p in first], view)
        asked = lambda: [p for call in calls(w) for p in call["paths"]]
        settled = lambda: all("waiting" not in m["plugin"].values() for m in w.pane("left")["marks"])
        w.do("scroll 2000 5")
        until(lambda: len(asked()) > len(first) and settled(), "the next rows are not asked for")
        w.do("scroll -2000 5")
        time.sleep(0.5)
        equal(len(asked()), len(set(asked())))  # AC3: nothing twice
        w.write("N/0001.md", "longer than before")
        until(lambda: asked()[-1].endswith("/0001.md"), "a changed file is not asked again")
        equal(len(calls(w)[-1]["paths"]), 1)


def us49_values_sort_group_info():
    names = ["a.md", "b.md", "c.md", "d.md"]
    with Werf({n: n for n in names} | {"t.txt": ""}) as w:
        kinds = [{**COLUMN, "name": "day", "title": "Day", "value": "date"}, {**COLUMN, "name": "ok", "title": "Good", "value": "bool"},
            {**COLUMN, "name": "n", "title": "Count", "value": "number"}]
        values = lambda tool, all: {tool: {"values": [{"path": str(w.path(n)), "value": v} for n, v in all.items()]}}
        answers = values("werf.column.day", {"a.md": "2026-03-01T00:00:00Z", "b.md": "2026-01-01T00:00:00Z", "d.md": "2026-02-01T00:00:00Z"})
        answers |= values("werf.column.ok", {"a.md": True, "b.md": False, "c.md": True, "d.md": False}) | values("werf.column.n", {"a.md": 12})
        ready(w, kinds=kinds, answers=answers)
        w.key("cmd+\\")
        until(lambda: not w.pane("right")["shown"], "the second pane is still there")
        for part in ("day", "ok", "n"):
            w.do('menu "left:column:name"', f'press "col.plugin:made-up.{part}"')
        mark = lambda name: next(m["plugin"] for m in w.pane("left")["marks"] if m["name"] == name)
        until(lambda: mark("a.md") == {"made-up.day": "2026-03-01T00:00:00Z", "made-up.ok": True, "made-up.n": 12}, mark("a.md"))
        equal(mark("t.txt"), {"made-up.day": None, "made-up.ok": None, "made-up.n": None})
        w.row("left:row:a.md", "plugin:made-up.ok=Yes")
        w.do('press "left:column:plugin:made-up.day"')
        until(lambda: [n for n in w.rows() if n.endswith((".md", ".txt"))] == ["b.md", "d.md", "a.md", "c.md", "t.txt"], w.rows())
        w.do('press "left:column:plugin:made-up.day"')
        until(lambda: [n for n in w.rows() if n.endswith((".md", ".txt"))] == ["a.md", "d.md", "b.md", "c.md", "t.txt"], w.rows())
        w.do("press left:row:a.md")
        w.key("cmd+i")
        w.do('wait "info.value:plugin:made-up.n"')
        w.expect("info.value:plugin:made-up.n", "12")
        w.expect("info.value:plugin:made-up.ok", "Yes")
        # Yes and no stand in two groups (AC8).
        w.key("cmd+k")
        w.do('type ">arrange by: good"', "wait bar.line:1")
        lines = w.ids("bar.line")
        line = next(id for id, words in lines.items() if "Arrange By: Good" in words)
        w.do(f'press "{line}"')
        until(lambda: {"b.md", "d.md"} in (groups := [set(g["names"]) for g in w.pane("left")["groups"]]) and {"a.md", "c.md"} in groups, w.pane("left")["groups"])


def us49_slow_column():
    with Werf({"N/a.md": "", "N/b.md": ""}, {"pluginTimes": {"column": 1}}) as w:
        ready(w, kinds=[COLUMN], args=["--hang"])
        w.do("press left:row:N")
        w.key("cmd+down")
        until(lambda: w.pane("left")["rows"] == 2, "not open")
        w.do('menu "left:column:name"', 'press "col.plugin:made-up.col"')
        cells = lambda: [m["plugin"]["made-up.col"] for m in w.pane("left")["marks"]]
        until(lambda: cells() == ["waiting", "waiting"], "no dots")
        w.do('row "left:row:a.md"')
        until(lambda: cells() == [None, None], "not empty")
        w.do("wait plug.column.slow")
        time.sleep(1.5)
        equal(len(w.seen("pluginStarted")), 1)
        w.key("cmd+up")
        until(lambda: "N" in w.rows(), "not up")
        w.key("cmd+down")
        until(lambda: len(w.seen("pluginStarted")) == 2, "not asked again")


def us51_a_column_that_hangs():
    """AC5: a click shows its selection at once while a plugin does not answer, in a folder of 10,000 items."""
    with Werf({"N/": ""}, {"pluginTimes": {"column": 4}}) as w:
        for i in range(10_000):
            (w.path("N") / f"{i:05}.md").touch()
        ready(w, kinds=[COLUMN], args=["--hang"])
        w.do("wait left:row:N", "press left:row:N")
        w.key("cmd+down")
        until(lambda: w.pane("left")["rows"] == 10_000, "not open", 10)
        w.do('menu "left:column:name"', 'press "col.plugin:made-up.col"')
        until(lambda: info(w)["running"], "it does not run")
        before = len(w.seen("time", what="scrollGap"))
        w.do("scroll 300 30")
        gaps = [line["ms"] for line in w.seen("time", what="scrollGap")[before:]]
        assert not gaps or max(gaps) <= 200, gaps
        for number in range(5):
            name = w.rows()[3 + number]
            start = time.time()
            w.do(f"press left:row:{name}")
            until(lambda: w.pane("left")["selected"] == [name], "not selected")
            assert time.time() - start < (0.2 if IS_STAGE and not IS_SLOW else 1), time.time() - start


def us49_previews():
    with Server() as server, Werf({"m.xyz": "x", "t.xyz": "x", "a.md": "# Own"}) as w:
        pages = {"shows": "markdown", "text": f"# Title\n\n[more](http://127.0.0.1:{server.port}/?q=secret) <b>bold</b> ![pic](http://127.0.0.1:{server.port}/p.png)"}
        png(w.folder / "drawn.png")
        drawn = base64.b64encode((w.folder / "drawn.png").read_bytes()).decode()
        install(w, kinds=[PREVIEW, *({**PREVIEW, "name": name, "types": types} for name, types in {"two": ["md", "pdf"], "three": ["tbl"], "four": ["pix"], "five": ["bad"]}.items())],
            answers={"werf.preview.look": pages, "werf.preview.two": {"shows": "text", "text": "by the plugin"},
                "werf.preview.three": {"shows": "table", "columns": ["Knot", "Uses"], "rows": [["Bowline", "3"]]},
                "werf.preview.four": {"shows": "png", "data": drawn}, "werf.preview.five": {"shows": "cannot", "reason": "too old"}})
        w.write("p.pdf", "%PDF-1.4 broken")
        approve(w)
        w.key("shift+cmd+p")
        w.do("wait left:row:m.xyz", "press left:row:m.xyz")
        look = lambda: w.state()["preview"]
        until(lambda: look()["shows"] == "page", look())
        w.expect("lower:right:preview.by", "Preview by Made Up")
        assert "<b>bold</b>" in look()["text"], look()["text"]
        w.do("press left:row:a.md")
        until(lambda: "Own" in look().get("text", ""), look())
        w.missing("lower:right:preview.by", 1)
        w.do("press left:row:p.pdf")
        until(lambda: look().get("text") == "by the plugin", look())
        w.do("wait lower:right:preview.by")
        for name in ("k.tbl", "p.pix", "b.bad"):
            w.write(name, "x")
        w.do("wait left:row:k.tbl", "press left:row:k.tbl")
        until(lambda: "Bowline" in look().get("text", "") and "Uses" in look()["text"], look)
        w.do("wait lower:right:preview.by", "press left:row:p.pix")
        until(lambda: look()["shows"] == "picture", look)
        w.do("wait lower:right:preview.by", "press left:row:b.bad")
        w.says("plug.cannot", name="Made Up", reason="too old")
        w.missing("lower:right:preview.by", 1)
        equal(info(w)["faults"], 0)
        equal(server.count, 0)


def us49_sources():
    with Werf({"Found/in.txt": "", "one.txt": ""}) as w:
        items = [{"path": str(w.path("Found")), "title": "A Folder"}, {"path": str(w.path("one.txt")), "title": None},
            {"path": str(w.path("gone.txt")), "title": "Gone"}, {"path": str(w.folder / "state/plugins"), "title": "Secret"}]
        ready(w, kinds=[SOURCE], answers={"werf.source.found": {"items": items}})
        title = "sidebar:plugin:made-up.found"
        w.do(f'wait "{title}:title"')
        assert "plugin:made-up.found" in w.state()["folded"]
        equal(w.seen("pluginStarted"), [])
        w.do(f'press "{title}:title"', f'wait "{title}:1"')
        w.expect(f"{title}:1", "A Folder")
        w.expect(f"{title}:2", "one.txt")
        w.missing(f"{title}:3", 0)
        equal(len(calls(w)), 1)
        w.do(f'press "{title}:2"')
        until(lambda: w.pane("left")["selected"] == ["one.txt"], "not selected")
        w.do(f'press "{title}:1"')
        until(lambda: w.pane("left")["folder"] == str(w.path("Found")), "not open")
        w.do(f'press "{title}:again"')
        until(lambda: len(calls(w)) == 2, "not asked again")
        w.quit()
        w.start()
        w.do(f'wait "{title}:title"')
        assert "plugin:made-up.found" in w.state()["folded"]
        w.do(f'menu "{title}"', 'press "context:cmd.hideSection"')
        w.missing(f"{title}:title")
        equal(len(calls(w)), 2)


def us50_no_sandbox_and_access():
    with Werf({"a.txt": "a"}) as w:
        cannot = {"answer": "cannot", "reason": "no access", "access": "fullDisk"}
        ready(w, answers={"werf.action.go": cannot}, level="open")
        pick(w, "a.txt")
        real = os.path.realpath(w.folder / "state/plugins/made-up/bin/made-up")
        w.says("plug.access", name="Made Up", program=real, place=TEXTS["plug.access.fullDisk"])  # AC18: by its real path
        w.do("press notice:1:plug.access.open")
        until(lambda: w.seen("systemSetting", which="fullDiskAccess"), w.seen()[-3:])
        equal(info(w)["faults"], 0)
        w.quit()
        w.facts["sandbox"] = False
        w._facts()
        w.start()
        is_now(w, "noSandbox")
        w.says("plug.noSandbox")
        open_tab(w)
        w.do(f'expect "settings:plugin:made-up" "{TEXTS["plug.state.noSandbox"]}"')
        equal(w.state()["plugins"]["sandbox"], False)


def us51_idle_and_keyboard():
    with Werf({"a.txt": "a"}, {"pluginTimes": {"idle": 1, "check": 0.5}}) as w:
        for number in range(5):
            install(w, f"p{number}", name=f"P{number}", answers={"werf.action.go": {"answer": "text", "text": "hi"}})
        approve(w, "p0", "p1", "p2")
        equal([w.state()["plugins"][k] for k in ("timers", "watches")], [0, 0])
        w.do("menu left:row:a.txt")
        w.key("esc")
        w.select("a.txt")
        # A contained one starts for each call; one that keeps running ends after a time without a call.
        pick(w, "a.txt", id="p0")
        until(lambda: w.seen("pluginEnded"), "it does not end")
        equal([w.state()["plugins"][k] for k in ("timers", "watches")], [0, 0])
        open_tab(w)
        w.key("down", "down", "down", "down", "return")  # p3 waits
        w.do("wait plug.ok.go")
        w.key("esc")
        w.missing("plug.ok.go")
        w.key("esc")
        w.missing("settings:plugins")
