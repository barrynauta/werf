# Generated from US-3.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-3 @P1
Feature: US-3 [macOS] Browse in two panes
  As a user,
  I want to see two folders next to each other and go through folders in both,
  so that I see source and target at the same time.

  @ui
  @AC_US-3_AC1 @main @WRF-R01 @WRF-R02
  Scenario: US-3 AC1 (main)
    Given Werf has never run on this Mac
    When the user opens Werf
    Then one window shows two panes side by side, each with a folder

  @ui
  @AC_US-3_AC2 @main @WRF-R01
  Scenario: US-3 AC2 (main)
    Given an item is selected in the left pane
    When the user selects 2 items in the right pane
    Then the left pane still has 1 selected item and the right pane has 2

  @ui
  @AC_US-3_AC3 @main @WRF-R04 @WRF-R05
  Scenario: US-3 AC3 (main)
    Given the left pane is active
    When the user presses Tab
    Then the right pane has the coloured header and the bold title
    And the left pane is shown at 70% strength, or stronger where the contrast of 4.5 to 1 needs it

  @ui
  @AC_US-3_AC4 @main @WRF-R62
  Scenario: US-3 AC4 (main)
    Given the active pane shows a folder 4 levels deep
    When the user clicks on the second part of the path
    Then the pane shows that folder, and the breadcrumbs end with it, highlighted

  @ui
  @AC_US-3_AC5 @main @WRF-R70
  Scenario: US-3 AC5 (main)
    Given the user went from folder A to B to C in one tab of the left pane and opened D in the right pane
    And the left pane is active
    When the user presses Cmd-[
    Then the left pane shows B, and the right pane still shows D

  @ui
  @AC_US-3_AC6 @main @WRF-R70
  Scenario: US-3 AC6 (main)
    Given a new tab in which only one folder was opened
    When the user looks at the buttons Back and Forward
    Then both are grey

  @ui
  @AC_US-3_AC7 @main @WRF-R81
  Scenario: US-3 AC7 (main)
    Given a list sorted by name
    When the user clicks on the header of the size column
    Then the list is sorted by size
    And after a restart of Werf this folder is still sorted by size, and another folder by name

  @ui
  @AC_US-3_AC8 @main @WRF-R81
  Scenario: US-3 AC8 (main)
    Given a list sorted by size
    When the user clicks on the header of the size column again
    Then the order is reversed

  @ui
  @AC_US-3_AC9 @main @WRF-R60
  Scenario: US-3 AC9 (main)
    Given a folder that shows name, size, date modified and kind
    When the user switches on date added for this pane
    Then the list shows the column date added
    And the same folder shows it again after a restart of Werf

  @ui
  @AC_US-3_AC10 @main @WRF-R09
  Scenario: US-3 AC10 (main)
    Given a folder with a subfolder of 5,000 files
    When the user opens the folder
    Then the names are shown while the size of the subfolder still has the mark for counting
    And when the count ends, the size of the subfolder is shown

  @ui
  @AC_US-3_AC11 @main @WRF-R09
  Scenario: US-3 AC11 (main)
    Given a folder with a subfolder, and folder sizes on
    When the user switches folder sizes off
    Then the subfolder is shown without a size

  @ui
  @AC_US-3_AC12 @main @WRF-R10
  Scenario: US-3 AC12 (main)
    Given a folder with 1 hidden and 3 other files, and hidden files off
    When the user presses the button for hidden files
    Then the list shows 4 files, and the button shows that hidden files are on

  @ui
  @AC_US-3_AC13 @main @WRF-R50
  Scenario: US-3 AC13 (main)
    Given a folder on a local disk is open
    When another program makes a file in it, renames a second one and deletes a third
    Then the list shows the three changes within 2 seconds

  @ui
  @AC_US-3_AC14 @main @WRF-R45
  Scenario: US-3 AC14 (main)
    Given two folders of 1,000 items were open when Werf was closed
    When the user opens Werf
    Then the user can select an item within 2 seconds

  @ui
  @AC_US-3_AC15 @main @WRF-R45 @WRF-R46
  Scenario: US-3 AC15 (main)
    Given a folder of 10,000 items and a folder of 20,000 items
    When the user opens each one
    Then the names and dates of the first are shown within 1 second and those of the second within 3 seconds
    And a click in the second shows its selection within 200 milliseconds

  @ui
  @AC_US-3_AC16 @main @WRF-R54 @FLOW.01
  Scenario: US-3 AC16 (main)
    Given the user did not give Werf Full Disk Access
    When the user opens a folder that macOS protects
    Then Werf says why it cannot show the folder, with a button that opens the system setting
    And the pane keeps the folder it showed

  @ui
  @AC_US-3_AC17 @main @FLOW.01
  Scenario: US-3 AC17 (main)
    Given a folder on an external disk is open in the left pane
    When the disk is ejected
    Then the left pane shows the nearest folder above it that exists, else the home folder, and says so

  @ui
  @AC_US-3_AC18 @corner @WRF-R46
  Scenario: US-3 AC18 (corner)
    Given a folder of 100,000 items
    When the user opens it
    Then all 100,000 items are in the list, and Werf still runs

  @ui
  @AC_US-3_AC19 @corner @WRF-R50 @WRF-R81
  Scenario: US-3 AC19 (corner)
    Given a list sorted by size with 2 selected items
    When another program changes the size of one of them so that its place in the order changes
    Then the same 2 items are still selected

  @ui
  @AC_US-3_AC20 @corner @WRF-R09 @WRF-R18
  Scenario: US-3 AC20 (corner)
    Given a folder with 3 online only files of 10 MB each
    When Werf counts the size of the folder
    Then the size shown is 30 MB, and the 3 files are still online only on disk

  @ui
  @AC_US-3_AC21 @corner @WRF-R70
  Scenario: US-3 AC21 (corner)
    Given the folder that Back leads to was deleted
    When the user presses Cmd-[
    Then the pane shows the nearest folder above it that exists, and says so

  @ui @wip @manual
  @AC_US-3_AC22 @main @WRF-R50
  Scenario: US-3 AC22 (main)
    Given a folder on a network disk is open in the pane that is not active
    And another computer made one file in it and deleted another
    When the user makes that pane active
    Then the list shows the new file and not the deleted one

  @ui
  @AC_US-3_AC23 @main @WRF-R81
  Scenario: US-3 AC23 (main)
    Given a folder that holds the folders B and D and the files a.txt and c.txt
    When the user sorts the list by name, by size and by date, each also reversed
    Then B and D stand above a.txt and c.txt every time

  @D22 @ui
  @AC_US-3_AC24 @corner @WRF-R50 @WRF-R10
  Scenario: US-3 AC24 (corner)
    Given an exFAT disk with one file photo.jpg that has a Finder tag, and hidden files on
    When the user opens that disk
    Then the list shows photo.jpg and no item ._photo.jpg
