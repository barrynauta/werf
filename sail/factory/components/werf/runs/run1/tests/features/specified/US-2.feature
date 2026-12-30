# Generated from US-2.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-2 @P1
Feature: US-2 [macOS] Find a file whose name I forgot
  As a user,
  I want to find a file by a few words I remember, also words inside the file,
  so that I find a file whose name I forgot.

  @wip
  @AC_US-2_AC1 @main @WRF-R86
  Scenario: US-2 AC1 (main)
    Given a text file named a7.txt in a subfolder of the open folder, with the words "notice period" in it, indexed by Spotlight
    When the user types "notice period" in the one bar and picks "Find in files"
    Then a7.txt is in the results with its folder

  @wip
  @AC_US-2_AC2 @main @WRF-R86
  Scenario: US-2 AC2 (main)
    Given a file that matches is outside the open folder
    And the results show the open folder only
    When the user switches the search to the whole Mac
    Then that file is in the results

  @wip
  @AC_US-2_AC3 @main @WRF-R86
  Scenario: US-2 AC3 (main)
    Given 2 PDF files and 1 text file match the words, and one PDF was changed in the last 7 days
    When the user limits the search to PDF files changed in the last 7 days
    Then the results show only that one PDF file

  @wip
  @AC_US-2_AC4 @corner @WRF-R71 @WRF-R86
  Scenario: US-2 AC4 (corner)
    Given a result in the one bar
    When the user presses Enter on it
    Then the active pane shows the folder of that file with the file selected

  @wip
  @AC_US-2_AC5 @main @WRF-R71 @WRF-R86
  Scenario: US-2 AC5 (main)
    Given a typed text that matches 5 items in the open folder
    When the one bar shows the matches
    Then the line "Find in files" is under them

  @wip
  @AC_US-2_AC6 @main @WRF-R53 @WRF-R86
  Scenario: US-2 AC6 (main)
    Given a connection monitor that counts the network connections of Werf
    When the user runs 5 searches
    Then the monitor counts 0 connections of Werf

  @wip
  @AC_US-2_AC7 @main @WRF-R86 @FLOW.09
  Scenario: US-2 AC7 (main)
    Given the open folder is on a disk that Spotlight does not index
    When the user picks "Find in files"
    Then Werf says that this disk is not indexed

  @wip
  @AC_US-2_AC8 @main @WRF-R49 @FLOW.09
  Scenario: US-2 AC8 (main)
    Given Spotlight gives no answer for 10 seconds
    When the user picks "Find in files"
    Then after 10 seconds Werf says that Spotlight does not answer
    And filter, go to folder and commands in the one bar work

  @wip
  @AC_US-2_AC9 @main @WRF-R86 @FLOW.09
  Scenario: US-2 AC9 (main)
    Given no file matches the words
    When the user picks "Find in files"
    Then Werf says that nothing was found and shows the words it searched for

  @wip
  @AC_US-2_AC10 @corner @WRF-R52 @WRF-R86
  Scenario: US-2 AC10 (corner)
    Given a file named made-up.txt that does not hold the text below
    When the user searches for: x" || kMDItemFSName == "*
    Then the text is searched as plain words, and made-up.txt is not in the results

  @wip
  @AC_US-2_AC11 @corner @WRF-R86
  Scenario: US-2 AC11 (corner)
    Given 250 files match the words
    When the user picks "Find in files"
    Then 200 results are shown, and Werf says that there are 50 more

  @wip
  @AC_US-2_AC12 @corner @WRF-R86
  Scenario: US-2 AC12 (corner)
    Given a result whose file was deleted after the search
    When the user presses Enter on it
    Then Werf says that the file is gone, and the pane keeps its folder

  @wip
  @AC_US-2_AC13 @corner @WRF-R86 @WRF-R18
  Scenario: US-2 AC13 (corner)
    Given a result that is an online only file
    When the results are shown
    Then the result has the mark for online only
    And the file is still online only on disk

  @wip
  @AC_US-2_AC14 @main @WRF-R11
  Scenario: US-2 AC14 (main)
    Given a found PDF file is selected in the active pane
    When the user presses the space bar
    Then the Quick Look window shows that file
    And the space bar closes it again

  @wip
  @AC_US-2_AC15 @main @WRF-R11 @WRF-R19
  Scenario: US-2 AC15 (main)
    Given a selected file that is only online
    When the user presses the space bar
    Then its name, size and date are shown
    And the file is still online only on disk

  @wip
  @AC_US-2_AC16 @main @WRF-R11 @WRF-R53
  Scenario: US-2 AC16 (main)
    Given a selected web page file that points to a picture on a test server
    When the user presses the space bar
    Then the text of the file is shown
    And the test server counts 0 connections

  @wip
  @AC_US-2_AC17 @main @WRF-R11 @WRF-R67
  Scenario: US-2 AC17 (main)
    Given a selected file
    When the user picks "Quick Look" in the right-click menu
    Then the Quick Look window shows that file
