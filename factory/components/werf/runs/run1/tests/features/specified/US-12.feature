# Generated from US-12.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-12 @P1
Feature: US-12 [macOS] Go anywhere and do anything from the keyboard
  As a user,
  I want one bar in which I type to filter, go to a folder or run a command,
  so that I learn one place instead of three.

  @wip
  @AC_US-12_AC1 @main @WRF-R71
  Scenario: US-12 AC1 (main)
    Given a pane is active
    When the user presses Cmd-K
    Then the one bar is open over the files, with the cursor in it

  @wip
  @AC_US-12_AC2 @main @WRF-R34 @WRF-R71
  Scenario: US-12 AC2 (main)
    Given a folder with 20 items of which 3 have "inv" in their name
    When the user types "inv" in the pane
    Then the one bar is open, and the list shows those 3 items

  @wip
  @AC_US-12_AC3 @main @WRF-R34
  Scenario: US-12 AC3 (main)
    Given 5 items are selected, and a filter hides 2 of them
    When the user presses F5
    Then only the 3 visible items are copied

  @wip
  @AC_US-12_AC4 @main @WRF-R34
  Scenario: US-12 AC4 (main)
    Given a filter is active
    When the user presses Esc
    Then the list shows all items of the folder

  @wip
  @AC_US-12_AC5 @main @WRF-R35
  Scenario: US-12 AC5 (main)
    Given Werf is open
    When the user presses Cmd-Shift-G
    Then the one bar is open with `/` filled in

  @wip
  @AC_US-12_AC6 @main @WRF-R35
  Scenario: US-12 AC6 (main)
    Given the folder /made-up/target exists
    When the user types its path in the one bar and presses Enter
    Then the active pane shows that folder

  @wip
  @AC_US-12_AC7 @main @WRF-R35 @FLOW.09
  Scenario: US-12 AC7 (main)
    Given no folder with the typed path exists
    When the user presses Enter
    Then Werf says so, and the pane keeps its folder

  @wip
  @AC_US-12_AC8 @main @WRF-R33 @WRF-R71
  Scenario: US-12 AC8 (main)
    Given the sidebar is shown
    When the user types `>` and a part of the command that hides it, and presses Enter
    Then the sidebar is hidden

  @wip
  @AC_US-12_AC9 @main @WRF-R71 @FLOW.09
  Scenario: US-12 AC9 (main)
    Given a typed text that matches no item, folder or command
    When the one bar shows its result
    Then it says that nothing matches, and the line "Find in files" is there

  @wip
  @AC_US-12_AC10 @main @WRF-R36
  Scenario: US-12 AC10 (main)
    Given the list of all actions of the menus and the toolbar in phase 1
    When a test runs each one with the keyboard only
    Then every action of the list was reached

  @wip
  @AC_US-12_AC11 @corner @WRF-R45
  Scenario: US-12 AC11 (corner)
    Given a folder of 20,000 items
    When the user types one letter in the one bar
    Then the filtered list is shown within 200 milliseconds in 95% of 20 runs

  @wip
  @AC_US-12_AC12 @corner @WRF-R34
  Scenario: US-12 AC12 (corner)
    Given a filter is active in the left pane
    When the user opens another folder in that pane
    Then the new folder shows all its items

  @wip
  @AC_US-12_AC13 @corner @WRF-R35
  Scenario: US-12 AC13 (corner)
    Given the user types a path that is a file
    When the user presses Enter
    Then the active pane shows the folder of that file with the file selected

  @wip
  @AC_US-12_AC14 @corner @WRF-R34
  Scenario: US-12 AC14 (corner)
    Given a folder with a file named "Déjà vu.txt", stored with separate accents
    When the user filters on "déjà"
    Then the file is in the list

  @wip
  @AC_US-12_AC15 @main @WRF-R36 @WRF-R44
  Scenario: US-12 AC15 (main)
    Given the shortcuts have not been changed
    When the user presses Cmd-A, Cmd-C, Cmd-X, Cmd-V, Cmd-Backspace, Cmd-Shift-N, Cmd-D, Cmd-Up and Cmd-T, each in a fresh test folder
    Then each key does its action of WRF-R36
    And each of them is in the settings for shortcuts

  @wip
  @AC_US-12_AC16 @main @WRF-R36 @WRF-R37
  Scenario: US-12 AC16 (main)
    Given the active pane has two tabs
    When the user presses Cmd-W
    Then that tab is closed and the other one is in front
