# Generated from US-18.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-18 @P1
Feature: US-18 [macOS] See where my Claude sessions stand
  As a user,
  I want a list of all my Claude sessions with their folder and what they are doing,
  so that I see at a glance which one waits for me.

  @AC_US-18_AC1 @main @WRF-R85 @WRF-R66
  Scenario: US-18 AC1 (main)
    Given one Claude session runs in a Werf tab and one in Warp
    When the user looks at the sidebar
    Then both are listed, each with its folder and state

  @AC_US-18_AC2 @main @WRF-R85
  Scenario: US-18 AC2 (main)
    Given a session is working
    When the session ends its turn
    Then the list shows within 5 seconds that it waits for the user

  @AC_US-18_AC3 @main @WRF-R85 @WRF-R89
  Scenario: US-18 AC3 (main)
    Given a session in Warp is working, and Claude Code has no connection with Werf
    When the session asks for a permission
    Then the list shows within 5 seconds that it waits for the user and asks something

  @AC_US-18_AC4 @main @WRF-R85
  Scenario: US-18 AC4 (main)
    Given a session of the list runs in Warp
    When the user clicks it
    Then its folder opens in the active pane

  @AC_US-18_AC5 @main @WRF-R85
  Scenario: US-18 AC5 (main)
    Given a session of the list runs in a Werf tab, and another tab is in front
    When the user clicks it
    Then its folder opens in the active pane, and its tab comes to the front

  @AC_US-18_AC6 @main @WRF-R85
  Scenario: US-18 AC6 (main)
    Given a session ended 1 hour ago
    When the user looks at the list
    Then it is there as finished, under the line of US-59

  @AC_US-18_AC7 @main @WRF-R85 @FLOW.17
  Scenario: US-18 AC7 (main)
    Given the session files cannot be read
    When the user looks at the list
    Then one line says that the sessions cannot be read, and the rest of Werf works

  @AC_US-18_AC8 @main @WRF-R89
  Scenario: US-18 AC8 (main)
    Given a session runs in Warp
    When the user drags a file onto it in the sidebar
    Then the path is copied, and a message says so

  @AC_US-18_AC9 @main @WRF-R89
  Scenario: US-18 AC9 (main)
    Given a session waits at its prompt in a Werf tab that is not in front
    When the user drags a file onto it in the sidebar
    Then its tab comes to the front with the path at the prompt

  @AC_US-18_AC10 @corner @WRF-R85
  Scenario: US-18 AC10 (corner)
    Given a session ended more than 24 hours ago
    When the user looks at the list
    Then it is not there

  @AC_US-18_AC11 @corner @WRF-R85
  Scenario: US-18 AC11 (corner)
    Given a session file holds a state that Werf does not know
    When the user looks at the list
    Then that session is shown as unknown, and the others are right

  @AC_US-18_AC12 @main @WRF-R66 @WRF-R85
  Scenario: US-18 AC12 (main)
    Given the section with the sessions is shown
    When the user hides it
    Then it is gone from the sidebar, also after a restart, and "Show Section" brings it back

  @AC_US-18_AC13 @main @WRF-R85
  Scenario: US-18 AC13 (main)
    Given a program started a session without a person, with `claude -p` or the Agent SDK
    When the user looks at the list
    Then that session is not there, not while it runs and not after it ended

  @AC_US-18_AC14 @main @WRF-R85
  Scenario: US-18 AC14 (main)
    Given a session of the list runs in a tab of Warp, and its folder is already open
    When the user clicks it
    Then Warp comes to the front with the tab of that session

  @AC_US-18_AC15 @corner @WRF-R85 @WRF-R52
  Scenario: US-18 AC15 (corner)
    Given a session in Warp whose address of its tab has another form than that of Warp
    When the user clicks it
    Then Warp comes to the front, and the address is not used
