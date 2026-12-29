# Generated from US-42.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-42 @P3
Feature: US-42 [macOS] The duck
  As a user,
  I want to meet the duck where there is nothing else to see,
  so that Werf has a character that never stands in my way.

  @ui
  @AC_US-42_AC1 @main @WRF-R77
  Scenario: US-42 AC1 (main)
    Given an empty folder
    When the user opens it
    Then the duck is there with a line that says that the folder is empty

  @ui
  @AC_US-42_AC2 @main @WRF-R77
  Scenario: US-42 AC2 (main)
    Given a copy that takes longer than 10 seconds
    When 10 seconds have passed
    Then the duck stands next to the progress, and it is gone when the copy has ended

  @ui
  @AC_US-42_AC3 @main @WRF-R77
  Scenario: US-42 AC3 (main)
    Given a copy that takes 5 seconds
    When the user looks at the progress
    Then there is no duck

  @ui
  @AC_US-42_AC4 @main @WRF-R77
  Scenario: US-42 AC4 (main)
    Given the duck in an empty folder
    When the user drops a file on it, right-clicks on it, or pastes
    Then the same happens as on empty space without a duck

  @ui
  @AC_US-42_AC5 @main @WRF-R77
  Scenario: US-42 AC5 (main)
    Given a folder where a filter leaves nothing, or that holds only hidden files
    When the user looks at the pane
    Then the text says so, and there is no duck

  @ui @manual
  @AC_US-42_AC6 @corner @WRF-R56
  Scenario: US-42 AC6 (corner)
    Given the setting "Reduce motion" of macOS is on
    When a long copy runs
    Then the duck stands still

  @ui
  @AC_US-42_AC7 @corner @WRF-R56
  Scenario: US-42 AC7 (corner)
    Given VoiceOver is on
    When the user goes through an empty folder
    Then it says that the folder is empty, and does not name the duck

  @ui
  @AC_US-42_AC8 @corner @WRF-R77
  Scenario: US-42 AC8 (corner)
    Given an empty folder in each of the four themes, and in a pane of 280 points
    When the user looks at it
    Then the duck is whole, and the text can be read
