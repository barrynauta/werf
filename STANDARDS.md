# Werf: approved baseline (PROPOSED 22 Dec 2026, not yet approved)

The inner ring for a native macOS app, adapted from Quadrant's approved baseline (21 Dec 2026). Every row is `proposed` until Barry approves it; after that a change goes through an ADR (`adr/`). The Personal App SAT rules are in RULES.md (written by `sat.py`).

| Id | Kind | Name and version | Applies to steps | Scope and how it is checked | Status | Owner | ADR |
|---|---|---|---|---|---|---|---|
| STD-01 | Guideline | Apple Human Interface Guidelines (macOS) | 4, 5 | Every screen; UX reviewer. Also NAT-01 | proposed | Barry (designer) | |
| STD-02 | Principle | Usability first: an attractive UI is a requirement, with a review criterion per screen | 1, 4, 6 | Scripted walkthrough per screen | proposed | Barry | |
| STD-03 | Principle | Configuration over code: places, terminal, panes, columns, shortcuts and thresholds are settings | 1 to 5 | Requirements and architecture reviewers | proposed | Barry | |
| STD-04 | Principle | Keyboard first: every action reachable from the keyboard; full keyboard navigation | 1, 4, 6 | UX reviewer, UI tests | proposed | Barry | |
| STD-05 | Method | Acceptance criteria in Given, When, Then; one behaviour per criterion; main and corner marked | 3, 6 | `scripts/check_criteria.py` | proposed | Barry | |
| STD-06 | Standard | Accessibility: VoiceOver labels, system text size where macOS offers it, dark mode from the start | 4, 6 | UX reviewer, UI tests. Also NAT-13 | proposed | Barry | |
| STD-07 | Policy | Secrets in the macOS Keychain; file names and file contents are never logged | 2, 5 | Security reviewer, code scan. Also NAT-11 | proposed | Barry | |
| STD-08 | Policy | Distribution: local signing for personal use; no Developer ID signing or notarisation, no App Store | 5 | Build check. Also NAT-17 | proposed | Barry | |
| STD-09 | Stack | Swift 6 (language mode 6, complete concurrency checking), SwiftUI with AppKit where SwiftUI falls short, Quick Look for previews | 2, 5 | Build check | proposed | Barry (architect) | |
| STD-10 | Policy | Which data goes to which model: specs and code are personal but not sensitive; real files of Barry never go to a model during a run, test data only | all | Factory AI risk check | proposed | Barry | |
| STD-11 | Policy | Dependency licences compatible with publishing under the MIT licence; prefer Apple frameworks over third-party packages | 5 | Dependency scan. Also NAT-14 | proposed | Barry | |
| STD-12 | Method | Test quality: line coverage and mutation score each at least 80 % on the core logic (file operations, queue, undo, stack, settings); every test traces to an acceptance criterion | 5, 6 | Factory test review | proposed | Barry | |
| STD-13 | Policy | Minimum macOS version 27.0 | 2, 5 | Build setting check. Also NAT-17 | proposed | Barry | |
| STD-14 | Principle | Safe file handling: no file operation loses data silently; destructive actions are undoable or confirmed | 1 to 6 | Requirements, security and test reviewers | proposed | Barry | |

Status values: `approved`, `proposed`, `deprecated`, `retired`.
