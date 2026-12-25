# Security scan (Semgrep, gitleaks)

Engine scan of build/work, 2026-12-24T12:44:27. An observed check: new findings are reported and never decide. Rule sets: p/owasp-top-ten, p/java, p/typescript

Final build: Semgrep 5 (ERROR 1, MEDIUM 1, WARNING 3); secrets 2; Opengrep 0 (observed)

## Compared with the baseline run werf-werf-run2

- the baseline run werf-werf-run2: Semgrep 5 (ERROR 1, MEDIUM 1, WARNING 3); secrets 0; Opengrep 0 (observed)
- final build: Semgrep 5 (ERROR 1, MEDIUM 1, WARNING 3); secrets 2; Opengrep 0 (observed)
- New findings: 2; findings gone: 0

| New | Tool | Rule | Severity | File | Line |
|---|---|---|---|---|---|
| new | gitleaks | generic-api-key | SECRET | .build/plugins/cache/GenerateDoccReference-state.json | 57 |
| new | gitleaks | generic-api-key | SECRET | .build/plugins/cache/GenerateManual-state.json | 57 |

## SonarQube Community Edition

Sonar quality gate OK: 1 bugs, 0 vulnerabilities, 0 security hotspots, 0 code smells, 0.0 % duplicated lines. Details: report/security/sonar/sonar.md

