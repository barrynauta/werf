# Generated from US-65.md. Do not edit: change the story and run gherkin.py again.
@US-65 @P2
Feature: US-65 [macOS] Long names get the room they need
  As a user with long file names,
  I want the columns beside a name to give way when a name is long,
  so that I can read the whole name without changing anything.

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-65_AC1 @main @WRF-R128
  Scenario: US-65 AC1 (main)
    Given a folder with a name that does not fit
    When the user opens it
    Then the other columns are narrower, and the name has the room that they gave

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-65_AC2 @main @WRF-R128
  Scenario: US-65 AC2 (main)
    Given a folder in which all names fit
    When the user opens it
    Then every column has its usual width

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-65_AC3 @corner @WRF-R128
  Scenario: US-65 AC3 (corner)
    Given a name that is longer than the whole pane
    When the user opens the folder
    Then no column goes away, and the name is shortened in the middle as before

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-65_AC4 @corner @WRF-R128
  Scenario: US-65 AC4 (corner)
    Given a long name makes the columns narrower
    When a filter hides that name
    Then the columns have their usual width again
