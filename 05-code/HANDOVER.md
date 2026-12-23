# Handover to the factory, steps 5 and 6

Prepared 23 Dec 2026. Factory project: `factory/` (engine `~/src/spec-factory`, SAT `pna`). Component: `factory/components/werf`.

| Item | State |
|---|---|
| Steps 1 to 4 | approved 23 Dec 2026, then changed by D21 and the test program contract (architecture 5.8); a new approval is needed |
| Copied files | 61, sha256 in `specs/SOURCES.json` |
| Stories and criteria | 14 stories, 259 criteria (183 main, 76 corner) |
| Core review (12b, 20b) | 12 findings: 5 blocker, 7 major; all settled |
| Decisions (30) | 15, no open question; gate passed |
| AI risk | confirmed by the owner on 23 Dec 2026 |
| Build profile | `build.yaml`: run 1 is the core, 111 criteria of 8 stories |
| Dry run | plan complete, nothing missing |

Next: the owner approves the changed steps and the start of run 1. Then `./factory run werf run1` from `factory/`. The report on the core comes before anything of the app is built.
