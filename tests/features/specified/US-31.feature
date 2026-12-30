# Generated from US-31.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-31 @P2
Feature: US-31 [macOS] Finder tags
  As a user,
  I want to see and set the tags that Finder uses,
  so that my colours and labels work in both apps.

  @ui
  @AC_US-31_AC1 @main @WRF-R42
  Scenario: US-31 AC1 (main)
    Given a file with the tag Red from Finder
    When the user opens its folder
    Then a red mark stands at the file, and pointing at it says Red

  @ui
  @AC_US-31_AC2 @main @WRF-R42 @WRF-R67
  Scenario: US-31 AC2 (main)
    Given two files are selected
    When the user picks the tag Red in the right-click menu
    Then both have the tag Red, also in Finder

  @ui
  @AC_US-31_AC3 @main @WRF-R42
  Scenario: US-31 AC3 (main)
    Given a file with the tags Red and Work
    When the user takes Red away
    Then the file has only Work

  @ui
  @AC_US-31_AC4 @main @WRF-R42
  Scenario: US-31 AC4 (main)
    Given a selected file
    When the user types a new tag name
    Then the file has that tag, and Finder shows it

  @ui @D30
  @AC_US-31_AC5 @main @WRF-R32 @WRF-R42
  Scenario: US-31 AC5 (main)
    Given the user has just set a tag on three files
    When the user presses Cmd-Z
    Then the three files have the tags they had before

  @ui
  @AC_US-31_AC6 @main @WRF-R60
  Scenario: US-31 AC6 (main)
    Given the column Tags is off
    When the user switches it on
    Then the column names the tags of each file

  @ui
  @AC_US-31_AC7 @main @WRF-R66
  Scenario: US-31 AC7 (main)
    Given the section Tags is off at the first start
    When the user switches it on
    Then it shows the tags that Finder has

  @ui
  @AC_US-31_AC8 @corner @WRF-R66 @WRF-R86
  Scenario: US-31 AC8 (corner)
    Given the section Tags is in view
    When the user clicks Red
    Then the one bar opens with the files that have the tag Red, as the results of a search, each with its folder

  @ui
  @AC_US-31_AC9 @main @WRF-R68
  Scenario: US-31 AC9 (main)
    Given a folder with files that have tags
    When the user arranges by tag
    Then each tag has a group, files without a tag are last, and a file with the tags Red and Work stands in both groups

  @ui
  @AC_US-31_AC10 @corner @WRF-R42
  Scenario: US-31 AC10 (corner)
    Given a selection where one file has Red and the other has not
    When the user opens the tags
    Then Red shows as partly set, and a click sets it on both

  @ui @negative
  @AC_US-31_AC11 @corner @WRF-R42 @FLOW.16
  Scenario: US-31 AC11 (corner)
    Given a file that may not be changed
    When the user sets a tag
    Then it is refused with the reason, and the other files of the selection have the tag
