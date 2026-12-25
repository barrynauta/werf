# What run 2c changed in the parts of run 1

| Change | Files | Needed by |
|---|---|---|
| A run goes on, or waits for room, when the journal takes no line. Before, it ended without a result | Runner, OperationQueue, StateFolder | O6: US-7, US-9 |
| `OperationQueue.run` has `isAside`; `TrashKeeper` makes a plan and runs it in a given queue. The tool's `trash empty` works as before | OperationQueue, TrashKeeper | O7: US-8, US-11 |

Commands, options, output and exit codes of `werfcore-test` are as they were.

# What run 2b changed in the parts of run 1

| Change | Files | Needed by |
|---|---|---|
| `recover` does not end with 2 for a damaged or newer journal. It keeps the file as `<run>.jsonl.broken-<date>`, says so on stderr and recovers the others | Recovery, Storage, StateFolder, MemoryFileSystem, Main | O2: NAT-16, OWT-A10 |
| One whole first line in another form counts as a newer version. Before, the journal was removed. A line that was cut off still is | Storage | O2 |
| A run whose recovery fails gives a result with the reason, in place of exit code 1 | Recovery, RunControl | O2 |
| A new rule, `AskedFolders`, and the disks from the mount table of macOS. The tool uses neither | AskedFolders, MacPlaces | O1 |

RecoveryTests, "a journal with a line that was cut off, or that is not Werf's", expects the new behaviour.

# What run 2 changed in the parts of run 1

Run 1 froze `werfcore-test` (commands, options, output, exit codes) and the behaviour of `WerfCore`. Commands, options and exit codes are as they were. Every change in a frozen part is here, with the story that needs it.

## Behaviour that is different

| Change | Files | Needed by |
|---|---|---|
| Folders that a merge removed come back at an undo with their dates, tags and rights | Model, Storage, Runner, OperationQueue, RealFileSystem, MemoryFileSystem | US-9/AC21, D22 |
| `notKept` never names `rights` | Runner | D22 |

## Additions that change nothing for `werfcore-test`

| Addition | Files | Needed by |
|---|---|---|
| Error codes `downloadFailed` and `nothingReceived`, detail `protected` | Model | US-6/AC21, US-10/AC7, US-3/AC16 |
| An online only file is downloaded before a copy to another disk, with the event `downloading` | Storage, Runner, RealFileSystem | US-6/AC21, US-10/AC8 |
| A journal of the kind `receive`, and its recovery | Model, Storage, OperationQueue, Recovery | US-10/AC5 to AC7, AC11 |
| `Request.app` and `Plan.app`: the name of the other application | Model, Storage | US-10/AC7 |
| `Request.isSuggestion`: a name that Werf makes up may be changed to a free one | Model, Planner | US-13/AC1, AC2 |
| Folders of Werf itself are a setting, as the app has them outside its root | Storage, Planner | US-6, ARCHITECTURE 6.10 |
| `Planner.changedSteps`: which items changed while ghost files are open | Planner | US-6/AC16 |
| The queue: `nextUndo`, `undoRun`, `startUndo`, `uses`, `use`, `cancelAll`, `reopen` | OperationQueue | US-8/AC6 to AC13, US-9/AC12, US-5/AC19 |
| `forgetUndo`: the app takes "Delete Now" out of the undo list | OperationQueue | US-9/AC4, US-11 |
| Progress is told at most 10 times a second | Runner | US-8/AC1, AC2 |
| A run result holds its action and its plan | Model | US-9, texts of step 4 |
| Names from outside are made safe: `ItemName.fromOutside`, `visible` | ItemPath | US-10/AC11 |
| The real Trash of macOS, next to the test Trash | RealFileSystem, TrashKeeper | US-11, FD4 |
| Emptying the Trash leaves `.DS_Store` out of the count, and tells what else is there | TrashKeeper | US-11/AC6, AC8 |
| The limits of a disk can change while the app runs | RealFileSystem | ARCHITECTURE 5.9, `disks` |
| The Trash of the storage in memory has the name `.trash-in-memory` | MemoryFileSystem | ARCHITECTURE 5.9: Werf.app may not hold a name of the test build |

New files in `WerfCore` and `WerfSystem` are listed in docs/ARCHITECTURE.md by subject. They touch nothing of run 1.

## Tests of run 1 that changed

| Test | Why |
|---|---|
| RunTests, "what a disk cannot keep" | expects no `rights` any more (D22) |
| PlannerTests, RunTests, RecoveryTests, FileSystemContract | the new name of the Trash in memory |
| `smoke.sh` | the same steps, and after them the app |
| `stack.sh` | places and signs three things in place of one |
