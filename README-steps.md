# Werf: specifications through the seven steps

One folder per step. People approve each step before the next one starts. The journal is in [JOURNAL.md](JOURNAL.md); decisions that change more than one step are in [DECISIONS.md](DECISIONS.md).

Inputs are limited to Barry's dictation (`inputs/dictation/`), the approved earlier steps and the baseline (`STANDARDS.md`). Path Finder and ForkLift are studied by behaviour only.

All approvers are Barry: business owner (step 1), architect (step 2), product owner (step 3), designer (step 4), operator (steps 5 and 6), document owner (step 7).

| Folder | Step | Who writes | Approver | Status | Counts |
|---|---|---|---|---|---|
| [01-requirements](01-requirements/REQUIREMENTS.md) | 1 Requirements | People dictate, AI helps write down and checks | business owner | approved (23 Dec 2026); changed by a later decision (27 Dec 2026, D32); phase 6 (plugins): draft (29 Dec 2026) | 89 requirements, 18 process steps, 0 open questions; validation rounds 1 and 2 carried |
| [02-architecture](02-architecture/ARCHITECTURE.md) | 2 Architecture | AI drafts against patterns and API rules | architect | approved (23 Dec 2026); changed by a later decision (26 Dec 2026, D25, D28, D29 and D30; 27 Dec 2026, D32); phase 6 (plugins): draft (29 Dec 2026) | A1 to A17 answered; validation rounds 1 and 2 carried |
| [03-stories](03-stories/README.md) | 3 User stories and acceptance criteria | People dictate stories and main criteria, AI adds corner cases | product owner | approved for build phases 1 (23 Dec 2026), 2 (25 Dec 2026), 3 (26 Dec 2026) and 4 (27 Dec 2026); phase 6 (plugins): draft (29 Dec 2026) | phase 1: 14 stories, 263 criteria; phase 2: 8 stories, 153 criteria; phase 3: 11 stories, 155 criteria; phase 4: 9 stories, 161 criteria, S17 to S22 answered; phase 6 (draft): 8 stories, 122 criteria, S26 to S35 answered (D33); S5 to S10 answered; validation round 1 carried |
| [04-ux-ui](04-ux-ui/SCREENS.md) | 4 UX and UI | AI and the designer together | designer | approved for build phase 1 (23 Dec 2026) and phases 2 (25 Dec 2026), 3 (26 Dec 2026) and 4 (27 Dec 2026); phase 6 (plugins): draft (29 Dec 2026) | 9 screens, 8 dialogs, 461 texts, 37 keys, 240 criteria mapped; U1 to U4 answered; phase 2: 4 more screens, 3 more dialogs, 224 more texts, 153 criteria mapped, U5 answered, validation round 04-r2 carried; phase 4: 110 more texts; validation round 1 carried |
| [05-code](05-code/HANDOVER.md) | 5 Code | AI (factory step 50) | gates (operator) | in validation | |
| [06-testing](06-testing/README.md) | 6 Testing | AI (factory steps 40, 45, 60, 70) | gates (operator) | in validation | |
| [07-documentation](07-documentation/DOC-CHECK.md) | 7 Documentation | AI (factory step 80) | document owner | not started | |

Status values: not started, draft, in validation, waiting for decisions, approved (date), changed by a later decision (date, decision id). The counts come from `scripts/counts.py`, never typed by hand.

Changing course is part of the method. When a later decision changes an earlier step, the change is made in that step and carried to every step that traces to it. Each step names the ids it traces to, so the reach of a change can be found.
