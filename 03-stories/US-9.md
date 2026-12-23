# US-9: [macOS] Undo, and find a wrong move back later
- Status: Draft
- Type: Story
- Created: 2026-12-23
- Source: step 3 of Werf

## Description and acceptance criteria

**As a** user,
**I want** to undo what I just did, and to find a wrong move back the next day,
**so that** a mistake costs me nothing.

Traces to: WRF-R32, WRF-R50, WRF-R90, FLOW.03, AD-03, AD-05

### How

Undo lives in memory for the session. The list of recent moves is moves.jsonl in the state folder and keeps 30 days (5.3, 6.2). Time is given through the fake clock.

### Notes

- *Validation 02-r2:* AC12 carries L1 and AC13 carries L6.
- *Validation 02-r1:* K10, the same for a plan of a Claude session, belongs to phase 2.

Priority: P1

Independent test: the user moves a file, restarts Werf, finds the move in the list and puts the file back.

Acceptance Criteria:

**AC1 (main)**  
Traces to: WRF-R32  
**Given** the user has just moved 200 files with one action  
**When** the user presses Cmd-Z  
**Then** all 200 files are back in their old folder

**AC2 (main)**  
Traces to: WRF-R32  
**Given** the user has just copied 3 files on a disk with a Trash  
**When** the user presses Cmd-Z  
**Then** the 3 copies are in the Trash, and the originals are unchanged

**AC3 (main)**  
Traces to: WRF-R32  
**Given** on a disk with a Trash the user has just moved a file a.txt to a folder that had an a.txt, with "replace"  
**When** the user presses Cmd-Z  
**Then** the old a.txt is back under its name, and the moved a.txt is back in the folder it came from

**AC4 (main)**  
Traces to: WRF-R32  
**Given** the user renamed a file and then moved another one to the Trash  
**When** the user presses Cmd-Z twice  
**Then** first the second file is back in its folder, then the first file has its old name

**AC5 (main)**  
Traces to: WRF-R32, FLOW.03  
**Given** the user moved a file, and another file now has its old name and place  
**When** the user presses Cmd-Z  
**Then** Werf says why it cannot undo  
**And** both files are unchanged

**AC6 (main)**  
Traces to: WRF-R32  
**Given** the user moved a file and restarted Werf  
**When** the user presses Cmd-Z  
**Then** no file has changed

**AC7 (main)**  
Traces to: WRF-R90  
**Given** yesterday the user moved, copied and renamed a file and moved one to the Trash, and restarted Werf since  
**When** the user opens the list of recent moves  
**Then** the 4 actions are in the list, each with its time, the item, the old and the new place

**AC8 (main)**  
Traces to: WRF-R90  
**Given** a move in the list whose file is still in its new place  
**When** the user clicks on it  
**Then** the active pane shows the folder where the file is now, with the file selected

**AC9 (main)**  
Traces to: WRF-R73, WRF-R90  
**Given** a move in the list whose file has not changed  
**When** the user picks "Put back"  
**Then** ghost files show the file in its old folder, and no file has changed on disk

**AC10 (main)**  
Traces to: WRF-R90  
**Given** a move in the list whose file was changed after the move  
**When** the user picks "Put back"  
**Then** the file stays where it is, and Werf says why

**AC11 (main)**  
Traces to: WRF-R90  
**Given** the list holds a move of 29 days ago and one of 31 days ago by the fake clock  
**When** the user opens the list  
**Then** it shows only the move of 29 days ago

**AC12 (corner)**  
Traces to: WRF-R32, WRF-R50  
**Given** a folder was copied to a disk without a Trash, and another program then saved a new file inside the copy  
**When** the user presses Cmd-Z and confirms  
**Then** the new file is still there, and Werf lists it  
**And** the other files of the copy are gone

**AC13 (corner)**  
Traces to: WRF-R50, WRF-R90  
**Given** Werf is killed during a move of 5 files, after the third  
**When** the user opens Werf and the list of recent moves  
**Then** the 3 finished files are in the list

**AC14 (corner)**  
Traces to: WRF-R48, WRF-R90  
**Given** the list of recent moves has entries  
**When** the user empties the list  
**Then** the list is empty, also after a restart  
**And** the files themselves are unchanged

**AC15 (corner)**  
Traces to: WRF-R51, WRF-R90  
**Given** a move at 23:59 in the list  
**When** the time zone of the Mac changes by 6 hours  
**Then** the list shows the same moment in the new time zone

**AC16 (main)**  
Traces to: WRF-R30, WRF-R32  
**Given** the user cancelled a move of 5 files after 2 were done  
**When** the user presses Cmd-Z  
**Then** all 5 files are complete in their old folder

**AC17 (main)**  
Traces to: WRF-R90  
**Given** after a restart, "Put back" shows a ghost file for a file that was moved the day before  
**When** the user presses Enter  
**Then** the file is in its old folder and no longer in the new one

**AC18 (main)**  
Traces to: WRF-R90  
**Given** a move in the list, and another file now has the old name and place  
**When** the user picks "Put back"  
**Then** both files are unchanged, and Werf says why

**AC19 (corner)**  
Traces to: WRF-R90, WRF-R50  
**Given** a copy in the list, made on a disk without a Trash  
**When** the user picks "Put back"  
**Then** the copy is still there, and Werf says why

**AC20 (corner)**  
Traces to: WRF-R32, WRF-R50  
**Given** the user moved 200 files, and another program then changed 1 of them  
**When** the user presses Cmd-Z  
**Then** 199 files are back in their old folder  
**And** the changed file is unchanged in the new folder, and Werf names it

**AC21 (corner)**  
Traces to: WRF-R32, WRF-R50  
**Given** the user merged a folder into another one by a move, and the folder that went had a Finder tag and a modification date of last year  
**When** the user presses Cmd-Z  
**Then** the folder is back with its files, its tag and its modification date

**AC22 (corner)**  
Traces to: WRF-R90, WRF-R32  
**Given** the user moved a file and pressed Cmd-Z  
**When** the user opens the list of recent moves  
**Then** the list has the move and the undo, each with its time
