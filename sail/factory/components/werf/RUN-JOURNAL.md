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
- The owner approved a small repair of O1 to O5 ("yes", 24 Dec 2026), for at most 20 USD.

## 24 Dec 2026: run 2b, the repair of O1 to O5

- 10:40 to 13:29, engine cc0452a, a copy of run 2 (`./factory baseline werf run2 run2b`, patch round 1 of 2). Real cost about 14.4 USD: the builder 11.2, the design review 1.5, two reports 1.7. The engine reports 105.67, for the reason named at run 2.
- Verdict **GOOD ENOUGH**: 254 of 255 criteria. Scenarios: 367 passed, 0 failed, 13 not run (11 for a person). A second round gave the same results. Everything that passed in run 2 still passes.
- The builder repaired all five, each with a test of its own that fails without the repair. Its choices are at the top of `runs/run2b/build/DEVIATIONS.md`.

| # | Checked by the operator, apart from the builder |
|---|---|
| O1 | `Werf.app` opened in a clean copy of the test Mac. Before: macOS asks a question and the main thread hangs in `open()`. After, also with the signed app: no question, and the main thread is free. |
| O2 | Three new scenarios, `corner_run2b.feature`: all three failed on run 2 and pass now. |
| O3, O4, O5 | Not checked apart from the builder's own tests. |

Changes by the operator during the run:

- No agent wrote user interface tests again (step 60), because the suite was unchanged except for `corner_run2b.feature`. The first round on the screen was started by hand with `ui_vm.py`.
- The engine stopped at 12:15 because its files changed: the owner merged a new status view into SAIL from another session. That code only reads. The step was run again with a separate copy of the pinned engine.
- US-10 AC11 then failed once. Cause: a timing fault in the test. Werf puts the file in place and then removes its temporary folder, and the test looked in between. The step now waits for the end, and also requires that no temporary folder is left. It passed 15 of 15 times, and the second round, the count and the report were made again. The build did not change. The first round is from before this change of the step.

Also checked:

- Werf opened no network connection (`lsof`, five looks after a start) and does not link a network framework. This was needed because the scenario of US-2 AC6 cannot fail.
- The two "secrets" of the scan are a temporary token of the build agent in a build cache. That cache is not in the repository.

For the next repair, both read in the code by the design review and by the operator, and not reproduced:

| # | Finding | Effect |
|---|---|---|
| O6 | When the end line of an item cannot be written to the journal, as with a full start disk, the run throws and its undo data is dropped (`Runner.runItem`, `OperationQueue`). | the undo of that run can be lost |
| O7 | "Empty Trash" does not go through the queue that quit and eject look at (`TrashKeeper`, `AppModel.quit`). | Werf can quit halfway without a question, and a part of the Trash stays |

Waiting for the owner: his own check of the app, with the eight criteria for a person.

## 24 Dec 2026: run 2c, the repair of O6 and O7

- The owner asked for both ("fix both werf risks, the undo one first"). A copy of run 2b (`baseline werf run2b run2c`), patch round 2 of 2. Claude Code changed the code itself; no agent of the factory wrote.
- Both were first reproduced with tests that failed on run 2b. O6 also with the real tool on a disk of 16 MB that got full while 300 files were moved:

| | Run 2b | Run 2c |
|---|---|---|
| after the cancel | no result | "cancelled", 121 done |
| undo with room again | "nothing to undo", 134 files stayed moved | all 300 files back |

- What changed and what was chosen: top of `DEVIATIONS.md` and `BUILD-LOG.md` of the build. Five new texts, approved by the owner the same day and added to step 4.
- Trial round on a copy with an ad hoc signature: 364 scenarios passed, 1 failed. The one is US-14 AC11, which asks for the owner's certificate. All 164 scenarios on the screen passed, in two test Macs at once, and the timing scenarios alone after them.
- The owner signed the build with `stack.sh up` (25 Dec 2026, 13:23), because the signing key needs the owner's own login session.
- Official round of 25 Dec 2026, 13:24 to 14:23, with the engine at the pinned cc0452a: **GOOD ENOUGH**. 367 scenarios passed, 0 failed, 13 not run (11 of them for a person), and the second round gave the same. 254 of 255 criteria; the last one, US-7 AC15, is a measure of the build itself.
- First start of the signed app in a clean test Mac: no question from macOS, no freeze.
- The agents of this round (design review and report) cost 0.66 USD. The design review found two rules not met, both already so in run 2b: the app writes no log to the log of macOS (NAT-11), and there are no approved reference screenshots (NAT-20).
- `QUALITY.md` of the build still describes run 2b, and `smoke.sh` was not run on run 2c.

Run 2c is the build to use. Waiting for the owner: the eight criteria for a person.

## 25 Dec 2026: run 3 prepared, build phase 2

- Barry approved the stories, the screens, the price (70 to 100 USD, 7 to 10 hours) and the start: "Yes, no stop needed".
- A second reader (Sonnet) checked the 153 criteria against the test contract: 18 gaps and 9 contradictions, all worked in (`validation/05-r3`, D27). 146 new criteria in scope, 7 for a person.
- 93 files copied, sha256 in `specs/SOURCES.json`. Gate passed.
- The engine is a separate copy at cc0452a, so work on SAIL cannot stop this run.

## 25 and 26 Dec 2026: run 3, build phase 2

- 25 Dec 15:04 to 26 Dec 03:49, engine cc0452a. Verdict **GOOD ENOUGH**: 400 of 401 criteria; the last one, US-7 AC15, is a measure of the build itself. Scenarios: 558 passed, 0 failed, 20 not run (18 of them for a person). The second round gave the same.
- Real cost about 75 USD, within the approved 70 to 100. The engine reports 129.02, because it counts a session that goes on twice.
- After the first full screen round two scenarios failed. US-15 AC19 gave a wrong reason for an item that cannot leave its folder; the builder repaired it.
- The other, US-16 AC20, was no fault of Werf. In a new test Mac macOS shows a Tips message after about five minutes. It lay over the button and took the click; the log of macOS names it. A small helper in the test Mac now presses its Close button (`vm_close_tips.py`), and the scenario passes since.

Changes by the operator (Claude Code, on the owner's go-ahead), all in the pinned copy of the engine and only for this run:

- An exception, with path and checksum, for four files that the engine took for instructions to agents: one in the MCP package, and three copies of Werf's own plugin file. The owner looked at this alarm himself.
- The time limit of the screen tests went from one to two hours, and their output is kept while they run. The first round had reached the limit, and its results were lost.
- The suite was sealed again twice, at 01:00 and 01:20. The first time for a try against the Tips message that did not work, the second time to take that try out. The suite ended with the checksum that it had before.

The builder made 14 choices where the specs were silent; all are accepted (D28).

The design review of this run read two faults in the code that no scenario covered:

| # | Finding | Effect |
|---|---|---|
| P1 | A list of changes that cannot be read, or one bad line in it, counted as empty (`VersionFolder.read`, `clean`) | the next start removed the earlier versions |
| P2 | Pasted text could hold the end mark of a paste (`PathText.markedPaste`, `TerminalScreen.paste`) | what followed ran as a command |

## 26 Dec 2026: run 3b, the repair of P1 and P2

- A copy of run 3 (`baseline werf run3 run3b`, patch round 1 of 2). Claude Code changed the code itself; no agent of the factory wrote, so this round cost nothing extra.
- Three new scenarios on a real screen, `corner_run3b.feature`. All three failed on run 3, and on run 3b they pass. The command in the pasted text really ran on run 3.
- What was chosen: top of `DEVIATIONS.md` and `BUILD-LOG.md` of the build (D29).
- `swift test`: 334 tests passed. One older test failed 2 of 9 times because it looked before the second pane was there; it waits now.
- **This round ran without the engine.** Its exception for the four files names run 3 only, and the operator did not widen it. The same suite and the same measuring programs were called directly. So there is no new design review, no code scan by Semgrep and Sonar, and no report by an agent. `RUN.json` of run 3b holds the steps of run 3.
- Round of 26 Dec 2026, end 05:47, the same suite and programs at the start and the end: **GOOD ENOUGH** by the measuring programs. 561 scenarios passed, 0 failed, 20 not run (18 of them for a person); the second round gave the same. 400 of 401 criteria; the last one, US-7 AC15, is a measure of the build itself.
- `acceptance.md` of run 3b says "factory alone (no hand fix recorded)". That is not right: the repair is by hand, as the first line of this section says.

Still open from the design review of run 3, none repaired:

| # | Finding |
|---|---|
| P3 | Rules about changes and tools stand in the app, not in the core (NAT-04) |
| P4 | `changes.jsonl`, `sessions.json` and `access.json` have no version (NAT-16) |
| P5 | Werf looks once a second for its sessions, and five times a second in each tab, while 6.3 says that there is no polling. The idle load of 0.2 % is within the target |
| P6 | No line in the log when a file or a setting widens the access of sessions (OWT-A09) |
| P7 | Fixed sizes in about 39 lines of the views (NAT-19) |
| P8 | Saving the data of the user can hold up the window, when another program is slow with the same file (NAT-03) |

The raw lists of Semgrep, Opengrep and gitleaks are not in the repository: almost all of their lines are about packages of others, and those are not in the repository either.

Run 3b was the build to use until run 3c, below. Waiting for the owner: 15 criteria for a person, his approval of the 42 reference pictures, and one real session of Claude Code. Every test of phase 2 used a stand-in.

## 26 Dec 2026: run 3c, a program in a tab did not know its folder

- Found by the owner in daily use: in a Claude tab in a folder below Downloads, the start hooks of Claude Code hung.
- Cause, shown step by step: Werf did not pass the name of the folder (`PWD`) to the programs in a tab. Where macOS does not let zsh read the folder, zsh calls it `.`, and pyenv 2.6.27 looks for its settings from `.` without end. No scenario covered it, because every test folder can be read.
- A copy of run 3b (`baseline werf run3b run3c`, patch round 2 of 2). Claude Code changed the code itself: one line in `TerminalProcess.swift` and one in `Programs.swift`. No agent of the factory wrote.
- Two new unit tests in `TerminalTests.swift`; both failed before the repair. All 336 unit tests pass. There is no new scenario in the suite.
- Round 1 of 26 Dec, 08:31 to 09:20: **GOOD ENOUGH** by the measuring programs. 561 scenarios passed, 0 failed, 20 not run (18 of them for a person); 400 of 401 criteria, as in run 3b. Suite and programs had the same checksums at the start and the end.
- Round 2, at the same time in a second test Mac: the same, 0 failed. Its first start of the screen tests stopped at once, because the operator had not copied a settings file; it ran again from 08:45 to 09:31 with the same programs.
- As run 3b, this round ran without the engine: no new design review, no scan by Semgrep and Sonar, and `acceptance.md` wrongly says "factory alone (no hand fix recorded)". `RUN.json` holds the steps of run 3.

Run 3c is the build to use, and the base of run 4 (phase 3). The checks for the owner named above still stand.

## 26 Dec 2026: run 4 prepared, build phase 3

- Barry approved the screens on the sketches and the start: "please go ahead, no need for input". Expected 70 to 100 USD in API prices, on his Claude subscription; he set no stop.
- 155 new criteria in 11 stories, 152 for the suite. A second reader found 24 points in the last round, no blockers; all worked in (`validation/04-r3`).
- The exception of the engine's guard now also names run 4: the same four paths and the same checksums as in run 3, checked again on 26 Dec before the change. Barry asked for it.
- The input scan (step 10a) ran for the first time on this component. Its four hits are examples in the engine's own texts (E5); no file of Werf has a hit. Gate passed.
- The factory runs from its own worktree (`_tools/werf-p3.sh`), so work on other branches cannot change its input.

## Run 4, the guard stopped the write step (26 December 2026, 12:39)

- Both writers were ready. The engine then found one configuration file that is not on the list: `.mcp.json` in `build/work/.build/stage-parts/38147`.
- It is a copy of Werf's own reviewed plugin file (same SHA-256, 92b2896c). The test helper `Tests/app/werf.py` copies the parts of the app there and removes them when it ends. Process 38147 was cut off before that.
- The operator moved that folder out of the run and changed nothing in the guard. No other new configuration file was there.
- The engine had logged the code writer as ended without an error, but had not yet put it in `RUN.json`. The operator copied that record from `RUNLOG.jsonl`, as in run 3, so the step is not done twice.

## 26 Dec 2026: run 4, build phase 3

- 09:32 to 21:53. **GOOD ENOUGH**, by the factory alone: 791 of 815 scenarios passed, 0 failed, 24 not run (18 of them for a person); 552 of 553 criteria. About 135 USD in API prices, expected was 70 to 100. The code writer took 51 of it.
- The first round had 27 failures. Six came from four real faults, all repaired in the one fix round: a state file without a version, grey menu lines that gave no reason to VoiceOver, columns that could not be scrolled back, and a wrong reason for a locked file.
- **Not explained:** the other 21 passed later without a change. 20 of them came in one row, from US-21 AC20 ("Put everything back" on a disk without a Trash): Werf stopped answering, and new copies did not start for more than three minutes.
- The operator repeated US-21, US-22 and US-24 eight times in a fresh test Mac, with a probe that would record where Werf hangs: 432 scenarios, 0 failed, the freeze did not come back. Nothing special is in the log of the host for that hour. It counts as seen once, cause unknown, and not as solved.
- Open from the design review: the reader of a terminal looks five times a second, Spotlight has no upper limit and `mdutil` no time limit, a refused widening of access is not logged, fixed sizes in views (NAT-19), and rules in the app (NAT-04).

## 26 Dec 2026: run 4b, the owner's answer on the choices

- A copy of run 4 (`baseline werf run4 run4b`, patch round 1 of 2). Claude Code changed the code itself; no agent of the factory wrote.
- D31: a file with an ending that nobody knows is tried as text, and more than one pinned item has its own text. Both tests failed before the change.
- The reference picture `workspace-new.png` was blank. The test asked for the wrong window; the dialog was right. The picture is made again.
- 370 unit tests, 163 of 163 own app scenarios without a screen, 64 of 64 reference pictures.
- Round 1, 22:24 to 23:58, in a fresh test Mac: 791 of 815 scenarios passed, 0 failed, 24 not run (18 of them for a person). **GOOD ENOUGH** by the measuring programs: 552 of 553 criteria, as in run 4.
- Round 2, 22:51 to 00:25 (27 Dec), in a second test Mac: the same, no scenario with another result. The freeze of run 4 did not come back in either round. Suite and programs had the same checksums at the start and the end.
- As run 3c, this round ran without the engine: no new design review and no scan by Semgrep and Sonar, and `acceptance.md` wrongly says "factory alone (no hand fix recorded)".

Run 4b is the build to use. Waiting for the owner: the criteria for a person (phase 2 and US-33 AC1, AC2, AC7), once for real US-27 AC9 and AC10 and US-34 AC7, and the approval of the 64 reference pictures, which does not hold up a build.

## 27 Dec 2026: run 5 prepared, build phase 4

- Barry approved the stories, the screens, S17 to S22 and the start: "yes, approved, start the build". Earlier the same day: "dont worry about the price".
- 161 new criteria in 9 stories, 157 for the suite. One round with a second reader: 30 points, all worked in (`validation/03-r4`).
- The input scan gives the same four hits in the engine's own texts as for run 4 (E5). Gate passed.
- The factory runs from its own worktree (`_tools/werf-p4.sh`).
- The exception of the engine's guard now also names run 5: the same four paths and the same checksums as in runs 3 and 4, checked on 27 Dec before the change. Barry said yes to it.

## 27 and 28 Dec 2026: run 5, build phase 4

- 27 Dec 11:35 to 28 Dec 23:27, with two stops. **GOOD ENOUGH**, by the measuring programs: 1070 of 1102 scenarios passed, 1 failed, 31 not run (27 of them for a person); 705 of 710 criteria. About 130 USD in API prices, expected was 135.
- **First stop, 27 Dec 14:44.** A cleanup line in the tests changed the rights of an item that the test had already removed, and the test program crashed on it. Repaired by the operator with the owner's yes, and the suite sealed again.
- **Second stop, 28 Dec 02:15.** The screen tests need about 2 hours and 5 minutes and the engine stopped them at 2 hours. The limit is now 3 hours, with the owner's yes. This is a second change in the pinned engine (`ui_vm.py`), next to the guard's exception for run 5.
- The fix round repaired 6 of 7 faults. The seventh is a mistake in the test: `corner_run5.feature:469` expects "a 2.txt", the agreed name is "a copy.txt". With the right name all steps of that scenario pass, tried in a copy. The suite is sealed, so it stays as it is until the owner says yes. US-38 causes the confusion: it says "a number, as with Keep Both".
- The other four criteria without a full pass: US-41 AC9 and US-42 AC6 (movement, now by a person), US-37 AC5 (the same scenario as US-37 AC16), and US-7 AC15 (measured by the build itself).
- Not proven by the suite: unknown fields of a data file are kept. The build drops them in `changes.jsonl`.
- The factory counts a scenario with the status "error" as skipped, so `verification.md` says "failed 0, skipped 32". It is 1 and 31.

## 28 and 29 Dec 2026: run 5b, git could start a program

- A copy of run 5 (`baseline werf run5 run5b`, patch round 1 of 2). Claude Code changed the code itself; no agent of the factory wrote.
- **The fault.** The design review of run 5 suspected it and a trial confirmed it: with the Git column on, only opening a crafted folder could start a program that its repository names. It came in with the Git column of this phase; run 4b does not have it.
- **The repair.** Werf's calls to git no longer fetch missing parts of a repository and allow no way to connect. The new test tries three ways; all three failed before the repair and pass now. A repository that was only partly downloaded can now show "Git could not read this repository."
- 474 unit tests and all own app scenarios without a screen pass. The reference pictures are those of run 5.
- Two rounds side by side, each in its own fresh test Mac, 28 Dec 23:46 to 29 Dec 01:57: the same result as run 5 for every scenario, in both. Suite and programs had the same checksums in both copies at the start and the end. **GOOD ENOUGH**.
- As runs 3c and 4b, this round ran without the engine: no new design review and no scan by Semgrep and Sonar, and `acceptance.md` wrongly says "factory alone (no hand fix recorded)".
- `tests/support/fixtures/git-bin/git` is a copy of the git of Xcode, for the test Mac. It is not in this repository, because its licence was not checked. To run those tests, put a copy of your own there.

**Open from the design review of run 5, not repaired:** a change that another program makes in the data folder at the same moment can be lost; refused or widened access is not always logged; each terminal looks five times a second; some limits on size are missing; rules in the app (NAT-04); fixed sizes in views (NAT-19).

Run 5b is the build to use. Waiting for the owner: the 33 choices of the builder in `DEVIATIONS.md`, the 24 criteria for a person, the wrong name in one test, and a look at the reference pictures.

## 29 Dec 2026: run 5c, the security repair

- The security review of run 5b (`docs/security-review-2026-12-29.md`) found 2 medium points (C1, C2) and several low ones. Barry approved the stories US-44 and US-45, the repair by hand (S23), a zip limit of 50,000 entries as a setting, and the start of run 5c ("yes", 20 to 35 USD).
- A copy of run 5b. Claude Code changed the code and wrote the tests itself; no agent of the factory wrote. A second reviewer read the repair; one of its points (a `versions` folder that is a link) was repaired too, one claim about C1 was wrong, and four low points stay open. See `runs/run5c/build/BUILD-LOG.md`.
- The tests were written after the code and were not first shown to fail on run 5b.
- 495 unit tests and 204 stage scenarios passed. Two rounds side by side, each in its own fresh test Mac, ended 29 Dec 15:50, with the same checksums at start and end: round 1 746 passed and 0 failed, round 2 745 passed and 1 failed (340 skipped in both); load 20 of 20; API 308 passed and the same 1 error as run 5b.
- The failure is US-19 AC3: the notice first named the folder and the test program, and a moment later the session. A timing race in the notice, not in the repaired code: the scenario repeated 8 times in one test Mac passed 8 of 8.
- As in run 5b, this round ran without the engine: no new design review, no scan by Semgrep and Sonar. `report/` is the one of run 5b; the results of 5c are in this entry and the build log.

Run 5c is the build to use. Open: the low points LOW2 to LOW5 and F8, the brief wrong name in the notice of US-19 AC3, and what was open after run 5b.


## 29 Dec 2026: run 6 prepared, build phase 6

- Barry approved steps 1 to 4 of phase 6 and the start of the run: "Merge pr 23 and prepare the run and run afterwards". Expected about 100 USD in API prices (85 to 120), on his Claude subscription.
- 122 new criteria in 8 stories, 117 for the suite. By a person: US-51 AC1, AC2, AC8 and AC9, and US-53 AC7; and, as a check of its own before the first real use, the contained level (S32). Q40 to Q49 and A18 to A21 are followed as proposed, as the stories say.
- Run 6 extends run 5c. In scope: US-1 to US-53 without US-23, 878 criteria, 27 of them for a person.
- The feature files of US-44 and US-45 were missing and are now made by `gherkin.py` from the approved stories. The input now also holds `trial/plugin-sandbox`, because 6.14 uses its profiles as written.
- The input scan gives the same four hits in the engine's own texts as for runs 4 and 5 (E5). Gate passed.
- Open in the specs, not changed here: the check of step 4 finds that `plug.cell.waiting.aria` ("waiting for {name}") does not hold its visible label "…" (WCAG 2.5.3).
- The factory runs from its own worktree (`_tools/werf-p6.sh`, branch `run6-prep`). The dry run of `extend werf run5c run6` and `run werf run6 --from write` (in a copy named run6dry, removed after) shows every step, nothing missing.
- The exception of the engine's guard names runs 3, 4 and 5 only. Run 5c holds the same four files with the same checksums, so run 6 needs the same exception, once Barry says yes.

## 29 Dec 2026: run 5d, sessions of programs left out of the list

- The owner saw a list full of finished sessions. Most came from Tokenotch, which starts a session every 5.5 minutes. Sessions that a program started are no longer listed (D34, US-18/AC13).
- A copy of run 5c, changed by hand. `runs/run5d/run5d.patch` is the whole difference; apply it to `runs/run5c/build`. It holds the build log.
- 498 unit tests passed. Of 205 stage scenarios 199 passed in the first round and 6 failed on waiting times, while run 6 was building on the same Mac; the 6 passed when repeated. No round in a test Mac.

- In the same run: the preview area opens and closes with the selection (D35, US-24/AC26). 206 scenarios, all passed at the end; four older ones were changed with the criteria.

**To do in run 6:** it started from run 5c, before both changes, so its build has neither. Apply the patch to the build of run 6 before it is installed. Its black-box suite still expects the old preview: an open area for a folder, for a file without a preview and for nothing.

Run 5d is the build to use.

## 29 Dec 2026: run 5e, names of tabs, files and images can be pasted

- The owner had two tabs that were both called "Claude: src". A Claude tab now shows the name of its session, terminal and Claude tabs can be renamed, and Cmd-V also pastes files and images into a session (D36, US-54, US-55).
- A copy of run 5d, changed by hand. `runs/run5e/run5e.patch` is the whole difference; apply it after `run5d.patch`. It holds the build log.
- 500 unit tests passed. Of 210 stage scenarios 208 passed; the other two failed on waiting times while run 6 was building, and passed later. No round in a test Mac, and no image in a real session yet.

**To do in run 6:** apply this patch too, after the one of run 5d.

Run 5e is the build to use.

## 30 Dec 2026: run 5f, the tab that needs the user

- A Claude tab glows slowly while Claude asks something, and has a white dot when Claude got ready out of view (D37, US-56). A copy of run 5e, changed by hand; `runs/run5f/run5f.patch` goes after `run5e.patch` and holds the build log.
- 501 unit tests passed, and 211 of 212 stage scenarios. `us24_nothing_connects` fails about half the time, also on runs 5c, 5d and 5e: Quick Look sometimes does not open or close with the space bar. This is older than the runs by hand of 29 and 30 December, and is open. It corrects the entry of run 5e, which blamed a busy Mac.

**To do in run 6:** apply the patches of runs 5d, 5e and 5f, in that order.

Run 5f is the build to use.

## 30 Dec 2026: run 5f, the tab that needs the user

- A Claude tab glows slowly while Claude asks something, and has a white dot when Claude got ready out of view (D37, US-56). A copy of run 5e, changed by hand; `runs/run5f/run5f.patch` goes after `run5e.patch` and holds the build log.
- 501 unit tests passed, and 211 of 212 stage scenarios. `us24_nothing_connects` fails about half the time, also on runs 5c, 5d and 5e: Quick Look sometimes does not open or close with the space bar. This is older than the runs by hand of 29 and 30 December, and is open. It corrects the entry of run 5e, which blamed a busy Mac.

**To do in run 6:** apply the patches of runs 5d, 5e and 5f, in that order.

Run 5f is the build to use.

## 30 Dec 2026: run 5g, Quick Look from file to file

- The cause of the failing `us24_nothing_connects` was a fault in Werf: macOS tells the end of its Quick Look window up to 0.2 seconds late, and Werf closed the next file on it (D38, US-24/AC27). A copy of run 5f, changed by hand; `runs/run5g/run5g.patch` goes after `run5f.patch` and holds the build log.
- 501 unit tests and all 213 stage scenarios passed. The new scenario fails without the repair.

**To do in run 6:** apply the patches of runs 5d, 5e, 5f and 5g, in that order.

Run 5g is the build to use.

## 30 Dec 2026: run 5h, tabs that go on and can be dragged

- Five points of the owner after installing run 5f (D39): Claude tabs go on after a restart, tabs can be dragged, the icon of the Dropbox link, faster tooltips, and a tooltip for the dot of a change. A copy of run 5f with the patch of run 5g, changed by hand; `runs/run5h/run5h.patch` goes after `run5g.patch` and holds the build log.
- 507 unit tests passed, and 215 of 217 stage scenarios. One failure was in a new test itself and is repaired. The other, `us24_quick_from_file_to_file` of run 5g, passes alone on runs 5g and 5h and fails on both, 5 of 6 times, when other copies of the stage run next to it. This is open.

**To do in run 6:** apply the patches of runs 5d, 5e, 5f, 5g and 5h, in that order.

Run 5h is the build to use.

## 30 Dec 2026: run 5i, tests that close each other's Quick Look

- Closes the open point of run 5h. macOS has one Quick Look window for all apps, so stages that ran next to each other closed each other's window. A stage now ignores the others; the app did not change. `runs/run5i/run5i.patch` goes after `run5h.patch` and holds the build log.
- 12 of 12 passed with six stages at once. All 217 scenarios passed, `us14_release` after the release build was made.

**To do in run 6:** apply the patches of runs 5d, 5e, 5f, 5g, 5h and 5i, in that order.

Run 5h stays the build to use: the app of run 5i is the same.

## 30 Dec 2026: run 5j, the finished sessions

- The list of Claude sessions was full of finished ones (D40, US-59). They fold into one line and can be cleared, and a session that goes on after a restart stands there once. A copy of run 5i, changed by hand; `runs/run5j/run5j.patch` goes after `run5i.patch` and holds the build log.
- 511 unit tests passed, and 218 of 220 stage scenarios. The other two measure time with thousands of files, and passed 3 of 3 times without the unit tests next to them.

**To do in run 6:** apply the patches of runs 5d, 5e, 5f, 5g, 5h, 5i and 5j, in that order.

Run 5j is the build to use.

## 30 Dec 2026: run 6, the plugin system

- Finished at 09:13, GOOD ENOUGH: 819 of 851 criteria, 21 failed scenarios, about 114 USD in API prices. `runs/run6/report/REPORT.md` has the whole story. Not in the export, by `.gitignore` or by choice: what was built, the raw lists of the scanners and the raw test reports.
- One failure is a fault of the build (US-50/AC18), 17 came from the engine, which did not copy `plugins/` to the test Mac, and 3 from the suite. The design review has two major findings.

## 30 Dec 2026: run 6b, the repair of run 6

- The two major findings are repaired by hand, with US-50/AC18 and some small points (D41). A link in a preview of a plugin is only words, and a failed read removes no yes and no data. A copy of run 6 with the patches of runs 5d to 5j; `runs/run6b/run6b.patch` holds all of it, goes on `runs/run6/build`, and has the build log. It leaves out the reference pictures: make them with `Tests/app/pictures.py --new`.
- 594 unit tests passed. Of 249 stage scenarios 248 passed; `us41_many` measures time and is not steady on a Mac in use, on runs 5j and 6 neither. On the screen of a clean virtual Mac all 82 scenarios of US-46 to US-53 passed, among them the 17 that run 6 could not run.
- `runs/run6b/vm.py` starts the test Mac with `plugins/` copied along; `ui_vm.py` of the engine still has to learn that. `runs/run6b/tests.patch` changes one helper of the suite for the preview area of D35.

**Open:** the 15 questions of the report of run 6; the check of the contained level by a person before the first real use (S32); US-53 with the real qmd; three faults of the suite; the other screen stories in a virtual Mac; a new design review and scans.

Run 6b is not the build to use: see run 6c.

## 30 Dec 2026: run 6c, two holes in the box of a contained plugin

- Found by the tries of the checklist for the check by a person (`trial/plugin-box-check/`), closed by hand (D42): a contained plugin could read the environment of the user's other programs, and the data of services in `/opt/homebrew/var`. The preview also shows the properties of a note in a block of their own.
- `runs/run6c/run6c.patch` goes on run 6b, has the build log, and leaves out the new reference picture. `runs/run6c/tests.patch` lets the black-box suite compare with the new profile; it also needs `contained-r2.sb` in `support/fixtures/profiles`.
- 598 unit tests, 248 of 249 stage scenarios (`us41_many` again, by itself 3 of 3), 96 screen scenarios in two virtual Macs and 454 command line scenarios passed.

**Open:** the check of the contained level by a person (S32), now with a checklist; the approval screen does not say which folder a plugin may read as its runtime; and what run 6b left open.

Run 6c is not the build to use: see run 6d.

## 30 Dec 2026: run 6d, the approval screen names the folder of the runtime

- Built by hand at the owner's ask (D43, US-46/AC22). `runs/run6d/run6d.patch` goes on run 6c and has the build log; it leaves out the new reference picture. `runs/run6d/tests.patch` changes the black-box suite with it, for US-46/AC5.
- 598 unit tests, 27 screen scenarios of US-46, US-50 and US-52 in a virtual Mac and 454 command line scenarios passed. On the stage 248 of 250 at once, and the other two by themselves.

The check of the contained level by a person (S32) passed on this run, 30 Dec 2026 (D44).

**Open:** what run 6b left open, without that check.

Run 6d is not the build to use: see run 6e.

## 30 Dec 2026: run 6e, a third pane at the bottom

- Built by hand at the owner's ask (D45, US-60). `runs/run6e/run6e.patch` goes on run 6d and has the build log; it leaves out the reference pictures. `runs/run6e/tests.patch` changes the black-box suite with it: US-24 has new criteria, and the names of the parts of the preview are longer.
- 599 unit tests and 454 command line scenarios passed. On the stage 249 of 252 at once; two of the others by themselves, and `us41_many` in 3 of 5 rounds, the same as run 6d on the same busy Mac. 276 screen scenarios in clean virtual Macs passed: US-14, US-16, US-24 to US-27, US-33, US-37, US-45, US-46, US-49, US-50, US-51 and the corner files of runs 4 and 5. Eleven failed at first on old names or texts in the suite, and passed after the suite was corrected. US-25 and US-27 ran on the build from just before the last change of the keyboard walk.
- US-60 has scenarios on the stage only (`Tests/app/third.py`), written by the builder; the black-box suite has none for it yet.

**Open:** black-box scenarios for US-60, and what run 6b left open.

Run 6e is not the build to use: see run 6f.

## 30 Dec 2026: run 6f, whole dates in Info, and US-60 in the black-box suite

- Built by hand at the owner's ask. `runs/run6f/run6f.patch` goes on run 6e and has the build log; it leaves out one reference picture. A value in Info takes up to six lines, so a date in a narrow pane is no longer cut (US-26/AC14).
- `runs/run6f/tests.patch` goes on the suite of run 6e: the seven criteria of US-60, US-26/AC14 and US-24/AC26 are new, and the steps of US-24, US-33 and US-37 have the words of their stories again. Claude Code, who also wrote the code, wrote these scenarios; they use the real app by mouse and keyboard only.
- 599 unit tests, 252 of 252 stage scenarios and 454 command line scenarios passed (the 3 known faults of the suite remain). In clean virtual Macs all 84 screen scenarios of US-24, US-26, US-33, US-37 and US-60 passed; US-24/AC21, about speed, failed once while the other suites ran, and passed twice in a quiet moment.

**Open:** US-24/AC27 and US-25/AC15 have scenarios on the stage only, and what run 6b left open.

Run 6f is not the build to use: see run 6g.

## 30 Dec 2026: run 6g, a click brings a session elsewhere to the front

- Built by hand at the owner's ask (D46, US-18/AC14 and AC15). `runs/run6g/run6g.patch` goes on run 6f and has the build log; `runs/run6g/tests.patch` goes on the suite of run 6f. `app/` and `tests/` hold run 6g.
- 600 unit tests, 253 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In a clean virtual Mac 44 screen scenarios of US-17, US-18 and US-19 passed, with the two new ones. Six failed: US-17 (AC1, AC7, AC8, AC11) and US-18 (AC6, AC10) still expect the behaviour from before D39 and D40, and fail in the same way on run 6f.
- The feature files next to the stories were out of date since run 5d; they are generated again.

**Open:** the owner checks the jump to a real tab of Warp; the six old scenarios of US-17 and US-18; and what run 6b left open.

Run 6g is not the build to use: see run 6h.

## 30 Dec 2026: run 6h, a repository in a large folder can be put back

- Built by hand at the owner's ask, after two remarks by someone who read the source (D47, US-21/AC24 to AC26). `runs/run6h/run6h.patch` goes on run 6g and has the build log; `runs/run6h/tests.patch` goes on the suite of run 6g. `app/` and `tests/` hold run 6h.
- The six old screen scenarios of US-17 (AC1, AC7, AC8, AC11) and US-18 (AC6, AC10) follow D36, D39 and D40 now.
- 601 unit tests, 255 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In a clean virtual Mac all 55 screen scenarios of US-17, US-18 and US-21 passed, with the three new ones and the six that failed in run 6g; one of US-21 is left out by its own tag. The 85 reference pictures are the same.
- An install test on a clean Mac: `sail/docs/install-test-20261230.md`. It found three points for the first start (I1 to I3).

**Open:** the three points of the install test, and what run 6b left open.

Run 6h is not the build to use: see run 6i.

## 30 Dec 2026: run 6i, a first start that needs no explanation

- Built by hand at the owner's ask, after the install test (D48, US-61). `runs/run6i/run6i.patch` goes on run 6h and has the build log; `runs/run6i/tests.patch` goes on the suite of run 6h. `app/` and `tests/` hold run 6i.
- 602 unit tests, 257 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In a clean virtual Mac 39 screen scenarios of US-3, US-14 and US-61 passed; six are left out by their own tags. The 85 reference pictures are the same. On a second clean Mac the real app was started without Full Disk Access: the right half offers to open Downloads, macOS asks at the click, and after a restart it is open without a question.
- `docs/GUIDE.md` leads a friend through the installation.

**Open:** notarization, which needs a paid developer account; "Open Anyway" with a real password, tried by a person; and what run 6b left open.

Run 6i is not the build to use: see run 6j.

## 30 Dec 2026: run 6j, a workspace brings terminals and sessions back

- Built by hand, after the owner asked for workspaces and to go on without questions (D49, US-62). `runs/run6j/run6j.patch` goes on run 6i and has the build log; `runs/run6j/tests.patch` goes on the suite of run 6i. `app/` and `tests/` hold run 6j.
- 605 unit tests, 258 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In a clean virtual Mac 62 screen scenarios of US-14, US-24, US-34 and US-62 passed; five are left out by their own tags. One stage scenario, about the Quick Look panel of macOS, needs an unlocked screen, and the screen was locked: it fails in the same way on run 6i, and its story passed in the virtual Mac. The 85 reference pictures are the same. After that only the picture of a session in the sidebar changed, and the scenarios about workspaces and the pictures were run again.

**Open:** the owner's approval of US-62; one try with real projects; and what run 6i left open.

Run 6j is not the build to use: see run 6k.

## 31 Dec 2026: run 6k, an empty session comes back

- Built by hand, after the owner's first use of run 6j (D50, US-57/AC6 and AC7). `runs/run6k/run6k.patch` goes on run 6j and has the build log; `runs/run6k/tests.patch` goes on the suite of run 6j. `app/` and `tests/` hold run 6k.
- 605 unit tests, 259 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In a clean virtual Mac all 24 screen scenarios of US-17 and US-62 passed. The 85 reference pictures are the same. With the real Claude Code, going on with a session in which nothing was typed gives the error, and starting it under the same id works.

**Open:** what run 6j left open, without the approval of US-62.

Run 6k is not the build to use: see run 6l.

## 31 Dec 2026: run 6l, an empty session really comes back

- Built by hand, after the owner tried run 6k (D50, US-57/AC6). `runs/run6l/run6l.patch` goes on run 6k and has the build log. The acceptance suite did not change. `app/` holds run 6l.
- 605 unit tests, 259 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In a clean virtual Mac all 24 screen scenarios of US-17 and US-62 passed. The 85 reference pictures are the same. The corrected scenario fails on run 6k, with the words that the owner saw. With the real Claude Code in the test build, a kept tab in which nothing was typed starts a new conversation and says so.

**Open:** what run 6k left open.

Run 6l is the build to use, until the owner has tried run 6m.

## 2 Jan 2027: run 6m, one list of all subfolders, a pane that follows, and small comforts

- Built by hand (D52, D53, US-63 to US-67): written on 1 Jan away from the owner's Mac, finished on 2 Jan. `runs/run6m/run6m.patch` goes on run 6l with macOS 26 and has the build log; `runs/run6m/tests.patch` goes on its suite. `app/` and `tests/` hold run 6m.
- 504 unit tests, 123 system tests, 267 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In clean virtual Macs all 30 screen scenarios of US-63 to US-67 passed, and 93 of US-3, US-12, US-13, US-29, US-30 and US-31; nine are left out by their own tags. Of the 85 reference pictures only the settings of the lists changed, by the new checkbox Came From. In a virtual Mac 17 others differ from the kept ones, and in the same way on main.
- US-44/AC12, which fails on a Mac of GitHub, passes on the owner's Mac, on this branch and on main.
- Two faults were found and repaired: a longer walk opened folders on the way (US-64/AC4), and VoiceOver did not say the folder of a file in the flat list (US-63/AC1).

**Open:** the owner tries it on his own Mac, with real downloads and a real cloud folder; his word on the details of D52 and D53; and what run 6l left open.
