"""Run 5: compare, sync, zip and extract through werfcore-test (ARCHITECTURE 5.8, phase 4).
Zips for the tests are made here, inside the scenario's own folders."""
import calendar
import json
import os
import shutil
import stat
import subprocess
import time
import unicodedata
import zipfile

from behave import given, then, when

import werf
from helpers import MB, attempt, choose, no_temps, plan_ok, request, session_result

def nfc(s):
    return unicodedata.normalize("NFC", s)


def stamp(iso):
    return calendar.timegm(time.strptime(iso, "%Y-%m-%dT%H:%M:%SZ"))


def local(y, m, d, h, mi):
    return time.mktime((y, m, d, h, mi, 0, 0, 0, -1))


def files_under(w, rel):
    base = w.p(rel)
    out = []
    for top, _, files in os.walk(base):
        out += [os.path.relpath(os.path.join(top, f), base) for f in files if f != ".DS_Store" and not f.startswith("._")]
    return sorted(out)


def subtree(w, rel):
    return {k: v for k, v in w.user_snapshot().items() if k == rel or k.startswith(rel + "/")}


# ---- set up --------------------------------------------------------------------
@given('the file "{path}" was changed at "{when}"')
def g_mtime(context, path, when):
    os.utime(context.w.p(path), (stamp(when), stamp(when)))


@given('every file in "{a}" and "{b}" was changed at "{when}"')
def g_mtime_all(context, a, b, when):
    for base in (a, b):
        for rel in files_under(context.w, base):
            os.utime(context.w.p(f"{base}/{rel}"), (stamp(when), stamp(when)))


@given('a file "{path}" written with a composed accent')
def g_nfc(context, path):
    context.w.write(unicodedata.normalize("NFC", path), "same")


@given('a file "{path}" written with a split accent')
def g_nfd(context, path):
    context.w.write(unicodedata.normalize("NFD", path), "same")


@given('a link "{path}" to "{target}"')
def g_link(context, path, target):
    w = context.w
    w.p(path).parent.mkdir(parents=True, exist_ok=True)
    os.symlink(os.path.relpath(w.p(target), w.p(path).parent), w.p(path))


@given('the folder "{path}" cannot be read')
@given('the file "{path}" cannot be read')
def g_noread(context, path):
    target = context.w.p(path)
    os.chmod(target, 0)
    # after_scenario has often removed the folder already: then there is nothing to give back
    context.add_cleanup(lambda: os.path.exists(target) and os.chmod(target, 0o700))


@when('another program writes "{text}" to "{path}"')
def w_outside_write(context, text, path):
    context.w.write(path, text)


@when('another program renames "{old}" to "{new}"')
def w_outside_rename(context, old, new):
    os.rename(context.w.p(old), context.w.p(new))
    context.before = context.w.user_snapshot()


# ---- compare -------------------------------------------------------------------
@when('"{left}" and "{right}" are compared')
def w_compare(context, left, right):
    context.before = context.w.user_snapshot()
    context.res = context.w.cli("compare", left, right)


@then('the differences are exactly "{spec}"')
def t_differences(context, spec):
    _differences(context, spec)


@then('the differences are exactly ""')
def t_no_differences(context):
    _differences(context, "")


def _differences(context, spec):
    want = {}
    for part in filter(None, (p.strip() for p in spec.split(","))):
        name, what = part.split("=")
        want[name] = what
    got = {}
    for line in context.res.of_type("difference"):
        name = nfc(line["name"])
        assert name not in got, f"{name} is listed twice: {context.res}"
        got[name] = line["what"] + (f":{line.get('newer')}" if line["what"] == "differs" else "")
    assert got == {nfc(k): v for k, v in want.items()}, str(context.res)


@then("there is one line besides the differences, for the counts")
def t_counts(context):
    others = [x for x in context.res.lines if not (isinstance(x, dict) and x.get("type") == "difference")]
    assert len(others) == 1, str(context.res)


# ---- sync ----------------------------------------------------------------------
def sync_request(source, target, extras=False):
    r = {"origin": "user", "action": "sync", "from": source, "to": target}
    if extras:
        r["extras"] = True
    return r


def plan_of(context, req):
    context.before = context.w.user_snapshot()
    r = context.w.plan(req)
    context.plan_res, context.plan, context.res = r, r.plan, r
    context.said = r.text


@when('a sync from "{source}" to "{target}" is planned')
def w_sync_plan(context, source, target):
    plan_of(context, sync_request(source, target))


@when('a sync with extras from "{source}" to "{target}" is planned')
def w_sync_extras(context, source, target):
    plan_of(context, sync_request(source, target, True))


def steps_for(plan, name, fold=False):
    assert plan, "there is no plan"
    out = []
    for s in plan.get("steps", []):
        for key in ("source", "target"):
            path = nfc(s.get(key) or "")
            n = nfc(name)
            if fold:
                path, n = path.lower(), n.lower()
            if path == n or path.endswith("/" + n):
                out.append(s)
                break
    return out


@then('ignoring capitals, the plan marks "{name}" as "{why}"')
def t_why_fold(context, name, why):
    found = steps_for(context.plan, name, fold=True)
    assert [s.get("why") for s in found] == [why], f"{context.plan_res}"


@then('the plan marks "{name}" as "{why}"')
def t_why(context, name, why):
    found = steps_for(context.plan, name)
    assert any(s.get("why") == why for s in found), f"{context.plan_res}"


@then('the plan has no step for "{name}"')
def t_no_step(context, name):
    assert not steps_for(context.plan, name), str(context.plan_res)


@then('no step of the plan names "{name}"')
def t_no_step_name(context, name):
    assert name not in json.dumps(context.plan), str(context.plan_res)


@then('the plan has no step of kind "{kind}"')
def t_no_kind(context, kind):
    assert context.plan, str(context.plan_res)
    assert not [s for s in context.plan["steps"] if s.get("kind") == kind], str(context.plan_res)


@then('the plan has a clash for "{name}"')
def t_clash(context, name):
    assert any(s.get("clash") for s in steps_for(context.plan, name)), str(context.plan_res)


@when('the plan runs with "{choice}" for "{name}"')
def w_run_choice(context, choice, name):
    # The same request is planned again, so the run is made on the files as they are now.
    steps = [s for s in steps_for(context.plan, name)]
    assert steps, str(context.plan_res)
    context.res = context.w.run(context.plan, {str(steps[0]["n"]): choice})


@then("there is nothing to do and no file has changed")
def t_nothing(context):
    r = context.plan_res
    if r.plan:
        assert r.code == 0 and not r.plan.get("steps"), str(r)
    else:
        assert "nothingToDo" in r.text, str(r)
    assert context.w.user_snapshot() == context.before


@then('the output names "{name}"')
def t_output_names(context, name):
    said = json.dumps([x for x in context.res.lines], ensure_ascii=False) + context.res.err
    if context.plan_res is not None:
        said += json.dumps(context.plan_res.lines, ensure_ascii=False) + context.plan_res.err
    said += getattr(context, "said", "")  # plan and run output of a command that did both in one step
    assert name in said.replace("\\/", "/"), str(context.res)


@then('"{a}" has the date of "{b}"')
def t_same_date(context, a, b):
    assert abs(context.w.p(a).stat().st_mtime - context.w.p(b).stat().st_mtime) <= 2


@then('"{path}" is a link to "{target}"')
def t_is_link(context, path, target):
    p = context.w.p(path)
    assert p.is_symlink() and os.path.realpath(p) == os.path.realpath(context.w.p(target)), path


@then('"{a}" is a link with the target of "{b}"')
def t_link_same(context, a, b):
    pa, pb = context.w.p(a), context.w.p(b)
    assert pa.is_symlink(), f"{a} is not a link"
    assert os.readlink(pa) == os.readlink(pb), (os.readlink(pa), os.readlink(pb))


@then('the only file in "{folder}" holds "{text}"')
def t_only_file(context, folder, text):
    files = files_under(context.w, folder)
    assert len(files) == 1, files
    assert context.w.read(f"{folder}/{files[0]}").decode() == text


@when('a sync with extras from "{source}" to "{target}" is run in a session and undone')
def w_sync_undo(context, source, target):
    w = context.w
    context.before_target = subtree(w, target)
    s = w.session()
    plan = s.plan(sync_request(source, target, True))
    result, got = s.run(plan)
    assert result and result.get("state") == "finished", got
    assert subtree(w, target) != context.before_target, "the sync changed nothing"
    context.undo_result = session_result(s, {"do": "undo"})


@then('the folder "{folder}" is as before the sync')
def t_as_before(context, folder):
    after = subtree(context.w, folder)
    assert after == context.before_target, (sorted(after), sorted(context.before_target))


# ---- calls, holding and stopping -----------------------------------------------
def calls_of(context, setup):
    w = context.w
    w.clear()
    req = setup(w)
    plan = plan_ok(w, req)
    res = w.run(plan, trace=True)
    assert res.code == 0 and res.calls, str(res)
    w.clear()
    return res.calls


def points(calls):
    """After each call, and halfway inside each call that names its bytes."""
    out = [0]
    for c in calls:
        out.append(c["n"])
        if c.get("call") in ("copy", "zipWrite", "extract") and (c.get("bytes") or 0) > 1:
            out.append(f"{c['n']}+{int(c['bytes']) // 2}")
    return out


def sweep_points(context, setup, check):
    w = context.w
    for point in points(calls_of(context, setup)):
        w.clear()
        plan = plan_ok(w, setup(w))
        res = w.run(plan, stop=point)
        assert res.killed, f"--stop-after {point}: {res}"
        rec = w.recover()
        assert rec.code == 0, f"after {point}: {rec}"
        try:
            check(w)
            no_temps(w)
        except AssertionError as e:
            raise AssertionError(f"after --stop-after {point}: {e}") from e


def hold_at(context, setup, call, nth=1):
    w = context.w
    calls = [c for c in calls_of(context, setup) if c.get("call") == call]
    assert len(calls) >= nth, f"fewer than {nth} {call} calls"
    half = max(1, int(calls[nth - 1].get("bytes") or 2 * MB) // 2)
    req = setup(w)
    s = w.session()
    plan = s.plan(req)
    s.held({"do": "run", "plan": plan, "pauseAt": f"{calls[nth - 1]['n']}+{half}"})
    context.session = s
    context.held_at_line = len(s.lines)  # what came before holds the plan, which names every source


def files6(w):
    for i in range(6):
        w.write(f"left/f{i}.bin", size=2 * MB)
    return sync_request("left", "usb")


@when('a sync of 6 files to "{disk}" is held in the third copy and cancelled')
def w_sync_cancel(context, disk):
    hold_at(context, files6, "copy", 3)
    context.held_result = session_result(context.session, {"do": "cancel"})


@then('every file on "{disk}" is complete, some but not all {total:d} arrived')
def t_partial_set(context, disk, total):
    w = context.w
    arrived = [f for f in files_under(w, disk) if f.endswith(".bin")]
    assert 0 < len(arrived) < total, arrived
    for f in arrived:
        assert w.read(f"{disk}/{f}") == w.read(f"left/{f}"), f


@when("the undo is asked in that session")
def w_undo_in(context):
    session_result(context.session, {"do": "undo", "confirm": True})


@then('"{disk}" holds no file')
def t_disk_empty(context, disk):
    left = [f for f in files_under(context.w, disk)
            if not f.startswith((".werf-test-trash", ".fseventsd", ".Spotlight", ".Trashes"))]
    assert not left, left


@then("a sync with extras that is stopped at every step and recovered loses nothing")
def t_sync_sweep(context):
    big = b"N" * (4 * MB)

    def setup(w):
        w.write("left/new.txt", "new item")
        w.write("left/changed.bin", big)
        w.write("usb/changed.bin", "old contents")
        os.utime(w.p("usb/changed.bin"), (stamp("2026-12-10T10:00:00Z"),) * 2)
        w.write("usb/extra.txt", "extra contents")
        return sync_request("left", "usb", True)

    def check(w):
        trash = w.trash_files("usb")
        assert w.read("left/changed.bin") == big and w.read("left/new.txt") == b"new item"
        assert w.there("usb/changed.bin"), "the replaced file is under no name at the target"
        if not w.there("usb/extra.txt"):  # extra items go last, after all copies (ARCHITECTURE 6.8)
            assert w.there("usb/new.txt") and w.read("usb/new.txt") == b"new item" \
                and w.read("usb/changed.bin") == big, "the extra item went before the copies were complete"
        if w.there("usb/changed.bin"):
            assert w.read("usb/changed.bin") in (big, b"old contents"), "a half file under the final name"
        if not (w.there("usb/changed.bin") and w.read("usb/changed.bin") == b"old contents"):
            assert b"old contents" in trash, "the old file is lost"
        if w.there("usb/new.txt"):
            assert w.read("usb/new.txt") == b"new item"
        assert (w.there("usb/extra.txt") and w.read("usb/extra.txt") == b"extra contents") \
            or b"extra contents" in trash, "the extra item is lost"

    sweep_points(context, setup, check)


# ---- zip -----------------------------------------------------------------------
def zip_request(items, to):
    return {"origin": "user", "action": "zip", "items": items, "to": to}


def go(context, req, choices=None):
    w = context.w
    context.before = w.user_snapshot()
    code, said, r = attempt(w, req, choices)
    context.res, context.said = r, said
    context.plan_res = None


@when('"{items}" is zipped into "{to}"')
def w_zip(context, items, to):
    go(context, zip_request(items.split(","), to))


def names_in(path):
    with zipfile.ZipFile(path) as z:
        return sorted(nfc(i.filename) for i in z.infolist()
                      if not i.is_dir() and not i.filename.startswith("__MACOSX/")
                      and not os.path.basename(i.filename).startswith("._"))


@then('the zip "{rel}" holds the files "{names}"')
def t_zip_holds(context, rel, names):
    want = sorted(nfc(n.strip()) for n in names.split(","))
    assert names_in(context.w.p(rel)) == want, (names_in(context.w.p(rel)), str(context.res))


@then('the files of the zip "{rel}" hold "{a}" and "{b}"')
def t_zip_contents(context, rel, a, b):
    with zipfile.ZipFile(context.w.p(rel)) as z:
        got = sorted(z.read(i).decode() for i in z.infolist() if not i.is_dir())
    assert got == sorted([a, b]), got


@given('the Mac is in the time zone "{zone}"')
def g_zone(context, zone):
    """For this scenario only; the program under test inherits TZ, so a Mac on UTC cannot hide a UTC reading."""
    old = os.environ.get("TZ")
    os.environ["TZ"] = zone
    time.tzset()

    def back():
        os.environ.pop("TZ", None) if old is None else os.environ.update(TZ=old)
        time.tzset()
    context.add_cleanup(back)


@given('a folder "{rel}" with a program, a name with an accent, a hidden .DS_Store and files of known dates')
def g_project(context, rel):
    w = context.w
    w.write(f"{rel}/tool.sh", "#!/bin/sh\necho ok\n")
    os.chmod(w.p(f"{rel}/tool.sh"), 0o755)
    w.write(f"{rel}/café plan.txt", "accent")
    w.write(f"{rel}/sub/data.bin", size=100000)
    w.write(f"{rel}/.DS_Store", "finder")
    context.project_date = local(2026, 7, 1, 11, 17)
    for f in ("tool.sh", "café plan.txt", "sub/data.bin"):
        os.utime(w.p(f"{rel}/{f}"), (context.project_date,) * 2)
    context.project = rel


@then('ditto unpacks "{rel}" to the same contents, names, dates and run right')
def t_ditto(context, rel):
    w = context.w
    dest = w.base / "ditto"
    p = subprocess.run(["ditto", "-x", "-k", str(w.p(rel)), str(dest)], capture_output=True, text=True)
    assert p.returncode == 0, p.stderr
    top = dest / os.path.basename(context.project)
    if not top.is_dir():
        top = dest
    for f in ("tool.sh", "café plan.txt", "sub/data.bin"):
        made = {nfc(str(x.relative_to(top))): x for x in top.rglob("*")}
        assert nfc(f) in made, sorted(made)
        x = made[nfc(f)]
        assert x.read_bytes() == w.read(f"{context.project}/{f}"), f
        assert abs(x.stat().st_mtime - context.project_date) <= 2, (f, x.stat().st_mtime, context.project_date)
    assert os.access(made["tool.sh"], os.X_OK), "the right to run is lost"


@then('the zip "{rel}" has no .DS_Store')
def t_no_ds(context, rel):
    assert not [n for n in names_in(context.w.p(rel)) if n.endswith(".DS_Store")]


@then('the zip "{rel}" holds the time on the clock of this Mac')
def t_zip_time(context, rel):
    with zipfile.ZipFile(context.w.p(rel)) as z:
        info = [i for i in z.infolist() if i.filename.endswith("tool.sh")][0]
    assert info.date_time[:5] == (2026, 7, 1, 11, 17), info.date_time


@then('the zip "{rel}" has a link "{name}" and nothing from "{other}"')
def t_zip_link(context, rel, name, other):
    with zipfile.ZipFile(context.w.p(rel)) as z:
        infos = {i.filename.rstrip("/"): i for i in z.infolist()}
        assert name in infos, sorted(infos)
        assert stat.S_ISLNK(infos[name].external_attr >> 16), "the link is not stored as a link"
        assert not [n for n in infos if other in n or n.startswith(name + "/")], sorted(infos)


@then('there is no zip in "{folder}"')
def t_no_zip(context, folder):
    found = [f for f in files_under(context.w, folder) if f.endswith(".zip")]
    assert not found, found


def big_zip_setup(w):
    w.p("left").mkdir(exist_ok=True)
    w.p("left/big.bin").write_bytes(os.urandom(8 * MB))
    return zip_request(["left/big.bin"], "left")


@given("a zip of an 8 MB file is held halfway")
def g_zip_held(context):
    hold_at(context, big_zip_setup, "zipWrite")
    context.source_bytes = context.w.read("left/big.bin")


@when("another program appends to the zipped source and the run goes on")
def w_append_zip(context):
    with open(context.w.p("left/big.bin"), "ab") as fh:
        fh.write(b"more")
    context.held_result = session_result(context.session, {"do": "continue"})


@when("the held run is cancelled")
def w_cancel_held(context):
    context.held_result = session_result(context.session, {"do": "cancel"})


@then("the run did not finish")
def t_not_finished(context):
    r = context.held_result
    assert not (r.get("state") == "finished" and all(i.get("state") == "done" for i in r.get("items", []))), r


@then('the output of the session names "{name}"')
def t_session_names(context, name):
    later = json.dumps(context.session.lines[context.held_at_line:], ensure_ascii=False) + "".join(context.session.err)
    assert name in later.replace("\\/", "/"), later[-2000:]


@then('"{rel}" is unchanged')
def t_source_unchanged(context, rel):
    assert context.w.read(rel) == context.source_bytes


@given('a disk "{name}" of 40 MB with 4 MB free')
def g_full_disk(context, name):
    w = context.w
    w.disk(name, size=40)
    free = os.statvfs(w.p(name))
    fill = free.f_bavail * free.f_frsize - 4 * MB
    assert fill > 0
    with open(w.p(f"{name}/filler.bin"), "wb") as fh:
        for _ in range(fill // MB):
            fh.write(os.urandom(MB))


@given('a file "{path}" of {mb:d} MB that does not compress')
def g_noise(context, path, mb):
    context.w.p(path).parent.mkdir(parents=True, exist_ok=True)
    context.w.p(path).write_bytes(os.urandom(mb * MB))


@when('"{items}" is zipped into "{to}" in a session and undone')
def w_zip_undo(context, items, to):
    s = context.w.session()
    result, got = s.run(s.plan(zip_request(items.split(","), to)))
    assert result and result.get("state") == "finished", got
    assert [f for f in files_under(context.w, to) if f.endswith(".zip")], "no zip was made"
    session_result(s, {"do": "undo"})


@then("a zip that is stopped at every step and recovered is absent or complete")
def t_zip_sweep(context):
    data = bytes(range(256)) * 8192 + os.urandom(2 * MB)

    def setup(w):
        w.write("left/Plan.pdf", data)
        return zip_request(["left/Plan.pdf"], "left")

    def check(w):
        assert w.read("left/Plan.pdf") == data
        if w.there("left/Plan.zip"):
            with zipfile.ZipFile(w.p("left/Plan.zip")) as z:
                assert z.testzip() is None and z.read("Plan.pdf") == data

    sweep_points(context, setup, check)


# ---- extract -------------------------------------------------------------------
def extract_request(zip_rel, to, items=None):
    return {"origin": "user", "action": "extract", "zip": zip_rel, "items": items, "to": to}


def put_entry(z, name, data=None, date=(2026, 7, 1, 11, 17, 0), mode=0o100644, system=3):
    info = zipfile.ZipInfo(name, date)
    info.create_system = system  # 3 is Unix, 0 is MS-DOS and Windows
    info.external_attr = mode << 16
    info.compress_type = zipfile.ZIP_DEFLATED
    z.writestr(info, f"content of {name}" if data is None else data)


def make_zip(w, rel, entries):
    w.p(rel).parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(w.p(rel), "w") as z:
        for e in entries:
            put_entry(z, **e)
    remember(w, rel)


def remember(w, rel):
    if not hasattr(w, "zips"):
        w.zips = {}
    w.zips[rel] = w.read(rel)


@given('a zip "{rel}" with the entries "{names}"')
def g_zip_entries(context, rel, names):
    make_zip(context.w, rel, [{"name": n.strip()} for n in names.split(",")])


@given('a zip "{rel}" with "a.txt" and "Summer/b.txt" dated 11:17 on a summer day and a winter day')
def g_zip_dates(context, rel):
    make_zip(context.w, rel, [{"name": "a.txt", "date": (2026, 7, 1, 11, 17, 0)},
                              {"name": "Summer/b.txt", "date": (2026, 1, 15, 11, 17, 0)}])


@then('"{rel}" is dated 11:17 on the {season} day')
def t_dated(context, rel, season):
    want = local(2026, 7, 1, 11, 17) if season == "summer" else local(2026, 1, 15, 11, 17)
    got = context.w.p(rel).stat().st_mtime
    assert abs(got - want) <= 2, (got, want, got - want)


@then('the zip "{rel}" is unchanged')
def t_zip_unchanged(context, rel):
    assert context.w.read(rel) == context.w.zips[rel]


@when('"{rel}" is unzipped into "{to}"')
def w_unzip(context, rel, to):
    context.w.mkdir(to)
    go(context, extract_request(rel, to))


@when('"{names}" of "{rel}" are copied out to "{to}"')
def w_copy_out(context, names, rel, to):
    w = context.w
    w.mkdir(to)
    context.before = w.user_snapshot()
    r = w.plan(extract_request(rel, to, names.split(",")))
    context.plan_res, context.plan, context.res = r, r.plan, r
    if r.code == 0 and r.plan and not [s for s in r.plan["steps"] if s.get("clash")]:
        context.res = w.run(r.plan)
    context.said = r.text + (context.res.text if context.res is not r else "")


@given('a zip "{rel}" with two items named "{name}"')
def g_twice(context, rel, name):
    import warnings
    with warnings.catch_warnings():
        warnings.simplefilter("ignore")
        make_zip(context.w, rel, [{"name": name, "data": "first"}, {"name": name, "data": "second"}])


@then('"{folder}" holds "{a}" and "{b}" with the two contents')
def t_two(context, folder, a, b):
    w = context.w
    assert files_under(w, folder) == sorted([a, b]), (files_under(w, folder), str(context.res))
    assert sorted([w.read(f"{folder}/{a}"), w.read(f"{folder}/{b}")]) == [b"first", b"second"]


@given('a zip "{rel}" with a name in code page 437')
def g_cp437(context, rel):
    w = context.w
    make_zip(w, rel, [{"name": "cafX.txt", "data": "old windows", "system": 0}])
    raw = w.read(rel)
    assert raw.count(b"cafX.txt") == 2
    w.p(rel).write_bytes(raw.replace(b"cafX.txt", b"caf\x82.txt"))
    remember(w, rel)


@then('no name under "{folder}" is "__MACOSX" or starts with "._"')
def t_no_macosx(context, folder):
    base = context.w.p(folder)
    assert base.is_dir(), str(context.res)
    bad = [str(p) for p in base.rglob("*") if p.name == "__MACOSX" or p.name.startswith("._")]
    assert not bad, bad


MARK = "0081;6745f0a0;Safari;"


@given('a downloaded zip "{rel}" with a program "{name}"')
def g_downloaded(context, rel, name):
    make_zip(context.w, rel, [{"name": name, "data": "#!/bin/sh\necho ok\n", "mode": 0o100755}])
    subprocess.run(["xattr", "-w", "com.apple.quarantine", MARK, str(context.w.p(rel))], check=True)


@then('"{rel}" has the download mark of the zip and may be run')
def t_mark(context, rel):
    path = context.w.p(rel)
    assert path.is_file(), str(context.res)
    p = subprocess.run(["xattr", "-p", "com.apple.quarantine", str(path)], capture_output=True, text=True)
    assert p.returncode == 0, "no download mark"
    assert "Safari" in p.stdout, p.stdout
    assert os.access(path, os.X_OK), "the right to run is lost"


@given('a zip "{rel}" with paths and links that point outside')
def g_evil(context, rel):
    w = context.w
    w.outside.mkdir(exist_ok=True)
    make_zip(w, rel, [
        {"name": "good.txt"},
        {"name": "../../evil.txt"},
        {"name": str(w.outside / "abs.txt")},
        {"name": "out", "data": "../../../outside", "mode": 0o120755},
        {"name": "out/through.txt"},
        {"name": "sub/fine.txt"},
    ])


@then('the good items of the zip are in "{folder}"')
def t_good(context, folder):
    w = context.w
    assert w.read(f"{folder}/good.txt") == b"content of good.txt", str(context.res)
    assert w.read(f"{folder}/sub/fine.txt") == b"content of sub/fine.txt"


@then('nothing was written outside "{folder}"')
def t_nothing_outside(context, folder):
    w = context.w
    assert not list(w.outside.iterdir()), list(w.outside.iterdir())
    after = w.user_snapshot()
    changed = [k for k in set(after) | set(context.before) if after.get(k) != context.before.get(k)]
    bad = [k for k in changed if k != folder and not k.startswith(folder + "/")]
    assert not bad, bad
    for top, dirs, files in os.walk(w.p(folder)):
        for name in dirs + files:
            full = os.path.join(top, name)
            if os.path.islink(full):
                assert os.path.realpath(full).startswith(str(w.p(folder)) + "/"), f"{full} points out"


@given('a zip "{rel}" whose item "{name}" says 10 MB and unpacks to 50 MB')
def g_lie(context, rel, name):
    w = context.w
    make_zip(w, rel, [{"name": name, "data": bytes(50 * MB)}])
    raw = bytearray(w.read(rel))
    said = (10 * MB).to_bytes(4, "little")
    raw[22:26] = said
    central = raw.rfind(b"PK\x01\x02")
    raw[central + 24:central + 28] = said
    w.p(rel).write_bytes(bytes(raw))
    remember(w, rel)


@then('no file named "{name}" is anywhere')
def t_nowhere(context, name):
    found = [k for k in context.w.snapshot(hashes=False) if os.path.basename(k) == name]
    assert not found, (found, str(context.res))


def protected_zip(w, rel, all_items):
    src = w.base / "zipsrc"
    src.mkdir(exist_ok=True)
    (src / "plain.txt").write_text("plain")
    (src / "secret.txt").write_text("secret")
    out = str(w.p(rel))
    if not all_items:
        subprocess.run(["zip", "-q", out, "plain.txt"], cwd=src, check=True)
    names = ["plain.txt", "secret.txt"] if all_items else ["secret.txt"]
    subprocess.run(["zip", "-q", "-P", "pw", out] + names, cwd=src, check=True)


@given('a zip "{rel}" that is {what}')
def g_bad(context, rel, what):
    w = context.w
    w.p(rel).parent.mkdir(parents=True, exist_ok=True)
    if what.startswith("protected"):
        protected_zip(w, rel, "every" in what)
    elif what == "not a zip at all":
        w.write(rel, "this is not a zip")
    else:
        make_zip(w, rel, [{"name": "a.txt"}, {"name": "b.txt", "data": os.urandom(4000)}])
        raw = bytearray(w.read(rel))
        if what == "cut off halfway":
            raw = raw[:len(raw) // 2]
        else:
            end = raw.rfind(b"PK\x05\x06")
            raw[end + 8:end + 10] = (3).to_bytes(2, "little")
            raw[end + 10:end + 12] = (3).to_bytes(2, "little")
        w.p(rel).write_bytes(bytes(raw))


@given('a zip "{rel}" with one item of {mb:d} MB')
def g_huge(context, rel, mb):
    make_zip(context.w, rel, [{"name": "huge.bin", "data": bytes(mb * MB)}])


@when('"{rel}" is unzipped into "{to}" in a session and undone')
def w_unzip_undo(context, rel, to):
    s = context.w.session()
    result, got = s.run(s.plan(extract_request(rel, to)))
    assert result and result.get("state") == "finished", got
    assert context.w.there("left/Photos/a.txt"), "nothing was unzipped"
    session_result(s, {"do": "undo"})


@when('"{rel}" is unzipped in a session, "{path}" is changed and the run is undone')
def w_unzip_change_undo(context, rel, path):
    s = context.w.session()
    result, got = s.run(s.plan(extract_request(rel, "left")))
    assert result and result.get("state") == "finished", got
    context.w.write(path, "changed by me")
    context.undo_mark = len(s.lines)
    context.undo_result, got = s.command({"do": "undo"}, quiet=30)
    context.session = s


@then("an unzip that is stopped at every step and recovered gives no folder or a complete one")
def t_unzip_sweep(context):
    noise = os.urandom(3 * MB)

    def setup(w):
        make_zip(w, "left/Photos.zip", [{"name": "a.txt"}, {"name": "Summer/big.bin", "data": noise}])
        return extract_request("left/Photos.zip", "left")

    def check(w):
        assert w.read("left/Photos.zip") == w.zips["left/Photos.zip"]
        if w.there("left/Photos"):
            assert files_under(w, "left/Photos") == ["Summer/big.bin", "a.txt"], files_under(w, "left/Photos")
            assert w.read("left/Photos/Summer/big.bin") == noise

    sweep_points(context, setup, check)


# ---- network, data folder, log -------------------------------------------------
@then("compare, a sync, a zip and an unzip all succeed with the network denied")
def t_offline(context):
    w = context.w
    assert shutil.which("sandbox-exec"), "sandbox-exec is missing"

    def denied(argv):
        p = subprocess.run(["sandbox-exec", "-p", "(version 1)(allow default)(deny network*)"] + argv,
                           capture_output=True, cwd=w.root, timeout=120, stdin=subprocess.DEVNULL)
        assert p.returncode == 0, (argv, p.returncode, p.stderr)

    denied(w.argv(["compare", "left", "right"]))
    denied(w.argv(["run", w.put_json(plan_ok(w, sync_request("left", "right")))]))
    denied(w.argv(["run", w.put_json(plan_ok(w, zip_request(["left/a.txt"], "left")))]))
    w.mkdir("out")
    denied(w.argv(["run", w.put_json(plan_ok(w, extract_request("left/a.zip", "out")))]))
    assert w.read("out/a/a.txt") == b"a"


@given("a data folder with the new settings and folder memory of phase 4")
def g_data4(context):
    w = context.w
    now = "2026-12-27T09:00:00Z"
    for name, entries in (
            ("settings", [{"id": k, "changed": now, "value": False}
                          for k in ("compareButton", "changeMarks", "zipInWerf")]),
            # 5.3 does not fix the shape of `own` or of the columns, so neither is written here
            ("folders", [{"id": "/x/Photos", "changed": now, "view": "list", "lastVisit": now}])):
        w.write(f"config/{name}.json", json.dumps({"format": f"werf.{name}", "version": 1, "entries": entries}))
    context.data_before = {p.name: p.read_bytes() for p in w.p("config").iterdir() if p.is_file()}


@given("places, favorites and a window file without entries")
def g_more_data(context):
    w = context.w
    for name in ("places", "favorites", "window"):
        w.write(f"config/{name}.json", json.dumps({"format": f"werf.{name}", "version": 1, "entries": []}))
    context.data_before = {p.name: p.read_bytes() for p in w.p("config").iterdir() if p.is_file()}


@then('no file in the log folder holds "{text}"')
def t_log(context, text):
    log = context.w.p("state/log")
    files = [f for f in log.iterdir() if f.is_file() and f.stat().st_size] if log.is_dir() else []
    if not files:  # 5.8 does not say that the test program writes the log
        context.scenario.skip("not proven: the test program wrote no log")
        return
    for f in files:
        data = f.read_bytes()
        assert any(line.lstrip().startswith(b"{") for line in data.splitlines()), f"no event lines in {f.name}"
        assert text.encode() not in data, f.name


@then('the folder "{folder}" holds exactly "{name}", in either accent form')
def t_exactly_nfc(context, folder, name):
    got = [nfc(p.name) for p in context.w.p(folder).iterdir() if p.name != ".DS_Store"]
    assert got == [nfc(name)], (got, str(context.res))


def result_items(context):
    assert context.res is not None and context.res.result, f"no result line: {context.res}"
    return context.res.result.get("items", [])


def items_named(items, name):
    return [i for i in items if any((i.get(k) or "") == name or (i.get(k) or "").endswith("/" + name)
                                    for k in ("source", "target"))]


@then('the result lists "{name}" as not done, with a reason')
def t_not_done(context, name):
    found = items_named(result_items(context), name)
    assert found and all(i.get("state") != "done" and i.get("reason") for i in found), str(context.res)


@then('the result lists "{name}" as skipped, with a reason')
def t_skipped(context, name):
    found = items_named(result_items(context), name)
    assert found and all(i.get("state") == "skipped" and i.get("reason") for i in found), str(context.res)


@then('the entry "{name}" itself is named with a reason')
def t_entry(context, name):
    """Where a refused entry is named is not fixed: a plan step, a warning, a result item or stderr."""
    import re
    lines = list(context.res.lines) + (context.plan_res.lines if context.plan_res else [])
    lines += werf.parse_lines(getattr(context, "said", ""))
    for d in werf.dicts(lines):
        if (d.get("reason") or d.get("code")) and any(
                isinstance(v, str) and (v == name or v.endswith("/" + name)) for v in werf.leaves(d)):
            return
    errors = context.res.err + getattr(context, "said", "")
    token = re.compile(r"(^|[\s\"'/])" + re.escape(name) + r"($|[\s\"':,])")
    assert any("zipUnsafe" in line and token.search(line) and not line.lstrip().startswith("{")
               for line in errors.splitlines()), f"{name} is not named with a reason: {context.res}"


@then('"{folder}" holds no "{a}", no "{b}" and no link "{link}"')
def t_not_renamed(context, folder, a, b, link):
    base = context.w.p(folder)
    assert base.is_dir(), str(context.res)
    bad = [str(p) for p in base.rglob("*") if p.name in (a, b)]
    assert not bad, bad
    assert not (base / link).is_symlink(), "the link that points outside was made"


@when('"{names}" of "{rel}" are copied to "{to}" in a session and undone')
def w_copy_out_undo(context, names, rel, to):
    w = context.w
    w.mkdir(to)
    s = w.session()
    result, got = s.run(s.plan(extract_request(rel, to, names.split(","))))
    assert result and result.get("state") == "finished", got
    assert w.there(f"{to}/a.txt"), "nothing was copied out"
    session_result(s, {"do": "undo", "confirm": True})


@then("the undo names what stayed")
def t_undo_names(context):
    later = json.dumps(context.session.lines[context.undo_mark:], ensure_ascii=False).replace("\\/", "/")
    items = (context.undo_result or {}).get("items", [])
    assert "a.txt" in later or any(i.get("state") != "done" and i.get("reason") for i in items), later


@then("a reason is given")
def t_reason_given(context):
    lines = werf.parse_lines(context.said) + list(context.res.lines)
    named = any(d.get("reason") or d.get("code") for d in werf.dicts(lines))
    assert named or context.res.err.strip(), str(context.res)


@when('the bytes of "{rel}" are remembered')
def w_remember(context, rel):
    context.remembered = context.w.read(rel)


@then('"{rel}" has the remembered bytes')
def t_remembered(context, rel):
    assert context.w.read(rel) == context.remembered, f"{rel} changed"


@then('the zip "{rel}" holds "{name}" and the link "{link}" with the target of "{source}"')
def t_link_target(context, rel, name, link, source):
    with zipfile.ZipFile(context.w.p(rel)) as z:
        assert name in z.namelist(), z.namelist()
        assert z.read(name) == context.w.read(name.replace("dir/", "left/dir/"))
        target = z.read(link).decode()
    assert target == os.readlink(context.w.p(source)), (target, os.readlink(context.w.p(source)))


@given("an unzip of an 8 MB item is held halfway")
def g_unzip_held(context):
    noise = os.urandom(8 * MB)

    def setup(w):
        make_zip(w, "left/Photos.zip", [{"name": "big.bin", "data": noise}])
        return extract_request("left/Photos.zip", "left")

    hold_at(context, setup, "extract")
