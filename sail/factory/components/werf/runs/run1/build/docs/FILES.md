# The files that Werf writes

The state folder has rights 0700 and its files 0600. It is left out of backups. Every line is one JSON object.

## `state/journal/<run>.jsonl`

One file per run. Each line is flushed before the next change on disk. The file goes when the run is settled; in a session it stays until the session ends.

| `type` | When | Fields |
|---|---|---|
| `plan` | first line | `version` (1), `action` (`run` or `undo`), `plan`, `time` |
| `start` | before an item changes | `n`, `final`, `temporary`, `old`, `replaces`, `targetVolume` |
| `copied` | the hidden copy is complete | `n`, `fingerprint` |
| `oldMoved` | the replaced item has left its place | `n`, `final` (where it is) |
| `end` | the item is done or failed | `n`, `result`, `move` |
| `settled` | recovery settled the item | `n`, `result`, `move` |
| `finished` | the run is over | `state` |

A last line that was cut off by a crash is ignored. A first line that was cut off means that nothing had started.

## `state/moves.jsonl`

The list of recent moves, one entry per line: `version` (1), `id` (`<run>-<n>`), `run`, `time`, `kind`, `itemKind`, `source`, `target`, `fingerprint`. It is written as a new file, flushed, and then renamed over the old one, under the lock `moves.lock`. Entries older than 30 days go at the next write.

## Other files in `state/`

`lock` is shared by runs and taken alone by recovery. The question of `trash empty` waits in `trash-question.json` until it is answered.

## `config/settings.json`

Read only in this run. The settings used are `ghostItems` (10) and `movesDays` (30).

```json
{"format":"werf.settings","version":1,"entries":[{"id":"ghostItems","changed":"2026-12-23T14:05:00Z","value":10}]}
```

A broken file or a value out of range gives the default. `data check` names broken files, conflict copies of a sync program and files from a later version.

## Hidden names next to the user's files

`.werf-<first 4 of the run>-<n>.partial` is a copy that is not complete. `.werf-<first 4 of the run>-<n>.old` is a replaced item on a disk without a Trash. Both are gone after a run or a recovery. One is kept only when it is the last copy of something, and then the result names it in `keptAs`.
