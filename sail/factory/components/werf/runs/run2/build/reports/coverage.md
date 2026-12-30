# Coverage

From `swift test --enable-code-coverage`, 24 December 2026: 209 tests in 24 suites, all passed.

`werfcore-test` runs as a process of its own and is not measured. The views of the app (`Werf/Views`) run in `Tests/app`, against the app itself, and are not measured either.

| Part | Lines covered | Lines | % |
|---|---|---|---|
| **Werf** | 391 | 1306 | **29.9** |
| **Werf/Model** | 2523 | 3726 | **67.7** |
| **Werf/Views** | 0 | 5444 | **0.0** |
| **WerfCore** | 4443 | 4552 | **97.6** |
| **WerfSystem** | 1062 | 1271 | **83.6** |
| **werfcore-test** | 0 | 680 | **0.0** |

| File | Lines covered | Lines | % |
|---|---|---|---|
| Werf/Model/Actions.swift | 318 | 453 | 70.2 |
| Werf/Model/AppModel.swift | 387 | 415 | 93.3 |
| Werf/Model/Bar.swift | 257 | 316 | 81.3 |
| Werf/Model/Changes.swift | 445 | 738 | 60.3 |
| Werf/Model/Dialogs.swift | 113 | 209 | 54.1 |
| Werf/Model/Drops.swift | 56 | 96 | 58.3 |
| Werf/Model/Keyboard.swift | 116 | 254 | 45.7 |
| Werf/Model/Moves.swift | 75 | 165 | 45.5 |
| Werf/Model/Panes.swift | 509 | 598 | 85.1 |
| Werf/Model/Places.swift | 247 | 482 | 51.2 |
| Werf/TestDriver.swift | 9 | 233 | 3.9 |
| Werf/TestWorld.swift | 369 | 669 | 55.2 |
| Werf/Theme.swift | 1 | 50 | 2.0 |
| Werf/Views/BarView.swift | 0 | 392 | 0.0 |
| Werf/Views/BottomView.swift | 0 | 518 | 0.0 |
| Werf/Views/Controls.swift | 0 | 119 | 0.0 |
| Werf/Views/Dragging.swift | 0 | 117 | 0.0 |
| Werf/Views/ListView.swift | 0 | 736 | 0.0 |
| Werf/Views/Look.swift | 0 | 184 | 0.0 |
| Werf/Views/MainWindow.swift | 0 | 345 | 0.0 |
| Werf/Views/Menus.swift | 0 | 348 | 0.0 |
| Werf/Views/PaneView.swift | 0 | 320 | 0.0 |
| Werf/Views/PanelViews.swift | 0 | 825 | 0.0 |
| Werf/Views/PlacesView.swift | 0 | 201 | 0.0 |
| Werf/Views/Press.swift | 0 | 149 | 0.0 |
| Werf/Views/SettingsView.swift | 0 | 662 | 0.0 |
| Werf/Views/SidebarView.swift | 0 | 437 | 0.0 |
| Werf/Views/ToolbarView.swift | 0 | 91 | 0.0 |
| Werf/WerfApplication.swift | 0 | 123 | 0.0 |
| Werf/World.swift | 12 | 192 | 6.2 |
| Werf/main.swift | 0 | 39 | 0.0 |
| WerfCore/Browsing.swift | 198 | 201 | 98.5 |
| WerfCore/Commands.swift | 84 | 84 | 100.0 |
| WerfCore/DataFiles.swift | 35 | 35 | 100.0 |
| WerfCore/GhostPlan.swift | 197 | 206 | 95.6 |
| WerfCore/ItemPath.swift | 82 | 86 | 95.3 |
| WerfCore/MemoryFileSystem.swift | 609 | 629 | 96.8 |
| WerfCore/Model.swift | 217 | 230 | 94.3 |
| WerfCore/OperationQueue.swift | 315 | 319 | 98.7 |
| WerfCore/Planner.swift | 429 | 430 | 99.8 |
| WerfCore/Preferences.swift | 280 | 292 | 95.9 |
| WerfCore/Records.swift | 68 | 70 | 97.1 |
| WerfCore/Recovery.swift | 258 | 263 | 98.1 |
| WerfCore/RunControl.swift | 145 | 148 | 98.0 |
| WerfCore/Runner.swift | 887 | 905 | 98.0 |
| WerfCore/Search.swift | 78 | 78 | 100.0 |
| WerfCore/Storage.swift | 90 | 92 | 97.8 |
| WerfCore/Texts.swift | 134 | 139 | 96.4 |
| WerfCore/TrashKeeper.swift | 62 | 64 | 96.9 |
| WerfCore/UserData.swift | 275 | 281 | 97.9 |
| WerfSystem/FolderReader.swift | 128 | 140 | 91.4 |
| WerfSystem/FolderWatcher.swift | 89 | 90 | 98.9 |
| WerfSystem/MacPlaces.swift | 92 | 132 | 69.7 |
| WerfSystem/RealFileSystem.swift | 495 | 595 | 83.2 |
| WerfSystem/Spotlight.swift | 0 | 38 | 0.0 |
| WerfSystem/StateFolder.swift | 116 | 129 | 89.9 |
| WerfSystem/UserDataFolder.swift | 142 | 147 | 96.6 |
| werfcore-test/Main.swift | 0 | 246 | 0.0 |
| werfcore-test/Output.swift | 0 | 160 | 0.0 |
| werfcore-test/Session.swift | 0 | 148 | 0.0 |
| werfcore-test/World.swift | 0 | 126 | 0.0 |
