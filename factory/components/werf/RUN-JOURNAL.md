# Run journal: werf

## 23 Dec 2026: handover prepared (steps 10, 12a and 20a)

- Input frozen: 61 files copied from the approved steps 1 to 4 (approvals of 23 Dec 2026). The mock-up is left out, because SCREENS.md and THEME.md hold what it decides. Copy script: `copy_specs.py`.
- `./factory all-checks werf` (engine cc0452a): 14 stories, 253 criteria, 0 extraction issues, 0 spec feedback findings.
- Gate of step 30: not passed yet, as expected: no decisions, and the AI risk classification is proposed but not confirmed.

## 23 Dec 2026: review, decisions and build profile (steps 12b, 20b, 29, 30)

- 12b and 20b by a separate agent (Sonnet): 12 findings, 5 blocker and 7 major, 0 minor.
- Barry answered C1 to C3 ("C1 yes C2 yes C3 yes"): D21. The other nine were settled at the handover. The specs were changed, not only the decisions: architecture 4.10, 5.8, 6.2, section 7 and 9.2; six new criteria (US-6 AC27 to AC29, US-7 AC21 and AC22, US-9 AC20); three texts.
- A small test with two disk images: exFAT cannot rename without replacing and gives an empty file another file id at a rename (T5).
- Input copied again. Gate passed: 15 decisions, 0 blockers open. `build.yaml` proposed: 111 criteria in run 1. Dry run without problems.
- Barry approved the changed steps 1 to 4 and the start of run 1 ("yes", 23 Dec 2026): 111 criteria, estimate 50 to 70 USD.
