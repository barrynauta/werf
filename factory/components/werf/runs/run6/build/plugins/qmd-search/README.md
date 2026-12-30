# qmd Search

Adds a section to the sidebar. Type words, and it lists the notes that qmd finds. qmd is a search program for Markdown notes that you install yourself. This plugin only starts it.

It is an open plugin: it can read what you can read, for it must start qmd. It writes only in its own folder and in the folder of qmd below.

## Not confirmed yet

**The folder that qmd writes in was to come from the documentation of qmd. That documentation could not be read while this was built: the build had no access to the web. Nobody ran the real qmd either, for that was not allowed.** So these come from general knowledge of qmd and can be wrong:

| What | Taken as | If it is wrong |
|---|---|---|
| The folder that qmd writes in | `~/.cache/qmd` | qmd cannot write its index, and the section says "qmd stopped with an error" or shows nothing. Nothing else can be damaged, for the profile stops it |
| The command | `qmd search <words> --json -n 50` | the same |
| The folder of a collection | `qmd collection show <name>`, for a hit such as `qmd://notes/a.md` | that hit is not shown |
| Where qmd is | `/opt/homebrew/bin`, `/usr/local/bin`, `~/.bun/bin`, `~/.local/bin`, `~/.npm-global/bin` | "qmd is not installed" |

Before you approve it, look in the documentation of qmd for the place of its index. No page can be named here. When it is another folder, change `writes` in `Sources/QmdSearch`, and install it again. The approval screen shows the folder.

Then do the check of US-53/AC7 once: search for a word that you know is in a note. The note must be among the hits and open in a pane.

## How it is tested

With a stand-in for qmd: a small script in the test folder that prints made-up hits. The tests never start the real qmd and never read a real index. In a test (`WERF_TEST_FOLDER` is set) the only qmd is the one that `test.json` names.
