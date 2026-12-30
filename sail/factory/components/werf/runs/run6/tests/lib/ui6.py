"""Screen helpers of run 6 (plugins, US-46 to US-53).

Controls are found by the identifiers of ARCHITECTURE 5.9 (`settings:plugin:<id>`, `dialog:approve`,
`context:plugin:<id>.<name>`, `bar.input`, `sidebar:plugin:<id>.<name>` ...) and the texts of step 4.
Plugins are put into <test folder>/state/plugins by hand (the made-up plugin of 5.9) or by their own install step.
A yes is always given in the app with a click that test.json counts as real (6.5)."""
import json
import os
import struct
import subprocess
import time
import zlib

import macax
import plugins as P
import ui3
from ui import T, eventually
from uisteps import settings_window

FOLDER = "home/w"


def real(p):
    return os.path.realpath(str(p))


def name_of(pid):
    return f"Made up {pid}"


# ---------------------------------------------------------------- the plugins folder and files
def install(context, pid="madeup", **kw):
    """The made-up plugin of the suite in the plugins folder of the test folder."""
    home = P.install(context, pid, **kw)
    context.installed = getattr(context, "installed", [])
    context.installed.append(pid)
    return home


def set_answers(context, pid, answers):
    """Changes what the made-up plugin answers; answers.json is not part of the fingerprint."""
    home = P.plugins_dir(context.w) / pid
    (home / "answers.json").write_text(json.dumps(answers))


def files(context, *names, folder=FOLDER, text=None):
    x = context.ui
    for n in names:
        x.write(f"{folder}/{n}", text if text is not None else f"content of {n}\n")
    return [real(x.path(f"{folder}/{n}")) for n in names]


def paths(x, *names, folder=FOLDER):
    return [real(x.path(f"{folder}/{n}")) for n in names]


def plan(steps, title="Made up"):
    return {"werf.action.go": {"answer": "plan", "title": title, "steps": steps}}


def renames(x, pairs, folder=FOLDER):
    return plan([{"kind": "rename", "from": paths(x, a, folder=folder)[0],
                  "to": os.path.join(real(x.path(folder)), b)} for a, b in pairs])


# ---------------------------------------------------------------- the app
def open_app(context, folder=FOLDER, right=None, **test):
    """Werf running with `folder` in the left pane; keys and clicks count as the user's own (realInput)."""
    x = context.ui
    x.mkdir(folder)
    if x.test.get("realInput") is None:
        x.settings(realInput=True, **test)
    elif test:
        x.settings(**test)
    x.start()
    if right:
        x.mkdir(right)
        x.go("right", x.path(right))
    x.go("left", x.path(folder))
    x.make_active("left")


def state(x):
    return x.state().get("plugins") or {}


def plugin(x, pid):
    hits = [p for p in state(x).get("list", []) if p.get("id") == pid]
    return hits[0] if hits else None


def wait_plugin(x, pid, want, timeout=8):
    return eventually(lambda: (plugin(x, pid) or {}).get("state") == want and plugin(x, pid),
                      f"the plugin {pid} is {want} (is {plugin(x, pid)})", timeout, 0.25)


def seen(x, kind, **match):
    return [v for v in x.seen(kind) if all(v.get(k) == w for k, w in match.items())]


def started(x, pid=None):
    return [v for v in x.seen("pluginStarted") if pid is None or v.get("plugin") == pid]


def calls(x, pid=None):
    return [v for v in x.seen("pluginCall") if pid is None or v.get("plugin") == pid]


def fault(x, code, timeout=15, pid=None):
    def find():
        return [v for v in x.seen("pluginFault") if v.get("code") == code and (pid is None or v.get("plugin") == pid)]
    return eventually(find, f"a fault {code} (seen: {x.seen('pluginFault')})", timeout, 0.1)[-1]


def gone_group(pid, timeout=8):
    """No process of the process group `pid` is left."""
    def check():
        try:
            os.killpg(pid, 0)
        except ProcessLookupError:
            return True
        except PermissionError:
            return False
        return False
    eventually(check, f"no process of the group {pid} is left", timeout, 0.2)


def no_process(context, timeout=8):
    P.assert_no_process(context.w, timeout)


# ---------------------------------------------------------------- the Plugins tab and D18
def tab_shown(x):
    return bool(x.all(ident="settings:plugins") or x.all(prefix="settings:plugin:") or x.all(ident="settings:pluginsOn"))


def open_tab(x):
    if not tab_shown(x):
        settings_window(x, "set.tab.plugins")
    eventually(lambda: tab_shown(x), "the Plugins tab is shown", 8)


def close_settings(x):
    for _ in range(3):
        if not (tab_shown(x) or x.all(prefix="settings:")):
            return
        x.key("cmd+w")
        time.sleep(0.5)
    eventually(lambda: not (tab_shown(x) or x.all(prefix="settings:")), "the settings window is closed")


def reopen_tab(x):
    close_settings(x)
    open_tab(x)


def row(x, pid, timeout=8):
    return x.get(ident=f"settings:plugin:{pid}", timeout=timeout)


def row_text(x, pid):
    """The texts of a row of the tab: the row's own parts, and the parts whose identifier begins with it."""
    out = list(x.texts_of(row(x, pid)))
    for n in x.all(prefix=f"settings:plugin:{pid}:"):
        out += x.texts_of(n)
    return " | ".join(out)


def wait_row(x, pid, text, timeout=8):
    try:
        eventually(lambda: text in row_text(x, pid), f"the row of {pid} says {text!r}", timeout, 0.25)
    except AssertionError as e:
        raise AssertionError(f"{e}; the row: {row_text(x, pid)}; on screen: {x.screen()[:120]}")


def open_approval(x, pid):
    """Clicks the Approve button of a row; returns once the approval screen is there."""
    open_tab(x)
    x.click(x.get(ident=f"settings:plugin:{pid}:approve", timeout=8))
    x.get(ident="dialog:approve", timeout=8)


def approval_text(x):
    return " ".join(x.texts_of(x.get(ident="dialog:approve")))


def cancel_approval(x):
    sheet = x.get(ident="dialog:approve")
    hits = [n for n in macax.nodes(sheet.el) if n.ident == "common.cancel"]
    assert hits, f"the approval screen has no Cancel: {x.texts_of(sheet)}"
    x.click(hits[0])
    x.gone(ident="dialog:approve")


def approve(context, *pids, close=True):
    x = context.ui
    open_tab(x)
    for pid in pids:
        open_approval(x, pid)
        x.click(x.get(ident="plug.ok.go"))
        x.gone(ident="dialog:approve", timeout=8)
        wait_plugin(x, pid, "on")
    if close:
        close_settings(x)
        x.front()


def switch(x, pid):
    return x.get(ident=f"settings:plugin:{pid}:switch")


def take_back(x, pid):
    """Take Back Yes, which may stand in the menu behind "..." of the row."""
    ident = f"settings:plugin:{pid}:takeBack"
    if not x.all(ident=ident):
        node = row(x, pid)
        menus = [n for n in list(macax.nodes(node.el)) + x.all(prefix=f"settings:plugin:{pid}:")
                 if n.role in ("AXMenuButton", "AXPopUpButton")]
        assert menus, f"no menu in the row of {pid}: {x.texts_of(node)}"
        x.click(menus[0])
    hit = eventually(lambda: x.all(ident=ident) or x.all(text=T("plug.takeBack"), role="AXMenuItem", menus=False),
                     "Take Back Yes is offered")[0]
    x.press(hit)


# ---------------------------------------------------------------- actions
def context_menu(x, names, side="left"):
    """Selects the rows and opens the right-click menu on the first one."""
    x.select(side, *names)
    node = x.row(side, names[0])
    fx, fy, w, h = x.frame(node)
    x.right_click(node, fx=min(60, w / 3) / w)
    x.get(ident="context:cmd.copyPath", timeout=5)


def close_menu(x):
    x.key("escape")


def item_ident(pid, name="go"):
    return f"context:plugin:{pid}.{name}"


def run_action(context, pid="madeup", names=("a.txt",), name="go", side="left"):
    x = context.ui
    context_menu(x, list(names), side)
    item = x.get(ident=item_ident(pid, name), timeout=5)
    macax.AX.AXUIElementPerformAction(item.el, "AXPress")
    time.sleep(0.3)


def offered(x, names, pid="madeup", name="go"):
    """True when the right-click menu of the selection holds the action."""
    context_menu(x, list(names))
    found = bool(x.all(ident=item_ident(pid, name)))
    close_menu(x)
    return found


def bar_lines(x):
    return [" ".join(x.texts_of(n)) for n in x.all(prefix="bar.line:")]


def bar_actions(x, text):
    """The one bar with ">text": the texts of its lines."""
    x.key("cmd+k")
    x.bar_field()
    x.key("cmd+a")
    x.type(">" + text)
    time.sleep(0.7)
    return bar_lines(x)


# ---------------------------------------------------------------- ghost files and notices
def wait_ghosts(x, timeout=10):
    try:
        x.get(ident="ghost.go", timeout=timeout)
    except AssertionError as e:
        raise AssertionError(f"{e}; on screen: {x.screen()[:150]}")
    time.sleep(0.7)


def ghost_names(x, side="left"):
    pre = f"{side}:ghost:"
    return sorted({n.ident[len(pre):] for s in ("left", "right") for n in x.all(prefix=f"{s}:ghost:")
                   if n.ident.startswith(pre)})


def all_ghosts(x):
    return sorted({n.ident.split(":", 2)[2] for s in ("left", "right") for n in x.all(prefix=f"{s}:ghost:")})


def no_ghosts(x, seconds=1.0):
    end = time.time() + seconds
    while time.time() < end:
        assert not x.all(ident="ghost.go"), f"ghost files are shown: {all_ghosts(x)}"
        time.sleep(0.2)


def says_all(x, *texts, timeout=8):
    for t in texts:
        x.says(t, timeout)


def notice(x, text, timeout=10, key=None):
    return ui3.wait_notice(x, text=text, key=key, timeout=timeout)


def tree(folder):
    """{relative path: content or 'dir'} of a folder."""
    out = {}
    for base, dirs, names in os.walk(folder):
        for n in dirs + names:
            if n == ".DS_Store":
                continue
            p = os.path.join(base, n)
            rel = os.path.relpath(p, folder)
            if os.path.isdir(p):
                out[rel] = "dir"
            else:
                with open(p, "rb") as fh:
                    out[rel] = fh.read()
    return out


def keep(context, *rels):
    x = context.ui
    context.kept = {r: tree(x.path(r)) for r in rels or (FOLDER,)}


def nothing_changed(context, seconds=0.7):
    time.sleep(seconds)
    for r, was in context.kept.items():
        now = tree(context.ui.path(r))
        assert now == was, f"{r} changed: {sorted(set(now) ^ set(was)) or [k for k in now if now[k] != was[k]]}"


def fresh_gone(context, timeout=8):
    eventually(lambda: not P.fresh_left(context.w), f"the fresh folder is gone ({P.fresh_left(context.w)})", timeout)


def fresh_files(context):
    return [f for f in P.fresh_left(context.w) if "/" in f]


# ---------------------------------------------------------------- columns, previews, sources
def column_ident(pid, name="col"):
    return f"plugin:{pid}.{name}"


def switch_column(x, title, ident, side="left"):
    x.pick(x.get(ident=f"{side}:column:name"), text=title, fx=0.5)
    x.get(ident=f"{side}:column:{ident}", timeout=8)


def cell(x, name, ident, side="left"):
    node = x.row(side, name)
    hits = [n for n in macax.nodes(node.el) if n.ident == ident]
    return " ".join(t for n in hits for t in x.texts_of(n)).strip()


def visible_rows(x, side="left"):
    """(all visible, only fully visible) names of the rows inside the frame of the list."""
    lx, ly, lw, lh = x.frame(f"{side}:list")
    pre = f"{side}:row:"
    some, full = set(), set()
    for n in macax.nodes(x.get(ident=f"{side}:list").el):
        if n.ident.startswith(pre):
            fx, fy, w, h = macax.frame(n.el)
            if fy < ly + lh and fy + h > ly:
                some.add(n.ident[len(pre):])
                if fy >= ly and fy + h <= ly + lh:
                    full.add(n.ident[len(pre):])
    return some, full


def source_ident(pid, name="list"):
    return f"sidebar:plugin:{pid}.{name}"


def source_items(x, pid, name="list"):
    pre = source_ident(pid, name) + ":"
    out = {}
    for n in x.all(prefix=pre):
        tail = n.ident[len(pre):]
        if tail.isdigit():
            out[int(tail)] = (" ".join(x.texts_of(n)), n)
    return [out[k] for k in sorted(out)]


def source_title(x, pid, name="list"):
    return x.get(ident=source_ident(pid, name) + ":title", timeout=8)


def unfold(x, pid, name="list"):
    x.click(source_title(x, pid, name), fx=0.3)
    time.sleep(0.4)


# ---------------------------------------------------------------- test files
def pdf(path, widths):
    """A small valid PDF; page n has the width widths[n] points."""
    objs = ["<< /Type /Catalog /Pages 2 0 R >>",
            "<< /Type /Pages /Count %d /Kids [%s] >>" % (len(widths), " ".join(f"{3 + i} 0 R" for i in range(len(widths))))]
    for w in widths:
        objs.append(f"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {w} 200] >>")
    out, offsets = b"%PDF-1.4\n", []
    for i, body in enumerate(objs, 1):
        offsets.append(len(out))
        out += f"{i} 0 obj\n{body}\nendobj\n".encode()
    xref = len(out)
    out += f"xref\n0 {len(objs) + 1}\n0000000000 65535 f \n".encode()
    out += b"".join(f"{o:010d} 00000 n \n".encode() for o in offsets)
    out += f"trailer\n<< /Size {len(objs) + 1} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n".encode()
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(out)


def pdf_widths(path):
    """The page widths of a PDF, read with Quartz."""
    import Quartz
    from CoreFoundation import CFURLCreateFromFileSystemRepresentation
    b = str(path).encode()
    doc = Quartz.CGPDFDocumentCreateWithURL(CFURLCreateFromFileSystemRepresentation(None, b, len(b), False))
    assert doc is not None, f"not a PDF: {path}"
    out = []
    for i in range(1, Quartz.CGPDFDocumentGetNumberOfPages(doc) + 1):
        box = Quartz.CGPDFPageGetBoxRect(Quartz.CGPDFDocumentGetPage(doc, i), Quartz.kCGPDFMediaBox)
        out.append(int(round(box.size.width)))
    return out
