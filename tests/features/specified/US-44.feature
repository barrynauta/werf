# Generated from US-44.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-44 @P1
Feature: US-44 [macOS] Only a real session gets in, and only Werf hears it
  As a user who lets Claude sessions look at Werf,
  I want the connection to trust only what it can check, in both directions,
  so that a session, a repository or another program on my Mac cannot give itself more than I gave it.

  @ui
  @AC_US-44_AC1 @main @WRF-R82
  Scenario: US-44 AC1 (main)
    Given folder B is on the list "Always allow", and a Claude session started in folder A
    When a second `SessionStart` report with source `startup` and folder B comes from the same process
    Then the session is still asked about, and its start folder stays A

  @ui
  @AC_US-44_AC2 @main @WRF-R82
  Scenario: US-44 AC2 (main)
    Given folder B is on the list "Always allow", and a Claude Code process works in folder A
    When its first `SessionStart` report says folder B
    Then no start folder is noted, the session is asked about as usual, and the log has a line with a code and no path

  @ui
  @AC_US-44_AC3 @main @WRF-R82
  Scenario: US-44 AC3 (main)
    Given folder B is on the list "Always allow"
    When a Claude session really starts in folder B
    Then it is allowed at once, as before

  @ui
  @AC_US-44_AC4 @corner @WRF-R82
  Scenario: US-44 AC4 (corner)
    Given a session started while Werf was closed
    When Werf opens and the session calls a tool
    Then the user is asked, as before

  @AC_US-44_AC5 @main @WRF-R84 @WRF-R52
  Scenario: US-44 AC5 (main)
    Given Werf is closed, and a program that is not Werf listens at Werf's socket
    When a Claude session runs a command and edits a file, with the Werf plugin
    Then the listener receives nothing, WerfLink ends with code 0 within 1.35 seconds, and the session goes on

  @AC_US-44_AC6 @main @WRF-R83
  Scenario: US-44 AC6 (main)
    Given a program that is not Werf listens at Werf's socket
    When a session calls a Werf tool
    Then the listener receives nothing, and the session gets the answer that Werf is not running

  @ui @manual
  @AC_US-44_AC7 @main @WRF-R84
  Scenario: US-44 AC7 (main)
    Given a copy order whose target is outside Werf's `versions/` folder, or is a folder that exists
    When WerfLink gets it
    Then nothing is copied or made, and Werf lists the item as `listedOnly`

  @ui
  @AC_US-44_AC8 @main @WRF-R82 @WRF-R83
  Scenario: US-44 AC8 (main)
    Given Werf has no Full Disk Access, and the user has not opened Documents in Werf
    When an allowed session asks to open Documents, to put a file from it on the stack, or shows a plan with an item in it
    Then each is refused with the reason, and macOS asks the user nothing

  @ui
  @AC_US-44_AC9 @corner @WRF-R82
  Scenario: US-44 AC9 (corner)
    Given the same, and a link in an open folder that leads into Documents
    When the session uses the path through the link
    Then it is refused in the same way

  @ui
  @AC_US-44_AC10 @corner @WRF-R52
  Scenario: US-44 AC10 (corner)
    Given the same
    When the session puts a protected file and a file that does not exist on the stack
    Then both answers are the same, so the session cannot learn whether the protected file exists

  @ui
  @AC_US-44_AC11 @main @WRF-R82
  Scenario: US-44 AC11 (main)
    Given a program that is not Claude Code starts WerfLink, from a script named `claude`
    When the notice shows
    Then it says "unknown program" with the whole path of the program, and "Always allow" is not offered

  @ui @manual
  @AC_US-44_AC12 @main @WRF-R14 @WRF-R52
  Scenario: US-44 AC12 (main)
    Given Werf has Full Disk Access, and the terminal itself does not
    When the shell in a Werf tab lists a folder that only Full Disk Access opens, such as `~/Library/Mail`
    Then macOS refuses it

  @ui
  @AC_US-44_AC13 @corner @WRF-R52
  Scenario: US-44 AC13 (corner)
    Given a text file with terminal queries in it, such as a request for the window title or a status report
    When the user shows it with `cat` in a Werf tab
    Then nothing appears at the prompt, and Enter runs nothing that the file wrote

  @wip
  @AC_US-44_AC14 @main @WRF-R52
  Scenario: US-44 AC14 (main)
    Given the test suite of phases 1 to 4
    When it runs on this build
    Then it passes as before
