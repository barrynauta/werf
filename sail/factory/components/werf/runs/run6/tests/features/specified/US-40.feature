# Generated from US-40.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-40 @P2
Feature: US-40 [macOS] Lenses
  As a user,
  I want to hold a key and see one thing about all files at once,
  so that the list is quiet the rest of the time.

  @ui
  @AC_US-40_AC1 @main @WRF-R72 @WRF-R09
  Scenario: US-40 AC1 (main)
    Given a folder with files and folders of other sizes
    When the user holds Option-1 or the button Size
    Then each row has a bar, the longest for the largest item, and the others in proportion

  @ui
  @AC_US-40_AC2 @main @WRF-R72
  Scenario: US-40 AC2 (main)
    Given a file of today and one of three years ago
    When the user holds Option-2 or the button Age
    Then the old one is faded, the new one is not, and each row says its age in words

  @ui
  @AC_US-40_AC3 @main @WRF-R72 @WRF-R43
  Scenario: US-40 AC3 (main)
    Given a folder in a repository
    When the user holds Option-3 or the button Git
    Then each row with a change shows its word and colour, as in US-39

  @ui
  @AC_US-40_AC4 @main @WRF-R72
  Scenario: US-40 AC4 (main)
    Given a lens is on
    When the user lets go of the key or the button
    Then the list is as before, with the same selection and at the same place

  @ui
  @AC_US-40_AC5 @main @WRF-R72 @WRF-R36
  Scenario: US-40 AC5 (main)
    Given the user cannot hold a key
    When the user picks a lens in the menu View or in the one bar
    Then the lens stays on until it is picked again or Esc is pressed

  @ui
  @AC_US-40_AC6 @main @WRF-R72 @WRF-R19
  Scenario: US-40 AC6 (main)
    Given a folder in a cloud drive with files that are only online
    When the user holds each lens
    Then nothing is downloaded

  @ui
  @AC_US-40_AC7 @main @WRF-R56
  Scenario: US-40 AC7 (main)
    Given a lens is on
    When the user listens with VoiceOver
    Then each row says its size, its age or its git word

  @ui
  @AC_US-40_AC8 @corner @WRF-R72
  Scenario: US-40 AC8 (corner)
    Given a lens is on by a key
    When the user goes to another app while holding it
    Then the lens is off

  @ui
  @AC_US-40_AC9 @corner @WRF-R72 @WRF-R09
  Scenario: US-40 AC9 (corner)
    Given the sizes of some folders are still being counted
    When the user holds the lens Size
    Then those rows show the mark for counting, and their bars come when the size is known

  @ui
  @AC_US-40_AC10 @corner @WRF-R72 @WRF-R51
  Scenario: US-40 AC10 (corner)
    Given a file with a date in the future
    When the user holds the lens Age
    Then it is not faded, and the row says that its date is in the future

  @ui @negative
  @AC_US-40_AC11 @corner @WRF-R72
  Scenario: US-40 AC11 (corner)
    Given a text is being typed, in the one bar, a name or a terminal
    When the user presses Option-1
    Then the character of the keyboard is typed, and no lens comes on

  @ui
  @AC_US-40_AC12 @corner @WRF-R72
  Scenario: US-40 AC12 (corner)
    Given a folder in no repository
    When the user holds the lens Git
    Then the line at the bottom says that there is no repository here

  @ui
  @AC_US-40_AC13 @corner @WRF-R72 @WRF-R56
  Scenario: US-40 AC13 (corner)
    Given the lens Age is on in each of the four themes
    When the text of the most faded row is measured
    Then its contrast is at least 4.5 to 1

  @ui
  @AC_US-40_AC14 @corner @WRF-R72 @WRF-R59
  Scenario: US-40 AC14 (corner)
    Given the active pane shows icons or columns
    When the user holds a lens
    Then nothing changes in the pane, and the line at the bottom says that lenses work in the list
