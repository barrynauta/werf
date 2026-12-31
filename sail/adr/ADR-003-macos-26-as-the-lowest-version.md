# ADR-003: macOS 26 as the lowest version

| Field | Value |
|---|---|
| Id | ADR-003 |
| Author(s) | Claude, for the architect |
| Date | 2026-12-31 |
| Status | Accepted: the owner asked for the test and for the right lowest version in the documents (D51) |
| Baseline entries affected | STD-13 (macOS 27.0 becomes 26.0) |
| Related requirements | WRF-R54, WRF-R53, NAT-17 |

## Context

STD-13 asked for macOS 27.0, the version of the owner's Mac. Nobody had tried an older one.

## Decision

Werf runs from macOS 26.0. It is still built with Xcode 27.3, and still noted as made for macOS 27.

## Why

The test of 31 Dec 2026 ([older-macos-20261231.md](../docs/older-macos-20261231.md)) shows no fault of Werf that only macOS 26 has.

## Considered and not chosen

- **Stay on 27.** Shuts out Macs for no reason that was found.
- **macOS 15.** Needs a change in the code, and a preview made a connection there, against WRF-R53.

## Consequences

- A function that needs macOS 27 no longer compiles without a check. That is wanted.
- Each new macOS version adds one more to test. The owner uses only the newest, so a fault on 26 is found by others or by a test.
