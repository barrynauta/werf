# Rename by Pattern

Gives the selected items new names. It sees names and dates, no contents, and it is contained.

| In the pattern | Becomes |
|---|---|
| `{n}` | 1, 2, 3, in the order of the list |
| `{date}` | the day of the last change, such as 2026-12-29 |
| `{name}` | the old name without its ending |

The ending stays. `Trip {n}` makes `Trip 1.jpg` and `Trip 2.jpg`. Without `{n}` all items get one name; Werf then marks the clash and waits for a choice.

It says why it cannot when a name would hold `/` or `:`, would be only dots, would be longer than 255 bytes, or when every item already has its name.
