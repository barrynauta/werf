# Note Facts

Adds the columns Type and Date for `md` and `markdown` files. They show `type` and `date` from the front matter: the lines between `---` at the very top of a note.

- Only simple values are read, such as `type: meeting` or `date: 2026-12-29`. Everything else is an empty cell.
- The front matter must end within the first 64 KB.
- A date without a time zone is read in the time zone of this Mac.

It is contained, and reads the contents of the notes in view.
