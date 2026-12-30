"""The part of smoke.sh that starts WerfTest.app. It uses the keyboard, not the pointer."""
import sys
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
        w.quit()
        equal(w.seen()[-1], {"seen": "ended"})
        print("ok: quit")
except (Failed, AssertionError) as error:
    print(f"FAIL: {error}", file=sys.stderr)
    sys.exit(1)
