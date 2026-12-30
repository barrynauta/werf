"""Screen steps of run 5 that step 60 automates (literal texts). Until then each one fails.
A text that a real step already matches is skipped here: never edit this list, write the real step in a zz_ui_*.py file."""
import re

from behave import step, use_step_matcher

STEPS = [
    'a test folder with two folders of 10,000 items each, with half of the names the same',
    'a test folder with a zip of 20,000 items',
    'the zip is opened in a pane 20 times',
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
