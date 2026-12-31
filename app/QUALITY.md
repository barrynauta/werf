# Quality targets

Each run has its own table. The newest comes first.

## Measured in run 6 (29 December 2026)

Mac17,6, Apple M5 Max, macOS 27.2.1, release build in the stage, nothing else running.

| Target | Asked | Measured | Met |
|---|---|---|---|
| CPU and memory, five plugins on, one of them used once, two folders of 1,000 items, 60 seconds, 1 run (US-51/AC2) | 1 %, 300 MB | 0 %, 127 MB; no process, 0 timers, 0 watches | yes |
| The same with all five off (US-51/AC1) | 1 %, 300 MB | 0 %, 134 MB | yes |
| A call of an action of a plugin that already runs, 20 runs | none | median 0 ms, 95 % 1 ms, without the drawing | |
| The first call, with the start of its process in the sandbox, 1 run | none | 197 ms | |
| A click shows its selection while a plugin does not answer, 10,000 items (US-51/AC5) | 200 ms | below 200 ms in all 5 tries, checked by a scenario | yes |
| Line coverage of `WerfCore` | 80 % | 96.1 % | yes |
| Safety rules of runs 3 to 6 taken out | each noticed | 102 of 102, 32 of them new | yes |
| Mutation score of `WerfCore` | 80 % | 83 %, 122 of 147 small faults picked by chance (seed 31) | yes |
| Known HIGH or CRITICAL findings | 0 or a reason | 0 | yes |
| Reference pictures (NAT-20) | the same as the approved set | 82, of which 8 are new; approval by the owner is open | open |

At first 28 of the 32 new rules were noticed. The other four were about folders of Werf and Claude Code as the folder in view, the top of another disk as a place to write in, and a second check behind a first one. The rules were right. Three got tests. The fourth, that a new file stands right in the fresh folder, can never be reached, because its name may hold no `/`. It is not in the list.

US-51/AC1 and AC2 ask for 5 minutes, and those are for a person. The times of runs 1 to 5 were not measured again.

## Measured in run 5 (27 December 2026)

Mac17,6, Apple M5 Max, macOS 27.2.1, release build in the stage, nothing else running. 95 % is the 19th of 20 runs, unless the row says another number.

New in this run:

| Target | Asked | Median | 95 % | Met |
|---|---|---|---|---|
| Marks of two folders of 10,000 items, half of the names the same (US-35/AC19) | 1,000 ms | 72 ms | 92 ms | yes |
| Longest gap while a pane scrolls with these marks, 10 runs | 200 ms | 20 ms | slowest 33 ms | yes |
| A zip of 20,000 items opens (US-37/AC15), after the fix round | 1,000 ms | 45 ms | 62 ms | yes |
| Longest gap while 1,000 files change in 10 seconds, 14 runs (US-41/AC13) | 100 ms | 18 ms | slowest 35 ms | yes |
| CPU and memory when idle for 60 seconds, two repositories of 1,000 items, column Git and marks on, 1 run (US-43/AC1) | 1 %, 300 MB | 0 %, 114 MB | | yes |

Measured again:

| Target | Asked | Median | 95 % | Met |
|---|---|---|---|---|
| Start, a folder of 1,000 items | 2,000 ms | 204 ms | 298 ms | yes |
| Open a folder of 1,000 items | 200 ms | 40 ms | 47 ms | yes |
| Open a folder of 10,000 items | 1,000 ms | 100 ms | 106 ms | yes |
| Open a folder of 20,000 items | 3,000 ms | 150 ms | 166 ms | yes |
| Select in 20,000 items | 200 ms | 12 ms | 23 ms | yes |
| Preview of a photo of 5 MB | 500 ms | 36 ms | 42 ms | yes |
| Preview of Markdown of 100 KB | 500 ms | 73 ms | 77 ms | yes |
| A step with the arrow key held, 1,000 photos, 201 steps | 200 ms | 10 ms | 15 ms | yes |
| Another view of 10,000 items | 500 ms | 19 ms | 26 ms | yes |
| Groups of 20,000 items | 1,000 ms | 103 ms | 111 ms | yes |
| Longest gap while scrolling 20,000 photos, 10 runs | 200 ms | 20 ms | slowest 20 ms | yes |
| Memory after that, 1 run | 500 MB | 147 MB | | yes |
| More memory after 2,000 photos, 1 run | 50 MB | 6 MB | | yes |
| CPU and memory when idle for 40 seconds, with a terminal and a preview, 1 run | 1 %, 300 MB | 0 %, 82 MB | | yes |

| Target | Asked | Measured | Met |
|---|---|---|---|
| Line coverage of `WerfCore` | 80 % | 96.5 % | yes |
| Safety rules of runs 3 to 5 taken out | each noticed | 70 of 70 | yes |
| Mutation score of `WerfCore` | 80 % | 80.8 %, 294 of 364 small faults, picked by chance in two samples: 82 % (seed 11), and 79.6 % after the fix round (seed 23) | yes, by a small margin |
| Contrast of the most faded row of the lens Age, all four themes (US-40/AC13) | 4.5 to 1 | at least 4.5, in a unit test | yes |
| Known HIGH or CRITICAL findings | 0 or a reason | 0 | yes |
| Reference pictures (NAT-20) | the same as the approved set | 74, the same in a second run; approval by the owner is open | open |

At first only 57 of the 65 rules were noticed. Seven of the eight others were about "Make the Same". Tests for them were added. The rules themselves were right.

The first sample of small faults gave 79 %, 85 of 107 (seed 5), just below the target. `SmallRulesTests` was added for what it showed. The 82 % is from a new sample with another seed, so that the tests written for the first one do not count twice. Two more tests came after it. Most faults that nobody notices are colours of a theme, which the reference pictures show, or second checks behind a first one. A sample of this size can be about 5 points off.

The 517 ms that stood here for a zip were wrong. The clock ran from the opening of the folder before it. From outside, with a wall clock, the step takes about 200 ms, with the double click in it.

US-43/AC1 asks for 5 minutes, and that is for a person. These are numbers of a fast Mac.

## Measured in run 4 (26 December 2026)

Mac17,6, Apple M5 Max, macOS 27.2, release build in the stage, nothing else running. 95 % is the 19th of 20 runs, unless the row says another number.

| Target | Asked | Median | 95 % | Met |
|---|---|---|---|---|
| Preview of a photo of 5 MB (US-24/AC14) | 500 ms | 32 ms | 36 ms | yes |
| Preview of Markdown of 100 KB (US-24/AC14) | 500 ms | 81 ms | 104 ms | yes |
| A step with the arrow key held, 1,000 photos, 201 steps (US-24/AC21) | 200 ms | 16 ms | 17 ms, slowest 97 | yes |
| The preview after the key is let go, 4 runs (US-24/AC21) | 500 ms | 37 ms | slowest 66 ms | yes |
| Another view of 10,000 items (US-29/AC17) | 500 ms | 14 ms | 20 ms | yes |
| Longest gap while scrolling 20,000 photos, 10 runs (US-29/AC19) | 200 ms | 19 ms | slowest 88 ms | yes |
| Memory after that, 1 run | 500 MB | 160 MB | | yes |
| Groups of 20,000 items by date (US-30/AC10) | 1,000 ms | 97 ms | 102 ms | yes |
| More memory after 2,000 photos went by, 1 run (US-33/AC8) | 50 MB | 6 MB | | yes |
| Start, a folder of 1,000 items | 2,000 ms | 198 ms | 229 ms, slowest 420 | yes |
| Open a folder of 1,000 items | 200 ms | 37 ms | 42 ms | yes |
| Open a folder of 10,000 items | 1,000 ms | 89 ms | 101 ms | yes |
| Open a folder of 20,000 items | 3,000 ms | 139 ms | 155 ms | yes |
| Select in 20,000 items | 200 ms | 10 ms | 23 ms | yes |
| CPU and memory when idle for 40 seconds, with a terminal and a preview, 1 run | 1 %, 300 MB | 0 %, 81 MB | | yes |

**Opening a folder takes two to three times as long as in run 3.** Werf now also reads tags, and the dates of making and adding. The targets are still far away. Idle use went down from 0.20 to 0 %, because nothing looks once a second any more.

| Target | Asked | Measured | Met |
|---|---|---|---|
| Line coverage of `WerfCore` | 80 % | 96.6 % | yes |
| Safety rules of runs 3 and 4 taken out | each noticed | 30 of 30 | yes |
| Mutation score of `WerfCore` | 80 % | 83 %, a sample of 207 of 1,582 possible faults | yes, by a small margin |
| Contrast of all text on the screen: Harbour, System, Night Shift, Drydock (US-32/AC5) | 4.5 to 1 | 6.4, 5.5, 7.6, 7.4 | yes |
| Known HIGH or CRITICAL findings | 0 or a reason | 0 | yes |
| Reference pictures (NAT-20) | the same as the approved set | 63, the same in repeated runs; approval by the owner is open | open |

The first mutation sample gave 78 %. Four tests were added for what it showed, such as a stop halfway a change of tags. The number in the table is of a new sample after that.

These are numbers of a fast Mac. US-33/AC1 asks for 5 minutes, and that is for a person.

## Measured in run 3 (25 December 2026)

Mac17,6, Apple M5 Max, 64 GB, macOS 27.2, release build in the stage. 95 % is the 19th of 20 runs. The virtual Mac (4 cores, macOS 27.3.1) ran WerfTest.app itself on a real screen, and is an indication only.

| Target | Asked | This Mac: median | 95 % | Virtual Mac: 95 % | Met |
|---|---|---|---|---|---|
| Added to a command of Claude, folder of 19,900 items (US-21/AC23) | 1,000 ms, never above 2,000 | 306 ms | 380 ms, slowest 388 | 263 ms, slowest 283 | yes |
| A change of state is shown, 10 sessions (WRF-R85) | 5,000 ms | 254 ms | 344 ms | 252 ms | yes |
| Move Here with 200 items on the boat (WRF-R46) | works | 438 ms | 476 ms, slowest 476 | | yes |
| Start, two folders of 1,000 items | 2,000 ms | 192 ms | 205 ms, slowest 488 | 286 ms | yes |
| Open a folder of 1,000 items | 200 ms | 18 ms | 21 ms | not measured | yes |
| Open a folder of 10,000 items | 1,000 ms | 25 ms | 37 ms | 59 ms | yes |
| Open a folder of 20,000 items | 3,000 ms | 51 ms | 57 ms | 87 ms | yes |
| Select in 20,000 items | 200 ms | 9 ms | 25 ms | 18 ms | yes |
| Open a folder of 100,000 items | works | 177 ms | 181 ms | 232 ms | yes |
| Select in 100,000 items | 200 ms | 30 ms | 31 ms | 73 ms | yes |
| One bar opens | 100 ms | 6 ms | 20 ms | not measured | yes |
| Filter 20,000 items | 200 ms | 30 ms | 35 ms | not measured | yes |
| Ghost files, 10 items | 300 ms | 17 ms | 124 ms | not measured | yes |
| Ghost files, 2,000 items | 2,000 ms | 71 ms | 349 ms | not measured | yes |
| CPU and memory when idle for 40 seconds, phase 1 | 1 %, 300 MB | 0.20 %, 142 MB | | | yes |
| The same with a terminal and a Claude tab | 1 %, 300 MB | 0.20 %, 140 MB | | 0.20 %, 109 MB | yes |

| Target | Asked | Measured | Met |
|---|---|---|---|
| Line coverage of `WerfCore` | 80 % | 97.6 % | yes |
| Mutation score of `WerfCore` | 80 % | 85 %, a sample of 107 of 1,339 possible faults | yes |
| Safety rules of run 3 taken out | each noticed | 19 of 19 | yes |
| Plan with ghost files by `werfcore-test`, 2,000 items | 2 s | 97 ms, slowest 99 | yes |
| Concurrency errors | 0 | 0, Swift 6 mode | yes |
| Known HIGH or CRITICAL findings | 0 or a reason | 0 | yes |
| Reference pictures (NAT-20) | the same as the approved set | 42, the same in repeated runs; approval by the owner is open | open |

The first criterion of idle use asks for 5 minutes, and that is for a person (US-22/AC4). The app is 54 MB. The helper, 20 MB with the packages of the MCP SDK, is in it twice.

## Measured again in run 2b (24 December 2026)

| Target | Asked | Measured | Met |
|---|---|---|---|
| Line coverage of `WerfCore` | 80 % | 97.6 % | yes |
| Start, two folders of 1,000 items | 2,000 ms | median 170 ms, 95 % 175 ms, slowest 438 ms | yes |
| Open a folder of 1,000, 10,000 and 20,000 items | 200, 1,000, 3,000 ms | 95 %: 11, 35 and 52 ms | yes |
| Select in 20,000 and 100,000 items | 200 ms | 95 %: 11 and 65 ms | yes |

These times are of the release build in the stage. The start was measured with WerfTest.app before, so compare it with care. The mutation score, the one bar and the idle numbers were not measured again. The tables below are of run 2.

## Measured in run 2 (23 December 2026)

Mac17,6, Apple M5 Max, 64 GB, macOS 27.2.1, Swift 6.4.4, release build.

### The core and the test program

| Target | Asked | Measured | Met |
|---|---|---|---|
| Plan with ghost files, 10 items (Q1) | 300 ms in 95 % of 20 runs, start of the program included | 10 to 11 ms (run 1) | yes |
| Plan with ghost files, 2,000 items (Q1) | 2 s, the same way | 92 to 131 ms (run 1) | yes |
| Queue of 2,000 operations (WRF-R46) | nothing dropped | 2,000 of 2,000 | yes |
| Line coverage of `WerfCore` (WRF-R57) | 80 % | 97.6 % | yes |
| Mutation score of `WerfCore` (WRF-R57) | 80 % | 82 %, a sample of 114 of 927 possible faults | yes, by a small margin |
| Concurrency errors (NAT-03) | 0 | 0, Swift 6 mode | yes |
| Items lost; partial files under a final name (WRF-R50) | 0; 0 | 0; 0, see below | yes |
| Known HIGH or CRITICAL findings | 0 or a reason | 0 | yes |

### The app (Q2)

95 % is the 19th of 20 runs. The start is measured with WerfTest.app itself. The other times are of the same code and the release build, in the test stage (see docs/TESTING.md), from the `time` lines of ARCHITECTURE 5.9.

| Target | Asked | Median | 95 % | Met |
|---|---|---|---|---|
| Start, two folders of 1,000 items | 2,000 ms | 157 ms | 160 ms, slowest 224 | yes |
| Open a folder of 1,000 items | 200 ms | 7 ms | 16 ms | yes |
| Open a folder of 10,000 items | 1,000 ms | 29 ms | 37 ms | yes |
| Open a folder of 20,000 items | 3,000 ms | 36 ms | 43 ms | yes |
| Select in 20,000 items | 200 ms | 9 ms | 21 ms | yes |
| Open a folder of 100,000 items | works | 162 ms | 162 ms | yes |
| Select in 100,000 items | 200 ms | 29 ms | 76 ms | yes |
| One bar opens | 100 ms | 4 ms | 15 ms | yes |
| Filter 20,000 items | 200 ms | 22 ms | 31 ms | yes |
| Ghost files, 10 items | 300 ms | 18 ms | 51 ms | yes |
| Ghost files, 2,000 items | 2,000 ms | 70 ms | 93 ms | yes |
| CPU when idle, 40 seconds | 1 % | 0.20 % | | yes |
| Memory when idle | 300 MB | 148 MB | | yes |

The idle numbers are of WerfTest.app with two folders of 1,000 items, while the screen was locked. The criterion asks for 5 minutes; a person does that (US-14/AC5).

A target counts as met here on this fast Mac only. These are not numbers for a slower one.

**The mutation score is a sample.** Three samples in run 2 gave 77, 83 and 82 %, with tests added after the first. The true score can be some 7 points higher or lower.

**A move to another disk takes about 14 ms per file.** Nearly all of that is the full flush of each copy before its original is deleted. The specs set no time for this. It is the price of losing nothing at a power cut.

**Nothing is lost.** Every kind of change was stopped at every numbered call and halfway through a file: in memory, on APFS, on exFAT and on APFS without a safe rename. The real program was ended with KILL at every call of a move with a replace, also without a Trash. Recovery was stopped too, and run again.

## How the others are met

| Target | How |
|---|---|
| Fault tolerance (WRF-R49) | No network is used. A missing disk, a full disk and a blocked file each have a test. A wait for another program ends after 30 seconds. |
| Time (WRF-R51) | All times come from one clock. Tests set it. Sleep is left out of the working time. A real sleep was not tested. |
| Security (WRF-R52) | Paths cannot leave the root, by their type and by the real place of links. Plans from outside are checked again. State files are for the user only (0700, 0600). |
| Privacy (WRF-R53, WRF-R58) | No network code. The log gets error codes, never a name or a path. |
| Compatibility (WRF-R54) | Minimum macOS 26.0 in `Package.swift`. |
| Usability of the program (NAT-15) | `--help` on every command, errors on stderr, exit codes in docs/CLI.md. |

| VoiceOver (NAT-15) | Every control has an identifier and a label, tested in `us14_labels`. A person has not listened to it. |
| Contrast | The colours of the specs are used as they are. The pane that is not active stays at 70 % strength or more. |

## Not measured

- The restore of the data, one hour of use with a connection monitor, and the ten tasks without a manual: for a person (E4).
- A real network disk, a real cloud drive and a real sleep.
- Network connections (US-2/AC6). No source of Werf uses a network API.

## Measure again

- Time of the program: `reports/time.py`, after `./stack.sh up`
- Times of runs 4 and 5: `python3 -B Tests/app/measure.py`, with a part of the name such as comparing, zipped, changing or quiet
- Time of the app: `python3 -B reports/app-times.py`, with the parts start, folders, bar, hook, sessions, boat, idle and idle2
- Coverage: `swift test --enable-code-coverage`; the last result is in `reports/coverage.md`
- Mutation: `python3 Tests/tools/mutate.py 100 4`, and `python3 Tests/tools/mutate.py safety`
