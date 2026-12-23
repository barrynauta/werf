#!/usr/bin/env python3
"""Step 10 for local sources: copy the approved steps 1 to 4 into specs/ and record the sha256 of every file."""
import hashlib, json, shutil, sys
from pathlib import Path
import yaml
here = Path(__file__).resolve().parent
src = yaml.safe_load((here / "sources.yaml").read_text()); top = (here / src["local_source"]["process"]).resolve()
S = here / "specs"
shutil.rmtree(S, ignore_errors=True)
(S / "stories").mkdir(parents=True); (S / "stories-index").mkdir()
for p in sorted((top / "03-stories").glob("*.md")):
    shutil.copy2(p, S / ("stories" if p.name.startswith("US-") else "stories-index") / p.name)
shutil.copytree(top / "03-stories/features", S / "stories/features")
for o in src["other"]:
    a, b = top / o["path"], here / o["to"]
    if a.is_dir():
        shutil.copytree(a, b, ignore=shutil.ignore_patterns("mockups", ".DS_Store"))  # the mock-up is 1 file with large pictures; SCREENS.md and THEME.md hold what it decides
    else:
        shutil.copy2(a, b)
files = {str(p.relative_to(S)): hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(S.rglob("*")) if p.is_file()}
(S / "SOURCES.json").write_text(json.dumps({"component": "werf", "collected": sys.argv[1], "local_source": {
    "repository": "github.com/barrynauta/werf", "commit": src["local_source"]["commit"]}, "files": files}, indent=1) + "\n")
print(len(files), "files")
