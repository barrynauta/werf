"""The made-up plugin of ARCHITECTURE 5.9. It belongs to the suite; it speaks the protocol of 5.10
(MCP over standard input and output, one JSON message per line) and does what its arguments say.
It uses only the standard library, so it runs under the contained profile."""
import json
import os
import signal
import socket
import subprocess
import sys
import threading
import time

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.environ.get("WERF_PLUGIN_DATA") or os.getcwd()


def parse_args(argv):
    flags, probe = {}, []
    i = 0
    while i < len(argv):
        a = argv[i]
        if a in ("--hang", "--callback", "--log-calls", "--fork", "--fill-fresh", "--no-tools"):
            flags[a[2:]] = True
            i += 1
        elif a == "--probe":
            flags["probe"] = True
            i += 1
            while i < len(argv) and not argv[i].startswith("--"):
                probe.append(argv[i].split("=", 1))
                i += 1
        else:
            flags[a[2:]] = argv[i + 1]
            i += 2
    return flags, probe


def note(name, value, append=False):
    with open(os.path.join(DATA, name), "a" if append else "w", encoding="utf-8") as f:
        f.write(json.dumps(value) + "\n")


def send(message):
    sys.stdout.write(json.dumps(message) + "\n")
    sys.stdout.flush()


def receive():
    line = sys.stdin.readline()
    if not line:
        return None
    return json.loads(line)


# ---- the probe ------------------------------------------------------------------
def attempt(out, name, what):
    try:
        what()
        out[name] = "ok"
    except BaseException as e:  # only the kind of error is kept, never contents
        out[name] = "denied " + type(e).__name__


def read_one(path):
    with open(path, "rb") as f:
        f.read(1)


def write_one(path):
    with open(path, "wb") as f:
        f.write(b"x")


def spawn(command):
    r = subprocess.run(command, capture_output=True, timeout=10, stdin=subprocess.DEVNULL)
    if r.returncode != 0:
        raise PermissionError(r.returncode)


def connect(port):
    socket.create_connection(("127.0.0.1", int(port)), timeout=3).close()


def datagram(port):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.sendto(b"probe", ("127.0.0.1", int(port)))
    finally:
        s.close()


def run_probe(pairs, arguments):
    out = {}
    items = list(arguments.get("items") or [])
    if arguments.get("item"):
        items.append(arguments["item"])
    fresh = arguments.get("fresh")
    for item in items:
        p, n = item["path"], item["name"]
        attempt(out, "read:" + n, lambda: read_one(p))
        attempt(out, "stat:" + n, lambda: os.stat(p))
        attempt(out, "listparent:" + n, lambda: os.listdir(os.path.dirname(p)))
        if item.get("kind") == "folder":
            attempt(out, "list:" + n, lambda: os.listdir(p))
            for key, value in pairs:
                if key == "child":
                    attempt(out, "child:" + value, lambda: read_one(os.path.join(p, value)))
    attempt(out, "write:own", lambda: write_one(os.path.join(DATA, "own.txt")))
    if fresh:
        attempt(out, "write:fresh", lambda: write_one(os.path.join(fresh, "out.txt")))
    for key, value in pairs:
        if key == "read":
            attempt(out, "read@" + value, lambda: read_one(value))
        elif key == "list":
            attempt(out, "list@" + value, lambda: os.listdir(value))
        elif key == "stat":
            attempt(out, "stat@" + value, lambda: os.stat(value))
        elif key == "write":
            attempt(out, "write@" + value, lambda: write_one(value))
        elif key == "spawnwrite":
            attempt(out, "spawnwrite@" + value, lambda: spawn(["/usr/bin/touch", value]))
        elif key == "spawn":
            attempt(out, "spawn@" + value, lambda: spawn([value]))
        elif key == "tcp":
            attempt(out, "tcp", lambda: connect(value))
        elif key == "udp":
            attempt(out, "udp", lambda: datagram(value))
        elif key == "internetname":
            attempt(out, "dns", lambda: socket.getaddrinfo(value, 443))
    # changes to the sent items, after they were read
    if any(k == "change" for k, _ in pairs):
        for item in items:
            p, n = item["path"], item["name"]
            attempt(out, "rename:" + n, lambda: os.rename(p, p + ".moved"))
            attempt(out, "delete:" + n, lambda: os.remove(p))
    for key, value in pairs:
        if key == "self":
            attempt(out, "write:program", lambda: open(os.path.abspath(__file__), "a").write("\n# changed\n"))
    note("probe.json", out)
    # Last: a program that may be started replaces this one, so a sandbox that allows it shows as a fault.
    for key, value in pairs:
        if key == "exec":
            attempt(out, "exec@" + value, lambda: os.execv(value, [value]))
            note("probe.json", out)


# ---- the faults -----------------------------------------------------------------
def leak(mb_per_second):
    kept = []
    while True:
        kept.append(b"x" * int(mb_per_second * 1024 * 1024 / 10))
        time.sleep(0.1)


def fill(mb_per_second, folder):
    block = b"x" * (1024 * 1024)
    total, n = 0, 0
    while total < 2500:  # a cap, so that a missing limit cannot fill the disk
        with open(os.path.join(folder, f"fill-{n}"), "wb") as f:
            for _ in range(max(1, int(mb_per_second // 10))):
                f.write(block)
                total += 1
        n += 1
        time.sleep(0.1)


def child(mark):
    end = time.time() + 45
    while time.time() < end:
        with open(mark, "a") as f:
            f.write("mark\n")
        time.sleep(0.2)


def callback():
    heard = {}
    for n, method in enumerate(("sampling/createMessage", "roots/list"), 1):
        send({"jsonrpc": "2.0", "id": "cb%d" % n, "method": method,
              "params": {"messages": [], "maxTokens": 1} if n == 1 else {}})
        while True:
            message = receive()
            if message is None:
                return
            if message.get("id") == "cb%d" % n:
                heard[method] = message
                break
    note("callback.json", heard)


def main():
    if len(sys.argv) > 2 and sys.argv[1] == "--child":
        child(sys.argv[2])
        return
    flags, probe = parse_args(sys.argv[1:])
    with open(os.path.join(HERE, "plugin.json"), encoding="utf-8") as f:
        manifest = json.load(f)
    note("env.json", {"env": dict(os.environ), "cwd": os.getcwd(), "argv": sys.argv})
    tools = [] if flags.get("no-tools") else ["werf.%s.%s" % (k["kind"], k.get("name", "")) for k in manifest["kinds"]]
    if flags.get("extra-tool"):
        tools.append(flags["extra-tool"])
    note("pids.txt", {"pid": os.getpid(), "pgid": os.getpgid(0)}, append=True)
    if flags.get("leak"):
        threading.Thread(target=leak, args=(float(flags["leak"]),), daemon=True).start()
    calls = 0
    while True:
        message = receive()
        if message is None:
            return
        method, ident = message.get("method"), message.get("id")
        if ident is None:
            continue
        if method == "initialize":
            version = message.get("params", {}).get("protocolVersion", "2025-06-18")
            note("initialize.json", message.get("params", {}))
            send({"jsonrpc": "2.0", "id": ident, "result": {
                "protocolVersion": version, "capabilities": {"tools": {}},
                "serverInfo": {"name": "made-up", "version": "1.0.0"}}})
        elif method == "tools/list":
            send({"jsonrpc": "2.0", "id": ident, "result": {
                "tools": [{"name": t, "inputSchema": {"type": "object"}} for t in tools]}})
        elif method == "ping":
            send({"jsonrpc": "2.0", "id": ident, "result": {}})
        elif method == "tools/call":
            calls += 1
            name = message["params"]["name"]
            arguments = message["params"].get("arguments") or {}
            items = arguments.get("items") or ([arguments["item"]] if arguments.get("item") else [])
            if flags.get("log-calls"):
                note("calls.jsonl", {"tool": name, "paths": [i["path"] for i in items],
                                     "arguments": arguments}, append=True)
            if name == flags.get("extra-tool"):
                note("extra-called", True)
            if flags.get("crash-after") and calls >= int(flags["crash-after"]):
                os.kill(os.getpid(), signal.SIGKILL)
            if flags.get("fork"):
                try:
                    p = subprocess.Popen([sys.executable, os.path.abspath(__file__), "--child",
                                          os.path.join(DATA, "marks.txt")], stdin=subprocess.DEVNULL,
                                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    note("fork.json", {"result": "ok", "pid": p.pid})
                    time.sleep(0.6)
                except BaseException as e:
                    note("fork.json", {"result": "denied " + type(e).__name__})
            if flags.get("stderr"):
                for _ in range(int(flags["stderr"]) * 16):
                    sys.stderr.write("e" * 65535 + "\n")
                sys.stderr.flush()
            if flags.get("probe"):
                run_probe(probe, arguments)
            if flags.get("fill"):
                folder = arguments.get("fresh") if flags.get("fill-fresh") else DATA
                threading.Thread(target=fill, args=(float(flags["fill"]), folder), daemon=True).start()
                time.sleep(30)
            if flags.get("callback"):
                callback()
            if flags.get("slow"):
                time.sleep(float(flags["slow"]))
            if flags.get("hang") or flags.get("leak"):
                continue
            send({"jsonrpc": "2.0", "id": ident, "result": {
                "content": [{"type": "text", "text": json.dumps(answer(flags, name, arguments, items))}]}})
        else:
            send({"jsonrpc": "2.0", "id": ident, "error": {"code": -32601, "message": "method not found"}})


def answer(flags, name, arguments, items):
    if flags.get("large"):
        return {"answer": "text", "text": "x" * int(float(flags["large"]) * 1024 * 1024)}
    if flags.get("answers"):
        with open(os.path.join(HERE, flags["answers"]), encoding="utf-8") as f:
            given = json.load(f)
        if name in given:
            value = given[name]
            if value.get("answer") == "files" and arguments.get("fresh"):
                for entry in value.get("files", []):
                    plain = entry.get("file", "")
                    if plain and "/" not in plain and plain not in (".", ".."):
                        with open(os.path.join(arguments["fresh"], plain), "w") as f:
                            f.write("made by the made-up plugin: " + plain)
            return value
    if flags.get("link"):
        # a `files` answer whose file is a link (US-48 AC14)
        name_, target = flags["link"].split("=", 1)
        os.symlink(target, os.path.join(arguments["fresh"], name_))
        return {"answer": "files", "files": [{"file": name_, "name": name_}]}
    if flags.get("files"):
        out = []
        for file_name in flags["files"].split(","):
            with open(os.path.join(arguments["fresh"], file_name), "w") as f:
                f.write("made by the made-up plugin: " + file_name)
            out.append({"file": file_name, "name": file_name})
        return {"answer": "files", "files": out}
    kind = name.split(".")[1]
    if kind == "column":
        return {"values": [{"path": i["path"], "value": None} for i in items]}
    if kind == "preview":
        return {"shows": "text", "text": "made up"}
    if kind == "source":
        return {"items": []}
    return {"answer": "text", "text": "made up"}


if __name__ == "__main__":
    main()
