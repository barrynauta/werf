# Tests and their seams

| Seam | What a test can do with it |
|---|---|
| `FileSystem` | `MemoryFileSystem` in place of the disk: make any call fail, set the free space, pull a disk out, change files as another program |
| `StateStore` | `MemoryStateStore` in place of the state folder |
| `WerfClock` | `FakeClock` in the tests, `--now` in the program |
| `CallCounter.Options` | stop or hold at any numbered call, `--stop-after` and `pauseAt` |
| `UserDataStore` | `MemoryUserStore` in place of the data folder; a save can be made to fail |
| `World` | `TestWorld` in place of the Mac: clock, zone, network, disks, clouds, Finder's lists, search, speed |
| `RealFileSystem.Limits` | a real disk without a Trash, without a safe rename, or that cannot keep tags |

| Suite | Where | Proves |
|---|---|---|
| `PlannerTests`, `ValueTests` | memory | the rules for plans, clashes, choices, names and paths |
| `RunTests`, `QueueTests` | memory | every kind of change, errors at every kind of call, lanes, pause, cancel |
| `RecoveryTests`, `UndoTests`, `MovesTests` | memory | a stop at every step of every kind of change and its undo, and a stop of the recovery itself |
| `FileSystemContract` | memory, APFS, exFAT, APFS without safe rename | one contract for every backend (NAT-05) |
| `StateStoreContract` | memory and files | journals, atomic writes, many writers, rights, locks |
| `ToolTests` | the program, real disks | KILL at every call, sessions, a disk pulled out and mounted again, 100 MB, 2,000 files, download marks, and no write outside the root (checked by a macOS sandbox) |

| `UserDataTests`, `PreferencesTests`, `CommandTests`, `TextsTests` | memory | merging by id, broken and newer files, conflict copies, settings, keys, sizes, dates in a time zone |
| `BrowsingTests`, `SearchTests`, `RecordsTests`, `GhostPlanTests`, `AppQueueTests` | memory | sorting, filter, widths, the Spotlight question, ghost files, deliveries of other applications, downloads |
| `UserDataStoreContract` | memory and files | the data folder: one step per save, rights, the log |
| `FolderParts` | files | reading a folder, file events, cloud folders |
| `WerfAppTests` | the model of the app, real files, no window | copies, clashes, undo, panes, tabs, the bar, places, drops, broken files |
| `Tests/app` | WerfTest.app | the stories, through real keys, clicks, drags and menus |

The disk images are at most 150 MB. They are mounted without a window, in a temporary folder, and are detached at the end. A test run that is itself killed can leave an image mounted in the temporary folder, `werf-tests-*`.

`Tests/tools/mutate.py` works on copies. It puts one small fault at a time in the core and runs the memory tests.

## WerfTest.app

`build/WerfTest.app/Contents/MacOS/WerfTest --test-folder <folder>` starts the app in a folder of its own. Everything is inside: `home/`, `config/`, `state/` and `.werf-test-trash`. It refuses every change outside that folder and outside the disks that `test.json` names.

| File in the folder | Does |
|---|---|
| `test.json` | what the app is told about the world. Replace it by a rename. The app answers with a line `{"seen":"test"}`. |
| `do.jsonl` | commands: `drop`, `dragOut`, `logOut`, `sleep`, `wake`, `killAtSave`, `state` |
| `seen.jsonl` | what the app did, measured or would have done |

ARCHITECTURE 5.9 of the specs has every field, but for two of `test.json` that our own tests use: `asks` (macOS would ask about Desktop, Documents, Downloads, Library, other disks and cloud drives) and `hangs` (places whose reading does not end). Werf.app holds none of this. `check-release.sh` searches its files for the names, and proves with WerfTest.app that the search works.

## The own app tests

```sh
swift build -c release --product werf-drive
python3 -B Tests/app/run.py             # all
python3 -B Tests/app/run.py us06 us09   # by a part of the name
```

- The terminal needs the Accessibility permission. Without it `werf-drive` ends with code 3 and says so.
- The tests use the real keyboard and pointer. They start when nobody has touched this Mac for 30 seconds, and wait up to 50 minutes for that. They also wait while the screen is locked or macOS asks for a password. When somebody moves the pointer in the middle of a drag, the driver presses Esc first, and the scenario starts again.
- Each scenario has a new folder and a new app, and removes both.
- Some scenarios mount a disk image of at most 60 MB, and detach it at the end.

### Without the screen: the stage

```sh
swift build --product werf-stage
WERF_STAGE=1 python3 -B Tests/app/run.py
```

`werf-stage` is the test build with the driver inside the process. It runs the same scenarios with events that it makes itself, also behind a locked screen, and nobody has to leave the Mac alone. It has a pasteboard of its own. It proves less than the real run: no real pointer, no real drag of macOS, and it asks Werf itself whether Quick Look is open. `WERF_STAGE_BUILD=Release` takes the release build.

`werf-drive <pid>` reads steps from its input, one per line: `wait`, `gone`, `expect`, `is`, `row`, `ids`, `press`, `menu`, `set`, `more`, `less`, `key`, `type`, `click`, `double`, `right`, `drag`, `hold`, `drop`, `tree` and `sleep`. It finds an element by the identifiers of ARCHITECTURE 5.9.
