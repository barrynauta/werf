"""App steps of run 6: US-46 (install and say yes) and US-47 (switch off, faults).
A text that stands in several stories does what the Given of its scenario left in context."""
import json
import os
import re
import time

import macax
import plugins as P
import ui3
import ui6 as U
from ui import T, eventually
from uisteps import app_step

OPEN_ADDS = T("plug.adds", kinds="").strip()


def level_texts(x, level):
    return T("plug.level.open") if level == "open" else T("plug.level.contained")


def one(context, pid="madeup", file="a.txt", **kw):
    """An installed made-up plugin, Werf open on a folder with one file."""
    U.install(context, pid, **kw)
    U.files(context, file)
    U.open_app(context)
    return context.ui


def approved(context, pid="madeup", file="a.txt", **kw):
    x = one(context, pid, file, **kw)
    U.approve(context, pid)
    context.pid = pid
    context.sel = (file,)
    return x


def text_answer(text="made up"):
    return {"werf.action.go": {"answer": "text", "text": text}}


def said(context, pid="madeup", text="made up"):
    context.ui.says(T("plug.says", name=U.name_of(pid), text=text), 10)


# ---------------------------------------------------------------- US-46
@app_step("a folder with a valid `plugin.json` is put in the plugins folder while Werf runs")
def p46_1(context):
    x = context.ui
    U.files(context, "a.txt")
    U.open_app(context)
    U.install(context, "madeup", kinds=[P.action("go", "Made up action", answers=("text",)),
                                        P.column("col", "Made up column"), P.source("list", "Made up section")])


@app_step("the user opens the Plugins tab of the settings")
def p46_2(context):
    U.open_tab(context.ui)


@app_step('the plugin is listed with its name, its version and "Waiting for your yes", and none of its actions, columns, previews or sections appear')
def p46_3(context):
    x = context.ui
    for text in (U.name_of("madeup"), T("plug.version", version="1.0.0"), T("plug.state.waiting")):
        U.wait_row(x, "madeup", text)
    U.close_settings(x)
    assert not U.offered(x, ["a.txt"]), "the action of a waiting plugin is offered"
    x.right_click(x.get(ident="left:column:name"))
    assert not x.all(text="Made up column", role="AXMenuItem"), "the column of a waiting plugin is offered"
    x.key("escape")
    assert not x.all(ident=U.source_ident("madeup") + ":title"), "the section of a waiting plugin is shown"
    assert not U.started(x), x.seen("pluginStarted")


@app_step("a contained plugin that reads names only is waiting")
def p46_4(context):
    one(context, contents=False)
    context.pid = "madeup"


@app_step("an open plugin whose manifest names one folder to write in is waiting")
def p46_5(context):
    x = context.ui
    x.mkdir("home/out")
    context.writes = U.real(x.path("home/out"))
    one(context, level="open", writes=[context.writes])
    context.pid = "madeup"


@app_step("a contained plugin that asks for contents is waiting")
def p46_6(context):
    one(context, contents=True)
    context.pid = "madeup"


@app_step("an open plugin, or a contained plugin that asks for contents, is waiting")
def p46_17(context):
    U.install(context, "opener", level="open")
    U.install(context, "reader", contents=True)
    U.files(context, "a.txt")
    U.open_app(context)
    context.pids = ["opener", "reader"]


@app_step("a manifest that names no level")
def p46_14(context):
    one(context)
    assert "level" not in json.loads((P.plugins_dir(context.w) / "madeup/plugin.json").read_text())
    context.pid = "madeup"


@app_step("the user clicks Approve")
def p46_click(context):
    """The Approve button of the row, which opens the approval screen; its text is what the Then reads."""
    x = context.ui
    pids = getattr(context, "pids", None) or [context.pid]
    context.sheets = {}
    for pid in pids:
        U.open_approval(x, pid)
        context.sheets[pid] = U.approval_text(x)
        if pid != pids[-1]:
            U.cancel_approval(x)


@app_step("the approval screen shows")
def p46_shows(context):
    p46_click(context)


@app_step('the approval screen names what it adds, its version and folder, "Sees names and places. Changes nothing itself. You decide on every change.", and its own text in quotes')
def p46_3t(context):
    sheet = context.sheets["madeup"]
    folder = str(P.plugins_dir(context.w) / "madeup")
    assert T("plug.ok.adds", kinds="").strip(" .") in sheet and "Made up" in sheet, sheet
    assert "1.0.0" in sheet and "state/plugins/madeup" in sheet, f"no version and folder {folder}: {sheet}"
    assert T("plug.ok.contained") in sheet, sheet
    assert T("plug.ok.its", about="The made-up plugin of the suite.") in sheet, sheet


@app_step('the approval screen says "Can read all your files and could send them away. It writes only in its own folder and in the folders listed here; every other change you decide on.", and lists that folder')
def p46_4t(context):
    sheet = context.sheets["madeup"]
    assert T("plug.ok.open") in sheet, sheet
    assert context.writes in sheet or context.writes.replace("/private", "", 1) in sheet, sheet


@app_step("the approval screen also says that it reads the contents of the items you give it, and which folder of its runtime")
def p46_5t(context):
    sheet = context.sheets["madeup"]
    # The plugin of the suite runs with a Python, and may read its folder too: the sheet says so (D43).
    assert T("plug.ok.contained") in sheet and T("plug.ok.contentsToo") in sheet, sheet
    assert T("plug.ok.contents") not in sheet, sheet
    folder = T("plug.ok.runtime").split("{folder}")[0].strip()
    assert folder in sheet and "/python/" in sheet.split(folder)[1].split("It cannot read")[0], sheet


@app_step("the approval screen says that it cannot read folders that macOS protects, such as those of Mail, Messages and Safari, unless the user gives it access in System Settings, and that Werf does not pass its own access on")
def p46_17t(context):
    for pid, sheet in context.sheets.items():
        assert T("plug.ok.protected") in sheet, f"{pid}: {sheet}"


@app_step("it shows the text of the contained level")
def p46_14t(context):
    sheet = context.sheets["madeup"]
    assert T("plug.ok.contained") in sheet and T("plug.ok.open") not in sheet, sheet


@app_step("the approval screen is open")
def p46_7g(context):
    x = one(context)
    context.pid = "madeup"
    U.open_approval(x, "madeup")


@app_step("a program sends the click on Approve")
def p46_6w(context):
    x = context.ui
    x.settings(realInput=False)
    x.click(x.get(ident="plug.ok.go"))


@app_step("it is refused with the reason, and the plugin stays waiting")
def p46_6t(context):
    x = context.ui
    x.says(T("plug.ok.notReal").split(":")[0], 8)
    U.wait_plugin(x, "madeup", "waiting")
    assert not U.started(x)


@app_step("the user clicks Cancel")
def p46_7w(context):
    U.cancel_approval(context.ui)


@app_step("the plugin stays waiting, and no process of it starts")
def p46_7t(context):
    x = context.ui
    time.sleep(1.0)
    U.wait_plugin(x, "madeup", "waiting")
    assert not U.started(x), x.seen("pluginStarted")
    U.no_process(context)


@app_step("the user approved an action plugin with a real click")
def p46_8g(context):
    approved(context, kinds=[P.action("go", "Made up action", types=("txt",), answers=("text",))])


@app_step("the user selects an item of a type that it names")
def p46_8w(context):
    context.ui.select("left", "a.txt")


@app_step("its action is in the right-click menu and in the one bar, and no process of it runs yet")
def p46_8t(context):
    x = context.ui
    assert U.offered(x, ["a.txt"]), "not in the right-click menu"
    lines = U.bar_actions(x, "Made up")
    assert any("Made up action" in l for l in lines), f"not in the one bar: {lines}"
    x.key("escape")
    time.sleep(0.5)
    assert not U.started(x), x.seen("pluginStarted")
    U.no_process(context)


@app_step("an approved plugin whose program changes by one byte")
def p46_9g(context):
    approved(context)
    with open(P.plugins_dir(context.w) / "madeup/main.py", "ab") as fh:
        fh.write(b"\n")


@app_step("the user picks its action")
def p_pick_its(context):
    U.keep(context)
    x = context.ui
    names = getattr(context, "sel", ("a.txt",))
    if len(names) == 1:
        U.run_action(context, context.pid, names)
    else:
        # every row of the folder is selected already
        node = x.row("left", names[0])
        fx, fy, w, h = x.frame(node)
        x.right_click(node, fx=min(60, w / 3) / w)
        item = x.get(ident=U.item_ident(context.pid), timeout=15)
        macax.AX.AXUIElementPerformAction(item.el, "AXPress")


@app_step("nothing starts, the plugin waits for a new yes, and Werf says that it has changed")
def p46_9t(context):
    x = context.ui
    x.says(T("plug.changed", name=U.name_of("madeup")), 10)
    eventually(lambda: U.plugin(x, "madeup")["state"] in ("changed", "waiting"), "it waits for a new yes")
    assert not U.started(x), x.seen("pluginStarted")
    U.nothing_changed(context)


@app_step("an approved plugin whose folder the user removes by hand")
def p46_11g(context):
    import shutil
    x = approved(context)
    home = P.plugins_dir(context.w) / "madeup"
    context.away = context.w.p("away-madeup")
    shutil.move(home, context.away)


@app_step("the Plugins tab opens again")
def p46_11w(context):
    U.reopen_tab(context.ui)


@app_step("the plugin and its yes are gone; when the folder comes back, it waits for a new yes")
def p46_11t(context):
    import shutil
    x = context.ui
    x.gone(ident="settings:plugin:madeup", timeout=8)
    eventually(lambda: U.plugin(x, "madeup") is None, "the plugin is not listed any more")
    shutil.move(context.away, P.plugins_dir(context.w) / "madeup")
    U.reopen_tab(x)
    U.wait_row(x, "madeup", T("plug.state.waiting"))
    U.wait_plugin(x, "madeup", "waiting")


@app_step("the Plugins tab is closed and Werf runs")
def p46_12g(context):
    U.files(context, "a.txt")
    U.open_app(context)


@app_step("a new plugin folder is put in the plugins folder")
def p46_12w(context):
    U.install(context, "late")


@app_step("nothing changes until the tab opens or Werf starts again, and Werf holds no file watch on that folder")
def p46_12t(context):
    x = context.ui
    time.sleep(2.0)
    assert U.plugin(x, "late") is None, U.state(x)
    assert U.state(x).get("watches") == 0, U.state(x)
    U.open_tab(x)
    U.row(x, "late")


@app_step("the install steps of Rename by Pattern, PDF Merge and Split and Note Facts have put them in the plugins folder")
def p46_13g(context):
    context.own = [P.install_own(context, k)[0] for k in ("rename", "pdf", "notes")]
    U.files(context, "a.txt")
    U.open_app(context)


@app_step("the user opens the Plugins tab")
def p46_13w(context):
    U.open_tab(context.ui)


@app_step("the three are listed, each waiting for a yes, and none of them has started")
def p46_13t(context):
    x = context.ui
    for pid in context.own:
        U.wait_row(x, pid, T("plug.state.waiting"))
    assert not U.started(x), x.seen("pluginStarted")


@app_step("Rename by Pattern was on, and its own install step puts a new version in the plugins folder, with no new build of Werf")
def p46_16g(context):
    pid, manifest = P.install_own(context, "rename")
    U.files(context, "a.txt")
    U.open_app(context)
    U.approve(context, pid)
    path = P.plugins_dir(context.w) / pid / "plugin.json"
    manifest["pluginVersion"] = manifest.get("pluginVersion", "1.0.0") + ".1"
    path.write_text(json.dumps(manifest, indent=1))
    context.pid, context.manifest = pid, manifest


def x_has_input(context):
    return bool(context.ui.all(ident="bar.input"))


@app_step("the user picks Rename by Pattern")
def p46_16w(context):
    U.keep(context)
    kind = [k for k in context.manifest["kinds"] if k["kind"] == "action"][0]
    U.run_action(context, context.pid, ("a.txt",), kind["name"])
    if context.manifest["name"] == T("own.rename.name"):   # it asks for a line of text before anything starts
        time.sleep(1.0)
        if x_has_input(context):
            context.ui.type("Trip {n}")
            context.ui.key("return")


@app_step("nothing starts, and Werf asks for a new yes, as for any changed plugin")
def p46_16t(context):
    x = context.ui
    x.says(T("plug.changed", name=context.manifest["name"]), 10)
    assert not U.started(x), x.seen("pluginStarted")
    U.nothing_changed(context)


# ---------------------------------------------------------------- US-47
@app_step("an approved plugin with an action and a column is on, and its process runs")
def p47_1g(context):
    x = approved(context, kinds=[P.action("go", "Made up action", answers=("text",)),
                                 P.column("col", "Made up column")])
    U.switch_column(x, "Made up column", U.column_ident("madeup"))
    eventually(lambda: U.started(x, "madeup"), "the column starts the plugin", 10)


@app_step("the user switches it off in the Plugins tab")
def p47_1w(context):
    x = context.ui
    context.process = U.started(x, "madeup")[-1]["pid"]
    U.open_tab(x)
    x.click(U.switch(x, "madeup"))
    U.wait_plugin(x, "madeup", "off")
    U.close_settings(x)


@app_step("its action and its column are gone, and its process ends")
def p47_1t(context):
    x = context.ui
    x.gone(ident="left:column:" + U.column_ident("madeup"), timeout=8)
    assert not U.offered(x, ["a.txt"]), "the action is still there"
    U.gone_group(context.process, 8)
    U.no_process(context)


@app_step("three plugins are on")
def p47_2g(context):
    for pid in ("one", "two", "three"):
        U.install(context, pid, kinds=[P.action("go", f"Action {pid}", answers=("text",))])
    U.files(context, "a.txt")
    U.open_app(context)
    U.approve(context, "one", "two", "three")


@app_step('the user switches off "Use plugins"')
def p47_2w(context):
    x = context.ui
    U.open_tab(x)
    x.click(x.get(ident="settings:pluginsOn"))
    eventually(lambda: U.state(x).get("on") is False, "Use plugins is off")
    U.close_settings(x)


@app_step("no plugin starts and their parts are gone; switched on again with a real click, each plugin is as it was")
def p47_2t(context):
    x = context.ui
    for pid in ("one", "two", "three"):
        assert not U.offered(x, ["a.txt"], pid), f"the action of {pid} is offered"
    assert not U.started(x), x.seen("pluginStarted")
    U.open_tab(x)
    x.click(x.get(ident="settings:pluginsOn"))
    eventually(lambda: U.state(x).get("on") is True, "Use plugins is on")
    for pid in ("one", "two", "three"):
        U.wait_plugin(x, pid, "on")
    U.close_settings(x)
    for pid in ("one", "two", "three"):
        assert U.offered(x, ["a.txt"], pid), f"the action of {pid} is not back"


@app_step("a plugin is off")
def p47_3g(context):
    U.install(context, "madeup")
    x = one(context, "second")
    U.approve(context, "madeup", "second", close=False)
    x.click(U.switch(x, "madeup"))
    U.wait_plugin(x, "madeup", "off")


@app_step("a program sends the click on its switch")
def p47_3w(context):
    x = context.ui
    x.settings(realInput=False)
    x.click(U.switch(x, "madeup"))


@app_step("it is refused with the reason, and the plugin stays off; switching off with a sent click works")
def p47_3t(context):
    x = context.ui
    x.says(T("set.realClick").split(":")[0], 8)
    time.sleep(0.7)
    U.wait_plugin(x, "madeup", "off")
    x.click(U.switch(x, "second"))
    U.wait_plugin(x, "second", "off")


@app_step("an approved plugin")
def p47_4g(context):
    approved(context, kinds=[P.action("go", "Made up action", answers=("text",))])


@app_step("the user picks Take Back Yes")
def p47_4w(context):
    x = context.ui
    U.open_tab(x)
    U.take_back(x, "madeup")


@app_step("it waits for a yes again, and nothing of it is shown")
def p47_4t(context):
    x = context.ui
    U.wait_plugin(x, "madeup", "waiting")
    U.wait_row(x, "madeup", T("plug.state.waiting"))
    U.close_settings(x)
    assert not U.offered(x, ["a.txt"]), "the action is still there"


@app_step("an action plugin that crashes during its call")
def p47_5g(context):
    approved(context, args=["--crash-after", "1"])


@app_step("the user runs the action")
def p47_5w(context):
    U.keep(context)
    U.run_action(context, "madeup", context.sel)


@app_step("Werf says that the plugin stopped, no ghost files appear, nothing in the panes changes, and no process of it is left")
def p47_5t(context):
    x = context.ui
    U.fault(x, "pluginCrash")
    x.says(T("plug.fault.msg", name=U.name_of("madeup"), fault=T("plug.fault.crash")), 10)
    U.no_ghosts(x)
    U.nothing_changed(context)
    U.no_process(context)


@app_step("an action plugin that never answers")
def p47_6g(context):
    approved(context, args=["--hang"])
    context.ui.settings(pluginTimes={"action": 4})
    U.files(context, "b.txt")
    context.ui.row("left", "b.txt")


@app_step("60 seconds pass after the user ran it")
def p47_6w(context):
    """The limit is made short with pluginTimes (5.9); a click is made while the call runs."""
    x = context.ui
    U.run_action(context, "madeup", ("a.txt",))
    eventually(lambda: U.started(x, "madeup"), "the plugin starts")
    context.process = U.started(x, "madeup")[-1]["pid"]
    before = len([l for l in x.seen("time") if l.get("what") == "selected"])
    x.click_row("left", "b.txt")
    x.wait_selected("left", ["b.txt"], 1.0)
    times = [l["ms"] for l in x.seen("time") if l.get("what") == "selected"][before:]
    assert times and times[-1] <= 200, f"click to selection: {times} ms"


@app_step("Werf ends the process and says that it gave no answer in time; meanwhile a click on a file shows its selection within 200 ms")
def p47_6t(context):
    x = context.ui
    U.fault(x, "pluginTime", 12)
    x.says(T("plug.fault.msg", name=U.name_of("madeup"), fault=T("plug.fault.time", n=4)), 8)
    U.gone_group(context.process)


@app_step("an action plugin that answers with more than 4 MB")
def p47_7g(context):
    approved(context, args=["--large", "5"])


@app_step("the user runs it")
def p47_7w(context):
    U.keep(context)
    U.run_action(context, "madeup", context.sel)


@app_step("the process ends, Werf names the fault, and nothing is shown")
def p47_7t(context):
    x = context.ui
    U.fault(x, "pluginLarge")
    x.says(T("plug.fault.msg", name=U.name_of("madeup"), fault=T("plug.fault.large")), 10)
    U.no_ghosts(x)
    assert not x.all(text="xxxxxxxxxx"), "a part of the answer is shown"
    U.nothing_changed(context)
    U.no_process(context)


@app_step("a plugin that grows 50 MB a second")
def p47_9g(context):
    approved(context, args=["--leak", "50"])
    context.ui.settings(pluginTimes={"check": 1})
    U.files(context, "b.txt")
    context.ui.row("left", "b.txt")


@app_step("its memory passes 300 MB")
def p47_9w(context):
    x = context.ui
    t0 = time.time()
    U.run_action(context, "madeup", ("a.txt",))
    eventually(lambda: U.started(x, "madeup"), "the plugin starts")
    context.process = U.started(x, "madeup")[-1]["pid"]
    before = len([l for l in x.seen("time") if l.get("what") == "selected"])
    names, i = ("a.txt", "b.txt"), 0
    while not x.seen("pluginFault") and time.time() - t0 < 20:
        x.click_row("left", names[(i + 1) % 2])
        i += 1
        time.sleep(0.4)
    context.took = time.time() - t0
    context.clicks = [l["ms"] for l in x.seen("time") if l.get("what") == "selected"][before:]


@app_step("Werf ends it within 5 seconds and names the fault, and a click on a file shows its selection within 200 ms the whole time")
def p47_9t(context):
    x = context.ui
    U.fault(x, "pluginMemory", 5)
    # 300 MB at 50 MB a second is 6 s after the start; 5 s more for the end, 1 s for the start and the watching
    assert context.took <= 12, f"ended after {context.took:.1f} s"
    x.says(T("plug.fault.memory", n=300), 8)
    U.gone_group(context.process)
    assert context.clicks and max(context.clicks) <= 200, f"click to selection: {context.clicks} ms"


BAD = {"werf.action.go": {"answer": "nonsense"}}


def fail_once(context, n):
    x = context.ui
    U.run_action(context, "madeup", ("a.txt",))
    eventually(lambda: len(x.seen("pluginFault")) >= n, f"fault {n}", 10)
    U.no_process(context)


def with_faults(context, n):
    x = approved(context, answers=BAD)
    for i in range(1, n + 1):
        fail_once(context, i)
    return x


@app_step("a plugin had two faults in the last 10 minutes")
def p47_10g(context):
    x = with_faults(context, 2)
    U.wait_plugin(x, "madeup", "on")


@app_step("it has a third")
def p47_10w(context):
    fail_once(context, 3)


@app_step("it is suspended: its parts are gone, and a notice names it and the last fault, with Switch On Again")
def p47_10t(context):
    x = context.ui
    U.wait_plugin(x, "madeup", "suspended")
    text = T("plug.suspended", name=U.name_of("madeup"), fault=T("plug.fault.form"))
    U.notice(x, text, key="plug.suspended.on")
    assert not U.offered(x, ["a.txt"]), "the action is still there"


@app_step("a suspended plugin")
def p47_11g(context):
    x = with_faults(context, 3)
    U.wait_plugin(x, "madeup", "suspended")


@app_step("the user clicks Switch On Again")
def p47_11w(context):
    x = context.ui
    ui3.answer_notice(x, "plug.suspended.on")


@app_step("it is on again with no faults counted, and its action works")
def p47_11t(context):
    x = context.ui
    p = U.wait_plugin(x, "madeup", "on")
    assert p.get("faults") == 0, p
    U.set_answers(context, "madeup", text_answer())
    U.run_action(context, "madeup", ("a.txt",))
    said(context)


@app_step("an action plugin is on, and the user selects 5,001 items")
def p47_14g(context):
    x = context.ui
    U.install(context, "madeup")
    base = x.path("home/w/x").parent
    base.mkdir(parents=True, exist_ok=True)
    for i in range(5001):
        (base / f"f{i:05d}.txt").write_text("x")
    U.open_app(context)
    U.approve(context, "madeup")
    context.pid = "madeup"
    x.row("left", "f00000.txt", 20)
    x.click_row("left", "f00000.txt")
    x.key("cmd+a")
    x.wait_state(lambda s: len(s["panes"]["left"].get("selected", [])) == 5001, "5,001 items are selected", 20)
    context.sel = ("f00000.txt", "f00001.txt")


@app_step("nothing is sent and nothing starts, and Werf says that it takes at most 5,000 items")
def p47_14t(context):
    x = context.ui
    x.says(T("plug.tooMany", name=U.name_of("madeup")), 15)
    assert not U.started(x) and not U.calls(x), (x.seen("pluginStarted"), x.seen("pluginCall"))


ODD = ["geheim plan é 'q\" \u4e2d.txt", "zeer-private-naam;$(x).txt"]


@app_step("the faults of this story have happened, with files that have odd names")
def p47_15g(context):
    x = context.ui
    U.install(context, "madeup", answers=text_answer("fine"))
    U.files(context, *ODD)
    U.open_app(context)
    U.approve(context, "madeup")
    U.run_action(context, "madeup", (ODD[0],))
    x.says("fine", 10)
    U.set_answers(context, "madeup", BAD)
    U.run_action(context, "madeup", (ODD[1],))
    U.fault(x, "pluginForm")


@app_step("the user opens the log")
def p47_15w(context):
    def lines():
        out = []
        for f in sorted((context.ui.root / "state/log").glob("*.log")):
            out += [json.loads(l) for l in f.read_text(errors="replace").splitlines() if l.strip()]
        got = [l for l in out if l.get("kind") == "plugin"]
        return (out, got) if len(got) >= 2 else None
    context.log, context.plugin_log = eventually(lines, "two lines of the kind plugin in the log", 10)


@app_step("each call and each fault has a line with the plugin, the kind, the number of items, the time and the code, and no name, path or contents")
def p47_15t(context):
    for line in context.plugin_log:
        assert line.get("plugin") == "madeup" and line.get("pluginKind") == "action", line
        assert line.get("count") == 1 and line.get("time") and "code" in line, line
    assert any(l.get("code") == "pluginForm" and l.get("result") == "failed" for l in context.plugin_log), \
        context.plugin_log
    assert any(l.get("result") == "done" for l in context.plugin_log), context.plugin_log
    text = json.dumps(context.log, ensure_ascii=False)
    for bad in ("geheim", "private-naam", "home/w", str(context.ui.root), "content of"):
        assert bad not in text, f"{bad!r} stands in the log"


@app_step("an open plugin that starts a copy of itself that keeps running")
def p47_19g(context):
    x = approved(context, level="open", args=["--fork"])
    x.settings(pluginTimes={"idle": 3})
    U.run_action(context, "madeup", context.sel)
    said(context)
    context.process = U.started(x, "madeup")[-1]["pid"]


@app_step("its process ends after 30 seconds without a call")
def p47_19w(context):
    x = context.ui
    eventually(lambda: U.seen(x, "pluginEnded", plugin="madeup", why="idle"), "it ends when idle", 10)


@app_step("no process of its group is left, and its copy writes no more marks")
def p47_19t(context):
    U.gone_group(context.process)
    U.no_process(context)
    marks = P.data_dir(context.w, "madeup") / "marks.txt"
    assert marks.exists(), "the copy never ran"
    size = marks.stat().st_size
    time.sleep(1.5)
    assert marks.stat().st_size == size, "the copy still writes"
