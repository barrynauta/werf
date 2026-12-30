# Werf, build run werf-werf-run2b: final report

## 1. In short

**What was built.** Run 2b is a repair round on run 2. Run 2 added the app (`Werf.app` and its test build `WerfTest.app`) and the D22 changes to the core of run 1. Run 2b repairs five faults:

| Fault | Subject |
|---|---|
| O1 | Protected folders and slow disks |
| O2 | A damaged journal |
| O3 | A failed conflict copy |
| O4 | Repeated folder counts |
| O5 | Recovery on the main thread |

The own code is 15,501 lines in 67 files. The build's own tests are 7,178 lines.

**How it scored.** The verdict is **GOOD ENOUGH**.

| Measure | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| Scenarios | 367 | 0 | 13 | 380 |
| Live criteria in scope | 254 | 0 | 1 | 255 |

**What it means.**
- All behaviour the suite ran passed, twice, with no unstable scenario.
- At least one passing check cannot fail: US-2/AC6, "0 connections" (section 3.4).
- The design review found two weak spots that no scenario exercises: a failed journal write, and "Empty Trash" running unseen by quit and eject. Both come from reading code. Neither was reproduced.
- The security scan found an agent session token in the SwiftPM cache of the build folder (section 5.6). Deal with this before the folder is shared.
- Fuzzing, technology stack, coverage (by the engine), runtime errors and regressions were not checked or had nothing to check.

**Read the numbers with this history.**
- An earlier pass of this run had one failure: US-10/AC11 passed, then failed. An operator then changed the test step and resealed the suite. Both passes after that were clean. The build did not change (section 3.1).
- The operator also added three damaged-journal scenarios before the first pass.
- One rerun (12:15) failed because the engine seal was broken: `engine/pipeline/status.py` and `test_status.py` had changed. The run log says to treat that run as untrusted unless a person made the change. It was repeated with a new seal. The log does not say who changed the files.
- Test writers, code writers and reviewers used one model family. The run log records this as an independence warning.

## 2. Results

### 2.1 Per feature

| Feature | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| US-1 A download goes to a cloud folder | 13 | 0 | 0 | 13 |
| US-2 Find a file | 17 | 0 | 0 | 17 |
| US-3 Browse in two panes | 23 | 0 | 1 | 24 |
| US-4 Window and tabs | 16 | 0 | 0 | 16 |
| US-5 Places and sidebar | 20 | 0 | 0 | 20 |
| US-6 Copy and move, see it first | 29 | 0 | 0 | 29 |
| US-7 No file is ever lost | 22 | 0 | 1 | 23 |
| US-8 Big copies and quitting | 19 | 0 | 0 | 19 |
| US-9 Undo and recent moves | 22 | 0 | 0 | 22 |
| US-10 Drag to and from other apps | 12 | 0 | 3 | 15 |
| US-11 Delete with a way back | 14 | 0 | 0 | 14 |
| US-12 Keyboard | 16 | 0 | 0 | 16 |
| US-13 Make, open, rename | 20 | 0 | 0 | 20 |
| US-14 Settings, data, reliability | 11 | 0 | 4 | 15 |
| Contract of the test program | 26 | 0 | 0 | 26 |
| Planner, queue and Trash corners | 43 | 0 | 0 | 43 |
| Data, clock and offline | 13 | 0 | 1 | 14 |
| Accessibility names | 11 | 0 | 3 | 14 |
| D22 and the built apps | 7 | 0 | 0 | 7 |
| Damaged journal (run 2b) | 3 | 0 | 0 | 3 |
| Protected folder by path | 1 | 0 | 0 | 1 |
| Times of run 1 (Q1) | 2 | 0 | 0 | 2 |
| Times of the app (Q2) | 7 | 0 | 0 | 7 |
| **All** | **367** | **0** | **13** | **380** |

**Not run (13).**
- Eight criteria left out by the build profile (E4): US-3/AC22; US-10/AC1, AC5, AC6; US-14/AC4, AC5, AC7, AC9.
- US-7/AC15, tagged `@wip` (coverage, mutation score and concurrency are build measures).
- "Larger text", "Light and dark mode" and "Nothing is told by colour alone" (manual).
- "Unknown fields of a data file are not dropped" (`@wip`).

### 2.2 Per tag kind

A scenario can carry more than one tag, so rows overlap.

| Tag | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| main | 174 | 0 | 9 | 183 |
| corner | 84 | 0 | 0 | 84 |
| negative | 48 | 0 | 0 | 48 |
| no main, corner or negative tag | 83 | 0 | 4 | 87 |
| ui | 164 | 0 | 11 | 175 |
| a11y | 11 | 0 | 3 | 14 |

### 2.3 Criteria

| Set | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| All criteria of US-1 to US-14 | 254 | 0 | 9 | 263 |
| Live criteria in scope | 254 | 0 | 1 | 255 |

### 2.4 Decisions

The 20 decisions counted are FD1 to FD14, E1 to E4, Q1 and Q2.

| Source | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| `verification.md` (official) | 5 | 0 | 15 | 20 |
| Tags in the result files (my count) | 18 | 0 | 2 | 20 |

`verification.md` shows no scenario for FD1 to FD13. The result files hold passing scenarios tagged with each of them. I did not check why `verify.py` leaves them out. This looks like an engine fault. FD14 and E4 have no tagged scenario.

### 2.5 Rules tested

| Rule | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| NAT-06 | 9 | 0 | 0 | 9 |
| NAT-07 | 12 | 0 | 0 | 12 |
| NAT-08 | 1 | 0 | 0 | 1 |
| NAT-09 | 4 | 0 | 0 | 4 |
| NAT-12 | 9 | 0 | 0 | 9 |
| NAT-13 | 11 | 0 | 3 | 14 |
| NAT-15 | 21 | 0 | 0 | 21 |
| NAT-16 | 7 | 0 | 1 | 8 |
| NAT-18 | 6 | 0 | 0 | 6 |
| OWT-A02 | 1 | 0 | 0 | 1 |

## 3. Failures

### 3.1 Failing scenarios

**None in the final results.**

**History: US-10 AC11 (corner).** Sorted as a **test bug**.
- The step "no file is written outside that folder" looked after the file was in place but before Werf removed its temporary folder. That folder, `.werf-<run>-0.incoming`, is inside the target pane folder (`Sources/WerfCore/OperationQueue.swift:202`). So nothing was written outside the folder.
- The operator's fix makes the step wait. It now also requires that no temporary folder is left. It passed 15 of 15 tries in a virtual Mac, and in both final passes. The build is unchanged.
- Step 45 did not flag it. The app scenarios were stubs when it reviewed them.

### 3.2 Fix round

No fix round ran in run 2b ("no scenario failed: no fix round"). There is no `reports/before-fix/` folder.

`build/feedback/FIX-ROUND.md` comes from run 2. It fixed one failure (US-3/AC16, a protected folder typed in the one bar) and left none. That scenario passes now.

### 3.3 Fuzz findings and runtime errors

- **Fuzz:** skipped, because there is no HTTP API to fuzz. There is no `fuzz-summary.md`.
- **Runtime errors:** there is no `runtime-errors.md`, and no log was read. This does not mean there were no errors.
- **One related note in the build log (run 1 or 2):** the build's own test "A recovery with nothing to do" failed once, with no exit code 0 from a plain move. It passed afterwards. The cause is unknown.

### 3.4 Passing checks that prove nothing

**US-2 AC6 (main)** asserts that the test build reports no `connection` line. ARCHITECTURE 5.9 defines that line for any network connection that Werf's own code starts. I found no mention of "connection" in the build's `Sources/` or `Tests/`. So nothing can ever write the line, and the scenario cannot fail. A second step uses the same check (`zz_ui_us12_us14.py:575`, the share menu).

It is counted as passed above. The build's own traceability names no test for US-2/AC6 and says it was not measured with a monitor. Sorted as a test bug and a spec gap (question 3).

## 4. Traceability

| Share of the 255 live criteria | Count | Share |
|---|---|---|
| With a passing scenario | 254 | 99.6 % |
| With a scenario at all | 255 | 100 % |
| With code, per the build's `TRACEABILITY.md` | 255 | 100 % |

- **Criteria with nothing:** none. All 263 rows of the build's traceability name code.
- **Live but not passing:** US-7/AC15 (not run).
- **No test named by the build:** US-2/AC6, US-3/AC22, US-10/AC1, US-10/AC6, US-14/AC4, AC7, AC9. All but US-2/AC6 are left to a person.

## 5. Quality of the build

### 5.1 Quality targets

The build measured on an M5 Max Mac. The suite's app times ran in a virtual Mac and record pass or fail only. These are not numbers for a slower Mac. `load.json` shows pass or skip; the Q1 values are in `load-times.json`. The app timings are skipped there because they run with the UI suite.

| Target | Asked | Measured | Verdict |
|---|---|---|---|
| Plan with ghost files, 10 items (Q1) | 300 ms, 95 % | 9.1 ms | met |
| Plan with ghost files, 2,000 items (Q1) | 2 s, 95 % | 51.9 ms | met |
| Launch to usable (Q2) | 2 s | 175 ms at 95 % (build, 2b); suite passed | met |
| Open 1,000 / 10,000 / 20,000 items | 200 ms / 1 s / 3 s | 11 / 35 / 52 ms (build, 2b) | met |
| Select in 20,000 / 100,000 items | 200 ms | 11 / 65 ms (build, 2b) | met |
| One bar opens / filters 20,000 items | 100 / 200 ms | 15 / 31 ms (build, run 2); suite passed | met; build did not remeasure |
| Ghost files in the app, 10 / 2,000 items | 300 ms / 2 s | 51 / 93 ms (build, run 2); suite passed | met; build did not remeasure |
| 100,000 items; queue of 2,000 | works; nothing dropped | suite passed; 2,000 kept (build) | met |
| Stack of 200 | 200 | no scenario | not measured |
| Idle CPU / memory | 1 % / 300 MB | 0.20 % / 148 MB, 40 s, screen locked (run 2) | partly shown; 5 minutes is left to a person |
| Line coverage of `WerfCore` | 80 % | 97.6 % | met per build; engine did not check |
| Mutation score of `WerfCore` | 80 % | 82 %, sample of 114 of 927 possible faults (run 2) | met by a small margin; not remeasured |
| Concurrency errors (NAT-03) | 0 | 0, Swift 6 mode | met per build |
| Items lost; partial files | 0; 0 | 0; 0 (build fault tests) | met within what was tried; no power cut |
| Outside change shown | 2 s | US-3/AC13 passed; no value recorded | met per scenario; no value in `QUALITY.md` (NFR-13) |
| Times after sleep, zone and summer time | within 1 s | US-14/AC12 passed, checked to the minute only | partly shown; no real sleep |
| First preview | 500 ms | none | not measured: preview area not in phase 1 (70c says list it, NFR-13) |
| Long use, 7 days | stable | none | not measured: a person |
| Restore in 10 minutes; usability | pass | none | not measured: a person |
| Network connections | 0 | none | not measured (section 3.4) |
| HIGH or CRITICAL findings | 0 or a reason | 0 (Trivy) | met |

### 5.2 Reuse

The only package is `swift-argument-parser` 1.8.2, used by the test program. The app and core use macOS facilities. The journal, recovery, undo, data merge, test drivers and in-memory file system are built, each with a reason.

| Rule | 70c verdict |
|---|---|
| REUSE-01, 02, 03, 04, 09 | met |
| REUSE-05 | not applicable (no reuse catalogue) |
| REUSE-06 | partly (patterns used but not named) |
| REUSE-07 | partly (the log row is wrong; own log rotation not recorded) |

### 5.3 Design review (70c)

It read code and ran no build or test. It reviewed the same build as the final passes.

| Level | Met | Partly | Not met | Not applicable |
|---|---|---|---|---|
| MUST (24) | 11 | 10 | 1 | 2 |
| SHOULD (10) | 6 | 3 | 0 | 1 |

**Main findings.**
1. `REUSE.md` says the log is `os.Logger`. The app writes its own JSON log file (REUSE-07, NAT-11, OWT-A09).
2. A failed journal `end` line can record a finished item as failed, make the run throw, and drop its undo data (`Runner.swift:227-260`, OWT-A10). A full start disk could trigger it.
3. "Empty Trash" runs on a private queue. Quit and eject do not see it, so Werf can quit during a final delete without asking.
4. Views hold many literal sizes and icon names (NAT-19, not met).
5. Some bounds are missing: the AD-20 cap of 2,000 folders, undo data, and Spotlight hits.

**Disagreements with the build's documents.**
- The `os.Logger` claim is false for the app.
- "Plans from outside are checked again" is only partly true: undo fields pass unchecked.
- The idle numbers do not exercise the ghost timer or recounts.
- The "not measured" list is incomplete.
- `DEVIATIONS.md` omits the literal values, the missing unified logging and the missing AD-20 cap.
- `REUSE.md` says the argument parser is "Named in build.yaml"; this run's file does not name it.

**Other notes.** A data file can change between the read and the write of a save (NAT-06). Timing for progress and recounts does not use the core clock (NAT-09).

### 5.4 Own tests and coverage

- The build reports 223 tests in 26 suites passed. All 69 of its app scenarios passed on its stage, none on the real screen.
- It reports 97.6 % line coverage of `WerfCore`. Views have no coverage number.
- The engine did not check coverage, because no `quality.line_coverage_min` is set.
- The build says each of the five repairs had at least one failing test when taken out.
- Of the five repairs, the suite has new scenarios for O2. O1, O3, O4 and O5 rest mainly on the build's own tests.
- `BUILD-LOG.md` says the repaired apps were not placed, because signing waited for a person. The apps in `build/` are now dated 24 December 11:20. The log is out of date here.
- The suite drives `WerfTest.app` only. The build says `Werf.app` itself was not started. Sharing, notifications, Finder lists, Spotlight and cloud drives are answered by `test.json` in tests.

### 5.5 Deviations from the rules

| Verdict (70c) | Rules |
|---|---|
| Not met (MUST) | NAT-19 |
| Partly (MUST) | DDD-03, OWT-A09, OWT-A10, REUSE-07, NFR-06, NFR-13, PRIN-01, NAT-04, NAT-11, NAT-16 |
| Partly (SHOULD) | REUSE-06, NFR-05, NAT-12 |
| Not applicable because of ADR-001 | NAT-10 |

`DEVIATIONS.md` names no rule ids. It records that lists, tabs, places and the one bar are own AppKit views, not `NSTableView` or `NSOutlineView`. It also lists choices made where the specs were silent.

### 5.6 Scans

| Target (Trivy, HIGH and CRITICAL only) | CRITICAL | HIGH |
|---|---|---|
| deps | 0 | 0 |

The build's `SECURITY-SCAN.md` also reports 0 and 0, with nothing to fix or accept. The two agree. It does not cover Semgrep or gitleaks.

| Finding | Where | Sort |
|---|---|---|
| Semgrep ERROR 1 (subprocess with tainted environment) | `Tests/app/werf.py:104` | test code |
| Semgrep WARNING 1 (file permissions) | `Tests/app/rest.py:140` | test code |
| Semgrep WARNING 2, MEDIUM 1 | `.github` files under `.build/checkouts/swift-argument-parser` | third party |
| **gitleaks 2, new** | `.build/plugins/cache/GenerateDoccReference-state.json:57` and `GenerateManual-state.json:57` | environment |

- **Both secrets are a `CLAUDE_CODE_MESSAGING_TOKEN`.** SwiftPM appears to have saved the build agent's environment into its cache. It is not a product secret. Delete the `.build` folder, and do not publish or copy it first. I found no `.build` files in the exported copy of this run.
- **Sonar:** quality gate OK, with 1 critical bug in test code (`Tests/app/smoke.py:9`). It counted 1,864 lines against 15,333 own Swift lines, so it very likely did not analyse the Swift code. The Semgrep rule sets (OWASP, Java, TypeScript) also say little about Swift.
- **Outbound and stub checks:** 0 errors, with nothing to compare against.

## 6. Technology stack, stability, acceptance, regressions

### 6.1 Technology stack

`report/stack.md`: "No `technology_stack` in build.yaml or project.yaml: not checked." There is no match or mismatch to report.

### 6.2 Stability

No unstable scenario in the final verification. The earlier unstable one, US-10 AC11, was a test bug (section 3.1).

### 6.3 Acceptance

**Verdict: GOOD ENOUGH.** "Made by: factory alone (no hand fix recorded)."

| Check | Blocking | Result | Detail |
|---|---|---|---|
| regressions | yes | met | 0 passed, 0 failed, 0 not run, of 0 |
| server_errors | yes | not measured | no fuzz result |
| criteria | yes | met | 254 passed, 0 failed, 1 not run, of 255 (99.6 %, minimum 90 %); 0 live criteria have no scenario |
| stack | observed | not measured | no `technology_stack`: not checked |
| coverage | observed | not measured | no `quality.line_coverage_min`: not checked |
| interfaces | observed | not measured | no WireMock mappings, stub journal or neighbour contract |
| size | observed | not measured | 15501 own lines, 255 criteria, 60.8 lines per criterion (no target) |
| runtime_errors | observed | not measured | no container log read |
| unstable | observed | met | 0 unstable scenarios |
| security | observed | NOT MET | Semgrep 5 (ERROR 1, MEDIUM 1, WARNING 3); secrets 2; Opengrep 0; 2 new since the start of the cycle |

The Definition of Done table in the same file shows two items NOT MET: "every acceptance criterion is met" and "no critical or high finding is left". It does not change the verdict.

### 6.4 Known issues

Severities are my judgement.

| Issue | Sort | Severity |
|---|---|---|
| Journal write failure can break a run (70c, not reproduced) | build bug, suspected | high |
| "Empty Trash" unseen by quit and eject (70c, not reproduced) | build bug, suspected | medium |
| Missing bounds (AD-20 cap, undo data, Spotlight hits) | build bug, suspected | low |
| Save can overwrite a change made between read and write (NAT-06, 70c) | build bug, suspected | low |
| Undo fields of outside plans unchecked (only the test tool reads plan files) | build bug, suspected | low |
| Literal values in views (NAT-19) | build bug against a rule | low |
| `REUSE.md` log row wrong | build document error | low |
| US-2 AC6 cannot fail | test bug and spec gap | not a build bug |
| Decision count in `verification.md` | engine | not a build bug |
| Agent token in the `.build` cache | environment | act before sharing |
| Semgrep and Sonar findings in test and third-party code | test code, third party | low |

### 6.5 Regressions

| Passed | Failed | Not run | Total |
|---|---|---|---|
| 0 | 0 | 0 | 0 |

There is no register (`input/regressions/` does not exist). So no REG id came back, and none lacks a scenario.

**Candidate regressions from section 3:** none. No failing scenario is a build bug.

**Worth considering for the register.** These are earlier build faults that now pass:

| Scenario | Right behaviour |
|---|---|
| "A protected folder opened by its path in the one bar" (US-3/AC16) | Werf says macOS protects it, shows the button, and the pane keeps its folder |
| The damaged-journal scenarios of `corner_run2b.feature` (O2) | The damaged journal is kept, and the other runs are recovered |

The suite has no new scenario for O1 (protected folders touched at start) or O3 (overwrite after a failed conflict copy). One would be needed first.

## 7. New spec gaps

The build, the suite and this run raise these questions.

1. **Journal write failure.** If a change succeeds but its journal line cannot be written, what are the item's result and its undo?
2. **Empty Trash.** Must quit and eject ask while a final delete runs (WRF-R30)?
3. **Connections (US-2/AC6).** How can a test observe connections so that the scenario can fail?
4. **Delivery folder (US-10/AC11).** May Werf keep `.werf-<run>-0.incoming` inside the target folder during a delivery? May a pane show it when hidden files are on?
5. **Logging.** Unified logging, the file log of ARCHITECTURE 5.3, or both? Which events are security events (OWT-A09, NAT-11)?
6. **Bounds.** What are the limits for undo data and Spotlight results?
7. **Design values (NAT-19).** Where do sizes and icon names go that THEME.md does not hold?
8. **Data file versions (NAT-16).** Do `finder.json` and `trash-question.json` need a version? Must a newer file with another shape stay read only?
9. **Before the first click (run 2b).** Confirm what Werf may touch by itself, that folder sizes stay empty above an unopened protected folder, and that a link through a second link is not recognised.
10. **Damaged journal text.** texts.json has no words for it. Confirm the reuse of `data.broken` with "unfinished work".
11. **Back and Forward.** SCREENS SC1 shows them once; ARCHITECTURE 5.9 names them per pane.
12. **Other choices of run 2.** `DEVIATIONS.md` asks for a yes or a correction on each, for example menu titles with no text keys and "For all".
13. **Fields of the test contract.** Name the fields and values for `moves list`, `trash list`, `data check`, `progress` and `notKept` (5.8), the entries of `places.json` (5.3), and the `settings:` identifiers (5.9).
14. **Full disk outside a session.** ARCHITECTURE 6.2 checks space before the start, so how can the pause and cancel of FD12 happen?
15. **Release app check (E3).** How must the names of 5.9 appear in a binary so that a search can prove they are absent?

## 8. Compared with earlier runs

| Measure | This run, earlier pass | This run, final |
|---|---|---|
| Verdict | GOOD ENOUGH | GOOD ENOUGH |
| Scenarios passed / failed / not run / total | 366 / 1 / 13 / 380 | 367 / 0 / 13 / 380 |
| Unstable scenarios | 1 | 0 |

- **Run 2 (the baseline).** This run's scan file gives the same Semgrep counts for run 2 (5) and 0 secrets, against 2 secrets now.
- **Run 1.** The build profile records it as GOOD ENOUGH with the figure 104 against a total of 111. It does not say what was counted, or how the other 7 split into failed and not run.
- **No full run 2 comparison is given.** An earlier draft of this report, made in this run, recorded that it had read run 2's reports through a shell command, and that the Read tool then refused that folder under the permission settings. I did not open that folder and did not reuse its figures. Someone should check whether that folder is meant to be off limits to the report step.

## AI use

Added by the engine (pipeline/run.py), not by an agent. Classification provisional, to confirm against the AI@EC risk-level guidance.

- EU AI Act tier of the system built: minimal
- Data level fed to AI: 1 (Publicly available (PA))
- Providers: anthropic-api (external-corporate)
- Models used by the agent steps: default, sonnet
- Confirmed by: Barry Nauta, 23 Dec 2026
- Last human eye: this report and the build are AI output until a person has checked them (CNECT condition 6).

© European Union 2026. Some content was created using Claude Code (Anthropic, models sonnet).

## Effort

Added by the engine (pipeline/effort.py), not by an agent. People log their own hours (`./factory effort`); the machine's time and cost come from RUN.json.

- People, specifications (shared by every run of the component): 0 h in 0 entries
- People, this run: 0 h in 0 entries
- Machine, this run: 4.2 h of step time, agent cost 105.99 USD
- Baseline without the factory: none in build.yaml (effort_baseline), so no ratio
- Note: nobody logged hours for this component; the people lines read 0 for that reason, not because nobody worked
