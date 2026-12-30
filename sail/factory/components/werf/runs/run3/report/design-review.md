# Design review

All of this comes from reading the code and documents. I ran no build, test or app. I only read the signature of `Werf.app`. There is no reuse catalogue in the input.

## 1. In short

**34 rules reviewed.**

| Level | Met | Partly | Not met | Not applicable |
|---|---|---|---|---|
| MUST (24) | 11 | 10 | 3 | 0 |
| SHOULD (10) | 4 | 4 | 1 | 1 |

| Prefix | Met | Partly | Not met | N/A |
|---|---|---|---|---|
| DDD | 1 | 1 | 0 | 0 |
| OWT | 2 | 3 | 0 | 0 |
| REUSE | 4 | 2 | 1 | 1 |
| NFR | 0 | 3 | 0 | 0 |
| PRIN | 4 | 1 | 0 | 0 |
| NAT | 4 | 4 | 3 | 0 |

**Five most important findings**

1. **The kept earlier versions can be deleted by mistake.**
   - If `versions/changes.jsonl` cannot be read, the list is empty (`VersionFolder.swift:22`). `clean` then removes every kept copy (`VersionFolder.swift:35`, `Recorder.swift:96`).
   - A line that does not decode is dropped (`Changes.swift:131`). Its copy is removed the same way.
   - A failed write of the list is ignored (`Recorder.swift:114`). The next start can then remove the newest copies.
2. **A paste can run commands.**
   - `TerminalScreen.paste` (`TerminalScreen.swift:33`) and `markedPaste` (`PathPlacing.swift:24`) do not remove the end-of-paste mark `ESC[201~` from the text.
   - A file name with control characters is put on the clipboard instead of typed. The user's next paste sends it unchanged.
   - Text after the mark is read as typed keys. I did not try this.
3. **Domain logic lives in the app (NAT-04).**
   - `Recorder.swift` (376 lines) decides what is copied, what counts as a session's change and what is kept. `LinkDesk.swift` holds tool behaviour.
   - No test refers to `Recorder` directly, and the 80% coverage target only covers `WerfCore`.
4. **Security events are missing from the log (OWT-A09).**
   - Switching on terminal access or remote input writes no event (`Claude.swift:124`).
   - A file that tries to widen access shows a notice but writes no event (`Claude.swift:97`).
5. **Werf polls while idle.**
   - A 1 s timer runs from start to quit, because `isFollowing` is always set (`Claude.swift:78`, `Lower.swift:563`).
   - Each open tab also wakes 5 times a second (`TerminalProcess.swift:67`).
   - The architecture says "There is no polling" (6.3).

## 2. Verdicts

Paths are under `build/work/Sources` unless said otherwise.

### DDD

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| DDD-03 | MUST | partly | The only term table is ARCHITECTURE 3.1 in the input. The build's docs have no glossary. No term has a CDM class. |
| DDD-14 | MUST | met | Claude formats are read in `SessionFile` and `HookReport` (`WerfCore/Sessions.swift`). Finder lists are read in `MacPlaces`. |

### OWT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| OWT-A02 | MUST | met | The test world is behind `WERF_TEST`, and `check-release.sh` checks it. Small point: the test seams `testNames` and `helperPath` are compiled into the release (`Callers.swift:10-12`), empty. |
| OWT-A04 | MUST | partly | No network and no own secrets. `versions/` keeps unencrypted copies of whatever Claude changes, possibly `.env` files, with rights 0700. No build document says it relies on FileVault. |
| OWT-A08 | MUST | met | Socket, hook and session input is decoded into fixed types with size limits. Packages are pinned. The caller's signature is checked (`Processes.swift`, `Signatures`). |
| OWT-A09 | MUST | partly | Calls refused, permission given or taken back and marked presses are logged. Guarded settings, widened files and `ans.off` or `ans.version` refusals are not. |
| OWT-A10 | MUST | partly | `Gate`, `AccessMemory` and the shell start fail closed. The version list fails open (finding 1). If the socket or version folder fails, Claude support is off without a message (`LinkDesk.swift:139,147`). |

### REUSE

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| REUSE-01 | MUST | met | `SecCode` checks callers. SHA1 comes from CommonCrypto, only to name a certificate. No own cryptography. |
| REUSE-02 | SHOULD | met | `Codable` and Foundation dates throughout. Shell quoting is one own line (`PathPlacing.swift:7`). |
| REUSE-03 | SHOULD | met | No own database, broker or scheduler. Spotlight and FSEvents are reused. JSON files and log rotation follow the spec. |
| REUSE-04 | MUST | met | MCP uses the official SDK. The socket messages are an own envelope, fixed by ARCHITECTURE 5.5. |
| REUSE-05 | SHOULD | not applicable | No reuse catalogue. |
| REUSE-06 | SHOULD | not met | No pattern is named in `REUSE.md` or `docs/`. The journal (write-ahead log), session states (state machine) and gate would each have one. |
| REUSE-07 | MUST | partly | `REUSE.md` exists. It omits the own folder comparison (`Inventory`), the private disclaim call and why SwiftTerm's `LocalProcess` was not used. It says `openpty`; the code calls `posix_openpt` (`TerminalProcess.swift:19`). |
| REUSE-09 | SHOULD | partly | SwiftTerm is copied into `Vendor/`. It is unchanged apart from the shader, the reason is recorded and `check-vendor.sh` compares it. `stack.sh` does not run that check. |

### NFR

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NFR-05 | SHOULD | partly | Good limits on socket, files and connections (64). No limit on the undo stack (`OperationQueue.swift:29`), the number of changes (after listing up to 400,000 items, `Recorder.swift:292`) or the queue of terminal writes. |
| NFR-06 | MUST | partly | Recovery time and point are only in the specs (WRF-R48). The build says to copy the folder. There are no restore steps and no restore was run. |
| NFR-13 | MUST | partly | The `QUALITY.md` table is broad. First preview (500 ms), the 1 hour memory run with 5,000 folders and outside change within 2 s are neither measured nor listed as not measured. |

### PRIN

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| PRIN-01 | MUST | partly | `settings.json` and the data grammar are read twice (`DataFiles.swift` for the tool, `UserData.swift` and `Preferences.swift` for the app). |
| PRIN-02 | MUST | met | Commands, settings and tools I sampled trace to the specs. Extra identifiers are listed in `DEVIATIONS.md`. |
| PRIN-03 | SHOULD | met | The main protocols have a real and a test backend. |
| PRIN-05 | MUST | met | Limits the user may change are settings with ranges (`Preferences.swift`). The others are fixed by the specs. |
| PRIN-06 | MUST | met | Every setting has a default. A broken file gives the defaults. |

### NAT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NAT-01 | MUST | met | Standard menu bar, alerts and settings window. Reading code can only partly show this. |
| NAT-02 | SHOULD | met | Names are clear in the files read. |
| NAT-04 | MUST | not met | `Werf/Model/Recorder.swift` and `LinkDesk.swift` hold rules (finding 3). |
| NAT-10 | MUST | met | Deviation accepted in ADR-001. Hardened runtime is on and `codesign` shows no entitlements. Reasons are in `SECURITY-SCAN.md`. |
| NAT-11 | MUST | met | One `Logger` call logs codes and counts only (`AppModel.swift:593`). No secrets are held. |
| NAT-12 | SHOULD | partly | Targets are stated and measured (0.20% CPU). Polling as in finding 5, with no stated interval. The 0.1 s ghost timer has no tolerance (`ListView.swift:250`). |
| NAT-14 | SHOULD | partly | Direct packages are complete. The 8 packages brought by the SDK have no last release and no reason each. |
| NAT-16 | MUST | not met | `changes.jsonl`, `sessions.json` and `access.json` have no version. `changes.jsonl` drops what it cannot read. `docs/FILES.md` has no grammar or examples for most files. |
| NAT-18 | MUST | partly | Tool input, plan titles and names are checked and made visible. Terminal links are limited to http and https. The paste gap remains (finding 2). |
| NAT-19 | MUST | not met | Literal spacing and sizes in views, for example `SettingsView.swift:45`, `LowerView.swift:249`, `PaneView.swift:63`. About 39 lines have literal padding, spacing or radius. |
| NAT-20 | MUST | partly | 42 pictures with a fixed clock. Approval is open and there is only dark. Neither `stack.sh` nor `smoke.sh` runs `pictures.py`, so a difference does not fail the build. |

### Seen outside the reviewed list

- **NAT-03:** saving user data runs on the main actor, with `fsync` and `NSFileCoordinator` (`UserDataFolder.swift:34,75`). Another program can block the window.
- **NAT-09:** several waits use `ContinuousClock`, not the core clock, for example the 90 s plan wait (`LinkDesk.swift:92`).
- **NAT-06, data folder:** this part is good. Writes are atomic and coordinated, entries merge by id and conflict copies are kept.

## 3. Disagreements with the build's own documents

The documents give no verdict per rule, so this compares their claims with the code.

| Claim | What I found |
|---|---|
| `QUALITY.md`: "All times come from one clock. Tests set it." | Not true for several waits and rest periods (NAT-09 above). |
| `QUALITY.md`, "Not measured" | The list leaves out preview time, the 1 hour memory run and the outside change time. |
| `QUALITY.md`: idle CPU met | The number is plausible and meets the target. It does not show the constant wake-ups. |
| `REUSE.md` is the record per capability | Incomplete, and wrong on `openpty`. |
| `TRACEABILITY.md`: NAT-16 covered by the journal repair | Only the journal and data files behave this way. The newer state files do not. |
| `DEVIATIONS.md` | Silent on the polling against ARCHITECTURE 6.3, the literal UI values and the unversioned state files. |
| `docs/ARCHITECTURE.md`: views and the app "hold no rules"; "WerfLink holds no rules" | True for views and WerfLink. Not true for the app's model layer. |

I agree with the documents that there are no entitlements, no network code and an unchanged SwiftTerm (I compared the folders).

## 4. Findings for the next run

**Fix in the code, in this order**

1. Never clean `versions/` when the list was not read completely. Keep unknown lines, add a version and report a failed write.
2. Remove `ESC` and other control characters from pasted text before marking it.
3. Log guarded setting changes and widened files.
4. Move the decisions of `Recorder` into `WerfCore` and test them there.
5. Drop the permanent timer. Use the folder watcher and process exit events. Wake the terminal reader through a pipe instead of a 200 ms poll.

**Change in briefs, decisions and rules**

- **NAT-16:** say that it covers every file in the state folder, not only user data.
- **New safety rule:** any step that deletes "what the list does not name" needs a test with an unreadable and a newer list.
- **New terminal criterion:** pasted or placed text can never end the paste mark. Give it a scenario.
- **NAT-12:** name the allowed intervals, or say "no repeating timer when idle". Make it a check by a wake-up count.
- **NAT-04:** require that rules about changes, permissions and tools are in the core, with coverage counted there.
- **NAT-19 and NAT-20:** make both automatic checks in `stack.sh` or `smoke.sh`.
- **NFR-13:** have the writer produce one row per NFR of ARCHITECTURE 7, with "not measured" and why.
- **REUSE-06 and REUSE-07:** ask for a pattern column in `REUSE.md`.
- **DDD-03:** say that the build ships the glossary, and what replaces the CDM class in a project without a CDM.
- **OWT-A04:** let the owner decide whether FileVault is enough for `versions/`, and record it.
