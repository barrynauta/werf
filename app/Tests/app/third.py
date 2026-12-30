"""US-60: a third pane at the bottom."""
import json, time
from werf import Werf, equal, until


def halves(w):
    return [[t["kind"] for t in h["tabs"]] for h in w.state()["lower"]["halves"]]


def widths(w):
    return [h["width"] for h in w.state()["lower"]["halves"]]


def are(w, *kinds):
    until(lambda: halves(w) == [list(k) for k in kinds], f"other tabs: {halves(w)}")


TWO, THREE = (["terminal"], ["preview", "info"]), (["terminal"], ["preview"], ["info"])


def us60_button_and_key():
    """AC1, AC2, AC3, AC6."""
    with Werf({"a.txt": "hello"}) as w:
        w.missing("toolbar:tool.preview", 0)
        w.key("cmd+j")
        are(w, *TWO)
        w.expect("lower:right:tool.third", "off")
        w.missing("lower:left:tool.third", 0)
        w.do("click lower:right:tool.third")
        are(w, *THREE)
        w.expect("lower:third:tool.third", "on")
        w.missing("lower:right:tool.third", 0)
        w.select("a.txt")
        w.do("wait lower:right:preview.content")
        until(lambda: w.state()["info"]["path"] == str(w.path("a.txt")), "Info does not follow")
        w.quit()
        w.start()
        are(w, *THREE)
        w.do("click lower:third:tool.third")
        are(w, *TWO)
        equal([t["front"] for t in w.state()["lower"]["halves"][1]["tabs"]], [True, False])
        w.key("shift+cmd+p")
        are(w, *THREE)
        w.key("shift+cmd+p")
        are(w, *TWO)
        w.key("cmd+j", "shift+cmd+p")  # it opens the lower area too
        until(lambda: w.state()["lower"]["shown"], "no lower area")
        are(w, *THREE)


def us60_programs_and_tabs():
    """AC4, AC7: what runs in the third pane goes on, and any of the three can go."""
    with Werf() as w:
        w.key("shift+cmd+p")
        are(w, *THREE)
        w.do("click lower:third:new", 'press "context:cmd.newTerminal"')
        are(w, ["terminal"], ["preview"], ["info", "terminal"])
        shell = lambda: [t["pid"] for h in w.state()["lower"]["halves"] for t in h["tabs"] if t["kind"] == "terminal"]
        until(lambda: all(shell()), "no shell")
        before = shell()
        w.do("click lower:third:tool.third")
        are(w, ["terminal"], ["preview", "info", "terminal"])
        equal(shell(), before)
        w.do("click lower:right:tool.third")
        are(w, ["terminal"], ["preview", "terminal"], ["info"])
        w.do('press "lower:left:cmd.closeHalf"')
        are(w, ["terminal", "preview", "terminal"], ["info"])
        equal(shell(), before)
        w.do('press "lower:right:tab:1:close"')
        until(lambda: len(halves(w)) == 1, "the empty pane stays")
        w.key("shift+cmd+p")
        until(lambda: len(halves(w)) == 2, "no second pane")


def us60_edge():
    """AC5: the third pane has its own width."""
    with Werf() as w:
        w.key("shift+cmd+p")
        are(w, *THREE)
        first = widths(w)
        for _ in range(3):
            w.do("less lower.thirdEdge")
        until(lambda: widths(w)[2] > first[2] + 20, f"not wider: {widths(w)}")
        wide = widths(w)
        w.quit()
        w.start()
        until(lambda: widths(w) == wide, "another width")
        w.do('double "lower.thirdEdge"')
        until(lambda: widths(w) == first, "not the first width")
