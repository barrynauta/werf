"""US-21 and parts of US-17 and US-22: what a session changed, and the way back."""
import json, os, shutil, subprocess, threading, time
from werf import TEXTS, Disk, Failed, Werf, equal, until
from claude import Claude
from sessions import allowed
from work import two


def versions(w):
    """What Werf keeps, apart from its list."""
    return [p.name for p in (w.folder / "state/versions").rglob("*") if p.is_file() and p.name != "changes.jsonl"]


def panel(w, *names):
    """Opens the view of the only session, and waits for its rows."""
    def opens():
        w.do("press menu:cmd.changes")
        return "changes" in w.ids("changes")
    until(opens, "no changes yet")
    rows(w, *names)


def rows(w, *names):
    def there():
        return sorted(k.split(":", 1)[1] for k in w.ids("chg.row:") if k.count(":") == 1)
    until(lambda: there() == sorted(names), f"not in the list: {names}, but {there()}")


def change(w, name, text, s):
    s.do("edit", file=str(w.path(name)), text=text)


OLD = "one\ntwo\nthree\nfour\n"


def us21_list_and_put_back():
    with Claude({"A/old.txt": OLD, "A/mv.txt": "m", "B/": ""}) as w:
        s = w.outside("A", name="boat-shed")
        s.tool("look")
        w.do(f'click "{w.notice("allow.yes")}"')
        change(w, "A/old.txt", OLD.replace("two", "2").replace("three", "3"), s)
        change(w, "A/new.txt", "made", s)
        asked = s.ask("show_plan", title="Sort", steps=[
            {"kind": "move", "from": str(w.path("A/mv.txt")), "to": str(w.path("B/mv.txt"))}])
        w.do(f'press "{w.notice("plan.look")}"', "wait ghost.go")
        w.key("return")
        w.has("B/mv.txt")
        s.answer(asked)
        panel(w, "old.txt", "new.txt", "mv.txt")  # AC1
        w.row("chg.row:old.txt", "Changed")
        w.row("chg.row:new.txt", "New")
        w.row("chg.row:mv.txt", "Moved from A")
        w.do('click "chg.row:old.txt"', "wait chg.before")  # AC2
        until(lambda: "-two" in w.do('tree "chg.before"'), "no old lines")
        for side, wanted in (("before", ("-two", "-three", " four")), ("now", ("+2", "+3", " four"))):
            tree = w.do(f'tree "chg.{side}"')
            assert all(line in tree for line in wanted), tree
        w.do('press "chg.row:old.txt:putBack"', "wait ghost.go")  # AC3
        assert "2\n" in w.text("A/old.txt")
        w.key("return")
        w.has("A/old.txt", OLD)
        w.key("cmd+z")  # AC11
        until(lambda: "2\n" in (w.text("A/old.txt") or ""), "not as the session left it")
        panel(w, "old.txt", "new.txt", "mv.txt")
        w.do("press chg.all", "wait ghost.go")  # AC4
        w.key("return")
        w.has("A/old.txt", OLD)
        w.has("A/mv.txt", "m")
        w.gone("A/new.txt")
        until(lambda: {"new.txt", "old.txt"} <= set(w.trash()), f"in the Trash: {w.trash()}")


def us21_commands():
    with Claude({"A/gone.txt": "gone", "A/from.txt": "f", "A/same.txt": "s", "A/deep/x.txt": "x"}) as w:
        s = w.outside("A", name="boat-shed")
        s.do("bash", command="rm gone.txt deep/x.txt")
        panel(w, "gone.txt", "x.txt")
        w.row("chg.row:gone.txt", "Deleted", "probably this session")  # AC6
        w.do('press "chg.row:gone.txt:putBack"', "wait ghost.go")  # AC5
        w.key("return")
        w.has("A/gone.txt", "gone")
        s.do("bash", command="mv from.txt to.txt")
        panel(w, "gone.txt", "x.txt", "to.txt")
        w.do("press chg.all", "wait ghost.go")  # AC19
        w.key("return")
        w.has("A/from.txt", "f")
        w.gone("A/to.txt")
        w.has("A/deep/x.txt", "x")
        until(lambda: "to.txt" in w.trash(), "not in the Trash")
        w.has("A/same.txt", "s")


def us21_both_changed():
    with Claude({"A/a.txt": "old\n"}) as w:
        s = w.outside("A", name="boat-shed")
        change(w, "A/a.txt", "session\n", s)
        time.sleep(0.2)
        w.write("A/a.txt", "mine\n")
        panel(w, "a.txt")
        w.do('click "chg.row:a.txt"', 'press "chg.row:a.txt:putBack"', 'wait "chg.row:a.txt:mine"')  # AC8
        w.has("A/a.txt", "mine\n")
        w.do('press "chg.row:a.txt:mine"')
        w.has("A/a.txt", "mine\n")
        w.key("esc")


def us21_put_the_old_one_back():
    with Claude({"A/a.txt": "old\n"}) as w:
        s = w.outside("A", name="boat-shed")
        change(w, "A/a.txt", "session\n", s)
        time.sleep(0.2)
        w.write("A/a.txt", "mine\n")
        panel(w, "a.txt")
        w.do('click "chg.row:a.txt"', 'press "chg.row:a.txt:putBack"', 'press "chg.row:a.txt:old"')
        if "ghost.go" in w.ids("ghost.go"):
            w.key("return")
        w.has("A/a.txt", "old\n")
        until(lambda: w.trash() == ["a.txt"], "mine is not in the Trash")


def us21_large_and_cannot():
    with Claude({"A/a.txt": "a", "A/b.txt": "b"}) as w:
        with open(w.path("A/large.bin"), "wb") as file:
            file.truncate(150_000_000)
        s = w.outside("A", name="boat-shed")
        for name in ("a.txt", "b.txt", "large.bin"):
            change(w, f"A/{name}", "new", s)
        panel(w, "a.txt", "b.txt", "large.bin")
        w.row("chg.row:large.bin", "files above")  # AC9
        w.do("press chg.all", "wait ghost.go")  # AC10
        w.expect("chg.cannot", "1 of 3 cannot be put back")
        w.key("return")
        w.has("A/a.txt", "a")
        w.has("A/b.txt", "b")
        w.has("A/large.bin", "new")


def us21_quiet_lines():
    with Claude({"A/a.txt": ""}) as w:
        s = w.claude()  # AC7: in the home folder
        w.expect("lower:left:quiet", "cannot be brought back", "home folder")
        w.key("cmd+,")
        w.do("press set.tab.claude", 'press "settings:keepCopy"')
        w.key("esc")
        time.sleep(0.3)  # until macOS has taken the window from above the list
        w.do('double "left:row:A"', "wait left:row:a.txt")
        s = w.claude()  # AC16
        w.expect("lower:left:quiet", "cannot be brought back", "switched off")


def us21_file_made_beside_a_command():
    with Claude({"A/": ""}) as w:
        s = w.outside("A", name="boat-shed")
        command = threading.Thread(target=lambda: s.do("bash", command="touch started; sleep 1; echo x > own.txt"))
        command.start()
        w.has("A/started")
        w.write("A/mine.txt", "of the user")
        command.join()
        panel(w, "started", "own.txt", "mine.txt")
        w.row("chg.row:mine.txt", "probably this session")  # AC17


def us21_age_and_space():
    with Claude({"A/a.txt": "1", "A/b.txt": "2"}, {"now": "2026-12-25T12:00:00Z"},
                {"settings": [{"id": "changeSizeMB", "value": 1000}]}) as w:
        s = w.outside("A", name="boat-shed")
        change(w, "A/a.txt", "x", s)
        change(w, "A/b.txt", "y", s)
        until(lambda: len(versions(w)) == 2, f"kept: {versions(w)}")
        w.world(now="2027-01-02T13:00:00Z")  # AC12, AC22
        until(lambda: not versions(w), "still kept")
        for name in ("c1", "c2", "c3"):  # AC13
            with open(w.path(f"A/{name}.bin"), "wb") as file:
                file.write(os.urandom(1000) * 400_000)
            change(w, f"A/{name}.bin", "x", s)
        until(lambda: len(versions(w)) == 2, f"kept: {versions(w)}")
        total = sum(p.stat().st_size for p in (w.folder / "state/versions").rglob("*") if p.is_file())
        assert total <= 1_000_000_000, total


def us21_final_delete():
    with Claude({"A/a.txt": "1", "A/b.txt": "2"}) as w:
        s = w.outside("A", name="boat-shed")
        s.tool("look")
        w.do(f'click "{w.notice("allow.yes")}"')
        change(w, "A/a.txt", "x", s)
        change(w, "A/b.txt", "y", s)
        until(lambda: len(versions(w)) == 2, f"kept: {versions(w)}")
        w.do('double "left:row:A"', "wait left:row:a.txt")
        w.select("a.txt")
        w.key("opt+cmd+delete")  # AC14
        w.key("cmd+delete")
        w.gone("A/a.txt")
        until(lambda: len(versions(w)) == 1, f"kept: {versions(w)}")
        s.ask("show_plan", title="Out", steps=[{"kind": "trash", "from": str(w.path("A/b.txt"))}])
        w.do(f'press "{w.notice("plan.look")}"', "wait ghost.go")
        w.key("return")
        w.gone("A/b.txt")
        w.do("wait trash.size.one", "press trash.emptyButton")  # AC21
        w.key("cmd+delete")
        until(lambda: not versions(w), f"kept: {versions(w)}")


def us21_after_a_restart():
    with Claude({"A/a.txt": "1", "B/": ""}) as w:
        s = allowed(w, "A")
        asked = s.ask("show_plan", title="Sort", steps=[{"kind": "move", "from": str(w.path("A/a.txt")), "to": str(w.path("B/a.txt"))}])
        w.do(f'press "{w.notice("plan.look")}"', "wait ghost.go")
        w.key("return")
        w.has("B/a.txt")
        s.answer(asked)
        time.sleep(0.5)  # the run ends just after the file is there; before that Werf rightly asks (6.11)
        w.quit()
        w.start()
        panel(w, "a.txt")
        w.do("press chg.all", "wait ghost.go")  # AC15
        w.key("return")
        w.has("A/a.txt", "1")
        w.gone("B/a.txt")


def us21_no_trash():
    disk = Disk.get()
    disk.write("a.txt", "old")
    with Claude({"A/": ""}, {"disks": [disk.fact(trash=False)]}) as w:
        s = w.outside("A", name="boat-shed")
        s.do("edit", file=str(disk.path / "a.txt"), text="new")
        s.do("edit", file=str(disk.path / "made.txt"), text="made")
        panel(w, "a.txt", "made.txt")
        w.do("press chg.all")  # AC20
        time.sleep(0.5)
        if "ghost.go" in w.ids("ghost.go"):
            w.key("return")
            time.sleep(0.5)
        equal((disk.path / "a.txt").read_text(), "new")
        equal((disk.path / "made.txt").read_text(), "made")
        until(lambda: {"a.txt", "made.txt"} <= {v for k, v in w.ids("dialog").items()}, "not both files are listed")
        equal(w.ids("dialog.reason")["dialog.reason"], TEXTS["reason.noTrash"].replace("{disk}", disk.name))


def us21_werf_does_not_answer():
    import signal
    with Claude({"A/a.txt": "1"}) as w:
        s = w.outside("A", name="boat-shed")
        w.app.send_signal(signal.SIGSTOP)
        try:
            for event in ({"event": "PreToolUse", "tool_name": "Write", "tool_input": {"file_path": str(w.path("A/a.txt"))}, "tool_use_id": "x"},
                          {"event": "SessionEnd"}):
                said = s.do("hook", **event)
                equal((said["code"], said["out"]), (0, ""))
                assert said["seconds"] < (1.8 if event["event"] == "PreToolUse" else 1.4), said  # AC18
        finally:
            w.app.send_signal(signal.SIGCONT)


def us21_large_folder_with_repositories():
    """AC24 to AC26: of a large folder only the repository that a command works in is copied (D47)."""
    with Claude({"A/one/x.txt": "x", "A/one/m.txt": "m", "A/one/.git/HEAD": "h", "A/two/y.txt": "y", "A/two/.git/HEAD": "h",
                 "A/loose.txt": "l", "A/in.txt": "i"}) as w:
        folder = w.path("A")
        for number in range(20_100):
            if number % 300 == 0:
                (folder / f"d{number // 300}").mkdir()
            (folder / f"d{number // 300}/{number}").touch()
        s = w.outside("A", name="boat-shed")
        times = []
        def run(command):
            said = s.do("bash", command=command, seconds=20)
            times.append((round(said["before"], 2), round(said["after"], 2)))
        run("cd one && rm x.txt")  # the first command already
        panel(w, "x.txt")
        w.do('press "chg.row:x.txt:putBack"', "wait ghost.go")
        w.key("return")
        w.has("A/one/x.txt", "x")
        run(f"cd {folder}/two; rm y.txt; echo z > z.txt; rm ../loose.txt")
        panel(w, "x.txt", "y.txt", "z.txt", "loose.txt")  # each once
        w.do('press "chg.row:y.txt:putBack"', "wait ghost.go")
        w.key("return")
        w.has("A/two/y.txt", "y")
        equal([k for k in w.ids("chg.row:loose.txt") if k.endswith("putBack")], [])  # only listed
        run("cd one && mv m.txt ../out.txt && mv ../in.txt in.txt")
        panel(w, "x.txt", "y.txt", "z.txt", "loose.txt", "m.txt", "out.txt", "in.txt")
        print("      before and after each command:", times)
        assert max(max(t) for t in times) <= 2, times
        until(lambda: not [p for p in (w.folder / "state/versions").iterdir() if (p / "one").exists() or (p / "two").exists()], "a copy stays")


def us21_quiet_line_of_a_large_folder():
    with Claude({"A/one/.git/HEAD": "h"}) as w:
        for number in range(20_100):
            if number % 300 == 0:
                w.path(f"A/d{number // 300}").mkdir()
            w.path(f"A/d{number // 300}/{number}").touch()
        w.do('double "left:row:A"', "wait left:row:d0")
        w.claude()
        w.expect("lower:left:quiet", "only inside the Git repository")
        w.path("A/.git").mkdir()
        w.claude()
        w.expect("lower:left:quiet", "cannot be brought back", "20,000 items")


def us21_twenty_commands():
    with Claude({"A/": ""}) as w:
        folder = w.path("A")
        for number in range(19_800):
            if number % 200 == 0:
                (folder / f"d{number // 200}").mkdir()
            (folder / f"d{number // 200}/{number}").touch()
        s = w.outside("A", name="boat-shed")
        added = []
        for number in range(20):
            said = s.do("bash", command=f"echo {number} > d0/{number}", seconds=20)
            added.append(said["before"] + said["after"])
        print("      added per command:", [round(x, 2) for x in added])
        assert sorted(added)[18] <= 1 and max(added) <= 2, added  # AC23


def us22_log():
    odd = "odd ; name.txt"
    with Claude({f"A/{odd}": "1", "A/z.txt": "2", "B/": ""}) as w:
        s = allowed(w, "A", name="secret-session")
        change(w, "A/z.txt", "new", s)
        asked = s.ask("show_plan", title="Secret title", steps=[{"kind": "move", "from": str(w.path(f"A/{odd}")), "to": str(w.path(f"B/{odd}"))}])
        w.do(f'press "{w.notice("plan.look")}"', "wait ghost.go")
        w.key("return")
        w.has(f"B/{odd}")
        s.answer(asked)
        panel(w, odd, "z.txt")
        w.do('press "chg.row:z.txt:putBack"', "wait ghost.go")
        w.key("return")
        w.has("A/z.txt", "2")
        def text():
            return "".join(p.read_text() for p in (w.folder / "state/log").rglob("*") if p.is_file())
        until(lambda: "putBack" in text(), "no line for the way back")
        log = text()  # US-22/AC9
        for word in ("odd", "secret", "Secret", str(w.home), "z.txt"):
            assert word not in log, word
        for event in ("permissionGiven", '"kind":"move"'):
            assert event in log, f"{event} is not in {log}"


def us22_log_of_macos():
    disk = Disk.get("Tiny", size="6m")
    with Werf({"big secret.bin": "x" * 9_000_000}, {"disks": [disk.fact()]}) as w:  # US-22/AC6
        two(w, disk)
        w.select("big secret.bin")
        w.key("f6")
        words = ["/usr/bin/log", "show", "--last", "1m", "--style", "compact", "--predicate",
                 f'subsystem BEGINSWITH "be.nauta.werf" AND processID == {w.app.pid}']
        def lines():
            return subprocess.run(words, capture_output=True, text=True).stdout
        log = until(lambda: "code=diskFull" in (text := lines()) and text, "not in the log of macOS", 20)
        for word in ("secret", "big", str(w.home), "Tiny"):
            assert word not in log, word
        w.has("big secret.bin")


def us22_other_terminal():
    with Werf({"A/": ""}, {"programs": {"terminals": ["Terminal", "iTerm"]}}) as w:  # US-22/AC1
        w.key("cmd+,")
        w.do("press set.tab.claude", 'choose "settings:terminalApp" "iTerm"')
        until(lambda: any(e["id"] == "terminalApp" and e["value"] == "iTerm" for e in (w.config("settings") or {"entries": []})["entries"]), "not kept")
        w.key("cmd+w")
        time.sleep(0.5)  # a window that closes also closes a menu
        w.do('menu "left:row:A"', 'expect "context:cmd.openIn" "Open in iTerm"', "press context:cmd.openIn")
        until(lambda: w.seen("openedIn", app="iTerm", path=str(w.path("A"))), "not opened")


def us22_nothing_installed():
    with Werf({"a.txt": "a", "b.txt": "b"}, {"programs": {"terminals": [], "claude": None}}) as w:  # US-22/AC3
        w.select("a.txt")
        w.key("f5")
        w.has("Downloads/a.txt", "a")
        w.key("cmd+z")
        w.gone("Downloads/a.txt")
        w.select("b.txt")
        w.key("f6")
        w.gone("b.txt")
        w.key("cmd+z")
        w.has("b.txt", "b")
        equal(w.ids("notice:"), {})


def us22_names_for_voiceover():
    with Claude({"A/a.txt": "1"}) as w:  # US-22/AC7
        s = allowed(w, "A", name="boat-shed")
        change(w, "A/a.txt", "2", s)
        w.key("cmd+j")
        w.do('double "left:row:A"', "wait left:row:a.txt")
        w.select("a.txt")
        w.key("cmd+b")
        w.do('click "boat.picture"', "wait boat.panel")
        names = {**w.ids("boat"), **w.ids("lower"), **w.ids("sidebar:sessions")}
        w.key("esc")
        panel(w, "a.txt")
        names |= w.ids("chg.")
        nameless = [name for name, words in names.items() if not words.split("|")[0].strip()]
        equal(nameless, [])
