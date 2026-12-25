# Werf, build run werf-werf-run2: final report

## 1. In short

**What was built.** Run 2 adds the rest of phase 1 on top of the core of run 1. It delivers `Werf.app`, the test build `WerfTest.app` and the core changes of D22. The own code is 14,838 lines in 65 files, with 6,780 lines of tests.

**How it scored.** The verdict is **GOOD ENOUGH**.

| Measure | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| Scenarios | 364 | 0 | 13 | 377 |
| Criteria | 254 | 0 | 9 | 263 |

A second run of the suite gave the same results. One scenario failed before the fix round and passes now. The factory made the build alone, with no hand fix recorded. A person did have to allow the signing key.

**What it means.**
- The behaviour the suite can observe is in place.
- Eight criteria still need a person with the owner. One criterion (US-7/AC15) has no scenario that runs.
- The design review found weak spots that no scenario exercises. The two most serious concern data safety: recovery stops at one bad journal, and a failed conflict copy can lose the other side's change. These come from reading the code. Nothing was run to prove them.
- Fuzzing, the technology stack, engine-side line coverage and runtime errors were **not checked**. There is no regression register yet.
- The test writers, code writer and reviewers all used one model family. The run log records this as an independence warning.

## 2. Results

### 2.1 Per feature

| Feature | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| specified/US-1 | 13 | 0 | 0 | 13 |
| specified/US-2 | 17 | 0 | 0 | 17 |
| specified/US-3 | 23 | 0 | 1 | 24 |
| specified/US-4 | 16 | 0 | 0 | 16 |
| specified/US-5 | 20 | 0 | 0 | 20 |
| specified/US-6 | 29 | 0 | 0 | 29 |
| specified/US-7 | 22 | 0 | 1 | 23 |
| specified/US-8 | 19 | 0 | 0 | 19 |
| specified/US-9 | 22 | 0 | 0 | 22 |
| specified/US-10 | 12 | 0 | 3 | 15 |
| specified/US-11 | 14 | 0 | 0 | 14 |
| specified/US-12 | 16 | 0 | 0 | 16 |
| specified/US-13 | 20 | 0 | 0 | 20 |
| specified/US-14 | 11 | 0 | 4 | 15 |
| corner_a11y | 11 | 0 | 3 | 14 |
| corner_app | 1 | 0 | 0 | 1 |
| corner_cli | 26 | 0 | 0 | 26 |
| corner_data | 13 | 0 | 1 | 14 |
| corner_files | 43 | 0 | 0 | 43 |
| corner_run2 | 7 | 0 | 0 | 7 |
| load/app_times | 7 | 0 | 0 | 7 |
| load/load | 2 | 0 | 0 | 2 |
| **All** | **364** | **0** | **13** | **377** |

### 2.2 Per tag kind

A scenario can carry several tags, so rows overlap.

| Tag | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| @main | 174 | 0 | 9 | 183 |
| @negative | 48 | 0 | 0 | 48 |
| @corner | 81 | 0 | 0 | 81 |
| @ui | 164 | 0 | 11 | 175 |
| @a11y | 11 | 0 | 3 | 14 |
| @manual | 0 | 0 | 11 | 11 |
| @wip | 0 | 0 | 10 | 10 |
| @P1 | 207 | 0 | 5 | 212 |
| @P2 | 47 | 0 | 4 | 51 |
| @AC_ (tagged with a criterion) | 255 | 0 | 9 | 264 |
| NAT-13 | 11 | 0 | 3 | 14 |
| NAT-16 | 4 | 0 | 1 | 5 |

The other NAT rules and OWT-A02 that carry tags had every scenario pass. Among the `WRF-R` tags, these have scenarios that did not run:

| Rule tag | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| WRF-R45 | 23 | 0 | 3 | 26 |
| WRF-R47 | 0 | 0 | 1 | 1 |
| WRF-R48 | 5 | 0 | 1 | 6 |
| WRF-R50 | 38 | 0 | 1 | 39 |
| WRF-R53 | 3 | 0 | 1 | 4 |
| WRF-R55 | 0 | 0 | 1 | 1 |
| WRF-R57 | 0 | 0 | 1 | 1 |
| WRF-R91 | 10 | 0 | 3 | 13 |

### 2.3 The 13 scenarios not run

| Scenario | Why |
|---|---|
| US-3 AC22; US-10 AC1, AC5, AC6; US-14 AC4, AC5, AC7, AC9 | Need a person or a real service (decision E4) |
| US-7 AC15 | `@wip`: coverage, mutation score and concurrency are build measures |
| corner_a11y: "Larger text", "Light and dark mode", "Nothing is told by colour alone" | `@manual`: the accessibility tree does not show these |
| corner_data: "Unknown fields of a data file are not dropped" | `@wip`: no command of 5.8 writes that file (suite review SR-17) |

### 2.4 Criteria and decisions

| Measure | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| All criteria | 254 | 0 | 9 | 263 |
| Criteria in the run's scope | 254 | 0 | 1 | 255 |
| Decisions, as `verification.md` counts them | 5 | 0 | 15 | 20 |
| Decisions, by the tags in the behave reports | 18 | 0 | 2 | 20 |

**The two decision counts disagree.** `verification.md` shows no scenario for FD1 to FD14 or E4. The behave reports show passing scenarios tagged FD1 to FD13. Only FD14 and E4 have no tagged scenario that ran. The verification step seems not to count the `FD` tags. This should be checked in the engine. FD14 is covered by the unchanged run 1 suite, according to `COVERAGE.md`.

## 3. Failures

### 3.1 Final run

No scenario failed.

### 3.2 Fix round (step 55)

| Item | Result |
|---|---|
| Failures before the fix | 1 |
| Fixed | 1 |
| Left open | 0 |
| Scenarios that passed before and failed after | 0 |

**"A protected folder opened by its path in the one bar"** (US-3/AC16, `corner_app`). After Enter, the pane kept its folder, but Werf showed no message and no button. A double click on the same folder showed both.
- **Cause: build bug.** The one bar treated a protected folder as one that does not exist. It is not a spec gap: the criterion and the screen state "Folder protected by macOS" say what to show.
- Step 45 did not flag it. The scenario was added at step 60.

The fix round needed two attempts.
- The first attempt ended when `stack.sh up` stopped: macOS waited for a person to allow `codesign` to use the signing key. **Cause: environment.**
- The second attempt changed no source. It placed the signed apps and confirmed the fix.

### 3.3 Fuzz findings

None, because fuzzing did not run. It was skipped since there is no HTTP API. Malformed files and command line input are covered by scenarios instead. So "server errors" is **not measured**.

### 3.4 Runtime errors

**Not checked.** There is no `runtime-errors.md`, and no container log was read. Nothing can be said about errors or warnings from the app while it ran. I also read `RUNLOG.md` only in part, by searching it.

One event from the build log belongs here. A test of the build itself, "A recovery with nothing to do" in ToolTests, got a non-zero exit from a plain move once. It passed in later runs. **Cause: unknown.**

## 4. Traceability

| Share of criteria | All 263 | In scope (255) |
|---|---|---|
| With a passing scenario | 254 (96.6 %) | 254 (99.6 %) |
| With a failing scenario | 0 | 0 |
| With a scenario that did not run | 9 | 1 (US-7/AC15) |
| With a scenario at all | 263 (100 %) | 255 (100 %) |
| With code, by the build's `TRACEABILITY.md` | 263 (100 %) | 255 (100 %) |

**Criteria with no scenario and no code:** none. For the eight criteria left to a person, the scenario is only a `@manual` placeholder.

Limits of this table:
- The code column of the build's traceability is coarse. It often lists the same files for every criterion of a story.
- The build names no test of its own for US-2/AC6, US-3/AC22, US-10/AC1, US-10/AC6, US-14/AC4, US-14/AC7 and US-14/AC9. The suite's scenario for US-2/AC6 passed.
- The row for US-7/AC15 quotes 98.3 % coverage and 81 % mutation. These look like run 1 figures. `QUALITY.md` now says 97.6 % and 82 %.

## 5. Quality of the build

### 5.1 Quality targets

The build's values were measured on the development Mac (M5 Max). Decision Q2 says times in the virtual Mac are an indication and the owner's Mac decides.

| Target | Asked | Measured | Verdict |
|---|---|---|---|
| Plan, 10 items (Q1) | 300 ms, 95 % of 20 runs | 9.3 ms (`load.json`); build: 10 to 11 ms (run 1) | met |
| Plan, 2,000 items (Q1) | 2 s | 52.7 ms (`load.json`); build: 92 to 131 ms (run 1) | met |
| Start of the app (Q2) | 2,000 ms | 160 ms; suite scenario passed | met |
| Open 1,000 / 10,000 / 20,000 items | 200 / 1,000 / 3,000 ms | 16 / 37 / 43 ms | met |
| Select in 20,000 / 100,000 items | 200 ms | 21 / 76 ms | met |
| One bar opens; filter 20,000 items | 100 ms; 200 ms | 15 ms; 31 ms | met |
| Ghost files in the app, 10 / 2,000 items | 300 ms; 2 s | 51 ms; 93 ms | met |
| Folder of 100,000 items | works | 162 ms; suite scenario passed | met |
| Queue of 2,000 (WRF-R46) | nothing dropped | 2,000 kept; suite scenario passed | met |
| CPU when idle | 1 % | 0.20 % over 40 s, two quiet folders, screen locked | met for that case only; see 5.3 finding 1 |
| Memory when idle | 300 MB | 148 MB | met for the same case |
| Line coverage of `WerfCore` (WRF-R57) | 80 % | 97.6 % | met (build's own measure) |
| Mutation score (WRF-R57) | 80 % | 82 %, a sample of 114 of 927 possible faults | met, small margin (earlier samples: 77 %, 83 %) |
| Concurrency errors (NAT-03) | 0 | 0, Swift 6 mode | met (build's claim) |
| Items lost; partial files (WRF-R50) | 0; 0 | 0; 0 in the stop tests | met in tests; no power cut tried |

**Not measured (NFR-13):**

| Target | Why |
|---|---|
| Restore in 10 minutes; usability tasks | For a person (E4) |
| 5 minutes idle; one hour with a connection monitor | For a person (E4) |
| Long use over 7 days | By hand, per `COVERAGE.md` |
| Memory growth over 1 hour (WRF-R29) | Neither measured nor listed by the build (70c) |
| Outside change shown within 2 s | Not listed by the build (70c). The US-3/AC13 scenario passed; I did not check whether it times this. US-3/AC22 is manual |
| First preview in 500 ms | The preview area is not in phase 1, per `COVERAGE.md` |
| Real network disk, real cloud drive, real sleep | Not tried |
| Undo stack of 200 | No scenario |

### 5.2 Reuse

- One package: `swift-argument-parser` 1.8.2, used by the test program only. The app, `WerfCore` and `WerfSystem` use none.
- `REUSE.md` explains what is built in house: journal and recovery, undo, the file system in memory, data file merge, test driver and a mutation script.

| Rule | 70c verdict |
|---|---|
| REUSE-01, 02, 03, 04, 09 | met |
| REUSE-05 | not applicable (no reuse catalogue) |
| REUSE-06 | partly: almost no pattern is named |
| REUSE-07 (MUST) | partly: the logging row is wrong for the app, and some rows are missing |

### 5.3 Design review (70c)

34 rules: 16 met, 14 partly, 2 not met, 2 not applicable. The review read code only. Its findings are not proven by a run.

| # | Finding | Rules |
|---|---|---|
| 1 | Folder size counting can restart again and again on a busy folder such as Home | NAT-12 (not met) |
| 2 | One unreadable or newer journal stops all recovery, silently, at every start | OWT-A10, NAT-16 |
| 3 | A data file is overwritten even when saving the conflict copy failed | NAT-07 |
| 4 | The app has no unified logging | NAT-11 |
| 5 | Literal sizes and spacing in the UI code | NAT-19 (MUST, not met) |
| Other | Recovery runs on the main actor, so a slow disk would freeze the window | NAT-03 |

**Disagreements with the build's documents:**
- `REUSE.md` says the log is `os.Logger`. The app does not use it.
- The idle CPU figure does not cover a real Home folder with steady writes.
- `docs/ARCHITECTURE.md` says slow work never runs on the main thread. Recovery does.
- It also says a conflicting file is saved beside Werf's own. That is not true when the save fails.
- A code comment says a busy folder is counted once a second. Nothing limits the rate.
- `DEVIATIONS.md` does not list the missing `Logger`, the literal layout values or the missing screenshot comparison.

The review agrees with `SECURITY-SCAN.md` on entitlements and hardened runtime.

### 5.4 Own tests and coverage

- `swift test`: 209 tests passed.

| Part | Line coverage |
|---|---|
| `WerfCore` | 97.6 % |
| `WerfSystem` | 83.6 % |
| `Werf/Model` | 67.7 % |
| Other app files | 29.9 % |
| `Werf/Views` | 0 % (run only by app scenarios in a separate process) |
| `werfcore-test` | 0 % (same reason) |

- The engine did not check coverage: `project.yaml` sets no minimum.
- The build's app scenarios with the driver inside the app: 69 passed, 0 failed.
- Its scenarios with real keyboard and pointer: 68 passed on the build before the fix. The full set was **not run** on the final build.

### 5.5 Deviations from the rules

- Against rules (70c): NAT-19 (MUST) and NAT-12 (SHOULD) are not met. NAT-20 is not applicable yet, and no comparison tool exists.
- Partly met: DDD-03, OWT-A09, OWT-A10, REUSE-06, REUSE-07, NFR-05, NFR-06, NFR-13, PRIN-01, NAT-01, NAT-02, NAT-04, NAT-11, NAT-16.
- `DEVIATIONS.md` cites no rule ids. It records own AppKit views instead of `NSTableView` or `NSOutlineView`, and 18 choices where the specs were silent.

### 5.6 Security scans

| Scan | Result |
|---|---|
| Trivy, target `deps` | CRITICAL 0, HIGH 0 |
| gitleaks | 0 in the final build |
| Semgrep | 5: ERROR 1, MEDIUM 1, WARNING 3. None new since the start of the cycle |
| Opengrep | 0 |
| SonarQube | Gate OK; 1 bug, rated CRITICAL, in `Tests/app/smoke.py` |

- `SECURITY-SCAN.md` says Trivy found nothing, so nothing was fixed or accepted. The engine's Trivy result matches.
- `SECURITY-SCAN.md` does not cover Semgrep or Sonar.
- The Semgrep ERROR is a subprocess call in `Tests/app/werf.py`. One WARNING is file permissions in `Tests/app/rest.py`. The other three are in the dependency's checkout under `.build`. None is in `Sources/`.
- After the first fix attempt, gitleaks reported two "generic API key" hits in Swift plugin cache files under `.build`. They were gone in the second attempt. I did not inspect them.

## 6. Technology stack, stability, acceptance, regressions

### 6.1 Technology stack

**Not checked.** `report/stack.md` says there is no `technology_stack` in `build.yaml` or `project.yaml`. So there is neither a match nor a mismatch. `build.yaml` does describe a stack under another key, which the check does not read.

### 6.2 Stability

No unstable scenario. The second run of the suite gave the same results for the command line and app scenarios.

### 6.3 Acceptance

**Verdict: GOOD ENOUGH.** Made by the factory alone.

| Check | Blocking | Result | Detail |
|---|---|---|---|
| regressions | yes | met | 0 passed, 0 failed, 0 not run, of 0 |
| server_errors | yes | not measured | no fuzz result |
| criteria | yes | met | Live criteria with a scenario: 254 pass all their scenarios, 0 failed, 1 not run, of 255 (99.6 %, minimum 90 %). 0 live criteria have no scenario |
| stack | observed | not measured | no `technology_stack` |
| coverage | observed | not measured | no `quality.line_coverage_min` |
| interfaces | observed | not measured | no mappings, stub journal or neighbour contract |
| size | observed | not measured | 14,838 own lines, 58.2 per criterion, no target |
| runtime_errors | observed | not measured | no container log read |
| unstable | observed | met | 0 unstable scenarios |
| security | observed | met | Semgrep 5 (ERROR 1, MEDIUM 1, WARNING 3); secrets 0; Opengrep 0; 0 new |

**Definition of Done** (does not change the verdict):

| Item | Result |
|---|---|
| Every acceptance criterion is met | NOT MET (254 passed, 0 failed, 1 not run, of 255) |
| No known bug comes back | met (empty register) |
| No critical or high finding in code or dependencies | met |
| Unit tests and own line coverage target | not measured |
| Agreed technology stack | not measured |
| Non-functional requirements; known bugs accepted; stories accepted; code committed and pushed | to confirm by the user |

### 6.4 Known issues

`acceptance.md` lists **none**. The items below are open points from the other reports. They do not change the verdict.

| Issue | Kind | Severity | State |
|---|---|---|---|
| Protected folder by path (US-3/AC16) | build bug | medium | fixed |
| Test build opened a link to a protected folder (build log fault 15) | build bug, test build only | low | fixed |
| Failed conflict copy, then overwrite (70c 3) | build bug, from reading | high (possible data loss) | open |
| One bad journal stops all recovery (70c 2) | build bug, from reading | high | open |
| Folder size recounts can loop (70c 1) | build bug, from reading | medium | open |
| Recovery on the main actor (70c) | build bug, from reading | medium | open |
| No unified logging in the app (70c 4) | build bug, from reading; see question 16 | low | open |
| Literal layout values (70c 5) | build bug, from reading | low | open |
| US-7/AC15 has no running scenario | test gap | | open |
| FD12 pause and cancel path on a full disk is not covered (SR-09) | spec gap, question 11 | | open |
| `FD` tags not counted in `verification.md` | engine defect (environment) | | to check |
| Signing key prompt stops unattended builds | environment | | open; can recur |
| ToolTests move failed once | unknown | | not reproduced |

The suite review (step 45) reported 2 blockers, 6 majors and 10 minors. The test writer answered all 18. Its dry run also noted "2 features failed" with no failed scenario. The cause was not found, and the real run showed no failed feature.

### 6.5 Regressions

| Regression scenarios | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| | 0 | 0 | 0 | 0 |

No REG id failed, and no REG id lacks a scenario, because there is no register.

**Candidate regression** (from section 3):

| Failing scenario | Right behaviour |
|---|---|
| "A protected folder opened by its path in the one bar" (US-3/AC16) | On Enter, the pane keeps its folder, Werf says macOS protects the folder, and a button opens the system setting |

The design review findings have no failing scenario. If they are fixed, give each one a scenario first.

## 7. New spec gaps

These come from the build log, `DEVIATIONS.md`, the suite review and `COVERAGE.md`. I did not find them among the decisions of steps 20 to 30. They go back into step 30 as findings `R-nnn`.

1. Back and Forward stand once in the toolbar (SCREENS SC1), but 5.9 names them per pane. Which is right?
2. `texts.json` has no key for the menu titles File, Edit, View, Go, Window and Help. Should it?
3. Please confirm or correct the other choices of run 2 in `DEVIATIONS.md`. Look first at: the Trash shown as a list (5), Downloads not read at first start without Full Disk Access (7), "Delete Now" left out of undo (9), and Werf's own Quick Look for web pages, mail and SVG (12).
4. How must the names of 5.9 appear in a binary, so that a search can prove they are absent from `Werf.app` (E3)?
5. Which field or word of `data check` says that a file is from a newer version and only read?
6. Does `trash list` give sizes per item, per disk, or both?
7. Which fields do `moves list`, `trash list`, `data check`, `progress`, `held` and state lines have? What does a refused plan print (5.8)?
8. What are the allowed values of `notKept`, for example `tags`?
9. Must a run print at least one `progress` line (US-8/AC2)?
10. Is `gone` the reason for a source file that does not exist (4.10)?
11. 6.2 checks space before the start. How can a run outside a session then reach the pause of FD12?
12. What does `quit` do while a run is going on (5.8, US-8/AC7)?
13. The test program cannot offer what some criteria need: memory storage (US-7/AC19), two lanes (US-8/AC11) and the counted empty of the Trash (US-11/AC8). Should 5.8 change, or are these app or unit tests only?
14. What are the fields of an entry of `places.json` (5.3)?
15. How are `<command>` and `<setting>` spelled in the `settings:` identifiers of 5.9?
16. Does the JSON log folder replace `Logger`, or come on top of it (NAT-11, ARCHITECTURE)?
17. What must Werf do and tell the user when a journal is corrupt or newer, when a journal write fails after a move, or when a conflict copy cannot be saved?
18. What idle CPU target applies when a watched tree, such as Home, has steady writes (NAT-12)?
19. At which step are the first reference screenshots approved, and who builds the comparison (NAT-20)?

## 8. Compared with earlier runs

`RUN.json` names run 1 (the core) as the base. The figures below come from `RUN.json` and the project's `RUN-JOURNAL.md`. Access to the run 1 run folder was denied, so I did not compare the two report sets in detail.

| Measure | Run 1 (core) | Run 2 (core and app) |
|---|---|---|
| Verdict | GOOD ENOUGH | GOOD ENOUGH |
| Criteria passing, of those in scope | 104 of 111 (93.7 %); the split of the rest was not in what I read | 254 passed, 0 failed, 1 not run, of 255 |
| Scenarios | 186 passed, 1 failed, 154 not run, of 341 | 364 passed, 0 failed, 13 not run, of 377 |
| `WerfCore` mutation score (sample) | 81 % | 82 % |

- `build.yaml` names six criteria of run 1 without a test: US-7/AC14, US-7/AC15, US-8/AC7, US-8/AC11, US-8/AC13 and US-11/AC8. Five now pass. US-7/AC15 still has no running scenario.
- The one run 1 scenario that was a test mistake ("Recovery with nothing to do changes nothing") was corrected and passes.
- The run 1 behaviour was changed where D22 asks. `EXTEND-NOTES.md` lists the changes and the additions to the frozen parts.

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
- Machine, this run: 7.6 h of step time, agent cost 97.86 USD
- Baseline without the factory: none in build.yaml (effort_baseline), so no ratio
- Note: nobody logged hours for this component; the people lines read 0 for that reason, not because nobody worked
