# Generated from US-30.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-30 @P2
Feature: US-30 [macOS] Group what is in a folder
  As a user,
  I want the items of a folder in groups,
  so that I see this week's files, or all PDFs, together.

  @ui
  @AC_US-30_AC1 @main @WRF-R68
  Scenario: US-30 AC1 (main)
    Given a folder that was never grouped
    When the user opens it
    Then there are no groups

  @ui
  @AC_US-30_AC2 @main @WRF-R68
  Scenario: US-30 AC2 (main)
    Given a folder with documents, pictures and folders
    When the user arranges by kind
    Then each kind has a title with its items under it

  @ui
  @AC_US-30_AC3 @main @WRF-R68
  Scenario: US-30 AC3 (main)
    Given it is 20 June 2026, and there are files changed today, on 19 June, 15 June, 1 June, 10 March 2026 and 5 May 2025
    When the user arranges by date
    Then the groups are, from the top: today, yesterday, last 7 days, last 30 days, March 2026 and 2025, each with one file

  @ui
  @AC_US-30_AC4 @main @WRF-R68 @WRF-R81
  Scenario: US-30 AC4 (main)
    Given a folder with 2 folders and 5 files
    When the user arranges by date, by size and by kind
    Then each time the 2 folders are a group of their own at the top

  @ui
  @AC_US-30_AC5 @main @WRF-R68
  Scenario: US-30 AC5 (main)
    Given files of 10 KB, 5 MB and 2 GB
    When the user arranges by size
    Then they are in three groups

  @ui
  @AC_US-30_AC6 @main @WRF-R68 @WRF-R59
  Scenario: US-30 AC6 (main)
    Given a folder was left arranged by kind
    When the user opens it again after a restart
    Then it is arranged by kind

  @ui
  @AC_US-30_AC7 @main @WRF-R68
  Scenario: US-30 AC7 (main)
    Given a folder is arranged by kind
    When the user sorts by size
    Then the items are sorted by size inside each group

  @ui
  @AC_US-30_AC8 @main @WRF-R68 @WRF-R36
  Scenario: US-30 AC8 (main)
    Given a folder is arranged
    When the user goes down with the arrow key past the end of a group
    Then the selection goes to the first item of the next group

  @ui
  @AC_US-30_AC9 @main @WRF-R68
  Scenario: US-30 AC9 (main)
    Given a folder is open as columns
    When the user looks at the Arrange button
    Then it is grey and says why

  @ui
  @AC_US-30_AC10 @corner @WRF-R68 @WRF-R46
  Scenario: US-30 AC10 (corner)
    Given a folder of 20,000 items
    When the user arranges it by date
    Then the groups are there within 1 second
