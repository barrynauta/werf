# Werf run 1: final report (core of phase 1, no app)

## 1. In short

**Built:** `WerfCore`, `WerfSystem` and the `werfcore-test` command line program. They cover planning, name clashes, the queue, the journal, recovery, undo, the Trash, recent moves, new items, rename and duplicate. A real file store and an in-memory store both pass the contract suite. The app is not in scope (run 2).

**Score:** 187 scenarios passed, 1 failed, 155 not run, of 343.
- Of the 111 live criteria, 104 pass all their scenarios (94 %). All 111 have a scenario.
- The one failure is most likely a test bug.
- Of the 155 not run, 154 are `@wip` (app or stories outside run 1) and 1 ended in an error in the first run after the fix round (US-7 AC3). That scenario passed in the second run.

**Verdict:** `acceptance.md` says GOOD ENOUGH. Three observed checks are not met or not measured. The security check is NOT MET: gitleaks found 2 secrets, in `.build` cache files. The stack and own-coverage checks are not measured, because the project sets no target for them. The fuzz and runtime-error checks are not measured, because the run has no HTTP API and no container log.

**What it means:** the build looks sound for the core. The numbers mostly say what the suite could observe. Two things limit them:
- Some criteria cannot be tested through `werfcore-test`.
- The decision rows in the verification table look wrong (see section 2).

## 2. Results

Source: `verification.md`, `tests/work/reports/*/api.json`. The verification counts 343 scenarios: 341 API and 2 load rows.

**Total: 187 passed, 1 failed, 155 not run, of 343.**

The "not run" count is 154 `@wip` skips plus 1 error. The error is US-7 AC3 (main) in the report that the verification used. The `rerun` report has it passed (186 passed, 1 failed, 154 skipped, of 341).

**Per feature (API, final report):**

| Feature | Passed | Failed | Not run |
|---|---|---|---|
| Contract of the test program (5.8) | 25 | 1 | 0 |
| Werf's own data, clock, offline | 14 | 0 | 0 |
| Corner cases (planner, queue, Trash) | 42 | 0 | 0 |
| US-1 | 8 | 0 | 5 |
| US-6 | 25 | 0 | 4 |
| US-7 | 20 | 0 | 2 |
| US-8 | 7 | 0 | 12 |
| US-9 | 19 | 0 | 1 |
| US-10 | 5 | 0 | 10 |
| US-11 | 13 | 0 | 1 |
| US-13 | 8 | 0 | 12 |
| US-2, 3, 4, 5, 12, 14 (out of scope) | 0 | 0 | 107 |

These are the `rerun` numbers. US-7 shows 20 passed and 2 not run there. In the report used for the verdict, US-7 AC3 is the error. Add 2 load rows (both passed) for the total of 343.

**Per tag kind (rerun, scenarios):**

| Tag kind | Passed | Failed | Not run |
|---|---|---|---|
| `@main` | 71 | 0 | 112 |
| `@corner` | 34 | 0 | 42 |
| `@negative` | 47 | 0 | 0 |
| `@ui` | 0 | 0 | 41 |
| `@wip` | 0 | 0 | 154 |
| Decision tags (FD, E, Q) | 83 | 1 | 0 |

**Criteria:** 111 live. 104 have all scenarios passing. 7 do not:
- US-7/AC3: error in the first run, passed in the rerun.
- US-7/AC14 (needs a real Mac sleep).
- US-7/AC15 (coverage and mutation are build measures, not black box).
- US-8/AC7 and US-8/AC13 (no command for "finish and then quit").
- US-8/AC11 (the program does one item at a time).
- US-11/AC8 (`trash empty --confirm` is one step).

All 7 are `@wip` except AC3. 148 criteria are out of scope. 0 are retired.

**Decisions:** the verification says 3 of 15 have a scenario (E1, E2, Q1) and 2 of 15 pass all of theirs. This does not match the suite. `COVERAGE.md` lists scenarios for FD1 to FD12, and 84 scenarios carry decision tags. The failed scenario is tagged `@FD3`, yet the verification shows FD3 with 0 scenarios. I treat the decision table as a tooling mismatch in `verify.py`, not as a gap in the suite. Do not read "3 of 15" as the true coverage. By the suite's own tags, FD1 to FD12, E1, E2 and Q1 all have scenarios. FD3 has the one failure. E1 shows 1 of 2 passed in the verification, which is the AC3 error.

**Rules tested:** NAT-06 (7 of 8 passed; the other is the AC3 error), NAT-07, 08, 09, 12, 15, 16 and 18 (all passed).

## 3. Failures

**Failed scenario: "Recovery with nothing to do changes nothing" (`corner_cli.feature:113`, `@FD3`).**
- The error is `files changed: ['left', 'left/a.txt']`.
- Cause: test bug (likely). The scenario creates `left/a.txt` in a Given step. The step "no file has changed" then compares against a snapshot that was most likely taken before that Given. The error names exactly the set-up folder and file.
- The code writer ran `recover` on a fresh root and found the file and folder unchanged. Only `state/` was added, which ARCHITECTURE 5.8 names as Werf's own folder.
- I have not re-run this. The reading is from the step code, the error text and the code writer's answer.
- The fix round left it as "not a build bug". Step 45 did not flag it.

**Fixed in the fix round: US-8 AC2 (main).**
- The build never printed the `paused` state line when a pause followed a hold at `pauseAt`.
- Cause: build bug. It is fixed and passes in the rerun.

**Fix round summary:**
- 2 failures went in. 1 was fixed (US-8 AC2) and 1 was left (the test bug above).
- Did a fix break a scenario that passed before? In the first run after the fix, US-7 AC3 (main) ended in an error with no message. It had passed before the fix and passed again in the rerun.
- That looks like an environment flake. The build log records that `hdiutil` fails when many disk images are mounted at once, and the AC3 sweep mounts disk images.
- I have not proven it. Treat AC3 as "passed on rerun, not stable evidence". The verification found 0 unstable scenarios because it compares pass and fail, and an error is neither.

**Step 45 (suite review).** It raised 25 findings (8 blockers, 7 major, 10 minor) and 8 questions for the decisions. The test writer fixed all 25 (SR-01 to SR-25).

Questions the review raised, which stay open as spec gaps (see section 7):
- Output field names.
- When a `progress` line must be printed.
- The `notKept` values.
- Missing choice: refused (1) or wrong use (2).
- A choice that is not offered.
- Put back onto a taken place.
- How to test "Empty" deletes only the counted items.

**Fuzz:** none. `RUNLOG.md` says "skipped (no HTTP API to fuzz; malformed files and CLI input are scenarios of step 40)". There is no `fuzz-summary.md`. The `server_errors` check is "not measured".

**Runtime errors:** none read. There is no `runtime-errors.md` and no container log. The check is "not measured". Nothing was read for runtime warnings, so I give no verdict on them.

**Reading gaps:** none found. The failures come from a suite bug and from a missing output line. The missing line was a build bug against US-8/AC2 and 5.8, not a published contract the build skipped.

## 4. Traceability

From `TRACEABILITY.md` and `verification.md`:
- Live criteria with a passing scenario: 104 of 111 (94 %). Counting the AC3 rerun pass, 105 of 111.
- Live criteria with a scenario at all: 111 of 111 (100 %).
- Live criteria with code: 111 of 111 (100 %). The document lists code and own tests for each of the 111 criteria and all 15 decisions.
- Criteria with nothing: none. The 7 criteria that do not fully pass have scenarios, but they are `@wip` or the AC3 error. Several have code and own tests (for example US-7/AC3 and AC15).

Some code notes say "of the app". Those parts of the criteria need the window in run 2.

## 5. Quality of the build

| Target | Asked | Measured | Verdict |
|---|---|---|---|
| Q1: plan with ghost files, 10 items | 300 ms, 95 % of 20 runs | 10 to 11 ms (build); `load.json` 2 of 2 rows passed | met |
| Q1: plan with ghost files, 2,000 items | 2 s, 95 % of 20 runs | 92 to 131 ms (build) | met |
| WRF-R46: queue of 2,000 operations | nothing dropped | 2,000 of 2,000 | met |
| WRF-R57: line coverage of `WerfCore` | 80 % | 98.3 % (build's own report) | met (not measured by the engine: no `line_coverage_min` set) |
| WRF-R57: mutation score | 80 % | 81 %, a sample of 107 of 563 faults | met by a small margin; the true score may be about 7 points either side |
| NAT-03: concurrency errors | 0 | 0, no build warnings | met |
| WRF-R50: lost items, partial files | 0, 0 | 0, 0 | met (stop-point and KILL tests) |
| HIGH or CRITICAL findings | 0 or a reason | 0 (Trivy) | met |
| NFR-13 table | present | present | met, others "not applicable in run 1" |

Not measured in run 1 (they need the app): launch time, memory and CPU when idle, and VoiceOver. A restore test and a network disk are for a person. No real sleep was tested. No power cut was tried.

**Reuse (`REUSE.md`, 70c).**
- One package: `swift-argument-parser` 1.8.2, pinned exactly. It is used by the test program only.
- `WerfCore` and `WerfSystem` use platform calls: `clonefile`, `renamex_np`, `NSFileCoordinator`, `flock` and `Codable`.
- 70c verdicts:
  - REUSE-01 and REUSE-02: not listed in the part I read; REUSE-02 is met.
  - REUSE-03: partly. The queue is built in-component, which is acceptable.
  - REUSE-04: partly. The CLI uses its own JSON refusal envelope, not RFC 9457 (`DEVIATIONS.md` 1), and it is not HTTP.
  - REUSE-05: not met. There is no catalogue to compare with, and `REUSE.md` does not say so.
  - REUSE-06: partly. The patterns are used but `ARCHITECTURE.md` names almost none.
  - REUSE-07 and REUSE-09: met.

**Main 70c findings (34 rules: MUST 11 met, 5 partly, 3 not met, 5 n/a; SHOULD 5 met, 3 partly, 1 not met, 1 n/a):**
- DDD-03 not met: no glossary shipped.
- NFR-06 not met: no availability target, RTO, RPO or backup statement.
- NFR-05 partly: `OperationQueue.undoStack` grows without limit, and journals and moves are read whole.
- NAT-10 not met: no sandbox entitlements or bookmarks. ADR-001 puts the app outside the sandbox, but there is no recorded waiver.
- NAT-12 partly: the CLI session polls with 2 to 5 ms sleeps. `QUALITY.md` says idle cost is "not applicable", and 70c disagrees mildly.
- NAT-16 partly: the file format has tables and an example, not a grammar.
- PRIN-01 and PRIN-02 partly: `Rehearsal` mirrors the whole disk for a test option, and `DataFiles.Kind` lists 9 kinds although only one is read.
- OWT-A09 partly: only refusals are logged.
- The `QUALITY.md` security claim (paths cannot leave the root) is "plausible, not verified" by 70c.

**Own tests and coverage:** 123 Swift tests, all pass (after the fix round). `WerfCore` coverage is 98.3 %. `werfcore-test` is at 0 % in that number, because it runs as its own process. Mutation score 81 % (sample), not re-run after the fix round. Size: 4,252 own lines in 20 files, 2,182 test lines in 9 files, 38.3 lines per criterion (reported only).

**Deviations (`DEVIATIONS.md`):** 4 items "not built though the specs name it" (the real Trash under FD4; events, batches and versions, which belong to parts left out; `setTags`; the hidden or Library mark in 6.10). There are 18 choices where the specs were silent. They are spec gaps, and the ones that matter most for run 2 are 3 (`detail` field), 4 (`driveGone`), 6 (merge pairs) and 15 (exFAT `._` files). The document gives no rule ids for them, apart from the design review's REUSE-04 and PRIN-02 mentions.

**Scans:**

| Target | CRITICAL | HIGH | Notes |
|---|---|---|---|
| Trivy (deps) | 0 | 0 | independent scan, `scan-summary.md` |
| Semgrep | 0 | 0 | 3 findings (MEDIUM 1, WARNING 2), unchanged since before the fix round |
| gitleaks | n/a | n/a | 2 secrets, both `generic-api-key` in `.build/plugins/cache/*-state.json`, new since before the fix round |
| Sonar | n/a | n/a | gate OK |

The build's `SECURITY-SCAN.md` says Trivy 0 CRITICAL, 0 HIGH, 0 secrets, so nothing needed fixing. Its three own fixes were: the state folder was 0755 and is now 0700; a lock was closed twice; the download mark was lost on copy. The 2 gitleaks hits are in build cache files, not source. I cannot say they are false positives without reading them. The build's own scan skipped `.build`, so it did not see them.

## 6. Technology stack, stability, acceptance, regressions

**Technology stack:** `stack.md` says "No `technology_stack` in build.yaml or project.yaml: not checked". No mismatch can be named. In `acceptance.md` this check is observed, not blocking.

**Stability:** 0 unstable scenarios by `verification.md`. One scenario to watch is US-7 AC3 (main). It ended in an error in the first post-fix run and passed in the rerun. The likely cause is the environment or the test sweep (it mounts disk images), not a build bug. Unproven.

**Acceptance: GOOD ENOUGH.**

| Check | Blocking | Result |
|---|---|---|
| regressions | yes | met (0 of 0) |
| server_errors | yes | not measured (no fuzz result) |
| criteria | yes | met (104 of 111, 93.7 %, minimum 90 %) |
| stack | observed | not measured |
| coverage | observed | not measured |
| interfaces | observed | not measured |
| size | observed | not measured |
| runtime_errors | observed | not measured |
| unstable | observed | met (0) |
| security | observed | NOT MET (Semgrep 3, secrets 2, 2 new) |

Definition of Done: "every acceptance criterion met" is NOT MET (104 of 111). "No critical or high finding is left" is shown as NOT MET by the engine, because of the Semgrep and gitleaks counts. Trivy shows 0 HIGH and CRITICAL. Coverage and stack are not measured. Four items are "to confirm by the user".

**Known issues, sorted:**
- Recovery with nothing to do changes nothing: test bug (the "before" snapshot is taken too early). No build severity.
- US-7 AC3 error in the first run: environment, likely (hdiutil load). Unconfirmed.
- 2 gitleaks hits in `.build` cache: environment. Not shipped code.
- 3 Semgrep findings (MEDIUM 1, WARNING 2): not read in detail. Unsorted.
- NFR-05 unbounded undo stack and whole-file reads: build bug, low severity (the CLI is a test program and run 1 has no app). The build does not claim it.
- DDD-03, NFR-06, NAT-10 not met: build or spec gap. The rule has no waiver for a core without an app (spec gap, see section 7).

**Regressions:** 0 regression scenarios in the register, so 0 passed, 0 failed, 0 not run. No REG id failed. No REG id lacks a scenario. `tests/input/regressions/REGRESSIONS.md` does not exist.

**Build bugs found in this run, not yet in the register (candidate regressions):**
1. US-8/AC2: while a run is held at `pauseAt`, a pause must print the `paused` state line, also when a resume follows right behind it. Failing scenario: US-8 AC2 (main), now fixed.
2. The nine faults listed in `BUILD-LOG.md` (the log says own tests found them, all fixed). Candidates with a clear right behaviour:
   - Undo of a merge by move must put the removed folder back.
   - A duplicate must not be named "a copy copy".
   - "Replace all" on folders without a Trash must work inside a merge.
   - exFAT `._` files must not be listed as items.
   - The state folder must be 0700.
   - A failed lock must not close its file twice.
   - A copy must keep the download mark whole.
   - Undo of a move with replace between two disks must not stop halfway.

   The black-box suite did not find these. They have own Swift tests but no scenario in the register.

## 7. New spec gaps

These come from the suite review (step 45), `DEVIATIONS.md` and the failures. They go back to step 30 as `R-nnn`.

1. **R-001** Which output fields may a test rely on for `moves list`, `trash list`, `data check`, state lines and a refused plan? FD1 says a test needs nothing outside 5.8, but 5.8 names none.
2. **R-002** When must a `progress` line be printed (each pause, each item, or by time)? Today US-8/AC2 cannot require one.
3. **R-003** How is "why `replace` is not offered" carried in the output, and what exit code and reason does a forced, not offered choice give (US-6 AC28, AC29, US-7 AC17)?
4. **R-004** Are the `notKept` values exactly `tags`, `rights`, `links` and `attributes`?
5. **R-005** Is `run` with a missing choice "refused" (exit 1) or "wrong use" (exit 2)?
6. **R-006** Is the hidden second pane expressed as `copy` or `move` with `targetShown: false`, while `drop` with `targetShown: false` runs at once (US-1 AC2, US-6 AC14)?
7. **R-007** Put back onto a taken place: does the plan offer a clash choice, or list the item as `undoImpossible`?
8. **R-008** How can a test show that "Empty" deletes only the counted items (US-11/AC8)? `trash empty --confirm` is one step.
9. **R-009** What does `quit` do while a run goes on (US-8/AC7, AC13)? Is there a command for "finish and then quit"?
10. **R-010** US-8/AC11 asks for two lanes, but 5.8 says the test program does one item at a time. Which one holds for run 1?
11. **R-011** The error codes of 4.10 have no code for "outside the root" and no code for a disk pulled out during a run (`DEVIATIONS.md` 2 to 4). Confirm `noAccess` with `outsideRoot`, `failed`, `gone`, `driveGone`, and the extra `detail` field.
12. **R-012** The refusal line, state `skipped` with reason `nameClash`, the exit codes, and the other 18 silent choices in `DEVIATIONS.md` need a yes or a correction before run 2. Items 3, 4, 6 and 15 matter most.
13. **R-013** For a core without an app, which rules are waived: NAT-10 (sandbox), NFR-06 (backup and restore targets) and DDD-03 (glossary shipped with the build)? Say so in the build profile so reviewers do not guess. Also say who owns the glossary and the term mapping.
14. **R-014** Bounds: what maximum applies to queue length, undo history and journal size (NFR-05)?
15. **R-015** Is a catalogue of reuse options available as an input (REUSE-05), or should `REUSE.md` record "catalogue checked: none"?
16. **R-016** Can settings be tested? No command in 5.8 writes `settings.json`, so "unknown fields kept" cannot be checked through the CLI.

## 8. Compared with earlier runs

`RUN.json` names no earlier run for this project (this is run 1). The Off-boarding run quoted in the brief is a different project. I make no comparison.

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
- Machine, this run: 1.5 h of step time, agent cost 37.01 USD
- Baseline without the factory: none in build.yaml (effort_baseline), so no ratio
- Note: nobody logged hours for this component; the people lines read 0 for that reason, not because nobody worked
