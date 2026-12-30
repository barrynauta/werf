# Generated from US-8.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-8 @P1
Feature: US-8 [macOS] Big copies in the background, and quitting safely
  As a user,
  I want to go on working while files are copied, and to be asked before a running copy is stopped,
  so that the window stays usable during big copies.

  @ui @wip
  @AC_US-8_AC1 @main @WRF-R30
  Scenario: US-8 AC1 (main)
    Given a copy of 5 GB to another disk is running
    When the user opens another folder
    Then the folder is shown within 1 second, and the copy goes on

  @AC_US-8_AC2 @main @WRF-R30
  Scenario: US-8 AC2 (main)
    Given a copy is running
    When the user looks at the queue
    Then it shows the progress of the run and a button to pause it

  @AC_US-8_AC3 @main @WRF-R30
  Scenario: US-8 AC3 (main)
    Given a copy is running
    When the user presses pause
    Then the amount copied is the same after 5 seconds, and the button offers to go on

  @ui @wip
  @AC_US-8_AC4 @main @WRF-R30
  Scenario: US-8 AC4 (main)
    Given a copy is running
    When the user closes the window
    Then the copy goes on, and a click in the Dock brings the window back with its progress

  @ui @wip
  @AC_US-8_AC5 @main @WRF-R30
  Scenario: US-8 AC5 (main)
    Given nothing is running
    When the user quits
    Then Werf ends without a question

  @ui @wip
  @AC_US-8_AC6 @main @WRF-R30
  Scenario: US-8 AC6 (main)
    Given a copy is running
    When the user quits
    Then Werf shows one question that names the copy, with three choices: finish and then quit, quit now, cancel

  @wip
  @AC_US-8_AC7 @main @WRF-R30
  Scenario: US-8 AC7 (main)
    Given the quit question is shown during a copy of 3 files
    When the user picks "finish and then quit"
    Then the 3 files are complete in the target, and then Werf ends

  @AC_US-8_AC8 @main @WRF-R30 @FLOW.03
  Scenario: US-8 AC8 (main)
    Given the quit question is shown, with 1 of 3 files done
    When the user picks "quit now"
    Then Werf ends, 1 file is in the target, and there is no temporary file of Werf

  @ui @wip
  @AC_US-8_AC9 @main @WRF-R30
  Scenario: US-8 AC9 (main)
    Given a copy is running
    When the user logs out of the Mac
    Then Werf shows the same question

  @AC_US-8_AC10 @main @WRF-R30 @WRF-R50
  Scenario: US-8 AC10 (main)
    Given Werf was stopped by a crash during a copy
    When the user opens Werf
    Then Werf names the items that were not finished

  @wip
  @AC_US-8_AC11 @corner @WRF-R30
  Scenario: US-8 AC11 (corner)
    Given a copy of 5 GB to another disk is running
    When the user renames a file in a folder outside that copy
    Then the file has its new name before the copy ends

  @ui @wip
  @AC_US-8_AC12 @corner @WRF-R30
  Scenario: US-8 AC12 (corner)
    Given the user picked "finish and then quit"
    When the target disk becomes full
    Then the run pauses, and the quit question is shown again

  @wip
  @AC_US-8_AC13 @corner @WRF-R30
  Scenario: US-8 AC13 (corner)
    Given the user picked "finish and then quit"
    When the user presses F5 on another selection
    Then no new run starts, and Werf says why

  @negative
  @AC_US-8_AC14 @corner @WRF-R30 @FLOW.03
  Scenario: US-8 AC14 (corner)
    Given a copy to an external disk is running
    When the disk is pulled out
    Then the item ends as failed with the reason, and its source is unchanged
    And Werf still runs

  @AC_US-8_AC15 @main @WRF-R30 @WRF-R50
  Scenario: US-8 AC15 (main)
    Given a copy of 3 files that was paused halfway through the second file
    When the user picks the button to go on
    Then at the end of the run the 3 files are in the target with the content of their source

  @AC_US-8_AC16 @main @WRF-R30 @FLOW.03
  Scenario: US-8 AC16 (main)
    Given a move of 5 files to another disk is running, and 2 files are done
    When the user cancels the run in the queue
    Then the 2 files are in the target, and the other 3 are unchanged in their old folder
    And there is no temporary file of Werf

  @ui @wip
  @AC_US-8_AC17 @main @WRF-R30
  Scenario: US-8 AC17 (main)
    Given a copy of 3 files that takes 15 seconds, and another application is in front
    When the copy ends
    Then macOS shows one notification that names 3 items and no file name

  @ui @wip
  @AC_US-8_AC18 @main @WRF-R30
  Scenario: US-8 AC18 (main)
    Given a copy that already ran for 15 seconds, and the window of Werf is closed
    When the copy pauses because the disk is full
    Then macOS shows a notification that it is paused

  @ui @wip
  @AC_US-8_AC19 @corner @WRF-R30
  Scenario: US-8 AC19 (corner)
    Given Werf is in front, or the setting for notifications is off
    When a copy of 15 seconds ends
    Then macOS shows no notification of Werf
