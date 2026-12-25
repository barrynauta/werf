# US-3: [macOS] Browse in two panes
- Status: Draft
- Type: Story
- Created: 2026-12-23
- Source: step 3 of Werf

## Description and acceptance criteria

**As a** user,
**I want** to see two folders next to each other and go through folders in both,
**so that** I see source and target at the same time.

Traces to: WRF-R01, WRF-R02, WRF-R04, WRF-R05, WRF-R09, WRF-R10, WRF-R45, WRF-R46, WRF-R50, WRF-R54, WRF-R60, WRF-R62, WRF-R70, WRF-R81, FLOW.01, AD-02, AD-20

### How

List view only in phase 1. Names come first, then sizes. Times are measured over 20 runs on the owner's Mac, and 95% must meet them.

### Notes

- *Build order:* icons, columns, tags, git status and grouping are later phases.

Priority: P1

Independent test: with two test folders of 1,000 items, the user goes down, up, back and forward in both panes with mouse and keyboard.

Acceptance Criteria:

**AC1 (main)**  
Traces to: WRF-R01, WRF-R02  
**Given** Werf has never run on this Mac  
**When** the user opens Werf  
**Then** one window shows two panes side by side, each with a folder

**AC2 (main)**  
Traces to: WRF-R01  
**Given** an item is selected in the left pane  
**When** the user selects 2 items in the right pane  
**Then** the left pane still has 1 selected item and the right pane has 2

**AC3 (main)**  
Traces to: WRF-R04, WRF-R05  
**Given** the left pane is active  
**When** the user presses Tab  
**Then** the right pane has the coloured header and the bold title  
**And** the left pane is shown at 70% strength, or stronger where the contrast of 4.5 to 1 needs it

**AC4 (main)**  
Traces to: WRF-R62  
**Given** the active pane shows a folder 4 levels deep  
**When** the user clicks on the second part of the path  
**Then** the pane shows that folder, and the breadcrumbs end with it, highlighted

**AC5 (main)**  
Traces to: WRF-R70  
**Given** the user went from folder A to B to C in one tab of the left pane and opened D in the right pane  
**And** the left pane is active  
**When** the user presses Cmd-[  
**Then** the left pane shows B, and the right pane still shows D

**AC6 (main)**  
Traces to: WRF-R70  
**Given** a new tab in which only one folder was opened  
**When** the user looks at the buttons Back and Forward  
**Then** both are grey

**AC7 (main)**  
Traces to: WRF-R81  
**Given** a list sorted by name  
**When** the user clicks on the header of the size column  
**Then** the list is sorted by size  
**And** after a restart of Werf this folder is still sorted by size, and another folder by name

**AC8 (main)**  
Traces to: WRF-R81  
**Given** a list sorted by size  
**When** the user clicks on the header of the size column again  
**Then** the order is reversed

**AC9 (main)**  
Traces to: WRF-R60  
**Given** a folder that shows name, size, date modified and kind  
**When** the user switches on date added for this pane  
**Then** the list shows the column date added  
**And** the same folder shows it again after a restart of Werf

**AC10 (main)**  
Traces to: WRF-R09  
**Given** a folder with a subfolder of 5,000 files  
**When** the user opens the folder  
**Then** the names are shown while the size of the subfolder still has the mark for counting  
**And** when the count ends, the size of the subfolder is shown

**AC11 (main)**  
Traces to: WRF-R09  
**Given** a folder with a subfolder, and folder sizes on  
**When** the user switches folder sizes off  
**Then** the subfolder is shown without a size

**AC12 (main)**  
Traces to: WRF-R10  
**Given** a folder with 1 hidden and 3 other files, and hidden files off  
**When** the user presses the button for hidden files  
**Then** the list shows 4 files, and the button shows that hidden files are on

**AC13 (main)**  
Traces to: WRF-R50  
**Given** a folder on a local disk is open  
**When** another program makes a file in it, renames a second one and deletes a third  
**Then** the list shows the three changes within 2 seconds

**AC14 (main)**  
Traces to: WRF-R45  
**Given** two folders of 1,000 items were open when Werf was closed  
**When** the user opens Werf  
**Then** the user can select an item within 2 seconds

**AC15 (main)**  
Traces to: WRF-R45, WRF-R46  
**Given** a folder of 10,000 items and a folder of 20,000 items  
**When** the user opens each one  
**Then** the names and dates of the first are shown within 1 second and those of the second within 3 seconds  
**And** a click in the second shows its selection within 200 milliseconds

**AC16 (main)**  
Traces to: WRF-R54, FLOW.01  
**Given** the user did not give Werf Full Disk Access  
**When** the user opens a folder that macOS protects  
**Then** Werf says why it cannot show the folder, with a button that opens the system setting  
**And** the pane keeps the folder it showed

**AC17 (main)**  
Traces to: FLOW.01  
**Given** a folder on an external disk is open in the left pane  
**When** the disk is ejected  
**Then** the left pane shows the nearest folder above it that exists, else the home folder, and says so

**AC18 (corner)**  
Traces to: WRF-R46  
**Given** a folder of 100,000 items  
**When** the user opens it  
**Then** all 100,000 items are in the list, and Werf still runs

**AC19 (corner)**  
Traces to: WRF-R50, WRF-R81  
**Given** a list sorted by size with 2 selected items  
**When** another program changes the size of one of them so that its place in the order changes  
**Then** the same 2 items are still selected

**AC20 (corner)**  
Traces to: WRF-R09, WRF-R18  
**Given** a folder with 3 online only files of 10 MB each  
**When** Werf counts the size of the folder  
**Then** the size shown is 30 MB, and the 3 files are still online only on disk

**AC21 (corner)**  
Traces to: WRF-R70  
**Given** the folder that Back leads to was deleted  
**When** the user presses Cmd-[  
**Then** the pane shows the nearest folder above it that exists, and says so

**AC22 (main)**  
Traces to: WRF-R50  
**Given** a folder on a network disk is open in the pane that is not active  
**And** another computer made one file in it and deleted another  
**When** the user makes that pane active  
**Then** the list shows the new file and not the deleted one

**AC23 (main)**  
Traces to: WRF-R81  
**Given** a folder that holds the folders B and D and the files a.txt and c.txt  
**When** the user sorts the list by name, by size and by date, each also reversed  
**Then** B and D stand above a.txt and c.txt every time

**AC24 (corner)**  
Traces to: WRF-R50, WRF-R10  
**Given** an exFAT disk with one file photo.jpg that has a Finder tag, and hidden files on  
**When** the user opens that disk  
**Then** the list shows photo.jpg and no item ._photo.jpg
