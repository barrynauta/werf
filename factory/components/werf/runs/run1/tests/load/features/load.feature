@NAT-12 @Q1 @WRF-R45
Feature: Times of run 1 (decision Q1)
  The plan with ghost files, start of the program included, 95 percent of 20 runs.

  Scenario Outline: Plan with ghost files for <count> items
    Given <count> made-up files of 1 KB with one name clash in the target
    When the plan is made 20 times
    Then ghost files are needed and every plan lists <count> steps
    And 19 of the 20 runs take at most <limit> ms

    Examples:
      | count | limit |
      | 10    | 300   |
      | 2000  | 2000  |
