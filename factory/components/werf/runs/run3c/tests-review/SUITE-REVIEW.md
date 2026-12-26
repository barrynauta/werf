# Suite review

## 1. In short

I reviewed about 400 specified scenarios and the 34 run 3 corner scenarios and outlines in `corner_run3.feature` and `corner_run3_ui.feature`. I read the run 3 steps and `COVERAGE.md`. I did not read every step file of the old run 2c scenarios, and I did not run a dry run, because behave is not installed here.

- Findings: 0 blocker, 3 major, 5 minor.
- By kind: over-assertion 2, proof that cannot work 1, fragile 1, traceability 3, gap 1.
- The specified scenarios are identical to the spec features once tag lines are removed (0 diff lines in all 22 files). Wording is not a risk there. Only tags were added.
- `@wip @manual` sits on exactly the E4 and `left_out` criteria, plus US-7/AC15. COVERAGE.md explains US-7/AC15 as a build measure.
- There is no `input/regressions/REGRESSIONS.md` in this run, so check 8 (REG ids) could not be done. That is a gap in the input, not in the suite.
- About 170 scenarios for US-15 to US-22 are `@ui` steps that fail with "not automated yet" until step 60 replaces them. COVERAGE.md says so. Until then these scenarios judge nothing.

## 2. Findings

| Id | Severity | Kind | Scenario | Decision or criterion | What is wrong | What it should check instead |
|---|---|---|---|---|---|---|
| SR-01 | major | over-assertion | `corner_run3.feature`: "data check names a stack file of a newer version and does not write it" | US-22/AC10, ARCH 5.3 reading rules (NAT-16) | The step needs the `data check` output to contain "stack" and one of "newer", "read only", "readonly", "read-only", "read_only". 5.8 fixes no output fields for `data check`, and COVERAGE.md says so. A correct build may name the file by path, for example `config/stack.json`. It may also use a reason code instead of these words. | Keep the "byte for byte unchanged" check. Accept the file name or path as naming the file. Accept a reason code or any of the words for "newer". See Q1. |
| SR-02 | major | proof that cannot work | `corner_run3.feature`: "data check names a permissions file that is half written and does not throw it away" | NAT-16, OWT-A10, ARCH 5.3 | The step looks in `config` for a file with the exact half-written bytes. 5.3 says a broken file is set aside as `<name>.broken-<date>`. A correct build may normalise the content when it sets it aside. The word "permissions" in the report is another output that is not fixed. The scenario does not check the rule that does matter: after the break, the default is "no". | Find the set-aside file by the `.broken-` name pattern, not by its bytes. Check that no allowance survives the break (the default is "no"). Name the report by file, as in SR-01. |
| SR-03 | major | fragile | `corner_run3.feature`: "A Werf that hangs does not hold up <event>" (rows: before a command, after an edit, end of a session) | US-21/AC18, ARCH 5.5 | The limit is 2.5 s for all three rows. The criterion says 2 s, so a build that takes 2.4 s passes. `SessionEnd` has its own limit of 1 s (Claude Code gives all hooks 1.5 s there), and the 2.5 s limit cannot show that rule. The specified US-21/AC18 step uses the same 2.5 s. | Use 2 s plus a small, stated start margin for the first two rows. Give the `SessionEnd` row a limit of 1 s plus the same margin. |
| SR-04 | minor | traceability | `corner_run3.feature`: "Both apps carry the new icon" | D24, US-22/AC8 | It has `@D24` only. COVERAGE.md says the icon file in both bundles covers part of US-22/AC8, which is otherwise manual. | Add `@AC_US-22_AC8`, or say in COVERAGE.md that this is a partial check of AC8. |
| SR-05 | minor | traceability | `corner_run3.feature`: "The tool <tool> is refused while Werf is not running" | US-20/AC13, WRF-R83 | No `@AC_` tag, although it extends AC13 and AC11. | Add `@AC_US-20_AC13`. |
| SR-06 | minor | traceability | `corner_run3.feature`: "The release app holds nothing of the test build of phase 2" | build.yaml finish line, E3, D25 | It checks 3 of the 7 names in the finish line (`realInput`, `signedAs`, `WERF_TEST_FOLDER`). The other four are `test.json`, `do.jsonl`, `seen.jsonl` and `--test-folder`. The step also skips the scenario when it cannot find the names in WerfTest.app either. A skip can look like a pass. | Check all 7 names, or tag the phase 1 scenario that checks the other four. Report the "cannot prove it" case as a failure or a clear warning. |
| SR-07 | minor | over-assertion | `corner_run3.feature`: "The tool <tool> is refused while Werf is not running" (rows open_folder, add_to_stack, show_plan), and "A tool that is not one of the seven…" | ARCH 5.4 | The call arguments are guesses. The `show_plan` step shape (`{"kind":"makeFolder","to":…}`) is not shown in 5.4. A correct build may refuse for a bad request before it answers "not running". The text check does accept `ans.noTool` or `ans.notRunning`. | Also accept the refusal for a bad request, or mark the `show_plan` row as depending on the step format of 4.1. |
| SR-08 | minor | gap | `corner_run3_ui.feature` and `COVERAGE.md` | build.yaml notes (keyboard rules of NAVIGATION 5) | The build asks for one scenario per keyboard rule. The file has 8 keys in a terminal and a few more scenarios, but COVERAGE.md has no table that maps each rule of NAVIGATION 5 to a scenario. I could not confirm full coverage. | Add one row per NAVIGATION 5 rule with the scenario that covers it. |

## 3. Questions for the decisions

- **Q1.** What does `data check` print for a newer file or a broken file? 5.8 fixes no fields, so SR-01 and SR-02 cannot be made exact. Name a field, or a rule such as "the report holds the file path and a reason code".
- **Q2.** Does `WerfLink mcp` answer `tools/list` when the socket is missing? The suite assumes it does, but the architecture only says calls get "Werf is not running". Say whether `tools/list` is answered without Werf.
- **Q3.** Which wins when a call is both outside the seven tools and sent while Werf is not running: `ans.noTool` or `ans.notRunning`? The suite accepts both. ARCH 5.4 also says `notPermittedAction` (line 513), while a later line says `ans.noTool`. Make this one rule.
- **Q4.** Add the REGRESSIONS register to the input, or confirm that this run has none.

## Answers of the test writer (45b)

SR-01: fixed. The step now accepts the file name or path, plus a word or reason code for "newer", "read only" or "unsupported version". The unchanged-bytes check stays. The scenario step text changed with it.
SR-02: fixed. It now looks for a `permissions.json.broken-*` file, or the original kept, instead of matching exact bytes. It also checks that no allowance of the broken file is in force (the default is "no"), and the report is matched by file name.
SR-03: fixed. The hang rows now have their own limit column: 2.5 s (2 s plus a 0.5 s start margin) for the first two rows, 1.5 s (1 s plus the same margin) for the end of a session. The specified US-21/AC18 step stays at 2 s plus the same margin, and I did not change it.
SR-04: fixed. The icon scenario now has `@AC_US-22_AC8`.
SR-05: fixed. The tool-refusal outline now has `@AC_US-20_AC13` and `@AC_US-20_AC11`.
SR-06: fixed. All seven names are searched in Werf.app. A search that cannot find them in WerfTest.app still skips, but the message now starts with "WARNING, not proven". I did not turn that into a failure, because a compiler can hide short strings and that would fail a correct build.
SR-07: fixed. The three tool rows now accept any refusal, for a bad request or because Werf is not running. The "not one of the seven" scenario still checks the text, and accepts `ans.noTool` or `ans.notRunning`.
SR-08: fixed. `COVERAGE.md` now has a table that maps each NAVIGATION 5 keyboard rule to a scenario. Cmd-C, Cmd-V, Cmd-A and Cmd-K are listed as not covered, because no criterion or decision gives them an observable result.

**Dry run:** `behave --dry-run` is clean for `features` and `load/features`, with 0 undefined steps and 561 and 11 scenarios. A first pass showed 4 undefined steps, because my SR-02 edit cut off the end of `run3.py`. I restored them. The specified features still match the input once tag lines are removed.
