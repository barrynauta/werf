# Generated from US-29.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-29 @P1
Feature: US-29 [macOS] Icons, list or columns
  As a user,
  I want to see a folder as icons, as a list or as columns,
  so that a folder of photos and a folder of documents each look the way that helps.

  @ui
  @AC_US-29_AC1 @main @WRF-R59
  Scenario: US-29 AC1 (main)
    Given a folder is open as a list
    When the user picks icons, and then columns
    Then the pane shows each view, and the control shows which one is active

  @ui
  @AC_US-29_AC2 @main @WRF-R59
  Scenario: US-29 AC2 (main)
    Given the left pane shows icons
    When the user looks at the right pane
    Then it still shows its own view

  @ui
  @AC_US-29_AC3 @main @WRF-R59
  Scenario: US-29 AC3 (main)
    Given a folder was left as icons
    When the user opens it again after a restart
    Then it shows icons

  @ui
  @AC_US-29_AC4 @main @WRF-R59
  Scenario: US-29 AC4 (main)
    Given a folder that was never opened, with 9 files of which 5 are images
    When the user opens it
    Then it shows icons

  @ui
  @AC_US-29_AC5 @main @WRF-R59
  Scenario: US-29 AC5 (main)
    Given two folders that were never opened: one with 10 files of which 5 are images, one with 4 files that are all images
    When the user opens each
    Then both show a list

  @ui
  @AC_US-29_AC6 @main @WRF-R59
  Scenario: US-29 AC6 (main)
    Given the same folder is open in both panes
    When the user changes the view in one
    Then the other one does not change

  @ui
  @AC_US-29_AC7 @main @WRF-R64
  Scenario: US-29 AC7 (main)
    Given a folder is open as icons
    When the user moves the slider
    Then the thumbnails get larger or smaller at once, and the size is kept

  @ui
  @AC_US-29_AC8 @main @WRF-R59 @WRF-R36
  Scenario: US-29 AC8 (main)
    Given a folder is open as icons
    When the user presses the four arrow keys, Enter and Cmd-Down
    Then the selection moves in all four directions, Enter renames and Cmd-Down opens

  @ui
  @AC_US-29_AC9 @main @WRF-R59
  Scenario: US-29 AC9 (main)
    Given a folder is open as columns
    When the user selects a folder in it
    Then its contents appear in the next column

  @ui
  @AC_US-29_AC10 @main @WRF-R59 @WRF-R36
  Scenario: US-29 AC10 (main)
    Given a folder is open as columns, and a folder in it is selected
    When the user presses the right arrow, the down arrow and the left arrow
    Then the selection goes into the next column, one item down, and back to the folder

  @ui
  @AC_US-29_AC11 @main @WRF-R59 @WRF-R05 @WRF-R14
  Scenario: US-29 AC11 (main)
    Given columns are open three folders deep in the pane that is not active, with a file selected in the third
    When the user copies a file to that pane with F5
    Then it is in the folder of the third column, and the path above names that folder

  @ui
  @AC_US-29_AC12 @main @WRF-R59 @WRF-R81
  Scenario: US-29 AC12 (main)
    Given a folder is sorted by size, largest first
    When the user switches to icons and to columns
    Then both have that order, with the folders above the files

  @ui
  @AC_US-29_AC13 @main @WRF-R19 @V6
  Scenario: US-29 AC13 (main)
    Given a folder of photos that are only online
    When the user opens it as icons
    Then each photo shows an icon, and all are still online only

  @ui
  @AC_US-29_AC14 @main @WRF-R59 @WRF-R05
  Scenario: US-29 AC14 (main)
    Given columns are open three folders deep, and a file is selected in the last one
    When the user presses F5
    Then the file is copied to the folder of the other pane

  @ui
  @AC_US-29_AC15 @main @WRF-R59 @WRF-R73
  Scenario: US-29 AC15 (main)
    Given a pane with icons, and one with columns
    When the user copies 12 files to it
    Then the ghost files stand in that view, before Enter

  @ui
  @AC_US-29_AC16 @main @WRF-R59 @WRF-R91
  Scenario: US-29 AC16 (main)
    Given a pane with icons, and one with columns
    When the user drags files out of it to the other pane
    Then they are moved or copied as from a list

  @ui
  @AC_US-29_AC17 @main @WRF-R46 @A12
  Scenario: US-29 AC17 (main)
    Given a folder of 10,000 items is open as a list
    When the user switches to icons and to columns, 20 times
    Then in 19 of 20 times the new view is there within 500 ms; thumbnails may follow

  @ui
  @AC_US-29_AC18 @main @WRF-R83
  Scenario: US-29 AC18 (main)
    Given a session that is allowed has opened a tab of its own
    When it asks for icons in that tab
    Then the tab shows icons when the user clicks it, and the view of the tabs of the user has not changed

  @ui
  @AC_US-29_AC19 @corner @WRF-R46
  Scenario: US-29 AC19 (corner)
    Given a folder of 20,000 photos is open as icons
    When the user scrolls from top to bottom
    Then scrolling goes on without a stop of more than 200 ms, and memory stays below 500 MB

  @ui
  @AC_US-29_AC20 @corner @WRF-R59 @WRF-R61
  Scenario: US-29 AC20 (corner)
    Given a pane of 280 points wide shows columns
    When the user walks four folders deep
    Then the last two columns can be read, and the others are reached by scrolling

  @ui @NAT-07 @negative
  @AC_US-29_AC21 @corner @WRF-R59
  Scenario: US-29 AC21 (corner)
    Given columns are open three folders deep
    When another program removes the folder of the second column
    Then the pane shows the nearest folder that is still there, and says so
