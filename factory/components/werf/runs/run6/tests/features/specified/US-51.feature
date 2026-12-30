# Generated from US-51.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-51 @P2
Feature: US-51 [macOS] Plugins cost nothing while I do not use them
  As a user,
  I want Werf with plugins to be as light as Werf without them, as long as I do not use one,
  so that Werf stays the quiet file manager it is.

  @ui @wip @manual @D33
  @AC_US-51_AC1 @main @WRF-R115 @WRF-R47
  Scenario: US-51 AC1 (main)
    Given 5 plugins are installed and all off, and two folders of 1,000 items are open with nothing changing for 60 seconds
    When Werf is measured for 5 minutes
    Then no plugin process exists, and the average is below 1% CPU and below 300 MB of memory

  @ui @wip @manual @D33
  @AC_US-51_AC2 @main @WRF-R115 @WRF-R47
  Scenario: US-51 AC2 (main)
    Given 5 plugins are on, and none was used for 30 seconds
    When Werf is measured as in AC1
    Then the same holds

  @ui @D33
  @AC_US-51_AC3 @main @WRF-R100
  Scenario: US-51 AC3 (main)
    Given a plugin that keeps running was used once
    When 30 seconds pass without a call
    Then its process ends

  @ui @D33
  @AC_US-51_AC4 @main @WRF-R115 @WRF-R105
  Scenario: US-51 AC4 (main)
    Given 5 plugins are installed, on and off, and none works
    When the test asks for the state
    Then Werf holds no timer and no file watch for plugins

  @ui @D33
  @AC_US-51_AC5 @main @WRF-R115 @WRF-R29
  Scenario: US-51 AC5 (main)
    Given a column plugin that never answers, in a folder of 10,000 items
    When the user scrolls and clicks for a minute
    Then scrolling does not stop, and each click shows its selection within 200 ms

  @ui @D33
  @AC_US-51_AC6 @main @WRF-R53
  Scenario: US-51 AC6 (main)
    Given a connection monitor watches Werf and the programs it starts, and only contained plugins are on
    When the user uses an action, a column, a preview and a source for an hour
    Then the monitor counts 0 connections

  @ui @D33
  @AC_US-51_AC7 @main @WRF-R56
  Scenario: US-51 AC7 (main)
    Given VoiceOver is on
    When the user goes through the Plugins tab, the approval screen, a notice of a fault, a column and a section of a plugin
    Then every control has a name that says what it does, and the state of each plugin is read

  @ui @wip @manual @D33
  @AC_US-51_AC8 @main @WRF-R55
  Scenario: US-51 AC8 (main)
    Given a person who has not read a manual
    When the person installs a plugin, says yes to it, uses it, and switches it off
    Then all of it succeeds; a task that needs an explanation is a fault

  @ui @wip @manual @D33
  @AC_US-51_AC9 @main @WRF-R48
  Scenario: US-51 AC9 (main)
    Given settings and data made by the build of phase 4
    When the user opens the new version
    Then everything is as it was, and no plugin is on

  @wip @D33
  @AC_US-51_AC10 @main @WRF-R52
  Scenario: US-51 AC10 (main)
    Given the test suite of phases 1 to 4 and of the security repair
    When it runs on this build, with plugins on
    Then it passes as before
