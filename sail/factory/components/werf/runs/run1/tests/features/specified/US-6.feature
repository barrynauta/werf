# Generated from US-6.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-6 @P1
Feature: US-6 [macOS] Copy and move between the panes and see it first
  As a user,
  I want to copy or move a selection to the other pane and see what happens before anything is replaced,
  so that nothing disappears without my seeing it.

  @AC_US-6_AC1 @main @WRF-R05
  Scenario: US-6 AC1 (main)
    Given 3 files are selected in the active pane, and none of their names is in the other pane
    When the user presses F5
    Then the 3 files are in both folders, without ghost files first

  @AC_US-6_AC2 @main @WRF-R05
  Scenario: US-6 AC2 (main)
    Given 1 folder is selected, and its name is not in the other pane
    When the user presses F6
    Then the folder is only in the other pane's folder

  @D16
  @AC_US-6_AC3 @main @WRF-R06
  Scenario: US-6 AC3 (main)
    Given both panes show folders on the same disk
    When the user drags a file to the other pane
    Then the file is only in the folder of the other pane

  @D16
  @AC_US-6_AC4 @main @WRF-R06
  Scenario: US-6 AC4 (main)
    Given the panes show folders on two disks
    When the user drags a file to the other pane
    Then the file is in both folders

  @AC_US-6_AC5 @main @WRF-R73
  Scenario: US-6 AC5 (main)
    Given 11 files are selected and the setting for ghost files is 10
    When the user presses F5
    Then the other pane shows 11 ghost files, and no file has changed on disk

  @AC_US-6_AC6 @main @WRF-R73
  Scenario: US-6 AC6 (main)
    Given ghost files are shown, and every name clash has a choice
    When the user presses Enter
    Then the plan runs, and the result on disk is what the ghost files showed

  @AC_US-6_AC7 @main @WRF-R73 @FLOW.03
  Scenario: US-6 AC7 (main)
    Given ghost files are shown
    When the user presses Esc
    Then the ghost files are gone, and no file has changed on disk

  @negative
  @AC_US-6_AC8 @main @WRF-R31
  Scenario: US-6 AC8 (main)
    Given a copy of 2 files whose names are both in the target
    When the user presses F5
    Then both ghost files are marked as a clash
    And Enter does nothing until both have a choice

  @AC_US-6_AC9 @main @WRF-R31
  Scenario: US-6 AC9 (main)
    Given a clash of file a.txt, on a disk with a Trash
    When the user picks "replace" and presses Enter
    Then the new a.txt is in the target, and the old one is in the Trash

  @AC_US-6_AC10 @main @WRF-R31
  Scenario: US-6 AC10 (main)
    Given a clash of file a.txt
    When the user picks "keep both" and presses Enter
    Then the target has the old a.txt unchanged and the new file under a free name

  @AC_US-6_AC11 @main @WRF-R31
  Scenario: US-6 AC11 (main)
    Given 5 clashes
    When the user picks "skip" for all
    Then all 5 are marked as skipped with one choice

  @AC_US-6_AC12 @main @WRF-R31
  Scenario: US-6 AC12 (main)
    Given two folders with the same name, each with 1 file that the other has not
    When the user picks "merge" and presses Enter
    Then the folder in the target has both files

  @FD4
  @AC_US-6_AC13 @main @WRF-R31
  Scenario: US-6 AC13 (main)
    Given a clash on a disk without a Trash
    When the user picks "replace"
    Then Werf warns that this cannot be undone, before Enter

  @AC_US-6_AC14 @main @WRF-R05
  Scenario: US-6 AC14 (main)
    Given the second pane is hidden and 1 file is selected
    When the user presses F6
    Then the second pane comes back with 1 ghost file, and no file has changed on disk

  @AC_US-6_AC15 @corner @WRF-R31
  Scenario: US-6 AC15 (corner)
    Given a folder is moved with "merge", and 3 clashing files inside it are marked "skip"
    When the user presses Enter
    Then the 3 files are still in the source folder, and Werf lists them

  @NAT-07
  @AC_US-6_AC16 @corner @WRF-R50 @WRF-R73
  Scenario: US-6 AC16 (corner)
    Given ghost files are shown for 11 files
    When another program changes 1 of the source files before Enter
    Then the ghost file of that item is marked as changed
    And after Enter 10 files are copied, and the changed one is listed as skipped

  @AC_US-6_AC17 @corner @WRF-R31
  Scenario: US-6 AC17 (corner)
    Given a target disk that does not tell capitals apart holds Photo.jpg
    When the user copies photo.jpg to it
    Then the ghost file is marked as a clash

  @ui @wip
  @AC_US-6_AC18 @corner @WRF-R06
  Scenario: US-6 AC18 (corner)
    Given the user starts a drag of a file
    When the user presses Esc before letting go
    Then no file has changed on disk

  @AC_US-6_AC19 @main @WRF-R31
  Scenario: US-6 AC19 (main)
    Given a clash of file a.txt, where the one in the active pane was changed 1 day later
    When the user picks "compare"
    Then both items are shown next to each other with size, date and folder
    And the one in the active pane is marked as newer
    And no file has changed on disk

  @AC_US-6_AC20 @corner @WRF-R05 @WRF-R31 @WRF-R50
  Scenario: US-6 AC20 (corner)
    Given both panes show the same folder, and 1 file is selected
    When the user presses F5
    Then no file has changed, and no ghost file is shown
    And Werf says that the file is already in that folder

  @ui @wip
  @AC_US-6_AC21 @corner @WRF-R18 @WRF-R50 @FLOW.06
  Scenario: US-6 AC21 (corner)
    Given an online only file is selected, the other pane shows a folder on another disk, and the Mac has no network
    When the user presses F6
    Then Werf names the file and says that it could not be downloaded
    And the file is still online only in its folder, and no file with its name is in the other folder

  @ui @wip
  @AC_US-6_AC22 @corner @WRF-R73 @WRF-R81
  Scenario: US-6 AC22 (corner)
    Given ghost files with a choice for every clash are in the other pane
    And the user then opened another folder in that pane, so that they are out of view
    When the user presses Enter
    Then the plan does not run, and no file has changed on disk

  @D16
  @AC_US-6_AC23 @main @WRF-R06
  Scenario: US-6 AC23 (main)
    Given a file and a folder B in the list of the same pane
    When the user drags the file over folder B and drops it there
    Then folder B lights up before the drop
    And the file is only in folder B

  @D16
  @AC_US-6_AC24 @main @WRF-R06
  Scenario: US-6 AC24 (main)
    Given a file and a folder B on the same disk
    When the user drops the file on folder B while holding Option
    Then the file is in both folders

  @D16
  @AC_US-6_AC25 @main @WRF-R06
  Scenario: US-6 AC25 (main)
    Given the panes show folders on two disks
    When the user drags a file to the other pane while holding Cmd
    Then the file is only in the folder of the other pane

  @ui @wip
  @AC_US-6_AC26 @corner @WRF-R31
  Scenario: US-6 AC26 (corner)
    Given a clash of two files that waits for a choice
    When the user types the letters "a" and "r" without another key, and presses Enter
    Then no choice is made, and no file has changed

  @D21 @FD5
  @AC_US-6_AC27 @corner @WRF-R31
  Scenario: US-6 AC27 (corner)
    Given a clash of two folders with the same name on a disk with a Trash
    When the user picks "replace" and presses Enter
    Then the new folder is in the target with everything in it, and nothing of the old folder is in it
    And the old folder is in the Trash as one item

  @negative @D21 @FD5 @FD4
  @AC_US-6_AC28 @corner @WRF-R31
  Scenario: US-6 AC28 (corner)
    Given a clash of two folders with the same name on a disk without a Trash
    When the ghost files show
    Then "replace" is not offered, and Werf says why
    And merge, skip and keep both are offered

  @negative @D21 @FD5
  @AC_US-6_AC29 @corner @WRF-R31 @WRF-R50
  Scenario: US-6 AC29 (corner)
    Given a folder "a" that lies inside another folder "a"
    When the user moves the inner folder to the folder that holds the outer one
    Then "replace" is not offered, and Werf says why
    And no file has changed
