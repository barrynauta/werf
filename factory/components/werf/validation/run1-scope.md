# Run 1 scope: which criteria werfcore-test can check

- **A:** a black-box test can check it completely through `werfcore-test` as ARCHITECTURE.md 5.8 has it.
- **B:** core behaviour, but 5.8 misses a command, option or field.
- **C:** needs the app, a real macOS service or a person. Run 2.

**Assumption.** 5.8 gives no format for the request, plan, choices and output (finding F-001). A is counted as if those formats are fixed with the plain step kinds, choices and states of ARCHITECTURE.md 3.1. Without them no criterion is A.

Notes on A and B: US-7/AC3 includes a network disk, which no disk image gives (F-010). US-7/AC15 is checked by the build (coverage, mutation, concurrency), not through the test program. Where a criterion also shows something on screen, A or B covers the core rule only.

## Counts

| Story | A | B | C | All |
|---|---|---|---|---|
| US-1 | 2 | 7 | 4 | 13 |
| US-2 | 0 | 0 | 17 | 17 |
| US-3 | 0 | 12 | 11 | 23 |
| US-4 | 0 | 4 | 12 | 16 |
| US-5 | 0 | 11 | 9 | 20 |
| US-6 | 12 | 10 | 4 | 26 |
| US-7 | 12 | 8 | 0 | 20 |
| US-8 | 1 | 9 | 9 | 19 |
| US-9 | 1 | 17 | 1 | 19 |
| US-10 | 2 | 5 | 8 | 15 |
| US-11 | 10 | 4 | 0 | 14 |
| US-12 | 0 | 2 | 14 | 16 |
| US-13 | 5 | 3 | 12 | 20 |
| US-14 | 0 | 5 | 10 | 15 |
| **All** | **45** | **97** | **111** | **253** |

## What B misses

| Id | Addition, as small as possible | Used by |
|---|---|---|
| M1 | A session mode: `werfcore-test --root <folder> session` reads one command per line from stdin, so that plan, run, undo, put back, pause, resume, cancel and sleep share one process. | US-1/AC7, US-8, US-9, US-7/AC4, AC14 |
| M2 | `--pause-at <call or bytes>` on `run` and `undo`: stop there, print a line, wait for a line on stdin. For cancel, outside changes, full disk and a pulled disk. | US-7/AC4, AC5, AC8, US-8/AC14, US-6/AC16, US-9/AC5 |
| M3 | Disk switches: `--no-trash <folder>` and `--cannot-keep <tags|rights|links> <folder>`; a test Trash per disk. | US-7/AC3, AC10, AC19, AC20, US-6/AC13, US-11/AC4, AC5 |
| M4 | Request fields: drag or paste with modifier, from Finder or another application, second pane hidden, folder in view, new item without a name, rename to a typed name. | US-1/AC2 to AC6, US-6, US-10, US-13 |
| M5 | Output fields: ghost files needed, warnings, changed items on a second check, run state, progress, working time, per item state and reason. | US-6/AC1, AC5, AC13, AC16, US-8/AC2, US-7/AC14 |
| M6 | `list <folder>` with sort, reverse, filter, hidden, columns, folder sizes; answers with the nearest folder when the folder is gone; `tab` history (back). | US-3, US-4/AC10, AC13, US-12/AC2, AC14 |
| M7 | `watch <folder>`: print changes seen. | US-3/AC13 |
| M8 | `data get|set <kind>` with `--stop-after`: places, favorites, settings, tabs, folder memory, history; reports broken and merged files. | US-4/AC8, AC9, US-5, US-14/AC2, AC3, AC13 to AC15 |
| M9 | `moves list|put-back <id>|clear`. | US-9/AC7 to AC19 |
| M10 | `trash list`: items and size per disk. | US-11/AC5, AC13 |
| M11 | `receive`: a pretend other application that writes into the temporary folder, or delivers nothing, or a bad name. | US-10/AC7, AC11 |
| M12 | `eject <disk>` against a running queue. | US-5/AC19 |
| M13 | `undo --confirm` for the copy on a disk without a Trash (without it: declined). | US-9/AC12 |

## Stopping between calls and halfway (WRF-R50)

| Point | State in the specs |
|---|---|
| copy, move, replace, merge | `run --stop-after <call or bytes>` exists. The calls have no names or numbers, and bytes have no scope (F-003). |
| undo | No `--stop-after` on `undo`, and no defined way to call it (F-002, F-003). Recovery of an undo is not described (F-007). |
| recover | Cannot be stopped. A second stop during recovery is not described (F-003). |
| APFS | Same disk copy may be a clone, then there is no halfway (F-009). |
| exFAT | Test Trash and no-Trash case open (F-004). File ids after a rename, rename without replacing and links are not tested (F-006, F-011). |
| network disk | No disk image gives it. No run 1 test (F-010). |

## Ids

```
A US-1: AC11, AC13
A US-6: AC2, AC6, AC7, AC8, AC9, AC10, AC11, AC12, AC15, AC17, AC19, AC20
A US-7: AC1, AC2, AC6, AC7, AC9, AC11, AC12, AC13, AC15, AC16, AC17, AC18
A US-8: AC10
A US-9: AC6
A US-10: AC10, AC12
A US-11: AC1, AC2, AC3, AC6, AC7, AC8, AC10, AC11, AC12, AC14
A US-13: AC7, AC8, AC10, AC12, AC18
B US-1: AC1, AC2, AC3, AC4, AC5, AC6, AC7
B US-3: AC5, AC6, AC7, AC8, AC9, AC10, AC12, AC13, AC17, AC18, AC21, AC23
B US-4: AC8, AC9, AC10, AC13
B US-5: AC2, AC3, AC4, AC5, AC9, AC13, AC14, AC15, AC16, AC17, AC19
B US-6: AC1, AC3, AC4, AC5, AC13, AC14, AC16, AC23, AC24, AC25
B US-7: AC3, AC4, AC5, AC8, AC10, AC14, AC19, AC20
B US-8: AC2, AC3, AC7, AC8, AC11, AC13, AC14, AC15, AC16
B US-9: AC1, AC2, AC3, AC4, AC5, AC7, AC8, AC9, AC10, AC11, AC12, AC13, AC14, AC16, AC17, AC18, AC19
B US-10: AC3, AC4, AC7, AC11, AC14
B US-11: AC4, AC5, AC9, AC13
B US-12: AC2, AC14
B US-13: AC1, AC2, AC14
B US-14: AC2, AC3, AC13, AC14, AC15
C US-1: AC8, AC9, AC10, AC12
C US-2: AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC12, AC13, AC14, AC15, AC16, AC17
C US-3: AC1, AC2, AC3, AC4, AC11, AC14, AC15, AC16, AC19, AC20, AC22
C US-4: AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC11, AC12, AC14, AC15, AC16
C US-5: AC1, AC6, AC7, AC8, AC10, AC11, AC12, AC18, AC20
C US-6: AC18, AC21, AC22, AC26
C US-8: AC1, AC4, AC5, AC6, AC9, AC12, AC17, AC18, AC19
C US-9: AC15
C US-10: AC1, AC2, AC5, AC6, AC8, AC9, AC13, AC15
C US-12: AC1, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC12, AC13, AC15, AC16
C US-13: AC3, AC4, AC5, AC6, AC9, AC11, AC13, AC15, AC16, AC17, AC19, AC20
C US-14: AC1, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC12
```
