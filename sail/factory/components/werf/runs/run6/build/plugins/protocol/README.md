# The protocol

| Part | Is |
|---|---|
| `schemas/` | the form of `plugin.json`, and of the call and the answer of each kind, as JSON Schema. The tests of Werf use the same files |
| `PluginSchema` | checks JSON against these files. It knows the words of JSON Schema that they use, and fails on another one |
| `PluginKit` | the manifest, the calls and the answers as Swift types, and the loop that reads and writes messages |
| `build.sh`, `install.sh`, `test.sh` | what the scripts of each plugin call, with its id |

`swift test` in this folder runs its tests.

A schema holds the form of an answer. The rules that need the disk are in ARCHITECTURE 5.10, and Werf checks them: a plan may take only items that were sent, and may put them only in folders that the user sees.

## Why the profiles are as they are

The two profiles are those of the trial, with the rules that 6.14 adds. A test of Werf, `PluginProfileTests`, takes each rule away and shows that something is then possible that should not be, or that a plugin does not start.

| Rule | Because |
|---|---|
| everything is denied first | what nobody thought of stays closed |
| `process-exec` for the exact program and runtime program | else a plugin starts something that lies next to it |
| no `process-fork` when contained | else a copy could outlive it |
| metadata only for its own places and the folders above them | else it learns which files exist |
| one read rule for each file that was sent, and only with `contents` | a sent folder gives nothing of what is in it |
| no network when contained | names and contents stay on this Mac |
| writing for an open plugin only in its folders and `writes` | it cannot change a file behind the user's back |
