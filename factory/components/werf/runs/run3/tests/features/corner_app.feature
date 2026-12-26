@ui @WRF-R35 @WRF-R54
Feature: The app says why on every way of opening a folder (step 60)

  @AC_US-3_AC16 @corner
  Scenario: A protected folder opened by its path in the one bar
    Given the user did not give Werf Full Disk Access
    When the user types the path of the protected folder in the one bar and presses Enter
    Then Werf says why it cannot show the folder, with a button that opens the system setting
    And the pane keeps the folder it showed
