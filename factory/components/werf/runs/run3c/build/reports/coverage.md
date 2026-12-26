# Coverage

From `swift test --enable-code-coverage`, 25 December 2026: 331 tests in 51 suites passed.

`werfcore-test` runs as a process of its own and is not measured. The views of the app (`Werf/Views`) run in `Tests/app`, against the app itself, and are not measured either.

| Part | Lines covered | Lines | % |
|---|---|---|---|
| **Werf** | 503 | 1594 | **31.6** |
| **Werf/Model** | 4112 | 7578 | **54.3** |
| **Werf/Views** | 14 | 7495 | **0.2** |
| **WerfCore** | 5921 | 6062 | **97.7** |
| **WerfLink** | 0 | 156 | **0.0** |
| **WerfSystem** | 1818 | 2119 | **85.8** |
| **werfcore-test** | 0 | 683 | **0.0** |

| File | Lines covered | Lines | % |
|---|---|---|---|
| Werf/Model/Actions.swift | 356 | 591 | 60.2 |
| Werf/Model/AppModel.swift | 647 | 691 | 93.6 |
| Werf/Model/Bar.swift | 296 | 352 | 84.1 |
| Werf/Model/Boat.swift | 172 | 282 | 61.0 |
| Werf/Model/Changes.swift | 696 | 1087 | 64.0 |
| Werf/Model/Claude.swift | 284 | 455 | 62.4 |
| Werf/Model/ClaudeChanges.swift | 47 | 255 | 18.4 |
| Werf/Model/Connect.swift | 0 | 132 | 0.0 |
| Werf/Model/Dialogs.swift | 138 | 352 | 39.2 |
| Werf/Model/Drops.swift | 57 | 99 | 57.6 |
| Werf/Model/Keyboard.swift | 112 | 294 | 38.1 |
| Werf/Model/Lanes.swift | 40 | 48 | 83.3 |
| Werf/Model/LinkDesk.swift | 58 | 503 | 11.5 |
| Werf/Model/Lower.swift | 55 | 539 | 10.2 |
| Werf/Model/Moves.swift | 77 | 178 | 43.3 |
| Werf/Model/Panes.swift | 584 | 660 | 88.5 |
| Werf/Model/Places.swift | 432 | 649 | 66.6 |
| Werf/Model/Recorder.swift | 61 | 411 | 14.8 |
| Werf/TestDriver.swift | 9 | 312 | 2.9 |
| Werf/TestWorld.swift | 469 | 761 | 61.6 |
| Werf/Theme.swift | 1 | 52 | 1.9 |
| Werf/Views/BarView.swift | 0 | 392 | 0.0 |
| Werf/Views/BoatPanel.swift | 0 | 130 | 0.0 |
| Werf/Views/BoatView.swift | 0 | 169 | 0.0 |
| Werf/Views/BottomView.swift | 0 | 748 | 0.0 |
| Werf/Views/ChangesPanel.swift | 0 | 375 | 0.0 |
| Werf/Views/Controls.swift | 0 | 119 | 0.0 |
| Werf/Views/Dragging.swift | 0 | 126 | 0.0 |
| Werf/Views/ListView.swift | 0 | 748 | 0.0 |
| Werf/Views/Look.swift | 5 | 253 | 2.0 |
| Werf/Views/LowerView.swift | 0 | 441 | 0.0 |
| Werf/Views/MainWindow.swift | 0 | 410 | 0.0 |
| Werf/Views/Menus.swift | 4 | 455 | 0.9 |
| Werf/Views/PaneView.swift | 0 | 325 | 0.0 |
| Werf/Views/PanelViews.swift | 0 | 846 | 0.0 |
| Werf/Views/PlacesView.swift | 0 | 201 | 0.0 |
| Werf/Views/Press.swift | 5 | 174 | 2.9 |
| Werf/Views/SettingsView.swift | 0 | 937 | 0.0 |
| Werf/Views/SidebarView.swift | 0 | 490 | 0.0 |
| Werf/Views/TerminalScreen.swift | 0 | 63 | 0.0 |
| Werf/Views/ToolbarView.swift | 0 | 93 | 0.0 |
| Werf/WerfApplication.swift | 0 | 132 | 0.0 |
| Werf/World.swift | 24 | 298 | 8.1 |
| Werf/main.swift | 0 | 39 | 0.0 |
| WerfCore/Access.swift | 69 | 69 | 100.0 |
| WerfCore/AskedFolders.swift | 52 | 52 | 100.0 |
| WerfCore/Boat.swift | 62 | 64 | 96.9 |
| WerfCore/Browsing.swift | 198 | 201 | 98.5 |
| WerfCore/Changes.swift | 388 | 395 | 98.2 |
| WerfCore/Commands.swift | 91 | 91 | 100.0 |
| WerfCore/DataFiles.swift | 35 | 35 | 100.0 |
| WerfCore/GhostPlan.swift | 210 | 220 | 95.5 |
| WerfCore/ItemPath.swift | 85 | 86 | 98.8 |
| WerfCore/LineDiff.swift | 69 | 69 | 100.0 |
| WerfCore/Link.swift | 22 | 22 | 100.0 |
| WerfCore/LowerArea.swift | 138 | 143 | 96.5 |
| WerfCore/MemoryFileSystem.swift | 638 | 657 | 97.1 |
| WerfCore/Model.swift | 219 | 232 | 94.4 |
| WerfCore/OperationQueue.swift | 321 | 325 | 98.8 |
| WerfCore/PathPlacing.swift | 50 | 51 | 98.0 |
| WerfCore/Planner.swift | 436 | 437 | 99.8 |
| WerfCore/Preferences.swift | 310 | 322 | 96.3 |
| WerfCore/Records.swift | 81 | 81 | 100.0 |
| WerfCore/Recovery.swift | 306 | 318 | 96.2 |
| WerfCore/RunControl.swift | 150 | 153 | 98.0 |
| WerfCore/Runner.swift | 917 | 938 | 97.8 |
| WerfCore/Search.swift | 78 | 78 | 100.0 |
| WerfCore/SessionTools.swift | 196 | 201 | 97.5 |
| WerfCore/Sessions.swift | 208 | 215 | 96.7 |
| WerfCore/Storage.swift | 91 | 93 | 97.8 |
| WerfCore/Texts.swift | 134 | 139 | 96.4 |
| WerfCore/TrashKeeper.swift | 71 | 73 | 97.3 |
| WerfCore/UserData.swift | 296 | 302 | 98.0 |
| WerfLink/Hook.swift | 0 | 41 | 0.0 |
| WerfLink/Place.swift | 0 | 7 | 0.0 |
| WerfLink/Shell.swift | 0 | 30 | 0.0 |
| WerfLink/Tools.swift | 0 | 68 | 0.0 |
| WerfLink/main.swift | 0 | 10 | 0.0 |
| WerfSystem/Callers.swift | 26 | 28 | 92.9 |
| WerfSystem/CopyMaker.swift | 57 | 64 | 89.1 |
| WerfSystem/FolderReader.swift | 128 | 140 | 91.4 |
| WerfSystem/FolderWatcher.swift | 89 | 90 | 98.9 |
| WerfSystem/LinkSocket.swift | 216 | 227 | 95.2 |
| WerfSystem/MacPlaces.swift | 106 | 159 | 66.7 |
| WerfSystem/Processes.swift | 104 | 127 | 81.9 |
| WerfSystem/Programs.swift | 40 | 40 | 100.0 |
| WerfSystem/RealFileSystem.swift | 498 | 595 | 83.7 |
| WerfSystem/SessionFolder.swift | 26 | 29 | 89.7 |
| WerfSystem/Spotlight.swift | 0 | 38 | 0.0 |
| WerfSystem/StateFolder.swift | 137 | 150 | 91.3 |
| WerfSystem/TerminalProcess.swift | 176 | 209 | 84.2 |
| WerfSystem/UserDataFolder.swift | 142 | 147 | 96.6 |
| WerfSystem/VersionFolder.swift | 73 | 76 | 96.1 |
| werfcore-test/Main.swift | 0 | 249 | 0.0 |
| werfcore-test/Output.swift | 0 | 160 | 0.0 |
| werfcore-test/Session.swift | 0 | 148 | 0.0 |
| werfcore-test/World.swift | 0 | 126 | 0.0 |
