# Generated from US-16.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-16 @P1
Feature: US-16 [macOS] A terminal under the panes
  As a user,
  I want a terminal in the window that goes along with the folder I look at,
  so that I can type a command where my files are, without another app and without `cd`.

  @ui
  @AC_US-16_AC1 @main @WRF-R03 @WRF-R61
  Scenario: US-16 AC1 (main)
    Given Werf runs for the first time
    When the user looks at the window
    Then there is no lower area

  @ui @D25
  @AC_US-16_AC2 @main @WRF-R13 @WRF-R63
  Scenario: US-16 AC2 (main)
    Given the lower area is hidden, and a folder is open in the active pane
    When the user presses Cmd-J
    Then the lower area opens with a terminal on the left, with the user's own shell in that folder

  @ui
  @AC_US-16_AC3 @main @WRF-R14 @FLOW.05
  Scenario: US-16 AC3 (main)
    Given a terminal waits at an empty prompt
    When the user opens another folder in the active pane
    Then `pwd` in the terminal gives that folder

  @ui
  @AC_US-16_AC4 @main @WRF-R14 @FLOW.05
  Scenario: US-16 AC4 (main)
    Given a command runs in the terminal
    When the user opens another folder in the active pane
    Then nothing is typed into the command
    And the terminal is in the new folder when the prompt is back

  @ui
  @AC_US-16_AC5 @main @WRF-R14
  Scenario: US-16 AC5 (main)
    Given the user has typed half a command and not pressed Enter
    When the user opens another folder in the active pane
    Then the typed text is unchanged, and the terminal stays in its folder

  @ui
  @AC_US-16_AC6 @main @WRF-R14
  Scenario: US-16 AC6 (main)
    Given a terminal tab is set to stay in its folder
    When the user opens another folder in the active pane
    Then `pwd` in that terminal gives the old folder

  @ui
  @AC_US-16_AC7 @main @WRF-R03
  Scenario: US-16 AC7 (main)
    Given one terminal tab is open
    When the user opens a second terminal tab
    Then both tabs have a shell of their own, and a command in the first one goes on

  @ui @D25
  @AC_US-16_AC8 @main @WRF-R63
  Scenario: US-16 AC8 (main)
    Given the lower area has one half
    When the user splits it
    Then there are two halves side by side, each with its own tabs

  @ui
  @AC_US-16_AC9 @main @WRF-R37
  Scenario: US-16 AC9 (main)
    Given two terminal tabs are open in two folders, and nothing runs in them
    When the user quits Werf and opens it again
    Then there are two terminal tabs with a new shell in the same two folders

  @ui
  @AC_US-16_AC10 @main @WRF-R30 @FLOW.05
  Scenario: US-16 AC10 (main)
    Given a program runs in a terminal tab
    When the user quits Werf
    Then one question names the program and its tab, and Cancel leaves the program running

  @ui
  @AC_US-16_AC11 @main @WRF-R30
  Scenario: US-16 AC11 (main)
    Given a program runs in a terminal tab
    When the user closes the window
    Then the program goes on, and it is there when the window comes back

  @ui
  @AC_US-16_AC12 @main @WRF-R16 @FLOW.05
  Scenario: US-16 AC12 (main)
    Given Warp is chosen as the external terminal
    When the user picks "Open in Warp" on a folder
    Then Warp comes to the front at that folder

  @ui @negative
  @AC_US-16_AC13 @main @WRF-R16 @FLOW.05
  Scenario: US-16 AC13 (main)
    Given the chosen external terminal is not installed
    When the user picks "Open in" on a folder
    Then Werf says so and offers a terminal that is installed

  @ui
  @AC_US-16_AC14 @main @WRF-R05 @WRF-R36
  Scenario: US-16 AC14 (main)
    Given the keyboard is in the terminal
    When the user presses Tab
    Then the shell gets the Tab, and the active pane does not change

  @ui
  @AC_US-16_AC15 @corner @WRF-R30
  Scenario: US-16 AC15 (corner)
    Given a program runs in a terminal tab
    When the user closes that tab
    Then Werf names the program and asks before it ends it

  @ui
  @AC_US-16_AC16 @corner @WRF-R14 @WRF-R52
  Scenario: US-16 AC16 (corner)
    Given a folder has a name that holds a command, such as `$(touch x)`
    When the user opens it in the active pane while the terminal waits
    Then the terminal is in that folder, and no command was run

  @ui @wip @manual @negative
  @AC_US-16_AC17 @corner @WRF-R52
  Scenario: US-16 AC17 (corner)
    Given Werf has Full Disk Access, and the setting that gives it to terminal programs is off
    When the user reads a file in the terminal that needs that access
    Then macOS refuses it, as in a terminal without that access

  @ui @negative
  @AC_US-16_AC18 @corner @WRF-R14
  Scenario: US-16 AC18 (corner)
    Given the user's shell is not zsh
    When the user opens a terminal tab
    Then the shell works, and a quiet line says that it does not follow the folder

  @ui
  @AC_US-16_AC19 @corner @WRF-R13
  Scenario: US-16 AC19 (corner)
    Given a program has written the numbers 1 to 200,000 in a terminal tab, one per line
    When the user scrolls to the top
    Then the first full line there is a number from 189,900 to 190,100

  @ui
  @AC_US-16_AC20 @main @WRF-R61 @WRF-R92 @FLOW.02
  Scenario: US-16 AC20 (main)
    Given the lower area is shown, with a program that runs in its terminal
    When the user clicks the button for the lower area in the toolbar
    Then the area is hidden, the button shows that it is off
    And the program goes on

  @ui
  @AC_US-16_AC21 @main @WRF-R92 @WRF-R37
  Scenario: US-16 AC21 (main)
    Given the user made the lower area higher and its left half wider
    When the user quits Werf and opens it again
    Then the lower area is there with the same height and halves

  @ui
  @AC_US-16_AC22 @main @WRF-R92
  Scenario: US-16 AC22 (main)
    Given the lower area has another height than at the first start
    When the user double clicks its top edge
    Then it has the height of the first start

  @ui
  @AC_US-16_AC23 @main @WRF-R36
  Scenario: US-16 AC23 (main)
    Given the keyboard is in the terminal
    When the user presses the key for the previous area
    Then the active pane or the area before the terminal has the keyboard, and the shell got nothing

  @ui
  @AC_US-16_AC24 @main @WRF-R30
  Scenario: US-16 AC24 (main)
    Given a program runs in a terminal tab, and the quit question is shown
    When the user picks "Quit Now"
    Then the program and Werf have ended within 10 seconds

  @ui @wip @manual
  @AC_US-16_AC25 @corner @WRF-R44 @WRF-R52
  Scenario: US-16 AC25 (corner)
    Given the setting that gives terminal programs Werf's Full Disk Access is off
    When the user switches it on with a real click and opens a new terminal tab
    Then a program in that tab can read a file that needs that access
