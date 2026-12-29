Feature: Run 5: compare, Make the Same, zip and unzip, seen through werfcore-test (ARCHITECTURE 5.8, phase 4)
  The core rules behind US-35 to US-38. The screens are in the specified scenarios and in corner_run5_ui.

  @NAT-15 @WRF-R39
  Scenario Outline: --help works on <command>
    When the program is asked for help with "<command>"
    Then the help is printed and the exit code is 0

    Examples:
      | command |
      | compare |

  @AC_US-35_AC3 @AC_US-35_AC13 @NAT-15
  Scenario: Compare prints one line per name that is not equal
    Given a file "left/only.txt" with "a"
    And a file "right/other.txt" with "b"
    And a file "left/size.txt" with "short"
    And a file "right/size.txt" with "much longer"
    And a file "left/same.txt" with "same"
    And a file "right/same.txt" with "same"
    And a file "left/Drafts/one.txt" with "1"
    And a file "right/Drafts/two.txt" with "2"
    And the file "left/size.txt" was changed at "2026-12-20T10:00:00Z"
    And the file "right/size.txt" was changed at "2026-12-20T10:00:00Z"
    And the file "left/same.txt" was changed at "2026-12-20T10:00:00Z"
    And the file "right/same.txt" was changed at "2026-12-20T10:00:00Z"
    When "left" and "right" are compared
    Then the exit code is 0
    And the differences are exactly "only.txt=onlyLeft, other.txt=onlyRight, size.txt=differs:same"
    And there is one line besides the differences, for the counts
    And no file has changed

  @AC_US-35_AC12 @WRF-R39 @WRF-R51 @NAT-09
  Scenario: Dates 2 seconds apart are equal and 3 seconds apart differ, and the newer side is named
    Given a file "left/two.txt" with "x"
    And a file "right/two.txt" with "x"
    And a file "left/three.txt" with "x"
    And a file "right/three.txt" with "x"
    And a file "left/late.txt" with "x"
    And a file "right/late.txt" with "x"
    And the file "left/two.txt" was changed at "2026-12-20T10:00:00Z"
    And the file "right/two.txt" was changed at "2026-12-20T10:00:02Z"
    And the file "left/three.txt" was changed at "2026-12-20T10:00:03Z"
    And the file "right/three.txt" was changed at "2026-12-20T10:00:00Z"
    And the file "left/late.txt" was changed at "2026-12-20T10:00:00Z"
    And the file "right/late.txt" was changed at "2026-12-20T11:00:00Z"
    When "left" and "right" are compared
    Then the differences are exactly "three.txt=differs:left, late.txt=differs:right"

  @AC_US-35_AC24 @WRF-R39
  Scenario: Names are matched without capitals on a disk that does not tell them apart, and in one accent form
    Given a file "left/a.txt" with "same"
    And a file "right/A.txt" with "same"
    And a file "left/é.txt" written with a composed accent
    And a file "right/é.txt" written with a split accent
    And every file in "left" and "right" was changed at "2026-12-20T10:00:00Z"
    When "left" and "right" are compared
    Then the exit code is 0
    And the differences are exactly ""

  @negative @FD12 @NAT-15 @WRF-R52
  Scenario Outline: Compare of <what> is turned down
    Given a folder "left"
    And a file outside the root
    When "left" and "<other>" are compared
    Then the command is turned down
    And something is written to stderr
    And the file outside the root is untouched

    Examples:
      | what                    | other      |
      | a folder that is gone   | nowhere    |
      | a folder outside --root | ../outside |

  @AC_US-36_AC2 @AC_US-36_AC3 @WRF-R39 @WRF-R73 @D32
  Scenario: A sync copies what is new and replaces what is older, with the dates of the source
    Given a file "left/new.txt" with "brand new"
    And a file "left/changed.txt" with "new version"
    And a file "right/changed.txt" with "old version"
    And the file "left/changed.txt" was changed at "2026-12-20T10:00:00Z"
    And the file "right/changed.txt" was changed at "2026-12-10T10:00:00Z"
    And the file "left/new.txt" was changed at "2026-11-05T08:30:00Z"
    When a sync from "left" to "right" is planned
    Then showGhosts is true
    And the plan marks "new.txt" as "new"
    And the plan marks "changed.txt" as "changed"
    And no file has changed
    When the plan runs
    Then the exit code is 0
    And "right/new.txt" holds "brand new"
    And "right/changed.txt" holds "new version"
    And the Trash holds "old version"
    And "right/changed.txt" has the date of "left/changed.txt"
    And "right/new.txt" has the date of "left/new.txt"
    And "left/changed.txt" holds "new version"

  @AC_US-36_AC5 @AC_US-36_AC21 @D32
  Scenario: Without extras in the request an extra item stays
    Given a file "left/a.txt" with "a"
    And a file "right/extra.txt" with "extra"
    When a sync from "left" to "right" is planned
    Then the plan has no step of kind "trash"
    When the plan runs
    Then the exit code is 0
    And "right/extra.txt" holds "extra"
    And the Trash of the start disk is empty

  @AC_US-36_AC6 @D32
  Scenario: With extras on, the extra item is named in the plan and goes to the Trash
    Given a file "left/a.txt" with "a"
    And a file "right/extra.txt" with "extra"
    When a sync with extras from "left" to "right" is planned
    Then the plan marks "extra.txt" as "extra"
    And no file has changed
    When the plan runs
    Then the exit code is 0
    And "right/extra.txt" does not exist
    And the Trash holds "extra"
    And "right/a.txt" holds "a"

  @AC_US-36_AC7 @D32
  Scenario: Only the changed file deep inside is replaced
    Given a file "left/one/two/changed.txt" with "new version"
    And a file "right/one/two/changed.txt" with "old"
    And a file "left/one/two/same.txt" with "same"
    And a file "right/one/two/same.txt" with "same"
    And every file in "left" and "right" was changed at "2026-12-20T10:00:00Z"
    And the file "right/one/two/changed.txt" was changed at "2026-12-10T10:00:00Z"
    When a sync from "left" to "right" is planned
    Then the plan marks "one/two/changed.txt" as "changed"
    And the plan has no step for "same.txt"
    When the plan runs
    Then "right/one/two/changed.txt" holds "new version"

  @AC_US-36_AC9
  Scenario: Two equal trees give nothing to do
    Given a file "left/sub/a.txt" with "a"
    And a file "right/sub/a.txt" with "a"
    And every file in "left" and "right" was changed at "2026-12-20T10:00:00Z"
    When a sync with extras from "left" to "right" is planned
    Then there is nothing to do and no file has changed

  @AC_US-36_AC11 @D32 @WRF-R31
  Scenario: A file that is newer on the receiving side stays until Replace is picked
    Given a file "left/a.txt" with "older text"
    And a file "right/a.txt" with "newer text!"
    And the file "left/a.txt" was changed at "2026-12-10T10:00:00Z"
    And the file "right/a.txt" was changed at "2026-12-20T10:00:00Z"
    When a sync from "left" to "right" is planned
    Then the plan marks "a.txt" as "newerThere"
    When the plan runs
    Then "right/a.txt" holds "newer text!"
    When a sync from "left" to "right" is planned
    And the plan runs with "replace" for "a.txt"
    Then the exit code is 0
    And "right/a.txt" holds "older text"
    And the Trash holds "newer text!"

  @AC_US-36_AC12 @WRF-R39 @FD4
  Scenario: On a disk without a Trash an extra item is left and listed
    Given a disk "usb" without a Trash
    And a file "left/a.txt" with "a"
    And a file "usb/extra.txt" with "extra"
    When a sync with extras from "left" to "usb" is planned
    And the plan runs
    Then "usb/extra.txt" holds "extra"
    And the result lists "extra.txt" as not done, with a reason

  @AC_US-36_AC13 @WRF-R31
  Scenario: On a disk without a Trash the plan warns before a replace
    Given a disk "usb" without a Trash
    And a file "left/a.txt" with "new version"
    And a file "usb/a.txt" with "old"
    And the file "usb/a.txt" was changed at "2026-12-10T10:00:00Z"
    When a sync from "left" to "usb" is planned
    Then the plan warns "noTrash"
    And "usb/a.txt" holds "old"

  @negative @AC_US-36_AC14 @WRF-R39
  Scenario Outline: A sync into itself is refused, <how>
    Given a file "left/inner/a.txt" with "a"
    And a link "alias" to "left/inner"
    When a sync from "<from>" to "<to>" is planned
    Then the command is turned down
    And something is written to stderr
    And the reason "refusedSource" is named
    And no file has changed

    Examples:
      | how                        | from       | to         |
      | the target inside          | left       | left/inner |
      | the source inside          | left/inner | left       |
      | through a link             | left       | alias      |
      | the same folder            | left       | left       |

  @AC_US-36_AC15 @D32 @WRF-R31
  Scenario: A file where a folder is, is a clash that waits
    Given a file "left/Notes" with "a file"
    And a file "right/Notes/in.txt" with "inside"
    When a sync from "left" to "right" is planned
    Then the plan has a clash for "Notes"
    When the plan runs
    Then "right/Notes/in.txt" holds "inside"

  @negative @AC_US-36_AC25 @WRF-R52 @NAT-18
  Scenario: A link on the receiving side is a clash and nothing behind it changes
    Given a file "left/Drafts/a.txt" with "from the left"
    And a file "elsewhere/keep.txt" with "keep"
    And a folder "right"
    And a link "right/Drafts" to "elsewhere"
    When a sync with extras from "left" to "right" is planned
    Then the plan has a clash for "Drafts"
    When the plan runs
    Then the folder "elsewhere" holds exactly "keep.txt"
    And "elsewhere/keep.txt" holds "keep"
    And "right/Drafts" is a link to "elsewhere"

  @negative @AC_US-36_AC19 @WRF-R52
  Scenario: A link on the source side is copied as a link
    Given a file "elsewhere/secret.txt" with "secret"
    And a folder "left"
    And a folder "right"
    And a link "left/out" to "elsewhere"
    When a sync from "left" to "right" is planned
    And the plan runs
    Then the exit code is 0
    And "right/out" is a link with the target of "left/out"
    And no step of the plan names "secret.txt"

  @negative @AC_US-36_AC16 @FLOW.11
  Scenario: A subfolder that cannot be read is left alone on both sides
    Given a file "left/sub/a.txt" with "a"
    And a file "right/sub/a.txt" with "different and longer"
    And a file "right/sub/extra.txt" with "extra"
    And the folder "left/sub" cannot be read
    When a sync with extras from "left" to "right" is planned
    Then the output names "sub"
    When the plan runs
    Then "right/sub/a.txt" holds "different and longer"
    And "right/sub/extra.txt" holds "extra"

  @AC_US-36_AC24 @WRF-R39
  Scenario: Another capital in the name is one replace and no extra item
    Given a file "left/a.txt" with "left contents"
    And a file "right/A.txt" with "other"
    And the file "right/A.txt" was changed at "2026-12-10T10:00:00Z"
    When a sync with extras from "left" to "right" is planned
    Then the plan has no step of kind "trash"
    And ignoring capitals, the plan marks "a.txt" as "changed"
    When the plan runs
    Then the exit code is 0
    And the only file in "right" holds "left contents"

  @negative @AC_US-36_AC18 @NAT-07
  Scenario: A source file that changed after the plan is skipped and the others are done
    Given a file "left/a.txt" with "a"
    And a file "left/b.txt" with "b"
    And a folder "right"
    When a sync from "left" to "right" is planned
    And another program writes "changed since the plan" to "left/a.txt"
    And the plan runs
    Then "right/b.txt" holds "b"
    And "right/a.txt" does not exist
    And the exit code is 0
    And the result lists "a.txt" as skipped, with a reason

  @negative @AC_US-36_AC18 @NAT-07 @WRF-R31
  Scenario: A target file that changed after the plan stays and is listed
    Given a file "left/a.txt" with "from the left"
    And a file "left/b.txt" with "b"
    And a file "right/a.txt" with "old"
    And the file "right/a.txt" was changed at "2026-12-10T10:00:00Z"
    When a sync from "left" to "right" is planned
    Then the plan marks "a.txt" as "changed"
    When another program writes "written by another program" to "right/a.txt"
    And the plan runs
    Then "right/a.txt" holds "written by another program"
    And "right/b.txt" holds "b"
    And the result lists "a.txt" as not done, with a reason

  @AC_US-36_AC13 @WRF-R31
  Scenario: On a disk without a Trash a sync replaces the file for good
    Given a disk "usb" without a Trash
    And a file "left/a.txt" with "new version"
    And a file "usb/a.txt" with "old"
    And the file "usb/a.txt" was changed at "2026-12-10T10:00:00Z"
    When a sync from "left" to "usb" is planned
    And the plan runs
    Then the exit code is 0
    And "usb/a.txt" holds "new version"
    And the Trash of "usb" is empty
    And there are no temporary files

  @negative @AC_US-36_AC22 @NAT-07 @FLOW.11
  Scenario: When the source folder is gone at Enter, nothing is copied or moved to the Trash
    Given a file "left/new.txt" with "new"
    And a file "right/extra.txt" with "extra"
    When a sync with extras from "left" to "right" is planned
    Then the plan marks "new.txt" as "new"
    When another program renames "left" to "moved-away"
    And the plan runs
    Then the exit code is 1
    And "right/extra.txt" holds "extra"
    And "right/new.txt" does not exist
    And the Trash of the start disk is empty

  @AC_US-36_AC23 @NAT-07
  Scenario: An extra item that appears in the source before Enter stays
    Given a file "left/a.txt" with "a"
    And a file "right/extra.txt" with "extra"
    When a sync with extras from "left" to "right" is planned
    Then the plan marks "extra.txt" as "extra"
    When another program writes "back again" to "left/extra.txt"
    And the plan runs
    Then the exit code is 0
    And "right/extra.txt" holds "extra"
    And the Trash of the start disk is empty
    And the result lists "extra.txt" as skipped, with a reason

  @AC_US-36_AC8 @WRF-R32 @FD2
  Scenario: Undo of a sync brings the receiving folder back as it was
    Given a file "left/new.txt" with "new"
    And a file "left/changed.txt" with "new version"
    And a file "right/changed.txt" with "old"
    And a file "right/extra/in.txt" with "extra"
    And the file "right/changed.txt" was changed at "2026-12-10T10:00:00Z"
    When a sync with extras from "left" to "right" is run in a session and undone
    Then the folder "right" is as before the sync

  @AC_US-36_AC10 @WRF-R30 @NAT-06
  Scenario: A sync that is cancelled keeps the finished files, leaves no partial file and can be undone
    Given a disk "usb"
    When a sync of 6 files to "usb" is held in the third copy and cancelled
    Then every file on "usb" is complete, some but not all 6 arrived
    And there are no temporary files
    When the undo is asked in that session
    Then "usb" holds no file

  @AC_US-36_AC3 @NAT-06 @WRF-R50 @FD3
  Scenario: A sync that is stopped at every step loses nothing
    Given a disk "usb"
    Then a sync with extras that is stopped at every step and recovered loses nothing

  @AC_US-38_AC1 @WRF-R67
  Scenario: One file gives a zip with its name, and the file stays
    Given a file "left/Plan.pdf" with "the plan"
    When "left/Plan.pdf" is zipped into "left"
    Then the exit code is 0
    And the zip "left/Plan.zip" holds the files "Plan.pdf"
    And "left/Plan.pdf" holds "the plan"

  @AC_US-38_AC2 @AC_US-38_AC8
  Scenario: Several items give Archive.zip, and a taken name gets a number
    Given a file "left/a.txt" with "a"
    And a file "left/b.txt" with "b"
    And a file "left/dir/c.txt" with "c"
    When "left/a.txt,left/b.txt,left/dir" is zipped into "left"
    Then the zip "left/Archive.zip" holds the files "a.txt, b.txt, dir/c.txt"
    When the bytes of "left/Archive.zip" are remembered
    And "left/a.txt,left/b.txt" is zipped into "left"
    Then "left/Archive.zip" has the remembered bytes
    And the zip "left/Archive 2.zip" holds the files "a.txt, b.txt"
    And the zip "left/Archive.zip" holds the files "a.txt, b.txt, dir/c.txt"

  @AC_US-38_AC9 @WRF-R26
  Scenario: Two items with one name keep their own contents in the zip
    Given a file "left/notes.txt" with "from the left"
    And a file "right/notes.txt" with "from the right"
    And a folder "out"
    When "left/notes.txt,right/notes.txt" is zipped into "out"
    Then the zip "out/Archive.zip" holds the files "notes.txt, notes 2.txt"
    And the files of the zip "out/Archive.zip" hold "from the left" and "from the right"

  @AC_US-38_AC3 @AC_US-43_AC10 @NAT-09
  Scenario: A zip made by Werf unpacks with ditto to the same contents, names, dates and run right
    Given the Mac is in the time zone "Europe/Brussels"
    And a folder "left/Project" with a program, a name with an accent, a hidden .DS_Store and files of known dates
    When "left/Project" is zipped into "left"
    Then the exit code is 0
    And ditto unpacks "left/Project.zip" to the same contents, names, dates and run right
    And the zip "left/Project.zip" has no .DS_Store
    And the zip "left/Project.zip" holds the time on the clock of this Mac

  @AC_US-38_AC12 @WRF-R52 @NAT-18
  Scenario: A link goes into the zip as a link, and nothing behind it does
    Given a file "elsewhere/secret.txt" with "secret"
    And a file "left/dir/a.txt" with "a"
    And a link "left/dir/out" to "elsewhere"
    When "left/dir" is zipped into "left"
    Then the zip "left/dir.zip" has a link "dir/out" and nothing from "secret.txt"
    And the zip "left/dir.zip" holds "dir/a.txt" and the link "dir/out" with the target of "left/dir/out"

  @negative @AC_US-38_AC11
  Scenario: A file that cannot be read means no zip
    Given a file "left/ok.txt" with "ok"
    And a file "left/locked.txt" with "locked"
    And the file "left/locked.txt" cannot be read
    When "left/ok.txt,left/locked.txt" is zipped into "left"
    Then the command is turned down
    And the output names "locked.txt"
    And there is no zip in "left"
    And there are no temporary files

  @negative @AC_US-38_AC13 @NAT-06 @NAT-07 @WRF-R30
  Scenario: A source that changes while the zip is made means no zip
    Given a zip of an 8 MB file is held halfway
    When another program appends to the zipped source and the run goes on
    Then the run did not finish
    And there is no zip in "left"
    And there are no temporary files
    And the output of the session names "big.bin"

  @negative @AC_US-38_AC6 @NAT-06
  Scenario: A zip that is cancelled leaves nothing behind
    Given a zip of an 8 MB file is held halfway
    When the held run is cancelled
    Then there is no zip in "left"
    And there are no temporary files
    And "left/big.bin" is unchanged

  @negative @AC_US-38_AC10 @FLOW.16 @NAT-06
  Scenario: A full disk while zipping leaves no partial file
    Given a disk "small" of 40 MB with 4 MB free
    And a file "left/noise.bin" of 8 MB that does not compress
    When "left/noise.bin" is zipped into "small"
    Then the exit code is 1
    And there is no zip in "small"
    And there are no temporary files
    And the reason "diskFull" is named

  @AC_US-38_AC5 @WRF-R32
  Scenario: Undo removes the zip and keeps the files
    Given a file "left/a.txt" with "a"
    When "left/a.txt" is zipped into "left" in a session and undone
    Then there is no zip in "left"
    And "left/a.txt" holds "a"

  @NAT-06 @FD3 @AC_US-38_AC6
  Scenario: A zip that is stopped at every step is absent or complete
    Then a zip that is stopped at every step and recovered is absent or complete

  @AC_US-37_AC9 @AC_US-37_AC24 @NAT-09 @WRF-R51
  Scenario: Unzip makes a new folder with everything, and dates are read as the time on this Mac
    Given the Mac is in the time zone "Europe/Brussels"
    And a zip "left/Photos.zip" with "a.txt" and "Summer/b.txt" dated 11:17 on a summer day and a winter day
    When "left/Photos.zip" is unzipped into "left"
    Then the exit code is 0
    And "left/Photos/a.txt" is dated 11:17 on the summer day
    And "left/Photos/Summer/b.txt" is dated 11:17 on the winter day
    And the zip "left/Photos.zip" is unchanged

  @AC_US-37_AC25
  Scenario: Unzip never goes into a folder that is there
    Given a zip "left/Photos.zip" with the entries "a.txt"
    And a file "left/Photos/a.txt" with "already there"
    When "left/Photos.zip" is unzipped into "left"
    Then "left/Photos 2/a.txt" holds "content of a.txt"
    And "left/Photos/a.txt" holds "already there"

  @AC_US-37_AC5 @AC_US-37_AC16 @WRF-R31
  Scenario: Items are copied out of a zip, and a clash waits for a choice
    Given a zip "left/Photos.zip" with the entries "a.txt, Summer/b.txt, c.txt"
    And a file "right/a.txt" with "mine"
    When "a.txt,Summer" of "left/Photos.zip" are copied out to "right"
    Then the plan has a clash for "a.txt"
    And "right/a.txt" holds "mine"
    When the plan runs with "keepBoth" for "a.txt"
    Then "right/a.txt" holds "mine"
    And "right/a 2.txt" holds "content of a.txt"
    And "right/Summer/b.txt" holds "content of Summer/b.txt"
    And "right/c.txt" does not exist
    And the zip "left/Photos.zip" is unchanged

  @AC_US-37_AC5 @AC_US-37_AC24 @WRF-R51 @NAT-09
  Scenario: Items copied out of a zip have the dates of the zip
    Given the Mac is in the time zone "Europe/Brussels"
    And a zip "left/Photos.zip" with "a.txt" and "Summer/b.txt" dated 11:17 on a summer day and a winter day
    When "a.txt,Summer" of "left/Photos.zip" are copied out to "right"
    Then "right/a.txt" is dated 11:17 on the summer day
    And "right/Summer/b.txt" is dated 11:17 on the winter day

  @AC_US-37_AC6 @WRF-R32
  Scenario: Undo of a copy out of a zip takes the copies away and leaves the zip
    Given a zip "left/Photos.zip" with the entries "a.txt, Summer/b.txt"
    When "a.txt,Summer" of "left/Photos.zip" are copied to "right" in a session and undone
    Then "right/a.txt" does not exist
    And "right/Summer" does not exist
    And the zip "left/Photos.zip" is unchanged

  @AC_US-37_AC18
  Scenario: Two items with one name in a zip both arrive
    Given a zip "left/twice.zip" with two items named "same.txt"
    When "left/twice.zip" is unzipped into "left"
    Then "left/twice" holds "same.txt" and "same 2.txt" with the two contents

  @AC_US-37_AC19 @NAT-18
  Scenario: A name in code page 437 arrives as it is meant
    Given a zip "left/old.zip" with a name in code page 437
    When "left/old.zip" is unzipped into "left"
    Then the folder "left/old" holds exactly "café.txt", in either accent form

  @AC_US-37_AC31
  Scenario: The extra items of macOS are left out
    Given a zip "left/mac.zip" with the entries "a.txt, __MACOSX/._a.txt, ._a.txt, sub/._b"
    When "left/mac.zip" is unzipped into "left"
    Then no name under "left/mac" is "__MACOSX" or starts with "._"
    And "left/mac/a.txt" holds "content of a.txt"

  @AC_US-37_AC22 @WRF-R52
  Scenario: What comes out of a downloaded zip keeps its mark and the right to run
    Given a downloaded zip "left/tool.zip" with a program "run.sh"
    When "left/tool.zip" is unzipped into "left"
    Then "left/tool/run.sh" has the download mark of the zip and may be run
    When "run.sh" of "left/tool.zip" are copied out to "right"
    Then "right/run.sh" has the download mark of the zip and may be run

  @negative @AC_US-37_AC12 @WRF-R52 @NAT-18
  Scenario: A zip made to attack writes nothing outside the new folder
    Given a zip "left/evil.zip" with paths and links that point outside
    When "left/evil.zip" is unzipped into "left"
    Then the good items of the zip are in "left/evil"
    And nothing was written outside "left/evil"
    And the output names "evil.txt"
    And the output names "abs.txt"
    And the entry "out" itself is named with a reason
    And "left/evil" holds no "evil.txt", no "abs.txt" and no link "out"

  @negative @AC_US-37_AC13 @WRF-R52 @NAT-18
  Scenario: A zip that lies about a size stops at that size
    Given a zip "left/lie.zip" whose item "big.bin" says 10 MB and unpacks to 50 MB
    When "left/lie.zip" is unzipped into "right"
    Then the exit code is 1
    And a reason is given
    And no file named "big.bin" is anywhere
    And there are no temporary files
    When "big.bin" of "left/lie.zip" are copied out to "right"
    Then the exit code is 1
    And a reason is given
    And no file named "big.bin" is anywhere
    And there are no temporary files

  @negative @AC_US-37_AC10 @AC_US-37_AC11 @FLOW.12 @NAT-18
  Scenario Outline: A zip that is <what> is refused and nothing is written
    Given a zip "left/bad.zip" that is <what>
    When "left/bad.zip" is unzipped into "left"
    Then the exit code is 1
    And the reason "<code>" is named
    And the folder "left" holds exactly "bad.zip"

    Examples:
      | what                       | code         |
      | cut off halfway            | zipDamaged   |
      | not a zip at all           | zipDamaged   |
      | short of one counted item  | zipDamaged   |
      | protected in one item      | zipProtected |
      | protected in every item    | zipProtected |

  @negative @AC_US-37_AC14
  Scenario: A zip larger than the free space is refused before anything is written
    Given a disk "small" of 40 MB
    And a zip "left/huge.zip" with one item of 80 MB
    When "left/huge.zip" is unzipped into "small"
    Then the exit code is 1
    And the reason "diskFull" is named
    And "small/huge" does not exist
    And "small" holds no file
    And there are no temporary files
    When "huge.bin" of "left/huge.zip" are copied out to "small"
    Then the exit code is 1
    And the reason "diskFull" is named
    And "small" holds no file

  @AC_US-37_AC9 @WRF-R32
  Scenario: Undo of Unzip takes the folder away and leaves the zip
    Given a zip "left/Photos.zip" with the entries "a.txt, Summer/b.txt"
    When "left/Photos.zip" is unzipped into "left" in a session and undone
    Then "left/Photos" does not exist
    And the zip "left/Photos.zip" is unchanged

  @AC_US-37_AC9 @WRF-R32 @NAT-07
  Scenario: Undo of Unzip keeps a file that was changed since
    Given a zip "left/Photos.zip" with the entries "a.txt, b.txt"
    When "left/Photos.zip" is unzipped in a session, "left/Photos/a.txt" is changed and the run is undone
    Then "left/Photos/a.txt" holds "changed by me"
    And the undo names what stayed

  @AC_US-37_AC26 @NAT-06 @FD3
  Scenario: Unzip that is stopped at every step gives no folder or a complete one
    Then an unzip that is stopped at every step and recovered gives no folder or a complete one

  @negative @AC_US-37_AC26 @NAT-06
  Scenario: Unzip that is cancelled leaves no new folder and no partial file
    Given an unzip of an 8 MB item is held halfway
    When the held run is cancelled
    Then "left/Photos" does not exist
    And there are no temporary files

  @NAT-08 @WRF-R53
  Scenario: Compare, sync, zip and unzip work with the network denied
    Given a file "left/a.txt" with "a"
    And a folder "right"
    Then compare, a sync, a zip and an unzip all succeed with the network denied

  @NAT-16 @AC_US-43_AC8 @WRF-R48
  Scenario Outline: data check accepts the data folder of <whose> and changes none of it
    Given <data>
    And places, favorites and a window file without entries
    When data check runs
    Then the exit code is 0
    And every file of the data folder is byte for byte the same
    And the report says of no file that it is newer or broken

    Examples:
      | whose   | data                                                 |
      | run 4b  | a data folder with workspaces, folder views and the new settings of phase 3 |
      | phase 4 | a data folder with the new settings and folder memory of phase 4 |

  @WRF-R58 @NAT-11
  Scenario: The log holds no name of a file that was zipped, unzipped or synced
    Given a file "left/Very-Private-Name.txt" with "secret"
    And a folder "right"
    When "left/Very-Private-Name.txt" is zipped into "right"
    And "right/Very-Private-Name.zip" is unzipped into "right"
    And a sync from "left" to "right" is planned
    And the plan runs
    Then the exit code is 0
    And "right/Very-Private-Name.txt" holds "secret"
    And no file in the log folder holds "Very-Private-Name"
