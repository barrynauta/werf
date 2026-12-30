# Security scan (Semgrep, gitleaks)

Engine scan of build/work, 2026-12-25T14:19:55. An observed check: new findings are reported and never decide. Rule sets: p/owasp-top-ten, p/java, p/typescript

Final build: Semgrep 5 (ERROR 1, MEDIUM 1, WARNING 3); secrets 8; Opengrep 0 (observed)

## Compared with the baseline run werf-werf-run2b

- the baseline run werf-werf-run2b: Semgrep 5 (ERROR 1, MEDIUM 1, WARNING 3); secrets 2; Opengrep 0 (observed)
- final build: Semgrep 5 (ERROR 1, MEDIUM 1, WARNING 3); secrets 8; Opengrep 0 (observed)
- New findings: 4; findings gone: 0

| New | Tool | Rule | Severity | File | Line |
|---|---|---|---|---|---|
| new | gitleaks | gcp-api-key | SECRET | .build/plugins/cache/GenerateDoccReference-state.json | 66 |
| new | gitleaks | gitlab-feed-token | SECRET | .build/plugins/cache/GenerateDoccReference-state.json | 68 |
| new | gitleaks | gcp-api-key | SECRET | .build/plugins/cache/GenerateManual-state.json | 66 |
| new | gitleaks | gitlab-feed-token | SECRET | .build/plugins/cache/GenerateManual-state.json | 68 |

## SonarQube Community Edition

Sonar quality gate OK: 1 bugs, 0 vulnerabilities, 0 security hotspots, 0 code smells, 0.0 % duplicated lines. Details: report/security/sonar/sonar.md

