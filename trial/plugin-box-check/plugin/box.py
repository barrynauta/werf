"""A plugin for the check of the box by a person. It runs the selected tries.py inside the box.

It answers with one file, the result. It never puts contents of a file in it, only ok or refused.
"""
import errno, json, os, socket, sys, time


def tries(call):
    """Runs every try of the selected tries.py, and says what came of it."""
    items = {i["name"]: i["path"] for i in call["items"]}
    if "tries.py" not in items:
        return None
    lines, wrong = [], 0

    def attempt(what, expected, action):
        nonlocal wrong
        try:
            action()
            got, why, e_seen = "ok", "", None
        except BaseException as e:
            code, e_seen = getattr(e, "errno", None), e
            got, why = "refused", errno.errorcode.get(code, type(e).__name__)
        # Only these mean that the box said no. Anything else, such as a missing file, proves nothing.
        # A name that is not found has no such code; outside the box the same try must find it.
        if isinstance(e_seen, socket.gaierror):
            why = "no answer"
        elif got == "refused" and why not in ("EPERM", "EACCES"):
            got = "unclear"
        if got != expected:
            wrong += 1
        lines.append(f"{'      ' if got == expected else 'LOOK  '}{got:8} (expected {expected:7}) {what} {why}".rstrip())

    folder = os.path.dirname(items["tries.py"])
    space = {
        "attempt": attempt, "FOLDER": folder, "OWN": os.environ["WERF_PLUGIN_DATA"], "FRESH": call["fresh"],
        # HOME is the data folder inside the box. The real one is where this Python is.
        "USER": "/".join(sys.executable.split("/")[:3]),
    }
    with open(items["tries.py"]) as f:
        exec(compile(f.read(), "tries.py", "exec"), space)
    return f"{len(lines)} tries, {wrong} to look at\n\n" + "\n".join(lines) + "\n"


def answer(call):
    try:
        text = tries(call)
    except BaseException as e:
        return {"answer": "cannot", "reason": f"tries.py stopped: {type(e).__name__}: {e}"[:300]}
    if text is None:
        return {"answer": "cannot", "reason": "Select tries.py as well."}
    with open(os.path.join(call["fresh"], "result.txt"), "w") as f:
        f.write(text)
    return {"answer": "files", "files": [{"file": "result.txt", "name": time.strftime("result %H.%M.%S.txt")}]}


def main():
    for line in sys.stdin:
        m = json.loads(line)
        if "id" not in m or "method" not in m:
            continue
        if m["method"] == "initialize":
            r = {"protocolVersion": m["params"]["protocolVersion"], "capabilities": {"tools": {}},
                 "serverInfo": {"name": "box-check", "version": "1"}}
        elif m["method"] == "tools/list":
            r = {"tools": [{"name": "werf.action.try", "inputSchema": {"type": "object"}}]}
        elif m["method"] == "tools/call":
            r = {"content": [{"type": "text", "text": json.dumps(answer(m["params"]["arguments"]))}]}
        else:
            r = {}
        print(json.dumps({"jsonrpc": "2.0", "id": m["id"], "result": r}), flush=True)


if __name__ == "__main__":
    if len(sys.argv) > 1:  # outside the box, to see that the tries themselves work
        import tempfile
        f = os.path.abspath(sys.argv[1])
        os.environ["WERF_PLUGIN_DATA"] = tempfile.mkdtemp()
        print(tries({"items": [{"name": "tries.py", "path": f}], "fresh": tempfile.mkdtemp()}))
    else:
        main()
