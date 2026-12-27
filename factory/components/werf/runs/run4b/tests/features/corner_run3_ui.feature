@ui
Feature: Run 3: the keyboard around a terminal, and decision D27 (NAVIGATION.md section 5)
  These protect against lost files. Step 60 automates them.

  @negative @WRF-R36 @WRF-R05 @AC_US-16_AC14
  Scenario Outline: <key> in a terminal changes no file
    Given a file is selected in the active pane, and the keyboard is in the terminal
    When the user presses "<key>" there
    Then every file is where it was, with its content, and the Trash is empty

    Examples:
      | key            |
      | Cmd-Z          |
      | Cmd-X          |
      | Cmd-D          |
      | Cmd-B          |
      | Cmd-Backspace  |
      | F5             |
      | F6             |
      | Backspace      |

  @WRF-R36 @WRF-R83
  Scenario: A notice that appears does not move the keyboard out of the terminal
    Given the keyboard is in the terminal
    When a session asks to see what the user sees
    Then the keyboard is still in the terminal

  @negative @WRF-R83 @AC_US-20_AC4
  Scenario: Ghost files that the user asked for take the keyboard to the pane, so Enter reaches no shell
    Given the keyboard is in the terminal, and a plan of a session waits
    When the user opens the plan from its notice and presses Enter
    Then the plan runs, and the shell of the terminal got no Enter

  @negative @D27 @WRF-R89 @WRF-R52
  Scenario: A path is in quotes at the prompt, also with a quote in the name
    Given a file whose name holds a space and a single quote, and a terminal at an empty prompt
    When the user drags the file onto the terminal
    Then the path stands at the prompt in single quotes, and no command was run

  @negative @D27 @WRF-R89
  Scenario: A path is not pasted while a program that is not Claude runs in the terminal
    Given a program runs in front of the shell of a terminal tab
    When the user drags a file onto the terminal
    Then the path is copied, a message says so, and the program got nothing

  @negative @D27 @WRF-R82
  Scenario: A session whose permission was taken back stays refused until it ends
    Given the user allowed a session and then took the permission back
    When the session asks again, twice
    Then it gets no name and no path, and no notice offers to allow it

  @negative @WRF-R52 @WRF-R83
  Scenario: A plan that reaches into the folder of Claude Code is refused
    Given a session is allowed
    When the session shows a plan that moves a file into the folder ".claude" of the home folder
    Then the plan is refused, and no notice is shown
