# Design review

Reviewed from the code only. I built and ran nothing, so every failure scenario below comes from reading. Paths are relative to `build/work/Sources/` unless they say otherwise.

## 1. In short

**34 rules reviewed.** These are all rules with `check: review` and step 70.

| Level | met | partly | not met | not applicable | total |
|---|---|---|---|---|---|
| MUST | 11 | 11 | 1 | 1 | 24 |
| SHOULD | 5 | 3 | 1 | 1 | 10 |
| All | 16 | 14 | 2 | 2 | 34 |

| Prefix | met | partly | not met | n/a |
|---|---|---|---|---|
| DDD | 1 | 1 | 0 | 0 |
| OWT | 3 | 2 | 0 | 0 |
| REUSE | 5 | 2 | 0 | 1 |
| NFR | 0 | 3 | 0 | 0 |
| PRIN | 4 | 1 | 0 | 0 |
| NAT | 3 | 5 | 2 | 1 |

The core of the file operations is careful. It uses fingerprints, a journal, exclusive rename and a second check of every plan. The weak spots are around it.

**Five most important findings**

1. **Folder sizes can loop on a busy folder (NAT-12).** The app watches open folders with everything below them. Each event starts a new `recount` after 500 ms (`Werf/Model/Panes.swift:567`). That cancels the running count (`:512`) and starts the unfinished folders again. With Home open, which is the default, steady writes below Home can keep a CPU core busy, and a large folder may never finish. The cancel also happens when the changed folder is hidden, such as `~/Library` (`:522` returns after the cancel).
2. **One bad journal silently stops all recovery (OWT-A10, NAT-16).** `JournalRecord` throws on an unknown version or an unreadable middle line (`WerfCore/Storage.swift:182-189`). The throw leaves the whole loop (`WerfCore/Recovery.swift:37`). The app drops it with `try?` (`Werf/Model/Changes.swift:618`). The user is told nothing, later journals are not handled, and the same happens at every start.
3. **A sync conflict can lose the other side's change (NAT-07).** `try? store.save(name, data)` writes the conflict copy. The file is then overwritten even when that write failed, and the notice still names the copy (`WerfCore/UserData.swift:251-255`).
4. **The app has no unified logging (NAT-11).** It writes only its own JSON log. The only `Logger` is in the test program (`werfcore-test/World.swift:120`). `REUSE.md` says "Log: os.Logger".
5. **UI code holds literal sizes and spacing (NAT-19, MUST).** Examples: `Werf/Views/SettingsView.swift:30,42,44,273`, `Look.swift:143,155,164`, `PaneView.swift:47`, `PlacesView.swift:100`, `BottomView.swift:212`. I found no literal colours outside `Theme.swift`.

## 2. Verdicts

### DDD

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| DDD-03 | MUST | partly | The glossary is in the specs (ARCHITECTURE 3.1) and the input. `work/docs/` has none, and new terms such as delivery and move group have no definition there. No CDM applies. |
| DDD-14 | MUST | met | Finder's lists and cloud drives are translated in `WerfSystem/MacPlaces.swift`, drags in `Views/Dragging.swift`. One provider name check also sits in `RealFileSystem.swift:200`. |

### OWT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| OWT-A02 | MUST | met | Test hooks are behind `#if WERF_TEST`. `check-release.sh` searches `Werf.app`. No network or debug endpoint. |
| OWT-A04 | MUST | met | No network, no secrets, no own cryptography. Werf's folders are 0700 and its data files 0600. |
| OWT-A08 | MUST | met | Plans are checked again (`Planner.accept`). Data is decoded into fixed types. The Finder archive uses a class allow list. The package is pinned. |
| OWT-A09 | MUST | partly | Refused plans are logged with a code (`Changes.swift:125`). The app never writes the `security` or `save` kinds that ARCHITECTURE 5.3 lists. A data file that is set aside is not logged. |
| OWT-A10 | MUST | partly | Item changes mostly fail closed. Findings 2 and 3 break the rule. Also: if the `oldMoved` journal write fails (`Runner.swift:637`), `place` never learns where the old item went (`:594`). It stays in the Trash or under its `.old` name, and the result does not name it. This needs a failing state disk. |

### REUSE

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| REUSE-01 | MUST | met | No authentication, crypto or secret handling. |
| REUSE-02 | SHOULD | met | JSON uses `Codable`, dates use Foundation styles. Minor: `stack.sh` builds `Info.plist` as a text block. |
| REUSE-03 | SHOULD | met | Journal, queue and log folder are what the specs ask for. Spotlight, FSEvents and Quick Look are reused. |
| REUSE-04 | MUST | met | Standard pasteboard, file promises and JSON lines. The own contract comes from 5.8 and 5.9. |
| REUSE-05 | SHOULD | not applicable | The input has no reuse catalogue. The one package matches the build profile. |
| REUSE-06 | SHOULD | partly | `docs/ARCHITECTURE.md` and `REUSE.md` describe a write-ahead journal, undo by reverse plan, observation and an adapter layer, but name almost no pattern. |
| REUSE-07 | MUST | partly | `REUSE.md` exists. The logging row is wrong for the app. Rows are missing for folder reading (`getattrlistbulk`), size counting (`fts`), Finder list reading (an undocumented format) and text, size and date formatting. |
| REUSE-09 | SHOULD | met | No copied or patched library code. |

### NFR

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NFR-05 | SHOULD | partly | Several reads and caches are capped. Not capped: Spotlight results are all collected before the first 200 are kept (`Spotlight.swift:28-29`). A timed-out search thread runs on (`:39`). The undo stack grows for the whole session (`OperationQueue.swift:27`). Journals and moves are read whole (`StateFolder.swift:26`). |
| NFR-06 | MUST | partly | The specs give a 10 minute restore and loss since the last backup. `docs/README.md` only says to copy the folder. The restore was not tested, and `QUALITY.md` says so. |
| NFR-13 | MUST | partly | `QUALITY.md` has most targets. It neither measures nor lists as unmeasured: the 1 hour memory growth run (WRF-R29), outside change shown within 2 s, and first preview within 500 ms (I am not sure the last one belongs to this phase). |

### PRIN

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| PRIN-01 | MUST | partly | `Rehearsal` runs a whole run on a mirrored file system only to check a test stop point (`MemoryFileSystem.swift:544`). It ships in the release core. Settings are parsed twice (`DataFiles.swift:74`, `Preferences.swift:20`). |
| PRIN-02 | MUST | met | What I sampled traces to stories, 5.8, 5.9 or a listed choice. |
| PRIN-03 | SHOULD | met | Each protocol I checked has a second use: `FileSystem`, the stores, the clock, `World`, `AppFiles`, `Promise`. |
| PRIN-05 | MUST | met | Values that vary are settings (`Preferences.swift`). Fixed limits come from the specs. |
| PRIN-06 | MUST | met | Every setting has a default, and a first start needs no file. |

### NAT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NAT-01 | MUST | partly | Menu bar, keys and alerts follow the guidelines. The app menu has no About item (`Menus.swift:248-255`). |
| NAT-02 | SHOULD | partly | Mostly clear names. Some long unlabeled parameter lists: `Panes.swift:177-179`, `OperationQueue.swift:100-102`. |
| NAT-04 | MUST | partly | There is one core and all file changes go through it. The app repeats rules: move or copy (`Actions.swift:273`), name validation (`:369-371`), Trash listing (`Panes.swift:164`). Failure reasons call `access` and `lstat` directly, past the file system seam (`Changes.swift:529,542`). |
| NAT-10 | MUST | met | No sandbox, as ADR-001 decides. `codesign` shows hardened runtime and no entitlements on `Werf.app`. The reasons are in `SECURITY-SCAN.md`. |
| NAT-11 | MUST | partly | No user content in either log. No `Logger` in the app (finding 4). No secrets to keep. |
| NAT-12 | SHOULD | not met | Recounts are not held back (finding 1). The ghost timer runs every 0.1 s with no tolerance (`ListView.swift:242`). AD-20 asks for low priority counting, and no priority is set. |
| NAT-14 | SHOULD | met | Only `swift-argument-parser`, with reason, licence and last release in `REUSE.md`. |
| NAT-16 | MUST | partly | `docs/FILES.md` describes the files, with an example for only one data file and none for the journal or moves. Data files keep unknown fields. The journal rejects unknown line types and versions (finding 2). `finder.json` has no version. |
| NAT-18 | MUST | met | Delivered names are cleaned (`ItemName.fromOutside`), nothing goes to a shell, and the Spotlight text is escaped. Minor: some messages show a raw name (`Changes.swift:147`). |
| NAT-19 | MUST | not met | Finding 5. |
| NAT-20 | MUST | not applicable | The first reference set follows an approved look, which this build does not have yet. No comparison tooling exists, and `DEVIATIONS.md` does not mention it. |

### Seen outside the 34 rules

- **Main thread (NAT-03).** `Recovery.run` is a nonisolated async function in a module with `NonisolatedNonsendingByDefault`. Called from the app, it therefore runs on the main actor, with all its renames and deletes (`Changes.swift:616-618`). Data file loads and saves, and several volume lookups, also run there. A slow or hung disk would freeze the window.
- **Coordination (NAT-06).** Saves are atomic and coordinated. `UserDataFolder.load` reads without coordination.
- **Time (NAT-09).** Mostly behind the clock. The search time limit uses wall time (`World.swift`, `withLimit`), so a clock change moves it.

## 3. Disagreements with the build's own documents

The three documents give no verdict per rule, so I compared their claims.

| Claim | What the code shows |
|---|---|
| `REUSE.md`: "Log: os.Logger. Codes only" | Not true for the app. It has its own `LogFolder` only. |
| `QUALITY.md`: idle CPU 0.20 %, met | Measured with two quiet test folders for 40 s. It does not cover a real Home folder with steady writes, where finding 1 applies. |
| `QUALITY.md`, "Not measured" | Leaves out the 1 hour memory growth run and the 2 s outside change target. |
| `docs/ARCHITECTURE.md`: "Slow work never runs on the main thread" and "every file change" | Recovery changes files on the main actor. |
| `docs/ARCHITECTURE.md`: on a conflict "Werf keeps its own and saves the other file beside it" | Not when saving the copy fails. |
| Comment at `Panes.swift:566`: a busy folder "is counted once a second" | Nothing limits the rate. Each event cancels and restarts. |
| `DEVIATIONS.md` | Does not list the missing `Logger`, the literal layout values or the missing screenshot comparison. |

I agree with `SECURITY-SCAN.md` on entitlements and hardened runtime for `Werf.app`. I did not repeat the Trivy scan.

## 4. Findings for the next run

**Fix in the code**

1. Throttle recounts per folder. Do not cancel a running count for an event in another or a hidden folder. Add a timer tolerance.
2. Handle each journal on its own in recovery. Set a bad one aside, tell the user and log it.
3. Overwrite a data file only after the conflict copy is saved.
4. Mark recovery `@concurrent`.

**Change in the briefs, decisions or rules**

1. **NAT-12:** require an idle measurement on a folder tree with steady writes, with Home open, not only on quiet test folders.
2. **OWT-A10 and FD3:** ask for failure tests of Werf's own files: a corrupt or newer journal, a failed journal write after a move, a failed conflict copy.
3. **NAT-03:** say that no file change may run on the main actor, and name the `NonisolatedNonsendingByDefault` trap. Ask for a test or an assertion.
4. **NAT-11:** say whether the JSON log folder replaces `Logger` or comes on top of it. Now the rule and ARCHITECTURE want both, and the build did one.
5. **NAT-19:** make it an automatic check for number literals in `Views/`. Add the missing tokens to `THEME.md`, such as panel widths and the settings window size.
6. **NAT-01:** list the standard menu items, including About, in the step 4 screens.
7. **NAT-20:** say at which step the first screenshots are approved and who builds the comparison.
8. **REUSE-07:** require each row of `REUSE.md` to point to a file, so a false row is easy to see.
9. **NFR-13:** give step 70 the full list of NFR rows from ARCHITECTURE 7, each with a value or a reason.
