# Black-box test suite for werf, run 6 (extends run 5c)

From this folder, after `./stack.sh up` in [app/](../app/docs/README.md): `APP_CLI=../app/build/werfcore-test APP_BUNDLE=../app/build/WerfTest.app ./run.sh api`. The `git` for the virtual Mac (`support/fixtures/git-bin/git`) is a copy from Xcode and is not in the repository.

Run 6m adds US-63 to US-67; their screen steps are in `features/steps/zz_ui_z_run6m_lists.py`.

Run 6 adds the plugin system: `features/specified/US-44` to `US-53`, `corner_run6.feature` (`steps/run6.py`,
`lib/plugins.py`, the made-up plugin in `support/fixtures/`). Its core scenarios run in `api` and start real plugin
processes under `sandbox-exec`, only inside their own test folder. `api` also needs `swiftc`. Optional variables:
`PLUGIN_REPO` (folder that holds `plugins/`; default two levels above `APP_CLI`), `PLUGIN_INSTALL` (install command
with `{folder}` and `{dest}`), `MADEUP_PYTHON`. See `COVERAGE.md` for the assumptions.

Tests the core through `werfcore-test` (ARCHITECTURE 5.8), the files on disk and the built app bundles.
No app code is imported. `run.sh ui` starts WerfTest.app; `api` and `load` start no app. In `api`, `corner_run3`
and US-20/AC13 and US-21/AC18 start the helper `Contents/Helpers/WerfLink` of WerfTest.app (never that of Werf.app),
with `HOME` and `WERF_TEST_FOLDER` in a temporary folder. Without `APP_BUNDLE` those scenarios fail.

    APP_CLI=/path/to/werfcore-test APP_BUNDLE=/path/to/WerfTest.app ./run.sh api   # reports/api.json
    APP_CLI=/path/to/werfcore-test ./run.sh load                                   # reports/load.json
    APP_BUNDLE=/path/to/WerfTest.app ./run.sh ui                                   # reports/ui.json, about 2 hours

Relative paths are read from this folder. `RELEASE_BUNDLE` is optional; the default is `Werf.app` next to
`APP_BUNDLE`. `api` leaves out `@wip` and `@ui`. The first run makes `.venv`. Exit 0 means the run worked,
whether scenarios passed or not.

Needs macOS with `hdiutil`, `xattr`, `chflags`, `codesign` and `sandbox-exec`. Each scenario gets its own temporary
`--root`. Disk images (APFS and exFAT, at most 200 MB, sparse) are made once per run, copied per scenario, mounted
with `-nobrowse` inside the root and always detached. If a run is killed from outside, look for left mounts with
`hdiutil info | grep werfsuite`. The real Trash is never used.

Run 5 adds US-35 to US-43: `features/specified/US-35` to `US-43`, `corner_run5.feature` (`steps/run5.py`, core,
runs in `api`), `corner_run5_ui.feature`, `corner_review_ui.feature`, `corner_run5_a11y.feature`, the screen steps in
`features/steps/zz_ui_run5_w*.py` with `lib/ui5_*.py`, `support/fixtures/git-bin/git` (git for the VM) and
`load/features/phase4.feature`. `api` also needs `ditto` and `/usr/bin/zip`.

Run 4 added US-24 to US-34 and `corner_run4*`; their screen steps are in `features/steps/zz_ui_run4_*.py` and
`lib/ui4_*.py`. `support/vm.sh [behave arguments]` runs the app scenarios in a throwaway VM. A full `ui` run now
takes about 2 hours.

Layout: `features/specified/` (the specification's scenarios, only tag lines added), `features/corner_*.feature`,
`features/steps/` (`zz_ui_run3_w*.py`: screen steps of phase 2; `zzz_placeholders_run3.py`: texts of `@manual` scenarios), `lib/` (harness and the stop-at-every-step sweep), `load/`, `support/macax.py`, `support/claude_standin.py` (the stand-in for Claude Code).

App scenarios use the real mouse and keyboard: run them in a virtual Mac (the engine's `ui_vm.py`), not
on a screen that someone is using. They need the Accessibility permission for the terminal.

Check without a build: `.venv/bin/behave --dry-run features` and `.venv/bin/behave --dry-run load/features`.
See `COVERAGE.md` for what is covered and the assumptions.
