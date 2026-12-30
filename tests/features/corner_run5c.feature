Feature: Run 5c: WerfLink speaks only to Werf (security repair, US-44)
  The signed helper of the test build is started as its own program, with WERF_TEST_FOLDER set to a
  folder of this scenario. A program that is not Werf listens at the socket and notes every byte it gets.

  @negative @WRF-R84 @WRF-R52 @AC_US-44_AC5
  Scenario Outline: The hook tells a listener that is not Werf nothing: <event>
    Given a program that is not Werf listens at Werf's socket
    And a text file in the test home
    When the hook of WerfLink reads "<event>"
    Then it ends with code 0 and prints nothing within 1.35 seconds
    And the listener received nothing
    And the text file is unchanged and no copy of it was made

    Examples:
      | event                     |
      | a report before an edit   |
      | a report before a command |
      | a report after an edit    |
      | a permission request      |

  @negative @WRF-R83 @WRF-R52 @AC_US-44_AC6
  Scenario Outline: A tool call goes to no listener that is not Werf: <tool>
    Given a program that is not Werf listens at Werf's socket
    When a session calls the tool "<tool>" of WerfLink
    Then the answer is a refusal because Werf is not running
    And the listener received nothing

    Examples:
      | tool         |
      | look         |
      | open_folder  |
      | add_to_stack |
      | show_plan    |
