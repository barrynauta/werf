# SAIL and Werf

This folder shows how [Werf](../README.md) is made: the specifications, the decisions, the reviews, the trials and the build runs. The source code is in [app/](../app/docs/README.md) and the acceptance tests are in [tests/](../tests/README.md).

## What SAIL does

[SAIL](https://github.com/barrynauta/sail) (Specification-based AI Lab) is an orchestrator that, together with human experts, writes the specifications, builds from them and referees the result.

- **Specify.** Agents draft and review the specifications. People answer the open questions, and every answer becomes a recorded decision.
- **Build.** A test writer and a code writer work from the same specifications and never see each other's work.
- **Referee.** SAIL runs the sealed tests, the security scans and the reviews, and gives a verdict against limits that were set before the run.

## How it was applied

| SAIL step | In this folder |
|---|---|
| 1 Requirements | [01-requirements/](01-requirements/REQUIREMENTS.md) |
| 2 Architecture | [02-architecture/](02-architecture/ARCHITECTURE.md), with the decision records in [adr/](adr/) and the trials in [trial/](trial/RESULTS.md) |
| 3 Stories and acceptance criteria | [03-stories/](03-stories/README.md) |
| 4 UX and UI | [04-ux-ui/](04-ux-ui/SCREENS.md) |
| 5 Code | [05-code/](05-code/README.md): the handover to the build; the source code itself is in [app/](../app/docs/README.md) |
| 6 Testing | [06-testing/](06-testing/README.md): the tests themselves are in [tests/](../tests/README.md) |
| 7 Documentation | no folder of its own; it is in [app/docs/](../app/docs/README.md) |

The status and the counts of each step are in [README-steps.md](README-steps.md).

Werf is built in phases. SAIL builds a phase in a numbered run (run 1 to run 6). The runs with a letter are repairs and small changes on top of it, several of them made by hand. What each run did, cost and passed is in the [run journal](factory/components/werf/RUN-JOURNAL.md).

| Phase | What it added | Run | Criteria met, of all phases so far |
|---|---|---|---|
| 1 | two panes, tabs, the sidebar, search, file changes with undo and recovery | 1 (core), 2 (app) | 254 of 255 (run 2b) |
| 2 | the boat, the terminal and Claude sessions | 3 | 400 of 401 |
| 3 | previews, icons and columns, tags, cloud files, workspaces and themes | 4 | 552 of 553 |
| 4 | comparing folders, zip files, git, marks for changes | 5 | 705 of 710 |
| 6 | plugins | 6 | 819 of 851 |

- Phase 5, asking in plain words, is not built.
- In run 6, 17 of the 21 failed scenarios came from the test setup. They passed in run 6b.
- The current app is run 6e (30 Dec 2026).
- [Werf Practice](docs/proposal-werf-practice.md), a version to try without risk for your files, is parked.

The first clickable mock-up, of 23 Dec 2026, with made-up files:

<img src="../docs/mockup.png" alt="Mock-up of Werf: a sidebar with favorites, recent folders, cloud drives and Claude sessions, a wooden boat to drop files on, and two panes side by side with a project folder and its backup" width="700">

## Where things are

| What | Where |
|---|---|
| Decisions | [DECISIONS.md](DECISIONS.md) |
| What happened, step by step | [JOURNAL.md](JOURNAL.md) |
| Baseline standards | [STANDARDS.md](STANDARDS.md) |
| Rules from the Personal App SAT | [RULES.md](RULES.md), [SAT.md](SAT.md) |
| Review rounds and verified findings | [validation/](validation/) |
| Proposals, later ideas and the security review | [docs/](docs/) |
| The build: component, inputs and the record of every run | [factory/](factory/components/werf/README.md), [RUN-JOURNAL.md](factory/components/werf/RUN-JOURNAL.md) |
| The source code and the acceptance tests | [app/](../app/docs/README.md), [tests/](../tests/README.md) |
| Notes I dictated, the logo and pictures of other apps | [inputs/](inputs/) |
