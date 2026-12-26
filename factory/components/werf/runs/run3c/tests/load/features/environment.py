import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(_HERE, "..", "..", "lib"))
sys.path.insert(0, os.path.join(_HERE, "..", "..", "support"))

import werf  # noqa: E402


def before_scenario(context, scenario):
    context.w = werf.World()
    context.ui = None
    if "ui" in scenario.effective_tags:
        import ui
        context.ui = ui.UI(context.w)


def after_scenario(context, scenario):
    try:
        if context.ui is not None:
            context.ui.close()
    finally:
        context.w.close()


def after_all(context):
    werf.cleanup_suite()
