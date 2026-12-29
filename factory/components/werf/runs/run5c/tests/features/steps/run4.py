"""Run 4: data files of phase 3 and versions of state files, through werfcore-test (ARCHITECTURE 5.3, 5.8)."""
import json

from behave import given, then

NOW = "2026-12-26T09:00:00Z"


def put(w, name, entries, version=1, extra=None):
    body = {"format": f"werf.{name}", "version": version, "entries": entries}
    body.update(extra or {})
    return w.write(f"config/{name}.json", json.dumps(body))


def data_files(w):
    return {p.name: p.read_bytes() for p in w.p("config").iterdir() if p.is_file()}


def entry(ident, **fields):
    return {"id": ident, "changed": NOW, **fields}


@given("a data folder with workspaces, folder views and the new settings of phase 3")
def g_phase3(context):
    w = context.w
    put(w, "workspaces", [entry("7d0e0000-0000-4000-8000-000000000001", name="Boat shed", left="/x/Plans",
        right="/x/Photos", items=[{"id": "91aa", "path": "/x/Plans/a.pdf", "note": "latest version"},
                                  {"id": "02bc", "url": "https://example.org", "note": ""}]),
        entry("7d0e0000-0000-4000-8000-000000000002", name="One side", left="/x/Plans", right=None, items=[])])
    put(w, "folders", [entry("/x/Photos", view="icons", group="kind", lastVisit=NOW),
                       entry("keptOffline:/x/a.pdf", kind="keptOffline", path="/x/a.pdf")])
    put(w, "settings", [entry(k, value=v) for k, v in (
        ("previewLimitMB", 10), ("previewWaitSeconds", 1), ("previewFolderMB", 100), ("iconSize", 96),
        ("rowHeight", "comfortable"), ("theme", "night"), ("ownPicture", False))])
    context.data_before = data_files(w)


@given("a data folder as run 3b wrote it")
def g_old(context):
    w = context.w
    put(w, "settings", [entry("claudeOn", value=True), entry("keepCopy", value=True)])
    put(w, "stack", [entry("/x/a.txt", path="/x/a.txt", addedBy="user")])
    put(w, "permissions", [entry("connected", kind="plugin", on=True)])
    put(w, "folders", [entry("/x/Downloads", lastVisit=NOW)])
    context.data_before = data_files(w)


@then("every file of the data folder is byte for byte the same")
def t_same(context):
    after = data_files(context.w)
    for name, data in context.data_before.items():
        assert after.get(name) == data, f"{name} changed: {after.get(name)!r}"


@given('a "{name}" file of version 99')
def g_newer(context, name):
    context.data_file = put(context.w, name, [entry("x-1", later="kept")], version=99, extra={"more": 1})
    context.data_bytes = context.data_file.read_bytes()


@then('the "{name}" file is byte for byte as it was')
def t_newer_same(context, name):
    assert context.data_file.read_bytes() == context.data_bytes


NEWER_WORDS = ("newer", "read only", "readonly", "read-only", "read_only", "unsupported")
BROKEN_WORDS = ("broken", "damaged", "invalid", "corrupt", "unreadable", "not readable", "parse", "set aside", "half")


def said_about(res, name):
    """The lines of the report that name the file (the whole report when it is one value)."""
    lines = [x for x in res.text.lower().splitlines() if name in x]
    assert lines, f"the report does not name {name}: {res}"
    return " ".join(lines)


@then('the report names the "{name}" file as newer, unlike the same file of version 1')
def t_newer_named(context, name):
    newer = said_about(context.check, name)
    now = context.data_file.read_bytes()
    put(context.w, name, [entry("x-1", later="kept")])
    current = said_about(context.w.cli("data", "check"), name)
    context.data_file.write_bytes(now)
    assert newer != current, f"the report is the same for version 99 and version 1: {newer}"
    assert any(word in newer for word in NEWER_WORDS), newer


@then("the report names the workspaces file as broken")
def t_half_named(context):
    config = context.w.p("config")
    if any(p.name.startswith("workspaces.json.broken-") for p in config.iterdir()):
        return  # set aside under the name of 5.3: that says it
    said = said_about(context.check, "workspaces")
    assert any(word in said for word in BROKEN_WORDS), said


@then("the report says of no file that it is newer or broken")
def t_nothing_wrong(context):
    said = context.res.text.lower()
    found = [w for w in NEWER_WORDS + ("broken", "damaged", "invalid", "corrupt", "unreadable") if w in said]
    assert not found, f"{found}: {context.res}"


@then("the report names the conflict copy")
def t_copy_named(context):
    assert "conflicted copy" in context.res.text.lower(), context.res


@given("a half written workspaces file")
def g_half(context):
    context.half = b'{ "format": "werf.workspaces", "version": 1, "entries": [ { "id": "7d0e", "name": "Boat sh'
    context.data_file = context.w.write("config/workspaces.json", context.half)


@then("the half written workspaces text is still on disk, as the file or set aside")
def t_half(context):
    kept = [p for p in context.w.p("config").iterdir() if p.is_file() and p.read_bytes() == context.half]
    aside = [p for p in context.w.p("config").iterdir() if p.name.startswith("workspaces.json.broken-")]
    assert kept or aside, sorted(p.name for p in context.w.p("config").iterdir())


@given("a workspaces file and a conflict copy of it")
def g_conflict(context):
    w = context.w
    put(w, "workspaces", [entry("a1", name="Mine", left="/x/A", right=None, items=[])])
    body = {"format": "werf.workspaces", "version": 1,
            "entries": [entry("a1", name="Theirs", left="/x/B", right=None, items=[])]}
    w.write("config/workspaces (Barry's conflicted copy 2026-12-26).json", json.dumps(body))
    context.data_before = data_files(w)


def move_lines(w):
    return [json.loads(x) for x in w.p("state/moves.jsonl").read_text().splitlines() if x.strip()]


@then("state/moves.jsonl holds a version number")
def t_version(context):
    lines = move_lines(context.w)
    # 5.3 fixes the field name for data files only: any field that is a version marker counts.
    def marker(x):
        return any((("version" in k.lower()) or k == "v") and type(v) is int for k, v in x.items())
    assert any(isinstance(x, dict) and marker(x) for x in lines), lines


@given("state/moves.jsonl is written as the version before wrote it, without a version")
def g_unversioned(context):
    lines = []
    for x in move_lines(context.w):
        x.pop("version", None)
        if set(x) - {"format", "kind"}:
            lines.append(json.dumps(x))
    context.w.p("state/moves.jsonl").write_text("\n".join(lines) + "\n")
