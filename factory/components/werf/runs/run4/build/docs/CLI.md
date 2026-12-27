# werfcore-test

`werfcore-test --root <folder> [options] <command>`

All paths are relative to `--root`. A path outside it is refused, also when a link leads there. `config/` in the root is the data folder and `state/` the state folder. The Trash of each disk is `.werf-test-trash` at its top. The real Trash is never used. A disk image counts as a disk when it is mounted inside the root.

## Options

They may stand before or after the command.

| Option | Does |
|---|---|
| `--json` | JSON lines in place of text |
| `--now <time>` | sets the clock, for example `2026-12-23T14:05:00Z` |
| `--no-trash <disk>` | this disk has no Trash |
| `--no-safe-rename <disk>` | this disk cannot rename without replacing |
| `--cannot-keep <tags, rights or links> <disk>` | this disk cannot keep these; may be given more than once |

`<disk>` is the mount point inside the root. `/` means the start disk.

## Commands

| Command | Does |
|---|---|
| `plan <request.json>` | prints the plan, changes nothing |
| `run <plan.json> [--choices <file>] [--trace] [--stop-after <point>]` | runs a plan |
| `recover [--trace] [--stop-after <point>]` | settles what a crash left. Refused while another run works |
| `session` | reads commands from stdin, see below |
| `moves list` | the moves of the last days, the newest first |
| `moves put-back <id>` | prints a plan that puts the item back. The id of a whole run works too |
| `moves clear` | empties the list; the files stay |
| `trash list` | the items and sizes per disk |
| `trash empty` | asks: prints the number and size, deletes nothing, ends with 1 |
| `trash empty --confirm` | deletes the items of the last question, or all when there was none |
| `data check` | reads `config/` and reports per file |

## Request

```json
{ "origin": "user", "action": "drop", "items": ["left/a.txt"], "to": "right",
  "key": "none", "from": "werf", "cut": false, "targetShown": true }
```

| Field | Values |
|---|---|
| `origin` | `user`, or a Claude origin of ARCHITECTURE 5.8 |
| `action` | `copy`, `move`, `drop`, `paste`, `rename`, `duplicate`, `makeFolder`, `makeFile`, `trash`, `deleteNow` |
| `items` | the items |
| `to` | the target folder |
| `name` | the new name, for `rename`; optional for a new item |
| `key` | `none`, `option` (copy) or `command` (move) |
| `from` | `werf`, `finder` or `other` |
| `cut` | for `paste` |
| `targetShown` | whether the target is open in a pane |
| `confirm` | must be `true` for `deleteNow` |

## Choices

`{"1":"skip","2":"keepBoth"}` by step number, or `{"all":"replace"}`. The values are `replace`, `skip`, `keepBoth` and `merge`. A plan offers only what is allowed. `all` holds where it is offered; inside a merge, a pair of folders for which it is not offered is merged.

## Lines of output

| `type` | Holds |
|---|---|
| `plan` | `id`, `origin`, `showGhosts`, `steps`, `warnings`, and `confirm` when the plan deletes for good |
| `state` with `state` of the run | `queued`, `running`, `paused`, `stopping`, `interrupted`, with a `reason` |
| `state` with `n` | the state of one item |
| `progress` | `done`, `of`, `bytes`, `seconds` |
| `call` | with `--trace`: `n`, `call`, `path`, and `from`, `to`, `bytes` where they apply |
| `held` | a run stands still at `at` |
| `result` | the last line of a run: `state`, `items`, `bytes`, `seconds` |
| `refused` | `reason`, and `detail`, `item`, `do`, `run` where they apply |
| `error` | in a session: a line that was not understood |
| `move`, `cleared`, `trashItem`, `trashDisk`, `trashTotal`, `question` | the lists |

`seconds` is working time. Sleep, pauses and holds are left out. A `path` in a `call` line is where the item is after the call. For `delete` and `trash` it is the item that goes.

An item has `n`, `source`, `target`, `state`, `reason`, `notKept`, `trashedTo` and `keptAs`. Where it helps it also has `detail` (the exact cause), `left` (what stayed) and `found` (what recovery did).

## Points

A point is `<n>`, right after call n, or `<n>+<bytes>`, inside copy n. `0` is before the first call. At `--stop-after` the program ends itself with KILL. A point that does not exist is wrong use, and nothing runs.

## Session

One JSON object per line:

```json
{"do":"plan","request":{}}
{"do":"run","plan":{},"choices":{},"trace":true,"stopAfter":"3","pauseAt":"3+1000"}
{"do":"undo","confirm":true}
{"do":"pause"}
{"do":"resume"}
{"do":"cancel"}
{"do":"continue"}
{"do":"putBack","id":"<id>"}
{"do":"quit"}
```

- `run`, `undo` and `putBack` take `trace`, `stopAfter` and `pauseAt`.
- `undo` needs `confirm` when it deletes copies on a disk without a Trash.
- `pause`, `resume`, `cancel` and `continue` take `run` with an id. Without it they mean the run that works now.
- `putBack` prints its plan and runs it.
- `undo` and `putBack` wait for work that is busy.
- After `quit` no new run starts. What runs is finished first. To end at once, send `cancel` before `quit`.
- Every pause gives a `state` line with `paused`. It comes before the next command is read.
- At the end of the input a held or paused run goes on.

## Exit codes

| Code | When |
|---|---|
| 0 | done, also when items were skipped |
| 1 | refused, cancelled, or an item failed; `data check` found a broken file |
| 2 | wrong use, or a session with a line that was not understood |
| 137 | stopped by `--stop-after` |
