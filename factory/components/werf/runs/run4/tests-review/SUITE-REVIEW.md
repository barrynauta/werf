# Suite review

## In short

- **Reviewed:** about 780 scenarios (a behave dry run counts 778 in `features/`, outline rows included), plus the load files. No specified step text differs from the input.
- **Findings:** 79. **Blocker 18, major 19, minor 42.**
- **By kind:** under-assertion 44, fragile 12, proof cannot work 7, gap 6, over-assertion 5, traceability 3, misreading 2.
- **Regressions:** `tests/input/regressions/REGRESSIONS.md` does not exist, so there were no REG ids to check.
- **Not counted, but important:** almost all new phase 3 screen steps are placeholders that always fail (`features/steps/zzz_placeholders_run4.py`). `run.sh ui` cannot judge US-24 to US-34 until step 60 writes them. Step 60 must also fix SR-01 to SR-04, because writing only new steps will not fix them.
- **Limits:** nothing was run against a build. Parts of the review were split over sub-agents. I rechecked a sample of the strongest findings, not all of them.

## Findings

Paths are under `tests/work/`. `S/` is `features/specified/`, `F/` is `features/`, `L/` is `load/features/`. Step files are in `features/steps/` unless said otherwise.

| Id | Severity | Kind | Scenario | Decision or criterion | What is wrong | What it should check instead |
|---|---|---|---|---|---|---|
| SR-01 | blocker | proof cannot work | `S/US-24.feature:48` AC6; `S/US-29.feature` AC4 (about line 33); `S/US-30.feature:12` AC1 | US-24/AC6, US-29/AC4, US-30/AC1 | "the user opens it" runs `zz_ui_us01_us03.py:1087`. It branches only for US-20. Otherwise it starts the app and goes to the folder of 100,000 items. | Open the lower area (US-24), or the folder of the Given (US-29, US-30). |
| SR-02 | blocker | proof cannot work | `S/US-27.feature:33` AC4 | US-27/AC4 | "the user clicks it" clicks a Claude session row (`zz_ui_run3_w3.py:608`). | Click the download button in the preview. |
| SR-03 | blocker | proof cannot work | `S/US-24.feature:126`, `:133` AC17, AC18 | US-24/AC17, AC18 | `picks "compare"` runs the API step `us01_us06.py:559`. It has no app version and plans a copy of `left/a.txt`. | Press Compare in the app. |
| SR-04 | blocker | proof cannot work | `S/US-33.feature:33` AC4 | US-33/AC4 | "uses only the keyboard" runs the phase 2 tour of boat, Launch and plan notice (`zz_ui_run3_w1.py:1040`). | Reach and use the preview area, filmstrip, Info tab, views and Arrange. |
| SR-05 | blocker | over-assertion | `F/corner_run4_ui.feature:32` "<key> in the preview changes no file" (7 cases) | NAVIGATION 6, P7 | The reused step `zz_ui_run3_w2.py:166` ends by typing in the terminal and waiting for the text. Here the keyboard is in the preview. A correct build fails. | An own step: files and Trash unchanged, keyboard still in the preview. |
| SR-06 | blocker | over-assertion | `S/US-22.feature:80` AC11 | US-22/AC11, US-24/AC6 | `zz_ui_run3_w1.py:1060` presses Next Area once from the terminal to reach the notice. In phase 3 the next area is the right half with Preview and Info. A correct build fails. | Press Next Area until the notice has the keyboard. |
| SR-07 | blocker | proof cannot work | `S/US-20.feature:97` AC13; `F/corner_run3.feature:51` "refused while Werf is not running" | US-20/AC13, 4.3, 5.9 | `run3.py:229-234` sleeps 1 s and looks once. A test app started without `--test-folder` ends at once. A WerfLink that wrongly launches it passes. | Watch for a new process from before the call until some seconds after it. |
| SR-08 | blocker | over-assertion | `F/corner_run3b.feature:5` "earlier versions stay when the list of changes has <damage>" | D29, 5.3, 6.6 | `zz_ui_run3b.py:32` needs exactly 2 lines in `changes.jsonl`. No document fixes that. A header line or several lines per change fails. | Wait until both copies exist and both files are named. Then damage the second entry. |
| SR-09 | blocker | under-assertion | `L/app_times.feature:33` "20,000 items with a queue of 2,000" | WRF-R46, section 7 | The queue is never counted. A refused drop also answers `done`, so a nearly empty queue passes. 2,000 files of 100 KB do not fit the 60 MB disk. | Assert 2,000 queued runs before and after timing. Use tiny files. |
| SR-10 | blocker | under-assertion | `S/US-14.feature:89` AC12 | WRF-R51 | `zz_ui_us12_us14.py:1008` accepts the substring "3:00", which is also in 13:00. The Given has the same flaw with "2:00". A wrong time zone passes. | Match the whole time, for 15:00 or 3:00 PM. |
| SR-11 | blocker | under-assertion | `S/US-12.feature:108` AC15 | WRF-R36, WRF-R44 | `zz_ui_us12_us14.py:409-422` types the label in the search field, then accepts any element with that text. The field itself matches. | Find the shortcut row per command, not the search field. |
| SR-12 | blocker | under-assertion | `S/US-12.feature:73` AC10 | WRF-R36 | `zz_ui_us12_us14.py:219` only looks for a bar line that contains the label. No action is run. "Copy" matches "Copy Path". | Require the exact line. Run it and check an effect where that is cheap. |
| SR-13 | blocker | under-assertion | `S/US-8.feature:43` AC6 | WRF-R30 | `zz_ui_us06_us11.py:239` finds `big.bin` anywhere. It is a row in the pane, so a question naming nothing passes. | Find the name inside the quit dialog. |
| SR-14 | blocker | under-assertion | `S/US-2.feature:112` AC15 | WRF-R11, WRF-R19 | `zz_ui_us01_us03.py:575` finds "KB" anywhere, also in the pane behind Quick Look. The date is not checked. | Name, size and date inside the Quick Look window. |
| SR-15 | blocker | under-assertion | `S/US-20.feature:90` AC12 | US-20/AC12 | `zz_ui_run3_w4.py:1132` finds `p3.txt` anywhere. The skipped file is still listed in the left pane. | The result message outside the panes names it, with the reason. |
| SR-16 | blocker | under-assertion | `S/US-20.feature:25` AC3 | US-20/AC3 | `zz_ui_run3_w4.py:916` accepts any "Archive". The right pane already has that row. | "Archive" in the plan parts only. |
| SR-17 | blocker | under-assertion | `S/US-20.feature:168` AC23 | US-20/AC23 | `zz_ui_run3_w4.py:1343` finds `same.txt` anywhere (left pane). Any non-empty reason passes. | Both names in the result outside the panes, with the no Trash reason. |
| SR-18 | blocker | under-assertion | `S/US-11.feature:55` AC8 | WRF-R28 | `zz_ui_us06_us11.py:691` finds "4 items", which the home pane status already shows. The count in the question is never checked. It also races the dialog. | Wait for the dialog, read the count inside it, then add the fifth file. |
| SR-19 | major | misreading | `F/corner_run4_ui.feature:45` "Cmd-Backspace on a disk without a Trash asks first" | SCREENS SC2, WRF-R27 | SC2 says the key changes nothing and shows `msg.noTrash`. It does not ask. A build that asks to delete also passes. The AC_US-29_AC14 tag is wrong. | `msg.noTrash`, no dialog, file unchanged. Fix title and tag. |
| SR-20 | major | gap | `F/corner_run4_ui.feature:29` keys in the preview | NAVIGATION 6 | Cmd-V, Cmd-Z and Option-Cmd-Backspace are missing. The AC_US-24_AC4 tag is about arrows, not this. | Add these keys and fix the tag. |
| SR-21 | major | gap | `F/corner_run4_ui.feature:67` pinned items another program added | 6.10, D15, US-34/AC17 | Only script and app are tried by double click and Open All. A foreign web, `file://` or custom scheme address clicked once is untested. | Add those cases: full address shown, nothing opens without a yes. |
| SR-22 | major | gap | none | NAT-16, 5.3 | Nothing shows that unknown fields in `workspaces.json` and other phase 3 entries survive a write. | Add a field from outside, rename the workspace, require the field. |
| SR-23 | major | gap | none | P4, NAT-16 | Nothing shows that state files of run 3c without a version are still read. A build that drops old recent moves passes. | Seed an unversioned `moves.jsonl`; `moves list` shows its entry. |
| SR-24 | major | under-assertion | `F/corner_run4_ui.feature:112` "Every state file holds a version" | P4 | `.jsonl` files and the versions folder are skipped, so `changes.jsonl` is never checked. A missing file passes. | Name the files that must exist and check each. |
| SR-25 | major | over-assertion | `F/corner_run4.feature:45` "list of recent moves holds a version" | P4, D29 | Needs an integer field `version` (`run4.py:99`). 5.3 fixes that for data files, not for `.jsonl` state files. | Fix the name in a decision, or accept a documented marker. |
| SR-26 | major | under-assertion | `F/corner_run4.feature:20` newer file is named and not rewritten | NAT-16 | The commands never write these files, so "unchanged" cannot fail. A report that lists every file passes "named". | Compare with the report for version 1; require a newer-version statement. |
| SR-27 | major | under-assertion | `F/corner_run4.feature:32` half written workspaces file | NAT-16 | A build that ignores `workspaces.json` passes. | The report names it as broken. |
| SR-28 | major | under-assertion | `L/app_times.feature:82` holding the down arrow | US-24/AC21 | AC21 says each step within 200 ms. The line allows 1 of 20 to be slower. It also expects exactly 20 values, though a hold gives many. | The maximum per hold, in all 20 runs. |
| SR-29 | major | gap | `S/US-7.feature:26` AC3 | WRF-R50, 6.2 | `lib/sweep.py` always sweeps to a second disk. Same-disk move, replace and merge are never stopped at every step. | Add same-disk sweeps. |
| SR-30 | major | under-assertion | `S/US-21.feature:131` AC18; `F/corner_run3.feature:25` hanging Werf | US-21/AC18, 5.5 | Nothing checks that the hook connected. A hook that does nothing passes. | The fake socket got at least one connection. |
| SR-31 | major | under-assertion | `F/corner_run3.feature:51` tool refused | US-20/AC13, 5.4 | Any error passes, a crash too (`run3.py:362`). | `isError` with the exact `ans.notRunning` text. |
| SR-32 | major | proof cannot work | all of `L/app_times.feature` through `run.sh:25-39` | Q2 | If the time run crashes or the merge fails, `run.sh ui` still exits 0 and the times are silently missing. | Exit 2 when `ui-times.json` is missing or the merge fails. |
| SR-33 | major | under-assertion | `S/US-3.feature:179` AC24 | WRF-R10, WRF-R50 | `zz_ui_us01_us03.py:1206` never checks that hidden files are on. A dead key passes. | Wait for the toggle to be on, then check rows. |
| SR-34 | major | fragile | `S/US-16.feature:60` AC8, also AC21 | US-16/AC8, US-24/AC6, SCREENS 7.2 | `zz_ui_run3_w2.py:584` clicks `content` of a preview half, which 5.9 does not promise, then closes "the half with the keyboard". After closing, the tab in front is not fixed. The pid compare counts non-terminal halves. | Press that half's close command, bring a terminal tab to the front, compare terminal pids only. |
| SR-35 | major | under-assertion | `S/US-19.feature:10` AC1 | US-19/AC1 | `zz_ui_run3_w4.py:343` expects an empty stack. A build that always returns empty passes. | One item on the boat, returned with `addedBy`. |
| SR-36 | major | under-assertion | `S/US-19.feature:61` AC8, `:117` AC16 | US-19/AC8, AC16, 5.5 | Entries are only non-empty, and compared by command. | The entries of 5.5. |
| SR-37 | major | under-assertion | `S/US-20.feature:118` AC16 | US-20/AC16 | Any "leaves the Mac" mark passes, also on the wrong folder. | The mark on the cloud folder only. |
| SR-38 | minor | under-assertion | `F/corner_run4.feature:6`, `:13`, `:39` | NAT-16, 5.3 | `data check` only reads, so "byte for byte" proves little. No check that nothing is reported broken; the conflict copy need not be named. The AC9 tag on `:6` is wrong. | Check the report content and fix the tag. |
| SR-39 | minor | fragile | `L/app_times.feature:70` switch the view | section 7 | Three views times 20 gives 60 values; the step asserts 20. | One time line per view. |
| SR-40 | minor | under-assertion | `L/app_times.feature:89` scrolling | US-29/AC19 | "No stop above 200 ms" but one in 20 may be slower. | The maximum. |
| SR-41 | minor | under-assertion | `F/corner_run4_ui.feature:100` widening access | P6 | Terminal access, "Always allow for this folder" and connection are not covered. AC_US-33_AC6 tag is wrong. | Add the cases; fix the tag. |
| SR-42 | minor | traceability | `F/corner_run4_ui.feature:88`, `:117`; `S/US-24` AC3; `S/US-28` | D26, D30 | AC_US-34_AC3 and AC_US-29_AC21 do not match. D30 is on scenarios it does not speak of. D26 is missing on US-28 AC3, AC4, AC6 to AC8. | Correct the tags. |
| SR-43 | minor | under-assertion | `F/corner_run2.feature:32` release app | E3, OWT-A02 | `app_build.py:9` searches four of the seven names. The phase 2 scenario covers the rest unless it skips (SR-44). | All seven. |
| SR-44 | minor | proof cannot work | `F/corner_run3.feature:86` release app, phase 2 | E3, 5.9 | If one name cannot be found in the test app, the whole scenario is skipped (`run3.py:299`). COVERAGE claims a proof. | Judge the findable names; report the others as not proven. |
| SR-45 | minor | over-assertion | `F/corner_run2.feature:16` exFAT helper in Trash | D22, 5.8 | Needs a key containing size, bytes or total. 5.8 says "sizes" but fixes no field name. | Accept any numeric size field. |
| SR-46 | minor | under-assertion | `S/US-7.feature:73` AC9 | US-7/AC9 | Only the 3 files left behind are checked. Losing the other 7 passes. | The 7 are complete in the target. |
| SR-47 | minor | under-assertion | `S/US-7.feature:26` AC3 | E2 | Halfway stop points are added only if a copy call exists. None is required. | Require one per copying kind. |
| SR-48 | minor | under-assertion | `S/US-6.feature:202` AC29 | FD5 | "Werf says why" is skipped when a plan comes out. An empty clash list skips the offers check. | Assert the clash exists. |
| SR-49 | minor | gap | `S/US-6.feature:47` AC7, `:105` AC16 | US-6/AC7, AC16 | Esc does nothing in the step, and the "changed" mark is not proven. No app scenario. | Add app scenarios. |
| SR-50 | minor | under-assertion | `S/US-1.feature:26` AC3 | US-1/AC3 | No favorites file is made, so nothing is compared with nothing. A build that creates an empty one fails. | Seed a favorite and compare entries. |
| SR-51 | minor | under-assertion | `S/US-1.feature:84` AC11 | 4.10 | Any exit 1 with text counts as "already there". | `refusedSource` or an empty plan. |
| SR-52 | minor | under-assertion | `S/US-9.feature:42` AC6 | US-9/AC6 | A missing answer or a crashed session passes. | The session answers and lives. |
| SR-53 | minor | under-assertion | `S/US-9.feature:88` AC12 | US-9/AC12 | Any failed item in the folder counts as listing `new.txt`. | The named item. |
| SR-54 | minor | under-assertion | `S/US-11.feature:41` AC6 | US-11/AC6 | Any non-zero exit counts as the question, also "unknown command". | Exit 1 with an explanation. |
| SR-55 | minor | under-assertion | `F/corner_data.feature:9` no journal left | FD3 | Never checks that a journal existed after the kill. | A journal file before `recover`. |
| SR-56 | minor | under-assertion | `F/corner_data.feature:21`; `F/corner_run3.feature:96` newer file | NAT-16 | A report that lists every file, or shows "99", passes. | A statement that the file is newer. |
| SR-57 | minor | fragile | `F/corner_run2b.feature:4` damaged journal | FD3 | Stop points 5 and 3 are fixed in `run2b.py:19,23`. | Take them from a trace. |
| SR-58 | minor | fragile | `S/US-8.feature:16` AC2 | 5.8 | Needs a progress line for 8 MB; 5.8 fixes no frequency. | Fix in 5.8, or relax. |
| SR-59 | minor | fragile | all undo scenarios | US-9 | `helpers.py:201` gives up after 4 s of silence. | Wait for `result`. |
| SR-60 | minor | under-assertion | `S/US-2.feature:60` AC8 | US-2/AC8 | The clock jumps to 11 s, so a 2 s limit passes. | Also check at 9 s. |
| SR-61 | minor | under-assertion | `S/US-3.feature:24` AC3 | US-3/AC3 | Does not check that the left header loses its colour. | Check it. |
| SR-62 | minor | under-assertion | `S/US-14.feature:61` AC8 | US-14/AC8 | Only four toolbar buttons are checked for colour-only state. | All states the criterion covers. |
| SR-63 | minor | under-assertion | `S/US-8.feature:90` AC13 | US-8/AC13 | With the copy held, a queued second run is not seen. | Check the queue. |
| SR-64 | minor | misreading | `S/US-13.feature:64` AC9 | US-13/AC9 | Reads the clipboard, not the field pasted into. | The field value. |
| SR-65 | minor | fragile | `S/US-8.feature:132` AC19 | US-8/AC19 | Presses any element with the label and never checks the setting is off. | Press the checkbox and read it. |
| SR-66 | minor | fragile | `S/US-8.feature:29` AC4 | US-8/AC4 | Presses the first Dock item starting with "Werf", maybe the release app. | Match the test app. |
| SR-67 | minor | fragile | `S/US-3.feature:136` AC18 | US-3/AC18 | Types without waiting for the bar field. | Wait for `bar.field`. |
| SR-68 | minor | fragile | `S/US-14.feature:103` AC14 | 5.3 | Makes a new place by replacing text in Werf's entry, whose fields are not fixed. | Make the second place through the app. |
| SR-69 | minor | under-assertion | `S/US-5.feature:90` AC12 | US-5/AC12, D30 | Hides five sections; Workspaces, Tags and Sessions can stay. | Hide every section in view. |
| SR-70 | minor | fragile | `S/US-22.feature:80` AC11 | NAVIGATION | One Tab is assumed to reach Put Back. | Tab until it has focus. |
| SR-71 | minor | under-assertion | `S/US-19.feature:68` AC9 | US-19/AC9 | The stand-in changes no settings, so "as before" proves little. | Note this limit, or let the stand-in write settings. |
| SR-72 | minor | under-assertion | `F/corner_run3_ui.feature:6` keys in a terminal | NAVIGATION 5 | Only files and Trash. Cmd-B or Cmd-X acting on the boat or clipboard passes. | Boat empty, nothing cut. |
| SR-73 | minor | under-assertion | `F/corner_run3b.feature:17` hidden end mark | D29 | Only the end mark is tried. | Also another control character. |
| SR-74 | minor | fragile | `F/corner_run3b.feature:5` | D8, 6.11 | The stand-in stays busy, so Cmd-Q asks and the app is killed. | End the turn before quitting. |
| SR-75 | minor | fragile | `F/corner_run3_ui.feature` paste cases | 5.9 | `support/claude_standin.py` seeks the paste end mark only in the newest chunk. | Search the joined buffer. |
| SR-76 | minor | under-assertion | `L/app_times.feature:6` launch to usable | section 7 | Does not check that the two folders of 1,000 items are shown. | Assert both panes. |
| SR-77 | minor | under-assertion | `L/app_times.feature:33`, `:46` | section 7 | Stack and queue are never loaded together. | One combined scenario. |
| SR-78 | minor | traceability | `L/app_times.feature:45` stack of 200 | US-15/AC20 | AC20 is about moving 200 items. | Keep WRF-R46 only. |
| SR-79 | minor | traceability | `L/app_times.feature:53` delay before a command | US-21/AC23 | COVERAGE says hook calls around a command; only the call before is timed. | Correct the text or time both. |

## Questions for the decisions

1. Which three state files lack a version (P4)? What is the field called, and where does it go in a `.jsonl` file?
2. What is the format of `changes.jsonl`?
3. Which access change logs `permissionGiven`, and which `contentsGiven`?
4. Does one click on a foreign web address count as "opened" under D15?
5. US-24/AC6 changes the start state of US-16/AC8. With two halves, which tab is in front after closing or splitting, and where do new terminal and Claude tabs open?
6. Is the preview area off at the first start of phase 3? Do the Hidden Files and Quick Look buttons stay in the toolbar?
7. 5.8 names no output fields for `trash list`, `data check`, `notKept` or a refused replace. Should it?
8. What does the core answer for an item copied onto its own folder: `refusedSource`, or an empty plan?
9. Is it accepted that US-6/AC7, AC16 and US-9/AC8 have no app scenario?
10. US-21/AC23 says "at most 1 second" is added; section 7 says "before a command". Does the time after count?
11. Must the icon be byte for byte the input file? D24 does not say so.
12. For an unknown tool while Werf is not running: `ans.noTool` or `ans.notRunning`?
13. US-33/AC8 waits up to a minute, but the profile limits waits to 5 s. May it poll, or is it exempt?

## Answers of the test writer (45b)

SR-01: fixed (for US-29 and US-30, step 60's Given must set `context.open_it`; the step fails with that message otherwise)
SR-02: fixed
SR-03: fixed
SR-04: fixed (I wrote the phase 3 keyboard tour, with its Given and Then)
SR-05: fixed (new Then text; step 60 writes it)
SR-06: fixed
SR-07: fixed
SR-08: fixed
SR-09: fixed
SR-10: fixed
SR-11: fixed
SR-12: fixed
SR-13: fixed
SR-14: fixed
SR-15: fixed
SR-16: fixed
SR-17: fixed
SR-18: fixed
SR-19: fixed
SR-20: fixed
SR-21: fixed
SR-22: fixed
SR-23: rejected, because D29 (P4) does not name the three state files that had no version, so no document shows `moves.jsonl` ever lacked one. The CLI at the profile path writes a version on each line, and an earlier try showed it does not list lines without one. The scenario is in the suite as `@wip` until the decisions name the files.
SR-24: fixed
SR-25: fixed (any version marker counts)
SR-26: fixed
SR-27: fixed
SR-28: fixed
SR-29: fixed
SR-30: fixed
SR-31: fixed
SR-32: fixed
SR-33: fixed
SR-34: fixed (5.9 has no close-half control, so it clicks the right half's first tab, then uses Close This Half)
SR-35: fixed
SR-36: fixed
SR-37: fixed
SR-38: fixed
SR-39: fixed
SR-40: fixed
SR-41: fixed (I assumed each case logs `permissionGiven`)
SR-42: fixed
SR-43: fixed
SR-44: fixed
SR-45: fixed
SR-46: fixed
SR-47: fixed
SR-48: fixed
SR-49: fixed (two new screen scenarios)
SR-50: fixed
SR-51: fixed
SR-52: fixed
SR-53: fixed
SR-54: fixed
SR-55: fixed
SR-56: fixed
SR-57: fixed
SR-58: rejected, because US-8/AC2 requires the progress of a running copy to be shown and 5.8 names the `progress` line that carries it. A copy held partway must therefore report at least once; no frequency is needed.
SR-59: fixed (waits 30 s for the result instead of 4)
SR-60: fixed
SR-61: fixed
SR-62: rejected, because the build profile leaves "also shown by a shape or text" for US-14/AC8 to the owner to look at; the accessibility tree cannot show it.
SR-63: fixed
SR-64: fixed
SR-65: fixed
SR-66: fixed
SR-67: fixed
SR-68: rejected, because under 5.3 entries merge by id and unknown fields are kept. The step copies Werf's own entry, so every field is one Werf wrote; removing and re-adding the place through the app would not model a sync app adding one.
SR-69: fixed
SR-70: rejected, because the accessibility interface shows keyboard focus only in the terminal (see US-22/AC11), so "Tab until it has focus" cannot be observed. NAVIGATION 5 gives Tab as "next control" in that panel.
SR-71: fixed (limit noted in `COVERAGE.md`)
SR-72: fixed
SR-73: fixed
SR-74: fixed
SR-75: fixed
SR-76: fixed
SR-77: fixed
SR-78: fixed
SR-79: fixed

**Dry run:** no undefined or ambiguous steps.
- `features/`: 795 scenarios. Behave still labels 7 features "failed" with no failing scenario, as before.
- `load/features/`: 20 scenarios, clean.
- The specified step texts still match the input.

**CLI run:** `run.sh api` against the build at the profile's paths gave 233 passed, 0 failed, 562 skipped.

**Not verified:** none of the screen or load step changes has run against the app. New screen scenarios that rely on placeholders will fail until step 60 writes them.
