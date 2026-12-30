# Design review

**How I did this.** I judged from the code and read no tests, reports or other runs. I built and ran nothing. I only read the two app signatures with `codesign -d`. I wrote one scratch file, `/tmp/r.txt` (the rule list), outside the build.

**Limits.** I read the security, data, system and helper code closely and sampled the large view and model files. `PRIN-02` and `NAT-01` are spot checks. I read `REUSE.md`, `QUALITY.md` and `DEVIATIONS.md` after most of the code, but before I settled every verdict.

**Assumptions.**
- `NAT-10` in `rules.json` still demands the sandbox. The project's `specs/RULES.md` and ADR-001 replace it. I judged the project version.
- There is no `reuse-catalogue.yaml`.

## 1. In short

34 rules reviewed.

| Level | Met | Partly | Not met | N/a |
|---|---|---|---|---|
| MUST (24) | 13 | 11 | 0 | 0 |
| SHOULD (10) | 3 | 5 | 1 | 1 |

| Prefix | Met | Partly | Not met | N/a |
|---|---|---|---|---|
| DDD (2) | 1 | 1 | 0 | 0 |
| OWT (5) | 3 | 2 | 0 | 0 |
| REUSE (8) | 2 | 4 | 1 | 1 |
| NFR (3) | 1 | 2 | 0 | 0 |
| PRIN (5) | 5 | 0 | 0 | 0 |
| NAT (11) | 4 | 7 | 0 | 0 |

**Five most important findings**

1. **Git may still run a program from a repository (plausible, not tested).**
   - The build blocks hooks, the file monitor and filters (`GitStatus.swift:126-186`).
   - It does not block lazy fetch in a partial clone: no `GIT_NO_LAZY_FETCH`, no protocol limit, no `core.sshCommand` override.
   - Rename detection is forced on. A crafted downloaded `.git` could then make `git status` fetch a missing blob and run `core.sshCommand`.
   - Opening the folder with the Git column would be enough. It would also use the network.
2. **A change from another program can be lost in the data folder.**
   - `UserData.save` reads and compares outside file coordination (`UserData.swift:313-323`).
   - Only the later rename is coordinated, and `load` never is (`UserDataFolder.swift:25`).
   - A sync app that writes between the two is overwritten, with no conflict copy.
3. **Domain and safety rules live in the app (`NAT-04`).**
   - `Recorder.swift` decides what is copied and what counts as a change.
   - `PreviewReader.swift:111-124` decides what may go to Quick Look.
   - `DEVIATIONS.md` (run 3b, point 6) named this as not repaired.
4. **Some refused or widening access is not logged (`OWT-A09`).**
   - A data file that tries to switch on a guarded setting or add an always-allowed folder gets a notice but no log line (`Claude.swift:96-110`).
   - A tool call refused by the gate is not logged either (`LinkDesk.swift:215`).
5. **Idle polling, against the build's own claim (`NAT-12`).**
   - Each open terminal wakes five times a second for as long as it lives (`TerminalProcess.swift:69`).
   - No timer in the app sets a tolerance.
   - `QUALITY.md` and `docs/ARCHITECTURE.md` say nothing looks once a second.

## 2. Verdicts

### DDD

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| DDD-03 | MUST | partly | The glossary is `ARCHITECTURE.md` 3.1. It has terms and definitions but no CDM class column. Compare, lens and mark are not in that table. |
| DDD-14 | MUST | met | Each outside model is translated in one place: `HookReport`, `SessionFile`, `GitStatus`, `ZipFiles`, `MacPlaces`, `FinderTags`. |

### OWT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| OWT-A02 | MUST | met | Socket mode 0600 and caller check (`LinkSocket.swift:150`, `Callers.swift`). The test build is separate and `check-release.sh` checks it. |
| OWT-A04 | MUST | partly | No network code of its own, CryptoKit, no secrets. Earlier versions of user files sit unencrypted in `state/versions` (0700). Reliance on FileVault is not stated. |
| OWT-A08 | MUST | met | Pinned packages, zip CRC and size checks (`ZipFiles.swift`), strict git parsing, allowed-class unarchiving (`MacPlaces.swift:140`). |
| OWT-A09 | MUST | partly | `SecurityCode` lines exist. Widening by file and gate refusals are not logged (finding 4). |
| OWT-A10 | MUST | met | Journal and recovery, unpack into a temporary place, `access.json` judged fail closed (`Access.swift:80-97`), plugin install rolled back (`Connect.swift`). |

### REUSE

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| REUSE-01 | MUST | met | SHA-256 from CryptoKit (`Access.swift:46`). Caller identity from macOS code signatures. |
| REUSE-02 | SHOULD | partly | Own zip directory reader **and writer** (`Zip.swift`), own parser for highlight.js HTML (`PreviewReader.swift`, `CodeColours.parse`), own `file://` parsing (`Previews.swift`, `MarkdownRules.place`). Only the zip reader is recorded. |
| REUSE-03 | SHOULD | met | FSEvents, Spotlight, `NSCache`. Journal, queue and undo are built with a recorded reason. |
| REUSE-04 | MUST | partly | Claude tools use MCP. Helper to app is an own line-JSON envelope on a Unix socket (`Link.swift`). XPC is not discussed in `REUSE.md`. |
| REUSE-05 | SHOULD | n/a | No reuse catalogue in the input. |
| REUSE-06 | SHOULD | partly | Known patterns are used well (write-ahead journal, ports with a second backend). The build's notes name none of them as patterns. |
| REUSE-07 | MUST | partly | `REUSE.md` is good but misses the own rotating log (`LogFolder`), the zip date writer, the highlight parser and the Finder list unarchiving. It says `openpty`; the code uses `posix_openpt`. |
| REUSE-09 | SHOULD | not met | SwiftTerm is copied into `Vendor/SwiftTermView`, minus one shader, plus one hand-written file. The reason is recorded, and `check-vendor.sh` matches what I saw. That script is not run by `stack.sh`. |

### NFR

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NFR-05 | SHOULD | partly | Many caps are good (socket, plans, thumbnails, logs). The gaps are listed below the table. |
| NFR-06 | MUST | partly | Restore time and data loss are in WRF-R48. Availability is n/a there. The restore is not tested, and the build's docs do not state how to restore. |
| NFR-13 | MUST | met | `QUALITY.md` has measurements and a "Not measured" list with reasons. |

The `NFR-05` gaps:
- SVG files are read whole before the size check (`PreviewReader.swift:174`), and the user's picture has no cap (`TagFiles.swift:69`).
- Git output may reach 256 MB (`GitReader.swift:76`), close to the 300 MB memory target.
- A zip's central directory and item list are limited only by the file size.
- The undo stack has no cap (`OperationQueue.swift:29`).

### PRIN

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| PRIN-01 | MUST | met | I found no layer or framework without a need. |
| PRIN-02 | MUST | met | Spot check of settings and formats only. |
| PRIN-03 | SHOULD | met | `FileSystem`, `UserDataStore`, `World` and `WerfClock` serve tests or a second backend. |
| PRIN-05 | MUST | met | Settings have defaults in `Preferences.swift`. Note: git and claude search paths are constants (`GitReader.swift:26`, `World.swift:411`), and git has no override. |
| PRIN-06 | MUST | met | All settings default. No file is needed at first start. |

### NAT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NAT-01 | MUST | met | Menus, sheets, settings, notifications and accessibility identifiers are present. Read from code only. Menu titles are fixed English. |
| NAT-02 | SHOULD | met | Names read clearly and show roles. |
| NAT-04 | MUST | partly | One core is shared. Rules also sit in `Recorder`, `PreviewReader`, `LinkDesk` (tab and ownership rules, `:257`, `:320`) and `Lenses`. |
| NAT-10 | MUST | met | Project version: hardened runtime flag set and no entitlements on `Werf.app`, outside the sandbox (ADR-001). |
| NAT-11 | MUST | met | No secrets. Logger lines carry codes only (`AppModel.swift:664-669`, `World.swift:120-126` of the test program, `Recorder.swift:123`). |
| NAT-12 | SHOULD | partly | Idle targets are met in `QUALITY.md`. The terminal poll, no tolerances and a 10 fps redraw while ghost rows wait (`ListView.swift:588`) remain. |
| NAT-14 | SHOULD | partly | Direct packages have reason, licence and date. Transitive packages have no last release. |
| NAT-16 | MUST | partly | `FILES.md` gives tables and one example, not a grammar with examples per format. Log lines and `trash-question.json` have no version. Rewriting `changes.jsonl` drops unknown fields of the same version. |
| NAT-18 | MUST | partly | Link messages, plans, pastes, pinned items and zips are checked well. The git gap (finding 1) is input from another program that may reach a shell. |
| NAT-19 | MUST | partly | Colours and fonts come from `Theme`. About 30 literal padding and spacing values are in the SwiftUI views (for example `PanelViews.swift:249`, `:310`), and literal offsets are in `ListView.swift:356-367`. |
| NAT-20 | MUST | partly | 74 pictures and `pictures.py`, which fails on a difference. Neither `stack.sh` nor `smoke.sh` runs it. The owner has not approved the set. |

## 3. Disagreements with the build's own documents

The build's documents rarely claim a rule by id, so most of these are claims about behaviour.

**The build says it is fine; I disagree**
- `docs/ARCHITECTURE.md` says "A view takes every colour and size from `Theme`". Spacing and offsets do not.
- It says views "hold no rules" and WerfLink holds none. The views may be clean, but the app model holds rules.
- It says "Nothing looks once a second", and `QUALITY.md` explains 0 % idle that way. The terminal thread wakes five times a second.
- `REUSE.md` is presented as the full record per capability. It is not complete (`REUSE-07`).
- `SECURITY-SCAN.md` says the options against programs of a repository are in one place. They are, but lazy fetch is not covered.
- "Before each save it reads the file again" is true. It does not make the save safe against a concurrent writer.

**The build reports a gap that is now closed or smaller**
- `DEVIATIONS.md` run 3b says state files have no version. Most now do (`StateFolder`, `FILES.md`).
- It says no log line is written when access is widened. Lines now exist for changes by the user, but not for attempts by a file.
- The run 3b list (`NAT-04`, `NAT-19`, the timer) is not restated for run 5. A reader cannot tell what is still open.

**`QUALITY.md`**
I found nothing that contradicts its measured numbers, and I could not verify them by reading.

## 4. Findings for the next run

**Fix in the build**
1. In `GitCall`, set `GIT_NO_LAZY_FETCH=1`, allow no transport protocol and neutralise `core.sshCommand`. First add a test with a crafted partial clone to confirm finding 1.
2. Do the read, merge and write of a data file inside one coordinated access, and coordinate reads too.
3. Log attempted widening and gate refusals.
4. Move the recorder's decisions and the preview safety classes into `WerfCore`.
5. Replace the terminal's 200 ms poll with a dispatch source or a wake-up pipe.

**Change in briefs, decisions and rules**
- Update `NAT-10` in `rules.json` to the project version. As written it fails every build.
- Require a status table in `DEVIATIONS.md`, carried across runs: rule id, open or closed, since which run.
- Turn parts of review rules into tool checks: literal spacing in views (`NAT-19`), sleeps and polls without tolerance (`NAT-12`), `Data(contentsOf:)` without a size check (`NFR-05`).
- Say what `NAT-04` counts as domain logic: every rule about safety, limits or ownership goes in the core.
- State for git: no program from the repository **and no network**, with the partial-clone case as a criterion.
- For `DDD-03`, either require the CDM class column or waive it for apps without a CDM.
- For `REUSE-06`, ask for a short "patterns" table in the design notes.
- Decide whether `OWT-A04` accepts FileVault for local copies, and write that down.
- Ask for `check-vendor.sh` and the picture comparison to run as part of the finish line.
