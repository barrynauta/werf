# Generated from US-21.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-21 @P1
Feature: US-21 [macOS] See what Claude changed, and put it back
  As a user,
  I want a list per session of what it changed in my files, with a way back,
  so that I can let Claude work and still correct it afterwards.

  @ui @D27
  @AC_US-21_AC1 @main @WRF-R84 @FLOW.18
  Scenario: US-21 AC1 (main)
    Given a session changed 1 text file and made 1 with its own file editing, and moved 1 with a plan in Werf
    When the user opens the changes of that session
    Then the 3 items are listed, each with what happened to it

  @ui
  @AC_US-21_AC2 @main @WRF-R84
  Scenario: US-21 AC2 (main)
    Given a session changed 2 lines of a text file
    When the user picks that file in the changes view
    Then the old and the new lines are shown

  @ui
  @AC_US-21_AC3 @main @WRF-R84 @WRF-R73
  Scenario: US-21 AC3 (main)
    Given a session changed a file
    When the user picks "Put back" for it
    Then ghost files show what will change
    And after Enter the file has its old content

  @ui
  @AC_US-21_AC4 @main @WRF-R84
  Scenario: US-21 AC4 (main)
    Given a session changed 1 file and made 1 with its own file editing, and moved 1 with a plan in Werf
    When the user picks "Put everything back" and presses Enter
    Then the changed file has its old content, and the moved file is in its old folder
    And the new file and the version that was replaced are in the Trash

  @ui
  @AC_US-21_AC5 @main @WRF-R84
  Scenario: US-21 AC5 (main)
    Given a session deleted a file in its folder with the command `rm`
    When the user puts it back
    Then the file is there again with its content

  @ui
  @AC_US-21_AC6 @main @WRF-R84
  Scenario: US-21 AC6 (main)
    Given a session deleted a file with a command
    When the user opens the changes of that session
    Then the file has the words "probably this session"

  @ui
  @AC_US-21_AC7 @main @WRF-R84
  Scenario: US-21 AC7 (main)
    Given a session starts in the home folder
    When the user looks at Werf
    Then a quiet line says that files deleted by a command cannot be brought back there

  @ui
  @AC_US-21_AC8 @main @WRF-R84 @FLOW.18
  Scenario: US-21 AC8 (main)
    Given a session changed a file, and after that the user changed it too
    When the user picks "Put back"
    Then both versions are shown with two choices, "Keep mine" and "Put the old one back", and nothing changes before the user picks one

  @ui @negative
  @AC_US-21_AC9 @main @WRF-R84 @FLOW.18
  Scenario: US-21 AC9 (main)
    Given a session changed a file of 150 MB
    When the user opens the changes of that session
    Then the file is listed, and it says that there is no earlier version and why

  @ui
  @AC_US-21_AC10 @main @WRF-R84
  Scenario: US-21 AC10 (main)
    Given 1 of 3 changes cannot be put back
    When the user picks "Put everything back"
    Then Werf names that item before the user presses Enter

  @ui
  @AC_US-21_AC11 @main @WRF-R84 @WRF-R32
  Scenario: US-21 AC11 (main)
    Given a change was put back
    When the user presses Cmd-Z
    Then the file is as the session had left it

  @ui @NAT-09
  @AC_US-21_AC12 @main @WRF-R84
  Scenario: US-21 AC12 (main)
    Given a session changed a file 8 days ago
    When the user opens Werf
    Then that change and its earlier version are gone

  @ui
  @AC_US-21_AC13 @main @WRF-R84
  Scenario: US-21 AC13 (main)
    Given the earlier versions take almost 1 GB
    When a session changes another file that brings them above it
    Then the oldest versions are removed first, and the total is at most 1 GB

  @ui
  @AC_US-21_AC14 @main @WRF-R84 @WRF-R27
  Scenario: US-21 AC14 (main)
    Given a session changed a file, so there is an earlier version
    When the user removes the file with "Delete now"
    Then the earlier version is gone as well

  @ui
  @AC_US-21_AC15 @corner @WRF-R84
  Scenario: US-21 AC15 (corner)
    Given a plan of a session ran in Werf, and Werf was restarted after it
    When the user puts its changes back
    Then the items are in their old folders

  @ui
  @AC_US-21_AC16 @corner @WRF-R84
  Scenario: US-21 AC16 (corner)
    Given the setting for the copy before a command is off
    When a session starts in a folder
    Then a quiet line says that files deleted by a command cannot be brought back

  @ui
  @AC_US-21_AC17 @corner @WRF-R84
  Scenario: US-21 AC17 (corner)
    Given a command runs while the user makes a file in the same folder
    When the user opens the changes of that session
    Then the file has the words "probably this session", so the user can leave it out

  @negative
  @AC_US-21_AC18 @corner @WRF-R84
  Scenario: US-21 AC18 (corner)
    Given Werf does not answer
    When a session changes a file
    Then the session goes on after at most 2 seconds

  @ui
  @AC_US-21_AC19 @main @WRF-R84
  Scenario: US-21 AC19 (main)
    Given a session moved a file in its folder with the command `mv`
    When the user picks "Put everything back" and presses Enter
    Then the file is at its old place with its content, and what stood at the new place is in the Trash

  @ui @negative
  @AC_US-21_AC20 @main @WRF-R84
  Scenario: US-21 AC20 (main)
    Given a session changed 1 file and made 1 on a disk without a Trash
    When the user picks "Put everything back" and presses Enter
    Then both files are unchanged, and Werf lists them with the reason

  @ui
  @AC_US-21_AC21 @main @WRF-R84 @WRF-R28
  Scenario: US-21 AC21 (main)
    Given a session's plan put a file in the Trash after it had changed that file
    When the user empties the Trash in Werf
    Then the earlier version of that file is gone as well

  @ui @NAT-09
  @AC_US-21_AC22 @corner @WRF-R84 @WRF-R51
  Scenario: US-21 AC22 (corner)
    Given a session changed a file, and the Mac then sleeps for 8 days
    When the Mac wakes with Werf still open
    Then within 1 hour the change and its earlier version are gone

  @ui
  @AC_US-21_AC23 @main @A12 @WRF-R84
  Scenario: US-21 AC23 (main)
    Given a session in a folder of 20,000 items
    When the session runs 20 commands one after another
    Then Werf adds at most 1 second to 19 of them, and never more than 2 seconds

  @ui
  @AC_US-21_AC24 @main @WRF-R84
  Scenario: US-21 AC24 (main)
    Given a session in a folder of more than 20,000 items with 2 Git repositories in it
    When the session goes to one of them with `cd` and deletes a file there, in one command
    Then the file is listed once, and "Put back" brings it back with its content

  @ui @negative
  @AC_US-21_AC25 @corner @WRF-R84
  Scenario: US-21 AC25 (corner)
    Given a session in a folder of more than 20,000 items with 2 Git repositories in it
    When a command of the session deletes a file outside the repository that it works in
    Then the file is listed, and it says that there is no earlier version

  @ui
  @AC_US-21_AC26 @main @WRF-R84
  Scenario: US-21 AC26 (main)
    Given a folder of more than 20,000 items that is not a Git repository
    When a session starts in it
    Then a quiet line says that what a command deletes can be brought back only inside the Git repository that it works in
