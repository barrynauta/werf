# Run journal: werf

## 23 Dec 2026: handover prepared (steps 10, 12a and 20a)

- Input frozen: 61 files copied from the approved steps 1 to 4 (approvals of 23 Dec 2026). The mock-up is left out, because SCREENS.md and THEME.md hold what it decides. Copy script: `copy_specs.py`.
- `./factory all-checks werf` (engine cc0452a): 14 stories, 253 criteria, 0 extraction issues, 0 spec feedback findings.
- Gate of step 30: not passed yet, as expected: no decisions, and the AI risk classification is proposed but not confirmed.

## 23 Dec 2026: review, decisions and build profile (steps 12b, 20b, 29, 30)

- 12b and 20b by a separate agent (Sonnet): 12 findings, 5 blocker and 7 major, 0 minor.
- Barry answered C1 to C3 ("C1 yes C2 yes C3 yes"): D21. The other nine were settled at the handover. The specs were changed, not only the decisions: architecture 4.10, 5.8, 6.2, section 7 and 9.2; six new criteria (US-6 AC27 to AC29, US-7 AC21 and AC22, US-9 AC20); three texts.
- A small test with two disk images: exFAT cannot rename without replacing and gives an empty file another file id at a rename (T5).
- Input copied again. Gate passed: 15 decisions, 0 blockers open. `build.yaml` proposed: 111 criteria in run 1. Dry run without problems.
- Barry approved the changed steps 1 to 4 and the start of run 1 ("yes", 23 Dec 2026): 111 criteria, estimate 50 to 70 USD.

## 23 Dec 2026: run 1, the core

- 14:44 to 16:17, engine cc0452a, agent cost about 37.38 USD (estimate was 50 to 70). Verdict **GOOD ENOUGH**: 104 of 111 criteria (93.7 %, minimum 90 %). Final suite: 186 passed, 1 failed, 154 not in scope of this run.
- The failed scenario ("Recovery with nothing to do changes nothing") is a test bug: by hand, `recover` leaves the file as it is and adds only `state/`.
- US-7 AC3 (stop at every step, on real test disks) ended in an error once and passed before and after it, and once more on its own (27 s). Watch it.
- Six criteria have no test through the test program: US-7 AC14 (a real sleep) and AC15 (coverage, a build measure), US-8 AC7, AC11 and AC13, US-11 AC8.
- Own check by the operator, apart from the suite: copy and move, each with replace, merge and keep both, with and without a safe rename, stopped after every call and then recovered: 236 stops on one APFS disk, no content lost, no temporary file left.
- Coverage of WerfCore 98.3 %, mutation score 81 % (sample of 107), both measured by the build itself.
- The two "secrets" of the scan are in build cache files that are not in the repository. The seven in this export are fingerprints of files in RUN.json.
- For run 2: the 18 choices in `runs/run1/build/DEVIATIONS.md`, a glossary with the build, and the parts of the real Trash.

## 23 Dec 2026: run 2 prepared, the app

- PR 8 merged. The 18 choices of the builder: 14 technical ones confirmed; Barry answered E1 to E4 on the other four: D22. Four new criteria (US-3 AC24, US-7 AC23, US-9 AC21 and AC22): 263 in all.
- Architecture 5.9 (new): the contract of the test build WerfTest.app. Reason: in Quadrant 90 criteria could not be automated in the first round, because the specs named no way to fake or see something.
- A second reader (Sonnet) checked 149 criteria against 5.9: 136 testable, 8 with a gap, 5 for a person; 15 unclear points. All worked in; `build.yaml` has 255 criteria in scope and 8 for a person.
- Gate passed, dry run complete. Before the start: put the wider driver of the Quadrant suite in `tests/work/support/` of the new run.
- Waiting for the owner: approval of the changed steps 1 to 4, and the start of run 2. Estimate: 90 to 130 USD, a repair round 40 to 65 USD more.
- Barry approved the changed steps 1 to 4 and the start of run 2 ("yes", 23 Dec 2026): 255 criteria, 90 to 130 USD.
- Started 17:31 with engine cc0452a, as an extension of run 1; the wider driver of the Quadrant suite is in `tests/work/support/`.

## 24 Dec 2026: run 2, the app

- 23 Dec 17:31 to 24 Dec 10:34, engine cc0452a. Real agent cost about 56 USD (estimate 90 to 130). The engine reports 98.65, because a resumed agent reports the total of its whole session and those are added up.
- Verdict **GOOD ENOUGH**: 254 of 255 criteria (99.6 %, minimum 90 %). Scenarios: 364 passed, 0 failed, 13 not run (11 for a person). A second round gave the same results.
- The criterion without a scenario, US-7 AC15, is a build measure. The build measured it itself: coverage of WerfCore 97.6 %, mutation score 82 % (a sample).
- The fix round had one failure: a protected folder typed in the one bar (US-3 AC16). Fixed.
- The run stopped at 01:19, because macOS asked whether codesign may use the signing key. The owner allowed it, and the run went on at 08:40.
- Security: the five Semgrep findings are in the builder's test scripts and in a package. The scan has no rules for Swift.

Own check by the operator, apart from the suite:

| # | Finding | How sure | Weight |
|---|---|---|---|
| O1 | At the first start, without Full Disk Access, macOS asks for access to Downloads. Until it is answered, both panes stay empty and Werf does not react. Cause: `AppModel.watch` opens the folder of a pane to watch it, also when that pane is closed on purpose so that macOS asks nothing. | seen on the owner's Mac | must be fixed: the app has to work the moment it opens |
| O2 | One journal with a damaged line stops the recovery of all others, at every start, and the app says nothing. Nothing is deleted. | proven with `werfcore-test` | must be fixed |
| O3 | At a conflict in a settings file, a failed copy is ignored and the file is overwritten. | read in the code | should be fixed |
| O4 | In a busy folder the counting of folder sizes starts again at every change and may never end. | read in the code | should be fixed |
| O5 | Recovery after a crash runs on the main thread, so a slow disk freezes the window. | from the design review, not checked | should be fixed |

- Why the suite missed O1: the test build uses a made-up world in a test folder, so macOS never asks there. A first start of the real app belongs in the checks of a personal app.
- The smoke test passed, `Werf.app` holds nothing of the test build, and no test disk was left mounted.
- Waiting for the owner: a small repair of O1 to O5.
