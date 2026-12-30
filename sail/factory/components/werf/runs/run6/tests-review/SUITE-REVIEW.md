# Suite review

## In short

**What I reviewed**
- **Run 6 scenarios:** 252 in total.
  - 146 specified scenarios (US-44 to US-53): step text and source tags match the specs.
  - 106 cases in `corner_run6.feature`, outlines expanded.
- **Step code:** I read the API steps, `lib/plugins.py` and the made-up plugin. A dry run of the API selection showed no undefined or ambiguous step.
- **Screen scenarios:** the new `@ui` scenarios are still placeholders, so their checks cannot be reviewed yet.
- **Older scenarios:** they are unchanged from run 5c, and I did not re-read them.
- **Regressions:** `input/regressions/` does not exist, so there is nothing to check.

**Findings**

| Severity | Count |
|---|---|
| Blocker | 7 |
| Major | 11 |
| Minor | 6 |

| Kind | Count |
|---|---|
| Over-assertion | 6 |
| Under-assertion | 8 |
| Proof that cannot work or is incomplete | 8 |
| Traceability | 1 |
| Gaps | 1 |
| Misreading, regression | 0 |

## Findings

Line numbers are in `corner_run6.feature` unless another file is named.

| Id | Severity | Kind | Scenario | Decision or criterion | What is wrong | What it should check instead |
|---|---|---|---|---|---|---|
| SR-01 | Blocker | Over-assertion | :378 A pattern with a slash is refused | US-52/AC5, `own.rename.slash` | The step searches raw output for `a name cannot hold / or :`. Swift's JSON encoders write `/` as `\/` by default. A correct build then fails. | Parse the JSON lines and search the decoded values. |
| SR-02 | Blocker | Over-assertion | :407 Note Facts, column Date | US-52/AC9, 5.3 time | The value must begin with `2026-03-05`. A date is a UTC time, and no spec says which time or zone a date-only front matter gets. Local midnight in Belgium gives `2026-03-04T23:00:00Z`. | Parse the value and accept any instant within 14 hours of 2026-03-05T00:00Z. |
| SR-03 | Blocker | Over-assertion | `US-46.feature`:108, AC15 | US-46/AC15, 5.10 `id` | It demands the reason `sameId`. The second folder `beta` with id `alpha` also breaks "id is the folder name". A correct build may report `badManifest`. | Accept `sameId` or `badManifest`: one broken with a reason, one working. See question 2. |
| SR-04 | Blocker | Proof cannot work | :246 rows `config/`, `state/plugins/`, `~/.claude`; `US-48.feature`:66, AC9 | 5.10 `plan` checks, 6.10, US-48/AC9 | All these targets already lie outside the allowed folders (Q43). A build with no rule for Werf's folders or `~/.claude` passes. | Send `otherFolder: "config"` (and `"state"`), then move into it. Only the rule under test can refuse that. |
| SR-05 | Blocker | Proof cannot work | :246 row `work/way-out/a.txt` | 5.10 "Links are resolved first" | `work/way-out` is not directly an allowed folder, even by name. A build that never resolves links passes. | Make `otherFolder` a link inside the root that leads to `config`, and move into the link. |
| SR-06 | Blocker | Under-assertion | `US-46.feature`:129, AC18; :117 | 5.10 Fingerprint, US-46/AC18 | One case changes runtime bytes and version together, the other only the version. A build that never compares the runtime program's bytes passes both. | Add a case that changes only the bytes and keeps the version. Expect `pluginChanged`. |
| SR-07 | Blocker | Proof cannot work | :30 rows "home folder as runtime folder", "program outside the folder" | 5.10 `runtime`, `program` | `~/x` and `../escape.py` do not exist. A build without either rule still reports `noProgram`. | Create `escape.py`. For the runtime rule use a program that exists, such as a runtime folder that holds Werf's folders. Cover the home case with an existing file. |
| SR-08 | Major | Over-assertion | :30 row "an id that is not the folder name" | 5.8 `plugin list` | The entry is looked up under the folder name `broken`. A build may list it under the manifest id `other-name`. | Accept either name, or assert that the only listed plugin is broken. |
| SR-09 | Major | Over-assertion | :234 row `move work/a.txt other/a.txt` | 5.10, WRF-R107 | The request sends `otherFolder` while the action has `target: false`. 5.10 sends it only when `target` is true, so a build may drop it and refuse the plan. | Use an action with `target: true` for the plan checks. |
| SR-10 | Major | Under-assertion | :355 Rename numbers the files in their order | US-52/AC2 | It compares the list of target names only. Numbering c, b, a passes. It also fixes a step order that no spec gives. | Assert the map a to Trip 1, b to Trip 2, c to Trip 3. After the run, check each file's content. |
| SR-11 | Major | Proof cannot work | `US-48.feature`:101, AC14, case "outside" | US-48/AC14 | `file: "../x.txt"` points at a file that does not exist. The refusal can come from "missing" alone. | Point at an existing file, for example `../../plugins/<id>/main.py`. Check that it is not moved. |
| SR-12 | Major | Under-assertion | :315, :321, :327; `US-48.feature`:108 | WRF-R108, US-48/AC12, AC13, AC15 | Only `.txt` files are looked for. A build that leaves empty call folders passes, although "the fresh folder is gone". | Assert that `fresh_left` is empty. In :321 and :327 assert first that it existed while the plan was open. |
| SR-13 | Major | Under-assertion | :309 No Trash | US-48/AC10, WRF-R107 | "a.txt" in the output is enough, and any result line holds it. A step reported `done` passes, and so does a `run` that rejects plugin plans. | Require a result in which the step is skipped or failed with `noTrash`. |
| SR-14 | Major | Proof cannot work | `US-50.feature`:80, AC11 | US-50/AC11, A18 | The two calls are two processes of the test program. A build that keeps a contents plugin alive with its old profile passes. | Make both calls in one `session`. Expect two process starts, and A and B denied in the second. |
| SR-15 | Major | Under-assertion | :222 profile | 6.14 metadata rules | Any extra `file-read-metadata (literal ...)` passes, for example one for `~/.ssh/id_rsa`. | Every metadata path must be a sent item or a folder above the plugin, runtime, own, fresh or item paths. |
| SR-16 | Major | Under-assertion | :188; `US-47.feature`:73 and :94 | 5.10 `plugins.json`, 6.14 | No scenario checks `suspendedBy`. | After the third crash assert `suspendedBy == "pluginCrash"`. |
| SR-17 | Major | Proof cannot work | :432 no name of the test build of phase 6 | 5.9, finish line | It searches for `pluginTimes` with no control search in WerfTest.app. Swift may keep such a short string inside instructions, so the check passes without proof. | Add the control used for the 5.9 names: skip with a warning when WerfTest.app does not show the name either. |
| SR-18 | Major | Over-assertion | :334 to :407, all repository plugin cases | Build profile "its own install step" | The suite guesses `install.sh`, `install`, `install.py` or `make install`, with the plugins folder as argument. No spec fixes this. A correct build with another form fails all of them. | Fix the name and argument in a decision, or have the build declare the command and pass it as `PLUGIN_INSTALL`. |
| SR-19 | Minor | Proof incomplete | :202 copy of an open plugin | US-47/AC19 | If the copy never wrote a mark, "no more marks" holds trivially. | Assert that `marks.txt` is not empty before the second read. |
| SR-20 | Minor | Proof incomplete | `US-50.feature`:45, AC6 | US-50/AC6 | An empty clipboard gives "denied" without any sandbox. The call also sends zero items, which a build may refuse. | Put a known text on the clipboard first (in the VM) and send one file. |
| SR-21 | Minor | Traceability | :202, :210, :274 | Tags | `AC_US-50_AC17` is about write limits, not the copy. `AC_US-50_AC9` needs Full Disk Access, which :210 does not have. `AC_US-49_AC5` is the column timeout, and `AC_US-49_AC14` (hidden source paths) is not checked at :274. | Remove these tags. Give US-49/AC14 its own note in `COVERAGE.md`. |
| SR-22 | Minor | Under-assertion | :264, :269 | 5.10 "at most 2,000 steps and 30 folders" | Only 2,001 and 31 are tried. A build with lower limits passes. All 2,001 steps also share one source, which may be refused for that reason. | Add accepted cases at 2,000 and 30, with distinct sources for the steps. |
| SR-23 | Minor | Under-assertion | :342, :371, :393 | US-52/AC4, AC7, AC9 | The Date column's type `date` is not checked. The split undo does not check the Trash. The clash is marked but never run without a choice. | Check `value == "date"`, find the three pages in the test Trash, and run the clash plan to see that no file is lost. |
| SR-24 | Minor | Gap | none | 5.10, 6.14 | No core case and no reason given for: a plugin that floods standard error; `plugin-data` removed after its plugin is gone; `HOME` of an open plugin; `pluginVersion` over 20 or `title` over 40 characters; a runtime folder at the top of a disk. | Add the cases, or give the reason in `COVERAGE.md`. |

## Questions for the decisions

1. **Install step:** what is its name and argument? Is it given the plugins folder or the state folder?
2. **Several reasons for broken:** which wins? In particular `sameId` against "id is not the folder name", which always occurs together in one plugins folder.
3. **`plugin list`:** which fields does it print, and under which name is a plugin with a wrong id listed?
4. **`request.json` for `plugin call` and `check`:** is it the tool's arguments? Who fills `fresh`? Does `otherFolder` count for the plan check when `target` is false?
5. **Note Facts dates:** which time and zone does a date without a time get?
6. **US-50/AC16:** "not even whether they exist" does not hold on macOS for missing paths. The suite relaxes this. Does the owner accept that and change the criterion?

## Answers of the test writer (45b)

SR-01: fixed (the `cannot` reason is searched in the decoded JSON values).

SR-02: fixed (any time within 14 hours of 2026-03-05T00:00Z passes).

SR-03: fixed (`sameId` or `badManifest` passes).

SR-04: fixed for `config/` and `state/`, which the other pane now shows. Rejected for `~/.claude`, because ARCHITECTURE 5.8 keeps every request path inside `--root` and no decision says what the test program treats as home. The row stays and only proves a refusal; `COVERAGE.md` says so, with a way for step 60 to isolate it.

SR-05: fixed (the other pane is a link that leads to `config`).

SR-06: fixed (new case: the runtime bytes change, the version stays).

SR-07: fixed (the files now exist; added a runtime folder that holds Werf's folders).

SR-08: fixed (the entry may be listed under either name).

SR-09: fixed (the plan checks use an action with `target: true`).

SR-10: fixed (each old name maps to its new name, and file contents are checked after the run).

SR-11: fixed (the outside file exists and must stay unchanged).

SR-12: fixed (`plugin-fresh` must be empty, and non-empty while the plan is open).

SR-13: fixed (the step must be skipped or failed with `noTrash`).

SR-14: fixed (both calls in one session, two process starts).

SR-15: fixed (metadata rules are limited to sent items and the folders above the named paths).

SR-16: fixed (`suspendedBy` is checked).

SR-17: fixed (control search in WerfTest.app, otherwise skipped as not proven).

SR-18: rejected, because D33 and the build profile require an install step but fix no name or argument, and the suite cannot make that decision. It keeps its guesses and the `PLUGIN_INSTALL` override. **The run should pass `PLUGIN_INSTALL` or add a decision, or a correct build may fail all the repository plugin cases.**

SR-19: fixed (the copy must have written a mark first).

SR-20: fixed for the zero items (one file is sent). Rejected for the clipboard, because `api` may run on the owner's Mac and must not overwrite the clipboard. US-50/AC6 itself allows an empty clipboard.

SR-21: fixed (tags removed; US-49/AC14 noted in `COVERAGE.md`).

SR-22: fixed (2,000 steps with distinct sources and 30 folders are accepted).

SR-23: fixed (Date column type, split pages in the test Trash, clash plan run without a choice).

SR-24: fixed (cases added for stderr flood, `plugin-data` removal, `HOME` of an open plugin, long version and title, and a runtime folder at the top of a disk).

**Dry run:** exit 0, with no undefined or ambiguous steps (0 run, 1348 untested). As before, it lists 9 features as "failed" although no scenario ran.

**Smoke run:** I also ran the core scenarios against a throwaway fake program. The stricter profile check passed for all three levels. The only Python errors were two missing `plugins.json` files, which the fake never writes. The session-based US-50/AC11 change could not be exercised without a build.
