# Werf: architecture (step 2)

Status: approved by Barry (architect), 23 Dec 2026, with D15 to D22. Drafted by AI from the approved step 1, against the Personal App SAT (SAT.md), the rules (RULES.md) and the baseline (STANDARDS.md). The answers to A1 to A14 in [QUESTIONS.md](QUESTIONS.md) are worked in. Test results are in [SPIKE.md](SPIKE.md), cited as S1 to S13.

Traces to: WRF-R01 to WRF-R92 and FLOW.01 to FLOW.19 (section 10), decisions D1 to D22, ADR-001 and ADR-002 (accepted).

**Phase 6, plugins: approved by Barry (architect), 29 Dec 2026, with D33.** Sections 5.10 and 6.14, and the rows and paragraphs marked "phase 6", trace to WRF-R100 to WRF-R117 and FLOW.20 of step 1 (section 9). Its open choices are A18 to A21.

Baseline applied: STD-01, STD-03, STD-04, STD-06 to STD-14.

**The design in short.** Werf is one Mac app on a core that can be tested without a window. Every change to a file, whoever asks for it, becomes a plan and takes one path: plan, ghost files when needed, the user's Enter, queue, journal, undo. Claude talks to Werf through a small helper inside the app, can look and propose, and has no way to say yes.

## 1. Context

```mermaid
flowchart LR
  user([Barry]) --> app[Werf app]
  app <--> disk[(Files on local, external and network disks)]
  app <--> data[(Werf data folder)]
  finder[Finder and other apps] <--> disk
  drives[Dropbox, Google Drive, iCloud Drive, OneDrive, pCloud Drive] <--> disk
  sync[Time Machine, git or sync] <--> data
  claude[Claude Code sessions] <--> disk
  claude <-->|look, propose, report changes| helper[WerfLink helper]
  helper <--> app
  app -->|request without tools| oneshot[Claude Code, one answer]
  app --> tools[git]
  app --> term[Warp, Terminal, iTerm]
  app --> mac[Quick Look, Spotlight, Trash, Share, AirDrop]
```

| Program | Shares what with Werf | Can change it while Werf runs | When it is missing (NAT-08) |
|---|---|---|---|
| Finder and other apps | all files; items dragged in and out (6.12); Finder's favorites (read only) | yes | favorites: the last list read (WRF-R66) |
| Claude Code sessions | all files, with the user's own rights; the connection (I4, I5) | yes | the Claude parts say so, the rest works |
| Claude Code, one answer | a request that Werf starts (I6) | no | the bar says so |
| Dropbox, Google Drive, iCloud Drive, OneDrive | files in their folders | yes | the location shows as unavailable |
| pCloud Drive | files on its own drive; not tested (S4) | yes | the same |
| Warp, Terminal, iTerm | a folder that Werf opens there | no | Werf offers another one |
| git | status, read only | no | column or lens says so |
| Time Machine, git or sync | Werf's data folder | yes, a restore or a sync | nothing changes |
| Plugins (phase 6) | the items that Werf sends them; their answers (5.10) | no: Werf starts and ends them | that plugin is broken, changed or suspended; everything else works |

## 2. Parts

| Part | Kind | What it does | Requirements |
|---|---|---|---|
| WerfCore | Swift package, target 1 | Domain model, planner, clashes, queue, journal, undo, compare, stack, recipes, permissions, limits, clock, storage protocols. No window code, no direct calls to macOS services | all rules in WRF-R24 to WRF-R91; WRF-R57 |
| WerfSystem | the same package, target 2 | The real versions of the core's protocols: file system, file events, Trash, cloud state, favorites, Spotlight, git, Claude Code readers, data files | WRF-R09, WRF-R17 to WRF-R21, WRF-R43, WRF-R66, WRF-R85, WRF-R86 |
| Werf | macOS app | The window, keyboard, previews, terminal tabs, notices. Holds no rules of its own (NAT-04) | WRF-R01 to WRF-R16, WRF-R59 to WRF-R81 |
| WerfLink | small program inside the app, not on the PATH | Started by Claude Code. Passes calls and reports between a session and Werf; starts the shell of a terminal tab. Decides nothing | WRF-R82 to WRF-R84, WRF-R13 |
| werfcore-test | small program in the repository only, never in the app (A5) | Lets the factory test the core from outside | WRF-R46, WRF-R50, WRF-R57 |

```mermaid
flowchart TB
  app[Werf app] --> core[WerfCore]
  app --> system[WerfSystem]
  system --> core
  tool[werfcore-test] --> core
  tool --> system
  link[WerfLink] -. local socket .-> app
```

Inside the core each area is one Swift actor or value type: `Planner`, `OperationQueue`, `Journal`, `UndoStack`, `ChangeStore`, `SessionBook`, `UserData`, and in phase 6 `PluginBook` (6.14). WerfSystem gets `PluginHost` in phase 6. A plugin is a separate program that Werf starts; it is not a part of Werf (draft). State for the window lives on the main actor; everything slow runs off it (NAT-03).

## 3. Domain model and state model

### 3.1 Terms and entities

This table is the glossary (DDD-01 to DDD-04). Identity is the key by which outside changes are merged (NAT-07).

| Term | What it is | Identity | Main fields |
|---|---|---|---|
| Item | a file, folder or link on a disk; owned by the file system | its path; `fingerprint` to see change | name, kind, size, dates, flags, tags, cloud state |
| Fingerprint | what Werf remembers to see that an item changed | none, a value | volume id, file id, size, modification date. Of a folder it does not show a change deeper inside (6.2) |
| Pane tab | one folder in view, with its own history | uuid | folder, view, details, sort, grouping, selection, owner (`user` or `claude`) |
| Place, Workspace, Recipe, Own favorite | the user's saved things | uuid | name, folder or folders, request text; of a workspace also its pinned items |
| Pinned item | a pointer in a workspace; nothing is copied | uuid | path or web address, own note |
| Folder memory | view, details, sort order, grouping and last visit of a folder | folder path | as named |
| Stack item | a pointer to an item | path | added at, added by (`user`, `claude`) |
| Plan | a proposed set of steps | uuid | origin (`user`, `sync`, `divider`, `putBack`, `request`, `recipe`, `session`, and in phase 6 `plugin`), steps, state |
| Step | one change in a plan | number in the plan | kind, source, target, fingerprint of the source and, at a clash, of the item in the target; clash, choice |
| Run | an accepted plan in the queue | the plan's uuid | items, progress, state |
| Undo step | how to reverse one run | the run's uuid | reverse steps with fingerprints |
| Claude session | one Claude Code session on this Mac | process id with start time; its session id can change while it runs. A session that goes on with `--resume <id>` takes over the changes of that id | folder, name, state, runs in Werf, permission |
| Change | one item that a session changed | uuid | session, path, old place, kind, certainty (`reported`, `probably`), version id or place in the Trash, state |
| Earlier version | the kept copy of an item from before a change | uuid | original path, fingerprint, size, date |
| Content permission | the user's yes to read contents | folder path | given at |
| Plugin (phase 6) | a separate program that Werf starts (6.14) | its id | manifest, fingerprints, level, contents, state, faults |

Value sets, the same in core, files and tools:

| Set | Values |
|---|---|
| Step kind | `copy`, `move`, `rename`, `makeFolder`, `trash`; and for the user only `deleteNow`, `emptyTrash`, `duplicate`, `makeFile`, `zip`, `extract`, `setTags`; and for plans of a plugin only `place` (phase 6, 5.10) |
| Choice at a clash | `replace`, `skip`, `keepBoth`, `merge` (two folders). "Compare" opens both items and leaves the choice open |
| Run item state | `pending`, `running`, `done`, `skipped`, `failed`, `cancelled` |
| Session state | `working`, `turn` (your turn), `asks` (a question is open), `finished`, `unknown` |
| Session permission | `none`, `asked`, `allowed`, `refused` |
| Cloud state | `local`, `onlineOnly`, `downloading`, `none`; for a file on this Mac also whether it is completely in the cloud |

A plan from Claude is another type than a plan of the user: it has no word for the user only kinds, so "Delete now" cannot be expressed (AD-04).

### 3.2 States

Plan (WRF-R31, WRF-R73, WRF-R78, WRF-R83):

```mermaid
stateDiagram-v2
  [*] --> open: user, sync, divider, put back
  [*] --> waiting: session, or a request while the user went on
  waiting --> open: user opens the notice, no other plan open
  waiting --> cancelled: user dismisses, or session withdraws
  open --> accepted: Enter, every clash has a choice
  open --> cancelled: Esc
  [*] --> accepted: small copy or move without a clash
  accepted --> [*]
  cancelled --> [*]
```

A plan never changes after it is made, except for the user's choices. Plans are not kept across a restart.

Run (WRF-R30, WRF-R50):

```mermaid
stateDiagram-v2
  [*] --> queued
  queued --> running
  running --> paused: user, or the disk is full
  paused --> running: user
  queued --> cancelled: user
  running --> stopping: user cancels, or quits and picks stop
  paused --> stopping: user cancels
  stopping --> cancelled: item in progress cleaned up
  running --> finished: all items done, skipped or failed
  running --> interrupted: crash or power loss
  interrupted --> finished: recovery at the next start
  finished --> [*]
  cancelled --> [*]
```

Permission of a session (WRF-R82, V10):

```mermaid
stateDiagram-v2
  [*] --> none
  none --> allowed: runs in a tab the user opened
  none --> allowed: started in a folder that is always allowed
  none --> asked: first call from elsewhere
  asked --> allowed: user says yes
  asked --> refused: user says no
  allowed --> refused: user takes it back
  allowed --> none: session ends
  refused --> none: session ends
```

A session whose permission was taken back stays refused until it ends, also in a Werf tab and in a folder that is always allowed. The switch `claudeOn` (5.3) is not a state: while it is off, every call gets `ans.off`; switched on again, each session has the permission it had.

Change (WRF-R84):

```mermaid
stateDiagram-v2
  [*] --> kept: earlier version kept, or item was created, moved or put in the Trash
  [*] --> listedOnly: no earlier version
  kept --> putBack: user accepts the put back plan
  kept --> listedOnly: version removed by age, size limit or a final delete
  listedOnly --> [*]: 7 days
  putBack --> [*]: 7 days
```

Session states come from Claude Code's own (S6):

| Claude Code says | Werf shows |
|---|---|
| `busy`, `shell` | working |
| `idle` | `turn`, "your turn" |
| a question is open: a hook report says so, or `waiting` in the session file (D25, A16) | `asks`. A hook report counts only while it says that a question is open; for everything else the session file counts, because no hook says that work goes on |
| process is gone | finished, kept 24 hours |
| anything else, or the file cannot be read | unknown |

## 4. Sequences

The diagrams show the mechanisms that carry risk. The flows and failure exits that use them are in tables 4.9 and 4.10, so that nothing is drawn twice.

### 4.1 A file change by the user (FLOW.03, FLOW.08, FLOW.11, FLOW.16)

```mermaid
sequenceDiagram
  actor U as User
  participant A as App
  participant P as Planner
  participant Q as Queue
  participant J as Journal
  participant F as File system
  U->>A: F5 on a selection
  A->>P: make plan
  P->>F: read source and target
  P-->>A: plan with fingerprints and clashes
  alt clash, more than 10 items, or second pane was hidden
    A-->>U: ghost files
    U->>A: choices, then Enter
  end
  A->>Q: accept plan
  Q->>J: write the whole plan
  loop each item
    Q->>F: check fingerprint and target again
    Q->>J: item starts
    Q->>F: change under a temporary name, then final name
    Q->>J: item done, with the undo data
  end
  Q-->>A: finished, one undo step
```

### 4.2 Crash and restart (WRF-R30, WRF-R37, WRF-R50)

```mermaid
sequenceDiagram
  participant A as App
  participant J as Journal
  participant F as File system
  participant D as Data folder
  A->>D: read settings, tabs, stack
  A->>J: is there an unfinished journal
  alt yes
    J-->>A: items that started and did not finish
    A->>F: settle each one by the table in 6.2
    A-->>A: notice with what was not finished
    A->>J: close the journal
  end
  A-->>A: tabs come back, Claude tabs stopped with a button to continue
```

### 4.3 A session looks at Werf (FLOW.17, WRF-R82)

```mermaid
sequenceDiagram
  participant C as Claude session
  participant L as WerfLink
  participant A as App
  actor U as User
  C->>L: call look
  L->>A: request over the local socket
  A->>A: check user, helper, parent process
  alt runs in a Werf tab, or already allowed
    A-->>L: folders, tabs, selection, view, stack
    A-->>U: shows which session asked
  else not allowed yet
    A-->>L: not allowed, the user has been asked
    A-->>U: quiet notice with name and folder
  end
  L-->>C: answer
```

If Werf is not running the socket is missing: WerfLink answers "Werf is not running" and does not start it.

### 4.4 A session proposes a plan (FLOW.17, WRF-R83)

```mermaid
sequenceDiagram
  participant C as Claude session
  participant A as App
  actor U as User
  participant Q as Queue
  C->>A: show_plan with steps
  A->>A: check permission, limits, step kinds, paths
  A-->>U: notice with the session name
  Note over A,U: Enter still does what it did before
  U->>A: opens the notice
  A->>A: read all items again, drop changed ones
  A-->>U: ghost files, folders named, leaves the Mac marked
  alt Enter from the user
    A->>Q: accept
    A-->>C: accepted, then the result
  else Esc
    A-->>C: cancelled by the user
  end
```

`show_plan` waits up to 90 seconds for the decision, then answers `waiting`; the session can ask later with `plan_result`.

### 4.5 A session changes files itself, and the user puts them back (FLOW.18, WRF-R84)

```mermaid
sequenceDiagram
  participant C as Claude session
  participant L as WerfLink
  participant A as Change store in Werf
  participant F as File system
  actor U as User
  C->>L: hook before a tool
  L->>A: tool, path or command, session
  A-->>L: what to copy
  alt file edit
    L->>F: copy the file
  else command
    L->>F: copy the session folder, within the limits
  end
  L->>A: copied, or not complete
  L-->>C: go on, also when Werf fails or is slow
  C->>F: changes files
  C->>L: hook after the tool
  L->>A: done
  A->>F: compare, keep only what changed
  U->>A: put back
  A-->>U: ghost files, and what will not come back
  U->>A: Enter, then the path of 4.1
```

### 4.6 A request in plain words or a recipe (FLOW.15, FLOW.19)

```mermaid
sequenceDiagram
  actor U as User
  participant A as App
  participant X as Claude Code without tools
  U->>A: ? move all PDFs older than a year to Archive
  A-->>U: first time only, shows what is sent and asks
  A->>X: request and numbered list of names, sizes, dates, kinds
  X-->>A: plan, text, needs contents, or cannot
  opt needs contents
    A-->>U: one question for this folder
    A->>X: the same with text excerpts, only after a yes
    X-->>A: plan or text
  end
  A->>A: check the answer against the list that was sent
  A-->>U: ghost files, or a notice when the user went on
```

### 4.7 An outside change and a conflict (WRF-R50, WRF-R75, NAT-07)

```mermaid
sequenceDiagram
  participant O as Other program
  participant F as File system
  participant W as Watcher
  participant A as App
  O->>F: changes an item in an open folder
  F-->>W: file event
  W->>F: read only what changed
  W-->>A: new state, keep selection by path
  A-->>A: moving mark, stops 2 s after the last change
  Note over A: an open plan marks the item as changed and will skip it
  O->>F: changes a Werf data file
  W-->>A: read it, merge entries by id
  alt same entry changed on both sides
    A-->>A: keep both files, show a notice
  end
```

### 4.8 The terminal follows, sleep and wake (FLOW.05, WRF-R14, WRF-R51)

```mermaid
sequenceDiagram
  participant A as App
  participant Z as zsh in a Werf tab
  A->>Z: new folder, as data on a private channel
  alt shell waits and the line is empty
    Z->>Z: change folder, draw the prompt again
  else text on the line
    Z->>Z: ignore
  else a command runs
    Note over Z: read when the prompt is back, only the latest counts
  end
  Note over A: sleep. The queue's working time stops
  Note over A: wake. Read open folders, sessions and drives once, then go on
```

### 4.9 Every user flow

| Flow | Path through the parts | Diagram |
|---|---|---|
| FLOW.01 | App asks WerfSystem for the listing, draws names first, then sizes, tags, git and marks as they arrive | 4.7 |
| FLOW.02 | App changes the window state, `UserData` saves it | none |
| FLOW.03 | Planner, ghost files, queue, journal, undo | 4.1 |
| FLOW.04 | App asks for the cloud state first; Quick Look, Markdown or code view; download only by the rule of WRF-R19 | none |
| FLOW.05 | WerfLink starts the shell; the follow channel; or macOS opens the folder in the chosen terminal | 4.8 |
| FLOW.06 | Drives are found as folders of their apps; state per item from S3 | 4.7 |
| FLOW.07 | Stack checks each path; items that Claude added are named and can be left out (WRF-R26); then a plan, or macOS Share and AirDrop | 4.1 |
| FLOW.08 | A `trash` step without ghost files; "Delete now" and "Empty" after their own confirmation. "Empty" deletes only the items that were counted for it, checked by fingerprint; what came later stays | 4.1 |
| FLOW.09 | One bar: filter in memory; folders from places, favorites, history and typed path; commands from one list; files from Spotlight, and after "Ask Claude" with the searches of 5.6 | none |
| FLOW.10 | `UserData` holds tabs and workspaces | 4.2 |
| FLOW.11 | Compare makes a plan with origin `sync` | 4.1 |
| FLOW.12 | Zip listing as a read only folder; copying out is an `extract` step, which refuses absolute paths, `..` and links that point out of the target folder; tags as a `setTags` step | 4.1 |
| FLOW.14 | Setting checked by the core, saved, applied at once | none |
| FLOW.15, FLOW.19 | Request, answer, plan | 4.6, 4.1 |
| FLOW.16 | Each action is a small plan | 4.1 |
| FLOW.17 | Look and propose | 4.3, 4.4 |
| FLOW.18 | Record, then a plan with origin `putBack` | 4.5, 4.1 |
| FLOW.20 (phase 6) | PluginHost reads the folders; PluginBook keeps the yes; a call starts the plugin; PluginBook checks the answer and makes a plan with origin `plugin`; ghost files, queue, journal, undo | 6.14, 4.1 |

### 4.10 Every failure exit

The core returns one closed set of errors; the texts come in step 4. No error leaves a half done change (OWT-A10).

| Error | Flows | What the system does |
|---|---|---|
| `noAccess` | FLOW.01, FLOW.03, FLOW.16 | listing: old folder stays, button to the system setting; run: item `failed`, source untouched |
| `gone` (folder, place, drive, stack item) | FLOW.01, FLOW.02, FLOW.07, FLOW.10, FLOW.14 | nearest existing parent, else home; a place or stack item is shown as missing and skipped |
| `listUnreadable` (favorites, sessions) | FLOW.01, FLOW.17, FLOW.18 | last favorites with a note; sessions as `unknown` |
| `nameClash`, `nameInvalid` | FLOW.03, FLOW.15, FLOW.16 | the plan waits for a choice; a rename is refused and the old name stays; a name that is taken while a run goes on: item `skipped` and listed |
| `diskFull` | FLOW.03, FLOW.16 | checked before the start and again at each item; temporary file removed, item `failed`, run pauses |
| `cannotKeep` (a link on a disk that has no links) | FLOW.03 | item `failed`, stays at its old place (D21) |
| `refusedSource` (the source lies inside the item to replace, or is the same item; a folder into itself) | FLOW.03 | the plan is refused, nothing is changed |
| `cancelled` | FLOW.03, FLOW.11, FLOW.15, FLOW.17 | before the start: nothing happened; during: 6.2 |
| `undoImpossible` | FLOW.03 | reason named per item (place taken, drive gone, item changed); that item is not changed, the others go back (D21) |
| `noTrash` | FLOW.03, FLOW.08, FLOW.11, FLOW.15, FLOW.18 | user: "Delete now" with confirmation; plans: nothing deleted, and by putting back and by plans from Claude also nothing replaced, with a list of what stayed |
| `nothingReceived` (another application stops or gives nothing) | FLOW.03 | said; the temporary folder is removed, nothing is placed |
| `declined` | FLOW.08, FLOW.15 | nothing happens, nothing is sent |
| `noPreview`, `askDownload`, `downloadFailed` | FLOW.03, FLOW.04, FLOW.06 | text in the preview; one question; file stays online only, and a drag to another application ends with a notice |
| `driveUnavailable` | FLOW.06 | location shown as unavailable |
| `shellBusy`, `otherFolder` | FLOW.05 | nothing is sent; quiet line in the Claude tab |
| `programMissing`, `noAnswer` (terminal, git, Spotlight, Claude Code) | FLOW.05, FLOW.09, FLOW.15, FLOW.17, FLOW.19 | said once at the place of use, all else works; processes are stopped at their time limit |
| `noMatch`, `notIndexed` | FLOW.09 | said; at `noMatch` "Ask Claude" is offered |
| `compareUnreadable` | FLOW.11 | items named and left out of the plan |
| `zipDamaged`, `zipProtected` | FLOW.12 | said; nothing is written |
| `settingInvalid` | FLOW.14 | refused with the reason, old value stays |
| `notUnderstood`, `contentsRefused`, `nothingToDo` | FLOW.15, FLOW.19 | said, nothing changes; a recipe stays |
| `werfNotRunning`, `notAllowed`, `notPermittedAction`, `notConnected` | FLOW.17 | clear answer to the session; Werf offers to set up the connection |
| `changedSince` | FLOW.15, FLOW.17, FLOW.18 | plans: item skipped and listed; put back: both versions shown, user chooses |
| `noEarlierVersion` | FLOW.18 | item says so and why |
| `pluginBroken` (with the reason: `noManifest`, `badManifest`, `noProgram`, `badKind`, `sameId`, `newer`, `badWrites`) | FLOW.20 | listed as broken with the reason; nothing of it starts (phase 6) |
| `pluginChanged` | FLOW.20 | does not start; waits for a new yes, and Werf says so |
| `noSandbox` | FLOW.20 | no plugin starts, and the Plugins tab says why |
| `pluginCrash`, `pluginTime`, `pluginLarge`, `pluginForm`, `pluginRule`, `pluginMemory`, `pluginDisk` | FLOW.20 | process ended; a message names the plugin and the fault; nothing in the panes changes; a fresh folder is removed |
| `pluginSuspended` | FLOW.20 | at the third fault in 10 minutes; its parts go, a notice says so, until the user switches it on |
| `tooManyItems` | FLOW.20 | more than 5,000 items: nothing is sent, and Werf says so |

## 5. Interfaces

| Id | Kind | Between | Contract (section) | New or existing |
|---|---|---|---|---|
| I1 | storage protocol | core and the file system | 5.1 | new |
| I2 | storage protocol | core and Werf's own data | 5.2 | new |
| I3 | file format | Werf, backups, the user's git or sync | 5.3 | new |
| I4 | MCP tools | Claude session and WerfLink | 5.4 | new, on the MCP standard |
| I5 | local socket and hook reports | WerfLink and the app | 5.5 | new |
| I6 | request and answer | app and Claude Code without tools | 5.6 | new, on Claude Code's options (S7) |
| I7 | readers of other programs | WerfSystem and git, Spotlight, Finder's lists, Claude Code's files | 5.7 | existing |
| I8 | test program | the factory and the core | 5.8 | new (A5) |
| I9 | test build of the app | the factory and the app | 5.9 | new |
| I10 | MCP over standard input and output, with the Werf profile | PluginHost and a plugin | 5.10 | new, on the MCP standard (phase 6) |

### 5.1 File system protocol (I1)

| Operation | Throws | Atomic |
|---|---|---|
| `list(folder)` gives items in batches | `noAccess`, `gone` | no, a snapshot that events correct |
| `read(path)` gives item and fingerprint | `noAccess`, `gone` | yes |
| `copy(source, toTemporaryIn: folder)` with progress; keeps dates, tags, extra attributes and rights as far as the target disk can, and reports what it could not keep | `noAccess`, `gone`, `diskFull`, `cancelled` | no; the result has a temporary name |
| `place(temporary, as: name)` never replaces | `nameTaken` | yes where the disk allows it (6.2) |
| `rename(path, to:)` on the same disk, never replaces | `nameTaken`, `noAccess` | the same |
| `trash(path)` gives the place in the Trash | `noTrash`, `noAccess` | yes |
| `listTrash(volume)` gives its items with size and fingerprint | `noTrash`, `noAccess` | no, a snapshot |
| `delete(path)` for the user's final delete, own temporary files and the source of a finished move | `noAccess` | per file |
| `makeFolder`, `makeFile`, `setTags` | as above | yes |
| `clone(path, to:)` same disk only | `otherDisk` | yes |
| `events(folders)` gives changed paths | never | not applicable |
| `volume(path)` gives has Trash, free space, network, case rule | `gone` | yes |

Backends: the real one, and one in memory that can fail at every point. Both pass one contract suite (NAT-05). The suite covers a taken name, a full disk at 50%, a missing Trash, a case only rename, names with line breaks, links, a file that is saved inside a folder while that folder moves to another disk, a merge by move with skipped items, what a copy keeps, and a stop between any two calls.

### 5.2 User data protocol (I2)

`load(kind)`, `save(kind, entries)`, `changes()`. A save is atomic and coordinated (NAT-06). Backends: files (5.3) and memory, with one contract suite: round trip, unknown fields kept, previous version read, half written file refused, outside change merged.

### 5.3 File formats (I3)

Data folder: `~/.config/werf` (A9), rights 0700, files 0600. In the test build (5.9) a launch argument names a test folder; the data folder, the state folder, the socket and the Trash are then all inside it.

| File | Entries | Identity |
|---|---|---|
| `settings.json` | one value per setting | setting name |
| `places.json`, `favorites.json`, `workspaces.json`, `recipes.json` | the user's saved things | uuid |
| `stack.json` | stack items | path |
| `folders.json` | folder memory, the 5,000 most recent | path |
| `window.json` | areas and their sizes, hidden sidebar sections, tabs, folders | uuid of the tab |
| `permissions.json` | content permissions, folders whose sessions are always allowed, first question answered, plugin connected or not | path or name |
| `pictures/` | own picture of the sidebar | file name |

Grammar, the same for every file:

```text
file    = { "format": "werf." kind, "version": integer, "entries": [ entry* ] }
entry   = { "id": string, "changed": time, field* }
time    = UTC in ISO 8601, for example "2026-12-23T14:05:00Z"
kind    = "settings" | "places" | "favorites" | "workspaces" | "recipes"
        | "stack" | "folders" | "window" | "permissions"
```

```json
{ "format": "werf.recipes", "version": 1, "entries": [
  { "id": "6f1c0d1e-2f0a-4a53-9d5e-0a5b7f0c1a11", "changed": "2026-12-23T14:05:00Z",
    "name": "Old PDFs", "request": "move all PDFs older than a year to Archive" } ] }
```

Entries of phase 2, each also with `changed`:

```json
{ "id": "/Users/x/a.txt", "path": "/Users/x/a.txt", "addedBy": "user" }
{ "id": "always:/Users/x/A", "kind": "alwaysFolder", "folder": "/Users/x/A" }
{ "id": "connected", "kind": "plugin", "on": true }
{ "id": "claudeOn", "value": true }
```

The first is in `stack.json` (`addedBy` is `user` or `claude`), the next two are in `permissions.json`, the last in `settings.json`. The new settings there: `terminalApp`, `terminalLines`, `terminalAccess`, `claudeOn`, `keepCopy`, `changeDays`, `changeSpaceGB`, `changeSizeMB`, `remoteInput`. `claudeOn` is the switch "Claude may see Werf"; `connected` says only that the plugin is installed for other apps. Sizes on the boat and the limits of earlier versions count the length of files, not the space on disk.

Entries of phase 3, each also with `changed`:

```json
{ "id": "7d0e...", "name": "Boat shed", "left": "/Users/x/Plans", "right": "/Users/x/Photos",
  "items": [ { "id": "91aa...", "path": "/Users/x/Plans/a.pdf", "note": "latest version" },
             { "id": "02bc...", "url": "https://example.org", "note": "" } ] }
{ "id": "/Users/x/Photos", "view": "icons", "group": "kind", "lastVisit": "2026-12-26T09:00:00Z" }
{ "id": "keptOffline:/Users/x/Library/CloudStorage/D/a.pdf", "kind": "keptOffline", "path": "/Users/x/Library/CloudStorage/D/a.pdf" }
```

The first is in `workspaces.json`; `right` is null when only one pane was in view. An item of `items` can also be a tab (US-62): `tab` (`terminal` or `claude`), `folder`, `half`, `stays`, and when known `conversation`, `name` and `sessionName`. Its `id` is that of the tab in `window.json`, so Werf knows whether it is open. A `conversation` that is no UUID is left out, because it becomes a word of a command. The second is in `folders.json`, next to what phase 1 keeps there; `view` is `list`, `icons` or `columns`, `group` is `none`, `kind`, `date`, `size` or `tag`. The third is in `folders.json` too, and does not count for the 5,000. `window.json` also keeps the third pane of the lower area (its share of the width; until run 6d the preview area, whose fields `preview` and `previewWidth` are no longer read), the folded sections, the unfolded workspaces, and the tabs `preview` and `info` of the lower area. New settings: `previewLimitMB` (10), `previewWaitSeconds` (1), `previewFolderMB` (100), `iconSize` (96, 48 to 256), `rowHeight` (`compact` or `comfortable`), `theme` (`harbour`, `system`, `night`, `drydock`), `ownPicture` (on or off; the picture itself is in `pictures/`, at most 2,000 points wide). New kinds in the log: `preview`, `cloud`.

Reading rules (NAT-16): the previous version is accepted; unknown fields and entries are kept and written back; a newer version is read only, and Werf says so. A broken file is set aside as `<name>.broken-<date>` and the last good copy in memory is used, else the defaults. For `permissions.json` the default is "no" (OWT-A10). Entries merge by id. An entry that is missing from a valid file that changed outside is removed, unless Werf changed it after its last save. When both sides changed one entry, Werf keeps its own, saves the other file as `<name>.conflict-<date>` and says so. Conflict copies made by a sync app are noticed by their name pattern and named in the same notice.

State folder, on this Mac only, not a part of a restore: `~/Library/Application Support/Werf`, rights 0700, excluded from Time Machine. Werf holds a lock on this folder, so only one Werf uses it at a time: a second one brings the first to the front and ends. Recovery (6.2) runs only with the lock.

| Path | Content | Kept |
|---|---|---|
| `journal/<run>.jsonl` | a first line with the whole plan, then one line per item start and end | until Werf quits normally, or recovery is done |
| `versions/` | earlier versions and `changes.jsonl` | 7 days and 1 GB, applied while Werf runs and at every start (WRF-R84) |
| `moves.jsonl` | the list of recent moves (WRF-R90): time, kind, old and new place, fingerprint; written when a run ends, also when recovery ends it, and always before the journal of that run is removed | 30 days, a setting |
| `sessions.json` | sessions seen, with end time | 24 hours after the end |
| `opened.json` | the folders in the home folder that macOS let Werf in to, so that they open by themselves at the next start (D48). Not other disks: one with the same name can come later | when macOS refuses one |
| `access.json` | what the user last chose for the values of 6.5 | always |
| `log/werf.log`, then `werf.1.log` and up | one JSON line per event: `{"time":"2026-12-23T14:05:00Z","kind":"copy","result":"done","count":3,"code":null,"ms":120}`; no names, paths or contents. `kind` is a step kind of 3.1, `undo`, `putBack`, `search`, `start`, `quit`, `save`, `eject` or `security`; `result` is `done`, `skipped`, `failed`, `cancelled` or `refused`; `code` is a code of 4.10, and for `security` one of `callRefused`, `permissionGiven`, `permissionTakenBack`, `notRealRefused`, `contentsGiven` | 5 files of 1 MB |
| `preview/` | items unpacked from a zip for a preview | emptied at start and at quit |
| `link.sock` | the local socket | while Werf runs |

At every start, before the window can be used, Werf removes from `versions/` every copy that `changes.jsonl` does not name and everything past its age, and empties `preview/`. While it runs, it checks the ages once an hour.

Phase 4. New settings in `settings.json`: `compareButton`, `changeMarks`, `zipInWerf`, all true at the start. The column `git` is kept per folder in `folders.json` as every column. The marks of WRF-R75 use `lastVisit` there; what Werf itself changed is kept beside it as `own`, a list of at most 200 names with their dates, emptied at the next visit. A pane inside a zip is saved in `window.json` as the folder that holds the zip, with the zip selected. New kinds in the log: `sync`, `compare`, `zipOpen` and `git`; new codes: `zipDamaged`, `zipProtected`, `zipUnsafe` and, for `security`, `accessRefused`.

### 5.4 Tools for Claude (I4)

WerfLink speaks MCP over standard input and output. These seven tools are the whole list (WRF-R83); any other call gets `notPermittedAction`.

| Tool | Input | Answer | Limits |
|---|---|---|---|
| `look` | none | both panes: tabs with folder, owner and view; active pane; selected items; stack | 500 selected items, with the total number |
| `open_folder` | `folder` | tab id; the tab is behind, in the pane that is not active | 5 Claude tabs per session |
| `select_items` | `tab`, `paths` | number selected | own tabs only |
| `set_view` | `tab`, `view`, `sort` | done | own tabs only |
| `add_to_stack` | `paths` | number added, marked "Claude" | stack of 200 from sessions |
| `show_plan` | `title`, `steps` | `accepted`, `cancelled`, `waiting` or `refused` with reason, plan id | 2,000 steps, 30 folders, 3 waiting plans per session, 10 in total |
| `plan_result` | `plan` | state, and per step `done`, `skipped` or `failed` with reason | own plans only |

Each answer is one MCP text content that holds JSON:

| Tool | Answer |
|---|---|
| `look` | `{"activePane":"left","panes":{"left":{"shown":true,"tabs":[{"id":"<uuid>","folder":"/x","owner":"user","front":true,"view":"list","sort":{"column":"name","ascending":true}}]},"right":{...}},"selected":[item],"selectedTotal":1,"stack":[item with "addedBy"]}` |
| `open_folder` | `{"tab":"<uuid>"}` |
| `select_items` | `{"selected":2}` |
| `set_view` | `{"done":true}`. Its input is `{"tab":"<uuid>","view":"list","sort":{"column":"size","ascending":false}}`; `view` and `sort` may each be left out; in phase 2 `list` is the only view, from phase 3 also `icons` and `columns`; columns are those of 5.9 |
| `add_to_stack` | `{"added":2}` |
| `show_plan`, `plan_result` | `{"state":"accepted","plan":"<uuid>","steps":[{"n":1,"state":"done","reason":null}]}`; `state` is `waiting`, `cancelled` or `accepted`; a step is `pending`, `running`, `done`, `skipped`, `failed` or `cancelled`, with a code of 4.10 as `reason`. `show_plan` answers `accepted` at the user's yes, when steps may still run |

A refusal is the same kind of answer with `isError: true` and, as its text, the English text of the `ans.*` key. A tool name that is not in the list gets `ans.noTool` in this form, not a protocol error.

An item is `{path, name, size, modified, kind}`; `modified` is a time as in 5.3, `kind` is `file`, `folder` or `link`. Never contents. A listing of a folder is not a tool, because a session can list a folder itself.

A step: `{"kind": "move", "from": "/Users/x/a.pdf", "to": "/Users/x/Archive/a.pdf"}`; `copy` and `rename` have the same form, `makeFolder` only `to`, `trash` only `from`. Paths are absolute. When the second pane is hidden, `open_folder` still makes the tab there, and a mark shows it (step 4).

### 5.5 Local socket and hook reports (I5)

A Unix socket with one JSON message per line, 4 MB at most, with a `version`. JSON is read with Foundation into fixed types (OWT-A08). An unknown version is refused with a text that asks to restart the session.

| Message | From | Content | Answer |
|---|---|---|---|
| `hello` | WerfLink | version, session id from its environment (S8) | accepted or refused |
| `call` | WerfLink | tool and input of 5.4 | the tool's answer |
| `before` | WerfLink as a hook | session id, folder, tool, path or command | what to copy and under which version id, or nothing |
| `copied` | WerfLink as a hook | version id, complete or not | none |
| `after` | WerfLink as a hook | the same, with success or failure | none |
| `state` | WerfLink as a hook | question opened or closed, turn ended, session started or ended | none |

**How it is called.** WerfLink is one program, `Contents/Helpers/WerfLink` in the app, with three ways to start: `WerfLink mcp` (the MCP server), `WerfLink hook` (reads one JSON object from standard input, always ends with code 0 and prints nothing) and `WerfLink shell ...` (starts a program in a tab, 6.7; its arguments are the builder's choice). The formats below are those of Claude Code 2.1.358, compared on 25 Dec 2026 with its documentation and with real files; Werf ignores fields it does not know.

| Hook event | Fields that Werf uses, next to `hook_event_name`, `session_id` and `cwd` |
|---|---|
| `PreToolUse`, `PostToolUse`, `PostToolUseFailure` | `tool_name`, `tool_input`, `tool_use_id`. `Edit` and `Write` have `tool_input.file_path`, `Bash` has `tool_input.command`, `AskUserQuestion` has `questions` |
| `PermissionRequest` | `tool_name`, `tool_input`; there is no `tool_use_id` |
| `Notification` | `notification_type`, such as `permission_prompt` |
| `SessionStart` | `source`: `startup`, `resume`, `clear`, `compact` or `fork` |
| `Stop`, `StopFailure`, `Interrupt`, `SessionEnd` | none |

At `SessionEnd` Claude Code gives all hooks 1.5 seconds together, so WerfLink takes at most 1 second there.

Hooks used: before a tool, after a tool and after a failed tool, for file edits and commands; before a tool that asks the user something; permission request; notification; stop, stop after an error, and interrupt; session start and end. Claude Code starts WerfLink directly, without a shell (the `args` form). They never block Claude: when Werf is absent, slow or broken, WerfLink ends normally. The interrupt hook is required: after Esc it is the only report that comes, and without it a later change counts for the interrupted command (tested, 9.2).

WerfLink makes the copy before a change itself, into `versions/`, with the rights of the program that started it. Werf only says what to copy and keeps the list. So no program gets a copy of a file that it could not read itself. In a Werf tab WerfLink therefore runs without Werf's Full Disk Access (A3); in another terminal it has the access of that terminal. All this takes 2 seconds at most: a copy that is not complete by then is removed, and the item is `listedOnly`.

A question counts as open from the permission request, or from the call of a tool that asks the user something. It closes when that tool ends, or when the turn ends or is interrupted. The notification comes about 6 seconds later or not at all, so it only covers questions that have no hook of their own.

**What is added to Claude Code.** One Claude Code plugin named `werf` inside the app, with the MCP server and the hooks. (A Claude Code plugin, not a Werf plugin: D4 stands.)

| Session | How it gets the plugin |
|---|---|
| A Claude tab in Werf | started with `--plugin-dir`, for that session only; nothing is installed |
| Any other session | after the user's yes to the commands in the table below: the app's folder is added as a local marketplace and the plugin is installed for the user, with Claude Code's own commands. Werf shows the commands and the entries first, and takes them out with the matching commands |

| To | Werf runs, one after the other |
|---|---|
| connect | `claude plugin marketplace add <app>/Contents/Resources/claude`, then `claude plugin install werf@werf --scope user` |
| disconnect | `claude plugin uninstall werf@werf --scope user`, then `claude plugin marketplace remove werf` |

`<app>/Contents/Resources/claude` holds `.claude-plugin/marketplace.json` (name `werf`) and the plugin in the folder `werf` (`.claude-plugin/plugin.json`, `.mcp.json`, `hooks/hooks.json`); `--plugin-dir` gets that inner folder. Code 0 is success, any other code is `conn.why.refused`, no end within 30 seconds is `conn.why.noAnswer`. Werf edits no file of Claude Code itself; whether it is connected is in its own file (5.3).

A `--plugin-dir` plugin replaces an installed one with the same name, so one session never reports twice (tested, 9.2). Installing also writes a copy to Claude Code's own cache, so the plugin's version changes with every version of Werf.

### 5.6 Request without tools (I6)

Werf starts Claude Code with the options of S7, the model from the setting, an empty working folder, and without API key variables, so that it uses the subscription (WRF-R88). Text goes in through standard input, never on the command line.

| Part | Content |
|---|---|
| Sent | the request; today's date; per item a number, name, size, dates, kind; after a yes also relative folder names and text excerpts |
| Answer | `{"result": "plan", "steps": [...]}`, `{"result": "text", "text": "..."}`, `{"result": "needsContents", "items": [...]}` or `{"result": "cannot", "reason": "..."}`, checked against a schema |
| Step in the answer | refers to items by number, never by path. A target is `inside` with a relative path, `otherPane`, or `named` |

The core refuses a number that was not sent, a relative path that leaves the folder, and a `named` target that does not appear in the user's own text. Claude is told that `otherPane` exists, not which folder it is. So a trick in a file name cannot reach a place that the user did not name.

**A vague search (A14).** When the user picks "Ask Claude" for a search, only the sentence and today's date are sent, and the line in the bar says so. The answer is `{"result": "searches", "searches": [...]}` with 1 to 5 searches, each with words, a part of a name, a kind or a period, or it is `cannot`. Werf checks it against the schema and runs the searches as in 5.7, in the open folder or on the whole Mac as the user had chosen. What is found is not sent to Claude. When nothing is found, Werf itself searches again with a part of the words and shows the words and at most 5 nearest matches (D10).

Limits, all settings: 2,000 items per request, 8 KB of text per file and 400 KB in total, 60 seconds, one request at a time. Above 2,000 items Werf asks to filter first. Text is taken with Apple frameworks from plain text, Markdown, Word and PDF; pictures are not sent.

### 5.7 Readers of other programs (I7)

Each is one type behind one protocol, so that a format change breaks one place (DDD-14).

| Source | How | When it fails |
|---|---|---|
| Finder's favorites | S1; read again on a file event | last good list |
| Recent documents | Spotlight, last used date (Q26); recent folders from Werf's own history (A8) | section is empty and says so |
| Claude sessions | only `~/.claude/sessions/<pid>.json` (S6); never the `.key` files next to them. Only `interactive` and `bg`, only when the process lives; a session with another Claude Code process above it is left out. A session whose `entrypoint` starts with `sdk-` was started by a program: it is known for its permission and its changes, but not listed, counted or kept (D34). A finished session goes when its last conversation is one of those of another process that runs, or that ended later; one of a program takes no place. The key of a session stays its process (D40). Used fields: `pid`, `sessionId`, `cwd`, `kind`, `status`, `updatedAt` (milliseconds), and `name`, `entrypoint` and `waitingFor` when they are there. The app of a session is the nearest process above it that belongs to an app bundle, else the parent process | `unknown`, and the hook reports still work |
| The place of a session elsewhere | only at a click: the nearest app around its process, by its path. When that is Warp, also one value that the process started with, `WARP_FOCUS_URL`; nothing else of those values is kept. It is used only in the exact form `warp://session/` with 32 hexadecimal digits, and given to that Warp and no other app, because a program in the tab can change it. Werf opens the app through macOS, which needs no extra permission (D46) | no app around it, as in tmux: only the folder opens; another form: Warp without the tab |
| git | `git status --porcelain=v2 --branch -z`, without optional locks, with the file monitor, hooks and filters switched off by option (6.10); only when the column or lens is on; 10 s. Never in a cloud drive, because there it downloaded online only files (tested, 9.2). Elsewhere WerfLink starts it with the download of online only files switched off, a macOS setting per process | status is empty with a reason |
| Finding files | Spotlight through macOS, limited to the open folder or to the whole Mac; at most 200 results, the rest counted; 10 s. Typed text goes in as data, never as a piece of query language (D7). Whether a disk is indexed is asked per disk (`mdutil -s`); a folder that the user keeps out of Spotlight looks the same as "nothing found" | says so |
| Cloud state | S3; whether a file is completely in the cloud comes from macOS too (`isUbiquitousItemUploaded`, 9.2) | shown as an ordinary file |
| Keep offline, remove download | the calls of macOS for a file in a cloud drive, the same for every drive. Remove download is grey until the file is completely in the cloud. Macs have no public way to pin a file for good: Werf downloads it, remembers it (5.3), and downloads it again when it sees that the drive took it away while its folder is in view. "Remove Download" also ends the keeping; "Stop Keeping Offline" ends only the keeping, and the file stays on this Mac | the action says why it failed; the file is unchanged |
| Finder tags | the tag names of macOS on the file (`tagNames`); the colours and the list for the section Tags from Finder's own list, and the tags seen in open folders. Files with a tag come from Spotlight | the seven colours of macOS |

Before git runs, Werf checks that Apple's command line tools are installed, so that no install window appears. All programs are started with a list of arguments, never through a shell text.

### 5.8 Test program (I8)

`werfcore-test --root <folder> [options] <command>`. It refuses every path outside `--root`, so it can never touch real files (STD-10). It uses the core, the planner, the queue and the real file system of Werf; it adds no rules. Output is JSON lines with `--json`, else text; errors go to stderr; `--help` works on every command (NAT-15).

**Inside `--root`.** `config/` is the data folder, `state/` the state folder. Each disk has its own test Trash, the folder `.werf-test-trash` at its top: in `--root` itself for the start disk, and in the mount point for a disk image that is mounted inside `--root`. The real Trash is never used. All paths in requests and output are relative to `--root`, with `/` between the parts.

| Option | Does |
|---|---|
| `--now <time>` | sets the clock (UTC, ISO 8601) |
| `--no-trash <disk>` | the disk at this mount point has no Trash |
| `--no-safe-rename <disk>` | the disk cannot rename without replacing, so the check just before is used (6.2) |
| `--cannot-keep <tags, rights or links> <disk>` | the disk cannot keep these; may be given more than once |

| Command | Does |
|---|---|
| `plan <request.json>` | prints the plan with its clashes, changes nothing |
| `run <plan.json> [--choices <file>] [--trace] [--stop-after <point>]` | runs an accepted plan |
| `recover [--trace] [--stop-after <point>]` | what Werf does at a start |
| `session` | reads one JSON command per line from stdin and answers with JSON lines, until `quit` or the end of stdin. Undo, pause, resume and cancel exist only here, because undo lives in one process |
| `moves list`, `moves put-back <id>`, `moves clear` | the list of recent moves (WRF-R90); `put-back` prints a plan |
| `trash list`, `trash empty --confirm` | items and sizes per disk |
| `data check` | reads the data folder and reports |

`compare`, `changes <session>` and `check-answer <answer.json>` come with the phases that build those parts (8.1).

**Commands of `session`:** `{"do":"plan","request":{...}}`, `{"do":"run","plan":{...},"choices":{...}}`, `{"do":"undo"}` with `"confirm":true` for a copy on a disk without a Trash, `{"do":"pause"}`, `{"do":"resume"}`, `{"do":"cancel"}`, `{"do":"putBack","id":"..."}`, `{"do":"quit"}`. `run`, `undo` and `putBack` also take `"trace":true`, `"stopAfter":"<point>"` and `"pauseAt":"<point>"`. At `pauseAt` the program prints a `held` line and does nothing until the next `{"do":"continue"}`, `pause` or `cancel`; meanwhile a test can change files or fill a disk. More than one `run` may be sent; they go through the queue.

**Request.** `action` is `copy`, `move`, `drop`, `paste`, `rename`, `duplicate`, `makeFolder`, `makeFile`, `trash` or `deleteNow`. `drop` and `paste` choose between copy and move by the rules of 6.1.

```json
{ "origin": "user", "action": "drop", "items": ["left/a.txt"], "to": "right",
  "key": "none", "from": "werf", "cut": false, "targetShown": true }
```

`key` is `none`, `option` or `command`; `from` is `werf`, `finder` or `other`; `cut` belongs to `paste`; `targetShown` says whether the target folder is open in a pane. `rename` takes `name`; `makeFolder` and `makeFile` take `to`, and `name` only when the user typed one. `deleteNow` takes `"confirm": true`.

**Plan.**

```json
{ "type": "plan", "id": "6f1c0d1e-2f0a-4a53-9d5e-0a5b7f0c1a11", "origin": "user", "showGhosts": true,
  "steps": [ { "n": 1, "kind": "move", "source": "left/a.txt", "target": "right/a.txt",
    "clash": { "with": "file", "offers": ["replace", "skip", "keepBoth"] }, "choice": null } ],
  "warnings": [ { "code": "noTrash", "disk": "usb" } ] }
```

Fingerprints are in the plan as `fingerprint` and `targetFingerprint`. `showGhosts` is the rule of 6.1. `offers` holds only what is allowed here, with `merge` for two folders. Choices: `{"1": "skip", "2": "keepBoth"}` by step number, or `{"all": "replace"}`. Compare is no choice: it shows facts and the clash stays open.

**Output of a run, an undo or a recovery.** One line per change of state, then one line with the result:

```json
{ "type": "result", "run": "6f1c0d1e-2f0a-4a53-9d5e-0a5b7f0c1a11", "state": "finished",
  "items": [ { "n": 1, "source": "left/a.txt", "target": "right/a.txt", "state": "done", "reason": null,
    "notKept": [], "trashedTo": null, "keptAs": null } ],
  "bytes": 1200, "seconds": 0.1 }
```

`state` uses the words of 3.1 and 3.2, `reason` the codes of 4.10. `keptAs` names a second item that recovery left in place. For progress a `progress` line gives `done`, `of`, `bytes` and the working time. An item that was not finished at a crash has the state `interrupted` in the answer of `recover`, and `found` says what recovery did: `cleaned`, `completed`, `putBack`, `bothKept` or `untouched`.

**Points.** Every change on disk and every flushed journal line is one call, numbered from 1 in the order they happen; the test program does one item at a time, so the same plan on the same files has the same numbers. `--trace` prints one line per call: `{"type":"call","n":3,"call":"copy","path":"right/.werf-6f1c-1.partial","bytes":104857600}`. The names are `journal`, `makeFolder`, `makeFile`, `clone`, `copy`, `place`, `rename`, `trash`, `untrash`, `delete`, `setTags`. A point is `<n>`, right after call n (`0` is before the first), or `<n>+<bytes>`, inside copy n after that many bytes of it. At `--stop-after` the process ends itself with the signal KILL, so nothing is cleaned up or flushed. A point that does not exist is wrong use, and nothing runs.

**Exit codes.** 0: done, also when items were skipped and are listed. 1: refused, cancelled, or at least one item failed. 2: wrong use. 137: stopped by `--stop-after`. Outside `session` a run that pauses on a full disk is cancelled and ends with 1; inside `session` it stays paused and waits. `session` ends with 0 when every line was understood.

**Phase 4.** `compare <left> <right>` prints one line per name that is not equal, and one with the counts: `{"type":"difference","name":"a.txt","what":"onlyLeft"}`; `what` is `onlyLeft`, `onlyRight`, `differs` (with `newer`: `left`, `right` or `same`) or `unread`. New values of `action`: `sync` with `from`, `to` and `extras` (false when left out); `zip` with `items` and `to`; `extract` with `zip`, `items` (names in the zip, or null for "Unzip") and `to`. They give a plan, and `run` runs it. In a plan of a sync a step also has `why`: `new`, `changed`, `newerThere` or `extra`. New names of calls: `zipWrite` and `extract`, with `bytes`, so `--stop-after` and `pauseAt` work inside them.

**Phase 6.** The test program gets the command group `plugin`, with the plugins folder and `plugins.json` inside `state/`:

| Command | Does |
|---|---|
| `plugin list` | reads the plugins folder and prints per plugin its state, kinds, level and fingerprints, or why it is broken |
| `plugin approve <id>`, `plugin take-back <id>`, `plugin on <id>`, `plugin off <id>` | changes the yes and the state, as the Plugins tab does; exists only here, never in a release app |
| `plugin check <id> <tool> <request.json> <answer.json>` | checks an answer against its form and the rules of 5.10 for that request, and prints the plan with origin `plugin`, or the refusal with its code. Starts nothing |
| `plugin call <id> <tool> <request.json> [--profile-out <file>]` | starts the plugin through PluginHost with its level, its limits and its profile, and prints its answer, the plan that it gives, or its fault. `--profile-out` keeps a copy of the profile for the test |
| `plugin profile <id> <request.json>` | prints the profile that a start for this request would use, and starts nothing |

`session` also takes `{"do":"pluginCall","plugin":"<id>","tool":"...","request":{...}}`, so that the faults count over several lines and `--now` moves the 10 minutes. Paths in a request are relative to `--root`, as everywhere in 5.8; the plugin itself gets them absolute. Exit codes as above: 1 also for a fault or a refused answer.

### 5.9 Test build of the app (I9)

The suite drives a second app, `WerfTest.app`, made from the same source with the compile flag `WERF_TEST`. Everything of this section exists only there. The release app `Werf.app` holds none of it, and a check of the build searches its program for the names below (OWT-A02). `WerfTest.app` has its own bundle id, `be.nauta.werf.test`, and the same local signature.

**Start.** `WerfTest.app` takes one argument, `--test-folder <folder>`, and ends with code 2 without it. Everything is inside that folder:

| Path | Is |
|---|---|
| `home/` | the home folder that Werf shows, with `Downloads`, `Documents`, `Desktop` and `Applications` |
| `config/`, `state/` | the data folder and the state folder of 5.3. Empty means: Werf has never run |
| `.werf-test-trash` | the Trash of the start disk, as in 5.8 |
| `test.json` | what the app is told about the world. The test replaces it as a whole, by a rename; the app reads it at the start and again within 0.2 seconds after a change, and then writes `{"seen":"test"}` |
| `do.jsonl` | commands of the test, one JSON line each, added at the end while the app runs. Lines that are there at the start are ignored |
| `seen.jsonl` | what the app did, one JSON line each, written at once. The app adds to it and never empties it, also after a restart |

`test.json` and `do.jsonl` are also read while a menu, a dialog or a drag is open. The app keeps nothing in the defaults or the saved window state of macOS; that holds for the release app too, all it remembers is in 5.3. Werf refuses every change outside `--test-folder` and outside the disks that `test.json` names. Mouse, keys, menus and windows are always real; a test uses `do.jsonl` only for what its table names.

**`test.json`.** Every field may be left out; then the last column holds. Paths are absolute.

| Field | Means | Left out |
|---|---|---|
| `now` | the clock (UTC, ISO 8601), standing still until the test changes it. It drives dates, ages, the working time and the limits of 10 and 30 seconds. Drawing, joining of file events, the time that a message stays, the wait before a download for a preview and the second on a folded title are always real | the clock of the Mac |
| `timeZone` | such as `Europe/Brussels` | the zone of the Mac |
| `network` | `online` or `offline`; `offline` makes every download fail at once | `online` |
| `finder` | `{"readable": true, "favorites": [paths], "recent": [paths]}`, in place of Finder's own lists | readable, both lists empty |
| `cloud` | `[{"name", "folder", "available": true, "onlineOnly": [{"path", "bytes"}], "downloadSpeed": null}]`. A file in `onlineOnly` is reported as online only with that size, whatever is on disk. A folder in it has no list on this Mac, so the list of all subfolders leaves it out (US-63). A copy to another disk and `dragOut` download it; `downloadSpeed` is in bytes per second, `0` holds it, `null` is at once. When it is done the file counts as on the Mac | none |
| `disks` | `[{"name", "path", "kind", "indexed": true, "trash": true, "safeRename": true, "cannotKeep": [], "usedBy": null}]`. `path` is the mount point of a disk image that is really mounted, and macOS says which disk an item is on; the other fields go before what macOS reports. `kind` is `external` (section Devices), `shared` or `network` (both in section Shared; `network` gives no file events). `usedBy` names a program that keeps the disk from ejecting. Taking a disk out of the list is the same as ejecting it from outside. A disk that is not in the list is not shown | the start disk only |
| `search` | `{"mode": "fixed", "files": [{"path", "text"}]}`, `{"mode": "silent"}` (no answer) or `{"mode": "real"}` (Spotlight). `fixed` looks for the typed words in the text and the name of these files; name, kind and date come from the disk, and "the whole Mac" is all of these files. A search for a tag gives those of `files` that have the tag on disk; `words` is then the name of the tag | `fixed`, no files |
| `protected` | folders that answer as macOS does without Full Disk Access | none |
| `speed` | bytes per second of a copy between two disks; `0` holds it. A clone and a rename have no speed | full speed |
| `fullAfter` | `{"disk": name, "bytes": n}`: the disk is full after n more bytes, counted from the moment the field appears. Taking the field out gives room again | none |
| `inFront` | `false` makes Werf act as if another application is in front | the real state |
| `holdCounting` | folders whose size stays "counting" while they are in this list | none |
| `holdSaves` | files of 5.3, such as `settings`, whose changes stay unsaved while they are in this list | none |

For phase 2 (D25, A15), also in `test.json`:

| Field | Means | Left out |
|---|---|---|
| `realInput` | for the check of 6.5. `true`: every key and mouse click counts as real. `false`: every one counts as sent by a program. A press through the accessibility interface never counts as real, whatever this field says. A test changes the field between two steps | the mark of macOS counts |
| `programs` | `{"terminals": ["Terminal"], "claude": path or null}`: which external terminals are installed, and the stand-in for Claude Code | Terminal only, no Claude Code |
| `shell` | path of the shell of the user | `/bin/zsh` |
| `sessions` | the folder that stands for `~/.claude/sessions`. A folder that does not exist is an empty list; one that may not be listed (rights 000) cannot be read | an empty folder in the test folder |
| `sessionApps` | `{"4711": "Warp"}`: process id of a session to the name of its app, before the rule of 5.7 | the rule of 5.7 |
| `signedAs` | names that count as signed Claude Code in 6.4: the file name of the program, or of the script that an interpreter runs | none |

For phase 3 (A17), also in `test.json`:

| Field | Means | Left out |
|---|---|---|
| `cloud[].notUploaded` | paths that are on this Mac and not completely in the cloud yet | none |
| `cloud[].offers` | `["keep", "remove"]`: the actions this drive has | both |
| `cloud[].fails` | `[{"path", "action": "download" or "remove"}]`: the action on that file ends with an error of macOS | none |
| `appearance` | `{"dark": true, "accent": "#0A63D8"}`: what macOS says about light, dark and the accent colour | the state of the Mac |
| `finderTags` | `[{"name": "Red", "color": 6}]`, in place of the list of Finder. `color` is Finder's number: 0 none, 1 grey, 2 green, 3 purple, 4 blue, 5 yellow, 6 red, 7 orange | the seven colours of macOS |
| `metadata` | `{"<path>": {"kMDItemAcquisitionModel": "..."}}`, in place of what Spotlight knows of a file. With `indexed: false` on its disk there is nothing | Spotlight |

In the stand-in a removed download empties nothing on disk: the file counts as online only, and `seen.jsonl` says it. Tags are always written to the real file, and a test reads them there.

**The stand-in for Claude Code** belongs to the test, and does what the real one does:

- *In a tab:* Werf starts it as in 6.7. It switches marked paste on (`ESC[?2004h`) and writes its own session file, by a rename: `{"pid":4711,"sessionId":"s-1","cwd":"/x/home/Documents/A","name":"boat-shed","kind":"interactive","status":"idle","updatedAt":1766664000000}`. `status` is `busy`, `shell`, `idle` or `waiting`, the last with `"waitingFor":"permission prompt"`.
- *Outside Werf:* the test starts it itself, and names its app in `sessionApps`.
- *Calling Werf:* it starts `WerfTest.app/Contents/Helpers/WerfLink mcp` and `WerfLink hook` as its own children, without a shell, and sends the MCP messages and hook reports of 5.4 and 5.5. After its start it sends `SessionStart`.
- *Connecting:* `<stand-in> plugin ...` gets the arguments of 5.5; the test decides the exit code, or no answer.

Every program that `WerfTest.app` starts has `HOME=<test folder>/home` and `WERF_TEST_FOLDER=<test folder>`. A stand-in outside Werf gets both from the test. The WerfLink of the test build finds the socket through `WERF_TEST_FOLDER` (`<test folder>/state/link.sock`) and without it acts as if Werf is not running; the WerfLink of the release app does not know the name. The path of the test folder is at most 80 bytes, because macOS limits the path of a socket.

A person does the "Allow" of a session and the Enter on a plan once with a real key in the release app, because `realInput` leaves exactly that check out.

**Time in phase 2.** A step of `now` of an hour or more runs the hourly check of 5.3 within 1 second, and so does `wake`. The end times of sessions, the ages of versions and the 30 seconds of "Send to Claude" follow `now`. The 2 seconds of WerfLink, the 90 seconds of `show_plan` and the 30 seconds of the plugin commands are real.

While `now` is set, the working time of a run is the sum of the steps that `now` makes while the run works, also when `speed` is `0`.

**`do.jsonl`.** Each line has an `id`, and the app answers with `{"seen":"done","id":"1"}` or `{"seen":"error","id":"1","why":"..."}`. `done` comes when the command has been taken: for a drop, when the ghost files are shown, the run is in the queue or Werf has refused it, not when the run ends.

| Command | Does |
|---|---|
| `{"id":"1","do":"drop","from":"other","app":"Mail","items":[...],"onto":{...}}` | a drop from another application, through the same code as a real one. `from` is `finder` or `other`; `app` is the name for the messages. An item is `{"file": path}`, `{"promise": name, "content": text}`, `{"promise": name, "delivers": false}` (fails at once) or `{"url": address}`. `onto` is `{"pane": "left"}`, `{"place": name}` or `{"folder": path}` |
| `{"id":"2","do":"dragOut","into":folder,"reports":"move"}` | takes what the selected items of the active pane offer to another application, reads it into that folder, and reports the result `copy`, `move` or `none` to Werf |
| `{"id":"3","do":"logOut"}`, `"sleep"`, `"wake"` | the message that macOS sends at that moment |
| `{"id":"4","do":"killAtSave","file":"settings","point":"before"}` | ends the app with KILL at the next save of that file, `before` or `after` the new file takes its name |
| `{"id":"5","do":"state"}` | answers with the state, see below |

**`seen.jsonl`.** For the lines marked with * the app writes the line and does nothing else: nothing opens, starts, is sent or ejected, and macOS is never asked for a permission.

| Line | When |
|---|---|
| `{"seen":"opened","path":"...","with":null}` * | a file is opened; `with` is the app that the user picked |
| `{"seen":"started","path":"..."}` * | an app is started |
| `{"seen":"revealed","path":"..."}` * | "Show in Finder" |
| `{"seen":"share","paths":["..."]}` * | the share menu would open |
| `{"seen":"systemSetting","which":"fullDiskAccess"}` * | also `notifications` |
| `{"seen":"notification","text":"..."}` * | a notification |
| `{"seen":"ejected","disk":"..."}` * | the disk is ejected; Werf treats it as gone |
| `{"seen":"download","path":"...","result":"started"}` | then `done` or `failed` |
| `{"seen":"search","words":"...","query":"..."}` | a search; `query` is the exact question for Spotlight, also in `fixed` and `silent` |
| `{"seen":"connection","to":"..."}` | any network connection that Werf's own code starts |
| `{"seen":"time","what":"folderShown","ms":12}` | measured inside the app from the key or click to the drawn result; `what` is `scrollGap` (the longest time between two drawn frames of one scroll, written when it ends), `previewShown`, `viewShown`, `grouped`, `ready` (from the start of the process), `folderShown`, `selected`, `barShown`, `filterShown` or `ghostsShown` |
| `{"seen":"airDrop","paths":["..."]}` * | the AirDrop window would open |
| `{"seen":"openedIn","app":"Warp","path":"..."}` * | a folder is opened in an external terminal |
| `{"seen":"answer","session":"...","key":"ans.off"}` | a session gets an answer; `session` is the session id of the calling process, `key` the text key, or null when it succeeds |
| `{"seen":"removedDownload","path":"..."}` | "Remove Download" is done; `{"seen":"download",...}` also says when "Keep Offline" and a preview load something |
| `{"seen":"openedUrl","url":"..."}` * | a web address is given to the browser |
| `{"seen":"broughtForward","app":"Warp","tab":"..."}` | a click on a session elsewhere; `tab` is the address of its tab in Warp, or empty |
| `{"seen":"previewed","path":"...","by":"werf"}` | a preview is drawn; `by` is `werf` or `quickLook` |
| `{"seen":"ended"}` | the last line of a normal end |

**The state.** For checks that a screen reader cannot make. What a person can read on screen is checked through the accessibility interface.

```json
{ "seen": "done", "id": "5", "state": {
  "panes": { "left": { "shown": true, "active": true, "folder": "/x/home/Downloads",
      "tabs": [ { "folder": "/x/home/Downloads", "front": true } ], "width": 520, "strength": 100,
      "titleBold": true, "headerColoured": true, "pathHighlight": 3,
      "columns": ["name", "size", "changed", "kind"], "sort": { "column": "name", "ascending": true },
      "rows": 12, "selected": ["a.txt"] },
    "right": { "shown": false } },
  "window": { "width": 1400, "sidebar": true, "sidebarWidth": 200, "places": true,
    "dropLine": { "in": "favorites", "before": 2 } } } }
```

`strength` is the drawing of the pane in percent. `pathHighlight` is the number of the last, highlighted part of the path. `columns` uses the names of the `col.*` texts. `dropLine` is `null` when there is none, else `in` is `places` or `favorites`, and `before` the place in that row, from 1. A pane that is not shown has only `shown`. From phase 2 the state also has:

```json
{ "boat": { "items": [ { "path": "/x/a.txt", "byClaude": false, "missing": false } ], "bytes": 12, "step": 1 },
  "lower": { "shown": true, "height": 300, "halves": [ { "width": 600, "tabs": [
      { "kind": "terminal", "folder": "/x/home/Documents", "follows": true, "front": true,
        "program": null, "pid": 4712, "state": null, "screen": ["the lines in view"], "text": ["the last 200 lines"] } ] } ] },
  "sessions": [ { "name": "boat-shed", "folder": "/x/home/Documents/A", "app": "Warp", "state": "turn" } ] }
```

From phase 3 the state also has:

```json
{ "preview": { "area": true, "width": 320, "path": "/x/a.jpg", "shows": "picture", "selected": 1, "playing": false,
    "filmstrip": { "names": ["a.jpg", "b.jpg"], "marked": "a.jpg", "drawn": ["thumbnail", "icon"] },
    "compare": null },
  "info": { "path": "/x/a.jpg", "size": 5000000, "counting": false },
  "theme": { "name": "harbour", "dark": true, "ownPicture": false, "contrast": 4.6, "tokens": { "window": "#17222F" } },
  "folded": ["devices"], "rowHeight": 26 }
```

The object `preview` is about the area on the right; while it is hidden or not drawn, its `path` is null. `quickLook` is a second object with the same fields for the floating window, null when it is closed. `quickLookPanel` is the file that the window of macOS itself has, or null; macOS tells the end of that window up to 0.2 seconds late, so an end counts only for the look that the window has as its source (D38). With `page`, `code` or `text` each of them also has:

```json
{ "text": "all text that is drawn", "blocks": ["heading", "bold", "list", "table", "taskList", "code"],
  "colours": { "keyword": "#...", "text": "#...", "comment": "#..." },
  "pictures": [ { "name": "a.png", "drawn": true } ], "plain": false, "cut": false }
```

`blocks` names each kind of block that is drawn as such, once. `colours` is null without colours. The names in `theme.tokens` are those of THEME.md without `color.`. `shows` is `picture`, `page`, `code`, `text`, `quickLook`, `facts`, `folder`, `none` or `cannot`. `compare` holds the two paths while two files stand next to each other. `contrast` is the lowest value of all text drawn, measured on the pixels behind it, without grey controls, the contents of a terminal and the contents of a preview. Each entry of `panes.*` also has `view`, `group`, `groups` (titles with the names under them), `iconSize`, and for columns `columnsOpen` (the folders, from the left).

`step` is 0 to 5, one per picture of the boat (step 4, 7.2). `kind` is `terminal`, `claude`, and from phase 3 `preview` or `info`; these two have null for `folder`, `program`, `pid` and `state`, and `preview` also has the fields `path` and `shows` of the object below. `folder` is where the shell or Claude is now. `program` is the file name of the program in front of the shell, else `null`. `title` is the name on the tab. `call` is `asks`, `asksHere` (the user stands in that tab), `ready` or `null`; `glowMoves` tells whether the light of the tab moves, and is `null` without a light. `state` is a session state of 3.1, and also `ended` for a Claude tab whose Claude has ended; for a terminal it is `null`. `screen` is what is in view, also after scrolling. Each entry of `panes.*.tabs` also has `id`, `owner`, `sort` and `selected`.

**Names for the accessibility interface.** Every control has a visible or VoiceOver text from `texts.json` as its label, and an identifier. A test may rely on both.

- A control with a fixed text has the key of that text as its identifier, without `.aria`: `quit.finish`, `ghost.go`, `ghost.cancel`, `empty.go`, `trash.emptyButton`, `pane.pathMore`. A `cmd.*` or `tool.*` key stands in more than one place, so it gets the place in front: `toolbar:cmd.quickLook`, `toolbar:tool.hidden`, `menu:cmd.copyPath`, `context:cmd.copyPath`. A choice at one clash is `ghost.replace:<name>`, and the choice for all is `ghost.replace`.
- What stands in both panes gets the pane in front: `left:pane.pathMore`, `right:list`.
- The rest is in this table.

| Identifier | Element |
|---|---|
| `places`, `places:<n>` | the row, and its buttons from 1 |
| `sidebar`, `sidebar:<section>`, `sidebar:<section>:<n>`, `sidebar:<section>:<n>:eject` | sections are `favorites`, `cloud`, `devices`, `shared`, `sessions`, `recent`, `trash` |
| `left:list`, `left:row:<name>`, `left:tab:<n>`, `left:path:<n>`, `left:back`, `left:forward`, `left:column:<name>` | a pane and its parts, also with `right`. `path:<n>` counts all parts of the path, also those behind "more", which are then not there |
| `size`, `changed`, `created`, `added`, `kind`, `source`, `onlineOnly` | the parts inside a row |
| `flat.folder` | the folder of a file, in a row of the list of all subfolders (US-63) |
| `left:ghost:<name>` | a ghost file |
| `divider`, `sidebar.edge` | the parts that are dragged |
| `bar.field`, `bar.line:<n>`, `bar.scope`, `bar.kind`, `bar.date`, `bar.result:<n>` | the one bar: its field, its lines, the switch, the two menus, the results |
| `notice:<n>`, `message`, `status`, `queue`, `queue:<n>`, `moves`, `moves:<n>`, `quicklook`, `dialog` | the rest |
| `settings:<setting>` | a setting, with its name in `settings.json`; `settings:key:<command>` for a shortcut |

Phase 2:

| Identifier | Element |
|---|---|
| `boat`, `boat.picture`, `boat.load`, `boat.panel` | the boat as a whole (drop goes here), its picture, the line, the panel |
| `boat.item:<name>`, `boat.item:<name>:takeOff`, `boat.check:<name>` | a row in the panel, its button, a tick in D10 |
| `lower`, `lower.edge`, `lower.divider`, `lower.thirdEdge` | the lower area, its upper edge, the line between the first two panes, the edge of the third |
| `lower:left:tab:<n>`, with `:close` and `:pin`; `lower:left:new`, `lower:left:split`, `lower:left:content`, `lower:left:changes`, `lower:left:continue` | the parts of a half, also with `right` and `third`. With one half, it is `left` |
| `lower:<half>:tool.third` | the button of the third pane, in the last pane when there are two or three |
| `lower:left:quiet`, `lower:left:quiet:button`, `lower:left:quiet:close` | the quiet line of a half, its button and its close button |
| `sidebar:sessions:<n>` | a session |
| `notice:<n>:<text key>` | a button in a notice, such as `notice:1:allow.yes` |
| `ghost.plan.from`, `ghost.plan.to`, `ghost.plan.folder:<n>`, `ghost.plan.mark:<n>` | the parts of a plan of a session |
| `chg.which`, `chg.row:<name>`, with `:putBack`, `:mine` and `:old`; `chg.before`, `chg.now` | the changes view |
| `settings:always:<n>`, `settings:always:<n>:remove`, `settings:now:<n>`, `settings:now:<n>:takeBack` | the two lists of the fifth tab |
| `conn.title`, `dialog:commands`, `dialog:entries` | the title and the two parts of D11 |

Phase 3:

| Identifier | Element |
|---|---|
| `lower:<half>:preview`, with `.content` and `.film:<name>` | the Preview tab, what it shows, a thumbnail of the filmstrip. Since D45 a preview in the window stands only there, so the names below have `lower:<half>:` in front as well. In the state of 5.9 `preview.area` says whether one is in view |
| `preview:<text key>` | a button in the preview, such as `preview:look.download` |
| `info`, `info.value:<field>`, `info.copy:<field>`, `info.meta` | the Info tab: a value, its copy button, "All metadata". Fields: `size`, `created`, `changed`, `added`, `opened`, `kind`, `path`, `tags`, `rights`, and the names of Spotlight |
| `tagMarks`, `tags`, `kept` | parts inside a row, also inside `left:item:<name>` and an item of a column: the dots, the column Tags, the mark "stays on this Mac" |
| `left:view:<view>`, `left:arrange`, `left:iconSize` | the view control, the Arrange button and the slider for that pane; they stand in the toolbar and work on the active pane, so only the active pane has them |
| `left:item:<name>`, `left:column:<n>:item:<name>`, `left:group:<n>` | an item in the icons, one in column n, the title of a group. The list keeps `left:row:<name>` |
| `tags:<name>`, `tags.new` | a tag in the menu and the field for a new one |
| `sidebar:<section>:title` | the title that folds; `sidebar:tags:<n>` a tag |
| `sidebar:workspaces:<n>`, with `:fold`; `sidebar:workspaces:<n>:item:<m>` | a workspace and its pinned items |
| `settings:theme:<name>` | a theme |

A button with a fixed text has its text key as identifier, as above, in the half or notice it stands in when it can stand more than once. Real drags end on `boat`, `lower:<half>:content`, `lower:<half>:tab:<n>` or `sidebar:sessions:<n>`.

Rows that are scrolled out of view may be missing from the accessibility interface. A test then scrolls, or asks the state for the number of rows.

Phase 4. In `test.json`:

| Field | Means | Left out |
|---|---|---|
| `programs.git` | path of the git to use, also a stand-in, or null: not installed | the git of the Mac |
| `unreadable` | paths whose size and date cannot be read; for a folder, its list | none |
| `noCaseDisks` | names of disks that do not tell capitals apart, before what macOS says | what macOS says |
| `reduceMotion` | what macOS says about "Reduce motion" | the state of the Mac |

`speed` also holds the making and unpacking of a zip. New lines in `seen.jsonl`: `{"seen":"git","folder":"..."}` for every start of git, and the times `compared` and `zipShown`. The state also has:

```json
{ "compare": { "offered": true, "on": true, "hidden": 0,
    "marks": [ { "name": "a.txt", "what": "onlyLeft", "y": 212, "line": false } ] },
  "sync": { "from": "/x/home/A", "to": "/x/home/B", "extras": false,
    "new": 1, "changed": 1, "extra": 1, "newer": 0, "hidden": 0, "unread": [] },
  "lens": { "name": "size", "stays": false },
  "git": { "branch": "main", "deleted": 0, "why": null },
  "duck": ["left"] }
```

`compare` and `lens` are null when off, `sync` without such a plan. `why` is `none`, `missing`, `slow`, `failed` or `cloud`. `duck` holds `left`, `right`, `queue` and `status`, where one is drawn. Each entry of `panes.*` also has `zip` (null, or the path of the zip that is open; `folder` is then the place in it), `changedCount`, and `marks`: per row in view `{"name", "changed", "now", "claude", "git", "bar", "age", "strength"}`, `bar` from 0 to 1, `strength` in percent.

| Identifier | Element |
|---|---|
| `compare.button`, `compare.mark:<name>`, `compare.text` | the button on the divider, a mark, the text at a mark |
| `sync.toLeft`, `sync.toRight`, `sync.extra` | the two directions of D16, the switch in the ghost line |
| `lens:<name>` | a button in the status line: `size`, `age` or `git` |
| `git`, `mark` | parts inside a row: the word, the dot |
| `context:cmd.zip`, `context:cmd.unzip`, `boat.zip` | the actions |

Phase 6 (A21). In `test.json`:

| Field | Means | Left out |
|---|---|---|
| `sandbox` | `false`: Werf acts as if `/usr/bin/sandbox-exec` is missing, so no plugin starts | what the Mac has |
| `pluginTimes` | seconds in place of the limits of 5.10: `{"column": 2, "preview": 5, "source": 10, "action": 60, "idle": 30, "check": 5}`; each may be left out | the limits of 5.10 |
| `programs.qmd` | path of the stand-in for qmd, for qmd Search | qmd is not installed |

The plugins folder is `<test folder>/state/plugins`, as 5.3 gives it. A test that needs a plugin of the repository (5.10) puts it there with that plugin's own install step. The 10 minutes of the faults follow `now`; the times of `pluginTimes` are real.

**The made-up plugin** belongs to the test, as the stand-in for Claude Code does. It is one program, in any language, with a manifest that the test writes. It speaks the protocol of 5.10 and does what its arguments say:

| Argument | Does |
|---|---|
| `--answers <file>` | answers each tool with the answer that this file gives for it, as it stands, also when it is wrong |
| `--crash-after <n>` | ends itself with the signal KILL during call n |
| `--hang` | reads every call and never answers |
| `--slow <s>` | waits s seconds before each answer |
| `--leak <MB>` | grows by that many MB a second while it runs |
| `--large <MB>` | answers with a text of that size |
| `--callback` | sends Werf a request (`sampling/createMessage`, then `roots/list`) before it answers, and notes what came back |
| `--extra-tool <name>` | lists one more tool, which writes a mark file in its data folder when it is called |
| `--probe` | tries each check of the trial (`trial/plugin-sandbox/probe.py`) on the paths in its arguments, and writes `probe.json` in its own data folder: per check `ok` or `denied`, never contents |
| `--log-calls` | writes per call the tool and the paths it got to `calls.jsonl` in its own data folder |
| `--fork` | starts a copy of itself that keeps running and writes a mark file in the data folder each second; `probe.json` says whether the start was refused |
| `--fill <MB>` | writes that many MB a second into its own data folder, or into the fresh folder with `--fill-fresh` |

The test reads `probe.json` and `calls.jsonl` in `<test folder>/state/plugin-data/<id>/`. A stand-in for qmd is a program that answers the search of qmd Search with a fixed list of paths.

New lines in `seen.jsonl`:

| Line | When |
|---|---|
| `{"seen":"pluginStarted","plugin":"x","pid":4711,"level":"contained","sandboxed":true}` | a plugin process starts |
| `{"seen":"pluginCall","plugin":"x","tool":"werf.column.type","items":200,"ms":40}` | a call ends, with or without a fault |
| `{"seen":"pluginEnded","plugin":"x","why":"idle"}` | a process ends; `why` is `idle`, `answered` (started for one call, A18), `off`, `fault` or `quit` |
| `{"seen":"pluginFault","plugin":"x","code":"pluginTime"}` | a fault, with a code of 4.10 |

The state also has:

```json
{ "plugins": { "on": true, "sandbox": true, "timers": 0, "watches": 0,
    "list": [ { "id": "rename-pattern", "state": "waiting", "why": null,
      "level": "contained", "contents": false, "running": false, "pid": null,
      "memoryMB": null, "faults": 0 } ] } }
```

`state` is `waiting`, `on`, `off`, `suspended`, `changed`, `broken` or `noSandbox`, and `why` the code of 4.10 for the last three. `timers` and `watches` count the timers and file watches that Werf holds for plugins at that moment; a test checks that both are 0 when no plugin runs. `pid` lets a test look at the process itself; it is also the id of the plugin's process group, so a test can check that no process of the group is left. Each entry of `panes.*.marks` also has `plugin`: per plugin column `{"<id>.<name>": value or "waiting"}`.

| Identifier | Element |
|---|---|
| `settings:plugins`, `settings:plugin:<id>`, with `:switch`, `:approve`, `:takeBack` and `:show` | the Plugins tab, a row, its switch and its buttons |
| `dialog:approve`, `plug.ok.go` | D18 and its button |
| `bar.input` | the line of text that an action asks for |
| `context:plugin:<id>.<name>`, `menu:plugin:<id>.<name>` | an action in the right-click menu and in the menu bar |
| `left:column:plugin:<id>.<name>`, and `plugin:<id>.<name>` inside a row | a column of a plugin |
| `sidebar:plugin:<id>.<name>`, with `:title`, `:field`, `:again` and `:<n>` | a source, its title, its field, "Ask Again" and its items |
| `preview.by` | the line under a preview of a plugin |

### 5.10 Plugins (I10), phase 6

Approved 29 Dec 2026 (D33), for WRF-R100 to WRF-R117 (step 1, section 9). The design is that of [docs/proposal-plugins.md](../docs/proposal-plugins.md); the open choices are A18 to A21 in [QUESTIONS.md](QUESTIONS.md). How the parts work together is in 6.14.

**Folders.** All in the state folder of 5.3, so they are on this Mac only and not part of a restore (A19):

| Path | Content | Kept |
|---|---|---|
| `plugins/<id>/` | a plugin that the user put there: `plugin.json` and its program. Rights 0700, as the rest of the folder | until the user removes it |
| `plugin-data/<id>/` | the plugin's own data folder; a plugin writes nowhere else, besides a fresh folder and, for an open one, the folders of `writes` | until its plugin is gone; then removed at the next start |
| `plugin-fresh/<call>/` | the fresh folder of one call of an action that may answer with `files` | removed as soon as the plan has run or is cancelled, at a fault and at a quit; after a crash, at the next start, when everything here goes |
| `plugin-profiles/<call>.sb` | the sandbox profile of one start | while that process runs; at every start everything here goes |
| `plugins.json` | the yes, the state and the faults per plugin | always |

An id is 1 to 40 characters of `a` to `z`, `0` to `9` and `-`, and the folder of a plugin has the id as its name. Werf reads the plugins folder at start and each time the Plugins tab of the settings opens; there is no file watch on it (WRF-R102).

**The plugins of the repository** (WRF-R116, D33). Rename by Pattern, PDF Merge and Split, Note Facts and qmd Search are not part of the app. Each has its own folder `plugins/<id>/` in the repository, with its own build, its own tests and an install step that copies the built plugin into `plugins/<id>/` of the state folder, as a user would by hand. Their tests run each plugin against the protocol of this section with a small test host, `plugins/test-host`: it starts the plugin as PluginHost does (a contained one under the profile of 6.14), sends calls, and checks the answers against the forms of this section, kept as JSON Schema files in `plugins/protocol/` that the tests of PluginBook use too. So a plugin is changed and tested without a build of Werf, and Werf only finds it in the plugins folder.

**The host knows no plugin.** PluginBook and PluginHost are built once. A new or changed plugin needs no build of Werf; a build is needed only for a new kind, a new version of this protocol, or a change to the host itself.

**The manifest, `plugin.json`.**

```json
{ "format": "werf.plugin", "version": 1,
  "id": "rename-pattern", "name": "Rename by Pattern", "pluginVersion": "1.0.0",
  "program": "bin/rename-pattern", "arguments": [], "runtime": null,
  "level": "contained", "contents": false, "writes": [],
  "about": "Gives the selected items new names from a pattern that you type.",
  "kinds": [
    { "kind": "action", "name": "rename", "title": "Rename by Pattern…", "types": ["*"],
      "target": false, "asks": "New name", "answers": ["plan"] } ] }
```

| Field | Means | Rules |
|---|---|---|
| `format`, `version` | as in 5.3 | another format, or a newer version: broken |
| `id` | as above; the same as the name of the folder | a second plugin with the same id is broken |
| `name`, `pluginVersion`, `about` | shown on the approval screen and in the Plugins tab | at most 60, 20 and 300 characters; control and direction characters are shown visibly (NAT-18) |
| `program` | the program to start, relative to the plugin's folder | a regular file that exists and stays inside the folder, also after links are resolved |
| `arguments` | a list of texts | passed as a list, never through a shell |
| `runtime` | null, or `{"program": path, "folder": path}`: an interpreter, such as a Python installation, and the folder that holds it (trial) | absolute paths; `program` lies inside `folder`; `folder` is not the home folder, not the top of a disk, and holds none of Werf's folders. Werf then starts `runtime.program` with `program` and `arguments` |
| `level` | `contained`, also when left out, or `open` | |
| `contents` | `true`: it wants to read the items it is sent | counts only for `contained`; an open plugin reads anyway, and the approval screen says so |
| `writes` | for `open` only: the folders, besides its own, that it may write in, shown on the approval screen (S33) | at most 10 absolute paths, resolved; not the home folder, not the top of a disk, and none that holds or lies in Werf's folders or `~/.claude`; else broken, `badWrites`. A contained plugin with `writes` is broken too |
| `kinds` | 1 to 10 entries, below | each `name` once per kind; it is the tool `werf.<kind>.<name>` |

| Kind | Fields of its entry |
|---|---|
| `action` | `title` (the menu item, at most 40 characters), `types`, `target` (true: the folder of the other pane is sent), `asks` (null, or the label of one line of text, Q42), `answers` (some of `plan`, `files`, `text`; `cannot` is always allowed) |
| `column` | `title` (the column header), `types`, `value`: `text`, `number`, `date` or `bool` |
| `preview` | `types` |
| `source` | `title` (the title of the section), `asks` |

`types` is a list of name endings in small letters without the dot, such as `pdf` and `md`, and `folder` for folders, or `["*"]` for every item.

**Fingerprint.** `sha256:` and the hex of the SHA-256 of the bytes of `plugin.json`, and the same for the program file at its real path. When `runtime` is not null, also the same for `runtime.program` at its real path, and its version: the first line that `runtime.program --version` writes, at most 100 characters, read under the plugin's profile within 2 seconds at the yes and at the first start after each start of Werf (A20). The libraries that the runtime loads from its folder are not in it (9.1).

**`plugins.json`**, in the grammar of 5.3 with the kind `plugins`. One entry per plugin with a yes:

```json
{ "id": "rename-pattern", "changed": "2026-12-29T10:00:00Z",
  "state": "on", "manifest": "sha256:9f2c…", "program": "sha256:41ab…",
  "runtime": null, "runtimeVersion": null,
  "level": "contained", "contents": false, "approvedAt": "2026-12-29T10:00:00Z",
  "faults": ["2026-12-29T10:05:00Z"], "suspendedBy": null }
```

`state` is `on`, `off` or `suspended`; `faults` holds the times of the faults of the last 10 minutes; `suspendedBy` is the code of the fault that suspended it. `runtime` and `runtimeVersion` are null without a runtime. A plugin without an entry is waiting. An entry whose fingerprints differ from the files is "changed", and the plugin waits again. Werf also keeps its own record of each yes (the id and the fingerprints) with the user's last choices of 6.5 in the state folder; an entry that this record does not hold counts as no entry, and the plugin waits again (S35). Taking the yes back removes the entry. The default for a broken or missing file is no entry, so no plugin runs (OWT-A10).

New settings in `settings.json`: `pluginsOn` (true), `pluginMemoryMB` (300, from 100 to 2,000) and `pluginDataMB` (1,000, from 100 to 20,000). New kind in the log: `plugin`, with the fields `plugin` (the id) and `pluginKind`; `result` is `done`, `failed` or `refused`; the codes are those of 4.10. New codes of `security`: `pluginApproved`, `pluginTakenBack`, `pluginOn`, `pluginOff`. The line comes after the change, with `failed` when it did not work (D41).

**The protocol.** Werf is the MCP client, the plugin the server, over standard input and output, with the MCP Swift SDK (AD-14). Werf reads every message into fixed types, at most 4 MB (OWT-A08). After each start: `initialize`, in which Werf offers no capability (no sampling, no roots, no elicitation), then `tools/list` once, then `tools/call`. Werf asks one call at a time per process.

- A request from the plugin to Werf, whatever its method, gets the JSON-RPC error "method not found", and nothing else happens. Notifications from the plugin are ignored.
- A tool whose name the manifest does not name is ignored. A kind of the manifest whose tool is missing from `tools/list` is a fault `pluginForm`.
- What the plugin writes to standard error is read all the time while the process runs, on its own, and thrown away, never logged, so that a full pipe never blocks the plugin, its answers or its end.

Each answer is one MCP text content that holds JSON, as in 5.4. Every `cannot` may also hold `"access": "fullDisk"` or `"access": "files"`: the plugin could not read a folder that macOS protects, behind Full Disk Access or behind Files and Folders (WRF-R117). An item is `{path, name, size, modified, kind}` as in 5.4.

| Tool | Arguments | Answer |
|---|---|---|
| `werf.action.<name>` | `{"items": [item], "folder": "/x", "otherFolder": "/y" or null, "input": text or null, "fresh": path or null}`. `otherFolder` only when `target` is true; `fresh` only when `files` is in `answers` | `{"answer": "plan", "title": "...", "steps": [step]}`; `{"answer": "files", "files": [{"file": "a.pdf", "name": "Merged.pdf"}]}`; `{"answer": "text", "text": "..."}`; `{"answer": "cannot", "reason": "..."}` |
| `werf.column.<name>` | `{"items": [item]}`, at most 200 | `{"values": [{"path": "/x/a.md", "value": ...}]}`; a value of the type of the manifest, or null |
| `werf.preview.<name>` | `{"item": item}` | `{"shows": "text", "text": "..."}`; `{"shows": "markdown", "text": "..."}`; `{"shows": "png", "data": "<base64>"}`; `{"shows": "table", "columns": ["..."], "rows": [["..."]]}`; `{"shows": "cannot", "reason": "..."}` |
| `werf.source.<name>` | `{"input": text or null}` | `{"items": [{"path": "/x", "title": "..." or null}]}`; `{"answer": "cannot", "reason": "..."}` |

A step is one of 5.4 (`move`, `copy`, `rename`, `makeFolder`, `trash`), with absolute paths. In a `files` answer, `file` is the plain name of a regular file directly in the fresh folder, not a link, and `name` is a valid name without `/`. A text is at most 2,000 characters, a reason 300 and a title 100. A table has at most 50 columns and 2,000 rows. `data` must be a PNG (its first bytes say so). A date is a time as in 5.3, a `bool` is true or false.

**What PluginBook checks** on every answer, before anything is shown. A failure is a fault: `pluginForm` when the answer does not fit its form, `pluginRule` when it breaks a rule.

| Answer | Checks |
|---|---|
| any | it fits the schema of its tool; its `answer` or `shows` is one that the manifest allows |
| `plan` | at most 2,000 steps and 30 folders, as in 5.4. Each source is an item that Werf sent in this call. Each target lies directly in the folder of a sent item, in the folder of either pane, or in a folder that an earlier `makeFolder` step of the same plan makes in one of those (Q43). Links are resolved first (6.1, rule 6). Werf's own folders and `~/.claude` are refused (6.10). Names are valid on the receiving disk |
| `files` | each `file` exists in the fresh folder as a regular file; at most 2,000 files |
| column | each path is one that was sent; a path that was sent and is missing counts as null |
| source | at most 5,000 items, each an absolute path |

A plan that passes becomes a plan of origin `plugin`, of the same type as a plan from Claude (AD-04), with the plugin's id and name. A `files` answer becomes such a plan with steps `place`: `{"kind": "place", "from": "<fresh>/a.pdf", "to": "<folder of the active pane>/Merged.pdf"}`. A `place` is a move out of the fresh folder that never replaces, so a clash waits for a choice (WRF-R31); to another disk it is a copy, as in 6.2. Undo moves a placed item to the Trash, as an undo of a copy does.

**Limits** (WRF-R113). `pluginMemoryMB` is a setting; the others are fixed.

| Limit | Value |
|---|---|
| answer | 4 MB |
| time per call | column 2 s, preview 5 s, source 10 s (Q44), action 60 s; the first call after a start also gets the time of the start |
| items per call | 5,000; a column gets at most 200 |
| memory while it runs | 300 MB, checked every 5 seconds, for all processes of its group (6.14) |
| disk | its data folder `pluginDataMB` (1 GB), and 500 MB for the fresh folder of one call; checked with the memory every 5 seconds, after each answer, and for the data folder before a start |
| idle | 30 seconds without a call, then the process is ended |
| faults | the third in 10 minutes suspends the plugin |

## 6. Mechanisms

### 6.1 One path for every file change

Rules that the core enforces, so no screen can go around them:

1. Only `OperationQueue` may call the changing operations of I1. The app and WerfLink have no access to them.
2. The queue takes only an accepted plan. Accepting needs a `UserGesture`, a value that only the app's own key and mouse handling makes. No message of I5 leads to one.
3. Whether ghost files are shown is decided by the planner from origin, clashes and count (WRF-R73), not by the screen. When they are needed after a drop on a place or a folder in the sidebar that is not in view, that folder opens in a new tab in the other pane, and a hidden second pane comes back first (WRF-R06).
4. Fingerprints are checked when a plan is opened, at Enter, and just before each item.
5. Reading contents, thumbnails and compare never download; a copy may, and the ghost files or the progress say how much.
6. Before any check the core resolves links in the folder of the source and of the target, and takes the names as the disk spells them. Refusals, limits and the mark "leaves the Mac" count for that real place, and the ghost files show it. Just before each item the queue checks that the target folder is still the same one.

The queue has two lanes. Long work (copies to another disk, zips) runs one item at a time. Quick work on one disk (rename, new folder, Trash, move, clone) does not wait behind it, unless their folders overlap.

### 6.2 No lost files (WRF-R30 to WRF-R32, WRF-R50, NAT-06)

| Change | Order of work |
|---|---|
| Copy | copy to `.werf-<run>-<n>.partial` in the target folder; compare size and source fingerprint; give the final name without replacing |
| Move on the same disk | one rename that never replaces |
| Move to another disk | copy as above and flush to disk. While it copies, Werf remembers the fingerprint of every file, also inside a folder. Then it reads the source again and deletes only files that were copied and are unchanged, one by one, and a folder only when it is empty. What is new or changed stays, and the item ends as `failed` with the reason |
| Replace with a Trash | copy to the temporary name and flush to disk; check that the item in the target is still the one the user saw; old item to the Trash; a journal line with its place there; final name |
| Replace without a Trash | copy to the temporary name and flush to disk; the same check; old item to a second temporary name; final name; delete the old one. The warning came before (V1). Putting back (WRF-R84) and plans from Claude (a request, a recipe or a session) never replace here; a sync may |
| Move on the same disk that replaces | the same check; old item to the Trash or to a second temporary name; one rename of the source; delete the old one when there is no Trash |
| Merge two folders | one step per item inside; the two folders themselves stay. The planner reads both trees first, so every clash inside is in the plan before Enter. When the merge is a move, a source folder is removed only when it is empty; otherwise it stays and is listed. Undo makes removed folders again, with the dates and tags they had; the journal keeps those before a folder is removed (D22) |
| Replace a folder, or by a folder | as a replace with a Trash: the old folder goes to the Trash as one item, so undo brings it back (D21). Not offered on a disk without a Trash. Refused when the source lies inside the item that would be replaced |
| Trash | macOS moves it and says where it is now |

On the same APFS disk a copy is a clone, file by file: it is there at once and has no halfway. On another disk it is a copy in blocks.

When the target disk could not keep tags, rights or other attributes of an item, the item still counts as copied: a move deletes the source, and the notice at the end of the run says what was lost. Rights that the disk cannot keep are not named, and are not in `notKept` (D22). A link that cannot be made on the target ends as `failed` with the reason `cannotKeep`, and stays at its old place (D21). Changes are made through macOS file coordination (NAT-06), so that cloud drives and other apps are told; an item that stays blocked for 30 seconds fails with a reason. Where a disk cannot rename without replacing, which can be so on network disks and older formats, Werf checks the name just before; a small gap remains (section 9).

Recovery after a crash, per item that started and did not end:

| Found on disk | Werf does |
|---|---|
| Temporary file, and there is no old item or it is still in its place | removes the temporary file; source is intact |
| Temporary file complete, old item already in the Trash or under its second temporary name | gives the final name; if that fails, puts the old item back. When the journal does not name its place in the Trash yet, Werf finds it there by file id |
| No temporary file, source still there, target name free, old item in the Trash or under its second temporary name | puts the old item back |
| The item under the final name is the one of this run, old item still under its second temporary name | deletes the old item, as the user chose |
| Another item has the final name, old item still under its second temporary name | deletes and replaces nothing, and names both items with their place |
| Final name in place, source still there (move) | keeps both and says so |
| Temporary folder for items from another application (6.12) | removes it and says which items did not arrive; the other application still has them |
| Anything else | touches nothing and names the item |

Whether an item is the one of this run is checked with the fingerprint in the journal; when that is not certain, it counts as another item. For that the journal has, within one item, a line with the fingerprint of the finished temporary copy before it gets its final name, and a line with the new place of the old item. The second temporary name is `.werf-<run>-<n>.old`, so it is never taken for a copy. On exFAT an empty file gets another file id at a rename (T5); there an empty file is known by its name, size and date.

Recovery can be stopped and run again at any point, and ends in the same state. An undo and a "Put back" are runs with their own journal and their own entry in the list of recent moves (D22), and the same table holds for them: a step that had started is finished or taken back, the steps after it are not done, and the items are named. The same two rows hold when another program takes the name while a run goes on. Werf removes only temporary files that its own journal names. Each journal line is flushed before the change it announces.

Undo makes a reverse plan from the journal and checks the fingerprints first. An item that changed, or whose old place is taken, stays where it is and is listed; the others go back (D21). The undo step is then used up. When no item can go back, nothing changes and Werf says why. Undo of a copy on a volume without a Trash deletes for good, after the confirmation of WRF-R27. There it works as after a move to another disk: it deletes only files that Werf copied and that are unchanged, one by one, and a folder only when it is empty. What is new or changed stays and is listed. For this the journal keeps the fingerprint of every copied file, also inside a folder. It lives in memory for the session; the journal is not used for undo after a restart (Q13). "Put back" from the list of recent moves makes the same kind of reverse plan, always shows ghost files, and checks the fingerprints again. On a volume without a Trash it deletes and replaces nothing: a copy stays there, and Werf says so.

### 6.3 Seeing changes from outside (NAT-07, NAT-12)

macOS file events cover open folders, the data folder, the sessions folder and Finder's list (S12). Events are joined for 0.2 seconds. Network disks are read again when the pane becomes active and after wake. There is no polling. On exFAT and FAT macOS keeps tags and other attributes in a hidden file `._name`; while `name` is there, that file is not shown as an item, is not counted, and macOS moves and deletes it along (D22). The end of a session is seen as the end of its process. Marks of WRF-R75 compare the item's dates (modified, added) with the last visit, so no list of old contents is kept.

"Claude is writing" is shown when a hook report names the folder, or when the session list says `working` for a session in that folder.

### 6.4 Who may use the connection (WRF-R82, V10, OWT-A01)

| Check | How | What it proves |
|---|---|---|
| Same user | folder rights 0700; macOS reports the user of the caller | no other user of the Mac |
| Our helper | macOS reports the caller's process; its signature must be Werf's own | the caller is WerfLink |
| Claude Code | the process above the helper is signed by Anthropic as Claude Code; process id and start time are noted. `CLAUDE_PID` is not used: it names the outer session when one session starts another | a real session, not a script that sets the values of S8 |
| Which session | the process id leads to its session file or, when newer, to the last hook report of that process. The id in `hello` is only a hint: it stays the old one after `/clear` | name and folder in the notice are right |
| In a Werf tab | the process comes from the shell of a tab, with no other Claude Code in between | the user opened it |

The first two failing: refused. The third or fourth failing: shown as "unknown program" with its process name; the user may still say yes. The yes belongs to the running Claude Code, its process id with start time, and ends with it. A new conversation with `/clear` does not end it. "Always allow for this folder" gives the yes to a session that passes all checks above and started in exactly that folder; an unknown program never gets it. The start folder is the `cwd` of the `SessionStart` report with source `startup` or `resume` from that process. Without such a report, for example because Werf was closed then, the user is asked as usual; the `cwd` of the session file is not enough. All this stops a program that asks openly, not one that the user runs with the same rights and that means harm (section 9).

### 6.5 Only the user's own Enter (WRF-R83)

macOS marks a key press that a program sent. For a plan of origin `session`, Werf accepts only a real key press or click without that mark. A marked one, or a press on "Run" with no key or click behind it, as an access tool does, is refused, and Werf says why (A4). A setting, off at the start, allows both for screen sharing and access tools. The same check guards the yes to a session, the folders that are always allowed, the yes to contents, and the settings that widen access: this setting itself, the connection, and Werf's access for terminal programs. So these are switched on at the Mac itself, not through screen sharing.

These values are in files that another program can edit (5.3). Werf keeps in its state folder what the user last chose. When a file gives more access than that, also after a restore, Werf keeps the safe value and asks once. A change to the safe side counts at once. This is a barrier, not a lock; the test S13 comes first.

### 6.6 Keeping what a session changes (WRF-R84)

| Case | What Werf keeps |
|---|---|
| A plan from a session ran in Werf | no extra copy. When the run ends, its moves, renames, new folders and items that went to the Trash are added to the list as `reported`, with old and new place. Putting back uses these, also after a restart. When the Trash was emptied, the item is only listed |
| Claude edits or writes a file | a copy from just before, made by WerfLink (5.5): a clone on the same disk, else a plain copy, up to 100 MB |
| Claude runs a command (A1) | a clone of the session's folder just before. After the command Werf compares sizes and dates, keeps only the items that were changed or deleted, up to 100 MB each, and removes the rest |
| Nothing changed during the command | Werf always compares the folder with its list, because a missed file event would hide a deleted file, and then throws the clone away (D28) |
| No report after the tool, for example when the user refused the permission | at the end of the turn or session Werf compares, keeps the copy when something changed and removes it when not |

Clones share their disk space with the original until one of them changes. Commands that run at the same moment in one folder share one clone. No folder clone is made when the folder is the home folder or a disk's top folder, holds more than 20,000 items, lies in a cloud drive or on another disk than the state folder; then the command's effects are only listed, and Werf says so in a quiet line when the session starts. In a folder above 20,000 items one part is still cloned: the nearest Git repository around the folder that the command works in, when it lies in the session's folder and has none of these faults itself. The command works in the folder of the hook's `cwd`, or in the one of a plain `cd` at its beginning; nothing that the shell has to work out is guessed. The whole folder is listed at the same time, and what was listed for the repository is not listed twice (D47). Above 150,000 items, for the home folder and for a disk that needs Full Disk Access while Werf does not have it, they are not listed either (D28). The folder clone is a setting, on at the start; switched off, the same line shows (D12). Changes found through a command are marked "probably this session", because another program can write in the same moments.

Recorded is every session whose hooks reach Werf while `claudeOn` is on, whether it is allowed to look or not: it learns nothing from it, and the user can put its changes back. While the switch is off, nothing is recorded.

A list of changes that cannot be read, in whole or in part, is never taken for an empty one. The unreadable part is set aside and no version is removed while it is there. A later start that can read it brings its changes back; past the age of a version it goes, with the copies that only it names (D29). A list that cannot be written is written again at the next change and when Werf ends.

At 1 GB the oldest versions go first. A final delete in Werf also removes the versions of that item and of everything below a deleted folder, found by path and by file id. This works for "Delete now" and "Empty" in Werf, not for Finder.

The changes view shows the differences of a text file line by line. The core works them out for files up to 1 MB; a larger file is listed without them.

### 6.7 Terminal (WRF-R13 to WRF-R15, WRF-R89)

| Topic | Design |
|---|---|
| Component | SwiftTerm (MIT), a view for AppKit, behind one type of our own. ADR-002. Werf sets its text and background colours from the theme; without that Claude Code's text was too light |
| Start | WerfLink starts the user's login shell in the tab without passing on Werf's Full Disk Access (A3) |
| Follow | Werf's start file for zsh loads the user's own files and then a small listener. The shell itself checks that its line is empty and changes folder. The path travels as data and is never typed or run (T1). In another shell than zsh, following is off and says so |
| When a tab follows | only at the moment that the folder of the active pane changes, also by going to the other pane or tab. Opening Werf, opening a tab and restoring tabs move no tab. A pinned tab never follows |
| Claude tab | `<shell> -l -i -c 'exec <claude> --session-id <uuid> --plugin-dir <plugin>'`, in the folder of the tab; "Continue" has `--resume <latest id>` in place of `--session-id`. Because of `exec` no shell is left when Claude ends: the tab then says so, and nothing can be typed or dropped into it. Werf notes the new id after `/clear`, so that a restart resumes the latest conversation. After a restart the tab in front of a half that is shown resumes by itself, the others when they come in front; after a closed tab that waits 0.7 seconds. `ended` with a tab in `window.json` says that Claude had ended, and then only the button resumes (D39) |
| Order of tabs | a drag inside Werf with a type of its own on the pasteboard (`be.nauta.werf.lowerTab`, `be.nauta.werf.paneTab`) and the id of the tab; the nearest gap between two tabs decides. The process and its screen move along (D39) |
| Tooltips | `NSInitialToolTipDelay` is 400 in the defaults that Werf registers, so a value of the user's own goes first. The name is not in Apple's documentation: without it the time of macOS, 1.5 seconds, comes back and nothing breaks (D39) |
| Link into an asked folder | Werf may not look at the folder, so the icon is that of a link to a folder (macOS gives it for `/etc`) when the link leads to the asked folder itself. That is known by name. A link to something inside it keeps the general icon (D39) |
| Dropped paths | absolute, each in single quotes (a `'` as `'\''`), joined by one space, without a line end; the same form in a terminal, at Claude and when copied. Sent as a marked paste (bracketed paste). In a Claude tab only when the program has switched marked paste on and the state is `working` or `turn`; else, also when the state is `unknown`, copied. In a terminal tab only while no program runs in front of the shell; else copied. A name with control characters is always copied, never pasted |
| Pasted text | loses every control character except tabs and line ends, so it cannot end the marked paste by itself and run what follows (D29) |
| Pasted files and images | in this order: files on the clipboard go in as dropped paths; else text; else an image. For an image Werf sends the key Ctrl-V, with which Claude Code reads the clipboard itself, and only to a tab with a Claude session. A copied text that also has a picture of itself is pasted as text (D36) |
| Name of a tab | the user's own name; else for a Claude tab the last `name` of its session file; else `low.claudeTab`, or for a terminal the program, else the folder. Both names stand with the tab in `window.json` as `name` and `sessionName`: one line, at most 80 characters, no control characters (D36) |
| A tab that calls | `asks` in the state of the session: a light over the tab, from dim to bright in 1.2 seconds and back, moved by macOS (Core Animation) and not by a timer of Werf. `ready`: the state went from `working` or `asks` to `turn` while the tab was not in front in a lower area that is shown; it ends when the tab comes in view or works again, and is not kept after a restart (D37) |
| Used last | the Claude tab that last had the keyboard; a tab that never had it counts from when it was opened |
| Memory | 10,000 lines per tab, a setting |

### 6.8 Previews

Quick Look gives previews and thumbnails. Before any call Werf checks the cloud state; for an online only file it asks for the file's icon, not a thumbnail. Markdown is drawn as text by Werf itself: pictures from the web are not loaded and HTML is shown as text, so a preview sends nothing (WRF-R53). An SVG picture is drawn by Werf with `NSImage`, never by Quick Look, which loaded a picture and a style from the web for one (tested on 26 Dec 2026, 9.2); that holds for its thumbnail too. A web page file and a mail file are shown as text by Werf: Quick Look loaded parts of a web page from the web, and for a mail it is not certain (tested, 9.2). Code is coloured up to 1 MB; larger files are shown plain. Zip entries are unpacked to `preview/` (5.3) for the preview, up to 100 MB; a path that points out of the zip is refused.

**Zip files, phase 4.** One type of Werf stands before ZIPFoundation 0.9.21, with these rules (tested, 9.2):

- The package skips protected items and ends its list there without an error. So Werf first reads the number of items and the flags in the directory of the zip itself. One protected item makes the whole zip `zipProtected`; another number than the list gives makes it `zipDamaged`.
- The package takes the dates of a zip as UTC. A zip holds the time on the clock of the Mac that made it, so Werf reads them in the zone of this Mac, and writes them so.
- The package gives names as they stand in the zip, also `../` and whole paths. Werf refuses a name with a part `..`, one that starts with `/`, and a link whose target lies outside the new folder. It makes a link last, and never writes through one.
- `__MACOSX` and `._name` are left out. The right to run a program is kept.
- Making a zip writes to a temporary name and checks the fingerprint of every source at the end; then it gets its name (6.2). "Unzip" does the same with a folder, which appears when it is complete. Undo removes only what is unchanged.

**Making folders the same, phase 4.** The planner reads both trees first, without following links, and matches names by the rule of the receiving disk (capitals, and one Unicode form). At Enter it checks that the source folder is still the same one on the same disk; if not, nothing runs. An extra item goes to the Trash only if just before that the source folder can be read and still has no item with that name. A folder that could not be read is left alone on both sides. Extra items go last, after all copies have succeeded or were listed.

### 6.9 Clock, secrets, log, entitlements

| Rule | Applied as |
|---|---|
| NAT-09 | one `Clock` in the core. Dates are moments in UTC; only the display uses the time zone. Fades and marks store their end time. Working time of the queue does not count sleep |
| NAT-10 | outside the sandbox, hardened runtime on, no entitlement in the first build; each one that a test shows to be needed is listed here with its reason |
| NAT-11 | Werf holds no secret of its own; Claude Code keeps its own login. macOS logging with privacy marks, plus the log folder of 5.3, which "Share log" exports |
| NAT-17 | macOS 26.0 or later (D51); signed on this Mac with one fixed local certificate, so that Full Disk Access should survive a rebuild |
| NAT-18 | everything from sessions, answers, git, Spotlight and file names is checked data; control and direction characters in names are shown visibly |
| NAT-19 | a theme is one set of design tokens (step 4) |
| Notifications (WRF-R30) | through macOS, on this Mac only: the number of items, no names or paths. macOS asks the user the first time a long run starts; after a no, Werf stays silent and the settings say so |

The log of macOS gets the same events as the log folder: subsystem is the bundle id (`be.nauta.werf`, for the test build `be.nauta.werf.test`), category the `kind` of 5.3, level default, all of it public: `kind=move result=failed code=diskFull count=1`. No names or paths.

Security events are logged with a code: call refused, permission given or taken back, marked Enter refused, content permission given (OWT-A09).

### 6.10 Abuse cases (OWT-A06, WRF-R52)

| Attempt | What stops it |
|---|---|
| Text in a file or a file name tells Claude to act | no tools in I6; numbers instead of paths; the user's Enter |
| A session sends a plan just as the user presses Enter | a plan waits as a notice; Enter keeps its meaning |
| A plan is changed after the user saw it | plans are fixed; items are checked again |
| A plan moves things into Werf's own folders or `~/.claude` | refused by the core |
| A plan targets a hidden folder or the Library, where programs start things | allowed, with a clear mark in the ghost files |
| A script connects and claims to be Claude | 6.4 |
| A program presses Enter, or "Run" through the accessibility interface | 6.5 |
| A session edits Werf's settings or permissions file | the safe value stays and Werf asks once (6.5); see also 9.1 |
| A program reports a made-up change, to get a copy of a file that it may not read | WerfLink copies with the rights of that program (5.5) |
| A secret file goes along with a request | the list `.env*`, `*.pem`, `*.key`, `*.p12`, `id_*`, `*.kdbx`, `.netrc`, `.ssh`, `.aws`, `.gnupg`, `.claude`, `credentials*` (a setting); and all hidden files. They go only when the content question names them |
| A folder link leads out of the folder | links are not followed in listing for Claude, compare, sizes and folder copies; for a source or target the real place is checked and shown (6.1, rule 6) |
| A zip holds a path or a link that points out of it | refused, for the preview and for copying out |
| A session puts a private file on the stack between the user's own items | it is named before every stack action, and the user can leave it out (WRF-R26) |
| A session or another program puts an address or a program in `workspaces.json` | an address that does not start with http:// or https:// is never opened and shows as missing. Werf keeps a fingerprint (SHA-256) of the target of every pinned item that the user added in Werf, in `access.json`. For a tab that is its kind, conversation and folder, and opening a workspace asks as well. An item without one opens only after D15, which shows its whole path or address; "Open All" then asks for each such item in one list, however few items there are |
| A repository's settings make git run a program | per call: `core.fsmonitor=false`, `core.hooksPath=/dev/null`, and for every filter in the settings an empty `clean` and `process` and `required=false`. The names are read first with `git config --name-only --includes -z --get-regexp '^filter\.'`, which runs nothing (tested, 9.2) |
| A zip lies about the size of an item | unpacking stops at the size that the zip names, and the partial file goes |
| An item from a downloaded zip starts without a check of macOS | the quarantine mark of the zip goes on everything that comes out of it, also for a preview |
| A link on the receiving side of a sync leads elsewhere | it is a clash; nothing is written or moved to the Trash through it |

### 6.11 Closing and quitting (A13, D8)

| Moment | Werf does |
|---|---|
| The window closes | hides it; the queue, terminals, connection and recording go on |
| Quit, nothing runs | answers `cancelled` to sessions with a waiting plan, saves the window state, closes the journal, removes copies that are in use and the socket, ends |
| Quit, something runs | delays the end and shows one dialog. It lists the queue, each terminal tab with a program in front of its shell, and each Claude tab that is `working` or `asks`; one that is `unknown` counts as working. The rule for programs is not for Claude tabs, so an idle one is no reason to ask. Closing a tab (D9) goes by the same rules |
| Finish the copies and then quit | takes no new work, lets a paused run go on, ends when the queue is empty; a run that pauses on a full disk brings the dialog back |
| Quit now | stops the queue as a cancel does (6.2); answers `cancelled` to sessions with a waiting plan; sends the programs in the tabs a hang-up, waits 5 seconds, then ends them; removes copies that are in use |
| Log out, restart or shut down | the same dialog; without an answer macOS cancels the log out or stops Werf, and the next start recovers (4.2) |

Which program runs in front is read from the terminal itself, not guessed from the screen. Sessions outside Werf are not named: they go on, and WerfLink ends normally when the socket is gone (5.5).

### 6.12 Dragging with other applications (WRF-R91)

| Direction | Design |
|---|---|
| Out | the pane offers the file itself through the macOS drag, for copying and for moving. The other application chooses; Finder moves on the same disk. Werf itself never deletes the item after a drag, and never lists it as moved, whatever the other application reports. What another application did is not in Werf's undo |
| Out, online only | the plain file is offered, and macOS downloads it when the other application reads it. Werf watches the cloud state and shows that it is busy, or that the download failed. A promised file is not used: a browser refuses it (S3) |
| In, a file from Finder | a normal plan with the rule of WRF-R06, through 6.1. Finder adds the type `com.apple.finder.node`, and Chrome does not; without that type the next row holds |
| In, a file from any other application, or when the origin is not certain | always a copy, through 6.1. The original is never moved or deleted |
| In, something that is not a file yet (a mail attachment, a picture in a browser) | the queue starts a run and makes a temporary folder on the target disk, named in the journal before it is made. The other application writes only there. Then the items get their final place through 6.1. The folder is removed at the end, at a cancel and by recovery. Of a name only the last part is used, without control and direction characters. A download mark of macOS stays on the file |

Tested with Finder and Chrome (9.2); a mail application is not tested. A drop with a name clash follows WRF-R06 and WRF-R31. A web address without a file is refused, and Werf says so.

**Copy and paste (WRF-R67).** Werf puts the files on the clipboard of macOS and reads files from it. A paste of something that another application put there is a copy through 6.1. A cut is known inside Werf only; it ends when the clipboard changes.

### 6.13 Disks and the Trash (WRF-R28, WRF-R66)

| Point | Design |
|---|---|
| Eject | macOS ejects the disk. Werf first closes its own file events on it. The queue refuses while a run or a waiting plan uses that disk. When another program uses it, macOS says so and Werf shows that |
| Look in the Trash | one list of the items in the Trash folders of all connected disks and of iCloud Drive. No new files, renames or pastes there |
| Bring back by dragging | a plan of kind move through 6.1, with undo. Putting back in one step stays with Cmd-Z and the list of recent moves |

### 6.14 Plugins (WRF-R100 to WRF-R117), phase 6

Approved 29 Dec 2026 (D33). The formats are in 5.10.

| Part | Does | Does not |
|---|---|---|
| `PluginBook`, an actor in WerfCore | reads manifests and fingerprints that PluginHost gives it; keeps the states, the yes and the faults (`plugins.json` through I2); applies the rules of WRF-R104 and WRF-R112 to what may be sent; checks every answer (5.10); turns `plan` and `files` answers into plans of origin `plugin`; keeps the cache of the columns. Testable without a Mac (NAT-04) | start a process, read a file, or draw anything |
| `PluginHost`, in WerfSystem | reads the plugins folder and computes the fingerprints; starts and ends processes and their groups; writes the sandbox profile of each start; watches time, memory and disk; makes and removes fresh folders; at start, checks that a sandbox profile can be used | decide whether a plugin may run, or what an answer means |
| Werf app | the actions in the menus and the one bar, the line of text, the columns, the preview, the sidebar sections, D18 and the Plugins tab (step 4); notices | hold a rule of its own |
| werfcore-test | the `plugin` commands of 5.8 | anything outside `--root` |

The plugin is the only new process. It is a child of Werf, never of WerfLink, and has no way to reach Werf other than its own answers.

**States** of a plugin (WRF-R102, WRF-R103, WRF-R105, WRF-R113):

```mermaid
stateDiagram-v2
  [*] --> found: folder read at start or when the Plugins tab opens
  found --> waiting: manifest valid, no yes
  found --> broken: manifest wrong or program missing
  broken --> found: read again
  waiting --> on: user's own yes (6.5)
  on --> off: user switches it off
  off --> on: user switches it on (6.5)
  on --> suspended: third fault in 10 minutes
  suspended --> on: user switches it on again (6.5)
  on --> changed: fingerprint differs before a start
  off --> changed: fingerprint differs when read
  changed --> on: user's own yes again
  on --> waiting: user takes the yes back
  off --> waiting: user takes the yes back
  waiting --> [*]: folder gone
```

While a plugin is `on`, its process has its own small cycle: `idle` (no process), `starting`, `running`, `ending`. A process exists only between a call and the end of its idle time.

**What starts a process.** Only a call that the user's action needs: the action that the user picks, a column that is switched on and has rows in view, a preview of a selected file of one of its types, a source section that the user unfolds or asks again. Nothing starts at the start of Werf, at a timer, or because a file changed. While no plugin process runs, Werf holds no timer and no file watch for plugins (WRF-R115).

**A start**, in this order:

1. PluginBook says that the plugin is `on`. PluginHost computes both fingerprints again; when they differ from the yes, nothing starts and the plugin is `changed` (WRF-R103).
2. For every plugin, PluginHost writes its profile (below) to `plugin-profiles/<call>.sb`. When the check at start found no sandbox, nothing starts: `noSandbox`. A data folder above `pluginDataMB` is a fault `pluginDisk`, and nothing starts.
3. PluginHost starts the program the way 6.7 starts a shell, so that it does not get Werf's Full Disk Access (A3, Q41), and in a process group of its own (`POSIX_SPAWN_SETPGROUP`). Every plugin starts as `/usr/bin/sandbox-exec -f <profile> -D PLUGIN=<folder> -D PROGRAM=<real path of the program> -D RUNTIME=<runtime folder, or the plugin folder> -D RUNTIME_PROGRAM=<real path of the runtime program, or the program> -D OWN=<plugin-data/id> -D FRESH=<fresh folder, or a path that does not exist> <runtime program, when there is one> <program> <arguments>`. `sandbox-exec` puts the profile in place and then replaces itself with the program, so the process that Werf started is the plugin itself; its process id is also the id of its group. The environment holds only `HOME` (the data folder for a contained plugin, the user's home for an open one), `TMPDIR` (inside the data folder for a contained one), `PATH=/usr/bin:/bin`, `LANG` and `WERF_PLUGIN_DATA`. The working folder is the data folder.
4. `initialize`, `tools/list`, then the call (5.10).

**Which processes stay.** An open plugin, and a contained one without contents, stays until 30 seconds after its last call. A contained plugin with contents is started for each call, with the items of that call in its profile, and is ended after the answer (A18): a profile cannot grow while the program runs (trial).

**Ending.** Werf closes the standard input, waits 2 seconds, then sends TERM to the whole process group, and after 2 more seconds KILL to the group. The same at idle, off, a fault and a quit, so no process that the plugin started is left. While a process runs, one timer of 5 seconds checks the memory (the sum of the footprints that macOS reports for the processes of the group), the disk use of its data and fresh folder, and its idle time; the timer ends with the last process.

**The profiles.** A contained plugin runs under `trial/plugin-sandbox/contained-r2.sb`: the profile of the trial, tightened after the review 06-r1 and again after the check of 30 Dec 2026 (D42); an open one under `trial/plugin-sandbox/open-r1.sb` (S33). Both were tried with the probes and hold (`trial/plugin-sandbox/RESULTS.md`). The contained profile:

- denies `process-fork`, which neither Python nor Swift needs for a plain plugin, and allows `process-exec` only for the exact files PROGRAM and RUNTIME_PROGRAM, not for the folders around them;
- denies looking at other processes, by two rules that are both needed: `process-info*` for every process but itself, which `deny default` does not cover, and the `sysctl` names that begin with `kern.proc`. Else a plugin reads the arguments and the environment of the user's other programs, where keys can stand (D42);
- of Homebrew allows only the programs and their libraries (`Cellar`, `opt`, `lib`, `Frameworks`). `var` and `etc` are denied, also when a plugin names all of `/opt/homebrew` as its runtime folder: `var` holds the data of services such as PostgreSQL (D42). The names at the top of the data disk are denied as well;
- allows the links `/etc` and `/var`, so that a plugin finds the time zone;
- allows metadata only for what it may read and for the folders above those paths: PluginHost adds `(allow file-read-metadata (literal "<folder>"))` for each folder above the plugin folder, the runtime folder, the data folder, the fresh folder and each sent item, so a guessed path elsewhere shows nothing;
- in place of the parameter ITEMS of the trial, gets one rule per file that may be read: `(allow file-read* (literal "<path>"))`, and `(allow file-read-metadata (literal "<path>"))` for every sent item. A file may be read only when the plugin is contained with `contents` true, the user said yes to that, and the file is neither hidden nor on the list of secret files (6.10, WRF-R112). A sent folder gets no read rule: it cannot be listed, and the files in it are read only when they are sent themselves (WRF-R112).

The open profile allows what the user can do, except writing: it allows writing only in OWN, FRESH, each folder of `writes` and `/dev/null`. Programs that an open plugin starts stay under its profile and in its group. A path is written with `\` and `"` escaped. A path with a control character gets no rule; that item goes as a name only. Without contents no file gets a read rule. Reading `/opt/homebrew` and the system folders stays allowed, because a runtime needs its libraries (trial); of Homebrew only what is named above.

**A failed read** (WRF-R102, D41). A folder or a list that is not there is empty; one that cannot be read is an error, never an empty list. Then PluginHost and PluginBook keep the plugins, every yes and all data as they were, Werf shows the notice `plug.unread`, and a new yes is refused, for it would save a list without the others. Switching off, taking back a yes and counting a fault still work in memory and in Werf's own record.

**The check at start.** Once at the start of Werf, PluginHost starts `/usr/bin/true` through `sandbox-exec` with a profile that allows only that. When it fails or the program is missing, every plugin shows `noSandbox`, and none starts (WRF-R104).

**Faults** (WRF-R113). Each ends the process at once with KILL, and counts once:

| Code | When |
|---|---|
| `pluginCrash` | the process ends during a call, or cannot be started |
| `pluginTime` | the time limit of the call (5.10) passes |
| `pluginLarge` | a message is larger than 4 MB |
| `pluginForm` | an answer does not fit its form (5.10), or a tool of the manifest is missing |
| `pluginRule` | an answer breaks a rule of 5.10 |
| `pluginMemory` | the memory check finds more than `pluginMemoryMB` |
| `pluginDisk` | the data folder holds more than `pluginDataMB`, or the fresh folder of a call more than 500 MB |

The third fault within 10 minutes by the core's `Clock` makes the plugin `suspended`, with the code of that fault, in `plugins.json`. Nothing that a faulty call gave is shown or used. "cannot" is not a fault.

**Columns.** The pane asks PluginBook for the values of the rows in view. PluginBook keeps, per column, the answers in memory by path, size and date modified, for the 20,000 items used last; switching off, a change of the plugin and a suspension empty it. It asks in groups of at most 200, one call at a time per plugin; rows that come into view during a call are asked after it. A call that passes its 2 seconds is a fault `pluginTime`, as every time limit (WRF-R113); its folder is noted in memory, and is not asked again until it is opened again (Q46). The value types sort as in the core: text by the rules of the list, numbers and dates by value, `bool` with no before yes; an empty cell always comes last.

**Previews.** Werf draws the answer with its own code. `text` and `markdown` go through the Markdown view of 6.8, with its rules: no pictures from the web, HTML as text. It also loads no picture from the disk, and its links are only words: a plugin that reads contents could put them in an address, and one click would send them out (D41). `png` is decoded by macOS from the data only, never from a path or an address. `table` is drawn as a read only list. Order for a file type (Q45): what Werf draws itself, then a plugin that is on for that type (the first by name), then Quick Look.

**Sources.** A source section starts folded, also after a restart, so it is never asked at start. Unfolding it, or "Ask Again", sends one call; the items are kept in memory until the section is folded. Werf shows an item only when the path exists (read without following a last link) and lies outside Werf's data folder, state folder and app.

**Contents for an open plugin.** An open plugin gets the same arguments as a contained one: names, never contents in the call. It can read the files itself, as the user can, and write only where its profile allows; its approval text says both.

**Protected folders** (WRF-R117, S34). A `cannot` with `access` is not a fault. Werf shows the notice `plug.access`, which names the plugin, the program to switch on (the runtime program when there is one, else the program, by its real path) and the place: Full Disk Access for `fullDisk`, Files and Folders for `files`. Its button `plug.access.open` opens System Settings at that place, with `x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles` or `?Privacy_FilesAndFolders`. Werf switches nothing itself and never passes its own access on.

**Abuse cases**, as rows of 6.10:

| Attempt | What stops it |
|---|---|
| A plugin proposes a plan that takes an item it was not given, or puts one out of view | the checks of 5.10; the plan is refused as a whole, and it is a fault |
| A plugin plan targets Werf's own folders, `~/.claude` or a link out | 6.1 rule 6 and 6.10, as for a session |
| A plugin is changed after the yes, also by its own update | the fingerprints before every start (WRF-R103) |
| A contained plugin tries to read, write, connect or start a program | the profile (tested in the trial, 9.2) |
| A contained plugin reads the environment of another program, or the data of a database in Homebrew | the profile (D42) |
| A contained plugin starts a copy of itself that outlives it | `process-fork` is denied; at every end the whole group gets TERM and KILL |
| A contained plugin starts another program from its own folder or from the runtime folder, such as one in `/opt/homebrew` | `process-exec` only for the exact program and runtime program |
| A contained plugin is sent a folder and reads `.env` or a hidden file in it | a sent folder gets no read rule (WRF-R112) |
| A contained plugin guesses paths, such as `~/.ssh/id_rsa`, to learn whether they exist | metadata only for its own paths and the folders above them |
| An open plugin deletes or overwrites a file itself | its profile allows writing only in its own folder, the fresh folder and `writes` (S33) |
| A plugin fills the disk | the disk limits; KILL and `pluginDisk` |
| A Python update changes what a plugin does | the runtime program and its version are in the fingerprint (A20) |
| A file name holds text that would change the profile | escaping; a name with a control character gets no rule |
| A plugin answers with HTML, or a picture that loads from the web | never drawn as HTML; PNG from data only; the rules of 6.8 |
| A plugin calls Werf back, asks for a model or lists more tools | "method not found"; the extra tool is never called (5.10) |
| A plugin floods its output | 4 MB per message; standard error is read all the time and thrown away |
| A plugin names a file in its fresh folder with `..`, a link or a folder | refused, `pluginRule` |
| A plugin lists Werf's own folders as a source | left out |
| A plugin grows without end, or hangs | the memory check and the time limits; KILL |
| A program puts itself in the plugins folder | it waits for the user's yes, with its plain approval text |
| A program edits `plugins.json` to give a plugin a yes | a yes that Werf did not record itself counts as none (S35); the yes is for those exact files; a barrier, not a lock (9.1) |

## 7. NFRs

Measured on Barry's Mac (Apple M5 Max, 64 GB, macOS 27.2.1; the report names it again), release build, test files only. "95%" is over 20 runs.

| NFR | Measure | Target | Condition | Test or measurement |
|---|---|---|---|---|
| performance (WRF-R45) | launch to usable | 2 s, 95% | two folders of 1,000 items | UI timing |
| performance (WRF-R45) | open a folder | 1 s, 95% | 10,000 items, names and dates shown | UI timing |
| performance (WRF-R45) | first preview | 500 ms, 95% | local 5 MB image, 100 KB Markdown | UI timing |
| performance (A12) | one bar opens; filter after a key | 100 ms; 200 ms, 95% | 20,000 items | UI timing |
| performance (A12) | ghost files shown | 300 ms for 10 items, 2 s for 2,000, 95% | local disk | test program and UI timing |
| performance (A12) | switch the view | 500 ms, 95% | 10,000 items, thumbnails may follow | UI timing |
| performance (A12) | delay added before a command of Claude | 1 s, 95%; never above 2 s | session folder of 20,000 items | timing of the hook |
| capacity (WRF-R46) | open; click to selection | 3 s; 200 ms | 20,000 items, stack of 200, queue of 2,000 | load test; also one run at 100,000 items that must not crash |
| resource use (WRF-R47) | CPU; memory | below 1%; below 300 MB | idle as WRF-R47 defines, average of 5 minutes | sampler, Werf process only |
| long use (WRF-R29) | click to selection; memory | 200 ms; below 500 MB | 7 days, two panes of 10,000 items, sample per minute | sampler during real use, by the user; before that a 1 hour run that opens 5,000 folders and may not grow more than 50 MB after the first 10 minutes |
| recovery (WRF-R48) | time to restore; data lost | 10 minutes; changes since the last backup | a copy of the data folder is put back | a person, once |
| fault tolerance (WRF-R49) | each program of I7, each drive and the network missing | every other action works, no wait above the time limit | one at a time | test |
| data integrity (WRF-R50) | items lost; partial files under a final name | 0; 0 | stop at every step between two calls and halfway through a file, for copy, move, replace, merge and undo, on APFS, exFAT and a disk without a safe rename | test program with `--stop-after`; a real network disk by hand; a power loss is not measured |
| data integrity (WRF-R50) | outside change shown | 2 s local; when active on network disks | file made, changed, renamed, deleted | test |
| time (WRF-R51) | dates, ages, marks | within 1 s | sleep, wake, restart, other time zone, DST | test with the clock; one real sleep by a person |
| sessions (WRF-R85) | change of state shown | 5 s | 10 sessions | test with made-up session files |
| security (WRF-R52) | OWASP Top 10 and section 6.10 | no open high finding | every build | review; each row of 6.10 is a test |
| privacy (WRF-R53) | network connections of Werf and of the macOS processes that draw its previews | 0 | 1 hour of use without a Claude or share action | connection monitor, and review |
| compatibility (WRF-R54) | minimum version, signature | 26.0, valid local signature | build | build check, a person |
| usability (WRF-R55) | main tasks without a manual | all | list from step 3 | a person |
| accessibility (WRF-R56, WRF-R79) | labels; contrast | every control; 4.5 to 1 | four themes, dimmed pane, own picture | UI test and contrast check (NFR-10) |
| maintainability (WRF-R57) | line coverage; mutation score; concurrency errors | 80%; 80%; 0 | WerfCore | factory steps |
| operability (WRF-R58) | names or paths in the log | 0 | after the full test run with known odd names | search in the log, a person |
| resource use (WRF-R115), phase 6 | plugin processes; timers and file watches for plugins; CPU; memory | 0; 0; below 1%; below 300 MB | 5 plugins off; and 5 on, none used for 30 s; otherwise idle as WRF-R47 | state of 5.9, sampler, Werf process only |
| fault tolerance (WRF-R113, WRF-R115), phase 6 | a leaking plugin ended; click to selection meanwhile | within 5 s after its limit; 200 ms | made-up plugin that grows 50 MB a second | test with 5.9 |
| security (WRF-R104), phase 6 | what a contained plugin can read, write, reach and start; where an open plugin can write | only what 6.14 allows | the probe of the trial, in Swift and in Python | test with the made-up plugin; a person reviews the profile and tries to get out |

Not applicable, as in step 1 section 6: interoperability, availability, portability, menu bar popover.

**Limits (NFR-04).** Browsing has no hard limit. The others are in 5.4, 5.5, 5.6, 6.6 and 6.8; each answers with a clear message. Values in the user's hands are settings with a default (PRIN-05, PRIN-06).

## 8. Architecture decisions

All proposed. The level of all is design, unless named.

| Id | Decision | Alternatives considered | Level | Rules | Requirements |
|---|---|---|---|---|---|
| AD-01 | A core package without window code, a system target, the app, and one helper in the app | everything in the app: not testable without a window; a background service: one more process that always runs | design | NAT-04, PRIN-01 | WRF-R57 |
| AD-02 | AppKit for lists, icons, columns, preview and terminal; SwiftUI for the rest | SwiftUI only: risk for 20,000 rows and keyboard control | design | NAT-01, STD-09 | WRF-R29, WRF-R46, WRF-R59 |
| AD-03 | One path for every file change; only the queue may change files | each action calls macOS itself: quicker to build, many ways to lose a file | design | OWT-A10, STD-14 | WRF-R30 to WRF-R32, WRF-R50, WRF-R73 |
| AD-04 | Plans from Claude have their own type without "Delete now"; accepting needs a user gesture | one type with a check at run time: one forgotten check is enough | design | OWT-A01, OWT-A10 | WRF-R78, WRF-R83 |
| AD-05 | Temporary name, then a final name without replacing; a journal per run, flushed before each change | trust the copy function of macOS: no recovery after a crash | design | NAT-06 | WRF-R30, WRF-R50 |
| AD-06 | Two lanes in the queue | strictly one by one: a rename waits for a big copy; many at once: harder to undo and explain | design | PRIN-01 | WRF-R30 |
| AD-07 | Own data as JSON files with one entry per id; machine state in another folder | a database: does not fit git and sync | contract | NAT-06, NAT-07, NAT-16 | WRF-R48 |
| AD-08 | The connection is one Claude Code plugin with an MCP server and hooks, and a local socket to the app | separate entries in the user's settings: harder to take out cleanly; a network port: reachable by more programs | contract | REUSE-04, NAT-18 | WRF-R82 to WRF-R84 |
| AD-09 | A session is recognised by process and signature, with the environment values as a hint only | trust the environment values: any script can set them (S8) | design | OWT-A01 | WRF-R82 |
| AD-10 | Everything undocumented (session files, favorites) sits behind one reader each, with a fallback | read them where needed: a format change breaks many places | design | DDD-14 | WRF-R66, WRF-R85 |
| AD-11 | A clone of the session folder before a command, reduced afterwards to what changed (A1) | only list the effects (V11); Claude Code's own report of changes by commands: only in git repositories, without ignored files | design | STD-14 | WRF-R84 |
| AD-12 | Changes are recorded only while Werf runs (A2) | the helper stores them itself: copies grow without anyone guarding the limits | design | NFR-05 | WRF-R84 |
| AD-13 | Requests use numbers for items and three kinds of target | paths in the answer: a trick could name other files | contract | OWT-A05 | WRF-R78, WRF-R87 |
| AD-14 | SwiftTerm, swift-markdown, HighlightSwift, ZIPFoundation and the MCP Swift SDK (ADR-002, A10) | build them; or start programs such as `unzip` | design | REUSE-03, NAT-14, STD-11 | WRF-R12, WRF-R13, WRF-R41, WRF-R82 |
| AD-15 | The shell itself follows the folder, on a private channel | watch the screen and type `cd`: can type into a running command | design | NAT-18 | WRF-R14 |
| AD-16 | Terminal programs start without Werf's Full Disk Access (A3) | pass it on: simpler, wider reach | design | OWT-A02, NAT-10 | WRF-R13, WRF-R52 |
| AD-17 | A session that is `idle` shows as "waiting for the user"; an open question gets its own mark | a fifth state: not in WRF-R85 | design | DDD-04 | WRF-R85, WRF-R89 |
| AD-18 | A test program outside the app (A5) | test only through the window: slow, and crash points cannot be reached | contract | PRIN-02, NAT-15 | WRF-R50, WRF-R57 |
| AD-19 | git is the installed program; files are found with Spotlight (D7) | a git library: another package; an index of our own or qmd: a project of its own, and a link to a knowledge base | design | REUSE-03 | WRF-R43, WRF-R86 |
| AD-20 | Folder sizes are counted in the background at low priority, kept in memory for 2,000 folders and dropped on a file event | keep them on disk: old numbers after a restart | design | NFR-05, NAT-12 | WRF-R09 |
| AD-21 | A plugin is a separate program that Werf starts and ends, speaking MCP over standard input and output (phase 6) | code loaded into Werf: cannot be unloaded, and a fault takes Werf down; modules built in behind a setting: not a plugin system; a socket that plugins connect to: another program can listen there (the fault C2 of the security review) | design | NAT-04, OWT-A01, REUSE-04 | WRF-R100 |
| AD-22 | Each level is a sandbox profile per start through `sandbox-exec`, made from the profile of the trial, with one rule per file; the open one limits only writing (phase 6) | only the open level: every plugin reads everything; the App Sandbox per plugin: a signed helper app for each one | design | OWT-A02, NAT-10 | WRF-R104, WRF-R112 |
| AD-23 | PluginBook in the core decides and checks; PluginHost only runs processes (phase 6) | the rules in the host: not testable without processes | design | NAT-04 | WRF-R103, WRF-R107, WRF-R113 |

### 8.1 Build order

| Phase | What | Requirements | Done when |
|---|---|---|---|
| 0 Trial app | the open tests of 9.2 that need an app | none finished | each test has a result, or its fallback is used until it has one (D17) |
| 1 File manager | two panes, list view, file changes with ghost files, queue, undo, Trash, tabs, right-click menu, one bar with filter, folder and commands; places, sidebar, cloud drives, finding files, list of recent moves, dragging with other applications, the floating Quick Look with the space bar | WRF-R01, WRF-R02, WRF-R04 to WRF-R08, WRF-R09, WRF-R10, WRF-R11 (floating Quick Look, nothing is downloaded), WRF-R17, WRF-R18, WRF-R21, WRF-R27, WRF-R28, WRF-R30 to WRF-R37, WRF-R44, WRF-R60 to WRF-R62, WRF-R66 (without tags, sessions and stack), WRF-R67, WRF-R70, WRF-R71 (without `?` and "Ask Claude"), WRF-R73, WRF-R81, WRF-R86 (Spotlight), WRF-R90, WRF-R91, WRF-R92, and the quality targets WRF-R45 to WRF-R58 for the parts built so far; each later phase meets them for its own parts | Barry can use it for a day instead of Finder |
| 2 Claude and terminal | terminal and Claude tabs, stack, look, propose, changes view, sessions | WRF-R03, WRF-R13 to WRF-R16, WRF-R24 to WRF-R26, WRF-R63, WRF-R76, WRF-R82 to WRF-R85, WRF-R88, WRF-R89 | a session proposes a plan, and its own edits can be put back |
| 3 Daily comfort | preview, other views, actions on cloud files, tags, themes, workspaces | the rest of WRF-R11, WRF-R12, WRF-R19, WRF-R20, WRF-R38, WRF-R42, WRF-R59, WRF-R64, WRF-R65, the tags and the folding sections of WRF-R66 (D26), WRF-R68, WRF-R69, WRF-R79, WRF-R80. Workspaces hold files, apps and web pages too (D30) | the checks of its stories pass |
| 4 Extras | compare and sync, divider, lenses, marks, zip, git, duck | WRF-R39, WRF-R41, WRF-R43, WRF-R72, WRF-R74, WRF-R75, WRF-R77 | as the stories say |
| 5 Plain words | requests, recipes, "Ask Claude" for a vague search | WRF-R78, WRF-R87, the last part of WRF-R86, and `?` and "Ask Claude" of WRF-R71 | as the stories say |
| 6 Plugins | PluginBook and PluginHost, the four kinds, the contained level, the approval screen and the Plugins tab, and the list of secret files of 6.10 (S30). The four plugins of the repository are built and tested in their own folders and put in place by their own install step (5.10, D33); they are not part of the build of the app | WRF-R100 to WRF-R117, FLOW.20 | as the stories say (US-46 to US-53); phase 5 stays separate and is not built with it |

Menu items, window areas and the parts of the one bar appear with the phase that fills them. The 7 day measurement of WRF-R29 starts after phase 1 and is repeated after phase 3. The order keeps D3 (WRF-R82 to WRF-R84 after the ghost files) and WRF-R78 (after WRF-R71 to WRF-R77).

## 9. Known limits

### 9.1 Limits that stay

- A program that runs with the user's rights can always change files, Werf's data and Werf itself. Sections 6.4 and 6.5 make it visible and harder, not impossible.
- What a command changes outside the session's folder, in a cloud drive, in a very large folder, or after it went to the background is at best listed. Above 150,000 items, and for the home folder, it is not listed (D28). The same holds for work done while Werf was closed.
- The copy before a change is made before Claude Code asks for permission. What the user changes while that question is open can show as a change of the session. Putting back shows ghost files first, and the version that is replaced goes to the Trash.
- The connection reads Claude Code's process, signature and files. An update of Claude Code can break this; then sessions show as `unknown` or must be allowed by hand. Check it after each update.
- Without a safe rename (some network disks and formats), another program can take a name in the short moment between check and rename.
- git runs no program that a repository's own settings name (6.10). A side effect: a file that such a filter handles, as with git LFS, can say Changed after its date changed, while git in a terminal says nothing.
- "Delete now" removes the item, not copies that backups or cloud drives keep. Emptying the Trash in Finder does not remove Werf's earlier versions, and neither does a final delete of an item that was renamed and then saved by another program; the 7 days do.
- Whether VoiceOver can read the terminal, and how much memory it uses after days, is not known yet.
- The way to start a program without Werf's access (A3) uses a macOS function that Apple does not document, though large projects such as LLVM's debugger and Chromium use it.
- Phase 6: an open plugin can read what the user can, and send it away. It writes only in its own folder, the fresh folder and the folders of its manifest (S33). Werf can refuse to start it, end it, and show its plans first; no more. A program that it starts stays under its profile, but can leave its process group; Werf cannot end that one.
- Phase 6: the contained level uses `sandbox-exec`, which Apple marks as deprecated. If Apple removes it, every plugin stops with `noSandbox`.
- Phase 6: a contained plugin sees the size and date of the paths it may read and of the folders above them, and can read the system folders and the programs in `/opt/homebrew` (trial; with the tighter metadata rule of 06-r1, tried on 29 Dec 2026, only the folders on the way to them).
- Phase 6: disk use is checked every 5 seconds, so a plugin can pass its limit by what it writes in that time.
- Phase 6: a program with the user's rights can change a plugin between the check of its fingerprint and its start. It can also forge a yes, by editing both `plugins.json` and Werf's own record of 6.5 (S35). As in 6.5, the fingerprint and the record are a barrier against a change by mistake or by an update, not a lock.
- Phase 6: a contained plugin can read everything in the folder that it names for its runtime, such as a Python. The approval screen names that folder by its real path (D43), and Werf refuses the home folder, the top of a disk and what holds its own folders (5.10); whether it holds files of the user is for the user to see.
- Phase 6: of the runtime of a plugin, such as Python, only its program and its version are in the fingerprint (A20). An update of a library in its folder that changes neither does not ask again.
- Phase 6: after a crash of Werf, a plugin that does not end when its input closes can go on running until it ends itself. It has no way to reach Werf.

### 9.2 Small checks made for this step, and what is not tested

Checks on 23 Dec 2026, with made-up files, except T2, which read the existing qmd index:

| # | Check | Result |
|---|---|---|
| T1 | zsh follows a folder by a listener on a private channel | works at an empty prompt; does nothing when text is on the line; waits while a command runs and then follows. A folder name that holds a command was not run |
| T2 | qmd search time | full query 55 and 59 s; meaning only 38 s; without the second ranking 2.2 s. One or two runs each. Not used any more (D7) |
| T3 | 20,000 files in 200 folders | `clonefile` on the folder 0.17 s, copying file by file as clones 2.2 s. Apple's manual advises against `clonefile` on folders; the limit of 20,000 items is there for that reason |
| T5 | Two disk images of 60 MB, APFS and exFAT | both keep links and refuse to rename onto a taken name. exFAT cannot rename without replacing (`ENOTSUP`) and cannot clone, and an empty file gets another file id at a rename |
| T4 | Signature of Claude Code 2.1.357 | hardened, identifier `com.anthropic.claude-code`, a fixed team id |

**Results of phase 0**, 23 Dec 2026, with made-up files. The full record is [trial/RESULTS.md](../trial/RESULTS.md).

| Test | Source | Result |
|---|---|---|
| Full Disk Access in a Werf terminal, with and without A3 | S13 | with A3 a program does not get Werf's access; without it, it does |
| An Enter sent by a program; a press through the accessibility interface | S13, 6.5 | always marked, in five ways; the press can be told apart |
| Session file while a session waits for an answer | S6 | says that it waits, within half a second |
| Which session calls, also after `/clear` | r2 K5 | the chain of processes is right |
| The plugin: load for one tab, install, take out, both at once | 5.5 | works, every report comes once |
| Copies: edit, command, failure halfway, refusal, interrupt, two sessions in one folder | r2 K6, A1 | works; the interrupt hook is required; two sessions cannot be told apart |
| A made-up report about a protected file | 5.5 | no copy, when the helper starts with its own rights |
| Favorites read by the app | S1 | works with Full Disk Access, refused without |
| Rename without replacing and Trash, Dropbox and iCloud Drive | 6.2 | works |
| `git status` in a cloud folder | 5.7 | **failed**: it downloads. Git is not asked there |
| Drag out to Finder and to a page in Chrome | 6.12 | Finder moves, Chrome copies. A page may report a move that did not happen |
| Drag an online only file out to a page in Chrome, as a plain file | 6.12 | complete, 3 MB; a promised file is refused |
| Drag in from Finder, and an attachment from a mail page in Chrome | 6.12 | arrives; Finder can be told apart; the download mark stays |
| Quick Look of a web page | 6.8 | **failed**: it loads from the web. Shown as text |
| SwiftTerm with Claude Code: screen, paste while a question is open | ADR-002 | works; a paste answers nothing |

**Results for phase 3**, 26 Dec 2026, with made-up files that were removed afterwards.

| Test | Source | Result |
|---|---|---|
| Quick Look of an SVG picture that points to a server on this Mac | A17, 6.8 | **failed**: it asks for the picture and for the style. The same file drawn with `NSImage`: no request |
| Quick Look of a Word file and of an RTF file with a linked picture | A17, 6.8 | no request in 6 seconds; a web page as control did ask |
| Remove download before the file is completely in the cloud, on Dropbox, iCloud Drive and Google Drive | S16, WRF-R20 | macOS refuses (error 512), and the state said so beforehand |
| Remove download, then download again, 1.5 MB, on Dropbox and iCloud Drive | S16, WRF-R20 | works; back after 1.1 and 0.4 s |
| The same on Google Drive | S16, WRF-R20 | the file was not in the cloud after 60 s, because the app of the drive was not running. The rule above keeps the action grey then |

**Results for phase 4**, 27 Dec 2026, with made-up files.

| Test | Source | Result |
|---|---|---|
| ZIPFoundation 0.9.21: Swift 6 mode, 20,000 names | ADR-002 | builds; 50 ms |
| The same: a protected item, dates, unsafe names, a wrong size, two equal names | 6.8, 6.10 | a protected item ends the list without an error; dates are taken as UTC; unsafe names come unchanged. The rules of 6.8 cover all three. A wrong size can be stopped, and equal names both come |
| `git status` in a repository that names programs for the file monitor, a hook and a filter | 5.7, 6.10 | plain git ran the first two, and git with only those two switched off ran the filter. With all options of 6.10 none ran. The reading left `.git` unchanged |

**Results for phase 6**, 29 Dec 2026, with made-up files in a scratch folder, on macOS 27.2.1. The full record is [trial/plugin-sandbox/RESULTS.md](../trial/plugin-sandbox/RESULTS.md).

| Test | Source | Result |
|---|---|---|
| A contained plugin in Python and in Swift, with `sandbox-exec` and `contained.sb` | 6.14, AD-22 | holds: the item that was sent can be read; another file next to it, the home folder, `~/.ssh` and `~/.zshrc` cannot; writing works only in its own and the fresh folder; renaming or deleting the item is refused; no network, also not to this Mac or DNS; no other program starts |
| The same in Swift with AppKit: an Apple Event to Finder, opening an app, the clipboard | 6.14 | refused, or empty |
| Metadata of a path | 6.14, 9.1 | visible: whether it exists, its size and its date |
| Python of pyenv | 5.10 `runtime` | starts only when its libraries in `/opt/homebrew` may be read; the profile allows those folders (D42) |
| `sandbox-exec` itself | 6.14 | marked deprecated in its manual, but present and working; checked at every start of Werf |
| A plugin that keeps running with a profile fixed at its start; a language other than Python or Swift | A18 | not tried. Until then a contained plugin with contents is started for each call (6.14). A plugin in another language runs under the same profile; when it cannot start there, that is a fault `pluginCrash` |
| The profiles `contained-r1.sb` and `open-r1.sb` after the review 06-r1 (no fork, exact programs, metadata only for its own paths, folder items without a read rule, open plugins that write only in their folders) | 6.14 | tried on 29 Dec 2026 and hold: contained reads only the sent file and writes only its folders, no network, no fork, no other program; open reads all and uses the network but writes only its folders; `sandbox-exec` becomes the plugin process (RESULTS.md). The check of 30 Dec 2026 found that contained could still look at other processes and at the data of Homebrew; `contained-r2.sb` closes both, and Python 3.11 to 3.15 and Swift start under it (D42) |

**Not tested.** Until a test has a result, Werf uses the last column (D17).

| Test | Source | Until then |
|---|---|---|
| An Enter through screen sharing | 6.5 | refused; the setting of 6.5 allows it |
| The chain of processes after `/resume` and `--continue` | r2 K5 | a session that is not recognised shows as "unknown program" |
| Drag in from and out to a mail application | 6.12 | what does not arrive as a file is refused |
| Google Drive with its app running: remove download, thumbnails, Trash, rename | S5, A6, 6.2 | remove download follows the state of the file (5.7); the drive counts as "no Trash" and "no safe rename" |
| pCloud | S4 | an ordinary location |
| Rename without replacing and Trash on a network disk | 6.2 | the disk counts as "no Trash" and "no safe rename" |
| SwiftTerm: VoiceOver, and memory over 7 days | ADR-002 | said in 9.1 |
| Warp, Terminal and iTerm open a folder when macOS asks them | WRF-R16 | the app's own link format |

## 10. Coverage

| Id | Covered by |
|---|---|
| WRF-R01, WRF-R02, WRF-R03, WRF-R04, WRF-R61, WRF-R63 | Werf app, `window.json`, AD-02 |
| WRF-R05, WRF-R06 | 4.1, 6.1 |
| WRF-R07, WRF-R08, WRF-R38, WRF-R44 | 5.2, 5.3, AD-07 |
| WRF-R09 | AD-20 |
| WRF-R10, WRF-R60, WRF-R62, WRF-R68, WRF-R70, WRF-R80, WRF-R81 | pane tab and folder memory in 3.1, app |
| WRF-R11, WRF-R12, WRF-R65 | 6.8, AD-14 |
| WRF-R13, WRF-R14, WRF-R15 | 4.8, 6.7, AD-14 to AD-16 |
| WRF-R16 | 5.7, 4.10 `programMissing` |
| WRF-R17, WRF-R18, WRF-R19, WRF-R20, WRF-R21 | 5.7, 6.1 rule 5, 6.8, 9.2 |
| WRF-R24, WRF-R25, WRF-R26, WRF-R76 | stack item in 3.1, `stack.json`, 4.9 |
| WRF-R27, WRF-R28 | 6.2, 6.6, 6.13, user only step kinds |
| WRF-R30, WRF-R31, WRF-R32 | 3.2, 4.1, 4.2, 6.1, 6.2, AD-03, AD-05, AD-06 |
| WRF-R33, WRF-R34, WRF-R35, WRF-R71 | 4.9 FLOW.09 |
| WRF-R36 | one list of commands that menu, keys and bar share; app |
| WRF-R37 | `window.json`, 4.2 |
| WRF-R39, WRF-R74 | compare in WerfCore, 4.1 |
| WRF-R41 | 4.9 FLOW.12, 6.8, AD-14 |
| WRF-R42, WRF-R69 | I1 `setTags`; Spotlight through WerfSystem |
| WRF-R43 | 5.7, AD-19 |
| WRF-R45, WRF-R46, WRF-R47, WRF-R29 | section 7, 6.3, AD-02 |
| WRF-R48 | 5.3, AD-07 |
| WRF-R49 | section 1, 4.10, 5.7 |
| WRF-R50 | 6.2, 6.3, AD-05 |
| WRF-R51 | 6.9, 4.8 |
| WRF-R52 | 6.4, 6.5, 6.10 |
| WRF-R53 | 5.4, 5.6, 6.8, 6.10 |
| WRF-R54 | 6.9, ADR-001 |
| WRF-R55, WRF-R56, WRF-R79 | section 7, 6.9; steps 3 and 4 |
| WRF-R57 | AD-01, AD-18 |
| WRF-R58 | 5.3 log, 6.9 |
| WRF-R59, WRF-R64 | AD-02, folder memory |
| WRF-R66 | 5.7, 6.13, AD-10 |
| WRF-R67 | 4.9 FLOW.16, 6.12 |
| WRF-R72, WRF-R75, WRF-R77 | 6.3, app |
| WRF-R73 | 3.2, 4.1, 6.1 |
| WRF-R78, WRF-R87 | 4.6, 5.6, AD-13 |
| WRF-R82 | 4.3, 5.4, 5.5, 6.4, AD-08, AD-09 |
| WRF-R83 | 4.4, 5.4, 6.5, AD-04 |
| WRF-R84 | 4.5, 6.6, AD-11, AD-12 |
| WRF-R85 | 3.2, 5.7, AD-10, AD-17 |
| WRF-R86 | 5.6, 5.7, AD-19 |
| WRF-R88 | 5.6, 4.2 |
| WRF-R89 | 6.7, AD-17 |
| WRF-R90 | 5.3, 6.2 |
| WRF-R91 | 6.12 |
| WRF-R92 | Werf app, `window.json` |
| FLOW.01 to FLOW.12, FLOW.14 to FLOW.19 | 4.9 and 4.10 |
| WRF-R100, WRF-R101, WRF-R102 (phase 6) | 5.10, 6.14, AD-21 |
| WRF-R103, WRF-R105 | 5.10 `plugins.json`, 6.14 states, 6.5 |
| WRF-R104, WRF-R112 | 6.14 profile and start, AD-22, 9.2 |
| WRF-R106, WRF-R107, WRF-R108 | 5.10 checks and `place`, 6.1, 6.14, AD-04, AD-23 |
| WRF-R109, WRF-R110, WRF-R111 | 6.14 columns, previews and sources, 6.8 |
| WRF-R113, WRF-R114 | 5.10 limits, 6.14 faults, 4.10, 5.3 log |
| WRF-R115 | section 7, 6.14, 5.9 |
| WRF-R116 | 5.10, 8.1 |
| FLOW.20 | 4.9 and 4.10 |

Points for step 2 from the validation rounds:

| Point | Where |
|---|---|
| r1 K42 test program | A5, 5.8 |
| r1 K8, K13, K14 tests on the Mac | S3, S5, T1, 9.2; K10 (plugins) fell away with D4 |
| r1 K16 hard limits | section 7, Limits |
| r1 K25 times for main actions | section 7, A12 |
| r1 K35 request in a very large folder | 5.6 |
| r2 K3 request without tools | S7, 5.6 |
| r2 K4 Enter from a program | 6.5, A4 |
| r2 K5 recognising a session | 6.4 |
| r2 K6 what Werf knows of a change; where versions are kept | 6.6, A1, A2; 5.3 |
| r2 K10 secret files | 6.10 |
| r2 K11 Full Disk Access in a terminal | A3, 9.2 |
| r2 K13 session list | S6, 5.7 |
| r2 K14 time limit of qmd | not needed any more (D7) |
