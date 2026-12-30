@ui
Feature: Run 5: no key loses a file, nothing connects, and no other program's data does harm
  Screen scenarios of phase 4 beyond the specified ones. Step 60 automates them.

  @negative @WRF-R36 @AC_US-35_AC11
  Scenario Outline: <key> while a mark of Compare has the keyboard changes no file
    Given the marks of Compare are in view, and a mark has the keyboard
    When the user presses "<key>" on the mark
    Then every file and the Trash are as before

    Examples:
      | key           |
      | Cmd-Backspace |
      | Backspace     |
      | F6            |
      | Cmd-V         |
      | Cmd-X         |
      | Cmd-B         |
      | Option-Cmd-Backspace |

  @AC_US-35_AC11 @WRF-R36
  Scenario: Arrows go from mark to mark, and Tab goes back to the active pane
    Given the marks of Compare are in view, and a mark has the keyboard
    When the user presses the down arrow and then Tab
    Then the down arrow moved the keyboard to the next mark, then Tab to the active pane, and no file has changed

  @WRF-R36 @WRF-R72
  Scenario: Esc closes the ghost files, then the lens, then the marks, one at a time
    Given the marks of Compare are in view, a lens stays on, and ghost files of a sync are in view
    When the user presses Esc three times
    Then after each press exactly one of them is gone, in that order, and no file has changed

  @negative @AC_US-40_AC11 @WRF-R72
  Scenario Outline: <key> in a terminal types its character and switches no lens on
    Given the keyboard is in a terminal tab
    When the user presses "<key>" in the terminal
    Then the terminal holds the typed character, and no lens is on

    Examples:
      | key      |
      | Option-1 |
      | Option-2 |
      | Option-3 |

  @negative @NAT-08 @WRF-R53 @AC_US-37_AC4
  Scenario Outline: A <file> inside a zip that points to a server makes no connection
    Given a zip with a "<file>" that points to a counting server on 127.0.0.1
    When it is previewed in the preview area and with the space bar
    Then both previews are drawn
    And the server counts 0 connections

    Examples:
      | file          |
      | web page file |
      | SVG picture   |
      | Markdown file |
      | mail file     |
      | code file     |

  @negative @NAT-08 @WRF-R53 @AC_US-37_AC4
  Scenario: A zip with web pages, pictures and mail shown as icons makes no connection
    Given a zip with a web page, an SVG picture and a mail that point to a counting server on 127.0.0.1
    When the zip is opened in a pane that shows icons
    Then the icons of the three items are drawn
    And the server counts 0 connections

  @negative @NAT-18 @WRF-R52 @AC_US-39_AC10
  Scenario: A filter that is named in an included settings file of a repository is not started
    Given a repository whose settings include a file that names a filter program
    When the user opens it with the column Git on after a tracked file changed
    Then the changed file says Changed, and the filter program never started

  @negative @NAT-18 @WRF-R49
  Scenario Outline: A git that <misbehaves> leaves the list working
    Given a stand-in for git that <misbehaves>
    When the user switches the column Git on
    Then the line at the bottom says that git did not answer as it should, and the list still works

    Examples:
      | misbehaves               |
      | ends with an error       |
      | prints lines of nonsense |

  @negative @NAT-18 @WRF-R41
  Scenario: A name with control and direction characters in a zip is shown visibly
    Given a zip with a name that holds a direction override and a line break
    When the user opens the zip in a pane
    Then the name is shown with these characters made visible

  @NAT-06 @AC_US-37_AC21
  Scenario: The folder for unpacked previews is emptied at the next start after a kill
    Given a photo from a zip was shown in the preview
    When Werf is killed and started again
    Then the folder for unpacked previews is empty

  @negative @NAT-07 @WRF-R41
  Scenario: A zip that another program replaces with a damaged one while it is open
    Given the pane shows the inside of a zip
    When another program replaces the zip with a damaged one
    And the user copies an item out of it to the other pane
    Then Werf does not crash, says that the zip is damaged, and nothing is written

  @negative @WRF-R36 @WRF-R39 @AC_US-36_AC1
  Scenario: Make the Same picked while a terminal has the keyboard sends no Enter to the shell
    Given two folders that differ, and the keyboard is in a terminal tab
    When the user picks "Make the Same" in the menu and presses Enter twice
    Then the shell received no Enter, and the sync ran

  @negative @WRF-R36 @AC_US-38_AC16 @AC_US-38_AC15
  Scenario Outline: Enter in the question before a zip, <why>, means Cancel
    Given the question before a zip is open because <why>
    When the user presses Enter
    Then the question is gone, nothing is downloaded and no zip is made

    Examples:
      | why                          |
      | a file must be downloaded    |
      | an item on the boat is gone  |

  @D31 @AC_US-24_AC4
  Scenario: A file with an ending that nobody knows is tried as text
    Given a text file "note.zzqx" is in the folder in view, and the preview area is open
    When the user clicks "note.zzqx"
    Then the preview shows the words of "note.zzqx" as text

  @D31 @AC_US-34_AC4
  Scenario: More than one pinned item has its own text, when pinned and when already in
    Given the workspace Boat shed with nothing of "one.txt" and "two.txt" pinned
    When the user pins "one.txt" and "two.txt" together
    Then Werf says that they "are pinned" in Boat shed
    When the user pins "one.txt" and "two.txt" together
    Then Werf says that they "are already in" Boat shed
