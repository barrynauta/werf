# Generated from US-33.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-33 @P2
Feature: US-33 [macOS] The new parts are as light, private and safe as the rest
  As a user,
  I want the preview, the views and the themes to follow my settings and to stay out of the way,
  so that Werf stays the quiet file manager it is.

  @ui @wip @manual
  @AC_US-33_AC1 @main @WRF-R47
  Scenario: US-33 AC1 (main)
    Given two folders of 1,000 items and the preview of a photo are open, with no input and nothing running for 60 seconds
    When Werf is measured for 5 minutes
    Then the average is below 1% CPU and below 300 MB of memory

  @ui @wip @manual
  @AC_US-33_AC2 @main @WRF-R53
  Scenario: US-33 AC2 (main)
    Given the preview area is open and a connection monitor watches Werf and the programs that draw its previews
    When an hour of browsing in local folders passes
    Then the monitor counts 0 connections

  @ui
  @AC_US-33_AC3 @main @WRF-R56
  Scenario: US-33 AC3 (main)
    Given VoiceOver is on
    When the user goes through the preview, the Info tab, the views, the tags and the themes
    Then every control has a name that says what it does

  @ui
  @AC_US-33_AC4 @main @WRF-R36
  Scenario: US-33 AC4 (main)
    Given a photo is selected in a pane
    When the user uses only the keyboard
    Then the preview area, the filmstrip, the Info tab, the views and Arrange can all be reached and used

  @ui
  @AC_US-33_AC5 @main @WRF-R44
  Scenario: US-33 AC5 (main)
    Given the settings are open
    When the user looks for the limits of WRF-R19, the theme and the row height
    Then each can be changed there, and a wrong value is refused with the reason

  @ui @NAT-11
  @AC_US-33_AC6 @main @WRF-R58
  Scenario: US-33 AC6 (main)
    Given a preview failed on a file with an odd name
    When the user picks "Share log"
    Then the event is in the log, without the name or the path

  @ui @wip @manual
  @AC_US-33_AC7 @main @WRF-R55
  Scenario: US-33 AC7 (main)
    Given a person who has not read a manual
    When the person does each task of the stories US-24 to US-32 and US-34 once
    Then all of them succeed; a task that needs an explanation is a fault

  @ui
  @AC_US-33_AC8 @corner @WRF-R29
  Scenario: US-33 AC8 (corner)
    Given the preview was open while 2,000 photos went by
    When the user closes the preview area
    Then within a minute the memory of Werf is at most 50 MB above what it was before

  @ui @NAT-16
  @AC_US-33_AC9 @corner @WRF-R48
  Scenario: US-33 AC9 (corner)
    Given settings and folder memory made by run 3b
    When the user opens the new version
    Then all places, favorites, tabs and views are as they were
