# Generated from US-19.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-19 @P1
Feature: US-19 [macOS] Claude sees what I see, after my yes
  As a user,
  I want to let a Claude session look at my panes, and to decide which session may,
  so that "compare these two" works, and no session looks without my knowing.

  @ui
  @AC_US-19_AC1 @main @WRF-R82 @FLOW.17
  Scenario: US-19 AC1 (main)
    Given one file is selected in each pane, and a session runs in a Werf tab
    When the session asks what the user sees
    Then it gets the folders and tabs of both panes, the active pane, the selection, the view and the stack
    And Werf shows which session has asked

  @ui
  @AC_US-19_AC2 @main @WRF-R82 @WRF-R53
  Scenario: US-19 AC2 (main)
    Given a text file is selected
    When a session that is allowed asks what the user sees
    Then the answer has its path, name, size, date and kind, and nothing of its contents

  @ui @negative
  @AC_US-19_AC3 @main @WRF-R82 @FLOW.17
  Scenario: US-19 AC3 (main)
    Given a session in Warp that the user has not allowed
    When the session asks what the user sees
    Then a quiet notice names the session and its folder
    And the session is told that it is not allowed yet, and gets no name and no path

  @ui
  @AC_US-19_AC4 @main @WRF-R82
  Scenario: US-19 AC4 (main)
    Given the notice of a session in Warp is shown
    When the user picks "Allow"
    Then the next question of that session gets an answer

  @ui @negative
  @AC_US-19_AC5 @main @WRF-R82
  Scenario: US-19 AC5 (main)
    Given the notice of a session in Warp is shown
    When the user picks "No"
    Then the session gets nothing, and it is not asked about again while it runs

  @ui @negative
  @AC_US-19_AC6 @main @WRF-R82
  Scenario: US-19 AC6 (main)
    Given the user allowed a session in Warp, and that session has ended
    When a new session starts there and asks
    Then the notice is shown again

  @ui @D27
  @AC_US-19_AC7 @main @WRF-R82
  Scenario: US-19 AC7 (main)
    Given the user picked "Always allow for this folder" for folder A
    When a new session that started in A asks
    Then it gets an answer without a notice

  @ui
  @AC_US-19_AC8 @main @WRF-R82 @FLOW.17
  Scenario: US-19 AC8 (main)
    Given the connection for sessions outside Werf is not set up
    When the user picks "Connect Claude" in the settings
    Then Werf shows the commands and the entries it will add to Claude Code, and adds nothing before the user's yes

  @ui
  @AC_US-19_AC9 @main @WRF-R82
  Scenario: US-19 AC9 (main)
    Given the connection is set up
    When the user takes it out in the settings
    Then the settings of Claude Code are as they were before, apart from what the user changed there

  @ui @negative
  @AC_US-19_AC10 @main @WRF-R82
  Scenario: US-19 AC10 (main)
    Given two sessions are allowed
    When the user turns the connection off in the settings
    Then both get the answer that the connection is off

  @ui @D27 @negative
  @AC_US-19_AC11 @main @WRF-R82
  Scenario: US-19 AC11 (main)
    Given folder A is always allowed
    When a session that started in a subfolder of A asks
    Then the notice is shown

  @ui @negative @NAT-18
  @AC_US-19_AC12 @corner @WRF-R52
  Scenario: US-19 AC12 (corner)
    Given a program that is not Claude Code calls the helper of Werf
    When the program asks what the user sees
    Then the notice calls it an unknown program with its process name, and it gets nothing before a yes

  @ui @D25 @negative @NAT-18
  @AC_US-19_AC13 @main @WRF-R52 @WRF-R82
  Scenario: US-19 AC13 (main)
    Given the notice of a session is shown, and the setting for screen sharing and access tools is off
    When another program sends a click on "Allow"
    Then the session is not allowed, and Werf says why

  @ui @negative @NAT-18
  @AC_US-19_AC14 @corner @WRF-R52
  Scenario: US-19 AC14 (corner)
    Given folder A is not always allowed
    When another program adds A to the permissions file of Werf
    Then a session in A is not allowed, and one notice asks whether A may stay on the list, with "Allow" and "Remove"

  @ui
  @AC_US-19_AC15 @main @WRF-R82
  Scenario: US-19 AC15 (main)
    Given the user allowed a session in Warp
    When the session starts a new conversation with `/clear` and asks again
    Then it gets an answer without a notice

  @ui
  @AC_US-19_AC16 @main @WRF-R82
  Scenario: US-19 AC16 (main)
    Given Werf shows what it will add to Claude Code
    When the user says yes
    Then exactly the shown entries are added
    And a new session in Warp can ask Werf

  @ui
  @AC_US-19_AC17 @main @WRF-R82 @FLOW.17
  Scenario: US-19 AC17 (main)
    Given the connection for sessions outside Werf is not set up, and the user has not been offered it before
    When the user clicks a session in the sidebar that runs in Warp
    Then a quiet line offers to connect it, and does not come back after a no

  @ui
  @AC_US-19_AC18 @main @WRF-R82
  Scenario: US-19 AC18 (main)
    Given folder A is always allowed
    When the user takes A off the list in the settings
    Then a new session that starts in A gets the notice

  @ui @D27 @negative
  @AC_US-19_AC19 @main @WRF-R82
  Scenario: US-19 AC19 (main)
    Given a session in Warp is allowed and still runs
    When the user takes back its permission
    Then its next question gets no name and no path

  @ui @D25
  @AC_US-19_AC20 @main @WRF-R83 @WRF-R52
  Scenario: US-19 AC20 (main)
    Given the setting for screen sharing and access tools is on, and the notice of a session is shown
    When an access tool presses "Allow"
    Then the session is allowed
