"""The UI scenarios in a throwaway Mac, as the engine does it, but with the folder plugins/ of the repository copied along (run 6 left it out).
   vm.py <name> [behave arguments]"""
import os, sys, pathlib, yaml
sys.path.insert(0, os.path.expanduser("~/src/spec-factory-runs/_tools/engine-cc0452a/pipeline"))
import ui_vm
run = pathlib.Path(__file__).resolve().parent
ui_vm.PATH_VARS += ("PLUGIN_REPO",)
prof = yaml.safe_load((run / "tests/input/build.yaml").read_text())
env = {k: str(v) for k, v in prof["tests"]["environment"].items()} | {"PLUGIN_REPO": str(run / "plugin-repo")}
# Every call has a report of its own, so that two can run at the same time.
ui_vm._shared = ui_vm.remote_command
ui_vm.remote_command = lambda env, python, args=None: ui_vm._shared(env, python, args).replace("reports/ui-try.json", f"reports/{sys.argv[1]}.json")
r = ui_vm.run_ui(run, env, ui_vm.settings(prof), log=lambda s: print(s, flush=True), behave_args=sys.argv[2:])
sys.exit(r.returncode)
