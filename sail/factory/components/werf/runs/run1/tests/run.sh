#!/bin/bash
# run.sh api|load|ui  -- behave JSON in reports/<mode>.json. Exit 0 when the run itself worked.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE" || exit 2
MODE="${1:-}"
case "$MODE" in api|load|ui) ;; *) echo "usage: run.sh api|load|ui" >&2; exit 2 ;; esac
mkdir -p reports
if [ "$MODE" = ui ]; then
  rm -f reports/ui.json
  # No window in run 1 (build profile: APP_BUNDLE none). An app without UI tests must not look like a pass.
  if [ -n "${APP_BUNDLE:-}" ] && [ "$APP_BUNDLE" != none ]; then
    echo "APP_BUNDLE is set, but there are no UI tests yet (work/ui/ is to be written in run 2)" >&2; exit 2
  fi
  echo '[]' > reports/ui.json
  exit 0
fi
if [ -z "${APP_CLI:-}" ]; then echo "APP_CLI is not set" >&2; exit 2; fi
case "$APP_CLI" in /*) ;; *) APP_CLI="$HERE/$APP_CLI" ;; esac
[ -x "$APP_CLI" ] || { echo "APP_CLI is not an executable: $APP_CLI" >&2; exit 2; }
export APP_CLI
if [ ! -x .venv/bin/behave ]; then
  python3 -m venv .venv && .venv/bin/pip install -q -r requirements.txt || exit 2
fi
rm -f "reports/$MODE.json"
if [ "$MODE" = api ]; then
  .venv/bin/behave features --tags="not @wip" --no-capture-stderr \
    -f json.pretty -o reports/api.json -f progress -o /dev/stdout
else
  rm -f reports/load-times.json
  .venv/bin/behave load/features -f json.pretty -o reports/load.json -f progress -o /dev/stdout
  # put the measured times next to the results
  .venv/bin/python - <<'PY'
import json, pathlib
report, times = pathlib.Path("reports/load.json"), pathlib.Path("reports/load-times.json")
if report.exists() and times.exists():
    data = json.loads(report.read_text())
    if data:
        data[0]["times"] = json.loads(times.read_text())
        report.write_text(json.dumps(data, indent=1))
PY
fi
.venv/bin/python -c 'import json,sys; sys.exit(0 if json.load(open(sys.argv[1])) else 1)' "reports/$MODE.json" \
  || { echo "no report was written" >&2; exit 2; }
exit 0
