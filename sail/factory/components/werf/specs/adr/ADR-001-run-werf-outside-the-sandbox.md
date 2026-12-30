# ADR-001: Run Werf outside the App Sandbox

## 1. Context and scope

### 1.1 Metadata

| Field | Value |
|---|---|
| Id | ADR-001 |
| Title | Run Werf outside the App Sandbox, with the hardened runtime |
| Author(s) | Claude, for the architect |
| Date | 2026-12-23 |
| Status | Accepted (Barry, 23 Dec 2026) |
| Baseline entries affected | rule NAT-10 (deviate: the sandbox and the security-scoped bookmark); STD-08 unchanged |
| Scope | one process: Werf |
| Related process steps and requirements | FLOW.01, FLOW.03, FLOW.05, FLOW.13; WRF-R13, WRF-R16, WRF-R23, WRF-R43, WRF-R54 |
| Related non-functional requirements | WRF-R50, WRF-R52, WRF-R53 |

### 1.2 Problem statement and context

NAT-10 asks the app to run sandboxed, with folder access from the user's choice per folder. A file manager must browse and change all folders the user can reach, and its terminal must run any program. A program started by a sandboxed app inherits the sandbox. Validation round 1 of step 1 found that the requirements and the rule cannot both be met.

### 1.3 Scope and non-scope

Covers the Werf app only. The hardened runtime stays. Other apps made with this method keep NAT-10 as it is.

## 2. Capability context

| Capability | Description | Related process steps | Importance | Domains affected |
|---|---|---|---|---|
| Browse and change all folders | everything the user can reach, without picking folders one by one | FLOW.01, FLOW.03 | critical | application, security |
| Terminal | a real shell, and `claude`, in a tab | FLOW.05 | critical | application, security |
| Other programs | git status, external terminals, plugins | FLOW.01, FLOW.05, FLOW.13 | high | application, security |

## 3. Decision drivers

| Driver | What is assessed | Evidence |
|---|---|---|
| Functional coverage | the three capabilities | outside the sandbox: all; inside: the terminal and free browsing fail |
| Security | what a compromised app could reach | outside: all files of the user, as the terminal does anyway; limited by the hardened runtime, plugin approval (WRF-R23) and the rules of 6.3 |
| Cost | one person, personal app | no extra process or contract |

### 3.1 Governance check

The architect (Barry) decides. The app has local signing and no App Store (STD-08), where the sandbox is required.

## 4. Considered options

- A. Outside the App Sandbox, with the hardened runtime.
- B. Sandboxed, with an unsandboxed helper process for files and the terminal. The helper has the same reach, so little is gained, and it adds a process and a contract.
- C. Sandboxed, with folders picked by the user. Fails WRF-R13 and WRF-R54.

## 6. Outcome

### 6.1 Decision

Accepted: option A.

### 6.2 Justification

It is the only option that meets the requirements without a second process. Quadrant made the same choice for its app (its ADR-001).

### 6.3 Consequences

- macOS no longer limits what Werf can reach, so Werf must do it: outside commands, files and plugins are treated as untrusted (WRF-R52), no file is lost silently (STD-14), nothing leaves the Mac without the user's action (WRF-R53). (Added 23 Dec 2026: plugins are postponed (D4), so WRF-R23 and FLOW.13 no longer exist. Claude sessions (WRF-R83) are now the outside party to limit.)
- Tests run on test folders only, never on real files (STD-10).
- The user grants Full Disk Access once; without it Werf browses what is allowed (Q22). (Added 23 Dec 2026, validation round 2: a program in a Werf terminal, such as `claude`, may get this access too; step 2 tests it.)

### 6.4 Change to the baseline

| Entry | Before | After |
|---|---|---|
| NAT-10 (rule) | the app runs sandboxed; folder access by the user's choice, kept with a security-scoped bookmark | Werf runs outside the sandbox with the hardened runtime; folder access through Full Disk Access |

Carried as decision D1 in DECISIONS.md, through `rules-own.json` into RULES.md; applies from step 2 on.

## 7. Related initiatives

Quadrant, ADR-001 (21 Dec 2026): the same deviation.

## 8. Approval

| Role | Decision | Date |
|---|---|---|
| owner of the baseline entry | Barry: approved, the sandbox rule does not apply to Werf | 2026-12-23 |
| architect | Barry: the same answer | 2026-12-23 |
