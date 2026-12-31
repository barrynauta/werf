# The files that Werf writes

The state folder has rights 0700 and its files 0600. It is left out of backups. Every line is one JSON object.

## `state/journal/<run>.jsonl`

One file per run. Each line is flushed before the next change on disk. The file goes when the run is settled; in a session it stays until the session ends.

| `type` | When | Fields |
|---|---|---|
| `plan` | first line | `version` (1), `action` (`run`, `undo` or `receive`), `plan`, `time`, and `incoming` for `receive` |
| `start` | before an item changes | `n`, `final`, `temporary`, `old`, `replaces`, `targetVolume` |
| `copied` | the hidden copy is complete | `n`, `fingerprint` |
| `oldMoved` | the replaced item has left its place | `n`, `final` (where it is) |
| `end` | the item is done or failed | `n`, `result`, `move` |
| `settled` | recovery settled the item | `n`, `result`, `move` |
| `finished` | the run is over | `state` |

A last line that was cut off by a crash is ignored. A first line that was cut off means that nothing had started.

A journal that cannot be understood is kept whole beside the others as `<run>.jsonl.broken-<date>`. Werf does not read it again.

The kinds of step in a plan are those of `StepKind`. Run 5 added `zip` and `extract`. A plan of "Make the Same" also says from which folder to which, so that a recovery or an undo needs nothing else.

## `state/moves.jsonl`

The list of recent moves, one entry per line: `version` (1), `id` (`<run>-<n>`), `run`, `time`, `kind`, `itemKind`, `source`, `target`, `fingerprint`. It is written as a new file, flushed, and then renamed over the old one, under the lock `moves.lock`. Entries older than 30 days go at the next write.

## Other files in `state/`

`lock` is shared by runs and taken alone by recovery. The question of `trash empty` waits in `trash-question.json` until it is answered.

`finder.json` holds the last favorites that Finder gave, with the date. Werf shows them when it cannot read Finder's list.

`log/werf.log`, and `werf.1.log` to `werf.4.log`: one line per event with `time`, `kind`, `result`, `count`, `code` and `ms`. No names, no paths, no contents. Each file is at most 1 MB.

In the app the state folder is `~/Library/Application Support/Werf`. In WerfTest.app it is `state/` in the test folder.

Files that hold one value have a `version`. One without it counts as version 1. One of a later version is not read and not written over.

### For the Claude sessions and the tabs

| File in `state/` | Holds |
|---|---|
| `access.json` | what the user last chose with a real press: the guarded settings and the folders that are always allowed. A data file that gives more than this does not count |
| `opened.json` | folders in your home folder that macOS let Werf in to, so that they open by themselves at the next start |
| `sessions.json` | sessions that ended in the last 24 hours, and which conversation is the start of which |
| `versions/changes.jsonl` | one line per change of a session: `version` (1), the item, `kind`, how sure it is, when, and in `copy` the earlier version. In lines from before the fix round of 26 December 2026 the earlier version is in `version`; they are read too. A line of a later version is set aside in `unread-<id>.jsonl` with the lines that are broken |
| `versions/<id>/` | the copy from before a change. For a folder `.werf-inventory` lists what was in it: `version` (1) and `items`. The names are those of the user, so the folder is for the user only, as all of `state/` |
| `link.sock` | the socket for WerfLink, 0600. It is there while Werf runs |

`plugin/` and `zsh/` are in the app itself: the plugin for Claude Code (`Contents/Resources/claude`) and the small start file for zsh.

### For plugins

| In `state/` | Holds |
|---|---|
| `plugins/<id>/` | a plugin: `plugin.json` and its program. The user puts it there. Werf only reads it |
| `plugins.json` | one entry per plugin with a yes: `state` (`on`, `off`, `suspended`), `manifest`, `program`, `runtime` and `runtimeVersion` (what the yes is for), `level`, `contents`, `approvedAt`, `faults`, `suspendedBy`. The same form as the files of the data folder |
| `access.json`, field `plugins` | what Werf itself recorded of each yes. An entry of `plugins.json` that differs from it counts for nothing |
| `plugin-data/<id>/` | the plugin's own files. Goes at the next start after its plugin is gone |
| `plugin-fresh/<call>/` | new files that wait for the user's Enter. Goes after the plan, and all at a start |
| `plugin-profiles/` | the sandbox profile of each process that runs, and `<call>.pid` with its number and start time. Empty when no plugin runs |

In the log a call has the kind `plugin`, with `plugin` (the id) and `pluginKind`. A yes is `pluginApproved`, a yes taken back `pluginTakenBack`.

## The data folder

`~/.config/werf`, or `config/` in a test. Rights 0700, files 0600. Each file has the same form. Times are UTC.

```json
{"format":"werf.settings","version":1,"entries":[{"id":"ghostItems","changed":"2026-12-23T14:05:00Z","value":10}]}
```

| File | An entry is | Its fields |
|---|---|---|
| `settings.json` | one setting | `value`. Ids: `ghostItems`, `movesDays`, `recentCount`, `notify`, `folderSizes`, `columns`, for previews and the look `previewLimitMB`, `previewWaitSeconds`, `previewFolderMB`, `iconSize`, `rowHeight`, `theme`, `ownPicture`, for run 5 `compareButton`, `changeMarks`, `zipInWerf`, for run 6 `pluginsOn`, `pluginMemoryMB`, `pluginDataMB` and `secretFiles` (a list of more names that no plugin reads), for the fifth tab `terminalApp`, `terminalLines`, `terminalAccess`, `claudeOn`, `keepCopy`, `changeDays`, `changeSpaceGB`, `changeSizeMB`, `remoteInput`, and `key:<command>` with a text such as `cmd+shift+n`, empty for no key. An action of a plugin has `key:plugin:<id>.<name>`. In `columns` a column of a plugin is `plugin:<id>.<name>` |
| `places.json` | a button in the row, in order | `name`, `folder` |
| `favorites.json` | a favorite of the user's own | `name`, `folder`, `after`: the folder of the line before it, or `top` |
| `folders.json` | a folder, the last visited one at the end, at most 5,000 | `columns`, `sort`, `ascending`, `view`, `group`, `lastVisit`, and `visited` for older versions. `seen` is there instead of `lastVisit` for a folder that Werf opened itself. `own` lists what Werf changed since that time, each with `name` and `date`, so that it is not marked as news |
| `stack.json` | an item on the boat | `path`, `addedBy` (`user` or `claude`) |
| `workspaces.json` | a workspace | `name`, `left`, `right`, and `items`, each with `id`, `path` or `url`, and `note`. A terminal or Claude session has `tab`, `folder`, `half`, `stays`, `conversation` and `name` in place of the path |
| `permissions.json` | a folder that is always allowed | `kind` (`alwaysFolder`), `folder` |
| `window.json` | a tab, or the entry `window` | tab: `pane`, `order`, `folder`, `front`, `columnsFrom`, `selected`. window: `leftShare`, `sidebarWidth`, `sidebar`, `places`, `secondPane`, `hiddenFiles`, `active`, `hiddenSections`, `showsTags`, `folded`, `unfolded`, `preview`, `previewWidth`, `width`, `height`. A tab of the lower area also has `kind`, `half`, `conversation`, `stays`; the entry `lower` has `shown`, `height`, `halves` |

`pictures/sidebar.jpg` in this folder is the user's own picture behind the sidebar, made small. The original is not needed any more.

Fields and entries that Werf does not know are kept and written back. A file of a later version is read and never changed. A broken file is kept as `<file>.broken-<time>`. When two sides changed one entry, the other file is kept as `<file>.conflict-<time>`. While that copy cannot be written, Werf does not write the file either.

The tool only reads this folder. A broken file or a value out of range gives the default. `data check` names broken files, conflict copies of a sync program and files from a later version.

## Hidden names next to the user's files

`.werf-<first 4 of the run>-<n>.partial` is a copy that is not complete. `.werf-<first 4 of the run>-<n>.old` is a replaced item on a disk without a Trash. `.werf-<first 4 of the run>-0.incoming` is a folder in which another application writes what it delivers. All are gone after a run or a recovery. One is kept only when it is the last copy of something, and then the result names it in `keptAs`.
