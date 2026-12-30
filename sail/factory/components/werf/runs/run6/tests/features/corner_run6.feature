@D33
Feature: Run 6: the plugin host through werfcore-test (ARCHITECTURE 5.8, 5.10, 6.14)
  Plugins are put into <root>/state/plugins by hand. The made-up plugin of 5.9 belongs to the suite.
  Nothing here starts the app, the real qmd or anything outside the scenario's own folder.

  # ---- the command group -------------------------------------------------------
  @NAT-15
  Scenario: The command group plugin has help
    When the command "plugin --help" is run
    Then the usage is printed

  @NAT-15 @negative
  Scenario Outline: Wrong use of plugin: <line>
    When the command "plugin <line>" is run
    Then it ends with code 2 and names the fault on stderr

    Examples:
      | line    |
      | nothing |
      | approve |
      | call    |

  @NAT-15
  Scenario: An empty plugins folder is listed without a question
    When the command "plugin list" is run
    Then it ends with code 0

  # ---- reading the folder ------------------------------------------------------
  @AC_US-46_AC2 @AC_US-46_AC19 @WRF-R102 @WRF-R104 @NAT-18 @negative
  Scenario Outline: A plugin folder with <what> is broken and never starts
    Given a plugin folder with <what>
    Then it is listed as broken with that reason, and no call starts it

    Examples:
      | what                                |
      | no manifest                         |
      | a manifest that is not JSON         |
      | another format                      |
      | a newer version                     |
      | a missing program                   |
      | a program outside the folder        |
      | a program that is a link leading out |
      | no kinds                            |
      | eleven kinds                        |
      | the same kind name twice            |
      | an id that is not the folder name   |
      | a long name                         |
      | an about of 301 characters          |
      | a text for arguments                |
      | a runtime outside its folder        |
      | the home folder as runtime folder   |
      | a runtime folder that holds Werf's folders |
      | a runtime folder at the top of a disk |
      | a plugin version of 21 characters   |
      | a title of 41 characters            |
      | writes in a contained plugin        |
      | writes in ~/.claude                 |
      | writes at the top of a disk         |
      | writes in the state folder          |
      | writes of a relative folder         |
      | eleven folders to write in          |

  @AC_US-46_AC14 @WRF-R102 @WRF-R104
  Scenario: A manifest without a level is contained, and the list names kinds and fingerprints
    Given the made-up plugin "madeup" is installed
    Then the plugin "madeup" is "waiting"
    And the list entry of "madeup" names the level "contained", its kinds and the fingerprints of its files

  # ---- the yes -----------------------------------------------------------------
  @AC_US-46_AC7 @WRF-R103 @negative
  Scenario: A waiting plugin does not start
    Given the made-up plugin "madeup" is installed
    When "madeup" is called with a text file
    Then the call is refused and the plugin did not start

  @WRF-R103 @NAT-16
  Scenario: A yes is stored in the grammar of 5.3
    Given the made-up plugin "madeup" is approved
    Then plugins.json holds the yes of "madeup" in the grammar of 5.3, with the fingerprints of its files

  @AC_US-47_AC1 @AC_US-47_AC3 @WRF-R105
  Scenario: A plugin that is off does not start, and works again when it is on
    Given the made-up plugin "madeup" is approved
    When the command "plugin off madeup" is run
    Then the plugin "madeup" is "off"
    When "madeup" is called with a text file
    Then the call is refused and the plugin did not start
    When the command "plugin on madeup" is run
    And "madeup" is called with a text file
    Then the call is answered

  @AC_US-47_AC4 @WRF-R105 @WRF-R103
  Scenario: Taking the yes back removes the entry
    Given the made-up plugin "madeup" is approved
    When the command "plugin take-back madeup" is run
    Then the plugin "madeup" is "waiting"
    And the plugin "madeup" has no entry in plugins.json
    When "madeup" is called with a text file
    Then the call is refused and the plugin did not start

  @AC_US-46_AC9 @AC_US-46_AC16 @WRF-R103 @negative
  Scenario: One changed byte of the program ends the yes
    Given the made-up plugin "madeup" is approved
    And one byte of the program of "madeup" changes
    When "madeup" is called with a text file
    Then the call is refused with "pluginChanged" and the plugin did not start
    And the plugin "madeup" is "changed"
    When the command "plugin approve madeup" is run
    And "madeup" is called with a text file
    Then the call is answered

  @AC_US-46_AC11 @WRF-R102
  Scenario: A removed plugin is gone, and waits when it comes back
    Given the made-up plugin "madeup" is approved
    When the folder of "madeup" is removed by hand
    Then "madeup" is not listed
    When the folder of "madeup" comes back
    Then the plugin "madeup" is "waiting"

  @AC_US-46_AC18 @WRF-R103 @negative
  Scenario: A runtime that says another version ends the yes
    Given an approved open plugin with a runtime of its own
    When only the version that the runtime prints changes
    And "madeup" is called with a text file
    Then the call is refused with "pluginChanged" and the plugin did not start

  @AC_US-46_AC18 @WRF-R103 @negative
  Scenario: A runtime whose bytes change, with the same version, ends the yes
    Given an approved open plugin with a runtime of its own
    When only the bytes of the runtime program change
    And "madeup" is called with a text file
    Then the call is refused with "pluginChanged" and the plugin did not start

  @AC_US-46_AC20 @WRF-R103 @NAT-16 @negative
  Scenario Outline: With <file> no plugin runs
    Given the made-up plugin "madeup" is approved
    And plugins.json is replaced by <file>
    When "madeup" is called with a text file
    Then the call is refused and the plugin did not start

    Examples:
      | file        |
      | half a file |

  @WRF-R103 @NAT-16 @negative
  Scenario: A plugins.json of a newer version is read only
    Given the made-up plugin "madeup" is approved
    And plugins.json is replaced by a file of version 99
    When the command "plugin off madeup" is run
    Then a newer plugins.json is not written over

  # ---- what a plugin is given ---------------------------------------------------
  @WRF-R100 @WRF-R104
  Scenario: A plugin gets a small environment and absolute paths
    Given the made-up plugin "madeup" is approved with the arguments "--log-calls"
    When "madeup" is called with a text file
    Then the call is answered
    And the environment of the plugin holds only what 6.14 names
    And the paths it got are absolute and each item has a name, size, date and kind

  @WRF-R104
  Scenario: An open plugin gets the user's home as HOME
    Given an approved open plugin with a runtime of its own
    When "madeup" is called with a text file
    Then the call is answered
    And the HOME of the plugin is the user's home

  @WRF-R100
  Scenario: A plugin that floods standard error still answers
    Given the made-up plugin "madeup" is approved with the arguments "--stderr 8"
    When "madeup" is called with a text file
    Then the call is answered

  @WRF-R102
  Scenario: The data folder of a plugin that is gone is removed at the next start
    Given the made-up plugin "madeup" is approved
    When "madeup" is called with a text file
    Then the call is answered
    When the folder of "madeup" is removed by hand
    And Werf starts again after that
    Then the data folder of "madeup" is gone

  # ---- faults ------------------------------------------------------------------
  @AC_US-47_AC5 @AC_US-47_AC6 @AC_US-47_AC7 @AC_US-47_AC8 @AC_US-49_AC5 @WRF-R113 @negative
  Scenario Outline: A plugin that <what> is a fault
    Given a faulty plugin that <what>
    When it is called
    Then the call is a fault, counted once, nothing is changed and no process is left

    Examples:
      | what                                               |
      | ends itself during the call                        |
      | never answers a column                             |
      | answers a column after 3 seconds                   |
      | answers with more than 4 MB                        |
      | lists no tool                                      |
      | answers with a kind of answer that it does not name |
      | answers with an unknown kind of answer             |
      | answers with a text of 2,001 characters            |

  @AC_US-47_AC9 @WRF-R113 @negative
  Scenario: A leaking plugin is ended at its memory limit
    Given a made-up plugin that grows 50 MB a second, with a memory limit of 100 MB
    When it is called and timed
    Then the call is a fault, counted once, nothing is changed and no process is left
    And it ends within 10 seconds of the start

  @AC_US-47_AC18 @WRF-R113 @negative
  Scenario: A plugin that fills its fresh folder is ended and the folder goes
    Given a made-up plugin that writes into the fresh folder without end
    When it is called and timed
    Then the call is a fault, counted once, nothing is changed and no process is left

  @AC_US-48_AC17 @WRF-R106
  Scenario: "cannot" is not a fault
    Given a plugin that answers "cannot" with a reason
    When "madeup" is called with a text file
    Then the reason is given, nothing changes and no fault is counted

  @AC_US-47_AC10 @AC_US-47_AC11 @WRF-R113
  Scenario: Three faults in one session suspend the plugin until it is switched on again
    Given the made-up plugin "madeup" is approved with the arguments "--crash-after 1"
    When a session makes it crash three times
    Then the plugin "madeup" is "suspended"
    And plugins.json says that "pluginCrash" suspended "madeup"
    When the user switches it on again
    Then it is "on" with no faults counted

  @AC_US-47_AC14 @WRF-R113 @negative
  Scenario: 5,001 items are too many
    Given the made-up plugin "madeup" is approved
    When 5001 items are sent to the action
    Then the call is refused with "tooManyItems", nothing is sent and nothing starts

  @AC_US-47_AC19 @WRF-R113
  Scenario: A copy that an open plugin started is ended with it
    Given an approved open plugin that starts a copy of itself
    When "madeup" is called with a text file
    Then the call is answered
    And its copy writes no more marks and no process of it is left

  # ---- the box -----------------------------------------------------------------
  @WRF-R104
  Scenario: The probe works where nothing forbids it
    Given an approved open plugin that probes a file outside its items and a server on this Mac
    When it probes them
    Then both work, so the probe shows what a sandbox refuses

  @AC_US-50_AC7 @WRF-R112 @NAT-18 @negative
  Scenario: No secret file and no hidden file is readable
    Given an approved contained plugin that reads contents gets every kind of secret file, and a plain one
    When it probes them
    Then it can read the plain one and none of the others, also not through a link

  @AC_US-50_AC1 @AC_US-50_AC10 @AC_US-50_AC13 @WRF-R104 @WRF-R112
  Scenario Outline: The profile is the trial's plus only the rules of 6.14: <level>
    When the profile for "<level>" is printed for a sent file, a hidden file and a folder
    Then it is the profile of the trial plus only the rules that 6.14 names

    Examples:
      | level                   |
      | contained               |
      | contained with contents |
      | open                    |

  # ---- the plans and files of a plugin ------------------------------------------
  @AC_US-48_AC3 @AC_US-48_AC19 @WRF-R107
  Scenario Outline: A plan within the rules: <steps>
    When a plan with the steps "<steps>" is checked
    Then it is a plan of origin plugin, and nothing has changed or started

    Examples:
      | steps                                                                                              |
      | rename work/a.txt work/a2.txt                                                                      |
      | move work/a.txt other/a.txt; trash work/b.txt                                                      |
      | copy work/a.txt work/a-copy.txt                                                                    |
      | makeFolder work/new; move work/a.txt work/new/a.txt; move work/b.txt work/new/b.txt                |

  @AC_US-48_AC8 @AC_US-48_AC9 @WRF-R107 @NAT-18 @negative
  Scenario Outline: A plan that breaks a rule is refused as a whole: <steps>
    When a plan with the steps "<steps>" is checked
    Then the plan is refused by the rules, and nothing has changed or started

    Examples:
      | steps                                                        |
      | rename work/a.txt work/a2.txt; trash work/unsent.txt         |
      | move work/a.txt far/a.txt                                    |
      | move work/a.txt work/sub/a.txt                               |
      | move work/a.txt work/new/a.txt; makeFolder work/new          |
      | makeFolder far/new; move work/a.txt far/new/a.txt            |
      | move work/a.txt ~/.claude/a.txt                              |
      | copy work/unsent.txt work/copy.txt                           |

  @AC_US-48_AC9 @WRF-R107 @NAT-18 @negative
  Scenario Outline: A folder of Werf is refused although the other pane shows it: <other>
    Given the other pane shows "<other>", which is or leads to a folder of Werf
    When a plan with the steps "move work/a.txt <other>/a.txt" is checked
    Then the plan is refused by the rules, and nothing has changed or started

    Examples:
      | other     |
      | config    |
      | state     |
      | way-to-it |

  @AC_US-48_AC3 @WRF-R107
  Scenario: A plan of 2,000 steps is accepted
    When a plan with 2000 rename steps is checked
    Then it is a plan of origin plugin, and nothing has changed or started

  @AC_US-48_AC19 @WRF-R107
  Scenario: A plan that makes 30 folders is accepted
    When a plan that makes 30 folders is checked
    Then it is a plan of origin plugin, and nothing has changed or started

  @WRF-R107 @negative
  Scenario: A plan of 2,001 steps is refused
    When a plan with 2001 rename steps is checked
    Then the plan is refused by the rules, and nothing has changed or started

  @WRF-R107 @negative
  Scenario: A plan that makes 31 folders is refused
    When a plan that makes 31 folders is checked
    Then the plan is refused by the rules, and nothing has changed or started

  @AC_US-49_AC9 @WRF-R109 @WRF-R110 @WRF-R111 @NAT-18 @negative
  Scenario Outline: A <tool> answer <what> is refused
    When a <tool> answer <what> is checked
    Then the answer is refused, and nothing has changed or started

    Examples:
      | tool    | what                              |
      | column  | with a path that was not sent     |
      | column  | with a text where a date belongs  |
      | preview | with a picture that is not a PNG  |
      | preview | with a table of 51 columns        |
      | preview | with a table of 2,001 rows        |
      | preview | with an unknown way to show       |
      | source  | with a relative path              |
      | source  | with 5,001 items                  |
      | source  | with a title of 101 characters    |

  @AC_US-48_AC4 @AC_US-48_AC3 @WRF-R107 @WRF-R90 @WRF-R32
  Scenario: A plan of a plugin runs after it is made, stands in the recent moves and is undone in one step
    Given a plugin plan that renames three files
    When the plan is made, run and undone in one session
    Then the run renames the three, the list of recent moves names the plugin, and the undo gives the old names back

  @AC_US-48_AC7 @WRF-R31 @negative
  Scenario: A clash in a plan of a plugin waits for a choice
    Given a plugin plan that renames a file to a name that is taken
    When the plan is made and run without a choice
    Then the clash is marked and nothing is replaced

  @AC_US-48_AC11 @NAT-07 @negative
  Scenario: A file that another program changed is skipped
    Given a plugin plan that renames three files
    When one of the three files is changed by another program before the plan runs
    Then that file is skipped and listed, and the other two run

  @AC_US-48_AC10 @negative
  Scenario: A plugin plan deletes nothing on a disk without a Trash
    Given a plugin plan that moves a file on the disk "usb", which has no Trash, to the Trash
    When the plan is made and run without a choice
    Then nothing is deleted, and Werf lists what it left

  @AC_US-48_AC12 @WRF-R108
  Scenario: New files of a plugin are placed and can be undone
    Given an action plugin that answers with two new files
    When the files are placed and undone in one session
    Then both stand in the folder, the fresh folder is gone, and the undo moves them to the Trash

  @AC_US-48_AC13 @WRF-R108
  Scenario: A plan that is not run places nothing
    Given an action plugin that answers with two new files
    When the session ends without running the plan
    Then nothing is placed, and the fresh folder is gone

  @AC_US-48_AC15 @WRF-R108 @NAT-06
  Scenario: After a kill nothing is placed and the fresh folder goes at the next start
    Given an action plugin that answers with two new files
    When the program is killed with the plan open, and Werf starts again
    Then nothing is placed, and the fresh folder is gone

  # ---- the four plugins of the repository ----------------------------------------
  @AC_US-46_AC13 @AC_US-53_AC1 @WRF-R116
  Scenario: The install steps put the four plugins in place, and each waits
    Given the plugin "rename" of the repository is put in place by its install step
    And the plugin "pdf" of the repository is put in place by its install step
    And the plugin "notes" of the repository is put in place by its install step
    And the plugin "qmd" of the repository is put in place by its install step
    Then each of them is "waiting" and none has started

  @AC_US-52_AC1 @AC_US-53_AC1 @WRF-R116 @WRF-R104
  Scenario Outline: The level, the contents and the parts of <key>
    Given the plugin "<key>" of the repository is put in place by its install step
    Then "<key>" is at the level "<level>" with contents <contents> and offers "<titles>"
    And the manifest of "<key>" is named "<name>" and says "<about>"

    Examples:
      | key    | level     | contents | titles                            | name                | about                                                             |
      | rename | contained | no       | Rename by Pattern…                | Rename by Pattern   | Gives the selected items new names from a pattern that you type.  |
      | pdf    | contained | yes      | Merge PDFs, Split PDF into Pages  | PDF Merge and Split | Merges the selected PDFs into one, or splits a PDF into one file per page. |
      | notes  | contained | yes      | Type, Date                        | Note Facts          | Shows the type and the date from the front matter of Markdown notes. |
      | qmd    | open      | no       | qmd                               | qmd Search          | Searches your qmd index and lists the notes it finds.             |

  @AC_US-52_AC2 @WRF-R116 @WRF-R107
  Scenario: Rename by Pattern numbers the files in their order, and the undo brings the names back
    Given the plugin "rename" of the repository is put in place by its install step
    And the files "a.jpg, b.jpg, c.jpg" in "work", last changed at noon on 29 Dec 2026
    When Rename by Pattern renames "a.jpg, b.jpg, c.jpg" with "Trip {n}"
    Then the plan renames "a.jpg=Trip 1.jpg, b.jpg=Trip 2.jpg, c.jpg=Trip 3.jpg"
    When the plan of the plugin runs and is undone
    Then after the run "a.jpg=Trip 1.jpg, b.jpg=Trip 2.jpg, c.jpg=Trip 3.jpg" holds the content of each file, and after the undo the old names are back

  @AC_US-52_AC3 @WRF-R116 @NAT-09
  Scenario: Rename by Pattern puts the date of the file before its name
    Given the plugin "rename" of the repository is put in place by its install step
    And the files "a.txt" in "work", last changed at noon on 29 Dec 2026
    When Rename by Pattern renames "a.txt" with "{date} {name}"
    Then the plan gives the names "2026-12-29 a.txt"

  @AC_US-52_AC4 @WRF-R31 @negative
  Scenario: A pattern without a number gives a clash that waits
    Given the plugin "rename" of the repository is put in place by its install step
    And the files "a.jpg, b.jpg" in "work", last changed at noon on 29 Dec 2026
    When Rename by Pattern renames "a.jpg, b.jpg" with "Trip"
    Then the clash is marked in the plan and nothing has changed
    When the plan of the plugin runs without a choice
    Then no file is lost

  @AC_US-52_AC5 @NAT-18 @negative
  Scenario: A pattern with a slash is refused with the reason
    Given the plugin "rename" of the repository is put in place by its install step
    And the files "a.jpg" in "work", last changed at noon on 29 Dec 2026
    When Rename by Pattern renames "a.jpg" with "x/y"
    Then the plugin says it cannot, with "a name cannot hold / or :", nothing changes and no fault is counted

  @AC_US-52_AC6 @WRF-R108
  Scenario: Merge PDFs keeps the order of the list
    Given the plugin "pdf" of the repository is put in place by its install step
    And the PDF "work/two.pdf" with pages of the widths "101, 102"
    And the PDF "work/three.pdf" with pages of the widths "201, 202, 203"
    When PDF Merge and Split runs "Merge PDFs" on "work/two.pdf, work/three.pdf"
    Then the run places "Merged.pdf" with the pages "101, 102, 201, 202, 203" in "work"

  @AC_US-52_AC7 @WRF-R108
  Scenario: Split PDF into Pages makes one file per page, and the undo takes them away
    Given the plugin "pdf" of the repository is put in place by its install step
    And the PDF "work/three.pdf" with pages of the widths "201, 202, 203"
    When PDF Merge and Split runs "Split PDF into Pages" on "work/three.pdf"
    Then the run places 3 files of one page each in "work", with the pages "201, 202, 203", and the undo takes them away

  @AC_US-52_AC8 @negative
  Scenario: A damaged PDF is refused with the reason
    Given the plugin "pdf" of the repository is put in place by its install step
    And a damaged PDF "work/bad.pdf"
    When PDF Merge and Split runs "Merge PDFs" on "work/bad.pdf"
    Then the plugin says it cannot, with "protected or damaged", nothing changes and no fault is counted

  @AC_US-52_AC9 @AC_US-52_AC10 @WRF-R109
  Scenario Outline: Note Facts reads the front matter for the column <column>
    Given the plugin "notes" of the repository is put in place by its install step
    And the note "work/meet.md" with the type "meeting" and the date "2026-03-05" in its front matter
    And the file "work/plain.md" holds "# no front matter"
    When the column "<column>" of Note Facts is asked for "meet.md, plain.md"
    Then the value for "meet.md" is "<value>"
    And the value for "plain.md" is empty

    Examples:
      | column | value      |
      | Type   | meeting    |
      | Date   | 2026-03-05 |

  # ---- the bundles -------------------------------------------------------------
  @WRF-R116 @WRF-R52
  Scenario Outline: No plugin is inside <which> app
    Given a built app
    Then the <which> app holds no plugin and no id or text of the four plugins

    Examples:
      | which   |
      | test    |
      | release |

  @WRF-R52
  Scenario: Werf.app holds no name of the test build of phase 6
    Given a built app
    Then the release app holds none of the new names of phase 6 of the test build
