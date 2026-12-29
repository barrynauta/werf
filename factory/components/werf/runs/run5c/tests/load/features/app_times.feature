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

  @WRF-R46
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

  @WRF-R45 @AC_US-24_AC14
  Scenario Outline: The first preview of a <file>
    Given a test folder with a local "<file>"
    When it is selected 20 times, the first one right after the start
    Then 19 of the 20 "previewShown" times are at most 500 ms

    Examples:
      | file                     |
      | photo of 5 MB            |
      | Markdown file of 100 KB  |

  @WRF-R46 @A12 @AC_US-29_AC17
  Scenario Outline: Switch a folder of 10,000 items to <view>
    Given a test folder with a folder of 10,000 items
    When the view is switched to "<view>" 20 times
    Then 19 of the 20 "viewShown" times are at most 500 ms

    Examples:
      | view    |
      | icons   |
      | list    |
      | columns |

  @WRF-R46 @AC_US-30_AC10
  Scenario: Arrange a folder of 20,000 items by date
    Given a test folder with a folder of 20,000 items
    When the folder is arranged by date 20 times
    Then 19 of the 20 "grouped" times are at most 1000 ms

  @WRF-R65 @AC_US-24_AC21
  Scenario: Holding the down arrow in a folder of 1,000 photos
    Given a test folder with a folder of 1,000 photos, and the preview is open
    When the down arrow is held for 5 seconds and let go, 20 times
    Then in all 20 holds the longest "selected" time is at most 200 ms
    And in all 20 holds the "previewShown" time after letting go is at most 500 ms

  @WRF-R46 @AC_US-29_AC19
  Scenario: Scrolling 20,000 photos as icons
    Given a test folder with a folder of 20,000 photos, shown as icons
    When the pane is scrolled from top to bottom 20 times
    Then the longest "scrollGap" time of the 20 scrolls is at most 200 ms
    And the memory of Werf stays below 500 MB

  @WRF-R46 @WRF-R24
  Scenario: Capacity with a stack of 200 and a queue of 2,000 together
    Given a test folder with a folder of 20,000 items, 200 items on the boat and 2,000 runs in the queue
    When the folder is opened and a row is clicked 20 times
    Then 19 of the 20 "folderShown" times are at most 3000 ms
    And 19 of the 20 "selected" times are at most 200 ms

  @NAT-12 @WRF-R74 @AC_US-35_AC19
  Scenario: Compare of two folders of 10,000 items
    Given a test folder with two folders of 10,000 items each, with half of the names the same
    When the two folders are compared 20 times
    Then 19 of the 20 "compared" times are at most 1000 ms

  @NAT-12 @WRF-R46 @AC_US-37_AC15
  Scenario: A zip with 20,000 items shows its first items
    Given a test folder with a zip of 20,000 items
    When the zip is opened in a pane 20 times
    Then 19 of the 20 "zipShown" times are at most 1000 ms
