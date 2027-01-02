# Werf: screens (step 4, build phase 1)

Status: approved by Barry (designer), 23 Dec 2026. Build phase 1 only, the file manager (ARCHITECTURE.md 8.1). Drafted by AI from the approved steps 1 to 3 and the mock-up that the owner approved.

- **Look:** [mockups/main-window.html](mockups/main-window.html), theme Harbour. This file does not draw it again. It says what each part does, which texts it has, and where phase 1 differs. Colours and sizes: [THEME.md](THEME.md).
- **Texts:** every visible text has a key in [texts.json](texts.json); the list with places is [TEXTS.md](TEXTS.md). `cmd.*` means all commands.
- **Keys and routes:** [NAVIGATION.md](NAVIGATION.md). **Shared behaviour:** [PATTERNS.md](PATTERNS.md), P1 to P9. **Sketches:** [wireframes/](wireframes/README.md).
- Everything is new. There is one user and no roles. "Core call" names the part of ARCHITECTURE.md that does the work.

Traces to: US-1 to US-14, D10, D13, D15, D16, D17. Baseline: STD-01 to STD-04, STD-06, STD-07, STD-14; NAT-01, NAT-13, NAT-19.

## 1. What phase 1 leaves out of the mock-up

| Part of the mock-up | Comes in phase | In phase 1 |
|---|---|---|
| Switch between icons, list and columns | 3 | list only; the buttons Quick Look and Hidden files stand there |
| Button for the lower area; terminal, Claude, preview | 2, 3 | no button, no area |
| Boat with "Launch" | 2 | the Trash stands at the bottom of the sidebar (U4) |
| Claude sessions and Tags in the sidebar | 2, 3 | left out, also from the list of sections |
| "ask Claude" in the field, `?` in the one bar | 5 | "Find a file or go to a folder"; a `?` is ordinary text |
| Compare button and marks on the divider | 4 | a plain divider that resizes |
| Lens buttons Size, Age, Git | 4 | the right end of the status line has "Recent Moves" and the running copy |
| Marks for "changed since your last visit" and "Claude is writing" | 4 | left out |
| Ducks in an empty folder and next to a long copy | 4 | an empty folder shows only its text; a long copy shows a plain bar. The duck in D3 is a still picture and is there from phase 1 |
| Other themes, own picture, comfortable rows | 3 | Harbour with compact rows |
| "Put on the boat", Get Info, Ask Claude, Open in Warp in the right-click menu | 2, 3, 5 | left out |

Nothing is shown grey because a later phase will fill it (P2).

## 2. Where the mock-up and the approved texts differ

The text wins in each row.

| # | Mock-up | Approved text, and what is built |
|---|---|---|
| 1 | Enter opens a folder or shows a file | Enter renames; a double click or Cmd-Down opens (WRF-R81) |
| 2 | A double click on a file shows Quick Look | it opens in its default app (WRF-R81) |
| 3 | Every F5, F6 and drag to the other pane shows ghost files | only at a name clash, above 10 items, or when the second pane was hidden (WRF-R73) |
| 4 | Enter replaces existing files without a choice | Enter waits until every clash has a choice (WRF-R31) |
| 5 | Going to another folder drops the open plan | the plan stays open, but Enter does not run it out of view (US-6 AC22) |
| 6 | Columns Name, Size, Changed; "Today" without a time | Kind is shown as well (WRF-R60), and dates have a time (US-14 AC12) |
| 7 | Downloads is sorted by date changed | by date added (WRF-R81) |
| 8 | The path shows only the last four parts, and an external disk as part of Macintosh HD | the path starts at the disk itself (WRF-R62). What does not fit is behind a button with three dots |
| 9 | Search starts by itself, only when nothing matches, always on the whole Mac | "Find in files" is always a line under the matches, runs when picked, and starts with the open folder (WRF-R71, WRF-R86) |
| 10 | The inactive list is at 80% strength | 70% (WRF-R04). This keeps enough contrast, see THEME.md |
| 11 | The sidebar's lower half has too little contrast: down to 3.6 to 1 on the chosen row, where the approved minimum is 4.5 to 1 | the blue layer over the waves is stronger, 70% in place of 55% (WRF-R79). The look stays, a little darker |
| 12 | Missing: Trash, shared locations, recent documents, eject, hidden files, Quick Look button, new and closed tabs, recent moves, pause and cancel of a copy | added below (WRF-R10, WRF-R11, WRF-R28, WRF-R30, WRF-R37, WRF-R66, WRF-R90) |

Folders stand above the files in every order, as in the mock-up (WRF-R81, U2).

## 3. Screens

### SC1 Window

- **Purpose:** the frame around everything. Werf has one window; only Settings (SC9) and Quick Look (SC8) stand apart.
- **Reached from:** starting Werf, or a click in the Dock when the window was closed. Sketch: [window-phase-1.svg](wireframes/window-phase-1.svg).

| Element | Text key | Notes |
|---|---|---|
| Back, Forward | `cmd.back`, `cmd.forward` | history of the tab in front; grey when there is nothing |
| Quick Look, Hidden files | `cmd.quickLook`, `tool.hidden.aria` | in place of the view switch; Hidden files shows on or off |
| Field that opens the one bar | `bar.openField` | with the key ⌘K in it |
| Sidebar, Places, Second pane | `tool.sidebar.aria`, `tool.places.aria`, `tool.secondPane.aria` | filled when on (P6); pointing shows the name and the key |
| Places row | `places.row.aria`, `places.home` | buttons with the folder name; the open folder is marked. What does not fit is behind a button with three dots |
| Status line, left | `status.items`, `status.selected`, `status.hidden`, `status.sortedAdded` | |
| Status line, right | `cmd.recentMoves`, `status.copying`, `status.moving`, `status.paused`, `status.waiting` | a click on the copy opens SC6 |

| State | What the user sees | Text keys |
|---|---|---|
| First start | left pane Home, right pane Downloads; sidebar, places and second pane on; a notice when Full Disk Access is missing | `msg.firstStart`, `common.openPrivacy` |
| Later starts | the areas, sizes, tabs and folders of the last time | |
| After a crash | D6 over the window | |
| Own data not readable, newer or in conflict | a notice; Werf runs with what it has | `data.broken`, `data.newer`, `data.conflict`, `data.notSaved`, `data.kind.*` |
| A place is missing | the button stays, struck through, with a warning mark | `places.missing.aria`, `places.missing.help` |
| Closed window | copies go on; the Dock brings it back | |

| Action | Core call | Next |
|---|---|---|
| Click a place | I1 `list` | the active pane shows the folder |
| Drop items on a place | Planner, queue | runs at once, or SC5 in a new tab in the other pane |
| Drop a folder between two places, or "Add to Places" | I2 `save(places)` | the button is there; `places.added`, `places.already`, `places.onlyFolders` |
| Drag a place, or `cmd.earlier`, `cmd.later` | I2 `save(places)` | new order |
| `cmd.remove.place` | I2 `save(places)` | `places.removed` |
| Drag an edge; double click on it | I2 `save(window)` | new size, or the size of the first start; on the divider equal panes |
| Close the window | none | Werf goes on |
| Quit | queue | ends, or D1 |

**Sizes.** First window 1280 by 800, smallest 780 by 480 points. In a narrow window the sidebar gives way first, to 160, then the panes, to 280 each.

### SC2 Pane

- **Purpose:** one folder as a list. Two panes, each with its own tabs, path, selection and history.
- **Reached from:** always there; the second one with Cmd-\\.

| Element | Text key | Notes |
|---|---|---|
| Tabs | folder names; `pane.newTab.aria`, `pane.closeTab.aria` | the row shows from two tabs on, so one folder looks as in the mock-up |
| Path | `pane.path.aria`, `pane.pathMore.aria` | from the disk to the folder. The last part is bold when the pane is active |
| Filter chip | `pane.filter`, `pane.clearFilter.aria` | only while a filter is active |
| Column headers | `col.name`, `col.size`, `col.changed`, `col.kind`, `col.added`, `col.created` | click sorts, second click reverses; an arrow shows the order. Folders stay above the files. A right-click chooses the columns |
| Row | name, size, dates, kind; `item.counting`, `item.today`, `item.yesterday` | cloud mark for `item.onlineOnly.aria`, lock for `item.locked.aria` |
| Name field | `rename.field.aria` | in the row itself; the part before the extension is selected |

The columns give way from the right: Created, Added, Kind, Changed, then Size. The name always stays.

| State | What the user sees | Text keys |
|---|---|---|
| Loading | the old folder for at most half a second, then the text; names come first, sizes later | `common.loading` |
| Empty | one line | `pane.empty`, `pane.hiddenOnly` |
| Filter without a match | one line | `pane.noMatch` |
| Active, inactive | yellow line and bold title; the other list at 70% strength | |
| Folder that macOS asks about, at the start | one line in place of the list; a click in the pane opens the folder, and macOS asks then. What was allowed opens by itself at the next start (D48) | `msg.notOpened` |
| Folder protected by macOS | the old folder stays; a notice with a button | `msg.noAccess`, `common.openPrivacy` |
| No rights | the old folder stays | `msg.noRights` |
| Folder deleted, or disk gone | the nearest folder that exists, else Home; also for Back, a tab at the start, and the second pane when it comes back | `msg.folderGone`, `msg.diskGone` |
| The Trash (see SC3) | the items of all Trash folders; New, Paste, Rename, Duplicate and Move to Trash are grey. As the target of F6 or a drop it does Move to Trash; a copy into it is refused with `trash.noNew` | `trash.name`, `trash.paneEmpty`, `trash.noNew` |
| Name refused | the field stays open with the reason under it; Esc keeps the old name | `name.taken`, `name.slash`, `name.empty`, `name.dots`, `name.long` |

**Right-click menu.** On empty space: `cmd.newFolder`, `cmd.newTextFile`, `cmd.newMarkdownFile`, `cmd.paste`. On items: `cmd.open`, for a folder `cmd.openNewTab` and `cmd.openOtherPane`, `cmd.openWith` (its last line is `cmd.openWithOther`), `cmd.quickLook`; `cmd.copyAcross`, `cmd.moveAcross`; `cmd.rename`, `cmd.duplicate`, `cmd.cut`, `cmd.copy`, `cmd.paste`, `cmd.copyPath`; for a folder `cmd.addPlace`, `cmd.addFavorite`; `cmd.share`, `cmd.showInFinder`; `cmd.trash`, `cmd.deleteNow`. On a disk without a Trash, `cmd.trash` is not in the menu. Rename is grey for more than one item.

| Action | Core call | Next |
|---|---|---|
| Open a folder; open a file | I1 `list`; macOS opens it | the pane shows it; the file's app, or `msg.noProgram` |
| Copy or move across (F5, F6), drag, paste | Planner, queue | runs and says `msg.copied` or `msg.moved`; or SC5 |
| The same folder, or a folder into itself | Planner refuses | `msg.alreadyHere`, `msg.intoItself` |
| New item | plan `makeFolder`, `makeFile` | the item is there with its name open: `name.newFolder`, `name.newText`, `name.newMarkdown`; else `name.failed` |
| Rename, Duplicate | plan `rename`, `duplicate` | `msg.renamed`, `name.renameFailed`; `name.copy` |
| Copy Path | clipboard | `msg.pathCopied` |
| Share | the share menu of macOS | nothing is sent by Werf |
| Move to Trash | plan `trash` | `msg.trashed`; what stayed is in D7. For items on a disk without a Trash, the key and a drop on the Trash change nothing and give `msg.noTrash` |
| Delete Now | plan `deleteNow` | D2 |
| Undo | UndoStack | `msg.undone`, `msg.undoNothing`, `undo.failed`; D4 for a copy on a disk without a Trash; `undo.replacedGone` when the run had replaced an item there, in D4 or else as a notice after the undo; D7 with `undo.part` when something stayed |
| No selection | none | `msg.selectFirst`, `msg.nothingToPaste` |
| Drag out to another app | macOS | `msg.downloading` while an online only file comes in, `msg.downloadFailed` when it does not |
| Drop from another app | queue, 6.12 | the items, or `msg.nothingArrived`, `msg.notAFile` |

### SC3 Sidebar

- **Purpose:** places that Finder and the Mac already know, and the Trash.
- **Reached from:** on at the first start; Option-Cmd-S.

| Element | Text key | Notes |
|---|---|---|
| Section titles | `side.favorites`, `side.devices`, `side.shared`, `side.cloud`, `side.recent` | in this order, see U3. An empty section is not shown, except Favorites and Recent |
| Recent | `side.recentEmpty` | folders first, then documents, each with its own icon |
| Eject | `side.eject.aria` | behind each disk that can be ejected |
| Trash, fixed at the bottom | `trash.name`, `trash.size`, `trash.emptyButton` | does not scroll away; a small barrel, closed when the Trash is empty and open with paper when it is not (D19); Empty is grey when the Trash is empty, while it is counted and when it cannot be read (U4) |

| State | What the user sees | Text keys |
|---|---|---|
| Favorites not readable | the last list with a line under the title; or, never read before, a hint | `side.favoritesOld`, `side.favoritesNone` |
| Recent documents not readable | the folders, and a line | `side.documentsUnreadable` |
| Cloud drive not available | the name dimmed, with a word behind it | `side.driveUnavailable`, `side.driveUnavailable.help` |
| Trash counting, empty, unreadable | a word in place of the size | `trash.counting`, `trash.empty`, `trash.unreadable` |
| All sections hidden | the empty sidebar with the Trash; a right-click brings sections back | `cmd.showSection` |

| Action | Core call | Next |
|---|---|---|
| Click a line | I1 `list` | the active pane shows it |
| Drop on a folder, a disk or a drive | Planner, queue | as on a place |
| Drop items on the Trash | plan `trash` | `msg.trashed` |
| Drop a folder between two favorites, on the title or below the list | I2 `save(favorites)` | a line shows the spot; `side.favoriteAdded`, `side.favoriteAlready`, `side.favoriteOnlyFolders` |
| Right-click on a favorite | I2 `save(favorites)` | own: `cmd.remove.favorite`, `cmd.earlier`, `cmd.later`, then `side.favoriteRemoved`; Finder's: `cmd.fromFinder`, grey |
| Right-click on a title or on empty space | I2 `save(window)` | `cmd.hideSection`, `cmd.showSection`, `side.sectionHidden` |
| Eject | macOS, 6.13 | `side.ejected`, or `side.ejectBusy`, `side.ejectPlan`, `side.ejectOther` |
| Click the Trash; Empty | I1 `listTrash`; plan `emptyTrash` | SC2 with the Trash; D3 |
| Drag an item out of the Trash | plan `move`, also to another disk (6.13) | it is in the folder where it was dropped |

### SC4 One bar

- **Purpose:** filter, go to a folder, run a command, find in files.
- **Reached from:** Cmd-K, typing in a pane, a click on the field, Cmd-Shift-G (with `/`), `cmd.findInFiles`.

| Typed | Lines shown | Text keys |
|---|---|---|
| nothing | three starters | `one.placeholder`, `one.start.folder`, `one.start.command`, `one.start.find` |
| text | the list in the pane is filtered at once; the bar says how many match, and always offers the search | `one.matches`, `one.findFor` |
| text without a match | says so, and offers the search. The list itself then shows `pane.noMatch` | `one.noMatch`, `one.findFor` |
| `/` and a path or name | folders from places, favorites, recent folders and the typed path | `one.go`, `one.noFolder` |
| `>` and a part of a command | commands with their key | `one.noCommand` |

**Results of "Find in files"** take the place of the lines. Above them: `one.scope.folder` or `one.scope.mac`, `one.kind` (`one.kind.*`) and `one.date` (`one.date.*`). A row has the name, the cloud mark where it holds, and `one.hitName` or `one.hitText`.

| State | Text keys |
|---|---|
| Searching, at most 10 seconds | `one.searching` |
| More than 200 found | `one.more` |
| Nothing found | `one.nothingFolder` with the line `one.searchMac`; on the whole Mac `one.nothing` |
| Disk not in the index; no answer | `one.notIndexed`; `one.noAnswer` |
| Search in a cloud drive | `one.onlineNote` |
| The file is gone at Enter | `one.fileGone`; the pane keeps its folder |

| Action | Core call | Next |
|---|---|---|
| Enter on text | filter in memory | the bar closes, the filter stays |
| Enter on "Find in files" | I7 Spotlight | the results |
| Enter on a result, or on a path that is a file | I1 `list` | its folder in the active pane, the file selected |
| Enter on a folder; on a command | I1 `list`; the command | the bar closes |
| Esc | none | the bar closes and the filter ends |

### SC5 Ghost files

- **Purpose:** show what a copy, a move or a "Put back" would do, before it happens.
- **Reached from:** SC2, SC1 or SC3 by the rule of WRF-R73; SC7 "Put Back", always. Sketch: [clash-choice.svg](wireframes/clash-choice.svg).
- **Look:** as in the mock-up: dashed rows in the target, what leaves is struck through in the source, and one line at the bottom, here called the ghost line.

| Element | Text key | Notes |
|---|---|---|
| Ghost rows | `ghost.row.new`, `ghost.row.clash`, `ghost.row.replaces`, `ghost.row.skipped`, `ghost.row.keepBoth`, `ghost.row.merge`, `ghost.row.changed` | the word stands in the size column; a click on it gives the choices |
| VoiceOver | `ghost.row.aria`, `ghost.row.leaving` | |
| Ghost line | `ghost.copy`, `ghost.move`, `ghost.putBack`; `ghost.replaces`, `ghost.toTrash`, `ghost.skipped`, `ghost.download`, `ghost.linkTarget` | one sentence; parts that are 0 are left out |
| Second line, only with clashes | `ghost.choose`, `ghost.current`, `ghost.replace`, `ghost.skip`, `ghost.keepBoth`, `ghost.merge`, `ghost.compare`, `ghost.forAll` | one clash at a time. A choice goes on to the next one without a choice |
| Buttons | `ghost.go`, `ghost.cancel` | "Make it real" is grey until every clash has a choice |

| State | What happens | Text keys |
|---|---|---|
| No clash | one line, Enter runs | |
| Clash inside a folder that merges | the second line names it with its path in the folder | `ghost.current` |
| Disk without a Trash | a warning appears as soon as "Replace" is chosen, before Enter | `ghost.noTrash` |
| Folder that cannot be replaced | "Replace" is left out, and one line says why (D21) | `ghost.folderNoTrash`, `ghost.sourceInside` |
| An item changed meanwhile | the row says so; Enter skips it and D7 lists it | `ghost.row.changed`, `ghost.allChanged` |
| Out of view | the line stays. Enter only shows the ghost files again and runs nothing | `ghost.outOfView` |
| Another change is asked for | refused until this plan is decided | `msg.planOpen` |

| Action | Core call | Next |
|---|---|---|
| Enter, or "Make it real" | queue accepts the plan (6.1) | the files are real; a message; D7 when something was left |
| Esc, or "Cancel" | plan cancelled | nothing has changed |
| Compare | I1 `read` | D5 |

### SC6 Copies and Moves

- **Purpose:** see, pause and cancel what runs. A small panel above the status line.
- **Reached from:** the running copy in the status line, `cmd.queue`. Sketch: [queue-download.svg](wireframes/queue-download.svg).

| Element | Text key |
|---|---|
| Title | `queue.title` |
| Row per run | `queue.copy`, `queue.move`, `queue.progress`, `queue.left`, `queue.now` |
| Buttons per run | `queue.pause`, `queue.goOn`, `queue.cancel` and their `.aria` texts |

| State | Text keys |
|---|---|
| Nothing runs | `queue.empty` |
| Waiting; paused; stopping | `queue.waiting`; `queue.paused`; `queue.stopping` |
| An online only file comes in first | `queue.downloading` |
| Disk full | `queue.pausedFull`; the status line shows a warning mark too |
| Finishing before quitting | `msg.quitting`; new work is refused with the same text |

Actions: Pause, Go On and Cancel go to the OperationQueue. After Cancel: `queue.cancelled`; finished items stay and can be undone. A run without problems disappears from the list; one with problems opens D7. When Werf is not in front and the run took more than 10 seconds, macOS shows `note.done` or `note.paused`; a click on it opens Werf with this panel.

### SC7 Recent Moves

- **Purpose:** find a wrong move back, also days later. A panel over the panes, in the look of the panel "What Claude changed" in the mock-up.
- **Reached from:** the status line, the menu Go, Option-Cmd-Z. Sketch: [recent-moves.svg](wireframes/recent-moves.svg).

| Element | Text key |
|---|---|
| Title, line under it, filter | `moves.title`, `moves.intro`, `moves.filter` |
| Columns | `moves.when`, `moves.what`, `moves.item`, `moves.from`, `moves.to` |
| Values | `moves.kind.copy`, `moves.kind.move`, `moves.kind.rename`, `moves.kind.trash` |
| Buttons for the chosen row | `moves.show` (also Enter or a double click), `moves.putBack` |
| Foot | `moves.emptyButton`, `common.close` |

One action of the user is one row, for example "200 items"; it opens to the items. "Put Back" works on the row or on one item.

| State | Text keys |
|---|---|
| Empty | `moves.empty` |
| Cannot be put back | `moves.notNow` with a reason; nothing changes |
| The item is not where Werf left it | `moves.cannotShow` |

Actions: a click selects the row and shows the item in the active pane behind the panel (WRF-R90); Enter also closes the panel. "Put Back" closes the panel and opens SC5. "Empty List" opens D8. Source: `moves.jsonl` (5.3).

### SC8 Quick Look

- **Purpose:** look at a file without opening it. The floating window of macOS itself.
- **Reached from:** the space bar, the toolbar, the right-click menu. Space or Esc closes it; the arrow keys go to the next file.

| State | What the user sees | Text keys |
|---|---|---|
| A file that the Mac can show | the preview of macOS | |
| Only online | icon, name, size and date; nothing is downloaded | `look.onlineOnly` |
| Web page or mail file | its text, in Werf's own panel of the same size | `look.asText`, `look.cut` |
| No preview | icon, name, size and date | `look.none` |

### SC9 Settings

- **Purpose:** change how Werf works. The standard Settings window of macOS, Cmd-comma. Each change counts at once; there is no Save button.
- **Tabs:** `set.tab.general`, `set.tab.sidebar`, `set.tab.lists`, `set.tab.keys`.

| Tab | Settings | Start value |
|---|---|---|
| General | `set.ghost` with `set.ghostUnit` and `set.ghost.help`; `set.notify`, with `set.notify.refused` when macOS does not allow it; `set.movesDays` with `set.days`; Full Disk Access (`set.access.on`, `set.access.off`, `common.openPrivacy`); `set.dataFolder`, `set.dataShow` | 10 items (0 to 2000); on; 30 days (1 to 365) |
| Places and Sidebar | `set.placesList` with `set.placeAdd`, order and remove; `set.sections`; `set.recentCount` | places of WRF-R07; all sections on; 10 (0 to 50) |
| Lists | `set.columnsStart`; `set.sizes` | Name, Size, Changed, Kind; on |
| Keys | `set.keys.search`; a table `set.keys.action`, `set.keys.key`; `set.keys.reset` | NAVIGATION.md section 3 |

| State | Text keys |
|---|---|
| Number out of range: the old value comes back | `set.number` |
| Recording a key; no key | `set.keys.type`; `set.keys.none`, `set.keys.remove.aria` |
| Key refused: the old key stays | `set.keys.taken`, `set.keys.macos`, `set.keys.letter` |

Core call: `UserData` checks and saves (I2). F5, F6 and Tab can be changed too. **Share Log** (menu Help) opens the save panel of macOS with `log.about`; on failure `log.failed`. **Werf Guide** (menu Help) opens the guide on GitHub in the browser, and **About Werf** (menu Werf) is the window of macOS with the version (D48).

## 4. Dialogs

D1 to D4 and D8 are plain macOS alerts. D5 to D7 are panels in the look of SC7. Which button Enter presses is in P3.

| Dialog | Shown when | Texts | Buttons and what they do |
|---|---|---|---|
| D1 Quit while copying ([sketch](wireframes/quit-running.svg)) | quit, log out or shut down while a run is in the queue; again when the disk gets full after "Finish", and when the user quits once more after "Finish", so that Cancel can still keep Werf open | `quit.title`, `quit.titleMove`, `quit.body` per run, `quit.explain`, `quit.full`; while the Trash is being emptied `quit.titleEmptying`, `quit.bodyEmptying`, `quit.explainEmptying` | `quit.finish`: no new work, ends when all is done. `quit.now`: stops as a cancel does (6.11). `common.cancel`: Werf goes on |
| D2 Delete Now | `cmd.deleteNow` | `delete.title`, `delete.body`, `delete.bodyNoTrash` | `delete.go`: deletes for good. `common.cancel` |
| D3 Empty the Trash ([sketch](wireframes/empty-trash.svg)) | `trash.emptyButton`, `cmd.emptyTrash` | `empty.title`, `empty.body`, `empty.disks` | `empty.go`: deletes only what was counted, then `empty.done`, or D7 with `empty.left`. `common.cancel` |
| D4 Undo a copy without a Trash | Cmd-Z after a copy to such a disk | `undoCopy.title`, `undoCopy.body`, and `undo.replacedGone` when an item was replaced | `undoCopy.go`. `common.cancel` |
| D5 Compare ([sketch](wireframes/compare.svg)) | "Compare" in SC5 | `compare.title`, `compare.new` or `compare.newMove`, `compare.old`; rows `compare.size`, `compare.changed`, `compare.created`, `compare.folder`; marks `compare.newer`, `compare.larger`, `compare.same`; `compare.noContents` | the choices of SC5 for this item, then back to SC5. `common.close`: the choice stays open |
| D6 Not finished ([sketch](wireframes/recovery.svg)) | first start after a crash or a stop by macOS, once; and again at the start that finishes what waited for a disk | `recover.title`, `recover.body`, `recover.waitDisk`; per item `recover.state.*` | `common.show`: the item in the active pane. `result.copyList`. `common.ok` |
| D7 Result with problems | a run or undo ends and items were left | `result.title`, `result.left`, `undo.part`, `empty.left`; per item a `reason.*`; `common.moreItems` | `common.show`, `result.copyList`, `common.ok` |
| D8 Empty the list of recent moves | "Empty List" in SC7 | `forget.title`, `forget.body` | `forget.go`. `common.cancel` |

One failed item needs no panel: the notice `msg.itemFailed` names it with its reason, for each kind of run that has no text of its own. `msg.attributes` tells what a disk could not keep.

## 5. Chosen by AI, can be changed

| # | Choice |
|---|---|
| 1 | First start: Home on the left, Downloads on the right |
| 2 | The row of tabs shows from two tabs on |
| 3 | When the list is sorted by a column that is not shown, the status line says so. So Downloads keeps the approved columns |
| 4 | While a clash waits, Option with a letter chooses: R, S, K, M, C, and A for all (04-r1 V1) |
| 5 | Enter on ghost files that are out of view shows them again |
| 6 | Area key: Ctrl-Cmd-Down and Ctrl-Cmd-Up |
| 7 | Quick Look and Hidden files stand where the view switch comes later |
| 8 | Recent Moves has Option-Cmd-Z and a button in the status line |
| 9 | A question about deleting for good has Cancel under Enter; Cmd-Backspace says yes |
| 10 | Messages go away by themselves after 4 seconds; problems stay until closed (P1) |
| 11 | "Changed" stays the name of the column for the date modified, as in the mock-up |
| 12 | Emptying the list of recent moves asks first |
| 13 | A new file or folder can be undone too; it then goes to the Trash; on a disk without a Trash it stays, with `undo.failed` and `reason.noTrash`. WRF-R32 does not name it, but otherwise Cmd-Z would undo the action before it |
| 14 | Copy and move to the other pane, and Add to Favorites, are also in the right-click menu, as in the mock-up |

## 6. Criteria mapped to screens

US-7 (23 criteria) is a story of the core and is tested without a window. What the user sees of it is in D6, D7 and SC6. "none" means that a criterion is measured or tested without a screen.

| Story | Criteria | Screen | Element or state |
|---|---|---|---|
| US-1 | AC1 | SC2 | Downloads sorted by date added, below the folders, `status.sortedAdded` |
| US-1 | AC2 | SC1 | drop on a place, runs at once |
| US-1 | AC3 | SC3 | drop on a favorite |
| US-1 | AC4 | SC1 | drop on a place on another disk |
| US-1 | AC5 | SC5 | new tab in the other pane, clash marked |
| US-1 | AC6 | SC5 | new tab in the other pane, 11 ghost rows |
| US-1 | AC7 | SC2 | Undo, `msg.undone` |
| US-1 | AC8 | SC3 | section Cloud drives |
| US-1 | AC9 | SC2 | cloud mark on the row |
| US-1 | AC10 | SC3 | cloud drive not available |
| US-1 | AC11 | SC1 | `msg.alreadyHere` |
| US-1 | AC12 | SC5 | second pane comes back with ghost rows |
| US-1 | AC13 | SC1 | `msg.intoItself` |
| US-2 | AC1 | SC4 | results, `one.hitText` |
| US-2 | AC2 | SC4 | switch `one.scope.mac` |
| US-2 | AC3 | SC4 | menus Kind and Changed |
| US-2 | AC4 | SC4 | Enter on a result |
| US-2 | AC5 | SC4 | line `one.findFor` under the matches |
| US-2 | AC6 | none | connection monitor |
| US-2 | AC7 | SC4 | `one.notIndexed` |
| US-2 | AC8 | SC4 | `one.noAnswer` |
| US-2 | AC9 | SC4 | `one.nothingFolder`, `one.nothing` |
| US-2 | AC10 | SC4 | text is shown and searched as typed |
| US-2 | AC11 | SC4 | `one.more` |
| US-2 | AC12 | SC4 | `one.fileGone` |
| US-2 | AC13 | SC4 | cloud mark on a result |
| US-2 | AC14, AC17 | SC8 | preview of macOS, opened and closed |
| US-2 | AC15 | SC8 | `look.onlineOnly` |
| US-2 | AC16 | SC8 | `look.asText` |
| US-3 | AC1 | SC1 | first start |
| US-3 | AC2 | SC2 | a selection per pane |
| US-3 | AC3 | SC2 | active and inactive |
| US-3 | AC4 | SC2 | path |
| US-3 | AC5 | SC1 | Back |
| US-3 | AC6 | SC1 | Back and Forward grey |
| US-3 | AC7, AC8 | SC2 | column headers |
| US-3 | AC9 | SC2 | choice of columns |
| US-3 | AC10 | SC2 | `item.counting`, then the size |
| US-3 | AC11 | SC2 | `cmd.folderSizes` |
| US-3 | AC12 | SC1 | button Hidden files |
| US-3 | AC13, AC22 | SC2 | list follows changes from outside |
| US-3 | AC14, AC15 | SC2 | loading: names first; measured |
| US-3 | AC16 | SC2 | `msg.noAccess` with its button |
| US-3 | AC17 | SC2 | `msg.diskGone` |
| US-3 | AC18 | SC2 | list; load test |
| US-3 | AC19 | SC2 | selection kept |
| US-3 | AC20 | SC2 | size of a folder with online only files |
| US-3 | AC21 | SC2 | `msg.folderGone` after Back |
| US-3 | AC23 | SC2 | column headers, folders above files |
| US-3 | AC24 | SC2 | list |
| US-4 | AC1, AC2, AC4 | SC1 | divider |
| US-4 | AC3 | SC1 | edge of the sidebar |
| US-4 | AC5 | SC2 | columns give way before the name |
| US-4 | AC6 | SC1 | button and key Second pane |
| US-4 | AC7 | SC1 | button Sidebar |
| US-4 | AC8, AC9 | SC1 | later starts |
| US-4 | AC10, AC13 | SC2 | `msg.folderGone`, `msg.diskGone` |
| US-4 | AC11 | SC1 | smallest sizes |
| US-4 | AC12 | SC4 | command `cmd.equalPanes` |
| US-4 | AC14 | SC2 | tabs |
| US-4 | AC15, AC16 | SC2 | `cmd.openNewTab`, `cmd.openOtherPane` |
| US-5 | AC1 | SC1 | places row at the first start |
| US-5 | AC2 | SC1 | drop between two places, `places.added` |
| US-5 | AC3 | SC2 | `cmd.addPlace` |
| US-5 | AC4 | SC1 | `cmd.remove.place` |
| US-5 | AC5 | SC1 | drag a place |
| US-5 | AC6 | SC3 | sections Devices and Shared |
| US-5 | AC7 | SC3 | Favorites follow Finder |
| US-5 | AC8 | SC3 | line shows the spot, `side.favoriteAdded` |
| US-5 | AC9 | SC3 | `cmd.remove.favorite` |
| US-5 | AC10 | SC3 | `side.favoritesOld` |
| US-5 | AC11 | SC3 | `cmd.hideSection` |
| US-5 | AC12 | SC3 | `cmd.showSection` with all sections hidden |
| US-5 | AC13 | SC3 | Recent |
| US-5 | AC14 | SC1 | a place is missing |
| US-5 | AC15 | SC1 | `places.onlyFolders` |
| US-5 | AC16 | SC3 | `side.favoriteAlready` |
| US-5 | AC17 | SC1 | `data.broken` |
| US-5 | AC18 | SC3 | eject button, `side.ejected` |
| US-5 | AC19 | SC3 | `side.ejectBusy` |
| US-5 | AC20 | SC3 | `side.ejectOther` |
| US-6 | AC1, AC2 | SC2 | F5 and F6 run at once |
| US-6 | AC3, AC4, AC25 | SC2 | drag to the other pane |
| US-6 | AC5 | SC5 | 11 ghost rows |
| US-6 | AC6 | SC5 | Enter |
| US-6 | AC7 | SC5 | Esc |
| US-6 | AC8 | SC5 | clash marked, "Make it real" grey |
| US-6 | AC9 | SC5 | `ghost.replace` |
| US-6 | AC10 | SC5 | `ghost.keepBoth` |
| US-6 | AC11 | SC5 | `ghost.forAll` |
| US-6 | AC12 | SC5 | `ghost.merge` |
| US-6 | AC13 | SC5 | `ghost.noTrash` |
| US-6 | AC14 | SC5 | second pane comes back |
| US-6 | AC15 | D7 | `reason.skipped` |
| US-6 | AC16 | SC5, D7 | `ghost.row.changed`, then `reason.changed` |
| US-6 | AC17 | SC5 | clash marked |
| US-6 | AC18 | SC2 | Esc during a drag (P8) |
| US-6 | AC19 | D5 | both items, mark `compare.newer` |
| US-6 | AC20 | SC2 | `msg.alreadyHere` |
| US-6 | AC21 | SC2 | `msg.downloadFailed` |
| US-6 | AC22 | SC5 | `ghost.outOfView` |
| US-6 | AC26 | SC5 | Option with a letter |
| US-6 | AC23, AC24 | SC2 | a folder in the list lights up (P8) |
| US-6 | AC27 | SC5 | `ghost.replace` |
| US-6 | AC28 | SC5 | `ghost.folderNoTrash` |
| US-6 | AC29 | SC5 | `ghost.sourceInside` |
| US-8 | AC1, AC11 | SC2 | panes work during a copy |
| US-8 | AC2 | SC6 | progress and Pause |
| US-8 | AC3, AC15 | SC6 | Pause, then Go On |
| US-8 | AC4 | SC1 | closed window |
| US-8 | AC5 | SC1 | quit without a question |
| US-8 | AC6, AC9 | D1 | three choices |
| US-8 | AC7 | D1 | `quit.finish` |
| US-8 | AC8 | D1 | `quit.now` |
| US-8 | AC10 | D6 | list of items |
| US-8 | AC12 | D1 | `quit.full` |
| US-8 | AC13 | SC6 | `msg.quitting` |
| US-8 | AC14 | SC6, D7 | `reason.diskGone` |
| US-8 | AC16 | SC6 | Cancel, `queue.cancelled` |
| US-8 | AC17, AC18, AC19 | SC6 | `note.done`, `note.paused`, `set.notify` |
| US-9 | AC1, AC2, AC3, AC4, AC16 | SC2 | Undo |
| US-9 | AC5 | SC2 | `undo.failed` |
| US-9 | AC6 | SC2 | `msg.undoNothing` |
| US-9 | AC7, AC11, AC13, AC15 | SC7 | list |
| US-9 | AC8 | SC7 | click on a row |
| US-9 | AC9 | SC5 | from "Put Back" |
| US-9 | AC10 | SC7 | `moves.notNow`, `reason.changed` |
| US-9 | AC12 | D4, D7 | `undoCopy.go`, then `reason.newInside` |
| US-9 | AC14 | D8 | `forget.go` |
| US-9 | AC17 | SC5 | Enter after "Put Back" |
| US-9 | AC18 | SC7 | `moves.notNow`, `reason.placeTaken` |
| US-9 | AC19 | SC7 | `moves.notNow`, `reason.noTrash` |
| US-9 | AC20 | D7 | `undo.part.one` |
| US-9 | AC21 | SC2 | Undo |
| US-9 | AC22 | SC7 | list |
| US-10 | AC1, AC2 | SC2 | drag out |
| US-10 | AC3, AC4, AC6, AC12 | SC2 | drop from another app |
| US-10 | AC5 | SC1 | drop on a place |
| US-10 | AC7 | SC2 | `msg.nothingArrived` |
| US-10 | AC8 | SC2 | `msg.downloading` |
| US-10 | AC9 | SC2 | `msg.downloadFailed` |
| US-10 | AC10 | SC5 | clash marked |
| US-10 | AC11 | SC2 | only the last part of the name is used |
| US-10 | AC13 | SC2 | `msg.notAFile` |
| US-10 | AC14, AC15 | SC2 | Copy and Paste |
| US-11 | AC1 | SC2 | `cmd.trash`, `msg.trashed` |
| US-11 | AC2, AC3, AC11, AC12 | D2 | question, Delete Now, Cancel |
| US-11 | AC4 | SC2, D2 | no `cmd.trash`; `delete.bodyNoTrash` |
| US-11 | AC5 | SC3 | `trash.size` |
| US-11 | AC6, AC7, AC8 | D3 | question, Empty Trash, Cancel |
| US-11 | AC9 | SC2 | `undo.failed`, `reason.trashEmptied` |
| US-11 | AC10 | SC2 | notice with `reason.locked` |
| US-11 | AC13 | SC2 | the Trash as a folder |
| US-11 | AC14 | SC3 | drag out of the Trash |
| US-12 | AC1 | SC4 | open with ⌘K |
| US-12 | AC2 | SC4 | typing in a pane |
| US-12 | AC3 | SC2 | hidden items leave the selection |
| US-12 | AC4 | SC4 | Esc |
| US-12 | AC5 | SC4 | open with `/` |
| US-12 | AC6 | SC4 | Enter on a folder |
| US-12 | AC7 | SC4 | `one.noFolder` |
| US-12 | AC8 | SC4 | `>` and a command |
| US-12 | AC9 | SC4 | `one.noMatch`, `one.findFor` |
| US-12 | AC10 | all | NAVIGATION.md section 3 |
| US-12 | AC11 | SC4 | filter; measured |
| US-12 | AC12 | SC2 | filter ends in another folder |
| US-12 | AC13 | SC4 | Enter on a path that is a file |
| US-12 | AC14 | SC4 | filter |
| US-12 | AC15 | SC9 | tab Keys |
| US-12 | AC16 | SC2 | Close Tab |
| US-13 | AC1 | SC2 | `cmd.newFolder`, name open |
| US-13 | AC2 | SC2 | `cmd.newTextFile` |
| US-13 | AC3, AC4, AC16, AC19 | SC2 | open |
| US-13 | AC5, AC15 | SC2 | name field |
| US-13 | AC6 | SC5 | Enter |
| US-13 | AC7 | SC2 | `name.taken` |
| US-13 | AC8 | SC2 | `cmd.duplicate` |
| US-13 | AC9 | SC2 | `cmd.copyPath` |
| US-13 | AC10 | SC2 | `name.failed`, `reason.noAccessTarget` |
| US-13 | AC11 | SC2 | `cmd.share` |
| US-13 | AC12, AC13, AC18 | SC2 | Cut, Copy, Paste |
| US-13 | AC14 | SC2 | `name.slash` |
| US-13 | AC17 | SC2 | name field keeps Cmd-Z (P7) |
| US-13 | AC20 | SC2 | `cmd.showInFinder` |
| US-14 | AC1 | SC9 | tab Keys |
| US-14 | AC2 | SC9 | `set.keys.taken` |
| US-14 | AC3 | SC9 | `set.ghost` |
| US-14 | AC4 | SC9 | `set.dataFolder` tells which folder; done by a person |
| US-14 | AC5, AC6, AC7, AC11, AC13, AC15 | none | measured or tested without a screen |
| US-14 | AC8 | all | P6 |
| US-14 | AC9 | all | P1: each error says what to do |
| US-14 | AC10 | SC9 | Share Log |
| US-14 | AC12 | SC2 | date columns |
| US-14 | AC14 | SC1 | places row follows the file |

Mapped: 240 of 263 criteria, of which 7 need no screen; the other 23 are US-7.

## 7. Build phase 2: the boat, the terminal and Claude

Status: approved by Barry (designer), 25 Dec 2026. For US-15 to US-22. Sections 1 to 6 stay as they are, except for the rows named here. Look: the same mock-up, which already shows the boat, the lower area, the session list and the panel with changes. Sketches with the real texts: [wireframes/](wireframes/README.md).

### 7.1 What changes in the screens of phase 1

| Screen | Change |
|---|---|
| SC1 Window | toolbar button `tool.lower.aria` (Cmd-J), filled when on, left of "Second pane". The lower area (SC11) stands under the panes, not under the sidebar. Off at the first start. Menu `menu.terminal` in the menu bar |
| SC1 Status line | after a session outside Werf looked: `low.sees`, for 10 seconds |
| SC1 Notices | two new kinds, below: a session that asks, and a plan of a session |
| SC2 Pane | right-click: `cmd.putOnBoat`; on a folder and on empty space also `cmd.openIn` and `cmd.newClaude`. A tab that a session opened has the mark `plan.tab` in yellow before its name |
| SC3 Sidebar | section `side.sessions` (SC12) after Cloud drives, before Recent. The boat (SC10) at the bottom, above the Trash; neither scrolls away |
| SC5 Ghost files | also for a plan of a session, see 7.3 |
| SC9 Settings | fifth tab, see 7.4 |
| D1 Quit | also names programs and sessions, see 7.5 |

**Notice of a session that asks** ([sketch](wireframes/session-asks.svg)): `allow.ask`, below it `allow.explain`; buttons `allow.yes`, `allow.always`, `allow.no`. For a program that is not Claude Code: `allow.askUnknown`, without `allow.always`. After a choice `allow.done` or `allow.refused`. A click or key that a program sent: `allow.notReal`, and the notice stays. A folder that another program put on the list: `allow.fileChanged` with `allow.yes` and `allow.remove`.

**Notice of a plan:** `plan.notice` with `plan.look` and `plan.dismiss`. The title is the session's own words, so it stands in quotes. It never takes the keyboard. When the session ends or withdraws the plan, the notice goes away; ghost files that are open close with `plan.withdrawn`. "Look" opens SC5; while another plan is open it gives `msg.planOpen`. "Dismiss" tells the session `ans.cancelled` and shows `plan.cancelled`.

**A session opens a folder** while the second pane is hidden: `plan.tabHidden` with `common.show`, which brings the pane back.

### 7.2 New screens

#### SC10 Boat

- **Purpose:** collect items from several folders, then do one thing with all of them.
- **Reached from:** the sidebar (`boat.aria`), always in view; Cmd-B and `cmd.putOnBoat` also work with the sidebar hidden. Sketch: [boat.svg](wireframes/boat.svg). Pictures, made by Barry: [boat-empty.png](art/boat-empty.png), [boat-10mb.png](art/boat-10mb.png), [boat-100mb.png](art/boat-100mb.png), [boat-1gb.png](art/boat-1gb.png), [boat-10gb.png](art/boat-10gb.png), [boat-more.png](art/boat-more.png).

| Element | Text key | Notes |
|---|---|---|
| Picture | none | one of six, by the total size; it does not show how many items there are. 180 points wide, 100 high |
| Line under it | `boat.empty`, `boat.load`, `boat.loadCounting` | |
| Button | `boat.launch` | only with items on board |
| Launch menu | `boat.moveHere`, `boat.copyHere`, `boat.toClaude`, `boat.airDrop`, `boat.unload` | "here" is the folder of the active pane; its name stands dimmed behind the first two |
| Panel, after a click on the picture or the line | `boat.title`, `boat.intro`; per item name, folder, size, `boat.byClaude`, `boat.missing`, `boat.takeOff.aria`; `common.close` | a click on an item shows it in the active pane |

**How deep it lies.** Six steps by the total size, each with its own picture:

| Total size | Picture |
|---|---|
| no items | `boat-empty` |
| up to 10 MB, also 0 bytes or not known yet | `boat-10mb` |
| up to 100 MB | `boat-100mb` |
| up to 1 GB | `boat-1gb` |
| up to 10 GB | `boat-10gb` |
| above | `boat-more` |

While Werf counts, the size so far decides. All six have the same frame, 559 by 311 pixels, so only the boat and its load change place. The next picture fades in; with "Reduce motion" it changes at once.

**In a low window**, below 600 points, the picture goes and the line and the button stay on one row. So sections of the sidebar stay in view.

| State | What the user sees | Text keys |
|---|---|---|
| Items added | the boat rocks once; with "Reduce motion" it does not | `boat.added`, `boat.already` |
| Item gone, or its disk | struck through in the panel; it stays until the user takes it off | `boat.missing`, `reason.gone` in D7 |
| Launch, a name exists | SC5, as for any move | |
| Items that Claude put there | D10 comes first, for every action | |
| Own list not readable or newer | the notices of SC1 | `data.kind.stack` |

| Action | Core call | Next |
|---|---|---|
| Drop, Cmd-B | I2 `save(stack)` | on board; the files stay where they are |
| Move Here; Copy Here | Planner, queue | runs at once, or SC5, by the rules of phase 1; the user's folders in view do not change. What moved is off the boat, what stayed is still on it. After a copy all stay. Cmd-Z puts the files back, not the load |
| Send to Claude | 6.7 | the paths stand at the prompt of the Claude tab that was used last, which comes to the front: `boat.sent`. When they cannot stand there they are copied, as with a drop in SC11: `low.asksCopied`, `low.nameCopied`, `low.unsureCopied`. A stopped or ended tab does not count. No Claude tab: `boat.noClaude` with `boat.openClaude`; the paths are placed at the first empty prompt of the new tab, or copied when it asks something first or gives no prompt within 30 seconds |
| AirDrop | macOS | its own window |
| Empty the Boat | I2 `save(stack)` | `boat.unloaded` |

#### SC11 Lower area: terminals and Claude

- **Purpose:** work in a shell or with Claude next to the files.
- **Reached from:** Cmd-J, the toolbar, `cmd.lowerArea`, `cmd.newTerminal`, `cmd.newClaude`. Sketch: [window-phase-2.svg](wireframes/window-phase-2.svg).

| Element | Text key | Notes |
|---|---|---|
| Tabs | the user's own name; else the folder name, and when a program runs, its name. Claude: the name of the session, else `low.claudeTab` | a double click types a new name (D36); right-click: `cmd.renameTab`, on a terminal also `cmd.stayHere`. Claude asks something: a yellow dot, and the tab glows slowly unless the user is in it, `low.claudeTab.asks.aria`. Claude got ready while the tab was not in view: a white dot until it is opened, `low.claudeTab.ready.aria` (D37) |
| A tab that is dragged | none | a line of 2 points in the accent colour shows where it lands, also in the other half; the tabs of a pane do the same (D39) |
| Plus behind the tabs | `low.new.aria` | menu: `cmd.newTerminal`, `cmd.newClaude` |
| Pin on a terminal tab | `low.pin.aria`, `cmd.stayHere` | filled when the tab stays in its folder |
| Right end | `low.split.aria`, `cmd.split`; with two or three panes `cmd.closeHalf`; in a Claude tab `low.changes` | "Close This Lower Pane" moves its tabs to the pane next to it, so nothing stops |
| Third pane, at the right end of the last pane | `tool.third.aria`, `cmd.thirdPart` | filled when on; there with two or three panes. On: the tab without a program that stands behind another one there, such as Info behind Preview, comes out into the third pane; without one a new Info or Preview tab. Off: its tabs go back behind those of the second pane, and what runs in them goes on (D45) |
| Edges | `low.edge.aria`, `low.divider.aria`, `low.thirdEdge.aria` | drag; a double click gives the start size: a third of the height, two equal halves, a quarter of the width for the third pane. Smallest: 120 high, 240 wide |
| Quiet line, at the top of a tab | see the states | small and dim, with at most one button; a cross closes it |

VoiceOver names the panes `low.left.aria`, `low.right.aria` and `low.third.aria`, and a cross `low.closeTab.aria`.

| State | What the user sees | Text keys |
|---|---|---|
| Opened the first time | one terminal in the folder of the active pane | |
| Later starts | the same tabs, halves and sizes. Terminals have a new shell; Claude tabs stand still until the user continues | `low.stopped`, `low.continue` |
| Claude has ended in its tab, by itself or by an error | the tab stays with all its text | `low.ended`, `low.continue` |
| Claude Code has no conversation for the tab | a new one begins in it | `low.newConversation` |
| Going on fails in another way | the tab stays | `low.cannotContinue`, `low.newSession` |
| Which folder | every terminal without a pin follows, also one that is not in front. A new tab starts in the folder of the active pane. The Trash is not followed; a new tab then starts in Home | |
| Another shell than zsh | works, does not follow | `low.noFollow` |
| The active pane shows another folder than the Claude tab | nothing changes; an offer | `low.otherFolder`, `low.newSession` |
| Claude Code not found | the tab does not open; a notice | `low.noClaudeCode` |
| Nothing can be kept for commands | said once, when the session starts | `low.noKeep`, `low.why.home`, `low.why.disk`, `low.why.large`, `low.why.cloud`, `low.why.otherDisk`, `low.why.off`; for a folder above 20,000 items that lies in no Git repository `low.keepsRepository` (D47) |
| A session asked what the user sees | said until the next time | `low.sees` |
| The last tab is closed | the lower area goes away; Cmd-J opens it with a new terminal | |

| Action | Core call | Next |
|---|---|---|
| Drop items on a terminal | 6.7 | the paths stand at the prompt, quoted for the shell, nothing runs; else, while a program runs, copied: `low.programCopied`; a name with a line end: `low.nameCopied` |
| Drop items on a Claude tab | 6.7 | one path per item at the prompt, nothing is sent; else copied: `low.asksCopied`, `low.nameCopied`, `low.unsureCopied` |
| Type a name for a tab | I2 `save(window)` | the field stands on the tab with the name selected, `rename.field.aria`. Return or a click elsewhere keeps it, Esc does not; empty gives the automatic name back |
| Cmd-V in a tab | 6.7 | files as with a drop, text as text, an image only where Claude runs, else `low.imageOnlyClaude` |
| `cmd.openIn` | macOS | the folder in the external terminal; `low.appMissing` with `low.useOther` |
| Close a tab with a program | 6.11 | D9; without a program it closes at once. A shell that ends closes its tab. A Claude tab asks only when Claude is working or asks something, as at Quit |

#### SC12 Claude sessions, a section of the sidebar

- **Purpose:** see which session needs the user. A session that a program started is not in the list (D34).
- **Reached from:** SC3. Sketch: [window-phase-2.svg](wireframes/window-phase-2.svg).

| Element | Text key | Notes |
|---|---|---|
| Row | the name of the session, else its folder; `sess.working`, `sess.turn`, `sess.asks`, `sess.finished`, `sess.unknown`; `sess.row.aria` | who needs the user stands first. "asks you" is a yellow label, the other states are plain words. The folder stands dimmed behind a name that differs from it. Pointing shows the whole path and the app |
| Line of the finished ones | `sess.finishedCount` | under the others, only when there are any; an arrow where the rows have their dot; folded at first, and as the user left it after a restart (D40) |
| Empty; not readable | `sess.none`; `sess.unreadable` | |

| Action | Next |
|---|---|
| Click | its folder in the active pane; a session in a Werf tab also brings that tab to the front. For one elsewhere its app comes to the front, in Warp with the tab of the session (D46), and when nothing is connected, once: `sess.offer` with `sess.offerGo` (D11) |
| Drop items on a row | a Werf tab: as in SC11, and the tab comes to the front. Elsewhere: `sess.copied` |
| Right-click | `cmd.changes`; when it is allowed `cmd.takeBackYes`, then `allow.takenBack`; on a finished one `cmd.removeSession`, then `sess.cleared.one` |
| Click on the line of the finished ones | opens or folds it |
| Right-click on that line | `cmd.clearFinished`, then `sess.cleared` |

#### SC13 What Claude changed

- **Purpose:** see what a session did to the files, and put it back. A panel over the panes, as in the mock-up.
- **Reached from:** `low.changes` in a Claude tab, `cmd.changes`. From the menu Go it opens with the Claude tab in front, else with the session that changed something last; `chg.which` goes to every other session with kept changes, also one that has left the sidebar. Grey with `chg.empty` when there are none. Sketch: [changes.svg](wireframes/changes.svg).

| Element | Text key | Notes |
|---|---|---|
| Title, line under it | `chg.title`, `chg.intro` | |
| List, left | name; `chg.kind.changed`, `chg.kind.made`, `chg.kind.moved`, `chg.kind.renamed`, `chg.kind.trashed`, `chg.kind.deleted`, `chg.kind.back`; `chg.probably` | newest first; a file that changed more than once is one row |
| Lines, right | `chg.before`, `chg.now`; `chg.noText`, `chg.tooLarge` | old lines with a minus and red, new lines with a plus and green |
| Per item | `chg.putBack`, or a reason: `chg.noVersion.size`, `chg.noVersion.space`, `chg.noVersion.none`, `chg.noVersion.trash` | |
| Foot | `chg.cannot`, `chg.all`, `common.close` | what cannot go back is named before the user starts |

| State | Text keys |
|---|---|
| Nothing changed | `chg.empty` |
| The user changed the file after the session | `chg.both`, with both versions; `chg.mine`, `chg.old`. In "Put Everything Back" such an item is a choice in the ghost line, with the same two buttons |

Actions: "Put Back" and "Put Everything Back" close the panel and open SC5; Enter runs it, Cmd-Z undoes it. The version that is replaced goes to the Trash.

### 7.3 A plan of a session in SC5

Sketch: [plan-claude.svg](wireframes/plan-claude.svg). As any ghost files, with these differences:

| Element | Text key | Notes |
|---|---|---|
| First row | `plan.ghost` | in place of `ghost.move` |
| Second row | `plan.from`, `plan.to` and every folder; `plan.trash` | all folders are named before Enter. With more than one row they stand in columns, up to half the window, so nothing needs scrolling. A plan with more than 30 folders is refused: `ans.tooManyFolders`. Marks: `plan.leavesMac`; `plan.hidden` for a hidden folder and `plan.system` for the Library (6.10), also on the ghost rows |
| Panes | new tabs, so the user's own tabs keep their folder: the source with the most items in the active pane, the target with the most items in the other. A click on a folder in the second row shows that one. Without a target, such as a rename or the Trash, only the source. The tabs close when the plan is decided | |

| State | Text keys |
|---|---|
| Done; cancelled | `plan.done`; `plan.cancelled` |
| Enter that a program sent | `plan.notReal`; the plan stays open |
| Skipped or failed items | D7, and the same reasons to the session |

What a session is told, word for word: `ans.notRunning`, `ans.notAllowed`, `ans.refused`, `ans.off`, `ans.noTool`, `ans.userTab`, `ans.inUse`, `ans.waitOwn`, `ans.waitAll`, `ans.tooLong`, `ans.tooManyFolders`, `ans.badStep`, `ans.ownData`, `ans.boatFull`, `ans.tabsFull`, `ans.waiting`, `ans.cancelled`, `ans.version`.

### 7.4 SC9 Settings, tab "Terminal and Claude"

`set.tab.claude`. Sketch: [settings-claude.svg](wireframes/settings-claude.svg).

| Setting | Start value |
|---|---|
| `set.terminalApp` | Terminal; the list holds the ones that are installed |
| `set.lines` | 10,000 (1,000 to 100,000) |
| `set.terminalAccess` | off |
| `set.claudeOn` | on |
| `set.notConnected` with `set.connect`, or `set.connected` with `set.disconnect` | not connected; both open D11 |
| `set.always` with `set.remove`; `set.now` with `set.takeBack`; `set.none` | empty |
| `set.keepCopy` | on |
| `set.changeDays`; `set.changeSpace`; `set.changeSize` | 7 days (1 to 30); 1 GB (1 to 20); 100 MB (1 to 1,000) |
| `set.remote` | off |

Switching on `set.terminalAccess`, `set.claudeOn` or `set.remote` needs a real click or key; else `set.realClick`. Switching off always works.

### 7.5 Dialogs

| Dialog | Shown when | Texts | Buttons and what they do |
|---|---|---|---|
| D1 Quit ([sketch](wireframes/quit-programs.svg)) | now also when a program runs in a terminal, or a Claude tab is working or asks something | `quit.titleRunning`, `quit.program`, `quit.session`, `quit.sessionAsks`, `quit.explainPrograms`; copies as before | `quit.now`, `common.cancel`; `quit.finish` only when something is copied: it ends the programs after the copies, and `quit.explainAfter` says so. With copies and programs together the title is `quit.titleRunning`, with the lines of both |
| D9 Close a tab | a program runs in it, or Claude is working or asks something | `low.end.title`, `low.end.body`; for Claude `low.end.titleClaude` or `low.end.titleAsks`, and `low.end.bodyClaude` | `low.end.go`; `common.cancel` |
| D10 Items from Claude on the boat | Move Here, Copy Here, Send to Claude or AirDrop with such items | `boat.check.title`, `boat.check.body`, a list with ticks, all on | `boat.check.move`, `boat.check.copy`, `boat.check.send` or `boat.check.airDrop`, for what is ticked; grey when nothing is. `common.cancel` |
| D11 Connect Claude ([sketch](wireframes/connect-claude.svg)) | `set.connect`, `sess.offerGo`; and `set.disconnect` | `conn.title`, `conn.body`, `conn.commands`, `conn.entries`; taking it out: `conn.outTitle`, `conn.outBody`, `conn.commands` | `conn.go`, then `conn.done` or `conn.failed`; `conn.outGo`, then `conn.outDone` or `conn.outFailed`; `common.cancel`. The reasons: `conn.why.notFound`, `conn.why.refused`, `conn.why.noAnswer`. When the second command fails, Werf takes back the first |

In D9 and D11 Enter and Esc press Cancel (P3). In D1 without a copy, Enter presses Cancel too. In D10 Enter goes on, because the user has just seen the list and sends or moves nothing else, and Esc cancels.

### 7.6 Chosen by AI, can be changed

| # | Choice |
|---|---|
| 15 | The boat lies in six depths, one picture each (7.2) |
| 16 | After "Copy Here" the load stays; "Empty the Boat" is in the menu |
| 17 | The states are "working", "your turn", "asks you", "finished", "unknown" |
| 18 | Cmd-T and Cmd-W work on the area that has the keyboard: a pane tab, or a tab in the lower area |
| 19 | New Claude Tab has Option-Cmd-J; Split has no key |
| 20 | "Close This Half" keeps its tabs |
| 21 | A notice about a session may have three buttons (P1) |
| 22 | Closing a tab in which Claude is working asks first, as for a program |

### 7.7 Criteria mapped to screens

| Story | Criteria | Screen | Element or state |
|---|---|---|---|
| US-15 | AC1, AC2, AC12, AC20 | SC10 | drop; `boat.load`, `boat.already` |
| US-15 | AC3 | SC10 | later starts |
| US-15 | AC4, AC5, AC6 | SC10 | Launch menu; undo as in SC2 |
| US-15 | AC7, AC15 | SC10 | mark `boat.missing`; `msg.itemFailed` with `reason.gone` |
| US-15 | AC8, AC16, AC17, AC18 | SC10, SC11 | `boat.sent`, `low.asksCopied`, `boat.noClaude` |
| US-15 | AC9 | SC10 | `boat.airDrop`, the window of macOS |
| US-15 | AC10 | SC4 | command `cmd.putOnBoat`, message `boat.added` |
| US-15 | AC11 | SC10 | six depths |
| US-15 | AC13 | SC10 | panel, cross behind the item |
| US-15 | AC14 | SC5 | ghost files |
| US-15 | AC19 | SC2 | `msg.itemFailed` with `reason.noAccess` |
| US-16 | AC1 | SC1 | first start: no lower area |
| US-16 | AC2, AC20, AC22 | SC1, SC11 | button and key; double click on the top edge |
| US-16 | AC3, AC4, AC5 | SC11 | a terminal that follows |
| US-16 | AC6 | SC11 | pin, `cmd.stayHere` |
| US-16 | AC7, AC8 | SC11 | tabs and halves |
| US-16 | AC9, AC21 | SC11 | later starts |
| US-16 | AC10, AC24 | D1 | `quit.program` |
| US-16 | AC11 | SC1 | closed window |
| US-16 | AC12 | SC2 | `cmd.openIn` |
| US-16 | AC13 | SC1 | notice `low.appMissing` |
| US-16 | AC14, AC23 | SC11 | keyboard, NAVIGATION.md section 5 |
| US-16 | AC15 | D9 | all |
| US-16 | AC16, AC17, AC19 | SC11 | what the terminal shows |
| US-16 | AC18 | SC11 | `low.noFollow` |
| US-16 | AC25 | SC9 | `set.terminalAccess` |
| US-17 | AC1, AC2, AC4 | SC11 | `cmd.newClaude`, `low.newSession` |
| US-17 | AC3 | SC11 | quiet line `low.otherFolder` |
| US-17 | AC5, AC14 | SC11 | drop on the tab |
| US-17 | AC6, AC12, AC16 | SC11 | `low.asksCopied`, `low.nameCopied`, `low.unsureCopied` |
| US-17 | AC7, AC8, AC11 | SC11 | `low.stopped`, `low.continue` |
| US-17 | AC9, AC13 | D1 | `quit.session`; no question when nothing runs |
| US-17 | AC10 | SC11 | `low.noClaudeCode` |
| US-17 | AC15 | SC1 | closed window |
| US-18 | AC1, AC2, AC3, AC6, AC10, AC11 | SC12 | rows and states |
| US-18 | AC4, AC5 | SC12 | click |
| US-18 | AC7 | SC12 | `sess.unreadable` |
| US-18 | AC8, AC9 | SC12 | drop on a row |
| US-18 | AC12 | SC3 | `cmd.hideSection`, `cmd.showSection` |
| US-19 | AC1, AC2 | SC11 | `low.sees` |
| US-19 | AC3, AC4, AC5, AC6, AC11, AC12, AC15 | SC1 | session notice |
| US-19 | AC7 | SC1, SC9 | `allow.always` |
| US-19 | AC8, AC9, AC16 | D11 | both directions |
| US-19 | AC10 | SC9 | `set.claudeOn`, `ans.off` |
| US-19 | AC13, AC20 | SC1, SC9 | `allow.notReal`, `set.remote` |
| US-19 | AC14 | SC1 | `allow.fileChanged` |
| US-19 | AC17 | SC12 | `sess.offer` |
| US-19 | AC18, AC19 | SC9 | lists with `set.remove`, `set.takeBack` |
| US-20 | AC1, AC2 | SC1 | plan notice |
| US-20 | AC3, AC4, AC6, AC16, AC18 | SC5 | plan of a session |
| US-20 | AC5 | SC2 | Undo |
| US-20 | AC7, AC8, AC19 | SC2 | tab with the mark `plan.tab` |
| US-20 | AC9 | SC10 | mark `boat.byClaude` |
| US-20 | AC10 | D10 | all |
| US-20 | AC11, AC13, AC15, AC17, AC20, AC21, AC25 | none | the `ans.*` texts, to the session |
| US-20 | AC12, AC23 | SC2, D7 | one item: `msg.itemFailed`, more: D7; `reason.changed`, `reason.noTrash` |
| US-20 | AC14 | SC5 | `plan.notReal` |
| US-20 | AC22 | SC1 | `msg.planOpen` |
| US-20 | AC24 | none | `ans.cancelled` |
| US-21 | AC1, AC2, AC6, AC9, AC12, AC13, AC14, AC17, AC19, AC21, AC22 | SC13 | list and lines |
| US-21 | AC3, AC4, AC5, AC15 | SC13, SC5 | Put Back, then ghost files |
| US-21 | AC7, AC16, AC26 | SC11 | `low.noKeep`, `low.keepsRepository` |
| US-21 | AC8 | SC13 | both versions |
| US-21 | AC10 | SC13, SC5 | `chg.cannot` |
| US-21 | AC11 | SC2 | Undo |
| US-21 | AC18, AC23 | none | measured |
| US-21 | AC20 | D7 | `reason.noTrash` |
| US-22 | AC1 | SC9 | `set.terminalApp` |
| US-22 | AC2, AC10 | SC1 | own data, `data.newer` |
| US-22 | AC3, AC4, AC5, AC6, AC9 | none | measured or tested without a screen |
| US-22 | AC7 | all | P6, P10 |
| US-22 | AC8 | none | the icon in the Dock |
| US-22 | AC11 | SC1, SC10, SC12, SC13 | NAVIGATION.md section 5 |
| US-22 | AC12 | all | a person |

## 8. Build phase 3: preview, views, tags, workspaces, themes

Status: approved by Barry (designer), 26 Dec 2026, on the sketches ("I like the sketches"); the details were chosen by AI, see 8.7. For US-24 to US-34. Look: the same mock-up, which already shows icons, the preview, the themes and the comfortable rows. Sketches: [window-phase-3.svg](wireframes/window-phase-3.svg) and [themes.svg](wireframes/themes.svg).

### 8.1 What changes in the earlier screens

| Screen | Change |
|---|---|
| SC1 Toolbar | after Back and Forward: the three views `tool.view.aria` as one control, then `tool.arrange.aria`; with icons in the active pane also the slider `tool.iconSize.aria`. They work on the active pane. In a window below 1,000 points the slider goes first, then Arrange; both stay in the menu View |
| SC2 Pane | three views (8.3); the column `col.tags`, off at the start; tag dots behind the name, at most three; the mark `item.kept.aria`. Right-click: `cmd.getInfo` after Quick Look and also on empty space, `cmd.tags`, and on a cloud file `cmd.keepOffline` or `cmd.stopKeeping`, and `cmd.removeDownload` |
| SC3 Sidebar | every title folds its section with a click; an arrow shows it, and turns. Folded, Claude sessions says how many wait for the user: `side.waiting`. New sections `side.workspaces`, first in the row, and `side.tags`, last and off at the start. An empty Workspaces shows only its title with a plus, `side.newWorkspace.aria` |
| SC4 One bar | under typed text, workspaces whose name holds it stand as lines (`bar.line:<n>`) above `one.findFor`; Enter on one opens it. A click on a tag opens the bar with the results: the field holds the name of the tag, the switch stands on the whole Mac, and each row shows `one.hitName` |
| SC8 Quick Look | shows Markdown as a page and code in colours; still downloads nothing. An SVG picture, a web page and a mail are drawn by Werf in its own panel, never by the window of macOS |
| SC9 Settings | a sixth tab, see 8.6; three rows in "Lists" |
| SC11 Lower area | two more kinds of tab, Preview and Info. The first time it opens: the terminal left, Preview and Info right. Who used it before keeps what he had, with both in the plus menu |
| D5 Compare | the contents of both files next to each other, above their facts; `compare.noContents` goes |

### 8.2 SC14 Preview

- **Purpose:** see the selected file without opening it.
- **Only at the bottom (D45):** a preview in the window stands in the lower area and nowhere else. It stays in its place for every file; the panes above keep their size.
- **Reached from:** the tab `look.tab` in the lower area, which Shift-Cmd-P opens too. It follows the selection of the active pane.

| Element | Text key | Notes |
|---|---|---|
| Contents | none | as large as fits, never larger than the real size of a picture. A film or sound has a button (`look.play.aria`, `look.pause.aria`) and does not start by itself |
| Name, size, date | none | under the contents, small; with several selected `look.severalShown` |
| Filmstrip | `look.film.aria` | in a folder with mostly pictures (WRF-R59), one row, 56 points high, the selected one outlined. A click selects that file in the pane |
| Properties of a note | the lines between the two lines `---`, dim, in a block above the page | only when the note starts with them (US-25/AC15) |
| Switch above a page | `look.plain` | only for Markdown |

| State | What the user sees | Text keys |
|---|---|---|
| Nothing, a folder | a line; icon, name and number of items | `look.nothing`, `look.folder` |
| No preview, damaged | icon, name, size, date, and a line. A file with an ending that nobody knows is first tried as text (D31) | `look.none`, `look.cannot` |
| Web page, mail | the text, with a line | `look.asText` |
| Code above 1 MB | plain text, with a line | `look.tooLargeForColour` |
| Only online, small | the icon; after a second it loads | `look.isOnline`, `look.downloading` |
| Only online, large | icon, facts, a button | `look.isOnline`, `look.download` |
| Limit per folder reached | the question in the preview, never over the panes | `look.askMore` with `look.askMore.yes`, `look.askMore.no`; then `look.stopped` |
| Failed, no network | the facts stay | `look.downloadFailed`, `look.noNetwork` |

### 8.3 Three views of a pane

| View | What it looks like |
|---|---|
| Icons | a grid; the name under the picture in two lines, the middle goes when it is longer. 48 to 256 points, 96 at the start; the slider keeps the item in view that was in view |
| List | as before |
| Columns | 200 points each, the edge between two can be dragged. The path above follows the selection. The last two are always in view, the others by scrolling. No preview column: the Preview tab does that |

Ghost files, items that leave, a drop, a rename in place and the dimmed pane look the same in every view. **Groups** (`arrange.*`): a title in small letters with the number behind it, sticky at the top while its items scroll by. Folders are the first group. The title by kind is the text of the column Kind. Kinds and tags stand in alphabetical order, sizes from large to small, dates from new to old, "No tag" last. In columns the button is grey: `arrange.notColumns`.

### 8.4 SC15 Info

The tab `info.tab`. Large at the top the size, then the rows `info.created` to `info.rights`, then `info.meta`, closed at the start. Pointing at a row, or reaching it with the keyboard, shows `info.copy.aria`. A long value, such as a date in a narrow pane, takes up to six lines. Tags can be set here too. Several items: `info.several`. While a folder is counted: `item.counting`.

### 8.5 Tags and workspaces

**Tags menu** (`cmd.tags`): the tags of Finder with their colour and a tick, a dash when only some of the selected items have it (`tags.partly.aria`), and below them the field `tags.new`. A click sets or takes away, and the menu stays open. Colours are never the only sign: the name stands behind each dot in the menu, and pointing at a dot on a row says it.

**Workspaces** in the sidebar: a row per workspace with an arrow. A click on the name opens it in both panes; a click on the arrow unfolds its pinned items. A pinned item has its own icon, its name, and its note small under it. Pointing shows the whole path or address. A new workspace starts folded. When it has one folder, the second pane stays as it is.

| Action | Next |
|---|---|
| Plus, `cmd.saveWorkspace` | D12; `ws.saved` or `ws.savedOne`. The terminals and Claude tabs in one of the folders go along: `ws.saved.tabs` (US-62). Of the home folder only those in the folder itself |
| Click on a workspace that keeps tabs | the lower area shows with them; the first of each part is in front. One that is open already only comes to the front. The keyboard stays where it was |
| Click on a kept tab | that tab opens or comes to the front |
| Right-click on a terminal or Claude tab, `low.keepIn` | one line per workspace with a tick; picking it keeps the tab or lets it go, and the tab stays open |
| Click on a workspace | the tab in front of each pane goes to its folder, so Back returns. A hidden second pane comes back when there are two folders. `ws.folderGone` |
| Drop items on a workspace, `cmd.pinSelected` | `ws.pinned`, `ws.already` |
| Click on a pinned item | a folder opens in the active pane; a file or app is shown there, selected; a web page opens in the browser |
| Double click on a pinned file or app | opens it |
| `cmd.openAll` | opens every item that is there, a pinned folder in a new tab of the active pane; above 10 first D14; an item that did not come from the user first D15 |
| `cmd.addUrl`, `cmd.editNote` | D13 |
| `cmd.useFolders`; `cmd.renameWorkspace`; `cmd.removeWorkspace`; `cmd.unpin` | `ws.updated` or `ws.updatedOne`; D12; `ws.removed`; the item is off the list |
| Drag a workspace or an item up or down | new order |

### 8.6 SC9 Settings, tab "Look", and dialogs

| Setting | Start value |
|---|---|
| `set.theme`: four small pictures of the window, with their names | Harbour; changes at once |
| `set.picture` with `set.picture.choose`, `set.picture.remove` | none |
| `set.rows`: `set.rows.compact`, `set.rows.comfortable` | compact |
| in "Lists": `set.previewLimit`, `set.previewWait`, `set.previewFolder` | 10 MB (0 to 1,000), 1 second (1 to 10), 100 MB (10 to 10,000) |

| Dialog | Shown when | Texts | Buttons |
|---|---|---|---|
| D12 Name | a workspace is saved or renamed | `ws.name`, with the name of the left folder filled in and selected, so typing replaces it; `ws.nameTaken` | `ws.save`, `common.cancel` |
| D13 Web page or note | `cmd.addUrl`, `cmd.editNote` | `ws.url`, `ws.note`, `ws.urlWrong` | `ws.add` or `ws.save`, `common.cancel` |
| D14 Open many | `cmd.openAll` with more than 10 items | `ws.openMany`, `ws.openMany.body` | `ws.openAll`, `common.cancel` |
| D15 Not added by you | a pinned item that did not come from the user is opened, alone or with `cmd.openAll` | `ws.notYours`, `ws.notYours.body`, a list with whole paths and addresses | `ws.openThese`, `common.cancel`; after a yes these items count as the user's own |

In D12 and D13 Enter saves and Esc cancels. In D14 and D15 Enter presses Cancel (P3).

### 8.7 Chosen by AI, can be changed

| # | Choice |
|---|---|
| 23 | The view and Arrange buttons stand once in the toolbar and work on the active pane |
| 24 | Workspaces stand at the top of the sidebar, Tags at the bottom |
| 25 | A click on a workspace changes the tab in front, not all tabs |
| 26 | "Open All" opens the pinned items and leaves the folders alone |
| 27 | The question about more downloads stands in the preview, not in a notice |
| 28 | A tag menu stays open, so several tags go in one visit |
| 29 | Size groups are below 1 MB, 1 MB to 1 GB, and above |

### 8.8 Criteria mapped to screens

| Story | Screen |
|---|---|
| US-24 | AC1 to AC5, AC9 to AC16, AC19 to AC25: SC14. AC6, AC7, AC24: SC11 with SC14. AC8, AC9, AC10: filmstrip. AC17, AC18: D5 |
| US-25 | SC14, and SC8 for the floating Quick Look |
| US-26 | SC15; Get Info in SC2 |
| US-27 | SC14, states "only online"; SC2 right-click; D7 for a part that failed, also when only one did; 8.6 for the limits |
| US-28 | SC3 titles; 8.6 rows |
| US-29, US-30 | SC1 toolbar, 8.3 |
| US-31 | 8.5 tags; SC4 for a click on a tag; SC3 section |
| US-32 | 8.6, THEME.md |
| US-33 | all of them; no screen of its own |
| US-34 | 8.5 workspaces, D12 to D14, SC4 |
| US-62 | 8.5 workspaces, SC11 |
| US-63 | SC2: the folder stands dim behind the name, `status.flat` or `status.flatCut` at the bottom, and a notice for what is left out. VoiceOver reads the folder too |
| US-64 | SC2, the other pane |
| US-65 | SC2, the widths of the columns |
| US-66 | SC2, menu Edit, SC4 |
| US-67 | SC2: the column `col.source`, off at the start; `arrange.source`; the filter of SC4 |

## 9. Build phase 4: compare, zip, git, lenses, marks and the duck

Status: approved by Barry (designer), 27 Dec 2026, on the sketches; the details were chosen by AI, see 9.7. For US-35 to US-43. Look: the mock-up, which already has Compare, the lenses and the marks. Sketch: [extras-phase-4.svg](wireframes/extras-phase-4.svg).

### 9.1 What changes in the earlier screens

| Screen | Change |
|---|---|
| SC1 Divider | the button `cmp.button` halfway, only when the folders look alike; with the marks in view the divider is 28 points wide |
| SC1 Status line | at the right the three buttons `lens.size`, `lens.age`, `lens.git`; while a lens is on, its `.help` text stands at the left. With the column or the lens Git: `git.branch` and `git.deleted`, or why there is nothing |
| SC2 Pane | the column `col.git`, off at the start; marks 9.4; inside a zip 9.3; the duck 9.5. Right-click: `cmd.zip` after Copy Path, `cmd.unzip` on a zip |
| SC5 Ghost files | a plan of "Make the Same", 9.2 |
| SC6 Copies and Moves | `queue.zip`, `queue.unzip`; the duck |
| SC9 Settings | in "Lists": `set.compareButton`, `set.changeMarks`, `set.zipInWerf`, all on |
| SC10 Boat | `boat.zip` in the menu of "Launch"; D10 with `boat.check.zip` |
| SC14 Preview | shows an item in a zip up to 100 MB, else `zip.tooLarge` |

### 9.2 Compare and "Make the Same"

- **Marks** stand on the divider at the height of their row: an arrow that points to the side that misses the item, and a sign "not equal" for an item that differs. Pointing at one, or reaching it with the keyboard, draws a line to both rows and shows `cmp.only` or `cmp.differs`.
- **Both panes** show the list without a filter while the marks are in view, and go back to their own view afterwards. Each pane scrolls by itself; a mark whose row is out of view is not drawn.
- **The status line** shows `cmp.result`, `cmp.names` and, when needed, `cmp.hidden`.

| State or action | What the user sees |
|---|---|
| Click on an arrow | the item is copied across at once; a message with undo |
| Click on "not equal" | SC5, from the active pane to the other one. Replace is chosen beforehand, unless the file there is newer: then `ghost.newer` and the clash waits |
| `cmd.makeSame` | D16, the two directions as large buttons; the one from the active pane is chosen |
| "Show What Changes" | SC5 on the receiving side: `sync.line`, then `sync.extraStay` or `sync.extraGo`, `sync.newer`, `sync.hidden`, `ghost.download`. An item in a subfolder stands under a title with the path of that subfolder |
| The switch `sync.extra` | off each time. Switching it on strikes the extra items through, with `ghost.row.goes`, and counts them |
| An item that is newer there | `ghost.row.newer`; a click on it gives Replace, Skip and Keep Both. It does not hold up Enter |
| Any other clash | waits for a choice, as in SC5 |
| Enter | the source is read again first; `sync.done`, or D7 with what was left |

### 9.3 Inside a zip

The pane looks as for a folder. The last parts of the path are the zip with the sign of a zip, and the folders in it; a small lock behind the zip means read only (`zip.inside.aria`). The columns Tags and Git are empty. What cannot be done in a zip is grey, and a key or a drop for it gives `zip.readOnly`. Views, sorting, filter, Quick Look and the preview work as everywhere.

### 9.4 Git, lenses and marks

| Part | Look |
|---|---|
| Column Git | a word, 70 points wide. Conflict in the colour of a warning, the others in the text colour; New and Added a little lighter |
| Lens Size | a bar behind the name, as wide as its share of the largest item, in the accent colour at 30% |
| Lens Age | the row fades from 100% today to the lowest strength that still gives a contrast of 4.5, at a year; the age stands in the column Changed |
| Lens Git | the word behind the name, also when the column is off |
| Changed since the last visit | a dot of 6 points before the name in the accent colour, 10 seconds, the last 2 fading |
| Changing now | the same dot, growing and shrinking once a second; with Claude also `mark.claude` |
| Tooltip of a row with a dot | `mark.changed.help` or `mark.now.help` on the first line, then what every row says (D39) |

A colour is never the only sign. With "Reduce motion" nothing moves or fades: a mark is there or it is not.

### 9.5 The duck

Two pictures of the owner: [duck-empty-folder.png](art/duck-empty-folder.png), 160 points wide above `pane.empty`, and [duck-long-copy.png](art/duck-long-copy.png), 40 points high in SC6 and in the status line from the tenth second. In a pane lower than 260 points only the text is drawn. VoiceOver skips both.

### 9.6 Dialogs

| Dialog | Shown when | Texts | Buttons |
|---|---|---|---|
| D16 Direction | `cmd.makeSame` | `sync.title`, `sync.body`, `sync.toRight`, `sync.toLeft` | `sync.show`, `common.cancel` |
| D17 Before a zip | an item is missing, or must be downloaded; also before a zip that is only online opens | `zip.missing.title` with the names, or `zip.download.title` with `zip.download.body` | `zip.missing.go` or `zip.download.go`, `common.cancel` |

In D16 Enter shows the plan, which changes nothing yet. In D17 Enter presses Cancel (P3).

### 9.7 Chosen by AI, can be changed

| # | Choice |
|---|---|
| 30 | "Make the Same" chooses the active pane as the right one beforehand |
| 31 | An item that is newer on the other side does not hold up Enter: it stays |
| 32 | Several items give Archive.zip, as in Finder |
| 33 | A click on a zip in the boat or the sidebar does not open it; only a pane does |
| 34 | No duck behind a filter without results |

### 9.8 Criteria mapped to screens

| Story | Screen |
|---|---|
| US-35 | 9.2; SC5 for AC9, AC10, AC21 and AC22 |
| US-36 | D16, SC5, D7 |
| US-37 | 9.3; SC14 and SC8 for the preview; SC6 and D7 for unpacking; D17 for AC17 |
| US-38 | SC2 right-click, SC4, SC10, SC6, D10, D17 |
| US-39 | 9.4, SC1 status line |
| US-40 | 9.4, SC1 status line |
| US-41 | 9.4 |
| US-42 | 9.5 |
| US-43 | SC9; no screen of its own |

## 10. Build phase 6: plugins

Status: approved by Barry (designer), 29 Dec 2026, with D33. For US-46 to US-53. No sketch yet; the screens follow the patterns of the earlier phases (PATTERNS.md), and the texts are in TEXTS.md, "Phase 6".

### 10.1 What changes in the earlier screens

| Screen | Change |
|---|---|
| SC1 Notices | four new kinds, 10.4 |
| SC2 Pane | right-click: the actions of plugins in a group of their own after Share, with a line above it, sorted by title. The menu of details: the columns of plugins after Git, by their title. A cell of a plugin column shows `plug.cell.waiting` until its answer comes |
| SC3 Sidebar | a section per source of a plugin, with its own title, after Claude sessions and before Recent (10.5). Hidden and folded as every section |
| SC4 One bar | `>` lists the actions of plugins with their titles. An action that asks for text turns the field into a line with `plug.input.hint` (10.5) |
| SC5 Ghost files | a plan of a plugin, as a plan of a session in 7.3, with `plug.ghost` in its first row and every folder named; a `files` answer with `plug.files` |
| SC7 Recent Moves | `action.plugin` names the plugin and its action |
| SC9 Settings | the seventh tab, Plugins, 10.2 |
| SC14 Preview | a preview of a plugin with `plug.preview.by` in a small line under it |
| SC15 Info | the values of plugin columns that are on, each under its title, after Kind |
| Status line | `plug.column.slow`, once per folder |

### 10.2 SC9 Settings, tab "Plugins"

`set.tab.plugins`. At the top `set.pluginsOn` with `set.pluginsOn.help`, `set.pluginMemory` and `set.pluginData`. Then `set.pluginsFolder` with `set.pluginsShow`. Then one row per plugin, by name; `set.pluginsNone` when there are none.

| Part of a row | Content |
|---|---|
| Left | the name and `plug.version` |
| Middle | `plug.adds` with the kinds, and the level: `plug.level.contained` or `plug.level.open` |
| State | `plug.state.*`, always as words, with a sign before it; a colour is never the only sign |
| Right | the switch (`plug.switch.aria`) when it has a yes; `plug.approve` when it waits or changed; `plug.takeBack` and `plug.show` in a menu behind "…" |

| Setting | Start value |
|---|---|
| `set.pluginsOn` | on |
| `set.pluginMemory` | 300 MB (100 to 2,000) |
| `set.pluginData` | 1,000 MB (100 to 20,000) |

Switching on `set.pluginsOn` or a plugin needs a real click or key; else `set.realClick`. Switching off and Take Back Yes always work. The tab reads the plugins folders each time it opens (WRF-R102).

### 10.3 D18 Approve a plugin

A sheet over the settings, in the look of D11.

| Part | Texts |
|---|---|
| Title | `plug.ok.title` |
| What it adds | `plug.ok.adds`, with the titles of its actions, columns, previews and sections |
| Level, in a box of its own, larger than the rest | `plug.ok.contained`, and `plug.ok.contents` when it reads contents. When it names a runtime, `plug.ok.contentsToo` in place of `plug.ok.contents`, and `plug.ok.runtime` with the real path of that folder, on a line of its own (D43). Or `plug.ok.open` with `plug.ok.writes` (one folder per line, whole paths) or `plug.ok.writesNone`. Then `plug.ok.protected` for an open plugin and for a contained one that reads contents |
| Its own words | `plug.ok.its`, in quotes, in the plain text colour |
| Where from | `plug.ok.from`, with the whole path |
| The rule | `plug.ok.once` |
| Buttons | `plug.ok.go`, `common.cancel` |

Enter and Esc press Cancel (P3), because the sheet widens access. A click on Approve that a program sent: `plug.ok.notReal`, and the sheet stays.

### 10.4 Notices

| Notice | Texts | Buttons |
|---|---|---|
| The plugins folder or the list of approvals cannot be read (WRF-R102) | `plug.unread` | `common.close` |
| A plugin has changed | `plug.changed` | `plug.changed.go`, `common.close` |
| A plugin is suspended | `plug.suspended` with a `plug.fault.*` | `plug.suspended.on` (needs a real click), `common.close` |
| No sandbox | `plug.noSandbox` | `common.close` |
| An action works | `plug.working` | none; the time limit of 5.10 ends it |
| A plugin needs a protected folder (WRF-R117) | `plug.access` with `plug.access.fullDisk` or `plug.access.files` | `plug.access.open`, `common.close` |
| A `text` or `cannot` answer | `plug.says` or `plug.cannot`, the plugin's words in quotes | `common.close` |

A fault that does not suspend is a message, not a notice: `plug.fault.msg`. `plug.tooMany` is a message too. No notice of a plugin ever takes the keyboard.

### 10.5 Line of text, columns and sources

| Part | Look |
|---|---|
| Line of text of an action | the one bar, with the plugin's label as `plug.input.hint` in the field. Enter sends, Esc closes and sends nothing |
| Plugin column | as every column; its header is the plugin's title, a number stands at the right, a date in the form of the column Changed, a yes or no as `plug.cell.yes` or `plug.cell.no` |
| Source section | its title with `plug.source.again` at the right, shown when the pointer is there or the title has the keyboard. Unfolded: the field (when it asks for text), then the items with the icon of their kind and their title or name; `plug.source.asking` after half a second; `plug.source.empty` |
| Preview of a plugin | text and Markdown as in SC14; a PNG fitted to the area; a table as a plain list with its headers |

### 10.6 Dialogs

| Dialog | Shown when | Texts | Buttons |
|---|---|---|---|
| D18 Approve a plugin | `plug.approve` | 10.3 | `plug.ok.go`, `common.cancel` |

### 10.7 Chosen by AI, can be changed

| # | Choice |
|---|---|
| 35 | An action shows only when every selected item has one of its types |
| 36 | The actions of plugins stand in their own group of the right-click menu, after Share |
| 37 | A source section starts folded, also after a restart, so it is never asked at start |
| 39 | The level stands in a box of its own on D18, larger than the rest |
| 40 | A merged PDF is called Merged.pdf, as several items give Archive.zip; the pages of a split PDF are called by the name of the PDF and a number |

### 10.8 Criteria mapped to screens

| Story | Screen |
|---|---|
| US-46 | 10.2, D18 (10.3), 10.4 for a changed plugin |
| US-47 | 10.2, 10.4; messages for faults |
| US-48 | SC2 right-click, SC4 and 10.5 for the line of text, SC5, SC7, 10.4 |
| US-49 | SC2 details, SC14, SC15, SC3 and 10.5 |
| US-50 | 10.2 for `plug.state.noSandbox`; 10.4 for `plug.access` (AC18); no screen of its own |
| US-51 | 10.2; no screen of its own |
| US-52 | 10.5, SC5, SC2 |
| US-53 | SC3 and 10.5 |
