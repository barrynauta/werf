"""Steps of the scenarios a person checks (@manual, build profile E4) and of @wip ones. Literal texts only."""
import re

from behave import step, use_step_matcher

STEPS = [
    'macOS is set to a larger text size',
    'every text of the window grows with it and nothing is cut off',
    'macOS is switched between light and dark mode',
    'every text and mark stays readable',
    'the active pane, a selection, ghost files, a drop target and a missing place are shown',
    'each of them also has a shape, a word or a weight that tells it',
    '3 files are selected in a pane, and a web page with an upload field is open in a browser',
    'Werf is measured for 5 minutes',
    'a connection monitor, and 1 hour of use without a share action or a cloud folder, with Quick Look of a web page file and a mail file that point to a test server',
    'a copy of the data folder made before the user added 1 place',
    'a folder on a network disk is open in the pane that is not active',
    'a mail with an attachment',
    'a person puts the copy back and opens Werf',
    'a web page with a picture',
    'another computer made one file in it and deleted another',
    'each task is done, and each error met on the way said what to do',
    'line coverage is at least 80% and the mutation score is at least 80%',
    'the 3 files are still in their folder, and the list of recent moves does not name them, also when the web page reports a move',
    'the average is below 1% CPU and below 300 MB of memory',
    'the code of the shared core',
    'the complete file is in the folder of that place',
    'the complete picture file is in the folder of the pane',
    'the hour ends',
    'the list of main tasks and a person without a manual',
    'the list shows the new file and not the deleted one',
    'the monitor counts 0 network connections of Werf and of the macOS processes that draw its previews, and the test server counts 0',
    'the person does each task once',
    'the restore took at most 10 minutes',
    'the settings, places, favorites and tabs are those of the copy',
    'the strict concurrency check gives 0 errors',
    'the tests of the core run in the build',
    'the user drags the attachment onto a place',
    'the user drags the picture into a pane',
    'the user drags them onto that field',
    'the user makes that pane active',
    'the web page has the 3 files',
    'two folders of 1,000 items are open, with no input and nothing running for 60 seconds',
]


def not_automated(context):
    raise AssertionError("not automated: checked by a person, see COVERAGE.md")


use_step_matcher("re")
for text in STEPS:
    step(re.escape(text))(not_automated)
use_step_matcher("parse")
