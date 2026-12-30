"""What a person does with Werf, story by story. Each scenario has a folder and an app of its own."""
import json, os, time
from werf import Werf, Failed, equal, until

TEN = {f"many/n{i:02}.txt": str(i) for i in range(11)}


def us06_copy_move_undo():
    with Werf({"a.txt": "a", "b.txt": "b"}) as w:
        w.select("a.txt")
        w.key("f5")
        w.has("Downloads/a.txt", "a")
        w.expect("message", "a.txt copied to Downloads. ⌘Z to undo")
        w.key("cmd+z")
        w.gone("Downloads/a.txt")
        w.select("b.txt")
        w.key("f6")
        w.gone("b.txt")
        w.has("Downloads/b.txt", "b")
        w.key("cmd+z")
        w.has("b.txt", "b")
        w.expect("message", "Undone: Move of b.txt")


def us06_ghosts_of_eleven():
    with Werf(TEN) as w:
        w.do('double "left:row:many"', 'wait "left:row:n00.txt"')
        w.key("cmd+a", "f5")
        w.expect("ghost.copy", "11 items would be copied to Downloads")
        equal(len(w.ids("right:ghost:")), 11)
        w.expect("right:ghost:n03.txt", "not real yet, new")
        assert not w.path("Downloads/n00.txt").exists()
        w.key("esc")
        w.missing("ghost.copy")
        equal(w.ids("right:ghost:"), {})
        w.key("f5")
        w.do("wait ghost.go")
        w.key("return")
        w.has("Downloads/n10.txt", "10")
        w.missing("ghost.go")


def us06_clash_choices():
    files = {}
    for name in "abcd":
        files[f"{name}.txt"] = f"new {name}"
        files[f"Downloads/{name}.txt"] = f"old {name}"
    with Werf(files) as w:
        w.select("a.txt", "b.txt", "c.txt")
        w.key("f5")
        w.expect("ghost.choose", "3 names already exist")
        w.expect("ghost.go", "(grey)")
        w.expect("right:ghost:a.txt", "choose")
        w.key("return")
        w.do('press "ghost.replace:a.txt"')
        w.expect("ghost.current", "b.txt (2 of 3)")
        w.key("opt+k")
        w.expect("ghost.current", "c.txt (3 of 3)")
        w.key("opt+s")
        w.expect("right:ghost:c.txt", "skipped")
        until(lambda: "(grey)" not in w.words("ghost.go"), "still grey")
        w.key("return")
        w.has("Downloads/a.txt", "new a")
        w.has("Downloads/b copy.txt", "new b")
        equal(w.text("Downloads/c.txt"), "old c")
        equal(w.trash(), ["a.txt"])
        w.expect("result.title", "2 of 3 items are done")
        w.do("press common.ok")
        w.missing("dialog")


def us06_for_all_and_compare():
    files = {f"{n}.txt": f"new {n}" for n in "ab"} | {f"Downloads/{n}.txt": "old" for n in "ab"}
    with Werf(files) as w:
        w.select("a.txt", "b.txt")
        w.key("f5")
        w.do("wait ghost.choose", "press ghost.compare", "wait dialog")
        w.expect("compare.title", "Which one do you want?")
        w.do("press common.close")
        w.missing("dialog")
        w.do("press ghost.forAll", "press ghost.replace")
        until(lambda: "(grey)" not in w.words("ghost.go"), "still grey")
        w.do("press ghost.go")
        w.has("Downloads/b.txt", "new b")
        w.key("cmd+z")
        w.has("Downloads/a.txt", "old")
        w.has("Downloads/b.txt", "old")
        equal(w.text("b.txt"), "new b")


def us12_bar():
    with Werf({"report.txt": "", "notes.txt": "", "deep/x.txt": ""}) as w:
        w.do("type rep")
        w.expect("bar.field", "rep")
        w.expect("one.matches.one", "1 matches in Home")
        equal(w.rows(), ["report.txt"])
        w.key("return")
        w.missing("bar.field")
        w.expect("left:pane.filter", "Filter: rep")
        w.key("esc")
        w.missing("left:pane.filter")
        w.key("cmd+k")
        w.do(f'type "{w.home}/deep"')
        w.expect("bar.line:1", "deep")
        w.key("return")
        w.do('wait "left:row:x.txt"')
        w.key("cmd+k")
        w.do('type ">new fold"')
        w.expect("bar.line:1", "New Folder")
        w.key("return")
        w.has("deep/New folder")
        w.do("wait rename.field")


def us02_find():
    facts = {"search": {"mode": "fixed", "files": []}}
    with Werf({"Documents/plan.txt": "secret words", "Documents/words.pdf": "x"}, facts) as w:
        files = [{"path": str(w.path("Documents/plan.txt")), "text": "secret words"}, {"path": str(w.path("Documents/words.pdf"))}]
        w.world(search={"mode": "fixed", "files": files})
        w.do("type words", 'press "bar.line:1"')
        w.expect("bar.result:1", "plan.txt")
        w.expect("bar.result:2", "words.pdf")
        w.expect("one.hitText", "Text inside the file, in Documents")
        w.expect("bar.scope", "In Home")
        w.key("return")
        w.do('wait "left:row:plan.txt"')
        until(lambda: w.pane("left")["selected"] == ["plan.txt"], "not selected")


def us13_names():
    with Werf({"a.txt": "a", "b.txt": "b"}) as w:
        w.select("a.txt")
        w.key("return")
        w.expect("rename.field", "a.txt")
        w.do("type b")
        w.key("return")
        w.do("wait name.taken")
        w.key("esc")
        w.missing("rename.field")
        w.key("return")
        w.do("wait rename.field", "type new")
        w.key("return")
        w.has("new.txt", "a")
        w.expect("message", "Renamed to new.txt")
        w.key("shift+cmd+n")
        w.do("wait rename.field", "type Box")
        w.key("return")
        w.has("Box")
        w.select("new.txt")
        w.key("cmd+d")
        w.has("new copy.txt", "a")


def us11_trash():
    with Werf({"a.txt": "a", "b.txt": "b"}) as w:
        w.select("a.txt")
        w.key("cmd+delete")
        w.gone("a.txt")
        equal(w.trash(), ["a.txt"])
        w.expect("sidebar:trash", "1 item")
        w.select("b.txt")
        w.key("opt+cmd+delete")
        w.expect("delete.title", "b.txt")
        w.key("return")
        w.missing("delete.go")
        assert w.path("b.txt").exists()
        w.key("opt+cmd+delete")
        w.do("wait delete.go")
        w.key("cmd+delete")
        w.gone("b.txt")
        w.do("press trash.emptyButton")
        w.expect("empty.title", "Empty the Trash?")
        w.do("press empty.go")
        until(lambda: w.trash() == [], "not empty")
        w.expect("message", "The Trash is empty.")
        w.key("cmd+z")
        w.expect("undo.failed", "the Trash was emptied")


def us05_places():
    with Werf({"boats/x.txt": ""}) as w:
        w.do('click "places:3"')
        w.do('expect "left:list" Documents')
        w.do('click "places:1"', 'wait "left:row:boats"')
        w.select("boats")
        w.do('menu "left:row:boats"', "wait context:cmd.addPlace", "press context:cmd.addPlace")
        w.expect("places:6", "boats")
        w.expect("message", "boats is now in the places.")
        w.do('drag "places:6" "places:1" 0.1')
        w.expect("places:1", "boats")
        w.do('menu "places:1"', "press context:cmd.remove.place")
        w.expect("places:1", "Home")
        equal([e["name"] for e in w.config("places")["entries"]], ["Home", "Downloads", "Documents", "Desktop", "Applications"])


def us05_drop_place_and_favorite():
    with Werf({"boats/x.txt": "", "a.txt": "a"}) as w:
        w.do('hold "left:row:boats" "places:2" 0.05')
        until(lambda: w.state()["window"]["dropLine"] == {"in": "places", "before": 2}, "no line")
        w.do("drop")
        w.expect("places:2", "boats")
        w.do('drag "left:row:boats" "sidebar:favorites"')
        w.expect("sidebar:favorites:1", "boats")
        w.do('drag "left:row:a.txt" "places:3"')
        w.gone("a.txt")
        w.has("Downloads/a.txt")
        w.write("b.txt", "b")
        w.do("wait left:row:b.txt", 'drag "left:row:b.txt" "sidebar:favorites:1"')
        w.has("boats/b.txt", "b")
        w.gone("b.txt")
        w.missing("sidebar:favorites:2", 1)


def us04_layout():
    with Werf() as w:
        w.key("cmd+\\")
        until(lambda: not w.pane("right")["shown"], "still shown")
        w.key("cmd+\\", "opt+cmd+s")
        w.missing("sidebar")
        w.key("opt+cmd+s")
        w.do("more divider")
        left = w.pane("left")["width"]
        assert left > w.pane("right")["width"]
        w.key("cmd+t")
        w.do("wait left:tab:2")
        w.key("opt+cmd+s")
        w.missing("sidebar")
        left = w.pane("left")["width"]
        w.quit()
        equal(w.seen()[-1], {"seen": "ended"})
        w.start()
        assert not w.ids("sidebar"), "the sidebar is back"
        equal(w.pane("left")["width"], left)
        equal(len(w.pane("left")["tabs"]), 2)


def us09_recent_moves():
    with Werf({"a.txt": "a"}) as w:
        w.select("a.txt")
        w.key("f6")
        w.has("Downloads/a.txt")
        w.key("opt+cmd+z")
        w.expect("moves:1", "Moved")
        w.do('press "moves:1"', "press moves.putBack")
        w.expect("ghost.putBack.one", "1 item would go back to Home")
        w.key("return")
        w.has("a.txt", "a")


def us14_settings():
    with Werf() as w:
        w.key("cmd+,")
        w.do("wait settings:ghostItems", "press set.tab.keys", 'press "settings:key:duplicate"')
        w.expect("settings:key:duplicate", "Press the new key")
        w.key("cmd+k")
        w.expect("set.keys.taken", "⌘K already belongs to Find, Go To or Run…")
        w.do('press "settings:key:duplicate"')
        w.key("cmd+u")
        w.expect("settings:key:duplicate", "⌘U")
        equal(w.config("settings")["entries"][0]["value"], "cmd+u")
