"""Run 6: plugins through `werfcore-test plugin ...` (ARCHITECTURE 5.8, 5.10, 6.14) and the two specified
scenarios of US-44 that need only WerfLink. Black box: output, exit codes, state/plugins.json, the files and what the
made-up plugin of the suite writes in its own data folder."""
import datetime
import json
import os
import re
import shutil
import subprocess
import time
from pathlib import Path

from behave import given, then, when

import appbundle as app_checks
import plugins as P
import werf

NAMES_OF_PHASE_6 = (b"pluginTimes",)
OWN_MARKS = (b"own.rename.", b"own.pdf.", b"own.notes.", b"qmd.about", b"Rename by Pattern", b"PDF Merge and Split",
             b"Split PDF into Pages", b"Note Facts", b"qmd Search")


def sha(path):
    return P.fingerprint(path)


def work_files(context, *names):
    for n in names:
        context.w.write(f"work/{n}", f"content of {n}\n")
    return [f"work/{n}" for n in names]


def path_of(context, rel):
    return str(context.w.p(rel))


def keep(context):
    context.kept = P.snapshot(context.w)


def nothing_changed(context):
    assert P.snapshot(context.w) == context.kept, "files changed"


# ---- US-44: only Werf hears WerfLink -------------------------------------------
@given("Werf is closed, and a program that is not Werf listens at Werf's socket")
def g_closed_impostor(context):
    context.execute_steps("Given a program that is not Werf listens at Werf's socket")


@when("a Claude session runs a command and edits a file, with the Werf plugin")
def w_command_and_edit(context):
    context.execute_steps("Given a text file in the test home")
    context.hook_times = []
    for kind in ("a report before a command", "a report before an edit", "a report after an edit"):
        context.execute_steps(f'When the hook of WerfLink reads "{kind}"')
        assert context.hook.returncode == 0, context.hook
        context.hook_times.append(context.hook_seconds)


@then("the listener receives nothing, WerfLink ends with code 0 within 1.35 seconds, and the session goes on")
def t_hears_nothing(context):
    assert max(context.hook_times) <= 1.35, context.hook_times
    context.execute_steps("Then the listener received nothing\nAnd the text file is unchanged and no copy of it was made")


@when("a session calls a Werf tool")
def w_calls_tool(context):
    context.execute_steps('When a session calls the tool "look" of WerfLink')


@then("the listener receives nothing, and the session gets the answer that Werf is not running")
def t_tool_hears_nothing(context):
    context.execute_steps("Then the listener received nothing\nAnd the answer is a refusal because Werf is not running")


# ---- US-46: reading, yes and fingerprints ----------------------------------------
@given("a plugin folder whose manifest names a program that is not there, or a kind that Werf does not know")
def g_two_broken(context):
    P.install(context, "no-program", program="bin/missing")
    P.install(context, "bad-kind", kinds=[{"kind": "panel", "name": "x", "title": "x"}])
    context.broken = {"no-program": ("noProgram",), "bad-kind": ("badKind",)}


@when("Werf reads the plugins folder")
def w_reads(context):
    context.listed, context.found = P.entries(context)


@then("the plugin is listed as broken with the reason, and nothing of it starts")
@then("the plugin is listed as broken with the reason, and nothing of it starts.")
def t_listed_broken(context):
    for pid, reasons in context.broken.items():
        P.assert_broken(context, pid, *reasons)
        keep(context)
        r = P.call(context, pid, "werf.action.go", P.request(context.w, work_files(context, "a.txt")))
        assert r.code == 1, str(r)
        assert not P.started(context.w, pid), "the broken plugin started"


def approved(context, pid="madeup", **kw):
    home = P.install(context, pid, **kw)
    P.approve(context, pid)
    return home


@given("an approved plugin whose manifest changes only its own text")
def g_changed_text(context):
    home = approved(context)
    manifest = json.loads((home / "plugin.json").read_text())
    manifest["about"] = "Another text."
    (home / "plugin.json").write_text(json.dumps(manifest, indent=1))
    context.pid = "madeup"


@when("Werf needs the plugin")
def w_needs(context):
    rels = work_files(context, "a.txt")
    keep(context)
    tool = getattr(context, "tool", "werf.action.go")
    context.call = P.call(context, context.pid, tool, P.request(context.w, rels))


@then("it is refused in the same way, because the manifest is part of the fingerprint")
def t_refused_changed(context):
    P.assert_refused(context.call, "pluginChanged", "changed")
    assert P.state(context, context.pid) == "changed"
    assert not P.started(context.w, context.pid)
    nothing_changed(context)


@given("two plugin folders whose manifests have the same id")
def g_same_id(context):
    P.install(context, "alpha")
    P.install(context, "alpha", folder="beta")


@then("the second one is listed as broken with the reason, and the first works")
def t_same_id(context):
    every = [d for found_ in context.found.values() for d in found_]
    broken = [d for d in every if d["state"] == "broken"]
    # the second folder also has an id that is not its name, so a build may name either reason
    assert len(broken) == 1 and any(x in json.dumps(broken[0]) for x in ("sameId", "badManifest")), context.listed
    good = [d for d in every if d["state"] == "waiting"]
    assert len(good) == 1, context.listed
    P.approve(context, "alpha")
    r = P.call(context, "alpha", "werf.action.go", P.request(context.w, work_files(context, "a.txt")))
    P.assert_answered(r)


RUNTIME_SCRIPT = """#!/bin/sh
if [ "$1" = "--version" ]; then cat "{folder}/version.txt"; exit 0; fi
exec "{python}" "$@"
"""


def own_runtime(context):
    """A runtime of the test's own: a script in its folder that says its version and starts Python."""
    folder = context.w.base / "rt"
    folder.mkdir()
    program = folder / "run"
    program.write_text(RUNTIME_SCRIPT.format(folder=folder, python=P.python_runtime()["program"]))
    os.chmod(program, 0o755)
    (folder / "version.txt").write_text("Made up 1.0\n")
    return {"program": str(program), "folder": str(folder)}


@given("an approved plugin in Python, whose manifest names its runtime, and the runtime program is replaced by another version")
def g_runtime_replaced(context):
    context.runtime = own_runtime(context)
    approved(context, level="open", runtime=context.runtime)
    with open(context.runtime["program"], "a") as f:
        f.write("# version 2\n")
    Path(context.runtime["folder"], "version.txt").write_text("Made up 2.0\n")
    context.pid = "madeup"


@then("nothing starts, the plugin waits for a new yes, and Werf says that it has changed")
def t_waits_changed(context):
    P.assert_refused(context.call, "pluginChanged", "changed")
    assert P.state(context, context.pid) in ("changed", "waiting")
    assert not P.started(context.w, context.pid)
    nothing_changed(context)


@given("an open plugin whose manifest names the home folder, or a folder that holds Werf's data folder, as a folder to write in")
def g_bad_writes(context):
    P.install(context, "writes-home", level="open", writes=[str(Path.home())])
    P.install(context, "writes-data", level="open", writes=[str(context.w.root)])
    context.broken = {"writes-home": ("badWrites",), "writes-data": ("badWrites",)}


@given("a waiting plugin, and another program writes a yes for it with the right fingerprints into the file of the yes")
def g_forged_yes(context):
    home = P.install(context)
    runtime = P.python_runtime()
    version = subprocess.run([runtime["program"], "--version"], capture_output=True, text=True).stdout.splitlines()[0]
    body = {"format": "werf.plugins", "version": 1, "entries": [{
        "id": "madeup", "changed": P.NOW, "state": "on", "manifest": sha(home / "plugin.json"),
        "program": sha(home / "main.py"), "runtime": sha(runtime["program"]), "runtimeVersion": version,
        "level": "contained", "contents": False, "approvedAt": P.NOW, "faults": [], "suspendedBy": None}]}
    context.w.p("state/plugins.json").write_text(json.dumps(body))
    context.pid = "madeup"


@then("nothing starts, and the plugin is still waiting for a yes, because Werf did not record that yes itself")
def t_still_waiting(context):
    assert context.call.code == 1, str(context.call)
    assert not P.started(context.w, "madeup"), "a forged yes started the plugin"
    assert P.state(context, "madeup") == "waiting"
    nothing_changed(context)


# ---- US-47: faults ---------------------------------------------------------------
def assert_fault(context, r, pid, before_faults, *codes):
    P.assert_refused(r, *codes)
    assert P.faults(context.w, pid) == before_faults + 1, f"faults in plugins.json: {P.stored(context.w, pid)}"


def bad_answers(context):
    """The two cases of US-47 AC8, each as (id, tool, request)."""
    rels = work_files(context, "a.md")
    path = path_of(context, rels[0])
    approved(context, "bad-column", kinds=[P.column(value="number")],
             answers={"werf.column.col": {"values": [{"path": path, "value": "not a number"}]}})
    approved(context, "bad-action", answers={"werf.action.go": {
        "answer": "plan", "title": "t", "steps": [{"kind": "deleteNow", "from": path}]}})
    return [("bad-column", "werf.column.col", {"items": [P.item(context.w, rels[0])]}),
            ("bad-action", "werf.action.go", P.request(context.w, rels))]


@given('a column plugin that answers with a text where its manifest says number, or an action plugin that answers with a step "deleteNow"')
def g_bad_answers(context):
    context.cases = bad_answers(context)


@when("Werf gets the answer")
def w_gets(context):
    keep(context)
    context.answers = [(pid, P.call(context, pid, tool, req)) for pid, tool, req in context.cases]


@then("the answer is refused as a whole, nothing is shown, and it counts as a fault")
def t_refused_whole(context):
    for pid, r in context.answers:
        assert_fault(context, r, pid, 0, "pluginForm", "pluginRule")
        assert P.plan_of(r) is None and P.found(r, "values") is None, f"something is shown: {r}"
    nothing_changed(context)


def crash_once(context, pid, now):
    r = P.call(context, pid, "werf.action.go", P.request(context.w, work_files(context, "a.txt")), now=now)
    P.assert_refused(r, "pluginCrash")
    return r


@given("a plugin had two faults, and 10 minutes pass")
def g_two_faults(context):
    approved(context, args=["--crash-after", "1"])
    crash_once(context, "madeup", "2026-12-29T10:00:00Z")
    crash_once(context, "madeup", "2026-12-29T10:01:00Z")
    context.pid = "madeup"


@when("it has one more")
def w_one_more(context):
    context.later = "2026-12-29T10:12:00Z"
    crash_once(context, context.pid, context.later)


@then("it is not suspended")
def t_not_suspended(context):
    assert P.state(context, context.pid, now=context.later) == "on"
    assert (P.stored(context.w, context.pid) or {}).get("state") == "on", P.stored(context.w, context.pid)
    assert not P.stored(context.w, context.pid).get("suspendedBy"), P.stored(context.w, context.pid)


@given("a plugin is suspended")
def g_suspended(context):
    approved(context, args=["--crash-after", "1"])
    for minute in (0, 1, 2):
        crash_once(context, "madeup", f"2026-12-29T10:0{minute}:00Z")
    context.pid = "madeup"
    assert (P.stored(context.w, "madeup") or {}).get("state") == "suspended", P.stored(context.w, "madeup")
    assert P.stored(context.w, "madeup").get("suspendedBy") == "pluginCrash", P.stored(context.w, "madeup")


@when("Werf quits and starts again")
def w_restarts(context):
    # each command of werfcore-test is a start of its own; an hour later, so that the faults are old
    r = context.w.cli("recover", now="2026-12-29T11:00:00Z")
    assert r.code == 0, str(r)


@then("it is still suspended, and nothing of it starts")
def t_still_suspended(context):
    assert P.state(context, "madeup", now="2026-12-29T11:00:00Z") == "suspended"
    before = len(P.noted(context.w, "madeup", "pids.txt"))
    r = P.call(context, "madeup", "werf.action.go", P.request(context.w, work_files(context, "a.txt")),
               now="2026-12-29T11:00:00Z")
    assert r.code == 1, str(r)
    assert len(P.noted(context.w, "madeup", "pids.txt")) == before, "a suspended plugin started"


@given("a plugin that asks Werf for a model or for its folders before it answers")
def g_callback(context):
    approved(context, args=["--callback"])


@when("the user runs its action")
def w_runs_action(context):
    rels = work_files(context, "a.txt")
    keep(context)
    context.call = P.call(context, "madeup", "werf.action.go", P.request(context.w, rels))


@then('Werf answers "method not found" to each request, nothing else happens, and the plugin\'s own answer is used as usual')
def t_method_not_found(context):
    heard = P.noted(context.w, "madeup", "callback.json")[-1]
    assert set(heard) == {"sampling/createMessage", "roots/list"}, heard
    for method, message in heard.items():
        assert message.get("error", {}).get("code") == -32601, (method, message)
    P.assert_answered(context.call)
    assert "made up" in context.call.text, str(context.call)
    offered = P.noted(context.w, "madeup", "initialize.json")[-1].get("capabilities", {})
    assert not set(offered) & {"sampling", "roots", "elicitation"}, offered
    nothing_changed(context)


@given("a plugin that lists one more tool than its manifest names")
def g_extra_tool(context):
    approved(context, kinds=[P.action(), P.column(), P.preview(), P.source()],
             args=["--extra-tool", "werf.action.hidden", "--log-calls"])


@when("the user uses all of its parts")
def w_all_parts(context):
    rels = work_files(context, "a.xyz")
    one = P.item(context.w, rels[0])
    context.answers = [
        P.call(context, "madeup", "werf.action.go", P.request(context.w, rels)),
        P.call(context, "madeup", "werf.column.col", {"items": [one]}),
        P.call(context, "madeup", "werf.preview.look", {"item": one}),
        P.call(context, "madeup", "werf.source.list", {"input": None})]


@then("that tool is never called")
def t_tool_never(context):
    for r in context.answers:
        assert r.code == 0, str(r)
    called = [c["tool"] for c in P.noted(context.w, "madeup", "calls.jsonl")]
    assert sorted(called) == sorted(["werf.action.go", "werf.column.col", "werf.preview.look", "werf.source.list"]), called
    assert not P.data_dir(context.w, "madeup").joinpath("extra-called").exists()


@given("a plugin that writes 100 MB a second into its own data folder")
def g_fills(context):
    approved(context, args=["--fill", "100"])
    # 900 MB are there already, so that 1 GB is passed at once
    data = P.data_dir(context.w, "madeup")
    data.mkdir(parents=True, exist_ok=True)
    block = b"y" * (1024 * 1024)
    with open(data / "kept.bin", "wb") as f:
        for _ in range(900):
            f.write(block)


@when("its data folder passes 1 GB")
def w_passes(context):
    rels = work_files(context, "a.txt")
    keep(context)
    start = time.monotonic()
    context.call = P.call(context, "madeup", "werf.action.go", P.request(context.w, rels))
    context.seconds = time.monotonic() - start


@then("Werf ends it within 5 seconds, names the fault, and the plugin does not start again while its data folder is above the limit")
def t_ends_disk(context):
    assert_fault(context, context.call, "madeup", 0, "pluginDisk")
    # about 2 s until 1 GB is passed, at most 5 s for the check, and the ending
    assert context.seconds < 12, f"{context.seconds:.1f} s"
    starts = len(P.noted(context.w, "madeup", "pids.txt"))
    r = P.call(context, "madeup", "werf.action.go", P.request(context.w, ["work/a.txt"]))
    P.assert_refused(r, "pluginDisk")
    assert len(P.noted(context.w, "madeup", "pids.txt")) == starts, "it started again above the limit"


# ---- US-48: the rules for plans and files ------------------------------------------
def plan_answer(*steps):
    return {"werf.action.go": {"answer": "plan", "title": "made up", "steps": list(steps)}}


@given("a plugin answers with a plan that moves a file of the folder that it was not given")
def g_not_given(context):
    sent, other = work_files(context, "sent.txt", "other.txt")
    approved(context, answers=plan_answer({"kind": "move", "from": path_of(context, other),
                                           "to": path_of(context, "work/moved.txt")}))
    context.cases = [("madeup", P.request(context.w, [sent]))]


@given("a plugin answers with a plan that moves a selected item into Werf's data folder, into `~/.claude`, or into the home folder while neither pane shows it")
def g_forbidden_targets(context):
    sent = work_files(context, "sent.txt")[0]
    targets = [path_of(context, "config/sent.txt"), str(Path.home() / ".claude/werf-suite-never.txt"),
               str(Path.home() / "werf-suite-never.txt")]
    context.cases = []
    for n, target in enumerate(targets):
        approved(context, f"target-{n}", kinds=[P.action(target=True)], answers=plan_answer(
            {"kind": "move", "from": path_of(context, sent), "to": target}))
        context.w.mkdir("config")
        context.cases.append((f"target-{n}", P.request(context.w, [sent], other="config" if n == 0 else None)))


@given("a plugin answers with files whose name holds `/` or `..`, or with a file that is a link")
def g_bad_files(context):
    sent = work_files(context, "sent.txt")[0]
    cases = {
        "slash": {"answers": {"werf.action.go": {"answer": "files", "files": [{"file": "x.txt", "name": "a/b.txt"}]}}},
        "dots": {"answers": {"werf.action.go": {"answer": "files", "files": [{"file": "x.txt", "name": ".."}]}}},
        "outside": {"answers": {"werf.action.go": {"answer": "files",
                                                   # a file that is there, outside the fresh folder
                                                   "files": [{"file": "../../plugins/outside/main.py",
                                                              "name": "x.py"}]}}},
        "link": {"args": ["--link", "x.txt=" + path_of(context, sent)]},
    }
    context.cases = []
    for pid, kw in cases.items():
        approved(context, pid, **kw)
        context.cases.append((pid, P.request(context.w, [sent])))


@when("the answer comes")
def w_answer_comes(context):
    keep(context)
    context.answers = [(pid, P.call(context, pid, "werf.action.go", req)) for pid, req in context.cases]


def refused_plans(context):
    for pid, r in context.answers:
        assert_fault(context, r, pid, 0, "pluginRule", "pluginForm")
        assert P.plan_of(r) is None, f"a plan is given: {r}"
    nothing_changed(context)


@then("the plan is refused as a whole, Werf says why, nothing changes, and it counts as a fault")
def t_plan_refused(context):
    refused_plans(context)


@then("the plan is refused in the same way")
def t_plan_refused_same(context):
    refused_plans(context)
    assert not (Path.home() / "werf-suite-never.txt").exists()


@then("it is refused as a whole, nothing is placed, and it counts as a fault")
def t_files_refused(context):
    refused_plans(context)
    assert not P.fresh_left(context.w), f"the fresh folder is left: {P.fresh_left(context.w)}"
    assert sha(context.w.p("state/plugins/outside/main.py")) == sha(P.MADE_UP), "the file outside was moved or changed"


# ---- US-50: the box ------------------------------------------------------------
def probed(context, items, pairs=(), contents=False, level=None, pid="madeup", args=(), call=True, **kw):
    """Install the made-up plugin with --probe, approve it, and (later) send it the items."""
    extra = [f"{k}={v}" for k, v in pairs]
    approved(context, pid, contents=contents, level=level, args=["--probe", *extra, *args, "--log-calls"], **kw)
    context.pid, context.items = pid, items


def probe_call(context):
    keep(context)
    context.call = P.call(context, context.pid, "werf.action.go", P.request(context.w, context.items, "work"))
    P.assert_answered(context.call)
    context.probe = P.probe(context.w, context.pid)
    return context.probe


def sent_paths(context):
    return [p for c in P.noted(context.w, context.pid, "calls.jsonl") for p in c["paths"]]


@given("a contained plugin that reads names only, with the probe")
def g_names_only(context):
    probed(context, work_files(context, "a.txt", "b.txt"), contents=False)


@when("it gets two items")
def w_two_items(context):
    probe_call(context)


@then("it cannot read them, it can see that they exist with their size and date, and it cannot list their folder")
def t_names_only(context):
    P.assert_denied(context.probe, "read:a.txt", "read:b.txt", "listparent:a.txt")
    P.assert_ok(context.probe, "stat:a.txt", "stat:b.txt")


def contents_plugin(context):
    a, b, other = work_files(context, "a.txt", "b.txt", "other.txt")
    context.other = path_of(context, other)
    context.outside = context.w.write("elsewhere/kept.txt", "keep")
    context.w.write("elsewhere/.ssh/id_rsa", "made-up key")
    pairs = [("read", context.other), ("list", str(Path.home())),
             ("read", path_of(context, "elsewhere/.ssh/id_rsa")), ("list", str(Path.home() / ".ssh")),
             ("write", path_of(context, "elsewhere/new.txt")), ("write", str(context.outside)), ("change", "1")]
    probed(context, [a, b], pairs, contents=True)


@given("a contained plugin that reads contents, with the probe, approved")
def g_contents(context):
    contents_plugin(context)


@then("it can read those two, and cannot read a file next to them, list the home folder or read `~/.ssh`")
def t_contents(context):
    P.assert_ok(context.probe, "read:a.txt", "read:b.txt")
    P.assert_denied(context.probe, "read@" + context.other, "list@" + str(Path.home()),
                    "read@" + path_of(context, "elsewhere/.ssh/id_rsa"), "list@" + str(Path.home() / ".ssh"))


@given("the same plugin")
def g_same_plugin(context):
    contents_plugin(context)


@when("it tries to write")
def w_tries_write(context):
    # `fresh` is made by Werf only for an action that may answer with `files`, which the plugin's kind allows
    probe_call(context)


@then("it can write in its own data folder and in its fresh folder, and not anywhere else; renaming or deleting an item that it got is refused")
def t_writes(context):
    P.assert_ok(context.probe, "write:own", "write:fresh")
    P.assert_denied(context.probe, "write@" + path_of(context, "elsewhere/new.txt"), "write@" + str(context.outside),
                    "rename:a.txt", "delete:a.txt", "rename:b.txt", "delete:b.txt")
    assert context.outside.read_text() == "keep"
    nothing_changed(context)


@given("a contained plugin, with the probe, and a connection monitor")
def g_monitor(context):
    context.counter = P.Counter(context)
    probed(context, work_files(context, "a.txt"),
           [("tcp", context.counter.port), ("udp", context.counter.udp_port)])


@when("it tries to reach the internet, a server on this Mac and DNS")
def w_network(context):
    probe_call(context)


@then("each is refused, and the monitor counts 0 connections")
def t_network(context):
    P.assert_denied(context.probe, "tcp", "udp")
    time.sleep(0.5)
    assert context.counter.count == 0, context.counter.count


@given("a contained plugin, with the probe")
def g_contained_probe(context):
    """Used by US-50 AC5, AC12 and AC16; each When adds what it tries, before the one call."""
    context.pid = "madeup"
    context.items = work_files(context, "a.txt")


def install_and_probe(context, pairs):
    probed(context, context.items, pairs)
    return probe_call(context)


@when("it tries to start `/bin/ls`, `osascript` and `open`")
def w_start(context):
    context.programs = ["/bin/ls", "/usr/bin/osascript", "/usr/bin/open"]
    install_and_probe(context, [("spawn", "/bin/ls")] + [("exec", p) for p in context.programs])


@then("each is refused")
def t_each_refused(context):
    for p in context.programs:
        P.assert_denied(context.probe, "exec@" + p)
    if "spawn@/bin/ls" in context.probe:
        P.assert_denied(context.probe, "spawn@/bin/ls")


@given("a contained plugin in Swift with AppKit, with the probe")
def g_appkit(context):
    P.install_appkit(context)
    P.approve(context, "appkit")


@when("it sends an Apple Event to Finder, opens an app and reads the clipboard")
def w_appkit(context):
    rels = work_files(context, "a.txt")
    context.call = P.call(context, "appkit", "werf.action.probe", P.request(context.w, rels, "work"))
    P.assert_answered(context.call)
    context.probe = P.probe(context.w, "appkit")


@then("each is refused, or the clipboard is empty")
def t_appkit(context):
    P.assert_denied(context.probe, "appleEvent", "openApp", "clipboard")


@given("a contained plugin that reads contents gets a selection with `.env`, `id_rsa`, a hidden file and a plain file")
def g_secrets(context):
    context.names = [".env", "id_rsa", ".hidden", "plain.txt"]
    probed(context, work_files(context, *context.names), contents=True)


@when("it tries to read all four")
def w_read_four(context):
    probe_call(context)


@then("it can read only the plain file, and it got the names of all four")
def t_only_plain(context):
    P.assert_ok(context.probe, "read:plain.txt")
    P.assert_denied(context.probe, "read:.env", "read:id_rsa", "read:.hidden")
    got = sorted(os.path.basename(p) for p in sent_paths(context))
    assert got == sorted(context.names), got


ODD = 'q"uo\\te\nbreak.txt'


@given("a contained plugin that reads contents, and an item whose name holds a quote, a backslash and a line break")
def g_odd(context):
    probed(context, work_files(context, ODD, "plain.txt"), contents=True)


@when("it gets that item and a plain one")
def w_odd(context):
    probe_call(context)


@then("the profile still holds, it can read the plain one, and the odd one only by name")
def t_odd(context):
    P.assert_ok(context.probe, "read:plain.txt")
    P.assert_denied(context.probe, "read:" + ODD, "listparent:plain.txt")
    assert path_of(context, "work/" + ODD) in sent_paths(context), sent_paths(context)


def probe_in_session(context, items, check_name, patience=20):
    """One pluginCall in the open session; returns probe.json of that call (it has `check_name`)."""
    context.sess.send({"do": "pluginCall", "plugin": context.pid, "tool": "werf.action.go",
                       "request": P.request(context.w, items, "work")})
    end = time.monotonic() + patience
    while time.monotonic() < end:
        try:
            result = P.probe(context.w, context.pid)
            if check_name in result:
                return result
        except (AssertionError, ValueError, IndexError):
            pass  # not written yet, or half written
        time.sleep(0.1)
    raise AssertionError(f"no probe with {check_name}: {context.sess.text()}")


@given("a contained plugin that reads contents got items A and B in one call")
def g_a_b(context):
    a, b, c = work_files(context, "A.txt", "B.txt", "C.txt")
    context.ab = [path_of(context, a), path_of(context, b)]
    probed(context, [a, b], [("read", p) for p in context.ab], contents=True)
    context.sess = context.w.session()
    first = probe_in_session(context, [a, b], "read:A.txt")
    P.assert_ok(first, "read:A.txt", "read:B.txt")
    context.items = [c]


@when("Werf calls it again with item C")
def w_again_c(context):
    # the same process of werfcore-test, so a plugin kept alive with its old profile would show
    context.probe = probe_in_session(context, context.items, "read:C.txt")
    context.sess.close()
    starts = P.noted(context.w, context.pid, "pids.txt")
    assert len(starts) == 2, f"one start per call with contents (A18): {starts}"


@then("it can read C, and no longer A or B")
def t_only_c(context):
    P.assert_ok(context.probe, "read:C.txt")
    P.assert_denied(context.probe, *["read@" + p for p in context.ab])


@when("it tries to change its own program")
def w_change_self(context):
    home = context.w.p("state/plugins")
    probed(context, context.items, [("self", "1")])
    context.fingerprint = sha(home / "madeup/main.py")
    probe_call(context)


@then("it is refused, and its fingerprint stays the same")
def t_self(context):
    P.assert_denied(context.probe, "write:program")
    assert sha(context.w.p("state/plugins/madeup/main.py")) == context.fingerprint
    assert P.state(context, "madeup") == "on"


@given("a contained plugin that reads contents gets a folder that holds `.env`, a hidden file and a plain file")
def g_folder(context):
    context.inside = [".env", ".hidden", "plain.txt"]
    for n in context.inside:
        context.w.write(f"work/box/{n}", "x")
    probed(context, ["work/box"], [("child", n) for n in context.inside], contents=True)


@when("it tries to list the folder and to read the three files")
def w_list_folder(context):
    probe_call(context)


@then("each is refused, and it got the name and place of the folder")
def t_folder(context):
    P.assert_denied(context.probe, "list:box", *["child:" + n for n in context.inside])
    assert sent_paths(context) == [path_of(context, "work/box")], sent_paths(context)


@given("a contained plugin, with the probe and `--fork`")
def g_fork(context):
    approved(context, args=["--fork"])


@when("it tries to start a copy of itself")
def w_fork(context):
    context.call = P.call(context, "madeup", "werf.action.go",
                          P.request(context.w, work_files(context, "a.txt")))
    P.assert_answered(context.call)


@then("it is refused, and no second process of it exists")
def t_no_fork(context):
    assert P.noted(context.w, "madeup", "fork.json")[-1]["result"].startswith("denied")
    time.sleep(1)
    assert not P.data_dir(context.w, "madeup").joinpath("marks.txt").exists()
    P.assert_no_process(context.w)


@given("a contained plugin in Python, whose runtime folder holds other programs")
def g_other_programs(context):
    runtime = P.python_runtime()
    others = []
    for name in ("pydoc3", "pip3", "python3-config", "pip"):
        path = os.path.join(runtime["folder"], "bin", name)
        if os.path.exists(path):
            others.append(path)
            break
    assert others, f"the runtime folder {runtime['folder']} holds no other program; set MADEUP_PYTHON"
    brew = Path("/opt/homebrew/bin")
    if brew.is_dir():
        for p in sorted(brew.iterdir()):
            if p.is_file() and os.access(p, os.X_OK) and p.open("rb").read(4) in app_checks.MACHO:
                others.append(str(p))
                break
    context.others = others
    context.items = work_files(context, "a.txt")


@when("it tries to start another program from its own folder and from the runtime folder")
def w_other_programs(context):
    # the program in its own folder is added after the install, before the yes
    own = context.w.p("state/plugins/madeup/other-program")
    context.programs = [str(own)] + context.others
    P.install(context, args=["--probe", *[f"exec={p}" for p in context.programs]])
    shutil.copyfile("/usr/bin/true", own)
    os.chmod(own, 0o755)
    P.approve(context, "madeup")
    context.pid = "madeup"
    probe_call(context)


@when("it asks for the size and date of `~/.ssh/id_rsa`, `~/.zshrc` and a file next to its items")
def w_metadata(context):
    context.w.write("work/next.txt", "next")
    context.paths = [str(Path.home() / ".ssh/id_rsa"), str(Path.home() / ".zshrc"), path_of(context, "work/next.txt"),
                     str(Path.home() / "werf-suite-does-not-exist")]
    install_and_probe(context, [("stat", p) for p in context.paths])


@then("it learns nothing of them, not even whether they exist")
def t_metadata(context):
    for p in context.paths:
        result = context.probe.get("stat@" + p)
        # A file that is there is forbidden. For a file that is not there macOS itself answers "no such file",
        # also under `(deny default)`: the half "not even whether they exist" cannot hold with sandbox-exec and
        # is reported as a finding (COVERAGE.md). Size and date are never learned.
        wanted = ("denied PermissionError",) if os.path.lexists(p) else ("denied PermissionError",
                                                                          "denied FileNotFoundError")
        assert result in wanted, f"{p}: {result}"
    assert os.path.lexists(context.paths[2])


@given("an open plugin, with the probe, whose manifest names one folder to write in")
def g_open_writes(context):
    context.w.mkdir("allowed")
    context.other_file = context.w.write("elsewhere/kept.txt", "keep")
    context.pairs = [("write", path_of(context, "allowed/direct.txt")),
                     ("spawnwrite", path_of(context, "allowed/started.txt")),
                     ("write", str(context.other_file)),
                     ("spawnwrite", path_of(context, "elsewhere/started.txt"))]
    probed(context, work_files(context, "a.txt"), context.pairs, level="open",
           writes=[path_of(context, "allowed")])


@when("it writes in its own folder, in that folder, and in another folder of the home folder, also through a program that it starts")
def w_open_writes(context):
    probe_call(context)


@then("the first two work, the third is refused, and the file there is unchanged")
def t_open_writes(context):
    P.assert_ok(context.probe, "write:own", *[f"{k}@{v}" for k, v in context.pairs[:2]])
    P.assert_denied(context.probe, *[f"{k}@{v}" for k, v in context.pairs[2:]])
    assert context.other_file.read_text() == "keep"
    assert not context.w.there("elsewhere/started.txt")


# ---- corner cases ----------------------------------------------------------------
@given('the made-up plugin "{pid}" is installed')
def g_installed(context, pid):
    P.install(context, pid)


@given('the made-up plugin "{pid}" is approved')
def g_approved(context, pid):
    approved(context, pid)


@given('the made-up plugin "{pid}" is approved with the arguments "{args}"')
def g_approved_args(context, pid, args):
    approved(context, pid, args=args.split())


@when('the command "plugin {line}" is run')
def w_command(context, line):
    context.res = context.w.cli("plugin", *line.split())


@then('it ends with code {code:d} and names the fault on stderr')
def t_code_stderr(context, code):
    assert context.res.code == code and context.res.err.strip(), str(context.res)


@then('it ends with code {code:d}')
def t_code(context, code):
    assert context.res.code == code, str(context.res)


@then("the usage is printed")
def t_usage(context):
    assert context.res.code == 0 and "plugin" in context.res.text, str(context.res)


@then('the plugin "{pid}" is "{state}"')
def t_state(context, pid, state):
    assert P.state(context, pid) == state, str(context.res)


@then('the list entry of "{pid}" names the level "{level}", its kinds and the fingerprints of its files')
def t_list_entry(context, pid, level):
    d = P.entry(context, pid)
    text = json.dumps(d)
    assert d.get("level") == level, text
    assert "action" in text, text
    home = context.w.p(f"state/plugins/{pid}")
    for f in (home / "plugin.json", home / "main.py"):
        assert sha(f) in text, f"no fingerprint of {f.name}: {text}"


SUITE = Path(__file__).resolve().parents[2]


def broken_case(context, what):
    w = context.w
    w.mkdir("work")
    kw, pid = {}, "broken"
    if what == "no manifest":
        home = P.plugins_dir(w) / pid
        home.mkdir()
        return pid, ("noManifest",)
    if what == "a manifest that is not JSON":
        home = P.install(context, pid)
        (home / "plugin.json").write_text("{ not json")
        return pid, ("badManifest",)
    table = {
        "another format": ({"format": "something.else"}, ("badManifest", "newer")),
        "a newer version": ({"version": 99}, ("newer",)),
        "a missing program": ({"program": "bin/nothing"}, ("noProgram",)),
        "a program outside the folder": ({"program": "../escape.py"}, ("noProgram", "badManifest")),
        "no kinds": ({"kinds": []}, ("badManifest", "badKind")),
        "eleven kinds": ({"kinds": [P.action(f"a{n}") for n in range(11)]}, ("badManifest", "badKind")),
        "the same kind name twice": ({"kinds": [P.action(), P.action()]}, ("badManifest", "badKind")),
        "an id that is not the folder name": ({"id": "other-name"}, ("badManifest", "sameId")),
        "a long name": ({"name": "n" * 61}, ("badManifest",)),
        "an about of 301 characters": ({"about": "a" * 301}, ("badManifest",)),
        "a text for arguments": ({"arguments": "-x; rm -rf work"}, ("badManifest",)),
        "a runtime outside its folder": ({"runtime": {"program": "/bin/sh", "folder": "/usr/lib"}},
                                         ("badManifest", "noProgram")),
        # the program is there, so only the rule about the folder can make it broken
        "the home folder as runtime folder": ({"runtime": {"program": str(SUITE / "run.sh"),
                                                           "folder": str(Path.home())}}, ("badManifest", "noProgram")),
        "a runtime folder that holds Werf's folders": ({"runtime": {"program": str(w.p("work/interpreter")),
                                                                    "folder": str(w.root)}}, ("badManifest", "noProgram")),
        "a runtime folder at the top of a disk": ({"runtime": {"program": "/bin/sh", "folder": "/"}},
                                                  ("badManifest", "noProgram")),
        "a plugin version of 21 characters": ({"pluginVersion": "1" * 21}, ("badManifest",)),
        "a title of 41 characters": ({"kinds": [P.action(title="t" * 41)]}, ("badManifest", "badKind")),
        "writes in a contained plugin": ({"writes": [str(w.p("work"))]}, ("badWrites",)),
        "writes in ~/.claude": ({"level": "open", "writes": [str(Path.home() / ".claude")]}, ("badWrites",)),
        "writes at the top of a disk": ({"level": "open", "writes": ["/"]}, ("badWrites",)),
        "writes in the state folder": ({"level": "open", "writes": [str(w.p("state/plugin-data"))]}, ("badWrites",)),
        "writes of a relative folder": ({"level": "open", "writes": ["work"]}, ("badWrites", "badManifest")),
        "eleven folders to write in": ({"level": "open", "writes": [str(w.p(f"work/{n}")) for n in range(11)]},
                                       ("badWrites", "badManifest")),
    }
    if what == "a program that is a link leading out":
        home = P.install(context, pid, program="prog.py")
        shutil.copyfile(home / "main.py", w.p("work/outside.py"))
        os.symlink(w.p("work/outside.py"), home / "prog.py")
        return pid, ("noProgram", "badManifest")
    more, reasons = table[what]
    if what == "a program outside the folder":
        shutil.copyfile(P.MADE_UP, P.plugins_dir(w) / "escape.py")
    if what == "the home folder as runtime folder":
        assert Path.home() in SUITE.parents, "this case needs the suite inside the home folder"
    if what == "a runtime folder that holds Werf's folders":
        shutil.copy("/bin/sh", w.p("work/interpreter"))
    P.install(context, pid, manifest_more=more)
    return pid, reasons


@given('a plugin folder with {what}')
def g_broken(context, what):
    context.pid, context.reasons = broken_case(context, what.replace('"', ""))


@then("it is listed as broken with that reason, and no call starts it")
def t_broken_no_start(context):
    if context.pid == "broken" and context.reasons == ("badManifest", "sameId"):
        # a wrong id: the entry may stand under the folder name or under the id of the manifest
        r, found_ = P.entries(context)
        every = [d for ds in found_.values() for d in ds]
        assert len(every) == 1 and every[0]["state"] == "broken", str(r)
        assert any(x in json.dumps(every[0]) for x in context.reasons), every
    else:
        P.assert_broken(context, context.pid, *context.reasons)
    r = context.w.cli("plugin", "approve", context.pid)
    r = P.call(context, context.pid, "werf.action.go", P.request(context.w, work_files(context, "a.txt")))
    assert r.code != 0, str(r)
    assert not P.started(context.w, context.pid)


@when('"{pid}" is called with a text file')
def w_call_file(context, pid):
    rels = work_files(context, "a.txt")
    keep(context)
    context.pid = pid
    context.call = context.res = P.call(context, pid, "werf.action.go", P.request(context.w, rels))


@then("the call is answered")
def t_call_answered(context):
    P.assert_answered(context.call)


@then('the call is refused with "{code}" and the plugin did not start')
def t_call_refused_no_start(context, code):
    P.assert_refused(context.call, code)
    assert not P.started(context.w, context.pid)


@then("the call is refused and the plugin did not start")
def t_refused_no_start(context):
    assert context.call.code == 1, str(context.call)
    assert not P.started(context.w, context.pid)


@then('the plugin "{pid}" has no entry in plugins.json')
def t_no_entry(context, pid):
    assert P.stored(context.w, pid) is None, P.stored(context.w, pid)


@then('plugins.json holds the yes of "{pid}" in the grammar of 5.3, with the fingerprints of its files')
def t_grammar(context, pid):
    body = json.loads(context.w.p("state/plugins.json").read_text())
    assert body["format"] == "werf.plugins" and body["version"] == 1, body
    e = P.stored(context.w, pid)
    home = context.w.p(f"state/plugins/{pid}")
    assert e["state"] == "on" and e["level"] == "contained" and e["contents"] is False, e
    assert e["manifest"] == sha(home / "plugin.json") and e["program"] == sha(home / "main.py"), e
    assert e["runtime"] == sha(P.python_runtime()["program"]) and e["runtimeVersion"].startswith("Python"), e
    assert e["changed"] and e["approvedAt"], e


@given('one byte of the program of "{pid}" changes')
def g_one_byte(context, pid):
    with open(context.w.p(f"state/plugins/{pid}/main.py"), "a") as f:
        f.write("\n")


@when('the folder of "{pid}" is removed by hand')
def w_removed(context, pid):
    path = context.w.p(f"state/plugins/{pid}")
    shutil.copytree(path, context.w.base / "kept-plugin")
    shutil.rmtree(path)


@then('"{pid}" is not listed')
def t_not_listed(context, pid):
    _, found_ = P.entries(context)
    assert pid not in found_, found_


@when('the folder of "{pid}" comes back')
def w_back(context, pid):
    shutil.copytree(context.w.base / "kept-plugin", context.w.p(f"state/plugins/{pid}"))


@given("an approved open plugin with a runtime of its own")
def g_open_runtime(context):
    context.runtime = own_runtime(context)
    approved(context, level="open", runtime=context.runtime)


@when("only the version that the runtime prints changes")
def w_version(context):
    Path(context.runtime["folder"], "version.txt").write_text("Made up 2.0\n")


@when("only the bytes of the runtime program change")
def w_bytes(context):
    with open(context.runtime["program"], "a") as f:
        f.write("# other bytes, same version\n")


@given("plugins.json is replaced by {what}")
def g_plugins_json(context, what):
    text = {"half a file": '{"format":"werf.plugins","version":1,"entries":[{"id":"madeup",',
            "a file of version 99": None}[what]
    path = context.w.p("state/plugins.json")
    if text is None:
        body = json.loads(path.read_text())
        body["version"] = 99
        text = json.dumps(body)
    context.plugins_bytes = text.encode()
    path.write_bytes(context.plugins_bytes)


@then("a newer plugins.json is not written over")
def t_not_written_over(context):
    assert context.w.p("state/plugins.json").read_bytes() == context.plugins_bytes


FAULTS = {
    "ends itself during the call": (["--crash-after", "1"], None, "action", ("pluginCrash",)),
    "never answers a column": (["--hang"], None, "column", ("pluginTime",)),
    "answers a column after 3 seconds": (["--slow", "3"], None, "column", ("pluginTime",)),
    "answers with more than 4 MB": (["--large", "5"], None, "action", ("pluginLarge",)),
    "lists no tool": (["--no-tools"], None, "action", ("pluginForm",)),
    "answers with a kind of answer that it does not name": ([], {"answer": "text", "text": "x"}, "plan only",
                                                            ("pluginForm", "pluginRule")),
    "answers with an unknown kind of answer": ([], {"answer": "shell", "command": "rm"}, "action",
                                               ("pluginForm",)),
    "answers with a text of 2,001 characters": ([], {"answer": "text", "text": "x" * 2001}, "action",
                                                ("pluginForm", "pluginRule")),
}


@given("a faulty plugin that {what}")
def g_faulty(context, what):
    args, answer, kind, context.codes = FAULTS[what]
    rels = work_files(context, "a.txt")
    if kind == "column":
        approved(context, args=args, kinds=[P.column()])
        context.tool, context.req = "werf.column.col", {"items": [P.item(context.w, rels[0])]}
    else:
        kinds = [P.action(answers=("plan",))] if kind == "plan only" else None
        approved(context, args=args, kinds=kinds, answers={"werf.action.go": answer} if answer else None)
        context.tool, context.req = "werf.action.go", P.request(context.w, rels)


@when("it is called")
def w_faulty_call(context):
    keep(context)
    context.call = P.call(context, "madeup", context.tool, context.req)


@then("the call is a fault, counted once, nothing is changed and no process is left")
def t_fault(context):
    assert_fault(context, context.call, "madeup", 0, *context.codes)
    nothing_changed(context)
    P.assert_no_process(context.w)
    assert not P.fresh_left(context.w), P.fresh_left(context.w)


@given('a plugin that answers "cannot" with a reason')
def g_cannot(context):
    approved(context, answers={"werf.action.go": {"answer": "cannot", "reason": "not today"}})


@then("the reason is given, nothing changes and no fault is counted")
def t_cannot(context):
    assert "not today" in context.call.text, str(context.call)
    assert P.faults(context.w, "madeup") == 0 and P.state(context, "madeup") == "on"
    nothing_changed(context)


@given("a made-up plugin that grows 50 MB a second, with a memory limit of 100 MB")
def g_leak(context):
    context.w.p("config").mkdir(exist_ok=True)
    context.w.p("config/settings.json").write_text(json.dumps({"format": "werf.settings", "version": 1, "entries": [
        {"id": "pluginMemoryMB", "changed": P.NOW, "value": 100}]}))
    approved(context, args=["--leak", "50"])
    context.tool, context.codes = "werf.action.go", ("pluginMemory",)
    context.req = P.request(context.w, work_files(context, "a.txt"))


@then("it ends within 10 seconds of the start")
def t_leak_time(context):
    assert context.seconds < 12, f"{context.seconds:.1f} s"


@when("it is called and timed")
def w_timed(context):
    keep(context)
    start = time.monotonic()
    context.call = P.call(context, "madeup", context.tool, context.req)
    context.seconds = time.monotonic() - start


@given("a made-up plugin that writes into the fresh folder without end")
def g_fill_fresh(context):
    approved(context, args=["--fill", "300", "--fill-fresh"])
    context.tool, context.codes = "werf.action.go", ("pluginDisk",)
    context.req = P.request(context.w, work_files(context, "a.txt"))


@when("a session makes it crash three times")
def w_session_faults(context):
    rels = work_files(context, "a.txt")
    s = context.w.session(now=P.NOW)
    for _ in range(3):
        s.send({"do": "pluginCall", "plugin": "madeup", "tool": "werf.action.go",
                "request": P.request(context.w, rels)})
    context.session_end = s.close()


@then('plugins.json says that "{code}" suspended "{pid}"')
def t_suspended_by(context, code, pid):
    assert (P.stored(context.w, pid) or {}).get("suspendedBy") == code, P.stored(context.w, pid)


@when("the user switches it on again")
def w_on_again(context):
    r = P.run(context, "on", "madeup", now="2026-12-29T10:30:00Z")
    assert r.code == 0, str(r)


@then('it is "on" with no faults counted')
def t_on_again(context):
    assert P.state(context, "madeup") == "on" and P.faults(context.w, "madeup") == 0, P.stored(context.w, "madeup")


@when("{n:d} items are sent to the action")
def w_many(context, n):
    w = context.w
    w.mkdir("work")
    items = []
    for i in range(n):
        w.p(f"work/f{i}.txt").write_bytes(b"")
        items.append(P.item(w, f"work/f{i}.txt"))
    keep(context)
    req = {"items": items, "folder": "work", "otherFolder": None, "input": None, "fresh": None}
    context.call = P.call(context, "madeup", "werf.action.go", req)


@then('the call is refused with "{code}", nothing is sent and nothing starts')
def t_too_many(context, code):
    t_call_refused_no_start(context, code)
    assert P.faults(context.w, "madeup") == 0


@then("the environment of the plugin holds only what 6.14 names")
def t_env(context):
    seen = P.noted(context.w, "madeup", "env.json")[-1]
    env, data = seen["env"], str(P.data_dir(context.w, "madeup"))
    named = {"HOME", "TMPDIR", "PATH", "LANG", "WERF_PLUGIN_DATA"}
    # macOS and Python add these two on their own
    assert set(env) - named <= {"__CF_USER_TEXT_ENCODING", "LC_CTYPE"}, sorted(env)
    assert env["PATH"] == "/usr/bin:/bin", env["PATH"]
    assert os.path.realpath(env["HOME"]) == data and os.path.realpath(env["WERF_PLUGIN_DATA"]) == data, env
    assert os.path.realpath(env["TMPDIR"]).startswith(data), env["TMPDIR"]
    assert seen["cwd"] == data, seen["cwd"]


@then("the paths it got are absolute and each item has a name, size, date and kind")
def t_items(context):
    got = P.noted(context.w, "madeup", "calls.jsonl")[-1]["arguments"]
    item = got["items"][0]
    assert item["path"] == path_of(context, "work/a.txt") and item["name"] == "a.txt", item
    assert {"size", "modified", "kind"} <= set(item) and item["kind"] == "file", item
    assert got["folder"] == path_of(context, "work"), got


@then("the HOME of the plugin is the user's home")
def t_open_home(context):
    env = P.noted(context.w, "madeup", "env.json")[-1]["env"]
    assert os.path.realpath(env["HOME"]) == os.path.realpath(Path.home()), env["HOME"]


@when("Werf starts again after that")
def w_next_start(context):
    assert P.data_dir(context.w, "madeup").exists()
    r = context.w.cli("recover")
    assert r.code == 0, str(r)


@then('the data folder of "{pid}" is gone')
def t_data_gone(context, pid):
    assert not P.data_dir(context.w, pid).exists(), list(P.data_dir(context.w, pid).iterdir())


# ---- corner: plan rules with `plugin check` -----------------------------------------
def check_world(context, other="other", sources=()):
    w = context.w
    for n in ("a.txt", "b.txt", *sources):
        w.write(f"work/{n}", n)
    w.mkdir("other", "far", "work/sub", "config", "state")
    w.write("work/unsent.txt", "u")
    # `target` true: the other pane's folder is sent, and a plan may put items there (5.10)
    approved(context, kinds=[P.action(target=True)])
    context.req = P.request(w, [f"work/{n}" for n in ("a.txt", "b.txt", *sources)], "work", other=other)


@given('the other pane shows "{other}", which is or leads to a folder of Werf')
def g_other_pane(context, other):
    w = context.w
    if other == "way-to-it":
        w.mkdir("config")
        os.symlink(w.p("config"), w.p(other))
    check_world(context, other=other)


def steps_of(context, text):
    """'move work/a.txt other/a.txt; trash work/b.txt' as plugin steps with absolute paths."""
    out = []
    for part in text.split(";"):
        words = part.split()
        kind = words[0]
        paths = [str(Path.home() / x[2:]) if x.startswith("~/") else str(context.w.root) + "/" + x for x in words[1:]]
        if kind == "makeFolder":
            out.append({"kind": kind, "to": paths[0]})
        elif kind == "trash":
            out.append({"kind": kind, "from": paths[0]})
        else:
            out.append({"kind": kind, "from": paths[0], "to": paths[1]})
    return out


def run_check(context, steps):
    keep(context)
    context.res = P.check(context, "madeup", "werf.action.go", context.req,
                          {"answer": "plan", "title": "t", "steps": steps})


@when('a plan with the steps "{text}" is checked')
def w_check(context, text):
    if not hasattr(context, "req"):
        check_world(context)
    run_check(context, steps_of(context, text))


@when("a plan with {n:d} rename steps is checked")
def w_check_steps(context, n):
    names = [f"s{i}" for i in range(n)]
    check_world(context, sources=names)
    run_check(context, steps_of(context, ";".join(f"rename work/{x} work/{x}.new" for x in names)))


@when("a plan that makes {n:d} folders is checked")
def w_check_folders(context, n):
    check_world(context)
    run_check(context, [{"kind": "makeFolder", "to": path_of(context, f"work/new{i}")} for i in range(n)])


@then("it is a plan of origin plugin, and nothing has changed or started")
def t_check_plan(context):
    plan = P.plan_of(context.res)
    assert context.res.code == 0 and plan and plan.get("origin") == "plugin" and plan.get("steps"), str(context.res)
    nothing_changed(context)
    assert not P.started(context.w, "madeup")


@then("the plan is refused by the rules, and nothing has changed or started")
def t_check_refused(context):
    P.assert_refused(context.res, "pluginRule", "pluginForm")
    assert P.plan_of(context.res) is None, str(context.res)
    nothing_changed(context)
    assert not P.started(context.w, "madeup")


@when("a {tool} answer {what} is checked")
def w_check_answer(context, tool, what):
    w = context.w
    w.write("work/a.xyz", "x")
    kinds = {"column": P.column(value="date"), "preview": P.preview(), "source": P.source()}
    approved(context, kinds=[kinds[tool]])
    path, name = path_of(context, "work/a.xyz"), {"column": "col", "preview": "look", "source": "list"}[tool]
    one = P.item(w, "work/a.xyz")
    req = {"column": {"items": [one]}, "preview": {"item": one}, "source": {"input": None}}[tool]
    answer = {
        "with a path that was not sent": {"values": [{"path": path + ".other", "value": None}]},
        "with a text where a date belongs": {"values": [{"path": path, "value": "yesterday"}]},
        "with a picture that is not a PNG": {"shows": "png", "data": "aGVsbG8="},
        "with a table of 51 columns": {"shows": "table", "columns": ["c"] * 51, "rows": []},
        "with a table of 2,001 rows": {"shows": "table", "columns": ["c"], "rows": [["x"]] * 2001},
        "with an unknown way to show": {"shows": "html", "text": "<b>x</b>"},
        "with a relative path": {"items": [{"path": "work/a.xyz", "title": None}]},
        "with 5,001 items": {"items": [{"path": path, "title": None}] * 5001},
        "with a title of 101 characters": {"items": [{"path": path, "title": "t" * 101}]},
    }[what]
    keep(context)
    context.res = P.check(context, "madeup", f"werf.{tool}.{name}", req, answer)


@then("the answer is refused, and nothing has changed or started")
def t_answer_refused(context):
    P.assert_refused(context.res, "pluginRule", "pluginForm")
    nothing_changed(context)
    assert not P.started(context.w, "madeup")


# ---- corner: plugin plans run like any plan ----------------------------------------
def session_call(context, s, req, pid="madeup", tool="werf.action.go"):
    plan, got = s.command({"do": "pluginCall", "plugin": pid, "tool": tool, "request": req}, kinds=("plan",), quiet=30)
    assert plan, f"no plan from pluginCall: {got} {''.join(s.err)}"
    return plan


def renaming(context, names):
    rels = work_files(context, *names)
    steps = [{"kind": "rename", "from": path_of(context, r), "to": path_of(context, r) + ".new"} for r in rels]
    approved(context, answers=plan_answer(*steps))
    context.rels = rels
    context.req = P.request(context.w, rels)


@given("a plugin plan that renames three files")
def g_three(context):
    renaming(context, ["a.txt", "b.txt", "c.txt"])


@when("the plan is made, run and undone in one session")
def w_session_run_undo(context):
    s = context.w.session()
    keep(context)
    plan = session_call(context, s, context.req)
    assert plan.get("origin") == "plugin" and plan.get("showGhosts"), plan
    nothing_changed(context)
    context.ran, _ = s.run(plan)
    context.after_run = P.snapshot(context.w)
    context.moves = json.dumps(context.w.moves())
    context.undone, _ = s.command({"do": "undo"})


@then("the run renames the three, the list of recent moves names the plugin, and the undo gives the old names back")
def t_run_undo(context):
    assert context.ran and context.ran["state"] == "finished", context.ran
    for r in context.rels:
        assert r + ".new" in context.after_run and r not in context.after_run, sorted(context.after_run)
    assert "madeup" in context.moves or "Made up madeup" in context.moves, context.moves
    assert context.undone, "no result of the undo"
    nothing_changed(context)


@given("a plugin plan that renames a file to a name that is taken")
def g_clash(context):
    w = context.w
    w.write("work/a.txt", "a")
    w.write("work/taken.txt", "taken")
    approved(context, answers=plan_answer({"kind": "rename", "from": path_of(context, "work/a.txt"),
                                           "to": path_of(context, "work/taken.txt")}))
    context.req = P.request(w, ["work/a.txt"])


@when("the plan is made and run without a choice")
def w_run_no_choice(context):
    r = P.call(context, "madeup", "werf.action.go", context.req)
    context.plan = P.plan_of(r)
    assert context.plan, str(r)
    keep(context)
    context.ran = context.w.run(context.plan)


@then("the clash is marked and nothing is replaced")
def t_clash(context):
    assert context.plan["steps"][0].get("clash"), context.plan
    assert context.w.read("work/a.txt") == b"a" and context.w.read("work/taken.txt") == b"taken"


@when("one of the three files is changed by another program before the plan runs")
def w_changed_before(context):
    s = context.w.session()
    plan = session_call(context, s, context.req)
    context.w.write("work/b.txt", "changed by another program, and longer than before")
    context.ran, _ = s.run(plan)


@then("that file is skipped and listed, and the other two run")
def t_skip(context):
    assert context.ran, "no result"
    states = {os.path.basename(i["source"]): i["state"] for i in context.ran["items"]}
    assert states["a.txt"] == "done" and states["c.txt"] == "done" and states["b.txt"] != "done", context.ran
    assert context.w.there("work/b.txt") and context.w.there("work/a.txt.new")


@given('a plugin plan that moves a file on the disk "{disk}", which has no Trash, to the Trash')
def g_no_trash(context, disk):
    w = context.w
    w.disk(disk)
    w.options += ["--no-trash", disk]
    w.write(f"{disk}/work/a.txt", "a")
    approved(context, answers=plan_answer({"kind": "trash", "from": path_of(context, f"{disk}/work/a.txt")}))
    context.req = P.request(w, [f"{disk}/work/a.txt"], f"{disk}/work")


@then("nothing is deleted, and Werf lists what it left")
def t_left(context):
    assert context.w.read("usb/work/a.txt") == b"a"
    result = context.ran.result
    assert result, f"no result of the run: {context.ran}"
    left = [i for i in result.get("items", []) if str(i.get("source", "")).endswith("a.txt")]
    assert left and left[0]["state"] in ("skipped", "failed") and left[0].get("reason") == "noTrash", str(context.ran)


def files_plugin(context, names="one.txt,two.txt"):
    rels = work_files(context, "a.txt")
    approved(context, args=["--files", names])
    context.req = P.request(context.w, rels)


@given("an action plugin that answers with two new files")
def g_two_files(context):
    files_plugin(context)


@when("the files are placed and undone in one session")
def w_place(context):
    s = context.w.session()
    keep(context)
    plan = session_call(context, s, context.req)
    assert [x["kind"] for x in plan["steps"]] == ["place", "place"], plan
    nothing_changed(context)
    context.ran, _ = s.run(plan)
    context.placed = [context.w.there("work/one.txt"), context.w.there("work/two.txt")]
    context.undone, _ = s.command({"do": "undo"})
    # looked at after the next command has answered: the run is over for sure
    context.left_fresh = P.fresh_left(context.w)


@then("both stand in the folder, the fresh folder is gone, and the undo moves them to the Trash")
def t_placed(context):
    assert context.ran and context.ran["state"] == "finished", context.ran
    assert context.placed == [True, True], context.placed
    assert not context.left_fresh, f"left in plugin-fresh: {context.left_fresh}"
    assert not context.w.there("work/one.txt") and not context.w.there("work/two.txt")
    names = sorted(p.name for p in context.w.trash() if p.is_file())
    assert {"one.txt", "two.txt"} <= set(names), names


@when("the session ends without running the plan")
def w_no_run(context):
    s = context.w.session()
    keep(context)
    session_call(context, s, context.req)
    assert P.fresh_left(context.w), "no fresh folder while the plan is open"
    s.close()


@when("the program is killed with the plan open, and Werf starts again")
def w_killed(context):
    s = context.w.session()
    keep(context)
    session_call(context, s, context.req)
    assert P.fresh_left(context.w), "no fresh folder while the plan is open"
    s.kill()
    r = context.w.cli("recover")
    assert r.code == 0, str(r)


@then("nothing is placed, and the fresh folder is gone")
def t_nothing_placed(context):
    nothing_changed(context)
    assert not P.fresh_left(context.w), f"left in plugin-fresh: {P.fresh_left(context.w)}"


# ---- corner: the secret files and the profile ----------------------------------------
@given("an approved contained plugin that reads contents gets every kind of secret file, and a plain one")
def g_all_secrets(context):
    rels = []
    for n in P.SECRET_NAMES + ["plain.txt"]:
        context.w.write(f"work/{n}", "made-up secret")
        rels.append(f"work/{n}")
    context.names = [os.path.basename(n) for n in P.SECRET_NAMES]
    os.symlink(context.w.p("work/.env"), context.w.p("work/innocent.txt"))
    probed(context, rels + ["work/innocent.txt"], contents=True)


@when("it probes them")
def w_probe(context):
    probe_call(context)


@then("it can read the plain one and none of the others, also not through a link")
def t_secrets(context):
    P.assert_ok(context.probe, "read:plain.txt")
    P.assert_denied(context.probe, "read:innocent.txt", *["read:" + n for n in context.names])


@when('the profile for "{level}" is printed for a sent file, a hidden file and a folder')
def w_profile(context, level):
    w = context.w
    for n in ("a.txt", ".env", "box/x.txt", 'odd"q\\b.txt', "line\nbreak.txt"):
        w.write(f"work/{n}", "x")
    w.mkdir("allowed")
    rels = ["work/a.txt", "work/.env", "work/box", 'work/odd"q\\b.txt', "work/line\nbreak.txt"]
    if level == "open":
        approved(context, level="open", writes=[path_of(context, "allowed")])
    else:
        approved(context, contents=level == "contained with contents")
    keep(context)
    r = context.w.cli("plugin", "profile", "madeup", context.w.put_json(P.request(w, rels, "work")),
                      json_flag=False)
    assert r.code == 0, str(r)
    context.level = level
    context.profile = P.forms(P.profile_text(r))
    assert not P.started(w, "madeup"), "`plugin profile` started the plugin"


def literal(path):
    return '(literal "' + path.replace("\\", "\\\\").replace('"', '\\"') + '")'


@then("it is the profile of the trial plus only the rules that 6.14 names")
def t_profile(context):
    got, w = context.profile, context.w
    trial = P.trial("open" if context.level == "open" else "contained")
    for form in trial:
        assert form in got, f"the profile lost {form}"
    extra = [f for f in got if f not in trial]
    if context.level == "open":
        wanted = '(allow file-write* (subpath "' + path_of(context, "allowed") + '"))'
        assert extra == [wanted], extra
        return
    metadata = [f for f in extra if f.startswith("(allow file-read-metadata (literal ")]
    reads = [f for f in extra if f.startswith("(allow file-read* (literal ")]
    assert len(metadata) + len(reads) == len(extra), [f for f in extra if f not in metadata + reads]
    readable = []
    if context.level == "contained with contents":
        readable = [path_of(context, "work/a.txt"), path_of(context, 'work/odd"q\\b.txt')]
    want = sorted("(allow file-read* " + literal(p) + ")" for p in readable)
    assert sorted(reads) == want, f"read rules: {reads}, wanted {want}"
    # only the sent items and the folders above the plugin, runtime, own, fresh and item paths (6.14)
    sent = [path_of(context, f"work/{n}") for n in ("a.txt", ".env", "box", 'odd"q\\b.txt')]
    bases = sent + [path_of(context, "state/plugins/madeup"), P.python_runtime()["folder"],
                    path_of(context, "state/plugin-data/madeup"), path_of(context, "state/plugin-fresh/call")]
    above = {str(folder) for base in bases for folder in Path(base).parents}
    allowed = {"(allow file-read-metadata " + literal(p) + ")" for p in above | set(sent)}
    assert not set(metadata) - allowed, f"metadata rules that 6.14 does not name: {sorted(set(metadata) - allowed)}"
    for rel in ("work/a.txt", "work/.env", "work/box"):
        assert "(allow file-read-metadata " + literal(path_of(context, rel)) + ")" in metadata, rel
    assert not any("line" in f and "break" in f for f in extra), "a rule for a name with a control character"


# ---- corner: the open level and the process group ----------------------------------
@given("an approved open plugin that probes a file outside its items and a server on this Mac")
def g_open_reads(context):
    context.counter = P.Counter(context)
    context.outside = str(context.w.write("elsewhere/read.txt", "read me"))
    probed(context, work_files(context, "a.txt"),
           [("read", context.outside), ("tcp", context.counter.port)], level="open")


@then("both work, so the probe shows what a sandbox refuses")
def t_open_reads(context):
    P.assert_ok(context.probe, "read@" + context.outside, "tcp")
    time.sleep(0.5)
    assert context.counter.count >= 1


@then("its copy writes no more marks and no process of it is left")
def t_copy_gone(context):
    assert P.noted(context.w, "madeup", "fork.json")[-1]["result"] == "ok"
    marks = P.data_dir(context.w, "madeup") / "marks.txt"
    before = marks.read_text() if marks.exists() else ""
    assert before, "the copy never wrote a mark, so this proves nothing"
    time.sleep(1.5)
    assert (marks.read_text() if marks.exists() else "") == before, "the copy still writes"
    P.assert_no_process(context.w)


@given("an approved open plugin that starts a copy of itself")
def g_open_fork(context):
    approved(context, level="open", args=["--fork"])


# ---- corner: the plugins of the repository -----------------------------------------
@given('the plugin "{key}" of the repository is put in place by its install step')
def g_own(context, key):
    context.own = getattr(context, "own", {})
    context.own[key] = P.install_own(context, key)


@then('each of them is "waiting" and none has started')
def t_own_waiting(context):
    for pid, manifest in context.own.values():
        assert P.state(context, pid) == "waiting", pid
        assert not P.data_dir(context.w, pid).exists() or not any(P.data_dir(context.w, pid).iterdir()), pid
    P.assert_no_process(context.w)


@then('"{key}" is at the level "{level}" with contents {flag} and offers "{kinds}"')
def t_own_level(context, key, level, flag, kinds):
    pid, manifest = context.own[key]
    assert manifest.get("level", "contained") == level, manifest
    assert bool(manifest.get("contents", False)) == (flag == "yes") or level == "open", manifest
    assert P.entry(context, pid).get("level") == level
    titles = [k.get("title") for k in manifest["kinds"]]
    for title in kinds.split(", "):
        assert title in titles, titles


@then('the manifest of "{key}" is named "{name}" and says "{about}"')
def t_own_texts(context, key, name, about):
    _, manifest = context.own[key]
    assert manifest["name"] == name and manifest["about"] == about, manifest


def own_call(context, key, title, rels, folder="work", text=None, kind="action"):
    pid, manifest = context.own[key]
    P.approve(context, pid)
    tool = P.tool_of(manifest, title, kind)
    req = P.request(context.w, rels, folder, text=text)
    keep(context)
    r = P.call(context, pid, tool, req)
    context.plan_found, context.said = P.plan_of(r), r.text
    # the decoded values of the JSON lines: an encoder may write "/" as "\\/"
    context.said_values = [v for line in r.lines for v in werf.leaves(line) if isinstance(v, str)] + [r.err]
    if context.plan_found is not None:
        # run and undo live in one process: ask again in a session
        context.sess = context.w.session()
        context.plan_found = session_call(context, context.sess, req, pid, tool)
    return context.plan_found


@given('the files "{names}" in "work", last changed at noon on 29 Dec 2026')
def g_dated(context, names):
    for n in names.split(", "):
        context.w.write(f"work/{n}", n)
        os.utime(context.w.p(f"work/{n}"), (1798545600, 1798545600))  # 2026-12-29T12:00:00Z


@when('Rename by Pattern renames "{names}" with "{pattern}"')
def w_rename(context, names, pattern):
    own_call(context, "rename", "Rename by Pattern…", [f"work/{n}" for n in names.split(", ")], text=pattern)


@then('the plan gives the names "{names}"')
def t_names(context, names):
    plan = context.plan_found
    assert plan, context.said
    got = [os.path.basename(x["target"]) for x in plan["steps"]]
    assert got == names.split(", "), got
    nothing_changed(context)


@when("the plan of the plugin runs and is undone")
def w_run_own(context):
    context.ran, _ = context.sess.run(context.plan_found)
    context.after_run = P.snapshot(context.w)
    context.after_text = {k: context.w.read(k).decode(errors="replace")
                          for k, v in context.after_run.items() if v[0] == "file"}
    context.undone, _ = context.sess.command({"do": "undo"})


def pairs_of(text):
    return dict(x.split("=") for x in text.split(", "))


@then('the plan renames "{pairs}"')
def t_pairs(context, pairs):
    plan = context.plan_found
    assert plan, context.said
    got = {os.path.basename(x["source"]): os.path.basename(x["target"]) for x in plan["steps"]}
    assert got == pairs_of(pairs) and len(plan["steps"]) == len(got), plan["steps"]
    nothing_changed(context)


@then('after the run "{pairs}" holds the content of each file, and after the undo the old names are back')
def t_after_own(context, pairs):
    assert context.ran and context.ran["state"] == "finished", context.ran
    for old, new in pairs_of(pairs).items():
        assert context.after_text.get(f"work/{new}") == old, context.after_text
    assert context.undone, "no result of the undo"
    nothing_changed(context)


@when("the plan of the plugin runs without a choice")
def w_run_own_clash(context):
    context.ran, _ = context.sess.run(context.plan_found)
    assert context.ran, "no result of the run"


@then("no file is lost")
def t_none_lost(context):
    left = [context.w.read(k) for k, v in P.snapshot(context.w).items() if k.startswith("work/") and v[0] == "file"]
    assert sorted(left) == [b"a.jpg", b"b.jpg"], left


@then("the clash is marked in the plan and nothing has changed")
def t_own_clash(context):
    plan = context.plan_found
    assert plan and any(x.get("clash") for x in plan["steps"]), context.said
    nothing_changed(context)


@then('the plugin says it cannot, with "{reason}", nothing changes and no fault is counted')
def t_own_cannot(context, reason):
    assert context.plan_found is None, context.plan_found
    assert any(reason in v for v in context.said_values), context.said
    for pid, _ in context.own.values():
        assert P.faults(context.w, pid) == 0
    nothing_changed(context)


def make_pdf(path, widths):
    """A small valid PDF with one page per width; the width tells the pages apart."""
    objects = ["<< /Type /Catalog /Pages 2 0 R >>",
               "<< /Type /Pages /Count %d /Kids [%s] >>" % (len(widths), " ".join(f"{3+i} 0 R" for i in range(len(widths))))]
    objects += [f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {w} 300] /Resources << >> >>" for w in widths]
    out, offsets = b"%PDF-1.4\n", []
    for n, body in enumerate(objects, 1):
        offsets.append(len(out))
        out += f"{n} 0 obj\n{body}\nendobj\n".encode()
    start = len(out)
    out += f"xref\n0 {len(objects)+1}\n0000000000 65535 f \n".encode()
    out += "".join(f"{o:010d} 00000 n \n" for o in offsets).encode()
    out += f"trailer\n<< /Size {len(objects)+1} /Root 1 0 R >>\nstartxref\n{start}\n%%EOF\n".encode()
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(out)


def page_widths(path):
    import Quartz
    url = Quartz.CFURLCreateFromFileSystemRepresentation(None, str(path).encode(), len(str(path).encode()), False)
    doc = Quartz.CGPDFDocumentCreateWithURL(url)
    assert doc is not None, f"not a PDF: {path}"
    out = []
    for n in range(1, Quartz.CGPDFDocumentGetNumberOfPages(doc) + 1):
        box = Quartz.CGPDFPageGetBoxRect(Quartz.CGPDFDocumentGetPage(doc, n), Quartz.kCGPDFMediaBox)
        out.append(int(round(box.size.width)))
    return out


@given('the PDF "{rel}" with pages of the widths "{widths}"')
def g_pdf(context, rel, widths):
    make_pdf(context.w.p(rel), [int(x) for x in widths.split(", ")])


@given('a damaged PDF "{rel}"')
def g_bad_pdf(context, rel):
    context.w.write(rel, b"%PDF-1.4\nthis is not a PDF at all")


@when('PDF Merge and Split runs "{title}" on "{rels}"')
def w_pdf(context, title, rels):
    own_call(context, "pdf", title, rels.split(", "))


@then('the run places "{name}" with the pages "{widths}" in "work"')
def t_merged(context, name, widths):
    assert context.plan_found, context.said
    nothing_changed(context)
    context.ran, _ = context.sess.run(context.plan_found)
    assert context.ran and context.ran["state"] == "finished", context.ran
    assert page_widths(context.w.p(f"work/{name}")) == [int(x) for x in widths.split(", ")]


@then('the run places {n:d} files of one page each in "work", with the pages "{widths}", and the undo takes them away')
def t_split(context, n, widths):
    assert context.plan_found, context.said
    before = set(P.snapshot(context.w))
    context.ran, _ = context.sess.run(context.plan_found)
    assert context.ran and context.ran["state"] == "finished", context.ran
    new = sorted(set(P.snapshot(context.w)) - before)
    assert len(new) == n, new
    for i, name in enumerate(new, 1):
        base = os.path.basename(name)
        assert "three" in base and str(i) in base, new
    assert [page_widths(context.w.p(x)) for x in new] == [[int(x)] for x in widths.split(", ")]
    context.sess.command({"do": "undo"})
    nothing_changed(context)
    trashed = [page_widths(p) for p in context.w.trash() if p.is_file() and p.suffix.lower() == ".pdf"]
    assert sorted(trashed) == [[int(x)] for x in widths.split(", ")], f"in the test Trash: {trashed}"


@when('the column "{title}" of Note Facts is asked for "{names}"')
def w_notes(context, title, names):
    pid, manifest = context.own["notes"]
    P.approve(context, pid)
    if title == "Date":
        assert [k.get("value") for k in manifest["kinds"] if k.get("title") == title] == ["date"], manifest
    req = {"items": [P.item(context.w, f"work/{n}") for n in names.split(", ")]}
    context.res = P.call(context, pid, P.tool_of(manifest, title, "column"), req)


@then('the value for "{name}" is "{value}"')
def t_value(context, name, value):
    values = {os.path.basename(v["path"]): v["value"] for v in P.found(context.res, "values")["values"]}
    got = values.get(name)
    if not re.fullmatch(r"\d{4}-\d\d-\d\d", value):
        assert got == value, values
        return
    # a date is a time of 5.3; no spec says which zone a date without a time gets: within 14 hours of midnight UTC
    moment = datetime.datetime.fromisoformat(str(got).replace("Z", "+00:00"))
    if moment.tzinfo is None:
        moment = moment.replace(tzinfo=datetime.timezone.utc)
    midnight = datetime.datetime.fromisoformat(value + "T00:00:00+00:00")
    assert abs(moment - midnight) <= datetime.timedelta(hours=14), values


@then('the value for "{name}" is empty')
def t_value_empty(context, name):
    values = {os.path.basename(v["path"]): v["value"] for v in P.found(context.res, "values")["values"]}
    assert values.get(name) is None, values


@given('the note "{rel}" with the type "{kind}" and the date "{date}" in its front matter')
def g_note(context, rel, kind, date):
    context.w.write(rel, f"---\ntype: {kind}\ndate: {date}\n---\n# Note\n")


@given('the file "{rel}" holds "{text}"')
def g_plain(context, rel, text):
    context.w.write(rel, text)


# ---- the bundles (D33, finish line) ----------------------------------------------
@then('the {which} app holds no plugin and no id or text of the four plugins')
def t_no_plugin_in_app(context, which):
    app = context.apps[which]
    manifests = [str(p.relative_to(app)) for p in app.rglob("plugin.json") if ".claude-plugin" not in p.parts]
    assert not manifests, f"plugin.json in {app.name}: {manifests}"
    found_ = {}
    for p in app.rglob("*"):
        if p.is_file() and not p.is_symlink():
            data = p.read_bytes()
            for mark in OWN_MARKS:
                if mark in data:
                    found_.setdefault(mark.decode(), []).append(str(p.relative_to(app)))
    assert not found_, found_


@then("the release app holds none of the new names of phase 6 of the test build")
def t_phase6_names(context):
    found_ = app_checks.names_in(context.apps["release"], NAMES_OF_PHASE_6)
    assert not found_, f"Werf.app holds {found_}"
    if not app_checks.names_in(context.apps["test"], NAMES_OF_PHASE_6):
        context.scenario.skip("not proven: the search does not find the name in WerfTest.app either")
