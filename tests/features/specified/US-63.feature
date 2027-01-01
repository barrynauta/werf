# Generated from US-63.md. Do not edit: change the story and run gherkin.py again.
@US-63 @P2
Feature: US-63 [macOS] All files of the subfolders in one list
  As a user with a project in many folders,
  I want to see the files of a folder and of all its subfolders as one list,
  so that I find what is large, old or new without opening every folder.

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-63_AC1 @main @WRF-R126
  Scenario: US-63 AC1 (main)
    Given the folder P holds a file, and a subfolder with two files
    When the user picks "Show All Files in Subfolders"
    Then the three files stand in one list, and behind the name of each file in a subfolder stands that folder

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-63_AC2 @main @WRF-R126
  Scenario: US-63 AC2 (main)
    Given two files with the same name from two folders stand in the list, and one is selected
    When the user moves it to the Trash
    Then only the selected file is in the Trash

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-63_AC3 @main @WRF-R126
  Scenario: US-63 AC3 (main)
    Given the list of all files is shown
    When the user picks the command again
    Then the folder shows its own items as before

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-63_AC4 @main @WRF-R126
  Scenario: US-63 AC4 (main)
    Given the list of all files is shown
    When the user opens another folder
    Then that folder shows its own items

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-63_AC5 @main @WRF-R126
  Scenario: US-63 AC5 (main)
    Given a hidden folder with files in it, and hidden files are not shown
    When the user picks "Show All Files in Subfolders"
    Then the files of the hidden folder are not in the list

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-63_AC6 @corner @WRF-R126
  Scenario: US-63 AC6 (corner)
    Given a subfolder that Werf cannot read
    When the user picks "Show All Files in Subfolders"
    Then the other files are shown, and Werf says that one folder is left out

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-63_AC7 @corner @WRF-R126 @WRF-R19
  Scenario: US-63 AC7 (corner)
    Given a subfolder in a cloud drive that is only online
    When the user picks "Show All Files in Subfolders"
    Then nothing is downloaded, and Werf says that one folder is left out

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-63_AC8 @corner @WRF-R126 @WRF-R46
  Scenario: US-63 AC8 (corner)
    Given a folder with more than 20,000 files below it
    When the user picks "Show All Files in Subfolders"
    Then the first 20,000 are shown, and Werf says that it is not everything

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-63_AC9 @corner @WRF-R126
  Scenario: US-63 AC9 (corner)
    Given the list of all files is shown
    When another program makes a file deep in the folder
    Then the file comes in the list within 5 seconds

  # no steps yet: the code was not built when this was written
  @wip @ui
  @AC_US-63_AC10 @corner @WRF-R126
  Scenario: US-63 AC10 (corner)
    Given the list of all files is shown
    When the user picks "New Folder"
    Then nothing is made, and Werf says why
