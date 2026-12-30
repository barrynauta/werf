# Generated from US-35.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-35 @P1
Feature: US-35 [macOS] See how two folders differ
  As a user,
  I want to see at a glance what one folder has and the other has not,
  so that I do not compare two lists by eye.

  @ui
  @AC_US-35_AC1 @main @WRF-R74
  Scenario: US-35 AC1 (main)
    Given the left folder has 6 items and the right one has 8, and 3 names are in both
    When the user opens both
    Then a button "Compare" stands on the divider, and no marks

  @ui
  @AC_US-35_AC2 @main @WRF-R74
  Scenario: US-35 AC2 (main)
    Given the left folder has 6 items and the right one has 8, and 2 names are in both
    When the user opens both
    Then the divider shows nothing

  @ui
  @AC_US-35_AC3 @main @WRF-R74 @WRF-R39
  Scenario: US-35 AC3 (main)
    Given the left folder has a file that the right one has not, and a file that has another size on the right
    When the user clicks Compare
    Then the first has the mark "only here" and the second the mark "different", and equal files have no mark

  @ui
  @AC_US-35_AC4 @main @WRF-R74
  Scenario: US-35 AC4 (main)
    Given the marks are in view
    When the user clicks Compare again
    Then the marks are gone

  @ui
  @AC_US-35_AC5 @main @WRF-R74
  Scenario: US-35 AC5 (main)
    Given the marks are in view
    When the user opens another folder in one pane
    Then the marks are gone

  @ui
  @AC_US-35_AC6 @main @WRF-R74
  Scenario: US-35 AC6 (main)
    Given two folders that share no name
    When the user picks "Compare the Two Folders" in the menu or in the one bar
    Then every item has the mark "only here", on its own side

  @ui
  @AC_US-35_AC7 @main @WRF-R74
  Scenario: US-35 AC7 (main)
    Given the marks are in view
    When the user points at a mark
    Then a line joins the two items, and a text says what differs and what a click does

  @ui
  @AC_US-35_AC8 @main @WRF-R74
  Scenario: US-35 AC8 (main)
    Given a file has the mark "only here" on the left
    When the user clicks the mark
    Then the file is copied to the right folder, and Cmd-Z takes the copy away

  @ui
  @AC_US-35_AC9 @main @WRF-R74 @WRF-R73
  Scenario: US-35 AC9 (main)
    Given a file differs, and the left pane is active
    When the user clicks its mark
    Then a ghost file in the right pane shows the replace, and nothing has changed before Enter

  @ui
  @AC_US-35_AC10 @main @WRF-R74 @WRF-R73
  Scenario: US-35 AC10 (main)
    Given a file differs, the left pane is active, and the file on the right is newer
    When the user clicks its mark
    Then the ghost file warns that a newer file would be replaced

  @ui
  @AC_US-35_AC11 @main @WRF-R74 @WRF-R36
  Scenario: US-35 AC11 (main)
    Given the marks are in view
    When the user uses only the keyboard
    Then each mark can be reached, says what it is and what Enter does, and Enter does it

  @ui
  @AC_US-35_AC12 @corner @WRF-R39
  Scenario: US-35 AC12 (corner)
    Given two files with the same name and size whose dates are 2 seconds apart, and two whose dates are 3 seconds apart
    When the user compares the folders
    Then only the second pair has the mark "different"

  @ui
  @AC_US-35_AC13 @corner @WRF-R39
  Scenario: US-35 AC13 (corner)
    Given both sides have a folder Drafts, with other files in it
    When the user compares the folders
    Then Drafts has no mark, and the line of the comparison says that folders are compared by name only

  @ui @negative
  @AC_US-35_AC14 @corner @FLOW.11
  Scenario: US-35 AC14 (corner)
    Given the size and date of one file cannot be read
    When the user compares the folders
    Then that file is named as not compared, and the others have their marks

  @ui
  @AC_US-35_AC15 @corner @WRF-R39 @WRF-R19
  Scenario: US-35 AC15 (corner)
    Given one of the folders is in a cloud drive with files that are only online
    When the user compares the folders
    Then the files are compared by size and date, and nothing is downloaded

  @ui @NAT-07
  @AC_US-35_AC16 @corner @WRF-R74
  Scenario: US-35 AC16 (corner)
    Given the marks are in view
    When another program adds a file to one of the two folders
    Then the file has its mark within 2 seconds

  @ui @negative
  @AC_US-35_AC17 @corner @WRF-R74
  Scenario: US-35 AC17 (corner)
    Given both panes show the same folder
    When the user picks "Compare the Two Folders"
    Then Werf says that both panes show the same folder, and no marks appear

  @ui
  @AC_US-35_AC18 @corner @WRF-R74 @WRF-R92
  Scenario: US-35 AC18 (corner)
    Given the marks are in view
    When the user drags the divider, starting on a mark
    Then the panes change their width, and nothing is copied

  @ui
  @AC_US-35_AC19 @corner @WRF-R74
  Scenario: US-35 AC19 (corner)
    Given two folders of 10,000 items each, with half of the names the same
    When the user clicks Compare
    Then the marks in view are there within 1 second, and scrolling both panes keeps each mark at its row

  @ui
  @AC_US-35_AC20 @corner @WRF-R74
  Scenario: US-35 AC20 (corner)
    Given a pane has a filter, or shows icons or columns
    When the user picks "Compare the Two Folders"
    Then both panes show the list without a filter, and Werf goes back to the earlier view when the marks are taken away

  @ui
  @AC_US-35_AC21 @main @WRF-R74 @WRF-R31 @WRF-R32
  Scenario: US-35 AC21 (main)
    Given the ghost file of a differing file is in view, with Replace chosen, and the file on the right is older
    When the user presses Enter
    Then the file is replaced, the old one is in the Trash, and Cmd-Z brings it back

  @ui @negative
  @AC_US-35_AC22 @corner @WRF-R74 @WRF-R31
  Scenario: US-35 AC22 (corner)
    Given the ghost file of a differing file is in view, and the file on the right is newer
    When the user presses Enter without a choice
    Then nothing changes, for the clash waits for a choice

  @ui
  @AC_US-35_AC23 @corner @WRF-R74
  Scenario: US-35 AC23 (corner)
    Given the left folder has 4 items and the right one has 8, and 2 names are in both
    When the user opens both
    Then the divider shows nothing

  @ui
  @AC_US-35_AC24 @corner @WRF-R39
  Scenario: US-35 AC24 (corner)
    Given the left folder has a.txt and the right one, on a disk that does not tell capitals apart, has A.txt with the same size and date
    When the user compares the folders
    Then neither has a mark

  @ui
  @AC_US-35_AC25 @corner @WRF-R74
  Scenario: US-35 AC25 (corner)
    Given the two folders have hidden files that differ, and hidden files are not shown
    When the user compares the folders
    Then they have no mark, and the line of the comparison says how many hidden items were left out

  @ui
  @AC_US-35_AC26 @corner @WRF-R74 @WRF-R61
  Scenario: US-35 AC26 (corner)
    Given the second pane is hidden
    When the user picks "Compare the Two Folders"
    Then the second pane comes back with its folder, and the marks are shown
