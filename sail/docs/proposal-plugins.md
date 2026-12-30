# Proposal: plugins for Werf

Status: proposal, 29 Dec 2026. Not approved, nothing built. D4 ("no plugins in version 1") stands until the owner decides otherwise. The answers Q3 and V8 of 22 and 23 Dec 2026 are kept and used here. *Updated 29 Dec 2026:* the owner lifted D4 for phase 6 (D33). Where this proposal and the drafts of phase 6 differ after the review 06-r1, the drafts hold; for example, an open plugin now writes only its own folders (S33).

## 1. Why, and what not

A plugin adds a small job to Werf without making Werf itself bigger: rename many files at once, merge PDFs, show a fact per file, list items from another program.

What it must not do:

- **Slow Werf down or make it leak.** Werf exists because other file managers grew heavy. A plugin that is off costs nothing: no process, no timer, no file watch. A plugin that is on but not used costs nothing either.
- **Change files outside the normal path.** Every change goes through the planner, the ghost files, the queue, the journal and undo (6.1). A plugin cannot move, delete or overwrite anything itself.
- **See more than it needs.** By default a plugin gets names and paths, as a Claude session does (5.4). Contents only after a yes for that plugin.
- **Change behind the user's back.** A yes is for one version of the plugin (V8). A changed plugin does not run until the user says yes again.

## 2. Three ways to embed, and the choice

| Way | Off costs | A fault in the plugin | Who can write one | Verdict |
|---|---|---|---|---|
| Modules built into Werf, behind a setting | nothing, if made so | takes Werf down | only the builder | good for Werf's own extras, not a plugin system |
| Code loaded into Werf (bundles) | nothing until loaded; cannot be unloaded, so off means a restart | takes Werf down; shares its memory and its rights | anyone, but macOS must allow code that Werf did not sign | **no** |
| A separate program that Werf starts | nothing | stays in the plugin; Werf ends it | anyone, in any language | **yes** |

**Choice: a plugin is a separate program, started by Werf when it is needed and ended when it is idle.** Werf's own extras can use the same form, so the system is used every day and not only by others.

Werf starts the plugin, not the other way round. So there is no socket for another program to listen at (the fault C2 of the security review cannot happen here), and Werf knows which program it talks to: the one it started from a file whose fingerprint was approved.

## 3. The protocol: MCP with a small Werf profile

The plugin speaks MCP over standard input and output, as WerfLink already does with Claude Code (5.4). Reasons:

- Werf already has the code to read and write it, with fixed types and a size limit (OWT-A08, 4 MB).
- Plugins can be written with any MCP library, in Swift, Python or anything else.
- Programs that are already MCP servers, such as qmd, can become a plugin with little work.

The Werf profile adds rules on top of MCP:

| Rule | What it means |
|---|---|
| Fixed names | a tool is `werf.action.<name>`, `werf.column.<name>`, `werf.preview.<name>` or `werf.source.<name>`. Werf ignores every other tool |
| Fixed answers | each kind has one JSON schema for its answer; an answer that does not fit is refused and counted as a fault |
| No callbacks | a plugin cannot call Werf. It answers what Werf asks, nothing more |
| No MCP sampling or prompts | a plugin cannot ask a model through Werf |
| Limits | 4 MB per answer; time per call: 2 s for a column, 5 s for a preview, 60 s for an action; 5,000 items per call |

## 4. The four kinds

These are the kinds of Q3: selection (here: action), preview, column and sidebar source.

**Action.** An item in the right-click menu and in the one bar, for the selected items, filtered by file type.

- Werf sends: the items as in 5.4 (`path, name, size, modified, kind`), the folder of the active pane, and the folder of the other pane when the action needs a target.
- The plugin answers with one of:
  - `plan`: steps of 5.4 (`move`, `copy`, `rename`, `makeFolder`, `trash`). Werf shows them as ghost files, and only the user's own Enter runs them (6.5). Example: rename many files at once.
  - `files`: new files that the plugin wrote into a fresh empty folder that Werf gave it, with the names they should get. Werf turns them into a plan with `place` steps. Example: merge PDFs, resize pictures. The user sees the result as ghost files first, and undo removes it.
  - `text`: a short message, shown in a notice. Example: a checksum.
  - `cannot`, with a reason.

**Column.** A fact per item in the list and in the Info tab.

- Werf asks only for the rows that are visible, in groups of at most 200.
- Werf keeps the answers by path, size and date, so a folder that did not change is not asked again.
- An answer is text, a number, a date or a yes or no, so that the column can be sorted and grouped.
- Until the answer comes the cell shows "...". After 2 seconds it stays empty and Werf stops asking for that folder.

**Preview.** A viewer for a file type that Werf does not show itself.

- The answer is plain text, Markdown, a PNG picture or a table. Werf draws it with its own code (6.8). Never HTML, never a web view, so a preview cannot load anything from the web.

**Sidebar source.** A list of places or items from elsewhere, such as the last hits of a search or the folders of the runs of a project.

- Asked when the user opens the section, not in the background.
- An item is a path. Werf shows only paths that exist and that it may show.

## 5. What a plugin may see and do

Two levels. The approval screen names the level in plain words.

| | Contained (default) | Open |
|---|---|---|
| Network | none | as the user |
| Reading | only the items Werf sent, and only when the plugin asked for contents and the user said yes to that | everything the user can read |
| Writing | only its own folder and the fresh folder Werf gives for a `files` answer | everything the user can write |
| Approval text | "Sees names and places. Changes nothing itself. You decide on every change." | "Can read all your files and could send them away." (V8) |

How "contained" is enforced: Werf starts the plugin with a macOS sandbox profile that denies network and limits reading and writing to the paths above. Werf starts the plugin through the command `/usr/bin/sandbox-exec` with a profile; the command calls the function `sandbox_init` inside and then becomes the plugin. Apple marks the command as deprecated and does not document the profile language, but large projects use it; the same note as for A3 holds. Before this is built, a trial in phase 0 style must show that it holds for a Swift and a Python plugin (see section 9).

Always, for both levels:

- Werf's own folders and `~/.claude` stay out of reach of a plan, as for sessions (6.10).
- The list of secret files of 6.10 (`.env*`, `*.pem`, `id_*` and the rest) is never sent as contents.
- A plan of a plugin has the origin `plugin`, with the plugin's name in the plan and in Recent Moves.
- What a plugin did is in the log: which plugin, which kind, how many items, how long, and faults. No names or paths, as for the rest of the log.

## 6. Life of a plugin

```mermaid
stateDiagram-v2
  [*] --> found: folder appears in plugins/
  found --> waiting: manifest read and valid
  found --> broken: manifest wrong
  waiting --> approved: user's own yes (6.5)
  approved --> idle
  idle --> running: Werf needs it
  running --> idle: 30 s without a call, process ended
  running --> suspended: 3 faults in 10 minutes
  suspended --> idle: user switches it on again
  approved --> waiting: fingerprint changed
  idle --> off: user switches it off
  off --> idle: user switches it on
```

- **Where plugins live.** `~/Library/Application Support/Werf/plugins/<id>/`, with folder rights 0700 as the rest of Werf's data (5.3). Werf's own plugins are not inside the app: each is built and tested in its own folder of the repository and put in the plugins folder by its own install step, like any other plugin (D33). A new or changed plugin needs no build of Werf.
- **The manifest**, `plugin.json`: id, name, version, the program to start, the kinds with their file types, whether it wants contents, the level, and a short text for the approval screen.
- **The fingerprint.** At the yes Werf notes the SHA-256 of the manifest and of the program. Before each start it checks them again. Another fingerprint means: back to waiting, with the message that the plugin has changed.
- **A fault** is a crash, a time limit passed, an answer that does not fit its schema, or memory above the limit. Werf ends the process. At the third fault in 10 minutes the plugin is suspended and the user is told.
- **Memory.** Werf checks the memory of a running plugin every 5 seconds while it runs (not when it is idle) and ends it above 300 MB, a setting.

## 7. Where it sits in Werf

```mermaid
flowchart TB
  app[Werf app: menus, columns, previews, sidebar] --> core[WerfCore: PluginBook]
  app --> system[WerfSystem: PluginHost]
  system --> core
  system -- starts, MCP over stdio --> p1[plugin program]
  system -- starts, sandboxed --> p2[contained plugin]
  core --> planner[Planner, queue, journal, undo]
```

| Part | New | What it does |
|---|---|---|
| WerfCore | `PluginBook` | manifests, approvals and fingerprints, states, the rules of section 5, checking answers against their schemas, turning `plan` and `files` answers into plans. No processes, testable without a Mac (NAT-04) |
| WerfSystem | `PluginHost` | starts and ends processes, the sandbox profile, time and memory limits, the fresh folders for `files` |
| Werf app | menu items, columns, preview, sidebar section, the approval screen and the Plugins tab in Settings | holds no rules of its own |
| werfcore-test | `plugin` commands | so that the factory can test the book and the host from outside, with made-up plugins |

## 8. How "off costs nothing" is tested

A requirement in the form of WRF-R47, checked by the suite:

- With 5 plugins installed and all off: no plugin process exists, Werf has no timer and no file watch for them, and memory and CPU at rest are within WRF-R47.
- With 5 plugins on and none used for 30 seconds: the same.
- A plugin that leaks (made-up, grows 50 MB a second) is ended above its limit, and Werf stays responsive (WRF-R29).
- A plugin that hangs, crashes, or answers too much or in the wrong form: Werf shows the fault, and nothing in the panes changes.

## 9. Open points before requirements

1. **Sandbox trial.** Does a sandbox profile hold for a contained plugin in Swift and in Python, with the items as read-only paths? If not, only the open level remains, with its plain approval text.
2. **Batch rename.** D5 took the batch rename screen out of version 1, so renaming many items needs Claude now. Is a rename plugin the way to bring it back, or should it be in the core?
3. **Plugins from others.** At first only plugins that the owner installs by hand, in a folder. No store, no download from inside Werf.

## 10. First plugins to prove it

| Plugin | Kind | Level | Proves |
|---|---|---|---|
| Rename by pattern | action, `plan` answer | contained | plans of a plugin, ghost files, undo |
| PDF merge and split | action, `files` answer | contained, with contents | the fresh folder, contents after a yes |
| Note facts | column (`type` and `date` from the front matter of Markdown notes) | contained, with contents | columns, the cache, sorting |
| qmd search | sidebar source | open (qmd runs as the user) | an existing MCP server as a plugin |

Not a plugin: the "where from" of a download. macOS already keeps it and the Info tab already shows it under "All metadata" (Q28). A column and a filter for it are small and belong in the core (see `later-ideas.md`).

## 11. Size and cost, rough

A host, the four kinds, the approval screen, the tests of section 8 and the four plugins of section 10: about 40 to 60 criteria. Phase 4 had 161 criteria and cost about 130 USD. A rough estimate is therefore 45 to 75 USD, plus the sandbox trial by hand. A real estimate comes with the stories.

Order of work, each step only after the owner's yes: the sandbox trial, then requirements and stories, then the run.
