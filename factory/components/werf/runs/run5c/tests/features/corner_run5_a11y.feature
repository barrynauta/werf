@a11y @ui @NAT-13 @WRF-R45
Feature: Every control of a main view of phase 4 has a name for VoiceOver
  The native counterpart of an axe check, as corner_a11y.feature does for the earlier views.

  Scenario Outline: The <view> view of phase 4
    Given the phase 4 view "<view>" is open
    Then every control of the view has a name for VoiceOver

    Examples:
      | view                       |
      | marks of Compare           |
      | plan of Make the Same      |
      | inside a zip               |
      | column Git with a lens on  |
