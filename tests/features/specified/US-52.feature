# Generated from US-52.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-52 @P2
Feature: US-52 [macOS] Rename by pattern, PDFs and facts of notes
  As a user,
  I want three small plugins from Werf's repository: rename many files at once, merge and split PDFs, and see the type and date of my notes,
  so that the jobs I asked Claude for before have their own button, and the plugin system proves itself every day.

  @ui @D33
  @AC_US-52_AC1 @main @WRF-R116 @WRF-R104
  Scenario: US-52 AC1 (main)
    Given the three plugins are put in the plugins folder by their install steps, and are waiting
    When the user approves each of them
    Then each approval screen shows the text of the contained level; PDF Merge and Split and Note Facts also say that they read contents

  @ui @D33
  @AC_US-52_AC2 @main @WRF-R116 @WRF-R107
  Scenario: US-52 AC2 (main)
    Given Rename by Pattern is on, and `a.jpg`, `b.jpg` and `c.jpg` are selected in that order in the list
    When the user picks it and types `Trip {n}`
    Then the ghost files show `Trip 1.jpg`, `Trip 2.jpg` and `Trip 3.jpg`; Enter renames them, and Cmd-Z gives back the old names

  @ui @D33
  @AC_US-52_AC3 @main @WRF-R116
  Scenario: US-52 AC3 (main)
    Given `a.txt` was last changed on 29 Dec 2026
    When the user renames it with `{date} {name}`
    Then the ghost file shows `2026-12-29 a.txt`

  @ui @D33
  @AC_US-52_AC4 @corner @WRF-R116 @WRF-R31
  Scenario: US-52 AC4 (corner)
    Given two selected files
    When the user types a pattern without `{n}`, such as `Trip`
    Then the ghost files mark the clash, and it waits for a choice

  @ui @D33
  @AC_US-52_AC5 @corner @WRF-R116
  Scenario: US-52 AC5 (corner)
    Given Rename by Pattern is picked
    When the user types a pattern with `/`
    Then a notice says why it cannot, and nothing changes

  @ui @D33
  @AC_US-52_AC6 @main @WRF-R116 @WRF-R108
  Scenario: US-52 AC6 (main)
    Given PDF Merge and Split is on, and two PDFs of 2 and 3 pages are selected
    When the user picks Merge PDFs, and presses Enter
    Then a ghost file `Merged.pdf` stands in the folder of the active pane, and after Enter it has 5 pages in the order of the list

  @ui @D33
  @AC_US-52_AC7 @main @WRF-R116 @WRF-R108
  Scenario: US-52 AC7 (main)
    Given one PDF of 3 pages is selected
    When the user picks Split PDF into Pages, presses Enter and then Cmd-Z
    Then three files with its name and the numbers 1 to 3 appear, and Cmd-Z moves them to the Trash

  @ui @D33
  @AC_US-52_AC8 @corner @WRF-R116
  Scenario: US-52 AC8 (corner)
    Given a protected or damaged PDF is selected
    When the user picks Merge PDFs
    Then a notice says why it cannot, and nothing changes

  @ui @D33
  @AC_US-52_AC9 @main @WRF-R116 @WRF-R109
  Scenario: US-52 AC9 (main)
    Given Note Facts is on, and a folder of Markdown notes with `type` and `date` in their front matter
    When the user switches on the columns Type and Date and clicks the header Date
    Then each note shows its type and date, and the list is sorted by that date

  @ui @D33
  @AC_US-52_AC10 @corner @WRF-R116
  Scenario: US-52 AC10 (corner)
    Given a note without front matter, and a text file
    When the columns Type and Date are on
    Then both have empty cells

  @ui @D33
  @AC_US-52_AC11 @corner @WRF-R116 @WRF-R112
  Scenario: US-52 AC11 (corner)
    Given a folder of 1,000 notes with 30 rows in view
    When the columns of Note Facts are on
    Then Note Facts can read those 30 notes and no others

  @wip @D33
  @AC_US-52_AC12 @corner @WRF-R116 @WRF-R100
  Scenario: US-52 AC12 (corner)
    Given the code of Rename by Pattern is changed in its own folder of the repository
    When its own build and tests run
    Then they run against the small test host and pass, and no build of Werf is made or needed
