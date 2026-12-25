# Decisions: werf, runs 1 and 2 (step 30)

Date: 23 Dec 2026. Input: `validation/ac-findings.json` (12 findings: 5 blocker, 7 major) and the approved specs. All findings are settled in the specs themselves, which were changed for it; these rows say where. The owner answered C1 to C3 (D21): FD5, FD8 and FD11. The rest is technical and was decided at the handover.

Ids: `FD` (factory decision), `E` (environment) and `Q` (quality target), so they never clash with `D1` to `D22` of `specs/DECISIONS.md`.

## Source hierarchy

When sources disagree, the first one wins:

1. The decisions `specs/DECISIONS.md` and the answered QUESTIONS files.
2. The acceptance criteria and their feature files. Step 40 may not change them.
3. The requirements.
4. ARCHITECTURE 5.8 for the test program and 5.9 for the test build of the app.
5. The rest of the architecture for mechanics, states and limits.
6. Step 4 for texts and screens; the core returns codes, not texts.
7. These decisions, for what all of the above leave open.

A criterion that speaks of a key, a drag or a message is tested on the core rule behind it in run 1 (the request, the plan, the state, the reason code and the files on disk), and in run 2 in the app.

## Decisions

| Id | Topic | Decision | Status | Closes |
|---|---|---|---|---|
| FD1 | Contract of the test program | ARCHITECTURE 5.8 gives the request, the plan, the choices, the output, the options, the exit codes and the folders inside --root. Error codes are the names of 4.10. Extra fields are allowed in the output; the named fields are always there. Nothing outside 5.8 may be needed by a test. | follows the specs | F-001 |
| FD2 | Undo, pause, resume, cancel and outside changes | They are tested in `session`, with `pauseAt` to hold a run at a point. Undo data stays in memory (Q13). | follows the specs | F-002 |
| FD3 | Stop at every step | Every change on disk and every flushed journal line is a numbered call; `--trace` lists them; a point is `<n>` or `<n>+<bytes>`. `run`, `recover` and the session commands take it. A recovery that is stopped can be run again and ends in the same state (US-7/AC21). | follows the specs | F-003 |
| FD4 | Test Trash and disks without a Trash | Each disk has its own folder `.werf-test-trash` at its top, so trashing stays one rename on the same disk. `--no-trash <disk>` switches it off for a disk. The real Trash is never touched by a test. | follows the specs | F-004 |
| FD5 | Replace with folders | A folder can be replaced, or replace a file, and the old item goes to the Trash as one item. Not offered on a disk without a Trash. Refused when the source lies inside the item to replace (`refusedSource`). | follows the specs | F-005 |
| FD6 | Journal lines inside one item | A line with the fingerprint of the finished temporary copy is flushed before the final rename; a line with the new place of the old item follows its move. Second temporary name: `.werf-<run>-<n>.old`. On exFAT an empty file is known by name, size and date, because its file id changes at a rename. | follows the specs | F-006 |
| FD7 | Recovery of an undo | An undo and a put back are journaled runs. The recovery table holds for them: a started step is finished or taken back, later steps are not done and are named. | follows the specs | F-007 |
| FD8 | Undo of many items with one changed | What can go back goes back; the changed or blocked item stays and is listed. With only one item, or none that can go back, nothing changes (US-9/AC5). | follows the specs | F-008 |
| FD9 | Clone or copy | On one APFS disk a copy is a clone per file and has no halfway. Tests that stop halfway through a file copy between two disk images (US-7/AC1). | follows the specs | F-009 |
| FD10 | Network disk | Run 1 uses `--no-safe-rename` and `--no-trash` for the paths a network disk takes. A real network disk is tested by hand later. | follows the specs | F-010 |
| FD11 | A target that cannot keep everything | Tags and attributes: the item is moved and `notKept` names what was lost. Rights are never named (D22). A link that cannot be made: the item fails with `cannotKeep` and stays. | follows the specs | F-011 |
| FD12 | Exit codes | Skipped items: 0. Refused, cancelled or a failed item: 1. A run that pauses on a full disk outside `session` is cancelled and ends with 1; in `session` it waits. | follows the specs | F-012 |
| FD13 | Undo of a merge, and an undo in the list | Removed folders come back with their dates and tags; an undo has its own entry in the list of recent moves (D22). | follows the specs | none |
| FD14 | Choices of the builder in run 1 | The 18 choices in DEVIATIONS.md of run 1 are confirmed, except 12 (dates and tags at the undo of a merge) and 16 (rights in `notKept`), which D22 changes. | follows the specs | none |
| E1 | Disk images in tests | The suite makes small disk images with hdiutil, APFS and exFAT, at most 200 MB each, mounts them with -nobrowse inside its own temporary --root, and always detaches them, also after a failure. Images are made once per run and copied or reset per scenario. No scenario touches a folder outside its --root. | follows the specs | none |
| E2 | Large files | The 100 MB file of US-7/AC1 is made once per suite run. Tests that stop at every step use small files; one per kind of change uses a file large enough to stop halfway (4 MB). | follows the specs | none |
| E3 | The app in tests | The suite drives WerfTest.app with the contract of ARCHITECTURE 5.9, in a throwaway copy of the virtual Mac. Werf.app holds nothing of 5.9 and is never started by the suite. Nothing outside 5.9, 5.8 and the texts of step 4 may be needed by a test; a gap is reported, not worked around. | follows the specs | none |
| E4 | What stays with a person | US-3/AC22 (a real network disk), US-10/AC1, AC5 and AC6 (a browser and a mail application), US-14/AC4, AC5, AC7 and AC9 (a timed restore, idle use, an hour with a connection monitor, tasks without a manual) are checked with the owner after the run. | follows the specs | none |
| Q1 | Times measured in run 1 | Plan with ghost files: 300 ms for 10 items, 2 s for 2,000 items, 95% of 20 runs, start of the program included. The other times of section 7 need the app. | follows the specs | none |
| Q2 | Times measured in run 2 | The times of section 7 for phase 1, from the `time` lines of 5.9, 20 runs each. In the virtual Mac they are an indication; the Mac of the owner decides. | follows the specs | none |

## Questions for the owner

None open.
