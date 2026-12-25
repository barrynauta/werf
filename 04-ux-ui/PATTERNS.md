# Werf: shared patterns (step 4, build phase 1)

Written once; SCREENS.md points here. Baseline: STD-01, STD-04, STD-06, STD-14, NAT-13, NAT-18.

## P1 Three ways to say something

| Way | For what | Look | Goes away |
|---|---|---|---|
| Message | it worked, or nothing happened | dark on light, bottom right, as in the mock-up | after 4 seconds; not while VoiceOver reads it |
| Notice | a problem, or something to know | a line above the status line of the window, or at the top of the pane it is about; warning mark, text, at most one button, `common.close` | when the user closes it, or when the cause is gone |
| Dialog | a choice that cannot wait or cannot be undone | alert of macOS, or a panel | with a button |

- Every text says what happened and, when the user can do something, what. No codes, except `reason.unknown`.
- When nothing has changed on disk after a refusal, the text says so.
- More than three notices: the oldest close into one line with their number.
- Notices and messages may show names of files. The log never does (STD-07).

## P2 Left out, or grey with a reason

- What belongs to a later phase is **left out**.
- What cannot be done just now is **grey**. Pointing at it says why, and the one bar shows it grey with the same reason. The reasons: `msg.selectFirst`, `msg.nothingToPaste`, `msg.undoNothing`, `msg.oneToRename`, `msg.noBack`, `msg.noForward`; in the Trash `trash.noNew`; for Empty the word under the Trash; for "Make it real" `ghost.choose`.
- One exception, from WRF-R27: on a disk without a Trash, "Move to Trash" is left out and "Delete Now" is there.

## P3 Ask only when there is no way back

- A question comes only before something that cannot be undone (D2, D3, D4, D8) and before stopping work (D1). Everything else runs at once and can be undone.
- The question names the number, the size or the name. The button names the action, never "Yes".
- In D2, D3, D4 and D8 both Enter and Esc press Cancel. Cmd-Backspace presses the button that deletes.
- In D1 Enter presses "Finish, Then Quit", Esc "Cancel" and Cmd-Backspace "Quit Now".

## P4 When a part did not work

The rest goes on. One item: the notice `msg.itemFailed`, with its name and reason. More items: D7, with a reason per item. The reasons are the `reason.*` texts, the same everywhere. The originals of failed items are untouched, and the title says how many are done.

## P5 Long work

- Nothing blocks the window. A folder that opens shows names first.
- A run that takes longer than 1 second shows in the status line, with a bar and the number of items. SC6 has the details.
- The time left shows only after 5 seconds of work, and is rounded: "about 4 minutes".

## P6 Accessibility

- Every control has a VoiceOver name that holds its visible text. Buttons without a text use an `.aria` text or their command name.
- VoiceOver reads the areas as `pane.left.aria`, `pane.right.aria` (with the value `pane.active.aria`), `side.aria`, `places.row.aria`. The edges are `pane.divider.aria` and `side.edge.aria`; VoiceOver can change them in steps of 5%.
- A sorted header reads `col.sorted.aria` or `col.sortedDown.aria`; a button that is on or off has the value `state.on` or `state.off`; the copy in the status line is `status.showQueue.aria`; the field of the one bar is `one.field.aria`.
- Messages, notices and the ghost line are announced once.
- Nothing is told by colour alone:

| State | Colour | And also |
|---|---|---|
| Active pane | yellow line | bold title |
| Button on | yellow | a filled pill; a tick in the menu |
| Selected row | blue | the number in the status line |
| Row in hand | yellow | an outline |
| Ghost file | none | dashed outline and a word |
| Leaves its folder | dimmed | struck through |
| Online only, no access, missing | `color.textDim`, in the sidebar `color.sidebar.textDim` | a mark, or struck through |
| Drop target | yellow | dashed outline, or a line with a dot |

- Text sizes are the text styles of macOS, so they follow the system where macOS offers that; rows grow with them.
- With "Reduce motion" on, nothing moves or fades. With "Increase contrast" on, the inactive pane is not dimmed.
- Contrast is in THEME.md.

## P7 Where the keyboard is

- One area has the keyboard, with a yellow outline of 2 points on the control in hand.
- While a name or another text is typed, all keys belong to the text, also Cmd-Z, Cmd-A and Cmd-Backspace.
- After a dialog or panel closes, the keyboard goes back to where it was.
- **Esc** closes one thing at a time, in this order: name field, menu, one bar, Quick Look, panel or dialog, ghost files, filter, selection. A running copy never stops by Esc.

## P8 Dragging

- The number of items is on the pointer, with a plus when it will be a copy. The words follow the disk and the keys: Option copies, Cmd moves (WRF-R06).
- A folder, place, favorite or pane that can take the drop lights up with a dashed outline. A spot between two places or favorites shows a line. A place where nothing can land shows nothing.
- Between two places or favorites means the outer 30% of a button; the middle means "into this folder".
- Holding a drag still on a folder does not open it. Esc ends a drag without a change.

## P9 Names, sizes, dates

- Sizes count as macOS does: 1 KB is 1,000 bytes. One decimal from 1 MB on. A folder that is counted shows `item.counting`.
- Dates follow the region of the Mac: "Today, 14:00", "Yesterday, 09:12", "18 Nov 2025, 09:12". In a narrow column the time goes. Pointing shows the full date with seconds.
- A long name loses its middle, so the extension stays in view. Pointing shows it whole.
- Characters that are invisible or turn the direction of a text show as a small box with their code (6.9). A name is never read as a command or as markup.
- "Keep Both" and Duplicate add "copy", then "copy 2", before the extension.

## P10 Phase 2 (draft): Claude and the terminal

- **P1 grows:** a notice of a session that asks may have three buttons and a second line, and a notice of a plan has two. They have no cross: one of the buttons closes it. When its session ends, it goes away.
- **Quiet line:** the fourth way to say something, only inside a tab of the lower area. One line at the top, small and dim, never over the text of the program. For what is good to know and needs no answer.
- **Who speaks:** everything that comes from a session names that session first. The word "Claude" in yellow marks tabs and items that a session put there.
- **Never by itself:** Werf sends nothing to Claude or to a shell, starts no session and presses no Enter. Paths are placed or copied, and the message says which of the two.
- **Text from a session** (its name, the title of a plan) is shown as plain text of at most 80 characters, with the marks of P9 for characters that cannot be seen.
- **Without a manual** (S10): every button names what it does, and every refusal says what to do next.
- **States of a session** are words, not only colours. "asks you" also has a filled label.
