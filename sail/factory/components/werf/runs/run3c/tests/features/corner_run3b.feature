@ui
Feature: Run 3b: earlier versions survive a damaged list, and a paste never runs by itself

  @corner @negative @NAT-16 @OWT-A10 @WRF-R27
  Scenario Outline: The earlier versions stay when the list of changes has <damage>
    Given a session changed 2 files, and Werf was closed
    And the list of changes has <damage>
    When Werf starts again
    Then the earlier versions of both files are still there

    Examples:
      | damage                    |
      | a line cut off at the end |
      | no right to be read       |

  @corner @negative @NAT-18 @WRF-R89
  Scenario: Pasted text with a hidden end mark runs no command
    Given a terminal at an empty prompt, and text on the clipboard that ends the paste early and then holds a command
    When the user pastes in the terminal
    Then the text stands at the prompt, and the command was not run
