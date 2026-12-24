"""Makes coverage.md and coverage.json from the last `swift test --enable-code-coverage`.

    python3 -B reports/coverage.py "<what ran and how it ended>"
"""
import json, subprocess, sys
from collections import defaultdict
from datetime import date
from pathlib import Path

root = Path(__file__).resolve().parent.parent
source = subprocess.run(["swift", "test", "--show-codecov-path"], cwd=root, capture_output=True, text=True, check=True).stdout.strip()
files = {}
for one in json.loads(Path(source).read_text())["data"][0]["files"]:
    name = one["filename"].split("/Sources/")
    if len(name) == 2 and name[1].lower().startswith("werf"):
        lines = one["summary"]["lines"]
        files[name[1].replace("WerfTest/", "Werf/")] = (lines["covered"], lines["count"])
groups = defaultdict(lambda: [0, 0])
for name, (covered, count) in files.items():
    part = "/".join(name.split("/")[:2]) if name.startswith("Werf/") and name.count("/") == 2 else name.split("/")[0]
    groups[part][0] += covered
    groups[part][1] += count
percent = lambda covered, count: round(100 * covered / count, 1) if count else 0.0
text = ["# Coverage", "", f"From `swift test --enable-code-coverage`, {date.today():%-d %B %Y}: {sys.argv[1]}", "",
        "`werfcore-test` runs as a process of its own and is not measured. The views of the app (`Werf/Views`) run in "
        "`Tests/app`, against the app itself, and are not measured either.", "",
        "| Part | Lines covered | Lines | % |", "|---|---|---|---|"]
text += [f"| **{name}** | {c} | {n} | **{percent(c, n)}** |" for name, (c, n) in sorted(groups.items())]
text += ["", "| File | Lines covered | Lines | % |", "|---|---|---|---|"]
text += [f"| {name} | {c} | {n} | {percent(c, n)} |" for name, (c, n) in sorted(files.items())]
Path(root, "reports/coverage.md").write_text("\n".join(text) + "\n")
Path(root, "reports/coverage.json").write_text(json.dumps(
    {"parts": {k: percent(*v) for k, v in sorted(groups.items())}, "files": {k: percent(*v) for k, v in sorted(files.items())}}, indent=2) + "\n")
print("\n".join(text[6:]))
