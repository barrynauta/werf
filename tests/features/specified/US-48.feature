# Generated from US-48.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-48 @P1
Feature: US-48 [macOS] An action of a plugin changes files only after my Enter
  As a user,
  I want to run an action of a plugin on the selected items and see what it would do first,
  so that a plugin can help me, but every change is still mine and can be undone.

  @ui @D33
  @AC_US-48_AC1 @main @WRF-R106
  Scenario: US-48 AC1 (main)
    Given an approved action plugin for `pdf`, and two PDF files are selected
    When the user opens the right-click menu, and the one bar with `>`
    Then the action stands in both, with its own title

  @ui @D33
  @AC_US-48_AC2 @main @WRF-R106
  Scenario: US-48 AC2 (main)
    Given the action asks for one line of text
    When the user picks it
    Then the one bar opens with its label; Esc closes it, nothing is sent and no process starts

  @ui @D33
  @AC_US-48_AC3 @main @WRF-R106 @WRF-R107 @WRF-R73
  Scenario: US-48 AC3 (main)
    Given an action plugin answers with a plan that renames three files
    When the answer comes
    Then the ghost files show the three new names and the name of the plugin, and nothing has changed yet

  @ui @D33
  @AC_US-48_AC4 @main @WRF-R107 @WRF-R32 @WRF-R90
  Scenario: US-48 AC4 (main)
    Given the ghost files of that plan are in view
    When the user presses Enter, and then Cmd-Z
    Then the three files get their new names, the list of recent moves names the plugin, and Cmd-Z gives all three their old names in one step

  @ui @D33
  @AC_US-48_AC5 @main @WRF-R107 @WRF-R83
  Scenario: US-48 AC5 (main)
    Given the ghost files of a plan of a plugin are in view
    When a program sends Enter
    Then it is refused with the reason, and the plan stays open

  @ui @D33
  @AC_US-48_AC6 @main @WRF-R107
  Scenario: US-48 AC6 (main)
    Given the ghost files of a plan of a plugin are in view
    When the user presses Esc
    Then nothing has changed

  @ui @D33
  @AC_US-48_AC7 @main @WRF-R107 @WRF-R31
  Scenario: US-48 AC7 (main)
    Given a plan of a plugin renames a file to a name that is already in the folder
    When the ghost files show
    Then the clash is marked and waits for a choice

  @D33 @NAT-18 @negative
  @AC_US-48_AC8 @main @WRF-R107 @FLOW.20
  Scenario: US-48 AC8 (main)
    Given a plugin answers with a plan that moves a file of the folder that it was not given
    When the answer comes
    Then the plan is refused as a whole, Werf says why, nothing changes, and it counts as a fault

  @D33 @NAT-18 @negative
  @AC_US-48_AC9 @main @WRF-R107
  Scenario: US-48 AC9 (main)
    Given a plugin answers with a plan that moves a selected item into Werf's data folder, into `~/.claude`, or into the home folder while neither pane shows it
    When the answer comes
    Then the plan is refused in the same way

  @ui @D33
  @AC_US-48_AC10 @main @WRF-R107
  Scenario: US-48 AC10 (main)
    Given a plan of a plugin moves items to the Trash on a disk without a Trash
    When the user presses Enter
    Then nothing is deleted or replaced, and Werf lists what it left

  @ui @D33
  @AC_US-48_AC11 @main @WRF-R107
  Scenario: US-48 AC11 (main)
    Given the ghost files of a plan of a plugin are in view, and one of its files is changed by another program
    When the user presses Enter
    Then that file is skipped and listed, and the others run

  @ui @D33
  @AC_US-48_AC12 @main @WRF-R108
  Scenario: US-48 AC12 (main)
    Given an action plugin answers with two new files in its fresh folder
    When the answer comes, and the user presses Enter
    Then the ghost files show both in the folder of the active pane, Enter places them there and the fresh folder is gone, and Cmd-Z moves them to the Trash

  @ui @D33
  @AC_US-48_AC13 @main @WRF-R108
  Scenario: US-48 AC13 (main)
    Given the ghost files of a `files` answer are in view
    When the user presses Esc
    Then nothing is placed, and the fresh folder is gone

  @D33 @NAT-18 @negative
  @AC_US-48_AC14 @corner @WRF-R108
  Scenario: US-48 AC14 (corner)
    Given a plugin answers with files whose name holds `/` or `..`, or with a file that is a link
    When the answer comes
    Then it is refused as a whole, nothing is placed, and it counts as a fault

  @ui @D33
  @AC_US-48_AC15 @corner @WRF-R108
  Scenario: US-48 AC15 (corner)
    Given the ghost files of a `files` answer are in view
    When Werf is ended with KILL and started again
    Then nothing is placed, and the fresh folder is gone

  @ui @D33
  @AC_US-48_AC16 @main @WRF-R106
  Scenario: US-48 AC16 (main)
    Given an action plugin answers with a text
    When the answer comes
    Then a notice shows the text in quotes with the name of the plugin, and nothing changes

  @ui @D33
  @AC_US-48_AC17 @main @WRF-R106
  Scenario: US-48 AC17 (main)
    Given an action plugin answers "cannot" with a reason
    When the answer comes
    Then a notice shows the reason in quotes, nothing changes, and it does not count as a fault

  @ui @D33
  @AC_US-48_AC18 @corner @WRF-R106
  Scenario: US-48 AC18 (corner)
    Given an action that needs the folder of the other pane, and the second pane is hidden
    When the user picks the action
    Then the second pane comes back first, and its folder is sent

  @ui @D33
  @AC_US-48_AC19 @corner @WRF-R107
  Scenario: US-48 AC19 (corner)
    Given a plan of a plugin makes a folder in the active pane and moves the selected items into it
    When the user presses Enter, and then Cmd-Z
    Then the folder is made and filled, and Cmd-Z brings the items back and removes the empty folder

  @ui @D33
  @AC_US-48_AC20 @corner @WRF-R106
  Scenario: US-48 AC20 (corner)
    Given an action plugin for `pdf`, and a PDF and a text file are selected
    When the user opens the right-click menu
    Then the action is not there
