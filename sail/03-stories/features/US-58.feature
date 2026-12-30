# Generated from US-58.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-58 @P2
Feature: US-58 [macOS] Put my tabs in order
  As a user with several tabs,
  I want to drag a tab to another place,
  so that the order is my own.

  @AC_US-58_AC1 @main @WRF-R121
  Scenario: US-58 AC1 (main)
    Given three tabs in a half of the lower area
    When the user drags one between or behind the others
    Then a line shows the place, the tab lands there, and the same tab stays in front

  @AC_US-58_AC2 @main @WRF-R121
  Scenario: US-58 AC2 (main)
    Given the lower area has two halves
    When the user drags a tab with a program to the other half
    Then the tab stands there, and its program and its screen go on

  @AC_US-58_AC3 @main @WRF-R121
  Scenario: US-58 AC3 (main)
    Given the user changed the order
    When Werf is quit and opened again
    Then the order is the same

  @AC_US-58_AC4 @corner @WRF-R121
  Scenario: US-58 AC4 (corner)
    Given a tab that is dragged
    When the user lets go on its own place or outside the tabs
    Then nothing changes

  @AC_US-58_AC5 @corner @WRF-R121
  Scenario: US-58 AC5 (corner)
    Given a half with one tab
    When the user drags that tab to the other half
    Then the empty half goes away

  @AC_US-58_AC6 @main @WRF-R121
  Scenario: US-58 AC6 (main)
    Given a pane with several tabs
    When the user drags one along the row
    Then it lands there, and the folder in view stays in view
