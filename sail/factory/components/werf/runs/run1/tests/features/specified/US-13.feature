# Generated from US-13.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-13 @P1
Feature: US-13 [macOS] Make, open and rename items
  As a user,
  I want the usual actions of a file browser in a right-click menu and on the keys I know from Finder,
  so that I do not have to learn new habits.

  @AC_US-13_AC1 @main @WRF-R67
  Scenario: US-13 AC1 (main)
    Given a folder without an item named as a new folder would be
    When the user picks "New Folder" in the right-click menu of the empty space
    Then a new folder is in the list, and its name is ready to be typed

  @AC_US-13_AC2 @main @WRF-R67
  Scenario: US-13 AC2 (main)
    Given a folder that already has an item with the name of a new text file
    When the user picks "New Text File"
    Then a new empty file with a free name is there, and the first item is unchanged

  @ui @wip
  @AC_US-13_AC3 @main @WRF-R81
  Scenario: US-13 AC3 (main)
    Given a selected text file
    When the user presses Cmd-Down
    Then the file is open in its default app

  @ui @wip
  @AC_US-13_AC4 @main @WRF-R81
  Scenario: US-13 AC4 (main)
    Given a selected folder
    When the user double-clicks on it
    Then the pane shows that folder

  @ui @wip
  @AC_US-13_AC5 @main @WRF-R81
  Scenario: US-13 AC5 (main)
    Given a selected file and no ghost files
    When the user presses Enter
    Then the name of the file is ready to be typed, and the file is not opened

  @ui @wip
  @AC_US-13_AC6 @main @WRF-R73 @WRF-R81
  Scenario: US-13 AC6 (main)
    Given ghost files with a choice for every clash are shown in the other pane, and a file is selected in the active pane
    When the user presses Enter
    Then the plan runs, and no name is opened for typing

  @negative
  @AC_US-13_AC7 @main @FLOW.16
  Scenario: US-13 AC7 (main)
    Given the files a.txt and b.txt in one folder
    When the user renames a.txt to b.txt
    Then Werf refuses it with the reason
    And both files have their old name and content

  @AC_US-13_AC8 @main @WRF-R67
  Scenario: US-13 AC8 (main)
    Given a selected file a.txt
    When the user picks "Duplicate"
    Then the folder has a.txt and a copy with a free name and the same content

  @ui @wip
  @AC_US-13_AC9 @main @WRF-R67
  Scenario: US-13 AC9 (main)
    Given 2 selected items
    When the user picks "Copy Path" and pastes in a text field
    Then the text has the 2 full paths

  @negative
  @AC_US-13_AC10 @main @FLOW.16
  Scenario: US-13 AC10 (main)
    Given a folder in which the user may not write
    When the user picks "New Folder"
    Then Werf says why it cannot, and the folder is unchanged

  @ui @wip
  @AC_US-13_AC11 @main @WRF-R53 @WRF-R67
  Scenario: US-13 AC11 (main)
    Given a selected file
    When the user picks "Share"
    Then the share menu of macOS is shown for that file, and nothing was sent

  @AC_US-13_AC12 @corner @WRF-R67
  Scenario: US-13 AC12 (corner)
    Given the user picked "Cut" for a file
    When the user picks "Paste" in another folder on the same disk
    Then the file is only in the second folder

  @ui @wip
  @AC_US-13_AC13 @corner @WRF-R67
  Scenario: US-13 AC13 (corner)
    Given the user picked "Cut" for a file and never pasted it
    When the user quits Werf
    Then the file is still in its folder

  @negative @NAT-18
  @AC_US-13_AC14 @corner @FLOW.16 @WRF-R52
  Scenario: US-13 AC14 (corner)
    Given a file whose name is being typed
    When the user types a name with a "/" and presses Enter
    Then Werf refuses it with the reason
    And the file has its old name and place

  @ui @wip
  @AC_US-13_AC15 @corner @WRF-R81
  Scenario: US-13 AC15 (corner)
    Given a file photo.jpg
    When the user presses Enter
    Then the part "photo" is selected, and ".jpg" is not

  @ui @wip
  @AC_US-13_AC16 @corner @WRF-R52 @WRF-R81
  Scenario: US-13 AC16 (corner)
    Given a file named "$(touch made-up).txt"
    When the user opens it with a double click
    Then the file is open in its default app, and no file named made-up exists

  @ui @wip
  @AC_US-13_AC17 @corner @WRF-R32 @WRF-R81
  Scenario: US-13 AC17 (corner)
    Given the user has just moved a file, and is now typing the new name of another file
    When the user presses Cmd-Z
    Then only the typed text changes, and the moved file stays in its new place

  @AC_US-13_AC18 @main @WRF-R67
  Scenario: US-13 AC18 (main)
    Given the user picked "Copy" for a file
    When the user picks "Paste" in another folder
    Then the file is in both folders with the same content

  @ui @wip
  @AC_US-13_AC19 @corner @WRF-R81
  Scenario: US-13 AC19 (corner)
    Given an app in the folder Applications, which on disk is a folder
    When the user double-clicks on it
    Then the app is started, and the pane keeps its folder

  @ui @wip
  @AC_US-13_AC20 @main @WRF-R67
  Scenario: US-13 AC20 (main)
    Given a selected file in a pane
    When the user picks "Show in Finder" in the right-click menu
    Then a Finder window shows the folder with that file selected
