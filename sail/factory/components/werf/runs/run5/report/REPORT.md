# Werf, build run 5 (build phase 4): final report

## 1. In short

**What was built.** Phase 4, on top of the app of run 4b. It adds Compare and "Make the Same", zip as a folder, Zip and Unzip, the Git column, the Size, Age and Git lenses, marks of change and the duck pictures.

**How it scored.** Of 1102 scenarios, 1070 passed, 1 failed and 31 were not run. The verdict in `acceptance.md` is **GOOD ENOUGH**.

**Read this first.**
- `verification.md` and `acceptance.md` say "failed 0, skipped 32". One of those 32 did not skip. It ended in an error: "Items are copied out of a zip, and a clash waits for a choice". `pipeline/verify.py` counts the behave status `error` as skipped. This report counts it as failed.
- The one failure is most likely a fault in the scenario, not in the build.
- The fix round fixed 6 of 7 failures. No scenario that passed before it failed after it.
- The design review found one possible security hole that no test covers. A crafted repository may make `git status` run a program and use the network. This is not tested.

**What it means.** The build does what the tested criteria ask. Still open are the hand checks, the git question and the partly met rules in section 5.

## 2. Results

### Totals

| What | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| Scenarios | 1070 | 1 | 31 | 1102 |
| Live criteria | 705 | 2 | 3 | 710 |
| Decisions | 5 | 0 | 16 (no scenario) | 21 |

- A criterion counts as passed when all its scenarios passed.
- The failed criteria are US-37/AC5 and US-37/AC16.
- The criteria not run are US-7/AC15, US-41/AC9 and US-42/AC6.
- A further 22 criteria are out of the run's scope (`build.yaml`, `scope.left_out`).
- The decisions with scenarios are E1, E2, E3, Q1 and Q2.

### Per feature: specified stories

| Story | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| US-3 | 23 | 0 | 1 | 24 |
| US-7 | 22 | 0 | 1 | 23 |
| US-10 | 12 | 0 | 3 | 15 |
| US-14 | 11 | 0 | 4 | 15 |
| US-16 | 23 | 0 | 2 | 25 |
| US-22 | 7 | 0 | 5 | 12 |
| US-33 | 6 | 0 | 3 | 9 |
| US-41 | 14 | 0 | 1 | 15 |
| US-42 | 7 | 0 | 1 | 8 |
| US-43 | 6 | 0 | 4 | 10 |
| The other 32 stories | 576 | 0 | 0 | 576 |
| **All specified** | **707** | **0** | **25** | **732** |

The other 32 stories, with their passed (and total) scenarios, none failed and none not run:

US-1 13, US-2 17, US-4 16, US-5 20, US-6 29, US-8 19, US-9 22, US-11 14, US-12 16, US-13 20, US-15 20, US-17 16, US-18 12, US-19 20, US-20 25, US-21 23, US-24 25, US-25 14, US-26 13, US-27 16, US-28 8, US-29 21, US-30 10, US-31 11, US-32 10, US-34 18, US-35 26, US-36 25, US-37 31, US-38 16, US-39 16, US-40 14.

US-37's own file passed. Its failing scenario is in `corner_run5.feature`.

### Per feature: corner cases and load

| Feature file | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| corner_run5 | 65 | 1 | 1 | 67 |
| corner_a11y | 17 | 0 | 3 | 20 |
| corner_data | 15 | 0 | 1 | 16 |
| corner_run4 | 7 | 0 | 1 | 8 |
| corner_files | 43 | 0 | 0 | 43 |
| corner_run4_ui | 62 | 0 | 0 | 62 |
| corner_run5_ui | 29 | 0 | 0 | 29 |
| corner_cli | 26 | 0 | 0 | 26 |
| corner_run3 | 23 | 0 | 0 | 23 |
| corner_review_ui | 20 | 0 | 0 | 20 |
| corner_run3_ui | 14 | 0 | 0 | 14 |
| corner_run2 | 7 | 0 | 0 | 7 |
| corner_run5_a11y | 4 | 0 | 0 | 4 |
| corner_run2b | 3 | 0 | 0 | 3 |
| corner_run3b | 3 | 0 | 0 | 3 |
| corner_app | 1 | 0 | 0 | 1 |
| Load (3 files) | 24 | 0 | 0 | 24 |

`report/load.json` lists the 20 screen timing scenarios as skipped. They ran and passed in the UI run.

### Per tag kind

Tags overlap, so these rows do not add up to 1102.

| Tag | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| @ui | 596 | 0 | 24 | 620 |
| without @ui (core and load) | 474 | 1 | 7 | 482 |
| @main | 478 | 0 | 22 | 500 |
| @corner | 236 | 0 | 3 | 239 |
| @negative | 269 | 0 | 1 | 270 |
| @manual | 0 | 0 | 27 | 27 |
| @wip | 0 | 0 | 25 | 25 |

The 31 not run are:
- 27 `@manual` scenarios.
- 3 other `@wip` scenarios: US-7/AC15, "Unknown fields of a data file are not dropped", and "A list of recent moves from the version before is still read".
- 1 skipped as not proven: "The log holds no name of a file that was zipped, unzipped or synced" (WRF-R58). The test program wrote no log (SR-22).

US-41/AC9 and US-42/AC6 were made `@manual` by the test writer in step 60. The screen tree cannot show motion.

## 3. Failures

### The failing scenario

**"Items are copied out of a zip, and a clash waits for a choice"** (`corner_run5.feature`; US-37/AC5, US-37/AC16, WRF-R31).

- **What happens.** After "Keep Both", the scenario expects `right/a 2.txt`. The build makes `a copy.txt`. The later steps did not run.
- **Cause: a test bug.** US-37/AC16 says "as for any copy". `PATTERNS.md` P9 says Keep Both adds "copy", then "copy 2". `TEXTS.md` `name.copy` agrees.
- **It was a reading gap for the suite.** The suite had these inputs.
- **A spec sentence may have misled it.** `US-38.md` says doubles inside a zip get "a number, as with Keep Both". That does not fit P9 (gap R-1).
- **Suite review.** Step 45 flagged this area for dates and undo (SR-20, SR-21), not for the name.
- **Not checked because of the error:** that `Summer/b.txt` arrives, that `c.txt` does not, and that the zip is unchanged.

### The fix round

7 scenarios failed before it. 6 were fixed. 1 was left, the one above; the code writer said it is not a build bug, and this report agrees. Comparing `reports/before-fix/` with the final reports shows no scenario that passed before and failed after.

| Scenario fixed | Cause in the build |
|---|---|
| Without extras in the request an extra item stays | The plan held a Trash step, set to skip, with extras off (US-36/AC5, D32) |
| A zip made by Werf unpacks with ditto | Summer dates came out one hour wrong in `ditto` (US-38/AC3) |
| A zip made to attack writes nothing outside the new folder | Refused entries had no reason (US-37/AC12) |
| A git that prints lines of nonsense (@1.2) | Nonsense with exit 0 was read as "No repository here" (NAT-18) |
| US-37 AC15 (corner) | The `zipShown` clock started too early, and opening was slow (3858 ms) |
| A zip with 20,000 items shows its first items | The same cause. 18 of 20 times were within 1000 ms, and 19 are needed |

### Fuzzing

Skipped: there is no HTTP API to fuzz. Malformed files and command line input are scenarios. There is no `fuzz-summary.md`, so there are no fuzz findings.

### Runtime errors

There is no `runtime-errors.md`. No log was read for errors ("no container log read"). Nothing can be said about errors or warnings at run time.

## 4. Traceability

| Share of the 710 live criteria | Count | Share |
|---|---|---|
| With a passing scenario | 707 | 99.6 % |
| With all scenarios passing | 705 | 99.3 % |
| With a scenario at all | 710 | 100 % |
| With code, by the build's `TRACEABILITY.md` | 710 | 100 % |

- No live criterion is without a scenario or without code. The code column is the build's own claim and was not checked against the source.
- No passing scenario: US-7/AC15, US-41/AC9, US-42/AC6.
- 16 of 21 decisions have no tagged scenario: FD1 to FD14, E4 and E5.
- The 22 criteria out of scope still need the owner's hand checks.

## 5. Quality of the build

### Quality targets

| Target | Asked | Measured | Verdict |
|---|---|---|---|
| Q1: plan with ghost files, 10 items | 300 ms, 95 % of 20 runs | 8.9 ms (`load.json`) | Met |
| Q1: the same, 2,000 items | 2 s | 42.1 ms | Met |
| Q2: screen times of section 7 | Per scenario, 20 runs | All 20 screen scenarios passed in the VM. Values are not in the reports | Met as an indication. The owner's Mac decides |
| US-35/AC19: compare marks, 2 x 10,000 | 1,000 ms | 92 ms (build). Core about 105 ms, 5 runs | Met |
| US-37/AC15: zip of 20,000 shows | 1,000 ms | 62 ms after the fix (build) | Met |
| US-41/AC13: gap during 1,000 changes | 100 ms | slowest 35 ms (build) | Met |
| US-43/AC1: idle | below 1 % CPU, 300 MB, 5 minutes | 0 %, 114 MB over 60 s (build) | Partly measured. 5 minutes is a hand check |
| US-43/AC2: no connections for one hour | 0 | Not measured (`NFR-13`): needs a person and a monitor | Open |
| Restore of data, tasks without a manual | per story | Not measured: hand checks (E4) | Open |
| Network disk, cloud drive, real sleep | none | Not measured: not tried | Open |

Core time to unzip 20,000 items was 2.6 s. No limit is set for it.

### Own tests

- **Unit tests:** 473 pass (build report).
- **Line coverage:** `WerfCore` 96.5 % (target 80 %), `WerfSystem` 89.1 %, `Werf/Model` 47.9 %. The views, `WerfLink` and `werfcore-test` show 0 to 0.5 %, because they run outside the unit tests. Own coverage is not checked by acceptance.
- **Mutation score:** 80.8 % over two samples (294 of 364). The latest sample, after the fix round, was 79.6 %, just under 80 %. US-7/AC15 was not run by the suite.
- **Safety rules removed on purpose:** 70 of 70 noticed (build report).

### Design review (70c)

34 rules were reviewed from the code. No tests were read and nothing was built or run.

| Level | Met | Partly | Not met | Not applicable |
|---|---|---|---|---|
| MUST (24) | 13 | 11 | 0 | 0 |
| SHOULD (10) | 3 | 5 | 1 | 1 |

Main findings:
1. **Git may run a program from a repository (plausible, not tested).** Lazy fetch in a partial clone and `core.sshCommand` are not blocked (NAT-18).
2. **A change by another program can be lost in the data folder.** The read and compare happen outside file coordination.
3. **Safety and domain rules sit in the app, not the core** (NAT-04).
4. **Widening of access by a file, and gate refusals, are not logged** (OWT-A09).
5. **Each open terminal wakes five times a second** (NAT-12). This goes against the build's claim that nothing looks once a second.

Disagreements with the build's documents:
- Not every colour and size comes from `Theme` (NAT-19).
- The app model holds rules, although views are said to hold none.
- `REUSE.md` is not a complete record.
- The git protections do not cover lazy fetch.
- "Reads the file again before each save" is true but does not make the save safe.
- The open rule gaps of run 3b are not restated for run 5.

### Reuse

`REUSE.md` lists 6 direct packages with version, licence, date and reason, and a choice per capability.

| Rule | Verdict | Note |
|---|---|---|
| REUSE-01 | Met | |
| REUSE-02 | Partly | Own zip reader and writer, highlight parser, `file://` parsing |
| REUSE-03 | Met | |
| REUSE-04 | Partly | Own line JSON over a Unix socket; XPC not discussed |
| REUSE-05 | Not applicable | No reuse catalogue |
| REUSE-06 | Partly | Patterns not named |
| REUSE-07 | Partly | Record incomplete |
| REUSE-09 | Not met | SwiftTerm is copied into `Vendor`, with a recorded reason |

### Deviations

- **Run 5, from the specs:**
  - An unsupported packing method is reported as `zipDamaged` (4.10).
  - A second click on a new Compare mark within a double click is ignored (US-35/AC9).
  - Changes inside git submodules are not shown (US-39).
- **Choices where the specs were silent:** 33 for run 5 in `DEVIATIONS.md`. Each needs a yes or a correction.
- **Rules partly met (70c):** DDD-03, OWT-A04, OWT-A09, NFR-05, NFR-06, NAT-04, NAT-12, NAT-14, NAT-16, NAT-18, NAT-19, NAT-20, and the REUSE rules above.
- **Rule conflict:** `rules.json` NAT-10 still demands the sandbox. The project's `RULES.md` and ADR-001 replace it.

### Scans

| Scan | Result | Where | Build's `SECURITY-SCAN.md` |
|---|---|---|---|
| Trivy, `deps` | 2 CRITICAL, 7 HIGH | All in lock files under `.build/checkouts` | Says 0, and skips `.build` |
| Semgrep | 69 (14 ERROR, 6 MEDIUM, 49 WARNING) | 62 in `.build/checkouts`, 7 in `Tests` | Not covered |
| gitleaks | 2260 | All under `.build` | Says 0 secrets, without `.build` |
| Opengrep | 44 (observed) | Not examined | Not covered |
| SonarQube | Gate OK; 1 bug, 2 vulnerabilities | 2 in a dependency's Dockerfile, 1 in a test script | Not covered |

- **Trivy detail:** `cross-spawn` in the MCP SDK's test tooling (both CRITICAL and 4 HIGH), `swift-nio` 2.92.2 in SwiftTerm's example app (2 HIGH), `activesupport` in Yams' tooling (1 HIGH). Werf itself pins `swift-nio` 2.106.1.
- These nine are neither fixed nor listed with a reason by the build.
- **Limit of the scans:** the Semgrep rule sets are OWASP, Java and TypeScript, and Sonar counted only 6342 lines. These scans say little or nothing about the product's Swift code.
- The fix round added one gitleaks hit, in a build cache file under `.build/plugins`.

## 6. Technology stack, stability, acceptance

### Technology stack

`stack.md`: "No `technology_stack` in build.yaml or project.yaml: not checked." So there is no match or mismatch to report. The build profile has a `stack` block, but the check looks for `technology_stack`.

### Stability

- `verification.md` names **no unstable scenario**. The second run gave the same results, including the one error.
- **Seen earlier, while the screen tests were written** (`COVERAGE.md`): 26 launch errors in US-20 and US-21, one US-8/AC4 timeout and one US-20 timeout. A rerun of US-8, US-20 and US-21 passed (67 passed, 0 failed). The cause is not known. Watch these in the next run.

### Acceptance

**Verdict: GOOD ENOUGH.** Made by: factory alone (no hand fix recorded).

| Check | Blocking | Result | Detail |
|---|---|---|---|
| regressions | yes | met | 0 of 0 regression scenarios passed |
| server_errors | yes | not measured | no fuzz result |
| criteria | yes | met | 705 of 710 live criteria with a scenario pass all their scenarios (99.3 %, minimum 90 %); 0 have no scenario |
| stack | observed | not measured | no technology_stack |
| coverage | observed | not measured | no quality.line_coverage_min |
| interfaces | observed | not measured | nothing to check against |
| size | observed | not measured | 63501 own lines, 89.4 lines per criterion, no target |
| runtime_errors | observed | not measured | no log read |
| unstable | observed | met | 0 unstable |
| security | observed | met | Semgrep 69; secrets 2260; Opengrep 44; 0 new since the start of the cycle |

- Of the three blocking checks, the register is empty, server errors are not measured, and the criteria check is measured and met.
- The 5 criteria not counted as passing are 2 failed and 3 not run.
- Trivy's findings are not in the security line.
- The Definition of Done in `acceptance.md` says "NOT MET" for "every acceptance criterion". It does not change the verdict.

### Known issues

| Issue | Sort | Severity |
|---|---|---|
| Keep Both scenario expects `a 2.txt` | Test bug (and spec gap R-1) | n/a |
| Git may run a program from a partial clone | Build bug, plausible, not tested | High |
| Data file save can overwrite a concurrent change | Build bug, found by reading | Medium |
| Widening attempts and gate refusals not logged | Build bug, found by reading | Low |
| Terminal polls five times a second | Build bug, found by reading | Low |
| Rewriting `changes.jsonl` drops unknown fields (NAT-16) | Build bug, found by reading | Low |
| Missing size caps (SVG, user picture, zip list, undo stack) | Build bug, found by reading | Low |
| `verify.py` counts `error` as skipped | Environment (factory) | n/a |
| Trivy findings in dependency checkouts | Environment | n/a |
| Stack, coverage and runtime log checks had nothing to read | Environment | n/a |

**Run conduct.**
- The screen test step stopped on its 7200 s limit. The limit was raised to 10800 s.
- The operator resealed the suite twice, with the owner's yes. The one edit by the operator was a cleanup line in `run5.py` that had crashed behave. The record says no check changed.
- The suite's git is a copy of Xcode's git, so Werf's own search for git was not tested.

### Regressions

The register is empty: 0 passed, 0 failed, 0 not run, of 0. No REG id failed and none lacks a scenario.

The whole older suite ran. No older scenario failed.

### Candidate regressions

The only scenario still failing is not a build bug. These build bugs were caught and fixed in this run, and none is in the register yet:

| Candidate | Scenario that failed | Right behaviour | Severity |
|---|---|---|---|
| A | Without extras in the request an extra item stays | With extras off, the plan has no Trash step | Medium |
| B | A zip made by Werf unpacks with ditto | Summer and winter dates come out exactly | Medium |
| C | A zip made to attack | Each refused entry is named with a reason | Low |
| D | A git that prints lines of nonsense | "Git could not read this repository." and the list works | Low |
| E | US-37 AC15 (corner); A zip with 20,000 items shows its first items | First items within 1 s, timed from the press on the zip | Medium |

The git partial clone case should join the list once a test confirms it.

## 7. New spec gaps

I did not search the findings of steps 20 to 30 for duplicates. These come from the build and the test work.

1. **R-1.** `US-38.md` says "a number, as with Keep Both". P9 and US-37/AC16 say "copy". Which is right, and should the sentence change?
2. **R-2.** In Compare, a hidden item on both sides counts as 2 hidden items. Is that intended (US-35)?
3. **R-3.** Inside a zip, is `folder` in the 5.9 state the whole path?
4. **R-4.** What code and text apply to a zip packed in a way Werf cannot read (4.10)?
5. **R-5.** Should the Git column show changes inside submodules (US-39, 6.10)?
6. **R-6.** Must git use no network, as well as run no program from the repository? Should a partial clone be a criterion?
7. **R-7.** Should the 5.9 state say whether the changing mark and the duck move? US-41/AC9 and US-42/AC6 could then be automated.
8. **R-8.** In 5.8, what are the fields of the `compare` counts line, what does `to` mean for `extract`, and how is one of two same names in a zip picked?
9. **R-9.** What do F5 and Cmd-D do on a Compare mark (NAVIGATION 7)?
10. **R-10.** Does `werfcore-test` write `state/log/werf.log`? Without it, WRF-R58 is not proven for zip and sync.
11. **R-11.** Should 5.8 have a field for "1 extra item stays", and should 5.3 require a `version` in the journal?
12. **R-12.** Does FileVault satisfy OWT-A04 for the earlier versions Werf keeps? Should `rules.json` NAT-10 be changed to the project's version?

## 8. Compared with earlier runs

`RUN.json` names run 4b as the base ("552 of 553" criteria). The figures are from each run's `verification.json`. Earlier reports were not checked for the `error` counting fault.

| Run | Scenarios passed | Failed | Not run | Total | Criteria all passing | Live criteria |
|---|---|---|---|---|---|---|
| 1 | 187 | 1 | 155 | 343 | 104 | 111 |
| 2 | 364 | 0 | 13 | 377 | 254 | 255 |
| 2b | 367 | 0 | 13 | 380 | 254 | 255 |
| 3 | 558 | 0 | 20 | 578 | 400 | 401 |
| 3c | 561 | 0 | 20 | 581 | 400 | 401 |
| 4 | 791 | 0 | 24 | 815 | 552 | 553 |
| 4b | 791 | 0 | 24 | 815 | 552 | 553 |
| 5 | 1070 | 1 | 31 | 1102 | 705 | 710 |

Run 5 adds 287 scenarios and 157 live criteria to run 4b.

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
- Machine, this run: 10.6 h of step time, agent cost 128.82 USD
- Baseline without the factory: none in build.yaml (effort_baseline), so no ratio
- Note: nobody logged hours for this component; the people lines read 0 for that reason, not because nobody worked
