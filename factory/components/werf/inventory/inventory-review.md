# Inventory review (step 12b): werf

## Extraction issues

The script reports none. Parser errors: 0.

| Issue | Parser error or real | What to change |
|---|---|---|
| none | none | none |

## Spot check

10 stories picked at random (seed 12). Compared by script: AC numbers, number of clause lines, and each clause text word for word.

| Story | ACs in source | Clauses in inventory and source | Result |
|---|---|---|---|
| US-1 | 13 | 51 of 51 | OK |
| US-3 | 23 | 77 of 77 | OK |
| US-4 | 16 | 52 of 52 | OK |
| US-5 | 20 | 66 of 66 | OK |
| US-6 | 26 | 86 of 86 | OK |
| US-7 | 20 | 77 of 77 | OK |
| US-8 | 19 | 59 of 59 | OK |
| US-9 | 19 | 60 of 60 | OK |
| US-11 | 14 | 45 of 45 | OK |
| US-12 | 16 | 49 of 49 | OK |

## Coverage from the links

There is no HTTP API and there are no business processes. `links.json` is empty.

- Criteria with no operation and no requirement: all 253.
- Operations with no criterion: none (0 operations).
- Requirements with no criterion: none (0 requirements).

## Vocabulary

### Actors and roles

| Actor | ACs (count, first ids) |
|---|---|
| user | 214: US-1/AC1, US-1/AC2, US-1/AC3, US-1/AC4, US-1/AC5, US-1/AC6 ... |
| another program | 10: US-3/AC13, US-3/AC19, US-5/AC20, US-6/AC16, US-7/AC5, US-7/AC7 ... |
| another application, other app | 5: US-8/AC17, US-10/AC4, US-10/AC7, US-10/AC9, US-10/AC11 |
| a person | 4: US-14/AC4, US-14/AC9, US-14/AC10, US-14/AC11 |
| a test | 4: US-2/AC16, US-12/AC10, US-14/AC7, US-14/AC15 |
| Claude or a session (specs, not in these 14 stories unless counted) | 0 (specs only) |

### Statuses

| Status | ACs (count, first ids) |
|---|---|
| failed | 4: US-7/AC5, US-7/AC6, US-7/AC8, US-8/AC14 |
| skipped | 4: US-6/AC11, US-6/AC16, US-7/AC7, US-7/AC16 |
| paused | 6: US-7/AC5, US-8/AC2, US-8/AC3, US-8/AC12, US-8/AC15, US-8/AC18 |
| cancelled | 4: US-7/AC4, US-8/AC6, US-8/AC16, US-9/AC16 |
| not finished | 2: US-7/AC2, US-8/AC10 |
| marked as changed | 1: US-6/AC16 |
| online only | 7: US-1/AC9, US-2/AC13, US-2/AC15, US-3/AC20, US-6/AC21, US-10/AC8 ... |
| missing or unavailable | 2: US-1/AC10, US-5/AC14 |

The architecture also names the run item states, run states, plan states and session states (ARCHITECTURE.md 3).

### Main data objects

| Object | ACs (count, first ids) |
|---|---|
| item | 48: US-1/AC2, US-1/AC5, US-1/AC6, US-2/AC5, US-3/AC2, US-3/AC14 ... |
| plan | 11: US-6/AC6, US-6/AC22, US-7/AC1, US-7/AC3, US-7/AC7, US-7/AC9 ... |
| ghost file | 19: US-1/AC5, US-1/AC6, US-1/AC12, US-6/AC1, US-6/AC5, US-6/AC6 ... |
| run | 35: US-1/AC10, US-2/AC6, US-3/AC1, US-3/AC18, US-4/AC12, US-5/AC1 ... |
| temporary file | 8: US-7/AC2, US-7/AC3, US-7/AC5, US-7/AC10, US-7/AC20, US-8/AC8 ... |
| Trash | 22: US-6/AC9, US-6/AC13, US-7/AC3, US-7/AC10, US-7/AC20, US-9/AC2 ... |
| place (button) | 16: US-1/AC2, US-1/AC4, US-1/AC5, US-1/AC6, US-1/AC7, US-1/AC11 ... |
| favorite | 9: US-1/AC3, US-5/AC7, US-5/AC8, US-5/AC9, US-5/AC10, US-5/AC12 ... |
| recent moves | 4: US-9/AC7, US-9/AC13, US-9/AC14, US-10/AC1 |
| setting | 10: US-1/AC6, US-3/AC16, US-6/AC5, US-8/AC19, US-12/AC15, US-14/AC1 ... |
| data folder | 2: US-14/AC4, US-14/AC15 |
| tab | 12: US-1/AC5, US-1/AC6, US-3/AC3, US-3/AC5, US-3/AC6, US-4/AC8 ... |

### Words that may mean the same

| Pair | Where |
|---|---|
| "place" (a button above the panes) and "place" (where a file is) | US-1/AC1, US-7/AC3, US-9/AC7 |
| "favorite" and "own favorite" | US-5/AC8, US-5/AC9 |
| "recent items" and "list of recent moves" | US-5/AC13, US-9/AC7 |
| "temporary file" and "second temporary name" | US-7/AC2, US-7/AC10 |
| "disk" and "volume" | stories say disk; ARCHITECTURE.md 5.1 says volume |
| "replace" (a choice) and "replaces a file by itself" | US-6/AC9, US-7/AC17 |
| "another application" and "another program" | US-10/AC7, US-7/AC7 |

## Totals

Links named: 0. Links inferred: 0.
