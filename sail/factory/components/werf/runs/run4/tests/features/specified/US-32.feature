# Generated from US-32.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-32 @P2
Feature: US-32 [macOS] Themes
  As a user,
  I want to choose how Werf looks,
  so that it fits my Mac and the time of day.

  @ui
  @AC_US-32_AC1 @main @WRF-R79
  Scenario: US-32 AC1 (main)
    Given Werf runs for the first time
    When the user looks at the window
    Then the theme is Harbour

  @ui
  @AC_US-32_AC2 @main @WRF-R79
  Scenario: US-32 AC2 (main)
    Given the settings are open
    When the user picks Night shift, and then Drydock
    Then the window changes at once, dark and then light, and nothing changes place

  @ui
  @AC_US-32_AC3 @main @WRF-R79
  Scenario: US-32 AC3 (main)
    Given the theme is System
    When the Mac goes from dark to light, and gets another accent colour
    Then Werf follows both within 2 seconds

  @ui
  @AC_US-32_AC4 @main @WRF-R79
  Scenario: US-32 AC4 (main)
    Given the theme is Harbour
    When the Mac goes from dark to light
    Then Werf stays as it is

  @ui
  @AC_US-32_AC5 @main @WRF-R79 @WRF-R56
  Scenario: US-32 AC5 (main)
    Given each of the four themes, with one pane dimmed
    When the contrast of all text is measured
    Then it is at least 4.5 to 1

  @ui
  @AC_US-32_AC6 @main @WRF-R79
  Scenario: US-32 AC6 (main)
    Given a light and very busy photo
    When the user sets it as the picture of the sidebar
    Then it stands behind the sidebar, and the names have a contrast of at least 4.5 to 1

  @ui
  @AC_US-32_AC7 @main @WRF-R79 @WRF-R48
  Scenario: US-32 AC7 (main)
    Given an own picture and a theme are chosen
    When the user quits Werf, moves the original photo away and opens Werf again
    Then the picture and the theme are there

  @ui
  @AC_US-32_AC8 @main @WRF-R79
  Scenario: US-32 AC8 (main)
    Given an own picture is set
    When the user takes it away
    Then the picture of the theme is back

  @ui
  @AC_US-32_AC9 @main @WRF-R79
  Scenario: US-32 AC9 (main)
    Given a terminal with text, and a Claude tab
    When the user picks Drydock
    Then the text in both can be read, with the colours of the theme

  @ui @NAT-18 @negative
  @AC_US-32_AC10 @corner @WRF-R79 @FLOW.14
  Scenario: US-32 AC10 (corner)
    Given a file that is not a picture, or a photo of 200 MB
    When the user picks it as the picture of the sidebar
    Then the first is refused with the reason, the second is made smaller
