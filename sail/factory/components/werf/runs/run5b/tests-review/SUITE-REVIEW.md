# Suite review

## In short

- **Scope:** 907 scenario definitions, about 950 with outline rows. Six parallel reviewers covered them.
- **Checks on their work:** I re-checked the main evidence for most of the blockers. SR-08 and SR-11, and the majors and minors, rest on the reviewers' reading.
- **Nothing was run against a build.** Behave dry runs and reading only.
- **Regressions:** `tests/input/regressions/REGRESSIONS.md` does not exist, so rule 8 could not be checked. I assumed there is no register.
- **Old suite:** reviewers saw no old scenario that D25, D31, D32 or phase 4 would now make fail.
- **Run 5 screen steps:** these are placeholders that step 60 writes. I did not count that as a finding. Some run 5 texts already bind to old steps, so no placeholder marks them.

| Severity | Count |
|---|---|
| Blocker | 11 |
| Major | 26 |
| Minor | 45 |
| **Total** | **82** |

| Kind | Count |
|---|---|
| Under-assertion (includes checks that cannot fail) | 46 |
| Gap | 14 |
| Proof that cannot work | 6 |
| Fragile | 6 |
| Traceability | 5 |
| Over-assertion | 4 |
| Misreading | 1 |

**Not fully read:**
- the run 1 to 3 load steps;
- parts of `support/macax.py`, `lib/sweep.py` and some shared step helpers;
- most of `zzz_placeholders_run4.py`;
- the full story texts for US-1 to US-13.

## Findings

Paths are under `tests/work/`. Line numbers after a feature name are in that file. `run5` means `features/corner_run5.feature`, `run5_ui` means `features/corner_run5_ui.feature`, and `files` means `features/corner_files.feature`. `US-n` means `features/specified/US-n.feature`.

### Blockers

| id | severity | kind | scenario | decision / criterion | what is wrong | should check instead |
|---|---|---|---|---|---|---|
| SR-01 | blocker | over-assertion | run5:443 "A name in code page 437" | US-37/AC19, ARCH 6.8 | `holds exactly` (`steps/corner.py`) compares raw names. No spec fixes the accent form on disk, so a build that writes the split form fails. | Compare both sides as NFC. |
| SR-02 | blocker | over-assertion | run5:464 "A zip made to attack" | US-37/AC12, ARCH 5.8 | `go()` in `run5.py` sets `plan_res = None`. "The output names" then ignores the plan output. A build that names refused entries in the plan fails. | Search plan and run output (`context.said` plus stderr). |
| SR-03 | blocker | proof that cannot work | run5:534 data check, row "phase 4" | US-43/AC8, ARCH 5.3 | The fixture invents the shape of `own` (`{name,date}`) and of `columns`. 5.3 does not fix them. A correct build may call the file broken. | Use only fixed fields, or fix the shape in the specs first. |
| SR-04 | blocker | proof that cannot work | `load/features/app_times.feature` "Compare of two folders of 10,000 items" | US-35/AC19 | "compared 20 times" binds to the core step in `zz_load_run5.py:30`. It runs the test program on `left` and `right` and never sets `context.ms`. A correct build fails. | A screen step that presses Compare 20 times and collects the `compared` times. |
| SR-05 | blocker | misreading | US-43:45 AC6 | US-43/AC6, ARCH 5.3 phase 4 | The old Then (`zz_ui_run4_c.py`) requires a log event of kind `preview`. A failed zip opening is logged as `zipOpen`. | For US-43 require `zipOpen` and `failed`, with no name or path. |
| SR-06 | blocker | proof that cannot work | US-37:73 AC10, :108 AC15, :122 AC17 | US-37/AC10, AC15, AC17 | "the user opens it" binds to `zz_ui_us01_us03.py:1108`. For US-37 it goes to `home/huge` and never opens the zip. | Add US-37 to the `context.open_it` branch. |
| SR-07 | blocker | proof that cannot work | US-35:80 AC11; US-43:31 AC4 | US-35/AC11, US-43/AC4 | "the user uses only the keyboard" binds to `zz_ui_run3_w1.py:1040`. Every story except US-33 gets the phase 2 tour. | Branches for marks (US-35) and for compare, sync, zip, Git and lenses (US-43). |
| SR-08 | blocker | over-assertion | run5_ui:85 "A zip that another program replaces with a damaged one while it is open" | NAT-07, US-37/AC10, AC20 | It requires "says so" at once. The reviewer found no text that fixes this. A build that reports at the next action fails. | No crash and nothing written. Copy an item out, then require the damaged message. |
| SR-09 | blocker | under-assertion | US-24:95 AC13 | US-24/AC13 | The Then reuses the Given (`zz_ui_run4_a.py:49`). `open_area` presses Cmd-Shift-P if the area is closed. A build that forgets the area passes. | Only read the state and the button. Press nothing. |
| SR-10 | blocker | under-assertion | US-34:17 AC2 | US-34/AC2 | The Then reuses the Given (`zz_ui_run4_c.py:60`), which navigates both panes itself. A workspace click that does nothing passes. | Only wait for the two pane folders. |
| SR-11 | blocker | gap | US-34:32 AC4 and the preview scenarios of US-24, US-25 | D31 | Neither D31 change is tested: unknown ending tried as text, and the plural "are pinned" / "are already in" texts. A build that breaks D31 passes. | Preview `note.zzqx` with text. Pin two items and expect `ws.pinned.many`, then again for `ws.already.many`. |

### Majors

| id | severity | kind | scenario | decision / criterion | what is wrong | should check instead |
|---|---|---|---|---|---|---|
| SR-12 | major | under-assertion | run5:157 no Trash, extra item left | US-36/AC12 | "output names extra.txt" is already met by the plan. | Run result: item not done, with a reason. |
| SR-13 | major | under-assertion | run5:251 source changed after plan | US-36/AC18, FD12 | "output names a.txt" is met by the plan. Exit code unchecked. | Exit 0; `a.txt` skipped with a reason in the result. |
| SR-14 | major | under-assertion | run5:368 source changes while zipping | US-38/AC13 | The searched text holds the plan line with the file name. It cannot fail. | Search only the held result and later lines. |
| SR-15 | major | under-assertion | run5:464 attack zip, "names out" | US-37/AC12 | "out" is inside "outside" and `out/through.txt`. | Match the entry itself, with a reason. |
| SR-16 | major | under-assertion | run5:464 attack zip | US-37/AC12, ARCH 6.8, 6.10 | A build that renames bad paths into the new folder passes. | No `evil.txt`, `abs.txt` or link `out` in `left/evil`. |
| SR-17 | major | under-assertion | run5:307 sync stopped at every step | ARCH 6.2, 6.8, WRF-R50 | `changed.bin` may be missing after recovery. "Extras go last" is unchecked. | It exists, old or new. If `extra.txt` is gone, all copies are complete. |
| SR-18 | major | under-assertion | run5:276 extra item appears in source | US-36/AC23 | "Listed as skipped" is unchecked. | Result lists `extra.txt` as skipped with a reason. |
| SR-19 | major | gap | run5, near :251 | US-36/AC18, ARCH 6.2 | Only a source change is tested. Replacing a changed target passes. | Change a target file after the plan; it stays and is listed. |
| SR-20 | major | gap | run5:423 copy out of a zip | US-37/AC5, AC24, WRF-R51 | Dates of copied out files are never checked. | Known summer and winter dates on the copies. |
| SR-21 | major | gap | run5:511, :518 "Undo of Unzip" | US-37/AC6 | Both are tagged AC6 but undo Unzip. Undo of copy out has no core test. | Add it and retag these two. |
| SR-22 | major | under-assertion | run5:547 log holds no name | WRF-R58, ARCH 5.3 | Passes with no log at all. | Require log lines, if the test program logs (Q1). |
| SR-23 | major | fragile | run5:142 newer file on the receiving side | US-36/AC11, ARCH 5.8 | The same plan runs twice. 5.8 does not allow or forbid that. | Plan again before the second run. |
| SR-24 | major | fragile | US-41:24 AC3, :80 AC11, :87 AC12 | US-41/AC3, AC11, AC12 | Old steps open fixed folders (`home/big`, `home/Cloud`). "Not marked" can pass in the wrong folder. | Folder set by the Given; assert the file is in view. |
| SR-25 | major | proof that cannot work | US-41:52 AC7; US-42:10 AC1 | US-41/AC7, US-42/AC1 | "the user opens it" goes to `home/huge` unless the future Given uses that name. | Open the folder of the Given. |
| SR-26 | major | under-assertion | files:175 disk too small | ARCH 4.10, WRF-R30, R50 | A partial file under its final name passes while the source is whole. | Every file at the target is complete. |
| SR-27 | major | under-assertion | US-2:68 AC9 | US-2/AC9 | The searched words are still in the input field, so that half cannot fail (`zz_ui_us01_us03.py:417`). | The message outside the field holds both texts. |
| SR-28 | major | gap | US-8:22, :104, :110 (also AC2) | US-8/AC3, AC15, AC16; source hierarchy note | Queue buttons are tested only in the core. Dead buttons pass. | Pause, Go On and Cancel in the app. |
| SR-29 | major | gap | US-9:54, :60, :94 (also AC7, AC10, AC18) | US-9/AC8, AC9, AC14 | No screen step clicks a move, presses Put Back or empties the list. AC8 does not check pane or selection. | Do these in the app. |
| SR-30 | major | under-assertion | US-12:73 AC10 | US-12/AC10 | Checks that each action line exists, but runs only one. | Check lines are enabled; run several. |
| SR-31 | major | gap | US-13:9 AC1 | US-13/AC1 | "Name ready to be typed" is never checked in the app. | New Folder from the menu; name field focused and selected. |
| SR-32 | major | gap | US-6:125, :157, :165 (also AC25) | US-6/AC19, AC23, AC24 | Compare facts, drop highlight and Option or Cmd drag are core only. | App drags with modifiers; newer mark; highlight if 5.9 shows it. |
| SR-33 | major | gap | US-1:84 AC11 (also AC13, US-6/AC20, US-9/AC5, US-11/AC6, AC8) | criteria "Werf says" | Several messages are never read on screen. The Empty dialog lacks size and "cannot be undone" checks. | Check these texts and the whole `empty.body`. |
| SR-34 | major | under-assertion | US-19:61 AC8, :117 AC16 | US-19/AC8, AC16 | Only `plugin` calls are checked. A build that writes Claude settings files itself passes. | Snapshot `home/.claude` and `.claude.json` and compare. |
| SR-35 | major | under-assertion | US-20:126 AC17 | US-20/AC17 | `all_wait` passes when a plan has no answer, so dropped plans pass. | Positive sign that the plans still exist. |
| SR-36 | major | under-assertion | US-27:94 AC13 | US-27/AC13 | Looks for "network" anywhere. The open preview already says it (`zz_ui_run4_d.py:455`). | The failure message with file name and reason, outside the preview. |
| SR-37 | major | under-assertion | `features/corner_run4_ui.feature:194` changed source skipped | US-6/AC16, NAT-07 | The file name is always visible as a pane row (`zz_ui_run4_e.py:284`). | Name inside the skipped message. |

### Minors

| id | severity | kind | scenario | decision / criterion | what is wrong | should check instead |
|---|---|---|---|---|---|---|
| SR-38 | minor | under-assertion | run5:518 undo keeps a changed file | ARCH 6.8 | Undo answer ignored. | It names what was not undone. |
| SR-39 | minor | under-assertion | run5:474 zip lies about size | US-37/AC13 | Only exit 1. | A reason on the item. |
| SR-40 | minor | under-assertion | run5:502 larger than free space | US-37/AC14 | No reason check; copy out not tried. | `diskFull`, no new folder, copy out refused. |
| SR-41 | minor | under-assertion | run5:177 sync into itself | US-36/AC14 | Reason unchecked. | `refusedSource`. |
| SR-42 | minor | under-assertion | run5:96 without extras | US-36/AC5 | "1 extra item stays" unchecked. | See Q2. |
| SR-43 | minor | under-assertion | run5:76 sync copies new | US-36/AC3 | Date of `new.txt` proves nothing. | Old date, compared. |
| SR-44 | minor | under-assertion | run5:320 Archive.zip taken | US-38/AC8 | First zip compared by names only. | Compare bytes. |
| SR-45 | minor | under-assertion | run5:349 link into zip | US-38/AC12 | Missing file or wrong link target passes. | Check both. |
| SR-46 | minor | under-assertion | run5:534 row "run 4b" | US-43/AC8 | No places, favorites or window files. | Add them. |
| SR-47 | minor | gap | run5 | US-37/AC26, US-36/AC13 | No held and cancelled Unzip; no sync replace without Trash. | Add both. |
| SR-48 | minor | fragile | run5:340, :406 zip dates | ARCH 6.8 | On a UTC Mac a UTC-reading build passes. | Set a fixed non-UTC `TZ`. |
| SR-49 | minor | fragile | run5:443 (`run5.py:642`) | US-37/AC19 | "Windows" zip is marked as made on Unix. | `create_system=0`. |
| SR-50 | minor | traceability | run5:193 file where folder is | US-36/AC25 | AC25 is about links. | Keep AC15 only. |
| SR-51 | minor | traceability | run5:547 log | D32 | D32 says nothing on logs. | Drop `@D32`. |
| SR-52 | minor | gap | run5_ui:44 preview in zip | NAT-08, build.yaml note | No mail, code or thumbnails; nothing proves a preview was drawn. | Add rows; assert drawn. |
| SR-53 | minor | under-assertion | run5_ui:56 included filter | US-39/AC10 | Passes if git never runs. | The changed file says Changed. |
| SR-54 | minor | under-assertion | run5_ui:20 arrows between marks | NAVIGATION 7 | Movement unchecked. | Focused mark changed. |
| SR-55 | minor | gap | run5_ui:6 keys on a mark | NAVIGATION 3, 7, WRF-R36 | F5, Cmd-D, Cmd-B, Option-Cmd-Backspace untried. | Add rows (see Q9). |
| SR-56 | minor | gap | run5_ui | NAVIGATION 5, keyboard note | "Make the Same" from a terminal untested. | Enter never reaches the shell. |
| SR-57 | minor | gap | run5_ui | SCREENS 9.6 (D17) | Enter meaning Cancel untested. | Press Enter; nothing happens. |
| SR-58 | minor | traceability | run5_ui:32 key in terminal | US-40/AC11 | Step says "on the mark" though focus is the terminal. | Drop "on the mark". |
| SR-59 | minor | traceability | run5_ui:62 misbehaving git | US-39/AC9 | AC9 is about a 10 second timeout. | Tag NAT-18, WRF-R49 only. |
| SR-60 | minor | traceability | US-35:87, :108; US-37:66; US-43:38 | D32 | `@D32` is on unrelated cases and missing on AC9 and AC5. | Move the tags (in the added tag lines). |
| SR-61 | minor | under-assertion | files:186 source still being written | WRF-R50, OWT-A10 | State unchecked; "done" with no file passes. | Tie state to the file on disk. |
| SR-62 | minor | under-assertion | files:135 each disk its Trash | FD4, WRF-R28 | Original may remain. | `usb/a.txt` is gone. |
| SR-63 | minor | under-assertion | files:50, :59 folder and file replace | D21, FD5 | "As one item" and kept source unchecked. | Trash holds the folder with its file; source intact. |
| SR-64 | minor | under-assertion | files:213, :238 killed put back and undo | FD3, FD7 | Exit code of `recover` ignored. | Code 0 or 1. |
| SR-65 | minor | under-assertion | `corner_data.feature:68` 30 days | NAT-09, WRF-R90 | A 31 day or local calendar limit passes. | Probe 11:30Z and 12:30Z on 31 March 2027. |
| SR-66 | minor | under-assertion | `corner_run3.feature:96` newer stack file | NAT-16 | A constant key such as `readOnly` passes. | Report differs from version 1. |
| SR-67 | minor | proof that cannot work | `corner_run3.feature:86` release app clean | E3, OWT-A02 | If neither bundle has the names, it only warns and passes. | Mark "not proven". |
| SR-68 | minor | fragile | files:43 sync shows ghosts | ARCH 5.8 phase 4 | Uses the old form `copy` with `origin: sync`. | `action: sync`, or drop. |
| SR-69 | minor | fragile | `corner_run3.feature:51` and other WerfLink cases | US-20/AC13 | `pgrep` matches the owner's own Werf. | Only the bundle under test. |
| SR-70 | minor | over-assertion | `corner_run2b.feature:4` newer version row | ARCH 5.3 | Requires a `version` key in the journal that the reviewer found in no spec. Kept minor: the core is frozen and run 4b passes. | Write it into 5.3 (Q11). |
| SR-71 | minor | under-assertion | US-11:35 AC5 | US-11/AC5 | Total of 4 MB and `trash.size` unchecked. | Check 4 items, 4 MB. |
| SR-72 | minor | under-assertion | US-9:150 AC22 | US-9/AC22 | Two identical move entries pass. | One is marked as undo. |
| SR-73 | minor | under-assertion | US-13:120 AC17 | US-13/AC17 | Closing the rename field passes. | Field still open and focused. |
| SR-74 | minor | under-assertion | US-21:75 AC10 | US-21/AC10 | A left-open changes panel satisfies it. | Panel gone first. |
| SR-75 | minor | under-assertion | US-21:68 AC9 | US-21/AC9 | "No Put Back" checked without selecting the row. | Select, then assert. |
| SR-76 | minor | under-assertion | US-14:61 AC8 | US-14/AC8 | "Every control" covers few views and one colour state. | More views and states. |
| SR-77 | minor | gap | US-14:96 AC13 | US-14/AC13 | Only the `before` point. | Also `after`. |
| SR-78 | minor | under-assertion | US-20:118 AC16 | US-20/AC16 | "Without scrolling" ignores inner scroll areas. | Check against the scroll area. |
| SR-79 | minor | under-assertion | US-27:108 AC15 | US-27/AC15 | Any longer text counts as a reason. | The known reason text. |
| SR-80 | minor | under-assertion | US-24:124 AC17 | US-24/AC17 | Operator precedence skips the size; icon unchecked. | `KB and (A or B)`, plus the icon. |
| SR-81 | minor | under-assertion | US-24:109 AC15; US-25:31 AC4 | "0 connections" | Counts only GET requests. | Count connections (`CountingServer`). |
| SR-82 | minor | under-assertion | US-32:38 AC5 | US-32/AC5 | Harbour left out of the dimming check. | All four themes. |

## Questions for the decisions

1. Does `werfcore-test` write `state/log/werf.log`?
2. How does the core say that extra items stay (US-36/AC5)?
3. Where must refused zip entries, skipped items and folders not compared be named: plan, warnings or result?
4. What is the exact shape of `own` and of the columns in `folders.json`?
5. What does `to` mean for `extract` with `items: null`? How are folders written in `items`?
6. May a plan that already ran be run again?
7. In which accent form is a name from a zip written to disk?
8. A zip is damaged while a pane is inside it. When does Werf say so, and what does the pane show?
9. Do F5, Cmd-D, Cmd-B and Cmd-V do nothing while a Compare mark has the keyboard?
10. Are thumbnails made for items inside a zip in icon view?
11. Must a journal carry a `version`, and is a damaged one kept under another name?
12. Which three state files had no version (D29)? A `@wip` scenario waits on this.
13. Is `action: copy` with `origin: sync` still a valid request?
14. Criteria about keys, drags and messages were to be tested in the app in run 2. Several were not. Add them now, or accept core only?
15. Can a drop highlight be read through 5.9 (US-6/AC23), or does a person check it?
16. Must Empty Trash show one total size, or sizes per disk?
17. Must all 10 waiting plans stay visible (US-20/AC17)?
18. Is the D7 dialog the only allowed message for a failed Keep Offline?

## Answers of the test writer (45b)

SR-01: fixed (name compared in either accent form)
SR-02: fixed (plan and run output both searched)
SR-03: fixed (`own` and `columns` removed from the data)
SR-04: fixed (new screen step collects the `compared` times; core step renamed)
SR-05: fixed (US-43 requires `zipOpen` failed)
SR-06: fixed (US-37 opens what its Given sets up)
SR-07: fixed (US-35 and US-43 use their own keyboard tour, which step 60 sets)
SR-08: fixed (copy an item out, then require the damaged message)
SR-09: fixed (the Then only reads state and button)
SR-10: fixed (the Then only waits for the two folders)
SR-11: fixed (two `@D31` screen scenarios)
SR-12: fixed
SR-13: fixed
SR-14: fixed (only lines after the hold are searched)
SR-15: fixed
SR-16: fixed
SR-17: fixed
SR-18: fixed
SR-19: fixed (new scenario)
SR-20: fixed (new scenario)
SR-21: fixed (undo of copy out added; the Unzip undos retagged to AC9)
SR-22: rejected in part, because ARCHITECTURE 5.8 does not say the test program writes `log/werf.log`. With no log the scenario is now skipped as not proven, and with a log it must hold event lines.
SR-23: fixed (plans again before the second run)
SR-24: fixed (US-41 opens the Given's folder and requires a file in view)
SR-25: fixed
SR-26: fixed
SR-27: fixed
SR-28: fixed (app scenarios in `corner_review_ui`)
SR-29: fixed (same file)
SR-30: fixed (same file)
SR-31: fixed (same file)
SR-32: fixed (same file; drop highlight is not asserted, open question 15)
SR-33: fixed (message scenarios and the whole `empty.body`)
SR-34: fixed
SR-35: fixed (a further plan must also be refused for the total)
SR-36: fixed
SR-37: fixed
SR-38: fixed
SR-39: fixed
SR-40: fixed
SR-41: fixed
SR-42: rejected, because FD1 and ARCHITECTURE 5.8 name no field for "1 extra item stays"; the specified US-36/AC5 checks it on screen.
SR-43: fixed
SR-44: fixed
SR-45: fixed
SR-46: fixed (places, favorites and window files with no entries, since 5.3 fixes no fields for them)
SR-47: fixed
SR-48: fixed (Europe/Brussels)
SR-49: fixed
SR-50: fixed
SR-51: fixed
SR-52: fixed (mail and code rows, an icon view case, previews must be drawn)
SR-53: fixed
SR-54: fixed
SR-55: fixed in part: Cmd-B and Option-Cmd-Backspace added. F5 and Cmd-D rejected, because NAVIGATION 7 does not say what they do on a mark (open question 9).
SR-56: fixed
SR-57: fixed
SR-58: fixed
SR-59: fixed
SR-60: fixed (tag lines only)
SR-61: fixed
SR-62: fixed
SR-63: fixed
SR-64: fixed
SR-65: fixed
SR-66: fixed
SR-67: fixed (skipped as not proven)
SR-68: fixed (`action: sync`)
SR-69: fixed
SR-70: rejected, because the core is frozen in the build profile (`scope.frozen`), run 4b passes this case, and the finding itself asks for a change to ARCHITECTURE 5.3 (question 11).
SR-71: fixed (app scenario)
SR-72: fixed
SR-73: fixed
SR-74: fixed
SR-75: fixed
SR-76: fixed (app scenario)
SR-77: fixed (app scenario)
SR-78: fixed
SR-79: fixed (requires `cloud.partFailed`; the macOS reason has no fixed text)
SR-80: fixed (precedence only; 5.9 gives no identifier for the icon)
SR-81: fixed (counts connections)
SR-82: fixed

**Dry run:** `features` and `load/features` both exit 0 with no undefined steps. The `features` summary still labels 9 features "failed", with 0 scenarios failed and all 1074 untested.

**Totals:** 1074 scenarios in `features`: 769 `@ui`, 270 `@negative`, 25 `@wip`, 302 run in `api`. The specified scenarios' text is unchanged.

**Other checks:** the run 5, files and data CLI scenarios ran against a dummy CLI with no test-code errors and no false passes. The new screen scenarios and the tightened screen steps have not run, and many new steps are placeholders until step 60. `COVERAGE.md` records these changes and the hooks step 60 must set.
