# Generated from US-46.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-46 @P1
Feature: US-46 [macOS] Install a plugin and say yes to it
  As a user,
  I want to add a plugin by putting its folder in place, and to decide what it may do before it runs,
  so that a plugin never does anything that I did not say yes to.

  @AC_US-46_AC1 @main @WRF-R102
  Scenario: US-46 AC1 (main)
    Given a folder with a valid `plugin.json` is put in the plugins folder while Werf runs
    When the user opens the Plugins tab of the settings
    Then the plugin is listed with its name, its version and "Waiting for your yes", and none of its actions, columns, previews or sections appear

  @AC_US-46_AC2 @main @WRF-R102 @FLOW.20
  Scenario: US-46 AC2 (main)
    Given a plugin folder whose manifest names a program that is not there, or a kind that Werf does not know
    When Werf reads the plugins folder
    Then the plugin is listed as broken with the reason, and nothing of it starts

  @AC_US-46_AC3 @main @WRF-R103 @WRF-R104
  Scenario: US-46 AC3 (main)
    Given a contained plugin that reads names only is waiting
    When the user clicks Approve
    Then the approval screen names what it adds, its version and folder, "Sees names and places. Changes nothing itself. You decide on every change.", and its own text in quotes

  @AC_US-46_AC4 @main @WRF-R104
  Scenario: US-46 AC4 (main)
    Given an open plugin is waiting
    When the user clicks Approve
    Then the approval screen says "Can read all your files and could send them away."

  @AC_US-46_AC5 @main @WRF-R103 @WRF-R112
  Scenario: US-46 AC5 (main)
    Given a contained plugin that asks for contents is waiting
    When the user clicks Approve
    Then the approval screen also says that it reads the contents of the items you give it, and nothing else

  @AC_US-46_AC6 @main @WRF-R103
  Scenario: US-46 AC6 (main)
    Given the approval screen is open
    When a program sends the click on Approve
    Then it is refused with the reason, and the plugin stays waiting

  @AC_US-46_AC7 @main @WRF-R103
  Scenario: US-46 AC7 (main)
    Given the approval screen is open
    When the user clicks Cancel
    Then the plugin stays waiting, and no process of it starts

  @AC_US-46_AC8 @main @WRF-R103 @FLOW.20
  Scenario: US-46 AC8 (main)
    Given the user approved an action plugin with a real click
    When the user selects an item of a type that it names
    Then its action is in the right-click menu and in the one bar, and no process of it runs yet

  @AC_US-46_AC9 @main @WRF-R103 @FLOW.20
  Scenario: US-46 AC9 (main)
    Given an approved plugin whose program changes by one byte
    When the user picks its action
    Then nothing starts, the plugin waits for a new yes, and Werf says that it has changed

  @AC_US-46_AC10 @corner @WRF-R103
  Scenario: US-46 AC10 (corner)
    Given an approved plugin whose manifest changes only its own text
    When Werf needs the plugin
    Then it is refused in the same way, because the manifest is part of the fingerprint

  @AC_US-46_AC11 @main @WRF-R102
  Scenario: US-46 AC11 (main)
    Given an approved plugin whose folder the user removes by hand
    When the Plugins tab opens again
    Then the plugin and its yes are gone; when the folder comes back, it waits for a new yes

  @AC_US-46_AC12 @corner @WRF-R102
  Scenario: US-46 AC12 (corner)
    Given the Plugins tab is closed and Werf runs
    When a new plugin folder is put in the plugins folder
    Then nothing changes until the tab opens or Werf starts again, and Werf holds no file watch on that folder

  @AC_US-46_AC13 @main @WRF-R116 @WRF-R103
  Scenario: US-46 AC13 (main)
    Given Werf starts for the first time with this version
    When the user opens the Plugins tab
    Then Rename by Pattern, PDF Merge and Split and Note Facts are listed as Werf's own, each waiting for a yes, and none of them has started

  @AC_US-46_AC14 @corner @WRF-R104
  Scenario: US-46 AC14 (corner)
    Given a manifest that names no level
    When the approval screen shows
    Then it shows the text of the contained level

  @AC_US-46_AC15 @corner @WRF-R101 @WRF-R102
  Scenario: US-46 AC15 (corner)
    Given two plugin folders whose manifests have the same id
    When Werf reads the plugins folder
    Then the second one is listed as broken with the reason, and the first works

  @AC_US-46_AC16 @corner @WRF-R103
  Scenario: US-46 AC16 (corner)
    Given Werf's own Rename by Pattern was on, and Werf is updated to a build in which that plugin changed
    When the user picks Rename by Pattern
    Then nothing starts, and Werf asks for a new yes, as for any changed plugin
