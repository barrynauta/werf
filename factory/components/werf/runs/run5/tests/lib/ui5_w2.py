"""Screen helpers for "Make the Same" (US-36): the two folders, D16, the plan in the ghost files."""
import os
import time

import macax
from ui import T, eventually
from uisteps import snap

LEFT, RIGHT = "home/Source", "home/Copy"
OLD = 1_700_000_000      # 2023
NEW = 1_750_000_000      # 2025


def put(x, rel, data, mtime=None):
    x.write(rel, data)
    if mtime:
        os.utime(x.path(rel), (mtime, mtime))


def folders(x, left=LEFT, right=RIGHT):
    x.mkdir(left, right)


def show(context, left=LEFT, right=RIGHT):
    x = context.ui
    context.left, context.right = left, right
    x.show(left=x.path(left), right=x.path(right))
    snap(context, *sorted({left.split("/")[0], right.split("/")[0]}))


def bar_pick(x):
    x.key("cmd+k")
    x.bar_field()
    x.type("Make the Same")
    eventually(lambda: [n for n in x.all(prefix="bar.line:")
                        if any("Make the Same" in t for t in x.texts_of(n))], "the one bar offers Make the Same")
    x.key("return")


def ask(x, how="menu"):
    """Picks "Make the Same"; D16 or a refusal or "nothing to do" follows."""
    if how == "bar":
        bar_pick(x)
    else:
        x.menu("cmd.makeSame")


def button(x, key, timeout=5):
    """A button with a fixed or filled text: by identifier."""
    return x.get(ident=key, timeout=timeout)


def dialog_text(x):
    return " ".join(t for n in x.all(ident="dialog") for t in x.texts_of(n))


def wait_listed(x, name, timeout=10):
    """D7, the list of what was left alone, names the item. The pane also shows the name: only the dialog counts."""
    return eventually(lambda: dialog_text(x) if T("result.left") in dialog_text(x) and name in dialog_text(x) else None,
                      f"{name} is listed as left alone; dialog: {dialog_text(x)!r}; on screen: {x.screen()[-40:]}", timeout)


def direction(x, to_right=True):
    """In D16: the direction, then "Show What Changes"."""
    x.press(button(x, "sync.toRight" if to_right else "sync.toLeft"))
    show_button = eventually(lambda: x.all(ident="sync.show") or
                             x.all(text=T("sync.show"), role="AXButton", exact=True), "Show What Changes")[0]
    x.press(show_button)


def open_plan(context, how="menu", to_right=True, extras=False, wait=True):
    x = context.ui
    ask(x, how)
    direction(x, to_right)
    if wait:
        wait_plan(x)
        if extras:
            extras_on(x)
        context.plan_text = plan_text(x)


def wait_plan(x, timeout=10):
    x.get(ident="ghost.go", timeout=timeout)
    return x.wait_state(lambda s: s.get("sync"), "the plan of a sync is in the state", timeout)["sync"]


def plan(x):
    return x.state().get("sync")


def plan_text(x):
    return " | ".join(x.screen())


def extras_on(x):
    """The switch is only there when there is an extra item: with none there is nothing to switch on."""
    if not x.all(ident="sync.extra") and (plan(x) or {}).get("extra") == 0:
        return
    x.press(x.get(ident="sync.extra"))
    x.wait_state(lambda s: (s.get("sync") or {}).get("extras") is True, "the switch for extra items is on")


def ghosts(x, side="right"):
    """{name: every text of the ghost row}."""
    pre = f"{side}:ghost:"
    out = {}
    for n in x.all(prefix=pre):
        name = n.ident[len(pre):]
        out[name] = (out.get(name, "") + " " + " ".join(x.texts_of(n))).strip()
    return out


def ghost_named(x, leaf, side="right", timeout=5):
    """The ghost row of an item, also one below a subfolder title."""
    def go():
        return {n: t for n, t in ghosts(x, side).items() if n == leaf or n.endswith("/" + leaf)}
    return eventually(go, f"a ghost row for {leaf}; ghost rows: {sorted(ghosts(x, side))}", timeout)


def enter(x):
    x.key("return")


def go_enabled(x):
    return macax.enabled(x.get(ident="ghost.go").el)


def plan_gone(x, timeout=15):
    x.gone(ident="ghost.go", timeout=timeout)


def content(x, rel):
    p = x.path(rel)
    return p.read_text() if p.exists() else None


def wait_content(x, rel, want, timeout=10):
    eventually(lambda: content(x, rel) == want, f"{rel} holds {want!r} (has {content(x, rel)!r})", timeout)


def trash_names(x, top=""):
    base = x.path(top) / ".werf-test-trash" if top else x.root / ".werf-test-trash"
    out = {}
    for folder, dirs, names in os.walk(base):
        for n in names:
            if not n.startswith("._") and n != ".DS_Store":
                out.setdefault(n, []).append(os.path.join(folder, n))
    return out


def in_trash(x, name, data, top="", timeout=10):
    def go():
        return any(open(p).read() == data for p in trash_names(x, top).get(name, []))
    eventually(go, f"{name} with {data!r} is in the Trash", timeout)


def temporaries(x, *tops):
    found = []
    for top in tops:
        for folder, dirs, names in os.walk(x.path(top)):
            dirs[:] = [d for d in dirs if d != ".werf-test-trash"]
            found += [os.path.join(folder, n) for n in dirs + names if n.startswith(".werf-")]
    return found


def still(x, context, seconds=0.8):
    time.sleep(seconds)
    after = x.files(*context.tops)
    assert after == context.files_before, \
        f"changed: {sorted(set(after.items()) ^ set(context.files_before.items()))[:20]}"
