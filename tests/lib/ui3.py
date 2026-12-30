"""Helpers for the screen of phase 2 (lower area, terminal and Claude tabs, boat, session list, notices).

They sit on lib/ui.py (class UI) and use the identifiers of ARCHITECTURE 5.9 and the state of 5.9
(`ui.state()["lower"]`, `["boat"]`, `["sessions"]`). Read lib/PHASE2_NOTES.md first: it lists what the
running app really has. All functions take the UI `x` (context.ui) first.
"""
import json
import re
import time

import macax
from ui import T, eventually, WAIT


# ---------------------------------------------------------------- the lower area
def lower(x):
    """The `lower` part of the state: {"shown", "height", "halves": [{"width", "tabs": [...]}]}."""
    return x.state().get("lower") or {"shown": False, "halves": []}


def lower_shown(x):
    return bool(lower(x).get("shown"))


def toggle_lower(x):
    """Cmd-J (cmd.lowerArea)."""
    x.key("cmd+j")


def open_lower(x, timeout=WAIT):
    """Shows the lower area when it is hidden; waits until the state says so."""
    if not lower_shown(x):
        toggle_lower(x)
    eventually(lambda: lower_shown(x), "the lower area is shown", timeout, 0.2)


def close_lower(x, timeout=WAIT):
    if lower_shown(x):
        toggle_lower(x)
    eventually(lambda: not lower_shown(x), "the lower area is hidden", timeout, 0.2)


def halves(x):
    return lower(x).get("halves") or []


def half_name(index, count=2):
    """`left`, `right` or `third`; with one half it is `left`."""
    return ("left", "right", "third")[index]


def tabs(x, half=0):
    """The tabs of a half from the state: [{"kind", "folder", "follows", "front", "program", "pid", "state",
    "screen", "text"}]."""
    hs = halves(x)
    return hs[half]["tabs"] if len(hs) > half else []


def all_tabs(x):
    return [(h, t) for h, half in enumerate(halves(x)) for t in half["tabs"]]


def front_tab(x, half=0):
    for t in tabs(x, half):
        if t.get("front"):
            return t
    return None


def tab_count(x, kind=None):
    return len([t for _, t in all_tabs(x) if kind is None or t.get("kind") == kind])


def new_terminal(x):
    """Menu: New Terminal Tab. Waits until one more terminal tab is in the state."""
    n = tab_count(x, "terminal")
    open_lower(x)
    x.menu("cmd.newTerminal")
    eventually(lambda: tab_count(x, "terminal") > n, "a terminal tab is open", 10, 0.3)


def new_claude(x):
    """Menu: New Claude Tab. Waits until one more Claude tab is in the state."""
    n = tab_count(x, "claude")
    open_lower(x)
    x.menu("cmd.newClaude")
    eventually(lambda: tab_count(x, "claude") > n, "a Claude tab is open", 10, 0.3)


def tab_nodes(x, half="left"):
    """The tab controls of a half, by identifier `lower:<half>:tab:<n>`: {n: node}."""
    out = {}
    for node in x.all(prefix=f"lower:{half}:tab:"):
        parts = node.ident.split(":")
        if len(parts) == 4 and parts[3].isdigit():
            out[int(parts[3])] = node
    return out


def tab_node(x, n=1, half="left"):
    return eventually(lambda: tab_nodes(x, half).get(n), f"the tab lower:{half}:tab:{n}")


def content(x, half="left"):
    """The content area of a half (`lower:<half>:content`)."""
    return x.get(ident=f"lower:{half}:content")


def focus_terminal(x, half="left"):
    """Click into the content of a half so that the keys go to the terminal."""
    x.click(content(x, half))


def screen(x, half=0, tab=None):
    """The lines in view of a tab (default: the front tab of the half), from the state."""
    ts = tabs(x, half)
    t = ts[tab] if tab is not None and len(ts) > tab else next((t for t in ts if t.get("front")), None)
    return list(t.get("screen") or []) if t else []


def screen_text(x, half=0, tab=None):
    return "\n".join(screen(x, half, tab))


def text_lines(x, half=0, tab=None):
    """The last 200 lines of a tab (`text` in the state)."""
    ts = tabs(x, half)
    t = ts[tab] if tab is not None and len(ts) > tab else next((t for t in ts if t.get("front")), None)
    return list(t.get("text") or []) if t else []


def wait_screen(x, check, what, half=0, tab=None, timeout=10):
    """Waits until check(screen text) is true. `check` may be a string (is in the screen)."""
    fn = (lambda s: check in s) if isinstance(check, str) else check

    def go():
        s = screen_text(x, half, tab) + "\n" + "\n".join(text_lines(x, half, tab))
        return s if fn(s) else None
    try:
        return eventually(go, what, timeout, 0.25)
    except AssertionError as e:
        raise AssertionError(f"{e}; screen: {screen(x, half, tab)[-12:]}")


def type_in(x, text, enter=False, half="left"):
    """Types into the terminal: clicks the content first when the keyboard is not there."""
    focus_terminal(x, half)
    x.type(text)
    if enter:
        x.key("return")


def run_in_terminal(x, command, half="left"):
    type_in(x, command, enter=True, half=half)


def wait_prompt(x, half=0, tab=None, timeout=15):
    """A shell or the stand-in is at its prompt: the last non-empty line of the screen ends with $, %, # or >."""
    def go():
        lines = [l for l in screen(x, half, tab) if l.strip()]
        return lines[-1] if lines and re.search(r"[$%#>]\s*$", lines[-1]) else None
    return eventually(go, "a prompt is on screen", timeout, 0.25)


# ---------------------------------------------------------------- the boat
def boat(x):
    """The `boat` part of the state: {"items": [{"path", "byClaude", "missing"}], "bytes", "step"}."""
    return x.state().get("boat") or {"items": [], "bytes": 0, "step": 0}


def boat_paths(x):
    return [i["path"] for i in boat(x)["items"]]


def wait_boat(x, check, what, timeout=WAIT):
    def go():
        b = boat(x)
        return b if check(b) else None
    return eventually(go, what, timeout, 0.2)


def boat_load_text(x):
    """The line `boat.load`: texts under the identifier `boat.load`."""
    return " ".join(x.texts_of(x.get(ident="boat.load")))


def open_boat_panel(x):
    if not x.all(ident="boat.panel"):
        x.click("boat")
    return x.get(ident="boat.panel")


def boat_items(x):
    """The rows of the open panel: {name: node} by `boat.item:<name>`."""
    panel = x.get(ident="boat.panel")
    out = {}
    for n in macax.nodes(panel.el):
        if n.ident.startswith("boat.item:") and n.ident.count(":") == 1:
            out[n.ident.split(":", 1)[1]] = n
    return out


# ---------------------------------------------------------------- sessions (sidebar)
def session_nodes(x):
    """{n: node} of `sidebar:sessions:<n>`."""
    out = {}
    for node in x.all(prefix="sidebar:sessions:"):
        parts = node.ident.split(":")
        if len(parts) == 3 and parts[2].isdigit():
            out[int(parts[2])] = node
    return out


def session_rows(x):
    """[(n, text, node)] of the session list as it is on screen."""
    return [(n, " ".join(x.texts_of(node)), node) for n, node in sorted(session_nodes(x).items())]


def session_state(x):
    """The `sessions` part of the state: [{"name", "folder", "app", "state"}]."""
    return x.state().get("sessions") or []


def wait_session(x, name, timeout=WAIT, state=None):
    def go():
        for s in session_state(x):
            if s.get("name") == name and (state is None or s.get("state") == state):
                return s
    return eventually(go, f"session {name} (state {state}) is in the list", timeout, 0.25)


# ---------------------------------------------------------------- notices
def notices(x):
    """{n: {"node": node, "texts": [...], "buttons": {key: node}}} of the notices on screen (`notice:<n>`)."""
    out = {}
    for node in x.all(prefix="notice:"):
        parts = node.ident.split(":", 2)
        if len(parts) >= 2 and parts[1].isdigit():
            n = int(parts[1])
            entry = out.setdefault(n, {"node": None, "texts": [], "buttons": {}})
            if len(parts) == 3:
                entry["buttons"][parts[2]] = node
            else:
                entry["node"] = node
                entry["texts"] = x.texts_of(node)
    return out


def wait_notice(x, text=None, key=None, timeout=WAIT):
    """Waits for a notice that shows `text` somewhere or has a button `key`. Returns (n, entry)."""
    def go():
        for n, e in sorted(notices(x).items()):
            blob = " ".join(e["texts"]) + " " + " ".join(m for b in e["buttons"].values() for m in x.texts_of(b))
            if (text is None or text.lower() in blob.lower()) and (key is None or key in e["buttons"]):
                return n, e
    return eventually(go, f"a notice with text={text!r} key={key!r}", timeout, 0.25)


def answer_notice(x, key, text=None, timeout=WAIT, real=True):
    """Gives the button `key` (such as `allow.yes`) of the notice that shows `text`.
    real=True is a mouse click (CGEvent), which Werf may count as the user's own (6.5, see `real_input`);
    real=False is a press through the accessibility interface, which never counts as real."""
    n, e = wait_notice(x, text=text, key=key, timeout=timeout)
    if real:
        if x.test.get("realInput") is not True:
            real_input(x, True)   # a click of the suite carries the mark of a program otherwise (seen in the VM)
        x.click(e["buttons"][key])
    else:
        x.press(e["buttons"][key])
    return n


def real_input(x, value):
    """test.json `realInput` (5.9): True every key and click counts as real, False as sent by a program,
    None (the field is left out) the mark of macOS counts."""
    x.settings(realInput=value)


def no_notice(x, seconds=1.0, text=None):
    end = time.time() + seconds
    while time.time() < end:
        found = [n for n, e in notices(x).items() if text is None or text.lower() in " ".join(e["texts"]).lower()]
        assert not found, f"a notice is shown: {notices(x)[found[0]]['texts']}"
        time.sleep(0.2)


# ---------------------------------------------------------------- looking at the tree (probe)
def dump_tree(x, path, depth_limit=14):
    """Writes the accessibility tree (role, identifier, texts, frame, depth) to a file."""
    lines = []

    def rec(el, depth):
        n = macax.Node(el)
        try:
            fr = tuple(int(v) for v in macax.frame(el))
        except Exception:
            fr = ()
        lines.append("  " * depth + f"{n.role} id={n.ident!r} names={n.names} frame={fr}")
        if depth < depth_limit:
            for k in n.kids:
                rec(k, depth + 1)
    for r in x.roots():
        rec(r, 0)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    return len(lines)


def dump_state(x, path):
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(json.dumps(x.state(), indent=1))
