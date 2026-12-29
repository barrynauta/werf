"""Stop at every step (US-7/AC3, WRF-R50): each plan, on each kind of disk, killed at each call."""
import os

from helpers import MB, choose, plan_ok, request
from werf import TRASH, content

DISKS = {
    "apfs": ("APFS", []),
    "exfat": ("ExFAT", []),
    "nosafe": ("APFS", ["--no-safe-rename", "usb"]),
    "notrash": ("APFS", ["--no-trash", "usb"]),
}


EXFAT_DISKS = {
    "exfat": ("ExFAT", []),
    "exfat-notrash": ("ExFAT", ["--no-trash", "usb"]),
}


def files_of(kind):
    """Files at the start: path -> content, and where each may be afterwards. `same-…` stays on the start disk."""
    if kind.startswith("same-"):
        here = lambda rel: rel.replace("usb/", "right/", 1)
        start, new = files_of(kind[5:])
        return {here(k): v for k, v in start.items()}, {here(k): here(v) for k, v in new.items()}
    big = content(kind + "-big", 4 * MB)
    if kind in ("empty-copy", "empty-move"):  # FD6: the new file of a replace is empty
        return {"left/e.bin": b"", "usb/e.bin": b"the old e"}, {"left/e.bin": "usb/e.bin"}
    if kind in ("copy", "move"):
        start = {"left/big.bin": big, "left/small.txt": b"small"}
        new = {"left/big.bin": "usb/big.bin", "left/small.txt": "usb/small.txt"}
    elif kind == "replace":
        start = {"left/a.bin": big, "usb/a.bin": b"the old a"}
        new = {"left/a.bin": "usb/a.bin"}
    elif kind == "merge":
        start = {"left/d/x.bin": big, "left/d/y.txt": b"new y", "usb/d/x.bin": b"old x", "usb/d/z.txt": b"z"}
        new = {"left/d/x.bin": "usb/d/x.bin", "left/d/y.txt": "usb/d/y.txt"}
    else:  # undo of a copy
        start = {"left/u.bin": big}
        new = {"left/u.bin": "usb/u.bin"}
    if kind in ("copy", "move", "replace"):  # FD6: an empty file has its own rule on exFAT
        start["left/empty.txt"] = b""
        new["left/empty.txt"] = "usb/empty.txt"
    return start, new


def set_up(w, kind):
    w.clear()
    start, _ = files_of(kind)
    for rel, data in start.items():
        w.write(rel, data)
    if kind.startswith("same-"):
        w.p("right").mkdir(exist_ok=True)
        base = kind[5:]
        items = ["left/d"] if base == "merge" else sorted(r for r in start if r.startswith("left/"))
        return request("move", items, "right")
    action = {"copy": "copy", "move": "move", "replace": "copy", "merge": "move", "undo": "copy",
              "empty-copy": "copy", "empty-move": "move"}[kind]
    items = ["left/d"] if kind == "merge" else sorted(r for r in start if r.startswith("left/"))
    return request(action, items, "usb")


def check(w, kind, label, no_trash):
    start, new = files_of(kind)
    faults = []
    snap = w.snapshot(hashes=False)
    files = {}
    for rel, v in snap.items():
        if v[0] == "file" and rel != "usb/filler":
            files[rel] = w.read(rel)
    for rel, data in start.items():
        places = [p for p, d in files.items()
                  if d == data and (p in (rel, new.get(rel)) or TRASH in p.split("/"))]
        if places:
            continue
        replaced_by = [r for r, n in new.items() if n == rel]
        if no_trash and replaced_by and files.get(rel) == start[replaced_by[0]]:
            continue
        where = [p for p, d in files.items() if d == data]
        faults.append(f"{label}: {rel} is not at its old place, new place or in the Trash; found at {where}")
    for rel, data in files.items():
        temp = any(part.startswith(".werf-") and part != TRASH for part in rel.split("/"))
        # an empty file under any other name is a part of a file
        stray = not data and TRASH not in rel.split("/") and rel not in ("left/empty.txt", "usb/empty.txt", "right/empty.txt", "left/e.bin", "usb/e.bin")
        if not temp and (data not in start.values() or stray):
            faults.append(f"{label}: {rel} holds a part of a file or unknown content ({len(data)} bytes)")
    if w.temp_names():
        faults.append(f"temp: {label}: {w.temp_names()}")
    return faults


def session_run(w, kind, undo_extra=None):
    """The undo cases: copy in a session, then undo with the given extras."""
    req = set_up(w, kind)  # before the session starts: set_up clears state/, config/ and the disk
    session = w.session()
    plan = session.plan(req)
    found, _ = session.run(plan)
    assert found and found.get("state") == "finished", f"copy before undo failed: {session.text()[-1500:]}"
    session.send({"do": "undo", "confirm": True, **(undo_extra or {})})
    return session


def points_of(calls):
    points = [c["n"] for c in calls]
    for c in calls:
        if c.get("call") == "copy" and (c.get("bytes") is None or c["bytes"] >= 2):
            points.append(f"{c['n']}+{max(1, int(c.get('bytes') or 2 * MB) // 2)}")
    return points


def sweep(w, kinds, disks=DISKS):
    faults, total = [], 0
    for name, (fs, options) in disks.items():
        w.options = []
        for disk in list(w.disks):
            w.detach(disk, force=True)
        w.disks.clear()
        w.disk("usb", fs=fs)
        w.options = list(options)
        for kind in kinds:
            label = f"{name}/{kind}"
            no_trash = "--no-trash" in options
            try:
                if kind == "undo":
                    session = session_run(w, kind, {"trace": True})
                    session.until(("result",), quiet=10)
                    calls = [x for x in session.lines if x.get("type") == "call"]
                    session.close()
                else:
                    plan = plan_ok(w, set_up(w, kind))
                    res = w.run(plan, choose(plan, "replace") or None, trace=True)
                    calls = res.calls
                    assert res.code == 0, str(res)
                assert calls, "--trace listed no calls"
                if kind in ("copy", "move", "replace", "merge"):  # E2: across disks a file is copied
                    assert any(c.get("call") == "copy" for c in calls), f"no copy call to stop halfway: {calls}"
                for point in points_of(calls):
                    total += 1
                    if kind == "undo":
                        session = session_run(w, kind, {"stopAfter": str(point)})
                        session.until((), quiet=30)
                        code = session.proc.wait(timeout=30)
                        killed = code in (137, -9)
                    else:
                        plan = plan_ok(w, set_up(w, kind))
                        killed = w.run(plan, choose(plan, "replace") or None, stop=point).killed
                    if not killed:
                        faults.append(f"{label} at {point}: --stop-after did not stop the program")
                        continue
                    rec = w.recover()
                    if rec.code not in (0, 1):
                        faults.append(f"{label} at {point}: recover ended with {rec.code}: {rec.err[-300:]}")
                    faults += check(w, kind, f"{label} at {point}", no_trash)
            except AssertionError as e:
                faults.append(f"{label}: {str(e)[:600]}")
    return faults, total
