# Generated from US-24.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-24 @P1
Feature: US-24 [macOS] See a file next to my files
  As a user,
  I want to see what is in the file I have selected, in the same window,
  so that I find the right photo or document without opening it.

  @AC_US-24_AC1 @main @WRF-R61
  Scenario: US-24 AC1 (main)
    Given the lower area is hidden, and a photo is selected
    When the user presses Shift-Cmd-P
    Then the lower area opens with a preview of that photo, and nothing opens next to the panes

  @AC_US-24_AC2 @main @WRF-R61
  Scenario: US-24 AC2 (main)
    Given the preview is in view
    When the user hides the lower area, quits Werf and opens it again
    Then there is no preview in the window

  @AC_US-24_AC3 @main @WRF-R11 @FLOW.04
  Scenario: US-24 AC3 (main)
    Given the preview is in view
    When the user selects a photo in the active pane
    Then the preview shows that photo, as large as fits

  @AC_US-24_AC4 @main @WRF-R65
  Scenario: US-24 AC4 (main)
    Given the preview shows the first of 5 files
    When the user presses the down arrow
    Then the preview shows the second file
    And the pane keeps the keyboard

  @AC_US-24_AC5 @main @WRF-R11
  Scenario: US-24 AC5 (main)
    Given the preview is in view
    When the user makes the other pane active, where another file is selected
    Then the preview shows the file of that pane

  @AC_US-24_AC6 @main @WRF-R63
  Scenario: US-24 AC6 (main)
    Given the lower area was never opened
    When the user opens it
    Then the terminal is in the left half, and the tabs Preview and Info are in the right half

  @AC_US-24_AC7 @main @WRF-R11 @WRF-R61
  Scenario: US-24 AC7 (main)
    Given Preview and Info stand next to each other in the lower area
    When the user selects another file
    Then both show that file

  @AC_US-24_AC8 @main @WRF-R65 @WRF-R59
  Scenario: US-24 AC8 (main)
    Given a folder with 10 files, of which 6 are images
    When the user selects one of the images
    Then a strip of thumbnails of the 6 images stands under the photo, with the selected one marked

  @AC_US-24_AC9 @main @WRF-R65
  Scenario: US-24 AC9 (main)
    Given the filmstrip is in view
    When the user clicks another thumbnail in it
    Then that file is selected in the pane, and the preview shows it

  @AC_US-24_AC10 @main @WRF-R65 @WRF-R59
  Scenario: US-24 AC10 (main)
    Given a folder with 10 files of which 5 are images, and one with 4 files that are all images
    When the user selects an image in each
    Then there is no filmstrip

  @AC_US-24_AC11 @main @FLOW.04
  Scenario: US-24 AC11 (main)
    Given a file that the Mac cannot preview
    When the user selects it
    Then the Preview tab shows its icon, name, size and date, and says that there is no preview

  @AC_US-24_AC12 @main @WRF-R92 @FLOW.02
  Scenario: US-24 AC12 (main)
    Given the preview is in view
    When the user drags the edge at its left and starts Werf again
    Then the preview has the new width

  @AC_US-24_AC13 @main @WRF-R61
  Scenario: US-24 AC13 (main)
    Given the preview is in view
    When the user quits Werf, opens it again and selects a file
    Then the preview is in view, and shows that file

  @AC_US-24_AC14 @main @WRF-R45
  Scenario: US-24 AC14 (main)
    Given a local photo of 5 MB and a Markdown file of 100 KB, and Werf was just started
    When each is selected 20 times, the first one right after the start
    Then in 19 of 20 times the preview is there within 500 ms

  @AC_US-24_AC15 @main @WRF-R53
  Scenario: US-24 AC15 (main)
    Given a web page file, a mail file, an SVG picture and a Word file that each point to a picture on a test server
    When the user selects them one after the other, and presses the space bar on each
    Then the web page and the mail are shown as text, and the SVG and the Word file as a picture of their contents or with the text that there is no preview
    And the test server counts 0 connections

  @AC_US-24_AC16 @main @WRF-R11
  Scenario: US-24 AC16 (main)
    Given the preview shows a film with sound
    When the user does nothing
    Then the film does not play by itself

  @AC_US-24_AC17 @corner @WRF-R31 @WRF-R19 @S1
  Scenario: US-24 AC17 (corner)
    Given a copy waits for a choice between two files, and one of them is only online
    When the user picks "compare"
    Then that one shows its facts and an icon, the other one its preview, and nothing is downloaded

  @AC_US-24_AC18 @main @WRF-R31 @S1
  Scenario: US-24 AC18 (main)
    Given a copy waits for a choice, because a photo with that name exists in the target
    When the user picks "compare"
    Then both photos are in view next to each other, with size, dates and folder

  @AC_US-24_AC19 @corner @FLOW.04
  Scenario: US-24 AC19 (corner)
    Given the preview shows a text file
    When another program saves new text in it
    Then the preview shows the new text within 2 seconds

  @AC_US-24_AC20 @corner @FLOW.04
  Scenario: US-24 AC20 (corner)
    Given the preview shows a file
    When another program deletes that file
    Then the file leaves the list, and the preview says that nothing is selected

  @AC_US-24_AC21 @corner @WRF-R65
  Scenario: US-24 AC21 (corner)
    Given a folder of 1,000 photos
    When the user holds the down arrow for 5 seconds and lets go
    Then each step of the selection is drawn within 200 ms, and within 500 ms after letting go the preview shows the selected photo

  @AC_US-24_AC22 @corner @WRF-R11
  Scenario: US-24 AC22 (corner)
    Given several files are selected
    When the user looks at the preview
    Then it shows the file that was selected last, and says how many are selected

  @AC_US-24_AC23 @corner @WRF-R11
  Scenario: US-24 AC23 (corner)
    Given a folder is selected, or nothing
    When the user looks at the Preview tab
    Then for a folder it shows icon, name and number of items; for nothing it says so

  @AC_US-24_AC24 @corner @WRF-R61 @WRF-R63
  Scenario: US-24 AC24 (corner)
    Given the user used the lower area in the version before this one, with a terminal in one half
    When the user opens the new version
    Then the lower area is as it was left, and Preview and Info can be added with the plus button

  @AC_US-24_AC25 @corner @WRF-R52
  Scenario: US-24 AC25 (corner)
    Given a damaged photo and a damaged PDF
    When the user selects them
    Then the preview says that it cannot show them, and Werf goes on working

  @AC_US-24_AC26 @main @WRF-R61 @WRF-R65
  Scenario: US-24 AC26 (main)
    Given the preview is in view
    When the user selects a photo, then a disk image, then a PDF
    Then the preview stays in its place and says for the disk image that there is no preview, and the panes keep their width

  @AC_US-24_AC27 @corner @WRF-R11
  Scenario: US-24 AC27 (corner)
    Given the floating window shows a file that macOS draws, such as a Word file
    When the user closes it with the space bar and opens it for the next file at once
    Then the window shows the next file and stays open
