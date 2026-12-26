Feature: Run 2b: one damaged journal does not stop the recovery of the others

  @corner @NAT-16 @WRF-R50
  Scenario Outline: A damaged journal is set aside and the other runs are recovered
    Given a move of 2 files and a copy of 2 files that were both killed halfway
    And the journal of the move is damaged by "<damage>"
    When recover runs
    Then the copy is recovered and leaves no temporary file
    And no file of the move is lost
    And the damaged journal is kept under another name
    And a second recovery has nothing to do

    Examples:
      | damage             |
      | a cut line inside  |
      | a newer version    |
      | an unreadable head |
