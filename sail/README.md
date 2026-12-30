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
