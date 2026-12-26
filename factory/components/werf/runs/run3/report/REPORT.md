# Werf, run 3 (build phase 2): final report

## 1. In short

Run 3 added phase 2 to the app of run 2c. That is the boat, the lower area with terminal and Claude tabs, the list of Claude sessions, WerfLink (the helper between Claude Code and Werf), permissions and plans, the changes view and the new icon. All stories US-1 to US-22 were in scope.

**Scenarios:** 558 passed, 0 failed, 20 not run, of 578. **Verdict: GOOD ENOUGH.**

What it means:

- Everything the suite could test passes, twice in a row. The behaviour of run 2c still holds.
- **No real Claude Code was used.** Phase 2 is about Claude sessions, and it was tested only against a stand-in. A person must try the first real session and "Connect Claude".
- 15 criteria wait for a person.
- The design review found two safety risks by reading the code. No scenario covers them, and neither was tried. Kept earlier versions of files may be deleted by mistake. A paste into a terminal may run commands. Fix these before real use.
- The security scans say very little about the Swift code (section 5).
- All agents used models of one family (Anthropic). Tests and reviews are therefore less independent of the build than they could be.

How the run went, for the record:

- The first step ended with "engine seal broken": a third-party package in a probe checkout carried a `CLAUDE.md`. The run was resumed.
- One fix attempt stopped when the suite in the virtual Mac passed its one-hour limit.
- A macOS "Tips" banner covered a toolbar button. Claude Code, acting as operator on the owner's go-ahead, resealed the suite twice. The first reseal changed a test helper. The second undid that change and switched Tips off in the throwaway virtual Mac instead. The final runs also had a guard that closed the banner.

## 2. Results

### Totals

| Measure | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| Scenarios | 558 | 0 | 20 | 578 |
| Live criteria | 400 | 0 | 1 (US-7/AC15) | 401 |
| All criteria, with the 15 left out | 400 | 0 | 16 | 416 |
| Decisions, as the verification counts them | 5 | 0 | 15 | 20 |
| Decisions, by tags in the suite reports | 18 | 0 | 2 (FD14, E4) | 20 |
| Regression scenarios | 0 | 0 | 0 | 0 |

The 20 scenarios not run:

- 15 manual scenarios for the criteria the build profile leaves to a person.
- 3 manual accessibility scenarios: larger text, light and dark mode, colour alone.
- US-7/AC15, a build measure.
- "Unknown fields of a data file are not dropped" (NAT-16). No command can make it fail.

### Per feature

| Feature | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| US-1 | 13 | 0 | 0 | 13 |
| US-2 | 17 | 0 | 0 | 17 |
| US-3 | 23 | 0 | 1 | 24 |
| US-4 | 16 | 0 | 0 | 16 |
| US-5 | 20 | 0 | 0 | 20 |
| US-6 | 29 | 0 | 0 | 29 |
| US-7 | 22 | 0 | 1 | 23 |
| US-8 | 19 | 0 | 0 | 19 |
| US-9 | 22 | 0 | 0 | 22 |
| US-10 | 12 | 0 | 3 | 15 |
| US-11 | 14 | 0 | 0 | 14 |
| US-12 | 16 | 0 | 0 | 16 |
| US-13 | 20 | 0 | 0 | 20 |
| US-14 | 11 | 0 | 4 | 15 |
| US-15 | 20 | 0 | 0 | 20 |
| US-16 | 23 | 0 | 2 | 25 |
| US-17 | 16 | 0 | 0 | 16 |
| US-18 | 12 | 0 | 0 | 12 |
| US-19 | 20 | 0 | 0 | 20 |
| US-20 | 25 | 0 | 0 | 25 |
| US-21 | 23 | 0 | 0 | 23 |
| US-22 | 7 | 0 | 5 | 12 |
| corner_a11y | 17 | 0 | 3 | 20 |
| corner_app | 1 | 0 | 0 | 1 |
| corner_cli | 26 | 0 | 0 | 26 |
| corner_data | 13 | 0 | 1 | 14 |
| corner_files | 43 | 0 | 0 | 43 |
| corner_run2 | 7 | 0 | 0 | 7 |
| corner_run2b | 3 | 0 | 0 | 3 |
| corner_run3 | 23 | 0 | 0 | 23 |
| corner_run3_ui | 14 | 0 | 0 | 14 |
| load: app_times | 9 | 0 | 0 | 9 |
| load: test program | 2 | 0 | 0 | 2 |

The stories of phase 2 (US-15 to US-22) together: 146 passed, 0 failed, 7 not run, of 153.

### Per tag kind

A scenario can carry several tags. The two test-program load scenarios are not in this table.

| Tag kind | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| Specified | 400 | 0 | 16 | 416 |
| Corner and app load | 156 | 0 | 4 | 160 |
| `@main` | 291 | 0 | 14 | 305 |
| `@negative` | 111 | 0 | 1 | 112 |
| `@ui` | 330 | 0 | 18 | 348 |
| With a criterion tag | 429 | 0 | 16 | 445 |
| With a decision tag | 125 | 0 | 1 | 126 |
| `@manual` | 0 | 0 | 18 | 18 |
| `@wip` | 0 | 0 | 17 | 17 |

### Decisions

E1, E2, E3, Q1 and Q2 pass in the verification. It shows no scenario for FD1 to FD14 and E4. The suite reports do hold passing scenarios tagged FD1 to FD13. So the zero for those 13 looks like a counting fault in the engine, not missing tests. FD14 (the run 1 suite stays) and E4 (what stays with a person) have no tagged scenario.

### Rules

NAT-06, NAT-07, NAT-08, NAT-09, NAT-11, NAT-12, NAT-15, NAT-18 and OWT-A02 have all their tagged scenarios passing. NAT-13: 17 passed, 0 failed, 3 not run, of 20. NAT-16: 10 passed, 0 failed, 1 not run, of 11.

## 3. Failures

**No scenario fails in the final result.**

### The fix rounds

**First round.** It ran after the first suite run, before the screen steps of phase 2 were written. 161 scenarios failed.

- 160 said "not automated yet". They said nothing about the build.
- One, a US-14 AC1 step, was a test bug. It used Option-Cmd-J as a free key, but phase 2 gives that key to New Claude Tab. The test writer changed the key.
- While re-running its own tests, the code writer found and fixed two older faults (US-13/AC2 and US-3/AC7).

**Second round** (`FIX-ROUND.md`). It had 2 failures. It fixed 1 and left 1.

| Scenario | Cause | Class | Outcome |
|---|---|---|---|
| US-15 AC19 (main) | A move that could not take an item out of its folder said "locked by another user". SCREENS.md asks for `reason.noAccess`, "no access to it". The build had that text in its input. | Build bug, a reading gap. Severity low: wrong message, no data effect. | Fixed |
| US-16 AC20 (main) | The button did not hide the lower area. A macOS Tips banner covered it. The code writer called this likely, not proven. The operator's reseal note says it was proven in a separate virtual Mac. | Environment | Left. It passes with the banner gone. |

Every scenario that passed before the second round still passes. Before: 556 scenarios in the two main suites, 554 passed, 2 failed (plus 20 not run). After: 556 passed, 0 failed.

The suite review (step 45) had flagged neither scenario. All its findings, SR-01 to SR-08, were answered as fixed.

One point from SR-03 remains. US-21/AC18 says 2 s, and its specified step allows 2.5 s. The build log reports at most 1.85 s after a repair.

### Fuzz findings

None, because fuzzing did not run. There is no HTTP API (`skipped_by_sat`), and there is no `fuzz-summary.md`. "No server errors" is therefore **not measured**, not met. Malformed files and bad command input are covered by scenarios.

### Runtime errors

There is no `runtime-errors.md`. The engine read **no log** ("not checked: no container log read"). So we do not know whether the app logged errors or repeated warnings during the suite. NAT-11 scenarios check what the log contains, not whether it is free of errors.

## 4. Traceability

| Share of the 401 live criteria | Value |
|---|---|
| With a passing scenario | 99.8 % (400 passed, 0 failed, 1 not run, of 401) |
| With a scenario at all | 100 % |
| With code, according to `TRACEABILITY.md` | 100 % (US-7/AC15 reads "all": it is a build measure) |

**Live criteria with nothing:** none.

**The 15 criteria left out** have a manual scenario each, and none was run: US-3/AC22, US-10/AC1, AC5, AC6, US-14/AC4, AC5, AC7, AC9, US-16/AC17, AC25, US-22/AC2, AC4, AC5, AC8, AC12. The traceability names no code for US-22/AC2, AC4, AC5, AC8 and AC12. Its notes say these are checks by a person (AC8: the icon is in the bundle).

Traceability shows that code is named. It does not show that the code is right.

## 5. Quality of the build

### Quality targets

Times come from the build's `QUALITY.md` unless another source is named. They are 95 % values on the build machine, with the virtual Mac (VM) in brackets. They were measured before the fix rounds. Per Q2, the VM is an indication and the owner's Mac decides.

| Target | Asked | Measured | Verdict |
|---|---|---|---|
| Q1 ghost files, test program, 10 items | 300 ms | 8.7 ms, max 9.7 (`load.json`) | Met |
| Q1 ghost files, test program, 2,000 items | 2,000 ms | 42.0 ms, max 43.6 (`load.json`) | Met |
| Q2 start, two folders of 1,000 | 2,000 ms | 205 ms (286) | Met |
| Q2 open 1,000 / 10,000 / 20,000 items | 200 / 1,000 / 3,000 ms | 21 / 37 / 57 ms (not measured / 59 / 87) | Met |
| Q2 select in 20,000 / 100,000 items | 200 ms | 25 / 31 ms (18 / 73) | Met |
| Q2 one bar / filter 20,000 | 100 / 200 ms | 20 / 35 ms | Met |
| Q2 ghost files in the app, 10 / 2,000 | 300 / 2,000 ms | 124 / 349 ms | Met |
| Added time per Claude command (US-21/AC23) | 1,000 ms, never above 2,000 | 380 ms (263). Suite VM run: 233 ms, max 237 (`RUNLOG.md`) | Met |
| Session state shown (WRF-R85) | 5,000 ms | 344 ms (252) | Met |
| Move 200 items from the boat (WRF-R46) | works | 476 ms | Met |
| Idle CPU and memory | 1 %, 300 MB | 0.20 %, 140 MB over 40 s | Met for 40 s only. The 5-minute check is for a person (US-22/AC4). |
| NFR-13: idle cost, data integrity, time correctness | to confirm by the user | Idle as above. Stop-at-every-step and clock scenarios pass. | **Not fully measured.** Real sleep was not tried. |
| NFR-13: first preview 500 ms, 1-hour memory run, outside change in 2 s | ARCHITECTURE 7 | None | **Not measured.** 70c says `QUALITY.md` does not even list them as such. |
| Restore in 10 minutes, 0 network connections, usability | ARCHITECTURE 7 | None | Not measured: for a person (E4, US-22) |

The app_times scenarios (9 passed, 0 failed, 0 not run) back the Q2 verdicts in the VM.

### Own tests

These numbers are the build's own. The engine did not check coverage, because no minimum is set.

| Measure | Result |
|---|---|
| `swift test` | 331 tests in 51 suites passed |
| Line coverage of `WerfCore` (target 80 %) | 97.7 % |
| Line coverage, all measured parts (my sum of `coverage.md`) | about 48 %. `Werf/Model` 54.3 %, `WerfLink` 0 %, views almost 0 %. |
| Mutation score of `WerfCore` (target 80 %) | 85 %, a sample of 107 from 1,339 |
| Safety rules taken out on purpose | All 19 were noticed |

Scenarios run the app as its own process, so they add nothing to these coverage numbers.

### Size

`size.md` reports 53,932 own lines, or 134.5 per criterion. **This includes the copied SwiftTerm source** in `Vendor/` (about 33,700 lines by my count). Own code is about 21,600 lines of Swift. The size figure should not be compared with earlier runs.

### Reuse

The build uses three direct packages: swift-argument-parser, SwiftTerm (copied into `Vendor/`, unchanged but for one shader) and the MCP Swift SDK. The SDK brings eight more.

| Rule | 70c verdict |
|---|---|
| REUSE-01, 02, 03, 04 | Met |
| REUSE-05 | Not applicable (no reuse catalogue) |
| REUSE-06 | Not met: no patterns are named |
| REUSE-07 | Partly: `REUSE.md` misses some items and says `openpty`, the code calls `posix_openpt` |
| REUSE-09 | Partly: the check of the copied source is not run by `stack.sh` |

### Design review (70c)

34 rules were reviewed. MUST: 11 met, 10 partly, 3 not met (**NAT-04, NAT-16, NAT-19**). SHOULD: 4 met, 4 partly, 1 not met, 1 not applicable.

Main findings, all from reading the code and none tried:

1. If the list of kept versions cannot be read or written, `clean` can delete the kept copies (OWT-A10).
2. Pasted or placed text is not cleared of the end-of-paste mark, so it may be read as typed keys (NAT-18).
3. Rules about changes and tools sit in the app, not in the core (NAT-04).
4. Some security events are not logged (OWT-A09).
5. Werf polls while idle, against ARCHITECTURE 6.3 (NAT-12).

Where 70c disagrees with the build's documents:

- Not all times come from one clock (NAT-09).
- The "Not measured" list is incomplete.
- `TRACEABILITY.md` claims NAT-16, but the newer state files have no version.
- `DEVIATIONS.md` does not mention the polling, the literal spacing values or the unversioned files.
- The app's model layer does hold rules.

### Deviations from the specs

| Deviation | Id |
|---|---|
| Werf always compares the folder with its list, and does not trust file events alone | ARCHITECTURE 6.6 |
| SwiftTerm sources are copied, without the Metal shader | AD-14 |
| A second copy of the helper sits inside the plugin | ARCHITECTURE 5.5 |
| Reference pictures are dark only, and approval is open | NAT-20 |
| The two choices come after "Put Back" (story over screen) | US-21/AC8, SCREENS 7 |
| No sandbox (accepted, ADR-001) | NAT-10 |

`DEVIATIONS.md` also lists 14 choices made where the specs were silent. Each needs a yes or a correction. Changes to frozen parts are listed in `EXTEND-NOTES.md`.

### Security scans

Trivy by the orchestrator, HIGH and CRITICAL only:

| Target | CRITICAL | HIGH |
|---|---|---|
| deps | 2 | 8 |

All 10 are in lock files of third-party checkouts under `.build/`:

| Where | Package | CRITICAL | HIGH |
|---|---|---|---|
| SwiftTerm, iOS example app | swift-nio 2.92.2 | 0 | 2 |
| Yams, Ruby tooling | activesupport | 0 | 2 |
| MCP SDK, two test tools | cross-spawn (npm) | 2 | 4 |

None is in the build's own `Package.resolved`, which pins swift-nio 2.106.1. The build's `SECURITY-SCAN.md` says 0 CRITICAL and 0 HIGH, with nothing to fix or accept. It skipped `.build/` and `build/`. The two results agree once that is taken into account.

| Scanner | Result | Where |
|---|---|---|
| Semgrep | 62 (ERROR 14, MEDIUM 6, WARNING 42) | 55 in `.build/`, 7 in `Tests/app` (3 ERROR, 4 WARNING) |
| Secrets | 2260 | All in `.build/`, mostly swift-crypto |
| Opengrep | 44 | All in `.build/` |
| Sonar | Gate OK, 1 bug | The bug is in `Tests/app/smoke.py` |

**These scans barely look at the Swift code.** The Semgrep rule sets are OWASP, Java and TypeScript. Sonar counted only 3,543 lines. A clean result here says little about the app.

The fix round added one secrets hit, in a cache file under `.build/plugins`. The final summary says "0 new", while the fix-round file says 1 new and 3 gone.

## 6. Technology stack, stability, acceptance, regressions

### Technology stack

`stack.md`: **not checked**. There is no `technology_stack` in `build.yaml` or `project.yaml`. There are therefore no matches and no mismatches to report. It is an observed check.

### Stability

**No unstable scenario.** The last two full runs gave the same result.

US-16 AC20 did change between earlier runs. The likely cause is the environment (the Tips banner), not the test or the build. The stability figure holds with the banner closed.

### Acceptance

From `acceptance.md`, as it stands:

**Verdict: GOOD ENOUGH.** Made by: factory alone (no hand fix recorded).

| Check | Blocking | Result | Detail |
|---|---|---|---|
| regressions | yes | met | 0 of 0 regression scenarios passed |
| server_errors | yes | not measured | no fuzz result |
| criteria | yes | met | 400 of 401 live criteria with a scenario pass all their scenarios (99.8 %, minimum 90 %); 0 live criteria have no scenario |
| stack | observed | not measured | technology stack: not checked (no technology_stack in project.yaml: not checked) |
| coverage | observed | not measured | own line coverage: not checked (no quality.line_coverage_min: not checked) |
| interfaces | observed | not measured | interfaces: not checked (not checked: no WireMock mappings, no stub journal read (0 tried) and no neighbour contract in the input) |
| size | observed | not measured | size: not checked (53932 own lines, 401 criteria, 134.5 lines per criterion (no target: not checked, reported only)) |
| runtime_errors | observed | not measured | runtime errors: not checked (not checked: no container log read) |
| unstable | observed | met | 0 unstable scenarios |
| security | observed | met | Semgrep 62 (ERROR 14, MEDIUM 6, WARNING 42); secrets 2260; Opengrep 44 (observed); 0 new since the start of the cycle |

The criterion in the "criteria" row that is not counted as passing was not run; none failed. The "no hand fix" line concerns the build. The operator's changes to the test environment are in section 1.

The Definition of Done in the same file marks "every acceptance criterion is met" as **NOT MET** (US-7/AC15). It leaves five items for the user to confirm. It does not change the verdict.

### Known issues

`acceptance.md` lists none. From the reports, these remain.

**Build bugs**

| Issue | Severity | Status |
|---|---|---|
| US-15/AC19: wrong reason for an item that cannot leave its folder | Low | Fixed |

**Suspected build bugs** (read or observed, not proven; severity is my proposal)

| Issue | Severity | Source |
|---|---|---|
| Kept versions can be deleted when their list is unreadable or unwritten | High | 70c |
| A paste can end the paste mark and send keys to the shell | High | 70c |
| About 250,000 files stayed in the version store after 20 commands that changed nothing, against ARCHITECTURE 6.6 | Medium | `COVERAGE.md`, observed, not asserted |
| Security events missing from the log | Medium | 70c |
| Saving user data on the main thread can block the window | Medium | 70c (NAT-03) |
| Constant wake-ups while idle | Low | 70c |

**Test bugs:** US-14 AC1 key choice (fixed). SR-01 to SR-08 (answered as fixed). US-21/AC18 allows 2.5 s for a 2 s criterion (open).

**Spec gaps:** see section 7.

**Environment and unexplained**

- The Tips banner.
- The virtual Mac froze once during Quick Look. The cause is unknown.
- Outside the terminal, the accessibility interface reports focus only on the window. This limits the US-22/AC11 check and may also matter for VoiceOver users.

**Not proven:** real Claude Code; Full Disk Access of shells (US-16/AC17, AC25); real sleep, iTerm, Warp and AirDrop.

### Regressions

Passed 0, failed 0, not run 0, of 0. There is no register in this run's input. So no REG id failed, and no REG id lacks a scenario. The frozen behaviour of run 2c is covered by its scenarios, which pass.

**Candidate regression** (a section 3 build bug not in the register):

- **Failing scenario:** US-15 AC19 (main).
- **Right behaviour:** when a move cannot take an item out of its folder, the result names it with "no access to it". An item that is itself locked still says it is locked (US-11/AC10).

The two high suspects above should each get a test first. They can enter the register if the test fails.

## 7. New spec gaps

I checked these against `decisions.md` by keyword only, so a few may already be answered elsewhere. Numbering follows the R-001 to R-014 of the run 2c report.

- **R-015 (ARCHITECTURE 5.8, NAT-16):** What does `data check` print for a newer or a broken file, including `stack.json` and `permissions.json`?
- **R-016 (5.4):** Is `tools/list` answered when Werf is not running?
- **R-017 (5.4):** Which refusal wins for an unknown tool while Werf is not running: `ans.noTool` or `ans.notRunning`? And how does `notPermittedAction` relate to `ans.noTool`?
- **R-018 (US-20/AC16, 5.4):** May a plan step copy? 5.4 lists only move, rename, makeFolder and trash. The build accepts `copy`.
- **R-019 (US-19/AC8):** Which entries does "Connect Claude" list?
- **R-020 (US-20/AC9, glossary):** It says "stack" where the rest says "boat". Which is right?
- **R-021 (US-21/AC8, SCREENS 7):** The story and the screen disagree on the order of the choices. Please align them.
- **R-022 (US-21/AC18, AC23):** How much start-up margin is allowed on the 2 s? Is the split of 1.35 s before and 0.5 s after a tool right?
- **R-023 (6.6):** Are these limits right: no earlier versions above 20,000 items, no listing above 150,000 items or for the home folder without Full Disk Access?
- **R-024 (6.6, OWT-A10):** State the rule that nothing is deleted from `versions/` when its list could not be read in full.
- **R-025 (OWT-A04):** `versions/` may hold copies of secret files. Is FileVault enough protection?
- **R-026 (NAT-18):** Add a criterion: pasted or placed text can never end the paste mark.
- **R-027 (NAT-16):** Does the versioning rule cover `changes.jsonl`, `sessions.json` and `access.json`?
- **R-028 (NAT-12, 6.3):** Is any repeating timer allowed when idle, and at what interval?
- **R-029 (NAVIGATION 5):** What should be observable for Cmd-C, Cmd-V, Cmd-A and Cmd-K in a terminal? No scenario covers them.
- **R-030 (US-22/AC11):** How should keyboard focus outside the terminal be observable?
- **R-031 (DEVIATIONS, run 3):** Please confirm or correct the other silent choices, for example what `look` returns and when a plan is withdrawn.
- **R-032 (input):** Add a regression register, or confirm that there is none.
- **R-033 (project settings):** Should `technology_stack` and `line_coverage_min` be set, so that these checks run?
- **R-034 (scans, size):** Should the engine leave `.build/` and `Vendor/` out of its scans and size count, and use a Swift rule set?

## 8. Compared with earlier runs

| Run | Scope | Scenarios passed / failed / not run / total | Live criteria passed / not passed | Own lines | Verdict |
|---|---|---|---|---|---|
| 1 | Core and test program | 187 / 1 / 155 / 343 | 104 / 7 | 4,252 | GOOD ENOUGH |
| 2 | Phase 1 app | 364 / 0 / 13 / 377 | 254 / 1 | 14,838 | GOOD ENOUGH |
| 2b | Repair round | 367 / 0 / 13 / 380 | 254 / 1 | 15,501 | GOOD ENOUGH |
| 2c | Repair round | 367 / 0 / 13 / 380 | 254 / 1 | 15,564 | GOOD ENOUGH |
| 3 | Phase 2 | 558 / 0 / 20 / 578 | 400 / 1 | about 21,600 (53,932 with copied code) | GOOD ENOUGH |

- Run 3 adds 198 scenarios and 146 live criteria to run 2c. Nothing that run 2c tested fails.
- The open points of run 2c moved. NAT-11 (app log) is now met. NAT-20 (reference pictures) is partly met: 42 pictures exist, approval is open, and no build step compares them.
- Scanner counts rose from 5 Semgrep findings and 8 secrets to 62 and 2260. Almost all are in third-party code under `.build/`, which came with the new packages.
- I did not read the detail sections of the run 2c report: a permission rule blocked the last read. This comparison uses its summary and the runs' acceptance, verification, size and scan files.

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
- Machine, this run: 4.5 h of step time, agent cost 127.95 USD
- Baseline without the factory: none in build.yaml (effort_baseline), so no ratio
- Note: nobody logged hours for this component; the people lines read 0 for that reason, not because nobody worked
