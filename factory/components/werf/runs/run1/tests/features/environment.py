import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lib"))

import werf  # noqa: E402


def before_scenario(context, scenario):
    context.w = werf.World()
    context.plan = context.plan_res = context.res = context.session = None
    context.choices = None
    context.before = context.w.user_snapshot()


def after_scenario(context, scenario):
    context.w.close()


def after_all(context):
    werf.cleanup_suite()
