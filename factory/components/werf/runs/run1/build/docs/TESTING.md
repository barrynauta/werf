# Tests and their seams

| Seam | What a test can do with it |
|---|---|
| `FileSystem` | `MemoryFileSystem` in place of the disk: make any call fail, set the free space, pull a disk out, change files as another program |
| `StateStore` | `MemoryStateStore` in place of the state folder |
| `WerfClock` | `FakeClock` in the tests, `--now` in the program |
| `CallCounter.Options` | stop or hold at any numbered call, `--stop-after` and `pauseAt` |
| `RealFileSystem.Limits` | a real disk without a Trash, without a safe rename, or that cannot keep tags |

| Suite | Where | Proves |
|---|---|---|
| `PlannerTests`, `ValueTests` | memory | the rules for plans, clashes, choices, names and paths |
| `RunTests`, `QueueTests` | memory | every kind of change, errors at every kind of call, lanes, pause, cancel |
| `RecoveryTests`, `UndoTests`, `MovesTests` | memory | a stop at every step of every kind of change and its undo, and a stop of the recovery itself |
| `FileSystemContract` | memory, APFS, exFAT, APFS without safe rename | one contract for every backend (NAT-05) |
| `StateStoreContract` | memory and files | journals, atomic writes, many writers, rights, locks |
| `ToolTests` | the program, real disks | KILL at every call, sessions, a disk pulled out and mounted again, 100 MB, 2,000 files, download marks, and no write outside the root (checked by a macOS sandbox) |

The disk images are at most 150 MB. They are mounted without a window, in a temporary folder, and are detached at the end. A test run that is itself killed can leave an image mounted in the temporary folder, `werf-tests-*`.

`Tests/tools/mutate.py` works on copies. It puts one small fault at a time in the core and runs the memory tests.
