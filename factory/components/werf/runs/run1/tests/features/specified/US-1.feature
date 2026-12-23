# Generated from US-1.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-1 @P1
Feature: US-1 [macOS] A download goes to a cloud folder
  As a user,
  I want to drag a file from Downloads onto a place or a folder in the sidebar,
  so that the file is where it belongs without opening that folder first.

  @ui @wip
  @AC_US-1_AC1 @main @WRF-R81
  Scenario: US-1 AC1 (main)
    Given the user has not changed the sort order of Downloads
    And Downloads holds a file added 2 days ago and a file added 1 minute ago
    When the user opens Downloads with a click on its place
    Then the file added 1 minute ago is the first file of the list, below the folders

  @AC_US-1_AC2 @main @WRF-R06 @WRF-R07 @WRF-R17
  Scenario: US-1 AC2 (main)
    Given a file in Downloads and a cloud drive on the same disk with a button in the places row
    And no item with that name is in the top folder of the drive
    When the user drops the file on that button
    Then the file is in the top folder of the drive
    And it is no longer in Downloads
    And both panes still show the folders they showed before

  @AC_US-1_AC3 @main @WRF-R06 @WRF-R66
  Scenario: US-1 AC3 (main)
    Given a file in the active pane and a favorite in the sidebar for a folder on the same disk
    When the user drops the file on that favorite
    Then the file is in that folder and no longer in the first one
    And the list of favorites has not changed

  @AC_US-1_AC4 @main @WRF-R06
  Scenario: US-1 AC4 (main)
    Given a file on the internal disk and a place for a folder on another disk
    When the user drops the file on that place
    Then the file is in both folders

  @AC_US-1_AC5 @main @WRF-R06 @WRF-R31 @WRF-R73
  Scenario: US-1 AC5 (main)
    Given the folder of a place already has an item with the name of the dragged file
    And that folder is not open in a pane
    When the user drops the file on that place
    Then the folder opens in a new tab in the other pane with the ghost file and the name clash marked
    And no file has changed on disk

  @AC_US-1_AC6 @main @WRF-R06 @WRF-R73
  Scenario: US-1 AC6 (main)
    Given the setting for ghost files is 10 items and 11 items are selected
    And the folder of a place is not open in a pane
    When the user drops the selection on that place
    Then the folder opens in a new tab in the other pane with 11 ghost files
    And no file has changed on disk

  @AC_US-1_AC7 @main @WRF-R32
  Scenario: US-1 AC7 (main)
    Given the user has just moved a file by a drop on a place
    When the user presses Cmd-Z
    Then the file is back in the folder it came from and no longer in the folder of the place

  @ui @wip
  @AC_US-1_AC8 @main @WRF-R17 @WRF-R21 @WRF-R66
  Scenario: US-1 AC8 (main)
    Given the apps of 3 cloud drives, one of them pCloud Drive, have their folders on the Mac
    When the user opens Werf
    Then the sidebar shows 3 cloud drives, and a click on each one opens its top folder

  @ui @wip
  @AC_US-1_AC9 @main @WRF-R18
  Scenario: US-1 AC9 (main)
    Given a cloud folder with 1 file that is only online and 1 file that is on the Mac
    When the user opens that folder
    Then the first file has the mark for online only and the second has not
    And the first file is still online only on disk

  @ui @wip
  @AC_US-1_AC10 @main @WRF-R17 @FLOW.06
  Scenario: US-1 AC10 (main)
    Given a cloud drive in the sidebar whose folder is not available, because its app does not run
    When the user clicks on that drive
    Then the sidebar shows the drive as unavailable, and Werf still runs

  @negative
  @AC_US-1_AC11 @corner @WRF-R06
  Scenario: US-1 AC11 (corner)
    Given a file in the active pane and a place for the folder that the file is already in
    When the user drops the file on that place
    Then no file has changed
    And Werf says that the file is already in that folder

  @ui @wip
  @AC_US-1_AC12 @corner @WRF-R06 @WRF-R50
  Scenario: US-1 AC12 (corner)
    Given the second pane is hidden, and a drop needs ghost files in a folder that is not in view
    When the user drops the file on the place of that folder
    Then the second pane comes back and shows that folder with the ghost files

  @negative
  @AC_US-1_AC13 @corner @WRF-R06 @WRF-R31
  Scenario: US-1 AC13 (corner)
    Given the user drags a folder over a place inside that same folder
    When the user drops it there
    Then no file has changed
    And Werf says that a folder cannot go into itself
