# Generated from US-64.md. Do not edit: change the story and run gherkin.py again.
@US-64 @P2
Feature: US-64 [macOS] The other pane follows the selection
  As a user who looks through many folders,
  I want the other pane to show the folder that I select,
  so that I see what is in a folder without leaving the list.

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-64_AC1 @main @WRF-R127
  Scenario: US-64 AC1 (main)
    Given the left pane is active and the other pane follows
    When the user selects the folder A
    Then the right pane shows A, and the left pane stays active

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-64_AC2 @main @WRF-R127
  Scenario: US-64 AC2 (main)
    Given the right pane shows A because it follows
    When the user selects a file
    Then the right pane still shows A

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-64_AC3 @main @WRF-R127 @WRF-R70
  Scenario: US-64 AC3 (main)
    Given the right pane showed the folder Q and then followed two folders
    When the user goes Back in the right pane
    Then it shows Q

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-64_AC4 @main @WRF-R127
  Scenario: US-64 AC4 (main)
    Given the other pane follows
    When the user walks past five folders with the arrow keys and stops
    Then only the last folder opens in the other pane

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-64_AC5 @corner @WRF-R127
  Scenario: US-64 AC5 (corner)
    Given the other pane follows
    When the user opens a folder of their own in it
    Then it stays there until another folder is selected in the pane that leads

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-64_AC6 @corner @WRF-R127
  Scenario: US-64 AC6 (corner)
    Given the other pane follows
    When the user hides the second pane
    Then following is off, also when the pane comes back

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-64_AC7 @corner @WRF-R127
  Scenario: US-64 AC7 (corner)
    Given the other pane follows, and a folder that macOS would ask about
    When the user selects that folder
    Then macOS asks nothing, and the other pane stays as it is
