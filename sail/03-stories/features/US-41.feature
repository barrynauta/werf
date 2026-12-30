# Generated from US-41.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-41 @P2
Feature: US-41 [macOS] See what changed while I was away
  As a user,
  I want to see which items changed since I last looked, and what is changing now,
  so that I notice what happened without searching.

  @AC_US-41_AC1 @main @WRF-R75
  Scenario: US-41 AC1 (main)
    Given the user left a folder with 10 items, and another program then added one and changed one
    When the user opens the folder again
    Then the two items are lightly marked, and the others are not

  @AC_US-41_AC2 @main @WRF-R75 @WRF-R51
  Scenario: US-41 AC2 (main)
    Given marked items are in view
    When 10 seconds pass
    Then the marks have faded away

  @AC_US-41_AC3 @main @WRF-R75
  Scenario: US-41 AC3 (main)
    Given 6 of the 10 items changed since the last visit
    When the user opens the folder
    Then no item is marked, and a line says that 6 items changed

  @AC_US-41_AC4 @main @WRF-R75
  Scenario: US-41 AC4 (main)
    Given the folder is open, and another program is writing a file in it
    When the user looks at the file
    Then it has a moving mark, which stops 2 seconds after the last change

  @AC_US-41_AC5 @main @WRF-R75 @WRF-R85
  Scenario: US-41 AC5 (main)
    Given a Claude session runs in the folder, and a file in a subfolder of it is being written
    When the user looks at that subfolder
    Then the moving mark has the text "Claude is writing"

  @AC_US-41_AC6 @main @WRF-R75
  Scenario: US-41 AC6 (main)
    Given no Claude session runs in the folder
    When another program writes a file in it
    Then the moving mark has no text about Claude

  @AC_US-41_AC7 @main @WRF-R75
  Scenario: US-41 AC7 (main)
    Given a folder that was never opened in Werf
    When the user opens it
    Then nothing is marked

  @AC_US-41_AC8 @main @WRF-R75 @WRF-R48
  Scenario: US-41 AC8 (main)
    Given the user quit Werf, and a file changed
    When the user starts Werf and opens the folder
    Then the file is marked

  @AC_US-41_AC9 @main @WRF-R56
  Scenario: US-41 AC9 (main)
    Given the setting "Reduce motion" of macOS is on
    When a file is being written
    Then the mark stands still, and VoiceOver can say that the file is changing

  @AC_US-41_AC10 @corner @WRF-R75 @WRF-R85
  Scenario: US-41 AC10 (corner)
    Given the folder of the Claude session is the home folder
    When another program writes a file in it
    Then the text "Claude is writing" is not shown

  @AC_US-41_AC11 @corner @WRF-R75
  Scenario: US-41 AC11 (corner)
    Given the user copies a file with Werf into a folder that is not in view
    When the user opens that folder
    Then the file is not marked

  @AC_US-41_AC12 @corner @WRF-R51
  Scenario: US-41 AC12 (corner)
    Given the Mac slept, and the time zone changed, between two visits
    When the user opens the folder
    Then only the items that really changed are marked

  @AC_US-41_AC13 @corner @WRF-R75
  Scenario: US-41 AC13 (corner)
    Given another program changes 1,000 files in the open folder within 10 seconds
    When the user scrolls through the list
    Then the list keeps scrolling without a stop above 100 milliseconds

  @AC_US-41_AC14 @corner @WRF-R48 @WRF-R53
  Scenario: US-41 AC14 (corner)
    Given Werf remembers 5,000 folders
    When the user opens one more
    Then the one that was not open for the longest time is forgotten, and no list of the contents of any folder is kept

  @AC_US-41_AC15 @corner @WRF-R75
  Scenario: US-41 AC15 (corner)
    Given the same folder is open in both panes
    When a file in it changes
    Then both panes show the same mark

  @AC_US-41_AC16 @main @WRF-R122
  Scenario: US-41 AC16 (main)
    Given an item has a dot
    When the user rests the pointer on its row
    Then the tooltip starts with "Changed since your last visit" or "Changing now", and it does so only while the dot is there
