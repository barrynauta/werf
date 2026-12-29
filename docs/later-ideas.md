# Ideas for later

Not part of the current version. Each one is weighed against the core of Werf before it becomes a requirement.

| Idea | From | What it would be | Core or extra? | Next step |
|---|---|---|---|---|
| Workspaces with files, websites and apps | Barry, 23 Dec 2026, after a post about [DockStacks](https://dockstacks.app) | WRF-R38 saves a fixed pair of folders. A workspace could also hold pinned files, websites and apps, and open them all with one shortcut; later also a terminal and a Claude tab. | Pinned files support the core. Starting websites and apps is an extra: that is a launcher, not a file manager. | **In build phase 3** since 26 Dec 2026 (D30, US-34). Not in it: a terminal and a Claude tab that open with the workspace, and one file per workspace. Before: Barry tries ClingSpace and DockStacks with two real projects (to-do of 18 Jan 2027). What he uses there decides what goes in. Requirements and a cost estimate come after that, for his approval. |
| Closing idle Claude sessions | Barry, 26 Dec 2026, after [cli-agent-desk](https://github.com/hjlee213/cli-agent-desk) | When Werf keeps many Claude tabs, a tab that is out of sight and idle closes its Claude process after a while (cli-agent-desk: 5 minutes, at most 4 parked). A session that is working, waiting for an answer, or has a child process (a background job, an MCP server) is never closed. A closed tab keeps its place and comes back with `claude --resume`; only the process state is lost (background jobs, session-only permissions, an unsent draft). | Extra: it saves memory once many tabs are open, and it must cost nothing when off. | Weigh it when the Claude tab is in daily use with many tabs open. |
| Where a download came from | Barry, 29 Dec 2026, after [Origin](https://github.com/dinocodes-potter/origin) | macOS keeps the address a file was downloaded from, or the sender of a mail attachment. The Info tab already shows it under "All metadata" (Q28). New: a column "Came from" with the site name only (amazon.com), and a filter on it in the one bar, so "invoice amazon" finds the file. | Core: it is a fact of the file, small to build, and needs no plugin. | Weigh it after a week of daily use. |
| Origin as the comparison for the vague search | Barry, 29 Dec 2026, [Origin](https://github.com/dinocodes-potter/origin) (MIT, Swift, created 25 Dec 2026) | Origin finds files by a description with an index on the Mac itself: names, text in PDFs and scans, speech, pictures by what they show, with a local model. Phase 5 plans "Ask Claude" (5.6, A14): only the sentence goes to Claude, and Werf runs the searches it gets back. An index on the Mac answers faster and sends nothing out, but costs disk space and indexing time, and Origin asks for Full Disk Access and Accessibility to do it. | Phase 5. Not as a part of Werf: too young, much access, not notarized. | Before the stories of phase 5: try Origin for a few days and compare its hits with Spotlight's for the same questions. |

## Workspaces: notes for the requirements

[ClingSpace](https://clingspace.com/) (seen 24 Dec 2026, website only, not tried) sells nearly the same idea as an app of its own: a "Space" per project that points to files, folders, apps, links, snippets, notes and tasks, without moving anything. Barry agreed on 24 Dec 2026 to weigh it as a part of Werf, not as a separate app.

| Take | Leave out | Why |
|---|---|---|
| Pinned files and folders from anywhere | Tasks | Quadrant and the to-do boards do that |
| Links | Snippets | not the job of a file manager |
| A short note per item, the same in every workspace | Colours and other extras | not needed for the core |
| A clear sign when a file has moved or is missing | | |

What would make it better than a separate app: each workspace is a plain text file. Claude can then read it too, so "continue with this project" is enough to find its folders and links.
