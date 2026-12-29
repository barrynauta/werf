# Generated from US-43.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-43 @P2
Feature: US-43 [macOS] The extras are as light, private and safe as the rest
  As a user,
  I want to have the extras without a price when I do not use them,
  so that Werf stays the quiet file manager it is.

  @ui @wip @manual
  @AC_US-43_AC1 @main @WRF-R47
  Scenario: US-43 AC1 (main)
    Given two folders of 1,000 items are open in a repository, with the column Git on, the marks of Compare in view and nothing changing for 60 seconds
    When Werf is measured for 5 minutes
    Then the average is below 1% CPU and below 300 MB of memory

  @ui @wip @manual @NAT-08
  @AC_US-43_AC2 @main @WRF-R53
  Scenario: US-43 AC2 (main)
    Given a connection monitor watches Werf and the programs it starts
    When the user compares, syncs, zips and uses the lenses for an hour in local folders
    Then the monitor counts 0 connections

  @ui
  @AC_US-43_AC3 @main @WRF-R56
  Scenario: US-43 AC3 (main)
    Given VoiceOver is on
    When the user goes through Compare, a sync, a zip, the lenses, the column Git and the marks
    Then every control has a name that says what it does

  @ui
  @AC_US-43_AC4 @main @WRF-R36
  Scenario: US-43 AC4 (main)
    Given two folders are open
    When the user uses only the keyboard
    Then comparing, making the same, opening and making a zip, the column Git and each lens can all be done

  @ui @D32
  @AC_US-43_AC5 @main @WRF-R44
  Scenario: US-43 AC5 (main)
    Given two folders that look alike with a changed file, and a zip
    When the user switches off the button Compare, the marks for changes and "Open a zip in Werf" in the settings
    Then at once there is no button on the divider and no mark, and a double click on the zip gives it to the app of macOS

  @ui
  @AC_US-43_AC6 @main @WRF-R58
  Scenario: US-43 AC6 (main)
    Given opening a zip with an odd name failed
    When the user picks "Share log"
    Then the event is in the log, without the name or the path

  @ui @wip @manual
  @AC_US-43_AC7 @main @WRF-R55
  Scenario: US-43 AC7 (main)
    Given a person who has not read a manual
    When the person does each task of the stories US-35 to US-42 once
    Then all of them succeed; a task that needs an explanation is a fault

  @ui @NAT-16
  @AC_US-43_AC8 @corner @WRF-R48
  Scenario: US-43 AC8 (corner)
    Given settings and folder memory made by run 4b
    When the user opens the new version
    Then all places, favorites, tabs, workspaces and views are as they were

  @ui @negative
  @AC_US-43_AC9 @corner @WRF-R58 @WRF-R52
  Scenario: US-43 AC9 (corner)
    Given a program sends a press on a setting that gives more access
    When Werf refuses it
    Then the log has a line about the refusal, without a name or a path

  @ui @wip @manual
  @AC_US-43_AC10 @main @WRF-R67
  Scenario: US-43 AC10 (main)
    Given a zip that Werf made
    When a person double clicks it in Finder
    Then it unpacks without an error
