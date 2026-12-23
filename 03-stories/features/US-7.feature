# Generated from US-7.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-7 @P1
Feature: US-7 [Core] No file is ever lost
  As a user,
  I want every copy and move to end either complete or with my original untouched,
  so that I can trust Werf with my files, also when something goes wrong.

  @AC_US-7_AC1 @main @WRF-R50 @I8
  Scenario: US-7 AC1 (main)
    Given a plan that copies a file of 100 MB
    When `run` is killed after 50 MB with `--stop-after`
    Then the source has the same content as before
    And no file with the final name is in the target

  @AC_US-7_AC2 @main @WRF-R50 @I8
  Scenario: US-7 AC2 (main)
    Given a run that was killed halfway through a copy
    When `recover --json` runs
    Then the temporary file is gone from the target
    And the output names the item as not finished, and the exit code is 0

  @AC_US-7_AC3 @main @WRF-R50 @I8
  Scenario: US-7 AC3 (main)
    Given plans for a copy, a move, a replace, a merge and an undo, on APFS, exFAT and a network disk
    When each plan is run once per step, killed after that step, and followed by `recover`
    Then every file of the start is present with its content, at its old or its new place
    And no temporary file of Werf is left

  @AC_US-7_AC4 @main @WRF-R30 @FLOW.03
  Scenario: US-7 AC4 (main)
    Given a run of 5 files of which 2 are done and the third is being copied
    When the user cancels the run
    Then the 2 files are in the target
    And the third has no file in the target, and its source is unchanged

  @AC_US-7_AC5 @main @FLOW.03
  Scenario: US-7 AC5 (main)
    Given a run that copies 3 files, for which the target disk had room at the start
    And 1 file is done
    When another program fills the target disk
    Then the second item ends as failed with the reason "disk full", and the run is paused
    And the first file is in the target, no temporary file is left, and the 3 source files are unchanged

  @AC_US-7_AC6 @main @FLOW.03
  Scenario: US-7 AC6 (main)
    Given a target folder in which the user may not write
    When `run --json` runs a move of 1 file to it
    Then the item ends as failed with the reason no access, and the exit code is 1
    And the source file is unchanged

  @AC_US-7_AC7 @main @WRF-R31 @WRF-R50
  Scenario: US-7 AC7 (main)
    Given another program makes a file with the final name after the plan was accepted
    When the queue reaches that item
    Then the item is skipped and listed
    And the file of the other program is unchanged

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

  @AC_US-7_AC10 @corner @WRF-R50 @I8
  Scenario: US-7 AC10 (corner)
    Given a replace on a disk without a Trash, killed when the old item has its second temporary name
    And another program then makes a file with the final name
    When `recover --json` runs
    Then the old item and the file of the other program are both still on the disk
    And the output names both with their place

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

  @AC_US-7_AC14 @corner @WRF-R50 @WRF-R51
  Scenario: US-7 AC14 (corner)
    Given a copy to another disk is running
    When the Mac sleeps for 5 minutes and wakes
    Then the run ends with every file complete in the target
    And the working time of the run leaves out those 5 minutes

  @AC_US-7_AC15 @main @WRF-R57
  Scenario: US-7 AC15 (main)
    Given the code of the shared core
    When the tests of the core run in the build
    Then line coverage is at least 80% and the mutation score is at least 80%
    And the strict concurrency check gives 0 errors
