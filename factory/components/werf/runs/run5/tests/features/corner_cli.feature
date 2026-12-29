Feature: Contract of the test program (ARCHITECTURE 5.8)

  @NAT-15 @FD1
  Scenario Outline: --help works on every command
    When the program is asked for help with "<command>"
    Then the help is printed and the exit code is 0
    Examples:
      | command        |
      | plan           |
      | run            |
      | recover        |
      | session        |
      | moves list     |
      | moves put-back |
      | moves clear    |
      | trash list     |
      | trash empty    |
      | data check     |

  @NAT-15 @FD1
  Scenario: A plan has the named fields and changes nothing
    Given a file "left/a.txt" with "new"
    And a file "right/a.txt" with "old"
    When a "copy" of "left/a.txt" to "right" is planned
    Then the plan has the fields of the architecture
    And no file has changed

  @NAT-15 @FD1
  Scenario: A result has the named fields
    Given a file "left/a.txt" with "new"
    And a folder "right"
    When a "copy" of "left/a.txt" to "right" is planned and run
    Then the exit code is 0
    And the result has the fields of the architecture

  @NAT-15 @negative @FD12
  Scenario Outline: Wrong use ends with 2 and says so on stderr
    Given a file "left/a.txt" with "new"
    When the program is called with "<arguments>"
    Then the exit code is 2
    And something is written to stderr
    And no file has changed
    Examples:
      | arguments                     |
      | no-such-command               |
      | recover --no-such-option      |
      | run                           |
      | plan                          |

  @NAT-15 @NAT-18 @negative
  Scenario: A request that is not JSON is turned down without a change
    Given a file "left/a.txt" with "new"
    And a file "bad.json" with "{ not json"
    When the program is called with "plan bad.json"
    Then the command is turned down
    And something is written to stderr
    And no file has changed

  @negative @FD12 @NAT-15
  Scenario Outline: Paths outside the folder of --root are refused
    Given a file "left/a.txt" with "new"
    And a file outside the root
    When a "<action>" of "<item>" to "<to>" is planned and run
    Then the command is turned down
    And something is written to stderr
    And no file has changed
    And the file outside the root is untouched
    Examples:
      | action | item                 | to        |
      | copy   | left/a.txt           | ../outside |
      | move   | ../outside/secret    | left      |
      | trash  | ../outside/secret    |           |
      | copy   | /etc/hosts           | left      |

  @FD3 @E2
  Scenario: The calls of a trace are numbered from 1 and have the named kinds
    Given a disk "usb"
    And a large file "left/big.bin" of 4 MB
    When a "copy" of "left/big.bin" to "usb" is run with a trace
    Then the exit code is 0
    And the trace numbers its calls from 1 without a gap
    And every call of the trace has a known name
    And the trace has a "copy" call with the number of bytes

  @FD9
  Scenario: On one APFS disk a copy is a clone
    Given a large file "left/big.bin" of 4 MB
    And a folder "right"
    When a "copy" of "left/big.bin" to "right" is run with a trace
    Then the exit code is 0
    And the trace has a "clone" call and no "copy" call

  @FD3 @negative
  Scenario: A point that does not exist is wrong use and nothing runs
    Given a file "left/a.txt" with "new"
    And a folder "right"
    When a "copy" of "left/a.txt" to "right" is run with --stop-after "9999"
    Then the exit code is 2
    And no file has changed

  @FD3 @NAT-06
  Scenario: A stop before the first call leaves everything as it was
    Given a file "left/a.txt" with "new"
    And a folder "right"
    When a "move" of "left/a.txt" to "right" is run with --stop-after "0"
    Then the program was killed
    When recover runs
    Then the exit code is 0
    And "left/a.txt" holds "new"
    And "right/a.txt" does not exist

  @FD3
  Scenario: Recovery with nothing to do changes nothing
    Given a file "left/a.txt" with "new"
    When recover runs
    Then the exit code is 0
    And no file has changed
