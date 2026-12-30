"""Black-box harness for werfcore-test (ARCHITECTURE 5.8). Imports nothing of the app."""
import hashlib
import json
import os
import queue
import shutil
import signal
import subprocess
import tempfile
import threading
import time
from pathlib import Path

JUNK = {".DS_Store", ".fseventsd", ".Spotlight-V100", ".Trashes", ".TemporaryItems",
        ".DocumentRevisions-V100", ".HFS+ Private Directory Data\r"}
TRASH = ".werf-test-trash"
RESERVED = {"config", "state", "requests"}
TAG_ATTR = "com.apple.metadata:_kMDItemUserTags"
# A bplist00 with one tag "Red\n6"
TAG_HEX = "62706c6973743030a101555265640a36080a0000000000000101000000000000000200000000000000000000000000000010"
MB = 1024 * 1024

_templates = {}
_json_after = None


_suite_tmp = None


def suite_tmp():
    """One folder per run, made on first use (a dry run makes none)."""
    global _suite_tmp
    if _suite_tmp is None:
        # Under /tmp, not $TMPDIR: the test folder must stay short, the socket of 5.9 is `<folder>/state/link.sock`
        # and macOS limits its path (the folder is at most 80 bytes). $TMPDIR is about 90 bytes long on a Mac.
        _suite_tmp = Path(os.path.realpath(tempfile.mkdtemp(prefix="werfsuite-", dir="/tmp" if os.path.isdir("/tmp") else None)))
    return _suite_tmp


def app_cli():
    path = os.environ.get("APP_CLI")
    if not path:
        raise RuntimeError("APP_CLI is not set")
    path = Path(path).resolve()
    if not path.exists():
        raise RuntimeError(f"APP_CLI does not exist: {path}")
    return str(path)


def sha(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(MB), b""):
            h.update(block)
    return h.hexdigest()


def content(seed, size):
    """Deterministic, non repeating content."""
    out = bytearray()
    n = 0
    base = hashlib.sha256(str(seed).encode()).digest()
    while len(out) < min(size, 64 * 1024):
        out += hashlib.sha256(base + n.to_bytes(4, "big")).digest()
        n += 1
    block = bytes(out)
    return (block * (size // len(block) + 1))[:size]


def run_quiet(args):
    p = subprocess.run(args, capture_output=True, text=True, timeout=300)
    if p.returncode != 0:
        raise RuntimeError(f"{' '.join(args)} failed: {p.stderr.strip()}")
    return p.stdout


def template_image(fs, size_mb):
    key = (fs, size_mb)
    if key not in _templates:
        base = suite_tmp() / f"tpl-{fs}-{size_mb}"
        args = ["hdiutil", "create", "-size", f"{size_mb}m", "-type", "SPARSE", "-fs",
                fs, "-volname", f"werf{fs}{size_mb}"]
        if fs == "APFS":
            args += ["-layout", "NONE"]
        run_quiet(args + [str(base)])
        _templates[key] = Path(str(base) + ".sparseimage")
    return _templates[key]


def set_tag(path):
    run_quiet(["xattr", "-wx", TAG_ATTR, TAG_HEX, str(path)])


def get_xattr(path, name):
    p = subprocess.run(["xattr", "-px", name, str(path)], capture_output=True, text=True)
    return "".join(p.stdout.split()).lower() if p.returncode == 0 else None


def parse_lines(text):
    out = []
    for line in text.splitlines():
        line = line.strip()
        if line.startswith("{") or line.startswith("["):
            try:
                value = json.loads(line)
            except ValueError:
                continue
            out.extend(value if isinstance(value, list) else [value])
    return out


def leaves(value):
    if isinstance(value, dict):
        for k, v in value.items():
            yield from leaves(v)
    elif isinstance(value, list):
        for v in value:
            yield from leaves(v)
    else:
        yield value


def dicts(value):
    if isinstance(value, dict):
        yield value
        for v in value.values():
            yield from dicts(v)
    elif isinstance(value, list):
        for v in value:
            yield from dicts(v)


class Result:
    def __init__(self, code, out, err, args):
        self.code, self.out, self.err, self.args = code, out, err, args
        self.lines = parse_lines(out)

    def of_type(self, kind):
        return [x for x in self.lines if isinstance(x, dict) and x.get("type") == kind]

    @property
    def plan(self):
        found = self.of_type("plan")
        return found[-1] if found else None

    @property
    def result(self):
        found = self.of_type("result")
        return found[-1] if found else None

    @property
    def calls(self):
        return self.of_type("call")

    @property
    def killed(self):
        return self.code in (137, -signal.SIGKILL)

    @property
    def text(self):
        return self.out + "\n" + self.err

    def __str__(self):
        return (f"command {' '.join(map(str, self.args))}\nexit {self.code}\n"
                f"stdout: {self.out[-3000:]}\nstderr: {self.err[-1500:]}")


class World:
    """One scenario: its own --root, disks and global options."""

    def __init__(self):
        self.base = Path(os.path.realpath(tempfile.mkdtemp(prefix="s-", dir=suite_tmp())))
        self.root = self.base / "root"
        self.outside = self.base / "outside"
        self.root.mkdir()
        self.outside.mkdir()
        (self.root / "requests").mkdir()
        self.disks = {}      # name -> image path
        self.mounted = set()
        self.options = []    # global options such as --no-trash usb
        self.now = None
        self.seq = 0
        self.sessions = []
        self.locked = []

    # ---- files ----------------------------------------------------------
    def p(self, rel):
        return self.root / rel

    def write(self, rel, data=None, size=None):
        path = self.p(rel)
        path.parent.mkdir(parents=True, exist_ok=True)
        if data is None:
            data = content(rel, size if size is not None else 1200)
        elif isinstance(data, str):
            data = data.encode()
        path.write_bytes(data)
        return path

    def mkdir(self, *rels):
        for rel in rels:
            self.p(rel).mkdir(parents=True, exist_ok=True)

    def read(self, rel):
        return self.p(rel).read_bytes()

    def there(self, rel):
        return os.path.lexists(self.p(rel))

    def snapshot(self, hashes=True):
        out = {}
        for top, dirs, files in os.walk(self.root):
            rel_top = os.path.relpath(top, self.root)
            if rel_top == ".":
                dirs[:] = [d for d in dirs if d not in RESERVED]
            dirs[:] = [d for d in dirs if d not in JUNK]
            for name in dirs + files:
                if name in JUNK or name.startswith("._"):
                    continue
                full = Path(top) / name
                rel = os.path.relpath(full, self.root)
                if full.is_symlink():
                    out[rel] = ("link", os.readlink(full))
                elif full.is_dir():
                    out[rel] = ("dir",)
                elif hashes:
                    try:
                        out[rel] = ("file", sha(full))
                    except OSError:
                        out[rel] = ("file", "unreadable")
                else:
                    out[rel] = ("file",)
        return out

    def user_snapshot(self):
        """Snapshot without the empty test Trash folders, which may be made at any time."""
        snap = self.snapshot()
        return {k: v for k, v in snap.items()
                if not (os.path.basename(k) == TRASH and not any(x.startswith(k + "/") for x in snap))}

    def temp_names(self):
        return [k for k in self.snapshot(hashes=False)
                if any(part.startswith(".werf-") and part != TRASH for part in k.split("/"))]

    def trash(self, disk=""):
        base = self.p(disk) / TRASH
        out = []
        if base.is_dir():
            for top, dirs, files in os.walk(base):
                for name in files + dirs:
                    if name not in JUNK and not name.startswith("._"):
                        out.append(Path(top) / name)
        return out

    def trash_files(self, disk=""):
        return [x.read_bytes() for x in self.trash(disk) if x.is_file() and not x.is_symlink()]

    # ---- disks ----------------------------------------------------------
    def disk(self, name, fs="APFS", size=60):
        image = self.base / f"{name}.sparseimage"
        shutil.copyfile(template_image(fs, size), image)
        self.disks[name] = image
        self.attach(name)

    def attach(self, name):
        mountpoint = self.p(name)
        mountpoint.mkdir(exist_ok=True)
        run_quiet(["hdiutil", "attach", "-nobrowse", "-mountpoint", str(mountpoint),
                   str(self.disks[name])])
        self.mounted.add(name)

    def detach(self, name, force=False):
        args = ["hdiutil", "detach", str(self.p(name))]
        p = subprocess.run(args + (["-force"] if force else []), capture_output=True, text=True)
        if p.returncode != 0 and not force:
            p = subprocess.run(args + ["-force"], capture_output=True, text=True)
        if p.returncode == 0:
            self.mounted.discard(name)
        return p.returncode == 0

    def clear(self):
        """Empty root and every mounted disk, keep the mounts."""
        def wipe(folder, keep):
            for child in folder.iterdir():
                # exFAT keeps "._" companions that go away with their file
                if child.name in keep or child.name in JUNK or not os.path.lexists(child):
                    continue
                if child.is_dir() and not child.is_symlink():
                    shutil.rmtree(child)
                else:
                    child.unlink(missing_ok=True)
        for name in self.disks:
            if name not in self.mounted:
                self.attach(name)
        wipe(self.root, set(self.disks))
        for name in self.disks:
            wipe(self.p(name), set())
        (self.root / "requests").mkdir()

    clear_keeping_disks = clear

    def close(self):
        for session in self.sessions:
            session.kill()
        for path in self.locked:
            subprocess.run(["chflags", "nouchg", str(path)], capture_output=True)
        for name in list(self.mounted):
            self.detach(name)
        if not self.mounted:
            subprocess.run(["chmod", "-R", "u+rwX", str(self.base)], capture_output=True)
            shutil.rmtree(self.base, ignore_errors=True)

    # ---- the program -----------------------------------------------------
    def argv(self, command, now=None, json_flag=True):
        global _json_after
        args = [app_cli(), "--root", str(self.root)]
        now = now or self.now
        if now:
            args += ["--now", now]
        args += self.options
        command = [str(c) for c in command]
        if not json_flag:
            return args + command
        if _json_after is None:
            # The specified scenarios write `run --json`; the synopsis of 5.8 puts options first.
            probe = subprocess.run(args + ["moves", "list", "--json"], capture_output=True,
                                   cwd=self.root, stdin=subprocess.DEVNULL, timeout=60)
            _json_after = probe.returncode != 2
        return args + command + ["--json"] if _json_after else args + ["--json"] + command

    def cli(self, *command, now=None, json_flag=True, timeout=180, env=None):
        args = self.argv(command, now, json_flag)
        p = subprocess.run(args, capture_output=True, cwd=self.root, timeout=timeout,
                           stdin=subprocess.DEVNULL, env=env)
        return Result(p.returncode, p.stdout.decode(errors="replace"),
                      p.stderr.decode(errors="replace"), args)

    def put_json(self, value):
        self.seq += 1
        rel = f"requests/{self.seq}.json"
        self.p("requests").mkdir(exist_ok=True)
        self.p(rel).write_text(json.dumps(value))
        return rel

    def plan(self, request, **kw):
        return self.cli("plan", self.put_json(request), **kw)

    def run(self, plan, choices=None, trace=False, stop=None, **kw):
        command = ["run", self.put_json(plan)]
        if choices is not None:
            command += ["--choices", self.put_json(choices)]
        if trace:
            command.append("--trace")
        if stop is not None:
            command += ["--stop-after", str(stop)]
        return self.cli(*command, **kw)

    def recover(self, trace=False, stop=None, **kw):
        command = ["recover"]
        if trace:
            command.append("--trace")
        if stop is not None:
            command += ["--stop-after", str(stop)]
        return self.cli(*command, **kw)

    def session(self, now=None):
        s = Session(self.argv(["session"], now), self.root)
        self.sessions.append(s)
        return s

    def moves(self, **kw):
        r = self.cli("moves", "list", **kw)
        assert r.code == 0, str(r)
        entries, seen = [], set()
        for line in r.lines:
            for d in dicts(line):
                if "id" in d and str(d["id"]) not in seen:
                    seen.add(str(d["id"]))
                    entries.append(d)
        return entries


class Session:
    def __init__(self, args, cwd):
        self.args = args
        self.proc = subprocess.Popen(args, cwd=cwd, stdin=subprocess.PIPE,
                                     stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        self.lines = []
        self.err = []
        self.q = queue.Queue()
        self.threads = [threading.Thread(target=self._pump, args=(self.proc.stdout, self.q.put), daemon=True),
                        threading.Thread(target=self._pump, args=(self.proc.stderr, self.err.append), daemon=True)]
        for t in self.threads:
            t.start()

    def _pump(self, stream, sink):
        for raw in iter(stream.readline, b""):
            sink(raw.decode(errors="replace"))
        if stream is self.proc.stdout:
            sink(None)

    def send(self, value):
        try:
            self.proc.stdin.write((json.dumps(value) + "\n").encode())
            self.proc.stdin.flush()
        except (BrokenPipeError, ValueError):
            pass

    def until(self, kinds, quiet=90, total=600):
        """Lines up to one of the given types, or until nothing came for `quiet` seconds."""
        got = []
        end = time.time() + total
        while time.time() < end:
            try:
                raw = self.q.get(timeout=quiet)
            except queue.Empty:
                break
            if raw is None:
                self.q.put(None)
                break
            for line in parse_lines(raw):
                self.lines.append(line)
                got.append(line)
                if isinstance(line, dict) and line.get("type") in kinds:
                    return got
        return got

    def command(self, value, kinds=("result",), quiet=90):
        self.send(value)
        got = self.until(kinds, quiet=quiet)
        found = [x for x in got if isinstance(x, dict) and x.get("type") in kinds]
        return (found[-1] if found else None), got

    def plan(self, request):
        found, got = self.command({"do": "plan", "request": request}, kinds=("plan",), quiet=30)
        assert found, f"no plan from the session: {got} {''.join(self.err)}"
        return found

    def run(self, plan, choices=None, **extra):
        value = {"do": "run", "plan": plan, **extra}
        if choices is not None:
            value["choices"] = choices
        return self.command(value)

    def held(self, value):
        found, got = self.command(value, kinds=("held", "result"), quiet=60)
        assert found and found.get("type") == "held", f"not held: {got} {''.join(self.err)}"
        return got

    def close(self):
        """quit, wait for the end; returns (exit code, everything printed)."""
        self.send({"do": "quit"})
        try:
            self.proc.stdin.close()
        except (BrokenPipeError, ValueError):
            pass
        self.until((), quiet=60)
        code = self.proc.wait(timeout=60)
        for t in self.threads:
            t.join(timeout=5)
        return code, json.dumps(self.lines) + "\n" + "".join(self.err)

    def text(self):
        return json.dumps(self.lines) + "\n" + "".join(self.err)

    def kill(self):
        if self.proc.poll() is None:
            self.proc.kill()
            self.proc.wait(timeout=30)
        try:
            self.proc.stdin.close()
        except (BrokenPipeError, ValueError, OSError):
            pass


def cleanup_suite():
    if _suite_tmp is not None:
        shutil.rmtree(_suite_tmp, ignore_errors=True)
