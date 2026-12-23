# Werf: open questions (step 4, build phase 1)

Only choices that no approved text and not the mock-up settles. The approver decides in the last column. Until then the screens follow the proposed answers. Smaller choices are in SCREENS.md section 5.

| # | Question | Proposed answer | Why, and the cost of a no | Level | Affects | Approver |
|---|---|---|---|---|---|---|
| U1 | On a Mac keyboard F5 starts Dictation and F6 switches Do Not Disturb, unless you hold Fn. Do you want a second pair of keys for copy and move to the other pane? | Yes: Ctrl-Cmd-C copies and Ctrl-Cmd-M moves. F5 and F6 stay as they are. | These are the most used keys of the app. A no means that you hold Fn each time, or change a setting of macOS for all apps. | story | WRF-R05, US-6, NAVIGATION.md | |
| U2 | Do folders always stand above files? The mock-up does that; the approved texts say nothing about it. | Only when the list is sorted by name or kind. Sorted by date or size, folders and files are mixed. | Otherwise an old folder in Downloads stands above the file you have just downloaded, and WRF-R81 wants the newest on top. A no keeps folders on top everywhere, as in the mock-up; the newest download is then the first one below the folders. | story | WRF-R81, US-1, US-3, SC2 | |
| U3 | "Recent" holds the last 10 folders and the last 10 documents, 20 lines. The mock-up shows it second, with 3 lines. Where does it go? | Last in the sidebar, below the cloud drives. | Your disks and cloud drives then stay in view, and you can drag to them without scrolling. A no keeps it second, as in the mock-up, and pushes them down by 17 lines. Hiding the section, or showing fewer items, stays possible either way. | design | WRF-R66, SC3 | |
| U4 | Where does the Trash stand? The texts ask for a Trash with its size and an "Empty" button; the mock-up has none. | At the bottom of the sidebar, always in view. In phase 2 the boat comes above it. | It is where the boat will be, so you look there anyway, and you can drop items on it. A no needs another place, for example the status line, which is smaller and hard to drop on. When the sidebar is hidden, the Trash opens from the menu or the one bar. | design | WRF-R28, WRF-R76, US-11, SC3 | |

Approver cell: empty or "proposed" while open; "<date>: accepted as proposed", "<date>: yes", or "<date>: changed to ..." once decided.
