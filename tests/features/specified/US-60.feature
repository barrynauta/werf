# Generated from US-60.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-60 @P2
Feature: US-60 [macOS] A third pane at the bottom
  As a user who works with a terminal or Claude at the bottom,
  I want to open a third pane next to the two that are there,
  so that I see the preview and the facts of a file at once, and nothing opens in the upper half.

  @ui
  @AC_US-60_AC1 @main @WRF-R61 @WRF-R63
  Scenario: US-60 AC1 (main)
    Given the lower area has a terminal in the first pane, and the tabs Preview and Info in the second
    When the user clicks the button at the right end of the lower area
    Then a third pane opens there with Info, Preview stays in the second, and the button shows that it is on

  @ui
  @AC_US-60_AC2 @main @WRF-R61 @WRF-R63
  Scenario: US-60 AC2 (main)
    Given the third pane is open
    When the user clicks the button again
    Then the third pane closes, its tabs stand behind those of the second pane, and the same tab as before is in front there

  @ui
  @AC_US-60_AC3 @main @WRF-R61 @WRF-R36
  Scenario: US-60 AC3 (main)
    Given the lower area is hidden
    When the user presses Shift-Cmd-P
    Then the lower area opens with three panes

  @ui
  @AC_US-60_AC4 @main @WRF-R63
  Scenario: US-60 AC4 (main)
    Given a program runs in a tab of the third pane
    When the user closes that pane with the button
    Then the program goes on, in a tab of the second pane

  @ui
  @AC_US-60_AC5 @main @WRF-R92
  Scenario: US-60 AC5 (main)
    Given the third pane is open
    When the user drags its edge and starts Werf again
    Then it has the new width, and a double click on the edge gives it a quarter of the width again

  @ui
  @AC_US-60_AC6 @corner @WRF-R61
  Scenario: US-60 AC6 (corner)
    Given the third pane is open
    When the user quits Werf and opens it again
    Then the three panes have the same tabs as before

  @ui
  @AC_US-60_AC7 @corner @WRF-R63
  Scenario: US-60 AC7 (corner)
    Given the lower area has three panes
    When the user closes the first one, or the last tab of one
    Then the others stay, and its tabs, if any, go to the pane next to it
