# Spec feedback: Werf

Step 29 of SAIL, assembled on 23 Dec 2026 by `spec-factory/pipeline/build_feedback.py` (engine cc0452a). For the owners of the stories, the API definitions, the CDMs and the business process. Every point cites the ids it is about and the question that needs an answer; the full evidence is in the linked files.

**What this is.** An automated reading of the published specifications, as a builder would read them, before anything is built. A finding says where two careful readers would build different things, or where a builder would have to guess. It is not a judgement on the people who wrote the specs: most points are normal for specifications written by several teams over time.

## In short

- **Input:** 14 stories with 263 live acceptance criteria, 0 API operations, 0 business process requirements, and the CDMs of each API.
- **Findings:** 12: **5 to decide before building**, 7 to confirm, 0 small.
- **Mechanical checks:** 15 hits on the acceptance criteria and 0 on the API and CDM names; the agents triaged them, and the real ones are part of the findings above.
- **Coverage:** 263 of 263 criteria link to no operation and no process requirement; 0 of 0 operations and 0 of 0 process requirements have no criterion.

## Decide first

The blockers. A builder or tester cannot proceed on these without a decision, and two builders would decide differently.

### Behaviour and interactions

**F-003** (AC-C03). "Stop at every step" cannot be run as written. The calls are not named or numbered, a tester cannot learn how many a plan has, before or after the call is open, bytes may be per file or per run, and undo and recover have no --stop-after. A second stop during recovery is not described.

- Where: US-7/AC1, US-7/AC3, US-7/AC10, US-7/AC20
- Question: Which calls count (file calls of 5.1, each journal line, each flush), how are they listed, and do undo and recover take the same option? Must recovery give the same end state when it is stopped and run again?
  - Option: calls numbered in order, `run --trace` prints them, --stop-after also on undo and recover
  - Option: named calls only, listed in 5.8

**F-004** (AC-C03). The test Trash is one folder inside --root, but tests use several disk images. Trashing from a disk image to one folder is then a copy to another disk, not the atomic step the design relies on. There is also no way to say that a disk has no Trash, and macOS can give an image a Trash.

- Where: US-7/AC3, US-7/AC10, US-7/AC20, US-11/AC4, US-11/AC5, US-6/AC13
- Question: Has each disk in the test program its own Trash folder on that disk, and which option marks a disk as without a Trash?
  - Option: a Trash folder per disk, and --no-trash <folder>
  - Option: one Trash folder, only for the start disk; other disks have none

### Error cases and testability

**F-002** (AC-C02). Undo, pause, resume, cancel and a change by another program during a run have no usable way in the test program. Each command is its own process, and undo data lives in one process only.

- Where: US-7/AC3, US-7/AC4, US-7/AC5, US-7/AC8, US-9/AC1, US-9/AC16
- Question: How does a tester call undo, cancel and pause, and hold a run at a chosen point? Proposal: a session mode that reads commands from stdin, and --pause-at.
  - Option: session mode on stdin with --pause-at
  - Option: undo reads the journal in the test program only, and pause stays untested

**F-005** (AC-C01). Replace with a folder is open, and one case can lose the source. The merge row says folders are never replaced, the requirement offers replace at any clash. No rule refuses a replace when the source lies inside the item that is replaced (move x/a/a into x): the old folder goes to the Trash or is deleted with the source in it.

- Where: US-6/AC9, US-6/AC12, US-7/AC17
- Question: May a folder be replaced (or a file by a folder, or a folder by a file)? Is a step refused when the source is inside the target item?
  - Option: no replace when either side is a folder
  - Option: replace of a folder allowed, and refused when the source is inside it

### Other

**F-001** (AC-C07). The test program has no contract for its files and output: the request, the plan, the choices file, the JSON result, the error codes and the layout inside --root (test Trash, state folder, data folder) are not given. A tester who only has the program cannot write one test without the builder's code.

- Where: US-7/AC1, US-7/AC3, US-6/AC6, US-11/AC1
- Question: Will 5.8 give one example of each file and output, the field names, the error codes (the set of 4.10) and the folder names inside --root?

## To confirm

The majors: the build can proceed on a sensible default, but the default should be confirmed.

| Id | Theme | Where | Finding | Question |
|---|---|---|---|---|
| F-008 | Behaviour and interactions | US-9/AC1, US-9/AC5, US-9/AC12 | Undo of many items with one changed or blocked item has two readings: nothing changes, or the rest is undone. | When 1 of 200 items changed since the run, are 199 undone or none? Does the undo step stay for a second try? |
| F-009 | Behaviour and interactions | US-7/AC1 | On one APFS disk macOS can clone a file in one step. Then a copy has no halfway point, and AC1 cannot pass as written. The copy method and its progress are not fixed. | Does a same disk copy clone or copy bytes, and is AC1 meant for a copy to another disk? |
| F-006 | Error cases and testability | US-7/AC3 | Recovery cannot always tell which item is its own, so a temporary file can stay. The journal has one line at item start and end; the fingerprint of the new copy is not written before the final rename. A stop after the rename and before the delete of the old item then reads as "another item". The second temporary name has no stated form, so it may be taken for a temporary copy and removed. File ids on exFAT may change at a rename (not tested). | Which journal lines are written inside one item (copy complete with its fingerprint, old item moved with its new name), and how does the second temporary name differ from .partial? |
| F-007 | Error cases and testability | US-7/AC3 | Recovery after a stopped undo is not described. The recovery table speaks of copy, move and replace. Undo of a replace has two moves, one of them out of the Trash, and undo of a copy deletes. | Is an undo a journaled run like any other, and which end state does recover give for each undo step: finish it, or put it back as before the undo? |
| F-010 | Error cases and testability | US-7/AC3 | AC3 and the data integrity target include a network disk. A black-box test in run 1 has disk images only, so the no-safe-rename path has no test. | Is the network disk part moved to a later run, or does the test program get a switch that acts as a disk without safe rename and Trash? |
| F-011 | Error cases and testability | US-7/AC12, US-7/AC19 | A move to a disk that cannot keep something does not say whether the source is still deleted. For tags or rights a notice is given. For a link that cannot be made on the target, deleting the source loses the link. | After a move, when something could not be kept, is the source deleted? For a link that cannot be made, does the item fail? |
| F-012 | Error cases and testability | US-7/AC5, US-7/AC7, US-7/AC9, US-7/AC16 | The exit code and the end of the process are open for a run with skipped items and for a run that pauses on a full disk. A test cannot tell pass from fail. | Is a run with skipped items exit 0 or 1? Does a paused run end the process, with which code, and can it be resumed or cancelled? |

The 0 minor findings (wording, numbering, duplicates) are in [`ac-findings.json`](./ac-findings.json) and [`domain-findings.json`](./domain-findings.json).

## Coverage

From the links between criteria, operations and process requirements (step 12b, [`../inventory/inventory-review.md`](../inventory/inventory-review.md)). A gap is not always wrong, but each one is a place where the specs do not say how the parts connect.

- Operations with no criterion (0): none
- Process requirements with no criterion (0): none
- Criteria with no operation and no process requirement: 263, listed in the review.

## The data models (CDMs)

| API | CDM | Register status | Approved | Branch |
|---|---|---|---|---|

See [`cdm/README.md`](../../../cdm/README.md) for the state of the CDM register as a whole.

## How this was made

| Step | What | File |
|---|---|---|
| 12 | every story, criterion, operation and process requirement with a stable id, and the links between them | [`../inventory/`](../inventory/inventory.md) |
| 20a, 20b | the acceptance criteria: structure and wording (script), then completeness, testability, ambiguity, consistency and correctness (agent) | [`ac-checks.md`](./ac-checks.md), [`ac-review.md`](./ac-review.md) |
| 21a, 21b | the API definitions against the API, security and OWASP rules, and the coverage between operations and stories | [`api-checks.md`](./api-checks.md), [`api-review.md`](./api-review.md) |
| 22a, 22b | the business process as a flow: coverage, order against the decided states, hand-overs between parties, failure paths | [`bp-checks.md`](./bp-checks.md), [`bp-review.md`](./bp-review.md) |
| 23a, 23b | the domain language: API against CDM against the stories, by the `DDD-` and CDM rules; the draft glossary | [`domain-checks.md`](./domain-checks.md), [`domain-review.md`](./domain-review.md) |

The agents worked only from the published specs and each other's output, not from code or earlier builds. Their findings were not checked one by one by a person; treat each as a well-argued question, not a verdict.

