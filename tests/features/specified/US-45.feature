# Generated from US-45.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-45 @P2
Feature: US-45 [macOS] A strange file stays a file
  As a user who opens downloads, cloned repositories and shared folders,
  I want links, odd names and odd files to do nothing that I did not ask for,
  so that a folder from someone else cannot copy, hide, slow down or widen anything.

  @ui
  @AC_US-45_AC1 @main @WRF-R84 @WRF-R52
  Scenario: US-45 AC1 (main)
    Given in the folder of a session, `notes.txt` is a link to a file outside it
    When the session edits `notes.txt`
    Then the earlier version is the link itself, the file it leads to is not copied, and putting back gives the link back

  @ui
  @AC_US-45_AC2 @corner @WRF-R84
  Scenario: US-45 AC2 (corner)
    Given in the folder of a session, a link to a large folder outside it
    When a command of the session deletes the link
    Then the earlier version is the link, and nothing of the large folder is copied

  @ui
  @AC_US-45_AC3 @corner @WRF-R84 @WRF-R52
  Scenario: US-45 AC3 (corner)
    Given the list of changes holds a version with an id or a name that leads out of `versions/`
    When Werf starts, cleans old versions and the user puts that item back
    Then that version is ignored and named as broken, and nothing outside `versions/` is read or removed

  @ui
  @AC_US-45_AC4 @main @WRF-R86 @WRF-R52
  Scenario: US-45 AC4 (main)
    Given a tag named `a"` with an accent mark after the quote, on one file, and other files without it
    When the user searches for that tag, and for the same text as words
    Then only that file is found, and the search finds no other files

  @ui
  @AC_US-45_AC5 @main @WRF-R41
  Scenario: US-45 AC5 (main)
    Given a zip of 1 MB with 60,000 empty entries
    When the user opens it in Werf
    Then within 2 seconds Werf says that it holds too many items to show, the window responds all the time, and "Unzip" with the app of macOS stays possible

  @ui
  @AC_US-45_AC6 @corner @WRF-R41
  Scenario: US-45 AC6 (corner)
    Given a zip with 40,000 entries
    When the user opens it and unpacks one folder of it
    Then both work, and the window does not stop for more than 1 second

  @ui
  @AC_US-45_AC7 @main @WRF-R52
  Scenario: US-45 AC7 (main)
    Given files named with a no-break space, U+2800, U+3164 or U+115F before `.app`, such as `invoice.pdf` + four U+2800 + `.app`
    When the user looks at them in the list, in a dialog and in the ghost files
    Then each of those characters is shown as `[U+…]`

  @ui
  @AC_US-45_AC8 @corner @WRF-R52
  Scenario: US-45 AC8 (corner)
    Given a name with ordinary spaces
    When the user looks at it
    Then it is shown as before

  @ui
  @AC_US-45_AC9 @main @WRF-R11
  Scenario: US-45 AC9 (main)
    Given a named pipe called `notes.txt` in a folder
    When the user selects it with the preview open, and presses space
    Then the preview says that there is no preview for this item, and the window responds at once

  @ui
  @AC_US-45_AC10 @corner @WRF-R11 @WRF-R52
  Scenario: US-45 AC10 (corner)
    Given 1,000 files with a tag attribute of 10 MB each
    When the user opens their folder
    Then the list shows within 3 seconds, without those tags, and Werf uses no more than 200 MB more memory
