# Design review

## 1. In short

34 rules reviewed. This is a review by reading. I ran no build, test or app. I read the main paths and searched the rest, so "met" means I found no breach. Paths are relative to `work/`.

| Level | Met | Partly | Not met | N/A |
|---|---|---|---|---|
| MUST (24) | 11 | 12 | 1 | 0 |
| SHOULD (10) | 4 | 5 | 1 | 0 |

| Prefix | Met | Partly | Not met |
|---|---|---|---|
| DDD (2) | 1 | 1 | 0 |
| OWT (5) | 4 | 1 | 0 |
| REUSE (8) | 3 | 4 | 1 |
| NFR (3) | 0 | 3 | 0 |
| PRIN (5) | 4 | 1 | 0 |
| NAT (11) | 3 | 7 | 1 |

The five most important findings:

1. **Fixed sizes in UI code (NAT-19).** Views and the Markdown page hold many literal sizes, spacings and font factors. Run 4 removed the fixed colours only.
2. **Terminal wake-ups (NAT-12).** Each tab's reader wakes every 200 ms (`Sources/WerfSystem/TerminalProcess.swift:69`). The writer retries every 5 ms while a program does not read its input (`:117-129`). No timer or sleep sets a tolerance.
3. **Unbounded work (NFR-05).** Spotlight collects every hit before the cut to 200. The `mdutil` call has no time limit. An SVG is read whole before its size is checked. Pictures in a Markdown page have no count limit.
4. **Refused widening is not logged (OWT-A09).** A data file that tries to switch on a guarded setting gives a notice but no log line (`Sources/Werf/Model/Claude.swift:96-109`).
5. **Rules outside the core (NAT-04).** Change recording, session tool rules and preview safety rules sit in the app. The data files also have two separate readers.

## 2. Verdicts

### DDD

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| DDD-03 | MUST | partly | The glossary is `ARCHITECTURE.md` 3.1; `work/` has none. It maps no CDM class. Phase 3 terms (preview area, filmstrip, theme) are missing. UI and tools use both "boat" and "stack". |
| DDD-14 | MUST | met | Claude Code's formats are translated in one place (`WerfCore/Sessions.swift`, `SessionFile` and `HookReport`). Finder tags are translated in `Tags.swift` and `FinderTags.swift`. |

### OWT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| OWT-A02 | MUST | met | The test build is behind `WERF_TEST`, and `check-release.sh` checks for it. The socket is 0600 and the folders 0700. |
| OWT-A04 | MUST | met | No network client. CryptoKit and `SecCode` are used. I saw no secrets. |
| OWT-A08 | MUST | met | The helper and Claude Code are checked by signature (`Processes.swift`, `Signatures`). Packages are pinned exactly. Input is decoded into typed values. |
| OWT-A09 | MUST | partly | User choices and refused callers are logged. `verdict.widened` and `verdict.added` are not (`Claude.swift:96-109`). |
| OWT-A10 | MUST | met | Access doubts fail closed (`WerfCore/Access.swift`). Journal, recovery and atomic saves are in place. Minor: `StateFolder.write` swallows errors (`VersionFolder.swift`, the extension). |

### REUSE

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| REUSE-01 | MUST | met | `SecCode`, CryptoKit and CommonCrypto. No own cryptography or token checks. |
| REUSE-02 | SHOULD | partly | Own `file://` handling (`Previews.swift`, `MarkdownRules.place`), own encoding detection (`TextReader`), `mdutil` output matched as text (`Spotlight.swift:24`), Info.plist built as a string (`stack.sh`). |
| REUSE-03 | SHOULD | met | FSEvents, Spotlight and `flock` are used. The journal and queue are specific to file changes. |
| REUSE-04 | MUST | partly | MCP uses the official SDK. App and helper talk through an own JSON-line protocol (`LinkSocket.swift`, `Link.swift`). AD-08 decides the socket. |
| REUSE-05 | SHOULD | met | There is no reuse catalogue. The packages match those in `build.yaml`. |
| REUSE-06 | SHOULD | partly | Good patterns are used (write-ahead journal, ports for disk, clock and world). `REUSE.md` and `docs/ARCHITECTURE.md` name none of them. |
| REUSE-07 | MUST | partly | `REUSE.md` is detailed, but one row is stale. `:34` says SVG is shown as plain text; run 4 draws it. Encoding detection and the message format are not recorded as built. |
| REUSE-09 | SHOULD | not met | SwiftTerm is copied into `Vendor/` without its shader. The reason is recorded. `check-vendor.sh` is not run by `stack.sh`. |

### NFR

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NFR-05 | SHOULD | partly | Many good caps exist (thumbnails, log, callers, steps). Gaps: `Spotlight.swift:29-38` (all hits), `:10-26` (no time limit), `PreviewReader.swift` `Pictures.drawing` (reads before the check), `MarkdownPage.swift` `add(image)` (no count limit). |
| NFR-06 | MUST | partly | RTO and RPO are in architecture section 7, and `docs/README.md` says what to copy. The restore was never run. The state folder is excluded from backups. |
| NFR-13 | MUST | partly | Most targets are measured. The long-use run (WRF-R29) and "outside change shown in 2 s" are neither measured nor listed as not measured in `QUALITY.md`. |

### PRIN

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| PRIN-01 | MUST | partly | `DataFiles` with `DataFolder` (tool) and `DataDocument` with `UserDataFolder` (app) read the same files twice, with the 16 MB limit repeated. Otherwise the design is plain. |
| PRIN-02 | MUST | met | I found no extra command or setting in a spot check. |
| PRIN-03 | SHOULD | met | The main protocols have a second backend or a test double. |
| PRIN-05 | MUST | met | Values that vary are in `Preferences.swift`, with ranges. |
| PRIN-06 | MUST | met | Every setting has a default. A missing or broken file falls back to it. |

### NAT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NAT-01 | MUST | partly | The menu bar and keys are there. Settings use own pill tabs (`settings-general.png`). Sizes are cut to "800 byt..." (`window.png`). Help holds only the log command (`Menus.swift`). |
| NAT-02 | SHOULD | met | Names read well at the point of use. A few are very short. |
| NAT-04 | MUST | partly | The core holds most rules and both front ends use it. Exceptions: `Werf/Model/Recorder.swift`, `LinkDesk.swift` (tab and boat rules), `PreviewReader.swift` (which kinds may reach Quick Look). |
| NAT-10 | MUST | partly | No sandbox and no bookmarks, accepted in ADR-001. Hardened runtime and no entitlements (`stack.sh`, `SECURITY-SCAN.md`). |
| NAT-11 | MUST | met | No secrets to store. `LogLine` holds codes and counts only (`Records.swift`). |
| NAT-12 | SHOULD | partly | Targets are stated and events replace most polling. See finding 2. The ghost animation is a 10 Hz timer without tolerance while a plan shows (`ListView.swift:451`). |
| NAT-14 | SHOULD | partly | Direct packages are fully listed. The transitive ones have no last release, and `swift-cmark` has no licence in `REUSE.md`. |
| NAT-16 | MUST | partly | Files have versions and unknown fields are mostly kept. `docs/FILES.md` is a table with one example, not a grammar. `trash-question.json` has no version (`StateFolder.swift:119`). |
| NAT-18 | MUST | met | Tool input is typed (`SessionTools.swift`). Plans are shown first. Foreign pins are listed first. Paste drops control characters. Paths with control characters are not typed in. |
| NAT-19 | MUST | not met | Examples: `BoatView.swift:76-85`, `LowerView.swift:259-298`, `ListView.swift:239-306`, `SettingsView.swift:44,511`, `Dialogs.swift:339-346`, `MarkdownPage.swift:132-133`. |
| NAT-20 | MUST | partly | 63 pictures with a fixed clock. Not yet approved. Not every surface is there in light and dark. Neither `smoke.sh` nor `stack.sh` runs `pictures.py`, so a difference fails no build. |

## 3. Disagreements with the build's own documents

The build gives no verdict per rule. I compared its claims.

**Claimed as fixed or met, but I find partly:**

- **NAT-16 (P4).** `EXTEND-NOTES.md` cites versions in the state files. `trash-question.json` has none, and there is no grammar.
- **NAT-12 (P5).** `QUALITY.md` says "nothing looks once a second". That holds for processes, but the terminal reader looks five times a second. The 0 % idle figure is one 40-second run; the target asks for 5 minutes.
- **OWT-A09 (P6).** `EXTEND-NOTES.md` says a line is written when a setting gives more or less access. Refused widening by a file still writes none.

**Claims that are not true or not complete:**

- `QUALITY.md` says a wait for another program ends after 30 seconds. `mdutil` has no limit (`Spotlight.swift:22-23`).
- The run 4 table in `QUALITY.md` leaves out several run 3 targets (one bar, filter, ghost files, hook time). It does not say they were not measured again.
- `REUSE.md:34` contradicts `REUSE.md:47` and the code on SVG.

**Stale:**

- `DEVIATIONS.md` (run 3b, item 6) still lists NAT-04, NAT-16, NAT-19, the timer and OWT-A09 as open. Run 4 does not say which are closed. NAT-19 sizes and NAT-04 are still open.

**Agreed:** NAT-04 is not finished, as the build said in run 3b. NAT-20 approval is open. I saw nothing the build reports as unmet that I find met.

## 4. Findings for the next run

**Code brief**

- Replace the terminal's timed `poll` with a read source or a wake pipe. Use a write source instead of the 5 ms retry.
- Cap the Spotlight query and put `mdutil` under the time limit. Check SVG size before reading. Cap pictures per page.
- Log refused widening.
- Move the recording, session tool and preview kind rules into `WerfCore`. Keep one reader for the data files.

**Checks to automate**

- NAT-19: fail on numeric literals for size, spacing and font outside `Theme.swift`.
- NAT-20: put `pictures.py` in the finish line, and state which surfaces need light and dark.
- NAT-12: a search for `poll(`, `usleep`, `Task.sleep` and `Timer`, each with a stated reason and tolerance.

**Decisions and rules**

- Mark NAT-10 as waived by ADR-001 in `rules.json`.
- Say whether a private app-to-helper protocol is allowed under REUSE-04.
- Decide on SwiftTerm: install the Metal tools, or record a standing exception to REUSE-09.
- Say what DDD-03 means without a CDM, and require new terms per phase.

**Build documents**

- Ask for one table of open review items with a status per run, in place of history in `DEVIATIONS.md`.
- Ask that stale `REUSE.md` rows be changed, not only new rows added.
- Ask `QUALITY.md` to list every NFR target as measured now, carried over, or not measured.
