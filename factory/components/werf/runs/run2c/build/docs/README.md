# Werf

Werf is a file manager for the Mac with two panes. Run 1 built the part that changes files. Run 2 adds the app on top of it.

## Start

You need macOS 27 and Xcode 27.3 (Swift 6.4), and the certificate "Barry Local Code Signing" in the Keychain.

```sh
./stack.sh up      # builds, signs and places everything in build/
open build/Werf.app
```

| In `build/` | Is |
|---|---|
| `Werf.app` | the app for every day |
| `WerfTest.app` | the same app for tests: it lives in one test folder and never touches your files |
| `werfcore-test` | the core without a window, for tests |

- The first build fetches one package from GitHub. Later builds need no network.
- macOS can ask once whether `codesign` may use the key. Choose Always Allow. After a minute without an answer `stack.sh` stops and says so.
- What did not change is not built or signed again.
- `./stack.sh down` stops the apps of this folder, if they run. `./stack.sh images` prints nothing, for no container is used.

## First use

Werf opens with your home folder at the left and Downloads at the right. It asks nothing and needs no file made first. It tells you once that Full Disk Access shows more. You can work without it.

| Key | Does |
|---|---|
| Tab | the other pane |
| F5, F6 | copy or move to the other pane |
| ⌘K, or just type | the one bar: filter, `/` for a folder, `>` for a command |
| Space | Quick Look |
| ⌘Z | undo |
| ⌥⌘Z | recent moves |
| ⌘, | settings, with every key |

## Your data

| Folder | Holds |
|---|---|
| `~/.config/werf` | settings, places, favorites, tabs. Copy this folder to keep them safe. |
| `~/Library/Application Support/Werf` | the journal, recent moves and the log, for this Mac only |

## Test

```sh
./smoke.sh                          # the tool, and the app for a few seconds
swift test --enable-code-coverage   # under two minutes; mounts small disk images
python3 -B Tests/app/run.py         # the app, story by story; needs the screen, the keyboard and the pointer

# The same stories without the screen, see TESTING.md
swift build --product werf-stage && WERF_STAGE=1 python3 -B Tests/app/run.py
```

## More

| File | About |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | the parts, and the way of a file change |
| [CLI.md](CLI.md) | `werfcore-test`: every command, line and exit code |
| [FILES.md](FILES.md) | the files that Werf writes |
| [TESTING.md](TESTING.md) | the test seams, WerfTest.app, and what each suite proves |
| [../TRACEABILITY.md](../TRACEABILITY.md) | criteria and decisions, with code and tests |
| [../QUALITY.md](../QUALITY.md) | the quality targets, measured |
| [../EXTEND-NOTES.md](../EXTEND-NOTES.md) | what run 2 changed in the parts of run 1 |
| [../DEVIATIONS.md](../DEVIATIONS.md) | where the build differs from the specs or fills a gap |
