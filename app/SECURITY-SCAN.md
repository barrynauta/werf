# Security scan

## Run 6 (29 December 2026)

Trivy 0.76.2, database of 29 December 2026, `trivy fs --scanners vuln,secret,misconfig --skip-dirs .build --skip-dirs 'plugins/*/.build' .`

| | Before (run 5) | After |
|---|---|---|
| Packages read from `Package.resolved` | 15 | 15 |
| CRITICAL, HIGH | 0 | 0 |
| MEDIUM, LOW, UNKNOWN | 0 | 0 |
| Secrets | 0 | 0 |
| Wrong settings | 0 | 0 |

"Before" is the number that run 5 wrote down. `Package.resolved` did not change since, and the scan with the database of today gives the same. Nothing had to be fixed. The plugins bring no package.

New in this run, and looked at by hand:

| Part | Why it is safe enough |
|---|---|
| Programs of others, started by Werf | Only after the yes of a person for exactly these files. The files are read again before each call |
| What a contained plugin can do | macOS refuses the rest. A probe tries more than 25 things: files, names, network, other programs, the clipboard, Apple Events. Each rule of the profile was taken away once, and the probe then got through |
| What an open plugin can do | It can read what the user can, and use the network. The approval screen says so in plain words. It cannot write in other folders, and does not get Werf's own access to protected folders |
| What a plugin answers | Fixed forms with limits. Text is never drawn as HTML, and a picture only from data. A plan is checked as one of a session, and waits for the user's Enter |
| A yes from another program | `plugins.json` alone counts for nothing. A program with the rights of the user can still change both files of Werf. It is a barrier and no lock (ARCHITECTURE 9.1) |
| `sandbox-exec` is deprecated by Apple | It works on macOS 27. Werf tries it at each start; without it no plugin starts |

Two faults from before were found and fixed on the way:

- **A file could type at the prompt** (US-44/AC13). Shown with `cat`, it could ask the terminal something, and the answer stood at the next prompt. No Enter was typed, but text that the user had not written was there. The terminal now answers only a program that reads the keys itself.
- **The first start asked for the media library.** Werf read the size of Music, Movies and Pictures.

**For a person:** the check S32, two hours of trying to get out of the box. The profiles are in `plugins/test-host/profiles`, the reasons in `plugins/protocol/README.md`, the probe in `Tests/plugin/main.swift` and its tests in `PluginProfileTests`.

No entitlement was added. `codesign -d --entitlements` shows none for the apps and for WerfLink.

## Run 5 (27 December 2026)

Trivy 0.76.2, database of 26 December 2026, `trivy fs --scanners vuln,secret,misconfig --skip-dirs .build .`, on the package before run 5 and at its end.

| | Before | After |
|---|---|---|
| Packages read from `Package.resolved` | 14 | 15 |
| CRITICAL, HIGH | 0 | 0 |
| MEDIUM, LOW, UNKNOWN | 0 | 0 |
| Secrets | 0 | 0 |
| Wrong settings | 0 | 0 |

Nothing had to be fixed. The new package is ZIPFoundation 0.9.21.

New in this run, and looked at by hand:

| Part | Why it is safe enough |
|---|---|
| Zips from others | Werf reads the directory of the zip itself before the package sees it. Names, links, sizes and protected items follow the rules of 6.8. A test makes every byte of a small zip wrong in turn: always an answer, never a crash |
| Programs that come out of a zip | They keep the download mark of the zip, so macOS checks them before they start |
| git, started by Werf | Only the one of Apple's tools or of Homebrew. The options against programs of a repository are in one place, `GitCall`. A test has a repository with a file monitor, a hook and a filter: none started. Another has a repository that says a part of it is elsewhere, reached by ssh, by a program or by a path (run 5b): none started and nothing fetched |
| The environment of git | Without anything that starts with `GIT_`, so no setting of a shell sends it elsewhere |
| "Make the Same" | It can move many items to the Trash. The source is read again before each one |

No entitlement was added. `codesign -d --entitlements` shows none for the apps and for WerfLink.

## Run 4 (26 December 2026)

Trivy 0.76.2, `trivy fs --scanners vuln,secret,misconfig --skip-dirs .build .`, on the package before run 4 and at its end.

| | Before | After |
|---|---|---|
| Packages read from `Package.resolved` | 11 | 14 |
| CRITICAL, HIGH | 0 | 0 |
| MEDIUM, LOW, UNKNOWN | 0 | 0 |
| Secrets | 0 | 0 |
| Wrong settings | 0 | 0 |

Nothing had to be fixed. New packages: swift-markdown 0.9.0 with swift-cmark 0.9.0, and HighlightSwift 1.2.0.

New in this run, and looked at by hand:

| Part | Why it is safe enough |
|---|---|
| highlight.js, inside HighlightSwift | Trivy does not look into it. It runs in JavaScriptCore, gets the text of a file and gives back colours. It has no network, no files and no web page |
| Previews of files from others | Kinds that can point to a server are drawn by Werf. A server that counts got no connection from any kind |
| Links in Markdown | http and https open in the browser after a click. Anything else is only shown in the pane, and never starts |
| "Open All" | An item that another program put in `workspaces.json` never opens without a yes that names it |

No entitlement was added.

## Run 3 (25 December 2026)

The same command, Trivy 0.76.2, on the package before run 3 and at its end.

| | Before | After |
|---|---|---|
| Packages read from `Package.resolved` | 1 | 11 |
| CRITICAL, HIGH | 0 | 0 |
| MEDIUM, LOW, UNKNOWN | 0 | 0 |
| Secrets | 0 | 0 |
| Wrong settings | 0 | 0 |

Nothing had to be fixed.

New in this run, and looked at by hand:

| Part | Why it is safe enough |
|---|---|
| `WerfLink`, a second program in both bundles and in the plugin | Same certificate, hardened runtime, no entitlement. It speaks only with the socket of Werf, stdin and stdout |
| The socket `state/link.sock` | In a folder with rights 0700, itself 0600. Werf checks for each connection which program is behind it (6.4) |
| `responsibility_spawnattrs_setdisclaim` | A call of macOS that Apple does not document. It makes a shell answer for itself to macOS, so it does not get Werf's Full Disk Access (AD-16). When macOS does not have it any more, no shell starts and the tab says so |
| Shells and Claude Code in tabs | They run with the rights of the user, as in any terminal. Their environment is a short list, without what started Werf |
| "Connect Claude" | Runs two commands of Claude Code, which it shows first. In this run only against the stand-in |

`swift-nio` and `swift-crypto` are linked in WerfLink by the MCP SDK. WerfLink opens no network connection.

## Run 2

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

None, in all programs, also in WerfLink. All are signed with the hardened runtime and none of its exceptions.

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
