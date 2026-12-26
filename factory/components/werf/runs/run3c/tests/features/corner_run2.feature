Feature: Run 2: decision D22 and the built apps

  @D22 @FD13 @WRF-R32
  Scenario: Undo of a merge brings back nested removed folders with tags and dates
    Given a merge by a move removed a tagged folder of last year that held another one
    When the user presses Cmd-Z
    Then both removed folders are back with their tags and modification dates

  @D22 @FD13 @WRF-R90
  Scenario: The undo of a copy has its own entry in the list of recent moves
    Given the user copied a file and pressed Cmd-Z
    When the user opens the list of recent moves
    Then the list has the copy and the undo, each with its time

  @D22 @FD4 @WRF-R10
  Scenario: The helper file of exFAT is not an item of the Trash
    Given a disk "stick" in exFAT
    And a tagged file "stick/photo.jpg"
    When a "trash" of "stick/photo.jpg" to "" is planned and run
    And the Trash is listed
    Then the Trash list names "photo.jpg" and no helper file of it

  @D22 @WRF-R10
  Scenario: The helper file of exFAT is not an item of a merge
    Given a disk "stick" in exFAT
    And a tagged file "stick/d/photo.jpg"
    And a file "right/d/other.txt" with "x"
    When a "copy" of "stick/d" to "right" is planned and run with "merge"
    Then no item of the plan or the result is a helper file, and "right/d/photo.jpg" keeps its tag

  @E3 @OWT-A02 @negative
  Scenario: The release app holds nothing of the test build
    Given the two built apps
    Then the release app holds none of the names of the test build

  @E3
  Scenario: The test app has its own bundle id
    Given the two built apps
    Then the test app has the bundle id "be.nauta.werf.test" and the release app another one

  @D1 @E3
  Scenario: The apps run outside the sandbox with the hardened runtime
    Given the two built apps
    Then both apps use the hardened runtime and are outside the App Sandbox
