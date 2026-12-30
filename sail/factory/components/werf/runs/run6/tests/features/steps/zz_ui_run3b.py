"""Run 3b: the list of changes that cannot be read, and a paste that tries to end itself."""
import subprocess
import time

import ui3
from ui import eventually
from standin import StandIn
from uisteps import app_step


def kept(x, text):
    """The copies under versions/ that hold this text."""
    top = x.path("state/versions")
    return [p for p in top.rglob("*") if p.is_file() and p.suffix != ".jsonl" and p.read_bytes() == text.encode()]


@app_step("a session changed 2 files, and Werf was closed")
def closed_after_changes(context):
    x = context.ui
    si = StandIn(x)
    si.setup(name="boat-shed")
    folder = x.path("home/Documents/A")
    for name in ("one", "two"):
        x.write(f"home/Documents/A/{name}.txt", f"old {name}\n")
    x.show(left=folder)
    ui3.new_claude(x)
    s = si.attach()
    ui3.wait_session(x, "boat-shed", 10)
    for name in ("one", "two"):
        s.tool("Edit", timeout=60, file_path=str(folder / f"{name}.txt"), content=f"new {name}\n")
        eventually(lambda: kept(x, f"old {name}\n"), f"the earlier version of {name}.txt is kept", 10)
    book = x.path("state/versions/changes.jsonl")
    # 5.3 fixes no lines per change: wait until both files are named
    eventually(lambda: book.exists() and all(f"{n}.txt" in book.read_text() for n in ("one", "two")),
               "both changes are in the list", 10)
    s.hook("Stop")  # the turn ends, so quitting asks nothing (6.11)
    s.status("idle")
    x.quit()
    x.ended()


@app_step("the list of changes has a line cut off at the end")
def cut(context):
    book = context.ui.path("state/versions/changes.jsonl")
    book.write_bytes(book.read_bytes()[:-20])


@app_step("the list of changes has no right to be read")
def no_right(context):
    context.ui.path("state/versions/changes.jsonl").chmod(0)


@app_step("Werf starts again")
def again(context):
    context.ui.start()
    time.sleep(3)  # the cleaning runs in the background


@app_step("the earlier versions of both files are still there")
def still(context):
    for name in ("one", "two"):
        assert kept(context.ui, f"old {name}\n"), f"the earlier version of {name}.txt is gone"


@app_step("a terminal at an empty prompt, and text on the clipboard that ends the paste early and then holds a command")
def trap(context):
    x = context.ui
    x.mkdir("home/work")
    x.show(left=x.path("home/work"))
    ui3.new_terminal(x)
    ui3.wait_prompt(x)
    context.mark = x.path("home/work/was-run")
    # Ctrl-U and Ctrl-C inside the word too: D29 takes every control character but tabs and line ends
    text = f"harm\x15\x03less\x1b[201~\ntouch '{context.mark}'\n"
    subprocess.run(["pbcopy"], input=text.encode(), check=True)


@app_step("the user pastes in the terminal")
def paste(context):
    ui3.focus_terminal(context.ui)
    context.ui.key("cmd+v")


@app_step("the text stands at the prompt, and the command was not run")
def not_run(context):
    ui3.wait_screen(context.ui, lambda text: "harmless" in str(text), "the pasted text is at the prompt")
    time.sleep(2)
    assert not context.mark.exists(), "the pasted command was run"
