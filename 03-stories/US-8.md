# US-8: [macOS] Big copies in the background, and quitting safely
- Status: Draft
- Type: Story
- Created: 2026-12-23
- Source: step 3 of Werf

## Description and acceptance criteria

**As a** user,
**I want** to go on working while files are copied, and to be asked before a running copy is stopped,
**so that** the window stays usable during big copies.

Traces to: WRF-R30, WRF-R50, FLOW.03, AD-06, I2

### How

Two lanes: long work runs one item at a time, and quick work on one disk does not wait behind it (6.1). Quitting is in 6.11.

### Notes

- *Build order:* terminals and Claude sessions in the quit question come with phase 2.

Priority: P1

Independent test: during a copy of 5 GB to another disk the user renames a file, closes the window, opens it from the Dock and quits; Werf asks first.

Acceptance Criteria:

**AC1 (main)**  
Traces to: WRF-R30  
**Given** a copy of 5 GB to another disk is running  
**When** the user opens another folder  
**Then** the folder is shown within 1 second, and the copy goes on

**AC2 (main)**  
Traces to: WRF-R30  
**Given** a copy is running  
**When** the user looks at the queue  
**Then** it shows the progress of the run and a button to pause it

**AC3 (main)**  
Traces to: WRF-R30  
**Given** a copy is running  
**When** the user presses pause  
**Then** the amount copied is the same after 5 seconds, and the button offers to go on

**AC4 (main)**  
Traces to: WRF-R30  
**Given** a copy is running  
**When** the user closes the window  
**Then** the copy goes on, and a click in the Dock brings the window back with its progress

**AC5 (main)**  
Traces to: WRF-R30  
**Given** nothing is running  
**When** the user quits  
**Then** Werf ends without a question

**AC6 (main)**  
Traces to: WRF-R30  
**Given** a copy is running  
**When** the user quits  
**Then** Werf shows one question that names the copy, with three choices: finish and then quit, quit now, cancel

**AC7 (main)**  
Traces to: WRF-R30  
**Given** the quit question is shown during a copy of 3 files  
**When** the user picks "finish and then quit"  
**Then** the 3 files are complete in the target, and then Werf ends

**AC8 (main)**  
Traces to: WRF-R30, FLOW.03  
**Given** the quit question is shown, with 1 of 3 files done  
**When** the user picks "quit now"  
**Then** Werf ends, 1 file is in the target, and there is no temporary file of Werf

**AC9 (main)**  
Traces to: WRF-R30  
**Given** a copy is running  
**When** the user logs out of the Mac  
**Then** Werf shows the same question

**AC10 (main)**  
Traces to: WRF-R30, WRF-R50  
**Given** Werf was stopped by a crash during a copy  
**When** the user opens Werf  
**Then** Werf names the items that were not finished

**AC11 (corner)**  
Traces to: WRF-R30  
**Given** a copy of 5 GB to another disk is running  
**When** the user renames a file in a folder outside that copy  
**Then** the file has its new name before the copy ends

**AC12 (corner)**  
Traces to: WRF-R30  
**Given** the user picked "finish and then quit"  
**When** the target disk becomes full  
**Then** the run pauses, and the quit question is shown again

**AC13 (corner)**  
Traces to: WRF-R30  
**Given** the user picked "finish and then quit"  
**When** the user presses F5 on another selection  
**Then** no new run starts, and Werf says why

**AC14 (corner)**  
Traces to: WRF-R30, FLOW.03  
**Given** a copy to an external disk is running  
**When** the disk is pulled out  
**Then** the item ends as failed with the reason, and its source is unchanged  
**And** Werf still runs

**AC15 (main)**  
Traces to: WRF-R30, WRF-R50  
**Given** a copy of 3 files that was paused halfway through the second file  
**When** the user picks the button to go on  
**Then** at the end of the run the 3 files are in the target with the content of their source

**AC16 (main)**  
Traces to: WRF-R30, FLOW.03  
**Given** a move of 5 files to another disk is running, and 2 files are done  
**When** the user cancels the run in the queue  
**Then** the 2 files are in the target, and the other 3 are unchanged in their old folder  
**And** there is no temporary file of Werf

**AC17 (main)**  
Traces to: WRF-R30  
**Given** a copy of 3 files that takes 15 seconds, and another application is in front  
**When** the copy ends  
**Then** macOS shows one notification that names 3 items and no file name

**AC18 (main)**  
Traces to: WRF-R30  
**Given** a copy that already ran for 15 seconds, and the window of Werf is closed  
**When** the copy pauses because the disk is full  
**Then** macOS shows a notification that it is paused

**AC19 (corner)**  
Traces to: WRF-R30  
**Given** Werf is in front, or the setting for notifications is off  
**When** a copy of 15 seconds ends  
**Then** macOS shows no notification of Werf
