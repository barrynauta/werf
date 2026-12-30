Feature: Werf's own data, the clock and working offline

  @NAT-16 @NAT-06 @WRF-R90
  Scenario: The list of recent moves is one JSON value per line
    Given a file was moved
    Then every line of state/moves.jsonl is JSON

  @NAT-06 @FD6
  Scenario: After a recovery no journal is left
    Given a move to another disk was killed halfway
    When recover runs
    Then the exit code is 0
    And there is no journal left

  @NAT-16
  Scenario: data check accepts an empty data folder
    When data check runs
    Then the exit code is 0

  @NAT-16 @negative
  Scenario: A settings file of a newer version is named and not rewritten
    Given a settings file of version 99 with unknown content
    When data check runs and a file is moved
    Then the settings file is byte for byte the same
    And data check names "settings"
    And data check says that the newer file is only read

  @NAT-16 @wip
  Scenario: Unknown fields of a data file are not dropped
    Given a settings file of version 1 with unknown content
    When data check runs and a file is moved
    Then the unknown content is still in the settings file

  @NAT-07 @NAT-06 @negative
  Scenario: A half written settings file does not stop a file operation and is not lost
    Given a half written settings file
    When data check runs and a file is moved
    Then the move succeeded
    And the half written text is still on disk, as the file or set aside

  @NAT-07 @negative
  Scenario: A conflict copy of a sync app is named
    Given a settings file and a conflict copy of it
    When data check runs
    Then data check names "conflicted copy"
    And the conflict copy is unchanged

  @NAT-07 @NAT-06
  Scenario: A half written last line in the list of recent moves does not hide the list
    Given a file was moved
    And another program left a half written line at the end of state/moves.jsonl
    When the list of recent moves is read
    Then the move is in the list

  @NAT-16 @NAT-07
  Scenario: A field that another version added to a move is kept
    Given a file was moved
    And another program added a field to the line in state/moves.jsonl
    When a second file is moved
    Then the added field is still in state/moves.jsonl

  @NAT-09 @WRF-R51 @WRF-R90
  Scenario: The list does not depend on the time zone of the machine
    Given a file was moved at "2027-03-28T00:30:00Z"
    Then the list at "2027-03-29T00:00:00Z" is the same in two time zones

  @NAT-09 @WRF-R90
  Scenario Outline: A move stays 30 days, also across the change to summer time
    Given a file was moved at "2027-03-01T12:00:00Z"
    Then the list at "<now>" has <count> entries
    Examples:
      | now                  | count |
      | 2027-03-30T12:00:00Z | 1     |
      | 2027-03-31T11:30:00Z | 1     |
      | 2027-03-31T12:30:00Z | 0     |
      | 2027-04-02T12:00:00Z | 0     |

  @NAT-08
  Scenario: A copy works with the network switched off
    Given a file "left/a.txt" with "x"
    And a folder "right"
    When a copy of "left/a.txt" to "right" runs with the network denied
    Then "right/a.txt" holds "x"

  @WRF-R90
  Scenario: The state folder is for the user only
    Given a file was moved
    Then the state folder has rights 0700
