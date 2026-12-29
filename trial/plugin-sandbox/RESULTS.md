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
