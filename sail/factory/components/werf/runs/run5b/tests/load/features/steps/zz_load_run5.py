"""Run 5: the large volumes of phase 4 through werfcore-test. The times go to reports/load-times.json."""
import json
import os
import time
import zipfile
from pathlib import Path

from behave import given, then, when

TIMES = Path(__file__).resolve().parents[3] / "reports" / "load-times.json"


def note(entry):
    TIMES.parent.mkdir(exist_ok=True)
    data = json.loads(TIMES.read_text()) if TIMES.exists() else []
    TIMES.write_text(json.dumps(data + [entry], indent=1))


@given("two folders of {count:d} files with half of the names the same")
def g_two(context, count):
    w = context.w
    for side, first in (("left", 0), ("right", count // 2)):
        w.p(side).mkdir()
        for i in range(first, first + count):
            path = w.p(f"{side}/f{i:05}.txt")
            path.write_bytes(b"x")
            os.utime(path, (1766664000, 1766664000))


@when("the two folders are compared by the test program {runs:d} times")
def w_compare(context, runs):
    context.results, times = [], []
    for _ in range(runs):
        start = time.perf_counter()
        context.results.append(context.w.cli("compare", "left", "right", timeout=600))
        times.append(round((time.perf_counter() - start) * 1000, 1))
    note({"what": "compare 2 x 10000", "times_ms": times})


@then("each compare names {a:d} items only left and {b:d} only right")
def t_compare(context, a, b):
    for r in context.results:
        kinds = [x.get("what") for x in r.of_type("difference")]
        assert r.code == 0 and kinds.count("onlyLeft") == a and kinds.count("onlyRight") == b and len(kinds) == a + b, \
            str(r)[:2000]


@given("a zip with {count:d} small items")
def g_zip(context, count):
    with zipfile.ZipFile(context.w.p("many.zip"), "w") as z:
        for i in range(count):
            z.writestr(f"d{i // 1000:02}/f{i:05}.txt", "x")
    context.w.p("out").mkdir()


@when("the zip is planned and unzipped once")
def w_unzip(context):
    w = context.w
    rel = w.put_json({"origin": "user", "action": "extract", "zip": "many.zip", "items": None, "to": "out"})
    start = time.perf_counter()
    plan = w.cli("plan", rel, timeout=900)
    planned = time.perf_counter()
    assert plan.code == 0 and plan.plan, str(plan)[:2000]
    context.res = w.cli("run", w.put_json(plan.plan), timeout=1800)
    note({"what": "zip of 20000", "plan_ms": round((planned - start) * 1000, 1),
          "run_ms": round((time.perf_counter() - planned) * 1000, 1)})


@then("the new folder holds {count:d} files")
def t_count(context, count):
    assert context.res.code == 0, str(context.res)[:2000]
    got = sum(len(files) for _, _, files in os.walk(context.w.p("out/many")))
    assert got == count, got


@when("the two folders are compared 20 times")
def w_screen_compare(context):
    """The button on the divider, 20 times; the times are the `compared` lines of 5.9."""
    from ui import eventually
    x = context.ui
    x.start()

    def times():
        return [t["ms"] for t in x.seen("time") if t.get("what") == "compared"]

    out = []
    for _ in range(20):
        before = len(times())
        x.press(x.get(ident="compare.button", timeout=30))
        out.append(eventually(lambda: times()[before:], "a time line compared", 30, 0.05)[-1])
        x.press(x.get(ident="compare.button"))  # the marks go away again
        x.wait_state(lambda s: not (s.get("compare") or {}).get("on"), "the marks are gone", 15)
    context.ms = {"compared": out}
