# Build log

## Run 6m, one list of all subfolders, a pane that follows, and small comforts, by hand (1 and 2 January 2027)

A copy of run 6l with macOS 26 (D52, D53, US-63 to US-67). Written away from the owner's Mac on 1 January, finished there on 2 January.

- "Show All Files in Subfolders" gives every row the place of its own file, as in the Trash. It stops at 20,000 files.
- The pane that follows waits 0.15 seconds. At first that wait started only once, so a longer walk with the arrow keys opened folders on the way. Now each step starts it again. `longWalk` in FollowTests failed before.
- VoiceOver did not say the folder of a file in that list, so two files with one name sounded the same. It does now (`flat.folder`).
- The longest name in view makes the other columns narrower; "Select Same Kind"; the column, group and filter Came From.
- The test build can say that a folder is only online.

504 unit tests, 123 system tests, 267 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In clean virtual Macs all 30 screen scenarios of US-63 to US-67 passed, and 93 of US-3, US-12, US-13, US-29, US-30 and US-31; nine are left out by their own tags. Of the 85 reference pictures only the settings of the lists changed, by the new checkbox Came From. In a virtual Mac 17 others differ from the kept ones, and in the same way on main.

The stage needs a screen, and the owner's Mac was closed, so its scenarios, the times and the pictures ran in virtual Macs. There, with main beside it: a folder of 10,000 items opens in 134 ms (main 96 ms), one of 20,000 in 261 ms (main 154 ms), 10,000 downloads in 196 ms, and 20,000 files of 200 folders stand in one list in 0.6 seconds. The limits are 1 and 3 seconds.

## Run 6l, an empty session really comes back, by hand (31 December 2026)

A copy of run 6k, whose repair did not work with the real Claude Code (D50, US-57/AC6).

- Claude Code writes a session file just before it says "No conversation found". Werf took that for a session that had run, and only said that it had ended. Now the words count, with the id of the conversation of the tab, and not whether there was a session.
- The stand-in for Claude Code in the tests left that file out, so the test of run 6k passed. It now does as the real one.

605 unit tests, 259 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In a clean virtual Mac all 24 screen scenarios of US-17 and US-62 passed. The 85 reference pictures are the same. The corrected scenario fails on run 6k, with the words that the owner saw. With the real Claude Code in the test build, a kept tab in which nothing was typed starts a new conversation and says so.

## Run 6k, an empty session comes back, by hand (31 December 2026)

A copy of run 6j, after the owner's first use of it (D50, US-57/AC6 and AC7).

- Claude Code keeps no conversation in which nothing was typed, so going on with it failed with "No conversation found". When Claude Code says those words, the tab starts anew under the same id and says so. Another failure still asks the user.
- Cmd-C and Cmd-A work on the text of a program that has ended. They did nothing, so an error could not be copied.

605 unit tests, 259 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In a clean virtual Mac all 24 screen scenarios of US-17 and US-62 passed. The 85 reference pictures are the same. With the real Claude Code, going on with a session in which nothing was typed gives the error, and starting it under the same id works.

## Run 6j, a workspace brings terminals and sessions back, by hand (30 December 2026)

A copy of run 6i (D49, US-62).

- A terminal or Claude tab is one more kind of pinned item, `.tab`, under the id of the tab itself. So the sidebar, the notes, the order, "Open All" and the question about items of another program work for it as for a file.
- "Save as Workspace" takes the tabs along that are in one of its folders; of the home folder only those in the folder itself. "Keep in ..." on a tab does it by hand.
- Opening a workspace opens its tabs or brings them to the front, and closes nothing. Sessions behind another tab wait until they are seen, as after a restart.
- A new conversation, name or place of a kept tab goes along to the workspace; its folder stays.
- A conversation from the file must be a UUID, and it is quoted in the command, because any program can write in that file.
- Ctrl-Cmd-1 to 9 open the first nine workspaces.

605 unit tests, 258 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In a clean virtual Mac 62 screen scenarios of US-14, US-24, US-34 and US-62 passed; five are left out by their own tags. One stage scenario, about the Quick Look panel of macOS, needs an unlocked screen, and the screen was locked: it fails in the same way on run 6i, and its story passed in the virtual Mac. The 85 reference pictures are the same. After that only the picture of a session in the sidebar changed, and the scenarios about workspaces and the pictures were run again.

## Run 6i, a first start that needs no explanation, by hand (30 December 2026)

A copy of run 6h, after an install test on a clean Mac (D48, US-61).

- A folder that macOS would ask about says that Werf has not opened it yet and that a click opens it (`msg.notOpened`). It said "cannot open".
- What the user allowed is kept in `opened.json` and is open at the next start. Only folders in the home folder: another disk can get the same name. When macOS refuses one, it is forgotten.
- About Werf shows the version, now 0.7, and Werf Guide in the menu Help opens `docs/GUIDE.md` on GitHub.

602 unit tests, 257 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In a clean virtual Mac 39 screen scenarios of US-3, US-14 and US-61 passed; six are left out by their own tags. The 85 reference pictures are the same. On a second clean Mac the real app was started without Full Disk Access: the right half offers to open Downloads, macOS asks at the click, and after a restart it is open without a question.

## Run 6h, a repository in a large folder can be put back, by hand (30 December 2026)

A copy of run 6g. In a folder above 20,000 items Werf kept nothing for the commands of a session. Now it keeps the Git repository that a command works in (D47, US-21/AC24 to AC26).

- The repository is the nearest one around the folder where the command starts, or where a plain `cd` at its beginning goes. It must lie in the folder of the session.
- The whole folder is still listed, up to 150,000 items. What the repository already listed, with its earlier version, is not listed twice.
- The folder is counted once before the first command, so that one is covered too.
- A session that starts in such a folder says so in its own words, `low.keepsRepository`.

601 unit tests, 255 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In a clean virtual Mac all 55 screen scenarios of US-17, US-18 and US-21 passed, with the three new ones and the six that failed in run 6g; one of US-21 is left out by its own tag. The 85 reference pictures are the same. In a folder of 20,100 items the longest wait before a command was 0.12 seconds.

## Run 6g, a click brings a session elsewhere to the front, by hand (30 December 2026)

A copy of run 6f. A click on a session in the sidebar that runs in another app still opens its folder, and now also brings that app to the front (D46, US-18/AC14 and AC15).

- The app is the nearest one around the process of the session. macOS opens it, so no extra permission is needed.
- In Warp the tab of the session comes forward: Warp gives every program in a tab the value `WARP_FOCUS_URL`. Werf reads that one value at the click, uses it only in its exact form, and gives it to that Warp only.
- In tmux there is no app around the session, so only the folder opens.

600 unit tests, 253 app scenarios on the stage and 454 command line scenarios passed (the 3 known faults of the suite remain). In a clean virtual Mac 44 screen scenarios of US-17, US-18 and US-19 passed, with the two new ones. Six failed: US-17 (AC1, AC7, AC8, AC11) and US-18 (AC6, AC10) still expect the behaviour from before D39 and D40, and fail in the same way on run 6f. The 85 reference pictures are the same. The jump to a real tab of Warp is for a person to check.

## Run 6f, whole dates in Info, by hand (30 December 2026)

A copy of run 6e. A value in the Info tab takes up to six lines instead of two, so a long date is no longer cut in a narrow pane (US-26/AC14). One line of code changed.

| Check | Result |
|---|---|
| `swift test`, the three targets next to each other | 599 tests passed |
| 252 app scenarios on the stage, four parts at once | 252 passed |
| 84 screen scenarios of US-24, US-26, US-33, US-37 and US-60 in a clean virtual Mac | passed. US-24/AC21, about speed, failed once while the other suites ran, and passed twice in a quiet moment |
| The command line half of the black-box suite | 454 passed; the 3 known faults of the suite are still there |
| `check-release.sh`, signature, 85 reference pictures | ok; one picture was made again |

## Run 6e, a third pane at the bottom, by hand (30 December 2026)

A copy of run 6d. Claude Code changed the code itself, at the owner's ask (D45). No agent of the factory wrote.

- **The button went from the toolbar to the right end of the lower area.** It opens and closes a third pane there; Shift-Cmd-P does the same. The tab that stood behind another one, such as Info behind Preview, comes out into it, and goes back when it closes. What runs in it goes on.
- **The preview area at the right of the panes is gone**, with its edge, its place in the window file and the part of D35 that let it come and go. A preview in the window is only in the lower area. The old fields `preview` and `previewWidth` stay in the file and are not read.
- **With the keyboard:** who walks from the left pane past the right one and a terminal to the preview keeps the selection that it shows. The first screen part ran on a build from before this change, so US-33 was run again on the last one.

| Check | Result |
|---|---|
| `swift test`, the three targets next to each other | 599 tests passed |
| 252 app scenarios on the stage, three of them new, six parts at once | 249 passed at once on a very busy Mac, two more by themselves. `us41_many` (at most 100 ms between two frames) missed its limit by 4 to 17 ms in part of the rounds; run in turns with run 6d, both passed 3 of 5, so it is the Mac and not this change |
| Screen scenarios in a clean virtual Mac | 276 screen scenarios in clean virtual Macs passed: US-14, US-16, US-24 to US-27, US-33, US-37, US-45, US-46, US-49, US-50, US-51 and the corner files of runs 4 and 5. Eleven failed at first on old names or texts in the suite, and passed after the suite was corrected. US-25 and US-27 ran on the build from just before the last change of the keyboard walk |
| The command line half of the black-box suite | 454 passed; the 3 known faults of the suite are still there |
| `check-release.sh`, signature, 85 reference pictures | ok. 64 pictures were made again: most differ only in the button that left the toolbar, those with a preview show it at the bottom. `terminal-beside-preview` is gone, `lower-three-panes` is new |

## Run 6d, the approval screen names the folder of the runtime, by hand (30 December 2026)

A copy of run 6c. Claude Code changed the code itself, at the owner's ask (D43). No agent of the factory wrote.

- **"It can also read everything in" and the folder.** A contained plugin may read the whole folder of its runtime, such as a Python. The approval screen says so now, in the box of the level, with the real path when the manifest names a link. The line above it then leaves out "and nothing else". An open plugin has no such line, for it reads all files anyway.

| Check | Result |
|---|---|
| `swift test`, the three targets next to each other | 598 tests passed |
| 250 app scenarios on the stage, one of them new, six parts at once | 248 passed. The new one had a mistake in the test, and passed after its repair; `us41_many` was too slow (102 ms, limit 100), and by itself passed 3 of 3 |
| US-46, US-50 and US-52 on the screen of a clean virtual Mac | all 27 scenarios passed. US-46/AC5 first failed: the suite expected "and nothing else" of a plugin in Python. The criterion and the suite are changed (D43) |
| The command line half of the black-box suite | 454 passed; the 3 known faults of the suite are still there |
| `check-release.sh`, signature, 84 reference pictures | ok, none differs; one new, `plugins-approve-runtime` |

## Run 6c, two holes in the box of a contained plugin, by hand (30 December 2026)

A copy of run 6b. Claude Code changed the code itself, at the owner's ask (D42). No agent of the factory wrote. The holes came out while the checklist for the check by a person was made.

- **Other programs.** A contained plugin could read the arguments and the environment of the user's other programs. The new profile `contained-r2.sb` denies looking at other processes, by two rules that are both needed.
- **Homebrew.** The profile allowed all of `/opt/homebrew`, also `var`, where PostgreSQL keeps its data. Now only the programs and their libraries, and never `var` and `etc`. The names at the top of the data disk are closed as well.
- **The time zone.** A contained plugin had its clock in UTC, for the links `/etc` and `/var` were closed. They are open now, only the links themselves.
- **Properties of a note** stood as one large heading in the preview. They are a dim block above the page now, line by line.
- **In the tests:** `seen()` of the app tests split a line at the line breaks inside a block of a page. One new reference picture, `note-with-properties`.

| Check | Result |
|---|---|
| The new rules, each taken out in a test | the plugin gets out again, so each rule does its work |
| `swift test`, the three targets next to each other | 598 tests passed, 4 of them new |
| 249 app scenarios on the stage, six parts at once | 248 passed, `us41_many` was too slow; by itself 3 of 3 passed |
| US-25 and US-46 to US-53 on the screen of two clean virtual Macs | all 96 scenarios passed |
| The command line half of the black-box suite | 454 passed; the 3 known faults of the suite are still there. Two scenarios compared with the old profile and passed after the suite got the new one |
| The 31 tries of the checklist, through `werfcore-test` | 0 to look at |
| Python 3.11 to 3.15 and Swift under the new profile; tests of the four plugins | start; passed |
| `check-release.sh`, signature, 83 reference pictures | ok, none differs |

Not done: the check by a person, the other screen stories in a virtual Mac, the design review and the scans of the engine.

## Run 6b, the repair of run 6, by hand (30 December 2026)

A copy of run 6 with the changes of runs 5d to 5j put on it. Claude Code changed the code itself, at the owner's ask (D41). No agent of the factory wrote.

- **5d to 5j.** The patches went on in order. Four files needed a hand: `Preview.swift` (the area also opens for what a plugin draws), `Places.swift` and twice `lower.py`.
- **Links in a preview of a plugin** are only words (major finding 1, US-49/AC17). Pages of the user keep theirs.
- **A failed read takes nothing** (major finding 2, US-46/AC21). The plugins folder and `plugins.json` throw when they cannot be read. An unreadable `plugins.json` was a second way to lose every yes: the next change saved a list without the others. Switching off, taking back and counting faults still work then. `UserDataFolder.load` tells "not there" from "cannot be looked at" for all data files.
- **The notice about a protected folder** names the program by its real path (US-50/AC18).
- **The log** has `pluginOn` and `pluginOff`, and "taken back" only after it worked. An SVG is not read past its limit. `docs/README.md` says which files of a plugin Werf looks at.
- **Two tests that shared a limit** (`ZipDirectory.mostItems`) failed now and then next to each other. The test now gives its own limit.
- **Reference pictures:** 51 of 83 were old since runs 5d, 5e and 5j ("No sessions", Rename Tab, the area that closes). Made anew, and the kinds of difference looked at.

| Check | Result |
|---|---|
| The new tests on the code before the repair | four of the five unit tests and the three stage tests failed: five live links in one page, and a huge SVG stopped the program. The fifth, faults that count without the list, guards what already worked |
| `swift test` | 594 tests passed, 5 of them new |
| 249 app scenarios on the stage, six parts at once | 248 passed, `us41_many` was too slow; the round before the last changes passed all 249 |
| `us41_many` by itself, its largest gap (limit 100 ms), 7 times | 26 to 129 ms; run 5j 17 to 259 ms and run 6 15 to 101 ms in the same minutes. The test is not steady on a Mac in use |
| US-46 to US-53 on the screen of a clean virtual Mac, now with `plugins/` | all 82 scenarios passed. Three of US-49 first failed in a helper of the suite that expected the old preview area (D35); it is changed |
| The command line half of the black-box suite | 454 passed; the 3 known faults of the suite are still there |
| Tests of the four plugins | passed |
| `check-release.sh`, signatures, 83 reference pictures | ok |

Not done: the other screen stories in a virtual Mac, the design review and the scans of the engine, the check of the contained level by a person (S32), and US-53 with the real qmd.

## Run 6, after the first run of the black-box suite (30 December 2026)

129 scenarios failed. Two came from faults of the build. Both are fixed.

1. **A plan of a plugin could make more than 30 folders** when nothing went into them (WRF-R107, 5.10). They count now.
2. **An open plugin in `werfcore-test` got `<root>/home` as its HOME.** 6.14 says the home folder of the user. The other folder was an invention of this build.

Not changed: "a copy.txt" for Keep Both, the refusal of a plan without a choice, and the refusal of 5,001 items, which we could not make fail. The 17 scenarios that look for `plugins/` did not find it on the test Mac. It is in this package.

**The 107 screen scenarios without an error text could not be made to fail.** They start at US-45 AC8 and go on to the end of one test Mac, with old stories that passed in run 5c among them. What was tried, in two new virtual Macs with macOS 27.3.1:

| Try | Result |
|---|---|
| All 231 own scenarios in a row on one virtual Mac, with real keys and clicks | 230 passed. `us16_tabs_halves_restart` found a banner of macOS ("See what's new in macOS 27") over its button. The banner came back when we tried to close it, so this one did not pass in a virtual Mac on this build. It passed on the stage, and in the virtual Macs on 29 December |
| The app started and killed 656 times in a row | never failed, no process left behind |
| Made-up scenes for US-45 AC5 to AC10, five more times on each Mac | the app stayed up and started again each time. No crash report of Werf |
| All 231 on the stage | all passed |

So the cause is not known. It is not shown that it lies outside the build.

| Check | Result |
|---|---|
| `swift test` with coverage | 574 tests passed; `WerfCore` 96.1 %, `WerfSystem` 90.5 % |
| `./stack.sh up`, signatures, `./check-release.sh` | passed |
| `./smoke.sh` in both virtual Macs | passed |

## Run 6, build phase 6: the plugin system (29 December 2026)

An extension of run 5c. Its code, tests and scenarios were kept. What changed in them is in `EXTEND-NOTES.md`.

### What was done

1. The rules in the core first: the manifest, the check of answers, the book of approvals, the steps of a plan of a plugin. Then the sandbox profiles and the host that starts plugins. Then the command group `plugin`, and then the app.
2. The four plugins, each a package of its own, with a small protocol library that they share. They know nothing of Werf's code.
3. Own scenarios for US-46 to US-53, new pictures, new measurements, 32 new safety rules.

### Faults that our own tests found, all fixed

1. **At its first start `Werf.app` made macOS ask for the media library.** The sizes of folders read Music, the TV folder and the library of Photos. Werf does not read those by itself any more. A new script, `Tests/tools/first_start.sh`, checks this in a virtual Mac. No earlier run had looked at it.
2. **`cat` of a file with questions for the terminal put the answers at the prompt** (US-44/AC13). Run 5c counted this as met, and it was not. The repair took two rounds. The first one looked only at who reads the keys. It passed when the Mac was quiet and failed when it was busy, because bash is at its prompt again before Werf has read what the command wrote. A test with a slow reader showed that every time. Now macOS also tells Werf that the shell started a program.
3. **The reason of a preview plugin that said `cannot` was lost.** The window shows it now.

### Faults of our own tests

- A system test looked for the end of a plugin before its message had come. It waits for both now.
- Three safety rules of plugins had no test. They have one.
- Four scenarios of earlier runs looked before the app had answered.
- Two full runs on the virtual Macs had to be repeated, because the copy lacked the driver and the made-up plugin. That said nothing about the app.

### The checks at the end, on the final code

| Check | Result |
|---|---|
| `./stack.sh up` from a clean state, and again after the last repair | passed; the clean one took 3 minutes and 41 seconds |
| `codesign --verify --strict --deep` of the three programs, `./check-release.sh` | passed |
| `swift test` with coverage | 574 tests in 82 suites passed; `WerfCore` 96.1 %, `WerfSystem` 90.4 % |
| Tests of the plugins, each in its own folder | Rename by Pattern 4, PDF Merge and Split 4, Note Facts 4, qmd Search 5, the protocol 5, the test host 2: all passed |
| 231 app scenarios with real keys and clicks, one half in each of two virtual Macs | 227 passed the first time. Three could not bring the window to the front, right after a dialog of macOS was closed by hand; they passed 8 of 8 later. `us52_notes` opened a menu while a pane still grew. It waits now, and passed 48 of 48 |
| The same 231 on the stage of a busy Mac with a locked screen | 226 passed the first time. `us30_groups`, `us35_many` and `us41_many` passed later; the last two have time limits, and other builds were running. `us35_many` also failed once in six repeats. `us52_approval_and_rename` showed a fault of the stage, which clicked the window behind; it is repaired. **`us24_nothing_connects` needs Quick Look, which did not open on the stage in that state. It passed in the virtual Mac** |
| `./smoke.sh` in both virtual Macs, with a plugin installed, approved, run and undone | passed |
| The first start of `Werf.app` in a new virtual Mac | the window opens, macOS asks nothing |
| Reference pictures | no difference |
| Safety rules taken out | 102 of 102 noticed, 32 of them new |
| Small faults picked by chance (seed 31) | 122 of 147 noticed, 83 % |
| Trivy | 0 vulnerabilities, 0 secrets, 0 wrong settings |

The mutation runs were done before the last repair of the terminal. That repair is in `WerfSystem`, and they are about `WerfCore`, which did not change.

### Guesses and what is not proven

- **qmd Search was built without the documentation of qmd.** This build had no access to the web. The command, the places where qmd stands and the folder that it writes in are guesses. No page is named, though S33 asks for one. The real qmd was never run. The owner has to check it (US-53/AC7).
- An open plugin and a folder that only Full Disk Access opens: tested with a shell, not as a whole.
- The hour with a connection monitor (US-51/AC6) and the manual check of S32 are for a person. The four plugins with their own approval in `Werf.app` were never run against real files.
- The black-box suite of run 5c was not run here, for this build may not read it. Our own old tests and scenarios were.
- The 8 new pictures and the 9 with one tab more have no approval by the owner yet.

## Run 5j, the finished sessions, by hand (30 December 2026)

A copy of run 5i. Claude Code changed the code itself, at the owner's ask (D40, US-59). No agent of the factory wrote.

- **One row for one conversation.** Werf knows a session by its process, so one that went on after a restart stood in the list twice: running and finished. Since run 5h every restart did that. A finished session now goes when its last conversation runs in another process, or ended later there. Two that run both stay, and a session of a program takes no place.
- **Finished ones fold.** They stand under one line, "Finished (3)", folded at first. `window.json` keeps it open with `sessions.finished` in `unfolded`.
- **Out of the list.** "Clear Finished" on that line, "Remove from List" on one finished session. Only the list changes: the conversation stays with Claude Code, and the changes stay in Werf.
- **The text of an empty list** is "No sessions": after clearing, "No session in the last 24 hours" is not true.

| Check | Result |
|---|---|
| `swift test`, the three targets next to each other | 511 tests passed, 4 of them new |
| The two new tests of one row for one conversation | failed without the change |
| 220 app scenarios on the stage, 3 of them new, six parts at once with the unit tests next to them | 218 passed; `us35_many` and `us41_many` were too slow |
| Those two again, without the others | 3 of 3 passed, both |
| Reference picture of the sessions | the same |

Not done: selecting several rows (the owner first tries it this way), the black-box screen suite in a test Mac, and the engine's design review and scans.

## Run 5i, tests that close each other's Quick Look, by hand (30 December 2026)

A copy of run 5h. Only `Tests/stage/main.swift` changed; the app is the same as in run 5h.

- **Cause.** macOS has one Quick Look window for all apps. When an app opens it, macOS tells the others (`sharedPreviewPanelWillOpen:`) and theirs close. Stages that ran next to each other closed each other's window. The app keeps this behaviour, as it is that of macOS.
- **Repair.** A stage does not listen to that signal. This replaces a method of macOS that is not public, in the stage only; when it is missing, the stage says so in its log.

| Check | Result |
|---|---|
| `us24_quick_from_file_to_file`, six at once, two rounds | 12 of 12 passed (before: 3 of 5 failed) |
| The same without the repair of run 5g | fails, as it should |
| 217 app scenarios, six parts at once | 216 passed; `us14_release` needs the release build, which was missing, and passed after it was made |

Not run again: the unit tests, as no code of the app changed.

## Run 5h, tabs that go on and can be dragged, by hand (30 December 2026)

A copy of run 5f with the patch of run 5g. Claude Code changed the code itself, at the owner's ask (D39, US-57, US-58, US-41/AC16). No agent of the factory wrote.

- **Sessions go on.** After a restart the Claude tab in view resumes its conversation by itself, the others when they come in view. A session that had ended before the quit waits for its button; `window.json` has `ended` for that. Resuming sends no question.
- **Dragging tabs.** Those of the lower area within and between the halves, those of a pane within the pane.
- **Dropbox icon.** A link to a folder that macOS guards shows a folder with an arrow, without a look at that folder.
- **Tooltips.** After 0.4 seconds in place of 1.5, through `NSInitialToolTipDelay`, a default of macOS that Apple does not document. Measured in a small program: the tooltip manager takes it over. The row of an item with a dot says what the dot means. Views no longer remove the tracking that macOS keeps for its tooltips.

| Check | Result |
|---|---|
| `swift test`, the three targets next to each other | 507 tests passed, 6 of them new |
| 217 app scenarios on the stage, 4 of them new, six parts at once | 215 passed; `us57_old_tabs_go_on_when_seen` had a fault in the test itself, repaired, then 4 of 4; `us24_quick_from_file_to_file` failed |
| That last scenario again | alone it passes on run 5g and on run 5h; with other copies of the stage next to it, it fails on both, 5 of 6 times |

**Open, older than this run.** After a restart, a click in the empty area of a stopped Claude tab does not give it the keyboard, so Return does not press Continue (also on run 5f). A click on the tab does.

Not done: dragging with the real pointer, the tooltips in the real window, resuming a real session (the scenarios use a stand-in), the black-box screen suite in a test Mac, and the engine's design review and scans.

## Run 5g, Quick Look from file to file, by hand (30 December 2026)

A copy of run 5f. Claude Code changed the code itself, at the owner's ask (D38, US-24/AC27). No agent of the factory wrote.

- **Cause.** After Werf closes the window of macOS (`QLPreviewPanel`), macOS calls `endPreviewPanelControl` 30 to 170 ms later. When the next file was open by then, Werf took that end for the user closing the new window. The window also still had the old look as its source.
- **Repair.** `LookModel.panelEnded` closes only when the window has this look as its source. Otherwise it is the late end of the look before, and the look takes the window again.
- **Test.** `us24_quick_from_file_to_file` closes and opens at once, and asks the window of macOS which file it has (`quickLookPanel` in the state, new). It fails without the repair. It also presses the close button of the window, on the stage only.

| Check | Result |
|---|---|
| `swift test` | 501 tests passed |
| 213 app scenarios on the stage, 1 of them new, six parts at once | all passed, `us24_nothing_connects` too |
| The new scenario | failed without the repair, 3 of 3 passed with it |

This closes the open fault under run 5f. Not done: the black-box screen suite in a test Mac, and the engine's design review and scans.

## Run 5f, the tab that needs the user, by hand (30 December 2026)

A copy of run 5e. Claude Code changed the code itself, at the owner's ask (D37, US-56). No agent of the factory wrote.

- **A question glows.** While Claude asks something, a yellow light over the tab comes and goes in 2.4 seconds. In the tab where the user is, only the dot stays; when another application comes in front, the light is back. With "Reduce motion" it stands still.
- **Ready out of view.** A white dot on a tab whose session went from working or asking to waiting while the tab was not in view. It goes when the tab is opened, and is not kept after a restart.
- **No timer.** Core Animation moves the light. Measured on the stage over 20 seconds: 0.10% CPU without and 0.15% with a light. The windows of the stage are not visible, so the work of macOS itself is not in it.

| Check | Result |
|---|---|
| `swift test` | 501 tests passed, 1 of them new |
| 212 app scenarios on the stage, 2 of them new, six parts at once | 211 passed; `us24_nothing_connects` failed |
| That scenario in turn on the older runs | failed on run 5c 3 of 6, 5d 3 of 5, 5e 4 of 5, 5f 4 of 5 |

**An older fault, open.** `us24_nothing_connects` fails about half the time since run 5c or before, also on a quiet Mac: Quick Look does not open or close with the space bar, seen with a .docx. So the words "unstable on a busy Mac" under run 5e are not right. Not looked into yet.

Not done: the light with another application really in front, the black-box screen suite in a test Mac, and the engine's design review and scans.

## Run 5f, the tab that needs the user, by hand (30 December 2026)

A copy of run 5e. Claude Code changed the code itself, at the owner's ask (D37, US-56). No agent of the factory wrote.

- **A question glows.** While Claude asks something, a yellow light over the tab comes and goes in 2.4 seconds. In the tab where the user is, only the dot stays; when another application comes in front, the light is back. With "Reduce motion" it stands still.
- **Ready out of view.** A white dot on a tab whose session went from working or asking to waiting while the tab was not in view. It goes when the tab is opened, and is not kept after a restart.
- **No timer.** Core Animation moves the light. Measured on the stage over 20 seconds: 0.10% CPU without and 0.15% with a light. The windows of the stage are not visible, so the work of macOS itself is not in it.

| Check | Result |
|---|---|
| `swift test` | 501 tests passed, 1 of them new |
| 212 app scenarios on the stage, 2 of them new, six parts at once | 211 passed; `us24_nothing_connects` failed |
| That scenario in turn on the older runs | failed on run 5c 3 of 6, 5d 3 of 5, 5e 4 of 5, 5f 4 of 5 |

**An older fault, open.** `us24_nothing_connects` fails about half the time since run 5c or before, also on a quiet Mac: Quick Look does not open or close with the space bar, seen with a .docx. So the words "unstable on a busy Mac" under run 5e are not right. Not looked into yet.

Not done: the light with another application really in front, the black-box screen suite in a test Mac, and the engine's design review and scans.

## Run 5e, names of tabs, files and images can be pasted, by hand (29 December 2026)

A copy of run 5d. Claude Code changed the code itself, at the owner's ask (D36, US-54, US-55). No agent of the factory wrote.

- **Names.** A Claude tab shows the name that Claude Code gave the session, in place of "Claude:" and the folder. The user can give a terminal or Claude tab a name of its own: double click, right-click, or `cmd.renameTab`. Both names stand in `window.json`. The right-click menu of a terminal tab also has "Stay in This Folder", which the texts of step 4 already promised.
- **Pasting.** Cmd-V takes files first (as dropped paths, with the same rules), then text, then an image. For an image the tab gets Ctrl-V, the key with which Claude Code reads the clipboard itself.
- **Changed for old habits.** Cmd-V with a copied file used to paste only its name; now it is the full path. While a program runs in a terminal the path is copied as text instead, so a second Cmd-V pastes it.
- **Test driver.** Each tab in `state` also has `title`.

| Check | Result |
|---|---|
| `swift test` | 500 tests passed, 2 of them new |
| 210 app scenarios on the stage, six parts at once while run 6 was building | 208 passed, 2 failed on waiting times: `us33_every_control_has_a_name` and `us24_nothing_connects` |
| The same 2 again, next to each other, 3 times | the first passed 3 of 3, the second 1 of 3 |
| `us24_nothing_connects` 13 times more on run 5d and on run 5e, side by side | 13 of 13 on both, so the change is not the cause; it is unstable on a busy Mac |
| The 4 new scenarios | passed |

Not done: an image in a real session of Claude Code (the stand-in only shows that the key arrives), the black-box screen suite in a test Mac, and the engine's design review and scans.

## Run 5d, sessions of programs left out of the list, by hand (29 December 2026)

A copy of run 5c. Claude Code changed the code itself, at the owner's ask (D34, US-18/AC13). No agent of the factory wrote.

- **The fault.** Every session file of Claude Code came in the sidebar, also when a program had started the session. Tokenotch starts one every 5.5 minutes and it ends at once, so the list filled with rows that say "finished" for a day.
- **The repair.** `SessionFile` reads `entrypoint`. A session whose word starts with `sdk-` stays in `SessionBook` for its permission and its changes, but is not in the list, not in the count of waiting sessions and not in `sessions.json`. After its end it goes at the next look. Any other word, or none, is listed as before.
- **Seen on this Mac:** `sdk-cli` for Tokenotch and for a factory step, `cli` for the four sessions of the owner. `sdk-ts` and `sdk-py` are the expected words for the Agent SDK; they were not seen here.
- **Known limits.** A `claude -p` that the user types in a terminal is left out too. A session whose hook reports before its file is read can stand in the list for a moment. Rows of programs that run 5c already kept in `sessions.json` go when their 24 hours are over.

| Check | Result |
|---|---|
| New unit test, on the code of run 5c | failed, as it should |
| `swift test` | 498 tests passed |
| 205 app scenarios on the stage, six parts at once while run 6 was building | 199 passed, 6 failed on waiting times |
| The same 6 again, two at a time | all passed |

### The preview comes and goes (D35, US-24/AC26)

- The area is there only while the selected file has something to show. What was read decides; for a file that is only online the name decides. `PreviewModel.showsSomething` holds it, and `MainWindow.layout` draws the area when it is on, there is a place, and there is something.
- It changes 0.1 seconds after the selection, and after a click not before the time of a double click is over. That wait was not tested with a real mouse: the stage has none.
- A file that is only online and has no preview, such as a .dmg, no longer comes in by itself to find that out.
- `us24_comes_and_goes` failed before the change. Four older scenarios expected an open area for nothing, a folder or an unknown file, and were changed with the criteria: `us24_area_and_button`, `us24_kinds`, `us24_edge_and_tab` and `us33_keyboard_only`. The black-box suite of run 5c has the old expectations too and was not changed.
- 206 scenarios on the stage: 203 passed; the other three were older ones of the four above, and pass since their change. 498 unit tests passed.

Not done: the black-box screen suite in a test Mac, and the engine's design review and scans.

## Run 5c, the security repair by hand (29 December 2026)

A copy of run 5b. Claude Code changed the code itself, after the security review of 29 Dec 2026 (`docs/security-review-2026-12-29.md` in the Werf repository) and the stories US-44 and US-45. No agent of the factory wrote code or tests.

### What was repaired

1. **C1, a session could claim a folder on "Always allow".** The start folder of a session is now taken only when it is the folder that the Claude Code process really runs in (`realpath` of the reported folder equals the working folder of that process). A made-up report is refused and logged as `startRefused`.
2. **C2, another program could listen at `link.sock`.** WerfLink now checks who listens before it sends anything: the same user and Werf's own signature.
3. **C3, three tools skipped the asked-folders check.** `open_folder`, `add_to_stack` and `show_plan` now check the real path as `look` does, and refuse a path that cannot be reached with "not reachable", without telling whether it exists.
4. **C4, a program chose its own name in the notice.** The notice for an unknown program now also shows the whole path of the program, and of its script when an interpreter runs one: things a program cannot choose as freely as a name.
5. **F1 to F7.** The Spotlight escape works on characters with accent marks; the earlier version copies a link as a link and never what it leads to, also for a folder (`CLONE_NOFOLLOW`); a version id in `changes.jsonl` must have the form of an id; the preview never waits on a named pipe; a zip has at most 50,000 entries (a setting) and a lookup by name; look-alike blanks in names are shown; the tag attribute is read with a size limit.
6. **From the second review (bb7ede7):** a `versions` folder that is a link is refused.

C5 and C6 got a test; the code was already right. F8 stays a known limit.

### Not repaired

Four low points of the second review: a link in a parent folder of the source of a version (LOW2), the start folder kept in the spelling of the report and not as the real path (LOW3), a process that starts another program keeps its token (LOW4, not proven), and LOW5. The text of LOW5 was lost when the working session was compacted; it was judged low and left for later.

### How it was tested

To be honest: the tests were written after the code, and were not first shown to fail on the code of run 5b. They prove that the repaired code does the right thing, not that they would have caught the fault.

New tests: `SecurityRepairTests` (core), `SecurityRepairSystemTests`, `SecurityRepairAppTests`, and 8 scenarios in `tests/work/features/corner_run5c.feature`.

| Check | Result |
|---|---|
| `swift test` | 495 tests passed |
| 204 app scenarios on the stage | all passed |
| Screen suite, round 1 (own test Mac) | 746 passed, 0 failed, 340 skipped |
| Screen suite, round 2 (own test Mac, at the same time) | 745 passed, 1 failed, 340 skipped |
| Load | 20 passed in both rounds |
| API | 308 passed, 1 error in both rounds, the same as in run 5b |
| Checksums of suite and programs at start and end | the same in both copies |

**The one failure, US-19 AC3** ("a quiet notice names the session and its folder"). The notice first said "A in behave wants to see Werf", the folder name and the test program, and a moment later "harbour in Warp wants to see Werf": the screen dump taken right after the failure shows the second text. So the notice appears before the details of the session have arrived. The same build passed it in round 1, and the scenario repeated 8 times in one test Mac passed 8 of 8. The repair does not touch this part. It is a small race in the app: for a moment the notice can name the folder and the parent program instead of the session. Left as it is; worth a look when the notice is changed next.

## Run 5, after the first run of the black-box suite (28 December 2026)

7 scenarios failed. Six came from faults of the build, all fixed at the cause. One expects something else than the texts say.

1. **The plan of "Make the Same" had a step for the Trash with the choice to skip**, also without `extras` (US-36/AC5, D32). Such a step is not in the plan any more. The plan names the extra items apart, and the switch in the app brings them in.
2. **A summer date came one hour wrong out of `ditto`** (US-38/AC3). A zip keeps the time on the clock, and `ditto` reads it without summer time. Our own test had only a date in the winter. Werf now adds the exact moment, as `ditto` does itself.
3. **What a zip refuses was named without a reason** (US-37/AC12), and the plan did not name links that lead outside. Both do now.
4. **A git that prints nonsense and ends well was believed** (US-39, NAT-18): "No repository here", or an empty column. An answer without the form of git now gives "Git could not read this repository."
5. **The time `zipShown` was wrong** (US-37/AC15, two scenarios). It counted from the opening of the folder before the zip, not from the press on the zip. So it had the waiting of the test in it.
6. **Opening a zip was also slow in itself.** The name of the kind was asked of macOS for every item, about 0.2 seconds for 20,000. It is asked once for each ending now. Many items with one name in one folder were slow too, and are not any more.

Not changed: "Keep Both" for an item of a zip gives "a copy.txt". See DEVIATIONS.md.

| Check | Result |
|---|---|
| `swift test`, 473 tests in 70 suites | passed, `WerfCore` 96.5 % of the lines |
| 204 app scenarios on the stage | all passed |
| The same on the real screen of two virtual Macs | 203 passed. `us38_what_goes_wrong` failed once: the scenario pressed Zip before the selection had arrived. It waits for that now, and passed 90 of 90 times |
| `./stack.sh up`, signatures, `./check-release.sh`, `./smoke.sh` in both virtual Macs | passed |
| 74 reference pictures | the same |
| Safety rules taken out, 5 new ones | 70 of 70 noticed |

## Run 5, build phase 4 (27 December 2026)

### What was done

1. The rules in the core first: compare, the plan of "Make the Same", the directory of a zip, packing, unpacking, the words of git, lenses and marks. Then the real disk and git, then the four new commands of `werfcore-test`, then the app.
2. Each new way to change files uses the planner, the queue, the journal, the recovery and the undo that were there.
3. Own scenarios for US-35 to US-43, new pictures, new measurements. All old scenarios kept.

### Faults that our own tests found, all fixed

1. When the source disk went away before Enter, "Make the Same" gave the wrong message.
2. Werf asked git in the top folder of a cloud drive.
3. A click on a mark in the first 0.4 seconds after Compare did nothing.
4. Open and Open With were not grey for an item in a zip.
5. A button of a lens sometimes missed a press, and a lens stayed on when another app came to the front.
6. Hidden files counted in "6 items changed", and an item with a date in the future was marked at every visit.
7. Words in the plan of "Make the Same" were cut off.
8. A refused press that would give wider access had the wrong name in the log.
9. An item in a zip could be dropped on a session, a terminal or a workspace.
10. **The duck made the window slow.** Its picture was read from the disk at each redraw of an empty folder. The message at the end of a copy took 80 ms, where run 4 took 16 ms. It is 13 ms now. An old scenario failed 12 of 40 times by this, and now passes 40 of 40.
11. **"Claude is writing" did not appear** when Werf heard only after the first write that the session works. It failed 3 of 40 times, and now passes 40 of 40.

The last two came out only by running scenarios many times.

### Faults of the tests, all fixed

- **8 of the 65 safety rules could be taken out and no test noticed.** Seven are about "Make the Same", one about the directory of a zip. New tests notice them all.
- The stage sent Cmd-W to the wrong window, because the order of windows is not certain for an app in the background.
- A test measured time on the clock while other tests ran. It now measures time of the processor.
- Four scenarios failed on the real screen in the first full run. The causes were a step that the driver did not know, a panel over a row on a small screen, a press followed at once by Return, and a quit in the last milliseconds of a copy. The last is a rule of 6.11, see DEVIATIONS.md.
- One measurement ran with an old build. It was thrown away and done again.

### Checks at the end

| Check | Result |
|---|---|
| `swift test`, 466 tests in 69 suites | passed, `WerfCore` 96.5 % of the lines |
| 203 app scenarios on the stage, 163 of them from before run 5 | all passed |
| The same on the real screen of two virtual Macs | 199 in the first run. The four others passed 3 of 3 times each after the repair of the tests. All 203 passed in a second full run |
| `./stack.sh up`, twice; `codesign --verify --strict --deep`; `./check-release.sh` | passed |
| Werf.app in a virtual Mac where it never ran | the window opens, without a question |
| Werf.app on the data that the app of run 4b wrote there | places and views are kept |
| `./smoke.sh` in a virtual Mac | passed 3 of 3 times |
| 74 reference pictures | the same |
| Safety rules taken out | 65 of 65 noticed |
| A sample of small faults in the core | 79 % in the first sample. Tests added. 82 % in a new one with other faults, 169 of 207 |
| Trivy, before and after | 0 findings |

The black-box suite of run 4b was not run: this build may not read it. Our own old scenarios stand in for it.

## Run 4, after the first run of the black-box suite

27 scenarios failed. Seven came from five faults of the build, all fixed at the cause. The other twenty were looked into on a real screen and could not be made to fail.

### Faults, all fixed

1. **The lines of `versions/changes.jsonl` had no version** (P4, NAT-16). The name `version` was in use for the earlier version of the item. Now `version` is a number, and that earlier version is `copy`. Old lines are still read. A line of a later version is set aside and not lost. The list `.werf-inventory` beside the copy of a folder had the same fault.
2. **A line of a menu or a button that is grey said why only under the pointer** (US-27/AC11 and AC14, US-30/AC9). VoiceOver did not hear it. Now every grey menu line and button of the app has its reason as help.
3. **Columns out of view could not be reached by scrolling** (US-29/AC20). The list in each column kept the wheel for itself, and each new layout jumped back to the last column. Both are repaired, and the scroll bar is there for VoiceOver too.
4. **A file that may not be changed was refused for a wrong reason** (US-31/AC11): the words were about links. macOS gives no clear error there, so Werf now asks the disk whether the file may be changed.

Our own scenarios missed these because they only checked that something was grey, that the last columns fit, and that the file was named. They now check the reason, and scroll with a real wheel.

### Looked into, no fault found

- **US-21/AC20**: with the ghosts open, Enter gives D7 with both files and the reason, and Werf keeps answering. Tried with the session inside and outside the disk, on APFS and ExFAT, and with the disk taken away while D7 was open.
- **US-8/AC4**: the window came back 36 of 36 times during a copy, by the Dock's own press, by `open` and by macOS itself, also directly after closing.
- **Nineteen scenarios without a message** (US-21/AC21 to US-24/AC9) came right after US-21/AC20 in one row. Our own scenarios for the same criteria pass on the real screen.

### Checks at the end

| Check | Result |
|---|---|
| `swift test`, 370 tests in 57 suites | passed, `WerfCore` 96.6 % of the lines |
| 163 app scenarios on the real screen of two virtual Macs | all passed in the second run. In the first a banner of macOS covered a button, and the filmstrip missed a key once |
| The same on the stage | all passed |
| `./smoke.sh` in a virtual Mac, `./check-release.sh` | passed |
| 63 reference pictures | the same. The picture of the Look settings now sets light or dark itself, for it followed this Mac |
| Safety rules taken out | 30 of 30 noticed |

**The filmstrip scenario** failed once in a full run and once before, both times on a key press. It then passed 10 of 10 times, and 28 of 28 with all processors busy. We do not know the cause.

## Run 4, build phase 3

### What was done

1. The points P4 to P7 of the design review: versions in state files, no look once a second, a log line for wider access, colours and sizes in the theme.
2. The rules in the core: previews, views, groups, tags, workspaces, themes. The safety rules first, each with a test that fails without it.
3. The app: preview area, filmstrip, Info, downloads for a preview, folding sections, icons, columns, Arrange, tags, workspaces, themes.
4. 39 new scenarios on the stage, then on the real screen of two throwaway virtual Macs, made from the picture `quadrant-ui`.
5. Measurements, reference pictures, the scan and the documents.

### Faults that our own tests found, all fixed

1. **The first start of Werf.app made macOS ask for the Desktop folder**, because Werf read the tags of the folders in the home folder. Found in a new virtual Mac. The preview and Info of a guarded folder that was only selected did the same.
2. Undo of tags was refused, and some tags were written with a number too many.
3. Enter in the field for a new tag closed the panel, without the tag.
4. The last letters of a text in Latin-1 were missing.
5. The column Tags could not be seen in a pane of normal width.
6. Info did not follow a change deep in a folder, and said 0 bytes for a folder that may not be read.
7. A failed "Remove Download" always gave the same reason.
8. A key for another view was lost while a folder was still opening.
9. Quick presses of the arrows were lost in columns and in the filmstrip.
10. VoiceOver got the place of a row one too low right after a change from icons to the list, and a frame for the text of a preview that was larger than the area.
11. The fold mark of a workspace stood over its picture. Found by looking at the pictures.

Compile errors and faults in the tests are not counted.

### Checks at the end

| Check | Result |
|---|---|
| `./stack.sh up` from a clean copy | built, signed and placed; `codesign --verify` passes for all three |
| `swift test`, 368 tests in 57 suites | passed, `WerfCore` 96.6 % of the lines |
| 163 app scenarios on the real screen of two virtual Macs | all passed in one run |
| The same on the stage | all passed in one run |
| `./smoke.sh` in a virtual Mac | passed |
| `./check-release.sh` | Werf.app holds no name of the test build |
| First start of Werf.app in a new virtual Mac | the window opens in front, nothing is asked, no file had to be made |
| 63 reference pictures | the same in a second run |
| Safety rules taken out | 30 of 30 noticed |
| Trivy | 0 findings |

The black-box suite of run 3c is not ours to see, so it was not run here. The own scenarios of runs 2 and 3 are part of the 163.

### What is not proven, or weak

- **A banner of macOS** ("See what's new in macOS 27") stands over the right end of the toolbar in a new virtual Mac. There it takes the clicks on the buttons for the lower area and the preview area. Two scenarios fail while it is there, and pass once it is closed. Run 3 had the same (US-16/AC20).
- **On a busy Mac two scenarios can fail**: the added time per command (US-21/AC23), and the filmstrip. Both failed once while another heavy test ran beside them, and passed 8 of 8 times after that.
- Real cloud drives, a real browser, Finder and real apps were not used. The answers of 5.9 stand in for them.
- US-33/AC1, AC2 and AC7 are for a person. So is listening with VoiceOver.
- The colours of code come from highlight.js. Three languages are tested.
- One check of our own read the clipboard of this Mac by mistake, when it pasted into a text field of the test app. Nothing was kept, and the check was removed at once. The other checks use a pasteboard of their own.

### Where I guessed

The list "Run 4: choices where the specs were silent" in DEVIATIONS.md.

## Run 3c, a program in a tab did not know its folder

Found by the owner in daily use on 26 Dec 2026. Claude Code changed the code itself. No agent of the factory wrote.

| | Run 3b | Run 3c |
|---|---|---|
| zsh in a folder that macOS does not let it read | `PWD` is `.` | `PWD` is the folder |
| Werf was started from a terminal, with a `PWD` of its own | no change: Werf does not pass that value on | the same, and the folder of the tab always wins |

Two own tests, in `TerminalTests.swift`. Both failed before the repair, the first one with `at:.:`.

## Run 3b, two faults that the design review of run 3 found

Claude Code changed the code itself. No agent of the factory wrote.

| | Run 3 | Run 3b |
|---|---|---|
| one line of `changes.jsonl` cut off, then a start | the earlier version of that file is gone | both versions stay |
| `changes.jsonl` cannot be read, then a start | all earlier versions are gone | all stay, and come back in the list once it can be read |
| pasted text with a hidden end mark and a command | the command runs | the text stands at the prompt |

Three scenarios on a real screen (`corner_run3b.feature` of the suite) and three own tests show this. All failed on run 3.

`aHiddenTargetShowsGhostsAndEscLeavesAllAlone` failed 2 of 9 times: it looked before the second pane was there. It waits for the pane now. The code is as it was.

## Run 3, after the second run of the black-box suite

Two scenarios failed.

- **US-15/AC19, a fault of Werf.** An item that could not leave its folder was "locked by another user". It is not locked: the folder does not let it go. A move now says "no access to it" (SCREENS 7). An item that is locked itself still says so (US-11/AC10).
- **US-16/AC20, no fault found.** The button hid the area in 150 of 150 tries on the stage, and on the real screen of a virtual Mac in all tries where the click reached it. In a new virtual Mac the banner of macOS "See what's new in macOS 27" comes over the right end of the toolbar. A click on the place of the button then lands on the banner, and the area stays. After the banner was gone, the same click hid it. That is the likely cause; the run of the suite itself was not seen.

| Check | Result |
|---|---|
| `swift test`, 331 tests in 51 suites | passed, `WerfCore` 97.7 % of the lines |
| 124 app scenarios on the stage | all passed in one run |
| 23 scenarios of US-13 to US-16 on a real screen, and `./smoke.sh` | passed in a virtual Mac |
| `./stack.sh up` | built, signed and placed |

## Run 3, after the first run of the black-box suite

161 scenarios failed. Of 160 the suite says "not automated yet": it stops at its own first step, so it says nothing about Werf. The last one, US-14/AC1, gives the second pane Option-Cmd-J. That is the key of New Claude Tab (NAVIGATION 5), so it is not free, and Werf refuses it as US-14/AC2 asks. `us14_values_and_restart` now shows both: the refusal, and a free key that works before and after a restart.

Two faults of Werf came up while our own scenarios ran again. Both were there before run 3, and both are fixed in `Panes.swift`:

1. After New Text File the name field stayed away in 9 of 60 tries, and nothing was selected. macOS told about the change while Werf already read the folder again. The second read made the first one void, and the end of the run did not wait for the second. After the repair 60 of 60 were right (US-13/AC2).
2. An order chosen while the folder was read again went back to the old one on the screen (US-3/AC7).

`RereadTests` failed on the old code and passes now.

Two scenarios (`us21_after_a_restart`, `us09_moves_later`) quit in the same moment that a file arrived. The run had not ended then, and Werf asked, as it must (6.11). They wait half a second now. After that both passed 40 of 40.

| Check | Result |
|---|---|
| `swift test`, 331 tests in 51 suites | passed, `WerfCore` 97.6 % of the lines |
| 123 app scenarios on the stage | all passed, two full runs in a row |
| Real screen in a virtual Mac, `./smoke.sh`, pictures | not run again |

**Not placed at that time; done in the next round.** The release build works, but `stack.sh up` stopped nine times at the signing of the helper in `Werf.app`: macOS asks a person whether codesign may use the key. So `build/Werf.app` and `build/WerfTest.app` are still those of before the two repairs. `werfcore-test` is up to date. A person has to choose Always Allow and run `./stack.sh up` again.

The numbers below are those of before this round.

## Run 3

### What was done

1. A trial of SwiftTerm and the MCP SDK, then the rules in the core: sessions, permission, plans, changes, the boat, the lower area.
2. The system layer: the socket, who calls, copies, shells. Then WerfLink.
3. The app: boat, lower area, list of sessions, plans, changes view, fifth settings tab, icon.
4. A stand-in for Claude Code, and scenarios for US-15 to US-22.
5. The unit tests, a mutation run on the safety rules, measurements, reference pictures, the scan and the documents.

### Results

| Check | Result |
|---|---|
| `./stack.sh up` from a clean state, and a second time | passed; the second time nothing was built |
| `./smoke.sh` | passed as a whole in both virtual Macs. On this Mac its app part ran on the stage only, because a person uses the screen |
| `swift test`, 328 tests in 50 suites | passed, `WerfCore` 97.6 % of the lines |
| 123 app scenarios on the stage | 122 passed in the last full run. The other one lost its answer when the app ended; after a repair of the scenario it passed |
| The same 123 scenarios on a real screen, 69 of US-1 to US-14 and 54 of US-15 to US-22 | all of US-1 to US-14 passed in one run. Of US-15 to US-22 one failed, by a fault in the scenario; after its repair it passed 18 times |
| Reference pictures | 42 made, no difference when made again |
| Werf.app in a virtual Mac where it had no files | opens without a question and makes its own files |
| Fix rounds after the first complete build | 5 |

### Faults that our own tests found, all fixed

1. An undo of a plan left the folder that the plan had made.
2. "Put Everything Back" put away a new folder before the items in it had left.
3. While the socket was made, the whole process had other rights for new files for a moment. A file that another thread made then had them too.
4. The boat window had no name for VoiceOver.
5. The question "wants to see Werf" kept the old name of a session that got another one.
6. Cmd-Z pressed right behind a quick move found nothing to undo. It happened in 2 of 12 tries on a busy Mac, and was there before run 3. After the repair 100 of 100 were right.
7. The two hooks around one command could together take 3.8 seconds when Werf is stuck. The limit is 2. Now they take at most 1.85.
8. A full disk was in the log only at the end of the run, not when it paused.

Compile errors, and faults in the tests and the driver, are not counted.

### On the real screen

The scenarios also ran with real keys, clicks and drags, in two throwaway copies of the virtual Mac. The first run had 10 failures. One was a click on a setting that had gone behind the main window. Two were covered by the Dock or by a banner of macOS ("See what's new"). The others were steps faster than macOS closes a window or updates a list. They were repaired in the scenarios and in the driver. In Werf only the fade of the settings window went away.

### What is not proven, or weak

- **No real Claude Code was used.** The brief forbids it. The session files, hooks and options are those of ARCHITECTURE 5.5 to 5.9. The first real session, and "Connect Claude", must be seen by a person.
- **The access of shells.** A test asks macOS which program is responsible for a shell. No file that needs Full Disk Access was read (US-16/AC17, AC25 are for a person).
- **The virtual Mac froze once.** During the scenario of Quick Look its WindowServer hung, and with it WerfTest. After a restart the same scenario passed six times, and then the whole run. The cause is not known. The virtual graphics are the likely one.
- **Early in this run a test window took the keyboard of the person at this Mac.** One word that they typed landed in a made-up window of the stage. Since then its windows are invisible and cannot get the keyboard.
- The limit of 2 seconds for hooks was missed once, on a Mac with a load of 48. That was before repair 7.
- Real sleep, a real iTerm or Warp, and real AirDrop were not tried.
- Connect Claude, the link desk and the lower area have a low line coverage in the unit tests. The scenarios cover them, but run in another process.

### Where I guessed

The list "Run 3: choices where the specs were silent" in DEVIATIONS.md.

## Run 2c: the repair of O6 and O7

Made by the operator (Claude Code) at the owner's ask, without a code writer of the factory.

| Fault | What was wrong | What changed |
|---|---|---|
| O6 | A journal that took no line broke off the run and dropped its undo. Three faults beside it had the same cause: the last lines of a run did the same, an undo that could not begin was used up, and a replaced item stayed in the Trash without being named | The line is owed and written before the next one. The undo is kept whatever ends a run. An undo that cannot begin stays. The replaced item goes back |
| O7 | "Empty Trash" had a queue of its own, which quit and eject did not look at | It runs in the queue of the app, in a lane where no other work waits for it, and the window shows it |

## Run 2b: the repair round

| Fault | What was wrong | What changed |
|---|---|---|
| O1 | The app opened protected folders to watch them, and asked disks on the main thread | One rule, `AskedFolders`, says what Werf may touch before the user opens it. Both worlds use it. Every question to a disk about a user's folder now runs on another thread. |
| O2 | One damaged journal stopped the whole recovery | It is kept as `<run>.jsonl.broken-<date>` and told once. The other runs are recovered. A failed read, or a run whose recovery fails, does not stop the others either. |
| O3 | A failed copy of a conflict was ignored, and the file was overwritten | The file is written only when the copy is there and was read back. Otherwise the user is told, and the next save tries again. |
| O4 | Every event started the count of folder sizes again | A count that runs goes on. A folder is counted again after it, after a rest of at least a second and at least as long as its last count (at most a minute). |
| O5 | Recovery ran on the main thread. The test confirmed it | It runs on another thread. A new change waits until it has ended. The panes show in the meantime. |

Found on the way, and part of the same faults:

- A broken data file that could not be set aside was overwritten at the next save (O3).
- The size of a folder above a protected one, such as the home folder in `/Users`, was counted through it (O1).
- Typing `/` in the one bar looked at every place and favorite (O1).
- What another application delivered is not deleted when a damaged journal may be about it (O2).

The new tests were run once with the five repairs taken out. Each fault then had at least one failing test.

**Not placed.** The release build works, but `stack.sh up` stopped twice at the signing of `werfcore-test`: macOS asks a person whether codesign may use the key. The second try came about one minute after the first, not two. So `build/` still holds the apps and the tool of run 2, without these repairs. Choose "Always Allow", then run `./stack.sh up` and `./smoke.sh`.

`smoke.sh` was not run in this folder, for it would test the old files. Its steps for the tool, and the check that Werf.app holds nothing of the test build, passed on the new release files in a temporary folder. Its steps for the app passed on the stage.

Results: 223 tests in 26 suites passed. All 69 app scenarios passed on the stage, none on the real screen.

What is not proven: Werf.app itself was not started, so the first start on a real Mac must be seen by a person. No disk that really hangs was used; the test build holds the reading of a folder instead.

## Run 2

### What was done

1. The core changes of D22, and what the app needs from the core (EXTEND-NOTES.md).
2. Reading folders, file events, Spotlight, cloud drives, Finder's lists and the data files.
3. The app and its test build, from one set of sources.
4. Three ways to test the app: its model in the test process, the app with the driver inside (the stage), and the app with a real keyboard and pointer.
5. Measurements, the mutation sample, the scan and the documents.

### Faults that our own tests found, all fixed

1. Undo from the Trash was refused when the test folder was reached through a link.
2. File events were lost while the watched folders changed.
3. A busy large folder was read again many times at once.
4. A change in the old folder could cancel the opening of another one.
5. A drag with Cmd of a selected item took it out of the selection first.
6. The progress in the status line was hidden for VoiceOver.
7. Back and Forward did not have the identifiers of 5.9.
8. "For all" also changed clashes that already had a choice.
9. The list of recent moves did not follow the clock.
10. A rename that ended late took the selection from the user.
11. The settings of keys further down, and the menu of the empty space, could not be reached through accessibility.
12. A failed download for a drag to another application was tried twice.
13. The one bar hung over the first row of the list, and let clicks at its edge fall through to it. Only the run on the real screen showed this.

After the first run of the black-box suite of run 2:

14. A protected folder whose path was typed in the one bar was called "no such folder" (US-3/AC16). Werf now says that macOS protects it, with the button.
15. In the test build a link to a protected folder still opened it. Only the test build had this fault.

Compile errors and faults in the tests are not counted.

### What is not proven, or weak

- **The scenarios on the real screen.** The first full run passed 60 of 64. One failure was fault 13. For the other three the scenario was wrong, not Werf: two asked for an empty text, one started a drag while macOS still showed the end of the last one. After the repair, and with four new scenarios, all 68 passed in one run on the final signed build.
- **The signing key.** macOS asked at times whether codesign may use the key "Barry Local Code Signing": from 18:36 to about 19:35 and from 19:58 to about 20:17. Only a person may answer that, so the build waited. Without "Always Allow" it can ask again at the next build. It asked again on 23 December at about 23:18, and two hours later nobody had answered. The build with the fixes 14 and 15 was placed on 24 December at 08:40.
- **One test failed once.** "A recovery with nothing to do" of ToolTests got no exit code 0 from a plain move, while many disk images and a scan ran beside it. It passed in every run after that, and 1,200 of the same moves worked. The cause is not known. The test prints the answer of the program now.
- The views have no coverage number, because the scenarios run the app as a process of its own.
- Sharing, notifications, Finder's lists, Spotlight and cloud drives are answered by `test.json` in the tests. With the real ones Werf was only started, on an empty home folder.
- Werf waits up to 30 seconds for another program that holds a file. That time was not tested.
- Menus were tested by one app at a time. When several copies run at once, macOS closes the menu of one when another opens.

### Where I guessed

The list "Run 2: choices where the specs were silent" in DEVIATIONS.md.

## Run 1

### What was done

1. The core with the storage in memory, and its tests.
2. The real storage and `werfcore-test`.
3. The contract suite on memory, APFS and exFAT, and tests through the program.
4. Measurements, the mutation sample, the scan and the documents.

### Faults that our own tests found, all fixed

1. Undo of a merge by move did nothing, because the removed folder was not there at the check.
2. A new or doubled item whose name was taken late got "a copy copy".
3. A failure while an old item was put back could hide a test stop.
4. "Replace all" on folders without a Trash was refused inside a merge.
5. On exFAT the hidden `._` files were listed, and so could be copied as items.
6. The state folder was readable by others.
7. A lock that could not be taken closed its file twice.
8. The download mark lost its time and source at a copy.
9. Undo of a move with replace between two disks stopped halfway: the moved file was in both places, and the old file stayed in the Trash. Nothing was lost. The test that found this was written because of the mutation sample.

After the first run of the black-box suite:

10. A pause during a hold stopped the run but gave no `paused` line (US-8/AC2). A pause with a resume right behind it could miss that line too. Every pause is told now.

Compile errors and faults in tests are not counted.

### Where I guessed

The list in DEVIATIONS.md. The ones that matter most for run 2 are 3, 4, 6 and 15.

### What is not proven, or weak

- The mutation score is 81 % on a sample. It is just above the target.
- KILL of the real program covers a move with a replace. For copy, merge and undo the stop is made inside the test process.
- No power cut was tried. The flushes are there, and their order is tested in memory.
- No network disk, no cloud folder and no real sleep was tried.
- The lines of `werfcore-test` are not in the coverage number (0 % there), because it runs as a process of its own. `ToolTests` runs every command, but the text output was only looked at by hand.
- While other programs hold a file, Werf waits up to 30 seconds. That time was not tested.
- `hdiutil` sometimes fails when many images are mounted at once. The tests now mount one at a time and try three times.
- The tests need `sandbox-exec`, which Apple calls deprecated.

## Run 4b, by hand (26 Dec 2026)

Claude Code as operator, no agent of the factory. `PreviewReader.unknown` no longer asks for a missing ending, and `Workspaces.pin` takes the text for one or for more. Tests in `Tests/app`: `us24_kinds` and `us34_folder_and_page_in_the_sidebar`; both failed before the change. The file `blob.qqq` of the reference pictures is no longer text, so its picture stays the same. The picture `workspace-new.png` was blank, because the test asked for the window under the list and not for the dialog. It is made again; the dialog itself was right.

## Run 5b, by hand (28 Dec 2026)

Claude Code as operator, no agent of the factory. The design review of run 5 named a hole, and a trial confirmed it: a crafted repository that says a part of it is elsewhere made `git status` start a program that the repository names, as soon as the folder was open with the column Git on. `GitCall.environment` now sets `GIT_NO_LAZY_FETCH=1` and an empty `GIT_ALLOW_PROTOCOL`. The test `fetchesNothing` in `ZipFileTests.swift` tries three ways (ssh, a program, a path); all three failed before the change.
