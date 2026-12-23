# Overview

| Target | Holds | May use |
|---|---|---|
| `WerfCore` | all rules: paths, planner, runner, recovery, queue, undo, moves, the storage in memory | Foundation only |
| `WerfSystem` | the real file system, the state folder, the clock | `WerfCore`, Darwin |
| `werfcore-test` | reads commands, prints lines | both, swift-argument-parser |

`WerfCore` knows the disk only through the protocols `FileSystem`, `StateStore` and `WerfClock` (`Storage.swift`).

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
