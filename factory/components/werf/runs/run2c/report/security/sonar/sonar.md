# SonarQube Community Edition

Project key `werf-werf-run2c`, 2026-12-25T14:19:55, local container, 24 s. An observed check: it reports and never decides.

- Quality gate (Sonar way): OK
- Lines of code: 1864
- Reliability D: 1 bugs
- Security A: 0 vulnerabilities, 0 security hotspots to review
- Maintainability A: 0 code smells
- Duplicated lines: 0.0 %
- Java compiled classes: none found, Java scanned from sources only (fewer rules)

Bugs, vulnerabilities and blocker or critical issues (first 30):

| Type | Severity | File | Line | Rule | Message |
|---|---|---|---|---|---|
| BUG | CRITICAL | Tests/app/smoke.py | 9 | python:S5779 | Don't use assert inside a try-except that catches AssertionError. |
