"""The times of ARCHITECTURE 7 for the app, from the "time" lines of WerfTest.app.
Run from the package folder after ./stack.sh up, with nothing else going on: python3 -B reports/app-times.py [part...]
It presses through the accessibility interface; only "bar" moves the pointer. Each part takes about a minute or less.
With WERF_STAGE=1 it takes werf-stage in place of the app, which needs no open screen; WERF_STAGE_BUILD=Release names its build."""
import os, pathlib, statistics, subprocess, sys, time
sys.path.insert(0, "Tests/app")
from claude import Claude
from werf import Werf, until

RUNS = 20
parts = sys.argv[1:] or ["start", "folders", "bar", "idle", "hook", "sessions", "boat", "idle2"]


def tell(name, times, limit):
    times = sorted(times)
    at = times[max(int(len(times) * 0.95) - 1, 0)]
    print(f"{name}: median {statistics.median(times):.0f} ms, 95 % within {at} ms, slowest {times[-1]} ms, asked {limit} ms", flush=True)


def fill(folder, count):
    folder.mkdir(parents=True, exist_ok=True)
    for i in range(count):
        os.close(os.open(folder / f"file {i:06}.txt", os.O_CREAT | os.O_WRONLY))


if "start" in parts:
    with Werf(start=False) as w:
        fill(w.home, 1000)
        fill(w.path("Downloads"), 1000)
        times = []
        for _ in range(RUNS):
            before = len(w.seen("time", what="ready"))
            w.start(wait=None)
            until(lambda: len(w.seen("time", what="ready")) > before, "not ready", 10)
            times.append(w.seen("time", what="ready")[-1]["ms"])
            w.stop()
        tell("start with two folders of 1,000 items", times, 2000)

if "folders" in parts:
    with Werf(start=False) as w:
        sizes = {"Documents": 10_000, "Desktop": 20_000, "Applications": 100_000}
        for name, count in sizes.items():
            fill(w.path(name), count)
        fill(w.path("Downloads"), 1000)
        w.start(wait=None)
        until(lambda: w.seen("time", what="ready"), "not ready", 10)
        for place, name, limit in ((2, "Downloads", 200), (3, "Documents", 1000), (4, "Desktop", 3000), (5, "Applications", 0)):
            times = []
            for _ in range(RUNS if place < 5 else 5):
                w.do('press "places:1"')
                until(lambda: w.pane("left")["folder"] == str(w.home), "not home")
                before = len(w.seen("time", what="folderShown"))
                w.do(f'press "places:{place}"')
                until(lambda: len(w.seen("time", what="folderShown")) > before and w.pane("left")["rows"] > 900, "not shown", 20)
                times.append(w.seen("time", what="folderShown")[-1]["ms"])
            tell(f"open {name}, {w.pane('left')['rows']:,} items", times, limit or "no")
            if place in (4, 5):
                times = []
                for row in range(RUNS):
                    before = len(w.seen("time", what="selected"))
                    w.do(f'press "left:row:file {row:06}.txt"')
                    until(lambda: len(w.seen("time", what="selected")) > before, "not selected")
                    times.append(w.seen("time", what="selected")[-1]["ms"])
                tell(f"  select in it", times, 200)

if "bar" in parts:
    with Werf(start=False) as w:
        fill(w.home, 20_000)
        fill(w.path("ten"), 10)
        fill(w.path("two thousand"), 2000)
        w.start()
        def last(what, act):
            before = len(w.seen("time", what=what))
            act()
            until(lambda: len(w.seen("time", what=what)) > before, f"no {what}")
            return w.seen("time", what=what)[-1]["ms"]
        bar, filtered, ghosts = [], [], []
        for _ in range(RUNS):
            bar.append(last("barShown", lambda: w.key("cmd+k")))
            filtered.append(last("filterShown", lambda: w.do('type "9"')))
            w.key("esc", "esc")
            w.missing("bar.field")
        tell("the one bar", bar, 100)
        tell("filter 20,000 items", filtered, 200)
        w.key("cmd+\\")
        for name, limit in (("ten", 300), ("two thousand", 2000)):
            ghosts = []
            w.do('press "places:1"', f'double "left:row:{name}"', 'wait "left:row:file 000001.txt"')
            for _ in range(RUNS):
                w.key("cmd+a")
                ghosts.append(last("ghostsShown", lambda: w.key("f5")))
                w.key("esc")
                w.missing("ghost.go")
                w.key("cmd+\\")
            tell(f"ghost files of {name} items", ghosts, limit)

if "hook" in parts:
    with Claude() as w:
        fill(w.path("Documents"), 19_900)  # above 20,000 nothing is copied
        s = w.outside("Documents")
        s.do("bash", command="true")
        times = [int(1000 * (a["before"] + a["after"])) for a in (s.do("bash", command=f"echo {i} > new{i}") for i in range(RUNS))]
        tell("added to a command in a folder of 19,900 items", times, 1000)

if "sessions" in parts:
    with Claude() as w:
        all = [w.outside("Documents", name=f"s{i}") for i in range(10)]
        until(lambda: len(w.sessions()) == 10, "not ten", 10)
        times = []
        for run in range(RUNS):
            one, word, state = all[run % 10], *(("busy", "working") if run < 10 else ("idle", "turn"))
            start = time.time()
            one.status(word)
            until(lambda: any(s["name"] == f"s{run % 10}" and s["state"] == state for s in w.sessions()), "not shown", 6)
            times.append(int(1000 * (time.time() - start)))
        tell("a change of state is shown, 10 sessions", times, 5000)

if "boat" in parts:
    with Werf(start=False) as w:
        fill(w.path("two hundred"), 200)
        w.start()
        w.do('double "left:row:two hundred"', 'wait "left:row:file 000001.txt"')
        w.key("cmd+a", "cmd+b")
        until(lambda: len(w.state()["boat"]["items"]) == 200, "not on the boat")
        w.key("cmd+up")
        w.do('double "left:row:Documents"')
        until(lambda: w.pane("left")["folder"].endswith("/Documents"), "not there")
        times = []
        for run in range(RUNS):
            place = "Documents" if run % 2 == 0 else "Desktop"
            w.do(f'press "places:{3 + run % 2}"')
            until(lambda: w.pane("left")["folder"] == str(w.path(place)), "not there")
            w.do("press menu:boat.moveHere", "wait ghost.go")
            start = time.time()
            w.key("return")
            until(lambda: len(os.listdir(w.path(place))) == 200, "not moved", 20)
            times.append(int(1000 * (time.time() - start)))
            until(lambda: not w.state()["boat"]["items"], "still on the boat")
            w.do('click "left:row:file 000001.txt"')
            until(lambda: w.pane("left")["rows"] == 200, "no rows")
            w.key("cmd+a", "cmd+b")
            until(lambda: len(w.state()["boat"]["items"]) == 200, "not on the boat")
        tell("Move Here with 200 items on the boat", times, "no")

if "idle2" in parts:
    with Claude() as w:
        fill(w.path("A"), 1000)
        fill(w.path("Downloads"), 1000)
        w.do('double "left:row:A"')
        w.key("cmd+j")
        w.claude()
        time.sleep(8)
        def used():
            text = subprocess.run(["ps", "-o", "time=,rss=", "-p", str(w.app.pid)], capture_output=True, text=True).stdout.split()
            minutes, seconds = text[0].split(":")
            return int(minutes) * 60 + float(seconds), int(text[1]) / 1000
        before, _ = used()
        time.sleep(40)
        after, memory = used()
        print(f"idle for 40 s with a terminal and a Claude tab: {100 * (after - before) / 40:.2f} % CPU, {memory:.0f} MB resident; asked 1 % and 300 MB")

if "idle" in parts:
    with Werf(start=False) as w:
        fill(w.home, 1000)
        fill(w.path("Downloads"), 1000)
        w.start(wait=None)
        until(lambda: w.seen("time", what="ready"), "not ready", 10)
        time.sleep(10)
        def used():
            text = subprocess.run(["ps", "-o", "time=,rss=", "-p", str(w.app.pid)], capture_output=True, text=True).stdout.split()
            minutes, seconds = text[0].split(":")
            return int(minutes) * 60 + float(seconds), int(text[1]) / 1000
        before, _ = used()
        time.sleep(40)
        after, memory = used()
        foot = subprocess.run(["footprint", str(w.app.pid)], capture_output=True, text=True).stdout
        line = next((l.strip() for l in foot.splitlines() if "Footprint" in l), "")
        print(f"idle for 40 s: {100 * (after - before) / 40:.2f} % CPU, {memory:.0f} MB resident; {line}; asked 1 % and 300 MB")
