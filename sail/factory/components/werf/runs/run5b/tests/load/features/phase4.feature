@load
Feature: Run 5: the data volumes of US-35/AC19 and US-37/AC15 through werfcore-test
  The criteria time the screen (app_times.feature). Here the same volumes go through the core; the times are
  written to reports/load.json. Only the results are asserted: no document gives the test program a time target.

  @WRF-R46 @AC_US-35_AC19
  Scenario: Compare of two folders of 10,000 items with half of the names the same
    Given two folders of 10000 files with half of the names the same
    When the two folders are compared by the test program 5 times
    Then each compare names 5000 items only left and 5000 only right

  @WRF-R46 @AC_US-37_AC15
  Scenario: A zip with 20,000 items is unzipped
    Given a zip with 20000 small items
    When the zip is planned and unzipped once
    Then the new folder holds 20000 files
