# Security scan around the fix round

## Fix round (step 55)

- before the fix round: Semgrep 61 (ERROR 14, MEDIUM 6, WARNING 41); secrets 2264; Opengrep 44 (observed)
- after it: Semgrep 62 (ERROR 14, MEDIUM 6, WARNING 42); secrets 2261; Opengrep 44 (observed)
- New findings: 1; findings gone: 3

| New | Tool | Rule | Severity | File | Line |
|---|---|---|---|---|---|
| new | gitleaks | generic-api-key | SECRET | .build/plugins/cache/SwiftTermBuildInfoPlugin-state.json | 54 |

