# Generated from US-55.md by gherkin.py. Do not edit: change the story and run gherkin.py again.
@US-55 @P2
Feature: US-55 [macOS] Paste files and images into a session
  As a user who works with Claude in a tab,
  I want to paste files and images as easily as text,
  so that I can show Claude a screenshot or a document without saving or dragging it first.

  @AC_US-55_AC1 @main @WRF-R119 @WRF-R53
  Scenario: US-55 AC1 (main)
    Given an image on the clipboard, and a Claude session in the tab
    When the user presses Cmd-V
    Then Claude Code gets the key with which it takes the image, and nothing is sent

  @AC_US-55_AC2 @main @WRF-R119 @WRF-R89
  Scenario: US-55 AC2 (main)
    Given two files copied in Finder or in Werf, and a tab that waits at its prompt
    When the user presses Cmd-V
    Then their full paths stand at the prompt, and nothing is sent

  @AC_US-55_AC3 @main @WRF-R119
  Scenario: US-55 AC3 (main)
    Given a copied text that also has a picture of itself
    When the user presses Cmd-V
    Then the text is pasted

  @AC_US-55_AC4 @main @WRF-R119 @WRF-R89
  Scenario: US-55 AC4 (main)
    Given Claude asks a question in the tab, and a file is on the clipboard
    When the user presses Cmd-V
    Then the path is copied, a message says so, and the question is still open

  @AC_US-55_AC5 @main @WRF-R119
  Scenario: US-55 AC5 (main)
    Given an image on the clipboard, and a terminal tab without a Claude session
    When the user presses Cmd-V
    Then nothing is typed, and Werf says that an image can be pasted only where Claude runs
