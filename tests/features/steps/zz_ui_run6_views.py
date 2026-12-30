"""App steps of run 6: US-49 (columns, previews, sources), US-50 AC8 and AC18, US-51 and US-53, and the
accessibility checks of the new views (features/corner_run6_a11y.feature)."""
import json
import os
import shutil
import subprocess
import sys
import time

import macax
import macax_b
import plugins as P
import ui3
import ui4_a as a
import ui6 as U
from ui import T, eventually
from uisteps import app_step, run6_step

NAME = U.name_of("madeup")
COL = U.column_ident("madeup")


# ---------------------------------------------------------------- columns
def column_plugin(context, files, value="text", values=None, args=(), types=("md",), title="Made up column",
                  switch=True):
    """An approved column plugin. `values`: {file name: value}, answered for these files."""
    x = context.ui
    full = U.files(context, *files)
    answers = None
    if values is not None:
        answers = {"werf.column.col": {"values": [{"path": p, "value": values.get(os.path.basename(p))}
                                                  for p in full]}}
    U.install(context, "madeup", answers=answers, args=list(args),
              kinds=[P.column("col", title, types=types, value=value)])
    U.open_app(context)
    U.approve(context, "madeup")
    context.pid = "madeup"
    if switch:
        U.switch_column(x, title, COL)
    return x


def asked(context):
    """Paths of each column call, as the plugin noted them."""
    path = P.data_dir(context.w, "madeup") / "calls.jsonl"
    if not path.exists():
        return []
    return [[U.real(p) for p in json.loads(l)["paths"]] for l in path.read_text().splitlines() if l.strip()]


def wait_cell(x, name, want, ident=COL, timeout=8):
    eventually(lambda: want in U.cell(x, name, ident), f"the cell of {name} holds {want!r} "
               f"(holds {U.cell(x, name, ident)!r})", timeout)


@app_step("an approved column plugin for `md`")
def c1g(context):
    column_plugin(context, ["one.md", "two.md"], values={"one.md": "alpha", "two.md": "beta"}, switch=False)


@app_step("the user switches its column on in the list of details")
def c1w(context):
    U.switch_column(context.ui, "Made up column", COL)


@app_step("the column shows its title and a value for each row in view")
def c1t(context):
    x = context.ui
    header = x.get(ident="left:column:" + COL)
    assert any("Made up column" in t for t in x.texts_of(header)), x.texts_of(header)
    wait_cell(x, "one.md", "alpha")
    wait_cell(x, "two.md", "beta")


@app_step("a folder of 1,000 Markdown files with 30 rows in view and the column on")
def c2g(context):
    x = context.ui
    x.mkdir("home/many", "home/w")
    U.install(context, "madeup", args=["--log-calls"], kinds=[P.column("col", "Made up column", types=("md",))])
    U.open_app(context)
    U.approve(context, "madeup")
    # the column is kept per folder: switch it on while the folder is still empty, then fill it from outside view
    x.go("left", x.path("home/many"))
    U.switch_column(x, "Made up column", COL)
    x.go("left", x.path("home/w"))
    for i in range(1000):
        (x.path("home/many") / f"m{i:04d}.md").write_text("x")
    time.sleep(1.0)
    assert not asked(context), "asked before the folder was opened"


@app_step("the folder opens")
def c2w(context):
    x = context.ui
    x.go("left", x.path("home/many"))
    x.row("left", "m0000.md")
    time.sleep(2.0)


@app_step("the plugin is asked for those 30 items and no others, in one call of at most 200")
def c2t(context):
    x = context.ui
    got = eventually(lambda: asked(context), "a call is made", 8)
    time.sleep(1.0)
    got = asked(context)
    some, full = U.visible_rows(x)
    names = [os.path.basename(p) for p in got[0]]
    assert len(got) == 1 and len(names) <= 200, [len(c) for c in got]
    assert full <= set(names), f"rows in view not asked: {sorted(full - set(names))}"
    assert len(set(names) - some) <= 1, f"asked beyond the view: {sorted(set(names) - some)}"


@app_step("the values of the rows in view have come")
def c3g(context):
    x = column_plugin(context, [f"m{i:03d}.md" for i in range(120)], args=["--log-calls"])
    eventually(lambda: asked(context), "the first call", 10)
    time.sleep(1.5)


def scroll_list(x, lines, steps, pause=0.02):
    """The wheel over a row in view: the frame of the list may be as high as all of its items."""
    rows = x.rows("left")
    x.front()
    macax_b.scroll(x.point(x.row("left", rows[min(8, len(rows) - 1)]), fx=0.3), lines, steps, pause)
    time.sleep(1.0)   # also: the scrollGap line is written when a scroll ends


@app_step("the user scrolls down and back up")
def c3w(context):
    x = context.ui
    scroll_list(x, -10, 20)
    assert "m000.md" not in x.rows("left")[:1], f"the list did not scroll: {x.rows('left')[:3]}"
    scroll_list(x, 10, 30)
    x.row("left", "m000.md")
    context.before_change = [p for call in asked(context) for p in call]
    U.files(context, "m001.md", text="now this file is much longer than it was before\n")
    time.sleep(3.0)


@app_step("the rows already asked are not asked again; only a file whose size or date changed is asked again")
def c3t(context):
    before = context.before_change
    assert len(before) == len(set(before)), "a row was asked twice while scrolling"
    after = [p for call in asked(context) for p in call][len(before):]
    changed = U.paths(context.ui, "m001.md")[0]
    assert after == [changed], f"asked again after the change: {[os.path.basename(p) for p in after]}"


@app_step("a column of dates, and some rows without a value")
def c4g(context):
    column_plugin(context, ["a.md", "b.md", "c.md", "d.md"], value="date",
                  values={"a.md": "2026-05-01T00:00:00Z", "c.md": "2025-01-01T00:00:00Z"})
    wait_cell(context.ui, "a.md", "2026")


@app_step("the user clicks its header")
def c4w(context):
    x = context.ui
    x.click(x.get(ident="left:column:" + COL))


@app_step("the rows are sorted by date, and the empty ones stand last")
def c4t(context):
    x = context.ui
    x.wait_rows("left", lambda r: r[:2] == ["c.md", "a.md"] and sorted(r[2:]) == ["b.md", "d.md"], "sorted up")
    x.click(x.get(ident="left:column:" + COL))
    x.wait_rows("left", lambda r: r[:2] == ["a.md", "c.md"] and sorted(r[2:]) == ["b.md", "d.md"],
                "sorted down, the empty ones still last")


@app_step("a column plugin that answers after 3 seconds")
def c5g(context):
    x = context.ui
    x.mkdir("home/other")
    column_plugin(context, [f"m{i:02d}.md" for i in range(60)], args=["--slow", "3", "--log-calls"], switch=False)


@app_step("the folder opens and the user scrolls")
def c5w(context):
    x = context.ui
    U.switch_column(x, "Made up column", COL)
    waiting = (T("plug.cell.waiting"), T("plug.cell.waiting.aria", name=NAME))
    seen_cells, end = [], time.time() + 3
    while time.time() < end and not x.seen("pluginFault"):
        seen_cells.append((U.cell(x, "m00.md", COL), x.pane("left").get("marks", [{}])[0].get("plugin")))
        time.sleep(0.2)
    U.fault(x, "pluginTime", 8)
    assert any(w in c for c, _ in seen_cells for w in waiting), f"no waiting sign; (cell, state) seen: {seen_cells}"
    context.calls = len(asked(context))
    scroll_list(x, -10, 5)
    scroll_list(x, 10, 10)


@app_step('the cells show "…" and then stay empty, it counts as a fault, no new call is made in that folder, and opening the folder again asks again')
def c5t(context):
    x = context.ui
    x.says(T("plug.column.slow", name=NAME), 8)
    wait_cell(x, "m00.md", "")
    assert U.cell(x, "m00.md", COL) == "", U.cell(x, "m00.md", COL)
    assert len(asked(context)) == context.calls, "a new call in the same folder"
    x.go("left", x.path("home/other"))
    x.go("left", x.path("home/w"))
    eventually(lambda: len(asked(context)) > context.calls, "asked again after the folder is opened again", 10)


@app_step("the column is on, and a file is selected")
def c6g(context):
    x = column_plugin(context, ["one.md"], values={"one.md": "alpha"})
    wait_cell(x, "one.md", "alpha")
    x.select("left", "one.md")


@app_step("the user opens the Info tab")
def c6w(context):
    context.ui.key("cmd+i")
    context.ui.get(ident="info.value:size", timeout=8)


@app_step("the value stands there under the title of the column")
def c6t(context):
    x = context.ui

    def check():
        nodes = x.all(ident="info") or x.all(prefix="info")
        text = [t for n in nodes for t in x.texts_of(n)]
        return "alpha" in " | ".join(text) and "Made up column" in " | ".join(text)
    eventually(check, "the title and the value stand in Info", 8)


@app_step("a column plugin is approved and on, and its column is not switched on in this pane")
def c7g(context):
    context.ui.mkdir("home/w/sub", "home/other")
    column_plugin(context, ["one.md"], switch=False)


@app_step("the user browses for a minute")
def c7w(context):
    """A short browse stands for the minute: the plugin has no timer to wait for."""
    x = context.ui
    for folder in ("home/w/sub", "home/other", "home/w"):
        x.go("left", x.path(folder))
    x.select("left", "one.md")
    time.sleep(3.0)


@app_step("no process of it starts")
def c7t(context):
    assert not U.started(context.ui), context.ui.seen("pluginStarted")
    U.no_process(context)


@app_step("a column of yes and no")
def c8g(context):
    column_plugin(context, ["a.md", "b.md", "c.md", "d.md"], value="bool",
                  values={"a.md": True, "b.md": False, "c.md": True, "d.md": False})
    wait_cell(context.ui, "a.md", T("plug.cell.yes"))
    wait_cell(context.ui, "b.md", T("plug.cell.no"))


@app_step("the user arranges the list by that column")
def c8w(context):
    x = context.ui
    x.click(x.get(ident="left:column:" + COL))


@app_step("the items stand in two groups")
def c8t(context):
    context.ui.wait_rows("left", lambda r: sorted(r[:2]) == ["b.md", "d.md"] and sorted(r[2:]) == ["a.md", "c.md"],
                         "all of no, then all of yes")


# ---------------------------------------------------------------- previews
def open_preview(context):
    a.open_area(context.ui)


def drawn(x, text, timeout=10):
    eventually(lambda: text in str(a.pv(x).get("text") or "") or x.all(text=text),
               f"the preview draws {text!r} (state {a.pv(x)})", timeout)


@app_step("an approved preview plugin for `xyz`, which answers with Markdown, a table or a PNG picture")
def v9g(context):
    x = context.ui
    U.files(context, "md.xyz", "table.xyz", "png.xyz", "other.txt")
    U.install(context, "madeup", answers={"werf.preview.look": {"shows": "markdown", "text": "# Head made up"}},
              kinds=[P.preview("look", types=("xyz",))])
    U.open_app(context)
    U.approve(context, "madeup")
    open_preview(context)


def shown_by_plugin(x):
    by = x.get(ident="lower:right:preview.by", timeout=10)
    text = " ".join(x.texts_of(by))
    assert T("plug.preview.by", name=NAME) in text, text


@app_step("the user selects an `xyz` file with the preview on")
def v9w(context):
    x = context.ui
    x.click_row("left", "md.xyz")
    a.wait_pv(x, "md.xyz")
    drawn(x, "Head made up")
    shown_by_plugin(x)
    U.set_answers(context, "madeup", {"werf.preview.look": {"shows": "table", "columns": ["Colname"],
                                                            "rows": [["Cellvalue"]]}})
    x.click_row("left", "table.xyz")
    a.wait_pv(x, "table.xyz")
    drawn(x, "Cellvalue")
    shown_by_plugin(x)
    import base64
    U.set_answers(context, "madeup", {"werf.preview.look": {"shows": "png",
                                                            "data": base64.b64encode(a.png(40, 30)).decode()}})
    x.click_row("left", "png.xyz")
    a.wait_pv(x, "png.xyz")


@app_step("the preview shows it drawn by Werf, with a line that names the plugin")
def v9t(context):
    x = context.ui
    eventually(lambda: a.pv(x).get("shows") == "picture", f"a picture is shown: {a.pv(x)}", 10)
    shown_by_plugin(x)
    assert not [v for v in x.seen("previewed") if v.get("by") == "quickLook"], x.seen("previewed")


@app_step("a preview plugin answers with Markdown that holds HTML and a picture from a server on this Mac")
def v10g(context):
    x = context.ui
    url = a.counting_server(context)
    U.files(context, "page.xyz")
    md = f"<b>boldhtml</b>\n\n![pic]({url}/pic.png)\n\n<img src=\"{url}/two.png\">\n\nplain end"
    U.install(context, "madeup", answers={"werf.preview.look": {"shows": "markdown", "text": md}},
              kinds=[P.preview("look", types=("xyz",))])
    U.open_app(context)
    U.approve(context, "madeup")
    open_preview(context)


@app_step("the preview shows it")
def v10w(context):
    x = context.ui
    x.click_row("left", "page.xyz")
    a.wait_pv(x, "page.xyz")
    drawn(x, "plain end")
    time.sleep(2.0)


@app_step("the HTML stands as text, and the server counts 0 requests")
def v10t(context):
    drawn(context.ui, "<b>boldhtml</b>", 3)
    assert not context.hits, f"the server was asked {len(context.hits)} times"


@app_step("a preview plugin that names `md` and `pdf`")
def v11g(context):
    x = context.ui
    x.write("home/w/note.md", "# Own heading\n")
    U.pdf(x.path("home/w/doc.pdf"), [200])
    U.install(context, "madeup", answers={"werf.preview.look": {"shows": "text", "text": "from the plugin"}},
              kinds=[P.preview("look", types=("md", "pdf"))])
    U.open_app(context)
    U.approve(context, "madeup")
    open_preview(context)


@app_step("the user previews a Markdown file and a PDF")
def v11w(context):
    x = context.ui
    x.click_row("left", "note.md")
    a.wait_pv(x, "note.md")
    drawn(x, "Own heading")
    time.sleep(1.0)
    context.md = (x.all(ident="lower:right:preview.by"), U.calls(x, "madeup"))
    x.click_row("left", "doc.pdf")
    a.wait_pv(x, "doc.pdf")


@app_step("the Markdown file is drawn by Werf itself, and the PDF by the plugin, not by Quick Look")
def v11t(context):
    x = context.ui
    assert context.md == ([], []), f"the plugin was used for Markdown: {context.md}"
    drawn(x, "from the plugin")
    shown_by_plugin(x)
    assert not [v for v in x.seen("previewed") if v.get("by") == "quickLook"], x.seen("previewed")


# ---------------------------------------------------------------- sources
def source_answer(items):
    return {"werf.source.list": {"items": items}}


def source_plugin(context, items=None, title="Made up section", pid="madeup", **kw):
    x = context.ui
    x.write("home/w/a.txt", "a")
    x.write("home/src/inside/b.txt", "b")
    if items is None:
        items = [{"path": U.real(x.path("home/src/inside")), "title": "Item folder"},
                 {"path": U.real(x.path("home/w/a.txt")), "title": "Item file"}]
    U.install(context, pid, answers=source_answer(items), kinds=[P.source("list", title)], **kw)
    U.open_app(context)
    U.approve(context, pid)
    context.pid = pid
    U.source_title(x, pid)
    return x


@app_step("an approved source plugin is on")
def s12g(context):
    source_plugin(context)


@app_step("the sidebar shows")
def s12w(context):
    context.ui.get(ident="sidebar")
    time.sleep(2.0)


@app_step("its section stands with its own title, folded, and the plugin is not asked")
def s12t(context):
    x = context.ui
    assert any("Made up section" in t for t in x.texts_of(U.source_title(x, "madeup")))
    assert not U.source_items(x, "madeup"), "the section is open"
    assert not U.calls(x) and not U.started(x), (x.seen("pluginCall"), x.seen("pluginStarted"))


@app_step("the section is folded")
def s13g(context):
    source_plugin(context)
    assert not U.source_items(context.ui, "madeup")


@app_step("the user unfolds it")
def s13w(context):
    U.unfold(context.ui, "madeup")


@app_step("the plugin is asked once, and its items show; a click on a folder opens it in the active pane")
def s13t(context):
    x = context.ui
    eventually(lambda: len(U.source_items(x, "madeup")) == 2, "two items", 10)
    assert len(U.calls(x, "madeup")) == 1, U.calls(x)
    node = [n for t, n in U.source_items(x, "madeup") if "Item folder" in t or "inside" in t][0]
    x.click(node, fx=0.3)
    x.wait_folder("left", x.path("home/src/inside"))
    assert len(U.calls(x, "madeup")) == 1, U.calls(x)


@app_step("a source answers with a path that does not exist and a path inside Werf's state folder")
def s14g(context):
    x = context.ui
    x.write("state/secret.txt", "x")
    items = [{"path": U.real(x.path("home")) + "/not-there.txt", "title": "Gone item"},
             {"path": U.real(x.path("state/secret.txt")), "title": "State item"},
             {"path": U.real(x.path("home")), "title": "Good item"}]
    source_plugin(context, items)


@app_step("the section shows its items")
def s14w(context):
    x = context.ui
    U.unfold(x, "madeup")
    eventually(lambda: U.source_items(x, "madeup"), "items show", 10)


@app_step("neither of the two is shown")
def s14t(context):
    x = context.ui
    time.sleep(1.0)
    texts = [t for t, _ in U.source_items(x, "madeup")]
    assert len(texts) == 1 and "Good item" in texts[0], texts
    assert not x.all(text="Gone item") and not x.all(text="State item")


@app_step("the section was unfolded when Werf quit")
def s15g(context):
    x = source_plugin(context)
    U.unfold(x, "madeup")
    eventually(lambda: U.source_items(x, "madeup"), "items show", 10)
    x.quit()


@run6_step("Werf starts again")
def s15w(context):
    x = context.ui
    context.calls_before = len(x.seen("pluginCall"))
    context.starts_before = len(x.seen("pluginStarted"))
    x.start()
    time.sleep(2.0)


@app_step("the section is folded, and the plugin is not asked")
def s15t(context):
    x = context.ui
    U.source_title(x, "madeup")
    assert not U.source_items(x, "madeup"), "the section is open"
    assert len(x.seen("pluginCall")) == context.calls_before and len(x.seen("pluginStarted")) == context.starts_before


@app_step("a source section")
def s16g(context):
    source_plugin(context)


@app_step("the user hides it with a right-click on the sidebar")
def s16w(context):
    x = context.ui
    x.pick(U.source_title(x, "madeup"), command="cmd.hideSection", fx=0.3)


@app_step("it is hidden like any other section, and the plugin is not asked")
def s16t(context):
    x = context.ui
    x.gone(ident=U.source_ident("madeup") + ":title", timeout=8)
    x.says(T("side.sectionHidden", section="Made up section").split(".")[0], 8)
    time.sleep(1.0)
    assert not U.calls(x) and not U.started(x)


# ---------------------------------------------------------------- US-50
@app_step("the test build acts as if this Mac has no sandbox")
def b8g(context):
    x = context.ui
    U.files(context, "a.txt")
    U.install(context, "boxed", level="contained")
    U.install(context, "opener", level="open")
    U.open_app(context)
    U.approve(context, "boxed", "opener")
    x.quit()
    x.settings(sandbox=False)


@app_step("Werf starts")
def b8w(context):
    context.starts_before = len(context.ui.seen("pluginStarted"))
    context.ui.start()


@app_step("no plugin starts, contained or open, and the Plugins tab says why with each of them")
def b8t(context):
    x = context.ui
    U.notice(x, T("plug.noSandbox"), key="common.close")
    assert not U.offered(x, ["a.txt"], "boxed") and not U.offered(x, ["a.txt"], "opener"), "an action is offered"
    U.open_tab(x)
    for pid in ("boxed", "opener"):
        U.wait_row(x, pid, T("plug.state.noSandbox"))
    assert len(x.seen("pluginStarted")) == context.starts_before, x.seen("pluginStarted")
    U.no_process(context)


@app_step('an open plugin that answers "cannot" because macOS protects a folder behind Full Disk Access')
def b18g(context):
    U.files(context, "a.txt")
    U.install(context, "madeup", level="open",
              answers={"werf.action.go": {"answer": "cannot", "reason": "Mail is closed", "access": "fullDisk"}})
    U.open_app(context)
    U.approve(context, "madeup")
    context.pid = "madeup"
    context.act = lambda: (U.keep(context), U.run_action(context, "madeup", ("a.txt",)))


@app_step("a notice names the plugin, the program to switch on and Full Disk Access; its button opens System Settings at that place; nothing is switched on, and it does not count as a fault")
def b18t(context):
    x = context.ui
    program = P.python_runtime()["program"]
    n, e = U.notice(x, T("plug.access.fullDisk"), key="plug.access.open")
    text = " ".join(e["texts"])
    assert NAME in text and program in text, f"no name or program {program}: {text}"
    ui3.answer_notice(x, "plug.access.open")

    def opened():
        lines = x.seen("systemSetting") + x.seen("openedUrl")
        return any("fullDisk" in str(v.get("which")) or "Privacy_AllFiles" in str(v.get("url")) for v in lines)
    eventually(opened, "System Settings is asked for", 8)
    assert not x.seen("pluginFault") and U.plugin(x, "madeup").get("faults") == 0


# ---------------------------------------------------------------- US-51
@app_step("a plugin that keeps running was used once")
def q3g(context):
    x = context.ui
    U.files(context, "a.txt")
    U.install(context, "madeup", answers={"werf.action.go": {"answer": "text", "text": "used"}})
    U.open_app(context)
    U.approve(context, "madeup")
    x.settings(pluginTimes={"idle": 3})
    U.run_action(context, "madeup", ("a.txt",))
    x.says("used", 10)
    context.process = U.started(x, "madeup")[-1]["pid"]


@app_step("30 seconds pass without a call")
def q3w(context):
    """`idle` of pluginTimes stands for the 30 seconds."""
    x = context.ui
    time.sleep(1.0)
    os.killpg(context.process, 0)  # it keeps running until the idle time
    eventually(lambda: U.seen(x, "pluginEnded", plugin="madeup", why="idle"), "it ends when idle", 8)


@app_step("its process ends")
def q3t(context):
    U.gone_group(context.process)
    U.no_process(context)


FIVE = ("p1", "p2", "p3", "p4", "p5")


@app_step("5 plugins are installed, on and off, and none works")
def q4g(context):
    x = context.ui
    U.files(context, "a.txt")
    for pid in FIVE:
        U.install(context, pid, kinds=[P.action("go", f"Action {pid}"), P.column("col", f"Column {pid}"),
                                       P.source("list", f"Section {pid}")])
    U.open_app(context)
    U.approve(context, "p1", "p2", "p3", close=False)
    for pid in ("p3",):
        x.click(U.switch(x, pid))
        U.wait_plugin(x, pid, "off")
    U.close_settings(x)


@app_step("the test asks for the state")
def q4w(context):
    time.sleep(2.0)
    context.plugins = U.state(context.ui)


@app_step("Werf holds no timer and no file watch for plugins")
def q4t(context):
    st = context.plugins
    assert st.get("timers") == 0 and st.get("watches") == 0, st
    assert len(st.get("list", [])) == 5 and not any(p.get("running") for p in st["list"]), st
    U.no_process(context)


@app_step("a column plugin that never answers, in a folder of 10,000 items")
def q5g(context):
    x = context.ui
    x.mkdir("home/w", "home/many")
    for i in range(10000):
        (x.path("home/many") / f"m{i:05d}.md").write_text("x")
    U.install(context, "madeup", args=["--hang"], kinds=[P.column("col", "Made up column", types=("md",))])
    U.open_app(context)
    U.approve(context, "madeup")
    x.go("left", x.path("home/many"))
    x.row("left", "m00000.md", 20)
    U.switch_column(x, "Made up column", COL)


@app_step("the user scrolls and clicks for a minute")
def q5w(context):
    """About ten seconds stand for the minute; the call hangs over its limit of 2 s within them."""
    x = context.ui
    n_time = len(x.seen("time"))
    end = time.time() + 10
    while time.time() < end:
        scroll_list(x, -8, 30, 0.016)
        some, full = U.visible_rows(x)
        x.click_row("left", sorted(full)[1])
        time.sleep(0.3)
    context.times = x.seen("time")[n_time:]
    context.rows_now = x.rows("left")[:3]
    U.fault(x, "pluginTime", 5)


@app_step("scrolling does not stop, and each click shows its selection within 200 ms")
def q5t(context):
    gaps = [l["ms"] for l in context.times if l.get("what") == "scrollGap"]
    clicks = [l["ms"] for l in context.times if l.get("what") == "selected"]
    assert context.rows_now and context.rows_now[0] != "m00000.md", f"the list did not scroll: {context.rows_now}"
    assert gaps and max(gaps) <= 200, \
        f"scroll gaps {gaps} ms; times written: {sorted({l.get('what') for l in context.times})}; rows {context.rows_now}"
    assert clicks and max(clicks) <= 200, f"click to selection {clicks} ms"


def connections(pid):
    p = subprocess.run(["lsof", "-a", "-p", str(pid), "-i", "-n", "-P"], capture_output=True, text=True)
    return [l for l in p.stdout.splitlines()[1:]]


@app_step("a connection monitor watches Werf and the programs it starts, and only contained plugins are on")
def q6g(context):
    x = context.ui
    U.files(context, "a.txt", "b.md", "c.xyz")
    U.install(context, "madeup", answers={"werf.action.go": {"answer": "text", "text": "used"},
                                          "werf.preview.look": {"shows": "text", "text": "previewed it"},
                                          "werf.source.list": {"items": [{"path": U.real(x.path("home")),
                                                                          "title": "Home item"}]}},
              kinds=[P.action("go", "Made up action"), P.column("col", "Made up column", types=("md",)),
                     P.preview("look", types=("xyz",)), P.source("list", "Made up section")])
    U.open_app(context)
    U.approve(context, "madeup")
    context.found = []


@app_step("the user uses an action, a column, a preview and a source for an hour")
def q6w(context):
    """Each part is used once; `lsof` looks at Werf and at each plugin process while it lives."""
    x = context.ui

    def look():
        for pid in [x.app.pid] + [s["pid"] for s in U.started(x)]:
            context.found += connections(pid)

    U.run_action(context, "madeup", ("a.txt",))
    x.says("used", 10)
    look()
    U.switch_column(x, "Made up column", COL)
    eventually(lambda: len(U.calls(x)) >= 2, "the column is asked", 10)
    look()
    a.open_area(x)
    x.click_row("left", "c.xyz")
    drawn(x, "previewed it")
    look()
    U.unfold(x, "madeup")
    eventually(lambda: U.source_items(x, "madeup"), "the source answers", 10)
    look()


@app_step("the monitor counts 0 connections")
def q6t(context):
    assert not context.found, context.found
    assert not context.ui.seen("connection"), context.ui.seen("connection")


@run6_step("VoiceOver is on")
def q7g(context):
    """The accessibility tree is what VoiceOver reads; VoiceOver itself is not switched on."""
    x = context.ui
    U.files(context, "a.md")
    U.install(context, "madeup", answers={"werf.column.col": {"values": [{"path": U.paths(x, "a.md")[0],
                                                                          "value": "alpha"}]},
                                          "werf.action.go": {"answer": "nonsense"},
                                          "werf.source.list": {"items": []}},
              kinds=[P.action("go", "Made up action"), P.column("col", "Made up column", types=("md",), value="text"),
                     P.source("list", "Made up section")])
    U.install(context, "other")
    U.open_app(context)


def no_unlabelled(x, where):
    bad = x.app.unlabelled_controls()
    assert not bad, f"controls without a name in {where}: {bad}"


@app_step("the user goes through the Plugins tab, the approval screen, a notice of a fault, a column and a section of a plugin")
def q7w(context):
    x = context.ui
    U.open_tab(x)
    context.row = U.row_text(x, "madeup")
    no_unlabelled(x, "the Plugins tab")
    U.open_approval(x, "madeup")
    no_unlabelled(x, "the approval screen")
    x.click(x.get(ident="plug.ok.go"))
    U.wait_plugin(x, "madeup", "on")
    context.row_on = U.row_text(x, "madeup")
    no_unlabelled(x, "the Plugins tab with a plugin on")
    U.close_settings(x)
    U.switch_column(x, "Made up column", COL)
    wait_cell(x, "a.md", "alpha")
    no_unlabelled(x, "the column")
    U.unfold(x, "madeup")
    x.says(T("plug.source.empty"), 10)
    no_unlabelled(x, "the section")
    for i in range(1, 4):
        U.run_action(context, "madeup", ("a.md",))
        eventually(lambda: len(x.seen("pluginFault")) >= i, f"fault {i}", 10)
    U.notice(x, NAME, key="plug.suspended.on")
    no_unlabelled(x, "the notice")


@app_step("every control has a name that says what it does, and the state of each plugin is read")
def q7t(context):
    assert T("plug.state.waiting") in context.row, context.row
    assert T("plug.state.on") in context.row_on, context.row_on


# ---------------------------------------------------------------- US-53
def qmd(context, stand_in=None, approve=True):
    """qmd Search put in place by its install step. `stand_in`: the body of the stand-in for qmd, or None:
    qmd is not installed."""
    x = context.ui
    x.mkdir("home/w")
    if stand_in is not None:
        prog = x.path("qmd-standin")
        prog.write_text(f"#!{os.path.realpath(sys.executable)}\nimport time, sys\n{stand_in}\n")
        os.chmod(prog, 0o755)
        x.settings(programs={"terminals": ["Terminal"], "claude": None, "qmd": str(prog)})
    context.qmd = P.install_own(context, "qmd")
    U.open_app(context)
    pid, manifest = context.qmd
    context.pid = pid
    context.source = [k["name"] for k in manifest["kinds"] if k["kind"] == "source"][0]
    if approve:
        U.approve(context, pid)
    return x


def qmd_search(context, words="boat"):
    x = context.ui
    U.unfold(x, context.pid, context.source)
    field = x.get(ident=U.source_ident(context.pid, context.source) + ":field", timeout=8)
    x.click(field)
    x.type(words)
    x.key("return")


@app_step("the user has put qmd Search in the plugins folder with its install step")
def m1g(context):
    qmd(context, approve=False)


@app_step("the user approves it")
def m1w(context):
    x = context.ui
    U.open_approval(x, context.pid)
    context.sheet = U.approval_text(x)
    x.click(x.get(ident="plug.ok.go"))
    U.wait_plugin(x, context.pid, "on")


@app_step("the approval screen shows the text of the open level, with the folders that it writes in")
def m1t(context):
    sheet = context.sheet
    assert T("plug.ok.open") in sheet, sheet
    writes = context.qmd[1].get("writes") or []
    if not writes:
        assert T("plug.ok.writesNone") in sheet, sheet
    for folder in writes:
        assert folder in sheet, f"{folder} is not listed: {sheet}"


@app_step("qmd is not installed")
def m4g(context):
    qmd(context)


@app_step("the user searches")
def m_search(context):
    context.t0 = time.time()
    qmd_search(context)


@app_step("the section says that qmd is not installed, it does not count as a fault, and the rest of Werf works")
def m4t(context):
    x = context.ui
    x.says(T("qmd.missing"), 12)
    assert not x.seen("pluginFault") and U.plugin(x, context.pid).get("faults") == 0
    x.write("home/w/z.txt", "z")
    x.row("left", "z.txt")
    x.select("left", "z.txt")


@app_step("the stand-in takes 12 seconds")
def m5g(context):
    qmd(context, stand_in="time.sleep(12)")


@app_step("after 10 seconds Werf ends it and says that it gave no answer in time, it counts as a fault, and the section stays empty")
def m5t(context):
    x = context.ui
    U.fault(x, "pluginTime", 15)
    took = time.time() - context.t0
    assert 9 <= took <= 14, f"ended after {took:.1f} s"
    x.says(T("plug.fault.time", n=10), 8)
    eventually(lambda: U.plugin(x, context.pid).get("faults") == 1, "one fault")
    assert not U.source_items(x, context.pid, context.source), "the section holds items"


@app_step("qmd Search is on")
def m6g(context):
    x = qmd(context)
    x.quit()


@app_step("Werf starts, and the user works for a minute without unfolding its section")
def m6w(context):
    """A few seconds of work stand for the minute."""
    x = context.ui
    x.mkdir("home/w/sub")
    x.start()
    x.go("left", x.path("home/w/sub"))
    x.go("left", x.path("home/w"))
    U.source_title(x, context.pid, context.source)
    time.sleep(4.0)


@app_step("the plugin is never started")
def m6t(context):
    assert not U.started(context.ui), context.ui.seen("pluginStarted")


# ---------------------------------------------------------------- accessibility of the new views
@app_step("a waiting plugin that asks for contents, with a long text of its own")
def y1(context):
    U.files(context, "a.txt")
    U.install(context, "madeup", contents=True, manifest_more={"about": "Word " * 50})
    U.open_app(context)


@app_step("the user looks at the Plugins tab")
def y2(context):
    U.open_tab(context.ui)


@app_step("the user looks at the approval screen")
def y3(context):
    U.open_approval(context.ui, "madeup")


@app_step("every control of this view has a name")
def y4(context):
    no_unlabelled(context.ui, "this view")
