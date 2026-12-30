# Generated from US-28.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-28 @P2
Feature: US-28 [macOS] A sidebar and rows that suit me
  As a user,
  I want to fold the parts of the sidebar that I seldom use, and to choose the height of the rows,
  so that I see what I need without scrolling.

  @ui @D26
  @AC_US-28_AC1 @main @WRF-R66 @D26
  Scenario: US-28 AC1 (main)
    Given the section Devices is open
    When the user clicks its title
    Then only the title stays, with a sign that it is folded

  @ui @D26
  @AC_US-28_AC2 @main @WRF-R66 @D26
  Scenario: US-28 AC2 (main)
    Given the section Devices is folded
    When the user clicks its title
    Then its items are back at once

  @ui @D26
  @AC_US-28_AC3 @main @WRF-R66 @WRF-R48
  Scenario: US-28 AC3 (main)
    Given Devices is folded
    When the user quits Werf and opens it again
    Then Devices is folded, and the other sections are open

  @ui @D26
  @AC_US-28_AC4 @corner @WRF-R66 @WRF-R36
  Scenario: US-28 AC4 (corner)
    Given the sidebar has the keyboard, on the title of a section
    When the user presses the left arrow and then the right arrow
    Then the section folds, and then opens

  @ui
  @AC_US-28_AC5 @main @WRF-R80
  Scenario: US-28 AC5 (main)
    Given the rows are compact
    When the user picks comfortable in the settings
    Then the rows of both panes are higher at once, and a restart keeps it

  @ui @D26
  @AC_US-28_AC6 @corner @WRF-R66 @WRF-R06
  Scenario: US-28 AC6 (corner)
    Given Favorites is folded
    When the user drags a file onto its title and waits a second
    Then the section opens, so that the file can go to a favorite

  @ui @D26
  @AC_US-28_AC7 @corner @WRF-R66 @WRF-R85
  Scenario: US-28 AC7 (corner)
    Given the section of the Claude sessions is folded
    When a session starts to wait for the user
    Then the title shows that one session waits

  @ui @D26
  @AC_US-28_AC8 @corner @WRF-R66
  Scenario: US-28 AC8 (corner)
    Given Favorites is folded
    When the user drags a folder onto its title and lets go at once
    Then it is added to the own favorites, as in phase 1, and the section opens
