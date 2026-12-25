"""Measures how many small faults in WerfCore the memory tests notice (WRF-R57).

python3 Tests/tools/mutate.py [mutants] [seed]   from the package folder.
Works on copies in a temporary folder; the sources here are only read.
"""
import os, random, re, shutil, signal, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

count, seed = int((sys.argv + [48])[1]), int((sys.argv + [0, 1])[2]) if len(sys.argv) > 2 else 1
WORKERS = 8
FILES = ["Planner", "Runner", "Recovery", "OperationQueue", "RunControl", "ItemPath", "Storage", "TrashKeeper", "DataFiles",
         "UserData", "Preferences", "Commands", "Texts", "GhostPlan", "Search", "Records", "Browsing"]
SWAPS = [(" == ", " != "), (" != ", " == "), (" && ", " || "), (" || ", " && "), (" < ", " >= "), (" > ", " <= "),
         (" + 1", " + 2"), ("true", "false"), ("false", "true"), ("if !", "if "), ("guard !", "guard "), (" ?? true", " ?? false")]
STATEMENT = re.compile(r"^\s+(try |await |_ = |[a-z]\w*\.(append|insert|remove)|[a-z]\w* (\+|-)?= )\S.*[)\w]$")
PACKAGE = """// swift-tools-version: 6.2
import PackageDescription
let settings: [SwiftSetting] = [.swiftLanguageMode(.v6), .enableUpcomingFeature("NonisolatedNonsendingByDefault")]
let package = Package(name: "Mutants", platforms: [.macOS("27.0")], targets: [
    .target(name: "WerfCore", swiftSettings: settings),
    .testTarget(name: "WerfCoreTests", dependencies: ["WerfCore"], swiftSettings: settings)])
"""

def mutants():
    found = []
    for name in FILES:
        path = f"Sources/WerfCore/{name}.swift"
        for number, line in enumerate(open(path).read().split("\n")):
            code = line.split("//")[0]
            if not code.strip(): continue
            for old, new in SWAPS:
                for at in re.finditer(re.escape(old), code):
                    found.append((path, number, line, line[:at.start()] + new + line[at.end():]))
            if STATEMENT.match(code) and "let " not in code: found.append((path, number, line, ""))
    random.Random(seed).shuffle(found)
    return found

def work(folder, todo, results):
    shutil.copytree("Sources/WerfCore", f"{folder}/Sources/WerfCore")
    shutil.copytree("Tests/WerfCoreTests", f"{folder}/Tests/WerfCoreTests")
    open(f"{folder}/Package.swift", "w").write(PACKAGE)
    def run(*command, limit):
        # A group of its own, so that a test that hangs ends with everything it started.
        process = subprocess.Popen(command, cwd=folder, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        try: return process.wait(limit)
        except subprocess.TimeoutExpired: return "timeout"
        finally:
            try: os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError: pass
            process.wait()
            # The test helper of Swift leaves the group; the name of the copy finds it.
            subprocess.run(["pkill", "-9", "-f", f"swiftpm-testing-helper.*{folder}/"])
    if run("swift", "build", "--build-tests", limit=300) != 0: raise SystemExit("the copy does not build")
    if run("swift", "test", "--skip-build", limit=60) != 0: raise SystemExit("the tests fail without a fault")
    while todo and sum(r[0] != "invalid" for r in results) + WORKERS <= count + WORKERS - 1:
        path, number, old, new = todo.pop()
        text = open(path).read().split("\n")
        text[number] = new
        open(f"{folder}/{path}", "w").write("\n".join(text))
        if run("swift", "build", "--build-tests", limit=300) != 0: state = "invalid"
        else: state = "survived" if run("swift", "test", "--skip-build", limit=30) == 0 else "noticed"
        results.append((state, f"{path.split('/')[-1]}:{number + 1}", old.strip(), new.strip()))
        shutil.copyfile(path, f"{folder}/{path}")

base = tempfile.mkdtemp(prefix="werf-mutants-")
try:
    todo, results = mutants(), []
    total = len(todo)
    folders = [f"{base}/{n}" for n in range(WORKERS)]
    for folder in folders: os.makedirs(folder)
    with ThreadPoolExecutor(WORKERS) as pool:
        for job in [pool.submit(work, folder, todo, results) for folder in folders]: job.result()
finally:
    shutil.rmtree(base)
valid = [r for r in results if r[0] != "invalid"]
noticed = sum(r[0] == "noticed" for r in valid)
print(f"{total} possible faults, seed {seed}; {len(valid)} tried, {noticed} noticed: {100 * noticed / len(valid):.0f} %"
      f" ({len(results) - len(valid)} did not compile)")
for r in sorted(valid):
    if r[0] == "survived": print(f"not noticed: {r[1]}  {r[2]}  ->  {r[3] or '(line removed)'}")
