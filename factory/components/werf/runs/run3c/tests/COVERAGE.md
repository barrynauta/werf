# Coverage (run 3)

Run 3 is build phase 2 and extends the suite of run 2c. All stories US-1 to US-22 are in scope.
The sections below "Run 2 coverage" are unchanged and still hold for US-1 to US-14.

## What run 3 adds

| What | Why |
|---|---|
| features/specified/US-15 to US-22: copied unchanged, only tag lines added | BDD-04 |
| features/corner_run3.feature, steps/run3.py, lib/appbundle.py | what can be seen without a window: WerfLink (hook and MCP), the plugin and the helper in both bundles, the names of 5.9 of phase 2, the icon, data check on stack.json and permissions.json |
| features/corner_run3_ui.feature | keys in a terminal (NAVIGATION 5), D27, 6.10; `@ui` |
| load/features/app_times.feature: 2 scenarios added at the end | section 7, phase 2 |
| steps/zz_ui_run3_w1..w5.py, load/features/steps/zz_load_run3_w1.py | step 60: the screen steps of run 3 (see "Step 60, run 3") |
| steps/zzz_placeholders_run3.py (both step folders) | only texts of `@manual` scenarios are still unmatched there |
| lib/standin.py, lib/ui3.py, support/claude_standin.py, lib/PHASE2_NOTES.md | the stand-in for Claude Code (5.9) and the phase 2 screen helpers |
| lib/texts.json | the texts of step 4 with those of phase 2 (no old text changed) |

**No scenario or step of run 2c was changed.** No decision of step 30 changed an old scenario.

New specified criteria: automated 2, `@ui` 144, `@ui @wip @manual` 7.
Phase 2 is mostly screens. The test program of 5.8 has no command for it.

| Criterion | Specified scenario | Note |
|---|---|---|
| US-15/AC1 | @ui | app scenario, step 60 |
| US-15/AC2 | @ui | app scenario, step 60 |
| US-15/AC3 | @ui | app scenario, step 60 |
| US-15/AC4 | @ui | app scenario, step 60 |
| US-15/AC5 | @ui | app scenario, step 60 |
| US-15/AC6 | @ui | app scenario, step 60 |
| US-15/AC7 | @ui | app scenario, step 60 |
| US-15/AC8 | @ui | app scenario, step 60 |
| US-15/AC9 | @ui | app scenario, step 60 |
| US-15/AC10 | @ui | app scenario, step 60 |
| US-15/AC11 | @ui | app scenario, step 60 |
| US-15/AC12 | @ui | app scenario, step 60 |
| US-15/AC13 | @ui | app scenario, step 60 |
| US-15/AC14 | @ui | app scenario, step 60 |
| US-15/AC15 | @ui | app scenario, step 60 |
| US-15/AC16 | @ui | app scenario, step 60 |
| US-15/AC17 | @ui | app scenario, step 60 |
| US-15/AC18 | @ui | app scenario, step 60 |
| US-15/AC19 | @ui | app scenario, step 60 |
| US-15/AC20 | @ui | app scenario, step 60 |
| US-16/AC1 | @ui | app scenario, step 60 |
| US-16/AC2 | @ui | app scenario, step 60 |
| US-16/AC3 | @ui | app scenario, step 60 |
| US-16/AC4 | @ui | app scenario, step 60 |
| US-16/AC5 | @ui | app scenario, step 60 |
| US-16/AC6 | @ui | app scenario, step 60 |
| US-16/AC7 | @ui | app scenario, step 60 |
| US-16/AC8 | @ui | app scenario, step 60 |
| US-16/AC9 | @ui | app scenario, step 60 |
| US-16/AC10 | @ui | app scenario, step 60 |
| US-16/AC11 | @ui | app scenario, step 60 |
| US-16/AC12 | @ui | app scenario, step 60 |
| US-16/AC13 | @ui | app scenario, step 60 |
| US-16/AC14 | @ui | app scenario, step 60 |
| US-16/AC15 | @ui | app scenario, step 60 |
| US-16/AC16 | @ui | app scenario, step 60 |
| US-16/AC17 | @ui @wip @manual | left out by the build profile: a person or a real service |
| US-16/AC18 | @ui | app scenario, step 60 |
| US-16/AC19 | @ui | app scenario, step 60 |
| US-16/AC20 | @ui | app scenario, step 60 |
| US-16/AC21 | @ui | app scenario, step 60 |
| US-16/AC22 | @ui | app scenario, step 60 |
| US-16/AC23 | @ui | app scenario, step 60 |
| US-16/AC24 | @ui | app scenario, step 60 |
| US-16/AC25 | @ui @wip @manual | left out by the build profile: a person or a real service |
| US-17/AC1 | @ui | app scenario, step 60 |
| US-17/AC2 | @ui | app scenario, step 60 |
| US-17/AC3 | @ui | app scenario, step 60 |
| US-17/AC4 | @ui | app scenario, step 60 |
| US-17/AC5 | @ui | app scenario, step 60 |
| US-17/AC6 | @ui | app scenario, step 60 |
| US-17/AC7 | @ui | app scenario, step 60 |
| US-17/AC8 | @ui | app scenario, step 60 |
| US-17/AC9 | @ui | app scenario, step 60 |
| US-17/AC10 | @ui | app scenario, step 60 |
| US-17/AC11 | @ui | app scenario, step 60 |
| US-17/AC12 | @ui | app scenario, step 60 |
| US-17/AC13 | @ui | app scenario, step 60 |
| US-17/AC14 | @ui | app scenario, step 60 |
| US-17/AC15 | @ui | app scenario, step 60 |
| US-17/AC16 | @ui | app scenario, step 60 |
| US-18/AC1 | @ui | app scenario, step 60 |
| US-18/AC2 | @ui | app scenario, step 60 |
| US-18/AC3 | @ui | app scenario, step 60 |
| US-18/AC4 | @ui | app scenario, step 60 |
| US-18/AC5 | @ui | app scenario, step 60 |
| US-18/AC6 | @ui | app scenario, step 60 |
| US-18/AC7 | @ui | app scenario, step 60 |
| US-18/AC8 | @ui | app scenario, step 60 |
| US-18/AC9 | @ui | app scenario, step 60 |
| US-18/AC10 | @ui | app scenario, step 60 |
| US-18/AC11 | @ui | app scenario, step 60 |
| US-18/AC12 | @ui | app scenario, step 60 |
| US-19/AC1 | @ui | app scenario, step 60 |
| US-19/AC2 | @ui | app scenario, step 60 |
| US-19/AC3 | @ui | app scenario, step 60 |
| US-19/AC4 | @ui | app scenario, step 60 |
| US-19/AC5 | @ui | app scenario, step 60 |
| US-19/AC6 | @ui | app scenario, step 60 |
| US-19/AC7 | @ui | app scenario, step 60 |
| US-19/AC8 | @ui | app scenario, step 60 |
| US-19/AC9 | @ui | app scenario, step 60 |
| US-19/AC10 | @ui | app scenario, step 60 |
| US-19/AC11 | @ui | app scenario, step 60 |
| US-19/AC12 | @ui | app scenario, step 60 |
| US-19/AC13 | @ui | app scenario, step 60 |
| US-19/AC14 | @ui | app scenario, step 60 |
| US-19/AC15 | @ui | app scenario, step 60 |
| US-19/AC16 | @ui | app scenario, step 60 |
| US-19/AC17 | @ui | app scenario, step 60 |
| US-19/AC18 | @ui | app scenario, step 60 |
| US-19/AC19 | @ui | app scenario, step 60 |
| US-19/AC20 | @ui | app scenario, step 60 |
| US-20/AC1 | @ui | app scenario, step 60 |
| US-20/AC2 | @ui | app scenario, step 60 |
| US-20/AC3 | @ui | app scenario, step 60 |
| US-20/AC4 | @ui | app scenario, step 60 |
| US-20/AC5 | @ui | app scenario, step 60 |
| US-20/AC6 | @ui | app scenario, step 60 |
| US-20/AC7 | @ui | app scenario, step 60 |
| US-20/AC8 | @ui | app scenario, step 60 |
| US-20/AC9 | @ui | app scenario, step 60 |
| US-20/AC10 | @ui | app scenario, step 60 |
| US-20/AC11 | @ui | app scenario, step 60 |
| US-20/AC12 | @ui | app scenario, step 60 |
| US-20/AC13 | automated | WerfLink of WerfTest.app, without the app (corner_run3 adds cases) |
| US-20/AC14 | @ui | app scenario, step 60 |
| US-20/AC15 | @ui | app scenario, step 60 |
| US-20/AC16 | @ui | app scenario, step 60 |
| US-20/AC17 | @ui | app scenario, step 60 |
| US-20/AC18 | @ui | app scenario, step 60 |
| US-20/AC19 | @ui | app scenario, step 60 |
| US-20/AC20 | @ui | app scenario, step 60 |
| US-20/AC21 | @ui | app scenario, step 60 |
| US-20/AC22 | @ui | app scenario, step 60 |
| US-20/AC23 | @ui | app scenario, step 60 |
| US-20/AC24 | @ui | app scenario, step 60 |
| US-20/AC25 | @ui | app scenario, step 60 |
| US-21/AC1 | @ui | app scenario, step 60 |
| US-21/AC2 | @ui | app scenario, step 60 |
| US-21/AC3 | @ui | app scenario, step 60 |
| US-21/AC4 | @ui | app scenario, step 60 |
| US-21/AC5 | @ui | app scenario, step 60 |
| US-21/AC6 | @ui | app scenario, step 60 |
| US-21/AC7 | @ui | app scenario, step 60 |
| US-21/AC8 | @ui | app scenario, step 60 |
| US-21/AC9 | @ui | app scenario, step 60 |
| US-21/AC10 | @ui | app scenario, step 60 |
| US-21/AC11 | @ui | app scenario, step 60 |
| US-21/AC12 | @ui | app scenario, step 60 |
| US-21/AC13 | @ui | app scenario, step 60 |
| US-21/AC14 | @ui | app scenario, step 60 |
| US-21/AC15 | @ui | app scenario, step 60 |
| US-21/AC16 | @ui | app scenario, step 60 |
| US-21/AC17 | @ui | app scenario, step 60 |
| US-21/AC18 | automated | WerfLink of WerfTest.app, without the app (corner_run3 adds cases) |
| US-21/AC19 | @ui | app scenario, step 60 |
| US-21/AC20 | @ui | app scenario, step 60 |
| US-21/AC21 | @ui | app scenario, step 60 |
| US-21/AC22 | @ui | app scenario, step 60 |
| US-21/AC23 | @ui | app scenario, step 60 |
| US-22/AC1 | @ui | app scenario, step 60 |
| US-22/AC2 | @ui @wip @manual | left out by the build profile: a person or a real service |
| US-22/AC3 | @ui | app scenario, step 60 |
| US-22/AC4 | @ui @wip @manual | left out by the build profile: a person or a real service |
| US-22/AC5 | @ui @wip @manual | left out by the build profile: a person or a real service |
| US-22/AC6 | @ui | app scenario, step 60 |
| US-22/AC7 | @ui | app scenario, step 60 |
| US-22/AC8 | @ui @wip @manual | left out by the build profile: a person or a real service |
| US-22/AC9 | @ui | app scenario, step 60 |
| US-22/AC10 | @ui | app scenario, step 60 |
| US-22/AC11 | @ui | app scenario, step 60 |
| US-22/AC12 | @ui @wip @manual | left out by the build profile: a person or a real service |

Also from the API side: US-20/AC11 (the seven tools and a refusal; corner_run3), US-22/AC10 (data check; corner_run3),
US-22/AC8 (the icon file in both bundles; the Dock itself is by hand).

## Decisions of run 3

| Decision | Scenarios |
|---|---|
| D23 | Werf Practice: not built in this run. No scenario. |
| D24 | corner_run3: both apps carry the icon (byte for byte the .icns of the input). US-22/AC8 by hand. |
| D25 | Tags `@D25` in US-15, 16, 18, 19, 20; corner_run3: realInput and signedAs are not in Werf.app. Zip waits for phase 4: no scenario. |
| D26 | Folding sections: phase 3. No scenario. |
| D27 | Tags `@D27`; corner_run3_ui: paths in quotes, no paste into another program, permission taken back; corner_run3: helper and plugin formats. The six boat pictures: US-15/AC11 (`@ui`), the pictures are looked at by a person. |

FD, E and Q decisions of step 30 are unchanged; see below. E3 now also covers WerfLink: the suite starts the helper
of WerfTest.app only.

## Quality targets of phase 2 (ARCHITECTURE section 7)

| Target | Test |
|---|---|
| Delay before a command of Claude: 1 s for 19 of 20, never above 2 s | app_times.feature (`@ui`, step 60), US-21/AC23; a hung Werf: US-21/AC18 |
| Capacity: stack of 200 | app_times.feature (`@ui`), US-15/AC20 |
| Change of state of sessions within 5 s | US-18/AC2, AC3 (`@ui`) |
| Idle CPU and memory with a terminal and a Claude tab | US-22/AC4, by hand |
| 0 network connections | US-22/AC5, by hand |
| No names or paths in the log | US-22/AC6, AC9 (`@ui`) |
| Usability, accessibility | US-22/AC12 by hand; AC7, AC11 (`@ui`) |

`run.sh load` holds no new test: every new time needs the running app.

## Rules, run 3

NAT-18: hook input that is unknown, broken or empty (corner_run3). NAT-16 and NAT-07: newer stack.json, half written
permissions.json. NAT-11: US-22/AC6, AC9. NAT-09: US-18/AC6, AC10, US-21/AC12, AC22 (`@ui`).

## Assumptions of run 3

- WerfLink of the test build is run with `WERF_TEST_FOLDER` and `HOME` in a short temporary folder under /tmp.
  "Werf is not running" is that folder without a socket. "Werf does not answer" is a socket that accepts and never
  replies.
- The MCP server speaks one JSON-RPC message per line and accepts protocol version 2025-06-18.
- "At most 2 seconds" is checked as 2.5 s per hook call, to allow for the start of the program.
- A hook entry in `hooks.json` has `command` with "WerfLink" and `args` with "hook"; `.mcp.json` the same with "mcp".
- The icon is found through `CFBundleIconFile` in `Contents/Resources`.
- `data check` also reads `stack.json` and `permissions.json` and names them.

## Findings for the specification (run 3)

- 5.4 does not say which refusal wins for an unknown tool while Werf is not running (`ans.noTool` or `ans.notRunning`);
  both are accepted.
- 5.8 does not say what `data check` prints for `stack.json` and `permissions.json`.
- US-20/AC9 says "stack" where the glossary and the other scenarios say "boat". Kept as written.
- Every other criterion of phase 2 needs the window: `werfcore-test` has no command for the stack, the changes or
  the refusals of a session plan, so the core rules of 6.1 rule 6 and 6.10 cannot be tested without the app.

---

# Run 2 coverage

Run 2 has all stories US-1 to US-14 in scope. This suite (step 45) tests through `werfcore-test`, the data files
and the built bundles. Step 60 added the app scenarios (`@ui`, `@a11y`): they drive WerfTest.app through
`support/macax.py` and the contract of ARCHITECTURE 5.9 (`run.sh ui`). See "Step 60" below.

Specified criteria: automated 109, `@ui` 145, `@ui @wip @manual` 8, `@wip` 1.

## Changes to the run 1 suite

| What | Why |
|---|---|
| features/specified/: synced with the input. New: US-3/AC24, US-7/AC23, US-9/AC21, US-9/AC22 | D22 |
| Tag lines of features/specified/ only: `@ui @wip` became `@ui`; `@wip` "story not in scope" became `@ui`; the left-out criteria became `@ui @wip @manual`; US-14/AC11 has no tag (automated) | scope of run 2. No specified step text changed |
| US-7/AC14, US-8/AC7, AC11, AC13, US-11/AC8: `@wip` became `@ui` | the app gives sleep and wake, the queue, the quit question and the empty dialog |
| corner_files "A disk that cannot keep rights ...": now "rights are not named"; the last step changed | D22, FD11 |
| steps of "Recovery with nothing to do changes nothing": the baseline is taken before `recover`, not at the start of the scenario (scenario text unchanged) | mistake in the test (build profile, scope.notes) |
| `run.sh api` also leaves out `@ui`; `run.sh ui` runs the app scenarios (step 60); a copied `.venv` is made anew | run 2 |
| New: corner_run2.feature, steps/run2.py, steps/app_build.py, load/features/app_times.feature | D22, E3, D1, Q2 |

## Criteria

| Criterion | Specified scenario | Note |
|---|---|---|
| US-1/AC1 | @ui | app: automated |
| US-1/AC2 | automated | panes are not observable: showGhosts false is checked |
| US-1/AC3 | automated |  |
| US-1/AC4 | automated |  |
| US-1/AC5 | automated |  |
| US-1/AC6 | automated |  |
| US-1/AC7 | automated |  |
| US-1/AC8 | @ui | app: automated |
| US-1/AC9 | @ui | app: automated |
| US-1/AC10 | @ui | app: automated |
| US-1/AC11 | automated |  |
| US-1/AC12 | @ui | app: automated |
| US-1/AC13 | automated |  |
| US-2/AC1 | @ui | app: automated |
| US-2/AC2 | @ui | app: automated |
| US-2/AC3 | @ui | app: automated |
| US-2/AC4 | @ui | app: automated |
| US-2/AC5 | @ui | app: automated |
| US-2/AC6 | @ui | app: automated |
| US-2/AC7 | @ui | app: automated |
| US-2/AC8 | @ui | app: automated |
| US-2/AC9 | @ui | app: automated |
| US-2/AC10 | @ui | app: automated |
| US-2/AC11 | @ui | app: automated |
| US-2/AC12 | @ui | app: automated |
| US-2/AC13 | @ui | app: automated |
| US-2/AC14 | @ui | app: automated |
| US-2/AC15 | @ui | app: automated |
| US-2/AC16 | @ui | app: automated |
| US-2/AC17 | @ui | app: automated |
| US-3/AC1 | @ui | app: automated |
| US-3/AC2 | @ui | app: automated |
| US-3/AC3 | @ui | app: automated |
| US-3/AC4 | @ui | app: automated |
| US-3/AC5 | @ui | app: automated |
| US-3/AC6 | @ui | app: automated |
| US-3/AC7 | @ui | app: automated |
| US-3/AC8 | @ui | app: automated |
| US-3/AC9 | @ui | app: automated |
| US-3/AC10 | @ui | app: automated |
| US-3/AC11 | @ui | app: automated |
| US-3/AC12 | @ui | app: automated |
| US-3/AC13 | @ui | app: automated |
| US-3/AC14 | @ui | app: automated |
| US-3/AC15 | @ui | app: automated |
| US-3/AC16 | @ui | app, by a double click; corner_app.feature opens the same folder by its path (fails on this build) |
| US-3/AC17 | @ui | app: automated |
| US-3/AC18 | @ui | app: automated |
| US-3/AC19 | @ui | app: automated |
| US-3/AC20 | @ui | app: automated |
| US-3/AC21 | @ui | app: automated |
| US-3/AC22 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-3/AC23 | @ui | app: automated |
| US-3/AC24 | @ui | app: automated |
| US-4/AC1 | @ui | app: automated |
| US-4/AC2 | @ui | app: automated |
| US-4/AC3 | @ui | app: automated |
| US-4/AC4 | @ui | app: automated |
| US-4/AC5 | @ui | app: automated |
| US-4/AC6 | @ui | app: automated |
| US-4/AC7 | @ui | app: automated |
| US-4/AC8 | @ui | app: automated |
| US-4/AC9 | @ui | app: automated |
| US-4/AC10 | @ui | app: automated |
| US-4/AC11 | @ui | app: automated |
| US-4/AC12 | @ui | app: automated |
| US-4/AC13 | @ui | app: automated |
| US-4/AC14 | @ui | app: automated |
| US-4/AC15 | @ui | app: automated |
| US-4/AC16 | @ui | app: automated |
| US-5/AC1 | @ui | app: automated |
| US-5/AC2 | @ui | app: automated |
| US-5/AC3 | @ui | app: automated |
| US-5/AC4 | @ui | app: automated |
| US-5/AC5 | @ui | app: automated |
| US-5/AC6 | @ui | app: automated |
| US-5/AC7 | @ui | app: automated |
| US-5/AC8 | @ui | app: automated |
| US-5/AC9 | @ui | app: automated |
| US-5/AC10 | @ui | app: automated |
| US-5/AC11 | @ui | app: automated |
| US-5/AC12 | @ui | app: automated |
| US-5/AC13 | @ui | app: automated |
| US-5/AC14 | @ui | app: automated |
| US-5/AC15 | @ui | app: automated |
| US-5/AC16 | @ui | app: automated |
| US-5/AC17 | @ui | app: automated |
| US-5/AC18 | @ui | app: automated |
| US-5/AC19 | @ui | app: automated |
| US-5/AC20 | @ui | app: automated |
| US-6/AC1 | automated |  |
| US-6/AC2 | automated |  |
| US-6/AC3 | automated |  |
| US-6/AC4 | automated |  |
| US-6/AC5 | automated |  |
| US-6/AC6 | automated |  |
| US-6/AC7 | automated |  |
| US-6/AC8 | automated |  |
| US-6/AC9 | automated |  |
| US-6/AC10 | automated |  |
| US-6/AC11 | automated |  |
| US-6/AC12 | automated |  |
| US-6/AC13 | automated |  |
| US-6/AC14 | automated |  |
| US-6/AC15 | automated |  |
| US-6/AC16 | automated | the 'changed' mark is the fingerprint plus the skip reason changedSince |
| US-6/AC17 | automated |  |
| US-6/AC18 | @ui | app: automated |
| US-6/AC19 | automated | marks and layout are the window: facts in the plan are checked |
| US-6/AC20 | automated |  |
| US-6/AC21 | @ui | app: automated |
| US-6/AC22 | @ui | app: automated |
| US-6/AC23 | automated | lighting up is the window |
| US-6/AC24 | automated |  |
| US-6/AC25 | automated |  |
| US-6/AC26 | @ui | app: automated |
| US-6/AC27 | automated |  |
| US-6/AC28 | automated |  |
| US-6/AC29 | automated | the reason code is checked only when the whole plan is refused: 5.8 has no field for why; AC28 also requires the `noTrash` warning |
| US-7/AC1 | automated |  |
| US-7/AC2 | automated |  |
| US-7/AC3 | automated |  |
| US-7/AC4 | automated |  |
| US-7/AC5 | automated |  |
| US-7/AC6 | automated |  |
| US-7/AC7 | automated |  |
| US-7/AC8 | automated |  |
| US-7/AC9 | automated |  |
| US-7/AC10 | automated |  |
| US-7/AC11 | automated |  |
| US-7/AC12 | automated |  |
| US-7/AC13 | automated |  |
| US-7/AC14 | @ui | app: automated |
| US-7/AC15 | @wip | coverage, mutation score and concurrency are build measures, not black box |
| US-7/AC16 | automated |  |
| US-7/AC17 | automated |  |
| US-7/AC18 | automated |  |
| US-7/AC19 | automated | memory storage has no door in the test program: the same rule is run with --cannot-keep tags on a disk |
| US-7/AC20 | automated |  |
| US-7/AC21 | automated |  |
| US-7/AC22 | automated |  |
| US-7/AC23 | automated |  |
| US-8/AC1 | @ui | app: automated |
| US-8/AC2 | automated | the button is the window: pause is checked. 5.8 does not say when a progress line is printed, so only its fields are checked when one is printed |
| US-8/AC3 | automated |  |
| US-8/AC4 | @ui | app: automated |
| US-8/AC5 | @ui | app: automated |
| US-8/AC6 | @ui | app: automated |
| US-8/AC7 | @ui | app: automated |
| US-8/AC8 | automated |  |
| US-8/AC9 | @ui | app: automated |
| US-8/AC10 | automated |  |
| US-8/AC11 | @ui | app: automated |
| US-8/AC12 | @ui | app: automated |
| US-8/AC13 | @ui | app: automated |
| US-8/AC14 | automated |  |
| US-8/AC15 | automated |  |
| US-8/AC16 | automated |  |
| US-8/AC17 | @ui | app: automated |
| US-8/AC18 | @ui | app: automated |
| US-8/AC19 | @ui | app: automated |
| US-9/AC1 | automated |  |
| US-9/AC2 | automated |  |
| US-9/AC3 | automated |  |
| US-9/AC4 | automated |  |
| US-9/AC5 | automated |  |
| US-9/AC6 | automated |  |
| US-9/AC7 | automated |  |
| US-9/AC8 | automated | selection in a pane is the window |
| US-9/AC9 | automated |  |
| US-9/AC10 | automated |  |
| US-9/AC11 | automated |  |
| US-9/AC12 | automated |  |
| US-9/AC13 | automated |  |
| US-9/AC14 | automated |  |
| US-9/AC15 | @ui | app: automated |
| US-9/AC16 | automated |  |
| US-9/AC17 | automated |  |
| US-9/AC18 | automated |  |
| US-9/AC19 | automated |  |
| US-9/AC20 | automated |  |
| US-9/AC21 | automated |  |
| US-9/AC22 | automated |  |
| US-10/AC1 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-10/AC2 | @ui | app: automated |
| US-10/AC3 | automated |  |
| US-10/AC4 | automated |  |
| US-10/AC5 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-10/AC6 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-10/AC7 | @ui | app: automated |
| US-10/AC8 | @ui | app: automated |
| US-10/AC9 | @ui | app: automated |
| US-10/AC10 | automated |  |
| US-10/AC11 | @ui | app: automated |
| US-10/AC12 | automated |  |
| US-10/AC13 | @ui | app: automated |
| US-10/AC14 | automated |  |
| US-10/AC15 | @ui | app: automated |
| US-11/AC1 | automated |  |
| US-11/AC2 | automated | the question is the window: deleteNow without confirm is refused |
| US-11/AC3 | automated |  |
| US-11/AC4 | automated | menu and wording are the window |
| US-11/AC5 | automated |  |
| US-11/AC6 | automated | wording is the window: refusal without --confirm and sizes in `trash list` |
| US-11/AC7 | automated |  |
| US-11/AC8 | @ui | app: automated |
| US-11/AC9 | automated |  |
| US-11/AC10 | automated |  |
| US-11/AC11 | automated |  |
| US-11/AC12 | automated |  |
| US-11/AC13 | automated |  |
| US-11/AC14 | automated |  |
| US-12/AC1 | @ui | app: automated |
| US-12/AC2 | @ui | app: automated |
| US-12/AC3 | @ui | app: automated |
| US-12/AC4 | @ui | app: automated |
| US-12/AC5 | @ui | app: automated |
| US-12/AC6 | @ui | app: automated |
| US-12/AC7 | @ui | app: automated |
| US-12/AC8 | @ui | app: automated |
| US-12/AC9 | @ui | app: automated |
| US-12/AC10 | @ui | app: automated |
| US-12/AC11 | @ui | app: automated |
| US-12/AC12 | @ui | app: automated |
| US-12/AC13 | @ui | app: automated |
| US-12/AC14 | @ui | app: automated |
| US-12/AC15 | @ui | app: automated |
| US-12/AC16 | @ui | app: automated |
| US-13/AC1 | automated | typing the name is the window |
| US-13/AC2 | automated |  |
| US-13/AC3 | @ui | app: automated |
| US-13/AC4 | @ui | app: automated |
| US-13/AC5 | @ui | app: automated |
| US-13/AC6 | @ui | app: automated |
| US-13/AC7 | automated |  |
| US-13/AC8 | automated |  |
| US-13/AC9 | @ui | app: automated |
| US-13/AC10 | automated |  |
| US-13/AC11 | @ui | app: automated |
| US-13/AC12 | automated |  |
| US-13/AC13 | @ui | app: automated |
| US-13/AC14 | automated |  |
| US-13/AC15 | @ui | app: automated |
| US-13/AC16 | @ui | app: automated |
| US-13/AC17 | @ui | app: automated |
| US-13/AC18 | automated |  |
| US-13/AC19 | @ui | app: automated |
| US-13/AC20 | @ui | app: automated |
| US-14/AC1 | @ui | app: automated |
| US-14/AC2 | @ui | app: automated |
| US-14/AC3 | @ui | app: automated |
| US-14/AC4 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-14/AC5 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-14/AC6 | @ui | app: automated |
| US-14/AC7 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-14/AC8 | @ui | app: labels and on/off values; 'shape or text' is looked at by the owner |
| US-14/AC9 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-14/AC10 | @ui | app: automated |
| US-14/AC11 | automated | reads both bundles (Info.plist, codesign); starts nothing |
| US-14/AC12 | @ui | app: automated |
| US-14/AC13 | @ui | app: automated |
| US-14/AC14 | @ui | app: automated |
| US-14/AC15 | @ui | app: automated |

## Decisions

| Decision | Scenarios |
|---|---|
| D1 | corner_run2: outside the sandbox, hardened runtime (bundle check). |
| D2 | US-11/AC6, AC7 (confirmation of empty). The dialog: US-11 `@ui`. |
| D3 | Claude parts: not built in phase 1. |
| D4 | No plugins: nothing to observe. |
| D5 | No batch rename screen: nothing to observe. |
| D6 | Choices for later phases and ADR-002: no package in phase 1, a build check. |
| D7 | Spotlight search: US-2 `@ui`. |
| D8 | Quit: US-8/AC7 (`@ui`), US-8/AC8 (automated, engine side). |
| D9 | Ask Claude: not built in phase 1. |
| D10 | Drop on a place: US-1. Sort order: US-3 `@ui`. |
| D11 | Recent moves (US-9, automated), drag with other apps (US-10, `@ui`), places and sidebar (US-5, `@ui`). |
| D12 | Sessions: not built in phase 1. |
| D13 | US-4/AC1 to AC3, `@ui`. |
| D14 | Sidebar sections: US-5/AC11, AC12 `@ui`. Compare button: phase 2. |
| D15 | Compare facts: US-6/AC19. Quick Look: US-2 `@ui`. |
| D16 | corner_files: Move or copy by key, origin and disk; corner_files: A cut and paste to another disk moves; US-6: US-6 AC3 (main); US-6: US-6 AC4 (main); US-6: US-6 AC23 (main); US-6: US-6 AC24 (main); US-6: US-6 AC25 (main). Drag keys and copy/paste. |
| D17 | Phase 0 fallbacks: network disk as FD10. |
| D18 | US-3/AC23, `@ui`. Second keys: US-12 `@ui`. |
| D19 | Trash picture: a picture, looked at by a person. |
| D20 | US-4/AC15, AC16, US-8 notices, US-12: `@ui`. |
| D21 | corner_files: A folder replaces a file, and the file goes to the Trash; corner_files: A file replaces a folder, and the folder goes to the Trash; corner_files: A disk that cannot keep rights gets the file, and rights are not named; US-6: US-6 AC27 (corner); US-6: US-6 AC28 (corner); US-6: US-6 AC29 (corner); US-7: US-7 AC19 (corner); US-7: US-7 AC22 (corner); US-9: US-9 AC20 (corner); corner_files: Undo of a replace with a folder brings both trees back |
| D22 | US-3/AC24 (`@ui`), US-7/AC23, US-9/AC21, AC22; corner_run2 (nested merge undo, undo of a copy, `._` in Trash and merge); corner_files (rights not named). |
| FD1 | corner_cli: --help works on every command; corner_cli: A plan has the named fields and changes nothing; corner_cli: A result has the named fields; corner_files: Move or copy by key, origin and disk |
| FD2 | Scenarios tagged `@FD2` in specified/ and corner_files (undo, two runs in one session); US-7/AC7, AC4, AC5, US-9 and US-8 use `session` and `pauseAt`. |
| FD3 | corner_cli: The calls of a trace are numbered from 1 and have the named kinds; corner_cli: A point that does not exist is wrong use and nothing runs; corner_cli: A stop before the first call leaves everything as it was; corner_cli: Recovery with nothing to do changes nothing; US-7: US-7 AC2 (main); US-7: US-7 AC3 (main); US-7: US-7 AC21 (corner) |
| FD4 | corner_files: Each disk has its own Trash; corner_files: A replace on a disk without a Trash warns, replaces and leaves nothing behind; US-11: US-11 AC4 (main); US-6: US-6 AC28 (corner); US-6: US-6 AC13 (main); corner_files: A confirmed empty removes the items of every disk |
| FD5 | corner_files: A folder replaces a file, and the file goes to the Trash; corner_files: A file replaces a folder, and the folder goes to the Trash; US-6: US-6 AC27 (corner); US-6: US-6 AC28 (corner); US-6: US-6 AC29 (corner); corner_files: Undo of a replace with a folder brings both trees back |
| FD6 | corner_data: After a recovery no journal is left; US-7: US-7 AC3 (main); US-7: US-7 AC10 (corner); US-7: US-7 AC20 (corner). Also US-7/AC3 and AC10. The temporary names .werf-* are checked; journal line contents are not. |
| FD7 | corner_files: A put back that is killed at any step leaves the file at one of its two places; US-7: US-7 AC3 (main); corner_files: An undo of three items that is killed at any step is finished or taken back per item |
| FD8 | corner_files: An undo of which nothing can go back changes nothing; US-9: US-9 AC5 (main); US-9: US-9 AC20 (corner); corner_files: An undo of many items with one old place taken puts the others back |
| FD9 | corner_cli: On one APFS disk a copy is a clone; US-7: US-7 AC1 (main); US-7: US-7 AC3 (main) |
| FD10 | corner_files: A disk without a safe rename still does not overwrite a taken name; US-7: US-7 AC3 (main) |
| FD11 | corner_files: A disk that cannot keep rights gets the file, and the loss is named; US-7: US-7 AC19 (corner); US-7: US-7 AC22 (corner) |
| FD12 | corner_cli: Wrong use ends with 2 and says so on stderr; corner_cli: Paths outside the folder of --root are refused; corner_files: Skipped items end with exit code 0; corner_files: A source that does not exist is refused; corner_files: A disk that is too small ends outside a session with 1; US-11: US-11 AC10 (corner); US-7: US-7 AC5 (main); US-7: US-7 AC6 (main) |
| FD13 | US-9/AC21, AC22; corner_run2: nested folders, undo of a copy. |
| FD14 | The run 1 suite, unchanged but for D22. |
| E1 | US-7: US-7 AC3 (main); US-7: US-7 AC20 (corner). Harness: disk images made once, copied per scenario, always detached. |
| E2 | corner_cli: The calls of a trace are numbered from 1 and have the named kinds; US-7: US-7 AC1 (main). Harness: 100 MB file made once per run. |
| E3 | corner_run2: no names of 5.9 in Werf.app, bundle id, runtime. All app scenarios drive WerfTest.app. |
| E4 | The eight criteria tagged `@manual`. |
| Q1 | load: Plan with ghost files for <count> items. load/features/load.feature (`run.sh load`). |
| Q2 | load/features/app_times.feature (`@ui`, `run.sh ui`). |

## Rules

| Rule | How |
|---|---|
| NAT-06 | stop at every step (US-7/AC3), journal cleanup, half written files (corner_data). File coordination itself is not observable. |
| NAT-07 | outside writers between plan and run, during a copy, conflict copy, half written data file and list line. |
| NAT-08 | copy with the network denied (sandbox-exec). App offline: US-14/AC6 `@ui`. |
| NAT-09 | fixed clock: 29/31 days, DST span, two time zones. App: US-7/AC14, US-14/AC12 `@ui`. |
| NAT-12 | Q1 times here; Q2 in app_times.feature; idle CPU and memory by hand (US-14/AC5). |
| NAT-13 | US-14/AC8 `@ui`; corner_a11y.feature. |
| NAT-15 | --help, exit codes, stderr, --json, stdin closed so a prompt cannot wait. |
| NAT-16 | newer version (the report of `data check` differs from that for version 1; the file is unchanged), added field in a move. Keeping unknown fields of `settings.json` is not provable here (no command of 5.8 writes it): that scenario is `@wip`, and the unchanged-file check of the newer version cannot fail for the same reason. Previous version: version 1 is the first. |
| NAT-18 | odd names, bad request, names not allowed, paths outside --root. |
| BDD-04 | features/specified/ holds all 14 files; only tag lines were added. |

## Quality targets (ARCHITECTURE section 7, phase 1)

| Target | Test |
|---|---|
| Ghost files 300 ms (10), 2 s (2,000), test program (Q1) | load/features/load.feature |
| Launch 2 s, open folder 1 s, one bar 100 ms and filter 200 ms, ghost files in the app | app_times.feature (`run.sh ui`); also US-3/AC14, AC15, US-12/AC11 |
| First preview 500 ms | no test: the preview area is not built in phase 1 |
| Switch view; delay before a command of Claude; change of state of sessions | not built in phase 1 |
| Capacity: 20,000 items, stack 200, queue 2,000, 100,000 items | app_times.feature; US-3/AC18; US-7/AC13 (content). The stack of 200 has no scenario |
| Idle CPU and memory; long use 7 days | by hand (US-14/AC5; the user) |
| Restore 10 minutes; usability | by hand (US-14/AC4, AC9) |
| 0 items lost, 0 partial files | US-7/AC3, put back sweep in corner_files |
| Outside change shown in 2 s | US-3/AC13, AC22 (`@ui`, manual) |
| Times within 1 s after sleep, zone, DST | US-14/AC12, US-7/AC14 (`@ui`), clock scenarios |
| Privacy: 0 connections; no names in the log | US-2/AC6, AC16, US-14/AC10 (`@ui`); AC7 by hand |
| Compatibility: macOS 27.0, local signature | US-14/AC11 (automated) |
| Coverage, mutation score, concurrency | build step, not in this suite |

## Limits of what a scenario proves

- "The release app holds nothing of the test build" first searches Werf.app, then runs the same search on WerfTest.app as a control. If the search cannot find a name there either (a compiler may keep a short text inside instructions), the scenario is skipped: not proven, and not passed. No decision fixes how the names must appear in a binary.
- "A disk that is too small ends outside a session with 1": ARCHITECTURE 6.2 checks the space before the start, so the run is refused at once. FD12's "a run that pauses on a full disk outside `session` is cancelled" is not covered.
- `notKept` values are not fixed by 5.8; US-7/AC19 and AC22 only ask that an entry holds "tag".

## Regressions

input/regressions/ is not present: none.

## Assumptions (where the specs leave a detail open)

- `--json` is put after the command, as the specified scenarios write it; if that is wrong use, before it. Other global options stand before the command.
- `moves list` entries are objects with an `id`; places are strings relative to --root; times are ISO 8601 UTC. Other field names are not assumed.
- `trash list` entries carry a name or path and `size` (or `bytes`) in bytes.
- A paused run prints a line holding "paused"; a refused command names its reason code on stdout or stderr.
- A source changed by another program gives `changedSince`; a locked file gives `noAccess`.
- A fingerprint is an object with the size as a value and a key holding 'mod' or 'mtime' for the date (US-6/AC19).
- A settings conflict copy is named like a Dropbox one, and `data check` prints its name.
- Plans, choices and requests are files in `<root>/requests/`, passed relative to the current folder, which is --root.
- When a `session` line is not understood or an undo is refused, the program may print no result line; the harness then waits a few seconds and quits.

- The bundle checks take `RELEASE_BUNDLE`, else `Werf.app` next to `APP_BUNDLE`.
- "Signed with the local certificate" is checked as the authority "Barry Local Code Signing" (build profile).
- An undo gives exactly one entry of its own: after a move and its undo the list has two entries.

## Findings for the specification

- 5.8 names no fields for `moves list`, `trash list`, `data check`, `progress`, `held` or state lines, and no output for a refused plan.
- 5.8 puts options before the command; the US-7 scenarios write `run --json` and `recover --json`.
- 5.8 does not say what `quit` does while a run goes on (US-8/AC7).
- US-11/AC8 cannot be tested with the test program (`trash empty` cannot name what was counted): app only.
- US-7/AC19 asks for the storage in memory, which the test program does not offer.
- US-8/AC11 asks for two lanes; 5.8 says the test program does one item at a time.
- `data check` says "newer" or "read only" for a data file of a newer version.

## Not tested, with the reason

- Keeping unknown fields of `settings.json`: no command of 5.8 writes that file, so the scenarios "unchanged" and "unknown fields kept" cannot fail on a normal build.
- Cancel of a waiting run in the queue: `{"do":"cancel"}` names no run, and at `pauseAt` the program takes only continue, pause and cancel.
- Rights 0700 and 0600 of the data folder: no command of run 1 writes it. Only the state folder is checked.

## Step 60: the app scenarios

`run.sh ui` runs `features/` with `@ui` or `@a11y`, without `@manual` and `@wip`, then
`load/features/app_times.feature`. Both go into `reports/ui.json`. It stops first when the Accessibility
permission is missing. Each scenario has its own test folder (`--test-folder`) and its own app process,
ended in `after_scenario`. `reports/ui-debug.txt` holds the screen and state of a failed scenario.

Steps: `features/steps/zz_ui_*.py`, `load/features/steps/app_times.py`. Harness: `lib/ui.py`, `lib/uisteps.py`.
Where an API step has the same text, the app's version runs in app scenarios only. `lib/texts.json` is a copy
of the texts of step 4. Controls are found by those texts and by the identifiers of 5.9.

Added: `corner_a11y.feature` (11 views without an unnamed control; 3 `@manual`), `corner_app.feature`
(a protected folder opened by its path).

### Stay `@manual`

| Scenario | Reason |
|---|---|
| US-3/AC22 | a real network disk (build profile, E4) |
| US-10/AC1, AC5, AC6 | a real browser and mail application (E4) |
| US-14/AC4, AC5, AC7, AC9 | a timed restore, idle use, an hour with a connection monitor, a person without a manual (E4) |
| Larger text | the accessibility tree does not show text size |
| Light and dark mode | the tree does not show colours or contrast |
| Nothing is told by colour alone | the tree does not show shapes, lines or weights |

No scenario is `@manual` for a missing seam or label.

### Differences between the build and the specs

| Scenario | Difference |
|---|---|
| corner_app: A protected folder opened by its path in the one bar (US-3/AC16) | After Enter the pane keeps its folder, but Werf says nothing: no `msg.noAccess`, no button. A double click on the same folder shows both (SC2, "Folder protected by macOS"). |

### How some criteria are checked

- A long copy ("5 GB", "15 seconds") is a small file held or slowed by `speed`, with the clock of `test.json`.
- US-1/AC1: "added 2 days ago" is the order in which the files are made; the older one gets the newer date modified.
- US-1/AC12: the drop needs ghost files because of a name clash (WRF-R06: a hidden pane alone does not ask for them on a drop on a place).
- US-3/AC9: the second pane is hidden first, so there is room for the added column.
- US-3/AC14, AC15, US-12/AC11: from the `time` lines of 5.9. US-12/AC11 uses 20 runs; AC15 one run each.
- US-5/AC8: "Finder's own list" is the one `test.json` gives; it stays as it was.
- US-7/AC14: the run works 2 s by the test clock; a notification would mean that the 5 minutes of sleep counted.
- US-8/AC4: the click in the Dock is a press on the Dock item.
- US-10/AC2, AC15: a real Finder window in the virtual Mac. US-10/AC8, AC9: `dragOut` of 5.9 stands for the web page.
- US-12/AC10: each action of the menus is looked up with `>` in the one bar (NAVIGATION 3); they are not all run.
- US-13/AC20: the `revealed` line of 5.9, not a Finder window.
- US-14/AC12: the list shows minutes, so "right to 1 second" is checked to the minute.
- US-14/AC14: 5.3 does not fix the fields of a place. The "sync app" copies Werf's own entry for one folder, points it at another and gives it a new id.
- US-14/AC1, AC3: 5.9 does not say how `<command>` and `<setting>` are spelled in `settings:` identifiers; the steps match a part of them (`secondPane`, `ghost`).
- Sizes are read with a comma or a point as decimal mark.

### Questions for the specification

- 5.3: what are the fields of an entry of `places.json`?
- 5.9: are `<command>` in `settings:key:<command>` and `<setting>` in `settings:<setting>` the text keys without `cmd.`, or something else?

### Accessibility result

All 11 views have no control without a name. The buttons of the window and of scroll bars (made by macOS) are
left out of the check.

## Step 60, run 3: the app scenarios of phase 2

All screen steps of US-15 to US-22, `corner_run3_ui` and the two phase 2 load scenarios are written.
`corner_a11y.feature` has a new outline with 6 views of phase 2: lower area with a terminal and a Claude tab,
boat panel, session list, changes view, fifth settings tab, notice of a plan.
No scenario moved to `@manual`. The seam of 5.9 was enough.

### Stay `@manual` in run 3 (already tagged by the story)

| Scenario | Reason |
|---|---|
| US-16/AC17, AC25 | macOS Full Disk Access needs a person |
| US-22/AC2 | a restore of a copy by a person (build profile) |
| US-22/AC4, AC5 | idle load and a connection monitor over time, by hand |
| US-22/AC8 | the picture in the Dock, by eye |
| US-22/AC12 | a person who has not read a manual |

Also by eye: US-14/AC8 "also shown by a shape or text", and the six boat pictures.

### How run 3 criteria are checked

- US-22/AC7: VoiceOver is not switched on. The tree is read: no control without a name.
- US-22/AC11: the accessibility interface shows keyboard focus only in the terminal. The test counts Next and
  Previous Area from the terminal (order of NAVIGATION) and checks the effect. This may also be a gap for VoiceOver users.
- US-22/AC6: the failed move is a run paused on a full disk; the log is read with `log show` in the VM.
- US-22/AC9: "Share log" goes through the real save panel; the saved file is read.
- US-21/AC13: the 1 GB limit is taken as 1,000,000,000 bytes.
- US-21/AC23 and the load test: the added time is the time of the hook calls around a command.
- US-19/AC9: the stand-in writes no settings file, so this shows only that Werf itself changes nothing in `home/.claude`.
- US-19/AC8: the list of added entries is only checked to be non-empty; the specs do not give its content.
- US-16 "comes to the front": the `openedIn` line of 5.9.

### Questions for the specification (run 3)

- US-20/AC16 needs a plan step that copies. ARCHITECTURE 5.4 lists only move, rename, makeFolder and trash.
  The step sends `copy`; the build accepts it.
- What entries does "Connect Claude" list (US-19/AC8)?

### Observation, not asserted

After 20 commands that changed nothing, the version store still held about 250,000 files. ARCHITECTURE 6.6 says
those copies are thrown away.

### Results of the run in the VM (25 Dec 2026)

330 app scenarios ran: 327 passed, 3 failed. After a fix of one test, that scenario passed again on its own.

| Scenario | Class | What happens |
|---|---|---|
| US-15/AC19 | build differs from the specs | An item in a folder without write rights is reported as "it is locked by another user". The UX texts ask for `reason.noAccess`, "no access to it". |
| US-16/AC20 | intermittent, cause not known | Once, a click on the toolbar button did not hide the lower area. It passed in three other runs. |
| US-14/AC1 | test bug, fixed | The test used Option-Cmd-J as a free key. Phase 2 gives it to New Claude Tab. It now uses Option-Cmd-Y. |

Accessibility: no `@a11y` scenario found a control without a name (17 passed, 3 `@manual`: text size, light and
dark mode, colour alone). Focus: outside the terminal the accessibility interface reports only the window
(see US-22/AC11 above).

The non-UI scenarios also ran in the VM, because `lib/werf.py` now makes the suite folder under `/tmp`:
216 passed. 10 failed only because the VM copy holds no `Werf.app` (`RELEASE_BUNDLE is not set`).
`run.sh api` on the host sets it.

## Review of the suite (SR findings, step 45)

- SR-01, SR-02, SR-07: the output of `data check` and of a refused call is not fixed by 5.8 or 5.4. The steps now accept the file name or path, any word or code for "newer", a `.broken-` file, and any refusal for a bad request. SR-02 also checks that no allowance survives (default "no").
- SR-03: the hook rows have their own limit: 2 s plus 0.5 s start margin; 1 s plus 0.5 s for the end of a session (5.5). US-21/AC18 is specified; its step is 2 s plus the same margin.
- SR-06: all seven names of the finish line are searched in Werf.app. A search that cannot find them in WerfTest.app gives a skip with the text "WARNING, not proven".

### Keyboard rules of NAVIGATION 5 and their scenarios

| Rule | Scenario |
|---|---|
| Only Cmd keys and Ctrl-Tab are Werf's in a terminal; Esc, Tab, Enter, F5, F6 go to the program | corner_run3_ui "<key> in a terminal changes no file" (F5, F6); US-16/AC14, AC23 |
| Cmd-Z, Cmd-X, Cmd-D, Cmd-B and Backspace keys do nothing in a terminal | corner_run3_ui, rows Cmd-Z, Cmd-X, Cmd-D, Cmd-B, Cmd-Backspace, Backspace |
| A notice never moves the keyboard in or out of a terminal | corner_run3_ui "A notice that appears does not move the keyboard"; US-20/AC7 |
| Ghost files by a drop, Look, Launch or Put Back take the keyboard to the pane | corner_run3_ui "Ghost files that the user asked for"; US-21/AC3 |
| Cmd-C, Cmd-V, Cmd-A are for the text; Cmd-K opens the one bar | not covered: no criterion or decision gives an observable result |
| Boat, session list, panel of SC13 arrows and Enter | US-22/AC11 (keyboard only) |
| Claude tab stopped or ended: Enter presses its button | US-17/AC7, AC8 |
