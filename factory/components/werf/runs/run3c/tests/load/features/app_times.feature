@ui @NAT-12 @Q2 @WRF-R45
Feature: Times of the app in run 2 (decision Q2)
  From the time lines of ARCHITECTURE 5.9, 95 percent of 20 runs. In the virtual Mac
  they are an indication; the Mac of the owner decides. run.sh ui runs them.

  Scenario: Launch to usable
    Given a test folder whose two panes hold 1,000 items each
    When the app is started 20 times
    Then 19 of the 20 "ready" times are at most 2000 ms

  Scenario: Open a folder of 10,000 items
    Given a test folder with a folder of 10,000 items
    When the folder is opened 20 times
    Then 19 of the 20 "folderShown" times are at most 1000 ms

  Scenario: The one bar filters 20,000 items
    Given a test folder with a folder of 20,000 items
    When one letter is typed in the one bar 20 times
    Then 19 of the 20 "barShown" times are at most 100 ms
    And 19 of the 20 "filterShown" times are at most 200 ms

  Scenario Outline: Ghost files in the app for <count> items
    Given a test folder with <count> files and one name clash in the target
    When a copy of them is asked for 20 times
    Then 19 of the 20 "ghostsShown" times are at most <limit> ms

    Examples:
      | count | limit |
      | 10    | 300   |
      | 2000  | 2000  |

  @WRF-R46
  Scenario: Capacity of 20,000 items with a queue of 2,000
    Given a test folder with a folder of 20,000 items and 2,000 runs in the queue
    When the folder is opened and a row is clicked 20 times
    Then 19 of the 20 "folderShown" times are at most 3000 ms
    And 19 of the 20 "selected" times are at most 200 ms

  @WRF-R46
  Scenario: A folder of 100,000 items does not crash the app
    Given a test folder with a folder of 100,000 items
    When the folder is opened
    Then all 100,000 items are in the pane and the app still answers

  @WRF-R46 @WRF-R24 @AC_US-15_AC20
  Scenario: Capacity with a stack of 200
    Given a test folder with a folder of 20,000 items and 200 items on the boat
    When the folder is opened and a row is clicked 20 times
    Then 19 of the 20 "folderShown" times are at most 3000 ms
    And 19 of the 20 "selected" times are at most 200 ms

  @WRF-R84 @AC_US-21_AC23
  Scenario: The delay Werf adds before a command of Claude
    Given a session in a folder of 20,000 items, with the stand-in for Claude Code
    When the hook before a command is timed 20 times
    Then 19 of the 20 delays are at most 1000 ms, and none is above 2000 ms
