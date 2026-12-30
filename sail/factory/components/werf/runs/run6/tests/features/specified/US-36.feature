# Generated from US-36.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-36 @P1
Feature: US-36 [macOS] Make one folder like the other
  As a user,
  I want to bring a second copy of a folder up to date in one direction,
  so that my copy on a disk or a cloud drive is right again, without losing anything.

  @ui
  @AC_US-36_AC1 @main @WRF-R39
  Scenario: US-36 AC1 (main)
    Given the two folders are open
    When the user picks "Make the Same" below "Compare the Two Folders" in the menu, or in the one bar
    Then Werf asks for the direction, and names both folders with an arrow between them

  @ui
  @AC_US-36_AC2 @main @WRF-R39 @WRF-R73
  Scenario: US-36 AC2 (main)
    Given the left folder has a new file and a changed file
    When the user picks the direction from left to right
    Then the ghost files show one new and one replaced item on the right, with both numbers, and nothing has changed yet

  @ui @D32
  @AC_US-36_AC3 @main @WRF-R39 @WRF-R73 @WRF-R31
  Scenario: US-36 AC3 (main)
    Given the plan of a sync is in view, and the changed file is older on the right
    When the user presses Enter
    Then the right folder has the new and the changed file, with the dates of the left one, and the replaced one is in the Trash

  @ui @negative
  @AC_US-36_AC4 @main @FLOW.11
  Scenario: US-36 AC4 (main)
    Given the plan of a sync is in view
    When the user presses Esc
    Then nothing has changed on either side

  @ui @D32
  @AC_US-36_AC5 @main @WRF-R39
  Scenario: US-36 AC5 (main)
    Given the right folder has an item that the left one has not
    When the user makes the right one the same, without more choices
    Then the item stays, and the plan says that 1 extra item stays

  @ui @D32
  @AC_US-36_AC6 @main @WRF-R39 @WRF-R73
  Scenario: US-36 AC6 (main)
    Given the right folder has an item that the left one has not
    When the user switches on "Move extra items to the Trash" and presses Enter
    Then the plan showed the item with the number that goes to the Trash before Enter, and after it the item is in the Trash

  @ui
  @AC_US-36_AC7 @main @WRF-R39
  Scenario: US-36 AC7 (main)
    Given a file in a subfolder of a subfolder has changed on the left
    When the user makes the right folder the same
    Then only that file is replaced, and the plan names it with its subfolder

  @ui @NAT-06
  @AC_US-36_AC8 @main @WRF-R32
  Scenario: US-36 AC8 (main)
    Given a sync has copied, replaced and moved items to the Trash
    When the user presses Cmd-Z
    Then the right folder is as it was before the sync

  @ui
  @AC_US-36_AC9 @main @WRF-R39
  Scenario: US-36 AC9 (main)
    Given the two folders are the same, also inside their subfolders
    When the user picks "Make the Same" and a direction
    Then Werf says that there is nothing to do

  @ui @NAT-06
  @AC_US-36_AC10 @main @FLOW.11 @WRF-R30
  Scenario: US-36 AC10 (main)
    Given a sync of 100 files is running
    When the user cancels it after 40
    Then the 40 files stay, no partial file is left, and Cmd-Z takes the 40 back

  @ui @D32
  @AC_US-36_AC11 @corner @WRF-R39 @WRF-R31
  Scenario: US-36 AC11 (corner)
    Given a file is newer on the right than on the left
    When the user makes the right folder the same from the left
    Then the plan marks the file as newer and leaves it out until the user picks Replace for it

  @ui
  @AC_US-36_AC12 @corner @WRF-R39 @FLOW.11
  Scenario: US-36 AC12 (corner)
    Given the right folder is on a volume without a Trash and has an extra item
    When the user switches on "Move extra items to the Trash" and presses Enter
    Then nothing is deleted, and Werf lists the item as left

  @ui
  @AC_US-36_AC13 @corner @WRF-R39 @WRF-R31
  Scenario: US-36 AC13 (corner)
    Given the right folder is on a volume without a Trash, and a file on it has changed
    When the user makes it the same
    Then the plan warns that a replace cannot be undone there, before Enter

  @ui @negative
  @AC_US-36_AC14 @corner @WRF-R39
  Scenario: US-36 AC14 (corner)
    Given one folder lies inside the other, by its path or through a link
    When the user picks "Make the Same"
    Then it is refused with the reason, and nothing changes

  @ui @negative
  @AC_US-36_AC15 @corner @WRF-R39 @WRF-R31
  Scenario: US-36 AC15 (corner)
    Given the left folder has a file Notes where the right one has a folder Notes
    When the user makes the right one the same
    Then the plan marks it as a clash that waits for a choice, and Enter does nothing before it

  @ui @negative
  @AC_US-36_AC16 @corner @FLOW.11
  Scenario: US-36 AC16 (corner)
    Given a subfolder on the left cannot be read
    When the user makes the right folder the same, with "Move extra items to the Trash" on
    Then the plan names that subfolder as not compared, and nothing in the same subfolder on the right is changed or moved to the Trash

  @ui
  @AC_US-36_AC17 @corner @WRF-R39 @WRF-R19
  Scenario: US-36 AC17 (corner)
    Given the left folder has a file of 50 MB that is only online and not on the right
    When the user picks the direction from left to right
    Then the plan says how much must be downloaded, and nothing is downloaded before Enter

  @ui @NAT-07
  @AC_US-36_AC18 @corner @WRF-R39 @WRF-R73
  Scenario: US-36 AC18 (corner)
    Given the plan is in view, and another program changes one of its files
    When the user presses Enter
    Then that file is skipped and listed, and the others are done

  @ui
  @AC_US-36_AC19 @corner @WRF-R39
  Scenario: US-36 AC19 (corner)
    Given the left folder has a link that points to a folder outside it
    When the user makes the right folder the same
    Then the link is copied as a link, and nothing behind it is read or copied

  @ui
  @AC_US-36_AC20 @corner @WRF-R39
  Scenario: US-36 AC20 (corner)
    Given hidden files differ between the two folders, and hidden files are not shown
    When the user picks "Make the Same" and a direction
    Then the plan counts them and says how many are hidden

  @ui @D32
  @AC_US-36_AC21 @main @WRF-R39
  Scenario: US-36 AC21 (main)
    Given "Move extra items to the Trash" was on in the last sync
    When the user starts another one
    Then the switch is off

  @ui @negative @NAT-07
  @AC_US-36_AC22 @corner @WRF-R39 @FLOW.11
  Scenario: US-36 AC22 (corner)
    Given the plan is in view with extra items for the Trash, and the disk of the left folder is taken out
    When the user presses Enter
    Then nothing is moved to the Trash and nothing is copied, and Werf says that the folder is gone

  @ui @NAT-07
  @AC_US-36_AC23 @corner @WRF-R39
  Scenario: US-36 AC23 (corner)
    Given the plan is in view with an extra item for the Trash, and another program puts an item with that name in the left folder
    When the user presses Enter
    Then the item stays on the right and is listed as skipped

  @ui
  @AC_US-36_AC24 @corner @WRF-R39
  Scenario: US-36 AC24 (corner)
    Given the left folder has a.txt, and the right one, on a disk that does not tell capitals apart, has A.txt with other contents
    When the user makes the right one the same, with "Move extra items to the Trash" on
    Then the plan shows one replace and no extra item, and after Enter the contents of the left file are there

  @ui
  @AC_US-36_AC25 @corner @WRF-R39 @WRF-R52
  Scenario: US-36 AC25 (corner)
    Given the right folder has a link Drafts to a folder elsewhere, and the left one has a real folder Drafts
    When the user makes the right one the same, with "Move extra items to the Trash" on
    Then the link is a clash that waits for a choice, and nothing behind the link is changed
