@ui @a11y @D33 @WRF-R56
Feature: Run 6: the new views of plugins have names for every control
  The accessibility tree is what a screen reader reads. Text size, light and dark, and whether a state is
  shown by colour alone cannot be read from the tree (see COVERAGE.md).

  @AC_US-51_AC7
  Scenario: The Plugins tab
    Given a waiting plugin that asks for contents, with a long text of its own
    When the user looks at the Plugins tab
    Then every control of this view has a name

  @AC_US-51_AC7
  Scenario: The approval screen (D18)
    Given a waiting plugin that asks for contents, with a long text of its own
    When the user looks at the approval screen
    Then every control of this view has a name
