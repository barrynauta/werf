# Coverage

From `swift test --enable-code-coverage`, 23 December 2026: 123 tests in 10 suites, all passed. `werfcore-test` runs as a process of its own and is not measured.

| File | Lines covered | Lines | % |
|---|---|---|---|
| WerfCore/DataFiles.swift | 35 | 35 | 100.0 |
| WerfCore/ItemPath.swift | 64 | 64 | 100.0 |
| WerfCore/MemoryFileSystem.swift | 562 | 569 | 98.8 |
| WerfCore/Model.swift | 205 | 218 | 94.0 |
| WerfCore/OperationQueue.swift | 254 | 258 | 98.4 |
| WerfCore/Planner.swift | 406 | 409 | 99.3 |
| WerfCore/Recovery.swift | 226 | 229 | 98.7 |
| WerfCore/RunControl.swift | 145 | 148 | 98.0 |
| WerfCore/Runner.swift | 854 | 870 | 98.2 |
| WerfCore/Storage.swift | 89 | 89 | 100.0 |
| WerfCore/TrashKeeper.swift | 58 | 59 | 98.3 |
| WerfSystem/RealFileSystem.swift | 448 | 472 | 94.9 |
| WerfSystem/StateFolder.swift | 116 | 129 | 89.9 |
| werfcore-test/Main.swift | 0 | 246 | 0.0 |
| werfcore-test/Output.swift | 0 | 159 | 0.0 |
| werfcore-test/Session.swift | 0 | 148 | 0.0 |
| werfcore-test/World.swift | 0 | 126 | 0.0 |
| **WerfCore** | 2898 | 2948 | **98.3** |
| **WerfSystem** | 564 | 601 | **93.8** |
| **werfcore-test** | 0 | 679 | **0.0** |
