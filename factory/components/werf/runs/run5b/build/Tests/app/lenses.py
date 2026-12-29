"""US-39 to US-43: what git says, the lenses, the marks for changes, the duck, and the price of it all."""
import json, os, pathlib, subprocess, time
from claude import Claude
from compare import both, compare, compared, opens
from preview import drive
from werf import TEXTS, Disk, Failed, Werf, equal, until
from zips import ITEMS, enter, make

DAY = 86_400


def git(place, *words, **more):
    env = {**os.environ, "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_SYSTEM": "/dev/null"}
    return subprocess.run(["/usr/bin/git", "-C", str(place), "-c", "user.name=t", "-c", "user.email=t@t", *words], check=more.get("check", True), capture_output=True, text=True, env=env).stdout


def repository(place, **files):
    place.mkdir(parents=True, exist_ok=True)
    git(place, "init", "-b", "main")
    for name, text in {"a.txt": "a", "same.txt": "s", **files}.items():
        (place / name).parent.mkdir(parents=True, exist_ok=True)
        (place / name).write_text(text)
    git(place, "add", ".")
    git(place, "commit", "-m", "one")
    return place


def words(w, side="left"):
    return {m["name"]: m["git"] for m in w.pane(side)["marks"] if m["git"]}


def says(w, wanted, seconds=5):
    lower = lambda found: {k: v.lower() for k, v in found.items()}
    until(lambda: lower(words(w)) == lower(wanted), f"not the words {wanted}, but {words(w)}", seconds)


def column(w):
    w.do('menu "left:column:name"', "press col.git", "sleep 0.1")


def line(w):
    return " ".join(w.ids("status").values())


def row(w, name, side="left"):
    return next(m for m in w.pane(side)["marks"] if m["name"] == name)


# US-39


def us39_words():
    with Werf({"Plain/x": ""}, start=False) as w:
        place = repository(w.path("R"), **{"moved.txt": "a long line to be found again\n" * 5, "both.txt": "1", "sub/f": "f", "del/f": "f", "del/g": "g"})
        git(place, "checkout", "-b", "other")
        (place / "both.txt").write_text("2")
        git(place, "commit", "-am", "two")
        git(place, "checkout", "main")
        (place / "both.txt").write_text("3")
        git(place, "commit", "-am", "three")
        git(place, "merge", "other", check=False)
        git(place, "mv", "moved.txt", "new name.txt")
        (place / "a.txt").write_text("changed")
        (place / "added.txt").write_text("added")
        git(place, "add", "added.txt")
        (place / "new é\nline.txt").write_text("n")
        (place / "sub/new").write_text("n")
        (place / "sub/f").write_text("changed")
        (place / "del/f").unlink()
        w.start()
        opens(w, "left", "R")
        time.sleep(0.3)
        equal((words(w), w.seen("git")), ({}, []))  # AC13
        column(w)  # AC1, AC3, AC12, AC14, AC15
        wanted = {"a.txt": "Changed", "both.txt": "Conflict", "new name.txt": "Renamed", "added.txt": "Added", "sub": "Changed", "del": "Changed"}
        def right():
            now = {k.replace("\u0301", "") if "line" in k else k: v.lower() for k, v in words(w).items()}
            odd = [v for k, v in now.items() if "line" in k]
            return odd == ["new"] and {k: v for k, v in now.items() if "line" not in k} == {k: v.lower() for k, v in wanted.items()}
        until(right, f"not the words, but {words(w)}")
        w.row("left:row:a.txt", "git=Changed")  # AC7
        assert "Branch main" in line(w) and "1 deleted" in line(w), line(w)  # AC4
        equal((w.state()["git"]["branch"], w.state()["git"]["deleted"]), ("main", 1))
        (place / "same.txt").write_text("other")  # AC2
        until(lambda: words(w).get("same.txt", "").lower() == "changed", "no word for the change", 3)
        assert not (place / ".git/index.lock").exists()  # AC11
        w.quit()  # AC16
        w.start()
        assert "git" in w.pane("left")["columns"], w.pane("left")["columns"]
        opens(w, "left", "Plain")
        assert "git" not in w.pane("left")["columns"]
        column(w)
        until(lambda: TEXTS["git.none"] in line(w), f"{line(w)}")  # AC5
        equal(words(w), {})


def us39_programs_missing_slow():
    with Werf(start=False) as w:
        place = repository(w.path("R"), **{".gitattributes": "*.txt filter=evil\n"})
        trap = w.folder / "ran"
        script = w.folder / "evil.sh"
        script.write_text(f"#!/bin/sh\necho $0 $@ >> '{trap}'\ncat\n")
        script.chmod(0o755)
        for name in ("core.fsmonitor", "filter.evil.clean", "filter.evil.smudge", "filter.evil.process"):
            git(place, "config", name, str(script))
        (place / ".git/hooks").mkdir(exist_ok=True)
        for hook in ("post-index-change", "fsmonitor-watchman"):
            (place / ".git/hooks" / hook).write_text(script.read_text())
            (place / ".git/hooks" / hook).chmod(0o755)
        (place / "a.txt").write_text("b")
        before = {p: p.stat().st_mtime_ns for p in (place / ".git").rglob("*")}
        w.start()
        opens(w, "left", "R")
        column(w)  # AC10, AC11
        until(lambda: words(w).get("a.txt", "").lower() == "changed", f"{words(w)}")
        time.sleep(0.3)
        equal((trap.exists(), {p: p.stat().st_mtime_ns for p in (place / ".git").rglob("*")} == before), (False, True))
        w.world(programs={"git": None})  # AC6
        w.do('click "places:1"', 'wait "left:row:R"', 'double "left:row:R"')
        w.says("git.missing", where=("message", "notice:", "status"))
        equal(words(w), {})
        slow = w.folder / "slow.sh"
        slow.write_text("#!/bin/sh\nexec sleep 60\n")
        slow.chmod(0o755)
        w.world(programs={"git": str(slow)})
        w.do('click "places:1"', 'wait "left:row:R"', 'double "left:row:R"', 'wait "left:row:same.txt"')
        start = time.time()
        w.select("same.txt")  # AC9: the list works meanwhile
        w.says("git.slow", where=("message", "notice:", "status"), seconds=13)
        assert 8 < time.time() - start < 12.5, time.time() - start
        equal(w.state()["git"]["why"], "slow")


def us39_cloud():
    with Werf(start=False) as w:
        repository(w.path("Cloud"))
        (w.path("Cloud/a.txt")).write_text("b")
        w.facts = drive(w, ("Cloud/same.txt", 5_000_000))
        w._facts()
        w.start()
        opens(w, "left", "Cloud")
        column(w)  # AC8
        until(lambda: TEXTS["git.cloud"] in line(w) or any(TEXTS["git.cloud"] in t for t in w.ids("message").values()), line(w))
        equal((words(w), w.seen("git"), w.seen("download"), w.state()["git"]["why"]), ({}, [], [], "cloud"))
        w.quit()  # also right after a start
        w.start()
        until(lambda: w.state()["git"]["why"] == "cloud", w.state()["git"])
        equal(w.seen("git"), [])


# US-40


def us40_hold_and_stay():
    with Werf(start=False) as w:
        now = time.time()
        for name, size, days in (("big.bin", 1000, 0), ("half.bin", 500, 3 * 365 + 5), ("later.bin", 10, -2), ("month.bin", 100, 70)):
            w.write(f"S/{name}", "x" * size)
            os.utime(w.path(f"S/{name}"), (now - days * DAY, now - days * DAY))
        w.write("S/F/deep", "x" * 250)
        w.facts = {"holdCounting": [str(w.path("S/F"))]}
        w._facts()
        w.start()
        opens(w, "left", "S")
        w.do('click "left:row:half.bin"')
        before = w.pane("left")
        w.do("keydown opt+1")  # AC1
        until(lambda: (w.state()["lens"] or {}).get("name") == "size", "no lens")
        equal(w.state()["lens"]["stays"], False)
        until(lambda: row(w, "big.bin")["bar"] == 1 and abs(row(w, "half.bin")["bar"] - 0.5) < 0.01, f"{w.pane('left')['marks']}")
        assert not row(w, "F")["bar"] and "counting" in w.do('row "left:row:F"').lower(), w.do('row "left:row:F"')  # AC9
        w.world(holdCounting=[])
        until(lambda: abs((row(w, "F")["bar"] or 0) - 0.25) < 0.01, "no bar for the folder")
        assert TEXTS["lens.size.help"] in line(w)
        w.do("keyup opt+1")  # AC4
        until(lambda: w.state()["lens"] is None, "the lens stays")
        equal([w.pane("left")[k] for k in ("selected", "sort", "rows")], [before[k] for k in ("selected", "sort", "rows")])
        w.do('hold "lens:age" "lens:age"')  # AC2, AC10
        until(lambda: (w.state()["lens"] or {}).get("name") == "age", "no lens by the button")
        equal((row(w, "big.bin")["age"], row(w, "half.bin")["age"], row(w, "later.bin")["age"], row(w, "month.bin")["age"]), ("today", "3 years", "in the future", "2 months"))
        strengths = {n: row(w, n)["strength"] for n in ("big.bin", "half.bin", "later.bin", "month.bin")}
        assert strengths["big.bin"] == strengths["later.bin"] == 100 and strengths["half.bin"] < strengths["month.bin"] < 100, strengths
        assert "3 years" in w.do('row "left:row:half.bin"')  # AC7
        w.do("drop")
        until(lambda: w.state()["lens"] is None, "the lens stays after the button")
        w.do("press menu:cmd.lensAge")  # AC5
        until(lambda: w.state()["lens"] == {"name": "age", "stays": True}, "does not stay")
        w.key("esc")
        until(lambda: w.state()["lens"] is None, "Esc does not end it")
        w.key("cmd+k")
        w.do('type ">size lens"', "wait bar.line:1")
        w.key("return")
        until(lambda: w.state()["lens"] == {"name": "size", "stays": True}, "not from the one bar")
        w.do("press menu:cmd.lensSize")
        until(lambda: w.state()["lens"] is None, "still on")
        w.key("cmd+1")  # AC14
        w.do("keydown opt+1")
        until(lambda: TEXTS["lens.listOnly"] in line(w), line(w))
        w.do("keyup opt+1")
        w.key("cmd+2")
        w.key("cmd+k")  # AC11
        w.do("keydown opt+1", "keyup opt+1")
        equal(w.state()["lens"], None)
        w.key("esc", "esc")
        w.do('click "left:row:big.bin"', "keydown opt+2")  # AC8
        until(lambda: w.state()["lens"], "no lens")
        w.world(inFront=False)
        until(lambda: w.state()["lens"] is None, "the lens stays in another app")


def us39_nonsense():
    """A program that stands there as git and prints anything but an answer (NAT-18)."""
    real = '*rev-parse*) echo; echo true;; *config*) exit 1;;'
    for script in ("echo nonsense; echo more", "exit 0", f'case "$*" in {real} *) echo nonsense;; esac'):
        with Werf({"R/a.txt": "a"}, start=False) as w:
            odd = w.path("odd.sh")
            odd.write_text("#!/bin/sh\n" + script + "\n")
            odd.chmod(0o755)
            w.facts = {"programs": {"git": str(odd)}}
            w._facts()
            w.start()
            w.do('double "left:row:R"')
            column(w)
            until(lambda: TEXTS["git.failed"] in line(w), f"{line(w)}")
            equal((w.state()["git"]["why"], words(w)), ("failed", {}))
            w.write("R/b.txt", "b")
            w.do('wait "left:row:b.txt"', 'click "left:row:b.txt"')


def us40_git_and_themes():
    with Werf({"Plain/x": "", "Cloud/f": "x"}, start=False) as w:
        place = repository(w.path("R"))
        (place / "a.txt").write_text("b")
        os.utime(w.path("Plain/x"), (1_500_000_000, 1_500_000_000))
        w.facts = drive(w, ("Cloud/f", 5_000_000))
        w._facts()
        w.start()
        opens(w, "left", "R")
        w.do("keydown opt+3")  # AC3
        says(w, {"a.txt": "Changed"})
        w.do("keyup opt+3")
        until(lambda: words(w) == {}, "the word stays")
        opens(w, "left", "Plain")
        w.do("keydown opt+3")  # AC12
        until(lambda: TEXTS["git.none"] in line(w), line(w))
        w.do("keyup opt+3")
        opens(w, "left", "Cloud")
        for number in "123":  # AC6
            w.do(f"keydown opt+{number}", "sleep 0.2", f"keyup opt+{number}")
        equal((w.seen("download"), w.seen("git", folder=str(w.path("Cloud")))), ([], []))
        opens(w, "left", "Plain")
        w.do("press menu:cmd.lensAge")
        for theme in ("harbour", "drydock", "system", "night"):  # AC13; a unit test measures the contrast
            w.key("cmd+,")
            w.do("press set.tab.look", f"press settings:theme:{theme}")
            w.key("cmd+w")
            strength = until(lambda: w.state()["theme"]["name"] == theme and row(w, "x")["strength"], "not that theme")
            assert 40 <= strength < 100, (theme, strength)


# US-41


def marked(w, side="left"):
    return sorted(m["name"] for m in w.pane(side)["marks"] if m["changed"])


def us41_since_the_last_visit():
    with Werf({**{f"D/{n}": "x" for n in "0123456789"}, "New/x": "", "T/": ""}) as w:
        opens(w, "left", "D")
        time.sleep(0.3)
        equal(marked(w), [])  # AC7
        opens(w, "left")
        time.sleep(1.1)
        w.write("D/added", "a")
        w.write("D/3", "changed")
        opens(w, "left", "D")  # AC1
        until(lambda: marked(w) == ["3", "added"], f"marked: {marked(w)}")
        start = time.time()
        assert "changed since your last visit" in w.do('row "left:row:added"'), w.do('row "left:row:added"')
        until(lambda: marked(w) == [], "the marks do not fade", 12)  # AC2
        assert 8.5 < time.time() - start < 11.5, time.time() - start
        opens(w, "left")
        time.sleep(1.1)
        for name in "012345":
            w.write(f"D/{name}", "again")
        w.write("D/.hidden", "not shown, so not counted")
        opens(w, "left", "D")  # AC3
        until(lambda: "6 items changed since your last visit" in line(w), line(w))
        equal((marked(w), w.pane("left")["changedCount"]), ([], 6))
        w.quit()  # AC8
        time.sleep(1.1)
        w.write("D/7", "while away")
        w.start()
        until(lambda: marked(w) == ["7"], f"after a new start: {marked(w)}")
        opens(w, "left")
        w.select("New")  # AC11
        w.do('click "places:1"')
        w.key("tab")
        w.do('click "places:1"', 'double "right:row:T"')
        until(lambda: w.pane("right")["folder"].endswith("/T"), "not in T")
        w.do('click "places:1"')
        w.key("tab")
        w.do('drag "left:row:New" "left:row:T"')
        w.has("T/New/x")
        opens(w, "left", "T")
        time.sleep(0.4)
        equal(marked(w), [])
        folders = (w.folder / "config/folders.json").read_text()  # AC14
        assert "added" not in folders and "while away" not in folders, folders


def us41_changing_now():
    with Claude({"D/sub/f": "", "D/a": "", "E/x": ""}) as w:
        opens(w, "left", "D")
        opens(w, "right", "D")
        opens(w, "left", "D")
        time.sleep(2.5)
        now = lambda side="left": sorted(m["name"] for m in w.pane(side)["marks"] if m["now"])
        for number in range(5):  # AC4, AC15
            w.write("D/a", "x" * number)
            time.sleep(0.1)
        until(lambda: now() == ["a"] and now("right") == ["a"], f"{now()} {now('right')}")
        last = time.time()
        assert not row(w, "a")["claude"] and "is changing now" in w.do('row "left:row:a"')  # AC6
        until(lambda: now() == [], "does not stop", 4)
        assert 1 < time.time() - last < 3.2, time.time() - last
        w.outside("D", name="boat-shed").status("busy")
        until(lambda: len(w.sessions()) == 1, "no session")
        w.write("D/sub/f", "by claude")  # AC5
        until(lambda: now() == ["sub"] and row(w, "sub")["claude"], f"{w.pane('left')['marks']}")
        assert TEXTS["mark.claude"] in w.do('row "left:row:sub"'), w.do('row "left:row:sub"')
        w.world(reduceMotion=True)  # AC9
        w.write("D/a", "still")
        until(lambda: "a" in now() and "is changing now" in w.do('row "left:row:a"'), "no mark that stands still")
    with Claude({"a": ""}) as w:  # AC10
        w.outside("", name="home-session").status("busy")
        until(lambda: len(w.sessions()) == 1, "no session")
        time.sleep(2.2)
        w.write("a", "x")
        until(lambda: row(w, "a")["now"], "no mark")
        equal(row(w, "a")["claude"], False)


def us41_many():
    with Werf(start=False) as w:
        for number in range(1000):
            w.write(f"D/f{number:04}", "")
        w.start()
        opens(w, "left", "D")
        work = subprocess.Popen(["/usr/bin/python3", "-c", f"import time\nfor n in range(1000):\n open('{w.path('D')}/f%04d' % n,'w').write('x'); time.sleep(0.004)"])
        for _ in range(6):  # AC13
            w.do("scroll 40 60", "scroll -40 60")
        work.wait(20)
        time.sleep(0.5)
        gaps = [l["ms"] for l in w.seen("time", what="scrollGap")]
        assert gaps and max(gaps) <= 100, gaps


# US-42


def us42_empty_folder():
    with Werf({"E/": "", "H/.x": "", "F/abc": "", "Downloads/x.txt": "x"}) as w:
        opens(w, "left", "E")  # AC1, AC7
        until(lambda: w.state()["duck"] == ["left"], w.state()["duck"])
        texts = " ".join(w.ids("").values())
        assert TEXTS["pane.empty"] in texts and "duck" not in texts.lower(), texts
        w.do('menu "left:list"', "wait context:cmd.newFolder")  # AC4
        w.key("esc")
        w.do('drag "right:row:x.txt" "left:list" 0.5 0.35')
        w.has("E/x.txt", "x")
        until(lambda: w.state()["duck"] == ["right"], w.state()["duck"])
        opens(w, "left", "H")  # AC5
        time.sleep(0.2)
        assert "left" not in w.state()["duck"]
        opens(w, "left", "F")
        w.do('type "zzz"')
        until(lambda: w.rows() == [], "the filter leaves something")
        assert "left" not in w.state()["duck"]


def us42_long_copy():
    disk = Disk.get()
    with Werf({"long.bin": "x" * 400_000}, {"disks": [disk.fact()], "speed": 0, "now": "2026-12-27T10:00:00Z"}) as w:
        w.do('click "left:row:long.bin"')
        w.key("tab")
        w.do('click "sidebar:devices:2"')
        until(lambda: w.pane("right")["folder"] == str(disk.path), "not on the disk")
        w.key("tab", "f5")
        w.do("wait status.showQueue")
        w.world(now="2026-12-27T10:00:05Z")  # AC3
        time.sleep(0.3)
        equal(w.state()["duck"], [])
        w.world(now="2026-12-27T10:00:11Z", reduceMotion=True)  # AC2, AC6
        until(lambda: w.state()["duck"] == ["status"], w.state()["duck"])
        w.do("press status.showQueue")
        until(lambda: sorted(w.state()["duck"]) == ["queue", "status"], w.state()["duck"])
        w.world(speed=None)
        until(lambda: (disk.path / "long.bin").exists(), "not copied")
        until(lambda: w.state()["duck"] == [], w.state()["duck"])


# US-43


def us43_settings_log_keyboard():
    with Claude({"L/a": "a", "L/b": "b", "L/c": "1", "R/a": "a", "R/b": "b", "R/c": "22"}) as w:
        both(w)
        w.do("wait compare.button")
        opens(w, "left")
        both(w)
        time.sleep(1.1)
        w.write("L/b", "changed now")
        until(lambda: any(m["now"] for m in w.pane("left")["marks"]), "no mark")
        w.key("cmd+,")  # AC5
        w.do("press set.tab.lists", "press settings:compareButton", "press settings:changeMarks", "wait settings:zipInWerf")
        w.key("cmd+w")
        until(lambda: not w.ids("compare.button") and not any(m["now"] or m["changed"] for m in w.pane("left")["marks"]), "still there")
        w.write("L/b", "changed again")
        time.sleep(0.6)
        assert not any(m["now"] for m in w.pane("left")["marks"])
        w.do('click "left:row:a"')  # AC4: only keys
        for words, test in ((">compare", lambda: (compared(w) or {}).get("on")), (">make the same", lambda: w.ids("sync.show"))):
            w.key("cmd+k")
            w.do(f'type "{words}"', "wait bar.line:1")
            w.key("return")
            until(test, f"{words} does nothing")
        w.key("return")
        w.do("wait ghost.go")
        w.key("esc")
        w.key("esc")
        w.world(realInput=False)  # AC9
        w.key("cmd+,")
        w.do("press set.tab.claude", "press settings:remoteInput")
        w.says("set.realClick")
        logs = lambda: "".join(p.read_text() for p in (w.folder / "state/log").iterdir())
        until(lambda: '"accessRefused"' in logs(), logs()[-600:])
        assert str(w.home) not in logs()


def us41_sleep_and_another_zone():
    """AC12: only what really changed is marked, however the clock on the wall moved."""
    with Werf({f"D/{n}": "x" for n in "0123456789"}, {"timeZone": "Europe/Brussels"}) as w:
        opens(w, "left", "D")
        opens(w, "left")
        w.command("sleep")
        w.world(timeZone="Asia/Karachi")
        w.command("wake")
        time.sleep(1.1)
        w.write("D/4", "changed")
        opens(w, "left", "D")
        until(lambda: marked(w) == ["4"], f"marked: {marked(w)}")
        opens(w, "left")
        w.world(timeZone="America/Los_Angeles")
        time.sleep(1.1)
        w.write("D/5", "changed")
        opens(w, "left", "D")
        until(lambda: marked(w) == ["5"], f"marked: {marked(w)}")


def us43_labels():
    """AC3: every control of phase 4 has a name that says what it does, not its identifier."""
    def bare(w, *starts):
        found = {name: words for start in starts for name, words in w.ids(start).items() if name and not name.startswith("_")}
        assert found, f"nothing with {starts}"
        for name, words in found.items():
            first = words.strip(" |")
            assert first and first != name and not any(c in first.split(" ")[0] for c in "_"), f"{name}: {words!r}"
    with Werf({"L/a": "a", "L/b": "b", "L/c": "1", "L/d": "", "R/a": "a", "R/b": "b", "R/c": "22", "R/e": ""}, start=False) as w:
        repository(w.path("L"))
        w.start()
        both(w)
        w.do("wait compare.button")
        bare(w, "compare.button", "lens:")
        w.do("press compare.button", 'wait "compare.mark:c"')
        bare(w, "compare.", "left:row:")
        assert "c" in w.ids("compare.mark:c")["compare.mark:c"], w.ids("compare.mark:")
        w.do("press menu:cmd.makeSame", "wait sync.show")
        bare(w, "sync.")
        w.do("press sync.toRight", "press sync.show", "wait ghost.go")
        bare(w, "sync.", "ghost.")
        w.key("esc")
        column(w)
        bare(w, "left:column:")


def us43_data_of_run_4b():
    """AC8: the data files that run 4b wrote give the same places, favorites, tabs, workspaces and views."""
    with Werf({"A/a.txt": "", "B/b.txt": "", "C/c.txt": ""}, start=False) as w:
        at = {name: str(w.path(name)) for name in "ABC"}
        old = {
            "settings": [{"id": "rowHeight", "value": "comfortable"}, {"id": "theme", "value": "drydock"}],
            "places": [{"id": "p1", "name": "Alpha", "folder": at["A"]}],
            "favorites": [{"id": "f1", "name": "Beta", "folder": at["B"], "after": "top"}],
            "workspaces": [{"id": "w1", "name": "Trip", "left": at["A"], "right": at["B"], "items": []}],
            "folders": [{"id": at["A"], "view": "icons", "group": "none", "lastVisit": "2025-01-01T00:00:00Z"},
                        {"id": at["B"], "columns": ["kind", "size"], "sort": "size", "ascending": False, "lastVisit": "2025-01-01T00:00:00Z"}],
            "window": [{"id": "t1", "pane": "left", "order": 0, "folder": at["A"], "front": True},
                       {"id": "t2", "pane": "left", "order": 1, "folder": at["C"], "front": False},
                       {"id": "t3", "pane": "right", "order": 0, "folder": at["B"], "front": True},
                       {"id": "window", "leftShare": 0.5, "sidebar": True, "places": True, "secondPane": True, "active": "left"}],
        }
        for name, entries in old.items():
            data = {"format": f"werf.{name}", "version": 1, "entries": [{"changed": "2025-01-01T00:00:00Z", **e} for e in entries]}
            (w.folder / f"config/{name}.json").write_text(json.dumps(data))
        w.start()
        left, right = w.pane("left"), w.pane("right")
        equal((left["folder"], left["view"], right["folder"], right["sort"], right["columns"]), (at["A"], "icons", at["B"], {"ascending": False, "column": "size"}, ["kind", "size"]))
        equal((w.state()["theme"]["name"], w.state()["rowHeight"]), ("drydock", 34))
        equal(len(w.ids("left:tab:")), 2)
        for name in ("Alpha", "Beta", "Trip"):
            assert any(name in text for start in ("places:", "sidebar:") for text in w.ids(start).values()), name
        # The new parts are on, as for a new user.
        equal([m["changed"] for m in right["marks"] if m["changed"]], [])
        w.quit()
        for name, entries in old.items():
            now = {e["id"]: e for e in w.config(name)["entries"]}
            for entry in entries:
                if name in ("places", "favorites", "workspaces", "settings"):
                    equal({k: now[entry["id"]].get(k) for k in entry}, entry)
        equal([p.name for p in (w.folder / "config").iterdir() if ".conflict-" in p.name or ".broken-" in p.name], [])
