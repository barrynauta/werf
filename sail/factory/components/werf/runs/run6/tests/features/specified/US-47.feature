# Generated from US-47.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-47 @P1
Feature: US-47 [macOS] Switch plugins off, and stop one that goes wrong
  As a user,
  I want to switch any plugin off at once, and to have Werf stop a plugin that crashes, hangs or grows,
  so that a bad plugin costs me a message and nothing more.

  @ui @D33
  @AC_US-47_AC1 @main @WRF-R105
  Scenario: US-47 AC1 (main)
    Given an approved plugin with an action and a column is on, and its process runs
    When the user switches it off in the Plugins tab
    Then its action and its column are gone, and its process ends

  @ui @D33
  @AC_US-47_AC2 @main @WRF-R105
  Scenario: US-47 AC2 (main)
    Given three plugins are on
    When the user switches off "Use plugins"
    Then no plugin starts and their parts are gone; switched on again with a real click, each plugin is as it was

  @ui @D33
  @AC_US-47_AC3 @main @WRF-R105
  Scenario: US-47 AC3 (main)
    Given a plugin is off
    When a program sends the click on its switch
    Then it is refused with the reason, and the plugin stays off; switching off with a sent click works

  @ui @D33
  @AC_US-47_AC4 @main @WRF-R105 @WRF-R103
  Scenario: US-47 AC4 (main)
    Given an approved plugin
    When the user picks Take Back Yes
    Then it waits for a yes again, and nothing of it is shown

  @ui @D33
  @AC_US-47_AC5 @main @WRF-R113 @FLOW.20
  Scenario: US-47 AC5 (main)
    Given an action plugin that crashes during its call
    When the user runs the action
    Then Werf says that the plugin stopped, no ghost files appear, nothing in the panes changes, and no process of it is left

  @ui @D33
  @AC_US-47_AC6 @main @WRF-R113
  Scenario: US-47 AC6 (main)
    Given an action plugin that never answers
    When 60 seconds pass after the user ran it
    Then Werf ends the process and says that it gave no answer in time; meanwhile a click on a file shows its selection within 200 ms

  @ui @D33
  @AC_US-47_AC7 @main @WRF-R113
  Scenario: US-47 AC7 (main)
    Given an action plugin that answers with more than 4 MB
    When the user runs it
    Then the process ends, Werf names the fault, and nothing is shown

  @D33 @NAT-18 @negative
  @AC_US-47_AC8 @main @WRF-R113
  Scenario: US-47 AC8 (main)
    Given a column plugin that answers with a text where its manifest says number, or an action plugin that answers with a step "deleteNow"
    When Werf gets the answer
    Then the answer is refused as a whole, nothing is shown, and it counts as a fault

  @ui @D33
  @AC_US-47_AC9 @main @WRF-R113 @WRF-R29
  Scenario: US-47 AC9 (main)
    Given a plugin that grows 50 MB a second
    When its memory passes 300 MB
    Then Werf ends it within 5 seconds and names the fault, and a click on a file shows its selection within 200 ms the whole time

  @ui @D33
  @AC_US-47_AC10 @main @WRF-R113 @FLOW.20
  Scenario: US-47 AC10 (main)
    Given a plugin had two faults in the last 10 minutes
    When it has a third
    Then it is suspended: its parts are gone, and a notice names it and the last fault, with Switch On Again

  @ui @D33
  @AC_US-47_AC11 @main @WRF-R113
  Scenario: US-47 AC11 (main)
    Given a suspended plugin
    When the user clicks Switch On Again
    Then it is on again with no faults counted, and its action works

  @D33
  @AC_US-47_AC12 @corner @WRF-R113
  Scenario: US-47 AC12 (corner)
    Given a plugin had two faults, and 10 minutes pass
    When it has one more
    Then it is not suspended

  @D33 @negative
  @AC_US-47_AC13 @corner @WRF-R113
  Scenario: US-47 AC13 (corner)
    Given a plugin is suspended
    When Werf quits and starts again
    Then it is still suspended, and nothing of it starts

  @ui @D33
  @AC_US-47_AC14 @main @WRF-R113 @FLOW.20
  Scenario: US-47 AC14 (main)
    Given an action plugin is on, and the user selects 5,001 items
    When the user picks its action
    Then nothing is sent and nothing starts, and Werf says that it takes at most 5,000 items

  @ui @D33
  @AC_US-47_AC15 @main @WRF-R114 @WRF-R58
  Scenario: US-47 AC15 (main)
    Given the faults of this story have happened, with files that have odd names
    When the user opens the log
    Then each call and each fault has a line with the plugin, the kind, the number of items, the time and the code, and no name, path or contents

  @D33
  @AC_US-47_AC16 @corner @WRF-R100
  Scenario: US-47 AC16 (corner)
    Given a plugin that asks Werf for a model or for its folders before it answers
    When the user runs its action
    Then Werf answers "method not found" to each request, nothing else happens, and the plugin's own answer is used as usual

  @D33
  @AC_US-47_AC17 @corner @WRF-R100
  Scenario: US-47 AC17 (corner)
    Given a plugin that lists one more tool than its manifest names
    When the user uses all of its parts
    Then that tool is never called

  @D33
  @AC_US-47_AC18 @main @WRF-R113
  Scenario: US-47 AC18 (main)
    Given a plugin that writes 100 MB a second into its own data folder
    When its data folder passes 1 GB
    Then Werf ends it within 5 seconds, names the fault, and the plugin does not start again while its data folder is above the limit

  @ui @D33
  @AC_US-47_AC19 @corner @WRF-R113 @WRF-R105
  Scenario: US-47 AC19 (corner)
    Given an open plugin that starts a copy of itself that keeps running
    When its process ends after 30 seconds without a call
    Then no process of its group is left, and its copy writes no more marks
