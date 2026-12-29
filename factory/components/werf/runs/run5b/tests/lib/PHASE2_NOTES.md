# Phase 2 notes (what the probe in the VM showed)

Files: `support/claude_standin.py` (the stand-in; its docstring lists every control command), `lib/standin.py`
(`StandIn`, `Session`), `lib/ui3.py` (screen helpers). Tiny change outside: `lib/werf.py` `suite_tmp()` now makes the
suite folder under `/tmp` (the test folder was 91 bytes, so the socket `<folder>/state/link.sock` could not be made
and every WerfLink call said "Werf is not running"). Now about 50 bytes. `lib/ui.py` and `lib/uisteps.py` are unchanged.

## Use
```python
from standin import StandIn; import ui3
si = StandIn(x)            # x = context.ui; stops everything after the scenario
si.setup(name="boat-shed") # BEFORE x.start(): test.json programs.claude, sessions, signedAs; folders; si/config.json
x.start(); ui3.open_lower(x); ui3.new_claude(x)
s = si.attach()            # the stand-in Werf started in the tab (waits for si/starts.jsonl)
s.mcp("look")              # dict: isError, text, json, ms.   s.hook("Stop"), s.ask(...), s.end_turn(), s.status("busy")
o = si.start("other", folder, app="Warp")   # outside Werf (child of the test, own session file, sessionApps set)
```
`s.keys()`, `s.lines()` show what reached the stand-in's keyboard. `si.plugin(exit=1)` / `silent=True` and
`si.plugin_calls()` for `plugin ...`. `si.starts()` has the argv of every start (`--session-id`, `--plugin-dir`).
`s.results()` has all hook/MCP results. Use `wait=False` for calls that block (`show_plan`, first `look` of an unknown session).

## What the running app has (checked)
- Cmd-J opens the lower area WITH one terminal tab already. `ui3.new_terminal` adds another.
- Menu items `menu:cmd.newTerminal`, `menu:cmd.newClaude` work (`x.menu(...)`). State `lower.halves[i].tabs[j]` as in 5.9.
- Tree: `lower`, `lower:left`, `lower:left:tab:<n>` (AXRadioButton; names: title, `on`/`off`, folder; a Claude tab
  title is `Claude: Home`, with `, asks you` etc. added when its state is not plain), `:pin` (not on Claude tabs), `:close`,
  `lower:left:new`, `lower:left:changes`, `lower:left:cmd.closeHalf`, `lower:left:split` (inside it),
  `lower:left:content` (AXTextArea; its value is the screen text), `lower.edge`, `lower:left:quiet` (+ `:button`, `:close`),
  `lower:left:continue`. With a split there is a `right` half (not dumped in detail).
- Terminal: typing `pwd` + Enter after `ui3.type_in` shows the folder in `state.lower` screen within about 2 s.
  The shell is zsh, prompt ends with `%`. Tab follows the pane folder.
- Claude tab: Werf runs the stand-in with `--session-id <uuid> --plugin-dir <app>/Contents/Resources/claude/werf`.
  Session appears at once (< 0.3 s) in `sidebar:sessions:<n>` (name, state, `folder`, `in <app>`; app is `WerfTest` for tabs)
  and in `state.sessions` (`state`: turn, working, asks, finished). Tab state in the state: `ended` after exit; then the
  quiet line "This session has ended." and button `lower:left:continue`.
- Status changes in the session file show in the list within about 1 to 2 s.
- A Claude tab starts "allowed": its `look` works at once. A stand-in OUTSIDE Werf gets a notice
  `notice:<n>` with buttons `notice:<n>:allow.yes`, `:allow.always`, `:allow.no`; the call returns `ans.notAllowed` meanwhile.
  Later `look` works.
- A press (AXPress) on `allow.yes` is refused: notice 2 "Nothing was allowed: that click came from another program" with
  `notice:2:common.close`. A real click is refused too unless test.json `realInput` is `true`; with it the click works.
  `ui3.answer_notice` sets `realInput` true and clicks.
- Plan of a session: notice with `plan.look` and `plan.dismiss`.
- Boat: `boat`, `boat.picture`, `boat.load` (text `1 on board, 0 bytes`), `boat.launch` when not empty.
  `add_to_stack` by MCP puts the item on the boat (`state.boat.items[].byClaude` true, `step` 1).
- A session started in the home folder shows the quiet line "Files that a command deletes here cannot be brought back...".
- `look` answer matches 5.4 (the right pane's sort column shows `added`). Hook calls take 10 to 20 ms.
- Typed text, marked paste and Esc reach the stand-in; its screen is in `state.lower` and in `lower:left:content`.

## Pitfalls
- `programs.claude` is `<test folder>/si/claude`, a copy with the shebang of the suite's Python (a login shell had no
  usable `python3`: the Xcode stub answered). `signedAs` is `["claude"]`; `setup(signed=False)` to test "unknown program".
- Set up the stand-in before `x.start()`, or the app reads test.json later (it does within 0.2 s, fine too).
- Control commands written before the stand-in starts are ignored; use `config.json` `on_start`.
- `ui.close()` ends the app first, then the stand-ins. Killing Werf does not remove session files.
- The test folder must stay short (80 bytes). Do not build it under `$TMPDIR`.
- Not tried: split with two halves in detail, pin, drag onto tabs/boat, `--resume`/Continue, hook `before` copies and the changes view,
  plugin connect dialog (`dialog:commands`), the plugin `plugin ...` path through Werf. Nothing was found missing in the tree.
