# Werf

[![License](https://img.shields.io/github/license/barrynauta/werf)](LICENSE) ![Platform](https://img.shields.io/badge/platform-macOS%2027%2B-lightgrey?logo=apple) ![Swift](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)

<p align="center"><img src="docs/logo.png" alt="Werf logo: a yellow duckling with a safety helmet next to a wooden boat that carries two blue folders" width="320"></p>

A small dual-pane file manager for macOS, built for my own use.

The source code is in [app/](app/docs/README.md) and the acceptance tests are in [tests/](tests/README.md). Werf is built from specifications with [SAIL](https://github.com/barrynauta/sail): what that is, how it went and all its documents are in [sail/](sail/README.md).

*Werf* is Dutch for shipyard, the place where boats are built. Say it like "wurf", which rhymes with "surf". It sits next to [Paddle](https://github.com/barrynauta/paddle), [Quack](https://github.com/barrynauta/quack) and SAIL: Nauta is Latin for sailor.

## Why

[Path Finder](https://cocoatech.io/) has more features than I use, and after about two days of running it stops responding. It has a memory leak: its memory grows while I use it and hardly comes down again. That is the most likely cause.

Measured with the version I use, 26.1.10 (build 2669), on macOS 27.2.1: one run without a restart, a reading every 10 minutes.

| Running for | Memory |
|---|---|
| 10 minutes | 157 MB |
| 6 hours | 467 MB |
| 12 hours | 666 MB |
| 21 hours, after a quiet night | 724 MB |
| 27 hours | 1,653 MB |
| 31 hours | 2,013 MB |

This is one Mac and one way of working, so your numbers can differ. "Memory" is the memory footprint that macOS reports. The measurement runs until 25 Dec 2026.

ForkLift is the other candidate; Werf only makes sense for what neither does well.

## First wish list (27 Nov 2026)

It has grown into the [requirements](sail/01-requirements/REQUIREMENTS.md).

- Two panes side by side
- A drop stack: a place to collect files from several folders before moving or copying them
- Close integration with Warp (open a folder there, run a command on the selection)
- A list view that shows folder sizes
- Quick preview, with Markdown rendered

## Ground rules

- Path Finder and ForkLift are studied by how they behave only: no decompiling, and none of their code, assets or names.
- The command-line tool `werf` already exists (a Kubernetes delivery tool, CNCF). Werf the app gets no command-line tool of that name.

## Status

29 Dec 2026: four parts of the app are built and tested. The last one, with comparing folders, zip files and git, waits for the owner's own check. There is no download yet.

- The requirements, the architecture, the stories and the screens of the first version are approved, see [README-steps.md](sail/README-steps.md).
- The file manager is built: two panes, tabs, the sidebar, search, and copying, moving, renaming, the Trash, undo and recovery after a crash.
- The second part is built as well: a boat to collect files on, a terminal below the panes, and Claude Code sessions next to your files. A session can propose a plan that you see as ghost files before anything moves, and what a session changed can be put back. The tests use a stand-in for Claude Code; the owner uses it with real sessions.
- The third part adds a preview with a filmstrip, Markdown and code in colour, an Info tab, icons and columns, groups, Finder tags, cloud files that you can keep or remove, workspaces, and four themes.
- The fourth part compares two folders and can make them the same, opens zip files as folders, shows git states and words, and marks what changed since your last visit.
- Together they pass 705 of the 710 criteria in the test suite. One test fails, because it expects a wrong name; two criteria are for a person after all, and one is measured by the build itself. With those two, 24 criteria are for a person to check. See the [run journal](sail/factory/components/werf/RUN-JOURNAL.md).
- The code is in [app/](app/docs/README.md). Building it still needs the owner's own signing certificate. That changes with [Werf Practice](sail/docs/proposal-werf-practice.md), a version to try without risk for your files.
- Two weak spots of the first build are repaired: the undo of a copy or move no longer gets lost when the start disk is full, and Werf no longer quits without a question while it empties the Trash.
- A security review of 29 Dec 2026 found two medium weak spots in the connection to Claude Code: a session could claim a folder that you allowed for good, and another program could listen in when Werf is closed. Both are repaired in run 5c, with most of the low points; see the [review](sail/docs/security-review-2026-12-29.md).
- Next: the owner decides. Werf Practice is parked.

Still open: what the ForkLift trial shows to be missing.

## What it will look like

The clickable mock-up, as it was on 23 Dec 2026. All folders and files in it are made up; the first version of the app has fewer parts than this picture.

<img src="docs/mockup.png" alt="Mock-up of Werf: a sidebar with favorites, recent folders, cloud drives and Claude sessions, a wooden boat to drop files on, and two panes side by side with a project folder and its backup" width="900">

## Workspaces

<img src="docs/workspaces.png" alt="Workspaces icon: a wooden desk with a lamp, a plant, a desk pad and a letter tray, on a sandy base" width="160" align="right">

Built in the third part: a workspace keeps a pair of folders with pinned files, apps and web pages. Later it could also hold a terminal and a Claude tab. Apps such as [DockStacks](https://dockstacks.app) do a part of this on their own. In Werf it would sit next to the files.
