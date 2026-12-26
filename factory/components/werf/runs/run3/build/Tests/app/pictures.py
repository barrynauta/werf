"""Reference pictures of every surface (NAT-20), on the stage, with a fixed clock and made-up files.

    python3 -B Tests/app/pictures.py            compares with Tests/pictures; a difference ends with 1
    python3 -B Tests/app/pictures.py --new      makes them anew; the designer then looks at them
    ... <part of a name>                        only these

New pictures that differ are in .build/pictures, beside a line that says where they differ."""
import concurrent.futures, os, pathlib, shutil, sys, time, traceback

os.environ["WERF_STAGE"] = "1"
os.environ["WERF_STAGE_PARTS"] = "/private/tmp/werf-pictures-parts"
from werf import WORK, Failed, Werf, until
from claude import Claude
from sessions import allowed, moves

NOW = "2026-12-25T12:00:00Z"
YESTERDAY = 1_798_106_400  # 24 December 2026, 10:00 UTC
KEPT, NEW = WORK / "Tests/pictures", WORK / ".build/pictures"
IS_NEW = "--new" in sys.argv
wanted = [word for word in sys.argv[1:] if not word.startswith("--")]
bad, made = [], []

HOME = {
    "Projects/boat/plan.md": "# Plan\n", "Projects/boat/mast.txt": "m", "Projects/notes.txt": "n", "Archive/": "",
    "letter.txt": "Dear harbour master\n" * 40, "photo.jpg": "x" * 81_920, "song.mp3": "x" * 1_200_000, "sails.txt": "s" * 300, "tide.csv": "a,b\n" * 90,
    "Downloads/anchor.pdf": "p" * 5000, "Downloads/rope.zip": "r" * 44_000, "Documents/log.md": "# Log\n",
    ".zshrc": "PROMPT='harbour %# '\n",
}
MANY = {f"Crates/crate {n:02}.txt": "c" * n * 100 for n in range(1, 13)}


def still(w):
    """All files get one date, so the lists are the same every time."""
    for folder, _, names in os.walk(w.home, topdown=False):
        for name in [*names, "."]:
            place = os.path.join(folder, name)
            if not os.path.islink(place):
                os.utime(place, (YESTERDAY, YESTERDAY))


def facts(**more):
    return {"now": NOW, "timeZone": "Europe/Brussels", "disks": [], **more}


def shot(w, name, element="left:list"):
    """Takes one picture, when what it shows has come to rest."""
    if wanted and not any(word in name for word in wanted):
        return
    time.sleep(0.5)
    made.append(name)
    old, new = KEPT / f"{name}.png", NEW / f"{name}.png"
    if IS_NEW:
        w.do(f'picture "{element}" "{old}"')
        return
    try:
        if not old.exists():
            raise Failed("there is no reference")
        w.do(f'compare "{element}" "{old}"')
    except Failed as error:
        w.do(f'picture "{element}" "{new}"')
        bad.append(f"{name}: {str(error).splitlines()[-1].strip()}")


class Quiet:
    """Werf with a still home folder, before its first start. The folder has a fixed name, for the pictures show it."""

    def __new__(cls, name, kind=Werf, files=None, config=None, **more):
        class Still(kind):
            def new_folder(self):
                place = pathlib.Path("/private/tmp/werf-pictures") / name
                shutil.rmtree(place, ignore_errors=True)
                place.mkdir(parents=True)
                return place

            def start(self, wait="left:list"):
                still(self)
                super().start(wait)
        return Still({**HOME, **(files or {})}, facts(**more), config)


def window():
    with Quiet("window", files=MANY) as w:
        shot(w, "window")
        w.select("letter.txt", "photo.jpg")
        shot(w, "window-selection")
        w.do('click "left:row:letter.txt"')
        w.key("return")
        w.do("wait rename.field")
        shot(w, "rename")
        w.key("esc")
        w.do("press menu:cmd.sidebar")
        shot(w, "window-without-sidebar")
        w.do("press menu:cmd.sidebar")
        w.key("cmd+t")
        shot(w, "window-two-tabs")


def bar():
    with Quiet("bar") as w:
        w.key("cmd+k")
        shot(w, "bar-open")
        w.do('type "sa"')
        shot(w, "bar-filter")
        w.key("esc", "esc", "cmd+k")
        w.do('type ">tab"', "wait bar.line:1")
        shot(w, "bar-commands")
        w.key("esc", "esc", "cmd+k")
        w.do('type "/"', "wait bar.line:1")
        shot(w, "bar-folders")


def plans():
    with Quiet("plans", files={**MANY, "Downloads/letter.txt": "older"}) as w:
        w.select("letter.txt")
        w.key("f5")
        w.do('wait "ghost.replace:letter.txt"')
        shot(w, "clash")
        w.key("esc")
        w.do('double "left:row:Crates"', 'wait "left:row:crate 01.txt"')
        w.key("cmd+a", "f6")
        w.do("wait ghost.go")
        shot(w, "ghost-files")
        w.key("return")
        until(lambda: len(list(w.path("Downloads").iterdir())) == 15, "not moved")
        shot(w, "after-a-move")
        w.missing("message", 15)
        w.key("cmd+opt+z")
        w.do("wait moves")
        shot(w, "recent-moves")


def trash():
    with Quiet("trash") as w:
        w.select("tide.csv")
        w.key("cmd+delete")
        w.gone("tide.csv")
        w.do('click "sidebar:trash"')
        shot(w, "trash")
        w.do("press trash.emptyButton", "wait dialog")
        shot(w, "empty-trash", "dialog")


def settings():
    with Quiet("settings", Claude) as w:
        w.key("cmd+,")
        w.do("wait settings")
        for tab in w.ids("set.tab."):
            w.do(f"press {tab}")
            shot(w, f"settings-{tab.split('.')[-1]}", tab)
        w.do("press set.tab.claude", "press set.connect", "wait conn.title")
        shot(w, "connect-claude", "conn.title")


def boat():
    loads = [0, 5, 2_500_000, 60_000_000, 900_000_000, 9_000_000_000]
    with Quiet("boat") as w:
        steps = {}
        for number, size in enumerate(loads):
            with open(w.path(f"Archive/load {number}.bin"), "wb") as file:
                file.truncate(size)
        still(w)
        w.do('double "left:row:Archive"', 'wait "left:row:load 5.bin"')
        shot(w, "boat-empty")
        for number in range(1, 6):
            w.select(f"load {number}.bin")
            w.do("press menu:cmd.putOnBoat")
            until(lambda: len(w.state()["boat"]["items"]) == number, "not on board")
            step = w.state()["boat"]["step"]
            if step not in steps:
                steps[step] = number
                shot(w, f"boat-step-{step}")
        w.do('click "boat.picture"', "wait boat.panel")
        shot(w, "boat-panel")
        w.key("esc")
        os.unlink(w.path("Archive/load 2.bin"))
        until(lambda: any(i["missing"] for i in w.state()["boat"]["items"]), "not missing")
        w.missing("message", 15)
        w.do('click "boat.picture"', "wait boat.panel")
        shot(w, "boat-panel-missing")


def lower():
    with Quiet("lower", Claude) as w:
        w.key("cmd+j")
        until(lambda: w.lower_tabs()[0]["pid"], "no shell")
        time.sleep(1)
        shot(w, "lower-terminal")
        w.do('click "lower:left:split"')
        until(lambda: len(w.state()["lower"]["halves"]) == 2, "one half")
        time.sleep(1)
        shot(w, "lower-two-halves")
        w.do('press "lower:right:cmd.closeHalf"')
        w.claude()
        until(lambda: w.lower_tabs()[-1]["state"] == "turn", "not its turn")
        w.do('click "left:list" 0.5')
        w.do('double "left:row:Projects"', "wait left:row:boat")
        until(lambda: all(t["folder"].endswith("/Projects") for t in w.lower_tabs()[:-1]), "the shells do not follow")
        shot(w, "claude-tab-other-folder")


def sessions():
    with Quiet("sessions", Claude) as w:
        one = w.outside("Projects", name="boat-shed")
        two = w.outside("Documents", name="harbour-log", app="Terminal")
        until(lambda: len(w.sessions()) == 2, "not two")
        one.status("waiting", waitingFor="permission prompt")
        two.status("busy")
        until(lambda: {s["state"] for s in w.sessions()} == {"asks", "working"}, "wrong states")
        shot(w, "sessions")
        one.tool("look")
        w.notice("allow.yes")
        shot(w, "session-wants-to-look")
        w.do(f'click "{w.notice("allow.yes")}"')
        names = ("letter.txt", "sails.txt", "tide.csv")
        one.ask("show_plan", title="Tidy the quay", steps=moves(w, *names))
        w.notice("plan.look")
        shot(w, "plan-notice")
        w.do(f'press "{w.notice("plan.look")}"', "wait ghost.go")
        shot(w, "plan-of-a-session")
        w.key("return")
        w.has("Archive/tide.csv")
        still(w)
        w.row("left:row:Archive", "1 KB")
        shot(w, "plan-done")
        one.tool("open_folder", folder=str(w.path("Projects")))
        one.tool("add_to_stack", paths=[str(w.path("song.mp3"))])
        w.do('click "right:tab:2"')
        shot(w, "tab-and-boat-of-claude")


def changes():
    with Quiet("changes", Claude) as w:
        s = w.outside("Projects", name="boat-shed")
        s.do("edit", file=str(w.path("Projects/boat/plan.md")), text="# Plan\n\nCaulk the hull first.\n")
        s.do("edit", file=str(w.path("Projects/new.md")), text="new\n")
        s.do("bash", command="rm notes.txt")
        still(w)
        def opens():
            w.do("press menu:cmd.changes")
            return "changes" in w.ids("changes")
        until(opens, "no changes yet")
        until(lambda: len([k for k in w.ids("chg.row:") if k.count(":") == 1]) == 3, "not three")
        shot(w, "changes")
        w.do('click "chg.row:plan.md"', "wait chg.before")
        shot(w, "changes-lines")
        w.do("press chg.all", "wait ghost.go")
        shot(w, "changes-put-back")
        w.key("esc")
        w.write("Projects/boat/plan.md", "# Plan of my own\n")
        os.utime(w.path("Projects/boat/plan.md"), (YESTERDAY + 60, YESTERDAY + 60))
        time.sleep(0.5)
        w.do("press menu:cmd.changes") if "changes" not in w.ids("changes") else None
        w.do('click "chg.row:plan.md"', 'press "chg.row:plan.md:putBack"', 'wait "chg.row:plan.md:mine"')
        shot(w, "changes-both-changed")


def quitting():
    with Quiet("quitting", Claude) as w:
        w.key("cmd+j")
        until(lambda: w.lower_tabs()[0]["pid"], "no shell")
        time.sleep(1)
        w.do('type "sleep 60"', "key return")
        until(lambda: w.lower_tabs()[0]["program"] == "sleep", "no program")
        w.key("cmd+q")
        w.do("wait quit.now")
        shot(w, "quit-programs", "quit.now")


def run(part):
    try:
        part()
    except Exception as error:
        bad.append(f"{part.__name__}: {error}")
        traceback.print_exc()


if __name__ == "__main__":
    KEPT.mkdir(exist_ok=True)
    NEW.mkdir(parents=True, exist_ok=True)
    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        list(pool.map(run, [window, bar, plans, trash, settings, boat, lower, sessions, changes, quitting]))
    for line in sorted(bad):
        print("DIFFERS", line)
    print(f"{len(made)} pictures, {len(bad)} differ" if not IS_NEW else f"{len(made)} pictures made, {len(bad)} parts failed")
    sys.exit(bool(bad))
