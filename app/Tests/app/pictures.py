"""Reference pictures of every surface (NAT-20), on the stage, with a fixed clock and made-up files.

    python3 -B Tests/app/pictures.py            compares with Tests/pictures; a difference ends with 1
    python3 -B Tests/app/pictures.py --new      makes them anew; the designer then looks at them
    ... <part of a name>                        only these

New pictures that differ are in .build/pictures, beside a line that says where they differ."""
import concurrent.futures, json, os, pathlib, plistlib, shutil, subprocess, sys, time, traceback

os.environ["WERF_STAGE"] = "1"
os.environ["WERF_STAGE_PARTS"] = "/private/tmp/werf-pictures-parts"
from werf import WORK, Failed, Werf, until
from claude import Claude
from sessions import allowed, moves
from things import png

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
    # Light, whatever this Mac is at the moment: the tile of the theme System shows it.
    return {"now": NOW, "timeZone": "Europe/Brussels", "disks": [], "appearance": {"dark": False}, "reduceMotion": True, **more}


def shot(w, name, element="left:list", stays=True):
    """Takes one picture, when what it shows has come to rest. One with the time of today in it is only for looking."""
    if wanted and not any(word in name for word in wanted):
        return
    time.sleep(0.5)
    # The dot of an item that changes now moves, so the pictures wait until it is gone.
    def is_quiet():
        return not any(m["now"] for pane in w.state()["panes"].values() for m in pane.get("marks", []))
    if name != "quit-programs":
        until(is_quiet, "something keeps changing", 6)
    made.append(name)
    old, new = KEPT / f"{name}.png", NEW / f"{name}.png"
    if not stays:
        w.do(f'picture "{element}" "{new}"')
        return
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


def plugged():
    """The surfaces of phase 6, with the made-up plugin."""
    import plugins
    with Quiet("plugins", files={"facts.xyz": "x"}, realInput=True) as w:
        renames = [{"kind": "rename", "from": str(w.path(old)), "to": str(w.path(new))} for old, new in {"letter.txt": "Trip 1.txt", "sails.txt": "Trip 2.txt"}.items()]
        hits = [{"path": str(w.path("Projects")), "title": "All about the boat"}, {"path": str(w.path("tide.csv")), "title": None}]
        answers = {
            "werf.action.go": {"answer": "plan", "title": "Trip", "steps": [*renames, {"kind": "makeFolder", "to": str(w.path("Trip"))}]},
            "werf.column.col": {"values": [{"path": str(w.path("letter.txt")), "value": "letter"}, {"path": str(w.path("sails.txt")), "value": "list"}]},
            "werf.preview.look": {"shows": "table", "columns": ["Knot", "Uses"], "rows": [["Bowline", "3"], ["Reef knot", "12"]]},
            "werf.source.found": {"items": hits},
        }
        kinds = [{**plugins.ACTION, "asks": "New name"}, {**plugins.COLUMN, "types": ["txt"]}, plugins.PREVIEW, plugins.SOURCE]
        plugins.install(w, "knots", name="Knots", contents=True, kinds=kinds, answers=answers, about="Knows every knot of the harbour.")
        plugins.install(w, "charts", name="Charts", level="open", writes=[str(w.path("Archive"))], kinds=[{**plugins.SOURCE, "title": "Charts", "asks": "Search"}], about="Finds charts.")
        plugins.install(w, "broken", name="Old Compass", program="bin/none")
        plugins.open_tab(w)
        shot(w, "plugins-waiting", "settings:plugins")
        for id in ("knots", "charts"):
            w.do(f"click settings:plugin:{id}:approve", "wait plug.ok.go")
            shot(w, f"plugins-approve-{id}", "plug.ok.go")
            w.do("click plug.ok.go")
            plugins.is_now(w, "on", id)
        shot(w, "plugins-on", "settings:plugins")
        plugins.close_tab(w)
        w.do('menu "left:column:name"', 'press "col.plugin:knots.col"')
        for id in ("knots", "charts"):
            w.do(f'press "sidebar:plugin:{id}.found:title"')
        w.do('wait "sidebar:plugin:knots.found:1"')
        w.key("cmd+j")
        w.do("press left:row:facts.xyz", "wait lower:right:preview.by")
        shot(w, "plugins-parts")
        w.key("cmd+j")
        plugins.pick(w, "letter.txt", "sails.txt", id="knots")
        w.do("wait bar.input")
        shot(w, "plugins-line")
        w.do("type Trip")
        w.key("return")
        w.do("wait plug.ghost")
        shot(w, "plugins-plan")


def running():
    """D18 for a plugin that names its runtime."""
    import plugins
    with Quiet("running", realInput=True) as w:
        runtime = {"program": "/usr/libexec/path_helper", "folder": "/usr/libexec"}
        plugins.install(w, "tides", name="Tides", contents=True, runtime=runtime, about="Knows the tides.")
        plugins.open_tab(w)
        w.do("click settings:plugin:tides:approve", "wait plug.ok.runtime")
        shot(w, "plugins-approve-runtime", "plug.ok.go")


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
        shot(w, "lower-two-halves") if len(w.state()["lower"]["halves"]) == 2 else bad.append("lower: one half")
        w.do("click lower:right:tool.third", "wait lower:third:tool.third")
        shot(w, "lower-three-panes")
        w.do("click lower:third:tool.third")
        w.do('press "lower:right:cmd.closeHalf"')
        until(lambda: len(w.state()["lower"]["halves"]) == 1, "two halves")
        w.claude()
        until(lambda: any(t["kind"] == "claude" and t["state"] == "turn" for t in w.lower_tabs()), f"not its turn: {w.lower_tabs()}")
        w.do('click "left:list" 0.5')
        w.do('double "left:row:Projects"', "wait left:row:boat")
        until(lambda: all(t["folder"].endswith("/Projects") for t in w.lower_tabs() if t["kind"] == "terminal"), "the shells do not follow")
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
        w.missing("message", 15)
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


def slope(red, green, blue):
    return lambda x, y: ((red + x // 4) % 256, (green + y // 4) % 256, blue)


def previews():
    text = "# Plan of the quay\n\nA **bold** word and `code`, with [a link](https://example.org).\n\n- one\n- two\n\n- [ ] open\n- [x] done\n\n" \
        "| Boat | Berth |\n|---|---|\n| Dory | 4 |\n| Skiff | 7 |\n\n> Mind the tide.\n\n```swift\nlet berth = 4 // free\n```\n"
    code = 'import Foundation\n\n/// A berth on the quay.\nstruct Berth {\n    let number: Int\n    var name = "north"\n}\n' * 3
    with Quiet("previews", Claude, files={"plan.md": text, "berth.swift": code, "blob.qqq": "\0\1"}) as w:
        for number in range(1, 9):
            png(w.path(f"Pictures of the quay/view {number}.png"), 300, 200, slope(20 * number, 90, 25 * number))
        still(w)
        w.key("cmd+j")
        shot(w, "preview-empty")
        for name, wait in (("plan.md", "content"), ("berth.swift", "content"), ("blob.qqq", ":look.none")):
            w.do(f'click "left:row:{name}"', f"wait lower:right:preview{wait if wait[0] == ':' else '.' + wait}")
            shot(w, f"preview-{name.split('.')[1]}")
        w.do('double "left:row:Pictures of the quay"', 'click "left:item:view 3.png"', 'wait "lower:right:preview.film:view 3.png"')
        time.sleep(1)
        shot(w, "icons-and-filmstrip")
        w.do('click "places:1"', 'click "left:row:plan.md"')
        w.key("cmd+i")
        w.do("wait info.value:changed")
        shot(w, "info", stays=False)


def noted():
    text = "---\ntitle: The quay\ndate: 2026-12-30\ntags: [harbour, wood]\n---\n\n# The quay\n\nTwo boats lie here.\n"
    with Quiet("noted", Claude, files={"note.md": text}) as w:
        still(w)
        w.key("cmd+j")
        w.do('click "left:row:note.md"', "wait lower:right:preview.content")
        shot(w, "note-with-properties")


def downloaded():
    with Quiet("downloaded", files={"Cloud/chart.txt": "c", "Cloud/log.txt": "l" * 400}) as w:
        w.world(cloud=[{"name": "Drive", "folder": str(w.path("Cloud")), "available": True, "onlineOnly": [{"path": str(w.path("Cloud/chart.txt")), "bytes": 50_000_000}]}])
        w.key("cmd+j")
        w.do('double "left:row:Cloud"', 'click "left:row:chart.txt"', "wait lower:right:preview:look.download")
        shot(w, "preview-online")


def views():
    files = {"Quay/North/Berth 4/dory.txt": "d", "Quay/North/list.txt": "l", "Quay/South/": "", "Quay/map.pdf": "m" * 5000}
    with Quiet("views", files=files) as w:
        w.key("cmd+3")
        w.do('click "left:column:1:item:Quay"', "wait left:column:2:item:North")
        w.key("right", "right", "right")
        until(lambda: w.pane("left")["selected"] == ["dory.txt"], "not deep")
        shot(w, "columns")
        w.do('click "places:1"')
        w.key("cmd+2")
        w.do("wait left:row:tide.csv", "click left:arrange", "press arrange.kind")
        time.sleep(0.7)
        shot(w, "groups")
        w.do("click left:arrange", "press arrange.none")
        time.sleep(0.7)
        w.do('click "sidebar:devices:title"')
        shot(w, "folded-section")


def tagged():
    with Quiet("tagged") as w:
        for name, *tags in (("letter.txt", "Red\n6"), ("sails.txt", "Blue\n4", "Harbour"), ("tide.csv", "Red\n6", "Green\n2", "Yellow\n5")):
            data = plistlib.dumps(tags, fmt=plistlib.FMT_BINARY).hex()
            subprocess.run(["/usr/bin/xattr", "-wx", "com.apple.metadata:_kMDItemUserTags", data, w.path(name)], check=True)
        still(w)
        w.do('menu "left:column:name"', "press col.tags")
        time.sleep(0.7)
        shot(w, "tags-column")
        w.do('menu "left:row:sails.txt"', "press context:cmd.tags", 'wait "tags:Red"')
        shot(w, "tags-panel")


def themes():
    look = {"appearance": {"dark": False, "accent": "#0A63D8"}}
    for name in ("drydock", "system", "night"):
        with Quiet(f"theme-{name}", files={"plan.md": "# Plan\n\nSome **bold** words.\n"}, config={"settings": [{"id": "theme", "value": name}]}, **look) as w:
            w.do('click "left:row:plan.md"')
            w.key("cmd+j")
            w.do("wait lower:right:preview.content")
            shot(w, f"theme-{name}")
            w.key("cmd+,")
            w.do("press set.tab.look")
            shot(w, f"theme-{name}-settings", "set.tab.look")
    with Quiet("own-picture") as w:
        w.quit()
        png(w.folder / "config/pictures/sidebar.jpg", 400, 900, slope(60, 120, 160))
        entries = [{"id": "ownPicture", "value": True, "changed": "2025-01-01T00:00:00Z"}]
        (w.folder / "config/settings.json").write_text(json.dumps({"format": "werf.settings", "version": 1, "entries": entries}))
        w.start()
        until(lambda: w.state()["theme"]["ownPicture"], "no picture")
        shot(w, "own-picture")


def spaces():
    with Quiet("spaces") as w:
        w.do('click "side.newWorkspace.aria"', "wait ws.name", 'type "Boat shed"')
        shot(w, "workspace-new", "ws.name")
        w.key("return")
        w.do("wait sidebar:workspaces:1", 'drag "left:row:letter.txt" "sidebar:workspaces:1"')
        time.sleep(0.5)
        w.do('menu "sidebar:workspaces:1"', "press context:cmd.addUrl", "wait ws.url", 'type "https://example.org/tides"')
        w.key("return")
        time.sleep(0.5)
        if "sidebar:workspaces:1:item:1" not in w.ids("sidebar:workspaces:1:item:1"):
            w.do('click "sidebar:workspaces:1:fold"')
        w.do("wait sidebar:workspaces:1:item:2")
        shot(w, "workspace")


def quay(w):
    """Two copies of a folder that differ, side by side."""
    w.do('double "left:row:Boat yard"', 'wait "left:row:plan.md"')
    w.do('click "right:list"', "press places:1", 'wait "right:row:Copy"', 'double "right:row:Copy"', 'wait "right:row:plan.md"')
    w.do('click "left:row:keel.txt"')


YARD = {
    "Boat yard/plan.md": "# New plan\n", "Boat yard/keel.txt": "k", "Boat yard/mast.txt": "m" * 9000, "Boat yard/new sails.txt": "s" * 400,
    "Boat yard/Drafts/one.txt": "1", "Boat yard/Drafts/deep/two.txt": "2", "Boat yard/oars.txt": "o", "Boat yard/rope.txt": "r",
    "Copy/plan.md": "# Plan\n", "Copy/keel.txt": "k", "Copy/mast.txt": "m" * 9000, "Copy/old sails.txt": "s", "Copy/Drafts/one.txt": "1",
    "Copy/oars.txt": "o" * 20, "Copy/tide.txt": "t", "Copy/rope.txt": "r",
}


def comparing():
    with Quiet("comparing", files=YARD) as w:
        os.utime(w.path("Copy/plan.md"), (YESTERDAY - 9000, YESTERDAY - 9000))
        os.utime(w.path("Copy/oars.txt"), (YESTERDAY + 9000, YESTERDAY + 9000))
        quay(w)
        w.do("wait compare.button")
        shot(w, "compare-offered")
        w.do("click compare.button", "wait compare.mark:plan.md")
        shot(w, "compare")
        w.do("point compare.mark:plan.md", "wait compare.text")
        shot(w, "compare-text")
        w.do('point "left:row:keel.txt"', "press menu:cmd.makeSame", "wait sync.toRight")
        shot(w, "sync-direction", "sync.toRight")
        w.do("press sync.toRight", "press sync.show", "wait ghost.go")
        shot(w, "sync-plan")
        w.do("press sync.extra")
        time.sleep(0.5)
        shot(w, "sync-plan-extras")
        w.key("esc")


def zipped():
    with Quiet("zipped", files={"Photos/letter.txt": "Dear harbour master\n" * 40, "Photos/Summer/two.txt": "2"}) as w:
        png(w.path("Photos/dory.png"), 300, 200, slope(60, 90, 160))
        still(w)
        subprocess.run(["/usr/bin/ditto", "-ck", "--norsrc", "--noextattr", str(w.path("Photos")), str(w.path("Photos.zip"))], check=True)
        still(w)
        w.do('double "left:row:Photos.zip"', 'wait "left:row:dory.png"')
        w.key("cmd+j")
        w.do('click "left:row:dory.png"')
        until(lambda: w.state()["preview"]["shows"] == "picture", "no picture")
        time.sleep(0.5)
        shot(w, "zip")


def lenses():
    with Quiet("lenses", files=MANY) as w:
        for number in range(1, 13):
            age = [0, 1, 6, 20, 40, 90, 200, 300, 400, 800, 1500, -3][number - 1] * 86400
            os.utime(w.path(f"Crates/crate {number:02}.txt"), (YESTERDAY - age, YESTERDAY - age))
        w.do('double "left:row:Crates"', 'wait "left:row:crate 01.txt"')
        w.do("press menu:cmd.lensSize")
        shot(w, "lens-size")
        w.do("press menu:cmd.lensAge")
        shot(w, "lens-age")
        w.do("press menu:cmd.lensAge")


def repository():
    with Quiet("repository", files={"Repo/plan.md": "# Plan\n", "Repo/mast.txt": "m", "Repo/gone.txt": "g", "Repo/Drafts/one.txt": "1"}) as w:
        git = lambda *words: subprocess.run(["/usr/bin/git", "-C", str(w.path("Repo")), "-c", "user.name=t", "-c", "user.email=t@t", *words], check=True, capture_output=True)
        git("init", "-b", "main")
        git("add", ".")
        git("commit", "-m", "one")
        w.write("Repo/plan.md", "# New plan\n")
        w.write("Repo/Drafts/one.txt", "11")
        w.write("Repo/new.txt", "n")
        w.path("Repo/gone.txt").unlink()
        still(w)
        w.do('double "left:row:Repo"', 'wait "left:row:plan.md"', 'menu "left:column:name"', "press col.git")
        w.row("left:row:plan.md", "Changed")
        time.sleep(0.7)
        shot(w, "git-column")


def ducks():
    with Quiet("ducks") as w:
        w.do('double "left:row:Archive"')
        until(lambda: w.state()["duck"] == ["left"], "no duck")
        shot(w, "empty-folder")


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
        list(pool.map(run, [window, bar, plans, trash, settings, plugged, running, boat, lower, sessions, changes, quitting,
                            previews, noted, downloaded, views, tagged, themes, spaces,
                            comparing, zipped, lenses, repository, ducks]))
    for line in sorted(bad):
        print("DIFFERS", line)
    print(f"{len(made)} pictures, {len(bad)} differ" if not IS_NEW else f"{len(made)} pictures made, {len(bad)} parts failed")
    sys.exit(bool(bad))
