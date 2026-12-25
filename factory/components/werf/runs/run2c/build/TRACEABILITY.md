# Traceability

All 263 criteria of US-1 to US-14. Code is in `Sources/`: a name without `.swift` is a file of the app (`Sources/Werf/Model` or `Sources/Werf/Views`).

Tests of the core are in `Tests/WerfCoreTests` and `Tests/WerfSystemTests` (FileSystemContract and ToolTests), and the model of the app in `Tests/WerfAppTests` (ChangeTests, WindowTests). Names with `us` are scenarios in `Tests/app`; they use the app as a person does. `docs/TESTING.md` says how to run them.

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
| US-3/AC7 | Panes, Browsing.swift, PaneView, ListView, FolderReader.swift, FolderWatcher.swift |  | us03_path_back_sort |  |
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
| US-13/AC2 | Planner.swift, Changes, Actions, Menus, ListView | PlannerTests: names that Werf makes up; RunTests | us13_open_and_share |  |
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
| US-14/AC2 | Preferences.swift, UserDataFolder.swift, SettingsView, World |  | us14_settings |  |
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
