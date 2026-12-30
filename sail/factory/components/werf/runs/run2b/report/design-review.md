# Design review

## In short

I reviewed 34 rules (24 MUST, 10 SHOULD) by reading the code. I ran no build or test. My only check on a binary was reading the signature of `Werf.app`. Paths are relative to `build/work/`, and most source paths leave out `Sources/`.

| Level | met | partly | not met | not applicable |
|---|---|---|---|---|
| MUST (24) | 11 | 10 | 1 | 2 |
| SHOULD (10) | 6 | 3 | 0 | 1 |

| Prefix | met | partly | not met | not applicable |
|---|---|---|---|---|
| DDD (2) | 1 | 1 | 0 | 0 |
| OWT (5) | 3 | 2 | 0 | 0 |
| REUSE (8) | 5 | 2 | 0 | 1 |
| NFR (3) | 0 | 3 | 0 | 0 |
| PRIN (5) | 4 | 1 | 0 | 0 |
| NAT (11) | 4 | 4 | 1 | 2 |

The core is strong. Changes are journaled, renames never replace, and items are checked by fingerprint just before a change.

**Five most important findings**

1. **The reuse and logging claim is wrong.** `REUSE.md` says the log is `os.Logger`. The app writes its own JSON log with its own rotation (`WerfSystem/UserDataFolder.swift`, `LogFolder`). The only `Logger` is in the test tool (`werfcore-test/World.swift:120`).
2. **A failed journal write can break a run.** This comes from reading and was not reproduced. In `WerfCore/Runner.swift:227-260`, the `end` line is written inside the same `do` as the change. If it fails, a finished item is recorded as failed and the write is tried again. If that fails too, the run throws. The queue then drops the undo data of every finished item (`OperationQueue.swift:86-88`). A full start disk is a realistic trigger.
3. **"Empty Trash" is invisible to quit and eject.** It runs on a private queue (`TrashKeeper.swift:56-57`). `quit()` only looks at `runs` (`Werf/Model/Dialogs.swift:122`). Eject only asks the app's queue. Werf can quit in the middle of a final delete without asking.
4. **The design tokens rule is not met.** Views hold many literal sizes, spacings and icon names, for example `SettingsView.swift:30,42,257`, `PanelViews.swift:13-16` and `SidebarView.swift:187`.
5. **Some bounds are missing.** AD-20 caps folder sizes at 2,000 folders, and I found no cap (`Panes.swift:27,586`). Undo data grows for the whole session (`OperationQueue.swift:27`). Spotlight collects every hit before 200 are kept (`Spotlight.swift`, `find`).

## Verdicts

### DDD

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| DDD-03 | MUST | partly | Terms are in ARCHITECTURE 3.1 and three are in the input glossary. The build has no glossary of its own. No CDM class is given, and a local app has no CDM. |
| DDD-14 | MUST | met | Finder's list and cloud folder names are translated in one place (`WerfSystem/MacPlaces.swift`). The core speaks its own terms. |

### OWT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| OWT-A02 | MUST | met | Test seams of 5.9 are behind `WERF_TEST` (`Package.swift`). `check-release.sh` looks for their names. |
| OWT-A04 | MUST | met | No network data and no secrets. State and data folders are 0700 and files 0600. |
| OWT-A08 | MUST | met | Finder's archive is unarchived with a class list (`MacPlaces.swift`, `read`). Other input is decoded with `Codable`. |
| OWT-A09 | MUST | partly | Refusals go to the file log (`Changes.swift:131`). The app never uses unified logging or the `security` kind of ARCHITECTURE 5.3. |
| OWT-A10 | MUST | partly | Recovery and fail-closed choices are good. The journal write path is weak (finding 2). A partial line followed by a later append could also make recovery set the whole journal aside (`StateFolder.swift`, `write`; `JournalRecord` in `Storage.swift`). |

### REUSE

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| REUSE-01 | MUST | met | No own authentication or cryptography. Rights and locks come from macOS. |
| REUSE-02 | SHOULD | met | JSON and dates use Foundation. Note: `mdutil` text output is matched for "Indexing enabled" (`Spotlight.swift`). |
| REUSE-03 | SHOULD | met | No own store, broker or index. The journal and log files follow the specs. |
| REUSE-04 | MUST | met | No network protocol. Files and tool output are JSON. |
| REUSE-05 | SHOULD | not applicable | The input has no reuse catalogue. |
| REUSE-06 | SHOULD | partly | Good patterns are used (write-ahead journal, ports with two backends, optimistic checks). Neither `docs/ARCHITECTURE.md` nor `REUSE.md` names one. |
| REUSE-07 | MUST | partly | `REUSE.md` exists per capability. The log row is wrong, and the own log rotation is not recorded. |
| REUSE-09 | SHOULD | met | No copied or patched library code. |

### NFR

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NFR-05 | SHOULD | partly | Data and input files are capped. See finding 5. Journals and `moves.jsonl` are also read whole (`StateFolder.swift`, `lines`). |
| NFR-06 | MUST | partly | Targets are in WRF-R48. The build docs give no RTO, RPO or restore steps. The restore was not tested (left to a person). |
| NFR-13 | MUST | partly | Most targets are measured. `QUALITY.md` neither measures nor lists first preview (500 ms), outside change shown (2 s) or long use (WRF-R29). |

### PRIN

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| PRIN-01 | MUST | partly | Two readers of the data folder with different rules (`DataFiles.swift` and `UserData.swift` with `Preferences.swift`). A 573-line file holds the in-memory file system and the rehearsal for a test option, inside the product core. The queue is built twice (`AppModel.swift:161-164`). |
| PRIN-02 | MUST | met | I found no command or setting without a source. Test hooks trace to FD3, 5.8 and 5.9. |
| PRIN-03 | SHOULD | met | The main protocols have a real backend and a test one. |
| PRIN-05 | MUST | met | User settings are in `settings.json`. Other limits are fixed by the specs. Cloud drive names are listed twice (`MacPlaces.swift`, `AskedFolders.swift`). |
| PRIN-06 | MUST | met | Every setting has a default. A missing or broken file gives defaults. |

### NAT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NAT-01 | MUST | met | Standard menus, Window and Help, alerts and Settings. Judged from code only. No screen was looked at. |
| NAT-02 | SHOULD | met | Names read clearly and use roles. |
| NAT-04 | MUST | partly | One core exists. The app repeats name validation (`Actions.swift:400-403`, compare `ItemName.validate`). It also decides locked or read-only (`Changes.swift:562-585`), keeps its own `finder.json` format and missing-drive rule (`Places.swift:468`), and merges the Trash list (`Panes.swift`, `readNow`). |
| NAT-10 | MUST | not applicable | ADR-001 waives the sandbox. Hardened runtime is on and there are no entitlements. |
| NAT-11 | MUST | partly | No secrets, and no names in the log. No `Logger` and no privacy markers in the app. |
| NAT-12 | SHOULD | partly | Targets are stated. The ghost timer runs at 0.1 s with no tolerance while a plan waits (`ListView.swift:243`). `withLimit` polls every 0.1 s (`World.swift:243`). A shown folder that keeps changing is walked again and again, resting only as long as the last count took (at most 60 s), four at a time (`Panes.swift`, `startCounts`). |
| NAT-14 | SHOULD | met | One package, listed with reason, licence and release. Only the test tool uses it. |
| NAT-16 | MUST | partly | Data files have a grammar and version. `finder.json` and `trash-question.json` have no version. An unreadable `finder.json` is silently replaced. A newer data file with another shape would be renamed as broken, not kept read only (`UserData.swift`, `parse`). |
| NAT-18 | MUST | met | No App Intents or URL schemes. Promised names are cleaned (`ItemName.fromOutside`), Spotlight text is escaped, and nothing goes to a shell. See the note on plans below. |
| NAT-19 | MUST | not met | Finding 4. |
| NAT-20 | MUST | not applicable | No look is approved yet. I found no reference pictures and no comparison step. |

### Data integrity notes (outside the 34 rules)

- **Data files (NAT-06).** `UserData.save` reads, compares and writes in separate steps. The read is not coordinated (`UserDataFolder.load`). Another program can write in between and lose its change.
- **Plans from outside.** `Planner.accept` does not clear or check `restore`, `copied`, `original` or `details` in a step. `Runner.bringBack` renames what `restore` names. Only the test tool reads plan files, and paths stay inside the root.
- **Time (NAT-09).** Progress and recount timing use `ContinuousClock` directly, not the core clock.

## Disagreements with the build's own documents

The build's documents give almost no verdict per rule id. So I compare their claims.

| Claim | My finding |
|---|---|
| `REUSE.md`: Log is `os.Logger`, codes only | False for the app. It is an own file log. "Codes only, never a name" does hold. |
| `REUSE.md`: swift-argument-parser is "Named in build.yaml" | This run's `build.yaml` does not name it. It may come from run 1. |
| `TRACEABILITY.md`: O4 covers NAT-12 and AD-20 (Panes) | The rest time exists. I found no 2,000 folder cap. |
| `QUALITY.md`: "Plans from outside are checked again" | Only partly. Undo fields in a step pass unchecked. |
| `QUALITY.md`: idle CPU and memory met | True as measured: 40 s, screen locked, two folders of 1,000 items. It says so. It does not exercise the ghost timer or recounts. |
| `QUALITY.md`: "Not measured" list | Incomplete (see NFR-13). |
| `DEVIATIONS.md` | Does not list the literal values (NAT-19), the missing unified logging, or the missing AD-20 cap. |

I found nothing that the build reports as not met and that I find met.

## Findings for the next run

**Briefs**
- Ask for one line per review rule with a verdict and evidence. Today wrong claims have no place to be challenged.
- Require every "Reused" row in `REUSE.md` to name the file that uses it. A simple search would have caught the log row.
- Ask `QUALITY.md` to list every row of ARCHITECTURE section 7 as measured or not measured.
- Ask for fault tests where the state folder is full or read only, not only the target disk.
- Say that every file change, including "Empty Trash", goes through the one queue that quit and eject look at.

**Decisions**
- Settle logging: unified logging, the file log of 5.3, or both, and which events count as security events.
- Say where values go that are not in THEME.md. Add the missing sizes to THEME.md before step 70.
- Name a bound for undo data and for Spotlight results.
- Say whether the Trash of a test run and the rehearsal may live in the product core.

**Rules**
- NAT-19 needs a tool check for literal numbers and symbol names in view code. Reading does not scale.
- NAT-10 should record the ADR waiver in `rules.json`, so reviewers get the same verdict.
- DDD-03 should say what a local app without a CDM must deliver.
- Make NAT-06 also a review rule. A test rarely hits the gap between read and write.

**Assumptions**
- "Not applicable" for NAT-10 rests on ADR-001, and for NAT-20 on the lack of an approved look.
- I did not read every view and model file in full. A "met" for NAT-01, NAT-02 and PRIN-02 is weaker for that reason.
