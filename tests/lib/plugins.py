"""Plugins through `werfcore-test plugin ...` (ARCHITECTURE 5.8, 5.10, 6.14). Imports nothing of the app.

A plugin is installed by hand into <root>/state/plugins, as a user would. The made-up plugin and the Swift probe
of support/fixtures belong to the suite; the four plugins of the repository are installed by their own install step."""
import calendar
import datetime
import hashlib
import json
import os
import re
import shlex
import shutil
import socket
import subprocess
import sys
import threading
import time
from pathlib import Path

import werf

SUPPORT = Path(__file__).resolve().parents[1] / "support" / "fixtures"
MADE_UP = SUPPORT / "madeup_plugin.py"
APPKIT = SUPPORT / "appkit_probe.swift"
TRIAL = SUPPORT / "profiles"
# 6.10 and WRF-R112; every last name is different, the probe names its checks by it
SECRET_NAMES = [".env", ".env.local", "server.pem", "server.key", "cert.p12", "id_rsa", "id_ed25519", "vault.kdbx",
                ".netrc", "credentials.json", ".hidden", ".ssh/known", ".aws/settings", ".gnupg/gpg.conf",
                ".claude/settings.json"]
NOW = "2026-12-29T10:00:00Z"
OWN_NAMES = {"rename": "Rename by Pattern", "pdf": "PDF Merge and Split", "notes": "Note Facts", "qmd": "qmd Search"}
KINDS = {"action", "column", "preview", "source"}


def python_runtime():
    """An interpreter that the contained profile can start: the real program, not a launcher that starts another."""
    given = os.environ.get("MADEUP_PYTHON")
    if given:
        program = os.path.realpath(given)
        return {"program": program, "folder": os.path.dirname(os.path.dirname(program))}
    base = os.path.realpath(sys.base_prefix)
    framework = os.path.join(base, "Resources/Python.app/Contents/MacOS/Python")
    program = framework if os.path.exists(framework) else os.path.realpath(getattr(sys, "_base_executable", sys.executable))
    return {"program": program, "folder": base}


def action(name="go", title="Made up", types=("*",), target=False, asks=None, answers=("plan", "files", "text")):
    return {"kind": "action", "name": name, "title": title, "types": list(types), "target": target,
            "asks": asks, "answers": list(answers)}


def column(name="col", title="Made up", types=("*",), value="number"):
    return {"kind": "column", "name": name, "title": title, "types": list(types), "value": value}


def preview(name="look", types=("xyz",)):
    return {"kind": "preview", "name": name, "types": list(types)}


def source(name="list", title="Made up", asks=None):
    return {"kind": "source", "name": name, "title": title, "asks": asks}


def plugins_dir(w):
    path = w.p("state/plugins")
    path.mkdir(parents=True, exist_ok=True)
    return path


def data_dir(w, pid):
    return w.p(f"state/plugin-data/{pid}")


def cleanup(context, w):
    """No process of a plugin stays behind, whatever the build does."""
    if getattr(w, "_plugin_cleanup", False):
        return
    w._plugin_cleanup = True
    context.add_cleanup(lambda: subprocess.run(["pkill", "-9", "-f", re.escape(str(w.base))], capture_output=True))


def install(context, pid="madeup", kinds=None, level=None, contents=False, writes=None, args=None, runtime="python",
            program="main.py", folder=None, manifest_more=None, answers=None):
    w = context.w
    cleanup(context, w)
    home = plugins_dir(w) / (folder or pid)
    home.mkdir(parents=True)
    os.chmod(home, 0o700)
    args = list(args or [])
    if answers is not None:
        (home / "answers.json").write_text(json.dumps(answers))
        args += ["--answers", "answers.json"]
    shutil.copyfile(MADE_UP, home / "main.py")
    manifest = {"format": "werf.plugin", "version": 1, "id": pid, "name": f"Made up {pid}",
                "pluginVersion": "1.0.0", "program": program, "arguments": args,
                "runtime": python_runtime() if runtime == "python" else runtime,
                "contents": contents, "writes": writes or [], "about": "The made-up plugin of the suite.",
                "kinds": kinds or [action()]}
    if level is not None:
        manifest["level"] = level
    manifest.update(manifest_more or {})
    (home / "plugin.json").write_text(json.dumps(manifest, indent=1))
    return home


_swift_binary = None


def install_appkit(context, pid="appkit"):
    global _swift_binary
    if _swift_binary is None:
        out = werf.suite_tmp() / "appkit-probe"
        p = subprocess.run(["swiftc", "-o", str(out), str(APPKIT)], capture_output=True, text=True, timeout=600)
        assert p.returncode == 0, f"the Swift probe does not compile: {p.stderr}"
        _swift_binary = out
    home = install(context, pid, kinds=[action("probe", answers=("text",))], runtime=None, program="bin/probe")
    (home / "bin").mkdir()
    shutil.copy(_swift_binary, home / "bin/probe")
    return home


# ---- the program -----------------------------------------------------------------
def run(context, *command, now=None, timeout=180, json_flag=True):
    res = context.w.cli("plugin", *command, now=now, timeout=timeout, json_flag=json_flag)
    context.res = res
    return res


def approve(context, pid, now=None):
    r = run(context, "approve", pid, now=now)
    assert r.code == 0, f"approve failed: {r}"
    return r


def entries(context, now=None):
    r = run(context, "list", now=now)
    assert r.code == 0, str(r)
    found = {}
    for line in r.lines:
        for d in werf.dicts(line):
            if "state" in d and ("id" in d or "plugin" in d):
                found.setdefault(str(d.get("id") or d.get("plugin")), []).append(d)
    return r, found


def entry(context, pid, now=None):
    r, found = entries(context, now=now)
    assert pid in found, f"{pid} is not listed: {r}"
    return found[pid][0]


def state(context, pid, now=None):
    return entry(context, pid, now=now)["state"]


def assert_broken(context, pid, *reasons):
    d = entry(context, pid)
    text = json.dumps(d)
    assert d["state"] == "broken", text
    if reasons:
        assert any(x in text for x in reasons), f"no reason of {reasons}: {text}"


def fingerprint(path):
    return "sha256:" + hashlib.sha256(Path(os.path.realpath(path)).read_bytes()).hexdigest()


def item(w, rel):
    path = w.p(rel)
    st = os.lstat(path)
    kind = "link" if os.path.islink(path) else "folder" if os.path.isdir(path) else "file"
    modified = datetime.datetime.fromtimestamp(st.st_mtime, datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    return {"path": rel, "name": os.path.basename(rel), "size": st.st_size if kind == "file" else 0,
            "modified": modified, "kind": kind}


def request(w, rels, folder=None, other=None, text=None, fresh=None):
    folder = folder or (os.path.dirname(rels[0]) if rels else "work")
    return {"items": [item(w, r) for r in rels], "folder": folder, "otherFolder": other, "input": text,
            "fresh": fresh}


def call(context, pid, tool, req, now=None, profile_out=None, timeout=120, settle=True):
    command = ["call", pid, tool, context.w.put_json(req)]
    if profile_out:
        command += ["--profile-out", profile_out]
    r = run(context, *command, now=now, timeout=timeout)
    if settle:
        assert_no_process(context.w)
    return r


def check(context, pid, tool, req, answer):
    w = context.w
    return run(context, "check", pid, tool, w.put_json(req), w.put_json(answer))


def found(res, key):
    for line in res.lines:
        for d in werf.dicts(line):
            if key in d:
                return d
    return None


def plan_of(res):
    if res.plan:
        return res.plan
    for line in res.lines:
        for d in werf.dicts(line):
            if "steps" in d and "origin" in d:
                return d
    return None


def assert_answered(res):
    assert res.code == 0, str(res)
    assert any(found(res, k) is not None for k in ("answer", "values", "shows", "items")) or plan_of(res), str(res)


def assert_refused(res, *codes):
    assert res.code == 1, f"expected a refusal with {codes}: {res}"
    assert any(c in res.text for c in codes), f"none of {codes}: {res}"


def processes(w):
    p = subprocess.run(["pgrep", "-f", re.escape(str(w.p("state/plugins")))], capture_output=True, text=True)
    return p.stdout.split()


def assert_no_process(w, patience=6):
    end = time.time() + patience
    while processes(w) and time.time() < end:
        time.sleep(0.2)
    assert not processes(w), f"a plugin process is left: {processes(w)}"


def started(w, pid):
    """True when the made-up plugin ran at least once."""
    return data_dir(w, pid).joinpath("pids.txt").exists()


def noted(w, pid, name):
    path = data_dir(w, pid) / name
    assert path.exists(), f"the plugin wrote no {name} (did it start?): {path}"
    return [json.loads(x) for x in path.read_text().splitlines() if x.strip()]


def probe(w, pid):
    return noted(w, pid, "probe.json")[-1]


def assert_denied(result, *names):
    for n in names:
        assert n in result, f"the probe has no check {n}: {result}"
        assert result[n].startswith("denied"), f"{n} was allowed: {result}"


def assert_ok(result, *names):
    for n in names:
        assert result.get(n) == "ok", f"{n} was not possible: {result}"


class Counter:
    """A server on 127.0.0.1 that counts connections (TCP) and datagrams (UDP)."""

    def __init__(self, context):
        self.count = 0
        self.tcp = socket.socket()
        self.tcp.bind(("127.0.0.1", 0))
        self.tcp.listen(8)
        self.udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.udp.bind(("127.0.0.1", 0))
        self.port = self.tcp.getsockname()[1]
        self.udp_port = self.udp.getsockname()[1]
        threading.Thread(target=self._tcp, daemon=True).start()
        threading.Thread(target=self._udp, daemon=True).start()
        context.add_cleanup(self.tcp.close)
        context.add_cleanup(self.udp.close)

    def _tcp(self):
        while True:
            try:
                c = self.tcp.accept()[0]
            except OSError:
                return
            self.count += 1
            c.close()

    def _udp(self):
        while True:
            try:
                self.udp.recvfrom(100)
            except OSError:
                return
            self.count += 1


# ---- the sandbox profile (6.14) --------------------------------------------------
def forms(text):
    """The top-level expressions of a sandbox profile, without comments, with single spaces."""
    out, depth, cur, i, quoted = [], 0, "", 0, False
    while i < len(text):
        c = text[i]
        if quoted:
            cur += c
            if c == "\\":
                cur += text[i + 1]
                i += 1
            elif c == '"':
                quoted = False
        elif c == ";":
            while i < len(text) and text[i] != "\n":
                i += 1
            continue
        elif c == '"':
            quoted = True
            cur += c
        elif c == "(":
            depth += 1
            cur += c
        elif c == ")":
            depth -= 1
            cur += c
            if depth == 0:
                out.append(re.sub(r"\s+\)", ")", re.sub(r"\s+", " ", cur.strip())))
                cur = ""
        elif depth:
            cur += c
        i += 1
    return out


def trial(level):
    # The contained profile was closed further after the check of 30 Dec 2026 (D42).
    return forms((TRIAL / f"{level}-{'r2' if level == 'contained' else 'r1'}.sb").read_text())


def profile_text(res, path=None):
    if path is not None and path.exists():
        return path.read_text()
    for line in res.lines:
        for value in werf.leaves(line):
            if isinstance(value, str) and "(version 1)" in value:
                return value
    assert "(version 1)" in res.out, f"no profile in the output: {res}"
    return res.out


# ---- the plugins of the repository -----------------------------------------------
def repo():
    given = os.environ.get("PLUGIN_REPO")
    base = Path(given).resolve() if given else Path(werf.app_cli()).parents[1]
    assert (base / "plugins").is_dir(), f"no folder plugins/ in {base} (set PLUGIN_REPO)"
    return base


def install_command(folder, dest):
    """The install step of one plugin, given the plugins folder. The name of the step is not in the specs:
    PLUGIN_INSTALL (with {folder} and {dest}), else install.sh, install, install.py or `make install`."""
    given = os.environ.get("PLUGIN_INSTALL")
    if given:
        return shlex.split(given.format(folder=folder, dest=dest))
    for name, start in (("install.sh", ["/bin/bash"]), ("install", []), ("install.py", [sys.executable])):
        if (folder / name).is_file():
            return start + [str(folder / name), str(dest)]
    if (folder / "Makefile").is_file():
        return ["make", "install", f"PLUGINS_DIR={dest}", f"DEST={dest}"]
    raise AssertionError(f"no install step found in {folder} (install.sh, install, install.py or Makefile)")


_installed = None


def built_plugins():
    """name in the manifest -> folder of the installed plugin, made once per run."""
    global _installed
    if _installed is None:
        result = {}
        folders = [f for f in sorted((repo() / "plugins").iterdir())
                   if f.is_dir() and f.name not in ("protocol", "test-host")]
        for folder in folders:
            dest = werf.suite_tmp() / "installed" / folder.name
            dest.mkdir(parents=True, exist_ok=True)
            command = install_command(folder, dest)
            env = dict(os.environ, WERF_PLUGINS_DIR=str(dest), PLUGINS_DIR=str(dest))
            p = subprocess.run(command, cwd=folder, env=env, capture_output=True, text=True, timeout=1200)
            assert p.returncode == 0, f"install step of {folder.name}: {p.stdout[-2000:]} {p.stderr[-2000:]}"
            for made in dest.iterdir():
                if (made / "plugin.json").is_file():
                    result[json.loads((made / "plugin.json").read_text())["name"]] = made
        _installed = result
    return _installed


def install_own(context, key):
    """Put a plugin of the repository into the scenario's plugins folder; returns (id, manifest)."""
    cleanup(context, context.w)
    name = OWN_NAMES[key]
    built = built_plugins()
    assert name in built, f"no plugin named {name!r} was installed: {sorted(built)}"
    target = plugins_dir(context.w) / built[name].name
    shutil.copytree(built[name], target, symlinks=True)
    manifest = json.loads((target / "plugin.json").read_text())
    return manifest["id"], manifest


def tool_of(manifest, title=None, kind="action"):
    for k in manifest["kinds"]:
        if k["kind"] == kind and (title is None or k.get("title") == title):
            return f"werf.{kind}.{k.get('name')}"
    raise AssertionError(f"no {kind} titled {title!r} in {manifest['kinds']}")


def stored(w, pid):
    """The entry of a plugin in state/plugins.json (5.10), or None."""
    path = w.p("state/plugins.json")
    if not path.exists():
        return None
    found_ = [e for e in json.loads(path.read_text()).get("entries", []) if e.get("id") == pid]
    return found_[0] if found_ else None


def faults(w, pid):
    e = stored(w, pid)
    return len(e.get("faults") or []) if e else 0


def fresh_left(w):
    base = w.p("state/plugin-fresh")
    return [str(x.relative_to(base)) for x in base.rglob("*")] if base.exists() else []


def snapshot(w):
    """The user's files: not config/, state/, the test Trash and the request files of the suite."""
    return {k: v for k, v in w.user_snapshot().items()
            if k != "requests" and not k.startswith("requests/") and werf.TRASH not in k.split("/")}
