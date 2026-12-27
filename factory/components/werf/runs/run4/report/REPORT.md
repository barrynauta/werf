# Report: Werf, build run 4 (build phase 3)

## 1. In short

- **Built:** phase 3 on top of the app of run 3c. It adds the preview area with filmstrip, Markdown and code, the Info tab, Keep Offline and Remove Download, folding sections, icons and columns, Arrange, Finder tags, workspaces and themes. It also addresses the open points P4 to P7.
- **Scored:** 791 passed, 0 failed, 24 not run, of 815 scenarios. Live criteria: 552 passed, 0 failed, 1 not run, of 553. Verdict: **GOOD ENOUGH**, made by the factory alone (no hand fix recorded).
- **First suite run:** 764 passed, 27 failed, 24 not run, of 815. One fix round followed.
- **What it means:** every scenario that ran passes in the final build. Three things limit what that says:
  - 21 of the 27 first failures passed later with no change aimed at them. In 19 of them the test app did not answer at launch. The cause is not known.
  - No regression register, fuzzing, stack check, log reading or engine coverage check gave a result.
  - The design review finds open points in the build that no scenario tests.
- **Run history:** the run stopped once, at 12:39. The engine seal flagged agent configuration left in the run (`build/work/.build/stage-parts/38147/claude/werf/.mcp.json`). The step was resumed at 12:41. The log lines I read do not say what was done about the file.
- **Independence:** the run log warns that code, tests, suite review and design review all used one model family.

## 2. Results

### Scenarios per feature (final build)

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
| US-24 | 25 | 0 | 0 | 25 |
| US-25 | 14 | 0 | 0 | 14 |
| US-26 | 13 | 0 | 0 | 13 |
| US-27 | 16 | 0 | 0 | 16 |
| US-28 | 8 | 0 | 0 | 8 |
| US-29 | 21 | 0 | 0 | 21 |
| US-30 | 10 | 0 | 0 | 10 |
| US-31 | 11 | 0 | 0 | 11 |
| US-32 | 10 | 0 | 0 | 10 |
| US-33 | 6 | 0 | 3 | 9 |
| US-34 | 18 | 0 | 0 | 18 |
| Corner: accessibility | 17 | 0 | 3 | 20 |
| Corner: app, cli, files | 70 | 0 | 0 | 70 |
| Corner: data | 13 | 0 | 1 | 14 |
| Corner: run 2, 2b, 3, 3 screen, 3b | 50 | 0 | 0 | 50 |
| Corner: run 4 | 7 | 0 | 1 | 8 |
| Corner: run 4 screen | 62 | 0 | 0 | 62 |
| Times (app and core) | 20 | 0 | 0 | 20 |
| **Total** | **791** | **0** | **24** | **815** |

The 24 not run are tagged manual or work in progress:
- 18 criteria that the build profile leaves to a person.
- 3 accessibility cases (larger text, light and dark, colour alone).
- "Unknown fields of a data file are not dropped" (NAT-16).
- "A list of recent moves from the version before is still read" (P4, NAT-16).
- US-7 AC15 (coverage of the core).

### Per tag kind

These count the 813 scenarios of the app and core reports. The two core timing scenarios are not included. Tags overlap.

| Tag | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| main | 403 | 0 | 17 | 420 |
| corner | 156 | 0 | 2 | 158 |
| negative | 186 | 0 | 1 | 187 |
| screen (`@ui`) | 556 | 0 | 21 | 577 |
| accessibility (`@a11y`) | 26 | 0 | 3 | 29 |
| criteria (`AC_`) | 625 | 0 | 19 | 644 |
| requirements (`WRF-R`) | 720 | 0 | 22 | 742 |
| NAT rules | 186 | 0 | 5 | 191 |
| OWT rules | 9 | 0 | 0 | 9 |
| quality targets (`Q`) | 18 | 0 | 0 | 18 |
| errors (`E`) | 8 | 0 | 0 | 8 |
| flows (`FLOW`) | 77 | 0 | 0 | 77 |

### Criteria and decisions

- **Live criteria with a scenario:** 553.
- **Criteria passing:** 552 passed, 0 failed, 1 not run (US-7/AC15), of 553.
- **Out of the run's scope:** 18 criteria, checked by a person.
- **Decisions in the verification list** (FD, E, Q): 5 passed (E1, E2, E3, Q1, Q2), 0 failed, 16 not run, of 21. "Not run" here means no scenario carries the tag. `COVERAGE.md` maps some of them to scenarios without tags.
- **D decisions** (D1 to D30) are not in that list, so there is no count for them.

## 3. Failures

### Final build

No scenario failed. No scenario was flagged by step 45, kept by the test writer and then failed.

### First run: 27 failures

**Fixed in the fix round: 6 scenarios, 4 causes.** All are build bugs.

| Scenario | Cause | Judgement |
|---|---|---|
| "The state file versions/changes.jsonl holds a version" | No version number on the lines. The name `version` held the earlier copy. | Build bug against P4 and NAT-16. The field name is also open (R-001). |
| US-27 AC11 | The grey "Remove Download" gave its reason only as a tooltip. | Build bug. The criterion asks that it says why. |
| US-27 AC14 | Same cause. | Build bug. |
| US-30 AC9 | Same cause, on the grey Arrange button. | Build bug. |
| US-29 AC20 | Earlier columns could not be scrolled back to. | Build bug. |
| US-31 AC11 | A locked file was refused with a reason about links. | Build bug. |

`BUILD-LOG.md` says "seven came from five faults". Its own list has four faults, and `FIX-ROUND.md` says six scenarios. I use six and four.

**Not fixed by the code writer: 21 scenarios.** It found no fault and changed nothing for them. All 21 pass in both later full runs.

| Scenarios | What was seen |
|---|---|
| US-21 AC20 | After Enter on "Put everything back" (disk without a Trash), Werf did not list the files. The screen read as empty. The app then did not answer a state command for 10 s. |
| US-21 AC21 to AC23; US-22 AC1, AC3, AC6, AC7, AC9, AC10, AC11; US-24 AC1 to AC9 (19) | Run in a row right after US-21 AC20. Each ended with "WerfTest.app did not answer the accessibility interface within 10.0 s". The traces I read for US-21 show this at launch. |
| US-8 AC4 | The window did not come back within 5 s after a Dock click during a copy. |

**Judgement: unknown.**
- According to `COVERAGE.md`, the full run of step 60 earlier that day had 7 failures. Six are the ones fixed above and one was US-19 AC8. So these 21 passed then, failed in the next run, and passed twice later.
- The pattern suggests something stuck between scenarios. That could be the machine, the driver, or a hang of Werf in US-21 AC20 that left the next launches blocked. I cannot separate these.
- The code writer reports that Werf kept answering in its own tries. The suite's trace of that run says it did not.
- This touches a path that protects files (a disk without a Trash). It should not be closed as noise.

**Did the fix round break a passing scenario?** No. 529 app scenarios passed before and 556 after, with 0 failed.

**Test bug found in step 60:** US-19 AC8 asked too much. It was fixed before the first counted run.

### Fuzz findings

Not measured. There is no `fuzz-summary.md`.

### Runtime errors

Not measured. There is no `runtime-errors.md`, and no log was read ("no container log read"). This says nothing about whether the app logged errors.

## 4. Traceability

Base: the 571 criteria of the stories in scope, including the 18 left to a person.

| Measure | Count | Share |
|---|---|---|
| With a passing scenario | 552 passed, 0 failed, 19 not run, of 571 | 96.7% |
| With a scenario that runs | 553 of 571 have one | 96.8% |
| With code named in the build's traceability | 566 of 571 name code | 99.1% |

- Against the 553 live criteria, 99.8% have a passing scenario.
- US-7/AC15 has a scenario that did not run. The build reports 96.6% line coverage of `WerfCore` for it. Its traceability row still quotes older numbers (98.3% and 81%).
- **No passing scenario and no code named:** US-22/AC2, AC4, AC5, AC8 and AC12. All are left to a person. AC8 (the icon) does have code under decision D24.
- The other 13 left-out criteria name code but have no passing scenario.
- Some rows name code only broadly ("all", "the files of US-24 to US-34").

## 5. Quality of the build

### Quality targets

"Suite" means a timing scenario passed in the virtual Mac, which is an indication only (Q2). "Build" means the build's own measurement in `QUALITY.md`.

| Target | Limit | Measured | Verdict |
|---|---|---|---|
| Q1 plan with ghost files, 10 items | 300 ms | 9.5 ms (95th percentile, `load-times.json`) | met |
| Q1 plan with ghost files, 2,000 items | 2 s | 42.1 ms | met |
| Q2 app times (18 scenarios) | section 7 | 18 passed, 0 failed, 0 not run | met (indication) |
| Preview of a 5 MB photo / 100 KB Markdown | 500 ms | 36 / 104 ms (build) | met |
| Arrow held over 1,000 photos | 200 ms a step | 17 ms, slowest 97 (build) | met |
| Switch view, 10,000 items | 500 ms | 20 ms (build) | met |
| Scrolling 20,000 photos: gap, memory | 200 ms, 500 MB | slowest 88 ms, 160 MB (build) | met |
| Group 20,000 items by date | 1 s | 102 ms (build) | met |
| Start; open 1,000, 10,000, 20,000 items | 2,000; 200, 1,000, 3,000 ms | 229; 42, 101, 155 ms (build) | met |
| Memory growth after 2,000 photos | 50 MB | 6 MB, 1 run (build) | met |
| Line coverage of `WerfCore` | 80% | 96.6% (build) | met, engine did not check |
| Mutation score of `WerfCore` | 80% | 83%, sample of 207 of 1,582 (build) | met by a small margin |
| Contrast | 4.5 to 1 | lowest 5.5 (build) | met |
| Idle CPU and memory | 1%, 300 MB, over 5 minutes | 0%, 81 MB over 40 s, 1 run | not measured as asked (NFR-13): left to a person |
| No connections over one hour | 0 | counting server only for previews | not measured (NFR-13): left to a person |
| Long use of 7 days (WRF-R29) | see section 7 | none | not measured, and not listed as such |
| Restore in 10 minutes; usability | see section 7 | none | not measured: left to a person |
| Reference pictures (NAT-20) | approved set | 63, stable | open: not approved |

- Opening a folder now takes two to three times as long as in run 3, according to the build. It is still far inside the limits.
- Hook delay, one bar, filter and ghost files in the app were not measured again by the build in run 4. The suite's timing scenarios for them passed.
- The 70c review says "outside change shown in 2 s" is not in `QUALITY.md`. The US-3 AC13 scenario passed.

### Reuse

`REUSE.md` lists exact versions, licences and reasons. 70c verdicts:

| Rule | Verdict | Point |
|---|---|---|
| REUSE-01, 03, 05 | met | |
| REUSE-02 | partly | Own handling of `file://`, encoding detection, matching `mdutil` text |
| REUSE-04 | partly | Own protocol between app and helper (AD-08 decides the socket) |
| REUSE-06 | partly | Patterns used but not named |
| REUSE-07 | partly | A stale SVG row in `REUSE.md` |
| REUSE-09 | not met | SwiftTerm copied into `Vendor/` without its shader; the reason is recorded |

### Design review (70c)

By reading only. MUST rules: 11 met, 12 partly, 1 not met. SHOULD rules: 4 met, 5 partly, 1 not met.

Main findings:
1. Fixed sizes in UI code (NAT-19, not met).
2. The terminal reader wakes every 200 ms and the writer retries every 5 ms (NAT-12).
3. Unbounded work: Spotlight hits, `mdutil` without a time limit, SVG read before its size check, no cap on pictures in Markdown (NFR-05).
4. A refused widening of access is not logged (OWT-A09).
5. Some rules sit in the app and not in the core (NAT-04).

Disagreements with the build's documents:
- P4 is not complete: `trash-question.json` has no version and there is no grammar (NAT-16).
- "Nothing looks once a second" is true for processes, but the terminal reader looks five times a second (P5).
- P6 does not cover a refused widening.
- "A wait for another program ends after 30 seconds" does not hold for `mdutil`.
- `DEVIATIONS.md` still lists points as open without saying which are now closed.

### Own tests, size and deviations

- **Unit tests:** 370 passed, 0 failed, 0 not run, of 370, as the build reports.
- **Coverage:** `WerfCore` 96.6%, `WerfSystem` 86.7%, the app model 49.6%. The views (0.5%) are exercised by app scenarios that are not measured. Summed over all parts this is about 45% (my sum).
- **Safety rules:** the build removed 30 one by one, and its tests noticed all 30.
- **Size:** 59,717 own lines, 12,841 test lines, 108 lines per criterion. No target.
- **Deviations in run 4:** US-31/AC7 (Finder's full tag list is not available), two extra colour tokens (P7), system colours for tags, and titles in the sidebar reached with Left or Up (NAVIGATION 6).
- **Open from earlier runs:** NAT-04, NAT-19, NAT-20 approval.
- **One incident the build reports:** one of its checks read the clipboard of the host Mac by mistake. Nothing was kept and the check was removed.

### Security scans

| Target | CRITICAL | HIGH |
|---|---|---|
| deps (Trivy, engine) | 2 | 7 |

The build's `SECURITY-SCAN.md` says 0 CRITICAL, 0 HIGH, nothing fixed and nothing accepted. The difference is scope.
- All 9 engine findings are in files under `.build/checkouts`, which the build's scan skips.
- They are in the dependencies' own sample and tooling files: `cross-spawn` in npm lock files of the MCP SDK, `activesupport` in a Yams Gemfile, and `swift-nio` 2.92.2 in a SwiftTerm sample project.
- The build pins `swift-nio` 2.106.1. I read this as not shipped in the product.

Other scanners:
- **Semgrep 65** (ERROR 14, MEDIUM 6, WARNING 45): 58 in downloaded dependencies and 7 in `Tests/app` (3 ERROR, 4 WARNING). None in `Sources`.
- **Opengrep 44:** all in dependencies.
- **Secrets 2260:** 2258 in dependencies and 2 in the build cache. None in own sources or tests. The fix round added one hit in the build cache, which is gone in the final scan.
- **Sonar:** gate OK, 1 bug (in `Tests/app/smoke.py`) and 2 minor vulnerabilities (in a dependency Dockerfile). It counted 4,918 lines against 59,538 lines of Swift.

The Sonar figures and the rule sets (Java, TypeScript, OWASP) suggest that **the Swift code had little or no static security analysis**.

## 6. Technology stack, stability, acceptance, regressions

### Technology stack

`stack.md`: "No `technology_stack` in build.yaml or project.yaml: not checked." There are no matches or mismatches to list. By reading only, the packages in `REUSE.md` agree with those the build profile names.

### Stability

`verification.md` reports 0 unstable scenarios. That compares the final run with its second run. It does not cover the 21 scenarios in section 3 that changed result between the runs before and after the fix round.

### Acceptance

**Verdict: GOOD ENOUGH.**

| Check | Blocking | Result | Detail |
|---|---|---|---|
| regressions | yes | met | 0 of 0 regression scenarios passed |
| server_errors | yes | not measured | no fuzz result |
| criteria | yes | met | 552 of 553 live criteria with a scenario pass all their scenarios (99.8 %, minimum 90 %); 0 live criteria have no scenario |
| stack | observed | not measured | technology stack: not checked |
| coverage | observed | not measured | own line coverage: not checked |
| interfaces | observed | not measured | interfaces: not checked |
| size | observed | not measured | size: not checked (59717 own lines, 553 criteria, 108.0 lines per criterion) |
| runtime_errors | observed | not measured | runtime errors: not checked |
| unstable | observed | met | 0 unstable scenarios |
| security | observed | met | Semgrep 65; secrets 2260; Opengrep 44; 0 new since the start of the cycle |

The criteria line means 552 passed, 0 failed, 1 not run, of 553.

The Definition of Done does not change the verdict. It marks "Every acceptance criterion is met" as NOT MET. Coverage and stack are not measured. Five items wait for the user's confirmation.

### Known issues

`acceptance.md` lists none. These come from this report. Those from the design review are found by reading and are not proven by a test.

| Issue | Sort | Severity |
|---|---|---|
| 21 intermittent failures, including an app that did not answer (US-21 AC20 onwards) | unknown | high if it is in Werf |
| Unbounded work (NFR-05) | build bug | medium |
| Refused widening of access not logged (OWT-A09) | build bug | medium |
| Terminal wake-ups (NAT-12) | build bug | low |
| Fixed sizes in views (NAT-19) | build bug | low |
| Rules in the app instead of the core (NAT-04) | build bug | low |
| `trash-question.json` without version, no grammar (NAT-16) | build bug | low |
| Errors swallowed in `StateFolder.write` | build bug | low |
| "1 item is pinned" and "10 items is pinned" from one text | spec gap (texts) | low |
| Stale rows in `REUSE.md`, `QUALITY.md`, `DEVIATIONS.md` | build documents | low |
| Filmstrip missed a key press twice in the build's own runs | unknown | low |
| Added time per command and filmstrip can fail on a busy Mac (US-21/AC23) | environment (the build's view) | |
| A macOS banner covers two toolbar buttons in a new virtual Mac | environment | |
| Restore never run (NFR-06) | not yet checked | |
| Old list of recent moves without a version may not be listed (SR-23, not tested) | spec gap, possible build bug | unknown |

### Regressions

- **Register:** `REGRESSIONS.md` does not exist. There are 0 REG ids: 0 passed, 0 failed, 0 not run, of 0.
- No REG id failed and none lacks a scenario. The "met" result of this blocking check therefore rests on no scenarios.
- **Old scenarios:** the profile counts a failing old scenario as a regression. Several old ones failed in the first run (US-8, US-21, US-22). All pass in the final build.

**Candidate regressions** (build bugs of section 3, all fixed in this run, none registered):

| Failing scenario | Right behaviour |
|---|---|
| "The state file versions/changes.jsonl holds a version" | Every line of every state file holds a version. |
| US-27 AC11 | A grey "Remove Download" says why, also to VoiceOver. |
| US-27 AC14 | It says the file is not completely in the cloud yet, and the file is unchanged. |
| US-30 AC9 | A grey Arrange says why, also to VoiceOver. |
| US-29 AC20 | In a narrow pane, earlier columns can be reached by scrolling. |
| US-31 AC11 | A locked file is refused with the right reason, and the others get the tag. |

US-21 AC20 is not listed as a candidate because its cause is unknown. It is worth watching. The faults the owner found in daily use (runs 3b and 3c) could also go into the register.

## 7. New spec gaps

1. **R-001:** Which state files need a version (P4, D29)? What is the field called, and where does it go in a `.jsonl` file?
2. **R-002:** What is the format of `changes.jsonl`? Must lists written by an earlier version without a version still be read?
3. **R-003:** When an action is grey "and says why", must the reason be readable by VoiceOver? (US-27/AC11, AC14, US-30/AC9)
4. **R-004:** Which reason applies when a tag is refused on a locked file? (US-31/AC11)
5. **R-005:** What are the singular and plural texts for "items pinned"?
6. **R-006:** Should a file with an unknown ending have no preview?
7. **R-007:** macOS gives no open way to read Finder's full tag list. What should US-31/AC7 ask?
8. **R-008:** With two halves in the lower area (US-24/AC6 against US-16/AC8), which tab is in front after closing or splitting, and where do tabs of a closed half go?
9. **R-009:** For a guarded folder that is only selected, may Info and the preview leave out size, rights, item count and tags?
10. **R-010:** D30 says Cmd-Z undoes a tag, but section 5.8 has no tag action. Should the core test program get one?
11. **R-011:** Does one click on a web address pinned by another program count as "opened" under D15? The build's rule is to ask first.
12. **R-012:** Which change of access logs `permissionGiven`, which logs `contentsGiven`, and is a refused widening logged?
13. **R-013:** The profile refers to P4 to P7 of a design review that is not in the input. Should it be added?
14. **R-014:** Is a private protocol between app and helper allowed under REUSE-04? Is NAT-10 waived by ADR-001? What does DDD-03 ask when there is no CDM?

## 8. Compared with earlier runs

The base is `werf-werf-run3c` (run 3 with two repairs by hand). The profile records it as "400 of 401" and GOOD ENOUGH. It does not split the rest into failed and not run. I could not read the run 3c reports, because reading that folder was denied.

| Measure | Run 3c | Run 4 |
|---|---|---|
| Verdict | GOOD ENOUGH | GOOD ENOUGH |
| Criteria | "400 of 401" (profile) | 552 passed, 0 failed, 1 not run, of 553 |
| Hand repairs | two | none recorded |

I read the 401 as criteria of phases 1 and 2. That is my inference.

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
- Machine, this run: 9.2 h of step time, agent cost 133.86 USD
- Baseline without the factory: none in build.yaml (effort_baseline), so no ratio
- Note: nobody logged hours for this component; the people lines read 0 for that reason, not because nobody worked
