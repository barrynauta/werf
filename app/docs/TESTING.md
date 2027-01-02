# Tests and their seams

| Seam | What a test can do with it |
|---|---|
| `FileSystem` | `MemoryFileSystem` in place of the disk: make any call fail, set the free space, pull a disk out, change files as another program |
| `StateStore` | `MemoryStateStore` in place of the state folder |
| `WerfClock` | `FakeClock` in the tests, `--now` in the program |
| `CallCounter.Options` | stop or hold at any numbered call, `--stop-after` and `pauseAt` |
| `UserDataStore` | `MemoryUserStore` in place of the data folder; a save can be made to fail |
| `World` | `TestWorld` in place of the Mac: clock, zone, network, disks, clouds, Finder's lists, search, speed |
| `RealFileSystem.Limits` | a real disk without a Trash, without a safe rename, or that cannot keep tags; `ignoresCapitals` takes capitals and small letters for the same |
| `MemoryFileSystem.addZip`, `setUnread` | a zip with any directory, and a folder that cannot be read |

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
| `AccessTests`, `LowerTests`, `SessionPlanTests`, `ChangesTests` | memory | who may ask, real presses, sessions, plans of a session, keys and paths in a terminal, lists of changes |
| `PhaseThreeTests`, `PhaseThreeModelTests` | memory; real files, no window | previews, links, downloads, views, groups, tags, themes, workspaces |
| `SyncTests`, `SyncGhostTests` | memory | "Make the Same": the plan, extra items, a source that goes or changes, a stop at every step, undo |
| `CompareTests` | memory | the marks of two folders, the words of git, lenses, marks for changes, the duck |
| `ZipDirectoryTests`, `ZipTreeTests`, `ZipRunTests` | memory | the directory of a zip with every byte wrong in turn, bad names and sizes, packing and unpacking with a stop at every step |
| `SmallRulesTests` | memory | rules that a sample of small faults showed to be without a test |
| `ZipFileTests`, `GitReaderTests`, `PhaseFourToolTests` | real files, the installed git, the program | zips of other programs, download marks, repositories with programs in them, KILL at every call |
| `PluginManifestTests`, `PluginAnswerTests`, `PluginPlanTests`, `PluginBookTests`, `PluginColumnTests`, `SecretFileTests` | memory | what a manifest and an answer may say, the rules for plans, the yes, faults, the values of columns. The answers are also checked with the schemas in `plugins/protocol` |
| `PluginFolderTests`, `PluginProfileTests`, `PluginHostTests` | real processes | fingerprints, the sandbox with each rule taken away, limits of time, memory and disk, and that no process stays |
| `plugins/*/test.sh` | the built plugin under its profile, no Werf | what each of the four plugins does |
| `LinkTests`, `TerminalTests` | real processes and files | the socket, the hook without Werf, copies, signatures, shells with and without Werf's access |
| `Tests/app` | WerfTest.app | the stories, through real keys, clicks, drags and menus |

The disk images are at most 150 MB. They are mounted without a window, in a temporary folder, and are detached at the end. A test run that is itself killed can leave an image mounted in the temporary folder, `werf-tests-*`.

`Tests/tools/mutate.py` works on copies. It puts one small fault at a time in the core and runs the memory tests. With `safety` it takes out the safety rules of runs 3 to 6 one by one. `safety Plugin` does only those of the files that start with that word.

After `swift test --enable-code-coverage`, build again without it before the app scenarios. Else the helper writes `default.profraw` in the folder where it runs.

**The made-up plugin** is the target `made-up-plugin` in `Tests/plugin`. A test tells it by its arguments what to do: `--answers <file>` for its answers, `--hang`, `--crash-after`, `--large`, `--babble`, `--leak`, `--fork` and so on, and `--probe`, with which it tries everything that its box should refuse and writes down what it got. The file with the answers is not part of the fingerprint, so a test can change it.

## WerfTest.app

`build/WerfTest.app/Contents/MacOS/WerfTest --test-folder <folder>` starts the app in a folder of its own. Everything is inside: `home/`, `config/`, `state/` and `.werf-test-trash`. It refuses every change outside that folder and outside the disks that `test.json` names.

| File in the folder | Does |
|---|---|
| `test.json` | what the app is told about the world. Replace it by a rename. The app answers with a line `{"seen":"test"}`. |
| `do.jsonl` | commands: `drop`, `dragOut`, `logOut`, `sleep`, `wake`, `killAtSave`, `state` |
| `seen.jsonl` | what the app did, measured or would have done |

**The stand-in for Claude Code** is `Tests/app/standin/claude`. It does what a test writes in its `do` file: write a session file, call hooks, ask tools, draw a prompt. It talks only to the WerfLink of the test build. No test starts the real Claude Code or reads `~/.claude`.

ARCHITECTURE 5.9 of the specs has every field, but for two of `test.json` that our own tests use: `asks` (macOS would ask about Desktop, Documents, Downloads, Library, other disks and cloud drives) and `hangs` (places whose reading does not end). For plugins `test.json` has `sandbox` (false: this Mac has none), `programs` (such as the stand-in for qmd) and `pluginTimes` (shorter limits), and `state` answers with `plugins`. Werf.app holds none of this. `check-release.sh` searches its files for the names, and proves with WerfTest.app that the search works.

## The own app tests

```sh
swift build -c release --product werf-drive
python3 -B Tests/app/run.py             # all
python3 -B Tests/app/run.py us06 us09   # by a part of the name
```

- The terminal needs the Accessibility permission. Without it `werf-drive` ends with code 3 and says so.
- The tests use the real keyboard and pointer. They start when nobody has touched this Mac for 30 seconds, and wait up to 50 minutes for that. They also wait while the screen is locked or macOS asks for a password. When somebody moves the pointer in the middle of a drag, the driver presses Esc first, and the scenario starts again.
- `WERF_ALONE=1` skips that waiting. Use it only in a virtual Mac that nobody else uses.
- `WERF_VIRTUAL=1` says that this is a virtual Mac, such as one of GitHub. Waiting may then take three times as long. The tests in `WARNS_ON_VIRTUAL` of `run.py` warn there and do not fail, each with its reason, and US-44/AC12 is a known issue there. On a real Mac every test counts.
- A banner of macOS over the window takes clicks. The driver then says which app covers the element.
- `WERF_PART=1/2` runs one half of the scenarios, so two virtual Macs, or parts on the stage, can share the work.
- A banner such as "See what's new" in a new virtual Mac covers the right end of the toolbar. Close it there by hand, or with its action "Close" through the accessibility interface. `killall NotificationCenter` brings it back.
- Each scenario has a new folder and a new app, and removes both.
- Some scenarios mount a disk image of at most 60 MB, and detach it at the end.

### Without the screen: the stage

```sh
swift build --product werf-stage
WERF_STAGE=1 python3 -B Tests/app/run.py
```

`werf-stage` is the test build with the driver inside the process. It runs the same scenarios with events that it makes itself, also behind a locked screen, and nobody has to leave the Mac alone. It has a pasteboard of its own. It proves less than the real run: no real pointer, no real drag of macOS, and it asks Werf itself whether Quick Look is open. `WERF_STAGE_BUILD=Release` takes the release build.

`werf-drive <pid>` reads steps from its input, one per line: `wait`, `gone`, `expect`, `is`, `row`, `ids`, `press`, `menu`, `set`, `choose` (a line of a menu button), `scrolltop`, `wheel <id> <lines>` (sideways), `help <id>`, `reopen`, `more`, `less`, `key`, `keydown`, `keyup`, `point` (the pointer goes there without a click), `type`, `click`, `double`, `right`, `drag`, `hold`, `drop`, `tree`, `sleep` and `scroll <points> <times>` (the left list). It finds an element by the identifiers of ARCHITECTURE 5.9.

`things.py` makes pictures, sounds and other files for the previews, and a server on 127.0.0.1 that counts who connects. `preview.py` and `views.py` hold US-24 to US-34. `compare.py` holds US-35 and US-36, `zips.py` US-37 and US-38, `lenses.py` US-39 to US-43. They make their zips and repositories in the test folder. `plugins.py` holds US-46 to US-51 with the made-up plugin, `bundled.py` US-52 and US-53 with the four plugins of the repository.

### Times

```sh
swift build -c release --product werf-stage
python3 -B Tests/app/measure.py             # all, about ten minutes
python3 -B Tests/app/measure.py previews    # or arrow, switching, grouping, scrolling, looking, folders, starting, idle,
                                            # comparing, zipped, changing, quiet, plugged
```

## Reference pictures (NAT-20)

```sh
swift build --product werf-stage
python3 -B Tests/app/pictures.py          # compares with Tests/pictures, ends with 1 when one differs
python3 -B Tests/app/pictures.py --new    # makes the set anew
```

82 pictures of the window, panels, dialogs and settings, with a fixed clock and made-up files. The script also makes one of the info panel. It is only for looking and is compared with nothing, for it shows the time of today. A new picture that differs is in `.build/pictures`. Dialogs of macOS are drawn without their glass. The first set is a proposal: the owner approves it. The pictures are made for a screen with double resolution and the language settings of this Mac.

## In a virtual Mac

Copy `build/`, `Tests/app`, `Sources/Werf/Resources`, `smoke.sh`, `check-release.sh` and `.build/out/Products/Release/werf-drive` with the same folders. The first line of `Tests/app/standin/claude` must name a Python that is there. A new virtual Mac has no Python and no git. Copy those of Apple's command line tools: `Python3.framework`, `git`, `git-core`, `libxcrun.dylib` and the `SDKSettings` files. Copy also `plugins/*/build`, `plugins/*/install.sh` and `plugins/protocol/install.sh`. Then `./smoke.sh` and `WERF_ALONE=1 python3 -B Tests/app/run.py`.

A test may tell WerfTest with `realInput` whether a click counts as one of the user. On a real screen `null` lets macOS decide. An accessibility press is never a person, so a yes needs `click`.

### The first start of Werf.app

```sh
Tests/tools/first_start.sh --in-a-virtual-mac
```

It starts the real app in a virtual Mac where it never ran, and fails when macOS asks the user anything. Look at the question itself, as this script does. The window of Werf opens behind such a question, and nothing in it shows that the question is there. Use a new copy of the virtual Mac each time.
