# Security scan around the fix round

## Fix round (step 55)

- before the fix round: Semgrep 3 (MEDIUM 1, WARNING 2); secrets 0; Opengrep 0 (observed)
- after it: Semgrep 3 (MEDIUM 1, WARNING 2); secrets 2; Opengrep 0 (observed)
- New findings: 2; findings gone: 0

| New | Tool | Rule | Severity | File | Line |
|---|---|---|---|---|---|
| new | gitleaks | generic-api-key | SECRET | .build/plugins/cache/GenerateDoccReference-state.json | 57 |
| new | gitleaks | generic-api-key | SECRET | .build/plugins/cache/GenerateManual-state.json | 57 |

