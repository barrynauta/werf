"""Test side of the stand-in for Claude Code (support/claude_standin.py, ARCHITECTURE 5.9).

    from standin import StandIn
    si = StandIn(ui)                       # ui is the UI of lib/ui.py; also stops every stand-in after the scenario
    si.setup()                             # test.json: programs.claude, sessions, signedAs; folders; config.json
    ui.start()
    ...open a Claude tab in Werf...
    s = si.attach()                        # the stand-in that Werf started in a tab (waits for its start line)
    s.mcp("look")                          # a call of an MCP tool of 5.4 through WerfLink; returns the answer dict
    s.hook("SessionStart", source="startup")
    s.ask("Bash", {"command": "ls"})       # opens a permission prompt: status waiting
    s.end_turn()
    s2 = si.start("boat-shed", folder, app="Warp")   # a stand-in outside Werf, a child of the test

Everything it reads and writes is in <test folder>/si/ (see the docstring of the stand-in). A result is a dict as
the stand-in wrote it: for an MCP call `isError`, `text`, `json` (the text parsed) and `ms`; for a hook `code`,
`out`, `ms`. The calls wait for the result (`wait=False` returns at once; then use `s.result(id)`).
"""
import json
import os
import subprocess
import sys
import time
from pathlib import Path

from ui import eventually

HERE = Path(__file__).resolve().parent
SCRIPT = (HERE.parent / "support" / "claude_standin.py").resolve()


def read_lines(path):
    try:
        text = Path(path).read_text(encoding="utf-8", errors="replace")
    except FileNotFoundError:
        return []
    out = []
    for line in text.splitlines():
        try:
            out.append(json.loads(line))
        except ValueError:
            pass
    return out


class Session:
    """One stand-in: started by the test (has `proc`) or by Werf in a tab (has only `pid`)."""

    def __init__(self, owner, sid, pid, proc=None, name=None, folder=None):
        self.owner, self.id, self.pid, self.proc = owner, sid, pid, proc
        self.name, self.folder = name, folder
        self.n = 0
        self.si = owner.si

    # ----- files
    @property
    def ctl(self):
        return self.si / f"{self.id}.ctl"

    def results(self, kind=None):
        out = read_lines(self.si / f"{self.id}.out")
        return [r for r in out if kind is None or r.get("kind") == kind or r.get("event") == kind]

    def keys(self):
        """What reached the terminal of the stand-in: {"text"}, {"paste"}, {"enter", "line"}, {"esc"} ..."""
        return read_lines(self.si / f"{self.id}.keys")

    def typed_text(self):
        """All text and pastes that reached the stand-in, joined (without keys)."""
        return "".join(k.get("text", "") + k.get("paste", "") for k in self.keys())

    def lines(self):
        """The lines that were submitted with Enter."""
        return [k["line"] for k in self.keys() if k.get("enter")]

    def session_file(self):
        """The session file of 5.9 as it is now, or None."""
        p = self.owner.sessions / f"{self.pid}.json"
        try:
            return json.loads(p.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            return None

    def alive(self):
        if self.proc is not None:
            return self.proc.poll() is None
        try:
            os.kill(self.pid, 0)
            return True
        except OSError:
            return False

    # ----- control
    def send(self, cmd, wait=False, patience=30, **fields):
        """Appends one control command; with wait=True waits for the result line that carries its id."""
        self.n += 1
        tag = f"c{self.n}"
        with open(self.ctl, "a", encoding="utf-8") as fh:
            fh.write(json.dumps({"cmd": cmd, "id": tag, **fields}) + "\n")
        return self.result(tag, patience) if wait else tag

    def result(self, tag, timeout=30, kind=None):
        """The result line of a command (the last one with that id and, when given, that kind)."""
        def find():
            hits = [r for r in read_lines(self.si / f"{self.id}.out") if r.get("id") == tag
                    and r.get("kind") not in ("tool_done",) and (kind is None or r.get("kind") == kind)]
            return hits[-1] if hits else None
        return eventually(find, f"a result of control command {tag}", timeout, 0.05)

    def status(self, status, waiting_for=None):
        self.send("status", status=status, waitingFor=waiting_for)

    def set(self, **fields):
        """Changes `name` or `cwd` of the session."""
        self.send("set", **fields)

    def ask(self, tool="Bash", tool_input=None, hook="permission", **more):
        """Opens a permission prompt (status waiting). hook: permission, question, notification, none."""
        self.send("ask", tool=tool, tool_input=tool_input or {"command": "ls"}, hook=hook, **more)

    def answered(self, timeout=10):
        """Waits for the answer of the user at the prompt: 'yes' or 'no'."""
        return eventually(lambda: ([r for r in self.results("answered")] or [None])[-1],
                          "the user answers the prompt", timeout)["answer"]

    def end_turn(self):
        self.send("end_turn")

    def interrupt(self):
        self.send("interrupt")

    def print(self, text):
        self.send("print", text=text)

    def paste_mode(self, on=True):
        self.send("paste_mode", on=on)

    def clear(self):
        """A new conversation in the same process: new session id, SessionStart with source clear."""
        self.send("clear")

    def hook(self, event, wait=True, timeout=30, **fields):
        """Starts `WerfLink hook` and writes one hook report. Returns the result: code, out, err, ms, payload."""
        return self.send("hook", wait=wait, patience=timeout, event=event, fields=fields)

    def tool(self, tool, wait=True, timeout=30, **fields):
        """A tool use as Claude Code does it: PreToolUse, the change, PostToolUse. For Edit and Write give
        file_path and content; for Bash command and run=True. Waits until it is done."""
        tag = self.send("tool", tool=tool, **fields)
        if not wait:
            return tag
        return eventually(lambda: ([r for r in read_lines(self.si / f"{self.id}.out")
                                    if r.get("id") == tag and r.get("kind") == "tool_done"] or [None])[-1],
                          f"the tool {tool} is done", timeout, 0.05)

    def mcp(self, tool, wait=True, timeout=120, **input):
        """Calls an MCP tool of 5.4 through `WerfLink mcp`. The result has isError, text, json, ms."""
        return self.send("mcp", wait=wait, patience=timeout + 5, tool=tool, input=input, timeout=timeout)

    def mcp_list(self):
        return self.send("mcp_list", wait=True)

    def mcp_raw(self, line):
        self.send("mcp_raw", line=line)

    def close(self, hook=True):
        """A normal end: SessionEnd, session file removed, exit."""
        self.send("exit", hook=hook)

    def die(self):
        """Gone at once, session file left behind."""
        self.send("die")

    def stop(self):
        """Ends the process if the test started it. Never leaves it running."""
        if self.proc is not None and self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(3)
            except Exception:
                self.proc.kill()
                self.proc.wait()
        elif self.proc is None and self.alive():
            try:
                os.kill(self.pid, 15)
            except OSError:
                pass

    def type(self, text):
        """Types text into a stand-in that the test started (its standard input). In a tab use ui3.type_in."""
        self.proc.stdin.write(text.encode("utf-8"))
        self.proc.stdin.flush()


class StandIn:
    """All stand-ins of a scenario."""

    def __init__(self, ui, bundle=None):
        self.ui = ui
        self.root = Path(ui.root)
        self.si = self.root / "si"
        self.sessions = self.root / "sessions"
        self.script = str(self.si / "claude")   # a copy of the stand-in with a shebang that finds a Python 3
        self.all = []
        self.attached = set()
        self.count = 0
        self.config = {}
        self.bundle = bundle
        ui.extra.append(self.stop_all)
        ui.standin = self

    # ----- set up
    def setup(self, signed=True, terminals=("Terminal",), name=None, **config):
        """Folders, config.json, and in test.json `programs.claude` (the stand-in), `sessions` and, when signed,
        `signedAs` (the stand-in counts as signed Claude Code, 6.4). Call before ui.start()."""
        from ui import bundle as app_bundle
        self.si.mkdir(parents=True, exist_ok=True)
        self.sessions.mkdir(parents=True, exist_ok=True)
        self.make_program()
        self.config.update(bundle=str(self.bundle or app_bundle()), sessions=str(self.sessions), **config)
        if name:
            self.config["name"] = name
        self.write_config()
        fields = {"programs": {"terminals": list(terminals), "claude": self.script}, "sessions": str(self.sessions)}
        if signed:
            fields["signedAs"] = ["claude"]
        self.ui.settings(**fields)

    def make_program(self):
        """<test folder>/si/claude: the stand-in with the shebang of the Python that runs the suite. A login shell
        of the Mac may find no python3 (the stub of Xcode answers), so `env python3` is not safe in a tab."""
        text = SCRIPT.read_text(encoding="utf-8").split("\n", 1)[1]
        target = Path(self.script)
        tmp = target.with_name("claude.new")
        tmp.write_text(f"#!{os.path.realpath(sys.executable)}\n" + text, encoding="utf-8")
        os.chmod(tmp, 0o755)
        os.replace(tmp, target)

    def write_config(self, **more):
        self.config.update(more)
        tmp = self.si / "config.json.new"
        tmp.write_text(json.dumps(self.config))
        os.replace(tmp, self.si / "config.json")

    def plugin(self, exit=0, exits=None, silent=False, out=None, delay=0):
        """What `<stand-in> plugin ...` does: exit code (all, or by a word of the arguments), no answer at all."""
        data = {"exit": exit, "exits": exits or {}, "silent": silent, "out": out, "delay": delay}
        tmp = self.si / "plugin.json.new"
        tmp.write_text(json.dumps(data))
        os.replace(tmp, self.si / "plugin.json")

    def plugin_calls(self):
        """Every `plugin` call so far: [{"args": [...], "pid", "t"}]."""
        return read_lines(self.si / "plugin.log")

    # ----- what started
    def starts(self):
        """Every start of a stand-in so far, in order: pid, sessionId, argv, cwd, resume, continue, pluginDir."""
        return read_lines(self.si / "starts.jsonl")

    def wait_start(self, count=1, timeout=15):
        return eventually(lambda: self.starts() if len(self.starts()) >= count else None,
                          f"{count} stand-in start(s) in starts.jsonl", timeout, 0.1)

    def attach(self, timeout=15, pid=None):
        """The stand-in that Werf started in a tab: waits for a start line that is not yet taken (the oldest
        one, or the one with this pid)."""
        def find():
            for s in self.starts():
                if s["pid"] in self.attached or (pid is not None and s["pid"] != pid):
                    continue
                return s
        s = eventually(find, "a stand-in starts in a tab", timeout, 0.1)
        self.attached.add(s["pid"])
        sess = Session(self, s["sessionId"], s["pid"], None, s.get("name"), s.get("cwd"))
        sess.start = s
        # the control file is named after the first id of the process, which is what starts.jsonl holds
        self.all.append(sess)
        return sess

    # ----- start it outside Werf
    def start(self, name="standin", folder=None, app=None, sid=None, args=(), tty=False, wait=True, tab=None, **config):
        """Starts a stand-in as a child of the test. `app` is told to Werf in `sessionApps` (for the session list)."""
        self.count += 1
        sid = sid or f"s-t{self.count}"
        folder = str(folder or self.ui.path("home/Documents"))
        Path(folder).mkdir(parents=True, exist_ok=True)
        if config or name:
            self.write_config(name=name, **config)
        env = {"HOME": str(self.root / "home"), "WERF_TEST_FOLDER": str(self.root), "WERF_STANDIN_ID": sid,
               "WERF_STANDIN_NAME": name, "PATH": os.environ.get("PATH", "/usr/bin:/bin")}
        if tab:
            env["WARP_FOCUS_URL"] = tab
        proc = subprocess.Popen([self.script, "--session-id", sid, *args], cwd=folder, env=env,
                                stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        sess = Session(self, sid, proc.pid, proc, name, folder)
        self.all.append(sess)
        self.attached.add(proc.pid)
        if app is not None:
            apps = dict(self.ui.test.get("sessionApps") or {})
            apps[str(proc.pid)] = app
            self.ui.settings(sessionApps=apps)
        if wait:
            eventually(lambda: sess.session_file(), f"the session file of {name}", 10, 0.05)
        return sess

    def session_files(self):
        """All session files now: [dict]."""
        out = []
        for p in sorted(self.sessions.glob("*.json")):
            try:
                out.append(json.loads(p.read_text(encoding="utf-8")))
            except (OSError, ValueError):
                pass
        return out

    # ----- end
    def stop_all(self):
        for s in self.all:
            try:
                s.stop()
            except Exception:
                pass
        # a stand-in that Werf started dies with Werf (the tab), but make sure
        for s in self.starts():
            try:
                ps = subprocess.run(["ps", "-p", str(s["pid"]), "-o", "command="], stdout=subprocess.PIPE,
                                    universal_newlines=True).stdout
                if "/si/claude" in ps:
                    os.kill(s["pid"], 15)
            except OSError:
                pass
