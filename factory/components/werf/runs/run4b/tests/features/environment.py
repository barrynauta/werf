import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(_HERE, "..", "lib"))
sys.path.insert(0, os.path.join(_HERE, "..", "support"))

import werf  # noqa: E402


def before_all(context):
    import uisteps  # the step files are loaded by now
    uisteps.apply_overrides(context._runner.step_registry)


def before_scenario(context, scenario):
    context.w = werf.World()
    context.plan = context.plan_res = context.res = context.session = None
    context.choices = None
    context.before = context.w.user_snapshot()
    tags = set(scenario.effective_tags)
    context.is_ui = bool(tags & {"ui", "a11y"})
    context.ui = None
    context.scenario = scenario
    if context.is_ui:
        import ui
        context.ui = ui.UI(context.w)


def after_step(context, step):
    """For app scenarios: what went wrong and what was on screen, in reports/ui-debug.txt."""
    if not getattr(context, "is_ui", False) or step.status.name in ("passed", "skipped", "untested"):
        return
    import json
    import traceback
    os.makedirs(os.path.join(_HERE, "..", "reports"), exist_ok=True)
    with open(os.path.join(_HERE, "..", "reports", "debug-" + os.path.splitext(os.path.basename(context.scenario.filename))[0] + ".txt"), "a", encoding="utf-8") as fh:
        fh.write(f"\n### {context.scenario.name} | {step.name} | {step.status.name}\n")
        if step.exception is not None:
            fh.write("".join(traceback.format_exception(step.exception))[-1800:])
        x = context.ui
        try:
            if x.running():
                fh.write(f"state: {json.dumps(x.state())[:1500]}\n")
                fh.write(f"screen: {x.screen()[:200]}\n"[:2500])
            else:
                fh.write(f"app exit: {x.app.proc.poll() if x.app else 'never started'}\n")
            fh.write(f"seen: {x.seen()[-12:]}\n"[:1200])
        except Exception as e:  # the debug note itself must not hide the failure
            fh.write(f"(no debug: {e!r})\n")


def after_scenario(context, scenario):
    # The app is ended first, also when the scenario failed, then the disks are detached.
    try:
        if getattr(context, "ui", None) is not None:
            context.ui.close()
    finally:
        context.w.close()


def after_all(context):
    werf.cleanup_suite()
