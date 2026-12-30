# Generated from US-10.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-10 @P1
Feature: US-10 [macOS] Drag files to and from other apps
  As a user,
  I want to drag files from Werf into a mail or a web page, and from other apps into Werf,
  so that Werf works together with every other app.

  @ui @wip
  @AC_US-10_AC1 @main @WRF-R91
  Scenario: US-10 AC1 (main)
    Given 3 files are selected in a pane, and a web page with an upload field is open in a browser
    When the user drags them onto that field
    Then the web page has the 3 files
    And the 3 files are still in their folder, and the list of recent moves does not name them, also when the web page reports a move

  @ui @wip
  @AC_US-10_AC2 @main @WRF-R91
  Scenario: US-10 AC2 (main)
    Given a file in a pane and a folder on the same disk open in Finder
    When the user drags the file to that Finder window
    Then the file is in the Finder folder, and the pane does not show it any more within 2 seconds

  @AC_US-10_AC3 @main @WRF-R06 @WRF-R91
  Scenario: US-10 AC3 (main)
    Given a file in Finder on the same disk as the folder of the active pane
    When the user drags it into that pane
    Then the file is in the folder of the pane and no longer in the first one

  @AC_US-10_AC4 @main @WRF-R91
  Scenario: US-10 AC4 (main)
    Given a file that an application other than Finder offers, on the same disk as the folder of the pane
    When the user drags it into the pane
    Then a copy is in the folder of the pane
    And the original is still in its place

  @ui @wip
  @AC_US-10_AC5 @main @WRF-R91
  Scenario: US-10 AC5 (main)
    Given a mail with an attachment
    When the user drags the attachment onto a place
    Then the complete file is in the folder of that place

  @ui @wip
  @AC_US-10_AC6 @main @WRF-R91
  Scenario: US-10 AC6 (main)
    Given a web page with a picture
    When the user drags the picture into a pane
    Then the complete picture file is in the folder of the pane

  @ui @wip
  @AC_US-10_AC7 @main @FLOW.03 @WRF-R91
  Scenario: US-10 AC7 (main)
    Given another application offers a file and then does not deliver it
    When the user drops it in a pane
    Then Werf says that nothing arrived
    And no temporary file or folder of Werf is left in the target

  @ui @wip
  @AC_US-10_AC8 @main @WRF-R91
  Scenario: US-10 AC8 (main)
    Given an online only file of 3 MB in a pane, and a web page with an upload field
    When the user drags the file onto that field
    Then the web page has the complete file
    And Werf shows that it is busy while the file is downloaded

  @ui @wip
  @AC_US-10_AC9 @main @FLOW.06 @WRF-R91
  Scenario: US-10 AC9 (main)
    Given an online only file in a pane, and the Mac has no network
    When the user drags it to another application
    Then Werf says that the file could not be downloaded
    And the file is still online only in its folder

  @AC_US-10_AC10 @corner @WRF-R31 @WRF-R91
  Scenario: US-10 AC10 (corner)
    Given a file from Finder whose name is already in the folder of the pane
    When the user drops it in the pane
    Then a ghost file with the clash is shown, and no file has changed on disk

  @ui @wip
  @AC_US-10_AC11 @corner @WRF-R52 @WRF-R91
  Scenario: US-10 AC11 (corner)
    Given another application offers a file with the name ../../made-up.txt
    When the user drops it in a pane
    Then the file is in the folder of the pane under the name made-up.txt
    And no file is written outside that folder

  @AC_US-10_AC12 @corner @WRF-R52 @WRF-R91
  Scenario: US-10 AC12 (corner)
    Given a browser offers a file that gets the download mark of macOS
    When the user drops it in a pane
    Then the file in the folder has the download mark

  @ui @wip
  @AC_US-10_AC13 @corner @WRF-R91
  Scenario: US-10 AC13 (corner)
    Given a web address without a file
    When the user drops it in a pane
    Then Werf says that it is not a file, and no file is made

  @AC_US-10_AC14 @main @WRF-R67
  Scenario: US-10 AC14 (main)
    Given the user copied a file in Finder with Cmd-C
    When the user presses Cmd-V in a pane
    Then the file is in both folders

  @ui @wip
  @AC_US-10_AC15 @main @WRF-R67
  Scenario: US-10 AC15 (main)
    Given the user copied a file in Werf with Cmd-C
    When the user pastes it in a Finder window
    Then the file is in both folders
