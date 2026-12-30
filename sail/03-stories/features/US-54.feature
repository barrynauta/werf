# Generated from US-54.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-54 @P2
Feature: US-54 [macOS] Give a tab a name
  As a user with several sessions open,
  I want to see and choose the names of my terminal and Claude tabs,
  so that I find the right session at once, also when two work in the same folder.

  @AC_US-54_AC1 @main @WRF-R118
  Scenario: US-54 AC1 (main)
    Given a Claude tab whose session has a name in Claude Code
    When the user looks at the tab
    Then it shows that name; without one it shows "Claude:" and the folder

  @AC_US-54_AC2 @main @WRF-R118
  Scenario: US-54 AC2 (main)
    Given a Claude tab or a terminal tab
    When the user double clicks it, types a name and presses Return
    Then the tab has that name, also when the session gets another name, and the program has the keyboard again and got nothing

  @AC_US-54_AC3 @main @WRF-R118 @WRF-R37
  Scenario: US-54 AC3 (main)
    Given a tab with an own name
    When the user quits Werf and opens it again
    Then the tab has that name, also while its session is stopped

  @AC_US-54_AC4 @main @WRF-R118
  Scenario: US-54 AC4 (main)
    Given a tab with an own name
    When the user makes the name empty and presses Return
    Then the tab has its automatic name again

  @AC_US-54_AC5 @main @WRF-R118
  Scenario: US-54 AC5 (main)
    Given a name is being typed
    When the user presses Esc
    Then the tab keeps the name that it had

  @AC_US-54_AC6 @main @WRF-R118 @WRF-R36
  Scenario: US-54 AC6 (main)
    Given a tab in the lower area has the keyboard
    When the user picks "Rename Tab" in the one bar, the menu or the right-click menu of the tab
    Then the name can be typed

  @AC_US-54_AC7 @corner @WRF-R118
  Scenario: US-54 AC7 (corner)
    Given a typed name with a line end or a control character
    When the user keeps it
    Then the name is one line without them, at most 80 characters
