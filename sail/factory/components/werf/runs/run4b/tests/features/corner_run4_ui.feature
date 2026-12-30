@ui
Feature: Run 4: nothing connects, no key loses a file, and pinned items the user did not add
  Screen scenarios of phase 3 beyond the specified ones. Step 60 automates them.

  @negative @NAT-08 @WRF-R53 @D30 @AC_US-24_AC15
  Scenario Outline: A <file> that points to a server makes no connection, <how>
    Given a "<file>" that points to a counting server on 127.0.0.1
    When it is shown "<how>"
    Then the server counts 0 connections

    Examples:
      | file           | how                |
      | web page file  | in the preview     |
      | web page file  | with the space bar |
      | web page file  | as an icon         |
      | mail file      | in the preview     |
      | mail file      | with the space bar |
      | mail file      | as an icon         |
      | SVG picture    | in the preview     |
      | SVG picture    | with the space bar |
      | SVG picture    | as an icon         |
      | Markdown file  | in the preview     |
      | Markdown file  | with the space bar |
      | Markdown file  | as an icon         |
      | code file      | in the preview     |
      | code file      | with the space bar |

  @negative @WRF-R36 @WRF-R05
  Scenario Outline: <key> in the preview changes no file
    Given a file is selected in the active pane, and the keyboard is in the preview
    When the user presses "<key>" in the preview
    Then every file and the Trash are as before, and the keyboard is still in the preview

    Examples:
      | key           |
      | Cmd-X         |
      | Cmd-D         |
      | Cmd-B         |
      | Cmd-Backspace |
      | Backspace     |
      | F5            |
      | F6            |
      | Cmd-V         |
      | Cmd-Z         |
      | Option-Cmd-Backspace |

  @negative @WRF-R28 @WRF-R27 @WRF-R59
  Scenario Outline: Cmd-Backspace on a disk without a Trash changes nothing and says so in the <view> view
    Given a file on a disk without a Trash is selected in a pane that shows "<view>"
    When the user presses Cmd-Backspace
    Then Werf says that the disk has no Trash, asks nothing, and the file is unchanged

    Examples:
      | view    |
      | icons   |
      | columns |

  @negative @WRF-R73 @WRF-R59 @AC_US-29_AC15
  Scenario Outline: Esc drops the ghost files in the <view> view and nothing changes
    Given ghost files of a copy stand in a pane that shows "<view>"
    When the user presses Esc
    Then no file was made or changed

    Examples:
      | view    |
      | icons   |
      | columns |

  @negative @WRF-R38 @WRF-R52 @AC_US-34_AC17
  Scenario Outline: A pinned <item> that another program added is named and asked about, <action>
    Given another program added a pinned "<item>" to a workspace
    When the user does "<action>" on it
    Then Werf shows its whole path and asks first, and Enter cancels
    And nothing was opened or started

    Examples:
      | item   | action           |
      | script | open by double click     |
      | script | Open All         |
      | app    | open by double click     |
      | app    | Open All         |

  @negative @WRF-R38 @WRF-R52 @WRF-R53 @AC_US-34_AC17
  Scenario Outline: A web address that another program pinned is shown in full and not opened without a yes, <action>
    Given another program added the pinned address "https://example.org/a/long/path?q=1" to a workspace
    When the user does "<action>" on it
    Then Werf shows the whole address and asks first, and Enter cancels
    And nothing was opened or started

    Examples:
      | action    |
      | one click |
      | Open All  |

  @negative @WRF-R38 @WRF-R52 @AC_US-34_AC17
  Scenario Outline: A pinned <address> that another program added is never opened
    Given another program added the pinned address "<address>" to a workspace
    When the user does "one click" on it
    Then nothing was opened or started, and the item shows as missing

    Examples:
      | address                  |
      | file:///etc/hosts        |
      | x-evil-scheme://run/this |

  @negative @WRF-R38 @WRF-R52 @AC_US-34_AC17
  Scenario: A pinned item whose target another program changed counts as not added by the user
    Given the user pinned a file, and another program then changed its path in the workspaces file to a script
    When the user picks "Open All" on that workspace
    Then Werf shows its whole path and asks first, and Enter cancels
    And nothing was opened or started

  @NAT-16 @WRF-R38
  Scenario: Fields that Werf does not know stay in the workspaces file after a change
    Given the workspace "Boat shed" is in the sidebar
    And another program added unknown fields to its entry and to one of its pinned items
    When the user renames the workspace
    Then the unknown fields are still in the workspaces file

  @negative @NAT-07 @WRF-R38
  Scenario: A workspaces file of a newer version is read only and said so
    Given Werf runs with a workspaces file of a newer version
    When the user tries to add a workspace
    Then Werf says that the file is from a newer version, and the file is byte for byte the same

  @negative @NAT-07 @NAT-06 @WRF-R38
  Scenario: A half written workspaces file while Werf runs loses no workspace
    Given the workspace "Boat shed" is in the sidebar
    When another program writes half of a new workspaces file
    Then "Boat shed" is still in the sidebar, and the half written text is kept

  @negative @NAT-18 @P6 @OWT-A09
  Scenario Outline: Widening access writes a security line in the log: <what>
    Given Werf runs, and the access "<what>" is not given
    When the user gives that access
    Then the log has a line of kind "security" with the code "<code>"
    And the line holds no name and no path

    Examples:
      | what                       | code             |
      | a session may look         | permissionGiven  |
      | remote input may confirm   | permissionGiven  |
      | terminal programs have Full Disk Access | permissionGiven |
      | always allow for this folder            | permissionGiven |
      | the connection of Claude                | permissionGiven |

  @NAT-16 @P4
  Scenario Outline: The state file <file> holds a version
    Given a session was allowed and changed a file, a copy was made and Werf was closed
    Then the state file "<file>" exists and holds a version

    Examples:
      | file                   |
      | moves.jsonl            |
      | versions/changes.jsonl |
      | sessions.json          |
      | access.json            |

  @negative @NAT-12 @NAT-07 @WRF-R59
  Scenario Outline: A file that another program adds or removes shows in the <view> view
    Given a pane shows a folder as "<view>"
    When another program makes one file there and removes another
    Then the view shows the new file and not the removed one within 2 seconds

    Examples:
      | view    |
      | icons   |
      | columns |

  @a11y @NAT-13 @WRF-R56 @AC_US-33_AC3
  Scenario Outline: The <view> of phase 3 has names for VoiceOver
    Given the phase 3 view "<view>" is open
    Then every control of the view has a name for VoiceOver

    Examples:
      | view               |
      | preview area       |
      | filmstrip          |
      | Info tab           |
      | icons              |
      | columns            |
      | tags menu          |
      | workspaces         |
      | settings Look      |
      | Open All question  |

  @negative @WRF-R73 @AC_US-6_AC7
  Scenario: Esc removes the ghost files and no file changes
    Given ghost files of a copy stand in the pane, for a test of Esc
    When the user presses Esc on them
    Then the ghost files leave the screen, and nothing on disk has changed

  @negative @NAT-07 @WRF-R50 @AC_US-6_AC16
  Scenario: A source that another program changes before Enter is marked and skipped
    Given ghost files of 11 files are in view
    When another program changes one of the sources before Enter
    Then that ghost file is marked as changed
    And Enter copies the other 10 files and lists the changed one as skipped
