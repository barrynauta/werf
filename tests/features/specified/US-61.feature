# Generated from US-61.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-61 @P2
Feature: US-61 [macOS] A first start that needs no explanation
  As a friend who gets Werf for the first time,
  I want Werf to say what I can do with a folder that is still closed, and which version I have,
  so that I can start without help, and tell the maker what goes wrong.

  @ui
  @AC_US-61_AC1 @main @WRF-R124 @WRF-R54
  Scenario: US-61 AC1 (main)
    Given Werf does not have Full Disk Access on this Mac yet
    When Werf starts for the first time
    Then the right pane says that Downloads is not opened yet and that a click opens it, and not that Werf cannot open it

  @ui
  @AC_US-61_AC2 @main @WRF-R124
  Scenario: US-61 AC2 (main)
    Given that pane with Downloads closed
    When the user clicks in it
    Then Downloads opens there

  @ui
  @AC_US-61_AC3 @main @WRF-R124
  Scenario: US-61 AC3 (main)
    Given the user opened Downloads in that way
    When the user quits Werf and starts it again
    Then Downloads is open without a click, and Documents is still left alone

  @ui
  @AC_US-61_AC4 @corner @WRF-R124 @WRF-R54
  Scenario: US-61 AC4 (corner)
    Given the user opened Downloads in that way, and took the permission away while Werf was closed
    When the user opens Werf again
    Then Werf says that it cannot open Downloads, with a button that opens the system setting

  @ui
  @AC_US-61_AC5 @main @WRF-R124
  Scenario: US-61 AC5 (main)
    Given Werf is started and in front
    When the user picks "About Werf"
    Then a window shows the name and the version

  @ui
  @AC_US-61_AC6 @main @WRF-R124
  Scenario: US-61 AC6 (main)
    Given Werf is started and in front
    When the user picks "Werf Guide" in the menu Help
    Then the guide opens in the browser
