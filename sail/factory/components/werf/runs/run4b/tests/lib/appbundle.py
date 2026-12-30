"""Reading the built bundles (same code as steps/app_build.py; a step file cannot be imported twice)."""
import os
import plistlib
import subprocess
from pathlib import Path

MACHO = (b"\xcf\xfa\xed\xfe", b"\xce\xfa\xed\xfe", b"\xca\xfe\xba\xbe", b"\xca\xfe\xba\xbf")


def bundle(var):
    path = os.environ.get(var)
    assert path, f"{var} is not set"
    path = Path(path).resolve()
    assert path.is_dir(), f"{var} is not a bundle: {path}"
    return path


def info(app):
    with open(app / "Contents/Info.plist", "rb") as f:
        return plistlib.load(f)


def codesign(*args):
    return subprocess.run(["codesign", *args], capture_output=True, timeout=120)


def names_in(app, names):
    """name -> the executable files of the bundle (programs, frameworks, helpers) that hold it."""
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
        for n in names:
            if n in data:
                found.setdefault(n.decode(), []).append(p.name)
    return found
