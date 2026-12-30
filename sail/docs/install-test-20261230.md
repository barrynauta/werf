# Install test on a clean Mac, 30 December 2026

What a friend meets who gets Werf as a zip. Done in a throwaway virtual Mac (macOS 27.3.1, no developer tools, no Git, no Claude Code) with the app of run 6g, read through the accessibility interface of macOS. Nothing in Werf was changed for it.

One step was not done as a friend would: "Open Anyway" asks for the administrator password, which is for a person to type. The download mark was removed instead. How far a grant of Full Disk Access gets was not tested either.

| Step | What happens | Verdict |
|---|---|---|
| Download and unpack | a zip of 28 MB, an app of 83 MB; the signature holds | good |
| First open | macOS: "Werf" Not Opened, "Apple could not verify Werf is free of malware", with only Done and Move to Bin | **I1** |
| Privacy & Security in System Settings | "Werf was blocked to protect your Mac", with Open Anyway | works, but nobody finds it without a guide (I1) |
| First start | no crash, the window is there within 8 seconds, home at the left, a line about Full Disk Access with a button | good |
| The right half at the first start | "Werf cannot open Downloads, because macOS protects it. Give Werf Full Disk Access, then try again." | **I2** |
| A click on Downloads or Documents | macOS asks, with a clear reason; after Allow the folder opens | good |
| A start after that | the allowed folder is closed again with the same line | **I2** |
| The Trash, Finder's favorites | "Cannot read the Trash" and a line in the sidebar until there is Full Disk Access | fair |
| Terminal | opens in the folder and works | good |
| New Claude tab without Claude Code | "Claude Code is not found on this Mac. Everything else in Werf works." | good |
| Git lens without Git | "Git is not installed. Everything else works.", and no install window of macOS | good |
| Menus | no About Werf, so no version to name in a report; Help holds only Share Log | **I3** |

## What to do

I2 and I3 are repaired in run 6i, and the guide of I1 is `docs/GUIDE.md` (D48). Notarization is still open.

| Id | Problem | Proposal |
|---|---|---|
| I1 | macOS stops the app | Notarization by Apple takes the whole step away and needs a paid developer account. Until then a short guide next to the download: Done, System Settings, Privacy & Security, Open Anyway |
| I2 | Werf says that it cannot open a folder that it has not tried, also when the user allowed it before: what was opened is only known until Werf quits | Say what is true, "macOS asks once whether Werf may open Downloads", with a button Open. Remember the folders that were allowed, so that they open at the next start |
| I3 | No version and no help | About Werf with the version, and Help with a link to the guide |
