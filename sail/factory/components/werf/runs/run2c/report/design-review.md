# Design review

I read the code in `work/` before `DEVIATIONS.md`, `REUSE.md` and `QUALITY.md`. I did not build or run anything. There is no `reuse-catalogue.yaml` in the input, so REUSE-05 is judged against the decisions and ADRs only. "Cannot see" means I could not judge it from the code in the time I had.

## 1. In short

I reviewed 34 rules: 25 MUST and 9 SHOULD. I did not tally every row by level.

| Prefix | Rules | Met | Partly | Not met | N/A |
|---|---|---|---|---|---|
| REUSE | 9 | 7 | 1 | 0 | 1 |
| NAT | 12 | 4 | 6 | 2 | 0 |
| NFR | 3 | 0 | 2 | 0 | 1 |
| OWT | 7 | 2 | 4 | 0 | 1 |
| PRIN | 5 | 4 | 1 | 0 | 0 |
| DDD | 2 | 0 | 1 | 0 | 1 |

NFR-06 and NFR-13 are MUST rules; both are partly met or open (see the NFR table). NAT-10 and NAT-11 are MUST rules that I judge not met or only partly met.

The five most important findings:
1. **NAT-11:** The macOS app has no unified logging at all. The only `Logger` is in the CLI test program (`werfcore-test/World.swift:120`). `REUSE.md` says "Log: `os.Logger`", which is true only for the CLI. The app has no security or audit log (OWT-A09).
2. **NAT-20:** I found no approved reference screenshots, and no screenshot comparison, in `work/`. There is only a Python smoke driver in `Tests/app`.
3. **NAT-10:** The app is not sandboxed and uses no security-scoped bookmarks. ADR-001 and D1 allow this, but the rule text says otherwise. Hardened runtime is on, with no entitlements (`stack.sh:39`, `SECURITY-SCAN.md:24`).
4. **NAT-12:** `ListView.swift:243` runs a 100 ms repeating `Timer` with no tolerance during the ghost animation. It stops when no ghost rows are shown or Reduce Motion is on, so the idle cost is bounded. The tolerance is missing.
5. **NAT-04:** The app's `Model/` code (about 5,000 lines) holds some rule-like logic. For example, `Changes.swift:135-202` decides on clash and volume checks, and `Lanes.swift:52` reads symlinks directly. Most rules do sit in `WerfCore`, so I rate this partly met.

## 2. Verdicts

### REUSE
| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| REUSE-01 | MUST | met | No own crypto, auth or tokens. `Package.swift` has no security code, and the app uses no network. |
| REUSE-02 | SHOULD | met | `Codable` and `JSONEncoder` are used. `MacPlaces.swift:138` reads the Finder plist with a size cap. The `"\(...)"` strings in `Runner.swift:460` are file names, not a format. |
| REUSE-03 | SHOULD | met | The core holds a journal and file merge as Werf-specific work. Spotlight, FSEvents and `flock` are used as they are (`StateFolder.swift:137`). |
| REUSE-04 | MUST | n/a | There is no API. The CLI uses JSON lines, the app uses no network. |
| REUSE-05 | SHOULD | n/a | There is no catalogue. ADR-002's packages are all for phases 2 to 5. |
| REUSE-06 | SHOULD | partly | `ARCHITECTURE.md` names no patterns, though the journal and recovery (write-ahead log) and the file system seam (`MemoryFileSystem`) are patterns. `REUSE.md` has no pattern column. |
| REUSE-07 | MUST | partly | `REUSE.md` lists capabilities, but "Log: os.Logger" is wrong for the app (see NAT-11). |
| REUSE-09 | SHOULD | met | `Package.resolved` has one package. There are no vendored or patched sources. |
| NAT-14 | SHOULD | met | See the NAT table. |

### NAT
| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NAT-01 | MUST | cannot see | Needs a visual check. The code uses AppKit and SwiftUI, with VoiceOver identifiers. I rate it partly met. |
| NAT-02 | SHOULD | partly | `Sources/Werf/Model/*.swift` names (`MovesModel`, `use`, `choose`) read well. I only sampled. |
| NAT-04 | MUST | partly | The app's `Model/` has about 5,000 lines with some domain checks (`Changes.swift:135-202`, `Lanes.swift:52`). Most rules sit in `WerfCore`. |
| NAT-10 | MUST | partly | Hardened runtime on and no entitlements (`SECURITY-SCAN.md:24`). No sandbox and no security-scoped bookmarks. This follows D1 and ADR-001, so it is a rule waiver, not a defect. |
| NAT-11 | MUST | not met | The app has no `Logger`. The CLI logs only a code with `privacy: .public` (`World.swift:120-125`), which is acceptable. There is no Keychain, but also no secrets. |
| NAT-12 | SHOULD | partly | A 100 ms `Timer` with no tolerance (`ListView.swift:243`). FSEvents is used, not polling. Idle targets are stated and measured (0.20 % CPU, 148 MB). |
| NAT-14 | SHOULD | met | `REUSE.md` lists the one package with reason, licence and last release. |
| NAT-16 | MUST | met | `docs/FILES.md` gives each format with a version (lines 11, 25, 42). Unknown fields are kept (line 53). Broken files are kept as `.broken-<time>`. Newer files are never changed. |
| NAT-18 | MUST | met | `MacPlaces.swift:138` reads Finder's plist with a 16 MB cap and `ItemPath` validation. `Spotlight.swift:11` runs `mdutil` with fixed arguments. Foreign file names are not sent to a shell. |
| NAT-19 | MUST | partly | `Theme.swift` holds the tokens. A few literals remain: `.padding(20)` in `SettingsView.swift:44,273`. |
| NAT-20 | MUST | not met | No reference images and no comparison run found in `work/`. |

### NFR
| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| NFR-05 | SHOULD | partly | The moves list is cut at 30 days (`Storage.swift:233`). Plist reads have a cap. Directory reads, queue size and Spotlight results show no cap. `UserDataFolder.swift:131` joins every journal file without a limit. |
| NFR-06 | MUST | partly | No stated RTO or RPO. Restore is left to a person (E4). |
| NFR-13 | MUST | partly | The `QUALITY.md` tables give targets and measurements. Idle, mutation and the one bar are not re-measured in 2b. Real sleep is not tested. |

Writes are atomic and coordinated: temp file, flush and rename, `flock`, `NSFileCoordinator`, and `.conflict-` copies (`UserData.swift:248-262`). Time logic goes through `clock.now`; the only direct `Date.now` is the animation in `ListView.swift`, which is acceptable.

### OWT
| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| OWT-A02 | MUST | n/a | There is no network surface. |
| OWT-A04 | MUST | met | No network and no secrets. State files are 0700 and 0600. |
| OWT-A08 | MUST | partly | No code is deserialised. Bundle `texts.json` is read without a signature check (`main.swift:11`), which is normal for an app bundle. |
| OWT-A09 | MUST | partly | The CLI logs refusal codes. The app logs nothing, so there is no way to raise an alert. |
| OWT-A10 | MUST | met | The journal gives defined outcomes. Run 2c repairs full-disk cases. |

The other OWT rules in scope are met or partly met on the same basis.

### PRIN
| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| PRIN-01 | MUST | partly | `WerfTest` links to the same sources, `werf-stage` and `werf-drive` are extra targets, and there is a hand-built mutation script. They are justified by the decisions. |
| PRIN-02 | MUST | met | `TRACEABILITY.md` has 321 lines. |
| PRIN-03 | SHOULD | met | Seams (file system, clock) have a second real use in tests. |
| PRIN-05 | MUST | met | `Preferences.swift` carries settings with defaults. |
| PRIN-06 | MUST | met | The app starts with no configuration. |

### DDD
| Rule | Level | Verdict | Evidence |
|---|---|---|---|
| DDD-03 | MUST | partly | A glossary exists only in `input/decisions/glossary.md`. The build's `docs/` has none. |
| DDD-14 | MUST | n/a | Werf has no other bounded context. |

## 3. Disagreements with the build's own documents

- **`REUSE.md` "Log: os.Logger, codes only"** is true only for the CLI. The app has no logging, so NAT-11 is not met.
- **`QUALITY.md` idle row** says 1 % CPU is met by 0.20 %. It is measured only on the test build with the screen locked, so the real idle cost with a ghost animation is unknown.
- **"Mutation 82 %"** is a sample of 114 of 927 faults. The document says so itself. It is honest, but the margin is thin.
- **`DEVIATIONS.md`** is detailed and consistent with what I saw. I found no rule it calls met that I judge not met, other than NAT-11 and NAT-20, which it does not list.

## 4. Findings for the next run

1. Make the briefs say that "log" means the app, not only the CLI. Add a check that finds `Logger` in app targets.
2. Make NAT-20 a build check: a folder of reference images and a compare step, not a review.
3. When a decision waives a rule (D1 on NAT-10), put the waiver in the rule data, so the reviewer gets "waived by D1" and not "not met".
4. Give REUSE.md a pattern column and a rule on naming patterns.
5. Ask for a timer tolerance in the NAT-12 brief, and for caps on directory, journal and Spotlight reads.
6. Put the glossary (DDD-03) in the build's docs, not only in the input.
