# Generated from US-59.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-59 @P2
Feature: US-59 [macOS] Keep the list of sessions short
  As a user who works in many sessions a day,
  I want the finished ones out of the way,
  so that the list shows what runs now.

  @AC_US-59_AC1 @main @WRF-R123
  Scenario: US-59 AC1 (main)
    Given a finished session in the list
    When its conversation goes on, by itself after a restart of Werf or with `claude --resume`
    Then it is in the list once, as the session that runs

  @AC_US-59_AC2 @corner @WRF-R123
  Scenario: US-59 AC2 (corner)
    Given two sessions that both run with the same conversation, or a program that goes on with the conversation of a finished one
    When the user looks at the list
    Then both that run are there, and the finished one stays

  @AC_US-59_AC3 @main @WRF-R123
  Scenario: US-59 AC3 (main)
    Given three sessions finished in the last 24 hours
    When the user looks at the list
    Then they are one line, "Finished (3)", under the sessions that run

  @AC_US-59_AC4 @main @WRF-R123
  Scenario: US-59 AC4 (main)
    Given that line
    When the user clicks it, or its arrow
    Then the finished sessions show under it, also after a restart, and another click folds them again

  @AC_US-59_AC5 @main @WRF-R123
  Scenario: US-59 AC5 (main)
    Given that line, folded or open
    When the user picks "Clear Finished" in its right-click menu
    Then the finished sessions are gone from the list, also after a restart, and the ones that run stay

  @AC_US-59_AC6 @main @WRF-R123
  Scenario: US-59 AC6 (main)
    Given a finished session in the open list
    When the user picks "Remove from List" in its right-click menu
    Then only that one is gone; a session that runs does not have this choice

  @AC_US-59_AC7 @corner @WRF-R123 @WRF-R36
  Scenario: US-59 AC7 (corner)
    Given the sidebar has the keyboard
    When the user goes to the line and presses Right, Left or Return
    Then it opens and folds like the title of a section, and Left on a finished session goes to the line
