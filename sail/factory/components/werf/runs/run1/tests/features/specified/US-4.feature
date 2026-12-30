# Generated from US-4.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-4 @P2
Feature: US-4 [macOS] Arrange the window and the tabs
  As a user,
  I want to resize, hide and bring back the parts of the window, and to keep folders open in tabs,
  so that the window fits what I am doing and is the same the next time.

  @wip
  @AC_US-4_AC1 @main @WRF-R92
  Scenario: US-4 AC1 (main)
    Given two panes of equal width
    When the user drags the divider to the right
    Then the left pane is wider and the right pane is narrower
    And no file has changed

  @wip
  @AC_US-4_AC2 @main @WRF-R92
  Scenario: US-4 AC2 (main)
    Given two panes of unequal width
    When the user double-clicks on the divider
    Then both panes are equally wide

  @wip
  @AC_US-4_AC3 @main @WRF-R92
  Scenario: US-4 AC3 (main)
    Given the edge of the sidebar was dragged
    When the user double-clicks on that edge
    Then the sidebar has the width of the first start

  @wip
  @AC_US-4_AC4 @main @WRF-R92
  Scenario: US-4 AC4 (main)
    Given the user drags the divider as far to the right as the screen goes
    When the user lets go
    Then the right pane is 280 points wide and still shown

  @wip
  @AC_US-4_AC5 @main @WRF-R92
  Scenario: US-4 AC5 (main)
    Given a pane of 280 points with the columns name, size, date modified and kind
    When the user looks at the list
    Then the name column is shown, and at least one of the other columns is not

  @wip
  @AC_US-4_AC6 @main @WRF-R02
  Scenario: US-4 AC6 (main)
    Given two panes, the right one shows folder B
    When the user presses the key Cmd-\ twice
    Then after the first press one pane is shown
    And after the second press the right pane is back and shows folder B

  @wip
  @AC_US-4_AC7 @main @WRF-R61
  Scenario: US-4 AC7 (main)
    Given the sidebar is shown
    When the user presses its button in the toolbar
    Then the sidebar is hidden, and the button shows that it is off

  @wip
  @AC_US-4_AC8 @main @WRF-R37 @FLOW.10
  Scenario: US-4 AC8 (main)
    Given the left pane has 3 tabs with folders A, B and C, and B is in front
    When the user quits Werf and opens it again
    Then the left pane has the tabs A, B and C, and B is in front

  @wip
  @AC_US-4_AC9 @main @WRF-R61 @WRF-R92
  Scenario: US-4 AC9 (main)
    Given the sidebar is hidden and the left pane takes 70% of the width of both panes
    When the user quits Werf and opens it again
    Then the sidebar is hidden and the left pane takes 70% of the width of both panes

  @wip
  @AC_US-4_AC10 @main @FLOW.02
  Scenario: US-4 AC10 (main)
    Given the second pane is hidden, and its folder was deleted
    When the user presses Cmd-\ once
    Then the second pane shows the nearest folder above it that exists

  @wip
  @AC_US-4_AC11 @corner @WRF-R92
  Scenario: US-4 AC11 (corner)
    Given a wide sidebar and two panes in a window of 1,400 points
    When the user makes the window as narrow as it goes
    Then each pane is still at least 280 points wide and the sidebar at least 160

  @wip
  @AC_US-4_AC12 @corner @WRF-R36 @WRF-R92
  Scenario: US-4 AC12 (corner)
    Given two panes of unequal width
    When the user runs the command for equal panes in the one bar
    Then both panes are equally wide

  @wip
  @AC_US-4_AC13 @corner @WRF-R37 @WRF-R48 @FLOW.10
  Scenario: US-4 AC13 (corner)
    Given a tab whose folder is on a disk that is not connected
    When the user opens Werf
    Then the tab shows the nearest folder that exists, else the home folder, and says so
    And the other tabs show their own folders

  @wip
  @AC_US-4_AC14 @main @WRF-R37
  Scenario: US-4 AC14 (main)
    Given the left pane has one tab, with folder A
    When the user opens a second tab in it and goes to folder B there
    Then the left pane has two tabs, B is in front, and the first tab still shows A

  @wip
  @AC_US-4_AC15 @main @WRF-R67
  Scenario: US-4 AC15 (main)
    Given a folder B in the active pane
    When the user picks "Open in New Tab" in the right-click menu of B
    Then the same pane has one more tab, in front, that shows B

  @wip
  @AC_US-4_AC16 @main @WRF-R67
  Scenario: US-4 AC16 (main)
    Given a folder B in the active pane, and the second pane is hidden
    When the user picks "Open in Other Pane" in the right-click menu of B
    Then the second pane is shown with B in a new tab
    And its other tabs show their own folders
