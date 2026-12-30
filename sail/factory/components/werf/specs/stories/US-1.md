# US-1: [macOS] A download goes to a cloud folder
- Status: Draft
- Type: Story
- Created: 2026-12-23
- Source: step 3 of Werf

## Description and acceptance criteria

**As a** user,
**I want** to drag a file from Downloads onto a place or a folder in the sidebar,
**so that** the file is where it belongs without opening that folder first.

Traces to: WRF-R06, WRF-R07, WRF-R17, WRF-R18, WRF-R21, WRF-R31, WRF-R66, WRF-R73, WRF-R81, FLOW.03, FLOW.06, AD-03

### How

The first walkthrough situation. The places row and the sidebar are drop targets. The planner (6.1) decides move or copy from the disk of source and target. A cloud drive that its app keeps in the home folder is on the same disk, so a drag there is a move.

### Notes

- *AI:* the criteria on a drive that disappears, on several items and on a drop in the same folder are added by AI.

Priority: P1

Independent test: with a test folder as Downloads and a second one as a cloud drive, one drag moves the newest file, and the file is only in the second folder.

Acceptance Criteria:

**AC1 (main)**  
Traces to: WRF-R81  
**Given** the user has not changed the sort order of Downloads  
**And** Downloads holds a file added 2 days ago and a file added 1 minute ago  
**When** the user opens Downloads with a click on its place  
**Then** the file added 1 minute ago is the first file of the list, below the folders

**AC2 (main)**  
Traces to: WRF-R06, WRF-R07, WRF-R17  
**Given** a file in Downloads and a cloud drive on the same disk with a button in the places row  
**And** no item with that name is in the top folder of the drive  
**When** the user drops the file on that button  
**Then** the file is in the top folder of the drive  
**And** it is no longer in Downloads  
**And** both panes still show the folders they showed before

**AC3 (main)**  
Traces to: WRF-R06, WRF-R66  
**Given** a file in the active pane and a favorite in the sidebar for a folder on the same disk  
**When** the user drops the file on that favorite  
**Then** the file is in that folder and no longer in the first one  
**And** the list of favorites has not changed

**AC4 (main)**  
Traces to: WRF-R06  
**Given** a file on the internal disk and a place for a folder on another disk  
**When** the user drops the file on that place  
**Then** the file is in both folders

**AC5 (main)**  
Traces to: WRF-R06, WRF-R31, WRF-R73  
**Given** the folder of a place already has an item with the name of the dragged file  
**And** that folder is not open in a pane  
**When** the user drops the file on that place  
**Then** the folder opens in a new tab in the other pane with the ghost file and the name clash marked  
**And** no file has changed on disk

**AC6 (main)**  
Traces to: WRF-R06, WRF-R73  
**Given** the setting for ghost files is 10 items and 11 items are selected  
**And** the folder of a place is not open in a pane  
**When** the user drops the selection on that place  
**Then** the folder opens in a new tab in the other pane with 11 ghost files  
**And** no file has changed on disk

**AC7 (main)**  
Traces to: WRF-R32  
**Given** the user has just moved a file by a drop on a place  
**When** the user presses Cmd-Z  
**Then** the file is back in the folder it came from and no longer in the folder of the place

**AC8 (main)**  
Traces to: WRF-R17, WRF-R21, WRF-R66  
**Given** the apps of 3 cloud drives, one of them pCloud Drive, have their folders on the Mac  
**When** the user opens Werf  
**Then** the sidebar shows 3 cloud drives, and a click on each one opens its top folder

**AC9 (main)**  
Traces to: WRF-R18  
**Given** a cloud folder with 1 file that is only online and 1 file that is on the Mac  
**When** the user opens that folder  
**Then** the first file has the mark for online only and the second has not  
**And** the first file is still online only on disk

**AC10 (main)**  
Traces to: WRF-R17, FLOW.06  
**Given** a cloud drive in the sidebar whose folder is not available, because its app does not run  
**When** the user clicks on that drive  
**Then** the sidebar shows the drive as unavailable, and Werf still runs

**AC11 (corner)**  
Traces to: WRF-R06  
**Given** a file in the active pane and a place for the folder that the file is already in  
**When** the user drops the file on that place  
**Then** no file has changed  
**And** Werf says that the file is already in that folder

**AC12 (corner)**  
Traces to: WRF-R06, WRF-R50  
**Given** the second pane is hidden, and a drop needs ghost files in a folder that is not in view  
**When** the user drops the file on the place of that folder  
**Then** the second pane comes back and shows that folder with the ghost files

**AC13 (corner)**  
Traces to: WRF-R06, WRF-R31  
**Given** the user drags a folder over a place inside that same folder  
**When** the user drops it there  
**Then** no file has changed  
**And** Werf says that a folder cannot go into itself
