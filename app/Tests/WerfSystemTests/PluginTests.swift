import Darwin
import Foundation
import Synchronization
import Testing

@testable import WerfCore
@testable import WerfSystem

/// A folder with a state folder, items and plugins, that goes when the test ends.
final class PluginBench: Sendable {
    let root: String
    let events = Mutex<[PluginEvent]>([])
    let clock = SystemClock()

    private final class Place {}
    static let program = Bundle(for: Place.self).bundleURL.deletingLastPathComponent().appending(path: "made-up-plugin")

    init() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "werf-plugins-\(UUID().uuidString)").path
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        root = RealPlace.of(folder)!
        for name in ["items", "other", "home/.ssh", "state"] { try FileManager.default.createDirectory(atPath: root + "/" + name, withIntermediateDirectories: true) }
        for name in ["items/a.txt", "items/b.txt", "items/next.txt", "items/.env", "items/id_rsa", "items/.hidden", "other/x.txt", "home/.ssh/id_rsa", "home/.zshrc"] {
            try write(name, "content of \(name)")
        }
    }
    deinit { try? FileManager.default.removeItem(atPath: root) }

    func write(_ name: String, _ text: String) throws { try Data(text.utf8).write(to: URL(filePath: root + "/" + name)) }
    func text(_ name: String) -> String? { try? String(contentsOfFile: root + "/" + name, encoding: .utf8) }
    func exists(_ name: String) -> Bool { FileManager.default.fileExists(atPath: root + "/" + name) }
    func names(_ name: String) -> [String] { ((try? FileManager.default.contentsOfDirectory(atPath: root + "/" + name)) ?? []).sorted() }
    func item(_ name: String) throws -> PluginItem {
        PluginItem(try RealFileSystem(root: "/", trashName: ".none").read(ItemPath(absolute: root + "/" + name)!))
    }

    static let go = PluginPart("mu", .action, "go")

    /// Puts the made-up plugin in the plugins folder.
    func install(
        _ arguments: [String], id: String = "mu", level: PluginLevel = .contained, contents: Bool = false, kinds: [JSONValue]? = nil, writes: [String] = [],
        change: [String: JSONValue] = [:]
    ) throws {
        let folder = "\(root)/state/plugins/\(id)"
        try FileManager.default.createDirectory(atPath: folder + "/bin", withIntermediateDirectories: true)
        if !FileManager.default.fileExists(atPath: folder + "/bin/mu") { try FileManager.default.copyItem(atPath: Self.program.path, toPath: folder + "/bin/mu") }
        let action: JSONValue = .object([
            "kind": "action", "name": "go", "title": "Go", "types": .array(["*"]), "answers": .array(["plan", "files", "text"]),
        ])
        var fields: [String: JSONValue] = [
            "format": "werf.plugin", "version": .int(1), "id": .string(id), "name": "Made up", "pluginVersion": "1.0", "program": "bin/mu",
            "level": .string(level.rawValue), "contents": .bool(contents), "kinds": .array(kinds ?? [action]),
            "arguments": .array((["--tool", "werf.action.go", "--home", root + "/home"] + arguments).map { .string($0) }),
        ]
        if !writes.isEmpty { fields["writes"] = .array(writes.map { .string($0) }) }
        fields.merge(change) { $1 }
        try WerfJSON.encode(JSONValue.object(fields)).write(to: URL(filePath: folder + "/plugin.json"))
    }

    var folders: PluginFolders {
        get throws { try PluginFolders(state: URL(filePath: root + "/state"), homes: [URL(filePath: root + "/home")], own: [URL(filePath: root + "/config")]) }
    }

    func host(_ change: (inout PluginHost.Limits) -> Void = { _ in }, hasSandbox: Bool = true) throws -> (host: PluginHost, book: PluginBook) {
        var limits = PluginHost.Limits()
        change(&limits)
        let book = PluginBook(store: try UserDataFolder(URL(filePath: root + "/state")), clock: clock, records: [:])
        var settings = Settings()
        settings.ownFolders = [ItemPath(absolute: root + "/state")!, ItemPath(absolute: root + "/config")!]
        settings.pluginFresh = ItemPath(absolute: root + "/state/plugin-fresh")
        let rules = PluginRules(planner: Planner(fs: try RealFileSystem(root: "/", trashName: ".none"), settings: settings), guarded: [])
        let host = PluginHost(try folders, book: book, limits: limits, around: .init(home: root + "/home", hasSandbox: hasSandbox), rules: { rules }) { [weak self] event in
            self?.events.withLock { $0.append(event) }
        }
        return (host, book)
    }

    /// A host with the plugin installed and approved.
    func approved(
        _ arguments: [String], level: PluginLevel = .contained, contents: Bool = false, kinds: [JSONValue]? = nil, writes: [String] = [],
        change: [String: JSONValue] = [:], _ limits: (inout PluginHost.Limits) -> Void = { _ in }
    ) async throws -> (host: PluginHost, book: PluginBook) {
        try install(arguments, level: level, contents: contents, kinds: kinds, writes: writes, change: change)
        let made = try host(limits)
        try await made.host.refresh()
        try await made.host.approve("mu")
        return made
    }

    func request(_ names: [String] = ["items/a.txt"]) throws -> PluginRequest {
        .action(try names.map(item), folder: ItemPath(absolute: root + "/items")!, otherFolder: nil, input: nil)
    }

    /// The code of the fault or the refusal of a call.
    func code(_ host: PluginHost, _ part: PluginPart = go) async -> ErrorCode? {
        do {
            _ = try await host.call(part, request())
            return nil
        } catch { return (error as? PluginFault)?.code ?? (error as? WerfError)?.code }
    }

    var pids: [Int32] { events.withLock { $0.compactMap { if case .started(_, let pid, _) = $0 { pid } else { nil } } } }
    var ends: [PluginEvent.Why] { events.withLock { $0.compactMap { if case .ended(_, let why) = $0 { why } else { nil } } } }
    /// Whether a process of any group that was started still runs.
    var isAnyLeft: Bool { pids.contains { kill(-$0, 0) == 0 } }

    var probe: [String: String] { (try? JSONDecoder().decode([String: String].self, from: Data((text("state/plugin-data/mu/probe.json") ?? "").utf8))) ?? [:] }
    var calls: [[String: JSONValue]] {
        (text("state/plugin-data/mu/calls.jsonl") ?? "").split(separator: "\n").compactMap { try? JSONDecoder().decode([String: JSONValue].self, from: Data($0.utf8)) }
    }

    /// Waits for something that another process does.
    func wait(_ seconds: Double = 8, until isDone: () async -> Bool) async -> Bool {
        let end = Date() + seconds
        while Date() < end {
            if await isDone() { return true }
            try? await Task.sleep(for: .milliseconds(30))
        }
        return false
    }

    func answers(_ json: String) throws -> [String] {
        // Inside its own folder, so that the profile lets the plugin read it.
        try FileManager.default.createDirectory(atPath: root + "/state/plugins/mu", withIntermediateDirectories: true)
        try write("state/plugins/mu/answers.json", json)
        return ["--answers", root + "/state/plugins/mu/answers.json", "--places"]
    }
}

/// The plugins folder (US-46).
struct PluginFolderTests {
    private let bench = try! PluginBench()
    private func broken(_ id: String = "mu") throws -> PluginBroken? { try bench.folders.read(id)?.broken }

    @Test func readsAPluginWithItsFingerprints() throws {
        try bench.install([])
        let plugin = try #require(try bench.folders.read().first)
        #expect(plugin.broken == nil && plugin.files?.program == bench.root + "/state/plugins/mu/bin/mu")
        let before = try #require(plugin.files?.prints)
        #expect(before.program.hasPrefix("sha256:") && before.program.count == 71)
        let handle = try FileHandle(forWritingTo: URL(filePath: bench.root + "/state/plugins/mu/bin/mu"))
        try handle.seekToEnd()
        try handle.write(contentsOf: Data([0]))
        let after = try #require(try bench.folders.read("mu")?.files?.prints)
        #expect(after.program != before.program && after.manifest == before.manifest)
    }

    @Test func saysWhatIsWrong() throws {
        for (id, reason) in [("no-manifest", PluginBroken.noManifest), ("no-program", .noProgram), ("a-link-out", .noProgram), ("a-folder", .noProgram), ("not-its-name", .badManifest), ("copy-of-mu", .sameId)] {
            let folder = bench.root + "/state/plugins/\(id)"
            try bench.install([], id: id)
            let program = folder + "/bin/mu"
            if id != "not-its-name" && id != "copy-of-mu" { try FileManager.default.removeItem(atPath: program) }
            switch id {
            case "no-manifest": try FileManager.default.removeItem(atPath: folder + "/plugin.json")
            case "a-link-out": try FileManager.default.createSymbolicLink(atPath: program, withDestinationPath: "/bin/ls")
            case "a-folder": try FileManager.default.createDirectory(atPath: program, withIntermediateDirectories: false)
            case "not-its-name": try bench.install([], id: id, change: ["id": "other"])
            case "copy-of-mu":
                try bench.install([])
                try bench.install([], id: id, change: ["id": "mu"])
            default: break
            }
            #expect(try broken(id) == reason, "\(id)")
        }
        #expect(try broken() == nil)
        try FileManager.default.createDirectory(atPath: bench.root + "/state/plugins/.hidden", withIntermediateDirectories: false)
        try bench.write("state/plugins/a-file", "x")
        #expect(try bench.folders.read().count == 7)
    }

    @Test func refusesFoldersThatAreTooWide() throws {
        let link = bench.root + "/other/link"
        try FileManager.default.createSymbolicLink(atPath: link, withDestinationPath: bench.root + "/state")
        try FileManager.default.createDirectory(atPath: bench.root + "/config", withIntermediateDirectories: true)
        for folder in [bench.root + "/home", "/", bench.root, bench.root + "/state/x", bench.root + "/config", bench.root + "/home/.claude/x", link, link + "/new", "other"] {
            try bench.install([], level: .open, writes: [folder])
            #expect(try broken() == .badWrites, "\(folder)")
        }
        try bench.install([], level: .open, writes: [bench.root + "/home/.cache/new"])
        #expect(try bench.folders.read("mu")?.files?.writes == [bench.root + "/home/.cache/new"])
    }

    @Test func aRuntimeLiesInItsFolder() throws {
        func runtime(_ program: String, _ folder: String) throws -> PluginBroken? {
            try bench.install([], change: ["runtime": .object(["program": .string(program), "folder": .string(folder)])])
            return try broken()
        }
        #expect(try runtime("/bin/zsh", "/bin") == nil)
        #expect(try bench.folders.read("mu")?.files?.prints.runtime?.hasPrefix("sha256:") == true)
        #expect(try runtime("/bin/zsh", "/usr") == .badManifest)
        #expect(try runtime("/bin/none", "/bin") == .noProgram)
        #expect(try runtime("/bin/zsh", "/") == .badManifest)
        #expect(try runtime(bench.root + "/home/bin/x", bench.root + "/home") == .badManifest)
        #expect(try runtime(bench.root + "/x", bench.root) == .badManifest)
    }
}

/// Every rule of the two profiles (6.14): the probe is stopped by the rule, and is not without it.
struct PluginProfileTests {
    private let bench = try! PluginBench()

    /// Runs the probe under a profile, after a change of its text.
    private func probe(
        _ level: PluginLevel, _ arguments: [String] = [], items: [String] = ["items/a.txt"], readable: [String] = [], writes: [String] = [],
        change: (String) -> String = { $0 }
    ) throws -> [String: String] {
        try bench.install(["--probe"] + (arguments.contains("--port") ? [] : ["--port", "9"]) + arguments, level: level, writes: writes)
        let files = try #require(try bench.folders.read("mu")?.files)
        let root = bench.root
        let (own, fresh) = (root + "/state/plugin-data/mu", root + "/state/plugin-fresh/one")
        for folder in [own, fresh] { try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true) }
        let places = items.map { root + "/" + $0 }
        let profile = PluginProfile(level, files, own: own, fresh: fresh, items: places, readable: Set(readable.map { root + "/" + $0 }))
        let text = change(profile.text)
        try bench.write("state/plugin-profiles/one.sb", text)
        let sent = try items.map { name in
            JSONValue.object(["path": .string(root + "/" + name), "name": .string((name as NSString).lastPathComponent), "kind": .string(try bench.item(name).kind == .folder ? "folder" : "file")])
        }
        let call = JSONValue.object([
            "id": .int(1), "method": "tools/call",
            "params": .object(["name": "werf.action.go", "arguments": .object(["items": .array(sent), "fresh": .string(fresh)])]),
        ])
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/sandbox-exec")
        process.arguments = profile.arguments(root + "/state/plugin-profiles/one.sb") + [files.program] + (try #require(try bench.folders.read("mu")?.manifest)).arguments
        process.environment = ["WERF_PLUGIN_DATA": own, "HOME": own, "PATH": "/usr/bin:/bin"]
        let input = Pipe()
        process.standardInput = input
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        input.fileHandleForWriting.write(try WerfJSON.encode(call) + [10])
        try input.fileHandleForWriting.close()
        process.waitUntilExit()
        return bench.probe
    }

    @Test func aContainedPluginStaysInItsBox() throws {
        let root = bench.root
        let found = try probe(
            .contained, ["--other", root + "/other/x.txt", "--write", root + "/other/new.txt", "--fork"],
            items: ["items/a.txt", "items/b.txt", "items"], readable: ["items/a.txt"])
        #expect(found["read a.txt"] == "ok" && found["write own"] == "ok" && found["write fresh"] == "ok")
        #expect(found["see a.txt"] == "ok" && found["see b.txt"] == "ok" && found["see items"] == "ok")
        let allowed: Set = ["read a.txt", "write own", "write fresh", "see a.txt", "see b.txt", "see items"]
        #expect(found.filter { $0.value == "ok" && !allowed.contains($0.key) }.isEmpty && found.count > 25)
        #expect(!bench.exists("other/new.txt") && bench.exists("items/a.txt"))
        #expect(!bench.exists("state/plugin-data/mu/copy.txt"))
    }

    /// With AppKit in the plugin: no Apple Event, no other app, no clipboard (US-50/AC6).
    @Test func appKitGetsNothing() throws {
        let found = try probe(.contained, ["--appkit"])
        for name in ["clipboard", "apple event", "start open", "start osascript", "start ls", "dns"] { #expect(found[name] == "denied", "\(name)") }
    }

    /// It learns nothing of the other programs of the user, nor of what Homebrew's services keep (US-50/AC19, AC20).
    @Test func aContainedPluginSeesNoOtherProgram() throws {
        let brew = "/opt/homebrew"
        let there = ["\(brew)/var", "\(brew)/etc", brew].filter { FileManager.default.fileExists(atPath: $0) }
        let places = ["/System/Volumes/Data"] + there
        let given = ["--look-at", "\(getpid())", "--zone", "--stay-inside"] + places.flatMap { ["--list", $0] }
        let found = try probe(.contained, given)
        let programs = ["arguments of a program", "facts of a program", "list of programs", "files of a program"]
        for name in programs + places.map({ "list \($0)" }) {
            #expect(found[name] == "denied", "\(name)")
        }
        #expect(found["time zone \(TimeZone.current.identifier)"] == "ok")
        // An open one may: it can do what the user can.
        let open = try probe(.open, given)
        for name in programs { #expect(open[name] == "ok", "\(name)") }
    }

    /// Also when it names all of Homebrew as the folder of its runtime.
    @Test(.enabled(if: FileManager.default.fileExists(atPath: "/opt/homebrew/var")))
    func theServicesOfHomebrewStayClosed() throws {
        let given = ["--stay-inside", "--list", "/opt/homebrew/var", "--list", "/opt/homebrew/bin"]
        let wide = { (text: String) in text.replacingOccurrences(of: #"(subpath (param "RUNTIME"))"#, with: #"(subpath "/opt/homebrew")"#) }
        let found = try probe(.contained, given, change: wide)
        #expect(found["list /opt/homebrew/bin"] == "ok" && found["list /opt/homebrew/var"] == "denied")
    }

    /// The rule that stops something, and the profile without it.
    @Test(arguments: [
        ("fork", "(deny default)", "(deny default)(allow process-fork)", "fork"),
        ("another program", #"(allow process-exec (literal (param "PROGRAM")) (literal (param "RUNTIME_PROGRAM")))"#, "(allow process-exec) (allow process-fork)", "start touch"),
        ("metadata", "(allow sysctl-read)", "(allow sysctl-read)(allow file-read-metadata)", "see other x.txt"),
        ("reading", "(allow sysctl-read)", "(allow sysctl-read)(allow file-read*)", "read other x.txt"),
        ("a sent folder", "(allow sysctl-read)", "(allow sysctl-read)(allow file-read* (regex #\"/items\"))", "list items"),
        ("a sent file", "(allow sysctl-read)", "(allow sysctl-read)(allow file-read* (regex #\"/items\"))", "read a.txt"),
        ("writing", "(allow sysctl-read)", "(allow sysctl-read)(allow file-write*)", "write new.txt"),
        ("its own program", "(allow sysctl-read)", "(allow sysctl-read)(allow file-write*)", "change own program"),
        ("the network", "(allow sysctl-read)", "(allow sysctl-read)(allow network*)(allow system-socket)", "connect to this Mac"),
        ("other programs", "(deny process-info*)", "", "arguments of a program"),
        ("other programs by name", #"(deny sysctl-read (sysctl-name-prefix "kern.proc"))"#, "", "arguments of a program"),
        ("the data disk", #"(subpath "/System/Volumes/Data")"#, "", "list /System/Volumes/Data"),
    ])
    func aContainedRuleStops(name: String, rule: String, instead: String, probe key: String) throws {
        let server = try Listener()
        let arguments = [
            "--other", bench.root + "/other/x.txt", "--write", bench.root + "/other/new.txt", "--fork", "--start", "/usr/bin/touch", "--stay-inside",
            "--port", "\(server.port)", "--look-at", "\(getpid())", "--list", "/System/Volumes/Data",
        ]
        // `touch` without a file fails, so another program that ends well is needed there.
        let given = key == "start touch" ? arguments.map { $0 == "/usr/bin/touch" ? "/usr/bin/true" : $0 } : arguments
        let key = key == "start touch" ? "start true" : key
        let held = try probe(.contained, given, items: ["items/a.txt", "items"])
        #expect(held[key] == "denied", "\(name)")
        let loose = try probe(.contained, given, items: ["items/a.txt", "items"]) { text in
            #expect(text.contains(rule))
            return text.replacingOccurrences(of: rule, with: instead)
        }
        #expect(loose[key] == "ok", "\(name) is not stopped by its rule")
        killCopies()
    }

    private func killCopies() {
        for pid in Set((bench.text("state/plugin-data/mu/copy.txt") ?? "").split(separator: "\n").compactMap { Int32($0) }) { kill(pid, SIGKILL) }
    }

    /// What is added per start: without it the plugin cannot do what it may.
    @Test func eachAddedRuleIsNeeded() throws {
        let root = bench.root
        #expect(try probe(.contained, readable: ["items/a.txt"])["read a.txt"] == "ok")
        #expect(try probe(.contained)["read a.txt"] == "denied")
        #expect(try probe(.contained)["see a.txt"] == "ok")
        let seen = "(allow file-read-metadata (literal \"\(root)/items/a.txt\"))"
        #expect(try probe(.contained) { $0.replacingOccurrences(of: seen, with: "") }["see a.txt"] == "denied")
        let folder = root + "/home/notes"
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let arguments = ["--write", folder + "/n.txt", "--stay-inside"]
        #expect(try probe(.open, arguments, writes: [folder])["write n.txt"] == "ok")
        #expect(try probe(.open, arguments)["write n.txt"] == "denied")
    }

    @Test func anOpenPluginWritesOnlyInItsFolders() throws {
        let root = bench.root
        let folder = root + "/home/notes"
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let arguments = [
            "--write", folder + "/n.txt", "--write", root + "/other/x.txt", "--write-by-program", root + "/other/y.txt", "--write-by-program", folder + "/m.txt",
            "--other", root + "/other/x.txt", "--stay-inside",
        ]
        let held = try probe(.open, arguments, writes: [folder])
        #expect(held["write n.txt"] == "ok" && held["write by program m.txt"] == "ok" && held["read other x.txt"] == "ok" && held["list home"] == "ok")
        #expect(held["write x.txt"] == "denied" && held["write by program y.txt"] == "denied")
        #expect(held["rename a.txt"] == "denied" && held["delete a.txt"] == "denied" && held["change own program"] == "denied")
        #expect(bench.text("other/x.txt") == "content of other/x.txt" && !bench.exists("other/y.txt"))
        let loose = try probe(.open, arguments, writes: [folder]) { $0.replacingOccurrences(of: "(deny file-write*)", with: "") }
        #expect(loose["write x.txt"] == "ok" && loose["write by program y.txt"] == "ok")
    }

    @Test func anOddNameCannotChangeTheProfile() throws {
        let odd = "items/a\") (allow default) (\"\\b.txt"
        let line = "items/line\nbreak.txt"
        for name in [odd, line] { try bench.write(name, "x") }
        let found = try probe(.contained, ["--other", bench.root + "/other/x.txt"], items: [odd, line, "items/a.txt"], readable: [odd, line, "items/a.txt"])
        #expect(found["read a.txt"] == "ok" && found["read other x.txt"] == "denied")
        #expect(found["read line\nbreak.txt"] == "denied" && found["see line\nbreak.txt"] == "denied")
        #expect(found["read \((odd as NSString).lastPathComponent)"] == "ok")
    }

    /// The profiles are those of the trial. This copy is what `plugins/test-host` uses as well.
    @Test func areThoseOfTheTrial() throws {
        for (name, text) in [("contained-r2", PluginProfile.contained), ("open-r1", PluginProfile.open)] {
            let file = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../plugins/test-host/profiles/\(name).sb")
            let trial = try String(contentsOf: file, encoding: .utf8).split(separator: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix(";") }.joined(separator: "\n")
            #expect(trial + "\n" == text)
        }
    }
}

/// A server on this Mac that only listens.
private final class Listener {
    let socket: Int32
    let port: UInt16

    init() throws {
        socket = Darwin.socket(AF_INET, SOCK_STREAM, 0)
        var place = sockaddr_in()
        place.sin_family = sa_family_t(AF_INET)
        place.sin_addr.s_addr = inet_addr("127.0.0.1")
        var size = socklen_t(MemoryLayout<sockaddr_in>.size)
        let socket = socket
        let isBound = withUnsafeMutablePointer(to: &place) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(socket, $0, size) == 0 && listen(socket, 4) == 0 && getsockname(socket, $0, &size) == 0 }
        }
        guard isBound else { throw WerfError(.noAccess) }
        port = UInt16(bigEndian: place.sin_port)
    }
    deinit { close(socket) }
}

/// Starting, watching and ending (US-47, US-50, US-51).
struct PluginHostTests {
    private let bench = try! PluginBench()

    @Test func aPlanComesBackChecked() async throws {
        let answers = try bench.answers(#"{"werf.action.go":{"answer":"plan","title":"T","steps":[{"kind":"rename","from":"ITEM","to":"FOLDER/new.txt"}]}}"#)
        let (host, _) = try await bench.approved(answers + ["--log-calls"])
        let reply = try await host.call(PluginBench.go, bench.request())
        guard case .plan(let plan) = reply.result else { throw WerfError(.notUnderstood) }
        #expect(plan.steps[0].target?.absolute == bench.root + "/items/new.txt" && reply.fresh == nil && bench.exists("items/a.txt"))
        // One process for more calls.
        _ = try await host.call(PluginBench.go, bench.request(["items/b.txt"]))
        #expect(bench.pids.count == 1 && bench.calls.count == 2)
        #expect(await host.timers == 1)
        await host.close()
        #expect(bench.ends == [.quit] && !bench.isAnyLeft)
        #expect(await host.timers == 0)
        #expect(bench.names("state/plugin-profiles").isEmpty && bench.names("state/plugin-fresh").isEmpty)
        #expect(await bench.code(host) == .cancelled)
    }

    @Test func onlyAYesStartsIt() async throws {
        try bench.install([])
        let (host, book) = try bench.host { $0.idle = 60 }
        try await host.refresh()
        #expect(await bench.code(host) == .declined)
        try await host.approve("mu")
        #expect(bench.pids.isEmpty)
        #expect(await bench.code(host) == nil)
        // One more byte, also while its process runs.
        let handle = try FileHandle(forWritingTo: URL(filePath: bench.root + "/state/plugins/mu/plugin.json"))
        try handle.seekToEnd()
        try handle.write(contentsOf: Data([10]))
        #expect(await bench.code(host) == .pluginChanged)
        #expect(await book.info("mu")?.state == .changed)
        // The word that it ended comes a moment after the process is gone.
        #expect(await bench.wait { !bench.isAnyLeft && bench.ends == [.off] })
        #expect(bench.pids.count == 1)
        try FileManager.default.removeItem(atPath: bench.root + "/state/plugins/mu")
        #expect(await bench.code(host) == .gone)
        await host.clean()
        #expect(!bench.exists("state/plugin-data/mu"))
        await host.close()
    }

    /// A read that fails says nothing about what is there: no yes and no data goes (US-46/AC21).
    @Test(arguments: [("state/plugins", 0o000), ("state/plugins", 0o600), ("state/plugins.json", 0o000)])
    func aFailedReadTakesNothing(_ name: String, _ rights: Int) async throws {
        let (host, book) = try await bench.approved(["--log-calls"])
        #expect(await bench.code(host) == nil)
        let (records, list) = (await book.records, bench.text("state/plugins.json"))
        #expect(!records.isEmpty && bench.exists("state/plugin-data/mu/calls.jsonl"))
        let place = bench.root + "/" + name
        let old = try #require(try FileManager.default.attributesOfItem(atPath: place)[.posixPermissions])
        try FileManager.default.setAttributes([.posixPermissions: rights], ofItemAtPath: place)
        defer { try? FileManager.default.setAttributes([.posixPermissions: old], ofItemAtPath: place) }
        await host.clean()
        await #expect(throws: WerfError.self) { try await host.refresh() }
        #expect(await book.records == records)
        #expect(bench.exists("state/plugin-data/mu/calls.jsonl"))
        try FileManager.default.setAttributes([.posixPermissions: old], ofItemAtPath: place)
        #expect(bench.text("state/plugins.json") == list)
        try await host.refresh()
        #expect(await book.info("mu")?.state == .on)
        #expect(await bench.code(host) == nil)
        await host.close()
    }

    @Test func noSandboxNoPlugin() async throws {
        try bench.install([], level: .open)
        let (host, book) = try bench.host(hasSandbox: false)
        try await host.refresh()
        #expect(await book.info("mu")?.state == .noSandbox)
        #expect(await bench.code(host) == .noSandbox)
        await #expect { try await host.approve("mu") } throws: { ($0 as? WerfError)?.code == .noSandbox }
        #expect(bench.pids.isEmpty)
    }

    @Test(arguments: [
        (["--crash-after", "1"], ErrorCode.pluginCrash), (["--hang"], .pluginTime), (["--large", "5"], .pluginLarge), (["--babble"], .pluginForm),
        (["--error"], .pluginForm), (["--fill-fresh", "300"], .pluginDisk),
    ])
    func aFaultEndsItAtOnce(arguments: [String], code: ErrorCode) async throws {
        var arguments = arguments
        if code == .pluginDisk { arguments += try bench.answers(#"{"werf.action.go":{"answer":"text","text":"x"}}"#) + ["--slow", "3"] }
        let (host, book) = try await bench.approved(arguments) { limits in
            limits.times = [.action: 20]
            limits.fresh = 50_000_000
            limits.check = 0.3
            if code == .pluginTime { limits.times = [.action: 0.5] }
        }
        #expect(await bench.code(host) == code)
        #expect(await bench.wait { !bench.isAnyLeft })
        #expect(await book.info("mu")?.faults == 1)
        #expect(bench.names("state/plugin-fresh").isEmpty)
        #expect(await bench.wait { bench.ends == [.fault] })
        #expect(await host.timers == 0)
        #expect(bench.events.withLock { $0.contains { if case .fault("mu", code, _, false) = $0 { true } else { false } } })
        await host.close()
    }

    @Test func aToolThatIsMissing() async throws {
        let column: JSONValue = .object(["kind": "column", "name": "c", "title": "C", "types": .array(["*"]), "value": "text"])
        let (host, _) = try await bench.approved([], kinds: [column])
        #expect(await bench.code(host, PluginPart("mu", .column, "c")) != nil)
        do {
            _ = try await host.call(PluginPart("mu", .column, "c"), .column([bench.item("items/a.txt")]))
            Issue.record("it answered")
        } catch { #expect((error as? PluginFault)?.code == .pluginForm) }
        await host.close()
    }

    @Test func threeFaultsSuspend() async throws {
        let (host, book) = try await bench.approved(["--crash-after", "1"])
        for _ in 0..<3 { #expect(await bench.code(host) == .pluginCrash) }
        #expect(await book.info("mu")?.state == .suspended)
        #expect(await bench.code(host) == .pluginSuspended)
        #expect(bench.pids.count == 3)
        await host.close()
    }

    @Test func memoryIsWatchedForTheWholeGroup() async throws {
        let (host, _) = try await bench.approved(["--leak", "200", "--slow", "20"]) { limits in
            limits.check = 0.3
            limits.memory = 100_000_000
        }
        #expect(await bench.code(host) == .pluginMemory)
        #expect(await bench.wait { !bench.isAnyLeft })
        await host.close()
    }

    @Test func aFullDataFolderKeepsItFromStarting() async throws {
        let (host, _) = try await bench.approved(["--fill", "100"]) { limits in
            limits.check = 0.3
            limits.data = 30_000_000
        }
        _ = await bench.code(host)
        // Between two calls the watch finds it.
        #expect(await bench.wait { !bench.isAnyLeft })
        let started = bench.pids.count
        #expect(await bench.code(host) == .pluginDisk)
        #expect(bench.pids.count == started)
        await host.close()
    }

    @Test func idleEndsItWithEverythingItStarted() async throws {
        let (host, _) = try await bench.approved(["--fork"], level: .open) { $0.idle = 1.5 }
        #expect(await bench.code(host) == nil)
        #expect(await bench.wait { bench.exists("state/plugin-data/mu/copy.txt") })
        let copy = Int32((bench.text("state/plugin-data/mu/copy.txt") ?? "").split(separator: "\n").first ?? "")
        #expect(await bench.wait(12) { bench.ends == [.idle] })
        #expect(!bench.isAnyLeft && copy.map { kill($0, 0) } == -1)
        #expect(await host.timers == 0)
        // The next call starts it again.
        #expect(await bench.code(host) == nil)
        await host.close()
        #expect(bench.pids.count == 2 && !bench.isAnyLeft)
    }

    @Test func contentsAreForOneCall() async throws {
        let (host, _) = try await bench.approved(["--probe", "--stay-inside", "--other", bench.root + "/items/b.txt"], contents: true)
        _ = try await host.call(PluginBench.go, bench.request(["items/a.txt", "items/.env", "items/id_rsa", "items/.hidden", "items"]))
        #expect(bench.probe["read a.txt"] == "ok" && bench.probe["read other b.txt"] == "denied")
        for name in [".env", "id_rsa", ".hidden", "items"] { #expect(bench.probe["read \(name)"] == "denied" && bench.probe["see \(name)"] == "ok", "\(name)") }
        #expect(await bench.wait { bench.ends == [.answered] })
        _ = try await host.call(PluginBench.go, bench.request(["items/next.txt"]))
        #expect(bench.probe["read next.txt"] == "ok" && bench.pids.count == 2)
        await host.close()
        #expect(!bench.isAnyLeft)
    }

    @Test func namesOnlyWithoutContents() async throws {
        let (host, _) = try await bench.approved(["--probe", "--stay-inside"])
        _ = try await host.call(PluginBench.go, bench.request())
        #expect(bench.probe["read a.txt"] == "denied" && bench.probe["see a.txt"] == "ok" && bench.probe["list the folder of a.txt"] == "denied")
        await host.close()
    }

    @Test func aPluginThatAsksWerfGetsNothing() async throws {
        let (host, _) = try await bench.approved(["--callback", "--extra-tool", "werf.action.more", "--noise"] + bench.answers(#"{"werf.action.go":{"answer":"text","text":"hi"}}"#))
        #expect(try await host.call(PluginBench.go, bench.request()).result == .text("hi"))
        await host.close()
        let answers = (bench.text("state/plugin-data/mu/answers.jsonl") ?? "").split(separator: "\n")
        #expect(answers.count == 2 && answers.allSatisfy { $0.contains("-32601") })
        #expect(!bench.exists("state/plugin-data/mu/extra-tool.txt"))
    }

    @Test func newFilesWaitForTheirPlan() async throws {
        let answers = try bench.answers(#"{"werf.action.go":{"answer":"files","files":[{"file":"1.pdf","name":"One.pdf"}]}}"#)
        let (host, _) = try await bench.approved(answers + ["--make", "1.pdf"])
        let first = try await host.call(PluginBench.go, bench.request())
        let fresh = try #require(first.fresh)
        #expect(bench.exists("state/plugin-fresh/\(fresh)/1.pdf"))
        // The first plan still needs its folder, so the second call gets another one.
        let second = try await host.call(PluginBench.go, bench.request())
        #expect(second.fresh != fresh && bench.pids.count == 2)
        await host.release(fresh)
        await host.release(try #require(second.fresh))
        #expect(bench.names("state/plugin-fresh").isEmpty)
        let third = try await host.call(PluginBench.go, bench.request())
        #expect(third.fresh == second.fresh && bench.pids.count == 2)
        await host.release("../plugin-data")
        #expect(bench.exists("state/plugin-data"))
        await host.close()
    }

    @Test(arguments: [["--link", "/etc/hosts"], ["--folder"], []])
    func aFreshFileMustBeOne(arguments: [String]) async throws {
        let name = arguments.first == "--link" ? "link" : arguments.isEmpty ? "../x" : "folder"
        let (host, _) = try await bench.approved(arguments + bench.answers(#"{"werf.action.go":{"answer":"files","files":[{"file":"\#(name)","name":"One.pdf"}]}}"#))
        #expect(await bench.code(host) == .pluginRule)
        #expect(bench.names("state/plugin-fresh").isEmpty)
        await host.close()
    }

    @Test func switchingOffIsNoFault() async throws {
        let (host, book) = try await bench.approved(["--hang"])
        let call = Task { await bench.code(host) }
        #expect(await bench.wait { !bench.pids.isEmpty })
        _ = try await host.set("mu", isOn: false)
        #expect(await call.value == .cancelled)
        #expect(await book.info("mu")?.faults == 0)
        #expect(await bench.wait { bench.ends == [.off] })
        #expect(!bench.isAnyLeft)
        await host.close()
    }

    @Test func aCrashOfWerfLeavesNothing() async throws {
        let (host, _) = try await bench.approved([])
        #expect(await bench.code(host) == nil)
        try FileManager.default.createDirectory(atPath: bench.root + "/state/plugin-fresh/old", withIntermediateDirectories: true)
        // Another start of Werf finds what this one left.
        try await bench.host().host.clean()
        #expect(await bench.wait { !bench.isAnyLeft })
        #expect(bench.names("state/plugin-fresh").isEmpty && bench.names("state/plugin-profiles").isEmpty)
        await host.close()
    }

    /// A20, and the two languages of the trial. A Python of pyenv is one plain program.
    @Test func aPluginInPython() async throws {
        let versions = NSHomeDirectory() + "/.pyenv/versions"
        guard let version = ((try? FileManager.default.contentsOfDirectory(atPath: versions)) ?? []).sorted().last else { return }
        let folder = "\(versions)/\(version)"
        try FileManager.default.createDirectory(atPath: bench.root + "/state/plugins/mu/bin", withIntermediateDirectories: true)
        try bench.write(
            "state/plugins/mu/bin/mu",
            """
            import json, os, subprocess, sys
            for line in sys.stdin:
                m = json.loads(line)
                if "id" not in m: continue
                if m["method"] == "initialize": r = {"protocolVersion": m["params"]["protocolVersion"], "capabilities": {"tools": {}}, "serverInfo": {"name": "p", "version": "1"}}
                elif m["method"] == "tools/list": r = {"tools": [{"name": "werf.action.go", "inputSchema": {"type": "object"}}]}
                else:
                    try: open(m["params"]["arguments"]["items"][0]["path"]).read(1); t = "read"
                    except Exception: t = "denied"
                    try: subprocess.run([sys.executable, "-c", ""]); t += " started"
                    except Exception: t += " denied"
                    r = {"content": [{"type": "text", "text": json.dumps({"answer": "text", "text": t})}]}
                print(json.dumps({"jsonrpc": "2.0", "id": m["id"], "result": r}), flush=True)
            """)
        let runtime: JSONValue = .object(["program": .string(folder + "/bin/python3"), "folder": .string(folder)])
        let (host, book) = try await bench.approved([], contents: true, change: ["runtime": runtime, "arguments": .array([])])
        #expect(try await host.call(PluginBench.go, bench.request()).result == .text("read denied"))
        await host.close()
        // The version is asked once more after each start of Werf.
        let text = try #require(bench.text("state/plugins.json"))
        #expect(text.contains("Python 3"))
        let other = text.replacingOccurrences(of: "Python 3", with: "Python 2")
        try bench.write("state/plugins.json", other)
        let records = await book.records.mapValues { $0.replacingOccurrences(of: "Python 3", with: "Python 2") }
        let later = PluginBook(store: try UserDataFolder(URL(filePath: bench.root + "/state")), clock: bench.clock, records: records)
        let again = PluginHost(try bench.folders, book: later, around: .init(home: bench.root + "/home"), rules: {
            PluginRules(planner: Planner(fs: try! RealFileSystem(root: "/", trashName: ".none")), guarded: [])
        })
        try await again.refresh()
        #expect(await later.info("mu")?.state == .on)
        #expect(await bench.code(again) == .pluginChanged)
        #expect(await later.info("mu")?.state == .changed)
        await again.close()
    }
}
