Feature: Run 3: the helper WerfLink, the plugin and the built apps (no window needed)
  WerfLink of the test build is started as its own program, with WERF_TEST_FOLDER set to a
  folder of this scenario (ARCHITECTURE 5.9). The app is never started. The release helper
  is never started.

  @negative @NAT-18 @WRF-R83 @AC_US-20_AC13
  Scenario Outline: The hook ends quietly without Werf, whatever it reads
    Given Werf is not running
    And a text file in the test home
    When the hook of WerfLink reads "<input>"
    Then it ends with code 0 and prints nothing
    And the text file is unchanged and no copy of it was made

    Examples:
      | input                        |
      | a report before an edit      |
      | a report before a command    |
      | a permission request         |
      | a report with unknown fields |
      | an unknown event             |
      | text that is not JSON        |
      | nothing                      |

  @negative @NAT-18 @WRF-R84 @AC_US-21_AC18
  Scenario Outline: A Werf that hangs does not hold up <event>
    Given Werf does not answer
    And a text file in the test home
    When the hook of WerfLink reads "<event>"
    Then it ends with code 0 and prints nothing within <limit> seconds
    And the text file is unchanged and no copy of it was made

    Examples:
      | event                     | limit |
      | a report before a command | 2.5   |
      | a report after an edit    | 2.5   |
      | the end of a session      | 1.5   |

  @WRF-R83 @AC_US-20_AC11
  Scenario: WerfLink offers exactly the seven tools
    Given Werf is not running
    When a session asks WerfLink for its list of tools
    Then the list is exactly "look, open_folder, select_items, set_view, add_to_stack, show_plan, plan_result"

  @negative @WRF-R83 @NAT-18 @AC_US-20_AC11
  Scenario: A tool that is not one of the seven gets a refusal, not a protocol error
    Given Werf is not running
    When a session calls the tool "empty_trash" of WerfLink
    Then the answer is a refusal with one of the texts "ans.noTool, ans.notRunning"

  @negative @WRF-R83 @NAT-18 @AC_US-20_AC13 @AC_US-20_AC11
  Scenario Outline: The tool "<tool>" is refused while Werf is not running
    Given Werf is not running
    When a session calls the tool "<tool>" of WerfLink
    Then the answer is a refusal, for a bad request or because Werf is not running
    And Werf was not started

    Examples:
      | tool          |
      | open_folder   |
      | add_to_stack  |
      | show_plan     |

  @WRF-R82 @D27
  Scenario Outline: The <app> app holds the helper, signed
    Given the two built apps
    Then "Contents/Helpers/WerfLink" of the <app> app is a program with a valid signature

    Examples:
      | app     |
      | test    |
      | release |

  @WRF-R82 @D27
  Scenario Outline: The <app> app holds the plugin for Claude Code
    Given the two built apps
    Then the <app> app has a marketplace "werf" with the plugin "werf"
    And its hooks report the events of ARCHITECTURE 5.5 and call WerfLink without a shell
    And its MCP server is WerfLink

    Examples:
      | app     |
      | test    |
      | release |

  @E3 @D25 @OWT-A02 @negative
  Scenario: The release app holds nothing of the test build of phase 2
    Given the two built apps
    Then the release app holds none of the names of phase 2 of the test build

  @D24 @AC_US-22_AC8
  Scenario: Both apps carry the new icon
    Given the two built apps
    Then the icon of both apps is the icon of decision D24

  @NAT-16 @WRF-R48 @AC_US-22_AC10 @negative
  Scenario: data check names a stack file of a newer version and does not write it
    Given a stack file of version 99
    When data check runs
    Then the stack file is byte for byte the same
    And the report names the stack file and says that it is newer, read only or of an unsupported version

  @NAT-16 @NAT-07 @negative @WRF-R82
  Scenario: data check names a permissions file that is half written and does not throw it away
    Given a half written permissions file
    When data check runs
    Then the half written permissions file is set aside as a ".broken-" file or kept
    And no allowance of the half written file is in force
    And the report names the permissions file
