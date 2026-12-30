# What run 6 changed in the parts of runs 1 to 5

`werfcore-test` has all commands, options, output and exit codes of before. New are the group `plugin` and the line `pluginCall` of a session (docs/CLI.md).

## Behaviour that is different

| Change | Files | Needed by |
|---|---|---|
| The settings have a seventh tab, Plugins | SettingsView, PluginsTab | US-46/AC1, SCREENS phase 6 |
| The right-click menu and the one bar with `>` show the actions of plugins that fit the selection. Without a plugin that is on nothing of it shows | Menus, Actions, Bar | US-48/AC1, NAVIGATION 8 |
| The one bar can ask for one line of text, with the label of a plugin | Bar, BarView | US-48/AC2 |
| The list of keys in the settings also has the actions of plugins, and such a key can be taken | SettingsView, Commands | NAVIGATION 8 |
| The columns of a pane, "Arrange By" and the order can be those of a plugin. In a narrow pane they give way after Kind, Tags and Git, and before Changed and Size | Browsing, PaneViews, ListView, PaneView, Menus | US-49/AC1, AC4, AC8 |
| The sidebar has a section for each source of a plugin, folded at every start | SidebarView, Places, Workspaces, Keyboard | US-49/AC12 to AC16 |
| The preview of a file that Werf does not draw itself, or that it cannot read, can come from a plugin, before Quick Look. A line names the plugin | Preview, PreviewReader, PreviewView, Look | US-49/AC9 to AC11 |
| The Info tab has a line for each plugin column that is on | Info, InfoView | US-49/AC6 |
| Ghost files, the message after a run, undo and Recent Moves name the plugin when the plan is of one | Changes, BottomView, PanelViews | US-48/AC3, AC4 |
| A ghost row for a folder that the plan makes has the picture of a folder. It had that of a file, also for a plan of Claude | Keyboard, ListView | US-48/AC19 |
| **Music, the TV folder in Movies, and every library of Photos, Music and TV count as folders that macOS asks about.** Werf does not read them by itself, so Music, Movies and Pictures have no size in the list before Full Disk Access. macOS asked for the media library at the first start | AskedFolders | finish line "without a question", US-14 |
| **The terminal answers a question of a program only when a program is reading the keys.** In run 5c a file with such questions, shown with `cat`, put the answers at the prompt | TerminalProcess, TerminalScreen, Lower | US-44/AC13 |
| One more guarded setting, "Use plugins", on at first. Like the others it can be switched on only by a real press | Access, Preferences | US-47/AC2, AC3 |

## Additions that change nothing for what was there

| Addition | Files | Needed by |
|---|---|---|
| The origin `plugin`, the step `place`, and `plugin` in a plan and a move | Model, Planner, Runner, Recovery, OperationQueue, GhostPlan | US-48/AC3, AC12, 5.10 |
| The check of the steps of a session is now two parts, so a plan of a plugin uses the same one | SessionTools | US-48/AC8, AC9 |
| `Column` and `Grouping` are no plain lists any more, for a plugin adds to them. The words in the files are the same | Browsing, PaneViews | US-49 |
| Keys of actions, `preferences.keys` with `plugin:<id>.<name>` | Commands, Preferences | NAVIGATION 8 |
| The settings `pluginsOn`, `pluginMemoryMB`, `pluginDataMB`, `secretFiles` | Preferences | US-47, 5.10 |
| Werf's own record of each yes, in `access.json` | Access | US-46/AC20 |
| The kind `plugin` of the log, `pluginApproved` and `pluginTakenBack` | Records | US-47/AC15 |
| A file of the state folder that is read, saved and set aside like those of the data folder | Storage, StateFolder, DataFiles | `plugins.json`, 5.10 |
| How to start a program without Werf's own access moved from WerfLink to WerfSystem, so that both use one piece of code | Shell, PluginProcess | US-50/AC9 |
| `Programs.run` can also read what a program writes to standard error | Programs | US-46/AC18 |
| A sheet of Werf's own can hang on the settings window | Dialogs, MainWindow | US-46/AC3 |
| A Markdown page without pictures | MarkdownPage | US-49/AC10 |
| `pluginTimes`, `sandbox`, `programs`, and `plugins` in the state of the test build | TestWorld, TestDriver | 5.9 |
| WerfSystem uses the MCP Swift SDK. Only WerfLink did | Package.swift | US-47, 5.10 |

## Tests and scripts that changed

| What | Why |
|---|---|
| `Tests/pictures` | 17 made anew. 8 are new and 9 are settings with one tab more. `settings-lists` also shows the line for the limit of a zip, which run 5c added without a new picture |
| `zips.py`, `work.py`, `sessions.py` | three scenarios looked before the app had answered. They wait now. What they check is the same |
| `werf.py` | a menu can also be waited for with a quoted name |
| `smoke.py` | also installs, approves, runs and undoes a plugin, and waits after a key before the next press |
| `stack.sh`, `check-release.sh` | version 0.6. `up` builds the four plugins too. The check looks for `pluginTimes`, and that no app holds a plugin, its id or its texts |
| `lower.py`, `sessions.py` | two new scenarios for US-44: `us44_a_file_with_queries` and `us44_another_listener` |
| `TerminalTests`, `LinkTests` | the calls have the extra values that say who reads the keys and whether the program is a shell. What they check is the same, and `itIsKnownWhoReadsTheKeys` and `whatACommandWroteIsNoQuestionOfTheShell` are new |
| `ViewDataTests` | new cases for the folders and libraries that macOS asks about |
| `Tests/stage/Steps.swift` | a click goes to the window that has the keyboard, also when macOS leaves it behind another one |
| `measure.py` | `plugged`: five plugins on, five off, and the time of a call |
| `mutate.py` | the safety rules of this run, and only some of them by name |
| `first_start.sh` | new: the first start of Werf.app in a virtual Mac, with a look at the questions of macOS |

# What run 5 changed in the parts of runs 1 to 4

`werfcore-test` has all commands, options, output and exit codes of before. New are `compare`, `sync`, `zip` and `extract` (docs/CLI.md).

## Behaviour that is different

| Change | Files | Needed by |
|---|---|---|
| The status bar has three buttons for the lenses at its right end | BottomView | US-40/AC1 to AC3, SCREENS 9 |
| A double click, Cmd-Down or Open on a zip shows its inside in the pane. A setting gives it back to macOS | Zips, Actions | US-37/AC1, US-43/AC5, D32 |
| The right-click menu of an item has Zip, and that of a zip has Unzip | Menus | US-37/AC9, US-38/AC1 |
| "Launch" of the boat also has Zip | Boat, BoatPanel, Menus | US-38/AC4 |
| The menu View has Compare, Make the Same and the lenses, the menu File has Zip and Unzip | Commands, Menus | US-35/AC6, US-36/AC1, US-40/AC5 |
| The settings, tab Lists, have three more switches and the column Git | SettingsView, Preferences | US-39/AC1, US-43/AC5 |
| An empty folder shows the duck above its text, in a pane of 260 points or higher | ListView | US-42/AC1 |
| The status line is higher while the duck stands in it, from the tenth second of a run | PanelViews, BottomView | US-42/AC2 |
| A folder can have marks for what changed since the last visit, and for what changes now | Lenses, ListView, Marks | US-41 |
| The last visit of a folder is also noted at a start, at a quit and when its tab goes behind another | Panes, Preferences | US-41/AC1, AC8 |
| A refused press on a setting or a question that gives wider access is `accessRefused` in the log. It was `notRealRefused` | Claude, Dialogs | US-43/AC9 |
| Only items that are done are selected after a run, and an item that is skipped by choice does not count for the size of a run | Changes | US-36/AC11, AC15 |
| In a list of ghost files, the word of a state may use the free space behind the name | ListView | US-36/AC5, AC11 |
| The time `folderShown` is dropped when a zip opens, and `zipShown` when a folder opens. Each opening counts from its own press | TestDriver, Panes | US-37/AC15, 5.9 |

## Additions that change nothing for what was there

| Addition | Files | Needed by |
|---|---|---|
| Steps of the kind `zip` and `extract`, `why`, `zip`, `items` in a plan, `sync` facts, `refused` in a result | Model, Planner, Runner, Recovery | US-36 to US-38 |
| `survey` and `linkTarget` of a file system: a folder with the items that cannot be read by name | Storage, RealFileSystem, MemoryFileSystem | US-36/AC16, AC19 |
| The lane for long work also takes zip and unzip | OperationQueue | US-37/AC26, US-38/AC6 |
| Own changes per folder, `seen` and at most 200 names, in `folders.json` | Preferences | US-41/AC11 |
| WerfLink starts git without the right to download files | WerfLink | US-39/AC8 |
| ZIPFoundation 0.9.21 | Package.swift | US-37, US-38 |
| The fields and answers of 5.9 for phase 4 | TestWorld, TestDriver | US-35 to US-43 |

## Tests and scripts that changed

| What | Why |
|---|---|
| `Tests/pictures` | made anew. 12 are new. In the old ones the three lens buttons, the new settings and the duck are the only differences, and ghost files stand still, for the pictures now ask for less motion |
| `werf-stage` | takes the window that says it has the keyboard. It took the one in front, and macOS does not always bring a new window of an app in the background to the front |
| `werf-drive`, `werf-stage` | new steps `point`, `keydown`, `keyup`, and `scroll` for the real screen |
| `smoke.sh`, `smoke.py` | compares two folders, opens a zip, and looks for Swift itself instead of a developer folder |
| `stack.sh`, `check-release.sh` | version 0.4, the new names of 5.9 |
| `mutate.py` | the safety rules of this run, and the name of a test that fails without a fault |

# What run 4 changed in the parts of runs 1 to 3

`werfcore-test` has the same commands, options, output and exit codes.

## Behaviour that is different

| Change | Files | Needed by |
|---|---|---|
| The toolbar has buttons for the three views, for Arrange and for the preview area. The one bar is a little to the right of where it was | ToolbarView | US-24/AC1, US-29/AC1, US-30, SCREENS 8 |
| The titles in the sidebar fold on a click and have a small mark. The section Workspaces stands above Favorites | SidebarView | US-28, US-34, SCREENS 8 |
| The first opening of the lower area shows two halves: a terminal, and Preview with Info. Who used it before finds it as it was | Lower, LowerArea | US-24/AC6, AC24 |
| The settings have a sixth tab, Look, so the window is 40 points wider | SettingsView | US-32, US-28/AC5 |
| A folder that was never opened starts as icons when more than half of it, and at least five files, are pictures | PaneViews.swift, Panes | US-29/AC4 |
| In columns the arrows left and right go through the columns | Keyboard, PaneViews | US-29/AC10, NAVIGATION 6 |
| Cmd-Z also takes back a change of tags | Runner, TagFiles | US-31/AC5, D30 |
| In a folder too narrow for all columns, they go in the order: created, added, kind, tags, changed, size | Browsing | US-31/AC6 |
| An SVG picture is drawn by Werf, a Markdown file and code are drawn as such in the Quick Look window too. Before, they were plain text | PreviewReader | US-25/AC9, D30 |
| Colours of Werf follow the theme. The first theme, Harbour, has the colours of runs 2 and 3 | Theme, Themes | US-32, P7 |
| The state files have a version. One of a later version is not written over | VersionFolder | P4, NAT-16 |
| Programs, plans and the ends of sessions are followed by events of macOS, not by a look once a second | ProcessWatch, Lower, Claude, LinkDesk | P5, ARCHITECTURE 6.3 |
| The log has a line of the kind `security` when a guarded setting gives more access, or less | Claude | P6, OWT-A09 |
| Tags of files in a folder that macOS asks about are not read before the user opens such a folder | FolderReader, RealFileSystem | finish line "without a question", US-31 |
| Fields `view` and `group` in `folders.json`, `folded`, `unfolded`, `preview`, `previewWidth` and `showsTags` in `window.json`, seven new settings, and `workspaces.json` | Preferences, Workspaces | US-24 to US-34 |

| Lines of `versions/changes.jsonl` and the list `.werf-inventory` have `version` 1. The earlier version of an item is in `copy`, and was in `version`. Old lines are read | Changes, VersionFolder | P4, NAT-16 |
| A grey menu line and a grey button give their reason to VoiceOver as help. It was only under the pointer | Menus, Controls | US-27/AC11 and AC14, US-30/AC9 |

## Additions that change nothing for `werfcore-test`

| Addition | Files | Needed by |
|---|---|---|
| An operation that sets tags, with its undo | Model, Runner, Tags, FinderTags | US-31 |
| Keep Offline and Remove Download | RealFileSystem, CloudFiles | US-27 |
| Commands and keys of phase 3 | Commands | NAVIGATION 6 |
| The fields and answers of 5.9 for phase 3 | TestWorld, TestDriver | US-24 to US-34 |

## Tests and scripts that changed

| What | Why |
|---|---|
| SessionPlanTests, ViewDataTests, DataTests, LinkTests | new fields, the new lower area, the new order of columns, events in place of a look once a second |
| `lower.py`, `browse.py` | the lower area starts with two halves; the sidebar has titles that fold |
| `work.py`, us10_drag_out | closes the panel with recent moves before it clicks the row under it |
| `werf.py` | on a real screen a pause of 0.3 s after space, Esc and Cmd-W and 0.6 s after a line of a menu, for what goes away still takes a click that comes at once |
| RepairTests | also a guarded folder that is only selected, with preview and Info |
| `stack.sh` | version 0.3, and the resources of HighlightSwift in both apps |
| `smoke.sh` | the preview area on a picture, icons and back |
| `Tests/pictures` | made anew: every window has the new buttons and marks. The rest of the pictures of run 3 is the same to the eye |

# What run 3 changed in the parts of runs 1 and 2

`werfcore-test` has the same commands, options, output and exit codes. The one change in what it does is the first row. Phase 1 of the app looks, reads and reacts as before, except where SCREENS 7 and NAVIGATION 5 change it.

## Behaviour that is different

| Change | Files | Needed by |
|---|---|---|
| An undo or a put back also takes away a folder that the plan itself made, when it is empty again. Before, it stayed, because its date had changed | Runner | US-20/AC5, US-21/AC4 |
| Cmd-Z right behind a quick change waits for the end of that change, at most half a second. Before, it could say that there was nothing to undo, or take back the change before it | Changes, Actions | US-20/AC5; found by the test of US-6 |
| The boat and the Trash are areas of their own between the sidebar and the panes, for the keys that go from area to area | Keyboard, SidebarView | NAVIGATION 5, US-22/AC11 |
| Keys go to the program in the lower area while it has the keyboard, but for the ones of NAVIGATION 5 | Keyboard, WerfApplication | US-16/AC14, AC23 |
| The question at quit names programs and sessions too | Dialogs | US-16/AC10, US-17/AC9 |
| A full disk is also in the log at the moment that the run pauses | Changes | US-22/AC6 |
| The settings window closes without a fade, which could take the next click | MainWindow | US-19/AC13 |
| A folder that is read twice at once shows the first read too, so the end of a run finds its new item. Before, a new file could stay without its name field | Panes | US-13/AC2 |
| An item that a move cannot take out of its folder has the reason "no access to it". Before, it was "locked by another user" | Changes | US-15/AC19 |
| An order or columns chosen while the folder is read again stay | Panes | US-3/AC7 |

## Additions that change nothing for `werfcore-test`

| Addition | Files | Needed by |
|---|---|---|
| `Step.refused`: a step that is known to be impossible is shown, changes nothing and tells why | Model, Planner, Runner | US-20/AC23 |
| A step can go into a folder that an earlier step of the same plan makes | Planner | US-20/AC1, US-21/AC4 |
| A plan can hold its own choices, and ghost files can stand in more than one folder | GhostPlan | US-20/AC3, US-21/AC3 |
| Settings of the fifth tab, the boat and the lower area in the data files | Preferences | US-15/AC3, US-16/AC21, SCREENS 7 |
| Commands of phase 2, with the keys of NAVIGATION 5 | Commands | US-15 to US-21 |
| Log lines of the kind `security`, and the same events in the log of macOS | Records, World | US-22/AC6, AC9, NAT-11 |

New files are listed by subject in docs/ARCHITECTURE.md. They touch nothing of the runs before.

## Tests and scripts that changed

| What | Why |
|---|---|
| ModelTests, "areas and Esc" | the order of the areas (NAVIGATION 5) |
| ContractTests, the test of the lock | waits up to 2 seconds: a program that another test starts can hold a copy of the lock for a moment |
| `stack.sh`, `check-release.sh`, `smoke.sh` | the helper, the plugin, the icon, version 0.2, more names of 5.9, the boat and the lower area |
| `werf-drive` | places the window above the Dock, and gives a slow Mac 0.2 seconds before it says that somebody moved the pointer |
| `us14_values_and_restart` | also tries the key of New Claude Tab, and the new key before the restart |
| `us09_moves_later` | waits for the end of the run before it quits |
| The scenario of US-6 with drags | waits for the list to follow before the next drag |

# What run 2c changed in the parts of run 1

| Change | Files | Needed by |
|---|---|---|
| A run goes on, or waits for room, when the journal takes no line. Before, it ended without a result | Runner, OperationQueue, StateFolder | O6: US-7, US-9 |
| `OperationQueue.run` has `isAside`; `TrashKeeper` makes a plan and runs it in a given queue. The tool's `trash empty` works as before | OperationQueue, TrashKeeper | O7: US-8, US-11 |

Commands, options, output and exit codes of `werfcore-test` are as they were.

# What run 2b changed in the parts of run 1

| Change | Files | Needed by |
|---|---|---|
| `recover` does not end with 2 for a damaged or newer journal. It keeps the file as `<run>.jsonl.broken-<date>`, says so on stderr and recovers the others | Recovery, Storage, StateFolder, MemoryFileSystem, Main | O2: NAT-16, OWT-A10 |
| One whole first line in another form counts as a newer version. Before, the journal was removed. A line that was cut off still is | Storage | O2 |
| A run whose recovery fails gives a result with the reason, in place of exit code 1 | Recovery, RunControl | O2 |
| A new rule, `AskedFolders`, and the disks from the mount table of macOS. The tool uses neither | AskedFolders, MacPlaces | O1 |

RecoveryTests, "a journal with a line that was cut off, or that is not Werf's", expects the new behaviour.

# What run 2 changed in the parts of run 1

Run 1 froze `werfcore-test` (commands, options, output, exit codes) and the behaviour of `WerfCore`. Commands, options and exit codes are as they were. Every change in a frozen part is here, with the story that needs it.

## Behaviour that is different

| Change | Files | Needed by |
|---|---|---|
| Folders that a merge removed come back at an undo with their dates, tags and rights | Model, Storage, Runner, OperationQueue, RealFileSystem, MemoryFileSystem | US-9/AC21, D22 |
| `notKept` never names `rights` | Runner | D22 |

## Additions that change nothing for `werfcore-test`

| Addition | Files | Needed by |
|---|---|---|
| Error codes `downloadFailed` and `nothingReceived`, detail `protected` | Model | US-6/AC21, US-10/AC7, US-3/AC16 |
| An online only file is downloaded before a copy to another disk, with the event `downloading` | Storage, Runner, RealFileSystem | US-6/AC21, US-10/AC8 |
| A journal of the kind `receive`, and its recovery | Model, Storage, OperationQueue, Recovery | US-10/AC5 to AC7, AC11 |
| `Request.app` and `Plan.app`: the name of the other application | Model, Storage | US-10/AC7 |
| `Request.isSuggestion`: a name that Werf makes up may be changed to a free one | Model, Planner | US-13/AC1, AC2 |
| Folders of Werf itself are a setting, as the app has them outside its root | Storage, Planner | US-6, ARCHITECTURE 6.10 |
| `Planner.changedSteps`: which items changed while ghost files are open | Planner | US-6/AC16 |
| The queue: `nextUndo`, `undoRun`, `startUndo`, `uses`, `use`, `cancelAll`, `reopen` | OperationQueue | US-8/AC6 to AC13, US-9/AC12, US-5/AC19 |
| `forgetUndo`: the app takes "Delete Now" out of the undo list | OperationQueue | US-9/AC4, US-11 |
| Progress is told at most 10 times a second | Runner | US-8/AC1, AC2 |
| A run result holds its action and its plan | Model | US-9, texts of step 4 |
| Names from outside are made safe: `ItemName.fromOutside`, `visible` | ItemPath | US-10/AC11 |
| The real Trash of macOS, next to the test Trash | RealFileSystem, TrashKeeper | US-11, FD4 |
| Emptying the Trash leaves `.DS_Store` out of the count, and tells what else is there | TrashKeeper | US-11/AC6, AC8 |
| The limits of a disk can change while the app runs | RealFileSystem | ARCHITECTURE 5.9, `disks` |
| The Trash of the storage in memory has the name `.trash-in-memory` | MemoryFileSystem | ARCHITECTURE 5.9: Werf.app may not hold a name of the test build |

New files in `WerfCore` and `WerfSystem` are listed in docs/ARCHITECTURE.md by subject. They touch nothing of run 1.

## Tests of run 1 that changed

| Test | Why |
|---|---|
| RunTests, "what a disk cannot keep" | expects no `rights` any more (D22) |
| PlannerTests, RunTests, RecoveryTests, FileSystemContract | the new name of the Trash in memory |
| `smoke.sh` | the same steps, and after them the app |
| `stack.sh` | places and signs three things in place of one |
