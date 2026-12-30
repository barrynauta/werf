# Werf, build run 6 (werf-werf-run6): final report

## 1. In short

**What was built.** Run 6 is build phase 6 (D33) on top of run 5c. It adds the plugin host, the four plugin kinds, the contained and open sandbox levels, the approval screen, the Plugins tab and the `plugin` commands of `werfcore-test`. It adds four plugins: Rename by Pattern, PDF Merge and Split, Note Facts and qmd Search. No plugin is part of the app bundle.

**How it scored.** The verdict is **GOOD ENOUGH**.

| Measure | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| Scenarios | 1309 | 21 | 44 | 1374 |
| Live criteria | 819 | 21 | 11 | 851 |

**What it means.**
- One failure is a build bug: a notice does not name the program by its real path (US-50/AC18).
- 17 failures come from the test machine. It did not get the `plugins/` folder. So the screen scenarios of US-52 and most of US-53 never ran against the build's own plugins.
- 3 failures are faults in the suite. One of them also needs an owner's decision.
- All scenarios that passed in run 5c still pass.
- 106 screen scenarios failed in the first screen run and passed later without a targeted fix. The cause is not known.
- The design review found two risks that no scenario covers: a live link in a plugin preview, and loss of plugin state after one failed folder read.

**A correction to the counts.** `verification.md` and `acceptance.md` list 19 failures and count 46 scenarios as skipped. Two of those 46 ran and ended in an error: "Items are copied out of a zip, and a clash waits for a choice" and "5,001 items are too many". This report counts them as failed. The criteria count of 819 already excludes their criteria, so the verdict does not change.

## 2. Results

### Per feature

51 features passed in full. They hold 910 passed, 0 failed, 0 not run, including the 4 timing scenarios of `load.json`. The other features are below.

| Feature | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| corner_a11y | 17 | 0 | 3 | 20 |
| corner_data | 15 | 0 | 1 | 16 |
| corner_run4 | 7 | 0 | 1 | 8 |
| corner_run5 | 65 | 1 | 1 | 67 |
| corner_run6 | 114 | 2 | 0 | 116 |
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
| US-44 | 11 | 0 | 3 | 14 |
| US-46 | 18 | 2 | 0 | 20 |
| US-50 | 16 | 1 | 1 | 18 |
| US-51 | 5 | 0 | 5 | 10 |
| US-52 | 0 | 11 | 1 | 12 |
| US-53 | 0 | 4 | 3 | 7 |

Most scenarios that did not run are tagged `manual`. They need a person, a real service, Full Disk Access or the real qmd, or the suite has no way to drive them.

### Per tag kind

| Tag | Passed | Failed | Not run | Total |
|---|---|---|---|---|
| Screen (`ui`) | 851 | 18 | 37 | 906 |
| Not screen | 458 | 3 | 7 | 468 |
| With a criterion tag | 1109 | 21 | 38 | 1168 |
| Without a criterion tag | 200 | 0 | 6 | 206 |
| `main` | 554 | 11 | 34 | 599 |
| `corner` | 275 | 7 | 4 | 286 |
| `negative` | 361 | 2 | 1 | 364 |
| P1 | 601 | 3 | 11 | 615 |
| P2 | 214 | 11 | 23 | 248 |
| P3 | 7 | 4 | 4 | 15 |
| P4 | 5 | 0 | 1 | 6 |
| D33 (phase 6) | 210 | 20 | 10 | 240 |

### Criteria and decisions

| Measure | Passed | Failed | Not run or no scenario | Total |
|---|---|---|---|---|
| Live criteria | 819 | 21 | 11 | 851 |
| Decisions in the verification list | 5 | 0 | 16 | 21 |

The 5 decisions with scenarios are E1, E2, E3, Q1 and Q2. The other 16 have no scenario tagged with their id. D33 is not in that list, although many scenarios carry its tag. 27 criteria are out of scope by the build profile.

## 3. Failures

### Failing scenarios (21)

| Scenarios | Cause | Kind |
|---|---|---|
| US-50 AC18 (main) | The notice says "switch on python3.13". ARCHITECTURE 6.14 asks for the program "by its real path". The build had this text, so it is a **reading gap**, not a spec gap. | Build bug |
| US-46 AC13, AC16; US-52 AC1 to AC11; US-53 AC1, AC4, AC5, AC6 (17) | "no folder plugins/" on the test machine. The engine's `ui_vm.py` copies the tests and the built app, not the repository folder `plugins/`. | Environment |
| Items are copied out of a zip, and a clash waits for a choice (US-37/AC5, AC16) | The suite expects `a 2.txt` after Keep Both. The build writes `a copy.txt`. US-37/AC16 says "as for any copy", and PATTERNS and TEXTS (`name.copy`) give "copy". | Test bug |
| 5,001 items are too many (US-47/AC14) | Most likely the step itself. Its check reads `context.pid`, which its "approved" step never sets. The error has no message, so this comes from reading the step code. The build refuses with `tooManyItems` in its code, and the screen scenario for US-47 AC14 passed. | Test bug |
| A pattern without a number gives a clash that waits (US-52/AC4) | The step runs a plan with no choice and expects a `result` line. The build refuses the whole run with `nameClash` and exit code 1, so there is no such line. WRF-R31 only asks that nothing happens without a choice. Step 45 (SR-23) asked for this extra run, and the test writer added it. 5.8 does not say what `run` prints here. | Test bug, with a spec gap (question 1) |

**About the 17.** The test writer ran these steps once with small stand-in plugins, and all 17 passed. That checks the steps, not the plugins of the build. The core scenarios did run the real plugins through `werfcore-test`, and only the clash case failed. The build log also reports its own app scenarios for the plugins. The suite review did not check the screen scenarios, because they were still placeholders then.

**About the zip scenario.** It also ended in an error in runs 5, 5b and 5c. It was counted as skipped there, so those reports' "failed 0" was not right.

### Fix round

| | Count |
|---|---|
| Failures given to the code writer | 129 |
| Passed after the fix round | 108 |
| Still failing | 21 |
| Passed before and failing after | 0 |

- **2 build bugs were fixed.** An open plugin in `werfcore-test` got `<root>/home` as HOME instead of the user's home (6.14). A plan could make more than 30 folders if they stayed empty (WRF-R107).
- **106 screen scenarios passed without a targeted change.** In the first run they ended with no error text, after 10 or 15 seconds. They form one block from US-45 AC8 to the end of one test machine, and include old stories. The code writer could not reproduce this. They passed in both later runs. The environment is the likely cause, but **it is not shown that the build is free of blame**.
- **Left as they are:** the 17 (environment), the zip name (test bug), the clash without a choice (suite reading), 5,001 items (not reproduced), and US-50 AC18. The code writer marked US-50 AC18 "not reproduced", but it still fails for the reason above.

### Fuzz findings

No fuzzing ran. The product has no HTTP API. There is no `fuzz-summary.md`. Malformed files and command line input are ordinary scenarios.

### Runtime errors

There is no `runtime-errors.md`. No container or runtime log was read. So this report cannot say whether the app logged errors or repeated warnings.

## 4. Traceability

| Share of the 851 live criteria | Result |
|---|---|
| With a passing result on all scenarios | 819 passed, 21 failed, 11 not run, of 851 (96.2 % passed) |
| With a scenario | 851 (100 %) |
| With code, according to `TRACEABILITY.md` | 851 (100 %). This is the build's own claim. |
| With nothing | none |

**Criteria not run (11):** US-7/AC15, US-41/AC9, US-42/AC6, US-44/AC7, US-44/AC12, US-44/AC14, US-50/AC9, US-51/AC10, US-52/AC12, US-53/AC2, US-53/AC3.

- US-7/AC15 is a build measure (coverage and mutation).
- US-44/AC14 and US-51/AC10 mean "the old suite passes". This run of the whole suite shows that for scenarios that passed in run 5c.
- US-52/AC12 is covered by each plugin's own tests, as the build reports.
- The others need a way to drive them or a person.

The build marks US-50/AC9 and US-51/AC6 as tested only in part.

## 5. Quality of the build

### Quality targets

Q1 and Q2 are the measured decisions. The other rows come from ARCHITECTURE section 7. Virtual Mac figures are an indication; the owner's Mac decides.

| Target | Asked (95 % of 20 runs where timed) | Measured | Verdict |
|---|---|---|---|
| Q1: ghost file plan, 10 items | 300 ms | 11.7 ms (`load.json`) | Met |
| Q1: ghost file plan, 2,000 items | 2 s | 51 ms | Met |
| Q2: launch to usable | 2 s | Scenario passed; value not in the report files | Met in the VM |
| Q2: open 10,000 items; switch view | 1 s; 500 ms | Scenarios passed | Met in the VM |
| Q2: first preview, photo and Markdown; arrow held | 500 ms | Scenarios passed | Met in the VM |
| Q2: filter; click to selection at 20,000 items | 200 ms | Scenarios passed | Met in the VM |
| Q2: ghost files in the app, 10 and 2,000 | 300 ms; 2 s | Scenarios passed | Met in the VM |
| Q2: group 20,000; compare 10,000; open a zip of 20,000 | 1 s | Scenarios passed | Met in the VM |
| Q2: delay before a command of Claude | 1 s, never above 2 s | Scenario passed | Met in the VM |
| Q2: 100,000 items; memory while scrolling photos | no crash; below 500 MB | Scenarios passed | Met in the VM |
| Idle, 5 plugins off | below 1 % CPU, 300 MB | 0 %, 134 MB, 60 s, 1 run (build) | Indication only; asks 5 minutes |
| Idle, 5 plugins on | below 1 %, 300 MB; no process, timer or watch | 0 %, 127 MB; none, 60 s (build) | Indication only |
| Click while a plugin hangs | 200 ms | Below 200 ms in 5 tries | Met |
| Leaking plugin ended | within 5 s of its limit | Scenario for US-47 AC9 passed | Met |
| Line coverage of `WerfCore` | 80 % | 96.1 % | Met |
| Mutation score of `WerfCore` | 80 % | 83 % (122 of 147 sampled faults caught, seed 31) | Met, on a sample |
| HIGH or CRITICAL findings | 0 or a reason | See scans below | Met for resolved packages |
| Long use, 7 days (WRF-R29) | 200 ms; below 500 MB | Not measured: needs real use | Open (NFR-13) |
| Restore (WRF-R48) | 10 minutes | Not measured: restore never tested | Open (NFR-06, NFR-13) |
| No network connections, 1 hour (WRF-R53) | 0 | Not measured over an hour: a person | Open |
| Main tasks without a manual (WRF-R55) | all | Not measured: a person | Open |
| Contained level checked by hand | a person tries to get out | Not done in this run, by plan | Open before first real use |

The build's `QUALITY.md` did not repeat the section 7 times in run 6, and 70c says so. The black-box suite did run the Q2 timing scenarios in the virtual Mac, and all passed. Their values are not recorded in the files I read.

### Reuse

The build reuses macOS facilities and six pinned packages. It adds no new package for the plugins themselves. 70c verdicts:

| Rule | Verdict | Note |
|---|---|---|
| REUSE-01, REUSE-05 | met | |
| REUSE-02, -03, -04, -07, -09 | partly | Own rotating log files, the socket protocol and fingerprint hashing are missing from `REUSE.md` |
| REUSE-06 | not met | No pattern is named in the documents |

`REUSE.md` says swift-argument-parser is named in `build.yaml`. It is not.

### Main findings of 70c

70c judged by reading only. It did not build or run anything. Over 34 rules: 13 met, 19 partly, 2 not met.

1. A plugin's Markdown preview can hold a live web link. One click could send file contents out (NAT-18).
2. One failed folder listing can remove every yes and all plugin data (OWT-A10).
3. The yes covers `plugin.json`, the program and the runtime only. Other files of a plugin can change unnoticed (OWT-A08).
4. Plugin on and off is not logged, and "taken back" is logged before it happens (OWT-A09).
5. Large SVG files are read whole before the size check (NFR-05).

**Disagreements with the build's documents:**
- "After any change to a plugin Werf asks again" holds only for the three fingerprinted files.
- "A view takes every colour and size from `Theme`" does not hold for spacing and widths (NAT-19).
- Open items on NAT-04 and NAT-19 dropped out of the run 6 deviations.
- The reference pictures are not compared by any build step, and approval is open (NAT-20).

### Own tests and deviations

- 574 Swift tests passed. Line coverage: `WerfCore` 96.1 %, `WerfSystem` 90.5 %, app model 46.6 %, app views 0.4 %, `WerfLink` and `werfcore-test` 0 % (not measured by this method).
- The build reports that each of 102 safety rules is noticed when taken out.
- Size: 68,249 own lines, 80.2 per criterion. No target.
- **Rules not met:** NAT-10 (no App Sandbox, an approved choice, ADR-001) and REUSE-06.
- **Rules partly met:** DDD-03; OWT-A08, A09, A10; REUSE-02, 03, 04, 07, 09; NFR-05, 06, 13; NAT-01, 04, 12, 16, 18, 19, 20.
- **Deviations from the specs in run 6:** the qmd write folder, command and locations are guesses with no page named (S33). US-50/AC9, US-51/AC6 and US-51/AC10 are not fully tested by the build.

### Scans

| Scan | Result | Where the findings are |
|---|---|---|
| Trivy, independent | 2 CRITICAL, 7 HIGH | All in lock files under `.build/checkouts` |
| Semgrep | 69 (ERROR 14) | 11 of the ERRORs in `.build`, 3 in test scripts |
| Gitleaks | 2260 | All in `.build` |
| Opengrep | 44 | All in `.build` |
| SonarQube | gate OK; 2 bugs, 2 vulnerabilities | Test scripts and a Dockerfile of a package |

The Trivy findings by target:

| Lock file of | CRITICAL | HIGH | Package |
|---|---|---|---|
| swift-sdk (two JavaScript test tools) | 2 | 4 | cross-spawn |
| SwiftTerm (an iOS example project) | 0 | 2 | swift-nio |
| Yams (a Ruby file) | 0 | 1 | activesupport |

`SECURITY-SCAN.md` reports 0 findings and nothing to fix or accept. Its scan skips `.build`, and Werf's own `Package.resolved` has no findings in either scan. Judged by their paths, these lock files belong to tooling of the packages and are not part of the app. The build's document neither lists nor accepts them.

SonarQube counted 7,248 lines, far fewer than the own code. It says little about the Swift code. The one "new" finding of the fix round is a gitleaks hit in a build cache file.

## 6. Technology stack, stability, acceptance, regressions

### Technology stack

**Not checked.** `stack.md` says there is no `technology_stack` in `build.yaml` or `project.yaml`. So there is no match and no mismatch. The check is observed only.

### Stability

No unstable scenario. The second run gave the same result for every scenario, including the 21 failures. The 106 scenarios that changed between the first screen run and the later runs are not counted as unstable, because a fix round lay between them. Treat them as a point to watch.

### Acceptance

**Verdict: GOOD ENOUGH** (made by the factory alone).

| Check | Blocking | Result | Detail |
|---|---|---|---|
| regressions | yes | met | 0 of 0 regression scenarios passed |
| server_errors | yes | not measured | no fuzz result |
| criteria | yes | met | 819 of 851 live criteria with a scenario pass all their scenarios (96.2 %, minimum 90 %); 0 live criteria have no scenario |
| stack | observed | not measured | no technology_stack in project.yaml |
| coverage | observed | not measured | no quality.line_coverage_min |
| interfaces | observed | not measured | nothing to check against |
| size | observed | not measured | no target |
| runtime_errors | observed | not measured | no container log read |
| unstable | observed | met | 0 unstable scenarios |
| security | observed | met | Semgrep 69 (ERROR 14, MEDIUM 6, WARNING 49); secrets 2260; Opengrep 44 (observed); 0 new since the start of the cycle |

In the Definition of Done, "every acceptance criterion is met" is **not met**. Several items wait for the user to confirm.

### Known issues

| Issue | Kind | Severity | Who acts |
|---|---|---|---|
| US-50 AC18: program not named by its real path | Build bug | Minor. The user may not know which program to switch on | Next build |
| 17 screen scenarios without `plugins/` | Environment | | Engine: copy `plugins/` or pass `PLUGIN_REPO`, then rerun |
| Zip Keep Both name | Test bug | | Suite |
| 5,001 items step | Test bug | | Suite |
| Clash without a choice | Test bug and spec gap | | Suite, owner (question 1) |
| Verification counts errors as skipped | Environment (engine) | | Engine: fix `verify.py` |
| Live link in a plugin preview (70c, no scenario) | Build bug, found by reading | Major | Next build and owner (question 7) |
| State erased after a failed folder read (70c, no scenario) | Build bug, found by reading | Major | Next build |
| Plugin switches not logged, early "done" line (70c) | Build bug, found by reading | Minor | Next build |
| SVG read before the size check (70c) | Build bug, found by reading | Minor | Next build |
| Named pipe shows late on macOS 27.3.1 (build) | Environment (macOS) | | Recorded in `DEVIATIONS.md` |

### Regressions

The register holds no regression. Passed 0, failed 0, not run 0, of 0. No REG id failed and none lacks a scenario.

**Candidate regressions** (not yet in the register):

| Candidate | Failing or guarding scenario | Right behaviour |
|---|---|---|
| Protected folder notice | US-50 AC18 (main), fails now | The notice names the runtime program, or else the program, by its real path (6.14) |

The bugs below were fixed in this run. The owners may want them in the register too.
- "An open plugin gets the user's home as HOME": HOME is the user's home.
- "A plan that makes 31 folders is refused": the plan is refused, also when folders stay empty.
- US-44/AC13: a file shown with `cat` must not put text at the prompt. Run 5c counted it as met, and the build found that it was not.

## 7. New spec gaps

As far as the inputs I read show, steps 20 to 30 did not raise these.

1. What does `werfcore-test run` do and print for a plan with a clash and no choice (5.8, WRF-R31)? A refusal with `nameClash` and no `result` line, or a result?
2. What are the name and argument of a plugin's install step? Does it get the plugins folder or the state folder (5.10)?
3. Which folder does the real qmd write in, which command line does Werf give it, and what output is expected (S33, US-53/AC2, AC3)?
4. Which folders count toward "30 folders" in a plugin plan (5.10, WRF-R107)? Empty new folders, source folders, or both?
5. US-50/AC16 says a contained plugin cannot learn whether a path exists. On macOS it can. Should the criterion and 6.10 change?
6. What must the yes cover? Should helper files in a plugin folder be fingerprinted, or should the approval screen say which files are checked (US-46)?
7. What may a link in plugin content do (6.8, 6.14)?
8. Which reason wins when a plugin is broken in two ways, such as `sameId` and `badManifest` (US-46/AC15)?
9. What are the fields of `plugin list`, the form of `request.json`, and the way to run a `files` plan after `plugin call` (5.8)?
10. Which time and zone does a front matter date without a time get (US-52/AC9)?
11. In a narrow pane, which columns give way first when plugins add columns?
12. What shows when a preview plugin answers `cannot`, and which texts apply to the plugin failure reasons that TEXTS does not have?
13. Is an answer with no steps or no files a fault? Is an item that vanished between call and answer a fault?
14. How can a test send a chosen copy order (US-44/AC7) or give Werf Full Disk Access (US-44/AC12, US-50/AC9)?
15. US-38 says "a number, as with Keep Both", but Keep Both gives "copy" (PATTERNS, US-37/AC16). Which is meant?

## 8. Compared with earlier runs

The earlier counts are corrected for errors that were counted as skipped.

| Run | Scenarios passed | Failed | Not run | Total | Criteria passing | Verdict |
|---|---|---|---|---|---|---|
| 5 | 1070 | 1 | 31 | 1102 | 705 (of 710 live) | GOOD ENOUGH |
| 5c (base) | 1070 | 1 | 31 | 1102 | 705 (of 710 live) | GOOD ENOUGH |
| **6** | **1309** | **21** | **44** | **1374** | **819 (of 851 live)** | **GOOD ENOUGH** |

- Run 6 adds 272 scenarios and 141 live criteria.
- No scenario that passed in run 5c fails or is skipped now.
- The share of criteria passing fell from 99.3 % to 96.2 %. Most of the drop is US-52 and US-53, which failed for the environment reason above.
- Unstable scenarios: 0 in all three.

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
- Machine, this run: 13.7 h of step time, agent cost 112.39 USD
- Baseline without the factory: none in build.yaml (effort_baseline), so no ratio
- Note: nobody logged hours for this component; the people lines read 0 for that reason, not because nobody worked
