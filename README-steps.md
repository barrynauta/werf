# Werf: specifications through the seven steps

One folder per step. People approve each step before the next one starts. The journal is in [JOURNAL.md](JOURNAL.md); decisions that change more than one step are in [DECISIONS.md](DECISIONS.md).

Inputs are limited to Barry's dictation (`inputs/dictation/`), the approved earlier steps and the baseline (`STANDARDS.md`). Path Finder and ForkLift are studied by behaviour only.

All approvers are Barry: business owner (step 1), architect (step 2), product owner (step 3), designer (step 4), operator (steps 5 and 6), document owner (step 7).

| Folder | Step | Who writes | Approver | Status | Counts |
|---|---|---|---|---|---|
| [01-requirements](01-requirements/REQUIREMENTS.md) | 1 Requirements | People dictate, AI helps write down and checks | business owner | changed by a later decision (23 Dec 2026, D20), waits for approval | 89 requirements, 18 process steps, 0 open questions; validation rounds 1 and 2 carried |
| [02-architecture](02-architecture/ARCHITECTURE.md) | 2 Architecture | AI drafts against patterns and API rules | architect | changed by a later decision (23 Dec 2026, D20), waits for approval | A1 to A14 answered; validation rounds 1 and 2 carried |
| [03-stories](03-stories/README.md) | 3 User stories and acceptance criteria | People dictate stories and main criteria, AI adds corner cases | product owner | changed by a later decision (23 Dec 2026, D20), waits for approval | 14 stories, 253 criteria; validation round 1 carried |
| [04-ux-ui](04-ux-ui/SCREENS.md) | 4 UX and UI | AI and the designer together | designer | waits for approval (build phase 1) | 9 screens, 8 dialogs, 453 texts, 37 keys, 233 criteria mapped; U1 to U4 answered; validation round 1 carried |
| [05-code](05-code/HANDOVER.md) | 5 Code | AI (factory step 50) | gates (operator) | not started | |
| [06-testing](06-testing/README.md) | 6 Testing | AI (factory steps 40, 45, 60, 70) | gates (operator) | not started | |
| [07-documentation](07-documentation/DOC-CHECK.md) | 7 Documentation | AI (factory step 80) | document owner | not started | |

Status values: not started, draft, in validation, waiting for decisions, approved (date), changed by a later decision (date, decision id). The counts come from `scripts/counts.py`, never typed by hand.

Changing course is part of the method. When a later decision changes an earlier step, the change is made in that step and carried to every step that traces to it. Each step names the ids it traces to, so the reach of a change can be found.
