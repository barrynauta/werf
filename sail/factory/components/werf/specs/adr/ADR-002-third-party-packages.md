# ADR-002: Third-party packages for Werf

## 1. Context and scope

### 1.1 Metadata

| Field | Value |
|---|---|
| Id | ADR-002 |
| Title | Adopt five third-party packages |
| Author(s) | Claude, for the architect |
| Date | 2026-12-23 |
| Status | Accepted (Barry, 23 Dec 2026) |
| Baseline entries affected | STD-09 and STD-11 (adopt packages next to Apple's frameworks; both texts stay) |
| Scope | one process: Werf |
| Related process steps and requirements | FLOW.04, FLOW.05, FLOW.12, FLOW.17; WRF-R12, WRF-R13, WRF-R41, WRF-R82, WRF-R83 |
| Related non-functional requirements | WRF-R29, WRF-R52, WRF-R57 |

### 1.2 Problem statement and context

STD-11 prefers Apple's frameworks. Werf needs five things for which this step found no fitting Apple framework: a terminal in a window, Markdown read into parts, coloured code, zip files browsed and unpacked item by item, and the MCP protocol that Claude Code speaks. Q1 of step 1 announced this ADR.

### 1.3 Scope and non-scope

Covers packages that are built into Werf. git and Claude Code are programs that Werf starts, not packages.

## 2. Capability context

| Capability | Description | Related process steps | Importance | Domains affected |
|---|---|---|---|---|
| Terminal | screen, keys and paste for zsh and `claude` | FLOW.05, FLOW.17 | critical | application |
| MCP | tools for a Claude session | FLOW.17 | critical | application, security |
| Zip | list and unpack | FLOW.12 | medium | application |
| Markdown, code | rendered and coloured preview | FLOW.04 | medium | application |

## 3. Decision drivers

Licence that fits publishing under MIT, a release in the last 12 months (REUSE-08), few further packages, and Swift 6.

### 3.1 Governance check

The architect (Barry) decides; it concerns one personal app.

## 4. Considered options

Facts read from the public repositories on 23 Dec 2026.

| Capability | Proposed | Licence | Last release | Alternative |
|---|---|---|---|---|
| Terminal | SwiftTerm | MIT | 1.99.6, 8 Dec 2026; 1.21.0 in the 1.x line, 1 Dec 2026 | build one: far too large |
| MCP | MCP Swift SDK (official) | moving from MIT to Apache 2.0 | 1.0.0, 16 Dec 2026 | write the few messages by hand: less code from others, against REUSE-04 |
| Zip | ZIPFoundation | MIT | 0.9.21, 21 Nov 2026 | start `unzip`: text output to read, one process per item |
| Markdown | swift-markdown | Apache 2.0 | 0.9.0, 21 Sep 2026 | show it in a web view: more memory, and web content to guard |
| Code colours | HighlightSwift | MIT | 1.2.0, 20 Nov 2026 | Highlightr: last release June 2025, too old for REUSE-08 |

Option B for all: no packages. Then the terminal (WRF-R13) falls away or becomes the largest part of the project.

## 6. Outcome

### 6.1 Decision

Decided: adopt the five, each behind one type of Werf's own, pinned to an exact version. SwiftTerm: its documentation now describes version 2.0, and the 1.99 numbers look like its forerunner. Phase 0 picked **1.21.0** (23 Dec 2026): Claude Code works well in it. 1.99.6 has a different interface that is still moving towards 2.0; the test window did not build with it without changes, and it was not tried further.

### 6.2 Justification

Each replaces work that is not what Werf is for. Apache 2.0 code may be used in a project under MIT when its notice is kept.

### 6.3 Consequences

- Not checked yet: known vulnerabilities, building in Swift 6 mode for macOS 27, memory of SwiftTerm over 7 days, VoiceOver in SwiftTerm, and what HighlightSwift uses inside.
- SwiftTerm 1.21.0 needs Apple's separate Metal tools in the normal build. Install them, or leave that part out: decided at the start of step 5.
- The MCP Swift SDK brings further packages, among them swift-nio and swift-crypto. They are only in WerfLink, not in the app.
- Every version goes into REUSE.md and the dependency scan (NAT-14, OWT-A03). A package that fails a check is replaced behind its own type.

### 6.4 Change to the baseline

| STANDARDS.md entry | Before | After |
|---|---|---|
| STD-09 | Swift 6, SwiftUI with AppKit, Quick Look | the same, plus the five packages of ADR-002 |

## 7. Related initiatives

None.

## 8. Approval

| Role | Decision | Date |
|---|---|---|
| owner of the baseline entry | Barry: accepted (A10) | 2026-12-23 |
| architect | Barry: the same answer | 2026-12-23 |
