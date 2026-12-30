# 05-r3, verified

25 Dec 2026, Claude Code. All 18 gaps and 9 contradictions of [CONTRACT.md](CONTRACT.md) hold. They are worked into ARCHITECTURE.md 3.1, 3.2, 5.3 to 5.5, 5.7, 5.9, 6.4, 6.6, 6.7, 6.9 and 6.11 (D27). The formats that copy Claude Code were compared with the session files and commands of version 2.1.358 on this Mac (names of fields only) and with the documentation of its hooks.

Other than proposed:

| # | Chosen | Why |
|---|---|---|
| 6 | quoted paths, one form everywhere, and pasted only when the program has switched marked paste on | the same text is then harmless when it ends up in a shell |
| 12 | US-16 AC17 and AC25 go to a person | giving a macOS permission by a script in the test Mac is fragile; both ways passed in phase 0 |
| 15 | only the report `SessionStart` proves the start folder | a session file can be read long after the start, and an always allowed folder must not be guessed |
| B3 | a permission that was taken back stays refused until the session ends | else a Werf tab would get it back at its next call |
| B9 | changes are kept for refused sessions too | it protects the user's files and tells the session nothing |
