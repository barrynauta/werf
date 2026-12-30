# Deviations and gaps

## Not built, though the specs name it

| What | Why |
|---|---|
| The real Trash of macOS | FD4 forbids it in run 1. The app needs its own version of `trash`. |
| Events of the file system, batches in `list`, versions of a file (`save`, `changes`), the log folder, zip steps | They belong to parts that build.yaml leaves out. |
| `setTags` as an operation of its own | Tags go along with a copy. No criterion of this run sets a tag. |
| A mark for a target that is hidden or in the Library (6.10) | The specs put it in the ghost files, which come with the app. The plan has no warning for it yet. |

## Choices where the specs were silent

These are spec gaps. Each needs a yes or a correction before run 2.

1. **Refused.** A refusal prints `{"type":"refused","reason":...}` on stdout and a message on stderr, with exit code 1. The specs give the code, not the line.
2. **Outside the root** is `noAccess` with detail `outsideRoot`. There is no error code for it.
3. **`detail`.** Many causes share one code of 4.10. An extra field `detail` names the exact one, for example `alreadyThere`, `intoItself`, `driveGone`.
4. **A disk that is pulled out** gives `failed`, `gone`, `driveGone`. The code `driveUnavailable` is only for a place that is not there in 4.10. `recover` does use it for an item that waits for its disk.
5. **A skip that the user chose**, and a source folder that stays after a merge, have state `skipped` with reason `nameClash`.
6. **Below a merge**, pairs of folders are merged too when `all` is a choice that is not offered for them. Files still need a choice.
7. **`undo` that cannot start** is `undoImpossible`. A run after `quit` is `cancelled` with detail `quitting`.
8. **`trash empty` without `--confirm`** asks, and ends with 1. The next `--confirm` deletes only what was asked about.
9. **`moves put-back`** also takes the id of a run. In a session `putBack` prints its plan and runs it at once.
10. **`pause`, `resume`, `cancel` and `continue`** without a run id mean the run that works now. Commands wait for a hold that is on its way.
11. **`path` in a `call` line** is where the item is after the call. For `delete` and `trash` it is the item that goes.
12. **The undo of a merge** makes the removed folders again, without their old dates and tags.
13. **An undo is in the list of recent moves** as a move of its own.
14. **The first journal line, the list of moves and the removal of the journal** are numbered calls too. In a session the journals go at the end, without a number.
15. **exFAT and FAT.** macOS keeps tags there in a hidden file `._name`. It is not shown as an item while `name` is there, because macOS moves and deletes it along. The specs do not mention it.
16. **Rights on exFAT.** That disk has none, so `notKept` names `rights` for every item whose rights are not those of the disk.
17. **A stop is checked before the run.** The same run is done in memory first, to know whether the number exists. This is only for `--stop-after` and `pauseAt`.
18. **An empty file on exFAT** has no lasting id. It is known by name, size and date (FD6). Two empty files made in the same 10 ms could be taken for each other.
