# Werf run 2c: final report

## 1. In short

Run 2c built Werf.app and its test build WerfTest.app on top of the run 1 core. All of phase 1 is in scope (US-1 to US-14). The build is about 15,564 own lines of Swift in 67 files, with 7,385 lines of tests.

The suite scored **367 passed, 0 failed, 13 not run, of 380**. Acceptance is **GOOD ENOUGH**. 254 of 255 live criteria have all their scenarios passing. The one exception is US-7/AC15, which is not run because it is a build measure and not a black-box test.

The result is strong but has limits:
- Only 5 of 20 decisions have a scenario, because FD1 to FD14 and E4 show none in the verification.
- The fuzz check was not run, and neither was the runtime error log check.
- Eight criteria need a person.
- Own line coverage and the technology stack were not checked by the engine.
- The 70c design review found two MUST rules not met: NAT-11 (no logging in the app) and NAT-20 (no reference screenshots).

There was one fix round. It fixed the only failure from the first run, US-3/AC16.

## 2. Results

**Scenarios (official, `verification.md`): 367 passed, 0 failed, 13 not run, of 380.** 0 scenarios were unstable.

My own count from the raw reports (`api.json`, `ui.json`, `load.json`) is 387 scenario rows: 367 passed, 0 failed, 20 not run. The 7 extra rows are mostly the app-times load scenarios. I could not reconcile the 13 with the 20. The passed count agrees.

**Per feature** (my count from the raw reports; passed / not run):

| Feature | Passed | Not run |
|---|---|---|
| US-1 | 13 | 0 |
| US-2 | 17 | 0 |
| US-3 | 23 | 1 (AC22, by hand) |
| US-4 | 16 | 0 |
| US-5 | 20 | 0 |
| US-6 | 29 | 0 |
| US-7 | 22 | 1 (AC15) |
| US-8 | 19 | 0 |
| US-9 | 22 | 0 |
| US-10 | 12 | 3 (AC1, AC5, AC6, by hand) |
| US-11 | 14 | 0 |
| US-12 | 16 | 0 |
| US-13 | 20 | 0 |
| US-14 | 11 | 4 (AC4, AC5, AC7, AC9, by hand) |
| Contract of the test program (5.8) | 26 | 0 |
| Corner cases of the planner, queue and Trash | 43 | 0 |
| Own data, clock, offline | 13 | 1 (NAT-16 `@wip`) |
| Run 2: D22 and the built apps | 7 | 0 |
| Run 2b: damaged journal | 3 | 0 |
| App says why on every way of opening a folder | 1 | 0 |
| VoiceOver names | 11 | 3 (manual) |
| Times of run 1 (Q1) | 2 | 0 |
| Times of the app (Q2) | 7 | 7 |

**Per tag kind** (my count; the tags overlap):

| Tag | Passed | Not run |
|---|---|---|
| `@main` (the specified scenarios) | 174 | 9 |
| `@ui` | 145 | 8 |
| `@corner` | 84 | 0 |
| `@manual` | 0 | 11 |
| `@wip` | 0 | 10 |

By suite: api 201 passed; ui 164 passed, 13 not run; load 2 passed, 7 not run.

**Not run, in detail:**
- 8 criteria are left out of the run by the build profile: US-3/AC22, US-10/AC1, AC5, AC6 and US-14/AC4, AC5, AC7, AC9. They need a person or a real service. The owner checks them by hand.
- US-7/AC15 is `@wip`: coverage, mutation score and concurrency are build measures.
- "Unknown fields of a data file are not dropped" (NAT-16) is `@wip`. SR-17 found it cannot fail through the CLI.
- 3 VoiceOver scenarios are manual: "Larger text", "Light and dark mode" and "Nothing is told by colour alone".
- 7 app-time load scenarios did not run: "Launch to usable", "Open a folder of 10,000 items", "The one bar filters 20,000 items", the two "Ghost files in the app" outlines (10 and 2,000 items), and the two WRF-R46 capacity scenarios. The build measured these itself (see section 5).

**Criteria:** 255 live. 255 have a scenario and 254 have all scenarios passing. 8 are out of scope. 0 are retired.

**Decisions:** 20 in the register. 5 have a scenario (E1, E2, Q1, E3, Q2) and all 5 pass. The other 15 show 0 scenarios: FD1 to FD14 and E4. SR-18 of the suite review says several scenarios are tagged `@FD2`, so the tagging may differ from what the verification counts. I have not resolved this.

**Rules tested:** NAT-06, 07, 08, 09, 12, 13, 15, 16, 18 and OWT-A02, 10 in all. All pass. NAT-13 shows 14 scenarios and 11 passed, and NAT-16 shows 8 and 7. The difference is scenarios not run, not failures.

## 3. Failures

**Failed scenarios in the final run: none.**

**First run (fix round, `FIX-ROUND.md`):** one scenario failed, "A protected folder opened by its path in the one bar" (US-3/AC16, `@corner`).
- **Cause:** a build bug. The one bar treated a protected folder as one that does not exist. It did not say that macOS protects it, and it did not show the button to the system setting.
- **Kind of gap:** the decisions and 5.9 already described the behaviour, so I treat it as a build bug and not a spec gap. I did not read the code beyond this.
- **Fix:** the code writer says it is fixed. In the final run the `ui` suite passes it. The `api` suite skips it by design, because it is a `@ui` scenario.
- **Fix round result:** 1 failure fixed, 0 left. `before-fix/` reports are not in the folder, so I cannot compare results scenario by scenario. The final run has 0 failed and 0 unstable, so no scenario that passed before broke.
- **Test problem:** the first error output named the same test folder as an earlier run. The code writer thinks it came from older apps placed before signing was fixed.
- **Caveat:** the writer's own full real-pointer run was not repeated on the fixed build, so the final suite run is the evidence.

**Fuzz findings:** there is no `fuzz-summary.md`. The fuzz step is logged as done in 0 seconds, and acceptance says "no fuzz result" (`server_errors`: not measured). Werf has no HTTP API, so there is no OpenAPI to fuzz. I report this as not applicable and not measured.

**Runtime errors:** there is no `runtime-errors.md`. Acceptance says "no container log read". Nothing is read, so I cannot call anything harmless. Candidates the owner may want to look at, not runtime errors as such:
- NAT-11: the app writes no log at all (70c).
- The Sonar bug (1 bug, reliability rating 4.0) has no detail in my inputs.

## 4. Traceability

From the build's `TRACEABILITY.md` (263 criteria listed, which includes the 8 left out):
- **With a passing scenario:** 254 of 255 live (99.6%).
- **With a scenario at all:** 255 of 255 (100%).
- **With code according to the build:** 263 of 263 name code in the Code column (100%).
- **Criteria with nothing:** none among live criteria.
- **Criteria with code but no test:** 7 in the build's table. The 6 left out by the build profile, as listed in section 2, plus US-2/AC6 (no network use; "Not measured with a monitor"). US-2/AC6 does have a scenario in the suite and it passes. US-7/AC15 has a scenario, but it is `@wip` and not run.

## 5. Quality of the build

**Quality targets** (`QUALITY.md`; `report/load.json` holds the load-suite raw results, in which the app-time scenarios are skipped):

| Target | Asked | Measured | Verdict |
|---|---|---|---|
| Q1: plan with ghost files, 10 items | 300 ms (95%) | 10 to 11 ms (run 1) | met |
| Q1: plan with ghost files, 2,000 items | 2 s | 92 to 131 ms (run 1) | met |
| Q1 load scenarios in the suite | | 2 passed | met |
| Q2: start, 2 folders of 1,000 | 2,000 ms | 95%: 160 ms (2b: 175 ms) | met |
| Q2: open folder 10,000 / 20,000 | 1,000 / 3,000 ms | 37 / 43 ms (2b: 35 / 52 ms) | met |
| Q2: select in 20,000 / 100,000 | 200 ms | 21 / 76 ms (2b: 11 / 65 ms) | met |
| Q2: one bar opens; filter 20,000 | 100 / 200 ms | 15 / 31 ms | met (not re-measured in 2b) |
| Q2: ghost files, 10 / 2,000 items | 300 ms / 2 s | 51 / 93 ms | met |
| Idle CPU | 1% | 0.20% over 40 s | met by the build; 70c disagrees (below) |
| Idle memory | 300 MB | 148 MB | met |
| WRF-R46: queue of 2,000 | nothing dropped | 2,000 of 2,000 | met |
| NFR-03 / NAT-03: concurrency errors | 0 | 0 | met |
| Mutation score (WRF-R57) | 80% | 82% on 114 of 927 faults | met by a small margin; ±7 points |
| Items lost, partial files (WRF-R50) | 0 | 0 | met |
| NFR-13 (idle, integrity, time) | | not fully measured | the "to confirm by user" item in acceptance |

NFR-13 is not fully measured: real sleep was not tested, and the 5-minute idle and one-hour use are for a person.

The app-times load scenarios in the suite did not run. The Q2 numbers come from the build's own measurement scripts, not from the suite. They are indications from one Mac (M5 Max), not guarantees for a slower one.

**Reuse** (`REUSE.md`): one package, swift-argument-parser 1.8.2, used by the test program only. Run 2 adds none. The 70c verdicts on REUSE rules: 7 met, 1 partly, 1 n/a. REUSE-07 is partly met because "Log: os.Logger" is true only for the CLI. REUSE-06 is partly met because no patterns are named. REUSE-04 and REUSE-05 are n/a.

**Main 70c findings** (34 rules read; NAT 4 met, 6 partly, 2 not met; NFR 0 met, 2 partly; OWT 2 met, 4 partly; PRIN 4 met, 1 partly; DDD 0 met, 1 partly):
1. NAT-11 (MUST) **not met**: the app has no unified logging, and no audit log (OWT-A09).
2. NAT-20 (MUST) **not met**: no reference screenshots and no comparison.
3. NAT-10 (MUST) partly: no sandbox and no security-scoped bookmarks. This follows D1 and ADR-001, so it is a waiver, not a defect.
4. NAT-12 partly: a 100 ms `Timer` with no tolerance in the ghost animation (`ListView.swift:243`).
5. NAT-04 partly: about 5,000 lines of `Model/` hold some rule logic.
6. NFR-05 partly: some reads have no cap. NFR-06 partly: no RTO or RPO, restore is left to a person (E4).
7. DDD-03 partly: the glossary is only in the input.

**Disagreements with the build's documents:**
- `REUSE.md` on logging.
- The idle row in `QUALITY.md`: it was measured only on the test build with the screen locked.
- The mutation score is a thin margin.

**Own test coverage:** `WerfCore` line coverage is 97.6% against a target of 80%. The engine did not check it (no `quality.line_coverage_min`). The views and `werfcore-test` are not in the number. `swift test`: 209 tests passed. The build's own app scenarios: 69 of 69 passed in the previous step, and 68 of 68 before that.

**Deviations from the rules:** DEVIATIONS.md lists run 2c (9 items), run 2b (9 items), run 2 (3 build choices and 18 spec silences) and run 1 (18 choices). I found no rule id named in the build's deviations other than the 70c ones above. The main ones against the specs are:
- Own AppKit views instead of `NSTableView` (AD-02).
- D1 (no sandbox).
- Spec gap 15: Back and Forward are named per pane in 5.9, but the toolbar has one of each.
- The unresolved item that "Empty Trash" is refused when no journal fits on a full start disk.

**Scans:**

| Target | CRITICAL | HIGH |
|---|---|---|
| deps (Trivy) | 0 | 0 |

- **Semgrep:** 5 (1 ERROR, 1 MEDIUM, 3 WARNING). All five are the same as in run 2b. Three are in `.build/checkouts/swift-argument-parser` (the Dependabot cooldown and two mutable action tags). The ERROR is in `Tests/app/werf.py` (a test driver, dangerous-subprocess-use-tainted-env-args). One WARNING is in `Tests/app/rest.py`. None is in the shipped Swift.
- **gitleaks:** 8 secrets, 4 of them new. All eight are in `.build/plugins/cache/*-state.json` (DocC and manual plugin state), so they are most likely false positives in build cache files. I did not check the content of the files.
- **Sonar:** the gate is OK, with 1 bug and 0 vulnerabilities.
- **Against the build's own `SECURITY-SCAN.md`:** its Trivy scan found 0 CRITICAL, 0 HIGH and 0 secrets, with nothing to fix. That does not cover Semgrep or gitleaks, which look at `.build`.
- **Entitlements:** none, hardened runtime on. The build did fix three faults found by its own tests in run 1 (0755 state folder, a double close of a lock, and a lost download mark).

## 6. Technology stack, stability, acceptance, regressions

**Technology stack:** `report/stack.md` says there is no `technology_stack` in `build.yaml` or `project.yaml`, so it was not checked. The stack in `RUN.json` (Swift 6.4, SwiftPM, Xcode 27.3, AppKit and SwiftUI) is what the build uses, per its documents. It is observed, not blocking.

**Stability:** 0 unstable scenarios. The suite was run twice (rerun flagged in `verification.json`).

**Acceptance (`acceptance.md`): GOOD ENOUGH.** Made by the factory alone.

| Check | Blocking | Result |
|---|---|---|
| regressions | yes | met (0 of 0) |
| server_errors | yes | not measured (no fuzz result) |
| criteria | yes | met: 254 of 255 (99.6%, minimum 90%) |
| stack | observed | not measured |
| coverage | observed | not measured |
| interfaces | observed | not measured |
| size | observed | not measured (61.0 lines per criterion, no target) |
| runtime_errors | observed | not measured |
| unstable | observed | met (0) |
| security | observed | NOT MET (Semgrep 5, secrets 8, 4 new) |

The Definition of Done shows 2 items not met: "every acceptance criterion met" (254 of 255) and "no critical or high finding left". The second is driven by the Semgrep and gitleaks counts above. Four items are to be confirmed by the user.

**Known issues:**

| Issue | Sort | Severity |
|---|---|---|
| NAT-11: app has no logging | build bug (rule) | medium |
| NAT-20: no reference screenshots | build bug (rule), a spec for the next run | medium |
| NAT-12: timer without tolerance | build bug | low |
| NAT-04: rule logic in app `Model/` | build bug | low |
| Semgrep ERROR in `Tests/app/werf.py`, `rest.py` | test bug | low |
| gitleaks hits in `.build` plugin cache | environment (build cache) | low, to confirm |
| 8 criteria for a person | environment | |
| 7 app-times load scenarios not run | environment | |
| 3 manual VoiceOver and colour scenarios | environment | |
| "Empty Trash" refused with no room for a journal | build limitation (DEVIATIONS 2c.9) | low |
| Suite review SR-01 to SR-18 (all fixed by the test writer) | test bugs | closed |

**Regressions:** `input/regressions/` does not exist and `verification.md` says 0 of 0. 0 passed, 0 failed, 0 not run. No REG id failed and none lacks a scenario. Candidate regression from section 3 for the register:
- **US-3/AC16, "A protected folder opened by its path in the one bar":** typing the path of a folder macOS protects (for example Downloads without Full Disk Access) and pressing Enter. The right behaviour: Werf says that macOS protects the folder, shows the button that opens the system setting, and the pane keeps its current folder. It must not report that the folder does not exist. The scenario is already in the suite.

## 7. New spec gaps

Questions for step 30 as findings R-nnn. They come from the suite review, the build's silences and the 70c review:

1. **R-001 (5.8, `data check`):** which field or word says that a file is of a newer version and only read? The suite no longer asserts a fixed word.
2. **R-002 (5.8, `trash list`):** are sizes per item, per disk or both? The suite accepts per item or totals that add up.
3. **R-003 (5.8, `moves list`):** which fields and which time format? The suite assumes an `id` and ISO 8601 UTC.
4. **R-004 (FD12, 6.2):** with space checked before the start, how does a run outside a session reach a pause on a full disk? This path is not covered (SR-09).
5. **R-005 (5.8, FD11, D22):** what are the allowed values of `notKept`? The suite requires an entry containing "tag".
6. **R-006 (5.8, US-8/AC2):** must a run print at least one `progress` line? The suite now requires one.
7. **R-007 (4.10):** is `gone` the reason for a source that does not exist?
8. **R-008 (E3, 5.9):** how must the test-build names appear in a binary so that a search can prove they are absent? The test writer chose to prove the control by finding them in WerfTest.app.
9. **R-009 (5.9, SC1):** Back and Forward are one in the toolbar but named per pane in 5.9 (DEVIATIONS run 2, item 15).
10. **R-010 (texts.json):** menu titles (File, Edit, View, Go, Window, Help) and the damaged-journal word have no key. The build chose its own words.
11. **R-011 (NAT-10, D1):** the NAT-10 waiver by D1 and ADR-001 should be in the rule data, so a reviewer sees "waived".
12. **R-012 (NAT-11, NAT-20):** do the briefs say "log" means the app as well as the CLI, and is a reference-image folder a build deliverable?
13. **R-013 (E4, NFR-06):** is there a stated RTO and RPO for restore?
14. **R-014 (decisions without scenario):** is FD1 to FD14 and E4 meant to have scenarios or is the tagging `@FD2` and so on different from what the verification counts? Of the 20 decisions, 15 show none.

## 8. Compared with earlier runs

- **Run 1:** GOOD ENOUGH, 104 of 111 scenarios (per `RUN.json`). Run 2c has 367 of 380 passed, but the scope is much larger (the app).
- **Run 2b (baseline in `security.md`):** Semgrep is the same (5), gitleaks went from 2 to 8 (4 new). Run 2b measured start and open-folder times again, and 2c carried those forward.
- **Run 2c itself:** one fix round. The first suite run had 1 failure, and the final run has 0.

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
- Machine, this run: 4.1 h of step time, agent cost 46.28 USD
- Baseline without the factory: none in build.yaml (effort_baseline), so no ratio
- Note: nobody logged hours for this component; the people lines read 0 for that reason, not because nobody worked
