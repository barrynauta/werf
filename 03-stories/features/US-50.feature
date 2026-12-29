# Generated from US-50.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-50 @P1
Feature: US-50 [macOS] A contained plugin stays in its box
  As a user,
  I want a plugin that I approved as contained to reach nothing more than the items I gave it,
  so that "Changes nothing itself" is true, and macOS keeps that promise, not only Werf.

  @AC_US-50_AC1 @main @WRF-R104
  Scenario: US-50 AC1 (main)
    Given a contained plugin that reads names only, with the probe
    When it gets two items
    Then it cannot read them, it can see that they exist with their size and date, and it cannot list their folder

  @AC_US-50_AC2 @main @WRF-R104 @WRF-R112
  Scenario: US-50 AC2 (main)
    Given a contained plugin that reads contents, with the probe, approved
    When it gets two items
    Then it can read those two, and cannot read a file next to them, list the home folder or read `~/.ssh`

  @AC_US-50_AC3 @main @WRF-R104
  Scenario: US-50 AC3 (main)
    Given the same plugin
    When it tries to write
    Then it can write in its own data folder and in its fresh folder, and not anywhere else; renaming or deleting an item that it got is refused

  @AC_US-50_AC4 @main @WRF-R104 @WRF-R53
  Scenario: US-50 AC4 (main)
    Given a contained plugin, with the probe, and a connection monitor
    When it tries to reach the internet, a server on this Mac and DNS
    Then each is refused, and the monitor counts 0 connections

  @AC_US-50_AC5 @main @WRF-R104
  Scenario: US-50 AC5 (main)
    Given a contained plugin, with the probe
    When it tries to start `/bin/ls`, `osascript` and `open`
    Then each is refused

  @AC_US-50_AC6 @corner @WRF-R104 @WRF-R52
  Scenario: US-50 AC6 (corner)
    Given a contained plugin in Swift with AppKit, with the probe
    When it sends an Apple Event to Finder, opens an app and reads the clipboard
    Then each is refused, or the clipboard is empty

  @AC_US-50_AC7 @main @WRF-R112
  Scenario: US-50 AC7 (main)
    Given a contained plugin that reads contents gets a selection with `.env`, `id_rsa`, a hidden file and a plain file
    When it tries to read all four
    Then it can read only the plain file, and it got the names of all four

  @AC_US-50_AC8 @main @WRF-R104
  Scenario: US-50 AC8 (main)
    Given the test build acts as if this Mac has no sandbox
    When Werf starts
    Then contained plugins do not start, the Plugins tab says why with each of them, and an open plugin still works

  @AC_US-50_AC9 @main @WRF-R104
  Scenario: US-50 AC9 (main)
    Given an open plugin, with the probe, and Werf has Full Disk Access
    When it reads a file outside its items, and a folder that only Full Disk Access opens
    Then the first works, and macOS refuses the second

  @AC_US-50_AC10 @corner @WRF-R104
  Scenario: US-50 AC10 (corner)
    Given a contained plugin that reads contents, and an item whose name holds a quote, a backslash and a line break
    When it gets that item and a plain one
    Then the profile still holds, it can read the plain one, and the odd one only by name

  @AC_US-50_AC11 @corner @WRF-R104
  Scenario: US-50 AC11 (corner)
    Given a contained plugin that reads contents got items A and B in one call
    When Werf calls it again with item C
    Then it can read C, and no longer A or B

  @AC_US-50_AC12 @corner @WRF-R104
  Scenario: US-50 AC12 (corner)
    Given a contained plugin, with the probe
    When it tries to change its own program
    Then it is refused, and its fingerprint stays the same
