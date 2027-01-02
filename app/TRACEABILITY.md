# Traceability

All 263 criteria of US-1 to US-14, all 153 of US-15 to US-22, all 155 of US-24 to US-34 all 161 of US-35 to US-43, all 24 of US-44 and US-45, all 122 of US-46 to US-53 and all 30 of US-63 to US-67. US-54 to US-62, built by hand in the runs 5d to 6l, are not in this file: their tests carry the number of the story. Code is in `Sources/`: a name without `.swift` is a file of the app (`Sources/Werf/Model` or `Sources/Werf/Views`).

Tests of the core are in `Tests/WerfCoreTests` and `Tests/WerfSystemTests` (FileSystemContract, ToolTests, LinkTests, TerminalTests), and the model of the app in `Tests/WerfAppTests` (ChangeTests, WindowTests, SessionModelTests). Names with `us` are scenarios in `Tests/app`; they use the app as a person does. `docs/TESTING.md` says how to run them.

A criterion that a person must check, or that has less than a full test, says so in the last column. That is on purpose: an empty note means that the test checks the result of the criterion.

## Criteria

| Criterion | Code | Tests of the core | Tests of the app | Note |
|---|---|---|---|---|
| US-1/AC1 | Panes, Drops, Places |  | us01_downloads_newest_first |  |
| US-1/AC2 | Planner.swift, Panes, Drops, Places | PlannerTests: drop and paste rules (US-6/AC1); hidden pane, ghost files for F6 and not for a drop | us01_drops_and_clouds | The place is a folder path. |
| US-1/AC3 | Planner.swift, Panes, Drops, Places | PlannerTests: drop and paste rules | us05_drop_place_and_favorite | As above, for a favorite. |
| US-1/AC4 | Planner.swift, Panes, Drops, Places | PlannerTests: drop and paste rules | us01_other_disk_and_eleven | A drop on another disk copies. |
| US-1/AC5 | Planner.swift, Panes, Drops, Places | PlannerTests: a clash with its choices and facts | us01_drops_and_clouds | `showGhosts` is true. |
| US-1/AC6 | Planner.swift, Panes, Drops, Places | PlannerTests: ghost files from 11 items on, a setting | us01_other_disk_and_eleven | `showGhosts` is true. |
| US-1/AC7 | OperationQueue.swift, Panes, Drops, Places | QueueTests, ToolTests: a session: undo | us01_drops_and_clouds |  |
| US-1/AC8 | Panes, Drops, Places |  | us01_drops_and_clouds |  |
| US-1/AC9 | Panes, Drops, Places |  | us01_drops_and_clouds |  |
| US-1/AC10 | Panes, Drops, Places |  | us01_drops_and_clouds |  |
| US-1/AC11 | Planner.swift, Panes, Drops, Places | PlannerTests: refusals that no choice can change | us01_drops_and_clouds | `refusedSource`, `alreadyThere` |
| US-1/AC12 | Panes, Drops, Places |  | us01_into_itself_and_hidden_pane |  |
| US-1/AC13 | Planner.swift, Panes, Drops, Places | PlannerTests: refusals that no choice can change | us01_into_itself_and_hidden_pane | `refusedSource`, `intoItself` |
| US-2/AC1 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_find, us02_scope_kind_and_more |  |
| US-2/AC2 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_scope_kind_and_more |  |
| US-2/AC3 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_scope_kind_and_more; ViewDataTests: kind and date |  |
| US-2/AC4 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_find, us02_scope_kind_and_more |  |
| US-2/AC5 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us12_filters |  |
| US-2/AC6 | Bar, BarView, Search.swift, Spotlight.swift, Look |  |  | Not measured with a monitor. No source of Werf names a network API, and the entitlements ask for none. |
| US-2/AC7 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_silent_and_not_indexed |  |
| US-2/AC8 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_silent_and_not_indexed |  |
| US-2/AC9 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_plain_words, us02_scope_kind_and_more |  |
| US-2/AC10 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_plain_words; ViewDataTests: a text never becomes a part of the query |  |
| US-2/AC11 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_scope_kind_and_more |  |
| US-2/AC12 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_plain_words |  |
| US-2/AC13 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_online_result |  |
| US-2/AC14 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_quick_look |  |
| US-2/AC15 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_quick_look |  |
| US-2/AC16 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_quick_look | The page is read as text. The page asks for a picture of a server; no test counts the connections. |
| US-2/AC17 | Bar, BarView, Search.swift, Spotlight.swift, Look |  | us02_quick_look |  |
| US-3/AC1 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | smoke, us04_layout; WindowTests: starts on home and Downloads |  |
| US-3/AC2 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_active_pane |  |
| US-3/AC3 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_active_pane |  |
| US-3/AC4 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_path_back_sort |  |
| US-3/AC5 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_path_back_sort; WindowTests: history and tabs |  |
| US-3/AC6 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_path_back_sort |  |
| US-3/AC7 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift | RereadTests: an order picked during a read | us03_path_back_sort |  |
| US-3/AC8 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_path_back_sort |  |
| US-3/AC9 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_path_back_sort |  |
| US-3/AC10 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_sizes_hidden_outside |  |
| US-3/AC11 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_sizes_hidden_outside |  |
| US-3/AC12 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_sizes_hidden_outside |  |
| US-3/AC13 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_sizes_hidden_outside; WindowTests: follows other programs |  |
| US-3/AC14 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | reports/app-times.py start |  |
| US-3/AC15 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | reports/app-times.py folders |  |
| US-3/AC16 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_protected, us03_protected_by_path; WindowTests: a protected folder in the bar |  |
| US-3/AC17 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_gone_folders |  |
| US-3/AC18 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | reports/app-times.py folders |  |
| US-3/AC19 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_exfat_and_selection |  |
| US-3/AC20 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_online_size |  |
| US-3/AC21 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_gone_folders |  |
| US-3/AC22 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  |  | Left out by build.yaml: a person checks it. |
| US-3/AC23 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_path_back_sort; ViewDataTests: folders stand above the files in every order |  |
| US-3/AC24 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_exfat_and_selection |  |
| US-4/AC1 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_divider |  |
| US-4/AC2 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_divider |  |
| US-4/AC3 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_divider |  |
| US-4/AC4 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_divider |  |
| US-4/AC5 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_divider; ViewDataTests: columns give way |  |
| US-4/AC6 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_layout |  |
| US-4/AC7 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_divider |  |
| US-4/AC8 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_layout, us04_restart_with_gone_folder |  |
| US-4/AC9 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_layout |  |
| US-4/AC10 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_restart_with_gone_folder |  |
| US-4/AC11 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_narrow_window |  |
| US-4/AC12 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_divider |  |
| US-4/AC13 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_restart_with_gone_folder |  |
| US-4/AC14 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_tabs, us04_layout |  |
| US-4/AC15 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_tabs |  |
| US-4/AC16 | Panes, Preferences.swift, MainWindow, PaneView |  | us04_tabs |  |
| US-5/AC1 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us01_drops_and_clouds |  |
| US-5/AC2 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_drop_place_and_favorite |  |
| US-5/AC3 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_places |  |
| US-5/AC4 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_places |  |
| US-5/AC5 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_places; WindowTests: places and favorites stay |  |
| US-5/AC6 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_eject | Devices. A shared location has no scenario; ToolTests: what macOS says about disks. |
| US-5/AC7 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_finder_and_sections |  |
| US-5/AC8 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_finder_and_sections |  |
| US-5/AC9 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_finder_and_sections |  |
| US-5/AC10 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_finder_and_sections |  |
| US-5/AC11 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_finder_and_sections |  |
| US-5/AC12 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_finder_and_sections |  |
| US-5/AC13 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_recent_ten |  |
| US-5/AC14 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_missing_and_broken |  |
| US-5/AC15 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_drop_place_and_favorite, us05_eject |  |
| US-5/AC16 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_finder_and_sections |  |
| US-5/AC17 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_missing_and_broken |  |
| US-5/AC18 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_eject |  |
| US-5/AC19 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_eject |  |
| US-5/AC20 | Places, PlacesView, SidebarView, MacPlaces.swift, UserData.swift |  | us05_eject |  |
| US-6/AC1 | Planner.swift, Runner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: small copies and moves run without ghost files; RunTests: copy and move | us06_copy_move_undo, smoke |  |
| US-6/AC2 | Planner.swift, Runner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | the same two | us06_copy_move_undo, us06_merge_and_skip |  |
| US-6/AC3 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: drop and paste rules | us06_drags |  |
| US-6/AC4 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: drop and paste rules | us06_drags |  |
| US-6/AC5 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: ghost files from 11 items on, a setting | us06_ghosts_of_eleven |  |
| US-6/AC6 | Runner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | RunTests: copy and move; ToolTests: exit codes | us06_ghosts_of_eleven |  |
| US-6/AC7 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests (a plan changes nothing) | us06_ghosts_of_eleven |  |
| US-6/AC8 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: every clash needs a choice that is offered | us06_clash_choices |  |
| US-6/AC9 | Runner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | RunTests: replace, keep both, a folder as one item in the Trash; ToolTests: exit codes | us06_clash_choices |  |
| US-6/AC10 | Runner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | RunTests: replace, keep both | us06_clash_choices |  |
| US-6/AC11 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: every clash needs a choice that is offered | us06_for_all_and_compare, us06_merge_and_skip |  |
| US-6/AC12 | Runner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | RunTests: merge | us06_merge_and_skip |  |
| US-6/AC13 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: without a Trash a file can be replaced after a warning, a folder cannot | us06_disk_without_trash | warning `noTrash` |
| US-6/AC14 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: hidden pane | us06_hidden_same_changed | `targetShown` false |
| US-6/AC15 | Runner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | RunTests: a merge by move leaves exactly what was skipped; FileSystemContract: merge | us06_merge_and_skip |  |
| US-6/AC16 | Runner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | RunTests: what changed after the plan is skipped and listed | us06_hidden_same_changed |  |
| US-6/AC17 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: another capital is the same name; FileSystemContract: capitals | us06_disk_without_trash |  |
| US-6/AC18 | Changes, Drops, GhostPlan.swift, BottomView, ListView |  | us06_drags |  |
| US-6/AC19 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: a clash with its choices and facts | us06_for_all_and_compare; ChangeTests: compares a clash | `facts` in the clash |
| US-6/AC20 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: refusals that no choice can change | us06_hidden_same_changed |  |
| US-6/AC21 | Changes, Drops, GhostPlan.swift, BottomView, ListView |  | us06_no_network |  |
| US-6/AC22 | Changes, Drops, GhostPlan.swift, BottomView, ListView |  | us06_hidden_same_changed |  |
| US-6/AC23 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: drop and paste rules | us06_drags |  |
| US-6/AC24 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: drop and paste rules | us06_drags | `key` option |
| US-6/AC25 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: drop and paste rules | us06_drags | `key` command |
| US-6/AC26 | Changes, Drops, GhostPlan.swift, BottomView, ListView |  | us06_disk_without_trash |  |
| US-6/AC27 | Runner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | RunTests: a folder as one item in the Trash | us06_folder_in_itself_name |  |
| US-6/AC28 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: without a Trash | us06_disk_without_trash |  |
| US-6/AC29 | Planner.swift, Changes, Drops, GhostPlan.swift, BottomView, ListView | PlannerTests: an item inside the one that it would replace | us06_folder_in_itself_name |  |
| US-7/AC1 | Runner.swift | ToolTests: a copy of 100 MB that is killed after 50 MB |  |  |
| US-7/AC2 | Recovery.swift | ToolTests: 100 MB; RecoveryTests: recovery names what was not finished |  |  |
| US-7/AC3 | Runner.swift, Recovery.swift | FileSystemContract: a stop between any two calls and halfway through a file (copy, move, replace, merge, undo; memory, APFS, exFAT, without safe rename); ToolTests: a real KILL at every call; RecoveryTests: a stop at every step |  | The real KILL covers a move with a replace. For the other changes the stop is made inside the test process, after which nothing is cleaned up either. |
| US-7/AC4 | Runner.swift | QueueTests: a cancel halfway, and its undo; after a cancel nothing new is started |  |  |
| US-7/AC5 | Runner.swift | QueueTests: the disk gets full; FileSystemContract: a disk that gets full at 50% |  |  |
| US-7/AC6 | Runner.swift | RunTests: no access; FileSystemContract: a folder in which the user may not write |  |  |
| US-7/AC7 | Runner.swift | RunTests: a name that another program took in the meantime |  |  |
| US-7/AC8 | Runner.swift | RunTests and FileSystemContract: a file saved while its folder moves |  |  |
| US-7/AC9 | Runner.swift | RunTests: a merge by move leaves exactly what was skipped |  |  |
| US-7/AC10 | Recovery.swift | RecoveryTests: another program took the name while the old item was away |  |  |
| US-7/AC11 | Planner.swift, ItemPath.swift | ToolTests: exit codes, plans that were changed by hand |  |  |
| US-7/AC12 | Runner.swift | RunTests: links are moved as links |  |  |
| US-7/AC13 | Runner.swift | ToolTests: 2,000 files in one move |  |  |
| US-7/AC14 | Runner.swift, StateFolder.swift (SystemClock) | QueueTests: working time leaves out sleep |  | A real sleep is for a person. |
| US-7/AC15 | all | coverage and `Tests/tools/mutate.py`, see QUALITY.md |  | 98.3 % and 81 % (sample) |
| US-7/AC16 | Runner.swift | RunTests: what changed after the plan is skipped and listed |  |  |
| US-7/AC17 | Planner.swift | ToolTests: plans that were changed by hand; PlannerTests: a plan comes from outside |  |  |
| US-7/AC18 | RealFileSystem.swift | FileSystemContract: what a copy keeps |  |  |
| US-7/AC19 | Runner.swift | RunTests: what a disk cannot keep; FileSystemContract |  |  |
| US-7/AC20 | Recovery.swift | ToolTests: a stop, a disk that is away at recover, and that comes back |  |  |
| US-7/AC21 | Recovery.swift | RecoveryTests: a recovery that is stopped at every step; ToolTests: KILL |  |  |
| US-7/AC22 | Runner.swift, RealFileSystem.swift | RunTests: what a disk cannot keep; FileSystemContract: a disk that cannot keep something |  |  |
| US-7/AC23 | Runner.swift, RealFileSystem.swift | RunTests: what a disk cannot keep (US-7/AC22) |  | Rights are not named (D22). |
| US-8/AC1 | Changes, Dialogs, BottomView, PanelViews, WerfApplication |  | us05_eject, us08_pause_and_go_on |  |
| US-8/AC2 | Runner.swift, Changes, Dialogs, BottomView, PanelViews, WerfApplication | QueueTests: pause halfway; progress is told while a file is copied; ToolTests: every pause is told | us08_pause_and_go_on |  |
| US-8/AC3 | RunControl.swift, Changes, Dialogs, BottomView, PanelViews, WerfApplication | QueueTests: a pause works inside a file | us08_pause_and_go_on |  |
| US-8/AC4 | Changes, Dialogs, BottomView, PanelViews, WerfApplication |  | us08_notifications_and_window |  |
| US-8/AC5 | Changes, Dialogs, BottomView, PanelViews, WerfApplication |  | smoke, us04_layout |  |
| US-8/AC6 | Changes, Dialogs, BottomView, PanelViews, WerfApplication |  | us08_quit_question |  |
| US-8/AC7 | OperationQueue.swift, Changes, Dialogs, BottomView, PanelViews, WerfApplication | QueueTests: finish and then quit | us08_quit_question |  |
| US-8/AC8 | OperationQueue.swift, Changes, Dialogs, BottomView, PanelViews, WerfApplication | QueueTests: a cancel halfway | us08_quit_now_and_crash | `cancel`, then `quit` |
| US-8/AC9 | Changes, Dialogs, BottomView, PanelViews, WerfApplication |  | us08_quit_question | The test sends `logOut`; a real log out is for a person. |
| US-8/AC10 | Recovery.swift, Changes, Dialogs, BottomView, PanelViews, WerfApplication | RecoveryTests: recovery names what was not finished | us08_quit_now_and_crash |  |
| US-8/AC11 | OperationQueue.swift, Changes, Dialogs, BottomView, PanelViews, WerfApplication | QueueTests: quick work passes a long copy; a folder and what is inside it overlap | us08_pause_and_go_on |  |
| US-8/AC12 | Changes, Dialogs, BottomView, PanelViews, WerfApplication |  | us08_quit_question |  |
| US-8/AC13 | OperationQueue.swift, Changes, Dialogs, BottomView, PanelViews, WerfApplication | QueueTests: finish and then quit takes no new work | us08_quit_question | `cancelled`, `quitting` |
| US-8/AC14 | Runner.swift, Changes, Dialogs, BottomView, PanelViews, WerfApplication | ToolTests: a disk that is pulled out; QueueTests: the same in memory | us08_disk_pulled | `gone`, `driveGone` |
| US-8/AC15 | Runner.swift, Changes, Dialogs, BottomView, PanelViews, WerfApplication | QueueTests: pause halfway, then go on | us08_pause_and_go_on |  |
| US-8/AC16 | Runner.swift, Changes, Dialogs, BottomView, PanelViews, WerfApplication | QueueTests: a cancel halfway | us08_cancel_and_undo |  |
| US-8/AC17 | Changes, Dialogs, BottomView, PanelViews, WerfApplication |  | us08_notifications_and_window |  |
| US-8/AC18 | Changes, Dialogs, BottomView, PanelViews, WerfApplication |  | us08_notifications_and_window |  |
| US-8/AC19 | Changes, Dialogs, BottomView, PanelViews, WerfApplication |  | us08_short_run_is_silent |  |
| US-9/AC1 | OperationQueue.swift (UndoPlanner), Moves, Changes, PanelViews | UndoTests: 200 files, of which one changed | us06_copy_move_undo |  |
| US-9/AC2 | OperationQueue.swift, Moves, Changes, PanelViews | UndoTests: copies go to the Trash | us06_copy_move_undo |  |
| US-9/AC3 | OperationQueue.swift, Runner.swift, Moves, Changes, PanelViews | UndoTests: a replace comes back; ToolTests: a session, on two disks | us06_for_all_and_compare | In the app the undo of a copy with a replace. |
| US-9/AC4 | OperationQueue.swift, Moves, Changes, PanelViews | UndoTests: the last action first | us09_undo_refusals |  |
| US-9/AC5 | OperationQueue.swift, Moves, Changes, PanelViews | UndoTests: nothing changes when the only item cannot go back | us09_undo_refusals |  |
| US-9/AC6 | OperationQueue.swift, Moves, Changes, PanelViews | QueueTests: undo without a run before it | us09_undo_refusals | Undo is in memory only (FD2). |
| US-9/AC7 | Storage.swift (MovesBook), Moves, Changes, PanelViews | MovesTests: the list, its age and emptying it | us09_recent_moves, us09_moves_later |  |
| US-9/AC8 | Storage.swift (MovesBook), Moves, Changes, PanelViews | MovesTests | us09_moves_later | The entry has the new place. |
| US-9/AC9 | Planner.swift, Moves, Changes, PanelViews | MovesTests: put back shows first, then does it | us09_recent_moves |  |
| US-9/AC10 | Planner.swift, Moves, Changes, PanelViews | MovesTests: what cannot go back stays, with the reason | us09_moves_later |  |
| US-9/AC11 | Storage.swift (MovesBook), Moves, Changes, PanelViews | MovesTests: the list, its age; ToolTests: recent moves with a set clock | us09_moves_later |  |
| US-9/AC12 | Runner.swift, Moves, Changes, PanelViews | UndoTests: without a Trash an undo deletes only what Werf copied | us09_no_trash |  |
| US-9/AC13 | Recovery.swift, Storage.swift (MovesBook), Moves, Changes, PanelViews | RecoveryTests: recovery lists what was finished |  |  |
| US-9/AC14 | Storage.swift (MovesBook), Moves, Changes, PanelViews | MovesTests: emptying it | us09_moves_later |  |
| US-9/AC15 | Moves, Changes, PanelViews |  | us09_moves_later |  |
| US-9/AC16 | OperationQueue.swift, Moves, Changes, PanelViews | QueueTests: a cancel halfway, and its undo | us08_cancel_and_undo |  |
| US-9/AC17 | Planner.swift, Moves, Changes, PanelViews | MovesTests: put back; ToolTests: recent moves | us09_recent_moves |  |
| US-9/AC18 | Planner.swift, Moves, Changes, PanelViews | MovesTests: what cannot go back stays | us09_undo_refusals |  |
| US-9/AC19 | Planner.swift, Moves, Changes, PanelViews | MovesTests: what cannot go back stays | us09_no_trash |  |
| US-9/AC20 | OperationQueue.swift, Moves, Changes, PanelViews | UndoTests: 200 files, of which one changed |  |  |
| US-9/AC21 | Runner.swift, OperationQueue.swift, Moves, Changes, PanelViews | RunTests, FileSystemContract: a merge by move removes the empty folders, and undo makes them again |  | D22 |
| US-9/AC22 | OperationQueue.swift, Storage.swift, Moves, Changes, PanelViews | MovesTests: the list | us09_undo_refusals | D22 |
| US-10/AC1 | Drops, Dragging, TestDriver |  |  | Left out by build.yaml: a person checks it. |
| US-10/AC2 | Drops, Dragging, TestDriver |  | us10_drag_out | With `dragOut` of 5.9. A drag to a real Finder window was not tried. |
| US-10/AC3 | Planner.swift, Drops, Dragging, TestDriver | RunTests: copy and move; PlannerTests: drop rules | us10_drops | `from` finder |
| US-10/AC4 | Planner.swift, Drops, Dragging, TestDriver | PlannerTests: drop rules | us10_drops | `from` other |
| US-10/AC5 | Drops, Dragging, TestDriver |  | us10_drops | Left out by build.yaml: a person checks it with a mail application. Here a made-up application. |
| US-10/AC6 | Drops, Dragging, TestDriver |  |  | Left out by build.yaml: a person checks it. |
| US-10/AC7 | Drops, Dragging, TestDriver |  | us10_drops |  |
| US-10/AC8 | Drops, Dragging, TestDriver |  | us10_drag_out |  |
| US-10/AC9 | Drops, Dragging, TestDriver |  | us10_drag_out |  |
| US-10/AC10 | Planner.swift, Drops, Dragging, TestDriver | PlannerTests: a clash with its choices | us10_drops |  |
| US-10/AC11 | Drops, Dragging, TestDriver |  | us10_drops |  |
| US-10/AC12 | RealFileSystem.swift, Drops, Dragging, TestDriver | ToolTests: the mark of a download stays |  | Here every copy keeps the mark. |
| US-10/AC13 | Drops, Dragging, TestDriver |  | us10_drops |  |
| US-10/AC14 | Planner.swift, Drops, Dragging, TestDriver | PlannerTests: paste copies | us12_finder_keys |  |
| US-10/AC15 | Drops, Dragging, TestDriver |  | us12_finder_keys | The pasteboard holds file URLs. A paste in a real Finder window was not tried. |
| US-11/AC1 | Runner.swift, Changes, Dialogs, SidebarView | RunTests: Trash and delete now | us11_trash |  |
| US-11/AC2 | Planner.swift, Changes, Dialogs, SidebarView | PlannerTests: delete | us11_trash | `declined` without `confirm` |
| US-11/AC3 | Planner.swift, Changes, Dialogs, SidebarView | PlannerTests: delete | us11_trash |  |
| US-11/AC4 | Planner.swift, Changes, Dialogs, SidebarView | PlannerTests: delete | us06_disk_without_trash | `noTrash`, and the warning. |
| US-11/AC5 | TrashKeeper.swift, Changes, Dialogs, SidebarView | RunTests: the Trash of all disks | us11_trash_folder |  |
| US-11/AC6 | Main.swift, Changes, Dialogs, SidebarView | ToolTests: the question before the Trash is emptied | us11_trash |  |
| US-11/AC7 | Main.swift, Changes, Dialogs, SidebarView | ToolTests: the question before the Trash is emptied | us11_trash_folder |  |
| US-11/AC8 | TrashKeeper.swift, Changes, Dialogs, SidebarView | RunTests: emptied as it was counted; ToolTests: the question | us11_trash_folder |  |
| US-11/AC9 | OperationQueue.swift, Changes, Dialogs, SidebarView | RunTests: the Trash of all disks | us11_trash |  |
| US-11/AC10 | Runner.swift, Changes, Dialogs, SidebarView | RunTests: no access | us11_locked_and_link |  |
| US-11/AC11 | Runner.swift, Changes, Dialogs, SidebarView | RunTests: Trash and delete now | us11_trash |  |
| US-11/AC12 | Runner.swift, Changes, Dialogs, SidebarView | RunTests: Trash and delete now; FileSystemContract: delete | us11_locked_and_link |  |
| US-11/AC13 | TrashKeeper.swift, Changes, Dialogs, SidebarView | RunTests: the Trash of all disks | us11_trash_folder | `trash list`. |
| US-11/AC14 | Planner.swift, Changes, Dialogs, SidebarView | ToolTests: a file goes out of the Trash | us11_trash_folder |  |
| US-12/AC1 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_bar |  |
| US-12/AC2 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_bar |  |
| US-12/AC3 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_filters |  |
| US-12/AC4 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_bar |  |
| US-12/AC5 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_filters |  |
| US-12/AC6 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_bar |  |
| US-12/AC7 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_filters |  |
| US-12/AC8 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_bar, us04_divider | With other commands of the bar. |
| US-12/AC9 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_filters |  |
| US-12/AC10 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_all_menus | The menus and the key list are complete. Not every action was run with keys alone. |
| US-12/AC11 | Keyboard, Actions, Bar, Commands.swift, Menus |  | reports/app-times.py bar |  |
| US-12/AC12 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_filters |  |
| US-12/AC13 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_filters |  |
| US-12/AC14 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_filters; ViewDataTests: the filter |  |
| US-12/AC15 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_finder_keys, us11_trash, us13_names |  |
| US-12/AC16 | Keyboard, Actions, Bar, Commands.swift, Menus |  | us12_finder_keys, us04_tabs |  |
| US-13/AC1 | Runner.swift, Changes, Actions, Menus, ListView | RunTests: make, rename, duplicate, and undo each | us12_bar, us13_names |  |
| US-13/AC2 | Planner.swift, Changes, Actions, Menus, ListView | PlannerTests: names that Werf makes up; RunTests; RereadTests | us13_open_and_share |  |
| US-13/AC3 | Changes, Actions, Menus, ListView |  | us13_open_and_share |  |
| US-13/AC4 | Changes, Actions, Menus, ListView |  | us04_tabs, us03_path_back_sort |  |
| US-13/AC5 | Changes, Actions, Menus, ListView |  | us13_names |  |
| US-13/AC6 | Changes, Actions, Menus, ListView |  | us06_ghosts_of_eleven |  |
| US-13/AC7 | Planner.swift, Changes, Actions, Menus, ListView | PlannerTests: rename | us13_names |  |
| US-13/AC8 | Runner.swift, Changes, Actions, Menus, ListView | RunTests: make, rename, duplicate | us13_names |  |
| US-13/AC9 | Changes, Actions, Menus, ListView |  | us13_open_and_share |  |
| US-13/AC10 | Runner.swift, Changes, Actions, Menus, ListView | RunTests: no access | us13_typing_and_rights |  |
| US-13/AC11 | Changes, Actions, Menus, ListView |  | us13_open_and_share |  |
| US-13/AC12 | Planner.swift, Changes, Actions, Menus, ListView | PlannerTests: only a cut in Werf moves | us12_finder_keys |  |
| US-13/AC13 | Changes, Actions, Menus, ListView |  | us13_cut_and_quit |  |
| US-13/AC14 | ItemPath.swift, Changes, Actions, Menus, ListView | PlannerTests: rename | us13_open_and_share | `nameInvalid` |
| US-13/AC15 | Changes, Actions, Menus, ListView |  | us13_names | Typing replaces the part before the ending. |
| US-13/AC16 | Changes, Actions, Menus, ListView |  | us13_open_and_share |  |
| US-13/AC17 | Changes, Actions, Menus, ListView |  | us13_typing_and_rights |  |
| US-13/AC18 | Planner.swift, Changes, Actions, Menus, ListView | PlannerTests: paste copies | us12_finder_keys |  |
| US-13/AC19 | Changes, Actions, Menus, ListView |  | us13_open_and_share |  |
| US-13/AC20 | Changes, Actions, Menus, ListView |  | us13_open_and_share |  |
| US-14/AC1 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | us14_values_and_restart |  |
| US-14/AC2 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | us14_settings, us14_values_and_restart |  |
| US-14/AC3 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | us14_values_and_restart |  |
| US-14/AC4 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  |  | Left out by build.yaml: a person checks it. |
| US-14/AC5 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | reports/app-times.py idle | Left out by build.yaml: a person checks it. A short measurement is in QUALITY.md. |
| US-14/AC6 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | us06_no_network | The other scenarios need no network; no test ran with the network off. |
| US-14/AC7 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  |  | Left out by build.yaml: a person checks it. |
| US-14/AC8 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | us14_labels |  |
| US-14/AC9 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  |  | Left out by build.yaml: a person checks it. |
| US-14/AC10 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | us14_log_and_time; ToolTests: a line of the log |  |
| US-14/AC11 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | us14_release |  |
| US-14/AC12 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | us14_log_and_time |  |
| US-14/AC13 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | us14_files; ToolTests: a save is one step |  |
| US-14/AC14 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | us14_files |  |
| US-14/AC15 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | us14_files; ToolTests: only the user can read the files |  |

## Criteria of run 3

The column for the core also names tests of the system layer and of the model. Every session in these tests is the stand-in for Claude Code.

| Criterion | Code | Tests of the core | Tests of the app | Note |
|---|---|---|---|---|
| US-15/AC1 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_collect_move_undo |  |
| US-15/AC2 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_collect_move_undo |  |
| US-15/AC3 | Boat.swift, Boat, BoatView, BoatPanel | SessionModelTests: the boat holds paths and stays after a restart | us15_collect_move_undo |  |
| US-15/AC4 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_collect_move_undo |  |
| US-15/AC5 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_collect_move_undo |  |
| US-15/AC6 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_collect_move_undo |  |
| US-15/AC7 | Planner.swift, Boat |  | us15_missing_clash_and_no_rights |  |
| US-15/AC8 | PathPlacing.swift, Boat, Lower |  | us15_send_to_claude |  |
| US-15/AC9 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_panel_and_airdrop | `test.json` answers for AirDrop: the paths that would go to it are checked. |
| US-15/AC10 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_panel_and_airdrop |  |
| US-15/AC11 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_deeper_and_disk |  |
| US-15/AC12 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_collect_move_undo |  |
| US-15/AC13 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_panel_and_airdrop |  |
| US-15/AC14 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_missing_clash_and_no_rights |  |
| US-15/AC15 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_deeper_and_disk |  |
| US-15/AC16 | PathPlacing.swift, Boat, Lower |  | us15_send_to_claude |  |
| US-15/AC17 | Boat, Lower |  | us15_send_to_claude |  |
| US-15/AC18 | PathPlacing.swift, Boat, Lower |  | us15_send_to_claude |  |
| US-15/AC19 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_missing_clash_and_no_rights, us15_folder_that_keeps_its_item |  |
| US-15/AC20 | Boat.swift, Boat, BoatView, BoatPanel |  | us15_two_hundred |  |
| US-16/AC1 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_opens_and_follows |  |
| US-16/AC2 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_opens_and_follows |  |
| US-16/AC3 | TerminalProcess.swift, WerfLink/Shell, Lower | LinkTests: zsh with the user's own files follows over the channel, and runs nothing | us16_opens_and_follows |  |
| US-16/AC4 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_leaves_work_alone |  |
| US-16/AC5 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen | LinkTests: zsh with the user's own files follows over the channel, and runs nothing | us16_leaves_work_alone |  |
| US-16/AC6 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_leaves_work_alone |  |
| US-16/AC7 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_tabs_halves_restart |  |
| US-16/AC8 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_tabs_halves_restart |  |
| US-16/AC9 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_tabs_halves_restart |  |
| US-16/AC10 | Dialogs, Lower |  | us16_quit |  |
| US-16/AC11 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_window_closed |  |
| US-16/AC12 | Terminals in World.swift, Actions |  | us16_other_shell_and_app | The witness line names the program and the folder. Warp itself is not started. |
| US-16/AC13 | Terminals in World.swift, Actions |  | us16_other_shell_and_app |  |
| US-16/AC14 | Keyboard |  | us16_opens_and_follows |  |
| US-16/AC15 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_tabs_halves_restart |  |
| US-16/AC16 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen | LinkTests: zsh with the user's own files follows over the channel, and runs nothing | us16_opens_and_follows |  |
| US-16/AC17 | WerfLink/Shell | LinkTests: a shell starts without Werf's access, and with it when the setting is on |  | Left out: a person checks it. A test shows which process macOS holds responsible. |
| US-16/AC18 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_other_shell_and_app |  |
| US-16/AC19 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_long_output |  |
| US-16/AC20 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_tabs_halves_restart |  |
| US-16/AC21 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_tabs_halves_restart |  |
| US-16/AC22 | LowerArea.swift, TerminalProcess.swift, Lower, LowerView, TerminalScreen |  | us16_tabs_halves_restart |  |
| US-16/AC23 | Keyboard |  | us16_long_output |  |
| US-16/AC24 | Dialogs, Lower |  | us16_quit |  |
| US-16/AC25 | WerfLink/Shell, Claude, SettingsView |  |  | Left out: a person checks it, as above. |
| US-17/AC1 | LowerArea.swift, PathPlacing.swift, Lower, LowerView |  | us17_session_in_a_tab | With the stand-in for Claude Code. No real session was started. |
| US-17/AC2 | LowerArea.swift, PathPlacing.swift, Lower, LowerView |  | us17_session_in_a_tab |  |
| US-17/AC3 | LowerArea.swift, PathPlacing.swift, Lower, LowerView |  | us17_session_in_a_tab |  |
| US-17/AC4 | LowerArea.swift, PathPlacing.swift, Lower, LowerView |  | us17_session_in_a_tab |  |
| US-17/AC5 | LowerArea.swift, PathPlacing.swift, Lower, LowerView | LowerTests: absolute, in single quotes, one space between them | us17_session_in_a_tab |  |
| US-17/AC6 | LowerArea.swift, PathPlacing.swift, Lower, LowerView | LowerTests: only where no question can be open | us17_session_in_a_tab |  |
| US-17/AC7 | LowerArea.swift, PathPlacing.swift, Lower, LowerView |  | us17_stop_and_continue |  |
| US-17/AC8 | LowerArea.swift, PathPlacing.swift, Lower, LowerView |  | us17_stop_and_continue |  |
| US-17/AC9 | Dialogs, Lower |  | us17_stop_and_continue |  |
| US-17/AC10 | Programs.swift, Lower |  | us17_not_installed |  |
| US-17/AC11 | Sessions.swift, WerfLink/Hook, Lower | AccessTests: `/clear` gives a new conversation, and the start folder stays | us17_stop_and_continue |  |
| US-17/AC12 | LowerArea.swift, PathPlacing.swift, Lower, LowerView | LowerTests: a name that could act as a key is never placed | us17_session_in_a_tab |  |
| US-17/AC13 | Dialogs, Lower |  | us17_stop_and_continue |  |
| US-17/AC14 | LowerArea.swift, PathPlacing.swift, Lower, LowerView | LowerTests: only where no question can be open | us17_session_in_a_tab |  |
| US-17/AC15 | LowerArea.swift, PathPlacing.swift, Lower, LowerView |  | us16_window_closed |  |
| US-17/AC16 | LowerArea.swift, PathPlacing.swift, Lower, LowerView | LowerTests: only where no question can be open | us17_session_in_a_tab |  |
| US-18/AC1 | Sessions.swift, SessionFolder.swift, Processes.swift, Claude, SidebarView | AccessTests: who needs the user is first; an ended one goes after a day; LinkTests: session files of living processes; never the key files | us18_list |  |
| US-18/AC2 | Sessions.swift, SessionFolder.swift, Processes.swift, Claude, SidebarView | AccessTests: who needs the user is first; an ended one goes after a day | us18_list |  |
| US-18/AC3 | Sessions.swift, SessionFolder.swift, Processes.swift, Claude, SidebarView | AccessTests: a hook says that a question is open, and when it is not | us18_list |  |
| US-18/AC4 | Sessions.swift, SessionFolder.swift, Processes.swift, Claude, SidebarView |  | us18_list |  |
| US-18/AC5 | Sessions.swift, SessionFolder.swift, Processes.swift, Claude, SidebarView |  | us18_list |  |
| US-18/AC6 | Sessions.swift, SessionFolder.swift, Processes.swift, Claude, SidebarView | AccessTests: who needs the user is first; an ended one goes after a day | us18_list, us18_old_and_unreadable |  |
| US-18/AC7 | Sessions.swift, SessionFolder.swift, Processes.swift, Claude, SidebarView | LinkTests: session files of living processes; never the key files | us18_old_and_unreadable |  |
| US-18/AC8 | Sessions.swift, SessionFolder.swift, Processes.swift, Claude, SidebarView |  | us18_list |  |
| US-18/AC9 | Sessions.swift, SessionFolder.swift, Processes.swift, Claude, SidebarView |  | us18_list |  |
| US-18/AC10 | Sessions.swift, SessionFolder.swift, Processes.swift, Claude, SidebarView | AccessTests: who needs the user is first; an ended one goes after a day | us18_old_and_unreadable |  |
| US-18/AC11 | Sessions.swift, SessionFolder.swift, Processes.swift, Claude, SidebarView | AccessTests: each word of Claude Code, and any other word | us18_list |  |
| US-18/AC12 | Sessions.swift, SessionFolder.swift, Processes.swift, Claude, SidebarView |  | us18_hide_the_section |  |
| US-19/AC1 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk | AccessTests: a session in a tab may, another one is asked about once | us19_look |  |
| US-19/AC2 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk |  | us19_look |  |
| US-19/AC3 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk | AccessTests: a session in a tab may, another one is asked about once | us19_ask_allow_refuse |  |
| US-19/AC4 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk |  | us19_ask_allow_refuse |  |
| US-19/AC5 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk | AccessTests: a no stands until the process ends; SessionModelTests: a real press allows, and a no stands | us19_ask_allow_refuse |  |
| US-19/AC6 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk |  | us19_ask_allow_refuse |  |
| US-19/AC7 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk | AccessTests: only the folder itself is always allowed, and only for Claude Code | us19_ask_allow_refuse |  |
| US-19/AC8 | Connect, SettingsView |  | us19_connect |  |
| US-19/AC9 | Connect, SettingsView |  | us19_connect | Against the stand-in. |
| US-19/AC10 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk | AccessTests: off is off, also for a session that is allowed | us19_ask_allow_refuse |  |
| US-19/AC11 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk | AccessTests: only the folder itself is always allowed, and only for Claude Code | us19_ask_allow_refuse |  |
| US-19/AC12 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk |  | us19_unknown_program |  |
| US-19/AC13 | RealInput in Access.swift, World.swift (Presses), Claude | AccessTests: only a real press counts, or any while the setting is on; SessionModelTests: a sent press gives no access | us19_not_a_real_press |  |
| US-19/AC14 | Access.swift, Claude | AccessTests: a folder that another program adds does not count | us19_not_a_real_press, us19_permissions_file |  |
| US-19/AC15 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk | AccessTests: `/clear` gives a new conversation, and the start folder stays | us19_ask_allow_refuse |  |
| US-19/AC16 | Connect, SettingsView |  | us19_connect | The commands run against the stand-in. |
| US-19/AC17 | Claude, SidebarView |  | us19_connect |  |
| US-19/AC18 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk |  | us19_ask_allow_refuse |  |
| US-19/AC19 | Access.swift, Callers.swift, LinkSocket.swift, Claude, LinkDesk | AccessTests: a no stands until the process ends | us19_ask_allow_refuse |  |
| US-19/AC20 | RealInput in Access.swift, World.swift (Presses), Claude |  | us19_not_a_real_press | An accessibility press while the setting is on. |
| US-20/AC1 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools | SessionPlanTests: nothing changes before the user's yes; after it the plan runs, and one undo brings all back | us20_accept |  |
| US-20/AC2 | Keyboard, BottomView |  | us20_accept |  |
| US-20/AC3 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools |  | us20_accept |  |
| US-20/AC4 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools | SessionPlanTests: nothing changes before the user's yes; after it the plan runs, and one undo brings all back | us20_accept |  |
| US-20/AC5 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools | SessionPlanTests: nothing changes before the user's yes; after it the plan runs, and one undo brings all back | us20_accept |  |
| US-20/AC6 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools |  | us20_cancel_change_clash |  |
| US-20/AC7 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools |  | us20_tabs |  |
| US-20/AC8 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools |  | us20_tabs |  |
| US-20/AC9 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools |  | us20_tabs |  |
| US-20/AC10 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools |  | us20_tabs |  |
| US-20/AC11 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools | SessionPlanTests: seven tools, and no other word | us20_tabs |  |
| US-20/AC12 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools | SessionPlanTests: an item that changed meanwhile is skipped | us20_cancel_change_clash |  |
| US-20/AC13 | WerfLink/Tools | AccessTests: the helper says the same as texts.json when Werf does not run | us20_quit_and_not_running |  |
| US-20/AC14 | RealInput in Access.swift, World.swift (Presses), Changes | AccessTests: only a real press counts, or any while the setting is on; SessionModelTests: a plan of a session waits for a real Enter | us20_not_a_real_enter |  |
| US-20/AC15 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools | SessionPlanTests: Werf's own data and the files of Claude are out of bounds, from either side | us20_limits |  |
| US-20/AC16 | GhostPlan.swift, BottomView, PaneView | SessionPlanTests: which folders are named, and with which mark | us20_folders_and_cloud |  |
| US-20/AC17 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools | SessionModelTests: plans have a limit and end with their session | us20_limits |  |
| US-20/AC18 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools | SessionPlanTests: a name that is taken is a clash without a merge; two steps to one name too | us20_cancel_change_clash |  |
| US-20/AC19 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools |  | us20_tabs |  |
| US-20/AC20 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools |  | us20_tabs |  |
| US-20/AC21 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools |  | us20_tabs |  |
| US-20/AC22 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools |  | us20_limits |  |
| US-20/AC23 | Planner.swift, SessionTools.swift | SessionPlanTests: on a disk without a Trash nothing is put away and nothing is replaced | us20_no_trash |  |
| US-20/AC24 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools |  | us20_quit_and_not_running | The helper gets the answer before Werf ends. |
| US-20/AC25 | SessionTools.swift, LinkDesk, Changes, WerfLink/Tools | SessionModelTests: plans have a limit and end with their session | us20_limits |  |
| US-21/AC1 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: one line for each item, with the version from before the first time | us21_list_and_put_back |  |
| US-21/AC2 | LineDiff.swift, ChangesPanel | LowerTests: the old and the new lines, with a little around them | us21_list_and_put_back |  |
| US-21/AC3 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel |  | us21_list_and_put_back |  |
| US-21/AC4 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel |  | us21_list_and_put_back |  |
| US-21/AC5 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: changed, made, gone and moved; LinkTests: a folder with its list; a link is not followed | us21_commands |  |
| US-21/AC6 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: one line for each item, with the version from before the first time | us21_commands |  |
| US-21/AC7 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: where nothing can be kept for commands | us21_quiet_lines |  |
| US-21/AC8 | Changes.swift, ChangesPanel |  | us21_both_changed |  |
| US-21/AC9 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: a change without a version says why; LinkTests: a file, one that is too large, one that is not there, and a folder where a file was said | us21_large_and_cannot |  |
| US-21/AC10 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel |  | us21_large_and_cannot |  |
| US-21/AC11 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: a line that went back, and its undo | us21_list_and_put_back |  |
| US-21/AC12 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: after its days a change is gone, with its version | us21_age_and_space |  |
| US-21/AC13 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: above the space the oldest versions go first, and their lines stay | us21_age_and_space |  |
| US-21/AC14 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: what was deleted for good has no earlier version, wherever it was | us21_final_delete |  |
| US-21/AC15 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: the list comes back from its lines, without a broken one | us21_after_a_restart |  |
| US-21/AC16 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: where nothing can be kept for commands | us21_quiet_lines |  |
| US-21/AC17 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: changed, made, gone and moved | us21_file_made_beside_a_command |  |
| US-21/AC18 | WerfLink/Hook, LinkDesk | AccessTests: a hook stays within its time; LinkTests: without Werf, or with a Werf that does not answer, it ends by itself with code 0 and no word | us21_werf_does_not_answer |  |
| US-21/AC19 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: changed, made, gone and moved | us21_commands |  |
| US-21/AC20 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel |  | us21_no_trash |  |
| US-21/AC21 | Places, Recorder | ChangesTests: what was deleted for good has no earlier version, wherever it was | us21_final_delete |  |
| US-21/AC22 | Changes.swift, Records.swift, VersionFolder.swift, Recorder, ClaudeChanges, ChangesPanel | ChangesTests: after its days a change is gone, with its version | us21_age_and_space | The clock of the test jumps; the Mac did not sleep. |
| US-21/AC23 | FolderReader.swift, CopyMaker.swift, Recorder |  | us21_twenty_commands | Times in QUALITY.md. |
| US-22/AC1 | Preferences.swift, Terminals in World.swift |  | us22_other_terminal | As above, for iTerm. |
| US-22/AC2 |  |  |  | Left out: the restore by a person. |
| US-22/AC3 | Programs.swift, Claude |  | us22_nothing_installed |  |
| US-22/AC4 |  |  |  | Left out for a person. QUALITY.md has a shorter measurement. |
| US-22/AC5 |  |  |  | Left out. No source of Werf names a network API; the socket is a file. |
| US-22/AC6 | Records.swift, World.swift, Changes |  | us22_log_of_macos | With a disk that is said to be full. |
| US-22/AC7 | all views |  | us22_names_for_voiceover | The names are tested. A person has not listened to VoiceOver. |
| US-22/AC8 |  |  |  | Left out. The icon is in the bundle. |
| US-22/AC9 | Records.swift, MainWindow |  | us22_log |  |
| US-22/AC10 | UserData.swift, DataFiles.swift | DataTests: a file of a newer Werf is read and never changed | us22_stack_file_of_a_newer_werf |  |
| US-22/AC11 | Keyboard |  | us22_keyboard_only |  |
| US-22/AC12 |  |  |  | Left out: tasks by a person. |

## Criteria of run 4

All 155 criteria of US-24 to US-34. Names of files as above. `Tests/app/measure.py` measures times and memory.

| Criterion | Code | Tests of the core and the model | Tests of the app | Note |
|---|---|---|---|---|
| US-24/AC1 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_area_and_button |  |
| US-24/AC2 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_area_and_button |  |
| US-24/AC3 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_photos_and_strip |  |
| US-24/AC4 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_area_and_button |  |
| US-24/AC5 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_area_and_button |  |
| US-24/AC6 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_edge_and_tab |  |
| US-24/AC7 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_edge_and_tab |  |
| US-24/AC8 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_photos_and_strip |  |
| US-24/AC9 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_photos_and_strip |  |
| US-24/AC10 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_photos_and_strip |  |
| US-24/AC11 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_kinds |  |
| US-24/AC12 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_edge_and_tab |  |
| US-24/AC13 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_area_and_button |  |
| US-24/AC14 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | measure.py previews | Measured in the release build, see QUALITY.md |
| US-24/AC15 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails | PhaseThreeTests: nothing that can reach a server is drawn as itself | us24_nothing_connects |  |
| US-24/AC16 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_kinds |  |
| US-24/AC17 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_compare |  |
| US-24/AC18 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_compare |  |
| US-24/AC19 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_area_and_button |  |
| US-24/AC20 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_area_and_button |  |
| US-24/AC21 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | measure.py arrow | Measured, see QUALITY.md |
| US-24/AC22 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_kinds |  |
| US-24/AC23 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_area_and_button, us24_kinds |  |
| US-24/AC24 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_plus_menu_and_old_lower |  |
| US-24/AC25 | Previews.swift, Preview, PreviewReader, PreviewView, Thumbnails |  | us24_kinds |  |
| US-25/AC1 | Previews.swift, PreviewReader, MarkdownPage, PreviewView |  | us25_markdown |  |
| US-25/AC2 | Previews.swift, PreviewReader, MarkdownPage, PreviewView |  | us25_code |  |
| US-25/AC3 | Previews.swift, PreviewReader, MarkdownPage, PreviewView |  | us25_markdown |  |
| US-25/AC4 | Previews.swift, PreviewReader, MarkdownPage, PreviewView | PhaseThreeTests: the same, and links | us24_nothing_connects |  |
| US-25/AC5 | Previews.swift, PreviewReader, MarkdownPage, PreviewView | PhaseThreeTests: a picture only from the folder of the file | us25_markdown |  |
| US-25/AC6 | Previews.swift, PreviewReader, MarkdownPage, PreviewView | PhaseThreeTests: a link | us25_links |  |
| US-25/AC7 | Previews.swift, PreviewReader, MarkdownPage, PreviewView |  | us25_code |  |
| US-25/AC8 | Previews.swift, PreviewReader, MarkdownPage, PreviewView |  | us25_code |  |
| US-25/AC9 | Previews.swift, PreviewReader, MarkdownPage, PreviewView |  | us25_code |  |
| US-25/AC10 | Previews.swift, PreviewReader, MarkdownPage, PreviewView |  | us25_online_is_only_looked_at |  |
| US-25/AC11 | Previews.swift, PreviewReader, MarkdownPage, PreviewView | PhaseThreeTests: a link | us25_links |  |
| US-25/AC12 | Previews.swift, PreviewReader, MarkdownPage, PreviewView |  | us25_markdown |  |
| US-25/AC13 | Previews.swift, PreviewReader, MarkdownPage, PreviewView | PhaseThreeTests: a picture only from the folder of the file | us25_markdown |  |
| US-25/AC14 | Previews.swift, PreviewReader, MarkdownPage, PreviewView | PhaseThreeTests: text in the forms that files have | us25_code |  |
| US-26/AC1 | Info, InfoView |  | us26_info |  |
| US-26/AC2 | Info, InfoView |  | us26_info |  |
| US-26/AC3 | Info, InfoView |  | us26_info |  |
| US-26/AC4 | Info, InfoView |  | us26_info |  |
| US-26/AC5 | Info, InfoView |  | us26_info |  |
| US-26/AC6 | Info, InfoView |  | us26_info |  |
| US-26/AC7 | Info, InfoView |  | us26_one_half_and_folder |  |
| US-26/AC8 | Info, InfoView |  | us26_one_half_and_folder |  |
| US-26/AC9 | Info, InfoView |  | us26_one_half_and_folder |  |
| US-26/AC10 | Info, InfoView |  | us26_info |  |
| US-26/AC11 | Info, InfoView |  | us26_online_and_without_index |  |
| US-26/AC12 | Info, InfoView |  | us26_online_and_without_index | A disk image without an index |
| US-26/AC13 | Info, InfoView |  | us26_info |  |
| US-27/AC1 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift | PhaseThreeTests: what comes by itself, what waits, and the question | us27_small_and_large |  |
| US-27/AC2 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift | PhaseThreeTests: what comes by itself, what waits, and the question | us27_small_and_large |  |
| US-27/AC3 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift | PhaseThreeTests: what comes by itself, what waits, and the question | us27_small_and_large |  |
| US-27/AC4 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift | PhaseThreeTests: what comes by itself, what waits, and the question | us27_small_and_large |  |
| US-27/AC5 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift | PhaseThreeTests: what comes by itself, what waits, and the question | us27_asks_after_a_hundred |  |
| US-27/AC6 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift | PhaseThreeTests: what comes by itself, what waits, and the question | us27_asks_after_a_hundred |  |
| US-27/AC7 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift |  | us27_photos_online |  |
| US-27/AC8 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift |  | us27_small_and_large |  |
| US-27/AC9 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift |  | us27_keep_and_remove | The stand-in of 5.9. A person does it once for real |
| US-27/AC10 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift |  | us27_keep_and_remove | The stand-in of 5.9. A person does it once for real |
| US-27/AC11 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift |  | us27_keep_and_remove |  |
| US-27/AC12 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift |  | us27_keep_and_remove |  |
| US-27/AC13 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift |  | us27_keep_and_remove |  |
| US-27/AC14 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift |  | us27_keep_and_remove |  |
| US-27/AC15 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift |  | us27_keep_and_remove |  |
| US-27/AC16 | Previews.swift, CloudFiles, Preview, RealFileSystem.swift |  | us27_keep_and_remove |  |
| US-28/AC1 | PaneViews.swift, SidebarView, Theme.swift |  | us28_folding |  |
| US-28/AC2 | PaneViews.swift, SidebarView, Theme.swift |  | us28_folding |  |
| US-28/AC3 | PaneViews.swift, SidebarView, Theme.swift |  | us28_folding |  |
| US-28/AC4 | PaneViews.swift, SidebarView, Theme.swift |  | us28_folding |  |
| US-28/AC5 | PaneViews.swift, SidebarView, Theme.swift |  | us28_rows |  |
| US-28/AC6 | PaneViews.swift, SidebarView, Theme.swift |  | us28_folding |  |
| US-28/AC7 | PaneViews.swift, SidebarView, Theme.swift |  | us28_folding |  |
| US-28/AC8 | PaneViews.swift, SidebarView, Theme.swift |  | us28_folding |  |
| US-29/AC1 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us29_views |  |
| US-29/AC2 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us29_views |  |
| US-29/AC3 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us29_views |  |
| US-29/AC4 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails | PhaseThreeTests: icons for more than half pictures | us29_first_view |  |
| US-29/AC5 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails | PhaseThreeTests: the same | us29_first_view |  |
| US-29/AC6 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us29_first_view |  |
| US-29/AC7 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us29_views |  |
| US-29/AC8 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails | PhaseThreeTests: the four arrows in the grid | us29_views |  |
| US-29/AC9 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails | PhaseThreeTests: the columns | us29_columns |  |
| US-29/AC10 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails | PhaseThreeTests: the columns; PhaseThreeModelTests: keys faster than the disk | us29_columns |  |
| US-29/AC11 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us29_columns |  |
| US-29/AC12 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us29_views |  |
| US-29/AC13 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us27_photos_online, us29_drives_and_lost_columns |  |
| US-29/AC14 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us29_columns |  |
| US-29/AC15 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us29_ghosts_and_drags |  |
| US-29/AC16 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us29_columns, us29_ghosts_and_drags |  |
| US-29/AC17 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | measure.py switching | Measured, see QUALITY.md |
| US-29/AC18 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us34_session_view |  |
| US-29/AC19 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | measure.py scrolling | Measured, see QUALITY.md |
| US-29/AC20 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us29_narrow_columns |  |
| US-29/AC21 | PaneViews.swift, PaneViews, Panes, ListView, Thumbnails |  | us29_columns, us29_drives_and_lost_columns |  |
| US-30/AC1 | PaneViews.swift, PaneViews, ListView | PhaseThreeTests: groups | us30_groups |  |
| US-30/AC2 | PaneViews.swift, PaneViews, ListView | PhaseThreeTests: groups | us30_groups |  |
| US-30/AC3 | PaneViews.swift, PaneViews, ListView | PhaseThreeTests: groups | us30_groups |  |
| US-30/AC4 | PaneViews.swift, PaneViews, ListView | PhaseThreeTests: groups | us30_groups |  |
| US-30/AC5 | PaneViews.swift, PaneViews, ListView | PhaseThreeTests: groups | us30_groups |  |
| US-30/AC6 | PaneViews.swift, PaneViews, ListView |  | us30_groups |  |
| US-30/AC7 | PaneViews.swift, PaneViews, ListView |  | us30_groups |  |
| US-30/AC8 | PaneViews.swift, PaneViews, ListView |  | us30_groups |  |
| US-30/AC9 | PaneViews.swift, PaneViews, ListView |  | us29_views |  |
| US-30/AC10 | PaneViews.swift, PaneViews, ListView |  | measure.py grouping | Measured, see QUALITY.md |
| US-31/AC1 | Tags.swift, FinderTags.swift, TagFiles, Runner.swift |  | us31_tags |  |
| US-31/AC2 | Tags.swift, FinderTags.swift, TagFiles, Runner.swift | PhaseThreeTests: set, take away, undo; ContractTests: tags | us31_tags | Written as macOS writes it. Finder itself was not opened |
| US-31/AC3 | Tags.swift, FinderTags.swift, TagFiles, Runner.swift | PhaseThreeTests: set, take away, undo; ContractTests: tags | us31_tags |  |
| US-31/AC4 | Tags.swift, FinderTags.swift, TagFiles, Runner.swift |  | us31_tags | Written as macOS writes it. Finder itself was not opened |
| US-31/AC5 | Tags.swift, FinderTags.swift, TagFiles, Runner.swift | PhaseThreeTests: set, take away, undo | us31_tags |  |
| US-31/AC6 | Tags.swift, FinderTags.swift, TagFiles, Runner.swift |  | us31_tags |  |
| US-31/AC7 | Tags.swift, FinderTags.swift, TagFiles, Runner.swift |  | us31_tags |  |
| US-31/AC8 | Tags.swift, FinderTags.swift, TagFiles, Runner.swift |  | us31_tags |  |
| US-31/AC9 | Tags.swift, FinderTags.swift, TagFiles, Runner.swift | PhaseThreeTests: a file with two tags | us31_tags |  |
| US-31/AC10 | Tags.swift, FinderTags.swift, TagFiles, Runner.swift | PhaseThreeTests: on all, on some, on none | us31_tags |  |
| US-31/AC11 | Tags.swift, FinderTags.swift, RealFileSystem.swift, Texts.swift, TagFiles, Runner.swift | ContractTests: tagsRefused; DataTests: reasons | us31_tags |  |
| US-32/AC1 | Themes.swift, Theme.swift, Look, SettingsView |  | us32_themes |  |
| US-32/AC2 | Themes.swift, Theme.swift, Look, SettingsView |  | us32_themes |  |
| US-32/AC3 | Themes.swift, Theme.swift, Look, SettingsView | PhaseThreeTests: System follows macOS | us32_themes |  |
| US-32/AC4 | Themes.swift, Theme.swift, Look, SettingsView | PhaseThreeTests: the others do not | us32_themes |  |
| US-32/AC5 | Themes.swift, Theme.swift, Look, SettingsView | PhaseThreeTests: every text can be read | us32_own_picture, us32_themes |  |
| US-32/AC6 | Themes.swift, Theme.swift, Look, SettingsView | PhaseThreeTests: every text can be read; PhaseThreeModelTests: an own picture | us32_own_picture |  |
| US-32/AC7 | Themes.swift, Theme.swift, Look, SettingsView | PhaseThreeModelTests: an own picture survives the photo |  |  |
| US-32/AC8 | Themes.swift, Theme.swift, Look, SettingsView | PhaseThreeModelTests: an own picture | us32_own_picture |  |
| US-32/AC9 | Themes.swift, Theme.swift, Look, SettingsView | PhaseThreeTests: sixteen colours for the terminal |  | The contrast of the colours. The window with a terminal is not measured apart |
| US-32/AC10 | Themes.swift, Theme.swift, Look, SettingsView | PhaseThreeModelTests: an own picture | us32_picture_choice |  |
| US-33/AC1 | the files of US-24 to US-34 |  |  | For a person. 40 seconds were measured, see QUALITY.md |
| US-33/AC2 | the files of US-24 to US-34 |  |  | For a person. us24_nothing_connects counts the connections of every kind of file |
| US-33/AC3 | the files of US-24 to US-34 |  | us33_every_control_has_a_name | Every control has a name. A person has not listened to it |
| US-33/AC4 | the files of US-24 to US-34 |  | us24_photos_and_strip, us33_keyboard_only |  |
| US-33/AC5 | the files of US-24 to US-34 |  | us33_settings_and_log |  |
| US-33/AC6 | the files of US-24 to US-34 |  | us33_settings_and_log |  |
| US-33/AC7 | the files of US-24 to US-34 |  |  | For a person |
| US-33/AC8 | the files of US-24 to US-34 |  | measure.py looking | Measured, see QUALITY.md |
| US-33/AC9 | the files of US-24 to US-34 |  | us33_settings_and_log |  |
| US-34/AC1 | Workspaces.swift, Workspaces, SidebarView |  | us34_workspaces |  |
| US-34/AC2 | Workspaces.swift, Workspaces, SidebarView |  | us34_workspaces |  |
| US-34/AC3 | Workspaces.swift, Workspaces, SidebarView | PhaseThreeTests: it goes into the file and back | us34_folder_and_page_in_the_sidebar, us34_workspaces |  |
| US-34/AC4 | Workspaces.swift, Workspaces, SidebarView |  | us34_folder_and_page_in_the_sidebar, us34_workspaces |  |
| US-34/AC5 | Workspaces.swift, Workspaces, SidebarView |  | us34_workspaces |  |
| US-34/AC6 | Workspaces.swift, Workspaces, SidebarView |  | us34_workspaces |  |
| US-34/AC7 | Workspaces.swift, Workspaces, SidebarView | PhaseThreeTests: open all | us34_workspaces | The stand-in of 5.9. A person does it once for real |
| US-34/AC8 | Workspaces.swift, Workspaces, SidebarView |  | us34_workspaces |  |
| US-34/AC9 | Workspaces.swift, Workspaces, SidebarView |  | us34_workspaces |  |
| US-34/AC10 | Workspaces.swift, Workspaces, SidebarView | PhaseThreeTests: it goes into the file and back | us34_workspaces |  |
| US-34/AC11 | Workspaces.swift, Workspaces, SidebarView |  | us34_workspaces |  |
| US-34/AC12 | Workspaces.swift, Workspaces, SidebarView |  | us34_gone_hidden_and_keys |  |
| US-34/AC13 | Workspaces.swift, Workspaces, SidebarView | PhaseThreeTests: open all | us34_workspaces |  |
| US-34/AC14 | Workspaces.swift, Workspaces, SidebarView |  | us34_gone_hidden_and_keys |  |
| US-34/AC15 | Workspaces.swift, Workspaces, SidebarView | PhaseThreeTests: only addresses of the web | us34_workspaces |  |
| US-34/AC16 | Workspaces.swift, Workspaces, SidebarView | PhaseThreeTests: open all | us34_foreign_and_many |  |
| US-34/AC17 | Workspaces.swift, Workspaces, SidebarView | PhaseThreeTests: open all; PhaseThreeModelTests: opens only after a yes | us34_foreign_and_many |  |
| US-34/AC18 | Workspaces.swift, Workspaces, SidebarView |  | us34_gone_hidden_and_keys |  |

## Criteria of run 5

Build phase 4. CompareTests and SyncTests are in `Tests/WerfCoreTests`, ZipTests too; ZipFileTests uses real files, a real git and the tools of macOS.

| Criterion | Code | Tests of the core | Tests of the app | Note |
|---|---|---|---|---|
| US-35/AC1 | Compare.swift, Comparing, ListView | CompareTests: three names in both, and half of the smaller folder | us35_offer_marks_click |  |
| US-35/AC2 | Compare.swift, Comparing, ListView | CompareTests: three names in both, and half of the smaller folder | us35_not_alike |  |
| US-35/AC3 | Compare.swift, Comparing, ListView | CompareTests: a mark for what is only here and for what differs | us35_offer_marks_click |  |
| US-35/AC4 | Comparing, CompareView |  | us35_offer_marks_click |  |
| US-35/AC5 | Comparing, CompareView |  | us35_offer_marks_click |  |
| US-35/AC6 | Commands.swift, Comparing | CompareTests: a mark for what is only here | us35_not_alike |  |
| US-35/AC7 | Comparing, CompareView |  | us35_offer_marks_click |  |
| US-35/AC8 | Comparing, Changes |  | us35_offer_marks_click |  |
| US-35/AC9 | GhostPlan.swift, Comparing, Changes | SyncTests: at a mark Replace is chosen beforehand, unless the file there is newer | us35_replace |  |
| US-35/AC10 | GhostPlan.swift, Comparing, Changes | SyncTests: at a mark Replace is chosen beforehand, unless the file there is newer | us35_replace |  |
| US-35/AC11 | Commands.swift, Keyboard, Comparing |  | us35_keyboard |  |
| US-35/AC12 | Compare.swift, Comparing, ListView | CompareTests: two seconds apart is the same, three are not | us35_offer_marks_click |  |
| US-35/AC13 | Compare.swift, Comparing, ListView | CompareTests: folders by name only | us35_offer_marks_click |  |
| US-35/AC14 | Compare.swift, Comparing, ListView | CompareTests: files that cannot be read | us35_unread_online_case |  |
| US-35/AC15 | Comparing |  | us35_unread_online_case | The stand-in for a cloud drive of 5.9. |
| US-35/AC16 | Comparing, CompareView |  | us35_offer_marks_click |  |
| US-35/AC17 | Commands.swift, Comparing | CompareTests: a mark for what is only here | us35_not_alike |  |
| US-35/AC18 | Comparing, CompareView |  | us35_views_divider_second_pane |  |
| US-35/AC19 | Compare.swift, Comparing, ListView | CompareTests: 10,000 items in much less than a second | us35_many; measure.py comparing |  |
| US-35/AC20 | Comparing, CompareView |  | us35_views_divider_second_pane |  |
| US-35/AC21 | Runner.swift, Comparing |  | us35_replace |  |
| US-35/AC22 | Runner.swift, Comparing |  | us35_replace |  |
| US-35/AC23 | Compare.swift, Comparing, ListView | CompareTests: three names in both, and half of the smaller folder | us35_not_alike |  |
| US-35/AC24 | Compare.swift, Comparing, ListView | CompareTests: a disk that does not tell capitals apart | us35_unread_online_case |  |
| US-35/AC25 | Compare.swift, Comparing, ListView | CompareTests: hidden ones | us35_not_alike | Hidden items of both sides are added up. |
| US-35/AC26 | Comparing, CompareView |  | us35_views_divider_second_pane |  |
| US-36/AC1 | Comparing, Commands.swift |  | us36_plan_enter_undo |  |
| US-36/AC2 | SyncPlanner.swift, Changes, Comparing | SyncTests: new, changed, newer and extra, also in subfolders, and undo | us36_plan_enter_undo |  |
| US-36/AC3 | SyncPlanner.swift, Changes, Comparing | SyncTests: new, changed, newer and extra, also in subfolders, and undo | us36_plan_enter_undo |  |
| US-36/AC4 | Changes |  | us36_plan_enter_undo |  |
| US-36/AC5 | SyncPlanner.swift, Changes, Comparing, GhostPlan.swift | SyncTests: the extra items go last; the switch strikes the extra items through; SyncTests: without the switch the plan has no step for the Trash | us36_plan_enter_undo |  |
| US-36/AC6 | SyncPlanner.swift, Changes, Comparing, GhostPlan.swift | SyncTests: the extra items go last; the switch strikes the extra items through | us36_plan_enter_undo |  |
| US-36/AC7 | SyncPlanner.swift, Changes, Comparing | SyncTests: new, changed, newer and extra, also in subfolders, and undo | us36_plan_enter_undo |  |
| US-36/AC8 | SyncPlanner.swift, Changes, Comparing | SyncTests: new, changed, newer and extra, also in subfolders, and undo | us36_plan_enter_undo |  |
| US-36/AC9 | SyncPlanner.swift, Changes, Comparing | SyncTests: nothing to do | us36_plan_enter_undo |  |
| US-36/AC10 | Runner.swift, OperationQueue.swift | SyncTests: a cancel keeps what is done | us36_cancel |  |
| US-36/AC11 | SyncPlanner.swift, Changes, Comparing, GhostPlan.swift | SyncTests: new, changed, newer and extra, also in subfolders, and undo; a newer item waits for nobody | us36_newer_clash_hidden_link |  |
| US-36/AC12 | Runner.swift | SyncTests: a disk without a Trash loses no extra item | us36_without_a_trash |  |
| US-36/AC13 | SyncPlanner.swift, Changes, Comparing | SyncTests: the plan warns for a replace | us36_without_a_trash |  |
| US-36/AC14 | SyncPlanner.swift, Changes, Comparing | SyncTests: one folder inside the other is refused | us36_inside_unread_online |  |
| US-36/AC15 | SyncPlanner.swift, Changes, Comparing | SyncTests: another kind waits for a choice, and nothing behind a link changes | us36_newer_clash_hidden_link |  |
| US-36/AC16 | SyncPlanner.swift, Changes, Comparing | SyncTests: what cannot be read is left alone on both sides | us36_inside_unread_online |  |
| US-36/AC17 | SyncPlanner.swift, Changes, Comparing | SyncTests: making the plan downloads nothing | us36_inside_unread_online | The stand-in for a cloud drive of 5.9. |
| US-36/AC18 | Runner.swift | SyncTests: an item that changed since is skipped | us36_changes_before_enter |  |
| US-36/AC19 | SyncPlanner.swift, Changes, Comparing | SyncTests: a link is copied as a link | us36_newer_clash_hidden_link |  |
| US-36/AC20 | SyncPlanner.swift, Changes, Comparing |  | us36_newer_clash_hidden_link |  |
| US-36/AC21 | SyncPlanner.swift, Changes, Comparing, GhostPlan.swift | SyncTests: the extra items go last; the switch strikes the extra items through; SyncTests: without the switch the plan has no step for the Trash | us36_plan_enter_undo |  |
| US-36/AC22 | SyncPlanner.swift, Runner.swift | SyncTests: the source folder is gone at Enter; the source disk goes away while the run is busy | us36_changes_before_enter |  |
| US-36/AC23 | SyncPlanner.swift, Runner.swift | SyncTests: an extra item that the source has again stays | us36_changes_before_enter |  |
| US-36/AC24 | SyncPlanner.swift, Changes, Comparing | SyncTests: names match by the rule of the receiving disk |  | Tested in the core, on made-up disks of both kinds. |
| US-36/AC25 | SyncPlanner.swift, Changes, Comparing | SyncTests: another kind waits for a choice, and nothing behind a link changes | us36_newer_clash_hidden_link |  |
| US-37/AC1 | Zip.swift, ZipFiles.swift, Zips | ZipFileTests: a zip of Finder shows its items; ZipTests: the time on the clock of this Mac | us37_look_copy_undo |  |
| US-37/AC2 | Zips, Panes, Preview |  | us37_look_copy_undo |  |
| US-37/AC3 | Zips, Panes, Preview |  | us37_look_copy_undo |  |
| US-37/AC4 | Zips, Panes, Preview |  | us37_look_copy_undo |  |
| US-37/AC5 | ZipPlanner.swift, Unpacker.swift | ZipTests: items come out with their folders | us37_look_copy_undo |  |
| US-37/AC6 | Runner.swift | ZipTests: stays at an undo when it changed | us37_look_copy_undo |  |
| US-37/AC7 | Zips, Menus, Drops, Boat, Claude |  | us37_read_only |  |
| US-37/AC8 | Zips, Menus, Drops, Boat, Claude |  | us37_read_only |  |
| US-37/AC9 | ZipPlanner.swift, Unpacker.swift, ZipFiles.swift | ZipTests: Unzip makes one folder; ZipFileTests: what comes out of a download keeps the check of macOS | us37_unzip |  |
| US-37/AC10 | Zip.swift | ZipTests: whatever is cut off or wrong gives damaged; ZipFileTests: bytes that are not those of the item | us37_damaged_and_protected |  |
| US-37/AC11 | Zip.swift | ZipTests, ZipFileTests: a protected item | us37_damaged_and_protected |  |
| US-37/AC12 | Zip.swift, Unpacker.swift | ZipTests: a name that points out, a link must stay inside; ZipFileTests: nothing is written there; ZipTests: the plan already names every item that will be refused | us37_hostile |  |
| US-37/AC13 | ZipFiles.swift, Unpacker.swift | ZipTests, ZipFileTests: an item larger than the zip says | us37_hostile |  |
| US-37/AC14 | ZipPlanner.swift | ZipTests: without room nothing starts | us37_names_clash_and_room |  |
| US-37/AC15 | Zip.swift, ZipFiles.swift, Zips | ZipFileTests: 20,000 items are listed in a second | us37_many; measure.py zipped |  |
| US-37/AC16 | ZipPlanner.swift | ZipTests: a clash waits as for any copy | us37_names_clash_and_room |  |
| US-37/AC17 | Zips, Lower |  | us37_online_terminal_setting | The stand-in for a cloud drive of 5.9. |
| US-37/AC18 | Zip.swift | ZipTests: names that are there twice | us37_names_clash_and_room |  |
| US-37/AC19 | Zip.swift | ZipTests: names in the old code | us37_names_clash_and_room |  |
| US-37/AC20 | Zips, Menus, Drops, Boat, Claude |  | us37_read_only |  |
| US-37/AC21 | Zips, Preview |  | us37_look_copy_undo |  |
| US-37/AC22 | ZipPlanner.swift, Unpacker.swift, ZipFiles.swift | ZipTests: Unzip makes one folder; ZipFileTests: what comes out of a download keeps the check of macOS | us37_unzip |  |
| US-37/AC23 | Zips, Menus, Drops, Boat, Claude |  | us37_read_only |  |
| US-37/AC24 | Zip.swift, ZipFiles.swift, Zips | ZipFileTests: a zip of Finder shows its items; ZipTests: the time on the clock of this Mac | us37_look_copy_undo |  |
| US-37/AC25 | ZipPlanner.swift, Unpacker.swift, ZipFiles.swift | ZipTests: Unzip makes one folder; ZipFileTests: what comes out of a download keeps the check of macOS | us37_unzip |  |
| US-37/AC26 | Unpacker.swift, Runner.swift |  | us37_cancel | With a smaller zip than 2 GB. |
| US-37/AC27 | Zips, Lower |  | us37_online_terminal_setting |  |
| US-37/AC28 | Zips, Panes | CompareTests: a tab that showed a zip comes back in its folder | us37_look_copy_undo |  |
| US-37/AC29 | Zips, Menus, Drops, Boat, Claude |  | us37_read_only |  |
| US-37/AC30 | Zips, Panes, Preview |  | us37_look_copy_undo |  |
| US-37/AC31 | Zip.swift | ZipFileTests: a zip of Finder shows its items | us37_unzip |  |
| US-38/AC1 | ZipPlanner.swift, Runner.swift, ZipFiles.swift, Zips | ZipTests: one item names the zip, several make Archive, and a taken name gets a number | us38_make |  |
| US-38/AC2 | ZipPlanner.swift, Runner.swift, ZipFiles.swift, Zips | ZipTests: one item names the zip, several make Archive, and a taken name gets a number | us38_make |  |
| US-38/AC3 | ZipPlanner.swift, Runner.swift, ZipFiles.swift | ZipFileTests: what Werf zips, the tools of macOS unpack as it was; ZipFileTests: dates of the summer and the winter | us38_make |  |
| US-38/AC4 | ZipPlanner.swift, Runner.swift, ZipFiles.swift, Boat | ZipTests: several make Archive | us38_boat |  |
| US-38/AC5 | ZipPlanner.swift, Runner.swift, ZipFiles.swift, Zips | ZipTests: one item names the zip, several make Archive, and a taken name gets a number | us38_make |  |
| US-38/AC6 | ZipPlanner.swift, Runner.swift, ZipFiles.swift |  | us38_changes_and_cancel | With a smaller zip than 2 GB. |
| US-38/AC7 | ZipPlanner.swift, Runner.swift, ZipFiles.swift, Zips | ZipTests: one item names the zip, several make Archive, and a taken name gets a number | us38_make |  |
| US-38/AC8 | ZipPlanner.swift, Runner.swift, ZipFiles.swift, Zips | ZipTests: one item names the zip, several make Archive, and a taken name gets a number | us38_make |  |
| US-38/AC9 | ZipPlanner.swift, Runner.swift, ZipFiles.swift, Boat | ZipTests: several make Archive | us38_boat |  |
| US-38/AC10 | ZipPlanner.swift, Runner.swift, ZipFiles.swift, Zips |  | us38_what_goes_wrong |  |
| US-38/AC11 | ZipPlanner.swift, Runner.swift, ZipFiles.swift | ZipTests: a source that cannot be read gives no zip | us38_what_goes_wrong |  |
| US-38/AC12 | ZipPlanner.swift, Runner.swift, ZipFiles.swift | ZipFileTests: what Werf zips, the tools of macOS unpack as it was | us38_make |  |
| US-38/AC13 | ZipPlanner.swift, Runner.swift, ZipFiles.swift | ZipTests: a source that changes gives no zip | us38_changes_and_cancel |  |
| US-38/AC14 | ZipPlanner.swift, Runner.swift, ZipFiles.swift, Boat | ZipTests: several make Archive | us38_boat |  |
| US-38/AC15 | ZipPlanner.swift, Runner.swift, ZipFiles.swift, Boat | ZipTests: several make Archive | us38_boat |  |
| US-38/AC16 | ZipPlanner.swift, Runner.swift, ZipFiles.swift, Zips |  | us38_what_goes_wrong |  |
| US-39/AC1 | GitStatus.swift, GitReader.swift, Lenses | CompareTests: the words, the branch and what was deleted; ZipFileTests: the words of a real repository | us39_words |  |
| US-39/AC2 | GitStatus.swift, GitReader.swift, Lenses |  | us39_words |  |
| US-39/AC3 | GitStatus.swift, GitReader.swift, Lenses | CompareTests: the words, the branch and what was deleted; ZipFileTests: the words of a real repository | us39_words |  |
| US-39/AC4 | GitStatus.swift, GitReader.swift, Lenses | CompareTests: the words, the branch and what was deleted; ZipFileTests: the words of a real repository | us39_words |  |
| US-39/AC5 | GitStatus.swift, GitReader.swift, Lenses | ZipFileTests: no repository | us39_words |  |
| US-39/AC6 | GitStatus.swift, GitReader.swift, Lenses |  | us39_programs_missing_slow |  |
| US-39/AC7 | GitStatus.swift, GitReader.swift, Lenses |  | us39_words |  |
| US-39/AC8 | Lenses |  | us39_cloud |  |
| US-39/AC9 | GitStatus.swift, GitReader.swift, Lenses | ZipFileTests: a git that never answers; CompareTests and ZipFileTests: lines that are no answer of git | us39_programs_missing_slow, us39_nonsense |  |
| US-39/AC10 | GitStatus.swift, GitReader.swift, Lenses | ZipFileTests: a file monitor, a hook and a filter are never started | us39_programs_missing_slow |  |
| US-39/AC11 | GitStatus.swift, GitReader.swift, Lenses | ZipFileTests: nothing in .git changes | us39_words, us39_programs_missing_slow |  |
| US-39/AC12 | GitStatus.swift, GitReader.swift, Lenses | CompareTests: the words, the branch and what was deleted; ZipFileTests: the words of a real repository | us39_words |  |
| US-39/AC13 | GitStatus.swift, GitReader.swift, Lenses |  | us39_words |  |
| US-39/AC14 | GitStatus.swift, GitReader.swift, Lenses | CompareTests: the words, the branch and what was deleted; ZipFileTests: the words of a real repository | us39_words |  |
| US-39/AC15 | GitStatus.swift, GitReader.swift, Lenses | CompareTests: the words, the branch and what was deleted; ZipFileTests: the words of a real repository | us39_words |  |
| US-39/AC16 | GitStatus.swift, GitReader.swift, Lenses |  | us39_words |  |
| US-40/AC1 | Marks.swift (`LensRule`), Lenses, ListView | CompareTests: bars in proportion to the largest item | us40_hold_and_stay |  |
| US-40/AC2 | Marks.swift (`LensRule`), Lenses, ListView | CompareTests: ages in words | us40_hold_and_stay |  |
| US-40/AC3 | Lenses, GitReader.swift |  | us40_git_and_themes |  |
| US-40/AC4 | Lenses, Keyboard, BottomView |  | us40_hold_and_stay |  |
| US-40/AC5 | Lenses, Keyboard, BottomView |  | us40_hold_and_stay |  |
| US-40/AC6 | Lenses, GitReader.swift |  | us40_git_and_themes |  |
| US-40/AC7 | Lenses, Keyboard, BottomView |  | us40_hold_and_stay |  |
| US-40/AC8 | Lenses, Keyboard, BottomView |  | us40_hold_and_stay |  |
| US-40/AC9 | Marks.swift (`LensRule`), Lenses, ListView | CompareTests: bars in proportion to the largest item | us40_hold_and_stay |  |
| US-40/AC10 | Marks.swift (`LensRule`), Lenses, ListView | CompareTests: ages in words | us40_hold_and_stay |  |
| US-40/AC11 | Lenses, Keyboard, BottomView |  | us40_hold_and_stay |  |
| US-40/AC12 | Lenses, GitReader.swift |  | us40_git_and_themes |  |
| US-40/AC13 | Marks.swift (`LensRule`), Lenses, ListView | CompareTests: the most faded row can be read in all themes | us40_git_and_themes |  |
| US-40/AC14 | Lenses, Keyboard, BottomView |  | us40_hold_and_stay |  |
| US-41/AC1 | Marks.swift (`VisitMarks`), Lenses, UserData | CompareTests: what changed or came since the last visit | us41_since_the_last_visit |  |
| US-41/AC2 | Marks.swift (`VisitMarks`), Lenses, UserData | CompareTests: a mark is there for ten seconds | us41_since_the_last_visit |  |
| US-41/AC3 | Marks.swift (`VisitMarks`), Lenses, UserData | CompareTests: what changed or came since the last visit | us41_since_the_last_visit |  |
| US-41/AC4 | Lenses, ListView, Claude |  | us41_changing_now |  |
| US-41/AC5 | Lenses, ListView, Claude |  | us41_changing_now |  |
| US-41/AC6 | Lenses, ListView, Claude |  | us41_changing_now |  |
| US-41/AC7 | Marks.swift (`VisitMarks`), Lenses, UserData | CompareTests: what changed or came since the last visit | us41_since_the_last_visit |  |
| US-41/AC8 | Marks.swift (`VisitMarks`), Lenses, UserData | CompareTests: the last visit is remembered | us41_since_the_last_visit |  |
| US-41/AC9 | Lenses, ListView | CompareTests: without motion a mark is there or not | us41_changing_now |  |
| US-41/AC10 | Lenses, ListView, Claude |  | us41_changing_now |  |
| US-41/AC11 | Marks.swift (`VisitMarks`), Lenses, UserData | CompareTests: the last visit is remembered | us41_since_the_last_visit |  |
| US-41/AC12 | Marks.swift (`VisitMarks`), Lenses, UserData |  | us41_sleep_and_another_zone |  |
| US-41/AC13 | Lenses, Panes |  | us41_many; measure.py changing |  |
| US-41/AC14 | Marks.swift (`VisitMarks`), Lenses, UserData | CompareTests: the last visit is remembered | us41_since_the_last_visit |  |
| US-41/AC15 | Lenses, ListView, Claude |  | us41_changing_now |  |
| US-42/AC1 | Marks.swift (`Duck`), ListView, PanelViews | CompareTests: where the duck stands | us42_empty_folder |  |
| US-42/AC2 | Marks.swift (`Duck`), ListView, PanelViews | CompareTests: when it comes to a copy | us42_long_copy |  |
| US-42/AC3 | Marks.swift (`Duck`), ListView, PanelViews | CompareTests: when it comes to a copy | us42_long_copy |  |
| US-42/AC4 | Marks.swift (`Duck`), ListView, PanelViews | CompareTests: where the duck stands | us42_empty_folder |  |
| US-42/AC5 | Marks.swift (`Duck`), ListView, PanelViews | CompareTests: where the duck stands | us42_empty_folder |  |
| US-42/AC6 | Marks.swift (`Duck`), ListView, PanelViews | CompareTests: when it comes to a copy | us42_long_copy |  |
| US-42/AC7 | Marks.swift (`Duck`), ListView, PanelViews | CompareTests: where the duck stands | us42_empty_folder |  |
| US-42/AC8 | Marks.swift (`Duck`), ListView, PanelViews | CompareTests: where the duck stands | us42_empty_folder; pictures of the four themes |  |
| US-43/AC1 | Lenses, Comparing |  | measure.py quiet, 60 seconds | The 5 minutes are for a person. |
| US-43/AC2 |  |  |  | For a person. No source of Werf uses a network API. |
| US-43/AC3 | Controls, CompareView, Lenses |  | us43_labels | A person has not listened to it. |
| US-43/AC4 | Commands.swift, Keyboard |  | us43_settings_log_keyboard, us35_keyboard, us39_words |  |
| US-43/AC5 | Preferences.swift, SettingsView | CompareTests: the three new settings | us43_settings_log_keyboard, us37_online_terminal_setting |  |
| US-43/AC6 | Records.swift, Zips |  | us37_damaged_and_protected |  |
| US-43/AC7 |  |  |  | For a person. |
| US-43/AC8 | Preferences.swift, UserData.swift | CompareTests: the three new settings | us43_data_of_run_4b |  |
| US-43/AC9 | Claude, Dialogs, Records.swift |  | us43_settings_log_keyboard |  |
| US-43/AC10 | ZipFiles.swift | ZipFileTests: what Werf zips, the tools of macOS unpack as it was |  | With ditto and unzip. The double click in Finder is for a person. |

## Criteria of run 6

Tests of the plugins are in `plugins/*/Tests`. `plugins/...` in the column Code is a folder next to `Sources/`.

| Criterion | Code | Tests of the core | Tests of the app | Note |
|---|---|---|---|---|
| US-46/AC1 | PluginFolders.swift, PluginBook.swift, Plugins, PluginsTab | PluginBookTests: aPluginWaitsForAYesAndKeepsIt | us46_waits_and_approves |  |
| US-46/AC2 | PluginFolders.swift, PluginManifest.swift, PluginsTab | PluginFolderTests: saysWhatIsWrong; PluginManifestTests: namesTheOtherReasons | us46_broken_and_changed |  |
| US-46/AC3 | Dialogs `showApproval`, PluginsTab | PluginManifestTests | us46_waits_and_approves |  |
| US-46/AC4 | Dialogs, PluginsTab | PluginFolderTests: refusesFoldersThatAreTooWide | us46_what_the_sheet_says |  |
| US-46/AC5 | Dialogs, PluginsTab | PluginManifestTests: contentsCountOnlyForAContainedPlugin | us46_what_the_sheet_says |  |
| US-46/AC6 | Dialogs, Access.swift | AccessTests | us46_waits_and_approves | A click of the driver and an accessibility press are both refused. A click with the real pointer of a virtual Mac is taken. |
| US-46/AC7 | Dialogs |  | us46_waits_and_approves | With Enter and Esc, which press Cancel. |
| US-46/AC8 | Plugins, Menus, Actions | PluginHostTests: onlyAYesStartsIt | us46_waits_and_approves |  |
| US-46/AC9 | PluginBook.swift, PluginHost.swift | PluginBookTests: aChangedFileNeedsANewYes; PluginHostTests: onlyAYesStartsIt | us46_broken_and_changed |  |
| US-46/AC10 | PluginBook.swift | PluginBookTests: aChangedFileNeedsANewYes; PluginHostTests: onlyAYesStartsIt (one byte in plugin.json) |  |  |
| US-46/AC11 | PluginBook.swift `take` | PluginBookTests: aFolderThatGoesTakesItsYes | us46_broken_and_changed |  |
| US-46/AC12 | Plugins |  | us46_waits_and_approves, us51_idle_and_keyboard |  |
| US-46/AC13 | plugins/*/install.sh |  | us52_approval_and_rename |  |
| US-46/AC14 | PluginManifest.swift | PluginManifestTests: leavesOutWhatMayBeLeftOut | us46_what_the_sheet_says |  |
| US-46/AC15 | PluginFolders.swift | PluginFolderTests: saysWhatIsWrong | us46_broken_and_changed |  |
| US-46/AC16 | plugins/protocol/install.sh, PluginBook.swift | PluginBookTests: aChangedFileNeedsANewYes | us46_broken_and_changed | Shown with a changed program of the made-up plugin. The install step puts files there in the same way. |
| US-46/AC17 | Dialogs |  | us46_what_the_sheet_says |  |
| US-46/AC18 | PluginHost.swift `runtimeVersion`, PluginBook.swift | PluginBookTests: anotherVersionOfTheRuntimeIsAChange; PluginHostTests: aPluginInPython |  |  |
| US-46/AC19 | PluginManifest.swift `Guarded` | PluginManifestTests: placesThatNoPluginGets; PluginFolderTests: refusesFoldersThatAreTooWide | us46_broken_and_changed |  |
| US-46/AC20 | PluginBook.swift, Access.swift | PluginBookTests: aYesOfAnotherProgramIsNone | us46_yes_of_another_program |  |
| US-47/AC1 | PluginHost.swift, Plugins, PluginsTab | PluginHostTests: switchingOffIsNoFault | us47_switches |  |
| US-47/AC2 | PluginBook.swift, PluginHost.swift, PluginsTab | PluginBookTests: theOtherStates | us47_switches | With one plugin in the app. |
| US-47/AC3 | PluginsTab, Access.swift | AccessTests | us47_switches |  |
| US-47/AC4 | PluginBook.swift, PluginsTab | PluginBookTests: theOtherStates | us47_switches |  |
| US-47/AC5 | PluginHost.swift, Plugins | PluginHostTests: aFaultEndsItAtOnce | us47_faults_and_suspended |  |
| US-47/AC6 | PluginHost.swift `limited` | PluginHostTests: aFaultEndsItAtOnce | us47_time_and_size | With a limit of 2 seconds in place of 60. |
| US-47/AC7 | PluginHost.swift | PluginHostTests: aFaultEndsItAtOnce; PluginAnswerTests: aLargeAnswer | us47_time_and_size |  |
| US-47/AC8 | PluginAnswers.swift | PluginAnswerTests: aValueHasTheTypeOfItsColumn, anActionInAnotherForm |  |  |
| US-47/AC9 | PluginHost.swift | PluginHostTests: memoryIsWatchedForTheWholeGroup |  | The process that grows and its end are tested. A click meanwhile is tested with a plugin that hangs (US-51/AC5). |
| US-47/AC10 | PluginBook.swift `fault`, Plugins | PluginBookTests: theThirdFaultInTenMinutesSuspends; PluginHostTests: threeFaultsSuspend | us47_faults_and_suspended |  |
| US-47/AC11 | PluginBook.swift `set` | PluginBookTests: theThirdFaultInTenMinutesSuspends | us47_faults_and_suspended |  |
| US-47/AC12 | PluginBook.swift | PluginBookTests: faultsOfLongAgoDoNotCount | us47_faults_and_suspended |  |
| US-47/AC13 | PluginBook.swift | PluginBookTests: theThirdFaultInTenMinutesSuspends | us47_faults_and_suspended |  |
| US-47/AC14 | Plugins, PluginBook.swift `permit` | PluginBookTests: theOtherStates | us47_too_many |  |
| US-47/AC15 | Records.swift, Plugins |  | us47_faults_and_suspended |  |
| US-47/AC16 | PluginHost.swift | PluginHostTests: aPluginThatAsksWerfGetsNothing |  |  |
| US-47/AC17 | PluginHost.swift | PluginHostTests: aPluginThatAsksWerfGetsNothing |  |  |
| US-47/AC18 | PluginHost.swift, PluginFolders.swift | PluginHostTests: aFullDataFolderKeepsItFromStarting |  | With a small limit in place of 1 GB. |
| US-47/AC19 | PluginProcess.swift | PluginHostTests: idleEndsItWithEverythingItStarted |  |  |
| US-48/AC1 | Menus, Actions | PluginManifestTests: typesAreEndingsInAnyCapitals | us48_menu_bar_and_line, us46_waits_and_approves |  |
| US-48/AC2 | Bar, BarView |  | us48_menu_bar_and_line |  |
| US-48/AC3 | PluginAnswers.swift, Changes, BottomView | PluginPlanTests: aPlanWaitsAndRunsAndGoesBack | us48_plan |  |
| US-48/AC4 | Runner.swift, Changes, PanelViews | PluginPlanTests: aPlanWaitsAndRunsAndGoesBack | us48_plan |  |
| US-48/AC5 | Changes, Access.swift |  | us48_plan |  |
| US-48/AC6 | Changes |  | us48_plan |  |
| US-48/AC7 | Planner.swift | PluginPlanTests: aClashWaitsAndNoTrashKeeps | us48_clash_changed_and_refused |  |
| US-48/AC8 | PluginAnswers.swift | PluginPlanTests: aStepThatBreaksARule | us48_clash_changed_and_refused |  |
| US-48/AC9 | PluginAnswers.swift | PluginPlanTests: aStepThatBreaksARule, noPlanTouchesTheFoldersOfOthers, aHiddenPaneIsNoTarget | us48_clash_changed_and_refused |  |
| US-48/AC10 | Planner.swift, Runner.swift | PluginPlanTests: aClashWaitsAndNoTrashKeeps |  |  |
| US-48/AC11 | Runner.swift | RunTests | us48_clash_changed_and_refused |  |
| US-48/AC12 | PluginHost.swift, PluginAnswers.swift, Changes | PluginPlanTests: newFilesGoInTheFolderOfThePane; PluginHostTests: newFilesWaitForTheirPlan | us48_files |  |
| US-48/AC13 | PluginHost.swift `release`, Changes | PluginHostTests: newFilesWaitForTheirPlan | us48_files |  |
| US-48/AC14 | PluginAnswers.swift | PluginPlanTests: aNewFileThatIsNoneOfThem; PluginHostTests: aFreshFileMustBeOne |  |  |
| US-48/AC15 | PluginHost.swift `clean` | PluginHostTests: aCrashOfWerfLeavesNothing | us48_files |  |
| US-48/AC16 | Plugins |  | us48_menu_bar_and_line, us47_switches |  |
| US-48/AC17 | Plugins |  | us48_text_cannot_and_target |  |
| US-48/AC18 | Plugins `runAction` |  | us48_text_cannot_and_target |  |
| US-48/AC19 | PluginAnswers.swift | PluginPlanTests: aPlanWaitsAndRunsAndGoesBack | us48_clash_changed_and_refused |  |
| US-48/AC20 | PluginManifest.swift `takes` | PluginManifestTests: typesAreEndingsInAnyCapitals | us48_menu_bar_and_line |  |
| US-49/AC1 | ListView, PaneViews, Plugins | ViewDataTests: pluginColumns, headers | us49_column |  |
| US-49/AC2 | PluginBook.swift `next`, Plugins | PluginColumnTests: asksOnlyOnceAndInGroups | us49_column | In a folder of 401 items. |
| US-49/AC3 | PluginBook.swift `PluginColumns` | PluginColumnTests: asksOnlyOnceAndInGroups | us49_column |  |
| US-49/AC4 | Browsing.swift | ViewDataTests: pluginColumns | us49_values_sort_group_info |  |
| US-49/AC5 | PluginBook.swift, PluginHost.swift | PluginColumnTests: aFolderThatFailedWaitsUntilItOpensAgain | us49_slow_column | With a limit of 1 second in place of 2. |
| US-49/AC6 | Info, InfoView |  | us49_values_sort_group_info |  |
| US-49/AC7 | Plugins |  | us49_column | Looks for a part of a second, not for a minute. Only a column that is on is ever asked. |
| US-49/AC8 | PaneViews.swift | ViewDataTests: pluginColumns | us49_values_sort_group_info |  |
| US-49/AC9 | PreviewReader, PreviewView | PluginAnswerTests: aPreviewHasOneOfItsForms, aTableHasLimits | us49_previews |  |
| US-49/AC10 | MarkdownPage |  | us49_previews |  |
| US-49/AC11 | PreviewReader `isFree` |  | us49_previews |  |
| US-49/AC12 | SidebarView, Places |  | us49_sources |  |
| US-49/AC13 | SidebarView, Plugins |  | us49_sources |  |
| US-49/AC14 | PluginAnswers.swift `hits` | PluginPlanTests: aSourceShowsWhatIsThere | us49_sources |  |
| US-49/AC15 | Workspaces, Places |  | us49_sources |  |
| US-49/AC16 | Places, Menus |  | us49_sources |  |
| US-50/AC1 | PluginProfile.swift | PluginProfileTests: aContainedPluginStaysInItsBox |  |  |
| US-50/AC2 | PluginProfile.swift | PluginProfileTests: aContainedPluginStaysInItsBox, aContainedRuleStops |  |  |
| US-50/AC3 | PluginProfile.swift | PluginProfileTests: aContainedPluginStaysInItsBox |  |  |
| US-50/AC4 | PluginProfile.swift | PluginProfileTests: aContainedPluginStaysInItsBox, aContainedRuleStops |  | With a server on this Mac that listens. The internet itself is not tried: the rule that stops it is the same. |
| US-50/AC5 | PluginProfile.swift | PluginProfileTests: aContainedRuleStops, appKitGetsNothing |  |  |
| US-50/AC6 | PluginProfile.swift | PluginProfileTests: appKitGetsNothing |  | An app is opened with `open`, not with NSWorkspace. |
| US-50/AC7 | SecretFiles.swift, PluginHost.swift | SecretFileTests; PluginHostTests: contentsAreForOneCall, namesOnlyWithoutContents |  |  |
| US-50/AC8 | PluginHost.swift `hasSandbox`, PluginsTab | PluginHostTests: noSandboxNoPlugin | us50_no_sandbox_and_access |  |
| US-50/AC9 | PluginProcess.swift | PluginProfileTests: anOpenPluginWritesOnlyInItsFolders |  | **In part.** The first half is tested. The second needs a Werf with Full Disk Access, which no test here has. That Werf passes nothing on is the same call as for a shell (LinkTests). |
| US-50/AC10 | PluginProfile.swift | PluginProfileTests: anOddNameCannotChangeTheProfile |  |  |
| US-50/AC11 | PluginHost.swift | PluginHostTests: contentsAreForOneCall |  |  |
| US-50/AC12 | PluginProfile.swift | PluginProfileTests: aContainedPluginStaysInItsBox |  |  |
| US-50/AC13 | PluginProfile.swift, PluginHost.swift | PluginProfileTests: aContainedPluginStaysInItsBox |  |  |
| US-50/AC14 | PluginProfile.swift | PluginProfileTests: aContainedRuleStops |  |  |
| US-50/AC15 | PluginProfile.swift | PluginProfileTests: aContainedRuleStops; PluginHostTests: aPluginInPython |  |  |
| US-50/AC16 | PluginProfile.swift | PluginProfileTests: aContainedPluginStaysInItsBox, eachAddedRuleIsNeeded |  |  |
| US-50/AC17 | PluginProfile.swift | PluginProfileTests: anOpenPluginWritesOnlyInItsFolders |  |  |
| US-50/AC18 | Plugins |  | us50_no_sandbox_and_access | The test build notes which place it would open. Werf.app itself was not tried. |
| US-51/AC1 | PluginHost.swift |  | Tests/app/measure.py `plugged` | 60 seconds. The 5 minutes are for a person. |
| US-51/AC2 | PluginHost.swift |  | Tests/app/measure.py `plugged` | As above. |
| US-51/AC3 | PluginHost.swift | PluginHostTests: idleEndsItWithEverythingItStarted | us51_idle_and_keyboard | With a shorter time. |
| US-51/AC4 | PluginHost.swift | PluginHostTests: aPlanComesBackChecked (`timers`) | us51_idle_and_keyboard |  |
| US-51/AC5 | Plugins, PluginHost.swift |  | us51_a_column_that_hangs | A few seconds, not a minute. |
| US-51/AC6 | PluginProfile.swift | PluginProfileTests: aContainedPluginStaysInItsBox | us49_previews | **In part.** No hour with a connection monitor was run. A contained plugin cannot connect, and a preview made 0 requests. |
| US-51/AC7 | PluginsTab, SidebarView, ListView, Dialogs |  | us51_idle_and_keyboard and the names that every scenario finds its elements by | A person should still listen to it with VoiceOver. |
| US-51/AC8 |  |  |  | For a person. |
| US-51/AC9 | Preferences.swift | PluginBookTests: aPluginWaitsForAYesAndKeepsIt |  | For a person. Without `plugins.json` no plugin has a yes. |
| US-51/AC10 | all | all tests of runs 1 to 5 | all scenarios of runs 1 to 5 | Our own old tests, with "Use plugins" on as it is at first and no plugin installed. The black-box suite of run 5c may not be read by this build. |
| US-52/AC1 | plugins/rename-pattern, pdf-merge-split, note-facts | the tests of each plugin | us52_approval_and_rename |  |
| US-52/AC2 | plugins/rename-pattern | RenameTests: numbersKeepTheEnding, answersUnderTheProfile | us52_approval_and_rename |  |
| US-52/AC3 | plugins/rename-pattern | RenameTests: theDayAndTheOldName | us52_approval_and_rename |  |
| US-52/AC4 | plugins/rename-pattern, Planner.swift | RenameTests | us52_approval_and_rename |  |
| US-52/AC5 | plugins/rename-pattern | RenameTests: whatItRefuses | us52_approval_and_rename |  |
| US-52/AC6 | plugins/pdf-merge-split | PDFTests: mergesInTheOrderOfTheList | us52_pdfs |  |
| US-52/AC7 | plugins/pdf-merge-split | PDFTests: splitsIntoPages | us52_pdfs |  |
| US-52/AC8 | plugins/pdf-merge-split | PDFTests: refusesWhatItCannotOpen | us52_pdfs |  |
| US-52/AC9 | plugins/note-facts | NoteTests: readsSimpleValues, times | us52_notes |  |
| US-52/AC10 | plugins/note-facts | NoteTests | us52_notes |  |
| US-52/AC11 | PluginBook.swift, PluginHost.swift | PluginHostTests: contentsAreForOneCall | us49_column | Shown with the made-up plugin: only the rows in view are sent, and only what is sent can be read. |
| US-52/AC12 | plugins/*/test.sh, plugins/test-host | each `test.sh` runs without a build of Werf |  |  |
| US-53/AC1 | plugins/qmd-search | QmdTests: isOpenAndNamesItsFolder | us53_search |  |
| US-53/AC2 | plugins/qmd-search, SidebarView | QmdTests: searchesWithTheStandIn | us53_search |  |
| US-53/AC3 | PluginAnswers.swift `hits` | PluginPlanTests: aSourceShowsWhatIsThere | us53_search |  |
| US-53/AC4 | plugins/qmd-search | QmdTests: saysWhatIsWrong | us53_search |  |
| US-53/AC5 | PluginHost.swift | PluginHostTests: aFaultEndsItAtOnce | us53_search | With a limit of 1 second in place of 10. |
| US-53/AC6 | Plugins, SidebarView |  | us53_search | Not for a minute. Only an unfolded section is ever asked. |
| US-53/AC7 | plugins/qmd-search |  |  | For the owner, with the real qmd. See DEVIATIONS.md: the documentation of qmd could not be read. |

## Criteria of run 5c, the security repair

Run 5c left these out of this file.

| Criterion | Code | Tests of the core | Tests of the app | Note |
|---|---|---|---|---|
| US-44/AC1 | Sessions.swift, Claude | SecurityRepairTests: a later start report does not change the start folder |  |  |
| US-44/AC2 | Sessions.swift, Claude, Records.swift | SecurityRepairTests: a first start report that macOS does not confirm; SecurityRepairAppTests: a start report of a folder that the process is not in |  |  |
| US-44/AC3 | Sessions.swift | SecurityRepairTests: a real start is taken; SecurityRepairAppTests: a start report of the folder that the process is in counts |  |  |
| US-44/AC4 | Sessions.swift | AccessTests | us19_ask_allow_refuse |  |
| US-44/AC5 | WerfLink/Place.swift, Hook.swift | SecurityRepairSystemTests: when versions/ is a link to elsewhere | us44_another_listener | The scenario is new in run 6. |
| US-44/AC6 | WerfLink/Place.swift, Tools.swift |  | us44_another_listener | As above. |
| US-44/AC7 | WerfLink/Place.swift, Link.swift | SecurityRepairTests: a copy goes only into a new version folder next to the socket |  |  |
| US-44/AC8 | LinkDesk, AskedFolders.swift | SecurityRepairTests: a protected folder is not reached; SecurityRepairAppTests: open_folder, add_to_stack and show_plan stay out |  |  |
| US-44/AC9 | AskedFolders.swift `mayReach` | SecurityRepairTests: also not through a link; SecurityRepairAppTests: through a link it is refused too |  |  |
| US-44/AC10 | LinkDesk | SecurityRepairAppTests: a protected file looks like one that is not there |  |  |
| US-44/AC11 | Claude | SecurityRepairAppTests: an unknown program is named with its whole path | us19_unknown_program |  |
| US-44/AC12 | WerfLink/Shell.swift, PluginProcess.swift `disclaim` | SecurityRepairSystemTests: the shell of a tab does not get the Full Disk Access |  |  |
| US-44/AC13 | TerminalProcess.swift `readsKeys`, `Asking`, TerminalScreen | TerminalTests: itIsKnownWhoReadsTheKeys, whatACommandWroteIsNoQuestionOfTheShell | us44_a_file_with_queries | **Was not met in run 5c.** Repaired in run 6. Not for a program on another Mac, by ssh: see DEVIATIONS.md. |
| US-44/AC14 | all | all tests of runs 1 to 4 | all scenarios of runs 1 to 4 |  |
| US-45/AC1 | CopyMaker.swift | SecurityRepairSystemTests: the earlier version of a link is the link |  |  |
| US-45/AC2 | CopyMaker.swift | SecurityRepairSystemTests: the copy of a folder keeps a link to a large folder as a link |  |  |
| US-45/AC3 | Changes.swift, VersionFolder.swift | SecurityRepairTests: a version whose id or name leads out of versions/ is dropped; SecurityRepairSystemTests: removing a version never leaves versions/ |  |  |
| US-45/AC4 | Search.swift | SecurityRepairTests: a quote with a mark after it is escaped |  |  |
| US-45/AC5 | Zip.swift, Preferences.swift | SecurityRepairTests: a zip with more items than the setting is refused |  |  |
| US-45/AC6 | Zip.swift | SecurityRepairTests: finding an item in a zip of 40,000 items is quick | us37_many |  |
| US-45/AC7 | ItemPath.swift `visible` | SecurityRepairTests: look-alike blanks are shown by their code |  |  |
| US-45/AC8 | ItemPath.swift `visible` | SecurityRepairTests: an ordinary space is not |  |  |
| US-45/AC9 | PreviewReader | SecurityRepairAppTests: a named pipe has no preview |  |  |
| US-45/AC10 | FinderTags.swift | SecurityRepairSystemTests: a tag attribute larger than 64 kB is not read |  | The size limit is tested, not 1,000 such files. |

## Criteria of run 6m, lists

| Criterion | Code | Tests of the core | Tests of the app | Note |
|---|---|---|---|---|
| US-63/AC1 | FlatList in Browsing.swift, FlatAndFollow, ListView `folderWords` | ViewDataTests: every file once | us63_on_and_off; FlatTests: on, off |  |
| US-63/AC2 | FlatAndFollow, Panes | ViewDataTests: files with one name stay two items | us63_right_file; FlatTests: rightFile |  |
| US-63/AC3 | FlatAndFollow `setFlat` |  | us63_on_and_off; FlatTests: on, off |  |
| US-63/AC4 | Panes |  | us63_on_and_off; FlatTests: on, off |  |
| US-63/AC5 | FlatList | ViewDataTests: hidden folders | us63_on_and_off |  |
| US-63/AC6 | FlatList, `tellFlat` | ViewDataTests: a folder that cannot be read | us63_left_out |  |
| US-63/AC7 | FlatList, FolderReader.swift `hasOnlineList` | ViewDataTests: a folder that cannot be read | us63_left_out | The test build says which folder is only online. A real cloud drive is for a person. |
| US-63/AC8 | FlatList `most` | ViewDataTests: the list stops at its limit | us63_limit |  |
| US-63/AC9 | AppModel, `rereadFlat` |  | us63_on_and_off; FlatTests: changes |  |
| US-63/AC10 | Actions |  | us63_on_and_off; FlatTests: refusals |  |
| US-64/AC1 | FlatAndFollow `followSelection` |  | us64_follows; FollowTests: follows |  |
| US-64/AC2 | FlatAndFollow |  | us64_follows; FollowTests: follows |  |
| US-64/AC3 | FlatAndFollow `openFollowed` |  | us64_follows; FollowTests: follows |  |
| US-64/AC4 | FlatAndFollow `following` |  | us64_walk_and_ask; FollowTests: walking, longWalk |  |
| US-64/AC5 | FlatAndFollow |  | us64_follows; FollowTests: ownWay |  |
| US-64/AC6 | Panes `toggleSecondPane` |  | us64_follows; FollowTests: ends |  |
| US-64/AC7 | FlatAndFollow, AskedFolders.swift |  | us64_walk_and_ask |  |
| US-65/AC1 | Browsing.swift `squeezed`, ListView `PaneColumns` | ViewDataTests: a long name takes the room of others | ListComfortAppTests: longNames | The scenarios are in the acceptance suite. |
| US-65/AC2 | As above | ViewDataTests: a long name takes the room of others | ListComfortAppTests: longNames |  |
| US-65/AC3 | As above | ViewDataTests: a long name takes the room of others |  | That the name is shortened in the middle is drawn: a person looks at it. |
| US-65/AC4 | Panes `widestName` |  | ListComfortAppTests: longNames |  |
| US-66/AC1 | Browsing.swift `sameKind`, Panes | ViewDataTests: the same kind | us66_same_kind; ListComfortAppTests: sameKind |  |
| US-66/AC2 | As above | ViewDataTests: the same kind | us66_same_kind |  |
| US-66/AC3 | As above |  | us66_same_kind; ListComfortAppTests: sameKind |  |
| US-67/AC1 | DownloadSite.swift, DownloadNotes.swift, ListView | ViewDataTests: one word for where a file came from | us67_came_from; ListComfortAppTests: source |  |
| US-67/AC2 | DownloadSite.swift | ViewDataTests: one word for where a file came from | us67_came_from |  |
| US-67/AC3 | Browsing.swift `filtered` | ViewDataTests | us67_came_from |  |
| US-67/AC4 | PaneViews.swift | ViewDataTests | us67_came_from |  |
| US-67/AC5 | DownloadNotes.swift |  | us67_came_from | Only the note is read, never the file. A real cloud drive is for a person. |
| US-67/AC6 | DownloadNotes.swift |  | us67_came_from; ListComfortAppTests: source |  |

## Safety rules of run 6

Each has a test that fails without it. `python3 Tests/tools/mutate.py safety` takes away the 32 that stand in the core, one by one.

| Rule | Code | Test |
|---|---|---|
| S35 A yes that Werf did not record itself counts for nothing | PluginBook.swift, Access.swift | PluginBookTests: aYesOfAnotherProgramIsNone; us46_yes_of_another_program |
| WRF-R103 The files are the ones of the yes, looked at before every call | PluginBook.swift, PluginHost.swift | PluginBookTests: aChangedFileNeedsANewYes; PluginHostTests: onlyAYesStartsIt |
| WRF-R104 No sandbox, no plugin | PluginHost.swift | PluginHostTests: noSandboxNoPlugin |
| 6.14 Each rule of the contained profile | PluginProfile.swift | PluginProfileTests: aContainedRuleStops takes each one away; eachAddedRuleIsNeeded those that 6.14 adds |
| 6.14 The profiles are those of the trial, and only what 6.14 adds | PluginProfile.swift | PluginProfileTests: areThoseOfTheTrial |
| S33 An open plugin writes only in its folders | PluginProfile.swift | PluginProfileTests: anOpenPluginWritesOnlyInItsFolders |
| WRF-R112 No hidden and no secret file is read, and nothing of a folder | SecretFiles.swift, PluginHost.swift | SecretFileTests; PluginHostTests: contentsAreForOneCall |
| WRF-R107 A plan takes only what was sent, and puts it only where the user sees it | PluginAnswers.swift | PluginPlanTests: aStepThatBreaksARule, aHiddenPaneIsNoTarget |
| 6.10 No plan touches the folders of Werf or of Claude Code | PluginAnswers.swift | PluginPlanTests: noPlanTouchesTheFoldersOfOthers |
| WRF-R108 New files come from the fresh folder only, as plain files | PluginAnswers.swift | PluginPlanTests: aNewFileThatIsNoneOfThem |
| WRF-R113 Limits of time, size, memory and disk, and the third fault | PluginHost.swift, PluginBook.swift | PluginHostTests: aFaultEndsItAtOnce, memoryIsWatchedForTheWholeGroup, aFullDataFolderKeepsItFromStarting; PluginBookTests: theThirdFaultInTenMinutesSuspends |
| 6.14 No process of a plugin stays | PluginProcess.swift, PluginHost.swift | PluginHostTests: idleEndsItWithEverythingItStarted, aCrashOfWerfLeavesNothing |
| 6.5 A yes, "Use plugins" and the Enter on a plan are the real press of a person | Dialogs, PluginsTab, Changes | us46_waits_and_approves, us47_switches, us48_plan |
| macOS asks nothing at the first start, also not for a media library | AskedFolders.swift | AskedFoldersTests; Tests/tools/first_start.sh |

## Safety rules of run 5

Each has a test that fails without it. `python3 Tests/tools/mutate.py safety` takes them away one by one.

| Rule | Code | Test |
|---|---|---|
| 6.8 At Enter the source folder is still the same one, else nothing runs | SyncPlanner.swift, Runner.swift | SyncTests: the source folder is gone, or another one; another folder came in its place while the run waited |
| 6.8 Just before the Trash the source is read again | SyncPlanner.swift `checkExtra` | SyncTests: an extra item that the source has again; just before the Trash the source must be readable; another folder came in the place of the source |
| 6.8 A source that cannot be read moves nothing to the Trash | SyncPlanner.swift | SyncTests: what cannot be read is left alone on both sides |
| 6.10 Links are never followed | SyncPlanner.swift, Unpacker.swift | SyncTests: nothing behind a link changes; ZipFileTests: nothing is written there |
| 6.8 Names match by the rule of the receiving disk | SyncPlanner.swift, Storage.swift | SyncTests: names match by the rule of the receiving disk |
| Werf's own folders and those of macOS are never extra | SyncPlanner.swift | SyncTests: Werf's own folders are never extra items |
| 6.8 Nothing of a zip is written outside its new folder | Zip.swift, Unpacker.swift | ZipTests, ZipFileTests; us37_hostile |
| 6.10 Unpacking stops at the size that the zip names | ZipFiles.swift | ZipFileTests: an item larger than the zip says |
| 6.8 A protected item is told, never left out | Zip.swift | ZipTests, ZipFileTests |
| 6.10 The mark of a download goes on all that comes out | ZipFiles.swift | ZipFileTests: keeps the check of macOS; us37_unzip |
| 6.10 No program of a repository starts | GitStatus.swift `GitCall`, the one place for the options | CompareTests: every call has what keeps git quiet; ZipFileTests: file monitor, hook and filter, and a repository with a part elsewhere |
| 6.2 KILL at every call of a sync, zip and unzip leaves no half item | Runner.swift, Recovery.swift | ZipFileTests: PhaseFourToolTests |
| OWT-A09 A refused press on a wider access is in the log | Claude, Dialogs | us43_settings_log_keyboard |

## Safety rules of run 4

`python3 Tests/tools/mutate.py safety` takes these out too: 30 of 30 of both runs were noticed.

| Rule | Code | Tests |
|---|---|---|
| 6.10, D15 A pinned item of another program opens only after a yes, also a single one | Workspaces.swift, Workspaces | PhaseThreeTests: open all; PhaseThreeModelTests: foreignPin; us34_foreign_and_many |
| Only http and https go to the browser | Workspaces.swift | PhaseThreeTests: only addresses of the web; us34_workspaces |
| 6.8 Nothing that draws a preview connects | Previews.swift, PreviewReader, MarkdownPage | PhaseThreeTests: nothing that can reach a server; us24_nothing_connects with a server that counts |
| WRF-R12 A Markdown file shows pictures of its own folder only, also behind a link | Previews.swift | PhaseThreeTests: mayShow; us25_markdown |
| US-25/AC11 A link never starts a program | Previews.swift, Preview | us25_links |
| US-27 Large files, and more than 100 MB per folder, wait for a click | Previews.swift | PhaseThreeTests: what comes by itself; us27_small_and_large, us27_asks_after_a_hundred |
| The space bar, thumbnails and the filmstrip download nothing | PreviewReader, Thumbnails | us25_online_is_only_looked_at, us27_photos_online |
| O1 Nothing in a folder that macOS asks about is read before the user opens it, tags and Info included | FolderReader.swift, Info, PreviewReader | ContractTests: guardedTags; RepairTests |

## The open points of run 3

| Point | Code | Tests |
|---|---|---|
| P4, NAT-16: a version in every state file | StateFolder.swift, Changes.swift, VersionFolder.swift, UserDataFolder.swift | ContractTests: P4; LinkTests: each line has its version |
| P5, 6.3: no looking once a second | ProcessWatch.swift, Lower, Claude, LinkDesk | LinkTests, us16_*, us18_*; 0 % CPU when idle |
| P6, OWT-A09: a line in the log when access is widened | Claude | PhaseThreeModelTests: accessInTheLog |
| P7, NAT-19: no fixed colours in views | Theme.swift, Themes.swift | PhaseThreeTests: every text can be read; us32_themes |

## Safety rules of run 3

Each rule has a test that fails without it. `python3 Tests/tools/mutate.py safety` takes the rules out one by one: 19 of 19 were noticed.

| Rule | Code | Tests |
|---|---|---|
| 6.4 Who asks: signature, parent process, own helper | Callers.swift | LinkTests; us19_unknown_program |
| 6.4 Permission per session, a no until its end, always only for the folder itself | Access.swift | AccessTests, SessionModelTests; us19_ask_allow_refuse |
| 6.5 Only a real press gives access or runs a plan | Access.swift, World.swift, Changes | AccessTests, SessionModelTests; us19_not_a_real_press, us20_not_a_real_enter |
| 6.5 A file that gives more than the user chose does not count | Access.swift, Claude | AccessTests; us19_permissions_file |
| 6.10 Werf's own data and Claude's files are out of bounds | SessionTools.swift | SessionPlanTests; us20_limits |
| 6.2 Without a Trash nothing is put away or replaced | Planner.swift, SessionTools.swift | SessionPlanTests; us20_no_trash, us21_no_trash |
| 6.7 Paths in quotes, never with a control character, never while another program runs | PathPlacing.swift | LowerTests; us17_session_in_a_tab |
| 6.7 A shell starts without Werf's access | WerfLink/Shell | LinkTests |
| NAVIGATION 5 Which keys a program gets | Commands.swift, Keyboard | LowerTests: keys while a program has the keyboard; us16_keys |

## Decisions

| Decision | Code | Own tests |
|---|---|---|
| FD1 | werfcore-test, docs/CLI.md | ToolTests: exit codes; ValueTests: requests, plans and choices as JSON |
| FD2 | Session.swift | ToolTests: a session |
| FD3 | RunControl.swift, `Rehearsal` | QueueTests: a point that does not exist runs nothing; RecoveryTests |
| FD4 | World.swift, RealFileSystem.swift | FileSystemContract: the Trash; ToolTests: write sandbox |
| FD5 | Planner.swift | PlannerTests: an item inside the one that it would replace; RunTests |
| FD6 | Runner.swift, Recovery.swift | RecoveryTests; FileSystemContract on exFAT |
| FD7 | Recovery.swift | RecoveryTests: a stop at every step of an undo; an undo of a replace that was stopped halfway |
| FD8 | OperationQueue.swift | UndoTests |
| FD9 | RealFileSystem.swift | ToolTests: 100 MB between two disks |
| FD10 | RealFileSystem.swift | ToolTests: KILL with `--no-safe-rename` and `--no-trash` |
| FD11 | Runner.swift, RealFileSystem.swift | RunTests: what a disk cannot keep |
| FD12 | Main.swift, Runner.swift | QueueTests: outside a session a full disk ends the run; ToolTests: exit codes |
| E1 | Tests/WerfSystemTests/Disks.swift | own images, at most 150 MB, detached at the end |
| E2 | ToolTests | The 100 MB file is made once. The step tests use small files. |
| E3 | Sources/WerfTest, TestWorld.swift, TestDriver.swift | `./check-release.sh` finds no name of 5.9 in Werf.app; Tests/app |
| E4 | none | A person checks these criteria; see the notes above. |
| Q1 | QUALITY.md | measured: 11 ms and at most 131 ms |
| Q2 | reports/app-times.py | measured, see QUALITY.md |
| FD13, D22 | Runner.swift, OperationQueue.swift, Storage.swift | RunTests, FileSystemContract, MovesTests; us09_undo_refusals |
| FD14 | DEVIATIONS.md | the tests of run 1 |
| D23 | not built | Werf Practice comes later |
| D24 | Resources/AppIcon.icns, stack.sh | `./stack.sh up` places it; US-22/AC8 is for a person |
| D25 | Boat, Lower, Claude, TestWorld.swift | us15_send_to_claude, us16_tabs_halves_restart, us18_list, us19_not_a_real_press |
| D26 | Workspaces.swift, Workspaces, Themes.swift, Preview | built in run 4: US-24 to US-34 |
| D27 | BoatView, Link.swift, PathPlacing.swift, Access.swift, Recorder | us15_deeper_and_disk, `Tests/pictures/boat-step-*`, LowerTests, AccessTests, ChangesTests |
| D28 | SessionTools.swift, Recorder | choices of run 3, kept |
| D29 | VersionFolder.swift, TerminalProcess | tests of run 3b; P4 to P7 above |
| D30 | Workspaces.swift, TagFiles, PreviewReader | us34_*, us31_tags (Cmd-Z), us24_nothing_connects (SVG) |
| D15 | Workspaces.swift | mutate.py safety; us34_foreign_and_many |
| AD-14 | Package.swift, MarkdownPage, PreviewReader | us25_markdown, us25_code |
| AD-08, NAT-18 | Sources/WerfLink, LinkSocket.swift, Resources/claude | LinkTests, us19_connect |
| AD-16 | WerfLink/Shell | LinkTests |
| NAT-11 | Records.swift, World.swift | us22_log_of_macos |
| NAT-20 | Tests/app/pictures.py, Tests/pictures | 82 pictures; the owner has to approve the set |
| D32, extra items | SyncPlanner.swift, GhostPlan.swift | SyncTests; us36_plan_enter_undo, us36_newer_clash_hidden_link |
| D32, zip | Zips, Preferences.swift | us37_unzip, us37_online_terminal_setting |
| D32, own changes are no news | Marks.swift, Lenses | CompareTests: what Werf changed itself; us41_since_the_last_visit |
| 5.7 The installed git, by WerfLink without the right to download | GitReader.swift, WerfLink/Git.swift | ZipFileTests: GitReader; us39_* |
| 5.8 `compare`, `sync`, `zip`, `extract` of the test program | werfcore-test | PhaseFourToolTests |
| D33, plugins | Sources/*/Plugin*.swift, plugins/ | all rows of US-46 to US-53 above; `check-release.sh` finds no plugin, id or text of one in the apps |
| 5.8 the group `plugin` of the test program | werfcore-test/Plugins.swift | smoke.sh; the commands were also run by hand, see docs/CLI.md |
| 5.9 `pluginTimes`, `sandbox`, `programs`, state `plugins` | TestWorld.swift, TestDriver.swift | `check-release.sh`; Tests/app/plugins.py |
| 5.10 the forms as JSON Schema | plugins/protocol/schemas | PluginAnswerTests: theSchemasSayTheSame; the tests of each plugin |
| A18, a new process for contents | PluginHost.swift | PluginHostTests: contentsAreForOneCall |
| A20, the version of the runtime | PluginHost.swift, PluginBook.swift | PluginHostTests: aPluginInPython |

## The repair round, run 2b

| Fault | Code | Tests |
|---|---|---|
| O1, finish line | AskedFolders.swift, Lanes, AppModel, Panes, Places, MacPlaces.swift | AskedFoldersTests; RepairTests: nothing that macOS asks about, a folder that hangs; every model test fails when a user's folder is asked about on the main thread |
| O2, NAT-16, OWT-A10 | Recovery.swift, Storage.swift, StateFolder.swift, Changes | RecoveryTests: O2; StateStoreContract; ToolTests: O2; RepairTests: a damaged journal |
| O3, NAT-07 | UserData.swift | UserDataTests: O3 |
| O4, NAT-12, AD-20 | Panes | RepairTests: a folder that changes all the time |
| O5, NAT-12 | Changes, AppModel | RepairTests: recovery runs beside the window |

## The repair, run 2c

| Fault | Code | Tests |
|---|---|---|
| O6, US-7, US-9 | Runner.swift, OperationQueue.swift, StateFolder.swift, Changes | FullStartDiskTests; ContractTests: O6, on a disk that is really full |
| O7, US-8, US-11 | TrashKeeper.swift, OperationQueue.swift, Places, Changes, Dialogs | QueueTests: O7; EmptyTrashTests |

## Left out by build.yaml

US-3/AC22, US-10/AC1, AC5, AC6, US-14/AC4, AC5, AC7, AC9. A person checks them after the run.

In run 3 also: US-16/AC17, AC25, US-22/AC2, AC4, AC5, AC8, AC12.

In run 4 also: US-33/AC1, AC2, AC7.

In run 5 also: US-43/AC1 (the 5 minutes), AC2, AC7, AC10 (Finder).

In run 6 also: US-51/AC1, AC2 (the 5 minutes), AC8, AC9, US-53/AC7.
