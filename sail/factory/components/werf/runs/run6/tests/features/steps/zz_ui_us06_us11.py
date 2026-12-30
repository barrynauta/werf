"""App steps of US-6 to US-11."""
import os
import re
import subprocess
import time

import macax
import werf
from ui import T, eventually
from uisteps import (app_step, choose_all, clash, complete, copy_running, drag_row, open_bar, snap,
                     unchanged_files)


# ================================================================= US-6
@app_step("the user starts a drag of a file")
def us6_18a(context):
    x = context.ui
    x.write("home/src/d.txt", "d")
    x.mkdir("home/dst")
    x.show(left=x.path("home/src"), right=x.path("home/dst"))
    snap(context, "home")


@app_step("the user presses Esc before letting go")
def us6_18b(context):
    x = context.ui
    lst = x.frame("right:list")
    drag_row(x, "left", "d.txt", (lst[0] + lst[2] / 2, lst[1] + lst[3] / 2), esc=True)


@app_step("no file has changed on disk")
def us_unchanged(context):
    unchanged_files(context)


@app_step("no file has changed")
def us_unchanged2(context):
    unchanged_files(context)


@app_step("an online only file is selected, the other pane shows a folder on another disk, and the Mac has no network")
def us6_21a(context):
    x = context.ui
    x.disk("usb")
    x.mkdir("usb/in")
    p = x.write("home/cloud/far.bin", size=2000)
    x.settings(network="offline", cloud=[{"name": "Cloud", "folder": str(x.path("home/cloud")),
                                          "onlineOnly": [{"path": str(p), "bytes": 2000}]}])
    x.show(left=x.path("home/cloud"), right=x.path("usb/in"))
    x.select("left", "far.bin")


@app_step("the user presses F6")
def us6_21b(context):
    context.ui.key("f6")


@app_step("Werf names the file and says that it could not be downloaded")
def us6_21c(context):
    context.ui.says("far.bin could not be downloaded")


@app_step("the file is still online only in its folder, and no file with its name is in the other folder")
def us6_21d(context):
    x = context.ui
    time.sleep(0.5)
    assert x.path("home/cloud/far.bin").exists()
    assert x.marked("left", "far.bin"), "the cloud mark is gone"
    assert os.listdir(x.path("usb/in")) == [] or all(n.startswith(".") for n in os.listdir(x.path("usb/in"))), \
        os.listdir(x.path("usb/in"))


@app_step("ghost files with a choice for every clash are in the other pane")
def us6_22a(context):
    clash(context)
    choose_all(context.ui)


@app_step("the user then opened another folder in that pane, so that they are out of view")
def us6_22b(context):
    x = context.ui
    x.mkdir("home/elsewhere")
    snap(context, "home")
    x.go("right", x.path("home/elsewhere"))


@app_step("the user presses Enter")
def us_enter(context):
    context.ui.key("return")


@app_step("the plan does not run, and no file has changed on disk")
def us6_22c(context):
    unchanged_files(context)


@app_step("a clash of two files that waits for a choice")
def us6_26a(context):
    clash(context, ("a.txt",))


@app_step('the user types the letters "a" and "r" without another key, and presses Enter')
def us6_26b(context):
    x = context.ui
    x.type("a")
    x.type("r")
    x.key("return")


@app_step("no choice is made, and no file has changed")
def us6_26c(context):
    x = context.ui
    unchanged_files(context)
    assert not macax.enabled(x.get(ident="ghost.go").el), "Make it real can be pressed: a choice was made"


# ================================================================= US-7
@app_step("a copy to another disk is running")
def us7_14a(context):
    x = context.ui
    x.clock()
    copy_running(context, files=(("one.bin", 300000), ("two.bin", 300000)), inFront=False)


@app_step("the Mac sleeps for 5 minutes and wakes")
def us7_14b(context):
    x = context.ui
    x.send("sleep")
    x.clock(300)
    x.send("wake")
    x.clock(2)
    x.settings(speed=None)


@app_step("the run ends with every file complete in the target")
def us7_14c(context):
    complete(context)


@app_step("the working time of the run leaves out those 5 minutes")
def us7_14d(context):
    # A run of more than 10 s working time tells so when Werf is not in front (US-8/AC17). This one worked
    # 2 s by the clock of the test: a notification would mean the 5 minutes were counted.
    time.sleep(2)
    assert not context.ui.seen("notification"), context.ui.seen("notification")


# ================================================================= US-8
@app_step("a copy of 5 GB to another disk is running")
def us8_1a(context):
    copy_running(context, files=(("big.bin", 6_000_000),), speed=150_000)


def written(x):
    return sum(p.stat().st_size for p in x.path("usb/in").iterdir() if p.is_file() and not p.name.startswith("._"))


@app_step("the user opens another folder")
def us8_1b(context):
    x = context.ui
    x.mkdir("home/another")
    context.written = written(x)
    before = len([t for t in x.seen("time") if t.get("what") == "folderShown"])
    x.go("left", x.path("home/another"))
    context.shown = eventually(lambda: [t for t in x.seen("time") if t.get("what") == "folderShown"][before:],
                               "a folderShown time")[-1]["ms"]


@app_step("the folder is shown within 1 second, and the copy goes on")
def us8_1c(context):
    x = context.ui
    assert context.shown <= 1000, context.shown
    eventually(lambda: written(x) > context.written, "more is written")


@app_step("a copy is running")
def us8_copy(context):
    copy_running(context)


def windows(x):
    return macax.attr(x.app.el, "AXWindows") or []


@app_step("the user closes the window")
def us8_4a(context):
    x = context.ui
    x.key("cmd+w")
    eventually(lambda: not windows(x), "the window is closed")


def dock_click():
    pid = int(subprocess.run(["pgrep", "-x", "Dock"], capture_output=True, text=True).stdout.split()[0])
    dock = macax.AX.AXUIElementCreateApplication(pid)

    def find():
        return [n for n in macax.nodes(dock) if "WerfTest.app" in str(macax.attr(n.el, "AXURL") or "")]
    item = eventually(find, "Werf in the Dock")[0]
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")


@app_step("the copy goes on, and a click in the Dock brings the window back with its progress")
def us8_4b(context):
    x = context.ui
    x.alive()
    dock_click()
    eventually(lambda: windows(x), "the window is back")
    x.says("Copying")
    x.settings(speed=None)
    complete(context)


@app_step("nothing is running")
def us8_5a(context):
    context.ui.start()


@app_step("the user quits")
def us8_quit(context):
    context.ui.key("cmd+q")


@app_step("Werf ends without a question")
def us8_5b(context):
    x = context.ui
    x.ended()
    assert x.app.proc.returncode == 0 or x.seen("ended"), x.app.proc.returncode


def quit_question(x):
    for ident in ("quit.finish", "quit.now", "common.cancel"):
        x.get(ident=ident)


@app_step("Werf shows one question that names the copy, with three choices: finish and then quit, quit now, cancel")
def us8_6b(context):
    x = context.ui
    quit_question(x)
    said = x.texts_of(x.get(ident="dialog"))
    assert any("big.bin" in t for t in said), f"the question does not name the copy: {said}"
    assert len(x.all(ident="quit.finish")) == 1, "more than one question"
    x.alive()


@app_step("the quit question is shown during a copy of 3 files")
def us8_7a(context):
    copy_running(context, files=(("f0.bin", 200000), ("f1.bin", 200000), ("f2.bin", 200000)))
    x = context.ui
    x.key("cmd+q")
    quit_question(x)


@app_step('the user picks "finish and then quit"')
def us8_7b(context):
    x = context.ui
    x.press(x.get(ident="quit.finish"))
    x.gone(ident="quit.finish")
    x.alive()
    x.settings(speed=None)


@app_step("the 3 files are complete in the target, and then Werf ends")
def us8_7c(context):
    context.ui.ended(15)
    complete(context)


@app_step("the user logs out of the Mac")
def us8_9a(context):
    context.ui.send("logOut")


@app_step("Werf shows the same question")
def us8_9b(context):
    quit_question(context.ui)


@app_step("the user renames a file in a folder outside that copy")
def us8_11a(context):
    x = context.ui
    x.write("home/elsewhere/old.txt", "o")
    x.go("left", x.path("home/elsewhere"))
    x.select("left", "old.txt")
    x.key("return")
    x.get(text=T("rename.field.aria", name="old.txt"))
    x.key("cmd+a")
    x.type("renamed.txt")
    x.key("return")


@app_step("the file has its new name before the copy ends")
def us8_11b(context):
    x = context.ui
    eventually(lambda: x.path("home/elsewhere/renamed.txt").exists(), "renamed")
    assert not x.path("usb/in/big.bin").exists(), "the copy had already ended"


def finishing(context):
    copy_running(context, files=(("f0.bin", 300000), ("f1.bin", 300000)))
    x = context.ui
    x.key("cmd+q")
    x.press(x.get(ident="quit.finish"))
    x.gone(ident="quit.finish")


@app_step('the user picked "finish and then quit"')
def us8_12a(context):
    finishing(context)


@app_step("the target disk becomes full")
def us8_12b(context):
    x = context.ui
    x.settings(fullAfter={"disk": "usb", "bytes": 1000})
    x.settings(speed=None)


@app_step("the run pauses, and the quit question is shown again")
def us8_12c(context):
    x = context.ui
    quit_question(x)
    x.says("is full")
    assert not x.path("usb/in/f1.bin").exists()
    x.alive()


@app_step("the user presses F5 on another selection")
def us8_13a(context):
    x = context.ui
    x.write("home/other/new.txt", "n")
    x.go("left", x.path("home/other"))
    x.select("left", "new.txt")
    x.key("f5")


@app_step("no new run starts, and Werf says why")
def us8_13b(context):
    x = context.ui
    x.says("takes no new work")
    x.settings(speed=None)  # a run that was queued after all would now be done before Werf quits
    x.ended(30)
    assert not x.path("usb/in/new.txt").exists() and not x.path("home/pics/new.txt").exists()
    assert x.path("home/other/new.txt").exists()


def three(context, **test):
    copy_running(context, files=(("f0.bin", 100000), ("f1.bin", 100000), ("f2.bin", 100000)), **test)


@app_step("a copy of 3 files that takes 15 seconds, and another application is in front")
def us8_17a(context):
    context.ui.clock()
    three(context, inFront=False)


@app_step("the copy ends")
def us8_17b(context):
    x = context.ui
    x.clock(15)
    x.settings(speed=None)
    complete(context)


@app_step("macOS shows one notification that names 3 items and no file name")
def us8_17c(context):
    x = context.ui
    x.wait_seen("notification")
    time.sleep(1)
    notes = x.seen("notification")
    assert len(notes) == 1 and notes[0]["text"] == T("note.done", n=3), notes


@app_step("a copy that already ran for 15 seconds, and the window of Werf is closed")
def us8_18a(context):
    x = context.ui
    x.clock()
    three(context, inFront=False)
    x.clock(15)
    x.key("cmd+w")
    eventually(lambda: not windows(x), "the window is closed")


@app_step("the copy pauses because the disk is full")
def us8_18b(context):
    x = context.ui
    x.settings(fullAfter={"disk": "usb", "bytes": 1000})
    x.settings(speed=None)


@app_step("macOS shows a notification that it is paused")
def us8_18c(context):
    context.ui.wait_seen("notification", text=T("note.paused"))


@app_step("Werf is in front, or the setting for notifications is off")
def us8_19a(context):
    context.ui.clock()


@app_step("a copy of 15 seconds ends")
def us8_19b(context):
    x = context.ui
    # first case: Werf is in front
    three(context, inFront=True)
    x.clock(15)
    x.settings(speed=None)
    complete(context)
    time.sleep(1.5)
    assert not x.seen("notification"), f"in front: {x.seen('notification')}"
    # second case: the setting is off, another application is in front
    from uisteps import settings_window
    settings_window(x, "set.tab.general")
    box = x.get(text=T("set.notify"), role="AXCheckBox")
    if macax.attr(box.el, "AXValue"):
        x.press(box)
    eventually(lambda: not macax.attr(x.get(text=T("set.notify"), role="AXCheckBox").el, "AXValue"),
               "the setting for notifications is off")
    x.key("cmd+w")
    x.settings(speed=0, inFront=False)
    for n in ("g0.bin", "g1.bin"):
        x.write(f"home/second/{n}", size=100000)
    x.go("left", x.path("home/second"))
    x.key("cmd+a")
    x.key("f5")
    x.says("Copying")
    x.clock(15)
    x.settings(speed=None)
    eventually(lambda: x.path("usb/in/g1.bin").exists() and x.path("usb/in/g0.bin").exists(), "the second copy", 15)


@app_step("macOS shows no notification of Werf")
def us8_19c(context):
    time.sleep(1.5)
    assert not context.ui.seen("notification"), context.ui.seen("notification")


# ================================================================= US-9
@app_step("a move at 23:59 in the list")
def us9_15a(context):
    x = context.ui
    x.settings(now="2026-12-22T22:59:00Z", timeZone="Europe/Brussels")
    x.write("home/src/m.txt", "m")
    x.mkdir("home/dst")
    x.show(left=x.path("home/src"), right=x.path("home/dst"))
    x.select("left", "m.txt")
    x.key("f6")
    eventually(lambda: x.path("home/dst/m.txt").exists(), "moved")
    x.key("cmd+alt+z")
    x.get(ident="moves")
    eventually(lambda: re.search(r"23:59|11:59.?PM", " ".join(x.texts_of(x.get(ident="moves:1")))),
               "the list shows 23:59")


@app_step("the time zone of the Mac changes by 6 hours")
def us9_15b(context):
    context.ui.settings(timeZone="America/New_York")


@app_step("the list shows the same moment in the new time zone")
def us9_15c(context):
    x = context.ui
    eventually(lambda: re.search(r"17:59|5:59.?PM", " ".join(x.texts_of(x.get(ident="moves:1")))),
               "the list shows 17:59")


# ================================================================= US-10
def finder_window(context, folder):
    """A real Finder window on the folder, beside Werf."""
    x = context.ui
    subprocess.run(["open", "-a", "Finder", str(folder)], check=True)
    pid = int(subprocess.run(["pgrep", "-x", "Finder"], capture_output=True, text=True).stdout.split()[0])
    finder = macax.AX.AXUIElementCreateApplication(pid)
    name = os.path.basename(str(folder))

    def find():
        return [w for w in (macax.attr(finder, "AXWindows") or []) if name in macax.names(w)]
    win = eventually(find, "the Finder window", 10)[0]
    AX = macax.AX
    screen = macax.Quartz.CGDisplayBounds(macax.Quartz.CGMainDisplayID()).size.width
    AX.AXUIElementSetAttributeValue(win, "AXPosition", AX.AXValueCreate(AX.kAXValueCGPointType, (screen - 420, 60)))
    AX.AXUIElementSetAttributeValue(win, "AXSize", AX.AXValueCreate(AX.kAXValueCGSizeType, (400, 500)))
    time.sleep(0.8)
    x.extra.append(lambda: macax.AX.AXUIElementPerformAction(macax.attr(win, "AXCloseButton"), "AXPress"))
    return pid, win


def beside(context):
    from uisteps import resize
    x = context.ui
    screen = macax.Quartz.CGDisplayBounds(macax.Quartz.CGMainDisplayID()).size.width
    resize(x, max(780, screen - 440))


@app_step("a file in a pane and a folder on the same disk open in Finder")
def us10_2a(context):
    x = context.ui
    x.write("home/src/drag.txt", "d")
    x.mkdir("home/finderTarget")
    x.show(left=x.path("home/src"))
    beside(context)
    context.finder = finder_window(context, x.path("home/finderTarget"))
    x.front()


@app_step("the user drags the file to that Finder window")
def us10_2b(context):
    x = context.ui
    fx, fy, w, h = macax.frame(context.finder[1])
    drag_row(x, "left", "drag.txt", (fx + w * 0.7, fy + h * 0.7))


@app_step("the file is in the Finder folder, and the pane does not show it any more within 2 seconds")
def us10_2c(context):
    x = context.ui
    eventually(lambda: x.path("home/finderTarget/drag.txt").exists(), "the file is in the Finder folder")
    x.wait_rows("left", lambda r: "drag.txt" not in r, "the pane no longer shows it", timeout=2.0)


def target_pane(context):
    x = context.ui
    x.mkdir("home/pane")
    x.show(left=x.path("home/pane"))


@app_step("another application offers a file and then does not deliver it")
def us10_7a(context):
    target_pane(context)
    context.drop = {"from": "other", "app": "Mail", "items": [{"promise": "letter.txt", "delivers": False}]}


@app_step("the user drops it in a pane")
def us10_drop(context):
    context.ui.send("drop", onto={"pane": "left"}, **context.drop)


@app_step("Werf says that nothing arrived")
def us10_7b(context):
    context.ui.says("Mail did not deliver the file")


@app_step("no temporary file or folder of Werf is left in the target")
def us10_7c(context):
    x = context.ui
    time.sleep(0.5)
    left = [n for n in os.listdir(x.path("home/pane")) if n not in werf.JUNK]
    assert not left, left


def online_file(context, size, **test):
    x = context.ui
    p = x.write("home/cloud/up.bin", size=size)
    x.mkdir("home/page")
    x.settings(cloud=[{"name": "Cloud", "folder": str(x.path("home/cloud")), "downloadSpeed": test.pop("speed", None),
                       "onlineOnly": [{"path": str(p), "bytes": size}]}], **test)
    x.show(left=x.path("home/cloud"))
    x.select("left", "up.bin")


def drag_out(context):
    """dragOut of 5.9 takes what another application is offered; it is not waited for."""
    x = context.ui
    x.do_id += 1
    import json
    with open(x.path("do.jsonl"), "a") as fh:
        fh.write(json.dumps({"id": str(x.do_id), "do": "dragOut", "into": str(x.path("home/page")),
                             "reports": "copy"}) + "\n")


@app_step("an online only file of 3 MB in a pane, and a web page with an upload field")
def us10_8a(context):
    online_file(context, 3_000_000, speed=1_000_000)


@app_step("the user drags the file onto that field")
def us10_8b(context):
    x = context.ui
    drag_out(context)
    context.busy = False
    end = time.time() + 4
    while time.time() < end and not context.busy:
        context.busy = bool(x.all(text="macOS is downloading"))
        time.sleep(0.1)


@app_step("the web page has the complete file")
def us10_8c(context):
    x = context.ui
    eventually(lambda: x.path("home/page/up.bin").stat().st_size == 3_000_000, "the complete file", 15)
    assert werf.sha(x.path("home/page/up.bin")) == werf.sha(x.path("home/cloud/up.bin"))


@app_step("Werf shows that it is busy while the file is downloaded")
def us10_8d(context):
    assert context.busy, "the text 'macOS is downloading' was not seen during the download"


@app_step("an online only file in a pane, and the Mac has no network")
def us10_9a(context):
    online_file(context, 3000, network="offline")


@app_step("the user drags it to another application")
def us10_9b(context):
    drag_out(context)


@app_step("Werf says that the file could not be downloaded")
def us10_9c(context):
    context.ui.says("could not be downloaded")


@app_step("the file is still online only in its folder")
def us10_9d(context):
    x = context.ui
    assert x.path("home/cloud/up.bin").exists() and x.marked("left", "up.bin")
    assert not x.path("home/page/up.bin").exists()


@app_step("another application offers a file with the name ../../made-up.txt")
def us10_11a(context):
    target_pane(context)
    context.drop = {"from": "other", "app": "Mail",
                    "items": [{"promise": "../../made-up.txt", "content": "hello"}]}


@app_step("the file is in the folder of the pane under the name made-up.txt")
def us10_11b(context):
    x = context.ui
    eventually(lambda: x.path("home/pane/made-up.txt").read_text() == "hello", "the file in the pane")


@app_step("no file is written outside that folder")
def us10_11c(context):
    x = context.ui
    pane = x.path("home/pane")

    def found():
        return list(x.root.rglob("made-up.txt")) + list(x.root.parent.glob("made-up.txt"))

    seen = found()
    assert all(pane in p.parents for p in seen), seen
    # Werf takes the file in through a temporary folder in the pane, and removes it after the file is in place.
    eventually(lambda: found() == [pane / "made-up.txt"] and not list(pane.glob(".werf-*")),
               "only the file itself, and no temporary folder of Werf")


@app_step("a web address without a file")
def us10_13a(context):
    target_pane(context)
    context.drop = {"from": "other", "app": "Safari", "items": [{"url": "https://example.invalid/page"}]}


@app_step("Werf says that it is not a file, and no file is made")
def us10_13b(context):
    x = context.ui
    x.says(T("msg.notAFile"))
    assert not [n for n in os.listdir(x.path("home/pane")) if n not in werf.JUNK]


@app_step("the user copied a file in Werf with Cmd-C")
def us10_15a(context):
    x = context.ui
    x.write("home/src/paste.txt", "p")
    x.mkdir("home/pasteTarget")
    x.show(left=x.path("home/src"))
    beside(context)
    x.select("left", "paste.txt")
    x.key("cmd+c")


@app_step("the user pastes it in a Finder window")
def us10_15b(context):
    x = context.ui
    pid, win = finder_window(context, x.path("home/pasteTarget"))
    macax.focus_app(pid)
    macax.AX.AXUIElementPerformAction(win, "AXRaise")
    time.sleep(0.5)
    macax.key("cmd+v")


@app_step("the file is in both folders")
def us10_15c(context):
    x = context.ui
    eventually(lambda: x.path("home/pasteTarget/paste.txt").read_text() == "p", "the pasted file")
    assert x.path("home/src/paste.txt").exists()


# ================================================================= US-11
@app_step('the question of "Empty" names 4 items, and a fifth item then reaches the Trash')
def us11_8a(context):
    x = context.ui
    for i in range(4):
        x.write(f"{werf.TRASH}/item{i}.txt", "t")
    x.start()
    button = x.get(ident="trash.emptyButton")
    eventually(lambda: macax.enabled(x.get(ident="trash.emptyButton").el), "Empty can be pressed", 10)
    x.press(x.get(ident="trash.emptyButton"))
    said = eventually(lambda: x.texts_of(x.get(ident="dialog")) if x.all(ident="empty.go") else None, "the question")
    assert any("4 items" in t for t in said), f"the question does not name 4 items: {said}"
    x.write(f"{werf.TRASH}/fifth.txt", "5")


@app_step("the user confirms")
def us11_8b(context):
    x = context.ui
    x.press(x.get(ident="empty.go"))


@app_step("the 4 items are gone, and the fifth is still in the Trash")
def us11_8c(context):
    x = context.ui
    eventually(lambda: not any(x.path(f"{werf.TRASH}/item{i}.txt").exists() for i in range(4)), "the 4 are gone", 10)
    time.sleep(0.5)
    assert x.path(f"{werf.TRASH}/fifth.txt").exists(), "the fifth is gone too"


@app_step('the user picks "compare"')
def us24_compare(context):
    x = context.ui
    x.press(eventually(lambda: x.all(prefix="ghost.compare"), "the button Compare at the clash")[0])
