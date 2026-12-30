# Quality targets

Measured on 23 December 2026 on a Mac of model Mac17,6, Apple M5 Max, 64 GB, macOS 27.2.1, Swift 6.4.4, release build.

## Measured

| Target | Asked | Measured | Met |
|---|---|---|---|
| Plan with ghost files, 10 items (Q1) | 300 ms in 95 % of 20 runs, start of the program included | 10 to 11 ms (19th of 20, in three series), slowest 11 ms | yes |
| Plan with ghost files, 2,000 items (Q1) | 2 s, the same way | 92 to 131 ms (19th of 20, in three series), slowest 132 ms | yes |
| Queue of 2,000 operations (WRF-R46) | nothing dropped | 2,000 of 2,000, on one disk 3.0 s, to another disk 28 s | yes |
| Line coverage of `WerfCore` (WRF-R57) | 80 % | 98.3 % | yes |
| Mutation score of `WerfCore` (WRF-R57) | 80 % | 81 %, a sample of 107 of 563 possible faults | yes, by a small margin |
| Concurrency errors (NAT-03) | 0 | 0, Swift 6 mode, no warnings in the build | yes |
| Items lost; partial files under a final name (WRF-R50) | 0; 0 | 0; 0, see below | yes |
| Known HIGH or CRITICAL findings | 0 or a reason | 0 | yes |

**The mutation score is a sample.** The first three samples gave 75, 74 and 76 %. Tests were added for what they missed. The fourth sample used a new seed and gave 81 %. With 107 faults the true score can be some 7 points higher or lower. A few of the faults that were missed change nothing that can be seen.

**A move to another disk takes about 14 ms per file.** Nearly all of that is the full flush of each copy before its original is deleted. The specs set no time for this. It is the price of losing nothing at a power cut.

**Nothing is lost.** Every kind of change was stopped at every numbered call and halfway through a file: in memory, on APFS, on exFAT and on APFS without a safe rename. The real program was ended with KILL at every call of a move with a replace, also without a Trash. Recovery was stopped too, and run again.

## How the others are met

| Target | How |
|---|---|
| Fault tolerance (WRF-R49) | No network is used. A missing disk, a full disk and a blocked file each have a test. A wait for another program ends after 30 seconds. |
| Time (WRF-R51) | All times come from one clock. Tests set it. Sleep is left out of the working time. A real sleep was not tested. |
| Security (WRF-R52) | Paths cannot leave the root, by their type and by the real place of links. Plans from outside are checked again. State files are for the user only (0700, 0600). |
| Privacy (WRF-R53, WRF-R58) | No network code. The log gets error codes, never a name or a path. |
| Compatibility (WRF-R54) | Minimum macOS 27.0 in `Package.swift`. |
| Usability of the program (NAT-15) | `--help` on every command, errors on stderr, exit codes in docs/CLI.md. |

## Not applicable in run 1

These need the app: launch time, opening a folder, preview, switching views, memory and CPU when idle, long use, VoiceOver, contrast, text size, reference screenshots. The restore test and a real network disk are for a person.

## Measure again

- Time: `reports/time.py`, after `./stack.sh up`
- Coverage: `swift test --enable-code-coverage`; the last result is in `reports/coverage.md`
- Mutation: `python3 Tests/tools/mutate.py 100 4`
