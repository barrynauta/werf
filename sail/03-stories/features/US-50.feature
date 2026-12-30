# Generated from US-50.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-50 @P1
Feature: US-50 [macOS] A contained plugin stays in its box
  As a user,
  I want a plugin that I approved as contained to reach nothing more than the items I gave it, and an open one to write nowhere but its own folders,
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
    Then no plugin starts, contained or open, and the Plugins tab says why with each of them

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

  @AC_US-50_AC13 @corner @WRF-R112
  Scenario: US-50 AC13 (corner)
    Given a contained plugin that reads contents gets a folder that holds `.env`, a hidden file and a plain file
    When it tries to list the folder and to read the three files
    Then each is refused, and it got the name and place of the folder

  @AC_US-50_AC14 @corner @WRF-R104
  Scenario: US-50 AC14 (corner)
    Given a contained plugin, with the probe and `--fork`
    When it tries to start a copy of itself
    Then it is refused, and no second process of it exists

  @AC_US-50_AC15 @corner @WRF-R104
  Scenario: US-50 AC15 (corner)
    Given a contained plugin in Python, whose runtime folder holds other programs
    When it tries to start another program from its own folder and from the runtime folder
    Then each is refused

  @AC_US-50_AC16 @corner @WRF-R104 @WRF-R112
  Scenario: US-50 AC16 (corner)
    Given a contained plugin, with the probe
    When it asks for the size and date of `~/.ssh/id_rsa`, `~/.zshrc` and a file next to its items
    Then it learns nothing of them, not even whether they exist

  @AC_US-50_AC17 @main @WRF-R104
  Scenario: US-50 AC17 (main)
    Given an open plugin, with the probe, whose manifest names one folder to write in
    When it writes in its own folder, in that folder, and in another folder of the home folder, also through a program that it starts
    Then the first two work, the third is refused, and the file there is unchanged

  @AC_US-50_AC18 @main @WRF-R117
  Scenario: US-50 AC18 (main)
    Given an open plugin that answers "cannot" because macOS protects a folder behind Full Disk Access
    When the answer comes
    Then a notice names the plugin, the program to switch on and Full Disk Access; its button opens System Settings at that place; nothing is switched on, and it does not count as a fault

  @AC_US-50_AC19 @corner @WRF-R104
  Scenario: US-50 AC19 (corner)
    Given a contained plugin, with the probe, and another program of the user with a made-up key in its environment
    When it asks macOS for the list of programs, and for the arguments, the environment and the open files of that one
    Then each is refused

  @AC_US-50_AC20 @corner @WRF-R104
  Scenario: US-50 AC20 (corner)
    Given a contained plugin, with the probe, on a Mac with Homebrew, also one that names all of Homebrew as its runtime folder
    When it lists the data folder and the settings of Homebrew, and the top of the data disk
    Then each is refused, and Python and its libraries of Homebrew still start
