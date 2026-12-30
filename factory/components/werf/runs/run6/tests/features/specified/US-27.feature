# Generated from US-27.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-27 @P1
Feature: US-27 [macOS] Cloud files without surprises
  As a user,
  I want to look at cloud files and to choose which ones stay on my Mac,
  so that my disk does not fill up and nothing large is downloaded behind my back.

  @ui
  @AC_US-27_AC1 @main @WRF-R19
  Scenario: US-27 AC1 (main)
    Given a file of 2 MB that is only online, and the preview is open
    When the user stays on it for 1 second
    Then it is downloaded and shown

  @ui
  @AC_US-27_AC2 @main @WRF-R19
  Scenario: US-27 AC2 (main)
    Given the same file
    When the user goes past it with the arrow keys within half a second
    Then it is still online only

  @ui
  @AC_US-27_AC3 @main @WRF-R19 @FLOW.04
  Scenario: US-27 AC3 (main)
    Given a file of 50 MB that is only online
    When the user selects it
    Then the preview shows name, size and date and a button to download it; nothing is downloaded before a click

  @ui
  @AC_US-27_AC4 @main @WRF-R19 @FLOW.04
  Scenario: US-27 AC4 (main)
    Given the preview shows that button
    When the user clicks it
    Then the file is downloaded and shown

  @ui
  @AC_US-27_AC5 @main @WRF-R19 @FLOW.04
  Scenario: US-27 AC5 (main)
    Given 100 MB was downloaded for previews in one folder
    When the user stays on the next small file
    Then Werf asks once if it may go on; after a no it downloads nothing more for previews in that folder

  @ui
  @AC_US-27_AC6 @main @WRF-R19 @V6
  Scenario: US-27 AC6 (main)
    Given the user said yes to that question
    When the user goes on in the same folder until Werf is closed
    Then small files are downloaded, and the question does not come again

  @ui
  @AC_US-27_AC7 @main @WRF-R19 @V6
  Scenario: US-27 AC7 (main)
    Given a folder of photos that are only online
    When the filmstrip is in view
    Then it shows an icon for each, and all photos are still online only

  @ui
  @AC_US-27_AC8 @main @WRF-R44 @WRF-R19
  Scenario: US-27 AC8 (main)
    Given the limit of 10 MB in the settings is changed to 1 MB
    When the user selects a file of 2 MB that is only online
    Then the button is there, and nothing is downloaded

  @ui
  @AC_US-27_AC9 @main @WRF-R20
  Scenario: US-27 AC9 (main)
    Given a file on a drive that offers it is only online
    When the user picks "Keep Offline"
    Then the file is downloaded, and its mark says that it stays on this Mac

  @ui
  @AC_US-27_AC10 @main @WRF-R20
  Scenario: US-27 AC10 (main)
    Given a file on a drive that offers it is on this Mac and is completely in the cloud
    When the user picks "Remove Download"
    Then the file is only online, and its name stays in the list

  @ui @negative
  @AC_US-27_AC11 @main @WRF-R20
  Scenario: US-27 AC11 (main)
    Given a file on a drive that does not offer the action
    When the user opens the right-click menu
    Then the action is grey and says why

  @ui @negative
  @AC_US-27_AC12 @main @FLOW.06
  Scenario: US-27 AC12 (main)
    Given a download for the preview fails
    When the user looks at the preview
    Then it says so with the reason, and the file is still online only

  @ui @negative
  @AC_US-27_AC13 @main @FLOW.06 @WRF-R20
  Scenario: US-27 AC13 (main)
    Given there is no network
    When the user picks "Keep Offline"
    Then a message says why it did not work, and the file is still online only

  @ui @negative
  @AC_US-27_AC14 @corner @WRF-R20 @WRF-R50
  Scenario: US-27 AC14 (corner)
    Given a file that has changes which are not in the cloud yet
    When the user opens the right-click menu
    Then "Remove Download" is grey and says that the file is not completely in the cloud yet, and the file is unchanged

  @ui
  @AC_US-27_AC15 @corner @WRF-R20
  Scenario: US-27 AC15 (corner)
    Given three files are selected, and the action works for two of them
    When the user picks "Keep Offline"
    Then two are done, and the third is named with the reason

  @ui @NAT-08 @negative
  @AC_US-27_AC16 @corner @WRF-R49 @FLOW.06
  Scenario: US-27 AC16 (corner)
    Given there is no network
    When the user selects a small file that is only online
    Then the preview says that it cannot be downloaded now, and browsing goes on without waiting
