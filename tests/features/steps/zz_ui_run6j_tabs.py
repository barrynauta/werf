"""US-62, the terminals and sessions of a workspace (run 6j). The real app, by mouse and keyboard."""
import json
import shutil
import time

import ui3
from standin import StandIn
from ui import eventually
from uisteps import app_step

ROW = "sidebar:workspaces:1"


def spaces(x):
    p = x.root / "config/workspaces.json"
    return json.loads(p.read_text())["entries"] if p.exists() else []


def kept(x, n=0):
    return [i for i in spaces(x)[n]["items"] if "tab" in i]


def boat(x):
    x.write("home/Documents/Boat/a.txt", "a")
    x.write("home/Documents/Van/v.txt", "v")
    return x.path("home/Documents/Boat")


def save(x, name, count):
    x.menu("cmd.saveWorkspace")
    x.says("Name of the workspace")
    x.key("cmd+a")
    x.type(name)
    x.key("return")
    eventually(lambda: len(spaces(x)) == count, f"{name} is saved")


def only_terminal(x):
    """A terminal alone in the lower area, at its prompt."""
    ui3.open_lower(x)
    for _ in range(2):
        nodes = ui3.tab_nodes(x, "right")
        if not nodes:
            break
        x.click(x.get(ident=f"lower:right:tab:{max(nodes)}:close"))
        time.sleep(0.3)
    eventually(lambda: ui3.tab_count(x) == 1, "one tab is left", 6, 0.2)
    ui3.wait_prompt(x)


def with_terminal(context, saves=True):
    x = context.ui
    x.show(left=boat(x))
    only_terminal(x)
    if saves:
        save(x, "Boat shed", 1)
        assert len(kept(x)) == 1, spaces(x)
    return x


def with_session(context):
    x = with_terminal(context, saves=False)
    context.si = StandIn(x)
    context.si.setup(name="boat-shed")
    ui3.new_claude(x)
    context.s = context.si.attach()
    ui3.wait_session(x, "boat-shed", 10)
    return x


def close_all(x):
    for _ in range(4):
        if not ui3.lower_shown(x) or ui3.tab_count(x) == 0:
            return
        x.click(x.get(ident="lower:left:tab:1:close"))
        time.sleep(0.5)
        for button in x.all(ident="low.end.go"):
            x.click(button)
            time.sleep(0.3)
    assert not ui3.lower_shown(x), ui3.halves(x)


def open_first(x):
    x.click(x.get(ident=ROW), fx=0.4)


@app_step("a terminal and a Claude session are open in the folder Boat, which the left pane shows")
def g1(context):
    with_session(context)


@app_step("the user saves the folders as the workspace Boat shed")
def w1(context):
    save(context.ui, "Boat shed", 1)


@app_step("both tabs are kept in Boat shed, and Werf says how many it kept")
def t1(context):
    x = context.ui
    x.says("Tabs kept with it: 2.")
    assert [i["tab"] for i in kept(x)] == ["terminal", "claude"], kept(x)
    assert all(i["folder"] == str(x.path("home/Documents/Boat")) for i in kept(x)), kept(x)


@app_step("the workspace Boat shed keeps a terminal and a session, and both tabs are closed")
def g2(context):
    x = with_session(context)
    save(x, "Boat shed", 1)
    context.talk = kept(x)[1]["conversation"]
    close_all(x)
    x.show(left=x.path("home/Documents/Van"))


@app_step("the user opens Boat shed")
def w2(context):
    open_first(context.ui)


@app_step("the terminal is there again in its folder, and the session goes on in the same conversation once it is in view")
def t2(context):
    x = context.ui
    eventually(lambda: [t["kind"] for t in ui3.tabs(x)] == ["terminal", "claude"], "both tabs are back", 10, 0.3)
    eventually(lambda: ui3.tabs(x)[0]["folder"] == str(x.path("home/Documents/Boat")), "the terminal is in its folder", 10, 0.3)
    assert not ui3.tabs(x)[1]["pid"], "the session started behind the terminal"
    x.click(ui3.tab_node(x, 2), fx=0.3)
    eventually(lambda: ui3.tabs(x)[1]["pid"], "the session goes on", 10, 0.3)
    time.sleep(1)
    assert kept(x)[1]["conversation"] == context.talk, kept(x)


@app_step("the tabs of Boat shed are still open")
def g3(context):
    x = with_terminal(context)
    ui3.run_in_terminal(x, "sleep 300")
    eventually(lambda: ui3.front_tab(x)["program"] == "sleep", "the program runs", 10, 0.3)
    context.pid = ui3.front_tab(x)["pid"]


@app_step("no second tab comes, and what runs in the tabs goes on")
def t3(context):
    x = context.ui
    time.sleep(1.5)
    now = ui3.tabs(x)
    assert [(t["pid"], t["program"]) for t in now] == [(context.pid, "sleep")], now


@app_step("the workspace Boat shed exists, and a terminal that it does not keep")
def g4(context):
    x = with_terminal(context)
    ui3.new_terminal(x)
    ui3.wait_prompt(x)
    assert len(kept(x)) == 1


@app_step('the user picks "Keep in Boat shed" on the tab of that terminal, and picks it again')
def w4(context):
    x = context.ui
    context.counts = []
    for want in (2, 1):
        x.pick(ui3.tab_node(x, 2), "low.keepIn:1", fx=0.3)
        eventually(lambda: len(kept(x)) == want, f"the workspace keeps {want}")
        context.counts.append(len(kept(x)))


@app_step("the first time the workspace keeps the tab, the second time it does not, and the terminal stays open")
def t4(context):
    assert context.counts == [2, 1]
    assert ui3.tab_count(context.ui, "terminal") == 2


@app_step("two workspaces exist")
def g5(context):
    x = context.ui
    x.show(left=boat(x))
    save(x, "Boat shed", 1)
    x.show(left=x.path("home/Documents/Van"))
    save(x, "Van", 2)
    x.show(left=x.path("home"))


@app_step("the user presses Ctrl-Cmd-2")
def w5(context):
    context.ui.key("ctrl+cmd+2")


@app_step("the second workspace of the sidebar opens")
def t5(context):
    context.ui.wait_rows("left", lambda r: r == ["v.txt"], "the folder Van")


@app_step("Boat shed keeps a terminal")
def g6(context):
    with_terminal(context)


@app_step("the user gives the tab another name")
def w6(context):
    x = context.ui
    x.click(ui3.tab_node(x, 1), count=2, fx=0.3)
    x.get(ident="lower.rename.field")
    x.key("cmd+a")
    x.type("Tides")
    x.key("return")


@app_step("the workspace shows the new name")
def t6(context):
    x = context.ui
    eventually(lambda: kept(x)[0].get("name") == "Tides", "the new name is kept")
    x.click(x.get(ident=f"{ROW}:fold"))
    eventually(lambda: "Tides" in " ".join(x.texts_of(x.get(ident=f"{ROW}:item:1"))), "the sidebar has the new name")


@app_step("the folder of a tab that Boat shed keeps was deleted")
def g7(context):
    x = with_terminal(context)
    close_all(x)
    x.show(left=x.path("home/Documents/Van"))
    shutil.rmtree(x.path("home/Documents/Boat"))


@app_step("that tab is called missing in the sidebar and does not open")
def t7(context):
    x = context.ui
    x.click(x.get(ident=f"{ROW}:fold"))
    eventually(lambda: "missing" in " ".join(x.texts_of(x.get(ident=f"{ROW}:item:1"))), "the tab is called missing", 8)
    assert ui3.tab_count(x, "terminal") == 0


@app_step("another program put a terminal in the file of the workspaces")
def g8(context):
    x = context.ui
    folder = boat(x)
    x.show(left=x.path("home"))
    entry = {"id": "w1", "changed": "2026-12-26T09:00:00Z", "name": "Boat shed", "left": str(folder), "right": None,
             "items": [{"id": "t1", "tab": "terminal", "folder": str(folder), "half": 0, "note": ""}]}
    (x.root / "config/workspaces.json").write_text(json.dumps({"format": "werf.workspaces", "version": 1, "entries": [entry]}))
    x.get(ident=ROW)


@app_step("the user opens that workspace")
def w8(context):
    open_first(context.ui)


@app_step("Werf asks first, and no terminal starts before a yes")
def t8(context):
    x = context.ui
    x.says("You did not add this to Boat shed")
    time.sleep(1)
    assert ui3.tab_count(x, "terminal") == 0 and not ui3.lower_shown(x)
    x.click(x.get(ident="ws.openThese"))
    eventually(lambda: ui3.tab_count(x, "terminal") == 1, "it opens after the yes", 10, 0.3)
