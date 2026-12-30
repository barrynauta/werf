#!/usr/bin/env python3
"""The stand-in for Claude Code (ARCHITECTURE 5.9). Standard library only, starts fast.

Werf starts it in a tab (test.json `programs.claude`), or the test starts it outside Werf (lib/standin.py).
It does what the real program does, as far as Werf can see it:
  * switches marked paste on (ESC[?2004h), writes its session file (5.9) by a rename,
  * echoes what is typed at its prompt, so a test can read the terminal screen,
  * answers `plugin ...` (exit code from <test>/si/plugin.json), `--version`,
  * logs its arguments (starts.jsonl), takes `--plugin-dir`, `--resume [id]`, `--continue`, `--session-id id`,
  * sends SessionStart at its start (hook, through WerfLink hook),
  * is controlled by the test through a control file.

Everything lives in <test folder>/si/ (the test folder is $WERF_TEST_FOLDER):
  config.json        read at the start: {"bundle": "<WerfTest.app>", "sessions": "<folder>", "name": "boat-shed",
                      "status": "idle", "hooks": true, "start_hook": true, "env": {...}, "on_start": [commands],
                      "prompt": "> ", "busy_on_enter": false}
                     `bundle` is needed for WerfLink. `sessions` defaults to the `sessions` field of test.json.
  plugin.json        read at every `plugin` call: {"exit": 0, "exits": {"install": 1}, "silent": false,
                      "out": "text", "delay": 0}. `silent` means: no answer (sleeps, at most 120 s).
  plugin.log         one JSON line per `plugin` call: {"args": [...], "pid": n, "t": s}
  starts.jsonl       one JSON line per start: {"pid", "sessionId", "argv", "cwd", "resume", "continue",
                      "pluginDir", "isTty", "t"}
  <id>.ctl           control file, JSON lines added by the test (lines there at the start are ignored)
  <id>.out           results, one JSON line each (MCP answers, hook results, answers to a question, events)
  <id>.keys          what reached the terminal: {"text": "ab"}, {"paste": "..."}, {"enter": true, "line": "..."},
                      {"backspace": true}, {"esc": true}, {"ctrl": "c"}, {"seq": "[15~"}, {"answer": "yes"}
  <id>: the first session id of this process (from --session-id, else --resume, else $WERF_STANDIN_ID, else
        s-<pid>).

Control commands (JSON per line; "id" is copied into the result):
  {"cmd":"status","status":"busy|idle|shell|waiting","waitingFor":"permission prompt"}
  {"cmd":"set","name":"x","cwd":"/y"}                       change fields of the session file
  {"cmd":"ask","tool":"Bash","tool_input":{...},"hook":"permission|question|notification|none",
        "waitingFor":"permission prompt","text":"Do you want to proceed?"}
        opens a question: status waiting, the screen shows the text. A typed 1/y/yes allows (PostToolUse
        follows), 2/n/no or Esc refuses. Result line {"event":"answered","answer":"yes|no"}.
  {"cmd":"close_question"}                                  status busy, no hook
  {"cmd":"end_turn"}                                        status idle, Stop hook, prompt on screen
  {"cmd":"interrupt"}                                       status idle, Interrupt hook
  {"cmd":"hook","event":"PreToolUse","fields":{...}}        any hook report; fields are added to the base
  {"cmd":"tool","tool":"Edit|Write|Bash","file_path":"/x","content":"text","command":"ls","run":true,
        "fail":false,"skip_post":false}                     Pre hook, the change itself, Post hook
  {"cmd":"mcp","tool":"look","input":{}}                    MCP tools/call through `WerfLink mcp`
  {"cmd":"mcp_list"}  {"cmd":"mcp_raw","line":"..."}  {"cmd":"mcp_close"}
  {"cmd":"print","text":"..."}                              text on the terminal screen
  {"cmd":"paste_mode","on":false}                           ESC[?2004l / h
  {"cmd":"clear"}                                           new session id, SessionStart source clear
  {"cmd":"exit","code":0,"hook":true}                       SessionEnd hook, remove session file, exit
  {"cmd":"die"}                                             leave at once (session file stays)
"""
import json
import os
import signal
import sys
import threading
import time

START = time.time()
FOLDER = os.environ.get("WERF_TEST_FOLDER") or ""
SI = os.path.join(FOLDER, "si") if FOLDER else ""
LOCK = threading.Lock()


def now_ms():
    return int(time.time() * 1000)


def jread(path, default):
    try:
        with open(path, "r", encoding="utf-8") as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return default


def append_line(path, obj):
    data = (json.dumps(obj) + "\n").encode("utf-8")
    with LOCK:
        fd = os.open(path, os.O_WRONLY | os.O_APPEND | os.O_CREAT, 0o644)
        try:
            os.write(fd, data)
        finally:
            os.close(fd)


def write_term(data):
    if isinstance(data, str):
        data = data.encode("utf-8")
    with LOCK:
        try:
            os.write(1, data)
        except OSError:
            pass


# ------------------------------------------------------------------ plugin sub-commands
def plugin_main(args):
    os.makedirs(SI, exist_ok=True)
    append_line(os.path.join(SI, "plugin.log"), {"args": args, "pid": os.getpid(), "t": time.time()})
    cfg = jread(os.path.join(SI, "plugin.json"), {})
    time.sleep(float(cfg.get("delay") or 0))
    if cfg.get("silent"):
        time.sleep(120)
        sys.exit(1)
    code = cfg.get("exit", 0)
    text = " ".join(args)
    for key, value in (cfg.get("exits") or {}).items():
        if key in text:
            code = value
    if cfg.get("out"):
        print(cfg["out"])
    if code:
        print("error: plugin command failed", file=sys.stderr)
    sys.exit(int(code))


# ------------------------------------------------------------------ the session
class Standin:
    def __init__(self, argv):
        self.argv = argv
        self.cfg = jread(os.path.join(SI, "config.json"), {})
        self.test = jread(os.path.join(FOLDER, "test.json"), {})
        self.pid = os.getpid()
        self.cwd = os.getcwd()
        self.plugin_dir = None
        self.resume = False
        self.cont = False
        sid = None
        i = 0
        while i < len(argv):
            a = argv[i]
            nxt = argv[i + 1] if i + 1 < len(argv) else None
            if a == "--plugin-dir" and nxt:
                self.plugin_dir = nxt
                i += 1
            elif a == "--session-id" and nxt:
                sid = nxt
                i += 1
            elif a in ("--resume", "-r"):
                self.resume = True
                if nxt and not nxt.startswith("-"):
                    sid = sid or nxt
                    i += 1
            elif a in ("--continue", "-c"):
                self.cont = True
            elif a in ("--name", "-n") and nxt:
                self.cfg.setdefault("name", nxt)
                i += 1
            i += 1
        self.sid = sid or os.environ.get("WERF_STANDIN_ID") or ("s-%d" % self.pid)
        self.first_id = self.sid
        self.name = self.cfg.get("name") or os.environ.get("WERF_STANDIN_NAME") or "standin"
        self.status = self.cfg.get("status") or "idle"
        self.waiting_for = None
        self.question = None            # dict while a question is open
        self.prompt = self.cfg.get("prompt", "> ")
        self.line = ""
        self.pasting = None
        self.paste_on = True
        self.sessions = self.cfg.get("sessions") or self.test.get("sessions") or os.path.join(FOLDER, "sessions")
        self.ctl = os.path.join(SI, self.first_id + ".ctl")
        self.out = os.path.join(SI, self.first_id + ".out")
        self.keys = os.path.join(SI, self.first_id + ".keys")
        self.offset = 0
        self.rest = b""
        self.mcp = None
        self.mcp_next = 1
        self.mcp_wait = {}
        self.mcp_lock = threading.Lock()
        self.tty = os.isatty(0)
        self.old_tty = None
        self.alive = True
        self.use_ids = 0

    # ----- files
    def result(self, obj):
        append_line(self.out, obj)

    def session_file(self):
        return os.path.join(self.sessions, "%d.json" % self.pid)

    def write_session(self):
        data = {"pid": self.pid, "sessionId": self.sid, "cwd": self.cwd, "name": self.name,
                "kind": "interactive", "status": self.status, "updatedAt": now_ms()}
        if self.status == "waiting":
            data["waitingFor"] = self.waiting_for or "permission prompt"
        os.makedirs(self.sessions, exist_ok=True)
        tmp = os.path.join(self.sessions, ".%d.json.tmp" % self.pid)
        with open(tmp, "w", encoding="utf-8") as fh:
            json.dump(data, fh)
        os.replace(tmp, self.session_file())

    def remove_session(self):
        try:
            os.unlink(self.session_file())
        except OSError:
            pass

    # ----- WerfLink
    def link(self):
        bundle = self.cfg.get("bundle")
        if not bundle:
            return None
        path = os.path.join(bundle, "Contents", "Helpers", "WerfLink")
        return path if os.path.exists(path) else None

    def link_env(self):
        env = {"HOME": os.path.join(FOLDER, "home"), "WERF_TEST_FOLDER": FOLDER,
               "PATH": os.environ.get("PATH", "/usr/bin:/bin"),
               "CLAUDE_CODE_SESSION_ID": self.sid, "CLAUDE_PID": str(self.pid)}
        env.update({k: str(v) for k, v in (self.cfg.get("env") or {}).items()})
        return env

    def base_hook(self, event):
        return {"hook_event_name": event, "session_id": self.sid, "cwd": self.cwd,
                "transcript_path": os.path.join(FOLDER, "home", ".claude", "t-%s.jsonl" % self.sid),
                "permission_mode": "default"}

    def hook(self, event, fields=None, tag=None):
        """Starts `WerfLink hook` as a child, writes one JSON object to its stdin. Returns the result dict."""
        import subprocess
        link = self.link()
        payload = self.base_hook(event)
        payload.update(fields or {})
        res = {"kind": "hook", "event": event, "payload": payload}
        if tag is not None:
            res["id"] = tag
        if not link or self.cfg.get("hooks") is False:
            res["skipped"] = "no WerfLink" if not link else "hooks off"
            self.result(res)
            return res
        t0 = time.time()
        try:
            p = subprocess.run([link, "hook"], input=json.dumps(payload).encode("utf-8"), env=self.link_env(),
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=20, cwd=self.cwd)
            res.update(code=p.returncode, out=p.stdout.decode("utf-8", "replace"),
                       err=p.stderr.decode("utf-8", "replace")[-500:])
        except Exception as e:  # a timeout or a missing program is data for the test
            res["error"] = repr(e)
        res["ms"] = int((time.time() - t0) * 1000)
        self.result(res)
        return res

    def hook_async(self, event, fields=None, tag=None):
        threading.Thread(target=self.hook, args=(event, fields, tag), daemon=True).start()

    # ----- MCP
    def mcp_start(self):
        import subprocess
        with self.mcp_lock:
            if self.mcp is not None and self.mcp.poll() is None:
                return True
            link = self.link()
            if not link:
                return False
            self.mcp = subprocess.Popen([link, "mcp"], env=self.link_env(), stdin=subprocess.PIPE,
                                        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, cwd=self.cwd)
            threading.Thread(target=self.mcp_reader, args=(self.mcp,), daemon=True).start()
            self.mcp_wait = {}
            init = {"jsonrpc": "2.0", "id": 0, "method": "initialize",
                    "params": {"protocolVersion": "2025-06-18", "capabilities": {},
                               "clientInfo": {"name": "claude-code", "version": "2.1.358"}}}
            ev = threading.Event()
            self.mcp_wait[0] = [ev, None]
            self.mcp.stdin.write((json.dumps(init) + "\n").encode("utf-8"))
            self.mcp.stdin.flush()
        ev.wait(15)
        reply = self.mcp_wait.get(0, [None, None])[1]
        self.result({"kind": "mcp_init", "reply": reply})
        self.mcp_send({"jsonrpc": "2.0", "method": "notifications/initialized"})
        return reply is not None

    def mcp_reader(self, proc):
        for raw in iter(proc.stdout.readline, b""):
            try:
                msg = json.loads(raw.decode("utf-8", "replace"))
            except ValueError:
                self.result({"kind": "mcp_garbage", "line": raw.decode("utf-8", "replace")[:500]})
                continue
            slot = self.mcp_wait.get(msg.get("id")) if isinstance(msg, dict) else None
            if slot is not None:
                slot[1] = msg
                slot[0].set()
            else:
                self.result({"kind": "mcp_other", "message": msg})

    def mcp_send(self, obj):
        if isinstance(obj, str):
            data = obj
        else:
            data = json.dumps(obj)
        with self.mcp_lock:
            self.mcp.stdin.write((data + "\n").encode("utf-8"))
            self.mcp.stdin.flush()

    def mcp_request(self, method, params, tag, timeout=120, extra=None):
        if not self.mcp_start():
            self.result({"id": tag, "kind": "mcp", "error": "no WerfLink or no answer to initialize"})
            return
        with self.mcp_lock:
            n = self.mcp_next
            self.mcp_next += 1
            ev = threading.Event()
            self.mcp_wait[n] = [ev, None]
        t0 = time.time()
        try:
            self.mcp_send({"jsonrpc": "2.0", "id": n, "method": method, "params": params})
        except (OSError, ValueError) as e:
            self.result({"id": tag, "kind": "mcp", "error": "write failed: %r" % (e,)})
            return
        ev.wait(timeout)
        msg = self.mcp_wait[n][1]
        res = {"id": tag, "kind": "mcp", "method": method, "ms": int((time.time() - t0) * 1000)}
        res.update(extra or {})
        if msg is None:
            res["error"] = "no answer in %s s" % timeout
        elif "error" in msg:
            res["rpcError"] = msg["error"]
        else:
            r = msg.get("result") or {}
            res["isError"] = bool(r.get("isError"))
            content = r.get("content")
            if isinstance(content, list) and content:
                text = content[0].get("text", "")
                res["text"] = text
                try:
                    res["json"] = json.loads(text)
                except ValueError:
                    pass
            else:
                res["result"] = r
        self.result(res)

    def mcp_async(self, *a, **kw):
        threading.Thread(target=self.mcp_request, args=a, kwargs=kw, daemon=True).start()

    def mcp_close(self):
        if self.mcp is not None:
            try:
                self.mcp.stdin.close()
            except OSError:
                pass
            try:
                self.mcp.terminate()
            except OSError:
                pass

    # ----- state
    def set_status(self, status, waiting_for=None):
        self.status = status
        self.waiting_for = waiting_for if status == "waiting" else None
        self.write_session()

    def show_prompt(self):
        self.line = ""
        write_term("\r\n" + self.prompt)

    # ----- control commands
    def command(self, c):
        cmd = c.get("cmd")
        tag = c.get("id")
        if cmd == "status":
            self.set_status(c.get("status", "idle"), c.get("waitingFor"))
        elif cmd == "set":
            if "name" in c:
                self.name = c["name"]
            if "cwd" in c:
                self.cwd = c["cwd"]
                try:
                    os.chdir(self.cwd)
                except OSError:
                    pass
            self.write_session()
        elif cmd == "ask":
            self.ask(c)
        elif cmd == "close_question":
            self.question = None
            self.set_status("busy")
        elif cmd == "end_turn":
            self.question = None
            self.set_status("idle")
            self.hook_async("Stop", None, tag)
            self.show_prompt()
        elif cmd == "interrupt":
            self.question = None
            self.set_status("idle")
            self.hook_async("Interrupt", None, tag)
        elif cmd == "hook":
            self.hook_async(c.get("event", "Notification"), c.get("fields"), tag)
        elif cmd == "tool":
            threading.Thread(target=self.tool, args=(c,), daemon=True).start()
        elif cmd == "mcp":
            self.mcp_async("tools/call", {"name": c["tool"], "arguments": c.get("input") or {}}, tag,
                           timeout=c.get("timeout", 120), extra={"tool": c["tool"]})
        elif cmd == "mcp_list":
            self.mcp_async("tools/list", {}, tag)
        elif cmd == "mcp_raw":
            if self.mcp_start():
                self.mcp_send(c["line"])
        elif cmd == "mcp_close":
            self.mcp_close()
        elif cmd == "print":
            write_term(c.get("text", "").replace("\n", "\r\n"))
        elif cmd == "paste_mode":
            self.paste_on = bool(c.get("on", True))
            write_term("\x1b[?2004h" if self.paste_on else "\x1b[?2004l")
        elif cmd == "clear":
            self.sid = "%s-c%d" % (self.first_id, int(time.time() * 1000) % 100000)
            self.write_session()
            self.hook_async("SessionStart", {"source": "clear"}, tag)
        elif cmd == "exit":
            if c.get("hook", True):
                self.hook("SessionEnd", None, tag)
            self.finish(int(c.get("code", 0)))
        elif cmd == "die":
            self.finish(int(c.get("code", 1)), remove=False)
        else:
            self.result({"id": tag, "kind": "error", "error": "unknown command %r" % (cmd,)})

    def ask(self, c):
        tag = c.get("id")
        tool = c.get("tool", "Bash")
        tin = c.get("tool_input") or {"command": "ls"}
        how = c.get("hook", "permission")
        self.question = {"tool": tool, "tool_input": tin, "id": tag}
        self.set_status("waiting", c.get("waitingFor", "permission prompt"))
        write_term("\r\n" + c.get("text", "Do you want to proceed? 1. Yes  2. No") + "\r\n> ")
        if how == "permission":
            self.hook_async("PermissionRequest", {"tool_name": tool, "tool_input": tin}, tag)
        elif how == "question":
            self.hook_async("PreToolUse", {"tool_name": "AskUserQuestion", "tool_input": tin,
                                           "questions": c.get("questions") or tin.get("questions") or [],
                                           "tool_use_id": "tu-%d" % now_ms()}, tag)
        elif how == "notification":
            self.hook_async("Notification", {"notification_type": "permission_prompt"}, tag)

    def answered(self, yes):
        q, self.question = self.question, None
        self.set_status("busy")
        self.result({"event": "answered", "answer": "yes" if yes else "no", "id": q.get("id")})
        if yes and q:
            self.hook_async("PostToolUse", {"tool_name": q["tool"], "tool_input": q["tool_input"],
                                            "tool_use_id": "tu-%d" % now_ms()})

    def tool(self, c):
        tag = c.get("id")
        name = c.get("tool", "Edit")
        if name == "Bash":
            tin = {"command": c.get("command", "true")}
        else:
            tin = {"file_path": c.get("file_path")}
            if name == "Edit":
                tin.update(old_string=c.get("old_string", ""), new_string=c.get("new_string", ""))
            else:
                tin["content"] = c.get("content", "")
        use = "tu-%d" % now_ms()
        if self.status == "idle":
            self.set_status("shell" if name == "Bash" else "busy")
        self.hook("PreToolUse", {"tool_name": name, "tool_input": tin, "tool_use_id": use}, tag)
        time.sleep(float(c.get("delay", 0)))
        code = None
        try:
            if name == "Bash" and c.get("run"):
                import subprocess
                code = subprocess.run(tin["command"], shell=True, cwd=self.cwd, stdout=subprocess.DEVNULL,
                                      stderr=subprocess.DEVNULL).returncode
            elif name in ("Edit", "Write") and c.get("content") is not None:
                with open(tin["file_path"], "w", encoding="utf-8") as fh:
                    fh.write(c["content"])
        except OSError as e:
            self.result({"id": tag, "kind": "tool_error", "error": repr(e)})
        if not c.get("skip_post"):
            self.hook("PostToolUseFailure" if c.get("fail") else "PostToolUse",
                      {"tool_name": name, "tool_input": tin, "tool_use_id": use}, tag)
        self.result({"id": tag, "kind": "tool_done", "tool": name, "exit": code})

    def finish(self, code=0, remove=True):
        self.alive = False
        self.mcp_close()
        if remove:
            self.remove_session()
        self.restore_tty()
        os._exit(code)

    # ----- the terminal
    def raw(self):
        if not self.tty:
            return
        import termios
        import tty
        try:
            self.old_tty = termios.tcgetattr(0)
            tty.setraw(0)
        except Exception:
            self.old_tty = None

    def restore_tty(self):
        if self.old_tty is not None:
            import termios
            try:
                termios.tcsetattr(0, termios.TCSADRAIN, self.old_tty)
            except Exception:
                pass
            self.old_tty = None

    def keylog(self, obj):
        append_line(self.keys, obj)

    def typed(self, data):
        """Bytes from the terminal: echo, log, act. A paste is one event; the keys are one event per run."""
        text = ""
        i = 0
        n = len(data)

        def flush_text():
            nonlocal text
            if text:
                self.line += text
                write_term(text)
                self.keylog({"text": text})
                text = ""

        while i < n:
            b = data[i:i + 1]
            if self.pasting is not None:
                had = len(self.pasting)
                joined = self.pasting + data[i:]  # the end mark may be split over two chunks
                end = joined.find(b"\x1b[201~")
                if end < 0:
                    self.pasting = joined
                    return
                s = joined[:end].decode("utf-8", "replace")
                self.pasting = None
                self.line += s
                write_term(s.replace("\n", "\r\n"))
                self.keylog({"paste": s})
                i += end + 6 - had
                continue
            if b == b"\x1b":
                flush_text()
                m = i + 1
                if data[m:m + 1] in (b"[", b"O"):
                    m += 1
                    while m < n and not (0x40 <= data[m] <= 0x7e):
                        m += 1
                    seq = data[i + 1:m + 1].decode("latin-1")
                    if seq == "[200~":
                        self.pasting = b""
                    else:
                        self.keylog({"seq": seq})
                    i = m + 1
                    continue
                self.keylog({"esc": True})
                if self.question is not None:
                    self.question_done(False, esc=True)
                elif self.status in ("busy", "shell"):
                    self.set_status("idle")
                    self.hook_async("Interrupt")
                i += 1
                continue
            c = data[i]
            if c in (13, 10):
                flush_text()
                self.enter()
            elif c in (127, 8):
                flush_text()
                self.keylog({"backspace": True})
                if self.line:
                    self.line = self.line[:-1]
                    write_term("\b \b")
            elif c < 32:
                flush_text()
                self.keylog({"ctrl": chr(c + 64).lower()})
                if c == 3 and self.status in ("busy", "shell"):
                    self.set_status("idle")
                    self.hook_async("Interrupt")
                elif c == 4 and not self.line:
                    self.hook("SessionEnd")
                    self.finish(0)
            else:
                text += chr(c) if c < 128 else ""
                if c >= 128:  # a multibyte character: take it whole
                    j = i + 1
                    while j < n and 0x80 <= data[j] < 0xC0:
                        j += 1
                    text += data[i:j].decode("utf-8", "replace")
                    i = j
                    continue
            i += 1
        flush_text()

    def question_done(self, yes, esc=False):
        self.keylog({"answer": "yes" if yes else "no"})
        self.answered(yes)
        self.show_prompt()

    def enter(self):
        line = self.line
        self.keylog({"enter": True, "line": line})
        if self.question is not None:
            word = line.strip().lower()
            self.question_done(word in ("1", "y", "yes", ""))
            return
        if line.strip() == "/exit":
            self.hook("SessionEnd")
            self.finish(0)
        if line.strip() == "/clear":
            self.command({"cmd": "clear"})
        elif self.cfg.get("busy_on_enter") and line.strip():
            self.set_status("busy")
        self.show_prompt()

    # ----- the loop
    def poll_control(self):
        try:
            size = os.path.getsize(self.ctl)
        except OSError:
            return
        if size <= self.offset:
            return
        with open(self.ctl, "rb") as fh:
            fh.seek(self.offset)
            data = self.rest + fh.read(size - self.offset)
        self.offset = size
        lines = data.split(b"\n")
        self.rest = lines.pop()
        for raw in lines:
            if not raw.strip():
                continue
            try:
                c = json.loads(raw.decode("utf-8"))
            except ValueError:
                self.result({"kind": "error", "error": "bad control line", "line": raw.decode("utf-8", "replace")})
                continue
            try:
                self.command(c)
            except Exception as e:
                self.result({"kind": "error", "error": repr(e), "command": c})

    def run(self):
        import select
        os.makedirs(SI, exist_ok=True)
        try:
            self.offset = os.path.getsize(self.ctl)
        except OSError:
            self.offset = 0
        write_term("\x1b[?2004h")
        self.write_session()
        append_line(os.path.join(SI, "starts.jsonl"), {
            "pid": self.pid, "sessionId": self.sid, "argv": self.argv, "cwd": self.cwd, "resume": self.resume,
            "continue": self.cont, "pluginDir": self.plugin_dir, "isTty": self.tty, "t": time.time(),
            "name": self.name, "ms": int((time.time() - START) * 1000)})
        for sig in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT):
            signal.signal(sig, lambda *_: self.finish(0))
        if self.cfg.get("start_hook", True):
            self.hook_async("SessionStart", {"source": "resume" if (self.resume or self.cont) else "startup"})
        write_term("Stand-in for Claude Code, session %s\r\n" % self.name + self.prompt)
        self.raw()
        for c in self.cfg.get("on_start") or []:
            self.command(c)
        stdin_open = True
        while self.alive:
            if stdin_open:
                try:
                    ready, _, _ = select.select([0], [], [], 0.03)
                except (OSError, ValueError):
                    ready = []
                    stdin_open = False
                if ready:
                    try:
                        data = os.read(0, 65536)
                    except OSError:
                        data = b""
                    if not data:
                        stdin_open = False
                        if self.tty:
                            self.finish(0)  # the terminal is gone
                    else:
                        self.typed(data)
            else:
                time.sleep(0.03)
            self.poll_control()


def main():
    args = sys.argv[1:]
    if args and args[0] == "plugin":
        plugin_main(args[1:])
    if args and args[0] in ("--version", "-v"):
        print("2.1.358 (Claude Code)")
        sys.exit(0)
    if not FOLDER:
        print("claude_standin: WERF_TEST_FOLDER is not set", file=sys.stderr)
        sys.exit(2)
    Standin(args).run()


if __name__ == "__main__":
    main()
