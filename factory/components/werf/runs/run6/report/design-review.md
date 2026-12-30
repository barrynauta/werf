# Design review

## 1. In short

**Scope and limits.** I reviewed all 34 rules with `check: review` and step 70. I judged by reading only and did not build or run the app or its tests. I read the plugin system closely and sampled the older parts. I opened `REUSE.md` and `QUALITY.md` after reading the plugin code, but before I had finished every verdict, so those comparisons are not fully blind. There is no reuse catalogue in the input.

Paths are relative to `build/work/`. `WS` = `Sources/WerfSystem`, `WC` = `Sources/WerfCore`, `M` = `Sources/Werf/Model`, `V` = `Sources/Werf/Views`.

**Verdicts per level**

| Level | Rules | met | partly | not met | n/a |
|---|---|---|---|---|---|
| MUST | 24 | 9 | 14 | 1 | 0 |
| SHOULD | 10 | 4 | 5 | 1 | 0 |
| All | 34 | 13 | 19 | 2 | 0 |

**Verdicts per prefix**

| Prefix | Rules | met | partly | not met |
|---|---|---|---|---|
| DDD | 2 | 1 | 1 | 0 |
| OWT | 5 | 2 | 3 | 0 |
| REUSE | 8 | 2 | 5 | 1 |
| NFR | 3 | 0 | 3 | 0 |
| PRIN | 5 | 5 | 0 | 0 |
| NAT | 11 | 3 | 7 | 1 |

**Five most important findings**

1. **A plugin preview can carry a live web link.** Plugin Markdown goes through the normal Markdown view, which keeps links (`M/PreviewReader.swift:128`, `M/MarkdownPage.swift:266`). A click opens the address in the browser without asking (`V/PreviewView.swift:751`). A contained plugin that reads contents has no network, but it can put those contents into a link address. One click then sends them out.
2. **One failed folder listing can erase plugin state.** `names()` turns any read error into an empty list (`WS/PluginFolders.swift:72`). `take()` then removes every yes (`WC/PluginBook.swift:86`). `clean()` then deletes all plugin data (`WS/PluginHost.swift:134-135`).
3. **The yes does not cover the whole plugin.** Only `plugin.json`, the program and the runtime are fingerprinted, as the spec says. Other modules or scripts in the plugin folder can change without a new yes. `docs/README.md` says "After any change to a plugin Werf asks again". That is too strong.
4. **Quality evidence has gaps.** The section 7 times were not measured again in run 6, although lists, columns, sidebar and preview changed. The build profile asked for them. The restore was never tested. The screenshot comparison is not part of any build step.
5. **The build's own documents are partly wrong.** `REUSE.md` says swift-argument-parser is named in `build.yaml`. It is not. `REUSE.md` also leaves out the own log files with rotation and the CryptoKit fingerprints. `docs/ARCHITECTURE.md:68` says views take every size from `Theme`. They do not.

The plugin core is well built. Deciding (`PluginBook`) and starting (`PluginHost`) are separate. Answers are decoded into fixed types with limits. Both sandbox profiles in the test host match the trial files apart from comments.

## 2. Verdicts

### DDD

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| DDD-03 | MUST | partly | The glossary is the table in input ARCHITECTURE 3.1. `decisions/glossary.md` has three terms. Plugin terms such as level, yes, record, suspended and fresh folder have no entry. No CDM class column. The build's docs have no glossary. |
| DDD-14 | MUST | met | Plugin messages are translated in `WC/PluginAnswers.swift` (in and out). Claude tools are translated in `SessionTools`. MCP types stay in `WS` and `WerfLink`. |

### OWT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| OWT-A02 | MUST | met | Test seams are behind `WERF_TEST`, and `check-release.sh` checks the release app. The socket is 0600 and checks its caller (`WS/Callers.swift`). |
| OWT-A04 | MUST | met | No own network traffic and no secrets. SHA-256 is from CryptoKit (`WS/PluginFolders.swift`). Folders are 0700. Data at rest relies on the disk's own encryption. |
| OWT-A08 | MUST | partly | Fingerprints are checked before each call and answers are fixed types. Helper files of a plugin are not covered (finding 3). The runtime version is checked once per start of Werf (`WS/PluginHost.swift`, `checkedRuntimes`). |
| OWT-A09 | MUST | partly | Yes, yes taken back and refused presses are logged. Switching one plugin off or on, also after a suspension, is not (`M/Plugins.swift:280`). `takeBackPlugin` logs `done` before the change has run (`M/Plugins.swift:287`). |
| OWT-A10 | MUST | partly | Most paths fail closed. Finding 2 destroys state on a read error. With a newer, read-only `plugins.json`, `write` returns early, so faults never suspend a plugin (`WC/PluginBook.swift:253`). |

### REUSE

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| REUSE-01 | MUST | met | CryptoKit, `SecCode`, `sandbox-exec`. No own cryptography or login. |
| REUSE-02 | SHOULD | partly | Own parsers for front matter, the zip directory and a JSON Schema subset (tests only). All three have a reason in `REUSE.md`. JSON uses Foundation. |
| REUSE-03 | SHOULD | partly | Own rotating log files (`WS/UserDataFolder.swift:91`) beside `os.Logger`, not recorded. The own journal is justified. |
| REUSE-04 | MUST | partly | MCP for plugins and Claude. WerfLink to app uses an own line-JSON protocol (`WC/Link.swift`). Plugin answers are JSON inside one MCP text block, not structured content. Both follow the architecture. |
| REUSE-05 | SHOULD | met | No catalogue, so only the build profile applies. It names five packages and "no other". swift-argument-parser is a sixth, listed with a reason. The claim about `build.yaml` is false. |
| REUSE-06 | SHOULD | not met | Good patterns are used (write-ahead journal, ports for disk and clock, undo as an inverse plan). `docs/ARCHITECTURE.md` and `REUSE.md` name none of them as patterns. |
| REUSE-07 | MUST | partly | `REUSE.md` is broad but misses the log files, fingerprint hashing and the socket protocol. It has one false statement. |
| REUSE-09 | SHOULD | partly | SwiftTerm is copied into `Vendor/`. My diff shows only the shader and a README removed and one `Werf` folder added. It is declared. `check-vendor.sh` is not run by `stack.sh`. |

### NFR

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NFR-05 | SHOULD | partly | Plugin, socket and cache limits are good. SVG files are read whole before the size check, also for thumbnails (`M/PreviewReader.swift:200-201`). The own sidebar picture is read without a limit. git output may reach 256 MB per stream. |
| NFR-06 | MUST | partly | The specs state restore targets (WRF-R48). The build's docs only say "copy this folder". The restore was not tested; `QUALITY.md` says so. |
| NFR-13 | MUST | partly | Run 6 targets for plugins are measured. The section 7 times were not repeated. The 7 day stability target (WRF-R29) is neither measured nor listed as not measured. |

### PRIN

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| PRIN-01 | MUST | met | No needless layer found. The test host repeats part of `PluginHost`, but the build profile asks for it. |
| PRIN-02 | MUST | met | Commands, settings and formats trace to stories or 5.x sections in what I sampled. |
| PRIN-03 | SHOULD | met | The main protocols have a second use or a test double (`FileSystem`, `StateStore`, `UserDataStore`, `WerfClock`, `World`). |
| PRIN-05 | MUST | met | Memory, data and secret names are settings. Other limits are fixed by the specs. The qmd paths are constants and are flagged as guesses in `DEVIATIONS.md`. |
| PRIN-06 | MUST | met | Every setting has a default. A missing or broken file gives the default. |

### NAT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NAT-01 | MUST | partly | Menus, keys, VoiceOver labels and system notifications are there. Settings tabs, toolbar and buttons are custom drawn (`Tests/pictures/plugins-on.png`). The approval text uses very large type (`plugins-approve-knots.png`). |
| NAT-02 | SHOULD | met | Names read well in the sampled code. |
| NAT-04 | MUST | partly | One core is shared. The app still decides which actions fit (`M/Plugins.swift:310`) and which preview plugin wins (`:141`). Guarded Claude folders (`:93`) and limits from settings (`:162`) are built again in `werfcore-test/Plugins.swift`. |
| NAT-10 | MUST | not met | No App Sandbox and no bookmarks. This is an approved choice (ADR-001). Hardened runtime is on and there are no entitlements. |
| NAT-11 | MUST | met | No secrets. Log lines hold codes, counts and plugin ids (`M/AppModel.swift:686`). |
| NAT-12 | SHOULD | partly | Idle targets are stated and measured, and the plugin timer stops with the last process. No timer or sleep sets a tolerance, including the 0.1 s animation timer (`V/ListView.swift:606`) and the 5 s plugin watch. |
| NAT-14 | SHOULD | met | Apple frameworks come first. Direct packages are listed with licence and release date. |
| NAT-16 | MUST | partly | `docs/FILES.md` has tables and one example, not a grammar with examples per format. `access.json` has no version, and a rewrite drops unknown fields (`WC/Access.swift`, `WS/StateFolder.swift:137`). |
| NAT-18 | MUST | partly | Manifests, answers, plans and socket calls are checked well, and plans wait for Enter. Plugin links are the gap (finding 1). |
| NAT-19 | MUST | partly | Colours and fonts go through `Theme`. Literal spacing, padding and widths remain (`V/SettingsView.swift:46,529`, `V/PluginsTab.swift:52`, `M/MarkdownPage.swift`). |
| NAT-20 | MUST | partly | 82 pictures and a compare script exist. `stack.sh`, `smoke.sh` and `Tests/app/run.py` do not call `pictures.py`. There is no light and dark set per surface. Approval is open. |

## 3. Disagreements with the build's own documents

The build's documents give no verdict per rule. So this compares their claims with the code.

**The build claims more than I find**

| Claim | Where | What I find |
|---|---|---|
| swift-argument-parser is "Named in build.yaml" | `REUSE.md` | It is not in the package list. |
| The per capability table records reuse | `REUSE.md` | Log files, hashing and the socket protocol are missing (REUSE-07). |
| "A view takes every colour and size from `Theme`" | `docs/ARCHITECTURE.md:68` | Not true for spacing and widths (NAT-19). |
| "No fixed colours in views" covers P7, NAT-19 | `TRACEABILITY.md` | True for colours. NAT-19 also asks for spacing. |
| "After any change to a plugin Werf asks again" | `docs/README.md` | Only for three fingerprinted files. |
| "The files are read again before each call" | `SECURITY-SCAN.md` | True for manifest, program and runtime program, not other plugin files. |
| "Not measured" lists what is open | `QUALITY.md` | The 7 day target is missing. The times not repeated in run 6 are only mentioned in passing. |
| "No source of Werf uses a network API" | `QUALITY.md:224` | `Sources/Werf/World.swift:248` uses `NWPathMonitor`. It sends nothing, so this is a wording point. |

**Open debt that dropped out of view.** `DEVIATIONS.md` (run 3b) lists NAT-04 and NAT-19 as not repaired. The run 6 section does not carry them forward. Both still apply.

**The build claims less than is true.** The same run 3b list names three other items: no version in the state files, the 1 second timer, and no log line when access widens. `EXTEND-NOTES.md` and the code show these were repaired later (for example `M/Claude.swift:128`). The old list still reads as open.

## 4. Findings for the next run

**Fixes for the build**

1. Make links in plugin previews plain text, or show the full address and ask first. Add a test.
2. Make folder listing fail loudly. Never remove a yes or plugin data after a failed read. Add a test with an unreadable folder.
3. Log plugin on and off, and log "taken back" only after it worked.
4. Check the SVG size before reading the file.

**Changes to briefs, decisions and rules**

1. Decide what the yes covers. Either fingerprint the whole plugin folder, or say on the approval screen which files are checked.
2. Add to 6.8 and 6.14: what a link in plugin content may do.
3. Let the project waive NAT-10 in `rules.json`, with ADR-001 as the reason. It should not show as a failure in every run.
4. Turn NAT-19 into an automatic check for number literals in views, with spacing tokens in `Theme`.
5. Wire `pictures.py` into the finish line, and state which appearances each surface needs.
6. Ask for one NFR table per run that lists every target, with a value or a reason.
7. Put swift-argument-parser in the package list of the build profile.
8. Ask the code writer for a verdict per rule, with old "not repaired" items carried forward until closed.
9. Adapt DDD-03 for a desktop app without a CDM, and have step 23 write the glossary with the plugin terms.
