#!/usr/bin/env python3
"""Throwaway hook helper of phase 0: does what 6.6 asks of WerfLink and Werf, in one small program.

Before an edit: a clone of that file. Before a command: a clone of the session's folder.
After the tool: compare, keep only what changed, remove the clone. When no report comes after the tool,
the end of the turn or of the session does the comparing.
State and log go to $WERF_KEEP. It never blocks Claude: every error ends normally.
"""
import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

keep = Path(os.environ["WERF_KEEP"])


def log(**k):
    k["at"] = round(time.time(), 2)
    with open(keep / "log.jsonl", "a") as f:
        f.write(json.dumps(k) + "\n")


def clone(src, dst):
    return subprocess.run(["/bin/cp", "-cRp", str(src), str(dst)], capture_output=True).returncode == 0


def state(folder):
    out = {}
    for d, _, names in os.walk(folder):
        for n in names:
            s = os.lstat(os.path.join(d, n))
            out[os.path.relpath(os.path.join(d, n), folder)] = (s.st_size, s.st_mtime_ns)
    return out


def settle(pending, why):
    """Compare one waiting copy with the disk, keep what changed, remove the rest."""
    try:
        doing = pending.with_suffix(".doing")
        pending.rename(doing)  # only one hook settles it
    except FileNotFoundError:
        return
    p = json.loads(doing.read_text())
    copy, target = Path(p["copy"]), Path(p["target"])
    if p["kind"] == "file":
        old = copy.stat() if copy.exists() else None
        new = target.stat() if target.exists() else None
        same = bool(old and new and (old.st_size, old.st_mtime_ns) == (new.st_size, new.st_mtime_ns)) or (not old and not new)
        changed = [] if same else [target.name]
        if same and copy.exists():
            copy.unlink()
    else:
        a, b = state(copy), state(target)
        changed = sorted(n for n in a if b.get(n) != a[n])
        new = sorted(n for n in b if n not in a)
        for n in changed:
            to = keep / "versions" / p["id"] / n
            to.parent.mkdir(parents=True, exist_ok=True)
            (copy / n).rename(to)
        shutil.rmtree(copy, ignore_errors=True)
        log(what="new items", names=new, session=p["session"][:8])
    doing.unlink()
    log(what="settled", why=why, tool=p["tool"], kept=changed, session=p["session"][:8])


def main():
    h = json.load(sys.stdin)
    e, s = h["hook_event_name"], h["session_id"]
    tid = h.get("tool_use_id", "")
    for d in ("pending", "copies", "versions"):
        (keep / d).mkdir(parents=True, exist_ok=True)
    if e == "PreToolUse":
        tool, i = h["tool_name"], h["tool_input"]
        if tool not in ("Bash", "Edit", "Write"):
            return
        t0 = time.time()
        target = Path(h["cwd"]) if tool == "Bash" else Path(i["file_path"])
        copy = keep / "copies" / tid
        ok = clone(target, copy) if target.exists() else None
        (keep / "pending" / f"{tid}.json").write_text(json.dumps(
            {"id": tid, "session": s, "tool": tool, "kind": "folder" if tool == "Bash" else "file", "target": str(target), "copy": str(copy)}))
        log(what="before", tool=tool, copied=ok, ms=round((time.time() - t0) * 1000), session=s[:8], command=i.get("command", "")[:80])
    elif e in ("PostToolUse", "PostToolUseFailure"):
        p = keep / "pending" / f"{tid}.json"
        if p.exists():
            settle(p, e)
    else:
        log(what=e, session=s[:8])
        if e in ("Stop", "StopFailure", "Interrupt", "SessionEnd"):
            for p in list((keep / "pending").glob("*.json")):
                if json.loads(p.read_text())["session"] == s:
                    settle(p, e)


try:
    main()
except Exception as x:  # noqa: BLE001
    try:
        log(what="error", error=repr(x))
    except Exception:  # noqa: BLE001
        pass
sys.exit(0)
