# Werf

Werf is a file manager for the Mac with two panes. Under them are a terminal and Claude, who can propose changes but not make them. Run 1 built the part that changes files, run 2 the app, run 3 the boat, the lower area and the work with Claude, run 4 previews, icons and columns, tags, workspaces and themes, run 5 compare, zip files, git and the marks for changes, run 6 plugins.

## Start

Werf runs from macOS 26. To build it you need Xcode 27.3 (Swift 6.4; Xcode 26.6 does not build it), and the certificate "Barry Local Code Signing" in the Keychain.

```sh
./stack.sh up      # builds, signs and places everything in build/
open build/Werf.app
```

| In `build/` | Is |
|---|---|
| `Werf.app` | the app for every day |
| `WerfTest.app` | the same app for tests: it lives in one test folder and never touches your files |
| `werfcore-test` | the core without a window, for tests |

- The first build fetches the packages of REUSE.md from GitHub and takes about three minutes. Later builds need no network.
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
| ⌘B | put the selection on the boat |
| ⇧⌘P | the preview area |
| ⌘1, ⌘2, ⌘3 | icons, list, columns |
| ⌘I | the Info tab |
| ⌘↓ | open; a zip opens like a folder |
| ⌥1, ⌥2, ⌥3 held | the lenses Size, Age and Git |
| ⌃⌘1 to ⌃⌘9 | open a workspace, with its folders, terminals and Claude sessions |
| ⌘J | the lower area with a terminal |
| ⌥⌘J | a new Claude tab |
| ⌥⌘Z | recent moves |
| ⌘, | settings, with every key |

## Claude

A Claude tab in Werf can see Werf at once. A session in another app can too, after "Connect Claude" in the settings, and it asks you first. Claude shows a plan as ghost files, and only your own Enter makes it real. "What Changed" lists what a session did, and puts it back.

You need Claude Code for this. Without it the rest of Werf works the same.

## Two folders, zips and git

- When two folders look alike, "Compare" stands on the divider. The marks say what is only here and what differs, by name, size and date. A click on a mark copies that item.
- "Make the Same" brings one folder up to date from the other, also in its subfolders. You see the plan first. Extra items stay, unless you switch on the Trash for them. Cmd-Z takes everything back.
- A double click on a zip shows what is in it. You can look and copy out, and nothing changes the zip. "Unzip" makes a new folder. A setting gives the double click back to macOS.
- The column Git and its lens say what changed in a repository. Werf only asks git. It never changes the repository, and no program that the repository names is started.

## Plugins

A plugin adds actions, columns, previews or a section in the sidebar. Four come with this repository: Rename by Pattern, PDF Merge and Split, Note Facts and qmd Search. They are not in the app. `./stack.sh up` builds them too.

```sh
plugins/rename-pattern/install.sh ~/Library/Application\ Support/Werf/plugins
```

- Open the tab Plugins in the settings. It says what a plugin sees and can do, and nothing starts before your yes.
- An action never changes a file itself. It shows ghost files, and your Enter makes them real. Cmd-Z takes everything back.
- When `plugin.json`, the program of a plugin or its runtime changes, Werf asks again. It does not look at other files in the folder of the plugin. One that goes wrong three times in ten minutes is switched off.
- [../plugins/README.md](../plugins/README.md) says how to write one.

## Previews never connect

Werf draws Markdown, code, SVG, web pages and mail itself. Nothing in such a file can load something from the internet. A file that is only online comes in by itself only when it is small, and the settings hold the limits.

## Your data

| Folder | Holds |
|---|---|
| `~/.config/werf` | settings, places, favorites, tabs, the boat, workspaces, your own picture. Copy this folder to keep them safe. |
| `~/Library/Application Support/Werf` | the journal, recent moves, the log, the versions from before a change of Claude, and your plugins, for this Mac only |

## Test

```sh
./smoke.sh                          # the tool, and the app for a few seconds
swift test --enable-code-coverage   # about two minutes; mounts small disk images
python3 -B Tests/app/run.py         # the app, story by story; needs the screen, the keyboard and the pointer

# The same stories without the screen, see TESTING.md
swift build --product werf-stage && WERF_STAGE=1 python3 -B Tests/app/run.py

plugins/rename-pattern/test.sh      # one plugin with its own tests, without Werf
```

## More

| File | About |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | the parts, and the way of a file change |
| [CLI.md](CLI.md) | `werfcore-test`: every command, line and exit code |
| [FILES.md](FILES.md) | the files that Werf writes |
| [TESTING.md](TESTING.md) | the test seams, WerfTest.app, and what each suite proves |
| [../plugins/README.md](../plugins/README.md) | the four plugins, and how to write one |
| [../TRACEABILITY.md](../TRACEABILITY.md) | criteria and decisions, with code and tests |
| [../QUALITY.md](../QUALITY.md) | the quality targets, measured |
| [../EXTEND-NOTES.md](../EXTEND-NOTES.md) | what each run changed in the parts of the runs before |
| [../DEVIATIONS.md](../DEVIATIONS.md) | where the build differs from the specs or fills a gap |
