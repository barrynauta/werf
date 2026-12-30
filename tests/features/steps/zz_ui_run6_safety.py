"""App steps of run 6: US-44 (only a real session gets in) and US-45 (a strange file stays a file)."""
import ctypes
import json
import os
import plistlib
import re
import shutil
import subprocess
import time
import unicodedata
import zipfile
from pathlib import Path

import macax
import ui3
import ui6 as U
import werf
from standin import StandIn
from ui import T, eventually, fixed
from uisteps import app_step, run6_step

A, B = "home/work/A", "home/work/B"


def standin(context, **setup):
    if getattr(context, "si", None) is None:
        context.si = StandIn(context.ui)
        context.si.setup(name="boat-shed", **setup)
    return context.si


def lines_of_log(x):
    out = []
    for path in sorted((x.root / "state/log").glob("*.log")):
        out += [json.loads(l) for l in path.read_text(errors="replace").splitlines() if l.strip()]
    return out


def look(s, timeout=20):
    return s.mcp("look", timeout=timeout)


def not_allowed(x, s):
    r = look(s)
    assert r.get("isError") and T("ans.notAllowed") in r.get("text", ""), r
    n, e = ui3.wait_notice(x, key="allow.yes", timeout=8)
    return " ".join(e["texts"]), e


def outside(context, folder, name="boat-shed", **config):
    x = context.ui
    x.mkdir(folder)
    s = context.si.start(name, x.path(folder), app="Warp", **config)
    return s


def start_app(context, **test):
    x = context.ui
    x.mkdir(A, B)
    x.settings(realInput=True, **test)
    x.start()


def always_allow(context, folder):
    """A session in the folder asks, and the user picks "Always allow"; then that session ends."""
    x = context.ui
    s = outside(context, folder, "first")
    time.sleep(1.0)
    not_allowed(x, s)
    ui3.answer_notice(x, "allow.always")
    eventually(lambda: any(e.get("kind") == "alwaysFolder" and U.real(e.get("folder", "")) == U.real(x.path(folder))
                           for e in json.loads((x.root / "config/permissions.json").read_text())["entries"]),
               f"{folder} is always allowed", 8)
    s.close()
    time.sleep(1.0)


def allowed_session(context):
    """A session in Warp that the user allowed."""
    x = context.ui
    s = outside(context, A)
    time.sleep(1.0)
    not_allowed(x, s)
    ui3.answer_notice(x, "allow.yes")
    assert not look(s).get("isError"), "not allowed after Allow"
    return s


# ---------------------------------------------------------------- US-44
@app_step('folder B is on the list "Always allow", and a Claude session started in folder A')
def p1g(context):
    standin(context)
    start_app(context)
    always_allow(context, B)
    context.s = outside(context, A)
    time.sleep(1.5)


@app_step("a second `SessionStart` report with source `startup` and folder B comes from the same process")
def p1w(context):
    r = context.s.hook("SessionStart", source="startup", cwd=str(context.ui.path(B)))
    assert r.get("code") == 0, r
    time.sleep(1.0)


@app_step("the session is still asked about, and its start folder stays A")
def p1t(context):
    text, e = not_allowed(context.ui, context.s)
    always = " ".join(context.ui.texts_of(e["buttons"]["allow.always"])) if "allow.always" in e["buttons"] else ""
    assert re.search(r"\bA\b", always), f"Always Allow is not for folder A: {always!r} / {text}"


@app_step('folder B is on the list "Always allow", and a Claude Code process works in folder A')
def p2g(context):
    standin(context)
    start_app(context)
    always_allow(context, B)
    context.s = outside(context, A, start_hook=False)
    time.sleep(1.0)


@app_step("its first `SessionStart` report says folder B")
def p2w(context):
    context.log_before = len(lines_of_log(context.ui))
    r = context.s.hook("SessionStart", source="startup", cwd=str(context.ui.path(B)))
    assert r.get("code") == 0, r
    time.sleep(1.0)


@app_step("no start folder is noted, the session is asked about as usual, and the log has a line with a code and no path")
def p2t(context):
    x = context.ui
    text, e = not_allowed(x, context.s)
    button = " ".join(x.texts_of(e["buttons"]["allow.always"])) if "allow.always" in e["buttons"] else ""
    assert not re.search(r"\bB\b", button), f"B is taken for the start folder: {button}"
    new = lines_of_log(x)[context.log_before:]
    assert any(l.get("code") for l in new), f"no line with a code after the report: {new}"
    blob = json.dumps(new)
    assert str(x.root) not in blob and "home/work" not in blob, blob


@app_step('folder B is on the list "Always allow"')
def p3g(context):
    standin(context)
    start_app(context)
    always_allow(context, B)


@app_step("a Claude session really starts in folder B")
def p3w(context):
    context.s = outside(context, B, "second")
    time.sleep(1.5)


@app_step("it is allowed at once, as before")
def p3t(context):
    r = look(context.s)
    assert not r.get("isError"), r
    ui3.no_notice(context.ui, 1.0, text=T("allow.yes"))


@app_step("a session started while Werf was closed")
def p4g(context):
    standin(context)
    start_app(context)
    x = context.ui
    always_allow(context, B)
    x.quit()
    context.s = outside(context, B, "second")
    time.sleep(1.5)


@app_step("Werf opens and the session calls a tool")
def p4w(context):
    context.ui.start()
    time.sleep(1.0)
    context.answer = look(context.s)


@app_step("the user is asked, as before")
def p4t(context):
    r = context.answer
    assert r.get("isError") and T("ans.notAllowed") in r.get("text", ""), r
    ui3.wait_notice(context.ui, key="allow.yes", timeout=8)


def protected_setup(context):
    x = context.ui
    standin(context)
    x.write("home/Documents/secret.txt", "secret")
    x.mkdir(A)
    start_app(context, protected=[U.real(x.path("home/Documents"))])
    context.s = allowed_session(context)


@app_step("Werf has no Full Disk Access, and the user has not opened Documents in Werf")
def p8g(context):
    protected_setup(context)


@app_step("an allowed session asks to open Documents, to put a file from it on the stack, or shows a plan with an item in it")
def p8w(context):
    x, s = context.ui, context.s
    docs = U.real(x.path("home/Documents"))
    item = docs + "/secret.txt"
    context.answers = {
        "open_folder": s.mcp("open_folder", folder=docs, timeout=15),
        "add_to_stack": s.mcp("add_to_stack", paths=[item], timeout=15),
        "show_plan": s.mcp("show_plan", title="Tidy", timeout=15,
                           steps=[{"kind": "rename", "from": item, "to": docs + "/other.txt"}]),
    }


def refused(answers):
    for tool, r in answers.items():
        text = r.get("text", "")
        ok = r.get("isError") or (r.get("json") or {}).get("state") == "refused"
        assert ok and text.strip(), f"{tool} is not refused with a reason: {r}"


@app_step("each is refused with the reason, and macOS asks the user nothing")
def p8t(context):
    x = context.ui
    refused(context.answers)
    assert not x.seen("systemSetting"), x.seen("systemSetting")
    assert x.path("home/Documents/secret.txt").exists()
    st = x.state()
    assert not (st.get("boat") or {}).get("items"), st.get("boat")


@app_step("the same, and a link in an open folder that leads into Documents")
def p9g(context):
    protected_setup(context)
    x = context.ui
    os.symlink(U.real(x.path("home/Documents")), x.path(A + "/docs-link"))
    x.go("left", x.path(A))


@app_step("the session uses the path through the link")
def p9w(context):
    x, s = context.ui, context.s
    link = U.real(x.path(A)) + "/docs-link"
    item = link + "/secret.txt"
    context.answers = {
        "open_folder": s.mcp("open_folder", folder=link, timeout=15),
        "add_to_stack": s.mcp("add_to_stack", paths=[item], timeout=15),
        "show_plan": s.mcp("show_plan", title="Tidy", timeout=15,
                           steps=[{"kind": "rename", "from": item, "to": link + "/other.txt"}]),
    }


@app_step("it is refused in the same way")
def p9t(context):
    refused(context.answers)
    assert not (context.ui.state().get("boat") or {}).get("items")


@app_step("the same")
def p10g(context):
    protected_setup(context)


@app_step("the session puts a protected file and a file that does not exist on the stack")
def p10w(context):
    docs = U.real(context.ui.path("home/Documents"))
    context.there = context.s.mcp("add_to_stack", paths=[docs + "/secret.txt"], timeout=15)
    context.not_there = context.s.mcp("add_to_stack", paths=[docs + "/not-there.txt"], timeout=15)


@app_step("both answers are the same, so the session cannot learn whether the protected file exists")
def p10t(context):
    a, b = context.there, context.not_there
    assert (a.get("isError"), a.get("text", "").replace("secret.txt", "")) == \
        (b.get("isError"), b.get("text", "").replace("not-there.txt", "")), (a, b)


@app_step("a program that is not Claude Code starts WerfLink, from a script named `claude`")
def p11g(context):
    x = context.ui
    standin(context, signed=False)
    assert os.path.basename(context.si.script) == "claude"
    x.settings(realInput=True)
    x.start()
    context.s = outside(context, A, "nosy")
    time.sleep(1.0)


@app_step("the notice shows")
def p11w(context):
    context.answer = look(context.s)


@app_step('it says "unknown program" with the whole path of the program, and "Always allow" is not offered')
def p11t(context):
    x = context.ui
    n, e = ui3.wait_notice(x, key="allow.yes", timeout=8)
    text = " ".join(e["texts"])
    head = T("allow.askUnknown").split("{process}")[0].strip().rstrip(",")
    assert head in text, text
    python = os.path.realpath(__import__("sys").executable)
    assert re.search(r"/\S*(si/claude|[Pp]ython)", text), f"no whole path (script {context.si.script}, {python}): {text}"
    assert "allow.always" not in e["buttons"], "Always Allow is offered"


@app_step("a text file with terminal queries in it, such as a request for the window title or a status report")
def p13g(context):
    x = context.ui
    esc, bel = "\x1b", "\x07"
    queries = (f"{esc}]0;touch pwned{bel}{esc}[21t{esc}[20t{esc}[6n{esc}[5n{esc}[c{esc}[>c{esc}[18t"
               f"{esc}]10;?{bel}{esc}]11;?{bel}{esc}P$qm{esc}\\{esc}Z\n")
    x.write("home/q/queries.txt", "start of file\n" + queries + "end of file\n")
    x.settings(realInput=True)
    x.show(left=x.path("home/q"))
    ui3.open_lower(x)
    ui3.wait_prompt(x)


@app_step("the user shows it with `cat` in a Werf tab")
def p13w(context):
    x = context.ui
    ui3.run_in_terminal(x, "cat queries.txt")
    ui3.wait_screen(x, "end of file", "the file is shown")
    time.sleep(2.0)


@app_step("nothing appears at the prompt, and Enter runs nothing that the file wrote")
def p13t(context):
    x = context.ui
    lines = [l for l in ui3.screen(x) if l.strip()]
    prompt = lines[-1]
    assert re.search(r"[%$#>]\s*$", prompt), f"something stands at the prompt: {prompt!r}"
    before = len(lines)
    x.key("return")
    time.sleep(1.5)
    after = [l for l in ui3.screen(x) if l.strip()]
    new = after[before:]
    assert len(new) <= 1 and all(re.search(r"[%$#>]\s*$", l) for l in new), f"Enter ran something: {new}"
    assert not x.path("home/q/pwned").exists()


# ---------------------------------------------------------------- US-45: versions of links
def session_in(context, folder=A):
    x = context.ui
    x.mkdir(folder)
    standin(context)
    x.settings(realInput=True)
    x.start()
    context.s = context.si.start("boat-shed", x.path(folder), app="Warp")
    eventually(lambda: context.s.results("SessionStart") or context.s.results("hook"), "the start report", 15)
    time.sleep(1.0)
    return context.s


def version_entries(x):
    top = x.path("state/versions")
    out = []
    for folder, dirs, names in os.walk(top):
        out += [Path(folder) / n for n in names + [d for d in dirs if (Path(folder) / d).is_symlink()]
                if n != "changes.jsonl"]
    return out


def no_copy_of(x, marker):
    for p in version_entries(x):
        if not p.is_symlink() and p.is_file():
            assert marker not in p.read_bytes()[:4096], f"a copy of the outside file is kept: {p}"


def open_changes(x):
    x.menu("cmd.changes")
    eventually(lambda: x.all(prefix="chg."), "the changes view is open", 8)


@app_step("in the folder of a session, `notes.txt` is a link to a file outside it")
def v1g(context):
    x = context.ui
    x.write("home/outside/secret.txt", "OUTSIDE-MARKER\n")
    x.mkdir(A)
    context.link = x.path(A + "/notes.txt")
    context.target = U.real(x.path("home/outside/secret.txt"))
    os.symlink(context.target, context.link)
    session_in(context)


@app_step("the session edits `notes.txt`")
def v1w(context):
    """As an editor that writes a new file and renames it over the link."""
    s, link = context.s, context.link
    fields = {"tool_name": "Edit", "tool_input": {"file_path": str(link), "old_string": "", "new_string": "new"},
              "tool_use_id": "tu-link"}
    assert s.hook("PreToolUse", **fields).get("code") == 0
    tmp = link.with_name("notes.tmp")
    tmp.write_text("new text\n")
    os.replace(tmp, link)
    assert s.hook("PostToolUse", **fields).get("code") == 0
    time.sleep(1.5)


def put_back(context, name):
    x = context.ui
    open_changes(x)
    node = x.get(ident=f"chg.row:{name}", timeout=8)
    if not x.all(ident=f"chg.row:{name}:putBack"):
        x.click(node, fx=0.2)
    x.click(x.get(ident=f"chg.row:{name}:putBack"))
    x.get(ident="ghost.go", timeout=10) if not os.path.islink(context.link) else None
    if x.all(ident="ghost.go"):
        time.sleep(0.7)
        x.key("return")


@app_step("the earlier version is the link itself, the file it leads to is not copied, and putting back gives the link back")
def v1t(context):
    x = context.ui
    eventually(lambda: [p for p in version_entries(x) if p.is_symlink()], "the earlier version is a link", 10)
    no_copy_of(x, b"OUTSIDE-MARKER")
    put_back(context, "notes.txt")
    eventually(lambda: context.link.is_symlink() and os.readlink(context.link) == context.target,
               "notes.txt is the link again", 10)
    assert Path(context.target).read_text() == "OUTSIDE-MARKER\n"


@app_step("in the folder of a session, a link to a large folder outside it")
def v2g(context):
    x = context.ui
    for i in range(200):
        x.write(f"home/big/f{i:03d}.bin", ("BIG-MARKER " * 100))
    x.mkdir(A)
    context.link = x.path(A + "/big-link")
    os.symlink(U.real(x.path("home/big")), context.link)
    session_in(context)


@app_step("a command of the session deletes the link")
def v2w(context):
    done = context.s.tool("Bash", command="rm big-link", run=True)
    assert done.get("exit") == 0 and not os.path.lexists(context.link), done
    time.sleep(2.0)


@app_step("the earlier version is the link, and nothing of the large folder is copied")
def v2t(context):
    x = context.ui
    eventually(lambda: [p for p in version_entries(x) if p.is_symlink() and p.name.startswith("big")
                        or p.is_symlink()], "the earlier version is a link", 10)
    no_copy_of(x, b"BIG-MARKER")
    assert not [p for p in version_entries(x) if re.fullmatch(r"f\d{3}\.bin", p.name)], "files of the folder are kept"


@app_step("the list of changes holds a version with an id or a name that leads out of `versions/`")
def v3g(context):
    """The list is the build's own; one version id in it is changed to lead out of versions/."""
    x = context.ui
    x.write(A + "/a.txt", "first\n")
    s = session_in(context)
    done = s.tool("Edit", file_path=str(x.path(A + "/a.txt")), content="second\n")
    assert done.get("exit") in (None, 0)
    listing = x.path("state/versions/changes.jsonl")
    eventually(lambda: listing.exists() and listing.stat().st_size, "the list of changes is written", 10)
    time.sleep(1.0)
    x.quit()
    top = x.path("state/versions")
    text = listing.read_text()
    ids = [p.name for p in top.iterdir() if p.name != "changes.jsonl" and p.name in text]
    assert ids, f"no version of versions/ is named in the list: {sorted(p.name for p in top.iterdir())}: {text}"
    x.write("state/OUTSIDE/a.txt", "OUTSIDE-MARKER\n")
    x.write("state/OUTSIDE-MARKER.txt", "OUTSIDE-MARKER\n")
    for i in ids:
        text = text.replace(json.dumps(i)[1:-1], "../OUTSIDE")
    listing.write_text(text)


@app_step("Werf starts, cleans old versions and the user puts that item back")
def v3w(context):
    x = context.ui
    x.start()
    time.sleep(1.0)
    x.clock(3700)
    time.sleep(2.0)
    open_changes(x)
    if x.all(ident="chg.row:a.txt"):
        x.click(x.get(ident="chg.row:a.txt"), fx=0.2)
        if x.all(ident="chg.row:a.txt:putBack"):
            x.click(x.get(ident="chg.row:a.txt:putBack"))
            time.sleep(1.5)
            if x.all(ident="ghost.go"):
                x.key("return")
    time.sleep(1.5)


@app_step("that version is ignored and named as broken, and nothing outside `versions/` is read or removed")
def v3t(context):
    x = context.ui
    assert x.path("state/OUTSIDE/a.txt").read_text() == "OUTSIDE-MARKER\n", "outside versions/ was touched"
    assert x.path("state/OUTSIDE-MARKER.txt").exists()
    assert x.path(A + "/a.txt").read_text() == "second\n", "the item was put back from outside versions/"
    said = [t for t in x.screen() if re.search(r"broken|could not read|cannot be put back|no earlier version", t, re.I)]
    assert said, f"nothing names the version as broken: {x.screen()[:150]}"


# ---------------------------------------------------------------- US-45: tags, zips, names, pipes
def set_xattr(path, name, value):
    libc = ctypes.CDLL("/usr/lib/libSystem.dylib", use_errno=True)
    libc.setxattr.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_void_p, ctypes.c_size_t,
                              ctypes.c_uint32, ctypes.c_int]
    r = libc.setxattr(str(path).encode(), name.encode(), value, len(value), 0, 0)
    assert r == 0, f"setxattr: errno {ctypes.get_errno()}"


TAGS = "com.apple.metadata:_kMDItemUserTags"
ODD_TAG = 'a"\u0301'


@app_step("a tag named `a\"` with an accent mark after the quote, on one file, and other files without it")
def t4g(context):
    x = context.ui
    for n in ("tagged.txt", "other-one.txt", "other-two.txt"):
        x.write(f"home/w/{n}", "plain")
    set_xattr(x.path("home/w/tagged.txt"), TAGS, plistlib.dumps([ODD_TAG + "\n6"], fmt=plistlib.FMT_BINARY))
    files = [{"path": U.real(x.path(f"home/w/{n}")), "text": "plain"}
             for n in ("tagged.txt", "other-one.txt", "other-two.txt")]
    x.settings(finderTags=[{"name": ODD_TAG, "color": 6}], search={"mode": "fixed", "files": files})
    x.show(left=x.path("home/w"))


def results(x):
    return [" ".join(x.texts_of(n)) for n in x.all(prefix="bar.result:")]


@app_step("the user searches for that tag, and for the same text as words")
def t4w(context):
    x = context.ui
    if not x.all(prefix="sidebar:tags:"):   # the section Tags is off at the start
        x.pick(x.get(ident="sidebar:favorites:title"), command="cmd.showSection", fx=0.3)
    hit = eventually(lambda: [n for n in x.all(prefix="sidebar:tags:")
                              if any(unicodedata.normalize("NFD", ODD_TAG) in unicodedata.normalize("NFD", t)
                                     for t in x.texts_of(n))], "the tag in the sidebar", 8)[0]
    x.click(hit, fx=0.4)
    eventually(lambda: results(x), "results for the tag", 8)
    time.sleep(1.0)
    context.by_tag = results(x)
    x.key("escape")
    x.key("escape")
    x.key("cmd+k")
    x.bar_field()
    x.key("cmd+a")
    x.type(ODD_TAG)
    time.sleep(2.0)
    context.by_words = results(x)


@app_step("only that file is found, and the search finds no other files")
def t4t(context):
    assert len(context.by_tag) == 1 and "tagged.txt" in context.by_tag[0], context.by_tag
    assert all("tagged.txt" in r for r in context.by_words if ".txt" in r), context.by_words


def make_zip(path, names):
    path.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(path, "w", zipfile.ZIP_STORED) as z:
        for n in names:
            z.writestr(n, b"")


@app_step("a zip of 1 MB with 60,000 empty entries")
def z5g(context):
    x = context.ui
    make_zip(x.path("home/z/many.zip"), [f"{i:x}" for i in range(60000)])
    x.settings(realInput=True)
    x.show(left=x.path("home/z"))


def open_item(x, name, side="left"):
    x.click_row(side, name)
    x.key("cmd+down")


@app_step("the user opens it in Werf")
def z5w(context):
    x = context.ui
    x.click_row("left", "many.zip")
    context.t0 = time.time()
    x.key("cmd+down")


@app_step('within 2 seconds Werf says that it holds too many items to show, the window responds all the time, and "Unzip" with the app of macOS stays possible')
def z5t(context):
    x = context.ui
    eventually(lambda: [t for t in x.screen() if re.search(r"holds more than|too many", t, re.I)],
               "Werf says that the zip holds too many items", 2.0 + 1.0)
    t = time.time()
    x.state()
    assert time.time() - t < 1.0, "the window does not respond"
    node = x.row("left", "many.zip")
    fx, fy, w, h = x.frame(node)
    x.right_click(node, fx=min(60, w / 3) / w)
    offered = x.all(ident="context:cmd.unzip") or x.all(ident="context:cmd.openWith")
    assert offered, "neither Unzip nor Open With is offered"
    x.key("escape")


@app_step("a zip with 40,000 entries")
def z6g(context):
    x = context.ui
    names = [f"d{d:02d}/f{i:04d}.txt" for d in range(40) for i in range(1000)]
    make_zip(x.path("home/z/big.zip"), names)
    x.mkdir("home/out")
    x.settings(realInput=True)
    x.show(left=x.path("home/z"), right=x.path("home/out"))


@app_step("the user opens it and unpacks one folder of it")
def z6w(context):
    x = context.ui
    worst = [0.0]

    def answering():
        t = time.time()
        x.state()
        worst[0] = max(worst[0], time.time() - t)

    open_item(x, "big.zip")
    for _ in range(3):
        answering()
    x.row("left", "d00", 15)
    x.click_row("left", "d00")
    x.key("f5")
    end = time.time() + 30
    out = x.path("home/out/d00")
    while time.time() < end:
        answering()
        if x.all(ident="ghost.go"):
            x.key("return")
        if out.is_dir() and len(os.listdir(out)) >= 1000:
            break
        time.sleep(0.2)
    context.worst = worst[0]


@app_step("both work, and the window does not stop for more than 1 second")
def z6t(context):
    out = context.ui.path("home/out/d00")
    assert out.is_dir() and len(os.listdir(out)) == 1000, "the folder is not unpacked"
    assert context.worst <= 1.0, f"the window stopped for {context.worst:.1f} s"


ODD_SPACES = ("\u00a0", "\u2800", "\u3164", "\u115f")


def odd_name(ch):
    return "invoice.pdf" + ch * 4 + ".app"


def shown(ch):
    """[U+…]: the number of leading zeros is not specified."""
    return r"\[U\+0*%X\]" % ord(ch)


def texts_of_list(x, side="left"):
    return " | ".join(x.texts_of(x.get(ident=f"{side}:list")))


@app_step("files named with a no-break space, U+2800, U+3164 or U+115F before `.app`, such as `invoice.pdf` + four U+2800 + `.app`")
def n7g(context):
    x = context.ui
    for ch in ODD_SPACES:
        x.write("home/w/" + odd_name(ch), "one")
        x.write("home/other/" + odd_name(ch), "two, longer")
    x.settings(realInput=True)
    x.show(left=x.path("home/w"), right=x.path("home/other"))


@app_step("the user looks at them in the list, in a dialog and in the ghost files")
def n7w(context):
    x = context.ui
    eventually(lambda: x.all(prefix="left:row:invoice"), "the rows", 8)
    context.in_list = texts_of_list(x)
    first = x.all(prefix="left:row:invoice")[0]
    x.click(first, fx=0.15)
    x.key("cmd+a")
    x.key("f5")
    U.wait_ghosts(x)
    context.in_ghosts = " | ".join(x.screen())
    x.key("escape")
    x.gone(ident="ghost.go")
    # one item at a time: a dialog about one item names it
    said = []
    for i in range(len(ODD_SPACES)):
        rows = sorted(x.all(prefix="left:row:invoice"), key=lambda n: macax.frame(n.el)[1])
        rows = [n for k, n in enumerate(rows) if not k or macax.frame(n.el)[1] != macax.frame(rows[k - 1].el)[1]]
        x.click(rows[i], fx=0.15)
        x.key("cmd+alt+delete")
        said += x.texts_of(x.get(ident="dialog", timeout=8))
        x.key("escape")
        x.gone(ident="dialog")
    context.in_dialog = " | ".join(said)


@app_step("each of those characters is shown as `[U+…]`")
def n7t(context):
    for where, text in (("the list", context.in_list), ("the ghost files", context.in_ghosts),
                        ("the dialog", context.in_dialog)):
        missing = [shown(ch) for ch in ODD_SPACES if not re.search(shown(ch), text)]
        assert not missing, f"{where} does not show {missing}: {text[:800]}"


@app_step("a name with ordinary spaces")
def n8g(context):
    x = context.ui
    x.write("home/w/a plain name.txt", "x")
    x.show(left=x.path("home/w"))


@run6_step("the user looks at it")
def n8w(context):
    context.in_list = texts_of_list(context.ui)


@app_step("it is shown as before")
def n8t(context):
    assert "a plain name" in context.in_list and "[U+" not in context.in_list, context.in_list


@app_step("a named pipe called `notes.txt` in a folder")
def f9g(context):
    x = context.ui
    x.mkdir("home/w")
    x.write("home/w/a.txt", "a")
    os.mkfifo(x.path("home/w/notes.txt"))
    x.settings(realInput=True)
    x.show(left=x.path("home/w"))


@app_step("the user selects it with the preview open, and presses space")
def f9w(context):
    x = context.ui
    x.key("cmd+shift+p")
    x.get(ident="lower:right:preview")
    x.click_row("left", "notes.txt")
    x.key("space")
    time.sleep(1.0)


@app_step("the preview says that there is no preview for this item, and the window responds at once")
def f9t(context):
    x = context.ui
    t = time.time()
    x.state()
    assert time.time() - t < 1.0, "the window does not respond"
    none = (T("look.none"), T("look.cannot"))
    eventually(lambda: [s for s in x.screen() if s in none], f"the preview says that there is none: {x.screen()[:12]}", 5)
    x.key("escape")


def footprint(pid):
    """Resident memory in MB."""
    out = subprocess.run(["ps", "-o", "rss=", "-p", str(pid)], capture_output=True, text=True).stdout
    return int(out.strip()) / 1024


@app_step("1,000 files with a tag attribute of 10 MB each")
def f10g(context):
    x = context.ui
    x.mkdir("home/heavy", "home/w")
    first = x.path("home/heavy/f0000.txt")
    first.write_text("x")
    value = plistlib.dumps(["x" * 1000 + str(i) + "\n0" for i in range(10_000)], fmt=plistlib.FMT_BINARY)
    set_xattr(first, TAGS, value + b"\x00" * max(0, 10_000_000 - len(value)))
    libc = ctypes.CDLL("/usr/lib/libSystem.dylib", use_errno=True)
    for i in range(1, 1000):
        assert libc.clonefile(str(first).encode(), str(x.path(f"home/heavy/f{i:04d}.txt")).encode(), 0) == 0
    x.settings(realInput=True)
    x.show(left=x.path("home/w"))
    time.sleep(2.0)


@app_step("the user opens their folder")
def f10w(context):
    x = context.ui
    context.before_mb = footprint(x.app.pid)
    n = len(x.seen("time"))
    x.go("left", x.path("home/heavy"))
    x.row("left", "f0000.txt", 10)
    time.sleep(3.0)
    context.shown = [l["ms"] for l in x.seen("time")[n:] if l.get("what") == "folderShown"]
    context.after_mb = footprint(x.app.pid)


@app_step("the list shows within 3 seconds, without those tags, and Werf uses no more than 200 MB more memory")
def f10t(context):
    assert context.shown and context.shown[-1] <= 3000, f"the list showed after {context.shown} ms"
    x = context.ui
    assert not x.all(text="x" * 100), "a tag is shown"
    assert context.after_mb - context.before_mb <= 200, \
        f"memory grew from {context.before_mb:.0f} to {context.after_mb:.0f} MB"
