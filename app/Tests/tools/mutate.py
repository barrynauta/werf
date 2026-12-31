"""Measures how many small faults in WerfCore the memory tests notice (WRF-R57).

python3 Tests/tools/mutate.py [mutants] [seed]   from the package folder.
python3 Tests/tools/mutate.py safety            takes away one safety rule at a time (6.4, 6.5, 6.6, 6.8, 6.10, 6.14, no Trash).
With names of files after `safety`, such as `Plugin Secret`, only the rules in those.
Works on copies in a temporary folder; the sources here are only read.
"""
import os, random, re, shutil, signal, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

# A rule of safety, and the same line without it. Each one must be noticed.
SAFETY = [
    ("Access", "source == .real || remoteIsAllowed", "true"),
    ("Access", "if wanted, !self[setting] {", "if wanted, !self[setting], false {"),
    ("Access", "if always.contains(folder.absolute) {", "if true {"),
    ("Access", "always.formIntersection(folders.map(\\.absolute))", ""),
    ("Sessions", "guard isOn else { return .off }", ""),
    ("Sessions", "case .refused: return .refused", "case .refused: return .allowed"),
    ("Sessions", "guard caller.kind == .claude, caller.isInTab", "guard caller.isInTab"),
    ("Sessions", "caller.kind == .claude && startFolder.map(always.contains) == true", "startFolder.map(always.contains) == true"),
    ("Sessions", "startFolder.map(always.contains) == true", "startFolder.map { f in always.contains { f.isSameOrInside($0) } } == true"),
    ("SessionTools", "throw ToolRefusal(\"ans.ownData\") }\n                }", "}\n                }"),
    ("SessionTools", "if try fs.volume(path.parent).trash == nil { refuse(&step, .noTrash, path, &warnings) }", ""),
    ("SessionTools", "if disk.trash == nil { return refuse(&step, .noTrash, disk.mount, &warnings) }", ""),
    ("SessionTools", "else { throw odd(.notPermittedAction) }", "else { return SessionStep(.trash, from: try path(\"from\")) }"),
    ("Changes", "guard try fs.volume(folder.path).trash != nil else { return step.refused = .noTrash }", ""),
    ("Changes", "if try fs.volume(item.path.parent).trash == nil { step.refused = .noTrash }", ""),
    ("Changes", "let isPreset = isOwnPlace && (usesOld || !isChangedByUser(row))", "let isPreset = isOwnPlace"),
    ("PathPlacing", "if state == .asks { return .copiedForQuestion }", "if state == .asks { return .place }"),
    ("PathPlacing", "if let odd = paths.first(where: PathText.couldActAsKey) { return .copiedForName(odd.name) }", ""),
    ("LowerArea", "Self.dead.contains(command) || command.scope == .pane ? .nothing : .werf(command)", ".werf(command)"),
    ("Workspaces", "foreign = self.items.filter { !isOwn($0) }", "foreign = []"),
    ("Workspaces", "public static let most = 10", "public static let most = 1_000"),
    ("Workspaces", """["http", "https"].contains(url.scheme?.lowercased())""", "url.scheme != nil"),
    ("Workspaces", "if case .address(let address) = item.target, WebAddress(address) == nil { return false }", ""),
    ("Previews", "place.isInside(folder) else { return nil }", "true else { return nil }"),
    ("Previews", "mayShow(_ real: ItemPath, in folder: ItemPath) -> Bool { real.isInside(folder) }",
     "mayShow(_ real: ItemPath, in folder: ItemPath) -> Bool { true }"),
    ("Previews", "return nil  // another scheme, such as http: or javascript:", ""),
    ("Previews", """if text.hasPrefix("//") { return nil }""", ""),
    ("Previews", "if size > limits.file { return .click }", ""),
    ("Previews", "if stopped.contains(folder) { return .stopped }", ""),
    ("Previews", "done >= limits.folder && !goesOn.contains(folder) ? .ask(done) : .load", ".load"),
    # Making folders the same (US-36, 6.8).
    ("Runner", "if action == .run, let sync = plan.sync, !planner.sourceIsThere(sync) {", "if false, let sync = plan.sync {"),
    ("Runner", "if step.why == .extra { try checkExtra(step) }", ""),
    ("Runner", "if try fs.volume(item.parent).trash == nil { throw Halt(state: .skipped, reason: .noTrash) }", ""),
    ("SyncPlanner", "return folder.fingerprint.mark == sync.source", "return true"),
    ("SyncPlanner", "guard item.isInside(sync.to), sourceIsThere(sync) else", "guard item.isInside(sync.to) else"),
    ("SyncPlanner", "let names = survey.items.map(\\.path.name) + survey.unread", "let names = survey.items.map(\\.path.name)"),
    ("SyncPlanner", "if names.contains(where: { disk.key($0) == disk.key(item.name) }) {", "if false {"),
    ("SyncPlanner", "for folder in [source.path, target.path] { _ = try fs.survey(folder) }", ""),
    ("SyncPlanner", "let closed = Set((here.unread + there.unread).map(disk.key))", "let closed = Set<String>()"),
    ("SyncPlanner", "let closed = Set((here.unread + there.unread).map(disk.key))", "let closed = Set(there.unread.map(disk.key))"),
    ("SyncPlanner", "guard let here = try survey(source), let there = try survey(target.path) else { return }",
     "guard let there = try survey(target.path) else { return }; let here = try survey(source) ?? Survey(items: [], unread: [])"),
    ("SyncPlanner", "let old = Dictionary(there.items.map { (disk.key($0.path.name), $0) })", "let old = Dictionary(there.items.map { ($0.path.name, $0) })"),
    ("SyncPlanner", "if request.extras {", "if true {"),
    ("Planner", "plan.sync?.extras == true && step.kind", "plan.sync != nil && step.kind"),
    ("Planner", ", plan.sync == nil || step.kind != .trash || step.why == .extra else", " else"),
    ("GitStatus", "guard isAnswer else { return nil }", ""),
    ("GitStatus", "default: return nil", "default: break"),
    ("ZipPlanner", "tree.refused + tree.linksOutside(0)", "tree.refused"),
    ("SyncPlanner", "if !isFirst { step.clash = Clash(with: item.kind, offers: [.skip, .keepBoth], replaceRefused: .refusedSource) }", ""),
    ("SyncPlanner", "if item.kind == .folder, other.kind == .folder {", "if item.kind == .folder, other.kind != .file {"),
    ("SyncPlanner", "case .target: (step.why, step.choice) = (.newerThere, .skip)", "case .target: step.choice = .replace"),
    ("SyncPlanner", "own.contains(item.path) ||", ""),
    # Zip files (US-37, US-38, 6.8).
    ("Zip", "if flags & 1 != 0 || flags & 0x2000 != 0 { isProtected = true }", ""),
    ("Zip", "end.count <= end.length / 46", "true"),
    ("Zip", "guard name.utf8.first != UInt8(ascii: \"/\") else { return nil }", ""),
    ("Zip", "guard (try? ItemName.validate(part)) != nil else { return nil }", ""),
    ("Zip", "return up <= depth && !parts.dropFirst(up).contains(\"..\")", "return !parts.dropFirst(up).contains(\"..\")"),
    ("Zip", "return up <= depth && !parts.dropFirst(up).contains(\"..\")", "return up <= depth"),
    ("Zip", "!link.isEmpty, link.utf8.first != UInt8(ascii: \"/\"),", "!link.isEmpty,"),
    ("Unpacker", "guard ZipTree.staysInside(link.item.link, depth: link.depth) else {", "guard true else {"),
    ("Unpacker", "links.append((item, place, next.below.count - (node.isWhole ? 1 : 0)))", "try await unpack(item, to: place, in: runner)"),
    ("Runner", "if let changed = Self.firstChange(sources, now) { throw Halt(state: .failed, reason: .changedSince, left: [changed]) }", ""),
    ("ZipPlanner", "if needed > disk.free { throw WerfError(.diskFull, path: folder.path, bytes: needed) }", ""),
    # Programs that a repository names (US-39, 6.10).
    ("GitStatus", "\"-c\", \"core.fsmonitor=false\", ", ""),
    ("GitStatus", "\"-c\", \"core.hooksPath=/dev/null\",", ""),
    ("GitStatus", "\"--no-optional-locks\", ", ""),
    ("GitStatus", "safe + switchedOff(output)", "safe"),
    ("GitStatus", "own.filter { !$0.key.hasPrefix(\"GIT_\") }", "own"),
    ("GitStatus", "if !settings.isEmpty { clean[\"GIT_CONFIG_COUNT\"] = String(settings.count) }", ""),
    ("GitStatus", "\"--ignore-submodules=all\", ", ""),
    # The media libraries of macOS (run 6).
    ("AskedFolders", '"Downloads", "Music",', '"Downloads",'),
    ("AskedFolders", " || Self.isLibrary(place.name)", ""),
    ("AskedFolders", "parents.union(withLibraries)", "parents"),
    # Plugins (US-46 to US-50, 5.10, 6.14).
    ("SecretFiles", "isHidden || path.name.hasPrefix(\".\") || path.parts.contains(where: holds)", "path.parts.contains(where: holds)"),
    ("SecretFiles", "path.parts.contains(where: holds)", "holds(path.name)"),
    ("SecretFiles", "(Self.atStart + more)", "(more.isEmpty ? Self.atStart : more)"),
    ("PluginBook", "records[id] == Self.record(yes) else { return nil }", "true else { return nil }"),
    ("PluginBook", "yes.prints.runtime ?? \"-\", yes.state.rawValue,", "yes.prints.runtime ?? \"-\","),
    ("PluginBook", "if yes.prints != plugin.files?.prints { info.state = .changed; return info }", ""),
    ("PluginBook", "guard files.prints == seen else { throw WerfError(.pluginChanged) }", ""),
    ("PluginBook", "if !hasSandbox { info.state = .noSandbox; return info }", ""),
    ("PluginBook", "guard isEnabled else { throw WerfError(.declined) }", ""),
    ("PluginBook", "found[index] = plugin", "_ = index"),
    ("PluginBook", "if yes.faults.count >= PluginLimits.faults {", "if false {"),
    ("PluginManifest", "guard version <= Self.version else { throw .newer }", ""),
    ("PluginManifest", "guard !program.hasPrefix(\"/\"), (try? ItemPath(program))?.isRoot == false else { throw .badManifest }", ""),
    ("PluginManifest", "if writes.count > 10 || (level == .contained && !writes.isEmpty) { throw .badWrites }", ""),
    ("PluginManifest", "!isTooWide(folder) && !(own + claude).contains { Self.touches($0, folder) }", "!isTooWide(folder) && !own.contains { Self.touches($0, folder) }"),
    ("PluginManifest", "!isTooWide(folder) && !(own + claude).contains { Self.touches($0, folder) }", "!(own + claude).contains { Self.touches($0, folder) }"),
    ("PluginManifest", "(one.lowercased, other.lowercased)", "(one, other)"),
    ("PluginAnswers", "guard let path = paths.path(cell.path), sent.contains(path) else", "guard let path = paths.path(cell.path) else"),
    ("PluginAnswers", "!own.contains(where: item.path.isSameOrInside)", "true"),
    ("PluginAnswers", "guard steps.count <= ToolCall.mostSteps else { throw PluginFault.rule(\"more than 2,000 steps\") }", ""),
    ("PluginAnswers", "guard !own.contains(where: { place.isSameOrInside($0) || $0.isInside(place) }) else", "guard true else"),
    ("PluginAnswers", "if let from, !sent.contains(from) { throw broken(\"an item that was not sent\") }", ""),
    ("PluginAnswers", "guard open.contains(to.parent) || made.contains(to.parent) else", "guard true else"),
    ("PluginAnswers", "if step.kind == .rename, from?.parent != to.parent { throw broken(\"a new name in another folder\") }", ""),
    ("PluginAnswers", "((try? fs.resolve(path.parent)) ?? path.parent).appending(path.name)", "path"),
    ("PluginAnswers", "guard Self.folders(of: draft).count <= ToolCall.mostFolders else { throw PluginFault.rule(\"more than 30 folders\") }", ""),
    ("PluginAnswers", "source.kind == .file, source.path.parent == real,", "source.path.parent == real,"),
    ("PluginAnswers", "used.insert(source.path).inserted", "true"),
    ("PluginAnswers", "guard !guarded.contains(where: folder.path.isSameOrInside) else", "guard true else"),
]
isSafety = sys.argv[1:2] == ["safety"]
if sys.argv[2:]: SAFETY = [rule for rule in SAFETY if rule[0].startswith(tuple(sys.argv[2:]))]  # only these files
if isSafety: sys.argv = sys.argv[:1] + [str(len(SAFETY))]

count, seed = int((sys.argv + [48])[1]), int((sys.argv + [0, 1])[2]) if len(sys.argv) > 2 else 1
WORKERS = 8
FILES = ["Planner", "Runner", "Recovery", "OperationQueue", "RunControl", "ItemPath", "Storage", "TrashKeeper", "DataFiles",
         "UserData", "Preferences", "Commands", "Texts", "GhostPlan", "Search", "Records", "Browsing",
         "Access", "Boat", "Changes", "LineDiff", "Link", "LowerArea", "PathPlacing", "Sessions", "SessionTools",
         "PaneViews", "Previews", "Tags", "Themes", "Workspaces",
         "Compare", "SyncPlanner", "Zip", "ZipPlanner", "Unpacker", "GitStatus", "Marks",
         "PluginManifest", "PluginAnswers", "PluginBook", "SecretFiles", "AskedFolders"]
SWAPS = [(" == ", " != "), (" != ", " == "), (" && ", " || "), (" || ", " && "), (" < ", " >= "), (" > ", " <= "),
         (" + 1", " + 2"), ("true", "false"), ("false", "true"), ("if !", "if "), ("guard !", "guard "), (" ?? true", " ?? false")]
STATEMENT = re.compile(r"^\s+(try |await |_ = |[a-z]\w*\.(append|insert|remove)|[a-z]\w* (\+|-)?= )\S.*[)\w]$")
PACKAGE = """// swift-tools-version: 6.2
import PackageDescription
let settings: [SwiftSetting] = [.swiftLanguageMode(.v6), .enableUpcomingFeature("NonisolatedNonsendingByDefault")]
let package = Package(name: "Mutants", platforms: [.macOS("26.0")], targets: [
    .target(name: "WerfCore", swiftSettings: settings),
    .testTarget(name: "WerfCoreTests", dependencies: ["WerfCore"], swiftSettings: settings)])
"""

def mutants():
    found = []
    if isSafety:
        for name, old, new in SAFETY:
            path = f"Sources/WerfCore/{name}.swift"
            if old not in open(path).read(): raise SystemExit(f"this rule is not there any more: {old}")
            found.append((path, None, old, new))
        return found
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
    shutil.copytree("plugins/protocol/schemas", f"{folder}/plugins/protocol/schemas")
    shutil.copytree("Sources/Werf/Resources", f"{folder}/Sources/Werf/Resources")
    open(f"{folder}/Package.swift", "w").write(PACKAGE)
    def run(*command, limit, log=None):
        # A group of its own, so that a test that hangs ends with everything it started.
        process = subprocess.Popen(command, cwd=folder, stdout=log or subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        try: return process.wait(limit)
        except subprocess.TimeoutExpired: return "timeout"
        finally:
            try: os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError: pass
            process.wait()
            # The test helper of Swift leaves the group; the name of the copy finds it.
            subprocess.run(["pkill", "-9", "-f", f"swiftpm-testing-helper.*{folder}/"])
    if run("swift", "build", "--build-tests", limit=300) != 0: raise SystemExit("the copy does not build")
    with open(f"{folder}/log", "w+") as log:
        if run("swift", "test", "--skip-build", limit=60, log=log) != 0:
            log.seek(0)
            raise SystemExit("the tests fail without a fault:\n" + "".join(l for l in log if "\u2718" in l))
    while todo and sum(r[0] != "invalid" for r in results) + WORKERS <= count + WORKERS - 1:
        path, number, old, new = todo.pop()
        text = open(path).read()
        if number is None: text, number = text.replace(old, new), text[:text.index(old)].count("\n")
        else:
            lines = text.split("\n")
            lines[number] = new
            text = "\n".join(lines)
        open(f"{folder}/{path}", "w").write(text)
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
if isSafety: print(*[f"does not compile: {r[1]}  {r[2]}" for r in results if r[0] == "invalid"], sep="\n")
for r in sorted(valid):
    if r[0] == "survived": print(f"not noticed: {r[1]}  {r[2]}  ->  {r[3] or '(line removed)'}")
