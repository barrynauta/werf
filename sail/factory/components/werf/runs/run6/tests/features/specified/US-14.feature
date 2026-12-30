# Generated from US-14.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-14 @P2
Feature: US-14 [macOS] My settings, my data and an app I can rely on
  As a user,
  I want to change how Werf works, get my settings back from a copy, and know that it is light, private and usable for everyone,
  so that Werf adapts to me and never gets in the way.

  @ui
  @AC_US-14_AC1 @main @WRF-R44 @WRF-R02
  Scenario: US-14 AC1 (main)
    Given the second pane has the key Cmd-\ as its shortcut
    When the user changes it to a free key in the settings
    Then the new key hides the second pane, also after a restart
    And the old key does nothing

  @ui
  @AC_US-14_AC2 @main @WRF-R44 @FLOW.14
  Scenario: US-14 AC2 (main)
    Given a key that another action already has
    When the user sets it for the second pane
    Then Werf refuses it, names the other action, and the old key still works

  @ui
  @AC_US-14_AC3 @main @WRF-R44 @WRF-R73
  Scenario: US-14 AC3 (main)
    Given the setting for ghost files is 10 items
    When the user changes it to 3
    Then a copy of 4 items shows ghost files first

  @ui @wip @manual
  @AC_US-14_AC4 @main @WRF-R48
  Scenario: US-14 AC4 (main)
    Given a copy of the data folder made before the user added 1 place
    When a person puts the copy back and opens Werf
    Then the settings, places, favorites and tabs are those of the copy
    And the restore took at most 10 minutes

  @ui @wip @manual
  @AC_US-14_AC5 @main @WRF-R47
  Scenario: US-14 AC5 (main)
    Given two folders of 1,000 items are open, with no input and nothing running for 60 seconds
    When Werf is measured for 5 minutes
    Then the average is below 1% CPU and below 300 MB of memory

  @ui
  @AC_US-14_AC6 @main @WRF-R49
  Scenario: US-14 AC6 (main)
    Given the Mac has no network
    When the user browses, copies, moves, filters and undoes on a local disk
    Then each action ends with the same result as with a network

  @ui @wip @manual
  @AC_US-14_AC7 @main @WRF-R53
  Scenario: US-14 AC7 (main)
    Given a connection monitor, and 1 hour of use without a share action or a cloud folder, with Quick Look of a web page file and a mail file that point to a test server
    When the hour ends
    Then the monitor counts 0 network connections of Werf and of the macOS processes that draw its previews, and the test server counts 0

  @ui
  @AC_US-14_AC8 @main @WRF-R56
  Scenario: US-14 AC8 (main)
    Given every control of phase 1
    When the accessibility test runs
    Then each control has a VoiceOver label
    And each state that is shown by colour is also shown by a shape or text

  @ui @wip @manual
  @AC_US-14_AC9 @main @WRF-R55
  Scenario: US-14 AC9 (main)
    Given the list of main tasks and a person without a manual
    When the person does each task once
    Then each task is done, and each error met on the way said what to do

  @ui
  @AC_US-14_AC10 @main @WRF-R58
  Scenario: US-14 AC10 (main)
    Given test files with known odd names were copied, renamed and deleted
    When a person searches the log for those names and paths
    Then the log has 0 of them, and it has the kind and the result of each action

  @AC_US-14_AC11 @main @WRF-R54
  Scenario: US-14 AC11 (main)
    Given a built app
    When a person checks its properties
    Then the minimum version is macOS 27.0, and it has a valid local signature

  @ui
  @AC_US-14_AC12 @main @WRF-R51
  Scenario: US-14 AC12 (main)
    Given a file changed at 14:00 and the fake clock at 14:10
    When the time zone changes by 1 hour
    Then the list shows the time of the file in the new zone, right to 1 second

  @ui
  @AC_US-14_AC13 @corner @WRF-R48 @WRF-R50
  Scenario: US-14 AC13 (corner)
    Given Werf is killed while it saves the settings
    When the user opens Werf
    Then the settings are those of before or after the change, complete

  @ui
  @AC_US-14_AC14 @corner @WRF-R48
  Scenario: US-14 AC14 (corner)
    Given Werf is open and has a changed setting that is not saved yet
    And a sync app replaces places.json with a version that has 1 more place
    When Werf reads the file
    Then the row shows the new place, and the changed setting is still there

  @ui
  @AC_US-14_AC15 @corner @WRF-R52
  Scenario: US-14 AC15 (corner)
    Given the data folder and the state folder of Werf
    When a test reads the rights of both folders and of their files
    Then only the user can read them
