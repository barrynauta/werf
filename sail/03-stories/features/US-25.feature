# Generated from US-25.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-25 @P1
Feature: US-25 [macOS] Read Markdown and code
  As a user,
  I want Markdown shown as a page and code with colours,
  so that I can read notes and scripts without another app.

  @AC_US-25_AC1 @main @WRF-R12
  Scenario: US-25 AC1 (main)
    Given a Markdown file with headings, bold text, a list, a table, a task list and a code block
    When the user selects it
    Then each of them is drawn as such, without the Markdown signs

  @AC_US-25_AC2 @main @WRF-R12
  Scenario: US-25 AC2 (main)
    Given a Swift, a Python and a shell file
    When the user selects each of them
    Then its keywords, texts and comments have different colours

  @AC_US-25_AC3 @corner @WRF-R12
  Scenario: US-25 AC3 (corner)
    Given a Markdown file is shown as a page in the preview
    When the user clicks the button "Plain text" above it
    Then the file is shown as it is written; the same button brings the page back, and the next file starts as a page

  @AC_US-25_AC4 @main @WRF-R53
  Scenario: US-25 AC4 (main)
    Given a Markdown file with a picture on a test server and a piece of HTML that loads a script from it
    When the user selects it
    Then the place of the picture shows its description, the HTML is shown as text
    And the test server counts 0 connections

  @AC_US-25_AC5 @main @WRF-R12
  Scenario: US-25 AC5 (main)
    Given a Markdown file with a picture from the same folder
    When the user selects it
    Then the picture is shown

  @AC_US-25_AC6 @corner @WRF-R12
  Scenario: US-25 AC6 (corner)
    Given a Markdown file with a link to a web page
    When the user clicks the link
    Then the browser opens that page; nothing opened before the click

  @AC_US-25_AC7 @main @WRF-R12
  Scenario: US-25 AC7 (main)
    Given a code file of 3 MB
    When the user selects it
    Then it is shown as plain text, and says that it is too large for colours

  @AC_US-25_AC8 @main @WRF-R12
  Scenario: US-25 AC8 (main)
    Given text in the preview is selected
    When the user presses Cmd-C
    Then that text is on the clipboard, and no file is copied

  @AC_US-25_AC9 @main @WRF-R12 @WRF-R11
  Scenario: US-25 AC9 (main)
    Given a selected Markdown file, and then a code file of 3 MB
    When the user presses the space bar
    Then the floating Quick Look shows the first as a page, and the second as plain text that is not cut off

  @AC_US-25_AC10 @main @WRF-R11 @WRF-R19
  Scenario: US-25 AC10 (main)
    Given a Markdown file of 10 KB that is only online
    When the user presses the space bar and waits 3 seconds
    Then its name, size and date are shown, and it is still online only

  @AC_US-25_AC11 @corner @WRF-R12 @WRF-R52
  Scenario: US-25 AC11 (corner)
    Given a Markdown file with a link to a program on this Mac
    When the user clicks the link
    Then the program does not start; Werf shows it in the active pane

  @AC_US-25_AC12 @corner @WRF-R12 @WRF-R19
  Scenario: US-25 AC12 (corner)
    Given a Markdown file with a picture that is only online
    When the user selects it
    Then the description of the picture is shown, and nothing is downloaded

  @AC_US-25_AC13 @corner @WRF-R12 @WRF-R52
  Scenario: US-25 AC13 (corner)
    Given a Markdown file with a picture outside its own folder and the folders in it
    When the user selects it
    Then the description of the picture is shown, and not the picture

  @AC_US-25_AC14 @corner @WRF-R12
  Scenario: US-25 AC14 (corner)
    Given a text file that is not in UTF-8, and one without an extension
    When the user selects each of them
    Then the text is readable, or the preview says that it cannot show it

  @AC_US-25_AC15 @corner @WRF-R12
  Scenario: US-25 AC15 (corner)
    Given a note that starts with properties between two lines `---`, and a page that starts with a line `---` and then text
    When the user selects each of them
    Then the properties of the note stand line by line in a dim block above the text, not as a heading; the other page is drawn as it was
