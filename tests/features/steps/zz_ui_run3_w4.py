"""Screen steps of US-19 (a session looks, after a yes) and US-20 (a session proposes, the user decides).

Shared texts that belong to other areas are not defined here: "a session is allowed" and "the plan is refused, and
no notice is shown" (corner_run3_ui), 'the user picks "Move here"' (US-15). The steps below therefore find the
session of such a step through `ui.standin` (lib/standin.py)."""
import json
import os
import re
import time
from pathlib import Path

import macax
import ui3
import werf
from standin import StandIn
from ui import T, eventually, fixed
from uisteps import app_step, settings_window

PLAN_FILES = [f"p{i}.txt" for i in range(1, 6)]


# ------------------------------------------------------------------ helpers
def real(p):
    return os.path.realpath(str(p))


def stand(context):
    x = context.ui
    si = getattr(x, "standin", None)
    if si is None:
        si = StandIn(x)
        si.setup(name="boat-shed")
    return si


def werf_open(context, **test):
    """Stand-in set up, Werf running with home/src left and home/dst right, keys and clicks count as real."""
    x = context.ui
    si = stand(context)
    x.settings(realInput=True, **test)
    for d in ("home/src", "home/dst", "home/Documents/A", "home/Documents/B"):
        x.mkdir(d)
    if not x.running():
        x.show(left=x.path("home/src"), right=x.path("home/dst"))
    return si


def tab_session(context, name="boat-shed"):
    """A session in a Claude tab of Werf (allowed from the start)."""
    x, si = context.ui, stand(context)
    si.write_config(name=name)
    ui3.open_lower(x)
    ui3.new_claude(x)
    s = si.attach()
    s.name = name
    return s


def warp(context, name="harbour", folder="home/Documents/A"):
    x, si = context.ui, stand(context)
    return si.start(name, x.path(folder), app="Warp")


def the_session(context):
    s = getattr(context, "s", None)
    if s is None:
        si = stand(context)
        s = si.all[-1] if si.all else si.attach()
        context.s = s
    if not getattr(s, "name", None):
        s.name = (s.session_file() or {}).get("name")
    return s


def ask(s, tool="look", **input):
    """One MCP call that is expected to be answered at once (the first call of an unknown session may take long)."""
    tag = s.mcp(tool, wait=False, **input)
    r = s.result(tag, 100)
    assert "error" not in r and "rpcError" not in r, f"no answer to {tool}: {r}"
    return r


def answered_look(r):
    assert not r.get("isError") and "panes" in (r.get("json") or {}), f"look was not answered: {r}"
    return r["json"]


def refused(r, key):
    assert r.get("isError"), f"not refused: {r}"
    assert r.get("text") == T(key), f"refused with {r.get('text')!r}, not with {key}: {T(key)!r}"


def no_names(context, r):
    """Nothing of the panes is in the answer."""
    blob = json.dumps(r)
    x = context.ui
    for word in ("secret.txt", "home/src", "home/dst", str(x.path("home"))):
        assert word not in blob, f"the answer holds {word!r}: {blob[:600]}"


def notices_with(x, text=None, key=None):
    out = []
    for n, e in sorted(ui3.notices(x).items()):
        blob = " ".join(e["texts"])
        if (text is None or text.lower() in blob.lower()) and (key is None or key in e["buttons"]):
            out.append((n, e))
    return out


def button(x, key, real_click=True, text=None):
    ui3.answer_notice(x, key, text=text, real=real_click)


def no_ask_notice(x, seconds=1.0):
    end = time.time() + seconds
    while time.time() < end:
        found = notices_with(x, key="allow.yes")
        assert not found, f"a notice asks: {found[0][1]['texts']}"
        time.sleep(0.2)


def ask_notice(x, timeout=8):
    n, e = ui3.wait_notice(x, key="allow.yes", timeout=timeout)
    return " ".join(e["texts"]), e


def warp_asks(context, s, **kw):
    r = ask(s)
    context.answer = r
    return r


def permissions(x):
    try:
        return json.loads((x.root / "config/permissions.json").read_text())
    except OSError:
        return {"format": "werf.permissions", "version": 1, "entries": []}


def calls(context):
    return [" ".join(c["args"]) for c in stand(context).plugin_calls()]


def connect_commands(context):
    from ui import bundle
    market = str(bundle() / "Contents/Resources/claude")
    return [f"marketplace add {market}", "install werf@werf --scope user"]


def claude_settings(context):
    """What is below home/.claude, with contents."""
    base = context.ui.path("home/.claude")
    return {str(p.relative_to(base)): p.read_bytes() for p in sorted(base.rglob("*"))
            if p.is_file() and not p.name.startswith(("t-", "."))}


def claude_files(context):
    """Claude Code's own settings: home/.claude and home/.claude.json. Werf edits none of them (5.5)."""
    single = context.ui.path("home/.claude.json")
    return claude_settings(context), single.read_bytes() if single.is_file() else None


def claude_tab_of_settings(context):
    x = context.ui
    settings_window(x, "set.tab.claude")


def dialog_texts(x, ident):
    node = x.get(ident=ident)
    return " ".join(x.texts_of(node))


def open_connect_dialog(context):
    x = context.ui
    claude_tab_of_settings(context)
    x.press(x.get(ident="set.connect"))
    x.get(ident="dialog:commands")


def connect(context):
    x = context.ui
    open_connect_dialog(context)
    x.click(x.get(ident="conn.go"))
    eventually(lambda: len(calls(context)) >= 2, "Claude Code got the two commands", 15)
    x.says(T("set.connected"), 10)


# ------------------------------------------------------------------ plans
def moves(context, names=PLAN_FILES, src="home/src", dst="home/dst/Archive"):
    x = context.ui
    steps = []
    for n in names:
        x.write(f"{src}/{n}", f"content of {n}")
    x.mkdir(dst)
    for n in names:
        steps.append({"kind": "move", "from": real(x.path(f"{src}/{n}")), "to": real(x.path(f"{dst}/{n}"))})
    return steps


def send_plan(s, steps, title="Sort the folder"):
    return s.mcp("show_plan", wait=False, title=title, steps=steps)


def plan_answer(s, tag, timeout=100):
    return s.result(tag, timeout)


def still_waits(s, tag, seconds=1.0):
    time.sleep(seconds)
    got = [r for r in s.results() if r.get("id") == tag]
    assert not got or (got[-1].get("json") or {}).get("state") == "waiting", f"the plan was answered: {got[-1]}"


def wait_plan_notice(x, n=None, timeout=8):
    def go():
        found = notices_with(x, key="plan.look")
        if n is not None:
            found = [f for f in found if str(n) in " ".join(f[1]["texts"])]
        return found
    return eventually(go, "the notice of a plan", timeout, 0.25)


def open_plan(context, notice=None):
    x = context.ui
    if notice is None:
        notice = wait_plan_notice(x)[0]
    x.click(notice[1]["buttons"]["plan.look"])
    eventually(lambda: x.all(ident="ghost.go"), "the ghost files with Make it real", 8)


def ghost_names(x):
    return sorted({n.ident.split(":ghost:", 1)[1] for n in x.all() if ":ghost:" in n.ident})


def outside_panes(x):
    """Every text on screen that is not inside a pane."""
    inside = [n.el for side in ("left", "right") for lst in x.all(ident=f"{side}:list") for n in macax.nodes(lst.el)]
    return " | ".join(t for n in x.walk() if not any(n.el == el for el in inside)
                      and not n.ident.startswith(("left:", "right:")) for t in n.names)


def plan_parts(x):
    """The texts of the parts ghost.plan.* of the plan that is open."""
    return " | ".join(t for n in x.all(prefix="ghost.plan.") for t in x.texts_of(n))


def propose(context, names=PLAN_FILES):
    """A tab session with a plan that moves 5 files; its notice is on screen."""
    x = context.ui
    werf_open(context)
    context.s = tab_session(context)
    context.steps = moves(context, names)
    context.files_before = x.files("home/src", "home/dst")
    context.tag = send_plan(context.s, context.steps)
    wait_plan_notice(x)


def unchanged(context, *tops):
    time.sleep(0.8)
    after = context.ui.files(*(tops or ("home/src", "home/dst")))
    assert after == context.files_before, f"changed: {sorted(set(after.items()) ^ set(context.files_before.items()))}"


def moved(context, names):
    x = context.ui

    def check():
        return all(x.path(f"home/dst/Archive/{n}").exists() and not x.path(f"home/src/{n}").exists()
                   for n in names)
    eventually(check, f"{names} are in their new folder", 15)


def plan_result(context):
    """The answer to show_plan, then plan_result until no step is pending or running."""
    s = context.s
    first = plan_answer(s, context.tag)
    assert not first.get("isError") and first["json"]["state"] == "accepted", f"show_plan: {first}"
    plan = first["json"]["plan"]

    def go():
        r = ask(s, "plan_result", plan=plan)
        steps = r["json"]["steps"]
        return r["json"] if all(st["state"] not in ("pending", "running") for st in steps) else None
    return eventually(go, "every step of the plan has ended", 20, 0.5)


def pane_tabs(x, side):
    return x.pane(side).get("tabs") or []


def tab_by_id(x, ident):
    for side in ("left", "right"):
        for t in pane_tabs(x, side) if x.pane(side).get("shown") else []:
            if t.get("id") == ident:
                return side, t
    raise AssertionError(f"no tab {ident} in the panes: {x.state()['panes']}")


def user_view(x, ident):
    """Everything of the panes that is the user's: tabs not owned by the session, selection, active pane."""
    out = {}
    for side in ("left", "right"):
        p = x.pane(side)
        out[side] = {"active": p.get("active"), "folder": p.get("folder"), "selected": p.get("selected"),
                     "tabs": [(t.get("folder"), t.get("sort"), t.get("selected"))
                              for t in p.get("tabs") or [] if t.get("id") != ident]}
    return out


def own_tab(context, files=("one.txt", "two.txt", "three.txt")):
    x = context.ui
    werf_open(context)
    context.s = tab_session(context)
    x.mkdir("home/shared")
    for i, n in enumerate(files):
        x.write(f"home/shared/{n}", "x" * (10 * (i + 1) + (7 if i == 0 else 0) * 10))
    r = ask(context.s, "open_folder", folder=real(x.path("home/shared")))
    assert not r.get("isError"), r
    context.tab = r["json"]["tab"]
    eventually(lambda: tab_by_id(x, context.tab), "the tab of the session is there")


# ================================================================= US-19
@app_step("one file is selected in each pane, and a session runs in a Werf tab")
def us19_1a(context):
    x = context.ui
    x.write("home/src/left.txt", "left")
    x.write("home/dst/right.txt", "right")
    boat = x.write("home/src/aboard.txt", "aboard")
    x.write("config/stack.json", json.dumps({"format": "werf.stack", "version": 1, "entries": [
        {"id": str(boat), "changed": "2026-12-25T10:00:00Z", "path": str(boat), "addedBy": "user"}]}))
    werf_open(context)
    x.select("right", "right.txt")
    x.select("left", "left.txt")
    context.s = tab_session(context)


@app_step("the session asks what the user sees")
def us19_1b(context):
    context.answer = ask(the_session(context))


@app_step("it gets the folders and tabs of both panes, the active pane, the selection, the view and the stack")
def us19_1c(context):
    x = context.ui
    j = answered_look(context.answer)
    assert j.get("activePane") == "left", j
    for side, folder in (("left", "home/src"), ("right", "home/dst")):
        p = j["panes"][side]
        assert p.get("shown") is True and p.get("tabs"), f"{side}: {p}"
        front = [t for t in p["tabs"] if t.get("front")]
        assert front and real(front[0]["folder"]) == real(x.path(folder)), f"{side}: {p}"
        assert front[0].get("view") == "list" and front[0].get("sort", {}).get("column"), front[0]
    got = {real(i["path"]) for i in j.get("selected", [])}
    want = real(x.path("home/src/left.txt"))
    # 5.4: `selected` is one list; the file of the other pane may be there too.
    assert want in got, f"selected: {j.get('selected')}"
    assert real(x.path("home/dst/right.txt")) in got or j.get("selectedTotal") == 1, j
    stack = j.get("stack")
    assert stack and len(stack) == 1 and real(stack[0]["path"]) == real(x.path("home/src/aboard.txt")) \
        and stack[0].get("addedBy") == "user", f"the stack: {stack}"


@app_step("Werf shows which session has asked")
def us19_1d(context):
    context.ui.says(T("low.sees").split("{time}")[0].replace("{session}", context.s.name).strip(), 8)


@app_step("a text file is selected")
def us19_2a(context):
    x = context.ui
    x.write("home/src/notes.txt", "THE-HIDDEN-CONTENT of this file\n")
    werf_open(context)
    x.select("left", "notes.txt")


@app_step("a session that is allowed asks what the user sees")
def us19_2b(context):
    context.s = tab_session(context)
    context.answer = ask(context.s)


@app_step("the answer has its path, name, size, date and kind, and nothing of its contents")
def us19_2c(context):
    x = context.ui
    p = x.path("home/src/notes.txt")
    j = answered_look(context.answer)
    item = [i for i in j["selected"] if i.get("name") == "notes.txt"]
    assert item, j["selected"]
    item = item[0]
    assert set(item) == {"path", "name", "size", "modified", "kind"}, item
    assert real(item["path"]) == real(p) and item["size"] == p.stat().st_size and item["kind"] == "file", item
    want = time.strftime("%Y-%m-%dT%H:%M", time.gmtime(p.stat().st_mtime))
    assert item["modified"].startswith(want), (item["modified"], want)
    assert "THE-HIDDEN-CONTENT" not in context.answer["text"], context.answer["text"]


def warp_setup(context):
    x = context.ui
    x.write("home/src/secret.txt", "s")
    si = werf_open(context)
    x.select("left", "secret.txt")
    return si


@app_step("a session in Warp that the user has not allowed")
def us19_3a(context):
    warp_setup(context)
    context.s = warp(context)


@app_step("a quiet notice names the session and its folder")
def us19_3c(context):
    text, e = ask_notice(context.ui)
    assert context.s.name in text and "Warp" in text, text
    assert re.search(r"/A\b|Documents/A|\bA\b", text.split(T("allow.explain").split("{folder}")[0])[-1]), text


@app_step("the session is told that it is not allowed yet, and gets no name and no path")
def us19_3d(context):
    refused(context.answer, "ans.notAllowed")
    no_names(context, context.answer)


@app_step("the notice of a session in Warp is shown")
def us19_4a(context):
    warp_setup(context)
    context.s = warp(context)
    refused(ask(context.s), "ans.notAllowed")
    ask_notice(context.ui)


@app_step('the user picks "Allow"')
def us19_4b(context):
    button(context.ui, "allow.yes")
    eventually(lambda: not notices_with(context.ui, key="allow.yes"), "the question is gone")


@app_step("the next question of that session gets an answer")
def us19_4c(context):
    answered_look(ask(context.s))


@app_step('the user picks "No"')
def us19_5b(context):
    button(context.ui, "allow.no")
    eventually(lambda: not notices_with(context.ui, key="allow.yes"), "the question is gone")


@app_step("the session gets nothing, and it is not asked about again while it runs")
def us19_5c(context):
    for _ in range(2):
        r = ask(context.s)
        no_names(context, r)
        refused(r, "ans.refused")
        no_ask_notice(context.ui, 1.5)


@app_step("the user allowed a session in Warp, and that session has ended")
def us19_6a(context):
    us19_4a(context)
    us19_4b(context)
    answered_look(ask(context.s))
    context.s.close()
    eventually(lambda: not context.s.alive(), "the session has ended", 10)
    time.sleep(1.5)


@app_step("a new session starts there and asks")
def us19_6b(context):
    context.s = warp(context, "second")
    context.answer = ask(context.s)


@app_step("the notice is shown again")
def us19_6c(context):
    refused(context.answer, "ans.notAllowed")
    text, _ = ask_notice(context.ui)
    assert "second" in text, text


def always_allow(context):
    warp_setup(context)
    context.s = warp(context)
    time.sleep(1.0)  # the SessionStart report gives the start folder (6.4)
    refused(ask(context.s), "ans.notAllowed")
    button(context.ui, "allow.always")
    eventually(lambda: not notices_with(context.ui, key="allow.yes"), "the question is gone")
    eventually(lambda: any(e.get("kind") == "alwaysFolder" and real(e.get("folder", "")) ==
                           real(context.ui.path("home/Documents/A")) for e in permissions(context.ui)["entries"]),
               "the folder A is kept as always allowed", 8)


@app_step('the user picked "Always allow for this folder" for folder A')
def us19_7a(context):
    always_allow(context)


@app_step("a new session that started in A asks")
def us19_7b(context):
    context.s = warp(context, "second")
    time.sleep(1.0)
    context.answer = ask(context.s)


@app_step("it gets an answer without a notice")
def us19_7c(context):
    answered_look(context.answer)
    no_ask_notice(context.ui)


@app_step('the connection for sessions outside Werf is not set up')
def us19_8a(context):
    werf_open(context)
    context.claude_before = claude_files(context)


@app_step('the user picks "Connect Claude" in the settings')
def us19_8b(context):
    open_connect_dialog(context)


@app_step("Werf shows the commands and the entries it will add to Claude Code, and adds nothing before the user's yes")
def us19_8c(context):
    x = context.ui
    shown = dialog_texts(x, "dialog:commands")
    for cmd in connect_commands(context):
        assert "plugin " + cmd in shown.replace("\\ ", " ").replace("'", "").replace('"', ""), \
            f"the command 'plugin {cmd}' is not shown: {shown}"
    entries = dialog_texts(x, "dialog:entries").lower()
    # What is added to Claude Code (5.5): the tools and the reports of the plugin "werf". The local marketplace
    # and the install command stand in the commands, checked above; the sketch of D11 does not repeat them.
    assert "werf" in entries and ("tools" in entries or "mcp" in entries) \
        and ("reports" in entries or "hooks" in entries), f"the entries of 5.5 are not shown: {entries!r}"
    time.sleep(1.0)
    assert calls(context) == [], f"run before the yes: {calls(context)}"
    x.press(x.get(ident="common.cancel"))
    time.sleep(1.0)
    assert calls(context) == [], f"run after Cancel: {calls(context)}"
    assert claude_files(context) == context.claude_before, "Werf wrote a file of Claude Code itself"


@app_step("the connection is set up")
def us19_9a(context):
    x = context.ui
    x.write("home/.claude/settings.json", '{"model": "opus"}')
    werf_open(context)
    connect(context)
    context.files_claude = claude_settings(context)


@app_step("the user takes it out in the settings")
def us19_9b(context):
    x = context.ui
    # the user changes a setting of Claude Code after the connection was made
    x.write("home/.claude/settings.json", '{"model": "opus", "theme": "dark"}')
    context.files_claude = claude_settings(context)
    x.press(x.get(ident="set.disconnect"))
    x.get(ident="dialog:commands")
    x.click(x.get(ident="conn.outGo"))


@app_step("the settings of Claude Code are as they were before, apart from what the user changed there")
def us19_9c(context):
    x = context.ui
    eventually(lambda: len(calls(context)) >= 4, "Claude Code got the two commands to take it out", 15)
    time.sleep(1.0)
    got = calls(context)[2:]
    assert got == ["uninstall werf@werf --scope user", "marketplace remove werf"], got
    assert claude_settings(context) == context.files_claude, claude_settings(context)
    x.says(T("set.notConnected"), 10)


@app_step("two sessions are allowed")
def us19_10a(context):
    warp_setup(context)
    a = tab_session(context)
    b = warp(context)
    refused(ask(b), "ans.notAllowed")
    button(context.ui, "allow.yes")
    answered_look(ask(a))
    answered_look(ask(b))
    context.two = [a, b]


@app_step("the user turns the connection off in the settings")
def us19_10b(context):
    x = context.ui
    claude_tab_of_settings(context)
    x.click(x.get(ident="settings:claudeOn"))
    eventually(lambda: any(e.get("id") == "claudeOn" and e.get("value") is False for e in
                           json.loads((x.root / "config/settings.json").read_text())["entries"]),
               "claudeOn is saved as off", 8)


@app_step("both get the answer that the connection is off")
def us19_10c(context):
    for s in context.two:
        r = ask(s)
        refused(r, "ans.off")
        no_names(context, r)


@app_step("folder A is always allowed")
def us19_11a(context):
    always_allow(context)


@app_step("a session that started in a subfolder of A asks")
def us19_11b(context):
    context.s = warp(context, "deeper", "home/Documents/A/sub")
    time.sleep(1.0)
    context.answer = ask(context.s)


@app_step("the notice is shown")
def us19_11c(context):
    refused(context.answer, "ans.notAllowed")
    text, _ = ask_notice(context.ui)
    assert "deeper" in text, text


@app_step("a program that is not Claude Code calls the helper of Werf")
def us19_12a(context):
    si = warp_setup(context)
    # the same program under another name: it is not in signedAs
    other = si.si / "nosy"
    other.write_text(Path(si.script).read_text(encoding="utf-8"), encoding="utf-8")
    os.chmod(other, 0o755)
    keep, si.script = si.script, str(other)
    try:
        context.s = warp(context, "nosy-run")
    finally:
        si.script = keep


@app_step("the program asks what the user sees")
def us19_12b(context):
    context.answer = ask(context.s)


@app_step("the notice calls it an unknown program with its process name, and it gets nothing before a yes")
def us19_12c(context):
    x = context.ui
    text, e = ask_notice(x)
    head, tail = T("allow.askUnknown").split("{process}")
    m = re.search(re.escape(head) + r"(.+?)" + re.escape(tail), text)
    assert m, f"not called an unknown program: {text}"
    assert re.search(r"nosy|python", m.group(1), re.I), f"process name {m.group(1)!r}"
    assert "allow.always" not in e["buttons"], "an unknown program is offered Always Allow"
    assert context.answer.get("isError"), context.answer
    no_names(context, context.answer)
    again = ask(context.s)
    assert again.get("isError"), again
    no_names(context, again)


@app_step("the notice of a session is shown, and the setting for screen sharing and access tools is off")
def us19_13a(context):
    us19_4a(context)
    context.ui.settings(realInput=False)


@app_step('another program sends a click on "Allow"')
def us19_13b(context):
    x = context.ui
    n, e = ui3.wait_notice(x, key="allow.yes")
    x.click(e["buttons"]["allow.yes"])


@app_step("the session is not allowed, and Werf says why")
def us19_13c(context):
    context.ui.says(T("allow.notReal").split(".")[0], 8)
    r = ask(context.s)
    refused(r, "ans.notAllowed")
    no_names(context, r)


@app_step("folder A is not always allowed")
def us19_14a(context):
    warp_setup(context)
    assert not [e for e in permissions(context.ui)["entries"] if e.get("kind") == "alwaysFolder"]


@app_step("another program adds A to the permissions file of Werf")
def us19_14b(context):
    x = context.ui
    data = permissions(x)
    folder = real(x.path("home/Documents/A"))
    data["entries"].append({"id": f"always:{folder}", "kind": "alwaysFolder", "folder": folder,
                            "changed": "2026-12-25T10:00:00Z"})
    x.mkdir("config")
    tmp = x.root / "config/permissions.json.new"
    tmp.write_text(json.dumps(data))
    os.replace(tmp, x.root / "config/permissions.json")
    time.sleep(1.5)


@app_step('a session in A is not allowed, and one notice asks whether A may stay on the list, with "Allow" and '
          '"Remove"')
def us19_14c(context):
    x = context.ui
    context.s = warp(context)
    time.sleep(1.0)
    r = ask(context.s)
    refused(r, "ans.notAllowed")
    no_names(context, r)
    head = T("allow.fileChanged").split("{folder}")[0].strip()
    eventually(lambda: notices_with(x, head), "a notice about the list of folders", 8)
    time.sleep(1.0)
    found = notices_with(x, head)
    assert len(found) == 1, [e["texts"] for _, e in found]
    keys = set(found[0][1]["buttons"])
    assert {"allow.yes", "allow.remove"} <= keys, keys
    assert re.search(r"\bA\b|/A", " ".join(found[0][1]["texts"])), found[0][1]["texts"]


@app_step("the user allowed a session in Warp")
def us19_15a(context):
    us19_4a(context)
    us19_4b(context)
    answered_look(ask(context.s))


@app_step("the session starts a new conversation with `/clear` and asks again")
def us19_15b(context):
    old = context.s.session_file()["sessionId"]
    context.s.clear()
    eventually(lambda: context.s.session_file()["sessionId"] != old, "a new session id")
    time.sleep(1.0)
    context.answer = ask(context.s)


@app_step("Werf shows what it will add to Claude Code")
def us19_16a(context):
    werf_open(context)
    context.claude_before = claude_files(context)
    open_connect_dialog(context)
    context.shown = dialog_texts(context.ui, "dialog:commands").replace("'", "").replace('"', "").replace("\\ ", " ")
    assert calls(context) == []


@app_step("the user says yes")
def us19_16b(context):
    x = context.ui
    x.click(x.get(ident="conn.go"))


@app_step("exactly the shown entries are added")
def us19_16c(context):
    eventually(lambda: len(calls(context)) >= 2, "Claude Code got the commands", 15)
    time.sleep(1.0)
    got = calls(context)
    assert got == connect_commands(context), got
    for c in got:
        assert "plugin " + c in context.shown, f"run but not shown: plugin {c}; shown: {context.shown}"
    assert context.shown.count("plugin ") == len(got), f"shown more than run: {context.shown}"
    assert claude_files(context) == context.claude_before, "Werf wrote a file of Claude Code itself"
    context.ui.says(T("conn.done").split(".")[0], 10)


@app_step("a new session in Warp can ask Werf")
def us19_16d(context):
    x = context.ui
    time.sleep(1.0)
    s = warp(context)
    refused(ask(s), "ans.notAllowed")
    try:
        ui3.wait_notice(x, key="allow.yes", timeout=8)
    except AssertionError as e:
        titles = [macax.Node(w).names for w in macax.attr(x.app.el, "AXWindows") or []]
        raise AssertionError(f"{e}; windows: {titles}; notices: {[e['texts'] for e in ui3.notices(x).values()]}; "
                             f"allow texts on screen: {[t for t in x.screen() if 'wants' in t or 'harbour' in t]}")
    button(x, "allow.yes")
    answered_look(ask(s))


@app_step("the connection for sessions outside Werf is not set up, and the user has not been offered it before")
def us19_17a(context):
    werf_open(context)
    context.s = warp(context)


@app_step("the user clicks a session in the sidebar that runs in Warp")
def us19_17b(context):
    x = context.ui
    ui3.wait_session(x, context.s.name, 10)

    def row():
        return [node for n, text, node in ui3.session_rows(x) if context.s.name in text]
    context.row = eventually(row, "the session in the sidebar", 10)[0]
    x.click(context.row)


@app_step("a quiet line offers to connect it, and does not come back after a no")
def us19_17c(context):
    x = context.ui
    offer = T("sess.offer").replace("{session}", context.s.name)
    x.says(offer, 8)
    x.get(ident="sess.offerGo") if x.all(ident="sess.offerGo") else x.says(T("sess.offerGo"))
    # "No" is the close button of the line (or of the notice) that holds the offer
    closers = x.all(ident="lower:left:quiet:close")
    if not closers:
        closers = [e["buttons"][k] for _, e in notices_with(x, offer) for k in ("common.close", "allow.no")
                   if k in e["buttons"]]
    if not closers:
        closers = x.all(text=T("common.close"), role="AXButton", exact=True)
    assert closers, f"the offer cannot be refused: {x.screen()[:200]}"
    x.click(closers[0])
    x.gone(text=offer)
    time.sleep(1.0)
    row = [node for n, text, node in ui3.session_rows(x) if context.s.name in text][0]
    x.click(row)
    x.quiet(offer, 2.0)


@app_step("the user takes A off the list in the settings")
def us19_18b(context):
    x = context.ui
    claude_tab_of_settings(context)
    x.click(x.get(ident="settings:always:1:remove"))
    eventually(lambda: not [e for e in permissions(x)["entries"] if e.get("kind") == "alwaysFolder"],
               "A is off the list", 8)
    x.key("cmd+w")


@app_step("a new session that starts in A gets the notice")
def us19_18c(context):
    s = warp(context, "second")
    time.sleep(1.0)
    refused(ask(s), "ans.notAllowed")
    text, _ = ask_notice(context.ui)
    assert "second" in text, text


@app_step("a session in Warp is allowed and still runs")
def us19_19a(context):
    us19_15a(context)


@app_step("the user takes back its permission")
def us19_19b(context):
    x = context.ui
    claude_tab_of_settings(context)
    x.click(x.get(ident="settings:now:1:takeBack"))
    time.sleep(1.0)
    x.key("cmd+w")


@app_step("its next question gets no name and no path")
def us19_19c(context):
    r = ask(context.s)
    assert r.get("isError"), f"answered after the permission was taken back: {r}"
    no_names(context, r)


@app_step("the setting for screen sharing and access tools is on, and the notice of a session is shown")
def us19_20a(context):
    x = context.ui
    warp_setup(context)
    claude_tab_of_settings(context)
    x.click(x.get(ident="settings:remoteInput"))  # switched on with the user's own click (6.5)
    eventually(lambda: any(e.get("id") == "remoteInput" and e.get("value") is True for e in
                           json.loads((x.root / "config/settings.json").read_text())["entries"]),
               "remoteInput is saved as on", 8)
    x.key("cmd+w")
    x.settings(realInput=False)
    context.s = warp(context)
    refused(ask(context.s), "ans.notAllowed")
    ask_notice(x)


@app_step('an access tool presses "Allow"')
def us19_20b(context):
    button(context.ui, "allow.yes", real_click=False)


@app_step("the session is allowed")
def us19_20c(context):
    eventually(lambda: not notices_with(context.ui, key="allow.yes"), "the question is gone")
    answered_look(ask(context.s))


# ================================================================= US-20
@app_step("the session shows a plan that moves 5 files")
def us20_1b(context):
    x = context.ui
    werf_open(context)
    context.s = the_session(context)
    context.steps = moves(context)
    context.files_before = x.files("home/src", "home/dst")
    context.tag = send_plan(context.s, context.steps)


@app_step("a notice names the session and the 5 items")
def us20_1c(context):
    n, e = wait_plan_notice(context.ui)[0]
    text = " ".join(e["texts"])
    assert context.s.name in text and re.search(r"\b5\b", text), text


@app_step("no file is changed")
def us20_1d(context):
    unchanged(context)
    still_waits(context.s, context.tag, 0.2)


@app_step("the notice of a plan is shown, and a file is selected in the pane")
def us20_2a(context):
    x = context.ui
    x.write("home/src/keep.txt", "keep")
    propose(context)
    x.select("left", "keep.txt")
    context.files_before = x.files("home/src", "home/dst")


@app_step("the name of that file opens for a change, and the plan still waits")
def us20_2c(context):
    x = context.ui

    def field():
        el = macax.attr(x.app.el, "AXFocusedUIElement")
        return el is not None and macax.role(el) in ("AXTextField", "AXTextArea") and \
            str(macax.attr(el, "AXValue") or "").startswith("keep")
    eventually(field, "the name keep.txt is open for a change")
    wait_plan_notice(x)
    unchanged(context)
    still_waits(context.s, context.tag, 0.2)


@app_step("the notice of a plan is shown")
def us20_3a(context):
    propose(context)
    context.open_it = open_plan  # "the user opens it" (zz_ui_us01_us03.py)


@app_step("the 5 files are shown as ghost files with their new folders")
def us20_3c(context):
    x = context.ui
    eventually(lambda: x.all(ident="ghost.go"), "the ghost files are open", 8)
    eventually(lambda: set(PLAN_FILES) <= set(ghost_names(x)), f"ghost files of {PLAN_FILES}", 8)
    eventually(lambda: "Archive" in plan_parts(x), f"the new folder is named in the plan: {plan_parts(x)}")
    unchanged(context)


@app_step("the ghost files of a plan are shown")
def us20_4a(context):
    propose(context)
    open_plan(context)
    eventually(lambda: set(PLAN_FILES) <= set(ghost_names(context.ui)), "the ghost files", 8)


@app_step("the 5 files are in their new folders")
def us20_4c(context):
    moved(context, PLAN_FILES)


@app_step("the session gets the result per item")
def us20_4d(context):
    j = plan_result(context)
    assert sorted(st["n"] for st in j["steps"]) == [1, 2, 3, 4, 5], j
    assert all(st["state"] == "done" for st in j["steps"]), j


@app_step("a plan of a session has run")
def us20_5a(context):
    us20_4a(context)
    context.ui.key("return")
    moved(context, PLAN_FILES)
    eventually(lambda: not context.ui.all(ident="ghost.go"), "the ghost files are gone")
    time.sleep(1.0)


@app_step("the 5 files are back in their old folders")
def us20_5c(context):
    x = context.ui
    eventually(lambda: all(x.path(f"home/src/{n}").exists() and not x.path(f"home/dst/Archive/{n}").exists()
                           for n in PLAN_FILES), "the files are back", 10)


@app_step("nothing is changed, and the session is told that the user cancelled it")
def us20_6c(context):
    x = context.ui
    x.gone(ident="ghost.go")
    unchanged(context)
    r = plan_answer(context.s, context.tag, 15)
    assert (r.get("json") or {}).get("state") == "cancelled" or r.get("text") == T("ans.cancelled"), r


@app_step("a session is allowed, and the left pane is active")
def us20_7a(context):
    x = context.ui
    x.write("home/src/here.txt", "h")
    x.write("home/dst/there.txt", "t")
    werf_open(context)
    context.s = tab_session(context)
    x.select("left", "here.txt")  # the keyboard is in the left pane
    x.mkdir("home/shared")


@app_step("the session opens a folder")
def us20_7b(context):
    x = context.ui
    context.focus_before = focus(x)
    context.view_before = user_view(x, None)
    r = ask(context.s, "open_folder", folder=real(x.path("home/shared")))
    assert not r.get("isError"), r
    context.tab = r["json"]["tab"]


def focus(x):
    el = macax.attr(x.app.el, "AXFocusedUIElement")
    if el is None:
        return None
    return macax.role(el), macax.Node(el).ident


@app_step('a tab with the word "Claude" is there in the right pane, behind the folder in view')
def us20_7c(context):
    x = context.ui
    side, t = eventually(lambda: tab_by_id(x, context.tab), "the new tab")
    assert side == "right" and not t.get("front") and t.get("owner") != "user", (side, t)
    assert real(x.pane("right")["folder"]) == real(x.path("home/dst")), x.pane("right")
    n = [i for i, tt in enumerate(pane_tabs(x, "right"), 1) if tt.get("id") == context.tab][0]
    node = x.get(ident=f"right:tab:{n}")
    assert any(T("plan.tab") in s for s in x.texts_of(node)), f"the tab says {x.texts_of(node)}"


@app_step("the keyboard stays where it was")
def us20_7d(context):
    x = context.ui
    time.sleep(0.5)
    assert x.active() == "left", "the active pane changed"
    assert focus(x) == context.focus_before, (context.focus_before, focus(x))


@app_step("a session has a tab of its own")
def us20_8a(context):
    x = context.ui
    x.write("home/src/mine.txt", "m")
    own_tab(context)
    x.select("left", "mine.txt")


@app_step("the session selects 2 items in it")
def us20_8b(context):
    x = context.ui
    context.view_before = user_view(x, context.tab)
    context.answer = ask(context.s, "select_items", tab=context.tab,
                         paths=[real(x.path(f"home/shared/{n}")) for n in ("one.txt", "two.txt")])


@app_step("they are selected in that tab, and the selection of the user is unchanged")
def us20_8c(context):
    x = context.ui
    r = context.answer
    assert not r.get("isError") and r["json"] == {"selected": 2}, r

    def check():
        _, t = tab_by_id(x, context.tab)
        return sorted(os.path.basename(p) for p in t.get("selected") or []) == ["one.txt", "two.txt"]
    eventually(check, "2 items are selected in the tab of the session")
    assert user_view(x, context.tab) == context.view_before, (context.view_before, user_view(x, context.tab))


@app_step("the session puts 2 items on the stack")
def us20_9b(context):
    x = context.ui
    werf_open(context)
    context.s = the_session(context)
    x.write("home/src/s1.txt", "1")
    x.write("home/src/s2.txt", "2")
    context.answer = ask(context.s, "add_to_stack",
                         paths=[real(x.path(f"home/src/{n}")) for n in ("s1.txt", "s2.txt")])


@app_step('both are on the boat with the mark "Claude"')
def us20_9c(context):
    x = context.ui
    r = context.answer
    assert not r.get("isError") and r["json"] == {"added": 2}, r
    b = ui3.wait_boat(x, lambda b: len(b["items"]) == 2, "2 items on the boat")
    assert all(i["byClaude"] for i in b["items"]), b
    ui3.open_boat_panel(x)
    items = eventually(lambda: ui3.boat_items(x) if len(ui3.boat_items(x)) == 2 else None, "2 rows in the panel")
    for name, node in items.items():
        assert any(T("boat.byClaude") in t for t in x.texts_of(node)), (name, x.texts_of(node))


@app_step('1 item of the user and 1 item with the mark "Claude" are on the boat')
def us20_10a(context):
    x = context.ui
    x.write("home/src/mine.txt", "m")
    x.write("home/src/theirs.txt", "t")
    werf_open(context)
    context.s = tab_session(context)
    x.select("left", "mine.txt")
    x.pick(x.row("left", "mine.txt"), command="cmd.putOnBoat")
    ui3.wait_boat(x, lambda b: len(b["items"]) == 1, "the item of the user is on the boat")
    r = ask(context.s, "add_to_stack", paths=[real(x.path("home/src/theirs.txt"))])
    assert not r.get("isError"), r
    ui3.wait_boat(x, lambda b: len(b["items"]) == 2, "2 items on the boat")
    x.go("left", x.path("home/Documents/B"))


@app_step("Werf names the item of Claude first, and the user can leave it out")
def us20_10c(context):
    x = context.ui
    x.says(T("boat.check.title.one"), 8)
    ticks = eventually(lambda: x.all(prefix="boat.check:"), "the ticks of the list")
    order = sorted(ticks, key=lambda n: x.frame(n)[1])
    assert order[0].ident == "boat.check:theirs.txt", [n.ident for n in order]
    x.click(x.get(ident="boat.check:theirs.txt"))
    x.click(x.get(ident="boat.check.move"))
    eventually(lambda: x.path("home/Documents/B/mine.txt").exists(), "the item of the user is moved", 10)
    time.sleep(1.0)
    assert x.path("home/src/theirs.txt").exists() and not x.path("home/Documents/B/theirs.txt").exists()


@app_step("the session asks for something outside the seven tools, such as emptying the Trash")
def us20_11b(context):
    x = context.ui
    werf_open(context)
    context.s = the_session(context)
    x.write(".werf-test-trash/old.txt", "old")
    context.files_before = x.files("home", ".werf-test-trash")
    context.answer = ask(context.s, "empty_trash")


@app_step("it is refused with the reason, and nothing is changed")
def us20_11c(context):
    refused(context.answer, "ans.noTool")
    unchanged(context, "home", ".werf-test-trash")


@app_step("the notice of a plan with 5 files is shown, and another program changes 1 of them")
def us20_12a(context):
    x = context.ui
    propose(context)
    x.path("home/src/p3.txt").write_text("changed by another program, and longer than before")
    time.sleep(0.8)


@app_step("the user opens the plan and presses Enter")
def us20_12b(context):
    open_plan(context)
    time.sleep(0.8)
    context.ui.key("return")


@app_step("4 files are moved, and the changed one is skipped and named to the user and the session")
def us20_12c(context):
    x = context.ui
    moved(context, [n for n in PLAN_FILES if n != "p3.txt"])
    time.sleep(0.5)
    assert x.path("home/src/p3.txt").read_text().startswith("changed by another")
    assert not x.path("home/dst/Archive/p3.txt").exists()
    eventually(lambda: "p3.txt" in outside_panes(x) and T("reason.changed") in outside_panes(x),
               "the result names p3.txt with the reason, outside the panes", 8)
    j = plan_result(context)
    states = {st["n"]: st["state"] for st in j["steps"]}
    assert states == {1: "done", 2: "done", 3: "skipped", 4: "done", 5: "done"}, j
    assert [st for st in j["steps"] if st["n"] == 3][0].get("reason"), j


@app_step("the ghost files of a session's plan are shown, and the setting for screen sharing and access tools is off")
def us20_14a(context):
    us20_4a(context)
    context.ui.settings(realInput=False)


@app_step("another program sends an Enter")
def us20_14b(context):
    context.ui.key("return")


@app_step("the plan does not run, and Werf says why")
def us20_14c(context):
    context.ui.says(T("plan.notReal").split(".")[0], 8)
    unchanged(context)
    still_waits(context.s, context.tag, 0.2)


@app_step("the session shows a plan that moves a file into the folder with Werf's own data")
def us20_15b(context):
    x = context.ui
    werf_open(context)
    context.s = the_session(context)
    x.write("home/src/in.txt", "i")
    x.mkdir("config")
    context.files_before = x.files("home/src", "home/dst")
    context.tag = send_plan(context.s, [{"kind": "move", "from": real(x.path("home/src/in.txt")),
                                         "to": real(x.path("config")) + "/in.txt"}])
    context.answer = plan_answer(context.s, context.tag, 30)
    context.plan_from, context.plan_to = x.path("home/src/in.txt"), x.path("config/in.txt")
    assert not x.path("config/in.txt").exists() and x.path("home/src/in.txt").exists()


@app_step("a session shows a plan of 51 steps, and 1 of them copies a file to a folder that is a link to a cloud "
          "folder")
def us20_16a(context):
    x = context.ui
    x.mkdir("home/cloud", "home/src")
    link = x.path("home/dst/to-cloud")
    x.mkdir("home/dst")
    os.symlink(real(x.path("home/cloud")), link)
    werf_open(context, cloud=[{"name": "Cloud", "folder": real(x.path("home/cloud")), "onlineOnly": []}])
    context.s = tab_session(context)
    folders = ["home/dst/Alpha", "home/dst/Bravo", "home/dst/Charlie"]
    steps = []
    x.mkdir(*folders)
    for i in range(50):
        name = f"f{i:02d}.txt"
        x.write(f"home/src/{name}", name)
        steps.append({"kind": "move", "from": real(x.path(f"home/src/{name}")),
                      "to": real(x.path(folders[i % 3])) + "/" + name})
    x.write("home/src/up.txt", "up")
    steps.append({"kind": "copy", "from": real(x.path("home/src/up.txt")),
                  "to": real(x.path("home/dst")) + "/to-cloud/up.txt"})
    context.tag = send_plan(context.s, steps)
    time.sleep(2.0)
    early = [r for r in context.s.results() if r.get("id") == context.tag]
    assert not early or not early[-1].get("isError"), f"the plan with a copy step is refused: {early[-1]}"


@app_step("the user opens the plan")
def us20_16b(context):
    open_plan(context)


@app_step("every folder that items leave or go to is named, without scrolling")
def us20_16c(context):
    x = context.ui
    wx, wy, ww, wh = macax.frame(macax.attr(x.app.el, "AXMainWindow") or macax.attr(x.app.el, "AXWindows")[0])

    def in_scroll_areas(n):
        """Inside every scroll area that holds it: a part scrolled out of an inner list is not in view."""
        fx, fy, w, h = x.frame(n)
        for area in x.all(role="AXScrollArea"):
            if any(m.ident == n.ident and x.frame(m) == (fx, fy, w, h) for m in macax.nodes(area.el)):
                ax, ay, aw, ah = x.frame(area)
                if not (fx >= ax - 1 and fy >= ay - 1 and fx + w <= ax + aw + 1 and fy + h <= ay + ah + 1):
                    return False
        return True

    def check():
        parts = x.all(prefix="ghost.plan.")
        missing = []
        for name in ("src", "Alpha", "Bravo", "Charlie", "cloud"):
            hits = [n for n in parts if any(name in t for t in x.texts_of(n))]
            inside = []
            for n in hits:
                fx, fy, w, h = x.frame(n)
                if w > 0 and h > 0 and fx >= wx - 1 and fy >= wy - 1 and fx + w <= wx + ww + 1 \
                        and fy + h <= wy + wh + 1 and in_scroll_areas(n):
                    inside.append(n)
            if not inside:
                missing.append(name)
        assert not missing, f"not named in view: {missing}; the parts: {plan_parts(x)}"
        return True
    eventually(check, "every folder is named", 8, 0.5)


@app_step('the cloud folder has the mark "leaves the Mac"')
def us20_16d(context):
    x = context.ui
    leaves = T("plan.leavesMac")

    def part(ident):
        return " ".join(t for n in x.all(ident=ident) for t in x.texts_of(n))

    def check():
        marked = [n.ident.rsplit(":", 1)[1] for n in x.all(prefix="ghost.plan.mark:")
                  if leaves in " ".join(x.texts_of(n))]
        return len(set(marked)) == 1 and "cloud" in part(f"ghost.plan.folder:{marked[0]}")
    eventually(check, f"the mark {leaves!r} at the cloud folder and at no other; parts: {plan_parts(x)}", 5)


def one_move(context, s, name):
    x = context.ui
    x.write(f"home/src/{name}", name)
    return send_plan(s, [{"kind": "move", "from": real(x.path(f"home/src/{name}")),
                          "to": real(x.path("home/dst")) + "/" + name}], title=f"move {name}")


def waiting_plans(context, sessions, per):
    context.tags = []
    for i, s in enumerate(sessions):
        for j in range(per[i]):
            context.tags.append((s, one_move(context, s, f"w{i}-{j}.txt")))
            time.sleep(0.6)


def all_wait(context):
    for s, tag in context.tags:
        got = [r for r in s.results() if r.get("id") == tag]
        assert not got or (got[-1].get("json") or {}).get("state") == "waiting", got[-1]


@app_step("10 plans wait, at most 3 of each session")
def us20_17a(context):
    x = context.ui
    werf_open(context)
    context.sessions = [tab_session(context, f"session-{i}") for i in range(1, 6)]
    waiting_plans(context, context.sessions[:4], (3, 3, 3, 1))
    time.sleep(1.0)
    all_wait(context)
    context.files_before = x.files("home/src", "home/dst")


@app_step("another session shows a plan")
def us20_17b(context):
    s = context.sessions[4]
    context.answer = plan_answer(s, one_move(context, s, "w-more.txt"), 15)
    context.files_before = context.ui.files("home/src", "home/dst")


@app_step("it is refused with the reason, and the 10 plans still wait")
def us20_17c(context):
    refused(context.answer, "ans.waitAll")
    all_wait(context)
    # The 10 are still there: the fourth session has only 1 plan waiting, and is refused for the total too.
    refused(plan_answer(context.sessions[3], one_move(context, context.sessions[3], "w-again.txt"), 15),
            "ans.waitAll")
    context.files_before = context.ui.files("home/src", "home/dst")
    all_wait(context)
    unchanged(context)


@app_step("a session shows a plan that moves a file to a name that is taken")
def us20_18a(context):
    x = context.ui
    x.write("home/src/a.txt", "new a")
    x.write("home/dst/a.txt", "old a")
    werf_open(context)
    context.s = tab_session(context)
    context.files_before = x.files("home/src", "home/dst")
    context.tag = send_plan(context.s, [{"kind": "move", "from": real(x.path("home/src/a.txt")),
                                         "to": real(x.path("home/dst/a.txt"))}])
    wait_plan_notice(x)


@app_step("nothing runs before the clash has a choice")
def us20_18c(context):
    x = context.ui
    eventually(lambda: x.all(prefix="ghost.skip"), "a choice for the clash is offered")
    assert not macax.enabled(x.get(ident="ghost.go").el), "Make it real can be pressed without a choice"
    unchanged(context)
    still_waits(context.s, context.tag, 0.2)


@app_step("a disk without a Trash")
def us20_23a(context):
    stand(context)
    context.ui.disk("usb", trash=False)


@app_step("a session shows a plan that moves one file there to the Trash and replaces another")
def us20_23b(context):
    x = context.ui
    x.write("usb/gone.txt", "to the trash")
    x.write("usb/same.txt", "old on the disk")
    x.write("home/src/same.txt", "new from the Mac")
    werf_open(context)
    context.s = tab_session(context)
    context.files_before = x.files("home/src", "usb")
    context.tag = send_plan(context.s, [
        {"kind": "trash", "from": real(x.path("usb/gone.txt"))},
        {"kind": "move", "from": real(x.path("home/src/same.txt")), "to": real(x.path("usb/same.txt"))}])
    time.sleep(1.5)


@app_step("both files are unchanged, and the result names them with the reason")
def us20_23c(context):
    x = context.ui
    # A plan of a session never replaces on a disk without a Trash (6.2): when the clash asks, only skip is left.
    if x.all(ident="ghost.go") and not macax.enabled(x.get(ident="ghost.go").el):
        assert not [n for n in x.all(prefix="ghost.replace") if macax.enabled(n.el)], \
            "Replace is offered on a disk without a Trash"
        x.click(x.all(prefix="ghost.skip")[0])
        eventually(lambda: macax.enabled(x.get(ident="ghost.go").el), "Make it real can be pressed")
        x.key("return")
    j = plan_result(context)
    time.sleep(0.8)
    unchanged(context, "home/src", "usb")
    assert all(st["state"] in ("skipped", "failed") and st.get("reason") for st in j["steps"]), j
    reason = T("reason.noTrash", disk="\0").split("\0")[1].strip()
    eventually(lambda: all(part in outside_panes(x) for part in ("gone.txt", "same.txt", reason)),
               "the result names both files with the reason, outside the panes", 8)


@app_step("a plan of a session waits")
def us20_24a(context):
    x = context.ui
    werf_open(context)
    context.s = warp(context)
    refused(ask(context.s), "ans.notAllowed")
    button(x, "allow.yes")
    answered_look(ask(context.s))
    context.steps = moves(context)
    context.files_before = x.files("home/src", "home/dst")
    context.tag = send_plan(context.s, context.steps)
    wait_plan_notice(x)


@app_step("the session is told that the plan is cancelled, and no file is changed")
def us20_24c(context):
    r = plan_answer(context.s, context.tag, 15)
    assert (r.get("json") or {}).get("state") == "cancelled" or r.get("text") == T("ans.cancelled"), r
    unchanged(context)


@app_step("3 plans of one session wait")
def us20_25a(context):
    x = context.ui
    werf_open(context)
    context.s = tab_session(context)
    waiting_plans(context, [context.s], (3,))
    time.sleep(1.0)
    all_wait(context)


@app_step("that session shows a fourth plan")
def us20_25b(context):
    context.answer = plan_answer(context.s, one_move(context, context.s, "fourth.txt"), 15)


@app_step("it is refused with the reason")
def us20_25c(context):
    refused(context.answer, "ans.waitOwn")


@app_step("a session has a tab of its own that is not active")
def us20_19a(context):
    own_tab(context)
    _, t = tab_by_id(context.ui, context.tab)
    assert not t.get("front"), t


@app_step("the session sorts that tab by size")
def us20_19b(context):
    x = context.ui
    context.view_before = user_view(x, context.tab)
    context.answer = ask(context.s, "set_view", tab=context.tab, sort={"column": "size", "ascending": False})


@app_step("the tab is sorted by size, and the tabs of the user are unchanged")
def us20_19c(context):
    x = context.ui
    r = context.answer
    assert not r.get("isError") and r["json"] == {"done": True}, r

    def check():
        _, t = tab_by_id(x, context.tab)
        return t.get("sort") == {"column": "size", "ascending": False}
    eventually(check, "the tab of the session is sorted by size")
    assert user_view(x, context.tab) == context.view_before, (context.view_before, user_view(x, context.tab))


@app_step("the session selects an item in a tab of the user")
def us20_20b(context):
    x = context.ui
    werf_open(context)
    context.s = the_session(context)
    x.write("home/src/kept.txt", "k")
    x.write("home/src/aimed.txt", "a")
    x.go("left", x.path("home/src"))
    x.select("left", "kept.txt")
    j = answered_look(ask(context.s))
    tab = [t for t in j["panes"]["left"]["tabs"] if t.get("front")][0]
    assert tab.get("owner") == "user", tab
    context.answer = ask(context.s, "select_items", tab=tab["id"], paths=[real(x.path("home/src/aimed.txt"))])
    context.expected = ("left", ["kept.txt"], "ans.userTab")


@app_step("it is refused with the reason, and the selection is unchanged")
def us20_20c(context):
    x = context.ui
    side, names, key = context.expected
    refused(context.answer, key)
    time.sleep(0.8)
    assert sorted(x.pane(side).get("selected", [])) == names, x.pane(side)


@app_step("the user has clicked the tab of a session, so it is in the active pane")
def us20_21a(context):
    x = context.ui
    own_tab(context)
    n = [i for i, t in enumerate(pane_tabs(x, "right"), 1) if t.get("id") == context.tab][0]
    x.click(x.get(ident=f"right:tab:{n}"))
    x.wait_state(lambda s: s["panes"]["right"].get("active") and
                 real(s["panes"]["right"].get("folder")) == real(x.path("home/shared")),
                 "the tab of the session is in view in the active pane")


@app_step("the session selects an item there")
def us20_21b(context):
    x = context.ui
    before = sorted(x.pane("right").get("selected", []))
    context.expected = ("right", before, "ans.inUse")
    context.answer = ask(context.s, "select_items", tab=context.tab, paths=[real(x.path("home/shared/two.txt"))])


@app_step("the ghost files of one plan are shown, and a second plan waits")
def us20_22a(context):
    x = context.ui
    us20_4a(context)
    context.tag2 = one_move(context, context.s, "second.txt")
    context.second = eventually(lambda: notices_with(x, "move second.txt", "plan.look"),
                                "the notice of the second plan", 8)[0]


@app_step("the user opens the notice of the second plan")
def us20_22b(context):
    x = context.ui
    n = eventually(lambda: notices_with(x, "move second.txt", "plan.look"), "the notice of the second plan")[0]
    x.click(n[1]["buttons"]["plan.look"])


@app_step("the first plan stays open, and Werf says that it needs a decision first")
def us20_22c(context):
    x = context.ui
    x.says(T("msg.planOpen"), 8)
    assert x.all(ident="ghost.go"), "the first plan is closed"
    names = ghost_names(x)
    assert set(PLAN_FILES) <= set(names) and "second.txt" not in names, names
    still_waits(context.s, context.tag, 0.2)
    still_waits(context.s, context.tag2, 0.2)
