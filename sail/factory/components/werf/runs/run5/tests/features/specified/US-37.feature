# Generated from US-37.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-37 @P1
Feature: US-37 [macOS] Look into a zip file
  As a user,
  I want to open a zip as if it were a folder,
  so that I take out the one file that I need without unpacking everything.

  @ui @D32
  @AC_US-37_AC1 @main @WRF-R41
  Scenario: US-37 AC1 (main)
    Given a folder with Photos.zip in it
    When the user double clicks it, or selects it and presses Cmd-Down
    Then the pane shows what is in the zip, with names, sizes and dates, and the path shows Photos.zip as its last part

  @ui
  @AC_US-37_AC2 @main @WRF-R41
  Scenario: US-37 AC2 (main)
    Given the zip has a folder Summer
    When the user opens Summer and then goes back
    Then the pane shows Summer, and then the top of the zip again

  @ui
  @AC_US-37_AC3 @main @WRF-R41
  Scenario: US-37 AC3 (main)
    Given the pane shows the top of the zip
    When the user goes one folder up
    Then the pane shows the folder that holds Photos.zip, with the zip selected

  @ui @NAT-18
  @AC_US-37_AC4 @main @WRF-R41 @WRF-R11
  Scenario: US-37 AC4 (main)
    Given a photo in the zip is selected
    When the user looks at the preview area, or presses the space bar
    Then the photo is shown, and the zip has not changed

  @ui
  @AC_US-37_AC5 @main @WRF-R41
  Scenario: US-37 AC5 (main)
    Given a file and a folder in the zip are selected
    When the user copies them to the other pane
    Then both are there with their contents and dates, and the zip has not changed

  @ui
  @AC_US-37_AC6 @main @WRF-R41 @WRF-R32
  Scenario: US-37 AC6 (main)
    Given two items were copied out of a zip
    When the user presses Cmd-Z
    Then the copies are gone, and the zip has not changed

  @ui
  @AC_US-37_AC7 @main @WRF-R41 @WRF-R67
  Scenario: US-37 AC7 (main)
    Given the pane shows the inside of a zip
    When the user opens the right-click menu on an item
    Then Quick Look, Copy, Copy Path and Get Info can be picked, and every other entry that WRF-R67 names is grey

  @ui @negative
  @AC_US-37_AC8 @main @WRF-R41
  Scenario: US-37 AC8 (main)
    Given the pane shows the inside of a zip
    When the user drops a file from the other pane on it, copies or moves one to it, pastes, makes a folder, renames, or presses a key that deletes
    Then each time Werf says that a zip is read only, and the zip and the file have not changed

  @ui @D32
  @AC_US-37_AC9 @main @WRF-R41
  Scenario: US-37 AC9 (main)
    Given Photos.zip is selected, and there is no folder Photos
    When the user picks "Unzip"
    Then a folder Photos with everything that is in the zip stands next to it, and Cmd-Z takes the folder away

  @ui @negative
  @AC_US-37_AC10 @main @FLOW.12
  Scenario: US-37 AC10 (main)
    Given a zip that is damaged
    When the user opens it
    Then Werf says that the zip is damaged, and the pane stays where it was

  @ui @negative @NAT-18
  @AC_US-37_AC11 @main @FLOW.12
  Scenario: US-37 AC11 (main)
    Given a zip in which one of the files, or all of them, is protected with a password
    When the user opens it or picks "Unzip"
    Then Werf says that the zip is protected, never that it is empty, the pane stays where it was, and nothing is written

  @ui @negative @NAT-18
  @AC_US-37_AC12 @corner @WRF-R41 @WRF-R52
  Scenario: US-37 AC12 (corner)
    Given a zip made to attack, with an item named ../../evil.txt, one with a whole path, and a link that points outside
    When the user unzips it
    Then these three are refused and named, the others are unpacked, and nothing is written outside the new folder

  @ui @negative @NAT-18
  @AC_US-37_AC13 @corner @WRF-R41 @WRF-R52
  Scenario: US-37 AC13 (corner)
    Given a zip that says that its item is 10 MB, while it unpacks to 50 MB
    When the user copies the item out, and then unzips it
    Then both times Werf stops above 10 MB and says so, and no partial file is left

  @ui @negative
  @AC_US-37_AC14 @corner @WRF-R41
  Scenario: US-37 AC14 (corner)
    Given the items in the zip are larger than the free space of the target
    When the user copies them out, and then unzips it
    Then both times it is refused with the reason before anything is written

  @ui
  @AC_US-37_AC15 @corner @WRF-R41 @WRF-R46
  Scenario: US-37 AC15 (corner)
    Given a zip with 20,000 items
    When the user opens it
    Then the first items are in view within 1 second, and Werf keeps working while the rest is read

  @ui
  @AC_US-37_AC16 @corner @WRF-R41
  Scenario: US-37 AC16 (corner)
    Given the target has an item with the same name
    When the user copies an item out of the zip
    Then the ghost files show the clash and wait for a choice, as for any copy

  @ui @negative
  @AC_US-37_AC17 @corner @WRF-R41 @WRF-R19
  Scenario: US-37 AC17 (corner)
    Given a zip of 50 MB that is only online
    When the user opens it
    Then Werf asks before it downloads the zip, and after a no the pane stays where it was

  @ui
  @AC_US-37_AC18 @corner @WRF-R41
  Scenario: US-37 AC18 (corner)
    Given a zip with two items named same.txt in one folder
    When the user opens it and copies both out
    Then both are shown, and same.txt and same 2.txt arrive, each with its own contents

  @ui @NAT-18
  @AC_US-37_AC19 @corner @WRF-R41
  Scenario: US-37 AC19 (corner)
    Given a zip from an old Windows program, with the name café.txt in the code page 437
    When the user opens the zip and copies the file out
    Then it is shown and arrives as café.txt

  @ui @NAT-07
  @AC_US-37_AC20 @corner @WRF-R41
  Scenario: US-37 AC20 (corner)
    Given the pane shows the inside of a zip
    When another program moves the zip away
    Then the pane goes to the folder that held it and says so

  @ui
  @AC_US-37_AC21 @corner @WRF-R41 @WRF-R11
  Scenario: US-37 AC21 (corner)
    Given a photo from a zip was shown in the preview
    When the user quits Werf
    Then the folder for unpacked previews is empty

  @ui
  @AC_US-37_AC22 @corner @WRF-R41 @WRF-R52
  Scenario: US-37 AC22 (corner)
    Given a zip with the mark that macOS gives a download holds a program
    When the user copies the program out, and then unzips it
    Then both times it has the same mark, so macOS checks it before it starts, and it may still be run

  @ui @negative
  @AC_US-37_AC23 @main @WRF-R41 @WRF-R32
  Scenario: US-37 AC23 (main)
    Given an item in a zip is selected
    When the user drags it to the other pane with Cmd held, and then presses the key for Move
    Then the drag makes a copy, the move is refused with the reason, and the zip has not changed

  @ui @NAT-09
  @AC_US-37_AC24 @main @WRF-R41 @WRF-R51
  Scenario: US-37 AC24 (main)
    Given a file changed at 11:17 on this Mac was put in a zip
    When the user looks at it in the zip and copies it out
    Then both show 11:17

  @ui
  @AC_US-37_AC25 @corner @WRF-R41 @WRF-R30
  Scenario: US-37 AC25 (corner)
    Given a folder Photos is there already
    When the user unzips Photos.zip
    Then everything is in a new folder Photos 2, and the first one has not changed

  @ui @NAT-06
  @AC_US-37_AC26 @corner @WRF-R41 @WRF-R30
  Scenario: US-37 AC26 (corner)
    Given a zip of 2 GB is being unpacked
    When the user cancels it
    Then the new folder is gone and no partial file is left

  @ui
  @AC_US-37_AC27 @corner @WRF-R41 @WRF-R14
  Scenario: US-37 AC27 (corner)
    Given a terminal tab follows the pane
    When the user opens a zip in the pane
    Then the terminal stays in the folder that holds the zip

  @ui @NAT-16
  @AC_US-37_AC28 @corner @WRF-R41 @WRF-R37
  Scenario: US-37 AC28 (corner)
    Given a pane shows the inside of a zip
    When the user quits Werf and opens it again
    Then the pane shows the folder that holds the zip, with the zip selected

  @ui @negative
  @AC_US-37_AC29 @corner @WRF-R41 @WRF-R24 @WRF-R91
  Scenario: US-37 AC29 (corner)
    Given an item in a zip is selected
    When the user puts it on the boat, sends it to Claude, or drags it to another app
    Then nothing is put or sent, and Werf says to copy it out first

  @ui
  @AC_US-37_AC30 @corner @WRF-R41
  Scenario: US-37 AC30 (corner)
    Given a file in a zip
    When the user double clicks it
    Then it is shown in Quick Look, and no other app starts

  @ui
  @AC_US-37_AC31 @corner @WRF-R41
  Scenario: US-37 AC31 (corner)
    Given a zip made by Finder, with its own extra items for tags and icons
    When the user opens it and unzips it
    Then neither the list nor the new folder has an item __MACOSX or one that starts with ._
