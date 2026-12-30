# Trial: can a plugin be contained? (29 Dec 2026)

Question of section 9.1 of `docs/proposal-plugins.md`: does a macOS sandbox profile hold for a contained plugin in Swift and in Python?

**Answer: yes**, with `sandbox-exec` and the profile `contained.sb`, on macOS 27.2.1, with made-up files in a scratch folder.

| Test | Without sandbox | Python, sandboxed | Swift, sandboxed |
|---|---|---|---|
| read the item Werf sent | ok | ok | ok |
| read another file next to it | ok | denied | denied |
| list the home folder | ok | denied | denied |
| read `~/.ssh/known_hosts`, `~/.zshrc` | ok | denied | denied |
| see that a path exists (metadata) | ok | ok | not tried |
| write the fresh folder and its own folder | ok | ok | ok |
| write anywhere else | ok | denied | denied |
| rename or delete the item it was sent | ok | denied | not tried |
| network (internet, localhost, DNS) | ok | denied | denied |
| start another program (`/bin/ls`, `osascript`, `open`) | ok | denied | denied |
| Apple Event to Finder from inside the program | not tried | not tried | denied (-2753) |
| open an app through NSWorkspace | not tried | not tried | denied |
| read the clipboard | not tried | not tried | denied or empty |

Files: `contained.sb` (the profile, with the parameters PLUGIN, RUNTIME, ITEMS, OWN, FRESH), `probe.py`, `probe.swift`, `probe-appkit.swift`. The probes print only ok or denied, never contents.

What it showed on the way:

- **A runtime needs its libraries.** Python of pyenv loads libraries from `/opt/homebrew`; without read access there it does not start. The profile now allows reading `/opt/homebrew`, which holds programs, not user data. A manifest names its runtime (the RUNTIME parameter); Werf allows reading and starting only that.
- **Metadata is open.** A contained plugin can still see whether a path exists and its size and date. It cannot list a folder or read a file. Acceptable: a plugin gets names and paths anyway.
- **ITEMS is a folder in this trial.** In Werf each sent item becomes its own `literal` rule (a folder item a `subpath`), so the profile is written per call or per start.
- **`sandbox-exec` is marked deprecated** in its manual, but is present and works. The same note as for A3: if Apple removes it, contained plugins stop and only the open level is left. Werf must check at start that it exists and refuse contained plugins clearly when not.

Not tried: a plugin that keeps running across calls with a profile fixed at its start (then each new item needs a restart, or the items are handed over as open file handles), and a plugin in another language than Python or Swift.

## Profiles after the review (06-r1), the plan

The second reader of phase 6 (`validation/06-r1`) found gaps in `contained.sb`. The draft has two new profiles, which are **not tried**: `contained-r1.sb` (no `process-fork`; `process-exec` only for the exact program and runtime program; no global metadata, only for the paths of the plugin and the folders above them; a sent folder gets no read rule) and `open-r1.sb` (S33: reads and connects as the user, writes only its own folder, the fresh folder and the folders of its manifest). `contained.sb` stays as the record of what was tried.

Step before the build, by hand: run `probe.py` and `probe.swift` again under both new profiles, with these checks added. Done on 29 Dec 2026, see the next section.

1. A plain Python and a plain Swift plugin still start and answer without `process-fork`, also Python of pyenv.
2. Starting a copy of itself (fork) is refused for the contained profile.
3. Starting another program in the plugin folder or in `/opt/homebrew` is refused; the program and the runtime program start.
4. The metadata of `~/.ssh/id_rsa`, `~/.zshrc` and a file next to the sent items is not visible; that of the sent items is.
5. A sent folder with `.env`, a hidden file and a plain file: none can be listed or read.
6. Under `open-r1.sb`: reading a file in the home folder and the network work; writing outside its own folder, the fresh folder and a `writes` folder is refused, also for a program that it starts.

Until these have a result, contained and open plugins rest on a profile that is a draft.

## Profiles after the review, tried 29 Dec 2026

`contained-r1.sb` and `open-r1.sb` were run with the same probes, on macOS 27.2.1, the same day. For the contained profile the per-start rules were added as PluginHost would: metadata for each folder above the plugin, runtime, own, fresh and the sent item, and read for the sent file.

| Test | contained-r1, Python | contained-r1, Swift | open-r1, Python |
|---|---|---|---|
| read the sent item | ok | ok | ok |
| read another file, the home folder, `~/.ssh`, `~/.zshrc` | denied | denied | ok |
| metadata of `~/.ssh` | denied | not tried | ok |
| metadata of the home folder (a folder above a sent item) | ok | not tried | ok |
| write the fresh and own folders | ok | ok | ok |
| write anywhere else, rename or delete the sent item | denied | denied | denied |
| network | denied | denied | ok (internet and DNS) |
| start another program | denied | denied | ok, and it runs inside the same profile |
| fork | denied | not tried | not tried |

- **The tightened contained profile holds**, also without the global metadata rule: only the folders on the way to the allowed paths can be seen.
- **`sandbox-exec` becomes the plugin process.** The process id that Werf gets when it starts `sandbox-exec` is the plugin's own (60501 in both). So Werf watches and ends the right process (F16).
- **The open profile** reads everything and uses the network, but writes only its own and fresh folders, so its changes still go through plans (S33).

## Two holes, found and closed on 30 Dec 2026 (D42)

Found with the tries of `../plugin-box-check`, on macOS 27.2.1. `contained-r1.sb` stays as the record; the build uses `contained-r2.sb`.

| Try | contained-r1 | contained-r2 |
|---|---|---|
| arguments and environment of another program of the user (`sysctl kern.procargs2`), with a made-up key in it | **read, with the key** | denied |
| list of all programs | **ok** | denied |
| list `/opt/homebrew/var` and read a file of PostgreSQL in it; `/opt/homebrew/etc` | **ok** | denied |
| list the top of the data disk (`/System/Volumes/Data`) | **ok** | denied |
| the local time | in UTC | right |
| Python 3.13 of pyenv; Python 3.11, 3.12, 3.14 and 3.15 of Homebrew, with ssl, sqlite3, lzma and hashlib; a Swift program with AppKit | start | start |

- `(deny default)` does not cover `process-info*`. Only the deny of `process-info*` or only that of the `kern.proc` names is not enough: the environment could still be read. Both together stop it.
- A program of macOS itself, such as `/bin/sleep`, showed no environment, also under `contained-r1.sb`.
