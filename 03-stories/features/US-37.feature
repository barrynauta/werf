# Generated from US-37.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-37 @P1
Feature: US-37 [macOS] Look into a zip file
  As a user,
  I want to open a zip as if it were a folder,
  so that I take out the one file that I need without unpacking everything.

  @AC_US-37_AC1 @main @WRF-R41
  Scenario: US-37 AC1 (main)
    Given a folder with Photos.zip in it
    When the user double clicks it, or presses Enter where that opens an item
    Then the pane shows what is in the zip, with names, sizes and dates, and the path shows Photos.zip as its last part

  @AC_US-37_AC2 @main @WRF-R41
  Scenario: US-37 AC2 (main)
    Given the zip has a folder Summer
    When the user opens Summer and then goes back
    Then the pane shows Summer, and then the top of the zip again

  @AC_US-37_AC3 @main @WRF-R41
  Scenario: US-37 AC3 (main)
    Given the pane shows the top of the zip
    When the user goes one folder up
    Then the pane shows the folder that holds Photos.zip, with the zip selected

  @AC_US-37_AC4 @main @WRF-R41 @WRF-R11
  Scenario: US-37 AC4 (main)
    Given a photo in the zip is selected
    When the user looks at the preview area, or presses the space bar
    Then the photo is shown, and the zip has not changed

  @AC_US-37_AC5 @main @WRF-R41
  Scenario: US-37 AC5 (main)
    Given a file and a folder in the zip are selected
    When the user copies them to the other pane
    Then both are there with their contents and dates, and the zip has not changed

  @AC_US-37_AC6 @main @WRF-R41 @WRF-R32
  Scenario: US-37 AC6 (main)
    Given two items were copied out of a zip
    When the user presses Cmd-Z
    Then the copies are gone, and the zip has not changed

  @AC_US-37_AC7 @main @WRF-R41
  Scenario: US-37 AC7 (main)
    Given the pane shows the inside of a zip
    When the user opens the right-click menu on an item
    Then Rename, New Folder, Paste, Cut, Move to Trash, Delete Now, Tags and Zip are off or not there, and Copy, Quick Look and Open in the other pane's folder as a copy are there

  @AC_US-37_AC8 @main @WRF-R41
  Scenario: US-37 AC8 (main)
    Given the pane shows the inside of a zip
    When the user drags a file from the other pane onto it, or presses a key that deletes
    Then nothing happens to the zip or the file, and Werf says that a zip is read only

  @AC_US-37_AC9 @main @WRF-R41
  Scenario: US-37 AC9 (main)
    Given Photos.zip is selected
    When the user picks "Unzip"
    Then a folder Photos with everything that is in the zip stands next to it, and Cmd-Z takes the folder away

  @AC_US-37_AC10 @main @FLOW.12
  Scenario: US-37 AC10 (main)
    Given a zip that is damaged
    When the user opens it
    Then Werf says that the zip is damaged, and the pane stays where it was

  @AC_US-37_AC11 @main @FLOW.12
  Scenario: US-37 AC11 (main)
    Given a zip whose files are protected with a password
    When the user opens it and copies a file out
    Then the names are shown, Werf says that the zip is protected and that it cannot open the files, and nothing is written

  @AC_US-37_AC12 @corner @WRF-R41 @WRF-R52
  Scenario: US-37 AC12 (corner)
    Given a zip made to attack, with an item named ../../evil.txt, one with a whole path, and a link that points outside
    When the user unzips it
    Then these three are refused and named, the others are unpacked, and nothing is written outside the new folder

  @AC_US-37_AC13 @corner @WRF-R41 @WRF-R52
  Scenario: US-37 AC13 (corner)
    Given a zip of 1 MB that says it holds 10 MB and unpacks to far more
    When the user copies its item out
    Then Werf stops when the item is larger than the zip says, says so, and leaves no partial file

  @AC_US-37_AC14 @corner @WRF-R41
  Scenario: US-37 AC14 (corner)
    Given an item in the zip is larger than the free space of the target
    When the user copies it out
    Then it is refused with the reason before anything is written

  @AC_US-37_AC15 @corner @WRF-R41 @WRF-R46
  Scenario: US-37 AC15 (corner)
    Given a zip with 20,000 items
    When the user opens it
    Then the first items are in view within 1 second, and Werf keeps working while the rest is read

  @AC_US-37_AC16 @corner @WRF-R41
  Scenario: US-37 AC16 (corner)
    Given the target has an item with the same name
    When the user copies an item out of the zip
    Then the ghost files show the clash and wait for a choice, as for any copy

  @AC_US-37_AC17 @corner @WRF-R41 @WRF-R19
  Scenario: US-37 AC17 (corner)
    Given a zip of 50 MB that is only online
    When the user opens it
    Then Werf asks before it downloads the zip, and after a no the pane stays where it was

  @AC_US-37_AC18 @corner @WRF-R41
  Scenario: US-37 AC18 (corner)
    Given a zip with two items of the same name in one folder
    When the user opens it and copies both out
    Then both are shown, and both arrive under different names

  @AC_US-37_AC19 @corner @WRF-R41
  Scenario: US-37 AC19 (corner)
    Given names in the zip with accents, made on another system without a mark for the kind of text
    When the user opens the zip
    Then every item is there with a name that can be read, and it can be copied out

  @AC_US-37_AC20 @corner @WRF-R41
  Scenario: US-37 AC20 (corner)
    Given the pane shows the inside of a zip
    When another program moves the zip away
    Then the pane goes to the folder that held it and says so

  @AC_US-37_AC21 @corner @WRF-R41 @WRF-R11
  Scenario: US-37 AC21 (corner)
    Given a photo from a zip was shown in the preview
    When the user quits Werf
    Then the folder for unpacked previews is empty

  @AC_US-37_AC22 @corner @WRF-R41 @WRF-R52
  Scenario: US-37 AC22 (corner)
    Given a zip from the internet, with the mark that macOS gives a download, holds an app
    When the user copies the app out
    Then the app has the same mark, so macOS checks it before it starts
