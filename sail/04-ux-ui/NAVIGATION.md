# Werf: navigation and keys (step 4, build phase 1)

## 1. Routes

The user lands in SC1 with the folders of the last time; at the first start Home and Downloads. Everything else opens over or beside it and closes back to it.

```mermaid
flowchart LR
  start([Start Werf]) --> w[SC1 Window with SC2 Panes and SC3 Sidebar]
  start -->|after a crash| d6[D6 Not finished] --> w
  w -->|Cmd-K, or type| bar[SC4 One bar] -->|Enter or Esc| w
  w -->|F5, F6, drop, paste| rule{clash, more than 10, or second pane hidden}
  rule -->|no| run[runs in the queue]
  rule -->|yes| ghost[SC5 Ghost files]
  ghost -->|Enter| run
  ghost -->|Esc| w
  ghost <-->|Compare| d5[D5 Compare]
  run --> w
  run -->|some items left| d7[D7 Result] --> w
  w -->|click on the running copy| q[SC6 Copies and Moves] --> w
  w -->|Option-Cmd-Z| m[SC7 Recent Moves]
  m -->|Put Back| ghost
  m -->|Show| w
  m -->|Empty List| d8[D8] --> m
  w -->|Space| ql[SC8 Quick Look] --> w
  w -->|Cmd-comma| set[SC9 Settings] --> w
  w -->|Delete Now, Empty| del[D2, D3] --> w
  w -->|undo a copy, no Trash| d4[D4] --> w
  w -->|quit while copying| d1[D1] -->|Cancel| w
  d1 -->|Finish, or Quit Now| out([Werf ends])
```

## 2. Areas

Ctrl-Cmd-Down goes to the next area and Ctrl-Cmd-Up to the previous one, in this order: toolbar, places, sidebar, left pane, right pane, notices, status line. An open panel or the ghost line comes last. A hidden area is skipped, and so are the notices when there are none. From phase 2 the lower area follows the right pane; the key works out of a terminal too, because a terminal does not use Cmd.

| In | Arrows | Enter or Space | Tab |
|---|---|---|---|
| Toolbar, places, notices, status line | Left and Right to the next button, also from one notice to the next | presses it | back to the active pane |
| Sidebar | Up and Down | opens it in the active pane | back to the active pane |
| Pane | Up and Down through the rows | Enter renames, Space is Quick Look | the other pane |
| One bar | Up and Down through the lines or results. After `/` or `>` and with results the first one is in hand; after other text none is, until Down | Enter runs the line in hand; with none in hand it keeps the filter. A space is text | the switch and the menus above the results, then the field again |
| Ghost line, panel, dialog | through the rows or clashes | Space presses the control in hand; Enter as in P3 or SC5 | next control |

The right-click menu opens from the keyboard with the key of macOS, Ctrl-Enter.

## 3. All keys

Every action has a line in the menu bar and in the one bar (`>`), so every action works from the keyboard, also without a key of its own. "Finder" means the same key as in Finder. All keys can be changed in SC9, except those of the last table.

| Action | Key | Where | From |
|---|---|---|---|
| One bar | Cmd-K | window | WRF-R71 |
| Go to Folder | Cmd-Shift-G | window | WRF-R35, Finder |
| Other Pane | Tab | pane | WRF-R05 |
| Next Area | Ctrl-Cmd-Down | window | this step (WRF-R36) |
| Previous Area | Ctrl-Cmd-Up | window | this step (WRF-R36) |
| Copy to Other Pane | F5 | pane | WRF-R05 |
| Move to Other Pane | F6 | pane | WRF-R05 |
| Copy to Other Pane, second key | Ctrl-Cmd-C | pane | U1 |
| Move to Other Pane, second key | Ctrl-Cmd-M | pane | U1 |
| Open | Cmd-Down | pane | WRF-R81, Finder |
| Rename | Enter | pane | WRF-R81, Finder |
| Quick Look | Space | pane | WRF-R11, Finder |
| Select All | Cmd-A | pane | WRF-R36, Finder |
| Copy | Cmd-C | pane | WRF-R36, Finder |
| Cut | Cmd-X | pane | WRF-R36 |
| Paste | Cmd-V | pane | WRF-R36, Finder |
| Copy Path | Option-Cmd-C | pane | Finder |
| Duplicate | Cmd-D | pane | WRF-R36, Finder |
| Undo | Cmd-Z | window | WRF-R32, Finder |
| Recent Moves | Option-Cmd-Z | window | this step |
| Move to Trash | Cmd-Backspace | pane | WRF-R36, Finder |
| Delete Now | Option-Cmd-Backspace | pane | Finder |
| Empty Trash | Cmd-Shift-Backspace | window | Finder |
| New Folder | Cmd-Shift-N | pane | WRF-R36, Finder |
| Add to Favorites | Ctrl-Cmd-T | pane | Finder |
| Eject: the disk in hand in the sidebar, else the disk of the active pane; grey when that one cannot be ejected | Cmd-E | window | Finder |
| Enclosing Folder | Cmd-Up | pane | WRF-R36, Finder |
| Back | Cmd-[ | window | WRF-R70, Finder |
| Forward | Cmd-] | window | WRF-R70, Finder |
| New Tab | Cmd-T | window | WRF-R36, Finder |
| Close Tab, with one tab left the window | Cmd-W | window | WRF-R36, Finder |
| Next Tab | Ctrl-Tab | window | Finder |
| Previous Tab | Ctrl-Shift-Tab | window | Finder |
| Second pane | Cmd-\ | window | WRF-R02 |
| Sidebar | Option-Cmd-S | window | mock-up |
| Hidden files | Cmd-Shift-. | window | Finder |
| Settings | Cmd-, | window | macOS |

**Without a key at the start** (a key can be given in SC9): New Text File, New Markdown File, Open With, Share, Add to Places, Find in Files, Folder Sizes, Columns, Sort By, Reverse Order, Sidebar Sections, Places, Make Both Panes Equally Wide, Make Active Pane Wider, Make Active Pane Narrower, Show Copies and Moves, Trash, Share Log, and Remove, Move Earlier and Move Later of a place or favorite.

**Fixed keys**, which are not settings. The keys for ghost files and clashes count only while the ghost files are in view and a pane or the ghost line has the keyboard. In the toolbar, places, sidebar, status line, one bar, a panel or a dialog, a key does what it does there. When ghost files appear, also after "Put Back", the keyboard goes to the active pane, unless a pane has it already.

| Key | Where | Does |
|---|---|---|
| Up, Down; with Shift | pane | goes to the next row; also selects it |
| Option-Up, Option-Down | pane | moves the outline only, the selection stays |
| Option-Enter | pane | adds the row with the outline to the selection, or takes it out |
| Click with Shift or Cmd | pane | selects more |
| A letter, a digit, `/` or `>` | pane | opens the one bar with it |
| Esc | everywhere | closes one thing, P7 |
| Enter | while ghost files are in view | makes them real |
| Up, Down | while a clash waits | goes to the previous or next clash |
| Option with R, S, K, M or C | while a clash waits | Replace, Skip, Keep Both, Merge, Compare. A plain letter does nothing then |
| Option-A | while a clash waits | For all, on or off |
| Cmd-Backspace | D1 to D4 and D8 | the button that deletes, or Quit Now |
| Cmd-Q, Cmd-H, Cmd-M, Ctrl-Cmd-F | window | of macOS: quit, hide, minimise, full screen |

## 4. Checked for clashes

- **With each other:** no key of the first table stands there twice. Some keys mean something else in another state, never at the same time: Enter (ghost files in view, or rename), Cmd-Backspace (dialog, or pane), Up and Down (clash, or pane) and the letters (nothing during a clash, or one bar). While a text is typed, all keys belong to the text (P7).
- **With macOS:** compared by hand with the start values of macOS for Spotlight, input sources, Mission Control, screenshots, the Dock, lock screen, log out, emoji, look up, zoom and tiling of windows. No clash, with one exception: on a Mac keyboard F5 is Dictation and F6 is Do Not Disturb, unless Fn is held or the setting "Use F1, F2, etc. as standard function keys" is on (U1). In SC9 Werf refuses the keys that macOS keeps for itself.
- **Kept free for later phases**, from the mock-up: Cmd-B (stack), Cmd-J (lower area), Option-1 to Option-3 (lenses).
- On some keyboards, such as Belgian and German, `\`, `[` and `]` need Option. There the user picks another key in SC9.

## 5. Build phase 2

```mermaid
flowchart LR
  w[SC1 Window] -->|Cmd-J| low[SC11 Lower area] -->|Cmd-J| w
  w -->|click on the boat| boat[SC10 Boat] --> w
  boat -->|Launch, items from Claude| d10[D10] --> run[runs, or SC5]
  boat -->|Launch| run
  boat -->|Send to Claude| low
  w -->|click on a session| low
  w -->|session elsewhere, not connected| d11[D11 Connect Claude]
  note[Notice: a session proposes] -->|Look| ghost[SC5 Ghost files]
  ghost -->|Enter| run
  ghost -->|Esc| w
  low -->|What Changed| chg[SC13 What Claude changed] -->|Put Back| ghost
  low -->|close a tab with a program| d9[D9] --> low
  set[SC9 Settings] --> d11
```

**Areas.** The order of section 2 becomes: toolbar, places, sidebar, boat, Trash, left pane, right pane, left half and right half of the lower area, notices, status line.

| In | Arrows | Enter or Space | Tab |
|---|---|---|---|
| Boat | Left and Right between the load and "Launch" | opens the panel or the menu | back to the active pane |
| Session list | as the sidebar | as a click | back to the active pane |
| Terminal, Claude tab | belong to the program | belong to the program | belongs to the program |
| Claude tab that has stopped or ended | no use | Enter presses its button | next control |
| Panel of SC13 | Up and Down through the items | Space on a button | next control |

| Action | Key | Where | From |
|---|---|---|---|
| Put on the Boat | Cmd-B | pane | mock-up |
| Lower area | Cmd-J | window | mock-up, US-16 |
| New Claude Tab | Option-Cmd-J | window | this step |
| New Tab, Close Tab | Cmd-T, Cmd-W | now also the lower area, when it has the keyboard | this step |
| Next Tab, Previous Tab | Ctrl-Tab, Ctrl-Shift-Tab | the same | this step |

**In a terminal** Werf keeps only its keys with Cmd, and Ctrl-Tab. Every other key goes to the program, also Esc, Tab, Enter, F5 and F6. Cmd-C, Cmd-V and Cmd-A are for the text there. Cmd-C and Cmd-A also work on the text of a program that has ended. Cmd-Z, Cmd-X, Cmd-D, Cmd-B and the keys with Backspace do nothing there, so no file changes by a key that was meant for the text (P7). Cmd-K opens the one bar. Opening a folder or a notice that appears never moves the keyboard into or out of a terminal. Ghost files that the user asked for, by a drop, "Look", "Launch" or "Put Back", always take it to the active pane, so Enter is never typed into a shell.

**Without a key at the start:** Split the Lower Area, Close This Half, Stay in This Folder, New Terminal Tab, Open in the external terminal, What Claude Changed, Continue Claude (`cmd.continue`), New Claude Session in This Folder (`cmd.newSessionHere`), Launch and its actions, Empty the Boat. All are in the menu bar and in the one bar.

**Checked for clashes:** Cmd-B, Cmd-J and Option-Cmd-J stand once in the tables, and macOS does not use them.

## 6. Build phase 3

| Action | Key | Where | From |
|---|---|---|---|
| Get Info | Cmd-I | pane | Finder, US-26 |
| Third Lower Pane | Shift-Cmd-P | window | Finder (its preview); D45 |
| As Icons, as List, as Columns | Cmd-1, Cmd-2, Cmd-3 | pane | Finder |
| Open workspace 1 to 9, in the order of the sidebar | Ctrl-Cmd-1 to Ctrl-Cmd-9 | window | D49, US-62 |

**Without a key at the start:** Show All Files in Subfolders, Let the Other Pane Follow the Selection, Select Same Kind, Arrange By, Tags, Keep Offline, Remove Download, everything of a workspace but opening it. All are in the menu bar and in the one bar. A command of a workspace works on the workspace or the pinned item in hand in the sidebar; else it is grey.

**Areas.** After the right pane come the two or three panes of the lower area, from left to right. Who walks past the right pane and a terminal on the way to the preview keeps the selection that it shows.

| In | Arrows | Enter or Space | Tab |
|---|---|---|---|
| Icons | all four through the grid, also from group to group | as in the list | the other pane, as in the list |
| Columns | Up and Down in a column, Left and Right between columns | as in the list | the other pane, as in the list |
| Preview tab | Left and Right through the filmstrip; Up and Down scroll | Space plays or stops a film | next control in it, then the panes |
| Info tab | Up and Down through the values | Enter copies the value, or opens "All metadata" | next control |
| Title of a sidebar section, a workspace | Left folds, Right unfolds | folds or unfolds; on a workspace Enter opens it | back to the active pane |

**In the preview** Cmd-C copies the selected text and Cmd-A selects the text there. Keys that change files do nothing there (P7).

**Checked for clashes:** Cmd-I, Shift-Cmd-P and Cmd-1 to Cmd-3 stand once in the tables, and macOS does not use them.

## 7. Build phase 4

| Action | Key | Where | From |
|---|---|---|---|
| Lens Size, Age, Git | Option-1, Option-2, Option-3, held | pane | mock-up, US-40 |

The three keys count by their place on the keyboard, so they work with every layout. While a text is typed, or in a terminal, they type their character (P7).

**Without a key at the start:** Compare the Two Folders, Make the Same, Zip, Unzip, and a lens that stays on. All are in the menu bar and in the one bar. Cmd-Down opens a zip in Werf, and Cmd-Up leaves it, as for a folder.

**Areas.** While the marks of Compare are in view, they are an area between the left and the right pane.

| In | Arrows | Enter or Space | Tab |
|---|---|---|---|
| Marks of Compare | Up and Down from mark to mark; the row scrolls into view | as a click on the mark | back to the active pane |
| Ghost line of "Make the Same" | through the rows or clashes | Enter as in SC5; Space on the switch | next control |

**Esc** closes, one at a time: ghost files, a lens that stays on, the marks of Compare.

**Checked for clashes:** Option-1 to Option-3 were kept free in section 4, and macOS does not use them.

## 8. Build phase 6

Approved by Barry (designer), 29 Dec 2026, with D33.

**No new key at the start.** The actions of plugins are in the right-click menu and in the one bar with `>`; the user can give each one a key in the settings (tab Keys), as for every command. The Plugins tab is in Settings, Cmd-comma.

| In | Arrows | Enter or Space | Esc | Tab |
|---|---|---|---|---|
| Line of text of an action | as in a text field | Enter sends the text and runs the action | closes; nothing is sent, nothing starts | does nothing |
| D18 Approve a plugin | none | Enter presses Cancel (P3); Space presses the button that has the keyboard | Cancel | through the buttons |
| Plugins tab | Up and Down through the rows | Space switches the row; Enter opens D18 on a row that waits | closes Settings | through the controls of a row |
| Field of a source section | as in a text field | Enter asks the plugin | empties the field, then gives the keyboard back to the sidebar | next control |

**Esc** with ghost files of a plugin open closes them, as everywhere. There is no way to stop an action that works before its time limit; no requirement asks for one (06-r1 F11).

**Checked for clashes:** no key is added, so none can clash.
