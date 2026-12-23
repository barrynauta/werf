# Traceability

All 111 criteria in scope of run 1, and all 15 decisions. Code is in `Sources/`, tests in `Tests/`. "Of the app" means that this part of the criterion needs the window of run 2.

## Criteria

| Criterion | Code | Own tests | Note |
|---|---|---|---|
| US-1/AC2 | Planner.swift | PlannerTests: drop and paste rules (US-6/AC1); hidden pane, ghost files for F6 and not for a drop | The place is a folder path. The button is of the app. |
| US-1/AC3 | Planner.swift | PlannerTests: drop and paste rules | As above, for a favorite. |
| US-1/AC4 | Planner.swift | PlannerTests: drop and paste rules | A drop on another disk copies. |
| US-1/AC5 | Planner.swift | PlannerTests: a clash with its choices and facts | `showGhosts` is true. The tab is of the app. |
| US-1/AC6 | Planner.swift | PlannerTests: ghost files from 11 items on, a setting | `showGhosts` is true. The tab is of the app. |
| US-1/AC7 | OperationQueue.swift | QueueTests, ToolTests: a session: undo |  |
| US-1/AC11 | Planner.swift | PlannerTests: refusals that no choice can change | `refusedSource`, `alreadyThere` |
| US-1/AC13 | Planner.swift | PlannerTests: refusals that no choice can change | `refusedSource`, `intoItself` |
| US-6/AC1 | Planner.swift, Runner.swift | PlannerTests: small copies and moves run without ghost files; RunTests: copy and move |  |
| US-6/AC2 | Planner.swift, Runner.swift | the same two |  |
| US-6/AC3 | Planner.swift | PlannerTests: drop and paste rules |  |
| US-6/AC4 | Planner.swift | PlannerTests: drop and paste rules |  |
| US-6/AC5 | Planner.swift | PlannerTests: ghost files from 11 items on, a setting |  |
| US-6/AC6 | Runner.swift | RunTests: copy and move; ToolTests: exit codes |  |
| US-6/AC7 | Planner.swift | PlannerTests (a plan changes nothing) | Esc is of the app: the plan is not run. |
| US-6/AC8 | Planner.swift | PlannerTests: every clash needs a choice that is offered |  |
| US-6/AC9 | Runner.swift | RunTests: replace, keep both, a folder as one item in the Trash; ToolTests: exit codes |  |
| US-6/AC10 | Runner.swift | RunTests: replace, keep both |  |
| US-6/AC11 | Planner.swift | PlannerTests: every clash needs a choice that is offered |  |
| US-6/AC12 | Runner.swift | RunTests: merge |  |
| US-6/AC13 | Planner.swift | PlannerTests: without a Trash a file can be replaced after a warning, a folder cannot | warning `noTrash` |
| US-6/AC14 | Planner.swift | PlannerTests: hidden pane | `targetShown` false |
| US-6/AC15 | Runner.swift | RunTests: a merge by move leaves exactly what was skipped; FileSystemContract: merge |  |
| US-6/AC16 | Runner.swift | RunTests: what changed after the plan is skipped and listed | The mark before Enter is of the app; it plans again. |
| US-6/AC17 | Planner.swift | PlannerTests: another capital is the same name; FileSystemContract: capitals |  |
| US-6/AC19 | Planner.swift | PlannerTests: a clash with its choices and facts | `facts` in the clash |
| US-6/AC20 | Planner.swift | PlannerTests: refusals that no choice can change |  |
| US-6/AC23 | Planner.swift | PlannerTests: drop and paste rules | The light on the folder is of the app. |
| US-6/AC24 | Planner.swift | PlannerTests: drop and paste rules | `key` option |
| US-6/AC25 | Planner.swift | PlannerTests: drop and paste rules | `key` command |
| US-6/AC27 | Runner.swift | RunTests: a folder as one item in the Trash |  |
| US-6/AC28 | Planner.swift | PlannerTests: without a Trash |  |
| US-6/AC29 | Planner.swift | PlannerTests: an item inside the one that it would replace |  |
| US-7/AC1 | Runner.swift | ToolTests: a copy of 100 MB that is killed after 50 MB |  |
| US-7/AC2 | Recovery.swift | ToolTests: 100 MB; RecoveryTests: recovery names what was not finished |  |
| US-7/AC3 | Runner.swift, Recovery.swift | FileSystemContract: a stop between any two calls and halfway through a file (copy, move, replace, merge, undo; memory, APFS, exFAT, without safe rename); ToolTests: a real KILL at every call; RecoveryTests: a stop at every step | The real KILL covers a move with a replace. For the other changes the stop is made inside the test process, after which nothing is cleaned up either. |
| US-7/AC4 | Runner.swift | QueueTests: a cancel halfway, and its undo; after a cancel nothing new is started |  |
| US-7/AC5 | Runner.swift | QueueTests: the disk gets full; FileSystemContract: a disk that gets full at 50% |  |
| US-7/AC6 | Runner.swift | RunTests: no access; FileSystemContract: a folder in which the user may not write |  |
| US-7/AC7 | Runner.swift | RunTests: a name that another program took in the meantime |  |
| US-7/AC8 | Runner.swift | RunTests and FileSystemContract: a file saved while its folder moves |  |
| US-7/AC9 | Runner.swift | RunTests: a merge by move leaves exactly what was skipped |  |
| US-7/AC10 | Recovery.swift | RecoveryTests: another program took the name while the old item was away |  |
| US-7/AC11 | Planner.swift, ItemPath.swift | ToolTests: exit codes, plans that were changed by hand |  |
| US-7/AC12 | Runner.swift | RunTests: links are moved as links |  |
| US-7/AC13 | Runner.swift | ToolTests: 2,000 files in one move |  |
| US-7/AC14 | Runner.swift, StateFolder.swift (SystemClock) | QueueTests: working time leaves out sleep | A real sleep is for a person. |
| US-7/AC15 | all | coverage and `Tests/tools/mutate.py`, see QUALITY.md | 98.3 % and 81 % (sample) |
| US-7/AC16 | Runner.swift | RunTests: what changed after the plan is skipped and listed |  |
| US-7/AC17 | Planner.swift | ToolTests: plans that were changed by hand; PlannerTests: a plan comes from outside |  |
| US-7/AC18 | RealFileSystem.swift | FileSystemContract: what a copy keeps |  |
| US-7/AC19 | Runner.swift | RunTests: what a disk cannot keep; FileSystemContract |  |
| US-7/AC20 | Recovery.swift | ToolTests: a stop, a disk that is away at recover, and that comes back |  |
| US-7/AC21 | Recovery.swift | RecoveryTests: a recovery that is stopped at every step; ToolTests: KILL |  |
| US-7/AC22 | Runner.swift, RealFileSystem.swift | RunTests: what a disk cannot keep; FileSystemContract: a disk that cannot keep something |  |
| US-8/AC2 | Runner.swift | QueueTests: pause halfway; progress is told while a file is copied; ToolTests: every pause is told | The view is of the app. |
| US-8/AC3 | RunControl.swift | QueueTests: a pause works inside a file |  |
| US-8/AC7 | OperationQueue.swift | QueueTests: finish and then quit |  |
| US-8/AC8 | OperationQueue.swift | QueueTests: a cancel halfway | `cancel`, then `quit` |
| US-8/AC10 | Recovery.swift | RecoveryTests: recovery names what was not finished |  |
| US-8/AC11 | OperationQueue.swift | QueueTests: quick work passes a long copy; a folder and what is inside it overlap |  |
| US-8/AC13 | OperationQueue.swift | QueueTests: finish and then quit takes no new work | `cancelled`, `quitting` |
| US-8/AC14 | Runner.swift | ToolTests: a disk that is pulled out; QueueTests: the same in memory | `gone`, `driveGone` |
| US-8/AC15 | Runner.swift | QueueTests: pause halfway, then go on |  |
| US-8/AC16 | Runner.swift | QueueTests: a cancel halfway |  |
| US-9/AC1 | OperationQueue.swift (UndoPlanner) | UndoTests: 200 files, of which one changed |  |
| US-9/AC2 | OperationQueue.swift | UndoTests: copies go to the Trash |  |
| US-9/AC3 | OperationQueue.swift, Runner.swift | UndoTests: a replace comes back; ToolTests: a session, on two disks |  |
| US-9/AC4 | OperationQueue.swift | UndoTests: the last action first |  |
| US-9/AC5 | OperationQueue.swift | UndoTests: nothing changes when the only item cannot go back |  |
| US-9/AC6 | OperationQueue.swift | QueueTests: undo without a run before it | Undo is in memory only (FD2). |
| US-9/AC7 | Storage.swift (MovesBook) | MovesTests: the list, its age and emptying it |  |
| US-9/AC8 | Storage.swift (MovesBook) | MovesTests | The entry has the new place. Showing it is of the app. |
| US-9/AC9 | Planner.swift | MovesTests: put back shows first, then does it |  |
| US-9/AC10 | Planner.swift | MovesTests: what cannot go back stays, with the reason |  |
| US-9/AC11 | Storage.swift (MovesBook) | MovesTests: the list, its age; ToolTests: recent moves with a set clock |  |
| US-9/AC12 | Runner.swift | UndoTests: without a Trash an undo deletes only what Werf copied |  |
| US-9/AC13 | Recovery.swift, Storage.swift (MovesBook) | RecoveryTests: recovery lists what was finished |  |
| US-9/AC14 | Storage.swift (MovesBook) | MovesTests: emptying it |  |
| US-9/AC16 | OperationQueue.swift | QueueTests: a cancel halfway, and its undo |  |
| US-9/AC17 | Planner.swift | MovesTests: put back; ToolTests: recent moves |  |
| US-9/AC18 | Planner.swift | MovesTests: what cannot go back stays |  |
| US-9/AC19 | Planner.swift | MovesTests: what cannot go back stays |  |
| US-9/AC20 | OperationQueue.swift | UndoTests: 200 files, of which one changed |  |
| US-10/AC3 | Planner.swift | RunTests: copy and move; PlannerTests: drop rules | `from` finder |
| US-10/AC4 | Planner.swift | PlannerTests: drop rules | `from` other |
| US-10/AC10 | Planner.swift | PlannerTests: a clash with its choices |  |
| US-10/AC12 | RealFileSystem.swift | ToolTests: the mark of a download stays | Files that a browser offers come with the app. Here every copy keeps the mark. |
| US-10/AC14 | Planner.swift | PlannerTests: paste copies |  |
| US-11/AC1 | Runner.swift | RunTests: Trash and delete now |  |
| US-11/AC2 | Planner.swift | PlannerTests: delete | `declined` without `confirm` |
| US-11/AC3 | Planner.swift | PlannerTests: delete |  |
| US-11/AC4 | Planner.swift | PlannerTests: delete | `noTrash`, and the warning. The menu is of the app. |
| US-11/AC5 | TrashKeeper.swift | RunTests: the Trash of all disks |  |
| US-11/AC6 | Main.swift | ToolTests: the question before the Trash is emptied |  |
| US-11/AC7 | Main.swift | ToolTests: the question before the Trash is emptied |  |
| US-11/AC8 | TrashKeeper.swift | RunTests: emptied as it was counted; ToolTests: the question |  |
| US-11/AC9 | OperationQueue.swift | RunTests: the Trash of all disks |  |
| US-11/AC10 | Runner.swift | RunTests: no access |  |
| US-11/AC11 | Runner.swift | RunTests: Trash and delete now |  |
| US-11/AC12 | Runner.swift | RunTests: Trash and delete now; FileSystemContract: delete |  |
| US-11/AC13 | TrashKeeper.swift | RunTests: the Trash of all disks | `trash list`. The pane is of the app. |
| US-11/AC14 | Planner.swift | ToolTests: a file goes out of the Trash |  |
| US-13/AC1 | Runner.swift | RunTests: make, rename, duplicate, and undo each | Typing the name is of the app. |
| US-13/AC2 | Planner.swift | PlannerTests: names that Werf makes up; RunTests |  |
| US-13/AC7 | Planner.swift | PlannerTests: rename |  |
| US-13/AC8 | Runner.swift | RunTests: make, rename, duplicate |  |
| US-13/AC10 | Runner.swift | RunTests: no access |  |
| US-13/AC12 | Planner.swift | PlannerTests: only a cut in Werf moves |  |
| US-13/AC14 | ItemPath.swift | PlannerTests: rename | `nameInvalid` |
| US-13/AC18 | Planner.swift | PlannerTests: paste copies |  |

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
| Q1 | QUALITY.md | measured: 11 ms and at most 131 ms |

## Left out by build.yaml

These need the app, a macOS service or a person, and come in run 2.

- US-1: AC1, AC8, AC9, AC10, AC12
- US-6: AC18, AC21, AC22, AC26
- US-8: AC1, AC4, AC5, AC6, AC9, AC12, AC17, AC18, AC19
- US-9: AC15
- US-10: AC1, AC2, AC5, AC6, AC7, AC8, AC9, AC11, AC13, AC15
- US-13: AC3, AC4, AC5, AC6, AC9, AC11, AC13, AC15, AC16, AC17, AC19, AC20
