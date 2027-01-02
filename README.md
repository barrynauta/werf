# Werf

[![License](https://img.shields.io/github/license/barrynauta/werf)](LICENSE) ![Platform](https://img.shields.io/badge/platform-macOS%2026%2B-lightgrey?logo=apple) ![Swift](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)

<p align="center"><img src="docs/logo.png" alt="Werf logo: a yellow duckling with a safety helmet next to a wooden boat that carries two blue folders" width="320"></p>

A small dual-pane file manager for macOS, built for my own use.

The source code is in [app/](app/docs/README.md) and the acceptance tests are in [tests/](tests/README.md). Werf is built from specifications with [SAIL](https://github.com/barrynauta/sail): what that is, how it went and all its documents are in [sail/](sail/README.md).

*Werf* is Dutch for shipyard, the place where boats are built. Say it like "wurf", which rhymes with "surf". It sits next to [Paddle](https://github.com/barrynauta/paddle), [Quack](https://github.com/barrynauta/quack) and SAIL: Nauta is Latin for sailor.

## Screenshots

The files in these pictures are made up.

<img src="app/Tests/pictures/icons-and-filmstrip.png" alt="Werf: a sidebar with a wooden boat and a barrel for the Trash, a pane with pictures as icons, a pane with a list, and below them a terminal and a preview with a filmstrip" width="900">

<table>
  <tr>
    <td width="50%"><img src="app/Tests/pictures/plan-of-a-session.png" alt="A Claude session proposes to move three files: they are struck through at the left and stand as ghost files at the right, with the button Make it real"></td>
    <td width="50%"><img src="app/Tests/pictures/compare.png" alt="Two folders compared: marks on the divider show what is only on one side and what differs"></td>
  </tr>
  <tr>
    <td><b>Claude proposes, you decide</b>: a plan stands as ghost files until you make it real.</td>
    <td><b>Compare</b>: marks between two folders show what is missing or different.</td>
  </tr>
  <tr>
    <td><img src="app/Tests/pictures/lower-three-panes.png" alt="Three panes at the bottom: a terminal, a preview and the information of a folder"></td>
    <td><img src="app/Tests/pictures/theme-night.png" alt="The theme Night Shift, in black and orange, with a Markdown file in the preview"></td>
  </tr>
  <tr>
    <td><b>The lower area</b>: up to three panes for terminals, Claude, the preview and the facts of a file.</td>
    <td><b>Themes</b>: Harbour, System, Night Shift (here) and Drydock.</td>
  </tr>
</table>

## What it does

<img src="docs/workspaces.png" alt="Workspaces icon: a wooden desk with a lamp, a plant, a desk pad and a letter tray, on a sandy base" width="110" align="right">

- **Two panes** with tabs, a sidebar, folder sizes, and a view as icons, list or columns. A folder can show the files of all its subfolders in one list, and the second pane can follow your selection. One bar filters, goes to a folder or runs a command.
- **The boat**: collect files from several folders on it, then move or copy them together.
- **Safe changes**: copying, moving, renaming and the Trash can be undone, and Werf picks up unfinished work after a crash.
- **Previews** of pictures, PDF, Markdown, code, web pages and mail. A preview never loads anything from the internet.
- **A terminal** below the panes, in the folder you are in.
- **Claude Code next to your files**: a session can look at what you see and propose a plan. Only you can make it real. What a session changed itself can be put back. For that Werf keeps the version from before a change for up to 7 days, **also of files with secrets such as `.env`**. These copies stay on your Mac, in `~/Library/Application Support/Werf/versions`, which only your account can open.
- **Two folders** compared, and made the same after you have seen the plan.
- **Zip files** open like folders. **Git** states stand in a column; Werf only reads them.
- **Finder tags**, groups, cloud files, and marks for what changed since your last visit.
- **Plugins** for actions, columns, previews and the sidebar. Each runs in a sandbox and starts only after your yes. Four are in this repository: Rename by Pattern, PDF Merge and Split, Note Facts and qmd Search. See [app/plugins/](app/plugins/README.md).
- **Workspaces**: a pair of folders with pinned files, apps, web pages, terminals and Claude sessions, kept together for one job. One key brings them all back.

Claude Code is optional. Without it the rest works the same.

## Install it

Werf runs on a Mac with Apple silicon and macOS 26 or later. There is no download yet. When you have a Werf from someone, the [guide](docs/GUIDE.md) leads you through the first start, also past the warning of macOS.

## Build it

You need Xcode 27.3, which is what Werf is built with, and a code signing certificate in your Keychain. An older Xcode does not work: 26.6 stops on the code. The app that you build runs from macOS 26.

```sh
cd app
./stack.sh up          # about three minutes the first time
open build/Werf.app
```

`stack.sh` signs with a certificate named "Barry Local Code Signing", which is mine. To use your own, change `identity` at the top of `stack.sh`. I have not tried a build with another certificate.

Werf runs outside Apple's App Sandbox, because a file manager must reach your files ([why](sail/adr/ADR-001-run-werf-outside-the-sandbox.md)). It works without Full Disk Access, but then shows less. **It moves and deletes real files and is young: keep a backup.**

The keys, the settings and where Werf keeps its data are in [app/docs/](app/docs/README.md).

## Known issues

- One old scenario about very large selections measures time and is not steady on a busy Mac.
- The plugin qmd Search is tested with a stand-in, not yet with the real qmd.
- A named pipe or socket that is made while its folder is open shows only after the next change there.

More is in [DEVIATIONS.md](app/DEVIATIONS.md).

## Why

[Path Finder](https://cocoatech.io/) has more features than I use, and after about two days of running it stops responding. Its memory grows while I use it and hardly comes down again, which looks like a memory leak. That is the most likely cause.

Measured with the version I used, 26.1.10 (build 2669), on macOS 27.2.1: one run without a restart, a reading every 10 minutes, 22 to 25 Dec 2026.

| Running for | Memory |
|---|---|
| 10 minutes | 157 MB |
| 6 hours | 467 MB |
| 12 hours | 666 MB |
| 21 hours, after a quiet night | 724 MB |
| 27 hours | 1,653 MB |
| 36 hours | 2,396 MB |
| 73 hours, the end | 2,194 MB |

After a day and a half it stayed between about 2.2 and 2.4 GB. This is one Mac and one way of working, so your numbers can differ. "Memory" is the memory footprint that macOS reports.

## Ground rules

- Path Finder and ForkLift are studied by how they behave only: no decompiling, and none of their code, assets or names.
- The command-line tool `werf` already exists (a Kubernetes delivery tool, CNCF). Werf the app gets no command-line tool of that name.

## How it was made

Werf was specified first and then built from the specifications by AI agents, in phases; later small changes were made by hand with Claude Code. I decide every open question. The specifications, the decisions, the reviews and the build runs are in [sail/](sail/README.md), with [ideas for later](sail/docs/later-ideas.md) and the [security review](sail/docs/security-review-2026-12-29.md).
