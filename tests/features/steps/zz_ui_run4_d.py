"""Screen steps of run 4, writer D: US-27 (cloud files), US-26 (the Info tab), US-32 (themes)."""
import json
import os
import re
import struct
import subprocess
import time
import zlib

import macax
import ui3
import ui4_d  # noqa: F401  (adds the phase 3 texts)
from ui import T, eventually, fixed
from uisteps import app_step, settings_window

MB = 1_000_000
LIMIT_WAIT = 1.6  # the preview waits 1 s (previewWaitSeconds) before it downloads


# ================================================================ helpers
def real(p):
    return os.path.realpath(str(p))


def cloud(context, files, network=None, **drive):
    """home/Cloud as a cloud drive. files: (name, claimed size when online only else None, content)."""
    x = context.ui
    x.mkdir("home/Cloud", "home/Downloads")
    online = []
    for name, claimed, data in files:
        p = x.write(f"home/Cloud/{name}", data)
        if claimed:
            online.append({"path": real(p), "bytes": claimed})
    for key in ("fails",):
        if key in drive:
            drive[key] = [{"path": real(x.path(f"home/Cloud/{n}")), "action": a} for n, a in drive[key]]
    if "notUploaded" in drive:
        drive["notUploaded"] = [real(x.path(f"home/Cloud/{n}")) for n in drive["notUploaded"]]
    fields = {"cloud": [{"name": "Cloud", "folder": real(x.path("home/Cloud")), "available": True,
                         "onlineOnly": online, **drive}]}
    if network:
        fields["network"] = network
    x.settings(**fields)
    x.show(left=x.path("home/Cloud"), right=x.path("home/Downloads"))


def preview_open(x):
    if not x.state().get("preview", {}).get("area"):
        x.key("cmd+shift+p")
    x.wait_state(lambda s: s.get("preview", {}).get("area"), "the preview area is open")


def downloads(x, name, result=None):
    return [l for l in x.seen("download")
            if l.get("path", "").endswith("/" + name) and (result is None or l.get("result") == result)]


def wait_download(x, name, result="done"):
    eventually(lambda: downloads(x, name, result), f"a download of {name} is {result}")


def preview_texts(x):
    return " | ".join(t for n in x.all(ident="lower:right:preview") for t in x.texts_of(n))


def preview_shows(x, part, timeout=5):
    eventually(lambda: part.lower() in preview_texts(x).lower() or
               (_ for _ in ()).throw(AssertionError(preview_texts(x)[:400])),
               f"the preview shows {part!r}", timeout)


def pick_file(x, name):
    x.click_row("left", name)
    x.wait_selected("left", [name])


def online_mark(x, name):
    assert x.marked("left", name, "onlineOnly"), f"{name} is not marked online only: {x.texts_of(x.row('left', name))}"


def no_download(x, seconds=LIMIT_WAIT):
    time.sleep(seconds)
    assert not x.seen("download"), f"downloads: {x.seen('download')}"


def on_screen(x, part):
    return any(part.lower() in t.lower() for t in x.screen())


def text_on_screen(x, part, timeout=5):
    eventually(lambda: on_screen(x, part) or (_ for _ in ()).throw(AssertionError(x.screen()[-60:])),
               f"Werf says {part!r}", timeout)


WORDS = "cloud words inside\n"


# ================================================================ US-27: preview
def small_online(context):
    cloud(context, [("small.txt", 2 * MB, WORDS)])
    preview_open(context.ui)
    context.file = "small.txt"


@app_step("a file of 2 MB that is only online, and the preview is open")
def c1_given(context):
    small_online(context)
    online_mark(context.ui, "small.txt")


@app_step("the user stays on it for 1 second")
def c1_when(context):
    pick_file(context.ui, context.file)
    time.sleep(1.0)


@app_step("it is downloaded and shown")
def c1_then(context):
    x = context.ui
    wait_download(x, context.file)
    preview_shows(x, "cloud words inside")


@app_step("the same file")
def c2_given(context):
    cloud(context, [("a.txt", None, "a"), ("b.txt", 2 * MB, WORDS), ("c.txt", None, "c")])
    preview_open(context.ui)


@app_step("the user goes past it with the arrow keys within half a second")
def c2_when(context):
    x = context.ui
    pick_file(x, "a.txt")
    x.front()
    macax.key("down")
    time.sleep(0.2)
    macax.key("down")
    x.wait_selected("left", ["c.txt"])


@app_step("it is still online only")
def c2_then(context):
    x = context.ui
    no_download(x, 2.0)
    online_mark(x, "b.txt")


@app_step("a file of 50 MB that is only online")
def c3_given(context):
    cloud(context, [("big.txt", 50 * MB, WORDS)])
    preview_open(context.ui)
    context.file = "big.txt"


@app_step("the preview shows name, size and date and a button to download it; nothing is downloaded before a click")
def c3_then(context):
    x = context.ui
    x.get(ident="lower:right:preview:look.download")
    eventually(lambda: re.search(T("look.download", size="50") .replace(" 50", r" 50([.,]0)?\s*MB"),
                                 preview_texts(x)) or (_ for _ in ()).throw(AssertionError(preview_texts(x)[:400])),
               "the button names the size")
    preview_shows(x, "big.txt")
    preview_shows(x, T("look.isOnline"))
    facts = preview_texts(x)
    assert "Today" in facts or "2026" in facts, f"no date in the preview: {facts}"
    no_download(x)


@app_step("the preview shows that button")
def c4_given(context):
    x = context.ui
    c3_given(context)
    pick_file(x, "big.txt")
    x.get(ident="lower:right:preview:look.download")
    assert not x.seen("download")
    # the shared step "the user clicks it" (run 3) also looks at these two
    context.plan_from, context.plan_to = x.path("home/Cloud/big.txt"), x.path("home/never")


@app_step("the file is downloaded and shown")
def c4_then(context):
    x = context.ui
    wait_download(x, "big.txt")
    preview_shows(x, "cloud words inside")


TEN = [f"f{i:02}.txt" for i in range(10)]


def hundred_mb(context):
    cloud(context, [(n, 10 * MB, WORDS) for n in TEN] +
          [(n, 2 * MB, WORDS) for n in ("g.txt", "h.txt", "i.txt")])
    x = context.ui
    preview_open(x)
    for n, name in enumerate(TEN):
        if n == 0:
            pick_file(x, name)
        else:
            x.key("down")
            x.wait_selected("left", [name])
        wait_download(x, name)
    assert not x.all(ident="lower:right:preview:look.askMore.yes"), "asked before 100 MB were downloaded"


def stay_on(x, name):
    x.key("down")
    x.wait_selected("left", [name])


@app_step("100 MB was downloaded for previews in one folder")
def c5_given(context):
    hundred_mb(context)


@app_step("the user stays on the next small file")
def c5_when(context):
    stay_on(context.ui, "g.txt")
    time.sleep(1.2)


@app_step("Werf asks once if it may go on; after a no it downloads nothing more for previews in that folder")
def c5_then(context):
    x = context.ui
    x.get(ident="lower:right:preview:look.askMore.yes")
    preview_shows(x, fixed("look.askMore"))
    assert not downloads(x, "g.txt"), "downloaded without the answer"
    x.press(x.get(ident="lower:right:preview:look.askMore.no"))
    x.gone(ident="lower:right:preview:look.askMore.yes")
    for name in ("h.txt", "i.txt"):
        stay_on(x, name)
        time.sleep(LIMIT_WAIT)
        assert not x.all(ident="lower:right:preview:look.askMore.yes"), f"asked again at {name}"
        assert not downloads(x, name) and not downloads(x, "g.txt"), x.seen("download")[-3:]
    online_mark(x, "h.txt")


@app_step("the user said yes to that question")
def c6_given(context):
    x = context.ui
    hundred_mb(context)
    stay_on(x, "g.txt")
    x.press(x.get(ident="lower:right:preview:look.askMore.yes"))
    wait_download(x, "g.txt")


@app_step("the user goes on in the same folder until Werf is closed")
def c6_when(context):
    x = context.ui
    context.asked = []
    for name in ("h.txt", "i.txt"):
        stay_on(x, name)
        eventually(lambda: downloads(x, name, "done") or x.all(ident="lower:right:preview:look.askMore.yes"),
                   f"{name} is downloaded or a question comes")
        context.asked += [name] if x.all(ident="lower:right:preview:look.askMore.yes") else []
    x.quit()


@app_step("small files are downloaded, and the question does not come again")
def c6_then(context):
    x = context.ui
    assert not context.asked, f"asked again at {context.asked}"
    for name in ("h.txt", "i.txt"):
        assert downloads(x, name, "done"), f"{name} was not downloaded"


@app_step("it shows an icon for each, and all photos are still online only")
def c7_then(context):
    x = context.ui

    def strip():
        s = x.state()["preview"].get("filmstrip")
        return s if s and s.get("names") else None
    got = eventually(strip, "the filmstrip is shown")
    time.sleep(LIMIT_WAIT)
    got = strip()
    entry = x.test["cloud"][0]
    online = {os.path.basename(f["path"]) for f in entry["onlineOnly"]}
    drawn = dict(zip(got["names"], got["drawn"]))
    assert online and online <= set(drawn), f"online {online}, strip {got}"
    assert all(drawn[n] == "icon" for n in online), f"not an icon: {drawn}"
    assert not [l for l in x.seen("download") if os.path.basename(l.get("path", "")) in online], x.seen("download")
    x.press(x.get(ident="left:view:list"))  # the list shows the mark of each
    x.wait_state(lambda s: s["panes"]["left"]["view"] == "list", "the list view")
    for n in online:
        online_mark(x, n)


@app_step("the limit of 10 MB in the settings is changed to 1 MB")
def c8_given(context):
    x = context.ui
    cloud(context, [("two.txt", 2 * MB, WORDS)])
    preview_open(x)
    settings_window(x, "set.tab.lists")
    field = x.get(ident="settings:previewLimitMB")
    assert any(t.startswith("10") for t in x.texts_of(field)), f"the limit is not 10: {x.texts_of(field)}"
    x.click(field)
    x.key("cmd+a")
    x.type("1")
    x.key("tab")
    time.sleep(0.5)
    x.key("cmd+w")
    eventually(lambda: not x.all(ident="settings:previewLimitMB"), "the settings are closed")


@app_step("the user selects a file of 2 MB that is only online")
def c8_when(context):
    pick_file(context.ui, "two.txt")


@app_step("the button is there, and nothing is downloaded")
def c8_then(context):
    x = context.ui
    x.get(ident="lower:right:preview:look.download")
    no_download(x)
    online_mark(x, "two.txt")


# ================================================================ US-27: keep and remove
@app_step("a file on a drive that offers it is only online")
def c9_given(context):
    cloud(context, [("doc.txt", 2 * MB, WORDS)])
    online_mark(context.ui, "doc.txt")
    context.file = "doc.txt"


@app_step('the user picks "Keep Offline"')
def c9_when(context):
    x = context.ui
    names = getattr(context, "names", None)
    if names:
        x.right_click(x.row("left", names[0]), fx=0.1)
        item = x.get(ident="context:cmd.keepOffline")
        assert macax.enabled(item.el), "Keep Offline is grey for the selection"
        macax.AX.AXUIElementPerformAction(item.el, "AXPress")
        time.sleep(0.4)
    else:
        x.row_menu("left", context.file, "cmd.keepOffline")


@app_step("the file is downloaded, and its mark says that it stays on this Mac")
def c9_then(context):
    x = context.ui
    wait_download(x, "doc.txt")

    def check():
        row = x.row("left", "doc.txt")
        parts = [n for n in macax.nodes(row.el) if n.ident == "kept"]
        assert parts, x.texts_of(row)
        assert any(T("item.kept.aria") in t for n in parts for t in x.texts_of(n)), [n.names for n in parts]
        assert not x.marked("left", "doc.txt"), "still marked online only"
        return True
    eventually(check, "the mark stays on this Mac")


@app_step("a file on a drive that offers it is on this Mac and is completely in the cloud")
def c10_given(context):
    cloud(context, [("doc.txt", None, WORDS)])
    assert not context.ui.marked("left", "doc.txt")
    context.file = "doc.txt"


@app_step('the user picks "Remove Download"')
def c10_when(context):
    context.ui.row_menu("left", context.file, "cmd.removeDownload")


@app_step("the file is only online, and its name stays in the list")
def c10_then(context):
    x = context.ui
    eventually(lambda: x.seen("removedDownload"), "the download is removed")
    eventually(lambda: x.marked("left", "doc.txt"), "doc.txt is marked online only")
    assert "doc.txt" in x.rows("left")


@app_step("a file on a drive that does not offer the action")
def c11_given(context):
    cloud(context, [("doc.txt", 2 * MB, WORDS), ("here.txt", None, WORDS)], offers=[])
    context.file = "here.txt"


def open_menu(context):
    x = context.ui
    x.click_row("left", context.file)
    x.right_click(x.row("left", context.file), fx=0.1)
    x.get(ident="context:cmd.getInfo")


@app_step("the user opens the right-click menu")
def c11_when(context):
    open_menu(context)


def grey_with_reason(x, command, reason):
    item = x.get(ident=f"context:{command}")
    assert not macax.enabled(item.el), f"{command} is not grey"
    # the reason: in the line itself, its help, or a grey line of the same menu
    own = [t for t in x.texts_of(item)]
    menu = [t for t in x.screen() if reason in t]
    assert any(reason in t for t in own) or menu, \
        f"no reason {reason!r}: the grey item says {own}, AXHelp {macax.attr(item.el, 'AXHelp')!r}, no other line has it"


@app_step("the action is grey and says why")
def c11_then(context):
    x = context.ui
    reason = T("cloud.why.drive", drive="Cloud")
    grey_with_reason(x, "cmd.removeDownload", reason)
    x.key("escape")


@app_step("a file that has changes which are not in the cloud yet")
def c14_given(context):
    cloud(context, [("doc.txt", None, WORDS)], notUploaded=["doc.txt"])
    context.file = "doc.txt"


@app_step('"Remove Download" is grey and says that the file is not completely in the cloud yet, and the file is '
          'unchanged')
def c14_then(context):
    x = context.ui
    grey_with_reason(x, "cmd.removeDownload", T("cloud.why.notUploaded"))
    x.key("escape")
    assert x.path("home/Cloud/doc.txt").read_text() == WORDS
    assert not x.seen("removedDownload") and not x.marked("left", "doc.txt")


@app_step("a download for the preview fails")
def c12_given(context):
    cloud(context, [("bad.txt", 2 * MB, WORDS)], fails=[("bad.txt", "download")])
    preview_open(context.ui)
    pick_file(context.ui, "bad.txt")
    context.file = "bad.txt"


@app_step("it says so with the reason, and the file is still online only")
def c12_then(context):
    x = context.ui
    wait_download(x, "bad.txt", "failed")
    preview_shows(x, fixed("look.downloadFailed"))
    said = preview_texts(x)
    line = [t for t in said.split(" | ") if fixed("look.downloadFailed") in t][0]
    head, tail = T("look.downloadFailed", reason="\0").split("\0")
    assert line[len(head):].split(tail.strip(" ."))[0].strip(" ."), f"no reason in {line!r}"
    online_mark(x, "bad.txt")


@app_step("there is no network")
def c13_given(context):
    cloud(context, [("doc.txt", 2 * MB, WORDS), ("next.txt", None, "the next file\n")], network="offline")
    preview_open(context.ui)
    context.file = "doc.txt"


@app_step("a message says why it did not work, and the file is still online only")
def c13_then(context):
    x = context.ui
    def message():  # outside the preview, which may say "network" by itself
        said = [t for n in x.all(ident="dialog") + x.all(ident="message") + x.all(prefix="notice:")
                for t in x.texts_of(n)]
        assert any("doc.txt" in t for t in said) and any("network" in t.lower() for t in said), said
        return True
    eventually(message, "a message names doc.txt and the reason", 8)
    online_mark(x, "doc.txt")
    assert not downloads(x, "doc.txt", "done")


@app_step("three files are selected, and the action works for two of them")
def c15_given(context):
    names = ["one.txt", "two.txt", "three.txt"]
    cloud(context, [(n, 2 * MB, WORDS) for n in names], fails=[("three.txt", "download")])
    context.ui.select("left", *names)
    context.names = names


@app_step("two are done, and the third is named with the reason")
def c15_then(context):
    x = context.ui
    wait_download(x, "one.txt")
    wait_download(x, "two.txt")

    def check():
        said = [t for n in x.all(ident="dialog") + x.all(ident="message") + x.all(prefix="notice:")
                for t in x.texts_of(n)]
        assert any("three.txt" in t for t in said), f"said: {said}; screen: {x.screen()[-30:]}"
        assert not any("one.txt" in t for t in said), said
        return said
    said = eventually(check, "three.txt is named")
    head = T("cloud.partFailed", n=2, m=1)
    assert any(head.rstrip(":") in t for t in said), f"not {head!r}: {said}"
    # something beyond the name and the buttons: the reason
    assert any(len(t) > len("three.txt") + 8 for t in said), f"no reason: {said}"
    online_mark(x, "three.txt")
    eventually(lambda: not x.marked("left", "one.txt") and not x.marked("left", "two.txt"), "two are on this Mac")


@app_step("the user selects a small file that is only online")
def c16_when(context):
    pick_file(context.ui, "doc.txt")


@app_step("the preview says that it cannot be downloaded now, and browsing goes on without waiting")
def c16_then(context):
    x = context.ui
    preview_shows(x, T("look.noNetwork"))
    x.key("down")
    x.wait_selected("left", ["next.txt"], timeout=2)
    preview_shows(x, "the next file", timeout=2)
    assert not downloads(x, "doc.txt", "done")


# ================================================================ US-26: the Info tab
FIELDS = ("created", "changed", "kind", "path", "tags", "rights")


def info_value(x, field, timeout=5):
    node = x.get(ident=f"info.value:{field}", timeout=timeout)
    return " ".join(dict.fromkeys(x.texts_of(node)))


def has_size(text, mb):
    """"7 MB", also written with a decimal (7,0 MB) as the list does."""
    return re.search(rf"(?<![\d.,]){mb}([.,]0)?\s*MB", text) is not None


def info_is(x, path, timeout=5):
    want = real(path)
    x.wait_state(lambda s: (s.get("info") or {}).get("path") and real(s["info"]["path"]) == want,
                 f"the Info tab is about {want}", timeout)


def info_texts(x):
    return [t for n in x.all(ident="info") for t in x.texts_of(n)]


def info_open(x, name):
    """The Info tab in view, on a file of the left pane (Cmd-I)."""
    pick_file(x, name)
    x.key("cmd+i")
    x.get(ident="info.value:size")


def docs(context, *files):
    x = context.ui
    x.mkdir("home/Documents", "home/Downloads")
    for name, size in files:
        x.write(f"home/Documents/{name}", size=size)
    x.show(left=x.path("home/Documents"), right=x.path("home/Downloads"))


@app_step("the Info tab is in view")
def i1_given(context):
    docs(context, ("a.txt", 100), ("b.txt", 4321))
    info_open(context.ui, "a.txt")


@app_step("the user selects a file")
def i1_when(context):
    x = context.ui
    pick_file(x, "b.txt")
    info_is(x, x.path("home/Documents/b.txt"))


@app_step("the size stands at the top, then the dates, kind, path, tags and permissions of that file")
def i1_then(context):
    x = context.ui
    eventually(lambda: "4" in info_value(x, "size"), "the size of b.txt")
    top = x.frame(x.get(ident="info.value:size"))[1]
    for field in FIELDS:
        node = x.get(ident=f"info.value:{field}")
        assert x.frame(node)[1] > top, f"{field} does not stand below the size"
    for field in ("created", "changed", "kind", "path", "rights"):
        assert info_value(x, field), f"{field} is empty"
    assert "b.txt" in info_value(x, "path"), info_value(x, "path")
    assert T("info.rights.write") in info_value(x, "rights"), info_value(x, "rights")
    ys = [x.frame(x.get(ident=f"info.value:{f}"))[1] for f in FIELDS]
    assert ys == sorted(ys), f"order of {FIELDS}: {ys}"


CAMERA = {"kMDItemAcquisitionModel": "Seacam X100", "kMDItemAcquisitionMake": "Seacam",
          "kMDItemPixelWidth": 4032, "kMDItemPixelHeight": 3024}


@app_step("the Info tab shows a photo from a camera")
def i2_given(context):
    x = context.ui
    x.mkdir("home/Documents")
    p = x.write("home/Documents/photo.jpg", size=3000)
    x.settings(metadata={real(p): CAMERA})
    docs(context)
    info_open(x, "photo.jpg")


@app_step('the user opens "All metadata"')
def i2_when(context):
    x = context.ui
    if not x.all(ident="info.meta"):  # US-26 AC12: nothing open yet
        info_open(x, context.file)
    x.press(x.get(ident="info.meta"))
    time.sleep(0.7)


@app_step("the camera and the size in pixels are among the values")
def i2_then(context):
    x = context.ui

    def check():
        said = " | ".join(info_texts(x))
        plain = said.replace(",", "").replace(".", "").replace(" ", "")
        assert "Seacam X100" in said and "4032" in plain and "3024" in plain, said
        return True
    eventually(check, "camera and pixels")


@app_step("the Info tab shows a file")
def i3_given(context):
    docs(context, ("a.txt", 1234))
    info_open(context.ui, "a.txt")


@app_step("the user copies one of the values")
def i3_when(context):
    x = context.ui
    subprocess.run(["pbcopy"], input=b"before", check=True)
    context.value = x.path("home/Documents/a.txt")
    value = x.get(ident="info.value:path")
    x.front()
    macax.post_mouse(macax.Quartz.kCGEventMouseMoved, x.point(value))
    time.sleep(0.5)
    x.press(x.get(ident="info.copy:path"))


@app_step("exactly that value is on the clipboard")
def i3_then(context):
    x = context.ui
    shown = info_value(x, "path")

    def check():
        got = subprocess.run(["pbpaste"], capture_output=True, text=True, env={**os.environ,
                             "LANG": "en_US.UTF-8"}).stdout
        assert got == shown or real(got) == real(context.value), f"clipboard {got!r}, shown {shown!r}"
        assert got != "before" and got == got.strip()
        return True
    eventually(check, "the clipboard")


@app_step("three files of 1, 2 and 3 MB are selected")
def i4_given(context):
    docs(context, ("one.bin", 1 * MB), ("two.bin", 2 * MB), ("three.bin", 3 * MB))
    x = context.ui
    info_open(x, "one.bin")
    x.click_row("left", "two.bin", mods=("cmd",))
    x.click_row("left", "three.bin", mods=("cmd",))
    x.wait_selected("left", ["one.bin", "two.bin", "three.bin"])


@app_step("the user looks at the Info tab")
def i4_when(context):
    x = context.ui
    if "US-26" in context.scenario.feature.tags and "AC_US-26_AC5" in context.scenario.effective_tags:
        x.key("cmd+i")
    eventually(lambda: x.all(ident="info"), "the Info tab is in view")


@app_step("it says 3 items and a total of 6 MB")
def i4_then(context):
    x = context.ui
    want = re.escape(T("info.several", n=3, size="\0")).replace("\\\0", r"6([.,]0)?\s*MB").replace("\0", r"6([.,]0)?\s*MB")
    eventually(lambda: any(re.search(want, t) for t in info_texts(x)) or
               (_ for _ in ()).throw(AssertionError(info_texts(x))), f"Info says {want!r}")


@app_step("a folder with subfolders is selected")
def i5_given(context):
    x = context.ui
    x.write("home/Documents/Box/one/a.bin", size=2 * MB)
    x.write("home/Documents/Box/two/deep/b.bin", size=3 * MB)
    x.settings(holdCounting=[real(x.path("home/Documents/Box"))])
    docs(context)
    pick_file(x, "Box")


@app_step("the size of all its contents appears when it is counted, with a mark until then")
def i5_then(context):
    x = context.ui
    mark = T("item.counting")
    eventually(lambda: mark in info_value(x, "size") or
               (_ for _ in ()).throw(AssertionError(info_value(x, "size"))), "the mark while it is counted")
    x.settings(holdCounting=[])
    eventually(lambda: has_size(info_value(x, "size"), 5) and mark not in info_value(x, "size") or
               (_ for _ in ()).throw(AssertionError(info_value(x, "size"))), "the size of all contents")


def info_in_front(x, path):
    def check():
        for h in range(2):
            t = ui3.front_tab(x, h)
            if t and t.get("kind") == "info":
                return t
        raise AssertionError(ui3.lower(x))
    eventually(check, "an Info tab in front")
    info_is(x, path)
    eventually(lambda: path.name in info_value(x, "path"), f"Info shows {path.name}")


@app_step("the lower area is hidden")
def i6_given(context):
    docs(context, ("a.txt", 100))
    assert not ui3.lower_shown(context.ui)


@app_step('the user picks "Get Info" on a file with the right mouse button')
def i6_when(context):
    context.ui.row_menu("left", "a.txt", "cmd.getInfo")


@app_step("the lower area opens with the Info tab in front, for that file")
def i6_then(context):
    x = context.ui
    eventually(lambda: ui3.lower_shown(x), "the lower area is shown")
    info_in_front(x, x.path("home/Documents/a.txt"))


@app_step("a file is selected")
def i7_given(context):
    docs(context, ("a.txt", 100))
    pick_file(context.ui, "a.txt")


@app_step("the user presses Cmd-I")
def i7_when(context):
    context.ui.key("cmd+i")


@app_step("the Info tab shows that file")
def i7_then(context):
    x = context.ui
    info_in_front(x, x.path("home/Documents/a.txt"))


@app_step("the lower area has one half, with a terminal, and no Info tab")
def i8_given(context):
    docs(context, ("a.txt", 100))
    x = context.ui
    ui3.open_lower(x)
    eventually(lambda: ui3.tab_count(x, "terminal") >= 1, "a terminal tab", 10)
    if len(ui3.halves(x)) > 1:
        x.press(x.get(ident="lower:right:cmd.closeHalf"))
    eventually(lambda: len(ui3.halves(x)) == 1, "one half")
    for _ in range(3):  # closing a half may move its tabs over
        kinds = [t.get("kind") for t in ui3.tabs(x, 0)]
        if "info" not in kinds:
            break
        x.press(x.get(ident=f"lower:left:tab:{kinds.index('info') + 1}:close"))
        time.sleep(0.5)
    assert not ui3.tab_count(x, "info"), ui3.lower(x)


@app_step('the user picks "Get Info" on a file')
def i8_when(context):
    context.ui.row_menu("left", "a.txt", "cmd.getInfo")


@app_step("an Info tab for that file stands in front in that half, and the terminal is still there")
def i8_then(context):
    x = context.ui
    info_in_front(x, x.path("home/Documents/a.txt"))
    assert len(ui3.halves(x)) == 1, f"halves: {ui3.lower(x)}"
    assert ui3.front_tab(x, 0).get("kind") == "info"
    assert ui3.tab_count(x, "terminal") == 1, ui3.lower(x)


@app_step("nothing is selected")
def i9_given(context):
    docs(context, ("a.txt", 100))
    assert not context.ui.pane("left").get("selected")


@app_step('the user picks "Get Info" on the empty space of a folder')
def i9_when(context):
    x = context.ui
    x.pick(x.get(ident="left:list"), command="cmd.getInfo", fx=0.5)


@app_step("the Info tab shows the folder itself")
def i9_then(context):
    x = context.ui
    info_in_front(x, x.path("home/Documents"))


ADDRESS = "https://example.org/files/report.pdf"


@app_step("a downloaded file")
def i10_given(context):
    x = context.ui
    x.mkdir("home/Documents")
    p = x.write("home/Documents/report.pdf", size=2000)
    plist = subprocess.run(["plutil", "-convert", "binary1", "-o", "-", "-"], check=True, capture_output=True,
                           input=json.dumps([ADDRESS]).encode()).stdout
    subprocess.run(["xattr", "-wx", "com.apple.metadata:kMDItemWhereFroms", plist.hex(), str(p)], check=True)
    x.settings(metadata={real(p): {"kMDItemWhereFroms": [ADDRESS]}})
    docs(context)
    context.file = "report.pdf"


@app_step("the address it came from is there")
def i10_then(context):
    x = context.ui
    eventually(lambda: any(ADDRESS in t for t in info_texts(x)) or
               (_ for _ in ()).throw(AssertionError(info_texts(x))), "the address")


@app_step("a file that is only online")
def i11_given(context):
    x = context.ui
    cloud(context, [("near.txt", None, "x"), ("far.bin", 7 * MB, "small on disk")])
    info_open(x, "near.txt")


@app_step("the user selects it with the Info tab in view")
def i11_when(context):
    x = context.ui
    pick_file(x, "far.bin")
    info_is(x, x.path("home/Cloud/far.bin"))


@app_step("its name, full size and dates are there")
def i11_then(context):
    x = context.ui
    eventually(lambda: has_size(info_value(x, "size"), 7) or
               (_ for _ in ()).throw(AssertionError(info_value(x, "size"))), "the full size")
    assert any("far.bin" in t for t in info_texts(x)), info_texts(x)
    assert info_value(x, "created") and info_value(x, "changed")
    time.sleep(LIMIT_WAIT)
    assert not x.seen("download"), x.seen("download")


@app_step("a file on a disk without a Spotlight index")
def i12_given(context):
    x = context.ui
    x.disk("usb", indexed=False)
    x.write("usb/plain.txt", size=2345)
    x.show(left=x.path("usb"))
    context.file = "plain.txt"


@app_step("it says that this disk has no index, and the first part is complete")
def i12_then(context):
    x = context.ui
    want = T("info.noIndex")
    eventually(lambda: any(want in t for t in info_texts(x)) or
               (_ for _ in ()).throw(AssertionError(info_texts(x))), "no index")
    for field in ("size", "created", "changed", "kind", "path", "rights"):
        assert info_value(x, field), f"{field} is empty"


@app_step("another program changes the size of that file")
def i13_when(context):
    x = context.ui
    assert "7 KB" not in info_value(x, "size").replace("kB", "KB")
    with open(x.path("home/Documents/a.txt"), "ab") as fh:
        fh.write(b"x" * (7000 - 1234))


@app_step("the new size is shown within 2 seconds")
def i13_then(context):
    x = context.ui
    eventually(lambda: "7 kb" in info_value(x, "size").lower() or
               (_ for _ in ()).throw(AssertionError(info_value(x, "size"))), "the new size", 2)


# ================================================================ US-32: themes
ACCENT_BLUE, ACCENT_RED = "#0A63D8", "#D0021B"


def theme(x):
    return x.state()["theme"]


def wait_theme(x, check, what, timeout=5):
    def go():
        t = theme(x)
        if check(t):
            return t
        raise AssertionError(t)
    return eventually(go, what, timeout, 0.2)


def token(t, name):
    return t["tokens"].get(name, "").upper()[:7]


def look_tab(x):
    if not x.all(prefix="settings:theme:"):
        settings_window(x, "set.tab.look")
    x.get(ident="settings:theme:harbour")


def close_settings(x):
    if x.all(prefix="settings:theme:"):
        x.key("cmd+w")
        eventually(lambda: not x.all(prefix="settings:theme:"), "the settings are closed")


def pick_theme(x, name):
    look_tab(x)
    x.press(x.get(ident=f"settings:theme:{name}"))
    wait_theme(x, lambda t: t["name"] == name, f"the theme is {name}")


def some_files(context):
    docs(context, ("a.txt", 100), ("b.txt", 200))


@app_step("the theme is Harbour")
def t1_then(context):
    x = context.ui
    if "AC_US-32_AC1" in context.scenario.effective_tags:
        wait_theme(x, lambda t: t["name"] == "harbour", "the theme is Harbour")
    else:  # Given (AC4)
        x.settings(appearance={"dark": True, "accent": ACCENT_BLUE})
        some_files(context)
        context.theme = wait_theme(x, lambda t: t["name"] == "harbour", "the theme is Harbour")


def places_of(x):
    """Where the main parts of the main window stand."""
    out = {}
    for ident in ("sidebar", "left:list", "right:list", "places", "toolbar:tool.secondPane", "divider", "status"):
        n = x.all(ident=ident)
        if n:
            out[ident] = tuple(round(v) for v in x.frame(n[0]))
    return out


@app_step("the user picks Night shift, and then Drydock")
def t2_when(context):
    x = context.ui
    before = places_of(x)
    pick_theme(x, "night")
    night = wait_theme(x, lambda t: token(t, "window") == "#131315", "the colours of Night Shift", 2)
    mid = places_of(x)
    pick_theme(x, "drydock")
    dry = wait_theme(x, lambda t: token(t, "window") == "#FFFDF9", "the colours of Drydock", 2)
    context.themes = (before, night, mid, dry, places_of(x))


@app_step("the window changes at once, dark and then light, and nothing changes place")
def t2_then(context):
    before, night, mid, dry, after = context.themes
    assert night["dark"] is True and dry["dark"] is False, (night["dark"], dry["dark"])
    assert before and before == mid == after, f"moved: {before} / {mid} / {after}"


@app_step("the theme is System")
def t3_given(context):
    x = context.ui
    x.settings(appearance={"dark": True, "accent": ACCENT_BLUE})
    some_files(context)
    pick_theme(x, "system")
    close_settings(x)
    context.theme = wait_theme(x, lambda t: t["dark"] and token(t, "window") == "#1F2023", "System, dark")


@app_step("the Mac goes from dark to light, and gets another accent colour")
def t3_when(context):
    context.ui.settings(appearance={"dark": False, "accent": ACCENT_RED})


@app_step("Werf follows both within 2 seconds")
def t3_then(context):
    x = context.ui
    was = context.theme
    wait_theme(x, lambda t: not t["dark"] and token(t, "window") == "#FFFFFF"
               and token(t, "accent") != token(was, "accent"), "light, and the new accent", 2)


@app_step("the Mac goes from dark to light")
def t4_when(context):
    context.ui.settings(appearance={"dark": False, "accent": ACCENT_BLUE})


@app_step("Werf stays as it is")
def t4_then(context):
    x = context.ui
    time.sleep(2)
    now = theme(x)
    was = context.theme
    assert (now["name"], now["dark"], now["tokens"]) == (was["name"], was["dark"], was["tokens"]), (was, now)


THEMES = ("harbour", "system", "night", "drydock")


@app_step("each of the four themes, with one pane dimmed")
def t5_given(context):
    x = context.ui
    x.settings(appearance={"dark": False, "accent": ACCENT_BLUE})
    some_files(context)
    x.write("home/Downloads/c.txt", size=300)
    x.wait_state(lambda s: s["panes"]["right"]["strength"] <= 100 and s["panes"]["right"]["shown"], "two panes")


@app_step("the contrast of all text is measured")
def t5_when(context):
    x = context.ui
    context.measured = {}
    for name in THEMES:
        pick_theme(x, name)
        close_settings(x)
        pick_file(x, "a.txt")
        time.sleep(0.7)
        panes = x.state()["panes"]
        context.measured[name] = (theme(x)["contrast"], panes["right"]["strength"])


@app_step("it is at least 4.5 to 1")
def t5_then(context):
    low = {n: c for n, (c, _) in context.measured.items() if not c or c < 4.5}
    assert not low, f"contrast and dimming per theme: {context.measured}"
    bright = {n: s for n, (_, s) in context.measured.items() if s >= 100}
    assert not bright, f"no pane was dimmed: {context.measured}"


# ---------------------------------------------------------------- own picture
def png(path, width, height, pixel):
    rows = b"".join(b"\0" + b"".join(pixel(i, j) for i in range(width)) for j in range(height))

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b""))
    return path


def busy_photo(x, name="busy.png"):
    """Light and very busy: white with a tight pattern of dark and coloured dots."""
    colours = [b"\xff\xff\xff", b"\xff\xff\xff", b"\xf0\xf0\xf0", b"\x00\x00\x00", b"\xff\xff\x40"]
    return png(x.path(f"home/Pictures/{name}"), 600, 900,
               lambda i, j: colours[(i // 6 + 2 * (j // 6)) % len(colours)])


def huge_photo(x):
    """A BMP of 200 MB, 8200 by 8200 points."""
    side = 8200
    row = (b"\x80\xa0\xc0" * side)
    row += b"\0" * (-len(row) % 4)
    size = 54 + len(row) * side
    p = x.path("home/Pictures/huge.bmp")
    p.parent.mkdir(parents=True, exist_ok=True)
    with open(p, "wb") as fh:
        fh.write(b"BM" + struct.pack("<IHHI", size, 0, 0, 54))
        fh.write(struct.pack("<IiiHHIIiiII", 40, side, side, 1, 24, 0, len(row) * side, 2835, 2835, 0, 0))
        for _ in range(side):
            fh.write(row)
    return p


def choose_picture(x, path):
    """Settings, Look, Choose…, and the file in the panel of macOS (Cmd-Shift-G)."""
    look_tab(x)
    x.press(x.get(ident="set.picture.choose"))
    time.sleep(1.5)
    x.key("cmd+shift+g")
    time.sleep(0.8)
    x.type(real(path))
    time.sleep(0.8)
    x.key("return")
    time.sleep(0.8)
    x.key("return")
    time.sleep(1.0)


def pictures(x):
    top = x.path("config/pictures")
    return sorted(p for p in top.rglob("*") if p.is_file() and not p.name.startswith(".")) if top.exists() else []


def set_picture(x, path):
    choose_picture(x, path)
    wait_theme(x, lambda t: t["ownPicture"], "an own picture is set")


@app_step("a light and very busy photo")
def t6_given(context):
    x = context.ui
    some_files(context)
    context.photo = busy_photo(x)


@app_step("the user sets it as the picture of the sidebar")
def t6_when(context):
    x = context.ui
    set_picture(x, context.photo)
    close_settings(x)
    time.sleep(1)


@app_step("it stands behind the sidebar, and the names have a contrast of at least 4.5 to 1")
def t6_then(context):
    x = context.ui
    t = theme(x)
    assert t["ownPicture"] and pictures(x), (t, pictures(x))
    assert t["contrast"] >= 4.5, t["contrast"]


@app_step("an own picture and a theme are chosen")
def t7_given(context):
    x = context.ui
    some_files(context)
    context.photo = busy_photo(x)
    pick_theme(x, "night")
    set_picture(x, context.photo)
    close_settings(x)


@app_step("the user quits Werf, moves the original photo away and opens Werf again")
def t7_when(context):
    x = context.ui
    time.sleep(1)
    x.quit()
    os.rename(context.photo, x.path("home/Documents/moved-away.png"))
    x.start()


@app_step("the picture and the theme are there")
def t7_then(context):
    x = context.ui
    wait_theme(x, lambda t: t["ownPicture"] and t["name"] == "night", "own picture and Night Shift")
    assert pictures(x), "no kept copy of the picture"


@app_step("an own picture is set")
def t8_given(context):
    x = context.ui
    some_files(context)
    set_picture(x, busy_photo(x))


@app_step("the user takes it away")
def t8_when(context):
    x = context.ui
    look_tab(x)
    x.press(x.get(ident="set.picture.remove"))


@app_step("the picture of the theme is back")
def t8_then(context):
    x = context.ui
    wait_theme(x, lambda t: not t["ownPicture"] and t["name"] == "harbour", "no own picture")


@app_step("a terminal with text, and a Claude tab")
def t9_given(context):
    from standin import StandIn
    x = context.ui
    some_files(context)
    context.si = si = StandIn(x)
    si.setup(name="boat-shed")
    ui3.open_lower(x)
    eventually(lambda: ui3.tab_count(x, "terminal") >= 1, "a terminal tab", 10)
    ui3.wait_prompt(x)
    ui3.type_in(x, "echo harbour-words", enter=True)
    ui3.wait_screen(x, "harbour-words", "the words in the terminal")
    ui3.new_claude(x)
    si.attach()


@app_step("the user picks Drydock")
def t9_when(context):
    x = context.ui
    pick_theme(x, "drydock")
    close_settings(x)


def ratio(a, b):
    def lum(h):
        c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
        c = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c]
        return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
    hi, lo = sorted((lum(a), lum(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


@app_step("the text in both can be read, with the colours of the theme")
def t9_then(context):
    x = context.ui
    t = wait_theme(x, lambda t: token(t, "window") == "#FFFDF9" and token(t, "text") == "#23201B", "Drydock")
    assert ratio(token(t, "window"), token(t, "text")) >= 4.5
    for name in ("red", "green", "yellow", "blue", "magenta", "cyan"):
        colour = token(t, f"terminal.{name}")
        assert colour and ratio(colour, token(t, "window")) >= 4.5, f"terminal.{name}: {colour!r}"
    screens = {tab.get("kind"): "\n".join(tab.get("screen") or []) for _, tab in ui3.all_tabs(x)}
    assert "harbour-words" in screens.get("terminal", ""), screens
    assert screens.get("claude", "").strip(), f"the Claude tab shows no text: {screens}"


@app_step("a file that is not a picture, or a photo of 200 MB")
def t10_given(context):
    x = context.ui
    some_files(context)
    context.wrong = x.write("home/Pictures/letter.png", "this is not a picture\n" * 50)
    context.huge = huge_photo(x)


@app_step("the user picks it as the picture of the sidebar")
def t10_when(context):
    x = context.ui
    choose_picture(x, context.wrong)
    want = T("set.picture.wrong", name="letter.png")
    text_on_screen(x, want)
    assert not theme(x)["ownPicture"] and not pictures(x), pictures(x)
    set_picture(x, context.huge)


@app_step("the first is refused with the reason, the second is made smaller")
def t10_then(context):
    x = context.ui

    def check():
        kept = pictures(x)
        assert kept, "no copy of the picture"
        out = subprocess.run(["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(kept[-1])],
                             capture_output=True, text=True).stdout.split()
        width = int(out[out.index("pixelWidth:") + 1])
        assert width <= 2000 and kept[-1].stat().st_size < 30 * MB, (width, kept[-1].stat().st_size)
        return True
    eventually(check, "the picture is made smaller", 10)
    x.alive()


# ================================================================ steps shared with other writers
def _for_us27(text, mine):
    """A step of another step file that US-27 also uses, with its own files: in US-27 mine runs instead.
    This file loads after the writers of US-24 (a) and US-29 (b)."""
    from behave.step_registry import registry
    from uisteps import APP
    other = APP[text]

    def both(context):
        if "US-27" in context.scenario.feature.tags:
            return mine(context)
        return other(context)
    for matchers in registry.steps.values():
        for m in matchers:
            if m.func is other:
                m.func = both
    APP[text] = both


def _c3_when(context):
    pick_file(context.ui, context.file)


def _c7_when(context):
    """The strip needs a selected picture: a local one, so that the online ones are all left alone."""
    x = context.ui
    online = x.test["cloud"][0]["onlineOnly"]
    for f in online:
        f["path"] = real(f["path"])
    x.write("home/Cloud/local.png", png(x.path("home/Cloud/local.png"), 64, 64,
                                        lambda i, j: b"\x20\x80\xc0").read_bytes())
    x.settings(cloud=x.test["cloud"])
    x.show(left=x.path("home/Cloud"))
    preview_open(x)
    if x.pane("left")["view"] == "list":
        pick_file(x, "local.png")
    else:
        x.click(x.get(ident="left:item:local.png"))
        x.wait_selected("left", ["local.png"])


_for_us27("the user selects it", _c3_when)
_for_us27("the filmstrip is in view", _c7_when)
