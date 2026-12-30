# SonarQube Community Edition

Project key `werf-werf-run6`, 2026-12-30T09:02:21, local container, 155 s. An observed check: it reports and never decides.

- Quality gate (Sonar way): OK
- Lines of code: 7248
- Reliability D: 2 bugs
- Security C: 2 vulnerabilities, 0 security hotspots to review
- Maintainability A: 0 code smells
- Duplicated lines: 0.0 %
- Java compiled classes: none found, Java scanned from sources only (fewer rules)

Bugs, vulnerabilities and blocker or critical issues (first 30):

| Type | Severity | File | Line | Rule | Message |
|---|---|---|---|---|---|
| VULNERABILITY | MINOR | .build/checkouts/swift-cmark/tools/Dockerfile | 1 | docker:S6471 | The "debian" image runs with "root" as the default user. Make sure it is safe here. |
| VULNERABILITY | MAJOR | Tests/app/plugins.py | 244 | text:S6389 | This line contains a bidirectional character in column 35. Make sure that using bidirectional characters is safe here. |
| BUG | CRITICAL | Tests/app/smoke.py | 10 | python:S5779 | Don't use assert inside a try-except that catches AssertionError. |
| BUG | CRITICAL | Tests/app/smoke.py | 84 | python:S5779 | Don't use assert inside a try-except that catches AssertionError. |
