# US-2: [macOS] Find a file whose name I forgot
- Status: Draft
- Type: Story
- Created: 2026-12-23
- Source: step 3 of Werf

## Description and acceptance criteria

**As a** user,
**I want** to find a file by a few words I remember, also words inside the file,
**so that** I find a file whose name I forgot.

Traces to: WRF-R11, WRF-R19, WRF-R49, WRF-R53, WRF-R71, WRF-R86, FLOW.09, AD-19, I7

### How

The second walkthrough situation. The one bar asks Spotlight (5.7): the open folder first, the whole Mac after a switch, at most 200 results with the rest counted, 10 seconds at most. "Ask Claude" for a vague search is phase 5.

### Notes

- *Build order:* "Ask Claude" and the nearest matches after it come in phase 5. In phase 1 a search without a result says so.
- *S2:* the space bar shows a found file in the floating Quick Look of macOS. The preview area follows in phase 3.

Priority: P1

Independent test: with 3 made-up files in an indexed test folder, a word that is only inside one of them finds that file and opens its folder.

Acceptance Criteria:

**AC1 (main)**  
Traces to: WRF-R86  
**Given** a text file named a7.txt in a subfolder of the open folder, with the words "notice period" in it, indexed by Spotlight  
**When** the user types "notice period" in the one bar and picks "Find in files"  
**Then** a7.txt is in the results with its folder

**AC2 (main)**  
Traces to: WRF-R86  
**Given** a file that matches is outside the open folder  
**And** the results show the open folder only  
**When** the user switches the search to the whole Mac  
**Then** that file is in the results

**AC3 (main)**  
Traces to: WRF-R86  
**Given** 2 PDF files and 1 text file match the words, and one PDF was changed in the last 7 days  
**When** the user limits the search to PDF files changed in the last 7 days  
**Then** the results show only that one PDF file

**AC4 (corner)**  
Traces to: WRF-R71, WRF-R86  
**Given** a result in the one bar  
**When** the user presses Enter on it  
**Then** the active pane shows the folder of that file with the file selected

**AC5 (main)**  
Traces to: WRF-R71, WRF-R86  
**Given** a typed text that matches 5 items in the open folder  
**When** the one bar shows the matches  
**Then** the line "Find in files" is under them

**AC6 (main)**  
Traces to: WRF-R53, WRF-R86  
**Given** a connection monitor that counts the network connections of Werf  
**When** the user runs 5 searches  
**Then** the monitor counts 0 connections of Werf

**AC7 (main)**  
Traces to: WRF-R86, FLOW.09  
**Given** the open folder is on a disk that Spotlight does not index  
**When** the user picks "Find in files"  
**Then** Werf says that this disk is not indexed

**AC8 (main)**  
Traces to: WRF-R49, FLOW.09  
**Given** Spotlight gives no answer for 10 seconds  
**When** the user picks "Find in files"  
**Then** after 10 seconds Werf says that Spotlight does not answer  
**And** filter, go to folder and commands in the one bar work

**AC9 (main)**  
Traces to: WRF-R86, FLOW.09  
**Given** no file matches the words  
**When** the user picks "Find in files"  
**Then** Werf says that nothing was found and shows the words it searched for

**AC10 (corner)**  
Traces to: WRF-R52, WRF-R86  
**Given** a file named made-up.txt that does not hold the text below  
**When** the user searches for: x" || kMDItemFSName == "*  
**Then** the text is searched as plain words, and made-up.txt is not in the results

**AC11 (corner)**  
Traces to: WRF-R86  
**Given** 250 files match the words  
**When** the user picks "Find in files"  
**Then** 200 results are shown, and Werf says that there are 50 more

**AC12 (corner)**  
Traces to: WRF-R86  
**Given** a result whose file was deleted after the search  
**When** the user presses Enter on it  
**Then** Werf says that the file is gone, and the pane keeps its folder

**AC13 (corner)**  
Traces to: WRF-R86, WRF-R18  
**Given** a result that is an online only file  
**When** the results are shown  
**Then** the result has the mark for online only  
**And** the file is still online only on disk

**AC14 (main)**  
Traces to: WRF-R11  
**Given** a found PDF file is selected in the active pane  
**When** the user presses the space bar  
**Then** the Quick Look window shows that file  
**And** the space bar closes it again

**AC15 (main)**  
Traces to: WRF-R11, WRF-R19  
**Given** a selected file that is only online  
**When** the user presses the space bar  
**Then** its name, size and date are shown  
**And** the file is still online only on disk

**AC16 (main)**  
Traces to: WRF-R11, WRF-R53  
**Given** a selected web page file that points to a picture on a test server  
**When** the user presses the space bar  
**Then** the text of the file is shown  
**And** the test server counts 0 connections

**AC17 (main)**  
Traces to: WRF-R11, WRF-R67  
**Given** a selected file  
**When** the user picks "Quick Look" in the right-click menu  
**Then** the Quick Look window shows that file
