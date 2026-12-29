# Security scan around the fix round

## Fix round (step 55)

- before the fix round: Semgrep 69 (ERROR 14, MEDIUM 6, WARNING 49); secrets 2260; Opengrep 44 (observed)
- after it: Semgrep 69 (ERROR 14, MEDIUM 6, WARNING 49); secrets 2261; Opengrep 44 (observed)
- New findings: 1; findings gone: 0

| New | Tool | Rule | Severity | File | Line |
|---|---|---|---|---|---|
| new | gitleaks | generic-api-key | SECRET | .build/plugins/cache/SwiftTermBuildInfoPlugin-state.json | 53 |

