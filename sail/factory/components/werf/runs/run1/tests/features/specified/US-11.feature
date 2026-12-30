# Generated from US-11.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-11 @P1
Feature: US-11 [macOS] Delete with a way back
  As a user,
  I want to put items in the Trash, see what is in it, and empty it when I choose,
  so that I never delete something for good by accident.

  @AC_US-11_AC1 @main @WRF-R27
  Scenario: US-11 AC1 (main)
    Given 2 items are selected on a disk with a Trash
    When the user picks "Move to Trash" in the right-click menu
    Then the 2 items are in the Trash, without a question first

  @AC_US-11_AC2 @main @WRF-R27
  Scenario: US-11 AC2 (main)
    Given an item is selected
    When the user picks "Delete Now"
    Then Werf asks for a confirmation, and the item is still there

  @AC_US-11_AC3 @main @WRF-R27 @FLOW.08
  Scenario: US-11 AC3 (main)
    Given the confirmation of "Delete Now" is shown
    When the user declines
    Then the item is still there

  @negative @FD4
  @AC_US-11_AC4 @main @WRF-R27 @FLOW.08
  Scenario: US-11 AC4 (main)
    Given an item on a disk without a Trash
    When the user opens its right-click menu
    Then "Move to Trash" is not offered, and "Delete Now" is
    And its confirmation says that it cannot be undone

  @AC_US-11_AC5 @main @WRF-R28
  Scenario: US-11 AC5 (main)
    Given the Trash of the internal disk holds 3 items of 1 MB each, and that of an external disk 1 item of 1 MB
    When the user looks at the Trash in Werf
    Then it shows 4 MB

  @AC_US-11_AC6 @main @WRF-R28
  Scenario: US-11 AC6 (main)
    Given the Trash holds 4 items
    When the user presses "Empty"
    Then the question names 4 items and their size and says that it cannot be undone
    And the 4 items are still in the Trash

  @AC_US-11_AC7 @main @WRF-R28 @FLOW.08
  Scenario: US-11 AC7 (main)
    Given the question of "Empty" is shown
    When the user declines
    Then the Trash still holds the 4 items

  @wip
  @AC_US-11_AC8 @corner @WRF-R28
  Scenario: US-11 AC8 (corner)
    Given the question of "Empty" names 4 items, and a fifth item then reaches the Trash
    When the user confirms
    Then the 4 items are gone, and the fifth is still in the Trash

  @AC_US-11_AC9 @corner @WRF-R27 @WRF-R32
  Scenario: US-11 AC9 (corner)
    Given the user moved a file to the Trash and emptied the Trash
    When the user presses Cmd-Z
    Then Werf says that this cannot be undone, and no file has changed

  @negative @FD12
  @AC_US-11_AC10 @corner @WRF-R27
  Scenario: US-11 AC10 (corner)
    Given 3 items are selected, and 1 of them is locked by another user
    When the user picks "Move to Trash"
    Then 2 items are in the Trash, and Werf names the third with the reason

  @AC_US-11_AC11 @main @WRF-R27
  Scenario: US-11 AC11 (main)
    Given a folder with 3 items, and the confirmation of "Delete Now" for 1 of them is shown
    When the user confirms
    Then that item is gone and is not in the Trash
    And the other 2 items are still in the folder

  @AC_US-11_AC12 @corner @WRF-R27 @WRF-R50
  Scenario: US-11 AC12 (corner)
    Given the confirmation of "Delete Now" is shown for a link to a folder with 2 files
    When the user confirms
    Then the link is gone, and the folder still has its 2 files

  @AC_US-11_AC13 @main @WRF-R28 @FLOW.08
  Scenario: US-11 AC13 (main)
    Given 3 items in the Trash of the user and 1 in the Trash of an external disk
    When the user clicks on the Trash in Werf
    Then the active pane shows the 4 items

  @AC_US-11_AC14 @main @WRF-R28 @FLOW.08
  Scenario: US-11 AC14 (main)
    Given the active pane shows the Trash with a file in it
    When the user drags that file to the other pane
    Then the file is in the folder of the other pane and no longer in the Trash
