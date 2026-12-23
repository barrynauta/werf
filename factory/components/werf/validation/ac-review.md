# AC review (step 20b): werf

Scope of this pass: what would make the builder or tester of the core guess or build something wrong. At most 12 findings.

## Summary

| Check | Blocker | Major | Minor |
|---|---|---|---|
| AC-C01 | 1 | 4 | 0 |
| AC-C02 | 1 | 1 | 0 |
| AC-C03 | 2 | 1 | 0 |
| AC-C04 | 0 | 1 | 0 |
| AC-C07 | 1 | 0 | 0 |
| **All** | **5** | **7** | **0** |

Most impact: F-005 (a source can be lost), F-002 and F-003 (WRF-R50 cannot be tested), F-006 (recovery), F-001 (no test can be written).

## Blockers

- **F-001** (cross): Will 5.8 give one example of each file and output, the field names, the error codes (the set of 4.10) and the folder names inside --root?
- **F-002** (cross): How does a tester call undo, cancel and pause, and hold a run at a chosen point? Proposal: a session mode that reads commands from stdin, and --pause-at.
- **F-003** (cross): Which calls count (file calls of 5.1, each journal line, each flush), how are they listed, and do undo and recover take the same option? Must recovery give the same end state when it is stopped and run again?
- **F-004** (cross): Has each disk in the test program its own Trash folder on that disk, and which option marks a disk as without a Trash?
- **F-005** (cross): May a folder be replaced (or a file by a folder, or a folder by a file)? Is a step refused when the source is inside the target item?

## Per story

### US-6

| AC | Findings | Severity |
|---|---|---|
| US-6/AC6 | F-001 | blocker |
| US-6/AC9 | F-005 | blocker |
| US-6/AC12 | F-005 | blocker |
| US-6/AC13 | F-004 | blocker |

### US-7

| AC | Findings | Severity |
|---|---|---|
| US-7/AC1 | F-001, F-003, F-009 | blocker |
| US-7/AC3 | F-001, F-002, F-003, F-004, F-006, F-007, F-010 | blocker |
| US-7/AC4 | F-002 | blocker |
| US-7/AC5 | F-002, F-012 | blocker |
| US-7/AC7 | F-012 | major |
| US-7/AC8 | F-002 | blocker |
| US-7/AC9 | F-012 | major |
| US-7/AC10 | F-003, F-004 | blocker |
| US-7/AC12 | F-011 | major |
| US-7/AC16 | F-012 | major |
| US-7/AC17 | F-005 | blocker |
| US-7/AC19 | F-011 | major |
| US-7/AC20 | F-003, F-004 | blocker |

### US-9

| AC | Findings | Severity |
|---|---|---|
| US-9/AC1 | F-002, F-008 | blocker |
| US-9/AC5 | F-008 | major |
| US-9/AC12 | F-008 | major |
| US-9/AC16 | F-002 | blocker |

### US-11

| AC | Findings | Severity |
|---|---|---|
| US-11/AC1 | F-001 | blocker |
| US-11/AC4 | F-004 | blocker |
| US-11/AC5 | F-004 | blocker |

## Cross-story

- AC-C04: F-008 (undo all or part: US-9/AC5 and US-9/AC12).

## 20a triage

| Code | Hits | Real | Harmless | Example of a harmless one |
|---|---|---|---|---|
| AC-W03 | 1 | 0 | 1 | US-7/AC3 "only two files may be gone" is an exact exception, not optional wording |
| AC-W05 | 14 | 0 | 14 | US-3/AC7 "the size column": size is a column, not a limit |
| AC-S10 | 253 | 0 | 253 | info only: the "Traces to" lines |

## Coverage

Most findings: US-7. No findings: US-1, US-2, US-3, US-4, US-5, US-8, US-10, US-12, US-13, US-14. These were not the subject of this pass. There are no operations or process requirements.

Which criteria the test program can check: [run1-scope.md](run1-scope.md).
