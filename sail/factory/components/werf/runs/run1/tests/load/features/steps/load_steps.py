import json
import os
import time
from pathlib import Path

from behave import given, when, then

from helpers import request

TIMES = Path(__file__).resolve().parents[3] / "reports" / "load-times.json"


@given("{count:d} made-up files of 1 KB with one name clash in the target")
def g(context, count):
    items = []
    for i in range(count):
        context.w.write(f"left/f{i:05}.txt", size=1024)
        items.append(f"left/f{i:05}.txt")
    context.w.write("right/f00000.txt", "old")
    context.count = count
    context.rel = context.w.put_json(request("copy", items, "right"))


@when("the plan is made 20 times")
def w(context):
    context.w.cli("plan", context.rel)  # warm up and settle the option order, not measured
    context.times, context.results = [], []
    for _ in range(20):
        start = time.perf_counter()
        res = context.w.cli("plan", context.rel)
        context.times.append(round((time.perf_counter() - start) * 1000, 1))
        context.results.append(res)


@then("ghost files are needed and every plan lists {count:d} steps")
def t_steps(context, count):
    for r in context.results:
        assert r.code == 0 and r.plan and r.plan["showGhosts"] and len(r.plan["steps"]) == count, str(r)[:2000]


@then("19 of the 20 runs take at most {limit:d} ms")
def t_time(context, limit):
    ordered = sorted(context.times)
    entry = {"items": context.count, "limit_ms": limit, "p95_ms": ordered[18], "max_ms": ordered[-1],
             "times_ms": context.times}
    TIMES.parent.mkdir(exist_ok=True)
    data = json.loads(TIMES.read_text()) if TIMES.exists() else []
    TIMES.write_text(json.dumps(data + [entry], indent=1))
    assert ordered[18] <= limit, f"95th percentile {ordered[18]} ms > {limit} ms: {context.times}"
