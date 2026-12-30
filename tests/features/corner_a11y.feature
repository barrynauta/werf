@a11y @ui @NAT-13 @WRF-R45
Feature: Every control of a main view has a name for VoiceOver
  The native counterpart of an axe check (US-14/AC8). Text size, light and dark mode and colour-only marks
  that the tree cannot show are looked at by a person.

  Scenario Outline: The <view> view
    Given Werf shows the <view> view
    Then every control of the view has a name for VoiceOver

    Examples:
      | view             |
      | window           |
      | one bar          |
      | ghost files      |
      | copies and moves |
      | quit question    |
      | recent moves     |
      | delete question  |
      | settings general |
      | settings sidebar |
      | settings lists   |
      | settings keys    |

  Scenario Outline: The <view> of phase 2
    Given the phase 2 view "<view>" is open
    Then every control of the view has a name for VoiceOver

    Examples:
      | view                                            |
      | lower area with a terminal tab and a Claude tab |
      | boat panel                                      |
      | session list                                    |
      | changes                                         |
      | settings Terminal and Claude                    |
      | plan notice                                     |

  # What the accessibility tree cannot show. A person looks at these.
  @manual
  Scenario: Larger text
    Given macOS is set to a larger text size
    Then every text of the window grows with it and nothing is cut off

  @manual
  Scenario: Light and dark mode
    Given macOS is switched between light and dark mode
    Then every text and mark stays readable

  @manual
  Scenario: Nothing is told by colour alone
    Given the active pane, a selection, ghost files, a drop target and a missing place are shown
    Then each of them also has a shape, a word or a weight that tells it
