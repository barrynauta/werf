# Deviations and gaps

## Run 4b: the owner's answer on run 4

The owner looked at the choices of run 4 on 26 Dec 2026 (D31). They stand, but for two:

1. **A file with an ending that nobody knows** is tried as text. Only when it is no text, there is no preview.
2. **More than one pinned item** has its own text: "2 items are pinned in ...". The text for items that are already there had the same fault, and is repaired too.

## Run 4: different from the specs

| Spec | Built | Why |
|---|---|---|
| US-31/AC7: the section shows the tags that Finder has | Finder's favourites, the seven colours, and every tag that Werf has seen on a file | macOS has no open call for Finder's full list |
| THEME.md: the table of colours | two tokens more: the folder in the sidebar, and old and new lines | They were fixed colours before, and P7 asks for a token |
| THEME.md: colours for tags | the system colours of macOS | A tag must look as in Finder |
| NAVIGATION 6: the titles of the sidebar with the keyboard | reached with Left, or Up from the first line. Down from a line skips them | With Down on the titles too, the key counts of phases 1 and 2 would change |

## Run 4: choices where the specs were silent

The owner said yes to 2 to 8, 10 and 11, and changed 1 and 9 (run 4b).

1. **A file with an ending that nobody knows** has no preview. Text is tried only for a file without an ending.
2. **When the pane is narrow**, the column Tags goes after Kind and before Changed.
3. **A guarded folder that is only selected** shows no size, no rights and no number of items in Info and in the preview. Counting would make macOS ask.
4. **Tags of files in a guarded folder** are read only after the user opened such a folder.
5. **Going right past the right pane** brings the keyboard to the preview. The active pane stays the active one.
6. **When the right half of the lower area is closed**, its tabs go to the left half.
7. **A view that is picked while a folder still opens** is for the folder that opens.
8. **Identifiers that 5.9 does not name:** `sidebar:<section>:title`, `sidebar:workspaces:<n>:fold`, `rename.field` as before.
9. **"1 item is pinned" and "10 items is pinned"** both come from one text of texts.json. **This is a gap in the texts.**
10. **The plugin for Claude Code** has version 0.3.0, as Werf.
11. **Dates in Info and in the lists** follow the time zone and the language of the Mac.

## Run 3c: a program did not know its folder

Reported by the owner on 26 Dec 2026: the start hooks of Claude Code hung in a Claude tab in a folder below Downloads.

1. **Every program in a tab gets the name of its folder** in `PWD`, and so do the programs that Werf runs in the background. Before, a program had to find it by itself. Where macOS refuses to read the folder, zsh then says `.`, and pyenv 2.6.27 looks for its settings from `.` without end.
2. **Tested with `sandbox-exec`**, which refuses the reading as macOS does. The refusal of macOS for the real Downloads was not caught in a log.
3. **The access itself does not change.** With the setting for the access of terminal programs off, macOS can still refuse a program the contents of Downloads (A3).

## Run 3b: the repair of P1 and P2

Both came from the design review of run 3, by reading. Each was first shown with tests that failed on run 3.

1. **A list of changes that cannot be read is no empty list.** Before, one bad line or an unreadable `changes.jsonl` made Werf remove the earlier versions that it named. Now the unreadable part is set aside as `versions/unread-<id>.jsonl`, and no copy is removed while such a part is there. A later start that can read it brings its changes back.
2. **What is set aside is kept for 7 days**, or the number of days in the settings, as any earlier version. Until then an item that was deleted for good can still have a copy that only the unread part names. This is a choice: keeping too long for a week is better than losing a version.
3. **A list that could not be written**, as on a full disk, is written again at the next change and when Werf ends. If Werf crashes before that, the next start removes the newest copies.
4. **A paste loses its control characters**, except tabs and line ends, in every program in a tab. So a copied text with colours loses its escape characters.
5. **No text on the screen** says that a part of the list was set aside. The changes view then misses those lines. A text for it needs the owner.
6. **Not repaired, from the same review:** rules in the app instead of the core (NAT-04), no version in the state files (NAT-16), fixed sizes in views (NAT-19), the timer of 1 second (6.3), and no line in the log when access is widened (OWT-A09).

## Run 3: different from the specs

| Spec | Built | Why |
|---|---|---|
| 6.6: after a command, file events may say that nothing changed | Werf always compares the folder with its list | A missed event would hide a deleted file. The comparison of 20,000 items costs about 0.1 seconds |
| AD-14: SwiftTerm as a package | its sources stand in `Vendor`, without the Metal shader | The build of the package needs a tool that is not on every Mac with Xcode |
| 5.5: the helper in `Contents/Helpers` | there, and a second copy inside the plugin | Claude Code copies a plugin to a place of its own, and a path to the outside would then be wrong |
| NAT-20: light and dark | one set, dark | Themes belong to a later phase. The first set waits for the approval of the owner |
| AC8 of US-21 against SCREENS 7 | the two choices come after "Put Back" | The story wins over the screen. "Keep Mine" only takes the question away |

## Run 3: choices where the specs were silent

Each needs a yes or a correction.

1. **Time of a hook.** At most 1.35 seconds before a tool and 0.5 after it, so together below the 2 seconds of US-21/AC23. A copy that is not ready by then is not kept.
2. **Large folders.** Above 20,000 items nothing is copied before a command, as 6.6 says. Up to 150,000 items Werf still lists what a command changed, without an earlier version. Above that, and for the home folder or a disk without Full Disk Access, commands are not listed. The quiet line in the tab says that deleted files cannot come back.
3. **`look`** gives the selection of both panes that are in view.
4. **A plan is withdrawn** when Claude stops its question, or when its session ends. When only the connection breaks, it waits for the end of its time.
5. **Hooks of a program that is not Claude Code** get an answer and count for nothing.
6. **"Send to Claude"** brings the tab in front and leaves the keyboard where it was.
7. **Before and Now** stand in two columns.
8. **From the lower area** the key for the previous area goes to the right pane.
9. **A Claude tab whose session changed nothing** shows an empty changes view.
10. **A full disk** gives a line in the log when the run pauses, and one at its end.
11. **Only the yes needs a real click.** The button "Connect Claude" itself may be pressed by an access tool. It only shows what would happen.
12. **Cmd-Z right behind a change** waits at most half a second for the end of that change.
13. **Identifiers that 5.9 does not name:** `boat.item:<name>:takeOff`, `chg.row:<name>:mine` and `:old`, `ghost.plan.folder:<n>`, `ghost.plan.mark:<n>`, `conn.title`. `cmd.closeHalf` is there twice when the area is split, with the half before it.
14. **A window that is not in front** needs no extra click for lists and buttons drawn by Werf, but macOS uses the first click on the settings window to bring it forward.

## Run 2c: the repair of O6 and O7

1. **A finished item stays finished** when the journal cannot take its end line, as on a full start disk. The line is kept in memory and goes in before the next line, so no other item starts while it is missing. In the app the run then waits for room, as with a full target disk (4.10).
2. **The list of recent moves** that cannot be written comes from the journal, which then stays until the next start.
3. **An undo that cannot begin** is not used up. D21 still holds for an undo that did begin.
4. **A replaced item** goes back to its place when the journal cannot say where it went. If that fails too, it is named.
5. **A line of the journal** that is written for a part is cut off again. A real full disk (APFS and ExFAT) never gave such a part in the tests, so this is a precaution.
6. **"Paused: {disk} is full"** names the start disk when Werf's own folder has no room, not the target.
7. **"Empty Trash" is a run in the queue** (6.11, 6.13). Quit asks first and eject waits. It waits only for work on the same items, and no other work waits for it. It cannot be undone, as before.
8. **Five new texts, approved by the owner on 24 December 2026** and added to step 4: `queue.emptying` "Emptying the Trash", `status.emptying` "Emptying the Trash: {done} of {n}", `quit.titleEmptying` "Werf is still emptying the Trash", `quit.bodyEmptying` "{what}: {done} of {n} items deleted.", `quit.explainEmptying` "If you quit now, what is not deleted yet stays in the Trash." The texts about copying would be wrong there.
9. **Not solved:** with no room at all for a journal, "Empty Trash" itself is refused with "the disk is full", because nothing is changed without a journal. Finder can then still empty the Trash.

## Run 2b: choices of the repair round

1. **The text for a damaged journal** is `data.broken` of texts.json, with "unfinished work" for `{what}`. texts.json has no word for it. Several damaged journals give one notice with all names.
2. **`recover` of the tool** ends with 0 when a journal was damaged, and names the kept file on stderr. An item of a run whose recovery failed has `found: untouched` and the reason.
3. **The left pane stays closed too** at a start without Full Disk Access when its folder is one that macOS asks about. It opens after a click. Before, only the right pane did that.
4. **What Werf does not touch before a click:** Desktop, Documents, Downloads, all of Library, every other disk, and the cloud drives. A place there counts as present, unless its disk is gone. The Trash of another disk is counted after that disk was opened.
5. **What it still does by itself at a start:** it asks whether the folders of cloud drives exist, lists `~/Library/CloudStorage`, and reads Finder's own lists and `~/.Trash`. The seen first start did the first two of these on the main thread before it froze, and no question came of them. Recovery reads the folders of a run that a crash stopped, for the user had asked for that run.
6. **A link that leads to a protected folder through a second link** is not recognised before a click.
7. **Folder sizes** of a folder that holds an unopened protected folder stay empty.
8. **Names of other disks** come from their mount point, for only that can be known without asking the disk. Two disks with one name show as "Name" and "Name 1".
9. **A disk that hangs after it answered once** can keep the Trash on "counting..." until it answers. The rest of the window goes on.

## Run 2: built in another way than the specs name

| What | Why |
|---|---|
| Lists, tabs, places and the one bar are own AppKit views, not `NSTableView` or `NSOutlineView` | One view draws rows, ghost files, both strengths and the selection, with a fixed cost for 100,000 items. Each row is there for VoiceOver with its name and parts. |
| Phases 2 to 5 | build.yaml leaves them out. Their buttons, menus and settings are not shown. |
| A screen reader check by a person, the restore test, five minutes idle, one hour of use | They stay with a person (E4). |

## Run 2: choices where the specs were silent

Each needs a yes or a correction.

1. **Titles of the menus.** texts.json has no key for File, Edit, View, Go, Window and Help. They are fixed English words in the code.
2. **Notices** stand above the status line, at most three; the rest folds.
3. **One failed item** gives a notice. Several, or skipped ones, give the list "x of n items are done".
4. **An item that changed while its ghost file is shown** counts as skipped, with the reason "it has changed since".
5. **The Trash in a pane** is a list of all Trash folders, not a folder. You can look, take out and delete there, not add or make.
6. **Letters, Enter, Space and the arrows** work on files only when the keyboard is in a pane.
7. **At the first start** the left pane shows Home and the right one Downloads. Werf does not read a protected folder by itself without Full Disk Access, because macOS would ask a question. It shows the folder after a click. Run 2b made this hold for watching, sizes, places and the Trash too.
8. **Finder's last list** of favorites is kept in `state/finder.json`, for US-5/AC10.
9. **"Delete Now"** is left out of undo. Cmd-Z then takes back the action before it.
10. **The switch of the search** between folder and whole Mac is one button, `bar.scope`. The line "Search the whole Mac" under no results is a `bar.line`.
11. **Identifiers that 5.9 does not name:** `rename.field`, `sidebar:trash`, `quicklook.text`, `places:more`, `left:pane.closeTab:<n>`, `settings:places:<n>`. Lines in a menu have the key of their text; for "Hide" and "Show" of a section that key is there once per section, with another label.
12. **A web page, a mail and an SVG picture** are shown as text in Werf's own Quick Look window, for Quick Look of macOS could load parts from the internet.
13. **An app that delivers nothing for 30 seconds** has given up.
14. **`logOut` in the test build** shows the same question as macOS would cause. macOS itself is not told to wait, for only it can start that.
15. **Back and Forward** stand once in the toolbar (SCREENS SC1), but 5.9 names them per pane. They carry the name of the active pane: `left:back` or `right:back`. **This is a gap in the specs.**
16. **"For all"** is about the clash that is shown and the ones that still wait for a choice. A choice made before stays.
17. **"Finish and then quit"** opens the queue, where `msg.quitting` stands.
18. **The one bar** starts at the toolbar and is so low that a filter leaves the first row of the list free.

## Run 1: not built then

| What | Now |
|---|---|
| The real Trash of macOS | built in run 2 |
| Events of the file system, versions of the data files, the log folder | built in run 2 |
| Versions of a file (`save`, `changes`), zip steps | phases 3 to 5 |
| `setTags` as an operation of its own | phase 2 |
| A mark for a target that is hidden or in the Library (6.10) | the ghost line shows the real folder of a link; there is no text for a hidden folder |

## Run 1: choices where the specs were silent

The owner confirmed these (FD14), except 12 and 16. D22 changed those two, and run 2 follows D22.

1. **Refused.** A refusal prints `{"type":"refused","reason":...}` on stdout and a message on stderr, with exit code 1. The specs give the code, not the line.
2. **Outside the root** is `noAccess` with detail `outsideRoot`. There is no error code for it.
3. **`detail`.** Many causes share one code of 4.10. An extra field `detail` names the exact one, for example `alreadyThere`, `intoItself`, `driveGone`.
4. **A disk that is pulled out** gives `failed`, `gone`, `driveGone`. The code `driveUnavailable` is only for a place that is not there in 4.10. `recover` does use it for an item that waits for its disk.
5. **A skip that the user chose**, and a source folder that stays after a merge, have state `skipped` with reason `nameClash`.
6. **Below a merge**, pairs of folders are merged too when `all` is a choice that is not offered for them. Files still need a choice.
7. **`undo` that cannot start** is `undoImpossible`. A run after `quit` is `cancelled` with detail `quitting`.
8. **`trash empty` without `--confirm`** asks, and ends with 1. The next `--confirm` deletes only what was asked about.
9. **`moves put-back`** also takes the id of a run. In a session `putBack` prints its plan and runs it at once.
10. **`pause`, `resume`, `cancel` and `continue`** without a run id mean the run that works now. Commands wait for a hold that is on its way.
11. **`path` in a `call` line** is where the item is after the call. For `delete` and `trash` it is the item that goes.
12. **The undo of a merge** makes the removed folders again, without their old dates and tags.
13. **An undo is in the list of recent moves** as a move of its own.
14. **The first journal line, the list of moves and the removal of the journal** are numbered calls too. In a session the journals go at the end, without a number.
15. **exFAT and FAT.** macOS keeps tags there in a hidden file `._name`. It is not shown as an item while `name` is there, because macOS moves and deletes it along. The specs do not mention it.
16. **Rights on exFAT.** That disk has none, so `notKept` names `rights` for every item whose rights are not those of the disk.
17. **A stop is checked before the run.** The same run is done in memory first, to know whether the number exists. This is only for `--stop-after` and `pauseAt`.
18. **An empty file on exFAT** has no lasting id. It is known by name, size and date (FD6). Two empty files made in the same 10 ms could be taken for each other.
