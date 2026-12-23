# Validation 04-r1: the screens, texts and keys of build phase 1

Checker: one fresh agent, 23 Dec 2026. Scope: `04-ux-ui/` against steps 1 to 3 and DECISIONS.md (D16 to D18). Lens: UX, each finding checked again in the text. Text checked at commit dcf8f50.

**Count: 0 blockers, 10 majors, 4 minors.** Four questions for the owner (V1 to V4). None of the corrections needs a choice. No correction to steps 1 to 3.

**How to apply.** The text between « and » is exact; the marks are not part of it, and ⏎ stands for a line break. Apply from top to bottom. All files are in `04-ux-ui/`.

**Checked on a scratch copy.** The 39 edits were read back from this file and applied in this order: every old text was found exactly once.

| Check on the scratch copy | Result |
|---|---|
| gherkin.py --check | 0 errors, 0 warnings, 246 scenarios |
| check_files.py | 0 errors, 0 warnings |
| check_criteria.py | 0 errors, 0 warnings, 246 criteria |
| check_ids.py | only what is known: 37 COV-REQ, 9 COV-BP |
| Own script: TEXTS.md against texts.json | 445 texts in both, all the same |
| Own script: keys used in the documents | all exist |

## Findings

| # | Severity | Step and id | Finding | Own quote |
|---|---|---|---|---|
| M1 | major | 4, SC2, SC3 | **Cmd-Backspace on a disk without a Trash has no answer.** The menu leaves "Move to Trash" out there, but the key and a drop on the Trash still exist. A builder may do nothing, or delete for good. Now nothing changes, and a message names Delete Now. | SCREENS: "On a disk without a Trash, `cmd.trash` is not in the menu" |
| M2 | major | 4, NAVIGATION 3 | **Enter and R work in places where the user means something else.** The keys count "while a clash waits", also when the ghost files are out of view, and Enter counts also when the sidebar or the toolbar has the keyboard. There Enter opens a folder by section 2 and runs the plan by section 3. | "Enter, while ghost files are in view, makes them real"; section 2: "Sidebar ... opens it in the active pane" |
| M3 | major | 4, PATTERNS P4, D7 | **The most common failure has no text.** One item that fails gets a notice, but no key holds that notice. Copy, move, Trash and Delete Now need it (US-8/AC14, US-11/AC10). Also `msg.attributes` uses `{what}` for a detail, while TEXTS.md says that it is a name in quotes. | P4: "One item: a notice with its name and reason"; TEXTS: "`{what}` is a name in quotes for one item" |
| M4 | major | 4, THEME | **Ghost files can fall below the approved contrast.** They stand in the other pane, which is the dimmed one. 75% and then 70% gives 3.3 to 1 for sizes and for the word "choose". Under the pointer, ghost details have 4.4, leaving details 4.1 and grey text in the sidebar 4.3. "Dimmed" for online only and missing items has no value at all. | WRF-R79: "also in the dimmed pane ... at least 4.5 to 1"; THEME: "ghost at its weakest, 75%: textDim, window, 5.2" |
| M5 | major | 4, NAVIGATION 2 | **The keyboard cannot reach a notice.** A notice stays until the user closes it and can hold "Open System Settings". It is in no area, and Esc does not close it. | P1: "when the user closes it, or when the cause is gone"; order of areas: "toolbar, places, sidebar, left pane, right pane, status line" |
| M6 | major | 4, NAVIGATION 2, SC4 | **The one bar has no keys inside.** Enter keeps the filter or runs "Find in files", but no text says how the user goes to that line, to a result, or to the switch "Whole Mac" and the menus. | SC4: "Enter on text", "Enter on \"Find in files\""; the table of areas has no row for the bar |
| M7 | major | 4, D3, SC3 | **The question before emptying the Trash can name the wrong thing.** With one disk the text says "4 items from Macintosh HD are deleted", without the word Trash. It leaves out iCloud Drive, whose Trash is in the same list. And "Empty" can be pressed while the count is not ready or the Trash cannot be read. | `empty.body`: "from {disks} are deleted"; `empty.disks`: "D3, when there is more than one"; architecture 6.13: "all connected disks and of iCloud Drive" |
| M8 | major | 4, SC2 | **The Trash as the other pane.** It is a list of several folders, so F5, F6 or a drop has no real target. Move to Trash inside it is not covered either. | "New, Paste, Rename and Duplicate are grey" |
| M9 | major | 4, D6 | **A promise about an unfinished item that no text supports.** "When it is back" says that connecting the disk is enough. Steps 2 and 3 describe recovery at a start only. A user who waits has an item under a hidden temporary name. The dialog also shows "once", so the later result is never told. | `recover.waitDisk`: "Werf finishes this when it is back."; architecture 4.2: recovery at the start |
| M10 | major | 4, D4, SC2 | **Undo after a replace on a disk without a Trash.** The old item is gone for good. D4 says only "The originals stay", and after a move Werf says "Undone". Both sound as if the old item is back. Undo of a new item on such a disk has no answer: it cannot go to the Trash. | `undoCopy.body`: "The originals stay."; section 5, 13: "it then goes to the Trash" |
| M11 | minor | 4, SC7 | The text blames another program, also when the user moved the item again or emptied the Trash in Werf. | `moves.cannotShow`: "It was moved or deleted outside Werf." |
| M12 | minor | 4, PATTERNS P2 | A grey action says why, but Rename for several items, Back and Forward have no such text, and nothing says which existing text the others use. | "Pointing at it says why" |
| M13 | minor | 4, NAVIGATION 3 | Cmd-E does not say which disk it ejects when two are connected. | "Eject, Cmd-E, window, Finder" |
| M14 | minor | 4, D1 | After "Finish, Then Quit" Werf refuses all new work and there is no way back, also during a copy of an hour. | `msg.quitting`: "It takes no new work." |

## Corrections

1. SCREENS.md, M1: replace «| Move to Trash | plan `trash` | `msg.trashed`; what stayed is in D7 |» by «| Move to Trash | plan `trash` | `msg.trashed`; what stayed is in D7. For items on a disk without a Trash, the key and a drop on the Trash change nothing and give `msg.noTrash` |».
2. NAVIGATION.md, M2: replace «**Fixed keys**, which are not settings:» by «**Fixed keys**, which are not settings. The keys for ghost files and clashes count only while the ghost files are in view and a pane or the ghost line has the keyboard. In the toolbar, places, sidebar, status line, one bar, a panel or a dialog, a key does what it does there. When ghost files appear, also after "Put Back", the keyboard goes to the active pane, unless a pane has it already.».
3. PATTERNS.md, M3: replace «One item: a notice with its name and reason.» by «One item: the notice `msg.itemFailed`, with its name and reason.».
4. SCREENS.md, M3: replace «One failed item needs no panel: the notice names it with its reason.» by «One failed item needs no panel: the notice `msg.itemFailed` names it with its reason, for each kind of run that has no text of its own.».
5. texts.json, M3: replace «"msg.attributes": "{name} is copied, but {disk} cannot keep its {what}."» by «"msg.attributes": "{name} is copied, but {disk} cannot keep all its details, such as tags."».
6. TEXTS.md, M3: replace «| `msg.attributes` | {name} is copied, but {disk} cannot keep its {what}. |» by «| `msg.attributes` | {name} is copied, but {disk} cannot keep all its details, such as tags. |».
7. THEME.md, M4: replace «| list of the inactive pane (WRF-R04; the mock-up has 80%) |» by «| list of the inactive pane (WRF-R04; the mock-up has 80%). Never on top of another strength: ghost files and items that would move away keep only their own |».
8. THEME.md, M4: replace «section titles, sizes; on the chosen row use white |» by «section titles, sizes; on the chosen row and on the line under the pointer use white |».
9. THEME.md, M4: replace «| ghost at its weakest, 75%: textDim | window | 5.2 |» by «| ghost at its weakest, 75%: textDim | window | 5.2 |⏎| ghost 75%, leaving 70%: textDim | hover | **4.4**, **4.1**, so details under the pointer use `color.text` (7.4, 6.7) |⏎| ghost at 75% and dimmed again to 70%: textDim | window | **3.3**, so the two are never combined |⏎| sidebar textDim | hover, veil 70% | **4.3**, so it is white there (5.5) |».
10. PATTERNS.md, M4: replace «| Online only, no access, missing | dimmed |» by «| Online only, no access, missing | `color.textDim`, in the sidebar `color.sidebar.textDim` |».
11. NAVIGATION.md, M5: replace «in this order: toolbar, places, sidebar, left pane, right pane, status line.» by «in this order: toolbar, places, sidebar, left pane, right pane, notices, status line.».
12. NAVIGATION.md, M5: replace «A hidden area is skipped.» by «A hidden area is skipped, and so are the notices when there are none.».
13. NAVIGATION.md, M5: replace «| Toolbar, places, status line | Left and Right to the next button |» by «| Toolbar, places, notices, status line | Left and Right to the next button, also from one notice to the next |».
14. NAVIGATION.md, M6: replace «| Ghost line, panel, dialog | through the rows or clashes |» by «| One bar | Up and Down through the lines or results. After `/` or `>` and with results the first one is in hand; after other text none is, until Down | Enter runs the line in hand; with none in hand it keeps the filter. A space is text | the switch and the menus above the results, then the field again |⏎| Ghost line, panel, dialog | through the rows or clashes |».
15. texts.json, M7: replace «"empty.disks": "the Trash of all connected disks"» by «"empty.disks": "the Trash of all connected disks and of iCloud Drive"».
16. TEXTS.md, M7: replace «| `empty.disks` | the Trash of all connected disks |» by «| `empty.disks` | the Trash of all connected disks and of iCloud Drive |».
17. TEXTS.md, M7: replace «| D3, when there is more than one |» by «| D3, always, also with one disk |».
18. wireframes/empty-trash.svg, M7: replace «>are deleted. This cannot be undone.<» by «>and of iCloud Drive are deleted. This cannot be undone.<».
19. SCREENS.md, M7: replace «Empty is grey when the Trash is empty (U4) |» by «Empty is grey when the Trash is empty, while it is counted and when it cannot be read (U4) |».
20. SCREENS.md, M8: replace «the items of all Trash folders; New, Paste, Rename and Duplicate are grey |» by «the items of all Trash folders; New, Paste, Rename, Duplicate and Move to Trash are grey. As the target of F6 or a drop it does Move to Trash; a copy into it is refused with `trash.noNew` |».
21. texts.json, M8: replace «"trash.noNew": "You cannot make or paste items in the Trash."» by «"trash.noNew": "In the Trash you can only look, take items out, or delete them for good."».
22. TEXTS.md, M8: replace «| `trash.noNew` | You cannot make or paste items in the Trash. |» by «| `trash.noNew` | In the Trash you can only look, take items out, or delete them for good. |».
23. texts.json, M9: replace «"recover.waitDisk": "{disk} is not connected. Werf finishes this when it is back."» by «"recover.waitDisk": "{disk} is not connected. Connect it and start Werf again, then Werf finishes this."».
24. TEXTS.md, M9: replace «| `recover.waitDisk` | {disk} is not connected. Werf finishes this when it is back. |» by «| `recover.waitDisk` | {disk} is not connected. Connect it and start Werf again, then Werf finishes this. |».
25. wireframes/recovery.svg, M9: replace «Backup is not connected. Werf finishes this when it is back.» by «Backup is not connected. Connect it and start Werf again, then Werf finishes this.».
26. SCREENS.md, M9: replace «first start after a crash or a stop by macOS, once |» by «first start after a crash or a stop by macOS, once; and again at the start that finishes what waited for a disk |».
27. SCREENS.md, M10: replace «D4 for a copy on a disk without a Trash; D7 with» by «D4 for a copy on a disk without a Trash; `undo.replacedGone` when the run had replaced an item there, in D4 or else as a notice after the undo; D7 with».
28. SCREENS.md, M10: replace «| `undoCopy.title`, `undoCopy.body` |» by «| `undoCopy.title`, `undoCopy.body`, and `undo.replacedGone` when an item was replaced |».
29. SCREENS.md, M10: replace «it then goes to the Trash. WRF-R32» by «it then goes to the Trash; on a disk without a Trash it stays, with `undo.failed` and `reason.noTrash`. WRF-R32».
30. texts.json, M10: replace «  "undo.part.one":» by «  "undo.replacedGone": "The item that was replaced does not come back, because {disk} has no Trash.",⏎  "undo.part.one":».
31. TEXTS.md, M10: replace «| `undo.part.one` |» by «| `undo.replacedGone` | The item that was replaced does not come back, because {disk} has no Trash. | D4, or a notice after the undo |⏎| `undo.part.one` |».
32. texts.json, M11: replace «"moves.cannotShow": "{name} is not there any more. It was moved or deleted outside Werf."» by «"moves.cannotShow": "{name} is not there any more. It was moved or deleted later."».
33. TEXTS.md, M11: replace «| `moves.cannotShow` | {name} is not there any more. It was moved or deleted outside Werf. |» by «| `moves.cannotShow` | {name} is not there any more. It was moved or deleted later. |».
34. PATTERNS.md, M12: replace «and the one bar shows it grey with the same reason.» by «and the one bar shows it grey with the same reason. The reasons: `msg.selectFirst`, `msg.nothingToPaste`, `msg.undoNothing`, `msg.oneToRename`, `msg.noBack`, `msg.noForward`; in the Trash `trash.noNew`; for Empty the word under the Trash; for "Make it real" `ghost.choose`.».
35. texts.json, M1, M3, M12: replace «  "msg.planOpen":» by «  "msg.noTrash": "{disk} has no Trash. Nothing has changed. To delete for good, choose Delete Now.",⏎  "msg.itemFailed": "{name} is not done: {reason}.",⏎  "msg.oneToRename": "Select one item to rename it.",⏎  "msg.noBack": "There is no earlier folder in this tab.",⏎  "msg.noForward": "There is no later folder in this tab.",⏎  "msg.planOpen":».
36. TEXTS.md, M1, M3, M12: replace «| `msg.planOpen` |» by «| `msg.noTrash` | {disk} has no Trash. Nothing has changed. To delete for good, choose Delete Now. | message |⏎| `msg.itemFailed` | {name} is not done: {reason}. | notice, one failed item of a run |⏎| `msg.oneToRename` | Select one item to rename it. | reason for grey Rename |⏎| `msg.noBack` | There is no earlier folder in this tab. | reason for grey Back |⏎| `msg.noForward` | There is no later folder in this tab. | reason for grey Forward |⏎| `msg.planOpen` |».
37. TEXTS.md, count: replace «The same 439 texts» by «The same 445 texts».
38. NAVIGATION.md, M13: replace «| Eject | Cmd-E | window | Finder |» by «| Eject: the disk in hand in the sidebar, else the disk of the active pane; grey when that one cannot be ejected | Cmd-E | window | Finder |».
39. SCREENS.md, M14: replace «again when the disk gets full after "Finish" |» by «again when the disk gets full after "Finish", and when the user quits once more after "Finish", so that Cancel can still keep Werf open |».

## Questions for the approver

Nothing in the corrections depends on these. A yes changes SCREENS.md, NAVIGATION.md and the texts; V2 to V4 also need a line in step 1 or 3.

| # | Question | Proposed answer | Why, and the cost of a no | Level | Affects | Approver |
|---|---|---|---|---|---|---|
| V1 | While a name clash waits, plain letters choose: R is Replace, A is "for all". Everywhere else a letter starts the filter. Somebody who types "ar" to filter and presses Enter then replaces all files. Shall the choices need Option as well? | Yes: Option-R, Option-S, Option-K, Option-M, Option-C and Option-A. A plain letter does nothing while a clash waits. | On a disk without a Trash the replaced files are gone. A no keeps the quicker single letters, with that risk. | design | NAVIGATION.md, SC5, WRF-R31 | 23 Dec 2026: accepted as proposed. |
| V2 | Can you open a folder in a new tab, or in the other pane, in one step? Now you open an empty tab first and go there. | Yes: "Open in New Tab" and "Open in Other Pane" in the right-click menu of a folder and in the one bar, without a key at the start. | It is a daily step with two panes. A no means two or three steps each time. | l1 | WRF-R67, US-13, SC2 | 23 Dec 2026: accepted as proposed. |
| V3 | A long copy ends while you work in another app, or while the window is closed. Do you want to hear of it? The message in Werf goes away after 4 seconds. | Yes: a notification of macOS when a run of more than 10 seconds ends or pauses while Werf is not in front. It names the number of items, no file names. | A no means that you look yourself, and that a copy that paused on a full disk can wait for hours. | l1 | WRF-R30, US-8, SC6 | 23 Dec 2026: accepted as proposed. |
| V4 | Do you want "Show in Finder" in the right-click menu? Get Info, tags and zip come only in phase 3 and 4. | Yes, for items in a pane, without a key at the start. | Until then Finder is the only place for these. A no means that you find the folder again in Finder by hand. | l1 | WRF-R67, US-13, SC2 | 23 Dec 2026: accepted as proposed. |

## Keys, compared with Apple's lists

Read on 23 Dec 2026: [Mac keyboard shortcuts](https://support.apple.com/en-us/102650) and [window tiling](https://support.apple.com/guide/mac-help/mchl9674d0b0/mac).

| Key | Result |
|---|---|
| Ctrl-Cmd-C, Ctrl-Cmd-M, Ctrl-Cmd-Down | not in the lists, free |
| Ctrl-Cmd-Up | in Finder it opens the enclosing folder in a new window. That is a key of Finder only, and Werf has one window: no clash |
| Tiling | uses Fn-Ctrl with arrows, F, C and R, not Cmd: no clash |
| Ctrl-Tab, Ctrl-Shift-Tab, Tab | macOS uses them to move between controls. Werf gives them another meaning in a pane, as approved for Tab (WRF-R05) |
| Finder keys Cmd-E, Cmd-D, Ctrl-Cmd-T, Option-Cmd-S, Cmd-Shift-Backspace, Cmd-Shift-G, Cmd-Shift-N, Cmd-[ and Cmd-] | the same meaning as in Apple's list |
| Letters during a clash | no clash with typing to select, because Werf has none; typing starts the filter: see M2 and V1 |

## Looked at, no finding

- **Mapping:** by script, 226 criteria are mapped once each, 7 of them to no screen; the 20 others are US-7. No mapped id is missing or made up.
- **Texts:** by script, 439 keys in both files with the same text; no unknown key in the documents. The texts `action.*`, `common.items` and `set.title` are not named in SCREENS.md, but TEXTS.md gives their place.
- **Contrast:** by script, the values in THEME.md are right within 0.1. What was missing is in M4.
- **Sizes:** two panes of 280, the divider and a sidebar of 160 fit in 780 points.
- **Errors of 4.10 for phase 1:** each has a text, apart from M1, M3 and M10.
- **Later phases:** no screen shows a part that is built later.

## Not checked

- Ctrl-Enter for the right-click menu is not in the Apple pages above. Try it in the build; Werf can handle the key itself.
- Option-Cmd-C for Copy Path and Cmd-Shift-. for hidden files are not in Apple's list in that meaning. They are known from Finder.
- F5 as Dictation and F6 as Do Not Disturb depend on the keyboard and were not tried.
- The mock-up was not compared part by part. VoiceOver, the wireframes on a screen and the look were not tried, because there is no build yet.
