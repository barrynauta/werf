"""Screen helpers of run 5, writer 5: the column Git (US-39) and the lenses (US-40)."""
import datetime as dt
import os
import shlex
import subprocess
import time
import unicodedata
from pathlib import Path

import macax
import Quartz
from ui import T, eventually

# The clean virtual Mac has no developer tools: /usr/bin/git only asks to install them. A copy of the git of Xcode
# (system libraries only) stands in the suite for that case, and Werf is told to use it (5.9, programs.git).
BUNDLED = Path(__file__).resolve().parent.parent / "support/fixtures/git-bin/git"
HAS_TOOLS = subprocess.run(["/usr/bin/xcode-select", "-p"], capture_output=True).returncode == 0
GIT = "/usr/bin/git" if HAS_TOOLS else str(BUNDLED)
OPTION_KEY = 58
LENS_KEY = {"size": "1", "age": "2", "git": "3"}
DAY = 86400


# ---------------------------------------------------------------- repositories
def use_git(x):
    """Tells the app which git to use, when the Mac has none of its own. A git or null that was set stays."""
    if not HAS_TOOLS and "programs" not in x.test:
        x.settings(programs={"git": GIT})


def git(repo, *args, check=True):
    env = dict(os.environ, GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_NOSYSTEM="1",
               GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.invalid",
               GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@example.invalid")
    if not HAS_TOOLS:
        # a git that looks for its own helpers would find /usr/bin/git, which opens the install window
        env["GIT_EXEC_PATH"] = str(BUNDLED.parent)
        env["PATH"] = f"{BUNDLED.parent}:{env.get('PATH', '/usr/bin:/bin')}"
    r = subprocess.run([GIT, "-c", "gc.auto=0", "-c", "maintenance.auto=false", "-C", str(repo), *args], env=env, capture_output=True, text=True, timeout=30)
    assert not check or r.returncode == 0, f"test set-up: git {args} ended with {r.returncode}: {r.stderr}"
    return r


def put(x, rel, text):
    return x.write(rel, text)


def init(x, rel, committed=(), branch="main"):
    """A repository at rel with the files of `committed` ({name: text} or names) committed."""
    repo = x.path(rel)
    repo.mkdir(parents=True, exist_ok=True)
    git(repo, "init", "-q", "-b", branch)
    files = committed if isinstance(committed, dict) else {n: f"first {n}\n" for n in committed}
    for name, text in files.items():
        put(x, f"{rel}/{name}", text)
    if files:
        git(repo, "add", "-A")
        git(repo, "commit", "-q", "-m", "first")
    return repo


def tree(folder):
    """Every file below folder with its bytes and date, to see that nothing changed."""
    out = {}
    for top, _, names in os.walk(folder):
        for n in names:
            p = os.path.join(top, n)
            with open(p, "rb") as fh:
                out[os.path.relpath(p, folder)] = (fh.read(), os.stat(p).st_mtime_ns)
    return out


# ---------------------------------------------------------------- column and rows
def has_column(x, side="left"):
    return bool(x.all(ident=f"{side}:column:git"))


def switch_column(x, side="left"):
    """View, Columns, Git: switches the column of the pane in front."""
    x.make_active(side)
    was = has_column(x, side)
    x.front()

    def find():
        for top in x.all(ident="menu:cmd.columns", menus=True):
            hits = [n for n in macax.nodes(top.el) if n.ident == "col.git" or T("col.git") in n.names
                    and n.role == "AXMenuItem"]
            if hits:
                return hits[0]
    item = eventually(find, "the menu Columns has Git")
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")
    eventually(lambda: has_column(x, side) != was, f"the column Git is {'off' if was else 'on'}")


def column_on(x, side="left"):
    if not has_column(x, side):
        switch_column(x, side)


def part(x, side, name, ident):
    """The texts of one part of a row, "" when the row has no such part."""
    row = x.row(side, name)
    hits = [n for n in macax.nodes(row.el) if n.ident == ident]
    return " ".join(t for n in hits for t in x.texts_of(n)).strip()


def word(x, side, name):
    return part(x, side, name, "git")


def wait_word(x, name, want, side="left", timeout=5.0):
    """want: the text key of a word, or None for no word."""
    def check():
        got = word(x, side, name)
        if want is None:
            assert got == "", f"{name} says {got!r}"
        else:
            assert T(want) in got, f"{name} says {got!r}, not {T(want)!r}"
        return True
    eventually(check, f"{name} says {T(want) if want else 'nothing'}", timeout)


def row_texts(x, name, side="left"):
    return " | ".join(x.texts_of(x.row(side, name)))


def odd_row(x, side, *pieces):
    """The row whose name holds every piece, for names that the identifier may show in another form."""
    pre = f"{side}:row:"

    def find():
        for n in x.all(prefix=pre):
            name = unicodedata.normalize("NFC", n.ident[len(pre):])
            if all(p in name for p in pieces):
                return n
    return eventually(find, f"a row with {pieces}")


# ---------------------------------------------------------------- lenses
def lens(x):
    return x.state().get("lens")


def marks(x, side="left"):
    return {m["name"]: m for m in x.pane(side).get("marks", [])}


def wait_lens(x, name, timeout=5.0):
    def check():
        now = lens(x)
        assert (now or {}).get("name") == name, f"the lens is {now}"
        return now or True
    return eventually(check, f"the lens {name or 'is off'}", timeout)


def _event(code, down, flags):
    ev = Quartz.CGEventCreateKeyboardEvent(None, code, down)
    Quartz.CGEventSetFlags(ev, flags)
    Quartz.CGEventPost(Quartz.kCGHIDEventTap, ev)
    time.sleep(0.05)


def hold_key(x, name):
    """Option and 1, 2 or 3 go down and stay down, until release_key."""
    x.front()
    code = macax.KEYCODES[LENS_KEY[name]]
    alt = Quartz.kCGEventFlagMaskAlternate
    held = {"code": code}

    def release():
        if held.pop("code", None) is not None:
            _event(code, False, alt)
            _event(OPTION_KEY, False, 0)
            macax.release_modifiers()
    x.extra.append(release)
    _event(OPTION_KEY, True, alt)
    _event(code, True, alt)
    return release


def hold_button(x, name):
    """The mouse goes down on the button of the status line and stays down."""
    x.front()
    point = x.point(x.get(ident=f"lens:{name}"))
    held = {"down": True}

    def release():
        if held.pop("down", None):
            macax.post_mouse(Quartz.kCGEventLeftMouseUp, point)
    x.extra.append(release)
    macax.post_mouse(Quartz.kCGEventMouseMoved, point)
    time.sleep(0.2)
    macax.post_mouse(Quartz.kCGEventLeftMouseDown, point)
    time.sleep(0.3)
    return release


def pick_lens(x, name, how="menu"):
    """The lens that stays, from the menu View or from the one bar."""
    command = "cmd.lens" + name.capitalize()
    if how == "menu":
        hits = x.all(ident=f"menu:{command}", menus=True)
        x.menu_items = [(n.ident, n.names, macax.enabled(n.el)) for n in hits]
        x.menu(command)
    else:
        x.key("cmd+k")
        x.bar_field()
        x.type(">" + T(command))   # ">" lists the commands only
        eventually(lambda: any(T(command) in t for n in x.all(prefix="bar.line:") for t in x.texts_of(n)),
                   f"the one bar offers {T(command)}")
        x.key("return")


def set_age(path, days):
    when = time.time() - days * DAY
    os.utime(path, (when, when))
