# Security scan

Trivy 0.76.2, database of 23 December 2026, on this folder without `.build` and `build`:

```sh
trivy fs --scanners vuln,secret,misconfig,license --skip-dirs .build,build .
```

| | Before | After |
|---|---|---|
| Packages read from `Package.resolved` | 1 (swift-argument-parser 1.8.2) | 1 |
| CRITICAL | 0 | 0 |
| HIGH | 0 | 0 |
| MEDIUM, LOW, UNKNOWN | 0 | 0 |
| Secrets | 0 | 0 |
| Wrong settings | 0 | 0 |

Nothing had to be fixed, so before and after are the same. No HIGH or CRITICAL finding is left. Trivy gave no licence for the package; its licence file says Apache 2.0.

What this scan does not see: faults in our own Swift code, and faults in macOS or the Swift toolchain.

## Entitlements

None. The program is not sandboxed and asks for no special right. It uses the rights of the user who starts it, and it stays inside `--root`. The build does not sign it for distribution (not needed in run 1).

## Found by our own tests, and fixed

- The state folder itself was readable by others (0755). It is 0700 now.
- A lock that could not be taken closed its file twice. That could have closed another file.
- A copy lost the time and the source in the download mark of macOS. The mark goes over whole now.
