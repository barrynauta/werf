# Generated from US-38.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-38 @P2
Feature: US-38 [macOS] Make a zip file
  As a user,
  I want to put files together in one zip,
  so that I can send them as one file.

  @ui
  @AC_US-38_AC1 @main @WRF-R67
  Scenario: US-38 AC1 (main)
    Given the file Plan.pdf is selected
    When the user picks "Zip" in the right-click menu
    Then Plan.zip stands in the same folder and holds the file, and Plan.pdf is still there

  @ui
  @AC_US-38_AC2 @main @WRF-R67 @FLOW.16
  Scenario: US-38 AC2 (main)
    Given three items are selected, one of them a folder
    When the user picks "Zip"
    Then Archive.zip with all three stands in the same folder, with its name ready to be changed

  @ui
  @AC_US-38_AC3 @main @WRF-R67
  Scenario: US-38 AC3 (main)
    Given a zip that Werf made of a folder with files, a program and a name with an accent
    When it is unpacked with the program ditto of macOS
    Then the contents, names, dates and the right to run the program are the same

  @ui
  @AC_US-38_AC4 @main @WRF-R26
  Scenario: US-38 AC4 (main)
    Given files from two folders are on the boat
    When the user picks "Launch" and then "Zip"
    Then Archive.zip with all of them stands in the folder of the active pane, and the boat keeps its load

  @ui
  @AC_US-38_AC5 @main @WRF-R32
  Scenario: US-38 AC5 (main)
    Given a zip was made
    When the user presses Cmd-Z
    Then the zip is gone and the files are still there

  @ui @NAT-06
  @AC_US-38_AC6 @main @WRF-R30 @FLOW.16
  Scenario: US-38 AC6 (main)
    Given a zip of 2 GB is being made
    When the user cancels it
    Then no zip and no partial file is left

  @ui
  @AC_US-38_AC7 @main @WRF-R36
  Scenario: US-38 AC7 (main)
    Given items are selected in a pane
    When the user types >zip in the one bar and presses Enter
    Then the zip is made

  @ui
  @AC_US-38_AC8 @corner @WRF-R67
  Scenario: US-38 AC8 (corner)
    Given Plan.zip is there already
    When the user zips Plan.pdf
    Then the new one is Plan 2.zip, and the first is unchanged

  @ui
  @AC_US-38_AC9 @corner @WRF-R26
  Scenario: US-38 AC9 (corner)
    Given the boat holds two files named notes.txt from two folders
    When the user zips the load
    Then notes.txt and notes 2.txt are in the zip, each with its own contents

  @ui @negative @NAT-06
  @AC_US-38_AC10 @corner @FLOW.16
  Scenario: US-38 AC10 (corner)
    Given the disk gets full while a zip is made
    When the user waits for the end
    Then Werf says why it stopped, and no partial file is left

  @ui @negative
  @AC_US-38_AC11 @corner @WRF-R67
  Scenario: US-38 AC11 (corner)
    Given one of the selected files cannot be read
    When the user picks "Zip"
    Then no zip is made, and Werf names the file

  @ui
  @AC_US-38_AC12 @corner @WRF-R67
  Scenario: US-38 AC12 (corner)
    Given a selected folder holds a link to a folder outside it
    When the user picks "Zip"
    Then the link is in the zip as a link, and nothing behind it is

  @ui @negative @NAT-06 @NAT-07
  @AC_US-38_AC13 @corner @WRF-R67 @WRF-R30
  Scenario: US-38 AC13 (corner)
    Given one of the files changes while the zip is made
    When the zip step reaches the end
    Then no zip is made, no partial file is left, and Werf names the file that changed

  @ui
  @AC_US-38_AC14 @corner @WRF-R26
  Scenario: US-38 AC14 (corner)
    Given the boat holds items that Claude put there
    When the user picks "Launch" and then "Zip"
    Then Werf names those items first, and the user can leave them out

  @ui @negative
  @AC_US-38_AC15 @corner @WRF-R26
  Scenario: US-38 AC15 (corner)
    Given one item on the boat is no longer there
    When the user zips the load
    Then no zip is made before the user has seen which item is missing and picks to go on without it

  @ui
  @AC_US-38_AC16 @corner @WRF-R67 @WRF-R19
  Scenario: US-38 AC16 (corner)
    Given one of the selected files is only online
    When the user picks "Zip"
    Then Werf says how much must be downloaded and asks first; after a no nothing is downloaded and no zip is made
