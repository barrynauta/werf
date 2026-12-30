# Design review

Scope: run 1 is the core only: `WerfCore`, `WerfSystem` and the `werfcore-test` CLI. There is no app, widget or window. I did not read `tests/` or `report/`. No reuse catalogue file exists in `input/`. I judged the rules from the code first and read `REUSE.md`, `QUALITY.md` and `DEVIATIONS.md` afterwards. I did not run anything. Findings come from reading the code and docs only.

## 1. In short

I reviewed 34 rules, 24 MUST and 10 SHOULD. They split into 8 `NAT`, 9 `REUSE`, 7 `OWT`, 2 `DDD`, 3 `NFR` and 5 `PRIN` (the 34th is `NAT-02`, a SHOULD, counted with `NAT`).

| Level | met | partly | not met | n/a |
|---|---|---|---|---|
| MUST | 11 | 5 | 3 | 5 |
| SHOULD | 5 | 3 | 1 | 1 |

By prefix:

- **DDD:** 1 not met, 1 n/a.
- **OWT:** 3 met, 1 partly, 3 n/a.
- **REUSE:** 7 met, 1 partly, 1 not met.
- **NFR:** 1 met, 1 partly, 1 not met.
- **PRIN:** 3 met, 2 partly.
- **NAT:** NAT-04, NAT-11 and NAT-14 are met, NAT-02, NAT-12, NAT-16 and NAT-18 are partly met, and NAT-10 is not met. The other NAT rules are n/a (see section 2).

Five most important findings:

1. **No glossary (DDD-03).** `input/decisions/glossary.md` exists, but the build ships none, and nothing maps terms to CDM classes.
2. **No backup or restore statement (NFR-06).** `QUALITY.md` names no availability target, RTO or RPO, and no backup or restore. It defers the restore test to "a person".
3. **Unbounded in-memory state (NFR-05).** `OperationQueue.undoStack` (`OperationQueue.swift:27,112`) only grows. Journal and moves files are read whole with `Data(contentsOf:)` (`StateFolder.swift:25`). Only the CLI input and the data folder have a size limit.
4. **No reuse catalogue (REUSE-05).** The build has no catalogue to compare with. `REUSE.md` does not say that none was found.
5. **Sandbox rule not met (NAT-10).** There is no app, so no entitlements or bookmarks exist. ADR-001 makes this a decision, but the rule is not met or waived in the build's own documents.

## 2. Verdicts

### DDD

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| DDD-03 | MUST | not met | `docs/` holds no glossary. `input/decisions/glossary.md` is an input only. |
| DDD-14 | MUST | not applicable | No API, and no other context's terms appear. The CLI JSON uses Werf's own terms. |

### OWT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| OWT-A02 | MUST | not applicable | No network, no debug endpoints. Errors give a code, not a stack (`World.swift:125-130`). |
| OWT-A04 | MUST | not applicable | No network, no secrets, no crypto code. |
| OWT-A08 | MUST | partly | Plans from outside are checked again in `Planner.accept` (`Planner.swift:348`). JSON is decoded as data only. No signatures, but none are needed in run 1. |
| OWT-A09 | MUST | partly | The `Logger` has `privacy: .public` and logs error codes only (`World.swift:120-130`). Only refusals are logged, so there is no audit of other events. |
| OWT-A10 | MUST | met | Journal before and after each item, `Recovery`, unique-name renames, and an error leaves no half-done change. |

### REUSE

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| REUSE-01 | MUST | met | No own crypto or auth. The only hashing-like code is the fingerprint of file id, size and date. |
| REUSE-02 | SHOULD | met | `JSONEncoder`, `JSONDecoder` and `Date.ISO8601FormatStyle` are used (`Storage.swift:78-85`, `World.swift:51`). Journal lines are split on `\n`, which is the JSONL format. |
| REUSE-03 | SHOULD | partly | `OperationQueue` is a queue and scheduler built in the component. It holds file-change rules (lanes, overlaps, blockers), so this is acceptable. A journal store was built as a file store, which is justified. |
| REUSE-04 | MUST | partly | The CLI uses its own JSON line protocol and its own `refused` envelope, not RFC 9457 (`DEVIATIONS.md` 1). It is an own envelope, but a CLI is not HTTP. |
| REUSE-05 | SHOULD | not met | No catalogue exists. `REUSE.md` neither compares with one nor says that it is absent. |
| REUSE-06 | SHOULD | partly | The design uses real patterns (ports and adapters via `FileSystem`, `StateStore` and `WerfClock`; write-ahead log; a `Rehearsal` dry run; a command queue). `docs/ARCHITECTURE.md` names almost none of them. |
| REUSE-07 | MUST | met | `REUSE.md` exists, with a package table and a per-capability table. It is mostly accurate and honest. It lacks the NSFileCoordinator timeout and the `DispatchQueue.asyncAfter` use. |
| REUSE-09 | SHOULD | met | No vendored code, patches or forks. The one package is pinned exactly. |

### NFR

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NFR-05 | SHOULD | partly | `undoStack` and the queue `entries` have no cap (`OperationQueue.swift:26-27`). Journals and moves are read whole (`StateFolder.swift:25`). Moves are pruned by age. CLI input is capped at 64 MB, and `DataFolder` at 16 MB. |
| NFR-06 | MUST | not met | No availability target, RTO, RPO or backup procedure. The state folder is excluded from backup. The restore test is "for a person". |
| NFR-13 | MUST | met | `QUALITY.md` has a table of target, asked, measured and met, plus "not applicable" reasons. The mutation score is a sample of 107 faults and is stated as one. |

### PRIN

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| PRIN-01 | MUST | partly | `Rehearsal` mirrors the whole disk and journal in memory only to validate a test option (`MemoryFileSystem.swift:501`; `DEVIATIONS.md` item 17). This is heavy for a test aid, and a decision does ask for the stop point. |
| PRIN-02 | MUST | partly | Extra behaviours (`moves put-back` by run id, `trash-question.json`, `data check`) are listed in `DEVIATIONS.md`. `DataFiles.Kind` lists 9 file kinds although only `settings` is read. |
| PRIN-03 | SHOULD | met | The three protocols each have a real and an in-memory implementation, which a decision asks for (contract suite). |
| PRIN-05 | MUST | met | Settings `ghostItems` and `movesDays` have ranges and defaults in `Settings`. |
| PRIN-06 | MUST | met | A broken or missing file gives defaults (`DataFiles.settings`). |

### NAT

| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NAT-01 | MUST | not applicable | No screen. |
| NAT-02 | SHOULD | partly | Mostly fluent names (`Planner.accept`, `plan`, `putBack`). Some are terse (`orRefuse`, `moveToEnd`). I did not check them all. |
| NAT-04 | MUST | met | All rules are in `WerfCore`. `werfcore-test` only parses arguments and prints (`Main.swift`). The app does not exist yet. |
| NAT-10 | MUST | not met | No entitlements and no bookmarks. ADR-001 states the app runs outside the sandbox. `REUSE.md` and `QUALITY.md` do not mention it. `sandbox-exec` is used only for a test. |
| NAT-11 | MUST | met | `Logger` with `privacy: .public` and only the error code (`World.swift:120-130`). There is no Keychain and no secrets. |
| NAT-12 | SHOULD | partly | The CLI polls with `Task.sleep` at 2 and 5 ms (`Session.swift:104,109`). This is a test session only. `asyncAfter` has no leeway (`RealFileSystem.swift:443`). No idle target is stated. |
| NAT-14 | SHOULD | met | `REUSE.md` lists the one package with version, release, licence and reason. |
| NAT-16 | MUST | partly | `FILES.md` gives tables and one example, and a version field. It is not written as a grammar. The reader keeps unknown fields only in journal lines. Newer files are read only (`FileState.newer`). Conflict copies are detected. Previous-version reading is trivially met, as there is only version 1. |
| NAT-18 | MUST | met | The CLI refuses oversized input and re-validates plans through `Planner.accept` (path checks, link checks, root checks). No input goes to a shell or an agent. |
| NAT-19 | MUST | not applicable | No UI. |
| NAT-20 | MUST | not applicable | No UI. |

Other NAT rules (NAT-03, 05, 06, 07, 09) are not on my list, because their check is not `review`. I did read the code for them. Time goes through `WerfClock` (`Storage.swift:42`), `NSFileCoordinator` is used, and the state store is lock-protected and atomic.

## 3. Disagreements with the build's own documents

- **`REUSE.md`.** It says "`WerfCore` and `WerfSystem` use no package". I agree. It is complete enough for REUSE-07, but silent on REUSE-05 and on patterns (REUSE-06).
- **`QUALITY.md`: "not applicable in run 1".** It lists memory and CPU when idle as not applicable. The CLI does poll (2 to 5 ms sleeps), so NAT-12 is not simply n/a for session mode. This is minor, because it applies to the test session.
- **`QUALITY.md`: security row.** It claims paths cannot leave the root and that state files are 0700 and 0600. I confirmed the permissions in `StateFolder.swift`. I did not trace the path checks in full, so I rate this as plausible rather than verified.
- **NFR-05.** The build does not claim it. I found unbounded in-memory state that `QUALITY.md` does not mention.
- **NFR-06 and DDD-03.** The build has no statement on either. I rate both as not met rather than n/a.
- **NAT-10.** I rate it not met because ADR-001 puts the app outside the sandbox, yet the rule has no recorded waiver in the build.
- **`DEVIATIONS.md`.** It does not list `DataFiles.Kind` having nine kinds when one is read. That is a small PRIN-02 gap.

## 4. Findings for the next run

- **Reuse catalogue.** Provide one, or state that none exists, so REUSE-05 can be checked. Ask `REUSE.md` to record "catalogue checked: none".
- **Patterns.** Ask for a short "patterns used" table in `docs/ARCHITECTURE.md` (ports and adapters, write-ahead log, dry run, queue lanes).
- **Glossary and CDM.** Say where the glossary lives and who maps terms to classes. The brief gave the glossary as input only.
- **Rules that do not fit run 1.** NAT-10, NFR-06 and DDD-03 have no clear way to be met without an app or a network service. Add an explicit "waived for run N because of ADR-001" field to the rules or the build profile, so the reviewer does not guess.
- **Bounds.** State a maximum for queue length, undo history and journal size. Read journals line by line, not whole.
- **Idle cost.** Ask for polling to be replaced by continuations, or for a stated interval and a tolerance on timers.
- **Data format.** Require a real grammar (for example JSON Schema) for each file, and a test that unknown fields survive a round trip.
- **Mutation score.** Ask for the sample size to be fixed by the brief, so "81 %" is not a margin of luck.
