"""The times of build phases 3 and 4 on the stage, with the release build:

    swift build -c release --product werf-stage
    python3 -B Tests/app/measure.py [part of a name]

Every number is of 20 runs, unless the line says otherwise. The times are measured inside the app (5.9)."""
import concurrent.futures, os, pathlib, statistics, subprocess, sys, threading, time, zipfile

os.environ["WERF_STAGE"] = "1"
os.environ["WERF_STAGE_BUILD"] = "Release"
from compare import both, compare
from lenses import column, repository, words
from things import png
from werf import Werf, until

RUNS = 20


def line(name, times, limit, unit="ms"):
    times = sorted(times)
    nineteen = times[max(int(len(times) * 0.95) - 1, 0)]
    print(f"{'ok  ' if nineteen <= limit else 'SLOW'}  {name}: median {statistics.median(times):.0f}, 95 % {nineteen:.0f}, slowest {times[-1]:.0f} {unit} (asked {limit}), {len(times)} runs", flush=True)


def times(w, what, act, count=RUNS):
    found = []
    for n in range(count):
        before = len(w.seen("time", what=what))
        act(n)
        until(lambda: len(w.seen("time", what=what)) > before, f"no {what}", 10)
        found.append(w.seen("time", what=what)[-1]["ms"])
    return found


def memory(w):
    """The memory footprint in MB, as Activity Monitor has it."""
    text = subprocess.run(["/usr/bin/footprint", "-p", str(w.app.pid)], capture_output=True, text=True).stdout
    word = text.split("Footprint:")[1].split()
    return float(word[0]) * {"KB": 1 / 1024, "MB": 1, "GB": 1024}[word[1]]


def many(w, folder, count, make=None):
    place = w.path(folder)
    place.mkdir()
    day = time.time()
    for n in range(count):
        file = place / f"f{n:05}.{['txt', 'pdf', 'md', 'csv'][n % 4]}"
        file.touch()
        os.utime(file, (day - n * 9000, day - n * 9000))


def photos(folder, count, width=1600, height=1200):
    """One picture under many names; a clone costs no room, and each has its own marks."""
    folder.mkdir(parents=True, exist_ok=True)
    first = folder / "p00000.jpg"
    source = png(folder.parent / "source.png", width, height, seed=5)
    subprocess.run(["/usr/bin/sips", "-s", "format", "jpeg", source, "--out", first], check=True, capture_output=True)
    for n in range(1, count):
        subprocess.run(["/bin/cp", "-c", first, folder / f"p{n:05}.jpg"], check=True) if n < 40 else os.link(first, folder / f"p{n:05}.jpg")


def previews():
    with Werf(start=False) as w:
        for n in range(4):  # about 5 MB each
            png(w.path(f"P/{n}.png"), 1500, 1100, seed=n)
        for n in range(4):
            w.write(f"P/{n}.md", f"# Page {n}\n\n" + "Some **bold** words, `code` and a [link](https://example.org/).\n\n- one\n- two\n\n" * 1150)
        w.start()
        w.do('double "left:row:P"', "wait left:row:3.png")
        w.key("shift+cmd+p")
        time.sleep(0.5)
        for kind, name in (("png", "Preview of a photo of 5 MB (US-24/AC14)"), ("md", "Preview of Markdown of 100 KB (US-24/AC14)")):
            line(name, times(w, "previewShown", lambda n: w.do(f'click "left:row:{n % 4}.{kind}"')), 500)


def arrow():
    with Werf(start=False) as w:
        photos(w.path("P"), 1000)
        w.start()
        w.key("shift+cmd+p")
        w.do('double "left:row:P"', "sleep 1")
        w.do("wait left:list", 'press "left:view:list"', "sleep 1")
        before = len(w.seen("time", what="selected"))
        w.key("down")
        last = []
        for _ in range(4):
            w.key(*["down"] * 50)
            shown = len(w.seen("time", what="previewShown"))
            until(lambda: len(w.seen("time", what="previewShown")) > shown or w.state()["preview"]["path"], "no preview")
            time.sleep(0.8)
            last.append(w.seen("time", what="previewShown")[-1]["ms"])
        line("A step while the arrow key is held in 1,000 photos (US-24/AC21)", [t["ms"] for t in w.seen("time", what="selected")[before:]], 200)
        line("The preview after the key is let go (US-24/AC21)", last, 500)


def switching():
    with Werf(start=False) as w:
        many(w, "P", 10_000)
        w.start()
        w.do('double "left:row:P"', "sleep 1")
        line("Another view of 10,000 items (US-29/AC17)", times(w, "viewShown", lambda n: w.key(["cmd+1", "cmd+3", "cmd+2"][n % 3])), 500)


def noted():
    """US-67: a folder in which every file has the note of a download, and US-63: the list of all subfolders."""
    import plistlib
    with Werf(start=False) as w:
        many(w, "D", 10_000)
        data = plistlib.dumps(["https://cdn.example.net/file", "https://www.example.org/page"], fmt=plistlib.FMT_BINARY).hex()
        files = [str(file) for file in w.path("D").iterdir()]
        for start in range(0, len(files), 1000):
            subprocess.run(["/usr/bin/xattr", "-wx", "com.apple.metadata:kMDItemWhereFroms", data, *files[start:start + 1000]], check=True)
        for part in range(200):
            place = w.path(f"F/{part:03}")
            place.mkdir(parents=True)
            for n in range(100):
                (place / f"f{n:03}.txt").touch()
        w.start()
        found = []
        for n in range(RUNS):
            w.do('click "places:1"', 'wait "left:row:D"')
            time.sleep(0.1)
            before = len(w.seen("time", what="folderShown"))
            w.do('double "left:row:D"')
            until(lambda: len(w.seen("time", what="folderShown")) > before, "not shown")
            found.append(w.seen("time", what="folderShown")[-1]["ms"])
        line("Open a folder of 10,000 downloads", found, 1000)
        w.do('click "places:1"', 'wait "left:row:F"', 'double "left:row:F"', 'wait "left:row:000"')
        found = []
        for n in range(10):
            start = time.time()
            w.do("press menu:cmd.flatten")
            until(lambda: w.pane("left")["rows"] == 20_000, "not all files", 20)
            found.append((time.time() - start) * 1000)
            w.do("press menu:cmd.flatten")
            until(lambda: w.pane("left")["rows"] == 200, "not the folder", 20)
        line("20,000 files of 200 folders in one list, with the time of the test itself", found, 3000)


def grouping():
    with Werf(start=False) as w:
        many(w, "P", 20_000)
        w.start()
        w.do('double "left:row:P"', "sleep 1")
        def act(n):
            w.do('click "left:arrange"', f"press arrange.{['date', 'none', 'kind', 'size'][n % 4]}")
        line("Groups of 20,000 items (US-30/AC10)", times(w, "grouped", act), 1000)


def scrolling():
    with Werf(start=False) as w:
        photos(w.path("P"), 20_000)
        w.start()
        w.do('double "left:row:P"', "sleep 1")
        w.key("cmd+1")
        time.sleep(1)
        line("The longest gap between two frames, icons of 20,000 photos (US-29/AC19)", times(w, "scrollGap", lambda n: w.do("scroll 300 60"), 10), 200)
        line("The memory after that", [memory(w)], 500, "MB")


def looking():
    with Werf(start=False) as w:
        photos(w.path("P"), 2000)
        w.start()
        w.key("shift+cmd+p")
        w.do('double "left:row:P"', "sleep 1", 'press "left:view:list"', "sleep 1")
        w.key(*["down"] * 5)
        time.sleep(2)
        before = memory(w)
        for _ in range(40):
            w.key(*["down"] * 50)
            time.sleep(0.4)
        time.sleep(5)
        line("More memory after 2,000 photos (US-33/AC8)", [memory(w) - before], 50, "MB")


def folders():
    with Werf(start=False) as w:
        for count in (1000, 10_000, 20_000):
            many(w, f"N{count}", count)
        w.start()
        for count, limit in ((1000, 200), (10_000, 1000), (20_000, 3000)):
            def act(n):
                w.do('click "places:1"', f'wait "left:row:N{count}"', f'double "left:row:N{count}"')
            found = []
            for n in range(RUNS):
                w.do('click "places:1"', f'wait "left:row:N{count}"')
                time.sleep(0.1)
                before = len(w.seen("time", what="folderShown"))
                w.do(f'double "left:row:N{count}"')
                until(lambda: len(w.seen("time", what="folderShown")) > before, "not shown")
                found.append(w.seen("time", what="folderShown")[-1]["ms"])
            line(f"Open a folder of {count:,} items", found, limit)
        line("Select in 20,000 items", times(w, "selected", lambda n: w.key("down")), 200)


def starting():
    found = []
    with Werf(start=False) as w:
        many(w, "P", 1000)
        for n in range(RUNS):
            w.start()
            found.append(w.seen("time", what="ready")[-1]["ms"])
            w.quit()
    line("Start", found, 2000)


def processor(w, seconds):
    """How much of one processor Werf used in that time, in percent."""
    def used():
        minutes, rest = subprocess.run(["ps", "-o", "cputime=", "-p", str(w.app.pid)], capture_output=True, text=True).stdout.strip().rsplit(":", 1)
        return int(minutes.split(":")[-1]) * 60 + float(rest)
    before = used()
    time.sleep(seconds)
    return (used() - before) / seconds * 100


def idle():
    with Werf({"a.md": "# a"}) as w:
        w.key("shift+cmd+p")
        time.sleep(4)
        line("Processor when idle for 40 seconds, with a terminal and a preview", [processor(w, 40)], 1, "%")
        line("Memory then", [memory(w)], 300, "MB")


def comparing():
    with Werf(start=False) as w:
        for side, first in (("L", 0), ("R", 5000)):  # half of the names are in both
            w.path(side).mkdir()
            for n in range(first, first + 10_000):
                (w.path(side) / f"f{n:05}.txt").touch()
        w.start()
        both(w)
        time.sleep(1.2)  # a menu line is no click, so the clock would start at the click before it
        found = []
        for _ in range(RUNS):
            before = len(w.seen("time", what="compared"))
            compare(w)
            until(lambda: len(w.seen("time", what="compared")) > before, "no marks", 10)
            found.append(w.seen("time", what="compared")[-1]["ms"])
            w.do("press menu:cmd.compare", "sleep 0.1")
        line("The marks of two folders of 10,000 items (US-35/AC19)", found, 1000)
        compare(w)
        line("The longest gap between two frames while a pane scrolls with these marks", times(w, "scrollGap", lambda n: w.do("scroll 300 60"), 10), 200)


def zipped():
    with Werf(start=False) as w:
        with zipfile.ZipFile(w.path("Many.zip"), "w") as zip:
            for n in range(20_000):
                zip.writestr(f"f{n:05}.txt", "x")
        w.start()
        def act(n):
            w.do('click "places:1"', 'wait "left:row:Many.zip"', "sleep 0.1", 'double "left:row:Many.zip"')
        line("A zip of 20,000 items opens (US-37/AC15)", times(w, "zipShown", act), 1000)


def changing():
    with Werf(start=False) as w:
        many(w, "P", 5000)
        w.start()
        w.do('double "left:row:P"', "sleep 1")
        def write():
            for n in range(1000):
                (w.path("P") / f"f{n:05}.{['txt', 'pdf', 'md', 'csv'][n % 4]}").write_text(str(n))
                time.sleep(0.009)
        writer = threading.Thread(target=write)
        writer.start()
        found = []
        while writer.is_alive():
            found += times(w, "scrollGap", lambda n: w.do(f"scroll {300 if len(found) % 2 else -300} 60"), 1)
        writer.join()
        line("The longest gap between two frames while 1,000 files change in 10 seconds (US-41/AC13)", found, 100)


def quiet():
    with Werf(start=False) as w:
        for side in "LR":
            repository(w.path(side), **{f"f{n:04}.txt": side if n % 2 else "same" for n in range(998)})
            (w.path(side) / "a.txt").write_text("changed " + side)
        w.start()
        both(w)
        column(w)
        compare(w)
        until(lambda: words(w), "no words of git", 10)
        time.sleep(12)  # the marks since the last visit are over
        line("Processor when idle for 60 seconds, two repositories of 1,000 items, column Git and marks (US-43/AC1)", [processor(w, 60)], 1, "%")
        line("Memory then", [memory(w)], 300, "MB")


def plugged():
    """US-51/AC1 and AC2, for one minute and on this Mac: an indication. The story asks for five minutes on the owner's Mac."""
    import plugins
    def resting(isOn):
        with plugins.Werf(start=False) as w:
            many(w, "L", 1000)
            many(w, "R", 1000)
            for n in range(5):
                plugins.install(w, f"p{n}", name=f"P{n}", answers={"werf.action.go": {"answer": "text", "text": "hi"}})
            w.start()
            plugins.approve(w, *[f"p{n}" for n in range(5)])
            if isOn:  # used once, and then left alone for longer than 30 seconds
                plugins.pick(w, "L", id="p0")
                until(lambda: plugins.info(w, "p0")["running"], "it does not run")
                until(lambda: not plugins.info(w, "p0")["running"], "its process does not end", 45)
            else:
                plugins.open_tab(w)
                for n in range(5):
                    w.do(f"press settings:plugin:p{n}:switch")
                    plugins.is_now(w, "off", f"p{n}")
                plugins.close_tab(w)
            both(w)
            time.sleep(12)
            used, held = processor(w, 60), memory(w)
            state = w.state()["plugins"]
            assert not any(one["running"] for one in state["list"]) and (state["timers"], state["watches"]) == (0, 0), state
            return used, held
    with concurrent.futures.ThreadPoolExecutor() as pool:
        for what, (used, held) in zip(["on, one used once", "off"], pool.map(resting, [True, False])):
            line(f"Processor when idle for 60 seconds, two folders of 1,000 items, 5 plugins {what} (US-51)", [used], 1, "%")
            line("Memory then", [held], 300, "MB")
    with plugins.Werf({"a.txt": "a"}) as w:
        plugins.ready(w, answers={"werf.action.go": {"answer": "text", "text": "hi"}})
        found = []
        for n in range(RUNS):
            before = len(w.seen("pluginCall"))
            w.do("press left:row:a.txt")
            plugins.pick(w, "a.txt")
            until(lambda: len(w.seen("pluginCall")) > before, "no call")
            found.append(w.seen("pluginCall")[-1]["ms"])
        line("A call of an action, the first with the start of its process", found, 1000)


TESTS = [previews, arrow, switching, noted, grouping, scrolling, looking, folders, starting, idle, comparing, zipped, changing, quiet, plugged]
if __name__ == "__main__":
    wanted = sys.argv[1:]
    for test in TESTS:
        if not wanted or any(word in test.__name__ for word in wanted):
            test()
