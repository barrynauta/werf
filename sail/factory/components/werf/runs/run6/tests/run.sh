#!/bin/bash
# run.sh api|load|ui  -- behave JSON in reports/<mode>.json. Exit 0 when the run itself worked.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE" || exit 2
MODE="${1:-}"
case "$MODE" in api|load|ui) ;; *) echo "usage: run.sh api|load|ui" >&2; exit 2 ;; esac
mkdir -p reports
ensure_venv() {
  # A .venv copied from another folder keeps pointing there: make a new one.
  if [ ! -x .venv/bin/behave ] || ! head -3 .venv/bin/behave | grep -qF "$HERE/.venv/"; then
    rm -rf .venv
    python3 -m venv .venv && .venv/bin/pip install -q -r requirements.txt || exit 2
  fi
}
if [ "$MODE" = ui ]; then
  rm -f reports/ui.json reports/ui-times.json
  if [ -z "${APP_BUNDLE:-}" ]; then echo "APP_BUNDLE is not set" >&2; exit 2; fi
  case "$APP_BUNDLE" in /*) ;; *) APP_BUNDLE="$HERE/$APP_BUNDLE" ;; esac
  [ -d "$APP_BUNDLE" ] || { echo "APP_BUNDLE is not an app: $APP_BUNDLE" >&2; exit 2; }
  export APP_BUNDLE
  ensure_venv
  .venv/bin/python -c 'import sys; sys.path.insert(0, "support"); import macax; sys.exit(0 if macax.trusted() else 1)' \
    || { echo "no Accessibility permission: grant it once to the terminal (System Settings, Privacy and Security, Accessibility)" >&2; exit 2; }
  # each scenario starts its own WerfTest.app and ends it in after_scenario
  .venv/bin/behave features --tags="ui or a11y" --tags="not @manual" --tags="not @wip" --no-capture \
    -f json.pretty -o reports/ui.json -f progress -o /dev/stdout
  # the times of section 7 (decision Q2), in their own step folder
  .venv/bin/behave load/features/app_times.feature --no-capture \
    -f json.pretty -o reports/ui-times.json -f progress -o /dev/stdout
  .venv/bin/python - <<'PY' || { echo "the times of section 7 are missing from the report" >&2; exit 2; }
import json, pathlib
report, times = pathlib.Path("reports/ui.json"), pathlib.Path("reports/ui-times.json")
measured = json.loads(times.read_text())
assert measured
report.write_text(json.dumps(json.loads(report.read_text()) + measured, indent=1))
times.unlink()
PY
  .venv/bin/python -c 'import json,sys; sys.exit(0 if json.load(open("reports/ui.json")) else 1)' \
    || { echo "no report was written" >&2; exit 2; }
  exit 0
fi
if [ -z "${APP_CLI:-}" ]; then echo "APP_CLI is not set" >&2; exit 2; fi
case "$APP_CLI" in /*) ;; *) APP_CLI="$HERE/$APP_CLI" ;; esac
[ -x "$APP_CLI" ] || { echo "APP_CLI is not an executable: $APP_CLI" >&2; exit 2; }
export APP_CLI
# The bundles are only read (Info.plist, signature, program bytes), never started.
if [ -n "${APP_BUNDLE:-}" ]; then
  case "$APP_BUNDLE" in /*) ;; *) APP_BUNDLE="$HERE/$APP_BUNDLE" ;; esac
  export APP_BUNDLE
  RELEASE_BUNDLE="${RELEASE_BUNDLE:-$(dirname "$APP_BUNDLE")/Werf.app}"
fi
if [ -n "${RELEASE_BUNDLE:-}" ]; then
  case "$RELEASE_BUNDLE" in /*) ;; *) RELEASE_BUNDLE="$HERE/$RELEASE_BUNDLE" ;; esac
  export RELEASE_BUNDLE
fi
ensure_venv
rm -f "reports/$MODE.json"
if [ "$MODE" = api ]; then
  .venv/bin/behave features --tags="not @wip" --tags="not @ui" --no-capture-stderr \
    -f json.pretty -o reports/api.json -f progress -o /dev/stdout
else
  rm -f reports/load-times.json
  .venv/bin/behave load/features --tags="not @wip" --tags="not @ui" -f json.pretty -o reports/load.json -f progress -o /dev/stdout
  # put the measured times next to the results
  .venv/bin/python - <<'PY'
import json, pathlib
report, times = pathlib.Path("reports/load.json"), pathlib.Path("reports/load-times.json")
if report.exists() and times.exists():
    data = json.loads(report.read_text())
    for feature in data:
        if feature.get("location", "").startswith(("load/features/load.feature", "load/features/phase4.feature")):
            feature["times"] = json.loads(times.read_text())
        report.write_text(json.dumps(data, indent=1))
PY
fi
.venv/bin/python -c 'import json,sys; sys.exit(0 if json.load(open(sys.argv[1])) else 1)' "reports/$MODE.json" \
  || { echo "no report was written" >&2; exit 2; }
exit 0
