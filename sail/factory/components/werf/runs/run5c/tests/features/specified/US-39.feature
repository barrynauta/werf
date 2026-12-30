# Generated from US-39.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-39 @P2
Feature: US-39 [macOS] See what git says about my files
  As a user,
  I want to see in the list which files changed in a repository,
  so that I do not open a terminal for git status.

  @ui
  @AC_US-39_AC1 @main @WRF-R43 @WRF-R60
  Scenario: US-39 AC1 (main)
    Given a folder in a repository, with the column Git off
    When the user switches the column on
    Then a changed file says Changed, a new one says New, and a file without changes says nothing

  @ui @NAT-07
  @AC_US-39_AC2 @main @WRF-R43
  Scenario: US-39 AC2 (main)
    Given the column Git is on
    When another program changes a file in the folder
    Then its word is right within 3 seconds

  @ui
  @AC_US-39_AC3 @main @WRF-R43
  Scenario: US-39 AC3 (main)
    Given the column Git is on, and a file in a subfolder has changed
    When the user looks at the subfolder in the list
    Then it says Changed

  @ui
  @AC_US-39_AC4 @main @WRF-R43
  Scenario: US-39 AC4 (main)
    Given the column Git is on in a repository
    When the user looks at the line at the bottom
    Then it names the branch, and how many files were deleted, if any

  @ui
  @AC_US-39_AC5 @main @WRF-R43
  Scenario: US-39 AC5 (main)
    Given the column Git is on
    When the user opens a folder that is in no repository
    Then the column is empty, and the line at the bottom says that there is no repository here

  @ui @negative
  @AC_US-39_AC6 @main @WRF-R43 @WRF-R49
  Scenario: US-39 AC6 (main)
    Given git is not installed
    When the user switches the column on
    Then Werf says so once, no install window of macOS appears, and everything else works

  @ui
  @AC_US-39_AC7 @main @WRF-R56
  Scenario: US-39 AC7 (main)
    Given the column Git is on
    When the user looks at it without seeing colours, or listens with VoiceOver
    Then the word says it, never only a colour

  @ui @negative
  @AC_US-39_AC8 @corner @WRF-R43 @WRF-R19
  Scenario: US-39 AC8 (corner)
    Given a repository in a cloud drive
    When the user switches the column on
    Then the column stays empty, Werf says that it does not ask git in a cloud drive, and nothing is downloaded

  @ui @negative
  @AC_US-39_AC9 @corner @WRF-R43 @WRF-R49
  Scenario: US-39 AC9 (corner)
    Given git gives no answer within 10 seconds
    When the user waits
    Then Werf stops it and says so, and the list worked all the time

  @ui @negative @NAT-18
  @AC_US-39_AC10 @corner @WRF-R43 @WRF-R52
  Scenario: US-39 AC10 (corner)
    Given a repository whose own settings name a program for the file monitor, for a hook and for a filter
    When the user opens it with the column on
    Then none of the three programs is started

  @ui
  @AC_US-39_AC11 @corner @WRF-R43
  Scenario: US-39 AC11 (corner)
    Given the column Git is on
    When Werf has asked git for the status
    Then nothing in the folder .git has changed, and a git command in a terminal at the same moment does not fail on a lock

  @ui
  @AC_US-39_AC12 @corner @WRF-R43
  Scenario: US-39 AC12 (corner)
    Given a file name with a space, an accent and a line break in it
    When the file changes
    Then the word stands at that file

  @ui
  @AC_US-39_AC13 @corner @WRF-R43
  Scenario: US-39 AC13 (corner)
    Given the column and the lens are off
    When the user opens repositories
    Then git is never started

  @ui
  @AC_US-39_AC14 @main @WRF-R43
  Scenario: US-39 AC14 (main)
    Given a repository with one file each that is in conflict, changed, renamed, added and new
    When the user looks at the column
    Then they say Conflict, Changed, Renamed, Added and New

  @ui
  @AC_US-39_AC15 @corner @WRF-R43
  Scenario: US-39 AC15 (corner)
    Given a subfolder with a new file and a changed file, and another one from which a file was deleted
    When the user looks at the two subfolders
    Then both say Changed

  @ui
  @AC_US-39_AC16 @corner @WRF-R60
  Scenario: US-39 AC16 (corner)
    Given the column Git is on in one folder and off in another
    When the user quits Werf, opens it again and goes to both
    Then each is as it was
