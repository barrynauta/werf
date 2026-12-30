# Generated from US-26.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-26 @P1
Feature: US-26 [macOS] Everything about a file in one panel
  As a user,
  I want one panel with the size and all details of what I selected,
  so that I do not need Get Info of Finder or a second tool.

  @ui
  @AC_US-26_AC1 @main @WRF-R69
  Scenario: US-26 AC1 (main)
    Given the Info tab is in view
    When the user selects a file
    Then the size stands at the top, then the dates, kind, path, tags and permissions of that file

  @ui
  @AC_US-26_AC2 @main @WRF-R69
  Scenario: US-26 AC2 (main)
    Given the Info tab shows a photo from a camera
    When the user opens "All metadata"
    Then the camera and the size in pixels are among the values

  @ui
  @AC_US-26_AC3 @main @WRF-R69
  Scenario: US-26 AC3 (main)
    Given the Info tab shows a file
    When the user copies one of the values
    Then exactly that value is on the clipboard

  @ui
  @AC_US-26_AC4 @main @WRF-R69
  Scenario: US-26 AC4 (main)
    Given three files of 1, 2 and 3 MB are selected
    When the user looks at the Info tab
    Then it says 3 items and a total of 6 MB

  @ui
  @AC_US-26_AC5 @main @WRF-R69 @WRF-R09
  Scenario: US-26 AC5 (main)
    Given a folder with subfolders is selected
    When the user looks at the Info tab
    Then the size of all its contents appears when it is counted, with a mark until then

  @ui
  @AC_US-26_AC6 @main @WRF-R67 @WRF-R69
  Scenario: US-26 AC6 (main)
    Given the lower area is hidden
    When the user picks "Get Info" on a file with the right mouse button
    Then the lower area opens with the Info tab in front, for that file

  @ui
  @AC_US-26_AC7 @main @WRF-R67 @WRF-R36
  Scenario: US-26 AC7 (main)
    Given a file is selected
    When the user presses Cmd-I
    Then the Info tab shows that file

  @ui
  @AC_US-26_AC8 @main @WRF-R67 @WRF-R69
  Scenario: US-26 AC8 (main)
    Given the lower area has one half, with a terminal, and no Info tab
    When the user picks "Get Info" on a file
    Then an Info tab for that file stands in front in that half, and the terminal is still there

  @ui
  @AC_US-26_AC9 @main @WRF-R67
  Scenario: US-26 AC9 (main)
    Given nothing is selected
    When the user picks "Get Info" on the empty space of a folder
    Then the Info tab shows the folder itself

  @ui
  @AC_US-26_AC10 @main @WRF-R69
  Scenario: US-26 AC10 (main)
    Given a downloaded file
    When the user opens "All metadata"
    Then the address it came from is there

  @ui
  @AC_US-26_AC11 @main @WRF-R19 @WRF-R69
  Scenario: US-26 AC11 (main)
    Given a file that is only online
    When the user selects it with the Info tab in view
    Then its name, full size and dates are there
    And the file is still online only on disk

  @ui
  @AC_US-26_AC12 @corner @WRF-R69
  Scenario: US-26 AC12 (corner)
    Given a file on a disk without a Spotlight index
    When the user opens "All metadata"
    Then it says that this disk has no index, and the first part is complete

  @ui @NAT-07
  @AC_US-26_AC13 @corner @WRF-R69
  Scenario: US-26 AC13 (corner)
    Given the Info tab shows a file
    When another program changes the size of that file
    Then the new size is shown within 2 seconds

  @ui
  @AC_US-26_AC14 @corner @WRF-R69 @WRF-R92
  Scenario: US-26 AC14 (corner)
    Given the Info tab stands in a pane of the smallest width
    When the user selects a file with a long date
    Then the whole date can be read, over more lines
