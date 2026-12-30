# Security scan (Semgrep, gitleaks)

Engine scan of build/work, 2026-12-26T03:42:41. An observed check: new findings are reported and never decide. Rule sets: p/owasp-top-ten, p/java, p/typescript

Final build: Semgrep 62 (ERROR 14, MEDIUM 6, WARNING 42); secrets 2260; Opengrep 44 (observed)

## Compared with before the fix round of this run

- before the fix round of this run: Semgrep 61 (ERROR 14, MEDIUM 6, WARNING 41); secrets 2264; Opengrep 44 (observed)
- final build: Semgrep 62 (ERROR 14, MEDIUM 6, WARNING 42); secrets 2260; Opengrep 44 (observed)
- New findings: 0; findings gone: 3

## SonarQube Community Edition

Sonar quality gate OK: 1 bugs, 0 vulnerabilities, 0 security hotspots, 0 code smells, 0.0 % duplicated lines. Details: report/security/sonar/sonar.md

