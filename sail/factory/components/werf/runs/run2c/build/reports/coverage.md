# Coverage

From `swift test --enable-code-coverage`, 24 December 2026: 223 tests in 26 suites, all passed.

`werfcore-test` runs as a process of its own and is not measured. The views of the app (`Werf/Views`) run in `Tests/app`, against the app itself, and are not measured either.

| Part | Lines covered | Lines | % |
|---|---|---|---|
| **Werf** | 461 | 1372 | **33.6** |
| **Werf/Model** | 3011 | 4337 | **69.4** |
| **Werf/Views** | 9 | 5584 | **0.2** |
| **WerfCore** | 4599 | 4714 | **97.6** |
| **WerfSystem** | 1091 | 1308 | **83.4** |
| **werfcore-test** | 0 | 683 | **0.0** |

| File | Lines covered | Lines | % |
|---|---|---|---|
| Werf/Model/Actions.swift | 326 | 500 | 65.2 |
| Werf/Model/AppModel.swift | 571 | 613 | 93.1 |
| Werf/Model/Bar.swift | 299 | 355 | 84.2 |
| Werf/Model/Changes.swift | 504 | 828 | 60.9 |
| Werf/Model/Dialogs.swift | 113 | 209 | 54.1 |
| Werf/Model/Drops.swift | 57 | 99 | 57.6 |
| Werf/Model/Keyboard.swift | 116 | 254 | 45.7 |
| Werf/Model/Lanes.swift | 40 | 48 | 83.3 |
| Werf/Model/Moves.swift | 77 | 178 | 43.3 |
| Werf/Model/Panes.swift | 570 | 646 | 88.2 |
| Werf/Model/Places.swift | 338 | 607 | 55.7 |
| Werf/TestDriver.swift | 9 | 233 | 3.9 |
| Werf/TestWorld.swift | 439 | 714 | 61.5 |
| Werf/Theme.swift | 1 | 50 | 2.0 |
| Werf/Views/BarView.swift | 0 | 392 | 0.0 |
| Werf/Views/BottomView.swift | 0 | 518 | 0.0 |
| Werf/Views/Controls.swift | 0 | 119 | 0.0 |
| Werf/Views/Dragging.swift | 0 | 117 | 0.0 |
| Werf/Views/ListView.swift | 0 | 737 | 0.0 |
| Werf/Views/Look.swift | 5 | 253 | 2.0 |
| Werf/Views/MainWindow.swift | 0 | 346 | 0.0 |
| Werf/Views/Menus.swift | 4 | 400 | 1.0 |
| Werf/Views/PaneView.swift | 0 | 320 | 0.0 |
| Werf/Views/PanelViews.swift | 0 | 842 | 0.0 |
| Werf/Views/PlacesView.swift | 0 | 201 | 0.0 |
| Werf/Views/Press.swift | 0 | 149 | 0.0 |
| Werf/Views/SettingsView.swift | 0 | 662 | 0.0 |
| Werf/Views/SidebarView.swift | 0 | 437 | 0.0 |
| Werf/Views/ToolbarView.swift | 0 | 91 | 0.0 |
| Werf/WerfApplication.swift | 0 | 123 | 0.0 |
| Werf/World.swift | 12 | 213 | 5.6 |
| Werf/main.swift | 0 | 39 | 0.0 |
| WerfCore/AskedFolders.swift | 52 | 52 | 100.0 |
| WerfCore/Browsing.swift | 198 | 201 | 98.5 |
| WerfCore/Commands.swift | 84 | 84 | 100.0 |
| WerfCore/DataFiles.swift | 35 | 35 | 100.0 |
| WerfCore/GhostPlan.swift | 197 | 206 | 95.6 |
| WerfCore/ItemPath.swift | 82 | 86 | 95.3 |
| WerfCore/MemoryFileSystem.swift | 637 | 657 | 97.0 |
| WerfCore/Model.swift | 217 | 230 | 94.3 |
| WerfCore/OperationQueue.swift | 315 | 319 | 98.7 |
| WerfCore/Planner.swift | 429 | 430 | 99.8 |
| WerfCore/Preferences.swift | 280 | 292 | 95.9 |
| WerfCore/Records.swift | 68 | 70 | 97.1 |
| WerfCore/Recovery.swift | 306 | 318 | 96.2 |
| WerfCore/RunControl.swift | 150 | 153 | 98.0 |
| WerfCore/Runner.swift | 888 | 905 | 98.1 |
| WerfCore/Search.swift | 78 | 78 | 100.0 |
| WerfCore/Storage.swift | 91 | 93 | 97.8 |
| WerfCore/Texts.swift | 134 | 139 | 96.4 |
| WerfCore/TrashKeeper.swift | 62 | 64 | 96.9 |
| WerfCore/UserData.swift | 296 | 302 | 98.0 |
| WerfSystem/FolderReader.swift | 128 | 140 | 91.4 |
| WerfSystem/FolderWatcher.swift | 89 | 90 | 98.9 |
| WerfSystem/MacPlaces.swift | 109 | 159 | 68.6 |
| WerfSystem/RealFileSystem.swift | 497 | 595 | 83.5 |
| WerfSystem/Spotlight.swift | 0 | 38 | 0.0 |
| WerfSystem/StateFolder.swift | 126 | 139 | 90.6 |
| WerfSystem/UserDataFolder.swift | 142 | 147 | 96.6 |
| werfcore-test/Main.swift | 0 | 249 | 0.0 |
| werfcore-test/Output.swift | 0 | 160 | 0.0 |
| werfcore-test/Session.swift | 0 | 148 | 0.0 |
| werfcore-test/World.swift | 0 | 126 | 0.0 |
