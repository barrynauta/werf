import time

from behave import given, when, then

from helpers import copy_setup, find_stop, hold_copy, no_temps, request, strings_of
from werf import MB, content


def size_under(w, rel):
    return sum(p.stat().st_size for p in w.p(rel).rglob("*") if p.is_file())


def same(context, i, mb=4):
    assert context.w.read(f"usb/in/f{i}.bin") == content(f"left/f{i}.bin", mb * MB), i


def finish(context, value):
    found, got = context.session.command(value)
    assert found, f"no result after {value}: {context.session.text()[-2000:]}"
    context.result = found
    return found


@given("a copy is running")
def g_running(context):
    context.w.disk("usb")
    hold_copy(context, copy_setup(1, mb=8), nth=1)


@when("the user looks at the queue")
def w2(context):
    context.session.send({"do": "pause"})
    context.session.until(("result",), quiet=3)
    context.paused_text = context.session.text()
    finish(context, {"do": "resume"})


@then("it shows the progress of the run and a button to pause it")
def t2(context):
    assert '"paused"' in context.paused_text, "pause was not taken: " + context.paused_text[-1500:]
    progress = [x for x in context.session.lines if x.get("type") == "progress"]
    assert progress, "the run reported no progress (5.8): " + context.session.text()[-1500:]
    for line in progress:
        assert {"done", "of", "bytes"} <= set(line), line
    assert context.result["state"] == "finished", str(context.result)


@when("the user presses pause")
def w3(context):
    context.session.send({"do": "pause"})
    context.session.until(("result",), quiet=3)
    assert any(x.get("type") == "state" and x.get("state") == "paused" for x in context.session.lines), \
        "pause was not taken: " + context.session.text()[-1500:]
    context.first = size_under(context.w, "usb")


@then("the amount copied is the same after 5 seconds, and the button offers to go on")
def t3(context):
    time.sleep(5)
    assert size_under(context.w, "usb") == context.first, context.first
    assert not context.w.there("usb/in/f0.bin"), "the copy did not stay halfway"
    assert finish(context, {"do": "resume"})["state"] == "finished"
    same(context, 0, 8)


@given("the quit question is shown during a copy of 3 files")
def g7(context):
    context.w.disk("usb")
    hold_copy(context, copy_setup(3), nth=2)


@when('the user picks "finish and then quit"')
def w7(context):
    finish(context, {"do": "continue"})
    context.code, _ = context.session.close()


@then("the 3 files are complete in the target, and then Werf ends")
def t7(context):
    for i in range(3):
        same(context, i)
    assert context.code == 0, context.session.text()[-1500:]


@given("the quit question is shown, with 1 of 3 files done")
def g8(context):
    context.w.disk("usb")
    hold_copy(context, copy_setup(3), nth=2)


@when('the user picks "quit now"')
def w8(context):
    finish(context, {"do": "cancel"})
    context.code, _ = context.session.close()


@then("Werf ends, 1 file is in the target, and there is no temporary file of Werf")
def t8(context):
    assert context.session.proc.poll() is not None
    same(context, 0)
    assert not context.w.there("usb/in/f1.bin") and not context.w.there("usb/in/f2.bin")
    no_temps(context.w)


@given("Werf was stopped by a crash during a copy")
def g10(context):
    context.w.disk("usb")
    find_stop(context, copy_setup(3),
              lambda w: w.there("usb/in/f0.bin") and not w.there("usb/in/f1.bin") and w.temp_names())


@when("the user opens Werf")
def w10(context):
    context.res = context.w.recover()


@then("Werf names the items that were not finished")
def t10(context):
    assert context.res.result, str(context.res)
    named = {i["source"] for i in context.res.result["items"] if i["state"] in ("interrupted", "pending", "cancelled")}
    assert "left/f1.bin" in named, str(context.res)
    assert any("left/f2.bin" in s for s in strings_of(context.res)), str(context.res)


@given("a copy to an external disk is running")
def g14(context):
    context.w.disk("usb")
    hold_copy(context, copy_setup(1, mb=8), nth=1)


@when("the disk is pulled out")
def w14(context):
    assert context.w.detach("usb", force=True), "could not pull the disk"
    finish(context, {"do": "continue"})


@then("the item ends as failed with the reason, and its source is unchanged")
def t14(context):
    (found,) = context.result["items"]
    assert found["state"] == "failed" and found["reason"], str(context.result)
    assert context.w.read("left/f0.bin") == content("left/f0.bin", 8 * MB)


@then("Werf still runs")
def t14b(context):
    context.w.write("x.txt")
    assert context.session.plan(request("trash", ["x.txt"]))


@given("a copy of 3 files that was paused halfway through the second file")
def g15(context):
    context.w.disk("usb")
    hold_copy(context, copy_setup(3), nth=2)
    context.session.send({"do": "pause"})
    context.session.until(("result",), quiet=3)


@when("the user picks the button to go on")
def w15(context):
    finish(context, {"do": "resume"})


@then("at the end of the run the 3 files are in the target with the content of their source")
def t15(context):
    assert context.result["state"] == "finished", str(context.result)
    for i in range(3):
        same(context, i)
    no_temps(context.w)


@given("a move of 5 files to another disk is running, and 2 files are done")
def g16(context):
    context.w.disk("usb")
    hold_copy(context, copy_setup(5, action="move"), nth=3)


@when("the user cancels the run in the queue")
def w16(context):
    finish(context, {"do": "cancel"})


@then("the 2 files are in the target, and the other 3 are unchanged in their old folder")
def t16(context):
    assert context.result["state"] == "cancelled", str(context.result)
    for i in (0, 1):
        same(context, i)
        assert not context.w.there(f"left/f{i}.bin")
    for i in (2, 3, 4):
        assert context.w.read(f"left/f{i}.bin") == content(f"left/f{i}.bin", 4 * MB)
        assert not context.w.there(f"usb/in/f{i}.bin")


@then("there is no temporary file of Werf")
def t16b(context):
    no_temps(context.w)
