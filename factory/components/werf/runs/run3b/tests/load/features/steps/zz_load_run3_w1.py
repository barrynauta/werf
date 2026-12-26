"""Load steps of run 3, writer w1: a stack of 200, and the delay before a command of Claude."""
import os

from behave import given, then, when

import ui3
from standin import StandIn
from ui import eventually

RUNS = 20


def fill(folder, count):
    folder.mkdir(parents=True, exist_ok=True)
    for i in range(count):
        os.close(os.open(folder / f"{'abcdefghij'[i % 10]}{i:06}", os.O_CREAT | os.O_WRONLY, 0o644))


@given("a test folder with a folder of 20,000 items and 200 items on the boat")
def stack_200(context):
    x = context.ui
    fill(x.path("home/big"), 20000)
    fill(x.path("home/stack"), 200)
    x.show(left=x.path("home/stack"))
    x.key("cmd+a")
    eventually(lambda: len(x.pane("left")["selected"]) == 200, "200 selected", 15)
    x.key("cmd+b")
    ui3.wait_boat(x, lambda b: len(b["items"]) == 200, "200 items on the boat", 30)


@given("a session in a folder of 20,000 items, with the stand-in for Claude Code")
def session_big(context):
    x = context.ui
    folder = x.path("home/big")
    fill(folder, 20000)
    si = StandIn(x)
    si.setup(name="bench")
    x.start()
    context.s = si.start("bench", folder, app="Warp")
    ui3.wait_session(x, "bench", 15)


def copies(x):
    """How many files the store of earlier versions holds now."""
    return sum(len(files) for _, _, files in os.walk(x.path("state/versions")))


@when("the hook before a command is timed 20 times")
def time_hook(context):
    x = context.ui
    s = context.s
    context.delays, context.kept = [], []
    for i in range(RUNS):
        common = {"tool_name": "Bash", "tool_input": {"command": "ls"}, "tool_use_id": f"toolu_{i}"}
        r = s.hook("PreToolUse", timeout=60, **common)
        assert r["code"] == 0, r
        context.delays.append(r["ms"])
        if i in (0, RUNS - 1):
            context.kept.append(copies(x))
        s.hook("PostToolUse", timeout=60, tool_response={}, **common)


@then("19 of the 20 delays are at most 1000 ms, and none is above 2000 ms")
def delays(context):
    got = sorted(context.delays)
    print(f"delays ms: {context.delays}; files in the copy store during a command: {context.kept}")
    assert len(got) == RUNS, got
    assert got[18] <= 1000 and got[-1] <= 2000, got
    # a short delay counts only when the copy of the folder was made (6.6)
    assert all(n >= 20000 for n in context.kept), f"no full copy of the folder during the command: {context.kept}"
