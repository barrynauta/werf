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
| `compare <left> <right>` | compares two folders by name, size and date. Prints one line per difference and the counts, and changes nothing |
| `data check` | reads `config/` and reports per file |
| `plugin ...` | the plugins in `state/plugins/`, see below |

## Plugins

| Command | Does |
|---|---|
| `plugin list` | prints each plugin with its state, level, kinds and fingerprints, or why it is broken |
| `plugin approve <id>` | says yes to the files as they are now. Only this program has it, not the app of a release |
| `plugin take-back <id>`, `plugin on <id>`, `plugin off <id>` | as in the tab Plugins. On again counts the faults from zero |
| `plugin check <id> <tool> <request.json> <answer.json>` | checks an answer against its form and the rules, and prints the plan. Starts nothing |
| `plugin call <id> <tool> <request.json> [--profile-out <file>]` | starts the plugin in its box, sends one call, prints the answer and the plan. `--profile-out` keeps a copy of the profile |
| `plugin profile <id> <request.json>` | prints the profile that a start would use. Starts nothing |

An open plugin gets the real home folder of the user as `HOME`, a contained one its data folder.

A tool is `werf.<kind>.<name>`, such as `werf.action.rename`. A request:

```json
{ "items": ["left/a.jpg"], "folder": "left", "otherFolder": "right", "input": "Trip {n}" }
```

`items` holds paths, or objects with `path`, `size`, `modified` and `kind`. A preview takes `item`, a source only `input`. Paths may be relative to the root or whole. The plugin gets whole paths.

| Line | Holds |
|---|---|
| `plugin` | `id`, `state` (`waiting`, `on`, `off`, `suspended`, `changed`, `broken`, `noSandbox`), `name`, `version`, `level`, `contents`, `writes`, `kinds`, `manifest`, `program`, `faults`, `approvedAt`. When it cannot start, `why` has the code, and `reason` says what is wrong with a broken one |
| `answer` | `plugin`, `tool` and the `answer` as the plugin gave it |
| `plan` | as for any plan, with `origin` `plugin` and the name of the plugin. `run` takes it |
| `refused` | `reason`: the code of the fault, or why nothing was started, such as `declined` for a plugin without a yes |

A fault and a refused answer end with 1. `cannot` is an answer and ends with 0.

## Request

```json
{ "origin": "user", "action": "drop", "items": ["left/a.txt"], "to": "right",
  "key": "none", "from": "werf", "cut": false, "targetShown": true }
```

| Field | Values |
|---|---|
| `origin` | `user`, or a Claude origin of ARCHITECTURE 5.8 |
| `action` | `copy`, `move`, `drop`, `paste`, `rename`, `duplicate`, `makeFolder`, `makeFile`, `trash`, `deleteNow`, `sync`, `zip`, `extract` |
| `items` | the items. For `extract`: names in the zip, or `null` for all of it in a new folder |
| `from`, `to`, `extras` | for `sync`: the folder that gives, the one that receives, and whether extra items go to the Trash. Extras are off when it is left out |
| `zip` | for `extract`: the zip |
| `to` | the target folder |
| `name` | the new name, for `rename`; optional for a new item |
| `key` | `none`, `option` (copy) or `command` (move) |
| `from` (of a drop) | `werf`, `finder` or `other` |
| `cut` | for `paste` |
| `targetShown` | whether the target is open in a pane |
| `confirm` | must be `true` for `deleteNow` |

## Choices

`{"1":"skip","2":"keepBoth"}` by step number, or `{"all":"replace"}`. The values are `replace`, `skip`, `keepBoth` and `merge`. A plan offers only what is allowed. A plan that unpacks names in `warnings` each item that it will refuse, with the code `zipUnsafe` and its `name`. In the result the item has `refused`, a list of `name` and `reason`. In the plan of a `sync`, each step names in `why` what its item is: `new`, `changed`, `newerThere` or `extra`. Folders that could not be read are in `sync.unread`. Without `extras` the extra items are no steps: they are in `sync.staying`, and nothing happens to them. `all` holds where it is offered; inside a merge, a pair of folders for which it is not offered is merged.

## Lines of output

| `type` | Holds |
|---|---|
| `plan` | `id`, `origin`, `showGhosts`, `steps`, `warnings`, and `confirm` when the plan deletes for good |
| `state` with `state` of the run | `queued`, `running`, `paused`, `stopping`, `interrupted`, with a `reason` |
| `state` with `n` | the state of one item |
| `difference` | of `compare`: `name`, `what` (`onlyLeft`, `onlyRight`, `differs` or `unread`) and `newer` (`left`, `right` or `same`) |
| `counts` | of `compare`: the number of each, and how many hidden items were left out |
| `progress` | `done`, `of`, `bytes`, `seconds` |
| `call` | (phase 4 adds the calls `zipWrite` and `extract`) with `--trace`: `n`, `call`, `path`, and `from`, `to`, `bytes` where they apply |
| `held` | a run stands still at `at` |
| `result` | the last line of a run: `state`, `items`, `bytes`, `seconds` |
| `refused` | `reason`, and `detail`, `item`, `do`, `run`, `bytes` where they apply. `bytes` is what is needed when the disk is too small |
| `error` | in a session: a line that was not understood |
| `move`, `cleared`, `trashItem`, `trashDisk`, `trashTotal`, `question` | the lists |

`seconds` is working time. Sleep, pauses and holds are left out. A `path` in a `call` line is where the item is after the call. For `delete` and `trash` it is the item that goes.

An item has `n`, `source`, `target`, `state`, `reason`, `notKept`, `trashedTo` and `keptAs`. Where it helps it also has `detail` (the exact cause), `left` (what stayed) and `found` (what recovery did).

## Points

A point is `<n>`, right after call n, or `<n>+<bytes>`, inside copy, `zipWrite` or `extract` n. `0` is before the first call. At `--stop-after` the program ends itself with KILL. A point that does not exist is wrong use, and nothing runs.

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
{"do":"pluginCall","plugin":"<id>","tool":"werf.action.go","request":{}}
{"do":"quit"}
```

- `run`, `undo` and `putBack` take `trace`, `stopAfter` and `pauseAt`.
- `undo` needs `confirm` when it deletes copies on a disk without a Trash.
- `pause`, `resume`, `cancel` and `continue` take `run` with an id. Without it they mean the run that works now.
- `putBack` prints its plan and runs it.
- `pluginCall` is `plugin call` for more calls in one process, so the faults count and an open plugin can stay between them.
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
