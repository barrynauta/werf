# US-4: [macOS] Arrange the window and the tabs
- Status: Draft
- Type: Story
- Created: 2026-12-23
- Source: step 3 of Werf

## Description and acceptance criteria

**As a** user,
**I want** to resize, hide and bring back the parts of the window, and to keep folders open in tabs,
**so that** the window fits what I am doing and is the same the next time.

Traces to: WRF-R02, WRF-R37, WRF-R48, WRF-R61, WRF-R67, WRF-R92, FLOW.02, FLOW.10, AD-02, AD-07

### How

The areas that have something to show in phase 1 are the sidebar, the places row and the second pane. The buttons of the lower and right area come with the phase that fills them. Sizes and tabs are in window.json.

### Notes

- *Benefit:* taken together from the reasons of WRF-R37 and WRF-R92.

Priority: P2

Independent test: the user makes one pane wider, hides the sidebar, opens a second tab, quits and starts Werf again, and finds the same window.

Acceptance Criteria:

**AC1 (main)**  
Traces to: WRF-R92  
**Given** two panes of equal width  
**When** the user drags the divider to the right  
**Then** the left pane is wider and the right pane is narrower  
**And** no file has changed

**AC2 (main)**  
Traces to: WRF-R92  
**Given** two panes of unequal width  
**When** the user double-clicks on the divider  
**Then** both panes are equally wide

**AC3 (main)**  
Traces to: WRF-R92  
**Given** the edge of the sidebar was dragged  
**When** the user double-clicks on that edge  
**Then** the sidebar has the width of the first start

**AC4 (main)**  
Traces to: WRF-R92  
**Given** the user drags the divider as far to the right as the screen goes  
**When** the user lets go  
**Then** the right pane is 280 points wide and still shown

**AC5 (main)**  
Traces to: WRF-R92  
**Given** a pane of 280 points with the columns name, size, date modified and kind  
**When** the user looks at the list  
**Then** the name column is shown, and at least one of the other columns is not

**AC6 (main)**  
Traces to: WRF-R02  
**Given** two panes, the right one shows folder B  
**When** the user presses the key Cmd-\ twice  
**Then** after the first press one pane is shown  
**And** after the second press the right pane is back and shows folder B

**AC7 (main)**  
Traces to: WRF-R61  
**Given** the sidebar is shown  
**When** the user presses its button in the toolbar  
**Then** the sidebar is hidden, and the button shows that it is off

**AC8 (main)**  
Traces to: WRF-R37, FLOW.10  
**Given** the left pane has 3 tabs with folders A, B and C, and B is in front  
**When** the user quits Werf and opens it again  
**Then** the left pane has the tabs A, B and C, and B is in front

**AC9 (main)**  
Traces to: WRF-R61, WRF-R92  
**Given** the sidebar is hidden and the left pane takes 70% of the width of both panes  
**When** the user quits Werf and opens it again  
**Then** the sidebar is hidden and the left pane takes 70% of the width of both panes

**AC10 (main)**  
Traces to: FLOW.02  
**Given** the second pane is hidden, and its folder was deleted  
**When** the user presses Cmd-\ once  
**Then** the second pane shows the nearest folder above it that exists

**AC11 (corner)**  
Traces to: WRF-R92  
**Given** a wide sidebar and two panes in a window of 1,400 points  
**When** the user makes the window as narrow as it goes  
**Then** each pane is still at least 280 points wide and the sidebar at least 160

**AC12 (corner)**  
Traces to: WRF-R36, WRF-R92  
**Given** two panes of unequal width  
**When** the user runs the command for equal panes in the one bar  
**Then** both panes are equally wide

**AC13 (corner)**  
Traces to: WRF-R37, WRF-R48, FLOW.10  
**Given** a tab whose folder is on a disk that is not connected  
**When** the user opens Werf  
**Then** the tab shows the nearest folder that exists, else the home folder, and says so  
**And** the other tabs show their own folders

**AC14 (main)**  
Traces to: WRF-R37  
**Given** the left pane has one tab, with folder A  
**When** the user opens a second tab in it and goes to folder B there  
**Then** the left pane has two tabs, B is in front, and the first tab still shows A

**AC15 (main)**  
Traces to: WRF-R67  
**Given** a folder B in the active pane  
**When** the user picks "Open in New Tab" in the right-click menu of B  
**Then** the same pane has one more tab, in front, that shows B

**AC16 (main)**  
Traces to: WRF-R67  
**Given** a folder B in the active pane, and the second pane is hidden  
**When** the user picks "Open in Other Pane" in the right-click menu of B  
**Then** the second pane is shown with B in a new tab  
**And** its other tabs show their own folders
