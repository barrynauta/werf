# Generated from US-17.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-17 @P1
Feature: US-17 [macOS] Claude in a tab, where my files are
  As a user,
  I want to start Claude in the folder I look at and to give it files by dragging them,
  so that I can ask about my files without typing paths.

  @ui
  @AC_US-17_AC1 @main @WRF-R13 @WRF-R15
  Scenario: US-17 AC1 (main)
    Given a folder is open in the active pane
    When the user picks "New Claude tab"
    Then a tab opens in the lower area with Claude Code in that folder

  @ui
  @AC_US-17_AC2 @main @WRF-R88
  Scenario: US-17 AC2 (main)
    Given Claude Code is installed, and Werf had no Claude tab
    When the user opens Werf and its lower area
    Then no Claude session starts

  @ui
  @AC_US-17_AC3 @main @WRF-R15 @FLOW.05
  Scenario: US-17 AC3 (main)
    Given a Claude tab runs in folder A
    When the user opens folder B in the active pane
    Then the session stays in folder A
    And a quiet line in the tab offers to start a new session in B

  @ui
  @AC_US-17_AC4 @main @WRF-R15
  Scenario: US-17 AC4 (main)
    Given the quiet line offers a new session in folder B
    When the user picks "New Session"
    Then a new Claude tab runs in B, and the tab in A goes on

  @ui @D27
  @AC_US-17_AC5 @main @WRF-R89 @WRF-R53
  Scenario: US-17 AC5 (main)
    Given a Claude tab waits at its prompt, and 2 files are selected
    When the user drags them onto the tab
    Then the 2 paths stand at the prompt, one per item
    And nothing is sent, and the files are still in their folder

  @ui
  @AC_US-17_AC6 @main @WRF-R89
  Scenario: US-17 AC6 (main)
    Given Claude asks a question in the tab, such as for a permission
    When the user drags a file onto the tab
    Then the path is copied, a message says so, and the question is still open

  @ui
  @AC_US-17_AC7 @main @WRF-R88 @WRF-R37
  Scenario: US-17 AC7 (main)
    Given a Claude tab was open when Werf was quit
    When the user opens Werf again
    Then the tab is there, and the same conversation goes on in it

  @ui
  @AC_US-17_AC8 @main @WRF-R88
  Scenario: US-17 AC8 (main)
    Given a stopped Claude tab with a button to continue, for its session had ended before Werf was quit (US-57)
    When the user presses the button
    Then the same conversation goes on in that tab

  @ui
  @AC_US-17_AC9 @main @WRF-R30 @FLOW.05
  Scenario: US-17 AC9 (main)
    Given Claude is working in a tab
    When the user quits Werf
    Then the quit question names that session and its folder

  @ui @negative
  @AC_US-17_AC10 @main @WRF-R49 @FLOW.17
  Scenario: US-17 AC10 (main)
    Given Claude Code is not installed
    When the user picks "New Claude tab"
    Then Werf says that Claude Code is not found, and everything else works

  @ui
  @AC_US-17_AC11 @corner @WRF-R88
  Scenario: US-17 AC11 (corner)
    Given the user started a new conversation with `/clear` in a Claude tab, and then quit Werf
    When the user opens Werf again
    Then the newest conversation goes on, not the one from before `/clear`

  @ui @D27 @negative
  @AC_US-17_AC12 @corner @WRF-R89 @WRF-R52
  Scenario: US-17 AC12 (corner)
    Given a file has a line end in its name
    When the user drags it onto a Claude tab
    Then its path is copied and not placed at the prompt, and a message says so

  @ui
  @AC_US-17_AC13 @corner @WRF-R30 @WRF-R88
  Scenario: US-17 AC13 (corner)
    Given Claude waits at its prompt with no question open, and nothing else runs
    When the user quits Werf
    Then Werf ends without a question

  @ui
  @AC_US-17_AC14 @main @WRF-R89
  Scenario: US-17 AC14 (main)
    Given Claude is working in a tab, with no question open
    When the user drags a file onto the tab
    Then the path stands at the prompt, and the work goes on

  @ui
  @AC_US-17_AC15 @main @WRF-R30
  Scenario: US-17 AC15 (main)
    Given Claude is working in a tab
    When the user closes the window
    Then the session goes on, and its tab is there when the window comes back

  @ui @negative
  @AC_US-17_AC16 @corner @WRF-R89
  Scenario: US-17 AC16 (corner)
    Given the state of the session in a tab is unknown
    When the user drags a file onto the tab
    Then the path is copied, and a message says so
