# Generated from US-15.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-15 @P1
Feature: US-15 [macOS] Collect files on the boat and launch them
  As a user,
  I want to put items from several folders on the boat and then do one thing with all of them,
  so that I do not have to repeat the same step in every folder.

  @ui
  @AC_US-15_AC1 @main @WRF-R24 @WRF-R76
  Scenario: US-15 AC1 (main)
    Given the boat is empty, and 2 files are selected in a pane
    When the user drags them onto the boat
    Then the boat says that it holds 2 items, with their total size
    And both files are still in their folder

  @ui
  @AC_US-15_AC2 @main @WRF-R24
  Scenario: US-15 AC2 (main)
    Given 2 files in one folder are on the boat
    When the user adds 1 file from another folder with "Put on the Boat"
    Then the boat holds 3 items

  @ui
  @AC_US-15_AC3 @main @WRF-R25
  Scenario: US-15 AC3 (main)
    Given 3 items are on the boat
    When the user quits Werf and opens it again
    Then the same 3 items are on the boat

  @ui
  @AC_US-15_AC4 @main @WRF-R26 @FLOW.07
  Scenario: US-15 AC4 (main)
    Given 3 items from two folders are on the boat, and a third folder is open in the active pane
    When the user picks "Move here" under "Launch"
    Then the 3 items are in the third folder
    And the boat is empty

  @ui
  @AC_US-15_AC5 @main @WRF-R26
  Scenario: US-15 AC5 (main)
    Given 3 items are on the boat, and another folder is open in the active pane
    When the user picks "Copy here" under "Launch"
    Then the folder has a copy of the 3 items, and the originals are in their place
    And the 3 items are still on the boat

  @ui
  @AC_US-15_AC6 @main @WRF-R26 @WRF-R32
  Scenario: US-15 AC6 (main)
    Given 3 items from two folders were moved with "Move here"
    When the user presses Cmd-Z
    Then the 3 items are back in their own folders

  @ui @negative
  @AC_US-15_AC7 @main @WRF-R24 @FLOW.07
  Scenario: US-15 AC7 (main)
    Given 3 items are on the boat
    And one of them was deleted by another program
    When the user picks "Move here"
    Then the 2 others are moved
    And the third is shown as missing and is named in the result

  @ui @D25
  @AC_US-15_AC8 @main @WRF-R26 @WRF-R53
  Scenario: US-15 AC8 (main)
    Given 2 items are on the boat, and one Claude tab is open, with an empty prompt
    When the user picks "Send to Claude"
    Then the 2 paths stand at the prompt as text
    And nothing is sent until the user presses Enter there

  @ui
  @AC_US-15_AC9 @main @WRF-R26 @WRF-R53
  Scenario: US-15 AC9 (main)
    Given 2 files are on the boat
    When the user picks "AirDrop"
    Then the AirDrop window of macOS opens with the 2 files

  @ui
  @AC_US-15_AC10 @main @WRF-R76
  Scenario: US-15 AC10 (main)
    Given the sidebar is hidden, and 1 file is selected
    When the user picks "Put on the Boat" in the one bar
    Then the file is on the boat, and a message says so

  @ui @D27
  @AC_US-15_AC11 @main @WRF-R76
  Scenario: US-15 AC11 (main)
    Given the boat holds one small file
    When the user adds a file that brings the total size into the next step
    Then the boat lies one step deeper

  @ui
  @AC_US-15_AC12 @corner @WRF-R24
  Scenario: US-15 AC12 (corner)
    Given an item is already on the boat
    When the user drops it there again
    Then the boat holds it once

  @ui
  @AC_US-15_AC13 @corner @WRF-R24
  Scenario: US-15 AC13 (corner)
    Given 3 items are on the boat
    When the user takes 1 item off the boat
    Then the boat holds 2 items, and all 3 files are still in their folders

  @ui
  @AC_US-15_AC14 @corner @WRF-R26 @WRF-R31
  Scenario: US-15 AC14 (corner)
    Given an item on the boat has the same name as an item in the open folder
    When the user picks "Move here"
    Then ghost files show the clash, and nothing changes before every clash has a choice

  @ui @negative
  @AC_US-15_AC15 @corner @WRF-R24 @FLOW.07
  Scenario: US-15 AC15 (corner)
    Given 2 items on an external disk are on the boat
    When the user ejects the disk
    Then both items stay on the boat, shown as missing

  @ui
  @AC_US-15_AC16 @main @WRF-R26 @WRF-R89
  Scenario: US-15 AC16 (main)
    Given 2 items are on the boat, and Claude asks a question in its tab
    When the user picks "Send to Claude"
    Then the 2 paths are copied, a message says so, and the question is still open

  @ui
  @AC_US-15_AC17 @corner @WRF-R26 @WRF-R88
  Scenario: US-15 AC17 (corner)
    Given 2 items are on the boat, and no Claude tab is open
    When the user picks "Send to Claude"
    Then Werf offers to open a Claude tab in the folder in view, and starts none before the user's yes

  @ui @D25
  @AC_US-15_AC18 @corner @WRF-R26
  Scenario: US-15 AC18 (corner)
    Given 2 items are on the boat, and two Claude tabs wait at an empty prompt
    When the user picks "Send to Claude"
    Then the paths stand at the prompt of the tab that was used last, and that tab is in front
    And a message names the session and the number of items, and nothing is sent

  @ui @negative
  @AC_US-15_AC19 @main @FLOW.07 @WRF-R26
  Scenario: US-15 AC19 (main)
    Given 3 items are on the boat
    And 1 of them is in a folder where the user may not delete
    When the user picks "Move here"
    Then the 2 others are moved
    And the third is still on the boat and in its folder, and the result names it with the reason

  @ui
  @AC_US-15_AC20 @main @WRF-R46
  Scenario: US-15 AC20 (main)
    Given 200 items are on the boat
    When the user picks "Move here"
    Then the 200 items are in the open folder
