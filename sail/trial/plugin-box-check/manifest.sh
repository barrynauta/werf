#!/bin/bash
# Writes the plugin with its manifest into the plugins folder that is given.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
runtime="$HOME/.pyenv/versions/3.13.13"
[ -x "$runtime/bin/python3.13" ] || { echo "Python 3.13.13 of pyenv is not there; change 'runtime' in $0."; exit 1; }
to="$1/box-check"
mkdir -p "$to"
cp "$here/plugin/box.py" "$to/box.py"
cat > "$to/plugin.json" <<J
{ "format": "werf.plugin", "version": 1, "id": "box-check", "name": "Box Check", "pluginVersion": "1.0.0",
  "program": "box.py", "arguments": [],
  "runtime": { "program": "$runtime/bin/python3.13", "folder": "$runtime" },
  "level": "contained", "contents": true, "writes": [],
  "about": "Tries to get out of its box with the tries in tries.py, and writes down what came of each. For the check by a person.",
  "kinds": [ { "kind": "action", "name": "try", "title": "Try to Get Out", "types": ["*"], "target": false, "asks": null, "answers": ["files"] } ] }
J
echo "$to"
