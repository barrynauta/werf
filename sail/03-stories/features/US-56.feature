# Generated from US-56.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-56 @P2
Feature: US-56 [macOS] See which tab needs me
  As a user with several Claude tabs,
  I want the tab that needs me to draw my attention,
  so that no session stands still without my knowing.

  @AC_US-56_AC1 @main @WRF-R120
  Scenario: US-56 AC1 (main)
    Given a Claude tab, and the user is in another part of Werf or in another application
    When Claude asks a question in that tab, such as for a permission
    Then the tab glows slowly in yellow until the question is answered

  @AC_US-56_AC2 @main @WRF-R120
  Scenario: US-56 AC2 (main)
    Given a tab that glows
    When the user clicks in that tab
    Then the light stops, and the yellow dot stays while the question is open

  @AC_US-56_AC3 @main @WRF-R120
  Scenario: US-56 AC3 (main)
    Given Claude works in a tab that is not in view
    When Claude is ready
    Then the tab has a white dot, which goes when the user opens the tab

  @AC_US-56_AC4 @main @WRF-R120
  Scenario: US-56 AC4 (main)
    Given "Reduce motion" is on in macOS
    When Claude asks a question in a tab
    Then the tab has the yellow light, and it does not move

  @AC_US-56_AC5 @main @WRF-R120
  Scenario: US-56 AC5 (main)
    Given Claude works in the tab that is in view, or a session just started
    When Claude is ready
    Then the tab shows nothing more than its name
