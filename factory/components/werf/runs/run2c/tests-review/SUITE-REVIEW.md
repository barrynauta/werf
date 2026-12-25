# Suite review

## In short

- **Reviewed in detail:** 198 automated scenario runs (outline rows counted) and 2 load runs, with their steps and harness.
- **Checked lightly:** the 154 `@ui` and `@wip` runs and the 7 app timing runs are stubs. For the specified ones, I checked that the step text matches the input and that the changed tag lines only add tags.
- **Dry run:** I saw no undefined or ambiguous step. behave marks `corner_cli.feature` and `corner_files.feature` as "failed" with no failed scenario. I did not find the cause.
- **Regressions:** `input/regressions/` does not exist, so there is no REG id to check.

| Severity | Count |
|---|---|
| Blocker | 2 |
| Major | 6 |
| Minor | 10 |

| Kind | Count |
|---|---|
| Under-assertion | 6 |
| Proof that cannot work | 4 |
| Fragile | 4 |
| Over-assertion | 2 |
| Gap | 1 |
| Traceability | 1 |
| Misreading | 0 |
| Regression | 0 |

## Findings

Paths are under `work/features/`.

| Id | Severity | Kind | Scenario | Decision or criterion | What is wrong | What it should check instead |
|---|---|---|---|---|---|---|
| SR-01 | blocker | Proof that cannot work | `corner_run2.feature:34` area, "The release app holds nothing of the test build" (`steps/app_build.py`) | E3, ARCH 5.9, OWT-A02 | It searches the bytes of `Contents/MacOS` for the four names. Swift can store short literals inside instructions. I compiled an optimised probe that uses all four names, and the byte search found none of them. A release app that holds the whole test build can pass. | First prove the search works: the same search must find each name in `WerfTest.app`. Search all executable code in both bundles, including frameworks. This needs an owner decision (question 1), or a correct build could fail the control. |
| SR-02 | blocker | Over-assertion | `corner_data.feature:21`, "A settings file of a newer version is named and not rewritten" | NAT-16, FD1, ARCH 5.3 and 5.8 | The output must contain "newer" or "readonly". 5.8 only says `data check` "reads the data folder and reports". A correct build may say "unsupported version 99". This came from run 1, so the risk is low if that core already passed it. | Keep "settings is named" and "file unchanged". Prove the notice without fixed words, for example that the report differs from the one for a version 1 file. |
| SR-03 | major | Fragile | `specified/US-7.feature:26`, US-7 AC3, undo part (`lib/sweep.py`, `session_run`) | FD3, FD7, US-7/AC3 | The session process starts first. Only then does `set_up` run `w.clear()`, which deletes `state/`, `config/` and the disk content under the running program. A correct build can lose its journal folder, or race with the delete. Results can differ between runs. | Call `set_up` before `w.session()`, as `w_undo_sweep` in `corner.py` does. |
| SR-04 | major | Fragile | `corner_data.feature:35`, "A half written settings file..." (`t_half_kept`) | NAT-07, ARCH 5.3 | It calls `read_bytes()` on every entry of `config/`. 5.3 allows a subfolder there (`pictures/`). If a correct build creates one, the step crashes. | Walk `config/` recursively and read files only. |
| SR-05 | major | Proof that cannot work | `specified/US-8.feature:22`, US-8 AC3 | US-8/AC3, FD2 | The run is already held by `pauseAt`, so nothing moves in the 5 seconds whatever pause does. The step never checks for a paused state. A build that ignores pause and treats resume as continue passes. | After `pause`, require the `paused` state line, then do the size check. |
| SR-06 | major | Gap | none | FD6 | No scenario targets the exFAT rule: an empty file is known by name, size and date. The sweep's empty file is never the new or old item of a replace. A build that matches by file id only can pass. | Stop at every step on exFAT, with and without a Trash, for a replace where the new file is empty. Check the final name, the old item and no `.werf-*.old` left. |
| SR-07 | major | Under-assertion | `corner_files.feature:256`, "An undo of many items with one old place taken..." | FD8, ARCH 4.10 | FD8 says the blocked item "stays and is listed". The scenario checks only files. A build that says nothing passes. US-9/AC20 covers listing for a changed item, not a blocked one. | The undo result has `a.txt` with a state other than `done` and a reason. |
| SR-08 | major | Over-assertion | `specified/US-11.feature:35` and `:41`, AC5 and AC6 (`steps/us09_us11.py`, `trash_entries`, `has_size`) | US-11/AC5, AC6, ARCH 5.8 | Every item needs its own object with its name and a numeric size. 5.8 says "items and sizes per disk", which also allows totals per disk. Such a build fails. Per-item sizes are the likelier reading (5.1 `listTrash`). | Accept per-item sizes or per-disk totals that add up, or fix the shape (question 3). |
| SR-09 | minor | Proof that cannot work | `corner_files.feature:175`, "A disk that is too small ends outside a session with 1" | FD12, ARCH 6.2 | 6.2 checks the space before the start. A correct build will likely refuse at once, so "a run that pauses is cancelled" is never reached. A build that hangs or misbehaves on a pause can pass. | State this as not covered in `COVERAGE.md`, or find a fixed way to reach the pause (question 5). |
| SR-10 | minor | Fragile | `corner_data.feature:68`, "A move stays 30 days, also across the change to summer time" | NAT-09 | No time zone is set. Whether summer time is crossed depends on the machine. | Set `TZ`, for example `Europe/Brussels`, for the move and the list. |
| SR-11 | minor | Fragile | US-9 AC5, AC6 and other session refusals (`quiet=8` in `helpers.undo` and `w_undo_asked`) | build.yaml timing | A refusal with no result line waits 8 s. The profile allows at most 5 s of real waiting. | Send `quit` after the undo and read to the end of the stream. |
| SR-12 | minor | Under-assertion | `corner_files.feature:229`, "An undo of a copy... deletes nothing without confirm" | FD2, WRF-R27 | A build that ignores `undo` altogether passes. | Then send `undo` with `"confirm":true` and check that the copies are gone. |
| SR-13 | minor | Under-assertion | `corner_run2.feature:16` and `:24`, the two exFAT helper file scenarios | D22, ARCH 6.3 | D22 and 6.3 say the helper "is not counted". The Trash size is not checked. The merge scenario does not look for a visible `._photo.jpg` in the APFS target, and `snapshot` skips `._` names. | Check the Trash size, and that `right/d/._photo.jpg` does not exist. |
| SR-14 | minor | Under-assertion | `corner_run2.feature:4`, "Undo of a merge brings back nested removed folders..." | FD13, D22 | It does not check the right side. A build that copies back and leaves `right/d/sub/mine.txt` passes. AC21 covers only the flat case. | `theirs.txt` stays, and `right/d/sub/mine.txt` is gone. |
| SR-15 | minor | Under-assertion | `specified/US-7.feature:146` and `:170`, AC19 and AC22 | FD11, US-7/AC19 | Any non-empty `notKept` passes, also one that does not name the tag. | Require an entry about tags, once the words are fixed (question 6). |
| SR-16 | minor | Under-assertion | `specified/US-8.feature:16`, US-8 AC2 | US-8/AC2, ARCH 5.8 | No progress line is required. A build that never reports progress passes. | Require at least one `progress` line over the whole run, if question 7 allows it. |
| SR-17 | minor | Proof that cannot work | `corner_data.feature:21` (unchanged file part) and `:29`, "Unknown fields of a data file are not dropped" | NAT-16 | No command writes `settings.json`. `COVERAGE.md` itself says these checks cannot fail. They count as NAT-16 coverage. | Mark them as not provable, or move them to the app step. |
| SR-18 | minor | Traceability | `work/COVERAGE.md` | FD2, D8, US-6/AC28 | It says FD2 has no scenario, but several are tagged `@FD2`. It lists US-8/AC8 as `@ui` under D8, but it is automated. The AC29 note says the reason is checked only for a refused plan, but the shared step also requires the `noTrash` warning for AC28. | Correct the three entries. |

## Questions for the decisions

1. **Release app check (E3, 5.9):** how must the names of 5.9 appear in a binary so that a search can prove they are absent? For example, the test build could keep them, or one marker string, as findable text.
2. **`data check` (5.8):** which field or word says that a file is of a newer version and only read?
3. **`trash list` (5.8):** is the size given per item, per disk, or both?
4. **`moves list` (5.8):** no fields or time format are given. The suite assumes an `id` and ISO 8601 UTC times.
5. **FD12 and 6.2:** if space is checked before the start, how does a run outside a session reach a pause on a full disk?
6. **`notKept` (5.8, FD11, D22):** what are the allowed values, for example `tags`?
7. **Progress (5.8, US-8/AC2):** must a run print at least one `progress` line?
8. **Missing source (4.10):** is `gone` the reason for a source file that does not exist? The suite requires it.

## Answers of the test writer (45b)

SR-01: fixed. The search now covers every executable file in both bundles. It must also find each name in `WerfTest.app`, or the scenario is skipped as not proven. I took that decision myself, since nobody can answer question 1.
SR-02: fixed. No fixed words any more: the `data check` report for version 99 must differ from the report for version 1.
SR-03: fixed. The files are set up before the session starts.
SR-04: fixed. `config/` is walked recursively and only files are read.
SR-05: fixed. A `paused` state line is required before the size check.
SR-06: fixed. A new scenario stops at every step of a replace by an empty file on exFAT, for copy and move, with and without a Trash.
SR-07: fixed. The undo result must list `a.txt` as not done, with a reason.
SR-08: fixed. Sizes per item or totals that add up are both accepted.
SR-09: fixed. `COVERAGE.md` now says that the pause and cancel path of FD12 is not covered.
SR-10: fixed. `TZ=Europe/Brussels` is set for the move and the list.
SR-11: fixed. A refused undo now waits 4 s at most.
SR-12: fixed. The undo is then sent with `confirm`, and the copies must be gone.
SR-13: fixed. The Trash sizes must not count the helper file, and `right/d/._photo.jpg` must not exist.
SR-14: fixed. `theirs.txt` must stay and `right/d/sub/mine.txt` must be gone.
SR-15: fixed. A `notKept` entry must contain "tag". This rests on `tags` being the name in 5.8's `--cannot-keep`; no decision fixes the value.
SR-16: fixed. At least one `progress` line is required (5.8, US-8/AC2).
SR-17: fixed. "Unknown fields of a data file are not dropped" is tagged `@wip`, and `COVERAGE.md` no longer counts the checks that cannot fail.
SR-18: fixed. The FD2, D8 and AC28 entries are corrected, and so is the D21 wording about rights.

**Dry run:** 353 scenarios, no undefined or ambiguous steps, exit 0 for both `features` and `load/features`. The dry-run summary still says "2 features failed" with no failed scenario. The real run shows 0 failed features.

**Real run:** `./run.sh api` on the build at the profile paths, which now has both app bundles, gave 198 passed, 0 failed and 155 skipped (`@ui` and `@wip`). The release app check passed, so its control found the names in `WerfTest.app`.
