# Generated from US-9.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-9 @P1
Feature: US-9 [macOS] Undo, and find a wrong move back later
  As a user,
  I want to undo what I just did, and to find a wrong move back the next day,
  so that a mistake costs me nothing.

  @AC_US-9_AC1 @main @WRF-R32
  Scenario: US-9 AC1 (main)
    Given the user has just moved 200 files with one action
    When the user presses Cmd-Z
    Then all 200 files are back in their old folder

  @AC_US-9_AC2 @main @WRF-R32
  Scenario: US-9 AC2 (main)
    Given the user has just copied 3 files on a disk with a Trash
    When the user presses Cmd-Z
    Then the 3 copies are in the Trash, and the originals are unchanged

  @FD2
  @AC_US-9_AC3 @main @WRF-R32
  Scenario: US-9 AC3 (main)
    Given on a disk with a Trash the user has just moved a file a.txt to a folder that had an a.txt, with "replace"
    When the user presses Cmd-Z
    Then the old a.txt is back under its name, and the moved a.txt is back in the folder it came from

  @AC_US-9_AC4 @main @WRF-R32
  Scenario: US-9 AC4 (main)
    Given the user renamed a file and then moved another one to the Trash
    When the user presses Cmd-Z twice
    Then first the second file is back in its folder, then the first file has its old name

  @negative @FD8
  @AC_US-9_AC5 @main @WRF-R32 @FLOW.03
  Scenario: US-9 AC5 (main)
    Given the user moved a file, and another file now has its old name and place
    When the user presses Cmd-Z
    Then Werf says why it cannot undo
    And both files are unchanged

  @AC_US-9_AC6 @main @WRF-R32
  Scenario: US-9 AC6 (main)
    Given the user moved a file and restarted Werf
    When the user presses Cmd-Z
    Then no file has changed

  @AC_US-9_AC7 @main @WRF-R90
  Scenario: US-9 AC7 (main)
    Given yesterday the user moved, copied and renamed a file and moved one to the Trash, and restarted Werf since
    When the user opens the list of recent moves
    Then the 4 actions are in the list, each with its time, the item, the old and the new place

  @AC_US-9_AC8 @main @WRF-R90
  Scenario: US-9 AC8 (main)
    Given a move in the list whose file is still in its new place
    When the user clicks on it
    Then the active pane shows the folder where the file is now, with the file selected

  @AC_US-9_AC9 @main @WRF-R73 @WRF-R90
  Scenario: US-9 AC9 (main)
    Given a move in the list whose file has not changed
    When the user picks "Put back"
    Then ghost files show the file in its old folder, and no file has changed on disk

  @negative @NAT-07
  @AC_US-9_AC10 @main @WRF-R90
  Scenario: US-9 AC10 (main)
    Given a move in the list whose file was changed after the move
    When the user picks "Put back"
    Then the file stays where it is, and Werf says why

  @NAT-09
  @AC_US-9_AC11 @main @WRF-R90
  Scenario: US-9 AC11 (main)
    Given the list holds a move of 29 days ago and one of 31 days ago by the fake clock
    When the user opens the list
    Then it shows only the move of 29 days ago

  @FD2
  @AC_US-9_AC12 @corner @WRF-R32 @WRF-R50
  Scenario: US-9 AC12 (corner)
    Given a folder was copied to a disk without a Trash, and another program then saved a new file inside the copy
    When the user presses Cmd-Z and confirms
    Then the new file is still there, and Werf lists it
    And the other files of the copy are gone

  @AC_US-9_AC13 @corner @WRF-R50 @WRF-R90
  Scenario: US-9 AC13 (corner)
    Given Werf is killed during a move of 5 files, after the third
    When the user opens Werf and the list of recent moves
    Then the 3 finished files are in the list

  @AC_US-9_AC14 @corner @WRF-R48 @WRF-R90
  Scenario: US-9 AC14 (corner)
    Given the list of recent moves has entries
    When the user empties the list
    Then the list is empty, also after a restart
    And the files themselves are unchanged

  @ui
  @AC_US-9_AC15 @corner @WRF-R51 @WRF-R90
  Scenario: US-9 AC15 (corner)
    Given a move at 23:59 in the list
    When the time zone of the Mac changes by 6 hours
    Then the list shows the same moment in the new time zone

  @AC_US-9_AC16 @main @WRF-R30 @WRF-R32
  Scenario: US-9 AC16 (main)
    Given the user cancelled a move of 5 files after 2 were done
    When the user presses Cmd-Z
    Then all 5 files are complete in their old folder

  @AC_US-9_AC17 @main @WRF-R90
  Scenario: US-9 AC17 (main)
    Given after a restart, "Put back" shows a ghost file for a file that was moved the day before
    When the user presses Enter
    Then the file is in its old folder and no longer in the new one

  @negative
  @AC_US-9_AC18 @main @WRF-R90
  Scenario: US-9 AC18 (main)
    Given a move in the list, and another file now has the old name and place
    When the user picks "Put back"
    Then both files are unchanged, and Werf says why

  @negative
  @AC_US-9_AC19 @corner @WRF-R90 @WRF-R50
  Scenario: US-9 AC19 (corner)
    Given a copy in the list, made on a disk without a Trash
    When the user picks "Put back"
    Then the copy is still there, and Werf says why

  @D21 @FD8
  @AC_US-9_AC20 @corner @WRF-R32 @WRF-R50
  Scenario: US-9 AC20 (corner)
    Given the user moved 200 files, and another program then changed 1 of them
    When the user presses Cmd-Z
    Then 199 files are back in their old folder
    And the changed file is unchanged in the new folder, and Werf names it

  @D22 @FD13
  @AC_US-9_AC21 @corner @WRF-R32 @WRF-R50
  Scenario: US-9 AC21 (corner)
    Given the user merged a folder into another one by a move, and the folder that went had a Finder tag and a modification date of last year
    When the user presses Cmd-Z
    Then the folder is back with its files, its tag and its modification date

  @D22 @FD13
  @AC_US-9_AC22 @corner @WRF-R90 @WRF-R32
  Scenario: US-9 AC22 (corner)
    Given the user moved a file and pressed Cmd-Z
    When the user opens the list of recent moves
    Then the list has the move and the undo, each with its time
