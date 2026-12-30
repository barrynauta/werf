# Security scan

Trivy 0.76.2, database of 23 December 2026, on this folder without `.build` and `build`:

```sh
trivy fs --scanners vuln,secret,misconfig,license --skip-dirs .build,build .
```

Before is the package as run 1 left it. After is the end of run 2.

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

None, in all three programs. All are signed with the hardened runtime and none of its exceptions.

| Right | Asked | Reason |
|---|---|---|
| App Sandbox | no | D1: a file manager must reach every folder of the user |
| Network | no | Werf uses none |
| Library validation, JIT, unsigned memory | no exception | not needed |
| Texts for Desktop, Documents, Downloads, disks and cloud drives | in Info.plist | macOS shows them when Werf opens such a folder for the first time |

Full Disk Access is not asked for by the program. When macOS protects a folder, Werf says so and offers the button to the setting.

The signature is of a local certificate. The apps are not notarized, so they are for this Mac.

`check-release.sh` searches Werf.app for the names of the test build. It finds none.

## Found by our own tests in run 1, and fixed

- The state folder itself was readable by others (0755). It is 0700 now.
- A lock that could not be taken closed its file twice. That could have closed another file.
- A copy lost the time and the source in the download mark of macOS. The mark goes over whole now.
