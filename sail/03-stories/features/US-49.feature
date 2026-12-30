# Generated from US-49.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-49 @P2
Feature: US-49 [macOS] Columns, previews and sidebar sections from a plugin
  As a user,
  I want a fact per file in a column, a preview for a file type that Werf does not know, and a list of places from another program,
  so that I see more without Werf getting slower.

  @AC_US-49_AC1 @main @WRF-R109 @WRF-R60
  Scenario: US-49 AC1 (main)
    Given an approved column plugin for `md`
    When the user switches its column on in the list of details
    Then the column shows its title and a value for each row in view

  @AC_US-49_AC2 @main @WRF-R109
  Scenario: US-49 AC2 (main)
    Given a folder of 1,000 Markdown files with 30 rows in view and the column on
    When the folder opens
    Then the plugin is asked for those 30 items and no others, in one call of at most 200

  @AC_US-49_AC3 @main @WRF-R109
  Scenario: US-49 AC3 (main)
    Given the values of the rows in view have come
    When the user scrolls down and back up
    Then the rows already asked are not asked again; only a file whose size or date changed is asked again

  @AC_US-49_AC4 @main @WRF-R109
  Scenario: US-49 AC4 (main)
    Given a column of dates, and some rows without a value
    When the user clicks its header
    Then the rows are sorted by date, and the empty ones stand last

  @AC_US-49_AC5 @main @WRF-R109 @WRF-R113
  Scenario: US-49 AC5 (main)
    Given a column plugin that answers after 3 seconds
    When the folder opens and the user scrolls
    Then the cells show "…" and then stay empty, it counts as a fault, no new call is made in that folder, and opening the folder again asks again

  @AC_US-49_AC6 @main @WRF-R109 @WRF-R69
  Scenario: US-49 AC6 (main)
    Given the column is on, and a file is selected
    When the user opens the Info tab
    Then the value stands there under the title of the column

  @AC_US-49_AC7 @corner @WRF-R109
  Scenario: US-49 AC7 (corner)
    Given a column plugin is approved and on, and its column is not switched on in this pane
    When the user browses for a minute
    Then no process of it starts

  @AC_US-49_AC8 @corner @WRF-R109
  Scenario: US-49 AC8 (corner)
    Given a column of yes and no
    When the user arranges the list by that column
    Then the items stand in two groups

  @AC_US-49_AC9 @main @WRF-R110
  Scenario: US-49 AC9 (main)
    Given an approved preview plugin for `xyz`, which answers with Markdown, a table or a PNG picture
    When the user selects an `xyz` file with the preview on
    Then the preview shows it drawn by Werf, with a line that names the plugin

  @AC_US-49_AC10 @main @WRF-R110 @WRF-R53
  Scenario: US-49 AC10 (main)
    Given a preview plugin answers with Markdown that holds HTML and a picture from a server on this Mac
    When the preview shows it
    Then the HTML stands as text, and the server counts 0 requests

  @AC_US-49_AC11 @corner @WRF-R110
  Scenario: US-49 AC11 (corner)
    Given a preview plugin that names `md` and `pdf`
    When the user previews a Markdown file and a PDF
    Then the Markdown file is drawn by Werf itself, and the PDF by the plugin, not by Quick Look

  @AC_US-49_AC12 @main @WRF-R111 @WRF-R66
  Scenario: US-49 AC12 (main)
    Given an approved source plugin is on
    When the sidebar shows
    Then its section stands with its own title, folded, and the plugin is not asked

  @AC_US-49_AC13 @main @WRF-R111
  Scenario: US-49 AC13 (main)
    Given the section is folded
    When the user unfolds it
    Then the plugin is asked once, and its items show; a click on a folder opens it in the active pane

  @AC_US-49_AC14 @main @WRF-R111
  Scenario: US-49 AC14 (main)
    Given a source answers with a path that does not exist and a path inside Werf's state folder
    When the section shows its items
    Then neither of the two is shown

  @AC_US-49_AC15 @corner @WRF-R111
  Scenario: US-49 AC15 (corner)
    Given the section was unfolded when Werf quit
    When Werf starts again
    Then the section is folded, and the plugin is not asked

  @AC_US-49_AC16 @corner @WRF-R111 @WRF-R66
  Scenario: US-49 AC16 (corner)
    Given a source section
    When the user hides it with a right-click on the sidebar
    Then it is hidden like any other section, and the plugin is not asked

  @AC_US-49_AC17 @corner @WRF-R110
  Scenario: US-49 AC17 (corner)
    Given a preview plugin answers with Markdown that holds links to the web and to files
    When the preview shows
    Then the words of the links show as plain text, and a click on them opens nothing
