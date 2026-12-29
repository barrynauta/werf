@ui
Feature: Added after the suite review: what the core tests cannot show, done in the app
  Criteria about buttons, keys, drags and messages that were only tested on the core rule behind them
  (source hierarchy of the decisions). Step 60 automates these.

  @AC_US-8_AC3 @AC_US-8_AC15 @WRF-R30
  Scenario: Pause and Go On in the queue stop and finish a copy
    Given a copy of 3 files to another disk is running and held
    When the user presses pause in the queue
    Then the amount copied stays the same, and the button offers to go on
    When the user presses go on in the queue
    Then the 3 files are in the target with the content of their source

  @AC_US-8_AC16 @WRF-R30
  Scenario: Cancel in the queue keeps the finished files
    Given a move of 5 files to another disk is running and held after 2 files
    When the user presses cancel on that run in the queue on screen
    Then 2 files are in the target, 3 are unchanged in their old folder, and no temporary file is left

  @AC_US-9_AC8 @WRF-R90
  Scenario: A click on a move in the list shows the file where it is now
    Given the app has moved a file, which is still in its new place
    When the user clicks on that entry in the list on screen
    Then the active pane shows the folder of the file, and the file is selected

  @AC_US-9_AC9 @WRF-R73 @WRF-R90
  Scenario: Put Back in the list shows ghost files first
    Given the app has moved a file, which has not changed since
    When the user presses "Put Back" on that entry
    Then ghost files on screen show the file in its old folder, and nothing on disk has changed

  @negative @AC_US-9_AC10 @AC_US-9_AC18 @WRF-R90
  Scenario Outline: Put Back says why it cannot, when <why>
    Given a move in the list, and <why>
    When the user presses "Put Back" on that entry
    Then no file has changed, and a message on screen says why

    Examples:
      | why                                       |
      | the file was changed after the move       |
      | another file now has the old name         |

  @AC_US-9_AC14 @WRF-R90
  Scenario: The list is emptied in the app
    Given the app has made moves that stand in its list of recent moves
    When the user empties the list on screen and restarts Werf
    Then the list is empty, and the files are unchanged

  @AC_US-12_AC10 @WRF-R36
  Scenario: Actions that have a line are enabled and do their work from the keyboard
    Given a file and a folder are selected in turn in a pane
    When the user runs "New Folder", "Rename", "Duplicate", "Copy Path" and "Move to Trash" with the keyboard only
    Then every line of these actions was enabled, and each action was done

  @AC_US-13_AC1 @WRF-R67
  Scenario: A new folder from the menu is ready to be named
    Given a pane shows a folder without an item named as a new folder would be
    When the user picks "New Folder" in the menu of the empty space
    Then the name field of the new folder has the keyboard, with the whole name selected

  @AC_US-6_AC19 @WRF-R31
  Scenario: Compare at a clash shows the facts of both items and marks the newer one
    Given ghost files with a name clash between an older and a newer file
    When the user picks "Compare" at that clash
    Then size and date of both are on screen, the newer one is marked, and no file has changed

  @AC_US-6_AC23 @AC_US-6_AC24 @WRF-R06
  Scenario Outline: A drag with <modifier> onto a folder on the <disk> disk does a <kind>
    Given a file in a pane and a folder on the <disk> disk
    When the user drags the file onto the folder with <modifier> held
    Then the file is <result>

    Examples:
      | modifier | disk  | kind | result                   |
      | Option   | same  | copy | in both folders          |
      | Cmd      | other | move | only in the folder       |

  @negative @AC_US-1_AC11 @AC_US-1_AC13 @AC_US-6_AC20 @AC_US-9_AC5
  Scenario Outline: Werf says it on screen when <case>
    Given the case that <case>
    When the user does what the criterion says
    Then a message on screen says what the criterion names

    Examples:
      | case                                                  |
      | of US-1/AC11 holds                                    |
      | of US-1/AC13 holds                                    |
      | of US-6/AC20 holds                                    |
      | of US-9/AC5 holds                                     |

  @AC_US-11_AC6 @AC_US-11_AC8 @WRF-R28
  Scenario: Emptying the Trash says how many, how large, from which disks, and that it cannot be undone
    Given the Trash holds 3 items of 1 MB on the internal disk and 1 item of 1 MB on an external disk
    When the user picks "Empty"
    Then the question holds the whole text "empty.body" with 4 items, 4 MB and both disks

  @AC_US-11_AC5 @WRF-R28
  Scenario: The Trash in Werf shows the number of items and their size
    Given the Trash holds 3 items of 1 MB on the internal disk and 1 item of 1 MB on an external disk
    When the user opens the Trash in the sidebar of the app
    Then it shows the text "trash.size" with 4 items and 4 MB

  @AC_US-14_AC8 @WRF-R56
  Scenario: Every control has a label also in the other views and states
    Given the views with ghost files, the queue, the list of recent moves, the Trash and the settings open in turn
    When the accessibility test runs on each, with the toolbar buttons off and on
    Then each control has a VoiceOver label, and each toolbar button says on or off

  @AC_US-14_AC13 @NAT-06
  Scenario: Werf killed right after a settings file took its new name
    Given Werf is killed after it saves the settings, at the point "after"
    When the user starts Werf again after that end
    Then the settings are those after the change, complete
