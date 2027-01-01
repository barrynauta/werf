# Generated from US-66.md. Do not edit: change the story and run gherkin.py again.
@US-66 @P2
Feature: US-66 [macOS] Select everything of the same kind
  As a user who cleans up a mixed folder,
  I want to select all items of the same kind as the one in hand,
  so that I move all pictures or all PDFs at once.

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-66_AC1 @main @WRF-R129
  Scenario: US-66 AC1 (main)
    Given a folder with three PDF files and two text files, and one PDF is selected
    When the user picks "Select Same Kind"
    Then the three PDF files are selected

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-66_AC2 @main @WRF-R129
  Scenario: US-66 AC2 (main)
    Given one PDF and one text file are selected
    When the user picks "Select Same Kind"
    Then all PDF files and all text files are selected

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-66_AC3 @corner @WRF-R129
  Scenario: US-66 AC3 (corner)
    Given hidden files are not shown, and a hidden file has the same kind
    When the user picks "Select Same Kind"
    Then the hidden file is not selected
