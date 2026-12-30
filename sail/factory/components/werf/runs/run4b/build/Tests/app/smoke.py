"""The part of smoke.sh that starts WerfTest.app. It uses the keyboard, not the pointer."""
import sys
from things import photo
from werf import Werf, Failed, equal, until

try:
    with Werf({"a.txt": "one"}) as w:
        w.do("wait left:row:a.txt", "wait right:list")
        state = w.state()["panes"]
        assert state["left"]["shown"] and state["right"]["shown"]
        print("ok: two panes")
        w.do("press left:row:a.txt")
        until(lambda: w.pane("left")["selected"] == ["a.txt"], "a.txt is not selected")
        w.key("f5")
        w.has("Downloads/a.txt", "one")
        w.has("a.txt", "one")
        print("ok: F5 copies")
        w.key("cmd+z")
        w.gone("Downloads/a.txt")
        w.has("a.txt", "one")
        print("ok: Cmd-Z takes the copy back")
        w.do("press left:row:a.txt")
        w.key("cmd+b")
        until(lambda: [i["path"] for i in w.state()["boat"]["items"]] == [str(w.path("a.txt"))], "not on the boat")
        w.has("a.txt", "one")
        print("ok: Cmd-B puts it on the boat, and it stays in its folder")
        w.key("cmd+j")
        tab = lambda: w.state()["lower"]["halves"][0]["tabs"][0]
        until(lambda: w.state()["lower"]["shown"] and "".join(tab()["text"]).strip(), "no prompt in the lower area", 15)
        w.do("type pwd")
        w.key("return")
        until(lambda: str(w.home) in "".join(tab()["text"]), "pwd does not answer")
        print("ok: the lower area opens, and pwd answers")
        w.key("cmd+j")
        photo(w.path("p.jpg"), 640, 480)
        w.do("wait left:row:p.jpg", "press left:row:p.jpg")
        w.key("shift+cmd+p")
        until(lambda: (p := w.state()["preview"])["area"] and (p["path"], p["shows"]) == (str(w.path("p.jpg")), "picture"), "no picture in the preview")
        print("ok: the preview area shows a picture")
        w.do('press "left:view:icons"', "wait left:item:p.jpg")
        until(lambda: w.pane("left")["view"] == "icons", "no icons")
        w.do('press "left:view:list"', "wait left:row:p.jpg")
        until(lambda: w.pane("left")["view"] == "list", "no list")
        print("ok: icons, and back to the list")
        w.quit()
        equal(w.seen()[-1], {"seen": "ended"})
        print("ok: quit")
except (Failed, AssertionError) as error:
    print(f"FAIL: {error}", file=sys.stderr)
    sys.exit(1)
