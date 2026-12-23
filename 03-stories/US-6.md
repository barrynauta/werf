# US-6: [macOS] Copy and move between the panes and see it first
- Status: Draft
- Type: Story
- Created: 2026-12-23
- Source: step 3 of Werf

## Description and acceptance criteria

**As a** user,
**I want** to copy or move a selection to the other pane and see what happens before anything is replaced,
**so that** nothing disappears without my seeing it.

Traces to: WRF-R05, WRF-R06, WRF-R31, WRF-R32, WRF-R67, WRF-R73, FLOW.03, AD-03

### How

One plan per action (6.1). The planner decides if ghost files are needed: a clash, more than 10 items, or a hidden second pane.

### Notes

- *S1:* in phase 1 "compare" shows the facts of both items; their contents follow with the previews in phase 3.

Priority: P1

Independent test: with two test folders that share 2 names, F5 shows the clashes, and after a choice for both, Enter copies the files.

Acceptance Criteria:

**AC1 (main)**  
Traces to: WRF-R05  
**Given** 3 files are selected in the active pane, and none of their names is in the other pane  
**When** the user presses F5  
**Then** the 3 files are in both folders, without ghost files first

**AC2 (main)**  
Traces to: WRF-R05  
**Given** 1 folder is selected, and its name is not in the other pane  
**When** the user presses F6  
**Then** the folder is only in the other pane's folder

**AC3 (main)**  
Traces to: WRF-R06  
**Given** both panes show folders on the same disk  
**When** the user drags a file to the other pane  
**Then** the file is only in the folder of the other pane

**AC4 (main)**  
Traces to: WRF-R06  
**Given** the panes show folders on two disks  
**When** the user drags a file to the other pane  
**Then** the file is in both folders

**AC5 (main)**  
Traces to: WRF-R73  
**Given** 11 files are selected and the setting for ghost files is 10  
**When** the user presses F5  
**Then** the other pane shows 11 ghost files, and no file has changed on disk

**AC6 (main)**  
Traces to: WRF-R73  
**Given** ghost files are shown, and every name clash has a choice  
**When** the user presses Enter  
**Then** the plan runs, and the result on disk is what the ghost files showed

**AC7 (main)**  
Traces to: WRF-R73, FLOW.03  
**Given** ghost files are shown  
**When** the user presses Esc  
**Then** the ghost files are gone, and no file has changed on disk

**AC8 (main)**  
Traces to: WRF-R31  
**Given** a copy of 2 files whose names are both in the target  
**When** the user presses F5  
**Then** both ghost files are marked as a clash  
**And** Enter does nothing until both have a choice

**AC9 (main)**  
Traces to: WRF-R31  
**Given** a clash of file a.txt, on a disk with a Trash  
**When** the user picks "replace" and presses Enter  
**Then** the new a.txt is in the target, and the old one is in the Trash

**AC10 (main)**  
Traces to: WRF-R31  
**Given** a clash of file a.txt  
**When** the user picks "keep both" and presses Enter  
**Then** the target has the old a.txt unchanged and the new file under a free name

**AC11 (main)**  
Traces to: WRF-R31  
**Given** 5 clashes  
**When** the user picks "skip" for all  
**Then** all 5 are marked as skipped with one choice

**AC12 (main)**  
Traces to: WRF-R31  
**Given** two folders with the same name, each with 1 file that the other has not  
**When** the user picks "merge" and presses Enter  
**Then** the folder in the target has both files

**AC13 (main)**  
Traces to: WRF-R31  
**Given** a clash on a disk without a Trash  
**When** the user picks "replace"  
**Then** Werf warns that this cannot be undone, before Enter

**AC14 (main)**  
Traces to: WRF-R05  
**Given** the second pane is hidden and 1 file is selected  
**When** the user presses F6  
**Then** the second pane comes back with 1 ghost file, and no file has changed on disk

**AC15 (corner)**  
Traces to: WRF-R31  
**Given** a folder is moved with "merge", and 3 clashing files inside it are marked "skip"  
**When** the user presses Enter  
**Then** the 3 files are still in the source folder, and Werf lists them

**AC16 (corner)**  
Traces to: WRF-R50, WRF-R73  
**Given** ghost files are shown for 11 files  
**When** another program changes 1 of the source files before Enter  
**Then** the ghost file of that item is marked as changed  
**And** after Enter 10 files are copied, and the changed one is listed as skipped

**AC17 (corner)**  
Traces to: WRF-R31  
**Given** a target disk that does not tell capitals apart holds Photo.jpg  
**When** the user copies photo.jpg to it  
**Then** the ghost file is marked as a clash

**AC18 (corner)**  
Traces to: WRF-R06  
**Given** the user starts a drag of a file  
**When** the user presses Esc before letting go  
**Then** no file has changed on disk

**AC19 (main)**  
Traces to: WRF-R31  
**Given** a clash of file a.txt, where the one in the active pane was changed 1 day later  
**When** the user picks "compare"  
**Then** both items are shown next to each other with size, date and folder  
**And** the one in the active pane is marked as newer  
**And** no file has changed on disk

**AC20 (corner)**  
Traces to: WRF-R05, WRF-R31, WRF-R50  
**Given** both panes show the same folder, and 1 file is selected  
**When** the user presses F5  
**Then** no file has changed, and no ghost file is shown  
**And** Werf says that the file is already in that folder

**AC21 (corner)**  
Traces to: WRF-R18, WRF-R50, FLOW.06  
**Given** an online only file is selected, the other pane shows a folder on another disk, and the Mac has no network  
**When** the user presses F6  
**Then** Werf names the file and says that it could not be downloaded  
**And** the file is still online only in its folder, and no file with its name is in the other folder

**AC22 (corner)**  
Traces to: WRF-R73, WRF-R81  
**Given** ghost files with a choice for every clash are in the other pane  
**And** the user then opened another folder in that pane, so that they are out of view  
**When** the user presses Enter  
**Then** the plan does not run, and no file has changed on disk

**AC23 (main)**  
Traces to: WRF-R06  
**Given** a file and a folder B in the list of the same pane  
**When** the user drags the file over folder B and drops it there  
**Then** folder B lights up before the drop  
**And** the file is only in folder B

**AC24 (main)**  
Traces to: WRF-R06  
**Given** a file and a folder B on the same disk  
**When** the user drops the file on folder B while holding Option  
**Then** the file is in both folders

**AC25 (main)**  
Traces to: WRF-R06  
**Given** the panes show folders on two disks  
**When** the user drags a file to the other pane while holding Cmd  
**Then** the file is only in the folder of the other pane

**AC26 (corner)**  
Traces to: WRF-R31  
**Given** a clash of two files that waits for a choice  
**When** the user types the letters "a" and "r" without another key, and presses Enter  
**Then** no choice is made, and no file has changed

**AC27 (corner)**  
Traces to: WRF-R31  
**Given** a clash of two folders with the same name on a disk with a Trash  
**When** the user picks "replace" and presses Enter  
**Then** the new folder is in the target with everything in it, and nothing of the old folder is in it  
**And** the old folder is in the Trash as one item

**AC28 (corner)**  
Traces to: WRF-R31  
**Given** a clash of two folders with the same name on a disk without a Trash  
**When** the ghost files show  
**Then** "replace" is not offered, and Werf says why  
**And** merge, skip and keep both are offered

**AC29 (corner)**  
Traces to: WRF-R31, WRF-R50  
**Given** a folder "a" that lies inside another folder "a"  
**When** the user moves the inner folder to the folder that holds the outer one  
**Then** "replace" is not offered, and Werf says why  
**And** no file has changed
