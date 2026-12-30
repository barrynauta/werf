Feature: Run 4: the data files of phase 3, seen through werfcore-test (no window needed)
  The new screens have no command in 5.8. What is left for the test program is the data folder (5.3)
  and the version that every state file holds (open point P4 of the design review of run 3).

  @NAT-16 @WRF-R38 @D30
  Scenario: data check accepts the files of phase 3 and changes none of them
    Given a data folder with workspaces, folder views and the new settings of phase 3
    When data check runs
    Then the exit code is 0
    And every file of the data folder is byte for byte the same
    And the report says of no file that it is newer or broken

  @NAT-16 @WRF-R48 @AC_US-33_AC9
  Scenario: data check accepts the files of the version before and changes none of them
    Given a data folder as run 3b wrote it
    When data check runs
    Then the exit code is 0
    And every file of the data folder is byte for byte the same
    And the report says of no file that it is newer or broken

  @negative @NAT-16 @WRF-R38 @D30
  Scenario Outline: A <file> of a newer version is named and not rewritten
    Given a "<file>" file of version 99
    When data check runs and a file is moved
    Then the "<file>" file is byte for byte as it was
    And the report names the "<file>" file as newer, unlike the same file of version 1

    Examples:
      | file       |
      | workspaces |
      | folders    |

  @negative @NAT-06 @NAT-07 @WRF-R38
  Scenario: A half written workspaces file is not lost
    Given a half written workspaces file
    When data check runs and a file is moved
    Then the move succeeded
    And the half written workspaces text is still on disk, as the file or set aside
    And the report names the workspaces file as broken

  @negative @NAT-07 @WRF-R38
  Scenario: A conflict copy of the workspaces is left as it is
    Given a workspaces file and a conflict copy of it
    When data check runs
    Then every file of the data folder is byte for byte the same
    And the report names the conflict copy

  @NAT-16 @P4
  Scenario: The list of recent moves holds a version
    Given a file was moved
    Then every line of state/moves.jsonl is JSON
    And state/moves.jsonl holds a version number

  # SR-23: not run. No document says that moves.jsonl is one of the three state files that had no version
  # (D29, P4); when the decisions name them, remove @wip.
  @wip @NAT-16 @P4 @WRF-R90
  Scenario: A list of recent moves from the version before is still read
    Given a file was moved
    And state/moves.jsonl is written as the version before wrote it, without a version
    When the list of recent moves is read
    Then the move is in the list
