"""App steps of run 5, writer w1: US-35 (compare two folders)."""
import os
import time

import macax
import macax_b
import ui5_w1 as c
import werf
from ui import T, eventually
from uisteps import app_step, filter_text, snap, unchanged_files


def lists(context, left_n, right_n, both):
    x = context.ui
    c.folders(context)
    for i in range(both):
        for side in (context.left, context.right):
            c.make(x, f"{side}/both{i}.txt")
    for i in range(left_n - both):
        c.make(x, f"{context.left}/l{i}.txt")
    for i in range(right_n - both):
        c.make(x, f"{context.right}/r{i}.txt")


@app_step("the left folder has 6 items and the right one has 8, and 3 names are in both")
def a1(context):
    lists(context, 6, 8, 3)


@app_step("the left folder has 6 items and the right one has 8, and 2 names are in both")
def a2(context):
    lists(context, 6, 8, 2)


@app_step("the left folder has 4 items and the right one has 8, and 2 names are in both")
def a23(context):
    lists(context, 4, 8, 2)


@app_step("the user opens both")
def open_both(context):
    c.open_both(context)


@app_step('a button "Compare" stands on the divider, and no marks')
def then_button(context):
    x = context.ui
    node = c.button(x)
    text = c.mark_text(x, node)
    assert T("cmp.button") in text, f"the button says {text!r}"
    line = x.frame("divider")
    bx, by, bw, bh = x.frame(node)
    assert abs((bx + bw / 2) - (line[0] + line[2] / 2)) < 30, f"button at {bx, by, bw, bh}, divider {line}"
    time.sleep(1)
    assert not c.marks(x), sorted(c.marks(x))


@app_step("the divider shows nothing")
def then_nothing(context):
    x = context.ui
    time.sleep(2)
    assert not x.all(ident="compare.button"), "the button Compare is shown"
    assert not c.marks(x), sorted(c.marks(x))
    assert not c.state(x).get("offered"), c.state(x)


def two_differences(context):
    x = context.ui
    c.folders(context)
    c.shared(x, context)
    c.make(x, f"{context.left}/alone.txt", "only on the left")
    c.make(x, f"{context.left}/size.txt", "short")
    c.make(x, f"{context.right}/size.txt", "a much longer text")


@app_step("the left folder has a file that the right one has not, and a file that has another size on the right")
def a3(context):
    two_differences(context)
    c.open_both(context)


@app_step("the user clicks Compare")
def click_compare(context):
    x = context.ui
    if not x.running():
        c.open_both(context)
    c.click_button(x)


@app_step('the first has the mark "only here" and the second the mark "different", and equal files have no mark')
def then3(context):
    x = context.ui
    got = c.wait_marks(x, ["alone.txt", "size.txt"])
    c.assert_only(x, got, "alone.txt", "Left")
    c.assert_differs(x, got, "size.txt")


@app_step("the marks are in view")
def marks_in_view(context):
    x = context.ui
    two_differences(context)
    c.make(x, f"{context.right}/right.txt", "only on the right")
    c.open_both(context)
    c.click_button(x)
    c.wait_marks(x, ["alone.txt", "size.txt", "right.txt"])
    snap(context, "home")
    context.keyboard_tour = keyboard_tour


@app_step("the user clicks Compare again")
def a4(context):
    c.click_button(context.ui)


@app_step("the marks are gone")
def then4(context):
    c.gone(context.ui)


@app_step("the user opens another folder in one pane")
def a5(context):
    x = context.ui
    x.mkdir("home/Other")
    x.go("right", x.path("home/Other"))


@app_step("two folders that share no name")
def a6(context):
    x = context.ui
    c.folders(context)
    for n in ("a.txt", "b.txt"):
        c.make(x, f"{context.left}/{n}")
    for n in ("y.txt", "z.txt"):
        c.make(x, f"{context.right}/{n}")
    c.open_both(context)


@app_step('the user picks "Compare the Two Folders" in the menu or in the one bar')
def a6w(context):
    x = context.ui
    c.compare_menu(x)
    context.menu_marks = sorted(c.wait_marks(x, ["a.txt", "b.txt", "y.txt", "z.txt"]))
    x.key("escape")
    c.gone(x)
    x.key("cmd+k")
    x.bar_field()
    x.key("cmd+a")
    x.type(">" + T("cmd.compare"))
    time.sleep(0.5)
    x.key("return")
    c.is_on(x)


@app_step('every item has the mark "only here", on its own side')
def then6(context):
    x = context.ui
    got = c.wait_marks(x, ["a.txt", "b.txt", "y.txt", "z.txt"])
    for n in ("a.txt", "b.txt"):
        c.assert_only(x, got, n, "Left")
    for n in ("y.txt", "z.txt"):
        c.assert_only(x, got, n, "Right")


@app_step("the user points at a mark")
def a7(context):
    x = context.ui
    node = c.marks(x)["size.txt"]
    x.front()
    macax.post_mouse(macax.Quartz.kCGEventMouseMoved, x.point(node, 0.2, 0.2))
    time.sleep(0.1)
    macax.post_mouse(macax.Quartz.kCGEventMouseMoved, x.point(node))
    time.sleep(0.5)


@app_step("a line joins the two items, and a text says what differs and what a click does")
def then7(context):
    x = context.ui
    x.wait_state(lambda s: any(m.get("name") == "size.txt" and m.get("line") for m in s["compare"]["marks"]),
                 "the line at size.txt is drawn")
    text = eventually(lambda: " ".join(t for n in x.all(ident="compare.text") for t in x.texts_of(n)),
                      "a text at the mark")
    assert c.differs("size.txt") in text, text
    assert "Click to copy it from Left to Right." in text, text


@app_step('a file has the mark "only here" on the left')
def a8(context):
    x = context.ui
    c.folders(context)
    c.shared(x, context)
    c.make(x, f"{context.left}/alone.txt", "only on the left")
    c.open_both(context)
    c.click_button(x)
    got = c.wait_marks(x, ["alone.txt"])
    c.assert_only(x, got, "alone.txt", "Left")


@app_step("the user clicks the mark")
def a8w(context):
    x = context.ui
    x.click(c.marks(x)["alone.txt"])


@app_step("the file is copied to the right folder, and Cmd-Z takes the copy away")
def then8(context):
    x = context.ui
    copy = x.path(f"{context.right}/alone.txt")
    eventually(lambda: copy.exists() and copy.read_text() == "only on the left", "the copy is in the right folder")
    x.says("alone.txt")
    time.sleep(0.5)
    x.key("cmd+z")
    eventually(lambda: not copy.exists(), "Cmd-Z took the copy away")
    assert x.path(f"{context.left}/alone.txt").read_text() == "only on the left"


def differing(context, left_at, right_at):
    """The left pane is active and size.txt differs; the dates as given."""
    x = context.ui
    c.folders(context)
    c.shared(x, context)
    c.make(x, f"{context.left}/size.txt", "the words of the left", at=c.T0 + left_at)
    c.make(x, f"{context.right}/size.txt", "right", at=c.T0 + right_at)
    c.open_both(context)
    c.click_button(x)
    c.wait_marks(x, ["size.txt"])
    snap(context, "home")


@app_step("a file differs, and the left pane is active")
def a9(context):
    differing(context, 100, 0)
    assert context.ui.active() == "left"


@app_step("a file differs, the left pane is active, and the file on the right is newer")
def a10(context):
    differing(context, 0, 100)


@app_step("the user clicks its mark")
def a9w(context):
    x = context.ui
    x.click(c.marks(x)["size.txt"])


@app_step("a ghost file in the right pane shows the replace, and nothing has changed before Enter")
def then9(context):
    x = context.ui
    x.get(ident="right:ghost:size.txt")
    x.get(ident="ghost.go")
    unchanged_files(context)


@app_step("the ghost file warns that a newer file would be replaced")
def then10(context):
    x = context.ui
    x.get(ident="right:ghost:size.txt")
    x.says(T("ghost.newer", name="size.txt", folder="Right"))
    unchanged_files(context)


def keyboard_tour(context):
    """US-35/AC11: from the left pane to the marks, down and up over them, Enter on two of them."""
    x = context.ui
    x.make_active("left")
    name, text = c.to_marks(x)
    reached = {name: text}
    for combo in ("up", "up", "up", "down", "down", "down"):
        x.key(combo)
        time.sleep(0.2)
        got = c.focused_mark(x)
        if got:
            reached[got[0]] = got[1]
    context.reached = reached
    assert set(reached) == {"alone.txt", "size.txt", "right.txt"}, f"reached with the keyboard: {sorted(reached)}"

    def onto(target):
        for combo in ["up"] * 3 + ["down"] * 3:
            got = c.focused_mark(x)
            if got and got[0] == target:
                return
            x.key(combo)
            time.sleep(0.2)
        got = c.focused_mark(x)
        assert got and got[0] == target, f"the keyboard is not at the mark of {target}: {c.focused_mark(x)}"

    onto("alone.txt")
    x.key("return")
    eventually(lambda: x.path(f"{context.right}/alone.txt").exists(), "Enter on the arrow copied the file")
    c.wait_marks(x, ["size.txt", "right.txt"])
    time.sleep(0.7)
    if not c.focused_mark(x):
        for combo in ("down", "up"):
            x.key(combo)
            time.sleep(0.2)
    if not c.focused_mark(x):
        x.key("tab")                 # Tab in the marks goes back to the active pane (NAVIGATION 2)
        x.make_active("left")
        c.to_marks(x)
    onto("size.txt")
    x.key("return")
    x.get(ident="ghost.go")
    x.get(ident="right:ghost:size.txt")


@app_step("each mark can be reached, says what it is and what Enter does, and Enter does it")
def then11(context):
    want = {"alone.txt": [c.only(context.ui, "alone.txt", "Left"), "copy it to Right"],
            "right.txt": [c.only(context.ui, "right.txt", "Right"), "copy it to Left"],
            "size.txt": [c.differs("size.txt"), "copy it from Left to Right"]}
    for name, parts in want.items():
        for part in parts:
            assert part in context.reached[name], f"{name} says {context.reached[name]!r}, not {part!r}"


@app_step("two files with the same name and size whose dates are 2 seconds apart, and two whose dates are 3 seconds apart")
def a12(context):
    x = context.ui
    c.folders(context)
    c.shared(x, context)
    for name, gap in (("two.txt", 2), ("three.txt", 3)):
        c.make(x, f"{context.left}/{name}", at=c.T0)
        c.make(x, f"{context.right}/{name}", at=c.T0 + gap)


@app_step("the user compares the folders")
def compares(context):
    x = context.ui
    if not x.running():
        c.open_both(context)
    c.compare_menu(x)


@app_step('only the second pair has the mark "different"')
def then12(context):
    x = context.ui
    got = c.wait_marks(x, ["three.txt"])
    c.assert_differs(x, got, "three.txt")


@app_step("both sides have a folder Drafts, with other files in it")
def a13(context):
    x = context.ui
    c.folders(context)
    c.shared(x, context)
    x.mkdir(f"{context.left}/Drafts", f"{context.right}/Drafts")
    c.make(x, f"{context.left}/Drafts/one.txt", "1")
    c.make(x, f"{context.right}/Drafts/other.txt", "22")


@app_step("Drafts has no mark, and the line of the comparison says that folders are compared by name only")
def then13(context):
    x = context.ui
    x.says(T("cmp.names"))
    time.sleep(0.5)
    assert "Drafts" not in c.marks(x), sorted(c.marks(x))
    assert not any(m["name"] == "Drafts" for m in c.state(x).get("marks", [])), c.state(x)


@app_step("the size and date of one file cannot be read")
def a14(context):
    two_differences(context)
    x = context.ui
    for side in (context.left, context.right):
        c.make(x, f"{side}/closed.txt")
    x.settings(unreadable=[str(x.path(f"{context.left}/closed.txt"))])


@app_step("that file is named as not compared, and the others have their marks")
def then14(context):
    x = context.ui
    x.says(T("cmp.unread").split("{reason}")[0].replace("{name}", "closed.txt").strip())
    c.wait_marks(x, ["alone.txt", "size.txt"])


@app_step("one of the folders is in a cloud drive with files that are only online")
def a15(context):
    x = context.ui
    c.folders(context)
    c.shared(x, context)
    for name, left, right in (("online.txt", "o" * 3000, "o" * 3000), ("grown.txt", "g" * 3000, "g" * 100)):
        c.make(x, f"{context.left}/{name}", left)
        c.make(x, f"{context.right}/{name}", right)
    x.settings(cloud=[{"name": "Cloud", "folder": str(x.path(context.left)), "onlineOnly": [
        {"path": str(x.path(f"{context.left}/{n}")), "bytes": 3000} for n in ("online.txt", "grown.txt")]}])


@app_step("the files are compared by size and date, and nothing is downloaded")
def then15(context):
    x = context.ui
    got = c.wait_marks(x, ["grown.txt"])
    c.assert_differs(x, got, "grown.txt")
    time.sleep(1)
    assert not x.seen("download"), x.seen("download")


@app_step("another program adds a file to one of the two folders")
def a16(context):
    x = context.ui
    time.sleep(1)
    context.added_at = time.time()
    x.write(f"{context.right}/added.txt", "from another program")


@app_step("the file has its mark within 2 seconds")
def then16(context):
    x = context.ui
    eventually(lambda: "added.txt" in c.marks(x), "added.txt has a mark", 4.0, 0.05)
    took = time.time() - context.added_at
    assert took <= 2.5, f"the mark came after {took:.1f} s"
    c.assert_only(x, c.marks(x), "added.txt", "Right")


@app_step("both panes show the same folder")
def a17(context):
    x = context.ui
    c.folders(context)
    c.make(x, f"{context.left}/a.txt")
    x.show(left=x.path(context.left), right=x.path(context.left))


@app_step('the user picks "Compare the Two Folders"')
def picks(context):
    x = context.ui
    if not x.pane("right").get("shown"):
        x.write("home/Documents/new-here.txt", "a difference")     # so that there is something to mark
    snap(context, "home")
    context.panes_before = x.state()["panes"]
    x.menu("cmd.compare")


@app_step("Werf says that both panes show the same folder, and no marks appear")
def then17(context):
    x = context.ui
    x.says(T("cmp.sameFolder"))
    time.sleep(0.5)
    assert not c.marks(x), sorted(c.marks(x))
    unchanged_files(context)


@app_step("the user drags the divider, starting on a mark")
def a18(context):
    x = context.ui
    node = c.marks(x)["size.txt"]
    start = x.point(node)
    context.width = x.pane("left")["width"]
    x.drag(start, (start[0] - 150, start[1]))


@app_step("the panes change their width, and nothing is copied")
def then18(context):
    x = context.ui
    x.wait_state(lambda s: abs(s["panes"]["left"]["width"] - (context.width - 150)) < 30,
                 f"the left pane is about 150 points narrower than {context.width}")
    assert not x.all(ident="ghost.go"), "a plan is shown"
    unchanged_files(context)


@app_step("two folders of 10,000 items each, with half of the names the same")
def a19(context):
    x = context.ui
    c.folders(context)
    for side, first in ((context.left, 0), (context.right, 5000)):
        base = x.path(side)
        for i in range(first, first + 10000):
            full = os.path.join(base, f"f{i:05d}.txt")
            with open(full, "w") as fh:
                fh.write("x")
            os.utime(full, (c.T0, c.T0))
    c.open_both(context)
    x.wait_state(lambda s: s["panes"]["left"]["rows"] == 10000 and s["panes"]["right"]["rows"] == 10000,
                 "both folders are listed", 30)


@app_step("the marks in view are there within 1 second, and scrolling both panes keeps each mark at its row")
def then19(context):
    x = context.ui
    line = x.wait_seen("time", timeout=20, what="compared")
    assert line["ms"] <= 1000, f"compared in {line['ms']} ms"

    def side(name):
        return "left" if int(name[1:6]) < 5000 else "right"

    def check():
        time.sleep(0.5)
        return c.aligned(x, side)

    assert eventually(check, "marks stand at their rows", 20), "no mark in view"
    for pane in ("left", "right"):
        for _ in range(2):
            x.front()
            macax_b.scroll(x.point(f"{pane}:list"), -5, steps=3)
            time.sleep(0.5)
            eventually(check, f"after scrolling the {pane} pane the marks stand at their rows", 20)


@app_step("a pane has a filter, or shows icons or columns")
def a20(context):
    x = context.ui
    c.folders(context)
    c.shared(x, context)
    c.make(x, f"{context.left}/apple.txt")
    c.make(x, f"{context.right}/pear.txt")
    c.open_both(context)
    x.make_active("right")
    x.press(x.get(ident="right:view:icons"))
    x.wait_state(lambda s: s["panes"]["right"].get("view") == "icons", "the right pane shows icons")
    x.make_active("left")
    filter_text(x, "apple")
    x.key("return")
    x.gone(ident="bar.field")
    x.wait_state(lambda s: s["panes"]["left"]["rows"] == 1, "the filter keeps one row")


@app_step("both panes show the list without a filter, and Werf goes back to the earlier view when the marks are taken away")
def then20(context):
    x = context.ui
    c.is_on(x)
    x.wait_state(lambda s: s["panes"]["left"]["rows"] == 5 and s["panes"]["right"]["rows"] == 5
                 and s["panes"]["left"].get("view") == "list" and s["panes"]["right"].get("view") == "list",
                 "both panes show the whole list")
    c.wait_marks(x, ["apple.txt", "pear.txt"])
    x.press(c.button(x))
    c.gone(x)
    x.wait_state(lambda s: s["panes"]["left"]["rows"] == 1 and s["panes"]["right"].get("view") == "icons",
                 "the filter and the icons are back")


@app_step("the ghost file of a differing file is in view, with Replace chosen, and the file on the right is older")
def a21(context):
    x = context.ui
    differing(context, 100, 0)
    x.click(c.marks(x)["size.txt"])
    x.get(ident="right:ghost:size.txt")
    eventually(lambda: macax.enabled(x.get(ident="ghost.go").el), "Replace is chosen: Make it real can be pressed")


@app_step("the file is replaced, the old one is in the Trash, and Cmd-Z brings it back")
def then21(context):
    x = context.ui
    target = x.path(f"{context.right}/size.txt")
    eventually(lambda: target.read_text() == "the words of the left", "the file is replaced")
    eventually(lambda: any(p.is_file() and p.read_text(errors="replace") == "right"
                           for p in x.path(".werf-test-trash").rglob("*")), "the old file is in the Trash")
    time.sleep(0.7)
    x.key("cmd+z")
    eventually(lambda: target.read_text() == "right", "Cmd-Z brought the old file back")


@app_step("the ghost file of a differing file is in view, and the file on the right is newer")
def a22(context):
    x = context.ui
    differing(context, 0, 100)
    x.click(c.marks(x)["size.txt"])
    x.get(ident="right:ghost:size.txt")


@app_step("the user presses Enter without a choice")
def a22w(context):
    context.ui.key("return")


@app_step("nothing changes, for the clash waits for a choice")
def then22(context):
    x = context.ui
    unchanged_files(context)
    assert not macax.enabled(x.get(ident="ghost.go").el), "Make it real can be pressed without a choice"
    x.get(ident="right:ghost:size.txt")


@app_step("the left folder has a.txt and the right one, on a disk that does not tell capitals apart, "
          "has A.txt with the same size and date")
def a24(context):
    x = context.ui
    x.disk("usb")
    c.folders(context, "home/Left", "usb/Right")
    c.shared(x, context)
    c.make(x, f"{context.left}/a.txt")
    c.make(x, f"{context.right}/A.txt")
    # a third file that differs shows that the comparison has run
    c.make(x, f"{context.left}/proof.txt")
    x.settings(noCaseDisks=["usb"])


@app_step("neither has a mark")
def then24(context):
    c.wait_marks(context.ui, ["proof.txt"])


@app_step("the two folders have hidden files that differ, and hidden files are not shown")
def a25(context):
    x = context.ui
    c.folders(context)
    c.shared(x, context)
    # two hidden names, one on each side: two items, however they are counted
    c.make(x, f"{context.left}/.only-left", "left")
    c.make(x, f"{context.right}/.only-right", "another length on the right")
    c.make(x, f"{context.left}/proof.txt")


@app_step("they have no mark, and the line of the comparison says how many hidden items were left out")
def then25(context):
    x = context.ui
    x.says(T("cmp.hidden", n=2))
    c.wait_marks(x, ["proof.txt"])


@app_step("the second pane comes back with its folder, and the marks are shown")
def then26(context):
    x = context.ui
    x.wait_state(lambda s: s["panes"]["right"].get("shown"), "the second pane is shown")
    x.wait_folder("right", x.path("home/Downloads"))
    c.is_on(x)
    got = c.wait_marks(x, ["new-here.txt"])
    c.assert_only(x, got, "new-here.txt", "Documents")
