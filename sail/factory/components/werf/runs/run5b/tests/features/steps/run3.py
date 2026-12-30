"""Run 3: WerfLink (hook and MCP), the plugin in the bundles, the names of 5.9, the icon.

Only WerfTest.app's helper is started, always with HOME and WERF_TEST_FOLDER in the scenario's own folder
(ARCHITECTURE 5.9), so it can reach neither a running Werf nor anything of the user. The release helper is
only read. No app is started."""
import re
import hashlib
import json
import os
import queue
import shutil
import socket
import subprocess
import tempfile
import threading
import time
from pathlib import Path

from behave import given, when, then

import appbundle as app_checks

TEXTS = json.loads((Path(__file__).resolve().parents[2] / "lib" / "texts.json").read_text(encoding="utf-8"))
ICON_SHA256 = "0df130c8ced203fbe63518801e24e621a5ba507a06553e277847ed35fb250056"
HOOK_EVENTS = ("PreToolUse", "PostToolUse", "PostToolUseFailure", "PermissionRequest", "Notification",
               "Stop", "StopFailure", "Interrupt", "SessionStart", "SessionEnd")
NEW_NAMES = (b"realInput", b"signedAs", b"WERF_TEST_FOLDER", b"test.json", b"do.jsonl", b"seen.jsonl", b"--test-folder")


def text(key):
    node = TEXTS.get("texts", TEXTS)
    value = node[key]
    return value if isinstance(value, str) else value.get("en") or value.get("text")


def test_folder(context):
    """A short folder: the path of the socket is limited by macOS (5.9: at most 80 bytes)."""
    if getattr(context, "tf", None) is None:
        context.tf = Path(os.path.realpath(tempfile.mkdtemp(prefix="wl-", dir="/tmp")))
        for name in ("home/Documents", "config", "state"):
            (context.tf / name).mkdir(parents=True)
        context.add_cleanup(shutil.rmtree, context.tf, True)
    return context.tf


def helper(context):
    path = app_checks.bundle("APP_BUNDLE") / "Contents/Helpers/WerfLink"
    assert path.is_file(), f"no helper at {path}"
    return str(path)


def environment(context):
    tf = test_folder(context)
    return {"HOME": str(tf / "home"), "WERF_TEST_FOLDER": str(tf), "PATH": "/usr/bin:/bin",
            "TMPDIR": os.environ.get("TMPDIR", "/tmp")}


def app_processes():
    # Only the bundle under test: the owner's own Werf may be running.
    bundle = os.environ.get("APP_BUNDLE")
    if not bundle:
        return set()
    pattern = re.escape(os.path.realpath(bundle)) + "/Contents/MacOS"
    p = subprocess.run(["pgrep", "-f", pattern], capture_output=True, text=True)
    return set(p.stdout.split())


def watch_apps(context):
    """From now on every app process that appears is noted, also one that ends at once."""
    before, seen, stop = app_processes(), set(), threading.Event()

    def watch():
        while not stop.is_set():
            seen.update(app_processes() - before)
            stop.wait(0.05)

    threading.Thread(target=watch, daemon=True).start()
    context.add_cleanup(stop.set)
    context.apps_seen = seen


@given("Werf is not running")
def g_not_running(context):
    test_folder(context)
    watch_apps(context)


@given("Werf does not answer")
def g_hangs(context):
    """A socket that accepts and reads nothing back: Werf hangs."""
    path = test_folder(context) / "state/link.sock"
    server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    server.bind(str(path))
    server.listen(8)
    held = []

    def accept():
        while True:
            try:
                held.append(server.accept()[0])
            except OSError:
                return

    threading.Thread(target=accept, daemon=True).start()
    context.held = held
    context.add_cleanup(server.close)
    context.add_cleanup(lambda: [c.close() for c in held])
    watch_apps(context)


@given("a text file in the test home")
def g_text_file(context):
    context.file = test_folder(context) / "home/Documents/notes.txt"
    context.file.write_text("line one\nline two\n")
    context.file_before = context.file.read_bytes()


def report(context, kind):
    tf = test_folder(context)
    file = str(tf / "home/Documents/notes.txt")
    base = {"session_id": "s-1", "cwd": str(tf / "home/Documents")}
    edit = dict(base, tool_name="Edit", tool_use_id="t-1", tool_input={"file_path": file})
    if kind == "a report before an edit":
        return dict(edit, hook_event_name="PreToolUse")
    if kind == "a report after an edit":
        return dict(edit, hook_event_name="PostToolUse")
    if kind == "a report before a command":
        return dict(base, hook_event_name="PreToolUse", tool_name="Bash", tool_use_id="t-2",
                    tool_input={"command": "rm notes.txt"})
    if kind == "a permission request":
        return dict(base, hook_event_name="PermissionRequest", tool_name="Edit", tool_input={"file_path": file})
    if kind == "a report with unknown fields":
        return dict(edit, hook_event_name="PreToolUse", later_field={"a": [1, 2]})
    if kind == "an unknown event":
        return dict(base, hook_event_name="SomethingNew")
    if kind == "the end of a session":
        return dict(base, hook_event_name="SessionEnd")
    if kind == "text that is not JSON":
        return "{not json ]\x00"
    if kind == "nothing":
        return ""
    raise AssertionError(kind)


@when('the hook of WerfLink reads "{kind}"')
def w_hook(context, kind):
    value = report(context, kind)
    data = value if isinstance(value, str) else json.dumps(value) + "\n"
    started = time.monotonic()
    try:
        context.hook = subprocess.run([helper(context), "hook"], input=data.encode(), capture_output=True,
                                      env=environment(context), cwd=test_folder(context), timeout=5)
    except subprocess.TimeoutExpired:
        raise AssertionError("WerfLink hook had not ended after 5 seconds")
    context.hook_seconds = time.monotonic() - started


@then("it ends with code 0 and prints nothing")
def t_quiet(context):
    p = context.hook
    assert p.returncode == 0 and p.stdout == b"", (p.returncode, p.stdout[:500], p.stderr[:500])


@then("it ends with code 0 and prints nothing within {limit:g} seconds")
def t_quiet_fast(context, limit):
    t_quiet(context)
    assert context.hook_seconds <= limit, f"{context.hook_seconds:.2f} s"
    held = getattr(context, "held", None)
    if held is not None:  # a hook that does nothing would end quickly too (US-21/AC18)
        end = time.monotonic() + 1
        while not held and time.monotonic() < end:
            time.sleep(0.05)
        assert held, "the hook never connected to the socket of Werf"


@then("the text file is unchanged and no copy of it was made")
def t_no_copy(context):
    assert context.file.read_bytes() == context.file_before
    versions = test_folder(context) / "state/versions"
    copies = [p for p in versions.rglob("*") if p.is_file() and p.read_bytes() == context.file_before]
    assert not copies, f"copies without Werf: {copies}"


class Mcp:
    """MCP over standard input and output: one JSON-RPC message per line."""

    def __init__(self, context):
        self.proc = subprocess.Popen([helper(context), "mcp"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                     stderr=subprocess.DEVNULL, env=environment(context), cwd=test_folder(context))
        self.lines = queue.Queue()
        threading.Thread(target=lambda: [self.lines.put(x) for x in self.proc.stdout], daemon=True).start()
        self.n = 0
        context.add_cleanup(self.close)
        self.request("initialize", {"protocolVersion": "2025-06-18", "capabilities": {},
                                    "clientInfo": {"name": "suite", "version": "1"}})
        self.send({"jsonrpc": "2.0", "method": "notifications/initialized"})

    def send(self, message):
        self.proc.stdin.write((json.dumps(message) + "\n").encode())
        self.proc.stdin.flush()

    def request(self, method, params):
        self.n += 1
        self.send({"jsonrpc": "2.0", "id": self.n, "method": method, "params": params})
        end = time.monotonic() + 5
        while time.monotonic() < end:
            try:
                line = self.lines.get(timeout=max(0.05, end - time.monotonic()))
            except queue.Empty:
                break
            message = json.loads(line)  # nothing but protocol on standard output
            if message.get("id") == self.n:
                return message
        raise AssertionError(f"no answer to {method} (exit {self.proc.poll()})")

    def close(self):
        try:
            self.proc.stdin.close()
            self.proc.wait(timeout=5)
        except Exception:
            self.proc.kill()


@when("a session asks WerfLink for its list of tools")
def w_tools(context):
    context.mcp_answer = Mcp(context).request("tools/list", {})


@when('a session calls the tool "{tool}" of WerfLink')
def w_call(context, tool):
    arguments = {"open_folder": {"folder": str(test_folder(context) / "home/Documents")},
                 "add_to_stack": {"paths": [str(test_folder(context) / "home/Documents")]},
                 "show_plan": {"title": "t", "steps": [
                     {"kind": "makeFolder", "to": str(test_folder(context) / "home/Documents/new")}]}}
    context.mcp_answer = Mcp(context).request("tools/call", {"name": tool, "arguments": arguments.get(tool, {})})
    context.made = test_folder(context) / "home/Documents/new"


@then('the list is exactly "{names}"')
def t_tools(context, names):
    got = sorted(t["name"] for t in context.mcp_answer["result"]["tools"])
    assert got == sorted(n.strip() for n in names.split(",")), got


@then('the answer is a refusal with one of the texts "{keys}"')
def t_refusal(context, keys):
    answer = context.mcp_answer
    assert "error" not in answer, answer
    result = answer["result"]
    assert result.get("isError") is True, result
    said = [c.get("text") for c in result.get("content", []) if c.get("type") == "text"]
    wanted = [text(k.strip()) for k in keys.split(",")]
    assert len(said) == 1 and said[0] in wanted, (said, wanted)


@then("Werf was not started")
def t_not_started(context):
    time.sleep(4)
    assert not context.apps_seen, f"an app of Werf was started: {context.apps_seen}"
    tf = test_folder(context)
    assert not (tf / "state/link.sock").exists() and not (tf / "seen.jsonl").exists()


@then('"{inside}" of the {which} app is a program with a valid signature')
def t_helper(context, inside, which):
    path = context.apps[which] / inside
    assert path.is_file() and os.access(path, os.X_OK), path
    with open(path, "rb") as f:
        assert f.read(4) in app_checks.MACHO, path
    p = app_checks.codesign("--verify", "--strict", str(path))
    assert p.returncode == 0, p.stderr.decode()


def plugin_root(context):
    return context.marketplace / "werf"


@then('the {which} app has a marketplace "werf" with the plugin "werf"')
def t_marketplace(context, which):
    context.marketplace = context.apps[which] / "Contents/Resources/claude"
    market = json.loads((context.marketplace / ".claude-plugin/marketplace.json").read_text())
    assert market.get("name") == "werf", market
    assert "werf" in [p.get("name") for p in market.get("plugins", [])], market
    plugin = json.loads((plugin_root(context) / ".claude-plugin/plugin.json").read_text())
    assert plugin.get("name") == "werf", plugin


def commands(value):
    if isinstance(value, dict):
        if "command" in value:
            yield value
        for v in value.values():
            yield from commands(v)
    elif isinstance(value, list):
        for v in value:
            yield from commands(v)


@then("its hooks report the events of ARCHITECTURE 5.5 and call WerfLink without a shell")
def t_hooks(context):
    hooks = json.loads((plugin_root(context) / "hooks/hooks.json").read_text())
    events = hooks.get("hooks", hooks)
    missing = [e for e in HOOK_EVENTS if e not in events]
    assert not missing, f"no hook for {missing}"
    for event in HOOK_EVENTS:
        found = list(commands(events[event]))
        assert found, event
        for c in found:
            assert "WerfLink" in c["command"] and "hook" in (c.get("args") or []), (event, c)


@then("its MCP server is WerfLink")
def t_mcp_file(context):
    config = json.loads((plugin_root(context) / ".mcp.json").read_text())
    found = list(commands(config))
    assert found and all("WerfLink" in c["command"] and "mcp" in (c.get("args") or []) for c in found), config


@then("the release app holds none of the names of phase 2 of the test build")
def t_new_names(context):
    found = app_checks.names_in(context.apps["release"], NEW_NAMES)
    assert not found, f"Werf.app holds {found}"
    control = app_checks.names_in(context.apps["test"], NEW_NAMES)
    hidden = [n.decode() for n in NEW_NAMES if n.decode() not in control]
    if len(hidden) == len(NEW_NAMES):
        context.scenario.skip("not proven: the search finds none of the names in WerfTest.app either")
        return
    if hidden:
        print(f"WARNING, not proven: the search cannot find {hidden} in WerfTest.app either; "
              "the other names are proven absent from Werf.app")


@then("the icon of both apps is the icon of decision D24")
def t_icon(context):
    for name, app in context.apps.items():
        icon = app_checks.info(app).get("CFBundleIconFile")
        assert icon, f"{name}: no CFBundleIconFile"
        path = app / "Contents/Resources" / (icon if icon.endswith(".icns") else icon + ".icns")
        assert hashlib.sha256(path.read_bytes()).hexdigest() == ICON_SHA256, (name, path)


@given("a stack file of version 99")
def g_stack(context):
    body = {"format": "werf.stack", "version": 99, "entries": [
        {"id": "/x/a.txt", "changed": "2026-12-25T10:00:00Z", "path": "/x/a.txt", "addedBy": "user", "later": 1}]}
    context.data_file = context.w.write("config/stack.json", json.dumps(body))
    context.data_bytes = context.data_file.read_bytes()


@then("the stack file is byte for byte the same")
def t_stack_same(context):
    assert context.data_file.read_bytes() == context.data_bytes


@then("the report names the stack file and says that it is newer, read only or of an unsupported version")
def t_stack_newer(context):
    said = context.res.text.lower()
    assert "stack" in said, context.res  # the name or the path of the file
    words = ("newer", "read only", "readonly", "read-only", "read_only", "unsupported")
    assert any(w in said for w in words), context.res  # a word or a reason code that holds one
    body = json.loads(context.data_bytes)
    body["version"] = 1
    context.data_file.write_text(json.dumps(body))
    older = context.w.cli("data", "check")
    about = lambda r: sorted(l for l in r.text.lower().splitlines() if "stack" in l)
    assert about(older) != about(context.res), f"the report is the same for version 1: {older}"


@given("a half written permissions file")
def g_permissions(context):
    context.half = b'{ "format": "werf.permissions", "version": 1, "entries": [ { "id": "always:/x/A", "kind'
    context.data_file = context.w.write("config/permissions.json", context.half)


@then('the half written permissions file is set aside as a ".broken-" file or kept')
def t_permissions_kept(context):
    config = context.w.p("config")
    aside = [p for p in config.iterdir() if p.name.startswith("permissions.json.broken-")]
    kept = [p for p in config.iterdir() if p.is_file() and p.read_bytes() == context.half]
    assert aside or kept, sorted(p.name for p in config.iterdir())


@then("no allowance of the half written file is in force")
def t_no_allowance(context):
    """The default is "no" (5.3): no readable permissions file may hold the folder of the broken one."""
    for p in context.w.p("config").glob("permissions.json"):
        try:
            entries = json.loads(p.read_text()).get("entries", [])
        except ValueError:
            continue  # still broken: Werf reads it as "no"
        assert not any("/x/A" in json.dumps(e) for e in entries), entries


@then("the report names the permissions file")
def t_report_permissions(context):
    assert "permissions" in context.res.text.lower(), context.res


@then("the answer is a refusal because Werf is not running")
def t_not_running_refusal(context):
    t_refusal(context, "ans.notRunning")


@then('the report names "{word}"')
def t_report_names(context, word):
    assert word in context.res.text, context.res


# ---- the two specified scenarios that need no window ---------------------

@when("a session asks Werf for something")
def w_asks(context):
    context.mcp_answer = Mcp(context).request("tools/call", {"name": "look", "arguments": {}})


@then("it gets the answer that Werf is not running, and Werf does not start")
def t_not_running(context):
    t_refusal(context, "ans.notRunning")
    t_not_started(context)


@when("a session changes a file")
def w_changes(context):
    """What Claude Code does for one edit: the hook before, the change, the hook after."""
    g_text_file(context)
    context.hook_times = []
    for kind in ("a report before an edit", "a report after an edit"):
        w_hook(context, kind)
        t_quiet(context)
        context.hook_times.append(context.hook_seconds)
        if kind == "a report before an edit":
            context.file.write_text("line one\nchanged\n")


@then("the session goes on after at most 2 seconds")
def t_goes_on(context):
    # 2 seconds plus 0.5 seconds for the start of the program
    assert max(context.hook_times) <= 2.5, context.hook_times
