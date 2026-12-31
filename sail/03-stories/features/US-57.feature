# Generated from US-57.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-57 @P2
Feature: US-57 [macOS] Go on with my sessions after a restart
  As a user with several Claude tabs,
  I want them to go on by themselves when I open Werf again,
  so that I do not close them all and start new ones.

  @AC_US-57_AC1 @main @WRF-R88
  Scenario: US-57 AC1 (main)
    Given several Claude tabs were open when Werf was quit
    When the user opens Werf again
    Then the conversation of the tab in view goes on, without a click

  @AC_US-57_AC2 @main @WRF-R88
  Scenario: US-57 AC2 (main)
    Given the same tabs
    When Werf has started
    Then those behind another tab have not started, and each goes on when the user opens it

  @AC_US-57_AC3 @main @WRF-R88
  Scenario: US-57 AC3 (main)
    Given the session in a tab had ended before Werf was quit
    When the user opens Werf again
    Then the tab says that it has ended, and only its button goes on with it

  @AC_US-57_AC4 @corner @WRF-R88
  Scenario: US-57 AC4 (corner)
    Given old tabs that have not started
    When the user closes several of them in a row
    Then none of them starts

  @AC_US-57_AC5 @corner @WRF-R88
  Scenario: US-57 AC5 (corner)
    Given the lower area was hidden when Werf was quit
    When the user opens Werf again
    Then no session starts until the area is shown

  @AC_US-57_AC6 @corner @WRF-R88
  Scenario: US-57 AC6 (corner)
    Given a Claude tab in which nothing was typed, kept by a workspace or open when Werf was quit
    When the tab comes back
    Then a new conversation begins in it, and the tab says so

  @AC_US-57_AC7 @corner @WRF-R88 @WRF-R36
  Scenario: US-57 AC7 (corner)
    Given a session has ended and its text is still in the tab
    When the user selects text there and presses Cmd-C
    Then the text is on the clipboard
