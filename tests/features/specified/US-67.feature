# Generated from US-67.md. Do not edit: change the story and run gherkin.py again.
@US-67 @P2
Feature: US-67 [macOS] See where a download came from
  As a user who downloads many files,
  I want to see, sort, filter and group by the site that a file came from,
  so that I find the invoice of one shop without opening files.

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-67_AC1 @main @WRF-R130 @WRF-R60
  Scenario: US-67 AC1 (main)
    Given a file that was downloaded from a page of example.org
    When the user switches the column Came From on
    Then it says example.org for that file

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-67_AC2 @main @WRF-R130
  Scenario: US-67 AC2 (main)
    Given an attachment that came from ada@example.org
    When the user switches the column Came From on
    Then it says ada@example.org

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-67_AC3 @main @WRF-R130 @WRF-R34
  Scenario: US-67 AC3 (main)
    Given two invoices from two shops
    When the user types "invoice" and the name of one shop as the filter
    Then only the invoice of that shop is in the list

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-67_AC4 @main @WRF-R130 @WRF-R68
  Scenario: US-67 AC4 (main)
    Given files from three sites and files without a source
    When the user arranges by Came From
    Then each site has its own group, and the files without a source stand last

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-67_AC5 @corner @WRF-R130 @WRF-R19
  Scenario: US-67 AC5 (corner)
    Given a download that is only online
    When the user switches the column Came From on
    Then nothing is downloaded

  # no steps yet: see the unit tests
  @wip @ui
  @AC_US-67_AC6 @corner @WRF-R130
  Scenario: US-67 AC6 (corner)
    Given a file whose note cannot be read as a list
    When the user opens the folder
    Then the folder opens as usual, and that file has no source
