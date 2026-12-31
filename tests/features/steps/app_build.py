"""Checks of the built app bundles. Nothing is started and nothing is drawn; only files are read."""
import os
import plistlib
import subprocess
from pathlib import Path

from behave import given, when, then

NAMES_OF_5_9 = (b"test.json", b"do.jsonl", b"seen.jsonl", b"--test-folder", b"realInput", b"signedAs",
                b"WERF_TEST_FOLDER")


def bundle(var):
    path = os.environ.get(var)
    assert path, f"{var} is not set"
    path = Path(path).resolve()
    assert path.is_dir(), f"{var} is not a bundle: {path}"
    return path


def bundles():
    return {"test": bundle("APP_BUNDLE"), "release": bundle("RELEASE_BUNDLE")}


def info(app):
    with open(app / "Contents/Info.plist", "rb") as f:
        return plistlib.load(f)


def codesign(*args):
    return subprocess.run(["codesign", *args], capture_output=True, timeout=120)


def signature(app):
    p = codesign("-dvvv", str(app))
    assert p.returncode == 0, p.stderr.decode()
    return p.stderr.decode()


@given("a built app")
def g_built(context):
    context.apps = bundles()


@given("the two built apps")
def g_both(context):
    context.apps = bundles()


@when("a person checks its properties")
def w_properties(context):
    context.props = {k: (info(a), codesign("--verify", "--deep", "--strict", str(a)), signature(a))
                     for k, a in context.apps.items()}


@then("the minimum version is macOS 26.0, and it has a valid local signature")
def t_properties(context):
    for name, (plist, verify, details) in context.props.items():
        assert plist.get("LSMinimumSystemVersion") == "26.0", (name, plist.get("LSMinimumSystemVersion"))
        assert verify.returncode == 0, (name, verify.stderr.decode())
        assert "Authority=Barry Local Code Signing" in details, (name, details)


MACHO = (b"\xcf\xfa\xed\xfe", b"\xce\xfa\xed\xfe", b"\xca\xfe\xba\xbe", b"\xca\xfe\xba\xbf")


def names_in(app):
    """name of 5.9 -> the executable files of the bundle (programs, frameworks, helpers) that hold it."""
    programs = []
    for p in app.rglob("*"):
        if p.is_file() and not p.is_symlink():
            with open(p, "rb") as f:
                if f.read(4) in MACHO:
                    programs.append(p)
    assert programs, f"no program in {app.name}"
    found = {}
    for p in programs:
        data = p.read_bytes()
        for n in NAMES_OF_5_9:
            if n in data:
                found.setdefault(n.decode(), []).append(p.name)
    return found


@then("the release app holds none of the names of the test build")
def t_no_test_names(context):
    found = names_in(context.apps["release"])
    assert not found, f"Werf.app holds {found}"
    # Control: a search that cannot find the names in the test build proves nothing. A compiler may keep a
    # short text inside its instructions. Then the scenario is skipped (not proven), never passed or failed.
    control = names_in(context.apps["test"])
    hidden = [n.decode() for n in NAMES_OF_5_9 if n.decode() not in control]
    if hidden:
        context.scenario.skip(f"not proven: the search cannot find {hidden} in WerfTest.app either")


@then('the test app has the bundle id "{bundle_id}" and the release app another one')
def t_ids(context, bundle_id):
    ids = {k: info(a).get("CFBundleIdentifier") for k, a in context.apps.items()}
    assert ids["test"] == bundle_id and ids["release"] and ids["release"] != bundle_id, ids


@then("both apps use the hardened runtime and are outside the App Sandbox")
def t_runtime(context):
    for name, app in context.apps.items():
        flags = [line for line in signature(app).splitlines() if line.startswith("CodeDirectory")]
        assert flags and "runtime" in flags[0], (name, flags)
        p = codesign("-d", "--entitlements", "-", "--xml", str(app))
        assert p.returncode == 0, p.stderr.decode()
        entitlements = plistlib.loads(p.stdout) if p.stdout.strip() else {}
        assert not entitlements.get("com.apple.security.app-sandbox"), (name, entitlements)
