#!/usr/bin/env python3
"""The own tests of the app: run.py [words of a name...]. They need this Mac's screen and keyboard,
or WERF_STAGE=1 for the driver inside the app: that needs neither. With WERF_ALONE=1, for a virtual Mac
that nobody uses, they do not wait until nobody has touched it. WERF_PART=2/4 runs the second of four parts,
so that parts can run on the stage next to each other. WERF_VIRTUAL=1 says that this is a virtual Mac: waiting may
take three times as long, and the tests in WARNS_ON_VIRTUAL warn and do not fail."""
import os, pathlib, subprocess, sys, time, traceback
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import boat, browse, bundled, changes, compare, first, lenses, lower, plugins, preview, rest, scenarios, sessions, third, views, work, zips
MODULES = [scenarios, first, browse, work, rest, lower, third, boat, sessions, changes, preview, views, compare, zips, lenses, plugins, bundled]
from werf import Failed, IS_STAGE, IS_VIRTUAL

# What says nothing certain on a virtual Mac, with the reason. There such a test warns when it fails. On a real Mac
# every test counts. A test comes in this list only when its reason is known, never because it fails.
WARNS_ON_VIRTUAL = {
    "us35_many": "measures time",
    "us41_many": "measures time",
    "us51_a_column_that_hangs": "measures time",
}


def idle():
    """Seconds since a person last used the keyboard or the pointer."""
    script = 'ObjC.import("CoreGraphics"); $.CGEventSourceSecondsSinceLastEventType(1, 4294967295)'
    return float(subprocess.run(["osascript", "-l", "JavaScript", "-e", script], capture_output=True, text=True).stdout.strip() or 0)


# Seconds that nobody may have used the Mac: long at the start and after a disturbance, short between two tests.
rest = 30


def obstacle():
    """Why the tests cannot have the screen now."""
    script = 'ObjC.import("CoreGraphics"); ObjC.deepUnwrap(ObjC.castRefToObject($.CGSessionCopyCurrentDictionary())).CGSSessionScreenIsLocked'
    if subprocess.run(["osascript", "-l", "JavaScript", "-e", script], capture_output=True, text=True).stdout.strip() == "true":
        return "The screen is locked."
    if subprocess.run(["pgrep", "-x", "SecurityAgent"], capture_output=True).returncode == 0:
        return "macOS waits for an answer of a person on the screen."
    return "Somebody uses this Mac." if idle() < rest else None


def wait_for_nobody(seconds):
    """The tests take the keyboard and the pointer, so they wait until they can have them."""
    end = time.time() + seconds
    while why := obstacle():
        if time.time() > end:
            print(f"{why} The tests stop here.", flush=True)
            sys.exit(4)
        time.sleep(1)


tests = sorted((n, getattr(m, n)) for m in MODULES for n in dir(m) if n.startswith("us"))
wanted = sys.argv[1:]
part, parts = map(int, os.environ.get("WERF_PART", "1/1").split("/"))
tests = tests[part - 1::parts]
failed, warned = [], []
for name, test in tests:
    if wanted and not any(word in name for word in wanted):
        continue
    for attempt in range(4):
        if not IS_STAGE and os.environ.get("WERF_ALONE") != "1":
            wait_for_nobody(3000)
            rest = 5
        start = time.time()
        try:
            test()
            print(f"ok    {name}  {time.time() - start:.1f} s", flush=True)
        except Exception as error:
            if "somebody moved the pointer" in str(error) and attempt < 3:
                rest = 30
                continue
            reason = WARNS_ON_VIRTUAL.get(name) if IS_VIRTUAL else None
            (warned if reason else failed).append(name)
            if not isinstance(error, (Failed, AssertionError)):
                traceback.print_exc()
            frame = [f for f in traceback.extract_tb(error.__traceback__) if not f.filename.endswith(("run.py", "werf.py"))][-1]
            print(f"{'warn' if reason else 'FAIL'}  {name}{f' ({reason})' if reason else ''}  line {frame.lineno}: {frame.line}\n      {error}", flush=True)
        break
print((f"{len(failed)} failed" if failed else "all passed") + (f", {len(warned)} warned: {', '.join(warned)}" if warned else ""))
sys.exit(bool(failed))
