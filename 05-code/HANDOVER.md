# Handover to the factory, steps 5 and 6

Prepared 23 Dec 2026. Factory project: `factory/` (engine `~/src/spec-factory`, SAT `pna`). Component: `factory/components/werf`.

| Item | State |
|---|---|
| Steps 1 to 4 | approved 23 Dec 2026, again after D21 and the test program contract (architecture 5.8) |
| Copied files | 61, sha256 in `specs/SOURCES.json` |
| Stories and criteria | 14 stories, 259 criteria (183 main, 76 corner) |
| Core review (12b, 20b) | 12 findings: 5 blocker, 7 major; all settled |
| Decisions (30) | 15, no open question; gate passed |
| AI risk | confirmed by the owner on 23 Dec 2026 |
| Build profile | `build.yaml`: run 1 is the core, 111 criteria of 8 stories |
| Dry run | plan complete, nothing missing |

Run 1 approved by the owner on 23 Dec 2026 ("yes", 111 criteria, 50 to 70 USD). Start: `./factory run werf run1` from `factory/`. The report on the core comes before anything of the app is built.

## Run 2, the app (proposed 23 Dec 2026)

| Item | State |
|---|---|
| Run 1 | good enough, 104 of 111 criteria; merged |
| Changed since | D22, architecture 5.9 (test build of the app), four criteria |
| Build profile | `build.yaml`: 255 of 263 criteria in scope, 8 checked by a person |
| Gate and dry run | passed, nothing missing |
| Approval | the owner, 23 Dec 2026 ("yes"): the changed steps 1 to 4 and the start |

Start after the yes, from `factory/`: `./factory extend werf run1 run2`, then `./factory run werf run2 --from write`.

## Runs 2 and 2b, result (24 Dec 2026)

Both good enough. Run 2b is the build to use: 254 of 255 criteria, no failed scenario. See the [run journal](../factory/components/werf/RUN-JOURNAL.md).

## Run 2c, result (25 Dec 2026)

Good enough: 254 of 255 criteria, no failed scenario, the same in a second round. It repairs O6 (undo lost on a full start disk) and O7 (quit while the Trash is being emptied). Run 2c is now the build to use.
