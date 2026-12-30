# Overview

| Target | Holds | May use |
|---|---|---|
| `WerfCore` | all rules: paths, planner, runner, recovery, queue, undo, moves, ghost files, the user's data, lists, keys, the storage in memory | Foundation only |
| `WerfSystem` | the real file system, the state and data folders, the log, file events, Spotlight, disks and cloud drives | `WerfCore`, Darwin, AppKit |
| `Werf` | the app: `Model` holds the state and the actions, `Views` draws them | both, SwiftTermView, AppKit, SwiftUI |
| `WerfTest` | the same source as `Werf`, by a link, with the flag `WERF_TEST` | as `Werf` |
| `WerfLink` | the helper next to the app: MCP server, reporter of hooks and starter of shells | both, MCP Swift SDK |
| `WerfLinkTest` | the same source, for the test build | as `WerfLink` |
| `SwiftTermView` | SwiftTerm without its Metal shader, in `Vendor` | AppKit |
| `werf-drive` | drives an app through the accessibility interface, for the own tests | AppKit |
| `werfcore-test` | reads commands, prints lines | both, swift-argument-parser |

`WerfCore` knows the disk only through the protocols `FileSystem`, `StateStore` and `WerfClock` (`Storage.swift`).

## The app

- `AppModel` is the one owner of what the window shows. It lives on the main actor. Its parts are in files by subject: panes, places, changes, the one bar, moves, keyboard, drops, dialogs.
- Views follow the model by observation and call its methods. They hold no rules.
- `World` is what the app knows of the Mac: the clock, disks, clouds, Finder's lists, search, notifications. `MacWorld` asks macOS. `TestWorld` reads `test.json` and exists only in WerfTest.app.
- Lists, places, the sidebar, tabs and the bar are AppKit. The panels and the settings are SwiftUI.
- Slow work never runs on the main thread: reading folders, sizes, search, recovery and every file change. A question to a disk goes through `offMain`, and one that can come again and again through a `Lane`, so a disk that hangs holds one thread.
- `AskedFolders` says which folders macOS would ask the user about, also the libraries of Photos, Music and TV. Nothing in them is opened, read or watched before the user opens one. Both worlds follow it.
- `AppModel.run(_:)` is the one way for an action, from a menu, a key, a button or the one bar.

### From key to file

F5 → `AppModel.run(.copyAcross)` → `Planner.plan` → ghost files when needed → Enter → `OperationQueue` → message, log and list of moves. The app has no second way to change a file.

### The user's data

`UserData` reads and saves the files of `~/.config/werf`. Before each save it reads the file again. Entries merge by id, so a change by a sync program and a change by the user both stay. When both changed one entry, Werf keeps its own and saves the other file beside it.

### Only one Werf

Werf locks its state folder. A second one brings the first to the front and ends. Recovery of an earlier crash runs under this lock before the first folder is shown.

## Claude and the terminal

### The parts

| Subject | Rules in `WerfCore` | System | App |
|---|---|---|---|
| The boat | Boat | | Boat, BoatView, BoatPanel |
| The lower area | LowerArea, PathPlacing, Commands | TerminalProcess | Lower, LowerView, TerminalScreen |
| Sessions | Sessions | SessionFolder, Processes | Claude, SidebarView |
| Who may ask | Access | Callers, LinkSocket | Claude, LinkDesk |
| Plans | SessionTools, Planner | | LinkDesk, Changes, BottomView |
| Changes of a session | Changes, LineDiff | CopyMaker, VersionFolder | Recorder, ClaudeChanges, ChangesPanel |
| Connect Claude | Link | Programs | Connect |

### Previews, views, tags, workspaces and themes

| Subject | Rules in `WerfCore` | System | App |
|---|---|---|---|
| Preview area, filmstrip, Quick Look | Previews | | Preview, PreviewReader, MarkdownPage, PreviewView, Thumbnails |
| Info | | Spotlight | Info, InfoView |
| Files that are only online | Previews (`PreviewDownloads`) | RealFileSystem | CloudFiles |
| Icons, columns, groups | PaneViews | | PaneViews, ListView |
| Tags | Tags | FinderTags | TagFiles |
| Workspaces | Workspaces (`OpenAllPlan`) | | Workspaces, SidebarView |
| Themes | Themes | | Theme, Look, Contrast |

- The three views share one list of items, one selection and one set of keys. `PaneViews` in the core says where an arrow goes; `ListView` draws.
- `PreviewReader` reads off the main thread and gives plain content: a picture, text with its form, or a reason. It uses Quick Look of macOS only for kinds that cannot point to a server.
- The colours of code come from highlight.js, which HighlightSwift brings along. It runs in JavaScriptCore, which has no network.
- A view takes every colour and size from `Theme`. `Contrast` measures the text of the window in the test build.
- `OpenAllPlan` says which pinned items need a yes. An item that is not on Werf's own list of what the user pinned always needs one (D15).
- Nothing looks once a second. `ProcessWatch` tells when a program starts another or ends, and one task waits for the next moment that counts.

### Two folders, zips, git, lenses and marks

| Subject | Rules in `WerfCore` | System | App |
|---|---|---|---|
| Compare, marks on the divider | Compare | | Comparing, CompareView |
| "Make the Same" | SyncPlanner, Compare | | Comparing, CompareView |
| A zip like a folder | Zip | ZipFiles | Zips |
| Zip, Unzip | ZipPlanner, Unpacker | ZipFiles | Zips |
| Column Git | GitStatus | GitReader; WerfLink starts git | Lenses, ListView |
| Lenses Size, Age and Git | Marks | | Lenses, ListView |
| Changed, changing now | Marks, Preferences | FolderWatcher | Lenses, ListView |
| The duck | Marks | | ListView, PanelViews |

- "Make the Same", Zip and Unzip have no way of their own to the disk. `Planner` makes their plans, and queue, runner, journal, recovery and undo are the ones of a copy.
- Just before each item "Make the Same" looks at the source again. When the source is gone, nothing goes to the Trash.
- `Zip` reads the directory of a zip and says which names are allowed. `ZipFiles` uses ZIPFoundation for the bytes only. An open zip is never written.
- ZIPFoundation cannot add a field to an item. So `ZipFiles` gives it names with 12 bytes of room, and `ZipDirectory.writeDates` puts the exact date there before the zip gets its name.
- The extra items of a sync are steps only when the switch is on. Else they wait in `SyncFacts.staying`.
- `GitStatus` takes nothing for an answer that does not have the form of git.
- `GitCall` holds the options that keep git from starting a program of the repository, or from fetching a part of it that is elsewhere. git runs through `WerfLink git`, which first tells macOS not to download files that are only online.
- `Theme.picture` decodes a picture once and keeps it. Drawing the duck anew each time made the window slow.

### Plugins

| Subject | Rules in `WerfCore` | System | App |
|---|---|---|---|
| Manifest, yes, states, faults | PluginManifest, PluginBook | PluginFolders | Plugins, PluginsTab, Dialogs |
| Answers and plans | PluginAnswers, Planner | | Plugins, Changes, BottomView |
| Files that no plugin reads | SecretFiles | | |
| Process and box | | PluginHost, PluginProcess, PluginProfile | |
| Actions, the line of text | Commands | | Bar, Menus, Keyboard |
| Columns, previews, sections | Browsing, PluginBook | | PaneViews, ListView, PreviewReader, SidebarView |

- `PluginBook` decides and never starts anything. `PluginHost` starts and never decides.
- The way of a call: the user does something, the book says yes for exactly these files, the host writes a profile and starts the program under `sandbox-exec`, sends `initialize`, `tools/list` and one `tools/call`, and the book checks the answer. A plan then waits as ghost files, as a plan of a session does.
- The fingerprints are read again before every call, also when the process still runs.
- An open plugin and one that sees names only stay for 30 seconds after a call. One that reads contents is started for each call, for a profile cannot grow.
- Every plugin is a process group of its own. At the end the whole group goes. A file `<call>.pid` next to the profile lets the next start of Werf end what a crash left.
- One timer of 5 seconds watches memory, disk and idle time, and only while a plugin runs. There is no watch on the plugins folder.
- A yes counts only when `access.json` has the same one. So a program that writes in `plugins.json` gets nothing.
- The app has no name of a plugin in it. `plugins/` is built and tested without Werf; see [../plugins/README.md](../plugins/README.md).

### The way of a question

Claude Code starts `WerfLink mcp`, from the plugin or from the options that Werf gives to a Claude tab. WerfLink connects to `state/link.sock` and sends one line of JSON per message. Werf asks macOS which process is behind the connection, and whether its parent is Claude Code with the signature of Anthropic. Then `Gate` says whether this session may. Only after that a tool runs. WerfLink holds no rules and shows nothing by itself.

A plan of a session is a plan like any other. `SessionTools` makes it, `Planner` checks it, and it waits as ghost files. It runs after a real key or click only. `Presses` knows the event that is being handled, and macOS notes in it whether a program made it.

### The way of a hook

Before Claude edits a file or runs a command, Claude Code calls `WerfLink hook`. Werf answers what to copy. WerfLink makes that copy itself, with the rights of the terminal it runs in, so nobody gets a copy of a file that they could not read. After the command Werf compares, keeps what changed, and removes the rest. The hook always ends with code 0 and prints nothing. Whatever goes wrong, Claude goes on.

### The way of a shell

`WerfLink shell` starts the user's shell and gives it back its own identity towards macOS, so the shell does not have Werf's Full Disk Access. zsh reads a small file of Werf first and then the user's own files. It tells its folder and "I wait at the prompt" over a channel of its own. Only then may Werf send it to another folder.

## The way of a file change

There is one way, for the user, for undo, for put back and for Claude.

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
