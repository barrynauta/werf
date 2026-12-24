# Overview

| Target | Holds | May use |
|---|---|---|
| `WerfCore` | all rules: paths, planner, runner, recovery, queue, undo, moves, ghost files, the user's data, lists, keys, the storage in memory | Foundation only |
| `WerfSystem` | the real file system, the state and data folders, the log, file events, Spotlight, disks and cloud drives | `WerfCore`, Darwin, AppKit |
| `Werf` | the app: `Model` holds the state and the actions, `Views` draws them | both, AppKit, SwiftUI |
| `WerfTest` | the same source as `Werf`, by a link, with the flag `WERF_TEST` | as `Werf` |
| `werf-drive` | drives an app through the accessibility interface, for the own tests | AppKit |
| `werfcore-test` | reads commands, prints lines | both, swift-argument-parser |

`WerfCore` knows the disk only through the protocols `FileSystem`, `StateStore` and `WerfClock` (`Storage.swift`).

## The app

- `AppModel` is the one owner of what the window shows. It lives on the main actor. Its parts are in files by subject: panes, places, changes, the one bar, moves, keyboard, drops, dialogs.
- Views follow the model by observation and call its methods. They hold no rules.
- `World` is what the app knows of the Mac: the clock, disks, clouds, Finder's lists, search, notifications. `MacWorld` asks macOS. `TestWorld` reads `test.json` and exists only in WerfTest.app.
- Lists, places, the sidebar, tabs and the bar are AppKit. The panels and the settings are SwiftUI.
- Slow work never runs on the main thread: reading folders, sizes, search, recovery and every file change. A question to a disk goes through `offMain`, and one that can come again and again through a `Lane`, so a disk that hangs holds one thread.
- `AskedFolders` says which folders macOS would ask the user about. Nothing in them is opened, read or watched before the user opens one. Both worlds follow it.
- `AppModel.run(_:)` is the one way for an action, from a menu, a key, a button or the one bar.

### From key to file

F5 → `AppModel.run(.copyAcross)` → `Planner.plan` → ghost files when needed → Enter → `OperationQueue` → message, log and list of moves. The app has no second way to change a file.

### The user's data

`UserData` reads and saves the files of `~/.config/werf`. Before each save it reads the file again. Entries merge by id, so a change by a sync program and a change by the user both stay. When both changed one entry, Werf keeps its own and saves the other file beside it.

### Only one Werf

Werf locks its state folder. A second one brings the first to the front and ends. Recovery of an earlier crash runs under this lock before the first folder is shown.

## The way of a file change

There is one way, for the user, for undo, for put back and later for Claude.

1. **Request.** What the user did: a drop, a paste, a rename.
2. **Plan.** `Planner.plan` makes numbered steps with their clashes. It changes nothing. Each step holds the fingerprint of its item: disk, file id, size and date.
3. **Accept.** `Planner.accept` takes the plan and the choices as something from outside. It checks everything again: paths, links, own folders, choices that are allowed.
4. **Queue.** `OperationQueue` has two lanes. Work that crosses disks waits in the long lane. Quick work passes it, unless the folders overlap.
5. **Run.** `Runner` takes one item at a time. It checks the fingerprint just before the change. It writes a line in the journal before and after.
6. **Undo.** Each finished item leaves what is needed to go back. `UndoPlanner` makes a normal plan of that, and it goes the same way.

## Why nothing is lost

- A copy gets a hidden name first, `.werf-<run>-<n>.partial`. It gets its real name when it is complete.
- No call replaces an existing item. A rename uses `RENAME_EXCL`. A disk that lacks it (exFAT) gets a check just before.
- A replaced item goes to the Trash. Without a Trash it gets a second name, and it goes when the new item is there.
- An original on another disk goes only after its copy is flushed to the disk, and only when it did not change.
- After a crash `Recovery` reads the journal and looks at the disk. It finishes an item or takes it back. It can be stopped and run again.

## Numbered calls

Every change on disk goes through `Runner.perform`, which counts it. Tests can stop or hold a run at such a number. Before that, a `Rehearsal` does the same run in memory to see whether the number exists.
