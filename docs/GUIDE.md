# Werf guide

How to install Werf and take the first steps. For the keys, the settings and where Werf keeps its data, see [app/docs](../app/docs/README.md).

**Werf moves and deletes real files, and it is young. Keep a backup, such as Time Machine.**

## What you need

- A Mac with Apple silicon and macOS 27 or later.
- Claude Code and Git are optional. Without them the rest works the same.

## Install

There is no public download yet: someone gives you a zip, or you [build Werf yourself](../README.md#build-it). A Werf that you built yourself opens at once, so skip step 3.

1. Double-click the zip, and drag **Werf** to your Applications folder.
2. Open Werf. macOS says **"Werf" Not Opened**, because the app is not checked by Apple. Click **Done**, not Move to Trash (or Bin).
3. Only do this when you trust the person who gave you the zip:
   1. Open **System Settings**, then **Privacy & Security**, and scroll down to Security.
   2. Next to "Werf was blocked to protect your Mac", click **Open Anyway**.
   3. Confirm it, and type the password of your Mac.

macOS asks this once for each version of Werf.

## The first start

Your home folder is at the left. The right half says that Werf has not opened Downloads yet: **click there**, and macOS asks whether Werf may open it. Documents and Desktop work the same way. Werf remembers what you allowed.

Without **Full Disk Access** Werf cannot show the Trash and Finder's favorites. To give it: click **Open System Settings** in the line at the bottom, choose Full Disk Access, and switch Werf on. You can also do this later, or never.

## First steps

| You want to | Do this |
|---|---|
| Go to the other half | Tab |
| Copy or move to the other half | F5 or F6 |
| Undo | Cmd-Z |
| Look at a file | Space |
| Find a file, go to a folder, or run a command | Cmd-K |
| Collect files from several folders | drag them onto the boat, at the bottom of the sidebar |
| Open a terminal in this folder | Cmd-J |
| Keep a project together | menu Go, Save as Workspace; Ctrl-Cmd-1 opens the first one again |

## When something goes wrong

- **Werf says that it cannot open a folder.** macOS keeps it closed. Open System Settings, Privacy & Security, Files and Folders, and switch it on for Werf.
- **To report a problem**, write what you did, what happened and what you expected. Add the version, from **About Werf** in the menu Werf. **Share Log** in the menu Help saves a log that holds no names or contents of files. Send it to the person who gave you Werf, or open an [issue](https://github.com/barrynauta/werf/issues).

## Remove Werf

Quit Werf and move it to the Trash. Its data is in `~/.config/werf` and `~/Library/Application Support/Werf`; delete those two folders as well if you do not come back.
