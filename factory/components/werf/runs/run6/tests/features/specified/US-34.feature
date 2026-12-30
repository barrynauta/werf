# Generated from US-34.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-34 @P2
Feature: US-34 [macOS] Workspaces
  As a user,
  I want to keep the folders, files, apps and web pages of a project together under one name,
  so that I go back to a project with one click.

  @ui @D30
  @AC_US-34_AC1 @main @WRF-R38 @FLOW.10
  Scenario: US-34 AC1 (main)
    Given the left pane shows Plans and the right pane shows Photos
    When the user picks "Save as Workspace" and types Boat shed
    Then the sidebar has a section Workspaces with Boat shed in it

  @ui
  @AC_US-34_AC2 @main @WRF-R38 @FLOW.10
  Scenario: US-34 AC2 (main)
    Given the workspace Boat shed exists, and both panes show other folders
    When the user clicks Boat shed
    Then the left pane shows Plans and the right pane shows Photos
    And Back in each pane returns to the folder that was there

  @ui
  @AC_US-34_AC3 @main @WRF-R38 @WRF-R48
  Scenario: US-34 AC3 (main)
    Given the workspace Boat shed exists, with a pinned file
    When the user quits Werf and opens it again
    Then Boat shed is in the sidebar, with the same folders and the same pinned file

  @ui
  @AC_US-34_AC4 @main @WRF-R38 @WRF-R06
  Scenario: US-34 AC4 (main)
    Given the workspace Boat shed is in the sidebar
    When the user drags a file and a folder from a pane onto it
    Then both are pinned under Boat shed, and both are still in their own folder

  @ui
  @AC_US-34_AC5 @main @WRF-R38
  Scenario: US-34 AC5 (main)
    Given Boat shed has a pinned file and a pinned folder
    When the user clicks the file, and then the folder
    Then the active pane shows the folder of the file with the file selected, and then the pinned folder

  @ui @D30
  @AC_US-34_AC6 @main @WRF-R38 @WRF-R53
  Scenario: US-34 AC6 (main)
    Given the workspace Boat shed
    When the user picks "Add Web Page" and types an address that starts with https
    Then the address is pinned, and Werf has made no connection

  @ui
  @AC_US-34_AC7 @main @WRF-R38
  Scenario: US-34 AC7 (main)
    Given Boat shed has a pinned file, an app and a web page
    When the user picks "Open All"
    Then the file opens in its own app, the app starts, and the browser gets the address

  @ui
  @AC_US-34_AC8 @main @WRF-R38
  Scenario: US-34 AC8 (main)
    Given Boat shed has a pinned file
    When the user gives it the note "latest version"
    Then the note stands under its name in the sidebar, and the file itself is unchanged

  @ui
  @AC_US-34_AC9 @main @WRF-R38 @WRF-R71
  Scenario: US-34 AC9 (main)
    Given the workspace Boat shed exists
    When the user types boat in the one bar and picks it
    Then both panes show its folders

  @ui
  @AC_US-34_AC10 @main @WRF-R38
  Scenario: US-34 AC10 (main)
    Given Boat shed exists, and the panes show two other folders
    When the user picks "Use These Folders" on it
    Then from then on Boat shed opens those two folders

  @ui
  @AC_US-34_AC11 @main @WRF-R38
  Scenario: US-34 AC11 (main)
    Given Boat shed has pinned items
    When the user renames it, takes one item off, and removes the workspace
    Then each is done, and every file and folder is still where it was

  @ui
  @AC_US-34_AC12 @corner @FLOW.10
  Scenario: US-34 AC12 (corner)
    Given the folder Plans of the workspace was deleted
    When the user opens the workspace
    Then that pane shows the nearest folder that is still there and says so, and the other pane shows Photos

  @ui @NAT-07
  @AC_US-34_AC13 @corner @WRF-R38
  Scenario: US-34 AC13 (corner)
    Given a pinned file was moved away by another program
    When the user looks at the workspace
    Then the item is struck through and says that it is missing, and it stays until the user takes it off

  @ui
  @AC_US-34_AC14 @corner @WRF-R38
  Scenario: US-34 AC14 (corner)
    Given the second pane is hidden
    When the user opens a workspace with two folders
    Then the second pane is shown, with its folder

  @ui @NAT-18 @negative
  @AC_US-34_AC15 @corner @WRF-R38 @WRF-R53
  Scenario: US-34 AC15 (corner)
    Given the workspace Boat shed
    When the user types an address that does not start with http or https
    Then it is refused with the reason, and nothing is pinned

  @ui @negative
  @AC_US-34_AC16 @corner @WRF-R38
  Scenario: US-34 AC16 (corner)
    Given a workspace with 12 pinned items
    When the user picks "Open All"
    Then Werf asks once if it may open 12 items, and opens nothing before a yes

  @ui @NAT-18 @negative @D30
  @AC_US-34_AC17 @corner @WRF-R38 @WRF-R52
  Scenario: US-34 AC17 (corner)
    Given another program added a script to the pinned items of Boat shed, and also an address that starts with file://
    When the user picks "Open All"
    Then Werf names the script with its whole path and asks first; nothing opens before a yes, and the address is never opened

  @ui
  @AC_US-34_AC18 @corner @WRF-R38 @WRF-R36
  Scenario: US-34 AC18 (corner)
    Given the sidebar has the keyboard, on a workspace
    When the user presses the right arrow, the down arrow and Enter
    Then the workspace unfolds, its first item is chosen, and it is shown in the pane
