# Generated from US-20.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-20 @P1
Feature: US-20 [macOS] Claude proposes, I decide
  As a user,
  I want Claude to open a folder for me and to show me a plan as ghost files,
  so that it does the thinking and nothing happens to my files without my Enter.

  @ui
  @AC_US-20_AC1 @main @WRF-R83 @FLOW.17
  Scenario: US-20 AC1 (main)
    Given a session is allowed
    When the session shows a plan that moves 5 files
    Then a notice names the session and the 5 items
    And no file is changed

  @ui
  @AC_US-20_AC2 @main @WRF-R83
  Scenario: US-20 AC2 (main)
    Given the notice of a plan is shown, and a file is selected in the pane
    When the user presses Enter
    Then the name of that file opens for a change, and the plan still waits

  @ui
  @AC_US-20_AC3 @main @WRF-R83 @WRF-R73
  Scenario: US-20 AC3 (main)
    Given the notice of a plan is shown
    When the user opens it
    Then the 5 files are shown as ghost files with their new folders

  @ui
  @AC_US-20_AC4 @main @WRF-R83 @WRF-R73
  Scenario: US-20 AC4 (main)
    Given the ghost files of a plan are shown
    When the user presses Enter
    Then the 5 files are in their new folders
    And the session gets the result per item

  @ui
  @AC_US-20_AC5 @main @WRF-R83 @WRF-R32
  Scenario: US-20 AC5 (main)
    Given a plan of a session has run
    When the user presses Cmd-Z
    Then the 5 files are back in their old folders

  @ui
  @AC_US-20_AC6 @main @WRF-R83 @FLOW.17
  Scenario: US-20 AC6 (main)
    Given the ghost files of a plan are shown
    When the user presses Esc
    Then nothing is changed, and the session is told that the user cancelled it

  @ui
  @AC_US-20_AC7 @main @WRF-R83
  Scenario: US-20 AC7 (main)
    Given a session is allowed, and the left pane is active
    When the session opens a folder
    Then a tab with the word "Claude" is there in the right pane, behind the folder in view
    And the keyboard stays where it was

  @ui
  @AC_US-20_AC8 @main @WRF-R83
  Scenario: US-20 AC8 (main)
    Given a session has a tab of its own
    When the session selects 2 items in it
    Then they are selected in that tab, and the selection of the user is unchanged

  @ui
  @AC_US-20_AC9 @main @WRF-R83 @WRF-R26
  Scenario: US-20 AC9 (main)
    Given a session is allowed
    When the session puts 2 items on the stack
    Then both are on the boat with the mark "Claude"

  @ui
  @AC_US-20_AC10 @main @WRF-R26
  Scenario: US-20 AC10 (main)
    Given 1 item of the user and 1 item with the mark "Claude" are on the boat
    When the user picks "Move here"
    Then Werf names the item of Claude first, and the user can leave it out

  @ui @negative @NAT-18
  @AC_US-20_AC11 @main @WRF-R83 @FLOW.17
  Scenario: US-20 AC11 (main)
    Given a session is allowed
    When the session asks for something outside the seven tools, such as emptying the Trash
    Then it is refused with the reason, and nothing is changed

  @ui @negative
  @AC_US-20_AC12 @main @WRF-R83 @FLOW.17
  Scenario: US-20 AC12 (main)
    Given the notice of a plan with 5 files is shown, and another program changes 1 of them
    When the user opens the plan and presses Enter
    Then 4 files are moved, and the changed one is skipped and named to the user and the session

  @negative @NAT-18
  @AC_US-20_AC13 @main @FLOW.17 @WRF-R83
  Scenario: US-20 AC13 (main)
    Given Werf is not running
    When a session asks Werf for something
    Then it gets the answer that Werf is not running, and Werf does not start

  @ui @D25 @negative
  @AC_US-20_AC14 @main @WRF-R83 @WRF-R52
  Scenario: US-20 AC14 (main)
    Given the ghost files of a session's plan are shown, and the setting for screen sharing and access tools is off
    When another program sends an Enter
    Then the plan does not run, and Werf says why

  @ui @negative @NAT-18
  @AC_US-20_AC15 @corner @WRF-R83 @WRF-R52
  Scenario: US-20 AC15 (corner)
    Given a session is allowed
    When the session shows a plan that moves a file into the folder with Werf's own data
    Then the plan is refused, and no notice is shown

  @ui
  @AC_US-20_AC16 @main @WRF-R53 @WRF-R73 @WRF-R83
  Scenario: US-20 AC16 (main)
    Given a session shows a plan of 51 steps, and 1 of them copies a file to a folder that is a link to a cloud folder
    When the user opens the plan
    Then every folder that items leave or go to is named, without scrolling
    And the cloud folder has the mark "leaves the Mac"

  @ui @negative
  @AC_US-20_AC17 @corner @WRF-R83
  Scenario: US-20 AC17 (corner)
    Given 10 plans wait, at most 3 of each session
    When another session shows a plan
    Then it is refused with the reason, and the 10 plans still wait

  @ui
  @AC_US-20_AC18 @corner @WRF-R83 @WRF-R31
  Scenario: US-20 AC18 (corner)
    Given a session shows a plan that moves a file to a name that is taken
    When the user opens the plan and presses Enter
    Then nothing runs before the clash has a choice

  @ui
  @AC_US-20_AC19 @main @WRF-R83
  Scenario: US-20 AC19 (main)
    Given a session has a tab of its own that is not active
    When the session sorts that tab by size
    Then the tab is sorted by size, and the tabs of the user are unchanged

  @ui @negative
  @AC_US-20_AC20 @main @WRF-R83
  Scenario: US-20 AC20 (main)
    Given a session is allowed
    When the session selects an item in a tab of the user
    Then it is refused with the reason, and the selection is unchanged

  @ui @negative
  @AC_US-20_AC21 @main @WRF-R83
  Scenario: US-20 AC21 (main)
    Given the user has clicked the tab of a session, so it is in the active pane
    When the session selects an item there
    Then it is refused with the reason, and the selection is unchanged

  @ui
  @AC_US-20_AC22 @main @WRF-R83
  Scenario: US-20 AC22 (main)
    Given the ghost files of one plan are shown, and a second plan waits
    When the user opens the notice of the second plan
    Then the first plan stays open, and Werf says that it needs a decision first

  @ui @negative
  @AC_US-20_AC23 @main @WRF-R31 @WRF-R83
  Scenario: US-20 AC23 (main)
    Given a disk without a Trash
    And a session shows a plan that moves one file there to the Trash and replaces another
    When the user opens the plan and presses Enter
    Then both files are unchanged, and the result names them with the reason

  @ui
  @AC_US-20_AC24 @main @WRF-R30 @WRF-R83
  Scenario: US-20 AC24 (main)
    Given a plan of a session waits
    When the user quits Werf
    Then the session is told that the plan is cancelled, and no file is changed

  @ui @negative
  @AC_US-20_AC25 @corner @WRF-R83
  Scenario: US-20 AC25 (corner)
    Given 3 plans of one session wait
    When that session shows a fourth plan
    Then it is refused with the reason
