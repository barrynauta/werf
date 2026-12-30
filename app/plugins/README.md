# Plugins for Werf

A plugin is a program that Werf starts, asks one thing, and stops. It adds actions, columns, previews or a section in the sidebar. It never changes a file of the user: it proposes a plan, and the user's own Enter makes it real.

| Folder | Holds |
|---|---|
| [rename-pattern](rename-pattern/README.md), [pdf-merge-split](pdf-merge-split/README.md), [note-facts](note-facts/README.md), [qmd-search](qmd-search/README.md) | the four plugins of this repository |
| [protocol](protocol/README.md) | the forms of every message as JSON Schema, and a small Swift library that speaks the protocol |
| [test-host](test-host/README.md) | starts a plugin as Werf does and checks its answers |

None of them is part of Werf.app, and Werf knows none of them by name.

## Build, test, install

```sh
plugins/rename-pattern/test.sh                   # builds it and runs its own tests, without a build of Werf
plugins/rename-pattern/install.sh "<folder>"     # puts it into the plugins folder
```

The tab Plugins in Werf's settings says where the plugins folder is. For Werf.app it is `~/Library/Application Support/Werf/plugins`. Then open that tab and approve the plugin. After a change to a plugin Werf asks for a new yes, for the yes is for those exact files.

## Write your own

A plugin is a folder with the name of its id: `plugin.json` and a program. ARCHITECTURE 5.10 of the specs has every field, and `protocol/schemas/manifest.json` checks them.

1. The program reads JSON-RPC from standard input and writes it to standard output, one message on a line, as an MCP server does. It answers `initialize`, `tools/list` and `tools/call`.
2. Each entry of `kinds` is a tool with the name `werf.<kind>.<name>`.
3. An answer is one text that holds JSON. The forms are in `protocol/schemas/`.
4. When it cannot do what is asked, it answers `cannot` with a reason. That is no fault. A crash, a late answer or an answer in another form is one, and the third in ten minutes switches the plugin off.

In Swift, `PluginKit` in `protocol/` does the talking. `rename-pattern` is the smallest example.

### What the box allows

Every plugin runs under a sandbox profile. `test-host/profiles/` has both; the reasons are in `protocol/README.md`.

| | Contained | Open |
|---|---|---|
| Reads | names, sizes and dates of the items it got. Their contents only with `"contents": true`, and never a hidden or secret file | what the user can read, but for what macOS protects |
| Writes | its data folder and its fresh folder | also the folders in `writes` |
| Network, other programs | none | yes |
| `HOME` | its data folder | the user's home |

Good to know:

- The data folder is in `WERF_PLUGIN_DATA`. New files for the user go into the folder `fresh` of the call.
- Under the open profile an "atomic" write of Foundation (`Data.write(to:options: .atomic)`, `String.write(atomically: true)`) fails, because it first writes in a folder of macOS elsewhere. Write the file directly.
- A Python of Homebrew starts itself again from `Python.app`. The contained profile allows only the one program that `runtime` names. Name the program inside `Python.app` there.
- What the plugin writes to standard error is read and thrown away. To look for a fault, use the test host.
- A contained plugin that reads contents is started for each call, so it cannot keep anything in memory.
