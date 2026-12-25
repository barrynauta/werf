# Generated from US-21.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-21 @P1
Feature: US-21 [macOS] See what Claude changed, and put it back
  As a user,
  I want a list per session of what it changed in my files, with a way back,
  so that I can let Claude work and still correct it afterwards.

  @AC_US-21_AC1 @main @WRF-R84 @FLOW.18
  Scenario: US-21 AC1 (main)
    Given a session changed 1 text file, made 1 and moved 1
    When the user opens the changes of that session
    Then the 3 items are listed, each with what happened to it

  @AC_US-21_AC2 @main @WRF-R84
  Scenario: US-21 AC2 (main)
    Given a session changed 2 lines of a text file
    When the user picks that file in the changes view
    Then the old and the new lines are shown

  @AC_US-21_AC3 @main @WRF-R84 @WRF-R73
  Scenario: US-21 AC3 (main)
    Given a session changed a file
    When the user picks "Put back" for it
    Then ghost files show what will change
    And after Enter the file has its old content

  @AC_US-21_AC4 @main @WRF-R84
  Scenario: US-21 AC4 (main)
    Given a session changed 1 file, made 1 and moved 1
    When the user picks "Put everything back" and presses Enter
    Then the changed file has its old content, and the moved file is in its old folder
    And the new file is in the Trash

  @AC_US-21_AC5 @main @WRF-R84
  Scenario: US-21 AC5 (main)
    Given a session deleted a file in its folder with the command `rm`
    When the user puts it back
    Then the file is there again with its content

  @AC_US-21_AC6 @main @WRF-R84
  Scenario: US-21 AC6 (main)
    Given a session deleted a file with a command
    When the user opens the changes of that session
    Then the file has the words "probably this session"

  @AC_US-21_AC7 @main @WRF-R84
  Scenario: US-21 AC7 (main)
    Given a session starts in the home folder
    When the user looks at Werf
    Then a quiet line says that files deleted by a command cannot be brought back there

  @AC_US-21_AC8 @main @WRF-R84 @FLOW.18
  Scenario: US-21 AC8 (main)
    Given a session changed a file, and after that the user changed it too
    When the user picks "Put back"
    Then both versions are shown, and nothing changes before the user chooses

  @AC_US-21_AC9 @main @WRF-R84 @FLOW.18
  Scenario: US-21 AC9 (main)
    Given a session changed a file of 150 MB
    When the user opens the changes of that session
    Then the file is listed, and it says that there is no earlier version and why

  @AC_US-21_AC10 @main @WRF-R84
  Scenario: US-21 AC10 (main)
    Given 1 of 3 changes cannot be put back
    When the user picks "Put everything back"
    Then Werf names that item before the user presses Enter

  @AC_US-21_AC11 @main @WRF-R84 @WRF-R32
  Scenario: US-21 AC11 (main)
    Given a change was put back
    When the user presses Cmd-Z
    Then the file is as the session had left it

  @AC_US-21_AC12 @main @WRF-R84
  Scenario: US-21 AC12 (main)
    Given a session changed a file 8 days ago
    When the user opens Werf
    Then that change and its earlier version are gone

  @AC_US-21_AC13 @main @WRF-R84
  Scenario: US-21 AC13 (main)
    Given the earlier versions take almost 1 GB
    When a session changes another file that brings them above it
    Then the oldest versions are removed first, and the total is at most 1 GB

  @AC_US-21_AC14 @main @WRF-R84 @WRF-R27
  Scenario: US-21 AC14 (main)
    Given a session changed a file, so there is an earlier version
    When the user removes the file with "Delete now"
    Then the earlier version is gone as well

  @AC_US-21_AC15 @corner @WRF-R84
  Scenario: US-21 AC15 (corner)
    Given a plan of a session ran in Werf, and Werf was restarted after it
    When the user puts its changes back
    Then the items are in their old folders

  @AC_US-21_AC16 @corner @WRF-R84
  Scenario: US-21 AC16 (corner)
    Given the setting for the copy before a command is off
    When a session starts in a folder
    Then a quiet line says that files deleted by a command cannot be brought back

  @AC_US-21_AC17 @corner @WRF-R84
  Scenario: US-21 AC17 (corner)
    Given a command runs while the user makes a file in the same folder
    When the user opens the changes of that session
    Then the file has the words "probably this session", so the user can leave it out

  @AC_US-21_AC18 @corner @WRF-R84
  Scenario: US-21 AC18 (corner)
    Given Werf does not answer
    When a session changes a file
    Then the session goes on after at most 2 seconds
