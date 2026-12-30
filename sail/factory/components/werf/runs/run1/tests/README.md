# Black-box test suite for werf, run 1

Tests the core through `werfcore-test` (ARCHITECTURE 5.8) and the files on disk. No app code is imported.

    APP_CLI=/path/to/werfcore-test ./run.sh api    # default scenarios, reports/api.json
    APP_CLI=/path/to/werfcore-test ./run.sh load   # times of decision Q1, reports/load.json
    ./run.sh ui                                    # no window in run 1: empty report; exit 2 if APP_BUNDLE is set

A relative `APP_CLI` is read from this folder. `APP_BUNDLE` is not used in run 1. The first run makes `.venv`.
Exit 0 means the run worked, whether scenarios passed or not.

Needs macOS with `hdiutil`, `xattr`, `chflags` and `sandbox-exec`. Each scenario gets its own temporary `--root`.
Disk images (APFS and exFAT, at most 200 MB, sparse) are made once per run, copied per scenario, mounted with
`-nobrowse` inside the root and always detached. If a run is killed from outside, look for left mounts with
`hdiutil info | grep werfsuite`. The real Trash is never used.

Layout: `features/specified/` (the specification's scenarios, only tag lines added), `features/corner_*.feature`,
`features/steps/`, `lib/` (harness and the stop-at-every-step sweep), `load/`.
`features/steps/zz_not_automated.py` holds the steps of `@wip` scenarios so that `behave --dry-run` is clean.

Check without a build: `.venv/bin/behave --dry-run features` and `.venv/bin/behave --dry-run load/features`.
See `COVERAGE.md` for what is covered and the assumptions.
