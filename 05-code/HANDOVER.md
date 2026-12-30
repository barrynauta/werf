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

## Run 3, build phase 2: the boat, the terminal and Claude (approved 25 Dec 2026)

| Item | State |
|---|---|
| Steps | 4 approved on 25 Dec 2026; 1 and 2 changed by D25 and D26; 3 approved together with this price |
| Scope | US-15 to US-22: 153 criteria, of which 146 are tested by the suite. By a person: US-16 AC17 and AC25, US-22 AC2, AC4, AC5, AC8 and AC12, and once with a real key the "Allow" of a session and the Enter on a plan (5.9) |
| Also | the whole suite of phase 1 runs again, and the new icon goes in |
| Expected cost | 70 to 100 USD, with the review of the specs before the build and one repair round. The owner approved it on 25 Dec 2026 ("Yes, no stop needed"), so there is no stop at a fixed amount |
| Basis | the app part of phase 1: runs 2, 2b and 2c cost 71 USD for 144 new criteria, 0.49 per criterion. 146 times 0.49 is 72; the rest is for three programs that work together (Werf, WerfLink, Claude Code) and a larger code base to read |
| Expected time | 7 to 10 hours on the owner's Mac: run 2 took about 6.5 hours of work by agents and tests, its repair about 3 |
| Largest risks | the seven tests of 9.2 without a result; an update of Claude Code that changes its session files or hooks. The other risks were tried in phase 0 and passed |
| Needed from the owner | signing in Terminal at the Mac, and the checks above |

## Runs 3 and 3b, result (26 Dec 2026)

Run 3 is good enough: 400 of 401 criteria, no failed scenario, the same in a second round, for about 75 USD. Run 3b repairs two faults that the design review found (P1 and P2, D29). Run 3b was the build to use until run 3c. The 15 criteria for a person and the 42 reference pictures wait for the owner. See the [run journal](../factory/components/werf/RUN-JOURNAL.md).

## Run 3c, result (26 Dec 2026)

Good enough, with the same numbers as run 3b. Programs in a tab now get the name of their folder; before, start hooks could hang in a folder that macOS protects. Run 3c is the build to use: `factory/components/werf/runs/run3c/build`.

## Run 4, build phase 3: preview, views, tags, workspaces, themes (approved 26 Dec 2026)

| Item | State |
|---|---|
| Steps | 1 to 3 changed by D30; the owner answered S12 to S16 and A17. Screens approved on the sketches, 26 Dec 2026 |
| Scope | US-24 to US-34: 155 criteria, of which 152 are tested by the suite. By a person: US-33 AC1, AC2 and AC7, and once for real US-27 AC9 and AC10 and US-34 AC7 |
| Base | run 3c |
| Also | the whole suite of phases 1 and 2 runs again; P4 to P7 of the design review of run 3 |
| Expected cost | 70 to 100 USD in API prices. The owner runs it on his Claude subscription and set no stop: "please go ahead, no need for input" |
| Basis | phase 2 cost about 75 USD for 146 new criteria, 0.51 per criterion; 152 times 0.51 is 78. The rest is for one repair round |
| Expected time | 10 to 14 hours on the owner's Mac |
| Largest risks | icons and columns change the heart of the panes; themes touch every view, so many reference pictures change |
| Needed from the owner | given: price, screens, and the exception for the four reviewed files for run 4, same paths and content. Still: the Mac on and awake |

Start: `werf-p3.sh extend werf run3c run4`, then `werf-p3.sh run werf run4 --from write`.

## Runs 4 and 4b, result (26 Dec 2026)

Run 4 is good enough: 552 of 553 criteria, no failed scenario, about 135 USD in API prices. Run 4b adds the owner's two changes to the builder's choices (D31). One freeze in the first test round has no known cause and did not come back. Run 4b is the build to use: `factory/components/werf/runs/run4b/build`. See the [run journal](../factory/components/werf/RUN-JOURNAL.md).

## Run 5, build phase 4: compare, zip, git, lenses, marks and the duck (approved 27 Dec 2026)

| Item | State |
|---|---|
| Steps | 1 to 4 changed by D32; the owner answered S17 to S22 and approved the sketches |
| Scope | US-35 to US-43: 161 criteria, of which 157 are tested by the suite. By a person: US-43 AC1, AC2, AC7 and AC10 |
| Base | run 4b |
| Also | the whole suite of phases 1 to 3 runs again |
| Expected cost | about 135 USD in API prices, as run 4. The owner runs it on his Claude subscription and set no stop |
| Expected time | 12 to 16 hours on the owner's Mac |
| Largest risks | "Make the Same" and unpacking can lose files; git must never run a program that a repository names |
| Needed from the owner | given: stories, screens, start, and the exception for the four reviewed files for run 5, same paths and content. Still: the Mac on and awake |

Start: `werf-p4.sh extend werf run4b run5`, then `werf-p4.sh run werf run5 --from write`.

## Runs 5 and 5b, result (29 Dec 2026)

Run 5 is good enough: 705 of 710 criteria, one failed scenario that is a mistake in the test, about 130 USD in API prices. Run 5b repairs one security fault: git could start a program from a crafted repository. Run 5b is the build to use: `factory/components/werf/runs/run5b/build`. See the [run journal](../factory/components/werf/RUN-JOURNAL.md).

## Run 5c, result (29 Dec 2026)

Run 5c is the security repair of run 5b by hand (US-44, US-45, S23). It is the build to use and the base of run 6: `factory/components/werf/runs/run5c/build`.

## Run 6, build phase 6: the plugin system (approved 29 Dec 2026)

| Item | State |
|---|---|
| Steps | 1 to 4 approved for phase 6 with D33; the owner answered S26 to S35. Q40 to Q49 and A18 to A21 are followed as proposed, as the stories say |
| Scope | US-46 to US-53: 122 criteria, of which 117 are tested by the suite. By a person: US-51 AC1, AC2, AC8 and AC9, and US-53 AC7 (the real qmd). Also by a person, before the first real use, and not a criterion: the check of the contained level (S32) |
| Base | run 5c |
| Build | the plugin host, built once and knowing no plugin: PluginBook in WerfCore, PluginHost in WerfSystem, the app parts, the `plugin` commands of werfcore-test, the additions of the test build (5.9). Then the four first plugins, each in its own folder `plugins/<id>/` with its own build and tests against the protocol and the test host, installed into the plugins folder, never in the app bundle (D33) |
| Also | the whole suite of phases 1 to 4 and of the security repair runs again |
| Expected cost | about 100 USD in API prices (85 to 120). The owner runs it on his Claude subscription |
| Expected time | 12 to 18 hours on the owner's Mac |
| Largest risks | a sandbox profile that is looser than the trial's, or a rule of 6.14 without a test that fails without it; a plugin process that stays behind (fork, process group); a plugin that slows the panes; new configuration files for agents in the run folder (the guard) |
| Needed from the owner | given: steps 1 to 4, the start. Still: the exception of the guard for run 6 (same four paths and content as run 5c), and the Mac on and awake |

Start: `werf-p6.sh extend werf run5c run6`, then `werf-p6.sh run werf run6 --from write`.
