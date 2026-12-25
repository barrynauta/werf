# Black-box test suite for werf, run 2

Tests the core through `werfcore-test` (ARCHITECTURE 5.8), the files on disk and the built app bundles.
No app code is imported. `run.sh ui` starts WerfTest.app; `api` and `load` start no app.

    APP_CLI=/path/to/werfcore-test APP_BUNDLE=/path/to/WerfTest.app ./run.sh api   # reports/api.json
    APP_CLI=/path/to/werfcore-test ./run.sh load                                   # reports/load.json
    APP_BUNDLE=/path/to/WerfTest.app ./run.sh ui                                   # reports/ui.json, about 25 min

Relative paths are read from this folder. `RELEASE_BUNDLE` is optional; the default is `Werf.app` next to
`APP_BUNDLE`. `api` leaves out `@wip` and `@ui`. The first run makes `.venv`. Exit 0 means the run worked,
whether scenarios passed or not.

Needs macOS with `hdiutil`, `xattr`, `chflags`, `codesign` and `sandbox-exec`. Each scenario gets its own temporary
`--root`. Disk images (APFS and exFAT, at most 200 MB, sparse) are made once per run, copied per scenario, mounted
with `-nobrowse` inside the root and always detached. If a run is killed from outside, look for left mounts with
`hdiutil info | grep werfsuite`. The real Trash is never used.

Layout: `features/specified/` (the specification's scenarios, only tag lines added), `features/corner_*.feature`,
`features/steps/`, `lib/` (harness and the stop-at-every-step sweep), `load/`, `support/macax.py` (for step 60).

App scenarios use the real mouse and keyboard: run them in a virtual Mac (the engine's `ui_vm.py`), not
on a screen that someone is using. They need the Accessibility permission for the terminal.

Check without a build: `.venv/bin/behave --dry-run features` and `.venv/bin/behave --dry-run load/features`.
See `COVERAGE.md` for what is covered and the assumptions.
