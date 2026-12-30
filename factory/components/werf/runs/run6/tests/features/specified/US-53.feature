# Generated from US-53.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-53 @P3
Feature: US-53 [macOS] Search with qmd from the sidebar
  As a user who keeps notes in a qmd index,
  I want to search that index from a section of the sidebar and open a hit in a pane,
  so that I find a note without leaving Werf, while Werf itself stays without a link to my notes.

  @ui @D33
  @AC_US-53_AC1 @main @WRF-R116 @WRF-R104
  Scenario: US-53 AC1 (main)
    Given the user has put qmd Search in the plugins folder with its install step
    When the user approves it
    Then the approval screen shows the text of the open level, with the folders that it writes in

  @ui @manual @D33
  @AC_US-53_AC2 @main @WRF-R111 @WRF-R106
  Scenario: US-53 AC2 (main)
    Given qmd Search is on, and its section is unfolded
    When the user types words in its field and presses Enter
    Then the hits of the stand-in show as items; a click on one opens its folder in the active pane with the file selected

  @ui @manual @D33
  @AC_US-53_AC3 @main @WRF-R111
  Scenario: US-53 AC3 (main)
    Given the stand-in gives a hit whose file no longer exists
    When the hits show
    Then that hit is not shown

  @ui @D33
  @AC_US-53_AC4 @main @WRF-R113
  Scenario: US-53 AC4 (main)
    Given qmd is not installed
    When the user searches
    Then the section says that qmd is not installed, it does not count as a fault, and the rest of Werf works

  @ui @D33
  @AC_US-53_AC5 @main @WRF-R113
  Scenario: US-53 AC5 (main)
    Given the stand-in takes 12 seconds
    When the user searches
    Then after 10 seconds Werf ends it and says that it gave no answer in time, it counts as a fault, and the section stays empty

  @ui @D33
  @AC_US-53_AC6 @corner @WRF-R111
  Scenario: US-53 AC6 (corner)
    Given qmd Search is on
    When Werf starts, and the user works for a minute without unfolding its section
    Then the plugin is never started

  @ui @wip @manual @D33
  @AC_US-53_AC7 @main @WRF-R116
  Scenario: US-53 AC7 (main)
    Given the real qmd on the owner's Mac, with an index that holds a known word
    When a person searches for that word
    Then the note with that word is among the hits, and opens in a pane
