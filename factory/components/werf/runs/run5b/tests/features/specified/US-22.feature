# Generated from US-22.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-22 @P2
Feature: US-22 [macOS] The new parts are as light, private and safe as the rest
  As a user,
  I want the boat, the terminal and Claude to follow my settings and to stay out of the way,
  so that Werf stays the quiet file manager it is.

  @ui
  @AC_US-22_AC1 @main @WRF-R44 @WRF-R16
  Scenario: US-22 AC1 (main)
    Given Terminal is the external terminal
    When the user chooses iTerm in the settings
    Then "Open in" names iTerm and opens it

  @ui @wip @manual
  @AC_US-22_AC2 @main @WRF-R48 @WRF-R25
  Scenario: US-22 AC2 (main)
    Given a copy of the data folder made while 3 items were on the boat
    When a person puts the copy back and opens Werf
    Then the 3 items are on the boat

  @ui
  @AC_US-22_AC3 @main @WRF-R49
  Scenario: US-22 AC3 (main)
    Given Claude Code, Warp and iTerm are not installed
    When the user browses, copies, moves and undoes
    Then all of it works, without a question or a wait

  @ui @wip @manual
  @AC_US-22_AC4 @main @WRF-R47
  Scenario: US-22 AC4 (main)
    Given two folders of 1,000 items, one terminal and one Claude tab are open, with no input and nothing running for 60 seconds
    When Werf is measured for 5 minutes
    Then the average of Werf itself is below 1% CPU and below 300 MB of memory

  @ui @wip @manual
  @AC_US-22_AC5 @main @WRF-R53
  Scenario: US-22 AC5 (main)
    Given a terminal is open, no Claude session runs, and a connection monitor watches Werf
    When an hour passes
    Then the monitor counts 0 connections of Werf itself

  @ui
  @AC_US-22_AC6 @main @WRF-R58 @NAT-11
  Scenario: US-22 AC6 (main)
    Given a move failed because the target disk is full
    When the user opens the log of macOS for Werf
    Then the event is there with the code `diskFull`, without a name or a path

  @ui
  @AC_US-22_AC7 @main @WRF-R56
  Scenario: US-22 AC7 (main)
    Given VoiceOver is on
    When the user goes through the boat, the lower area, the session list and the changes view
    Then every control has a name that says what it does

  @ui @wip @manual @D24
  @AC_US-22_AC8 @main @D24
  Scenario: US-22 AC8 (main)
    Given Werf runs
    When the user looks at the Dock
    Then it shows Werf's own icon, the boat with the blue folders

  @ui @NAT-11
  @AC_US-22_AC9 @corner @WRF-R58 @WRF-R53
  Scenario: US-22 AC9 (corner)
    Given a session was allowed, a plan of it with odd file names was run, and one of its changes was put back
    When the user picks "Share log"
    Then the log holds these three events and none of the names, paths or texts

  @ui @negative @NAT-16
  @AC_US-22_AC10 @corner @WRF-R48
  Scenario: US-22 AC10 (corner)
    Given a stack file made by a newer version of Werf
    When the user opens Werf
    Then Werf says so, reads it and does not write over it

  @ui
  @AC_US-22_AC11 @main @WRF-R36 @WRF-R56
  Scenario: US-22 AC11 (main)
    Given files are on the boat, and a session's plan waits
    When the user uses only the keyboard
    Then "Launch", the notice of the plan, the session list and the changes view can all be reached and used

  @ui @wip @manual
  @AC_US-22_AC12 @main @WRF-R55
  Scenario: US-22 AC12 (main)
    Given a person who has not read a manual
    When the person does each task of the stories US-15 to US-21 once
    Then all of them succeed; a task that needs an explanation is a fault
