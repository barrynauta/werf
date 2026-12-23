# Werf

[![License](https://img.shields.io/github/license/barrynauta/werf)](LICENSE) ![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey?logo=apple) ![Swift](https://img.shields.io/badge/Swift-5.9-F05138?logo=swift&logoColor=white)

<p align="center"><img src="docs/logo.png" alt="Werf logo: a yellow duckling with a safety helmet next to a wooden boat that carries two blue folders" width="320"></p>

A small dual-pane file manager for macOS, built for my own use.

*Werf* is Dutch for shipyard, the place where boats are built. Say it like "wurf", which rhymes with "surf". It sits next to [Paddle](https://github.com/barrynauta/paddle), [Quack](https://github.com/barrynauta/quack) and SAIL: Nauta is Latin for sailor.

## Why

Path Finder has more features than I use, and after about two days of running it stops responding (a memory leak is suspected, not yet confirmed). ForkLift is the other candidate; Werf only makes sense for what neither does well.

## Wish list (27 Nov 2026, to be confirmed)

- Two panes side by side
- A drop stack: a place to collect files from several folders before moving or copying them
- Close integration with Warp (open a folder there, run a command on the selection)
- A list view that shows folder sizes
- Quick preview, with Markdown rendered

## Ground rules

- Path Finder and ForkLift are studied by how they behave only: no decompiling, and none of their code, assets or names.
- The command-line tool `werf` already exists (a Kubernetes delivery tool, CNCF). Werf the app gets no command-line tool of that name.

## Status

Name chosen on 22 Dec 2026. Step 1 (requirements) is approved (23 Dec 2026), see [README-steps.md](README-steps.md). No code yet. Open before building:

1. The ForkLift trial: what is missing?
2. The Path Finder memory log (`~/src/pathfinder-memlog/memory.csv`, runs until 25 Dec 2026, 12:00): is it a leak?
3. A keep-or-drop pass over Path Finder's features.

## What it will look like

The clickable mock-up, as it was on 23 Dec 2026. All folders and files in it are made up; the app itself does not exist yet.

<img src="docs/mockup.png" alt="Mock-up of Werf: a sidebar with favorites, recent folders, cloud drives and Claude sessions, a wooden boat to drop files on, and two panes side by side with a project folder and its backup" width="900">
