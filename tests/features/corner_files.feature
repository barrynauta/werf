Feature: Corner cases of the planner, the queue and the Trash

  @D16 @WRF-R06 @FD1
  Scenario Outline: Move or copy by key, origin and disk
    Given a disk "usb"
    And a file "left/a.txt" with "x"
    And a folder "right"
    When a "<action>" of "left/a.txt" to "<to>" with key "<key>" from "<from>" is planned
    Then the plan step is of kind "<kind>"
    Examples:
      | action | to    | key     | from   | kind |
      | drop   | right | none    | werf   | move |
      | drop   | right | option  | werf   | copy |
      | drop   | usb   | none    | werf   | copy |
      | drop   | usb   | command | werf   | move |
      | drop   | right | none    | finder | move |
      | drop   | right | none    | other  | copy |
      | drop   | usb   | command | other  | copy |
      | paste  | right | none    | finder | copy |

  @D16 @WRF-R67
  Scenario: A cut and paste to another disk moves
    Given a disk "usb"
    And a file "left/a.txt" with "x"
    When a cut and paste of "left/a.txt" to "usb" is planned and run
    Then the exit code is 0
    And "usb/a.txt" holds "x"
    And "left/a.txt" does not exist

  @WRF-R73
  Scenario Outline: Ghost files from the eleventh item
    Given <count> <kind> in "left"
    And a folder "right"
    When all of "left" is planned as a copy to "right"
    Then showGhosts is <ghosts>
    Examples:
      | count | kind    | ghosts |
      | 10    | files   | false  |
      | 11    | files   | true   |
      | 10    | folders | false  |

  @WRF-R73
  Scenario: A sync always shows ghost files
    Given a file "left/a.txt" with "x"
    And a folder "right"
    When a sync from "left" to "right" is planned
    Then showGhosts is true

  @FD5 @D21 @WRF-R31
  Scenario: A folder replaces a file, and the file goes to the Trash
    Given a file "left/item/in.txt" with "inside"
    And a file "right/item" with "a file"
    When a "copy" of "left/item" to "right" is planned and run with "replace"
    Then the exit code is 0
    And "right/item/in.txt" holds "inside"
    And the Trash holds "a file"
    And "left/item/in.txt" holds "inside"

  @FD5 @D21 @WRF-R31
  Scenario: A file replaces a folder, and the folder goes to the Trash
    Given a file "left/item" with "a file"
    And a file "right/item/in.txt" with "inside"
    When a "copy" of "left/item" to "right" is planned and run with "replace"
    Then the exit code is 0
    And "right/item" holds "a file"
    And the Trash holds, as one item, a folder with "in.txt" that holds "inside"
    And "left/item" holds "a file"

  @FD12
  Scenario: Skipped items end with exit code 0
    Given a file "left/a.txt" with "new"
    And a file "right/a.txt" with "old"
    When a "move" of "left/a.txt" to "right" is planned and run with "skip"
    Then the exit code is 0
    And "left/a.txt" holds "new"
    And "right/a.txt" holds "old"
    And the item "left/a.txt" ends as "skipped"

  @negative @FD12
  Scenario: A source that does not exist is refused
    Given a folder "right"
    When a "copy" of "left/nothing.txt" to "right" is planned and run
    Then the exit code is 1
    And the reason "gone" is named
    And no file has changed

  @negative @WRF-R31
  Scenario: A folder cannot be copied into its own subfolder
    Given a file "left/d/sub/x.txt" with "x"
    When a "copy" of "left/d" to "left/d/sub" is planned and run
    Then the exit code is 1
    And the reason "refusedSource" is named
    And no file has changed

  @negative @NAT-18
  Scenario Outline: Names that are not allowed
    Given a file "d/a.txt" with "x"
    When "d/a.txt" is renamed to "<name>"
    Then the exit code is 1
    And the reason "nameInvalid" is named
    And no file has changed
    Examples:
      | name |
      | .    |
      | ..   |
      | a/b  |

  @WRF-R31
  Scenario: A rename that changes only capitals works
    Given a file "d/a.txt" with "x"
    When "d/a.txt" is renamed to "A.txt"
    Then the exit code is 0
    And the folder "d" holds exactly "A.txt"

  @NAT-18 @WRF-R52
  Scenario: Odd names are copied as they are and run nothing
    Given files with odd names in "left"
    And a folder "right"
    When all of "left" is planned as a copy to "right" and run
    Then the exit code is 0
    And "right" holds the same odd names and nothing else was made

  @WRF-R67
  Scenario: A folder is duplicated with what is in it
    Given a file "d/folder/x.txt" with "x"
    When "d/folder" is duplicated
    Then the exit code is 0
    And the folder "d" holds 2 folders, each with "x.txt"

  @WRF-R67
  Scenario: Two new folders get two names
    Given a folder "d"
    When a new folder is made twice in "d"
    Then "d" holds 2 folders

  @FD4 @WRF-R28
  Scenario: Each disk has its own Trash
    Given a disk "usb"
    And a file "usb/a.txt" with "on usb"
    When a "trash" of "usb/a.txt" to "" is planned and run
    Then the exit code is 0
    And the Trash of "usb" holds "on usb"
    And "usb/a.txt" does not exist
    And the Trash of the start disk is empty

  @FD4 @WRF-R27 @negative
  Scenario: A replace on a disk without a Trash warns, replaces and leaves nothing behind
    Given a disk "usb" without a Trash
    And a file "left/a.txt" with "new"
    And a file "usb/a.txt" with "old"
    When a "copy" of "left/a.txt" to "usb" is planned and run with "replace"
    Then the exit code is 0
    And the plan warns "noTrash"
    And "usb/a.txt" holds "new"
    And the Trash of "usb" is empty
    And there are no temporary files

  @FD10 @NAT-07
  Scenario: A disk without a safe rename still does not overwrite a taken name
    Given a disk "usb" without a safe rename
    And a file "left/a.txt" with "mine"
    When another program takes the name "usb/a.txt" while a copy of "left/a.txt" to "usb" waits
    Then the item "left/a.txt" ends as "skipped"
    And "usb/a.txt" holds "theirs"
    And there are no temporary files

  @FD11 @D21 @D22
  Scenario: A disk that cannot keep rights gets the file, and rights are not named
    Given a disk "usb" that cannot keep "rights"
    And a file "left/a.txt" with "x" that only the user may read
    When a "move" of "left/a.txt" to "usb" is planned and run
    Then the exit code is 0
    And "usb/a.txt" holds "x"
    And "left/a.txt" does not exist
    And the item "left/a.txt" is done and names nothing as lost

  @FD12 @negative @WRF-R30
  Scenario: A disk that is too small ends outside a session with 1
    Given a disk "usb" of 40 MB
    And a large file "left/one.bin" of 30 MB
    And a large file "left/two.bin" of 30 MB
    When a "move" of "left/one.bin,left/two.bin" to "usb" is planned and run
    Then the exit code is 1
    And the reason "diskFull" is named
    And every file of "left/one.bin,left/two.bin" is complete at its old place or on "usb"
    And every file under its final name on "usb" is complete, as large as 30 MB
    And there are no temporary files

  @NAT-07 @WRF-R50 @negative
  Scenario: A source that is still being written is not passed on as complete
    Given a disk "usb"
    And a copy of 8 MB to "usb" is held halfway
    When another program appends to the source and the run goes on
    Then the source holds the appended content
    And the final name is absent or holds the complete new content
    And an item that ends as done stands under its final name, else it has a reason
    And there are no temporary files

  @NAT-07 @negative
  Scenario: A source that another program removed is named, the others are copied
    Given a file "left/a.txt" with "a"
    And a file "left/b.txt" with "b"
    And a folder "right"
    When "left/a.txt" is removed by another program between the plan and the run of a copy of "left/a.txt,left/b.txt" to "right"
    Then "right/b.txt" holds "b"
    And "right/a.txt" does not exist
    And the item "left/a.txt" is not done and has a reason

  @FD8 @negative @WRF-R32
  Scenario: An undo of which nothing can go back changes nothing
    Given two files moved in a session
    And another program takes both old names
    When the undo is asked
    Then no file has changed
    And the session names "undoImpossible" or "nameClash"

  @FD7 @WRF-R90 @WRF-R50
  Scenario: A put back that is killed at any step leaves the file at one of its two places
    Given a disk "usb"
    When a put back to another disk is killed at every step and recovered
    Then the file was complete at its old or its new place every time, with no temporary file

  @WRF-R28 @FD4
  Scenario: A confirmed empty removes the items of every disk
    Given a disk "usb"
    And a file "d/a.txt" with "on the start disk"
    And a file "usb/b.txt" with "on usb"
    When both are put in the Trash and the Trash is emptied with --confirm
    Then the exit code is 0
    And the Trash of the start disk is empty
    And the Trash of "usb" is empty

  @FD2 @WRF-R27 @negative
  Scenario: An undo of a copy on a disk without a Trash deletes nothing without confirm
    Given a disk "usb" without a Trash
    And two files copied to "usb" in a session
    When the undo is asked
    Then no file has changed
    When the undo is asked again, with confirm
    Then the copies on "usb" are gone and the originals are unchanged

  @FD7 @WRF-R32 @WRF-R50
  Scenario: An undo of three items that is killed at any step is finished or taken back per item
    Given a disk "usb"
    When an undo of a move of 3 files is killed at every step and recovered
    Then every file was complete at one place each time, and the items not undone were named

  @FD5 @D21 @WRF-R32
  Scenario Outline: Undo of a replace with a folder brings both trees back
    Given a file "left/<new>" with "new"
    And a file "right/<old>" with "old"
    When "left/item" replaces "right/item" in a session and is undone
    Then "left/<new>" holds "new"
    And "right/<old>" holds "old"
    And the folder "right" is as before the replace
    Examples:
      | new          | old          |
      | item/new.txt | item/old.txt |
      | item         | item/old.txt |
      | item/new.txt | item         |

  @FD8 @WRF-R32 @negative
  Scenario: An undo of many items with one old place taken puts the others back
    Given two files moved in a session
    And another program takes the old name of one of them
    When the undo is asked
    Then "left/a.txt" holds "other a"
    And "right/a.txt" holds "a"
    And "left/b.txt" holds "b"
    And "right/b.txt" does not exist
    And the undo names "a.txt" as not undone, with a reason

  @FD1 @FD2
  Scenario: Two runs sent to one session both finish
    Given a file "left/a.txt" with "a"
    And a file "left/b.txt" with "b"
    And a folder "right"
    When two runs are sent to one session without waiting
    Then "right/a.txt" holds "a"
    And "right/b.txt" holds "b"

  @FD6 @NAT-06 @WRF-R50
  Scenario: A replace by an empty file on exFAT is safe at every step
    When a replace by an empty file on exFAT is killed at every step, with and without a Trash
    Then the old file and the empty one were never lost, and no temporary name was left
