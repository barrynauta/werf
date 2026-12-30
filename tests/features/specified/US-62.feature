# Generated from US-62.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-62 @P2
Feature: US-62 [macOS] A workspace brings my terminals and sessions back
  As a user who works on several projects,
  I want a workspace to open the terminals and Claude sessions of that project too, by a key,
  so that I go on where I was, and do not build it up again.

  @ui
  @AC_US-62_AC1 @main @WRF-R125
  Scenario: US-62 AC1 (main)
    Given a terminal and a Claude session are open in the folder Boat, which the left pane shows
    When the user saves the folders as the workspace Boat shed
    Then both tabs are kept in Boat shed, and Werf says how many it kept

  @ui
  @AC_US-62_AC2 @main @WRF-R125 @WRF-R88
  Scenario: US-62 AC2 (main)
    Given the workspace Boat shed keeps a terminal and a session, and both tabs are closed
    When the user opens Boat shed
    Then the terminal is there again in its folder, and the session goes on in the same conversation once it is in view

  @ui
  @AC_US-62_AC3 @main @WRF-R125
  Scenario: US-62 AC3 (main)
    Given the tabs of Boat shed are still open
    When the user opens Boat shed
    Then no second tab comes, and what runs in the tabs goes on

  @ui
  @AC_US-62_AC4 @main @WRF-R125
  Scenario: US-62 AC4 (main)
    Given the workspace Boat shed exists, and a terminal that it does not keep
    When the user picks "Keep in Boat shed" on the tab of that terminal, and picks it again
    Then the first time the workspace keeps the tab, the second time it does not, and the terminal stays open

  @ui
  @AC_US-62_AC5 @main @WRF-R125 @WRF-R36
  Scenario: US-62 AC5 (main)
    Given two workspaces exist
    When the user presses Ctrl-Cmd-2
    Then the second workspace of the sidebar opens

  @ui
  @AC_US-62_AC6 @main @WRF-R125
  Scenario: US-62 AC6 (main)
    Given Boat shed keeps a terminal
    When the user gives the tab another name
    Then the workspace shows the new name

  @ui
  @AC_US-62_AC7 @corner @WRF-R125
  Scenario: US-62 AC7 (corner)
    Given the folder of a tab that Boat shed keeps was deleted
    When the user opens Boat shed
    Then that tab is called missing in the sidebar and does not open

  @ui
  @AC_US-62_AC8 @corner @WRF-R125 @WRF-R52
  Scenario: US-62 AC8 (corner)
    Given another program put a terminal in the file of the workspaces
    When the user opens that workspace
    Then Werf asks first, and no terminal starts before a yes
