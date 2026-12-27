"""Screen steps of run 4 that step 60 automates (literal texts). Until then each one fails.
A text that a real step already matches is skipped here: never edit this list, write the real step in a zz_ui_*.py file."""
import re

from behave import step, use_step_matcher

STEPS = [
    'a test folder with a local "photo of 5 MB"',
    'it is selected 20 times, the first one right after the start',
    'a test folder with a local "Markdown file of 100 KB"',
    'the view is switched to "icons" 20 times',
    'the view is switched to "list" 20 times',
    'the view is switched to "columns" 20 times',
    'the folder is arranged by date 20 times',
    'a test folder with a folder of 1,000 photos, and the preview is open',
    'the down arrow is held for 5 seconds and let go, 20 times',
    'in all 20 holds the longest "selected" time is at most 200 ms',
    'in all 20 holds the "previewShown" time after letting go is at most 500 ms',
    'a test folder with a folder of 20,000 photos, shown as icons',
    'the pane is scrolled from top to bottom 20 times',
    'the longest "scrollGap" time of the 20 scrolls is at most 200 ms',
    'the memory of Werf stays below 500 MB',
    'a test folder with a folder of 20,000 items, 200 items on the boat and 2,000 runs in the queue',
]


def not_yet(context):
    raise AssertionError("not automated yet: step 60")


def _defined(text):
    """True when a real step (loaded before this file, which sorts last) already matches the text."""
    from behave.step_registry import registry
    return any(m.match(text) for matchers in registry.steps.values() for m in matchers)


for text in STEPS:
    use_step_matcher("parse")
    taken = _defined(text)
    use_step_matcher("re")
    if not taken:
        step(re.escape(text))(not_yet)
use_step_matcher("parse")
