# Second reader of phase 6 (plugins), 29 Dec 2026

Model: deepseek-v4-pro (Ollama Cloud), with thinking; it did not write the specs. Input: the proposal, the trial, REQUIREMENTS section 9, ARCHITECTURE 5.10 and 6.14, US-46 to US-53. 22,897 tokens in, 34,893 out, about 0.17 USD. The three blockers were checked against the text by Claude Code and hold.

Claude Code's own view, written before the answer came: the runtime is not in the fingerprint (A20); metadata is visible in the box; a start per call costs time; sandbox-exec is deprecated; leak and hang tests need fake plugins in the test build. The reader found these too, and twelve more.

## Findings, as the reader wrote them

F1, blocker, docs/proposal-plugins.md section 1 and section 5; 01-requirements/REQUIREMENTS.md WRF-R104; 02-architecture/ARCHITECTURE.md 6.14.  
The proposal says a plugin cannot move, delete or overwrite anything itself, and every change goes through the planner. But the Open level is allowed to write everything the user can write, and WRF-R104 says an open plugin can do what the user can. That means an open plugin can delete or overwrite files directly, outside plans, ghost files and undo. The approval text says only "Can read all your files and could send them away", so it hides the write risk.  
Fix: either make Open read and network only, with all file changes still forced through plans and `files` answers, or change section 1, WRF-R104 and the approval text to say explicitly that an open plugin can change and delete files directly.

F2, blocker, 02-architecture/ARCHITECTURE.md 6.14 profile rules; 01-requirements/REQUIREMENTS.md WRF-R112; trial/plugin-sandbox/contained.sb.  
For a folder item sent to a contained plugin with contents true, PluginHost adds `(allow file-read* (subpath "<folder>"))`. This gives read access to every file inside that folder, including hidden files and secret files such as `.env` or `id_rsa`. WRF-R112 says hidden and secret files are never readable for a contained plugin. A malicious plugin can list the folder and read those files.  
Fix: do not grant recursive read on folder items. Enumerate only visible, non-secret children and add per-file `literal` rules, or add explicit deny rules for hidden and secret names before the subpath allow.

F3, blocker, trial/plugin-sandbox/contained.sb `(allow process-fork)`; 02-architecture/ARCHITECTURE.md 6.14 Ending; 01-requirements/REQUIREMENTS.md WRF-R105 and WRF-R115.  
The contained profile allows `process-fork`. Ending sends TERM and KILL to the process Werf started, not to a process group. A plugin can fork a child that survives after the parent is ended, continues using CPU or memory, and violates "off costs nothing" and "no plugin process exists".  
Fix: deny `process-fork` unless it is proven necessary, start every plugin in its own process group, and kill the whole group on idle, off, fault and quit. Add a test with a forking plugin.

F4, major, trial/plugin-sandbox/contained.sb `(allow process-exec (subpath (param "PLUGIN")) (subpath (param "RUNTIME")))`; 01-requirements/REQUIREMENTS.md WRF-R104.  
This allows a contained plugin to execute any executable under the plugin folder or runtime folder. If the runtime folder is `/opt/homebrew`, the plugin can start any Homebrew program. WRF-R104 says a contained plugin starts no other program, and the trial says Werf allows reading and starting only that runtime.  
Fix: allow process-exec only for the exact plugin program and the exact runtime program, not subpaths. Use separate file parameters for those exact paths.

F5, major, 02-architecture/ARCHITECTURE.md 5.10 Fingerprint; 01-requirements/REQUIREMENTS.md WRF-R103; docs/proposal-plugins.md section 6.  
The fingerprint covers the manifest and the plugin program but not the runtime. A changed Python interpreter or changed libraries can change what the plugin does without requiring a new yes. That breaks the "yes is for one version" rule.  
Fix: include the runtime program in the fingerprint, and preferably pin or hash the runtime folder or runtime version. If runtime changes are not fingerprinted, the approval text must say so.

F6, major, 01-requirements/REQUIREMENTS.md WRF-R104, WRF-R108 and WRF-R113; 02-architecture/ARCHITECTURE.md 5.10 folders.  
There is no disk limit for `plugin-data/<id>/` or the fresh folder. A contained plugin can write unlimited data during one call or over many calls, filling the disk and affecting Werf and macOS. Time and memory limits do not prevent this.  
Fix: add a configurable disk limit for the plugin data folder and the fresh folder, for example 500 MB per fresh call and 1 GB for plugin data. Enforce it in PluginHost and add a fault code such as `pluginDisk`.

F7, major, 01-requirements/REQUIREMENTS.md WRF-R109 and WRF-R113; 03-stories/US-49.md AC5; 03-stories/US-53.md AC5.  
WRF-R109 treats a column that exceeds 2 seconds as an empty cell and says the folder is not asked again. WRF-R113 says a time limit passed is a fault, and three faults in 10 minutes suspend the plugin. US-49 AC5 does not mention a fault or suspension. The same ambiguity exists for a source timeout in US-53 AC5.  
Fix: decide whether column and source timeouts count as faults. If they do, update WRF-R109 and the stories to say so. If they do not, add an explicit exception in WRF-R113.

F8, major, 01-requirements/REQUIREMENTS.md WRF-R104; 02-architecture/ARCHITECTURE.md 6.14 A start; 03-stories/US-50.md AC9.  
WRF-R104 says an open plugin can do what the user can, and the approval text says "Can read all your files". But PluginHost starts open plugins so they do not inherit Werf's Full Disk Access, and US-50 AC9 requires macOS to refuse a Full Disk Access protected folder. The approval text is false for those files.  
Fix: change the open level description and approval text to say it can read and write most files the user can, but not folders protected by Full Disk Access, or grant open plugins a separate TCC prompt.

F9, major, trial/plugin-sandbox/contained.sb `(allow file-read-metadata)`; trial/plugin-sandbox/RESULTS.md; 01-requirements/REQUIREMENTS.md WRF-R104 and WRF-R112.  
The global `file-read-metadata` rule lets a contained plugin probe arbitrary paths and learn whether they exist, plus their size and date. A plugin can guess `~/.ssh/id_rsa` or `~/.zshrc` and learn metadata about secret files even though WRF-R112 says those files are not readable and get names only when sent.  
Fix: remove global file-read-metadata. Allow metadata only for sent items, the plugin folder, the runtime folder and specific system paths needed to start. Test that secret paths are not revealed.

F10, major, 02-architecture/ARCHITECTURE.md 5.10 `plugins.json`; 02-architecture/ARCHITECTURE.md 6.14 abuse cases; 01-requirements/REQUIREMENTS.md WRF-R103.  
Approvals and fingerprints are stored in a user-writable JSON file. Any user-level process can edit `plugins.json`, compute new hashes, and give a plugin a yes without a real click. The abuse table calls this a barrier not a lock, but WRF-R103 still claims the user's own yes is required.  
Fix: store approvals in Keychain or another location not writable by ordinary user processes, or clearly document that local processes can forge approvals. If keeping the file, do not describe the click as a hard security boundary.

F11, major, 03-stories/US-47.md AC7; 01-requirements/REQUIREMENTS.md WRF-R106 and WRF-R113; 02-architecture/ARCHITECTURE.md 6.14.  
US-47 AC7 requires a Cancel control in the notice while an action is running. No requirement or architecture section defines this control, how it appears, or that it is not a fault. This makes the story untestable and inconsistent with the spec.  
Fix: add a requirement for canceling a running action, or remove AC7.

F12, minor, 02-architecture/ARCHITECTURE.md 5.10 and 6.14 stderr handling.  
The spec says plugin stderr is read and thrown away, but does not say it is drained continuously. A plugin that writes a lot to stderr can fill the pipe, block, and interfere with termination.  
Fix: specify that PluginHost drains stderr asynchronously while the process runs, discards or caps it, and never lets stderr block stdout handling or shutdown.

F13, minor, docs/proposal-plugins.md section 5; 02-architecture/ARCHITECTURE.md 6.14.  
The proposal says contained enforcement uses the `sandbox_init` function. The architecture and trial use the `/usr/bin/sandbox-exec` command. The two are related but not the same, and the proposal is stale.  
Fix: update the proposal to match the actual design using `sandbox-exec`, or explain the relationship.

F14, minor, 03-stories/US-50.md note; 01-requirements/REQUIREMENTS.md WRF-R104.  
The story note says a plugin in a language other than Python or Swift is open until somebody tries it. WRF-R104 does not restrict contained level by language. This is an untestable, unspecified behavior.  
Fix: either add a manifest or language rule that forces untried languages to open, with an appropriate approval text, or remove the note and rely on the sandbox for all languages.

F15, minor, 02-architecture/ARCHITECTURE.md 5.10 `plugin-fresh`; 01-requirements/REQUIREMENTS.md WRF-R108.  
The fresh folder is kept "until the plan is decided" and cleared at the next start. After a successful `files` plan, especially a cross-volume copy, leftover originals can remain in the fresh folder until the next start.  
Fix: specify that PluginHost empties and removes the fresh folder immediately after plan execution, cancellation, fault or quit, not only at next start.

F16, minor, 02-architecture/ARCHITECTURE.md 6.14 A start and Ending.  
A contained plugin is started through `/usr/bin/sandbox-exec`. The memory check and termination may be watching the sandbox-exec process rather than the actual plugin child process.  
Fix: specify that PluginHost monitors and kills the actual plugin process or the whole process group, and test that a growing child is measured.

Overall verdict: the architecture is coherent in its main path, but the Open level breaks the core "all changes go through the planner" promise, and the sandbox profile has real escape and resource gaps. The contained folder-read rule, process-fork/process-exec rules, missing runtime fingerprint and missing disk quota need to be fixed before build. After those are corrected, the requirements are mostly testable and consistent.