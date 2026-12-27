# Generated from US-7.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-7 @P1
Feature: US-7 [Core] No file is ever lost
  As a user,
  I want every copy and move to end either complete or with my original untouched,
  so that I can trust Werf with my files, also when something goes wrong.

  @FD9 @E2 @NAT-06
  @AC_US-7_AC1 @main @WRF-R50 @I8
  Scenario: US-7 AC1 (main)
    Given a plan that copies a file of 100 MB to another disk
    When `run` is killed after 50 MB with `--stop-after`
    Then the source has the same content as before
    And no file with the final name is in the target

  @NAT-06 @FD3
  @AC_US-7_AC2 @main @WRF-R50 @I8
  Scenario: US-7 AC2 (main)
    Given a run that was killed halfway through a copy
    When `recover --json` runs
    Then the temporary file is gone from the target
    And the output names the item as not finished, and the exit code is 0

  @NAT-06 @FD3 @FD6 @FD7 @FD9 @FD10 @E1
  @AC_US-7_AC3 @main @WRF-R50 @I8
  Scenario: US-7 AC3 (main)
    Given plans for a copy, a move, a replace, a merge and an undo, on APFS, on exFAT and on a disk set with `--no-safe-rename`
    When each plan is run once per step and killed after that step, and once more killed halfway through a file that is copied, each time followed by `recover`
    Then every file of the start is present with its content, at its old place, its new place or in the Trash, and no final name holds a part of a file. On a disk without a Trash only two files may be gone: the old item of a replace, once the new one is complete under the final name, and a copy that the undo deletes while its original is present
    And no temporary file of Werf is left

  @AC_US-7_AC4 @main @WRF-R30 @FLOW.03
  Scenario: US-7 AC4 (main)
    Given a run of 5 files of which 2 are done and the third is being copied
    When the user cancels the run
    Then the 2 files are in the target
    And the third has no file in the target, and its source is unchanged

  @negative @FD12
  @AC_US-7_AC5 @main @FLOW.03
  Scenario: US-7 AC5 (main)
    Given a run that copies 3 files, for which the target disk had room at the start
    And 1 file is done
    When another program fills the target disk
    Then the second item ends as failed with the reason "disk full", and the run is paused
    And the first file is in the target, no temporary file is left, and the 3 source files are unchanged

  @negative @FD12
  @AC_US-7_AC6 @main @FLOW.03
  Scenario: US-7 AC6 (main)
    Given a target folder in which the user may not write
    When `run --json` runs a move of 1 file to it
    Then the item ends as failed with the reason no access, and the exit code is 1
    And the source file is unchanged

  @NAT-07 @FD2
  @AC_US-7_AC7 @main @WRF-R31 @WRF-R50
  Scenario: US-7 AC7 (main)
    Given another program makes a file with the final name after the plan was accepted
    When the queue reaches that item
    Then the item is skipped and listed
    And the file of the other program is unchanged

  @NAT-07 @negative
  @AC_US-7_AC8 @corner @WRF-R50
  Scenario: US-7 AC8 (corner)
    Given a folder with 100 files moves to another disk, and all files are copied but not yet deleted
    When another program saves a new version of 1 file in the source folder
    Then that new version is still in the source folder at the end of the run
    And the item ends as failed with the reason that the source changed

  @AC_US-7_AC9 @corner @WRF-R31 @WRF-R50
  Scenario: US-7 AC9 (corner)
    Given a merge by move of a folder with 10 files, of which 3 have the choice "skip"
    When the plan runs
    Then the source folder still has exactly those 3 files

  @negative @FD6
  @AC_US-7_AC10 @corner @WRF-R50 @I8
  Scenario: US-7 AC10 (corner)
    Given a replace on a disk without a Trash, killed when the old item has its second temporary name
    And another program then makes a file with the final name
    When `recover --json` runs
    Then the old item and the file of the other program are both still on the disk
    And the output names both with their place

  @negative
  @AC_US-7_AC11 @corner @WRF-R52 @I8
  Scenario: US-7 AC11 (corner)
    Given a plan with a target outside the folder of `--root`
    When `run` starts
    Then the exit code is 1, and no file has changed

  @AC_US-7_AC12 @corner @WRF-R50
  Scenario: US-7 AC12 (corner)
    Given the source folder holds a link to a folder outside it
    When the folder is moved to another disk
    Then the link is moved as a link, and the folder it points to is unchanged

  @AC_US-7_AC13 @corner @WRF-R46
  Scenario: US-7 AC13 (corner)
    Given a plan of 2,000 files of 1 KB
    When the plan runs
    Then 2,000 files are in the target with the content of their source

  @ui
  @AC_US-7_AC14 @corner @WRF-R50 @WRF-R51
  Scenario: US-7 AC14 (corner)
    Given a copy to another disk is running
    When the Mac sleeps for 5 minutes and wakes
    Then the run ends with every file complete in the target
    And the working time of the run leaves out those 5 minutes

  @wip
  @AC_US-7_AC15 @main @WRF-R57
  Scenario: US-7 AC15 (main)
    Given the code of the shared core
    When the tests of the core run in the build
    Then line coverage is at least 80% and the mutation score is at least 80%
    And the strict concurrency check gives 0 errors

  @NAT-07
  @AC_US-7_AC16 @corner @WRF-R31 @WRF-R50
  Scenario: US-7 AC16 (corner)
    Given an accepted plan that replaces a.txt in the target
    And another program then saves a new version of that a.txt
    When the queue reaches that item
    Then the item is skipped and listed
    And the new version in the target and the source file are both unchanged

  @negative
  @AC_US-7_AC17 @corner @WRF-R31 @WRF-R50
  Scenario: US-7 AC17 (corner)
    Given one plan that replaces a file by itself, where the target folder is reached through a link, and one that moves a folder into its own subfolder
    When `run` starts with each plan
    Then the exit code is 1 each time, and no file has changed

  @AC_US-7_AC18 @main @WRF-R50 @I1
  Scenario: US-7 AC18 (main)
    Given a file with a modification date of last year, a Finder tag and rights for the user only
    When it is copied to another APFS disk
    Then the copy has the same content, modification date, tag and rights

  @D21 @FD11
  @AC_US-7_AC19 @corner @WRF-R50 @I1
  Scenario: US-7 AC19 (corner)
    Given a file with a Finder tag, and the storage in memory set as a disk that cannot keep tags
    When the file is copied to it
    Then the content is complete, and the result of the run names the file and says that its tag was not kept

  @FD6 @E1
  @AC_US-7_AC20 @corner @WRF-R50 @I8
  Scenario: US-7 AC20 (corner)
    Given a replace on a disk without a Trash that is mounted inside the test folder, killed when the old item has its second temporary name
    And `recover` ran once while that disk was not mounted
    When the disk is mounted again and `recover --json` runs
    Then the final name holds the complete old or the complete new item
    And no temporary file of Werf is left on that disk

  @FD3
  @AC_US-7_AC21 @corner @WRF-R50 @I8
  Scenario: US-7 AC21 (corner)
    Given a run that was killed after the old item went to the Trash, and a `recover` that was killed after its first call
    When `recover --json` runs again
    Then the files are the same as after a recovery that was not killed
    And no temporary file of Werf is left

  @negative @D21 @FD11
  @AC_US-7_AC22 @corner @WRF-R50 @I1
  Scenario: US-7 AC22 (corner)
    Given a file with a Finder tag and a link, and a target disk set with `--cannot-keep tags` and `--cannot-keep links`
    When both are moved to that disk
    Then the file is only on the target, and the result says that its tag was not kept
    And the link is still at its old place and ends as failed with the reason cannot keep

  @D22 @FD11
  @AC_US-7_AC23 @corner @WRF-R50
  Scenario: US-7 AC23 (corner)
    Given a file without a tag, and a disk that cannot keep rights
    When the user copies the file to that disk
    Then the copy has the same content, and nothing is named as lost
