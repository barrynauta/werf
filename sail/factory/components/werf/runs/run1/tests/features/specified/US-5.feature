# Generated from US-5.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-5 @P2
Feature: US-5 [macOS] Make the places and the sidebar my own
  As a user,
  I want to add, remove and order places and favorites, and to hide sections I do not use,
  so that the folders I use are one click away and nothing else is in the way.

  @wip
  @AC_US-5_AC1 @main @WRF-R07
  Scenario: US-5 AC1 (main)
    Given Werf has never run on this Mac, and 1 cloud drive is found
    When the user opens Werf
    Then the places row shows Home, Downloads, Documents, Desktop, Applications and that cloud drive

  @wip
  @AC_US-5_AC2 @main @WRF-R08
  Scenario: US-5 AC2 (main)
    Given a folder in the active pane that is not a place
    When the user drops it between two buttons of the places row
    Then the row has a button for the folder at that spot
    And the folder itself has not moved

  @wip
  @AC_US-5_AC3 @main @WRF-R08 @WRF-R67
  Scenario: US-5 AC3 (main)
    Given a folder that is not a place
    When the user picks "Add to Places" in its right-click menu
    Then the row has a button for the folder

  @wip
  @AC_US-5_AC4 @main @WRF-R08
  Scenario: US-5 AC4 (main)
    Given a place that the user added
    When the user removes it from the row
    Then the button is gone, and the folder and its contents are still on disk

  @wip
  @AC_US-5_AC5 @main @WRF-R08
  Scenario: US-5 AC5 (main)
    Given the places row has the buttons A, B and C
    When the user drags button C to the front
    Then the order is C, A, B, also after a restart of Werf

  @wip
  @AC_US-5_AC6 @main @WRF-R66
  Scenario: US-5 AC6 (main)
    Given an external disk and a shared location are connected
    When the user looks at the sidebar
    Then the disk is in the section with devices, and the shared location in its own section

  @wip
  @AC_US-5_AC7 @main @WRF-R66
  Scenario: US-5 AC7 (main)
    Given Finder has the favorites A, B and C
    When the user adds D to the favorites in Finder
    Then Werf shows A, B, C and D

  @wip
  @AC_US-5_AC8 @main @WRF-R66
  Scenario: US-5 AC8 (main)
    Given the favorites A and B, and a folder in the active pane
    When the user drags the folder between A and B
    Then a line shows the spot before the drop
    And after the drop the folder is a favorite between A and B
    And Finder's own list has not changed

  @wip
  @AC_US-5_AC9 @main @WRF-R66
  Scenario: US-5 AC9 (main)
    Given an own favorite in Werf
    When the user removes it
    Then it is gone from the sidebar, and the folder is still on disk

  @wip
  @AC_US-5_AC10 @main @WRF-R66 @FLOW.01
  Scenario: US-5 AC10 (main)
    Given Werf has read Finder's favorites before, and now cannot read them
    When the user opens Werf
    Then the sidebar shows the last list it read, and Werf says so

  @wip
  @AC_US-5_AC11 @main @WRF-R66
  Scenario: US-5 AC11 (main)
    Given the section with recent items is shown
    When the user picks "Hide" in the right-click menu of its title
    Then the section is hidden, also after a restart of Werf

  @wip
  @AC_US-5_AC12 @main @WRF-R66
  Scenario: US-5 AC12 (main)
    Given all sections of the sidebar are hidden
    When the user right-clicks on the empty sidebar and shows the favorites
    Then the favorites are back

  @wip
  @AC_US-5_AC13 @main @WRF-R66
  Scenario: US-5 AC13 (main)
    Given the user opened 12 folders in Werf
    When the user looks at the recent items
    Then the last 10 of those folders are shown

  @wip
  @AC_US-5_AC14 @main @WRF-R44 @FLOW.14
  Scenario: US-5 AC14 (main)
    Given a place whose folder does not exist any more
    When the user looks at the places row
    Then the button is still there and shown as missing

  @wip
  @AC_US-5_AC15 @corner @WRF-R08
  Scenario: US-5 AC15 (corner)
    Given a file in the active pane
    When the user drops it between two buttons of the places row
    Then no button is added and no file has changed
    And Werf says that only a folder can be a place

  @wip
  @AC_US-5_AC16 @corner @WRF-R08 @WRF-R66
  Scenario: US-5 AC16 (corner)
    Given a folder that is already a favorite
    When the user drops it between two favorites
    Then the folder is in the list once, and Werf says so

  @wip
  @AC_US-5_AC17 @corner @WRF-R48 @WRF-R52
  Scenario: US-5 AC17 (corner)
    Given favorites.json holds text that is not JSON
    When the user opens Werf
    Then Werf runs with Finder's favorites and says that its own list could not be read
    And the broken file is kept under another name

  @wip
  @AC_US-5_AC18 @main @WRF-R66
  Scenario: US-5 AC18 (main)
    Given an external disk in the sidebar that no program uses
    When the user clicks its eject button
    Then the disk is ejected and gone from the sidebar

  @wip
  @AC_US-5_AC19 @main @WRF-R66 @FLOW.01
  Scenario: US-5 AC19 (main)
    Given Werf copies files to an external disk
    When the user clicks the eject button of that disk
    Then the disk stays connected, and Werf says that it is still copying
    And the copy goes on

  @wip
  @AC_US-5_AC20 @corner @WRF-R66 @FLOW.01
  Scenario: US-5 AC20 (corner)
    Given another program has a file open on an external disk
    When the user clicks the eject button of that disk
    Then the disk stays connected, and Werf says that another program uses it
