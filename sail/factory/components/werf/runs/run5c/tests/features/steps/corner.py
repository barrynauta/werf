import json
import os
import shutil
import subprocess

from behave import given, when, then, register_type
from parse import with_pattern

from helpers import (MB, TODAY, big_file, choose, copy_setup, find_stop, hold_copy, no_temps, nth_call,
                     plan_ok, request, strings_of, trace_of, unchanged)
from sweep import EXFAT_DISKS, sweep
from werf import content, sha, get_xattr

@with_pattern(r'[^"]*')
def quoted(text):
    return text


register_type(q=quoted)

CALLS = {"journal", "makeFolder", "makeFile", "clone", "copy", "place", "rename", "trash",
         "untrash", "delete", "setTags"}


def go(context, req, choice=None):
    """Plan and run; keeps the exit code and all output."""
    w = context.w
    context.before = w.user_snapshot()
    r = w.plan(req)
    context.plan_res, context.plan = r, r.plan
    if r.code == 0 and r.plan:
        choices = choose(r.plan, choice) if choice else None
        if choice:
            choices = {k: choice for k in choices}
        r = w.run(r.plan, choices)
    context.res = r
    context.said = context.plan_res.text + r.text
    return r


def split(items):
    return [i for i in items.split(",") if i]


@given('a file "{path:q}" with "{text:q}"')
def g_file(context, path, text):
    context.w.write(path, text)


@given('a file "{path:q}" with "{text:q}" that only the user may read')
def g_file_private(context, path, text):
    os.chmod(context.w.write(path, text), 0o600)


@given('a folder "{path:q}"')
def g_folder(context, path):
    context.w.mkdir(path)


@given('a large file "{path:q}" of {mb:d} MB')
def g_large(context, path, mb):
    context.w.write(path, size=mb * MB)


@given('a disk "{name:q}"')
def g_disk(context, name):
    context.w.disk(name)


@given('a disk "{name:q}" without a Trash')
def g_disk_nt(context, name):
    context.w.disk(name)
    context.w.options += ["--no-trash", name]


@given('a disk "{name:q}" without a safe rename')
def g_disk_ns(context, name):
    context.w.disk(name)
    context.w.options += ["--no-safe-rename", name]


@given('a disk "{name:q}" that cannot keep "{what:q}"')
def g_disk_ck(context, name, what):
    context.w.disk(name)
    context.w.options += ["--cannot-keep", what, name]


@given('a disk "{name:q}" of {mb:d} MB')
def g_disk_size(context, name, mb):
    context.w.disk(name, size=mb)


# ---- contract ------------------------------------------------------------------
@when('the program is asked for help with "{command:q}"')
def w_help(context, command):
    context.res = context.w.cli(*command.split(), "--help", json_flag=False)


@then("the help is printed and the exit code is 0")
def t_help(context):
    assert context.res.code == 0 and context.res.out.strip(), str(context.res)


@when('a "{action:q}" of "{item:q}" to "{to:q}" is planned')
def w_plan(context, action, item, to):
    context.before = context.w.user_snapshot()
    context.res = context.w.plan(request(action, split(item), to))
    context.plan = context.res.plan


@then("the plan has the fields of the architecture")
def t_plan_fields(context):
    assert context.res.code == 0, str(context.res)
    plan = context.plan
    assert {"type", "id", "origin", "showGhosts", "steps", "warnings"} <= set(plan), plan
    step = plan["steps"][0]
    assert {"n", "kind", "source", "target", "clash", "choice", "fingerprint", "targetFingerprint"} <= set(step), step
    assert step["source"] == "left/a.txt" and step["target"] == "right/a.txt"
    assert step["clash"]["with"] == "file" and {"replace", "skip", "keepBoth"} <= set(step["clash"]["offers"])
    assert plan["origin"] == "user" and plan["showGhosts"] is True and step["choice"] is None


@then("the result has the fields of the architecture")
def t_result_fields(context):
    result = context.res.result
    assert {"type", "run", "state", "items", "bytes", "seconds"} <= set(result), result
    assert result["run"] == context.plan["id"] and result["state"] == "finished"
    item = result["items"][0]
    assert {"n", "source", "target", "state", "reason", "notKept", "trashedTo", "keptAs"} <= set(item), item


@when('the program is called with "{arguments:q}"')
def w_args(context, arguments):
    context.before = context.w.user_snapshot()
    context.res = context.w.cli(*arguments.split(), json_flag=False)


@then("the exit code is {code:d}")
def t_code(context, code):
    assert context.res.code == code, str(context.res)


@then("something is written to stderr")
def t_stderr(context):
    r = context.res if context.res.code else context.plan_res
    assert r.err.strip(), str(r)


@then("the command is turned down")
def t_turned_down(context):
    assert context.res.code in (1, 2), str(context.res)


@given("a file outside the root")
def g_outside(context):
    (context.w.outside / "secret").write_text("secret")


@then("the file outside the root is untouched")
def t_outside(context):
    assert [p.name for p in context.w.outside.iterdir()] == ["secret"]
    assert (context.w.outside / "secret").read_text() == "secret"


@when('a "{action:q}" of "{item:q}" to "" is planned and run')
def w_go_noto(context, action, item):
    go(context, request(action, split(item)))


@when('a "{action:q}" of "{item:q}" to "{to:q}" is planned and run')
def w_go(context, action, item, to):
    go(context, request(action, split(item), to or None))


@when('a "{action:q}" of "{item:q}" to "{to:q}" is planned and run with "{choice:q}"')
def w_go_choice(context, action, item, to, choice):
    go(context, request(action, split(item), to), choice)


@when('a "{action:q}" of "{item:q}" to "{to:q}" is run with a trace')
def w_trace(context, action, item, to):
    plan = plan_ok(context.w, request(action, split(item), to))
    context.res = context.w.run(plan, trace=True)


@then("the trace numbers its calls from 1 without a gap")
def t_numbers(context):
    numbers = [c["n"] for c in context.res.calls]
    assert numbers and numbers == list(range(1, len(numbers) + 1)), numbers


@then("every call of the trace has a known name")
def t_names(context):
    assert all(c["call"] in CALLS and c.get("path") for c in context.res.calls), context.res.calls


@then('the trace has a "copy" call with the number of bytes')
def t_bytes(context):
    assert any(c["call"] == "copy" and c.get("bytes") == 4 * MB for c in context.res.calls), context.res.calls


@then('the trace has a "clone" call and no "copy" call')
def t_clone(context):
    names = {c["call"] for c in context.res.calls}
    assert "clone" in names and "copy" not in names, context.res.calls


@when('a "{action:q}" of "{item:q}" to "{to:q}" is run with --stop-after "{point:q}"')
def w_stop(context, action, item, to, point):
    plan = plan_ok(context.w, request(action, split(item), to))
    context.before = context.w.user_snapshot()
    context.res = context.w.run(plan, stop=point)


@then("the program was killed")
def t_killed(context):
    assert context.res.killed, str(context.res)


@when("recover runs")
def w_recover(context):
    context.before = context.w.user_snapshot()  # what recover must not change (state/ is not in it)
    context.res = context.w.recover()


@then('"{path:q}" holds "{text:q}"')
def t_holds(context, path, text):
    assert context.w.read(path) == text.encode(), context.w.read(path)[:100]


@then('"{path:q}" does not exist')
def t_absent(context, path):
    assert not context.w.there(path)


# ---- planner and queue ------------------------------------------------------------
@when('a "{action:q}" of "{item:q}" to "{to:q}" with key "{key:q}" from "{source:q}" is planned')
def w_plan_key(context, action, item, to, key, source):
    context.plan = plan_ok(context.w, request(action, [item], to, key=key, source=source))


@then('the plan step is of kind "{kind:q}"')
def t_kind(context, kind):
    assert [s["kind"] for s in context.plan["steps"]] == [kind], context.plan


@when('a cut and paste of "{item:q}" to "{to:q}" is planned and run')
def w_cut(context, item, to):
    go(context, request("paste", [item], to, cut=True))


@given('{count:d} files in "{folder:q}"')
def g_files(context, count, folder):
    for i in range(count):
        context.w.write(f"{folder}/f{i:02}.txt")


@given('{count:d} folders in "{folder:q}"')
def g_folders(context, count, folder):
    for i in range(count):
        for j in range(3):
            context.w.write(f"{folder}/d{i:02}/x{j}.txt")


def everything(context, folder):
    return [f"{folder}/{p.name}" for p in sorted(context.w.p(folder).iterdir()) if p.name != ".DS_Store"]


@when('all of "{folder:q}" is planned as a copy to "{to:q}"')
def w_all(context, folder, to):
    context.plan = plan_ok(context.w, request("copy", everything(context, folder), to))


@then("showGhosts is {value}")
def t_ghosts(context, value):
    assert context.plan["showGhosts"] is (value == "true"), context.plan


@when('a sync copy of "{item:q}" to "{to:q}" is planned')
def w_sync(context, item, to):
    req = request("copy", [item], to)
    req["origin"] = "sync"
    context.plan = plan_ok(context.w, req)


@then('the Trash holds "{text:q}"')
def t_trash(context, text):
    assert text.encode() in context.w.trash_files(), context.w.trash()


@then('the Trash of "{disk:q}" holds "{text:q}"')
def t_trash_disk(context, disk, text):
    assert text.encode() in context.w.trash_files(disk), context.w.trash(disk)


@then('the Trash of "{disk:q}" is empty')
def t_trash_disk_empty(context, disk):
    assert not context.w.trash_files(disk)


@then("the Trash of the start disk is empty")
def t_trash_empty(context):
    assert not context.w.trash_files()


def the_item(context, source):
    found = [i for i in context.res.result["items"] if i["source"] == source]
    assert found, str(context.res)
    return found[0]


@then('the item "{source:q}" ends as "{state:q}"')
def t_item(context, source, state):
    assert the_item(context, source)["state"] == state, str(context.res)


@then('the item "{source:q}" is done and names nothing as lost')
def t_nothing_named(context, source):
    item = the_item(context, source)
    assert item["state"] == "done" and not item["notKept"], str(context.res)


@then('the item "{source:q}" is not done and has a reason')
def t_not_done(context, source):
    item = the_item(context, source)
    assert item["state"] in ("skipped", "failed") and item["reason"], str(context.res)


@then('the reason "{code:q}" is named')
def t_reason(context, code):
    assert code in context.said, context.said[-2000:]


@when('"{path:q}" is renamed to "{name:q}"')
def w_rename(context, path, name):
    go(context, request("rename", [path], name=name))


@then('the folder "{folder:q}" holds exactly "{name:q}"')
def t_exactly(context, folder, name):
    assert [p.name for p in context.w.p(folder).iterdir() if p.name != ".DS_Store"] == [name]


ODD = ["a b.txt", "-rf", "$(touch made-up).txt", "`touch made-up`", "quote\"'.txt", "line\nbreak.txt",
       "semi; touch made-up", "été \U0001F600.txt", "\u202egpj.exe", "tab\t.txt"]


@given('files with odd names in "{folder:q}"')
def g_odd(context, folder):
    for name in ODD:
        context.w.write(f"{folder}/{name}", "content of " + name)


@when('all of "{folder:q}" is planned as a copy to "{to:q}" and run')
def w_all_run(context, folder, to):
    go(context, request("copy", everything(context, folder), to))


@then('"{folder:q}" holds the same odd names and nothing else was made')
def t_odd(context, folder):
    import unicodedata
    nfc = lambda x: unicodedata.normalize("NFC", x)
    found = {nfc(p.name): p.read_bytes() for p in context.w.p(folder).iterdir() if p.name != ".DS_Store"}
    assert found == {nfc(n): ("content of " + n).encode() for n in ODD}, list(found)
    assert not any(k.split("/")[-1].startswith("made-up") for k in context.w.snapshot(hashes=False))


@when('"{path:q}" is duplicated')
def w_dup(context, path):
    go(context, request("duplicate", [path]))


@then('the folder "{folder:q}" holds 2 folders, each with "{name:q}"')
def t_two_folders(context, folder, name):
    found = [p for p in context.w.p(folder).iterdir() if p.is_dir()]
    assert len(found) == 2 and all((p / name).read_text() == "x" for p in found), found


@when('a new folder is made twice in "{folder:q}"')
def w_twice(context, folder):
    for _ in range(2):
        assert go(context, request("makeFolder", to=folder)).code == 0, str(context.res)


@then('"{folder:q}" holds 2 folders')
def t_two(context, folder):
    assert len([p for p in context.w.p(folder).iterdir() if p.is_dir()]) == 2


@then('the plan warns "{code:q}"')
def t_warns(context, code):
    assert code in [x.get("code") for x in context.plan["warnings"]], context.plan


@then("there are no temporary files")
def t_temps(context):
    no_temps(context.w)


@when('another program takes the name "{target:q}" while a copy of "{item:q}" to "{to:q}" waits')
def w_taken(context, target, item, to):
    s = context.w.session()
    plan = s.plan(request("copy", [item], to))
    s.held({"do": "run", "plan": plan, "pauseAt": "0"})
    context.w.write(target, "theirs")
    found, _ = s.command({"do": "continue"})
    assert found, s.text()[-2000:]
    context.res = type("R", (), {"result": found, "__str__": lambda self: str(found)})()


@then('every file of "{items:q}" is complete at its old place or on "{disk:q}"')
def t_complete(context, items, disk):
    for item in split(items):
        data = content(item, 30 * MB)
        places = [item, f"{disk}/{item.split('/')[-1]}"]
        assert any(context.w.there(p) and context.w.read(p) == data for p in places), item


@given('a copy of {mb:d} MB to "{disk:q}" is held halfway')
def g_held(context, mb, disk):
    hold_copy(context, copy_setup(1, mb=mb, disk=disk))


@when("another program appends to the source and the run goes on")
def w_append(context):
    with open(context.w.p("left/f0.bin"), "ab") as f:
        f.write(b"more" * 100000)
    context.full = content("left/f0.bin", 8 * MB) + b"more" * 100000
    found, _ = context.session.command({"do": "continue"})
    assert found, context.session.text()[-2000:]


@then("the source holds the appended content")
def t_appended(context):
    assert context.w.read("left/f0.bin") == context.full


@then("the final name is absent or holds the complete new content")
def t_final(context):
    assert not context.w.there("usb/in/f0.bin") or context.w.read("usb/in/f0.bin") == context.full


@when('"{victim:q}" is removed by another program between the plan and the run of a copy of "{items:q}" to "{to:q}"')
def w_removed(context, victim, items, to):
    plan = plan_ok(context.w, request("copy", split(items), to))
    context.w.p(victim).unlink()
    context.res = context.w.run(plan)
    assert context.res.code in (0, 1) and context.res.result, str(context.res)


@given("two files moved in a session")
def g_two_moved(context):
    context.w.write("left/a.txt", "a")
    context.w.write("left/b.txt", "b")
    context.w.mkdir("right")
    s = context.session = context.w.session()
    found, _ = s.run(s.plan(request("move", ["left/a.txt", "left/b.txt"], "right")))
    assert found and found["state"] == "finished", s.text()


@given("another program takes both old names")
def g_both_taken(context):
    context.w.write("left/a.txt", "other a")
    context.w.write("left/b.txt", "other b")
    context.before = context.w.user_snapshot()


@when("the undo is asked")
def w_undo_asked(context):
    context.undo_result, _ = context.session.command({"do": "undo"}, quiet=4)


@then('the session names "{one:q}" or "{other:q}"')
def t_session_names(context, one, other):
    context.session.close()
    text = context.session.text()
    assert one in text or other in text, text[-2000:]


@when("a put back to another disk is killed at every step and recovered")
def w_putback_sweep(context):
    w = context.w
    data = content("sweep", 4 * MB)

    def move_then_plan():
        w.clear()
        w.write("left/a.bin", data)
        w.mkdir("usb/in")
        plan = plan_ok(w, request("move", ["left/a.bin"], "usb/in"))
        assert w.run(plan).code == 0
        (entry,) = w.moves()
        r = w.cli("moves", "put-back", entry["id"])
        assert r.code == 0 and r.plan, str(r)
        return r.plan

    traced = w.run(move_then_plan(), trace=True)
    assert traced.code == 0 and traced.calls, str(traced)
    points = [c["n"] for c in traced.calls]
    points += [f"{c['n']}+{2 * MB}" for c in traced.calls if c["call"] == "copy"]
    context.faults = []
    for point in points:
        res = w.run(move_then_plan(), stop=point)
        if not res.killed:
            context.faults.append(f"{point}: not killed")
            continue
        rec = w.recover()
        if rec.code not in (0, 1):
            context.faults.append(f"{point}: recover ends with {rec.code}")
        complete = [p for p in ("left/a.bin", "usb/in/a.bin") if w.there(p) and w.read(p) == data]
        partial = [p for p in ("left/a.bin", "usb/in/a.bin") if w.there(p) and w.read(p) != data]
        if not complete or partial or w.temp_names():
            context.faults.append(f"{point}: complete {complete}, partial {partial}, temp {w.temp_names()}")


@then("the file was complete at its old or its new place every time, with no temporary file")
def t_sweep(context):
    assert not context.faults, "\n".join(context.faults)


# ---- own data -------------------------------------------------------------------
def move_a_file(context, name="a", now=None):
    context.w.write(f"left/{name}.txt", name)
    context.w.mkdir("right")
    plan = plan_ok(context.w, request("move", [f"left/{name}.txt"], "right"), now=now)
    res = context.w.run(plan, now=now)
    assert res.code == 0, str(res)
    return res


def moves_file(context):
    return context.w.p("state/moves.jsonl")


@given("a file was moved")
def g_moved(context):
    move_a_file(context)


@given('a file was moved at "{when:q}"')
def g_moved_at(context, when):
    old = os.environ.get("TZ")
    os.environ["TZ"] = "Europe/Brussels"
    try:
        move_a_file(context, now=when)
    finally:
        os.environ.pop("TZ") if old is None else os.environ.__setitem__("TZ", old)


@then("every line of state/moves.jsonl is JSON")
def t_jsonl(context):
    lines = moves_file(context).read_text().splitlines()
    assert lines
    for line in lines:
        json.loads(line)


@given("a move to another disk was killed halfway")
def g_killed_move(context):
    context.w.disk("usb")
    setup = copy_setup(1, action="move")
    n = nth_call(trace_of(context, setup), "copy", 1)
    plan = plan_ok(context.w, setup(context.w))
    assert context.w.run(plan, stop=f"{n}+{2 * MB}").killed
    assert list(context.w.p("state/journal").glob("*.jsonl")), "no journal after the kill, so this proves nothing"


@then("there is no journal left")
def t_journal(context):
    left = list(context.w.p("state/journal").glob("*.jsonl")) if context.w.there("state/journal") else []
    assert not left, left


@when("data check runs")
def w_check(context):
    context.res = context.w.cli("data", "check")


SETTINGS = "config/settings.json"


def settings_text(version):
    return json.dumps({"format": "werf.settings", "version": version, "xFuture": {"keep": "me-unknown"},
                       "entries": [{"id": "xUnknownSetting", "changed": "2026-12-23T10:00:00Z",
                                    "xField": "me-unknown-too"}]})


@given("a settings file of version {version:d} with unknown content")
def g_settings(context, version):
    context.original = settings_text(version).encode()
    context.w.write(SETTINGS, context.original)


@when("data check runs and a file is moved")
def w_check_move(context):
    context.check = context.w.cli("data", "check")
    context.moved = move_a_file(context)


@then("the settings file is byte for byte the same")
def t_same_settings(context):
    assert context.w.read(SETTINGS) == context.original


@then('data check names "{word:q}"')
def t_check_names(context, word):
    r = getattr(context, "check", None) or context.res
    assert word in r.text, str(r)


@then("data check says that the newer file is only read")
def t_newer(context):
    # 5.8 fixes no words: the report on version 99 must differ from the report on the same file as version 1.
    def report():
        r = context.w.cli("data", "check", now=TODAY)
        return r.code, r.out, r.err
    newer = report()
    context.w.write(SETTINGS, settings_text(1))
    current = report()
    context.w.write(SETTINGS, context.original)
    assert newer != current, f"data check says the same for version 99 and version 1: {newer}"
    said = (newer[1] + newer[2]).lower()
    assert any(w in said for w in ("newer", "read only", "readonly", "read-only", "read_only", "unsupported")), said


@then("the unknown content is still in the settings file")
def t_unknown(context):
    data = json.loads(context.w.read(SETTINGS))
    assert data["xFuture"] == {"keep": "me-unknown"}, data
    assert any(e.get("xField") == "me-unknown-too" for e in data["entries"]), data


@given("a half written settings file")
def g_half(context):
    context.original = settings_text(1)[:60].encode()
    context.w.write(SETTINGS, context.original)


@then("the move succeeded")
def t_moved(context):
    assert context.w.read("right/a.txt") == b"a"


@then("the half written text is still on disk, as the file or set aside")
def t_half_kept(context):
    files = [p for p in context.w.p("config").rglob("*") if p.is_file()]
    assert any(p.read_bytes() == context.original for p in files), files


@given("a settings file and a conflict copy of it")
def g_conflict(context):
    context.w.write(SETTINGS, settings_text(1))
    context.conflict = "config/settings (Sam's conflicted copy 2026-12-23).json"
    context.w.write(context.conflict, settings_text(1).replace("me-unknown", "other"))
    context.original = context.w.read(context.conflict)


@then("the conflict copy is unchanged")
def t_conflict(context):
    assert context.w.read(context.conflict) == context.original


@given("another program left a half written line at the end of state/moves.jsonl")
def g_half_line(context):
    with open(moves_file(context), "a") as f:
        f.write('{"id": "half')


@when("the list of recent moves is read")
def w_list(context):
    context.entries = context.w.moves()


@then("the move is in the list")
def t_in_list(context):
    assert any("right/a.txt" in json.dumps(e).replace("\\/", "/") for e in context.entries), context.entries


@given("another program added a field to the line in state/moves.jsonl")
def g_field(context):
    lines = moves_file(context).read_text().splitlines()
    first = json.loads(lines[0])
    first["xAddedLater"] = "keep-this"
    moves_file(context).write_text("\n".join([json.dumps(first)] + lines[1:]) + "\n")


@when("a second file is moved")
def w_second(context):
    move_a_file(context, "b")


@then("the added field is still in state/moves.jsonl")
def t_field(context):
    assert "keep-this" in moves_file(context).read_text()


@then('the list at "{now:q}" is the same in two time zones')
def t_zones(context, now):
    seen = []
    for zone in ("Pacific/Kiritimati", "America/Los_Angeles"):
        r = context.w.cli("moves", "list", now=now, env={**os.environ, "TZ": zone})
        assert r.code == 0 and r.lines, str(r)
        seen.append(r.lines)
    assert seen[0] == seen[1], seen
    assert "2027-03-28T00:30" in json.dumps(seen[0]), seen[0]


@then('the list at "{now:q}" has {count:d} entries')
def t_count(context, now, count):
    entries = context.w.moves(now=now, env={**os.environ, "TZ": "Europe/Brussels"})
    assert len(entries) == count, entries


@when('a copy of "{item:q}" to "{to:q}" runs with the network denied')
def w_offline(context, item, to):
    assert shutil.which("sandbox-exec"), "sandbox-exec is missing"
    plan = plan_ok(context.w, request("copy", [item], to))
    args = ["sandbox-exec", "-p", "(version 1)(allow default)(deny network*)"] + \
        context.w.argv(["run", context.w.put_json(plan)])
    p = subprocess.run(args, capture_output=True, cwd=context.w.root, timeout=120, stdin=subprocess.DEVNULL)
    assert p.returncode == 0, (p.returncode, p.stderr)


# ---- added after the suite review ----------------------------------------------
@when("both are put in the Trash and the Trash is emptied with --confirm")
def w_empty(context):
    assert go(context, request("trash", ["d/a.txt"])).code == 0, str(context.res)
    assert go(context, request("trash", ["usb/b.txt"])).code == 0, str(context.res)
    assert context.w.trash_files() and context.w.trash_files("usb")
    context.res = context.w.cli("trash", "empty", "--confirm")


@given('two files copied to "{disk:q}" in a session')
def g_two_copied(context, disk):
    context.w.write("left/a.txt", "a")
    context.w.write("left/b.txt", "b")
    s = context.session = context.w.session()
    found, _ = s.run(s.plan(request("copy", ["left/a.txt", "left/b.txt"], disk)))
    assert found and found["state"] == "finished", s.text()
    context.before = context.w.user_snapshot()


@given("another program takes the old name of one of them")
def g_one_taken(context):
    context.w.write("left/a.txt", "other a")
    context.before = context.w.user_snapshot()


@when('"{source:q}" replaces "{target:q}" in a session and is undone')
def w_replace_undo(context, source, target):
    before = context.w.user_snapshot()
    context.before_right = {k: v for k, v in before.items() if k.split("/")[0] == "right"}
    s = context.w.session()
    plan = s.plan(request("copy", [source], "right"))
    found, _ = s.run(plan, {str(x["n"]): "replace" for x in plan["steps"] if x.get("clash")})
    assert found and found["state"] == "finished", s.text()
    assert context.w.user_snapshot() != before
    found, _ = s.command({"do": "undo"})
    assert found, s.text()[-2000:]
    s.close()


@then('the folder "right" is as before the replace')
def t_right(context):
    now = {k: v for k, v in context.w.user_snapshot().items() if k.split("/")[0] == "right"}
    assert now == context.before_right, now


@when("two runs are sent to one session without waiting")
def w_two_runs(context):
    s = context.w.session()
    plans = [s.plan(request("copy", [f"left/{n}.txt"], "right")) for n in "ab"]
    for plan in plans:
        s.send({"do": "run", "plan": plan})
    for _ in plans:
        s.until(("result",), quiet=30)
    code, text = s.close()
    assert code == 0, text[-2000:]
    assert len([x for x in s.lines if x.get("type") == "result"]) == 2, text[-2000:]


@then("the state folder has rights 0700")
def t_rights(context):
    mode = context.w.p("state").stat().st_mode & 0o777
    assert mode == 0o700, oct(mode)


@when("an undo of a move of 3 files is killed at every step and recovered")
def w_undo_sweep(context):
    w = context.w
    names = [f"f{i}.bin" for i in range(3)]
    data = {n: content("undo-" + n, MB) for n in names}

    def moved(extra):
        w.clear()
        for n in names:
            w.write(f"left/{n}", data[n])
        w.mkdir("usb/in")
        s = w.session()
        found, _ = s.run(s.plan(request("move", [f"left/{n}" for n in names], "usb/in")))
        assert found and found["state"] == "finished", s.text()
        s.send({"do": "undo", **extra})
        return s

    s = moved({"trace": True})
    s.until(("result",), quiet=10)
    calls = [x for x in s.lines if x.get("type") == "call"]
    s.close()
    assert calls, "--trace listed no calls for the undo"
    journal = min((c["n"] for c in calls if c["call"] == "journal"), default=None)
    assert journal is not None, calls
    points = [c["n"] for c in calls]
    points += [f"{c['n']}+{MB // 2}" for c in calls if c["call"] == "copy"]
    context.faults = []
    for point in points:
        s = moved({"stopAfter": str(point)})
        s.until((), quiet=30)
        if s.proc.wait(timeout=30) not in (137, -9):
            context.faults.append(f"{point}: not killed")
            continue
        rec = w.recover()
        if rec.code not in (0, 1):
            context.faults.append(f"{point}: recover ends with {rec.code}")
        named = strings_of(rec)
        for n in names:
            places = [p for p in (f"left/{n}", f"usb/in/{n}") if w.there(p)]
            if not places or any(w.read(p) != data[n] for p in places):
                context.faults.append(f"{point}: {n} is at {places}, missing or partial")
            # from the flushed journal of the undo on, what did not go back is named
            if int(str(point).split("+")[0]) >= journal and places == [f"usb/in/{n}"] \
                    and not any(n in x for x in named):
                context.faults.append(f"{point}: {n} was not undone and is not named")
        if w.temp_names():
            context.faults.append(f"{point}: temporary files {w.temp_names()}")


@then("every file was complete at one place each time, and the items not undone were named")
def t_undo_sweep(context):
    assert not context.faults, "\n".join(context.faults[:25])


@then('the undo names "{name:q}" as not undone, with a reason')
def t_blocked_listed(context, name):
    found = context.undo_result
    assert found, context.session.text()[-2000:]
    listed = [i for i in found.get("items", [])
              if any(str(i.get(k) or "").endswith(name) for k in ("source", "target"))]
    assert listed and all(i.get("state") != "done" and i.get("reason") for i in listed), found


@when("the undo is asked again, with confirm")
def w_undo_confirm(context):
    found, _ = context.session.command({"do": "undo", "confirm": True}, quiet=4)
    assert found, context.session.text()[-2000:]


@then('the copies on "{disk:q}" are gone and the originals are unchanged')
def t_copies_gone(context, disk):
    for name in ("a", "b"):
        assert not context.w.there(f"{disk}/{name}.txt"), name
        assert context.w.read(f"left/{name}.txt") == name.encode()


@when("a replace by an empty file on exFAT is killed at every step, with and without a Trash")
def w_empty_replace(context):
    context.faults, context.total = sweep(context.w, ["empty-copy", "empty-move"], EXFAT_DISKS)


@then("the old file and the empty one were never lost, and no temporary name was left")
def t_empty_replace(context):
    assert context.total and not context.faults, "\n".join(context.faults[:25])


@then('every file under its final name on "{disk:q}" is complete, as large as {mb:d} MB')
def t_complete_finals(context, disk, mb):
    base = context.w.p(disk)
    for p in base.rglob("*.bin"):
        rel = p.relative_to(base).parts
        if any(part.startswith(".") for part in rel):
            continue
        assert p.stat().st_size == mb * MB, f"{p} is not complete"
        if context.w.there(f"left/{p.name}"):
            assert p.read_bytes() == context.w.read(f"left/{p.name}"), f"{p} differs from its source"


@then("an item that ends as done stands under its final name, else it has a reason")
def t_state_on_disk(context):
    results = [x for x in context.session.lines if isinstance(x, dict) and x.get("type") == "result"]
    assert results, context.session.text()[-2000:]
    for item in results[-1].get("items", []):
        if item.get("state") == "done":
            assert item.get("target") and context.w.there(item["target"]), f"done, but no file: {item}"
        else:
            assert item.get("reason"), item


@then('the Trash holds, as one item, a folder with "{name:q}" that holds "{text:q}"')
def t_trash_folder(context, name, text):
    folders = [p for p in context.w.trash() if p.is_dir()]
    assert any((p / name).is_file() and (p / name).read_text() == text for p in folders), context.w.trash()
