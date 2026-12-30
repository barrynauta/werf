# US-5: [macOS] Make the places and the sidebar my own
- Status: Draft
- Type: Story
- Created: 2026-12-23
- Source: step 3 of Werf

## Description and acceptance criteria

**As a** user,
**I want** to add, remove and order places and favorites, and to hide sections I do not use,
**so that** the folders I use are one click away and nothing else is in the way.

Traces to: WRF-R07, WRF-R08, WRF-R44, WRF-R48, WRF-R66, FLOW.01, FLOW.14, AD-07, AD-10, I7

### How

Finder's list is read, never written (5.7). Own favorites are in favorites.json, places in places.json. The sections Claude sessions, tags and the stack come in later phases.

### Notes

- *Trial app:* the app cannot read Finder's favorites without Full Disk Access. With access is still to be tested; AC10 is the fallback.

Priority: P2

Independent test: with a made-up list of favorites, the user adds a folder between two of them, removes it again, and Finder's list has not changed.

Acceptance Criteria:

**AC1 (main)**  
Traces to: WRF-R07  
**Given** Werf has never run on this Mac, and 1 cloud drive is found  
**When** the user opens Werf  
**Then** the places row shows Home, Downloads, Documents, Desktop, Applications and that cloud drive

**AC2 (main)**  
Traces to: WRF-R08  
**Given** a folder in the active pane that is not a place  
**When** the user drops it between two buttons of the places row  
**Then** the row has a button for the folder at that spot  
**And** the folder itself has not moved

**AC3 (main)**  
Traces to: WRF-R08, WRF-R67  
**Given** a folder that is not a place  
**When** the user picks "Add to Places" in its right-click menu  
**Then** the row has a button for the folder

**AC4 (main)**  
Traces to: WRF-R08  
**Given** a place that the user added  
**When** the user removes it from the row  
**Then** the button is gone, and the folder and its contents are still on disk

**AC5 (main)**  
Traces to: WRF-R08  
**Given** the places row has the buttons A, B and C  
**When** the user drags button C to the front  
**Then** the order is C, A, B, also after a restart of Werf

**AC6 (main)**  
Traces to: WRF-R66  
**Given** an external disk and a shared location are connected  
**When** the user looks at the sidebar  
**Then** the disk is in the section with devices, and the shared location in its own section

**AC7 (main)**  
Traces to: WRF-R66  
**Given** Finder has the favorites A, B and C  
**When** the user adds D to the favorites in Finder  
**Then** Werf shows A, B, C and D

**AC8 (main)**  
Traces to: WRF-R66  
**Given** the favorites A and B, and a folder in the active pane  
**When** the user drags the folder between A and B  
**Then** a line shows the spot before the drop  
**And** after the drop the folder is a favorite between A and B  
**And** Finder's own list has not changed

**AC9 (main)**  
Traces to: WRF-R66  
**Given** an own favorite in Werf  
**When** the user removes it  
**Then** it is gone from the sidebar, and the folder is still on disk

**AC10 (main)**  
Traces to: WRF-R66, FLOW.01  
**Given** Werf has read Finder's favorites before, and now cannot read them  
**When** the user opens Werf  
**Then** the sidebar shows the last list it read, and Werf says so

**AC11 (main)**  
Traces to: WRF-R66  
**Given** the section with recent items is shown  
**When** the user picks "Hide" in the right-click menu of its title  
**Then** the section is hidden, also after a restart of Werf

**AC12 (main)**  
Traces to: WRF-R66  
**Given** all sections of the sidebar are hidden  
**When** the user right-clicks on the empty sidebar and shows the favorites  
**Then** the favorites are back

**AC13 (main)**  
Traces to: WRF-R66  
**Given** the user opened 12 folders in Werf  
**When** the user looks at the recent items  
**Then** the last 10 of those folders are shown

**AC14 (main)**  
Traces to: WRF-R44, FLOW.14  
**Given** a place whose folder does not exist any more  
**When** the user looks at the places row  
**Then** the button is still there and shown as missing

**AC15 (corner)**  
Traces to: WRF-R08  
**Given** a file in the active pane  
**When** the user drops it between two buttons of the places row  
**Then** no button is added and no file has changed  
**And** Werf says that only a folder can be a place

**AC16 (corner)**  
Traces to: WRF-R08, WRF-R66  
**Given** a folder that is already a favorite  
**When** the user drops it between two favorites  
**Then** the folder is in the list once, and Werf says so

**AC17 (corner)**  
Traces to: WRF-R48, WRF-R52  
**Given** favorites.json holds text that is not JSON  
**When** the user opens Werf  
**Then** Werf runs with Finder's favorites and says that its own list could not be read  
**And** the broken file is kept under another name

**AC18 (main)**  
Traces to: WRF-R66  
**Given** an external disk in the sidebar that no program uses  
**When** the user clicks its eject button  
**Then** the disk is ejected and gone from the sidebar

**AC19 (main)**  
Traces to: WRF-R66, FLOW.01  
**Given** Werf copies files to an external disk  
**When** the user clicks the eject button of that disk  
**Then** the disk stays connected, and Werf says that it is still copying  
**And** the copy goes on

**AC20 (corner)**  
Traces to: WRF-R66, FLOW.01  
**Given** another program has a file open on an external disk  
**When** the user clicks the eject button of that disk  
**Then** the disk stays connected, and Werf says that another program uses it
