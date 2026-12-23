# Suite review

## 1. In short

**Reviewed:**
- 179 runnable API scenarios (outline rows counted) and 2 load rows.
- The 153 `@wip` scenarios, checked only through the reasons in `COVERAGE.md`.
- A dry run with behave in a temporary environment found no undefined or ambiguous steps. Behave marks two outline features "failed", although all their steps are only "untested".
- Nothing was run against a build.

**Regressions:** `tests/input/regressions/REGRESSIONS.md` does not exist, so there are no REG ids to check.

| Severity | Count |
|---|---|
| Blocker | 8 |
| Major | 7 |
| Minor | 10 |

| Kind | Count |
|---|---|
| Over-assertion | 8 |
| Under-assertion | 7 |
| Gap | 5 |
| Proof that cannot work | 2 |
| Fragile | 2 |
| Traceability | 1 |
| Misreading | 0 |
| Regression | 0 |

## 2. Findings

Paths are under `work/features/`.

| Id | Severity | Kind | Scenario | Decision or criterion | What is wrong | What it should check |
|---|---|---|---|---|---|---|
| SR-01 | blocker | over-assertion | `specified/US-7.feature:80`, US-7 AC10 (step in `steps/us07.py:325`) | US-7/AC10, FD1 | It searches raw stdout for `usb/a.txt` and the `.old` path. Swift's JSON encoders write `/` as `\/` by default. That is valid JSON, so a correct build fails. | Search the parsed JSON strings, plus stderr. |
| SR-02 | blocker | over-assertion | `specified/US-8.feature:68`, US-8 AC10 (`steps/us08.py:117`) | US-8/AC10, FD1 | Same fault: `"left/f2.bin" in context.res.out`. | Search the parsed values of the recover output. |
| SR-03 | blocker | over-assertion | `specified/US-6.feature:125`, US-6 AC19 | US-6/AC19, FD1 | The date key in the fingerprint must contain `mod` or `mtime`. No key name is fixed. FD1 says a test needs nothing outside 5.8. A key such as `date` fails. | Find any key in both fingerprints whose two values are times one day apart, with the source later. |
| SR-04 | blocker | over-assertion | `specified/US-11.feature:35, 41, 87`, US-11 AC5, AC6, AC13 | FD1, 5.8 `trash list` | The entries must have a field `size` or `bytes`. 5.8 says only "items and sizes per disk". For AC13 the field is required just to count the items. | For each file, find the entry that names it. Accept the size in any numeric field. AC13 should not need a size. |
| SR-05 | blocker | under-assertion | `specified/US-11.feature:61`, US-11 AC9 | 5.8 `trash empty --confirm`, FD1, WRF-R28 | If `trash empty --confirm` fails or leaves files, the step deletes them by hand. No other scenario runs a confirmed empty. A build whose empty does nothing passes. | Assert exit 0 and that the Trash is empty, with no fallback. Add a case with items on two disks. |
| SR-06 | blocker | proof that cannot work | `specified/US-6.feature:202`, US-6 AC29 | FD5, US-6/AC29, FD1 | If the plan rightly does not offer `replace`, the step forces `replace` and requires `refusedSource` in the answer. A correct build may reject a choice that was not offered as a bad choice, without that code. 5.8 has no field for "why". | Require that `replace` is not offered and that a forced `replace` changes nothing (exit 1 or 2). Check the code only if the plan itself is refused. See question 2. |
| SR-07 | blocker | over-assertion | `specified/US-9.feature:121`, US-9 AC18 | US-9/AC18, FD1 | It requires the text `nameClash` or `undoImpossible`. A put back plan may show the taken place as `clash: {with: "file"}` with no code, and the refused run may word the missing choice differently. | Also accept a step with a clash in the plan as the reason. Keep "both files unchanged". |
| SR-08 | blocker | fragile | `specified/US-8.feature:16`, US-8 AC2 | US-8/AC2, 5.8 `progress` | It needs at least one `progress` line for a short 8 MB run. 5.8 names the fields but not when the line is printed. A build that reports by time interval may print none. | Use a case where 5.8 guarantees progress, or settle the timing first (question 3). |
| SR-09 | major | gap | No scenario (near US-9 AC12, `specified/US-9.feature:81`) | 5.8 `undo` with `confirm`, ARCHITECTURE 6.2, FD2, WRF-R27 | Undo of a copy on a disk without a Trash is only run with `confirm: true`. A build that deletes for good without confirmation passes. | Send `undo` without `confirm` and check that every copy is still there. |
| SR-10 | major | under-assertion | `specified/US-6.feature:194`, US-6 AC28 | FD5 ("not offered on a disk without a Trash") | Only the offers list is checked. A build that accepts a forced `replace` and deletes the old folder passes. | Run with `replace` forced: it must be turned down, with both folders unchanged. |
| SR-11 | major | gap | `specified/US-7.feature:26`, US-7 AC3 (`lib/sweep.py`) | FD6 (empty file on exFAT) | No file in the exFAT sweep is empty. The special rule of FD6 is never exercised. | Add an empty file to the copy, move and replace sets, at least on exFAT. |
| SR-12 | major | under-assertion | `specified/US-7.feature:41`, US-7 AC5 | US-7/AC5, FD12 | It only looks for the words `diskFull` and `paused` anywhere in the session. It does not check that the second item ended as `failed`. | Read the item results (for example after `cancel`): item 2 is `failed` with `diskFull`. |
| SR-13 | major | under-assertion | `corner_files.feature:165`, "A disk that cannot keep rights gets the file" | FD11 ("the item is moved"), D21 | It does not check that the source is gone. A build that copies and keeps the source passes. It also does not check that the item is `done`. | `left/a.txt` does not exist and the item state is `done`. |
| SR-14 | major | gap | `specified/US-7.feature:26` (undo part) | FD7 | The only undo stopped and recovered has one file. "A started step is finished or taken back, later steps are not done and are named" is never checked. | Stop an undo of 3 or more items at each point. Check where each file is and that `recover` names the items not done. |
| SR-15 | major | gap | No scenario | FD5, D21, ARCHITECTURE 6.2, WRF-R32 | Undo of a folder replace (or file and folder replace) is not tested. Bringing it back by undo is why the old item goes to the Trash as one item. | Replace a folder in a session, undo, and check both trees. |
| SR-16 | minor | fragile | `specified/US-8.feature:22`, US-8 AC3 | US-8/AC3 | The size on disk halfway must be below 8 MB. A build that sets the file length in advance fails (low risk). | Check that the size does not change over 5 s and that the final name is not there yet. |
| SR-17 | minor | over-assertion | `specified/US-6.feature:186`, US-6 AC27 | US-6/AC27, FD4 | The top of `.werf-test-trash` must hold exactly one entry, with `old.txt` directly in it. The layout inside the Trash is not fixed (low risk). | Find the one folder in the Trash that holds `old.txt`, at any depth. |
| SR-18 | minor | over-assertion | `specified/US-6.feature:54`, US-6 AC8 | FD12, 5.8 exit codes | A run with a missing choice must exit 1. It could be read as wrong use (2). The compare step in AC19 accepts both. | Accept 1 or 2, or settle it (question 5). |
| SR-19 | minor | over-assertion | `corner_files.feature:165`; US-7 AC19 (`specified/US-7.feature:146`) and AC22 | FD11 | `notKept` must contain `right` or `tag`. The values are not fixed (low risk, as these are the spec's words). | Fix the values (question 4), or require a non-empty `notKept`. |
| SR-20 | minor | under-assertion | `specified/US-13.feature:50, 98`, AC7 and AC14 | ARCHITECTURE 4.10 | One step accepts `nameClash` or `nameInvalid` for both cases. | AC7: `nameClash`. AC14: `nameInvalid`. |
| SR-21 | minor | proof that cannot work | `corner_data.feature:21, 28, 34` | NAT-16, NAT-07 | No command used writes `settings.json`, so "unchanged" and "unknown fields kept" pass on any normal build. "data check names settings" also passes if the check never notices the newer version. | Check that the report says newer version or read only. Note in `COVERAGE.md` that keeping settings fields cannot be tested through 5.8. |
| SR-22 | minor | under-assertion | `specified/US-8.feature:49`, US-8 AC7 | US-8/AC7 | It only lets a run finish and then quits. "Finish and then quit" is never exercised, yet the criterion counts as automated. | Mark it `@wip` like AC13, or note it plainly in `COVERAGE.md`. |
| SR-23 | minor | under-assertion | US-1 AC11 and US-6 AC20 (step `steps/us01_us06.py`, `step_already`) | US-1/AC11, US-6/AC20 | Any refusal counts as "already in that folder", including a refusal for a missing choice. The step may run the plan after "no file has changed" was checked. | Require an empty plan or a refusal that is not about choices. Check again that nothing changed. |
| SR-24 | minor | traceability | `corner_files.feature:194`; `specified/US-6.feature:86`; `specified/US-1.feature:99` | FD2, FD4, FD5, D21 | "Source removed" is tagged `@FD2` but uses no session. US-6 AC13 is a file replace without a Trash, tagged `@FD5` and not `@FD4`. US-1 AC13 is folder into itself, tagged `@D21`. | Correct the tags and the decision table. |
| SR-25 | minor | gap | No scenario | FD8, 5.8 queue, ARCHITECTURE 5.3 | Not tested: undo of many items where one old place is taken (only "changed" is tested); two runs in one session queue, with cancel of the waiting one; rights 0700 and 0600 on the data and state folders. | Add one scenario for each, or give a reason in `COVERAGE.md`. |

## 3. Questions for the decisions

1. **Output field names.** 5.8 names no fields for `moves list`, `trash list`, `data check`, state lines or a refused plan. It does not fix the fingerprint keys or the time format in `moves list`. FD1 says a test needs nothing outside 5.8, so what may the tests rely on?
2. **A choice that is not offered.** How is "why `replace` is not offered" carried in the output? What exit code and reason does a forced, not offered choice give? This affects US-6 AC28, AC29 and US-7 AC17.
3. **Progress lines.** When must a `progress` line be printed: at each pause, each item, or by time?
4. **`notKept` values.** Are they exactly `tags`, `rights`, `links` and `attributes`?
5. **Missing choice.** Is `run` without all choices "refused" (1) or "wrong use" (2)?
6. **Hidden second pane.** Is it expressed as action `copy` or `move` with `targetShown: false`, while `drop` with `targetShown: false` runs at once? US-1 AC2 and US-6 AC14 rely on this reading.
7. **Put back onto a taken place.** Does the plan offer a clash choice, or list the item as `undoImpossible`?
8. **US-11 AC8.** How can a test show that "Empty" deletes only the counted items, when `trash empty --confirm` is one step?

## Answers of the test writer (45b)

SR-01: fixed (searches the parsed JSON strings and stderr)
SR-02: fixed (same way)
SR-03: fixed (any key in both fingerprints with times one day apart, source later)
SR-04: fixed (finds the entry by name and takes the size from any numeric field; AC13 needs no size)
SR-05: fixed (`trash empty --confirm` must exit 0 and empty the Trash, with no manual fallback; added a two-disk scenario)
SR-06: fixed (checks the code only when the whole plan is refused; a forced `replace` must change nothing)
SR-07: fixed (a clash step in the put back plan also counts as the reason)
SR-08: fixed (no `progress` line is required, since 5.8 does not say when one is printed; printed ones must have their fields, and pause and finish are checked, noted in `COVERAGE.md`)
SR-09: fixed (added an undo without `confirm` that must delete nothing)
SR-10: fixed (a forced `replace` must exit 1 or 2 with both folders unchanged)
SR-11: fixed (added an empty file to the copy, move and replace sweeps on every disk, and a stray empty file now counts as a fault)
SR-12: fixed (after `cancel`, item 2 must be `failed` with `diskFull`)
SR-13: fixed (the source must be gone and the item `done`)
SR-14: fixed (added a 3-file undo killed at every point; files not undone must be named once the undo's journal is written)
SR-15: fixed (added undo of a folder replace and of both file and folder replaces)
SR-16: fixed (size unchanged over 5 s and no final name)
SR-17: fixed (the replaced folder may sit at any depth in the Trash)
SR-18: fixed (exit 1 or 2)
SR-19: fixed (`notKept` must only be non-empty)
SR-20: fixed (AC7 expects `nameClash`, AC14 expects `nameInvalid`)
SR-21: fixed (`data check` must say "newer" or "read only"; `COVERAGE.md` notes that keeping settings fields cannot be tested)
SR-22: fixed (US-8/AC7 is now `@wip`)
SR-23: fixed (a request for a choice no longer counts, and "nothing changed" is checked again)
SR-24: fixed (tags and decision table corrected)
SR-25: fixed (added undo with one old place taken, two queued runs that both finish, and state folder rights 0700; `COVERAGE.md` gives the reason for not testing cancel of a waiting run or data folder rights)

**Dry run:** `behave --dry-run` exits 0 for the suite and the load test, with no undefined steps. Behave's summary still prints "failed" for two features, although their steps are only untested.

**Stub run:** against a program that always fails, all 187 runnable scenarios failed on assertions, with no harness errors. The specified scenarios still differ from the input only by added tag lines. Nothing has run against a real build, so the new checks are untested on success paths.
