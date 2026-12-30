import Darwin
import Foundation
import PluginSchema

/// Starts a plugin as PluginHost of Werf does (ARCHITECTURE 6.14): under the profile of its level, with the
/// same environment, in a process group of its own. It sends one call per start, and checks the answer
/// against the schemas of `plugins/protocol` and the rules that need the call to judge.
public final class TestHost {
    public struct Fault: Error, CustomStringConvertible {
        public var description: String
        init(_ description: String) { self.description = description }
    }

    /// Its own temporary folder; gone with the host.
    public let folder: URL
    /// Where the plugin may keep something, and where it puts new files.
    public var own: URL { folder.appending(path: "own") }
    public var fresh: URL { folder.appending(path: "fresh") }
    /// A place for the files of a test.
    public var files: URL { folder.appending(path: "files") }
    public let manifest: [String: Any]
    public var environment: [String: String] = [:]
    private let plugin: URL
    private let schemas: URL
    private let profiles: URL

    /// `plugin` is the folder with `plugin.json`.
    public init(_ plugin: URL) throws {
        let here = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../..").standardized
        profiles = here.appending(path: "profiles")
        schemas = here.appending(path: "../protocol/schemas").standardized
        let data = try Data(contentsOf: plugin.appending(path: "plugin.json"))
        let faults = try Schema(schemas.appending(path: "manifest.json")).faults(data)
        guard faults.isEmpty, let manifest = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw Fault("plugin.json: \(faults)") }
        guard manifest["id"] as? String == plugin.lastPathComponent else { throw Fault("the folder does not have the name of the plugin") }
        self.manifest = manifest
        self.plugin = URL(filePath: Self.real(plugin.path))
        folder = URL(filePath: Self.real(FileManager.default.temporaryDirectory.path)).appending(path: "plugin-test-\(UUID().uuidString.prefix(8))")
        for place in [own, files] { try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true) }
    }

    deinit { try? FileManager.default.removeItem(at: folder) }

    /// The item as Werf sends it.
    public static func item(_ file: URL) throws -> [String: Any] {
        let values = try FileManager.default.attributesOfItem(atPath: file.path)
        let type = values[.type] as? FileAttributeType
        return [
            "path": file.path, "name": file.lastPathComponent, "size": type == .typeRegular ? values[.size] ?? NSNull() : NSNull(),
            "modified": (values[.modificationDate] as? Date)?.formatted(.iso8601) ?? NSNull(),
            "kind": type == .typeDirectory ? "folder" : type == .typeSymbolicLink ? "link" : "file",
        ]
    }

    public func action(_ name: String, _ items: [URL], folder: URL? = nil, input: String? = nil) throws -> [String: Any] {
        let answers = entry("action", name)?["answers"] as? [String] ?? []
        let items = try items.map(Self.item)
        try? FileManager.default.removeItem(at: fresh)
        if answers.contains("files") { try FileManager.default.createDirectory(at: fresh, withIntermediateDirectories: false) }
        return try call("action", name, [
            "items": items, "folder": (folder ?? files).path, "otherFolder": NSNull(), "input": input ?? NSNull(),
            "fresh": answers.contains("files") ? fresh.path : NSNull(),
        ])
    }

    /// The values by the name of the item; an empty cell is not in it.
    public func column(_ name: String, _ items: [URL]) throws -> [String: Any] {
        let answer = try call("column", name, ["items": items.map(Self.item)])
        let sent = Set(items.map(\.path))
        var values: [String: Any] = [:]
        for cell in answer["values"] as? [[String: Any]] ?? [] {
            guard let path = cell["path"] as? String, sent.contains(path) else { throw Fault("a value for an item that was not sent") }
            guard let value = cell["value"], !(value is NSNull) else { continue }
            let isRight = switch entry("column", name)?["value"] as? String {
            case "text": value is String
            case "date": (value as? String).flatMap { try? Date($0, strategy: .iso8601) } != nil
            default: value is NSNumber
            }
            guard isRight else { throw Fault("a value of the wrong type: \(value)") }
            values[(path as NSString).lastPathComponent] = value
        }
        return values
    }

    public func source(_ name: String, _ input: String? = nil) throws -> [String: Any] { try call("source", name, ["input": input ?? NSNull()]) }

    public func preview(_ name: String, _ item: URL) throws -> [String: Any] { try call("preview", name, ["item": Self.item(item)]) }

    private func entry(_ kind: String, _ name: String) -> [String: Any]? {
        (manifest["kinds"] as? [[String: Any]])?.first { $0["kind"] as? String == kind && $0["name"] as? String == name }
    }

    // MARK: One start and one call

    public func call(_ kind: String, _ name: String, _ arguments: [String: Any]) throws -> [String: Any] {
        guard let entry = entry(kind, name) else { throw Fault("the manifest has no \(kind) \(name)") }
        let sent = try JSONSerialization.data(withJSONObject: arguments)
        var faults = try Schema(schemas.appending(path: "\(kind).call.json")).faults(sent)
        guard faults.isEmpty else { throw Fault("this call is not one of Werf: \(faults)") }
        let items = (arguments["items"] as? [[String: Any]] ?? [arguments["item"] as? [String: Any]].compactMap(\.self))
        let text = try talk("werf.\(kind).\(name)", arguments, items)
        guard text.utf8.count <= 4 << 20 else { throw Fault("larger than 4 MB") }
        faults = try Schema(schemas.appending(path: "\(kind).answer.json")).faults(Data(text.utf8))
        guard faults.isEmpty, let answer = try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] else { throw Fault("\(text.prefix(300)): \(faults)") }
        if let form = answer["answer"] as? String, form != "cannot", !(entry["answers"] as? [String] ?? []).contains(form) { throw Fault("\(form) is not in answers") }
        let places = Set(items.compactMap { $0["path"] as? String })
        for step in answer["steps"] as? [[String: Any]] ?? [] {
            if let from = step["from"] as? String, !places.contains(from) { throw Fault("a step takes \(from), which was not sent") }
        }
        for file in answer["files"] as? [[String: Any]] ?? [] {
            var facts = stat()
            let path = fresh.appending(path: file["file"] as? String ?? "").path
            guard lstat(path, &facts) == 0, facts.st_mode & S_IFMT == S_IFREG else { throw Fault("\(path) is no file") }
        }
        return answer
    }

    private func talk(_ tool: String, _ arguments: [String: Any], _ items: [[String: Any]]) throws -> String {
        let program = Self.real(plugin.appending(path: manifest["program"] as? String ?? "").path)
        let runtime = manifest["runtime"] as? [String: Any]
        let runtimeProgram = (runtime?["program"] as? String).map(Self.real) ?? program
        let runtimeFolder = (runtime?["folder"] as? String).map(Self.real) ?? plugin.path
        let isContained = manifest["level"] as? String != "open"
        let profile = folder.appending(path: "profile.sb")
        try self.profile(isContained, runtimeFolder, items).write(to: profile, atomically: false, encoding: .utf8)
        var words = ["/usr/bin/sandbox-exec", "-f", profile.path]
        for (name, value) in [("PLUGIN", plugin.path), ("PROGRAM", program), ("RUNTIME", runtimeFolder), ("RUNTIME_PROGRAM", runtimeProgram), ("OWN", own.path), ("FRESH", fresh.path)] {
            words += ["-D", "\(name)=\(value)"]
        }
        if runtime != nil { words.append(runtimeProgram) }
        words += [program] + (manifest["arguments"] as? [String] ?? [])
        var values = ["PATH": "/usr/bin:/bin", "LANG": "en_US.UTF-8", "WERF_PLUGIN_DATA": own.path]
        values["HOME"] = isContained ? own.path : files.path
        if isContained { values["TMPDIR"] = own.path }
        let process = try Child(words, values.merging(environment) { $1 }, own.path)
        defer { process.end() }
        var number = 0
        func ask(_ method: String, _ given: [String: Any]) throws -> [String: Any] {
            number += 1
            try process.send(["jsonrpc": "2.0", "id": number, "method": method, "params": given])
            let answer = try process.line(seconds: 60)
            guard answer["id"] as? Int == number, let result = answer["result"] as? [String: Any] else { throw Fault("\(method): \(answer)") }
            return result
        }
        _ = try ask("initialize", ["protocolVersion": "2025-06-18", "capabilities": [String: Any](), "clientInfo": ["name": "test-host", "version": "1"]])
        try process.send(["jsonrpc": "2.0", "method": "notifications/initialized"])
        let tools = try ask("tools/list", [:])["tools"] as? [[String: Any]] ?? []
        for entry in manifest["kinds"] as? [[String: Any]] ?? [] {
            let wanted = "werf.\(entry["kind"] ?? "").\(entry["name"] ?? "")"
            guard tools.contains(where: { $0["name"] as? String == wanted }) else { throw Fault("the tool \(wanted) is missing") }
        }
        let content = try ask("tools/call", ["name": tool, "arguments": arguments])["content"] as? [[String: Any]] ?? []
        guard content.count == 1, let text = content[0]["text"] as? String else { throw Fault("not one text: \(content)") }
        return text
    }

    /// The text of the trial, and the rules that PluginHost adds for this call.
    private func profile(_ isContained: Bool, _ runtime: String, _ items: [[String: Any]]) throws -> String {
        var text = try String(contentsOf: profiles.appending(path: isContained ? "contained-r1.sb" : "open-r1.sb"), encoding: .utf8)
        func rule(_ words: String, _ path: String) {
            text += "\n(allow \(words) \"\(path.replacing("\\", with: "\\\\").replacing("\"", with: "\\\""))\"))"
        }
        guard isContained else {
            for place in manifest["writes"] as? [String] ?? [] { rule("file-write* (subpath", place) }
            return text
        }
        let sent = items.compactMap { $0["path"] as? String }
        var above: Set<String> = []
        for place in [plugin.path, runtime, own.path, fresh.path] + sent {
            var folder = (place as NSString).deletingLastPathComponent
            while folder != "/", above.insert(folder).inserted { folder = (folder as NSString).deletingLastPathComponent }
        }
        for place in above.sorted() + sent { rule("file-read-metadata (literal", place) }
        for item in items where manifest["contents"] as? Bool == true && item["kind"] as? String == "file" && !(item["name"] as? String ?? ".").hasPrefix(".") {
            rule("file-read* (literal", item["path"] as? String ?? "")
        }
        return text
    }

    private static func real(_ path: String) -> String {
        guard let real = realpath(path, nil) else { return path }
        defer { free(real) }
        return String(cString: real)
    }
}

/// A process with a pipe to it and one from it.
private final class Child {
    private var pid: pid_t = 0
    private let input: Int32
    private let output: Int32
    private var rest = Data()

    init(_ words: [String], _ environment: [String: String], _ folder: String) throws {
        var one: [Int32] = [0, 0], other: [Int32] = [0, 0]
        guard pipe(&one) == 0, pipe(&other) == 0 else { throw TestHost.Fault("no pipe") }
        (input, output) = (one[1], other[0])
        var actions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&actions)
        defer { posix_spawn_file_actions_destroy(&actions) }
        posix_spawn_file_actions_adddup2(&actions, one[0], 0)
        posix_spawn_file_actions_adddup2(&actions, other[1], 1)
        posix_spawn_file_actions_addinherit_np(&actions, 2)
        posix_spawn_file_actions_addchdir(&actions, folder)
        var attributes: posix_spawnattr_t?
        posix_spawnattr_init(&attributes)
        defer { posix_spawnattr_destroy(&attributes) }
        posix_spawnattr_setpgroup(&attributes, 0)
        posix_spawnattr_setflags(&attributes, Int16(POSIX_SPAWN_SETPGROUP | POSIX_SPAWN_CLOEXEC_DEFAULT))
        var list: [UnsafeMutablePointer<CChar>?] = words.map { strdup($0) } + [nil]
        var values: [UnsafeMutablePointer<CChar>?] = environment.map { strdup("\($0.key)=\($0.value)") } + [nil]
        defer { (list + values).forEach { free($0) } }
        let code = posix_spawn(&pid, words[0], &actions, &attributes, &list, &values)
        close(one[0])
        close(other[1])
        guard code == 0 else { throw TestHost.Fault("it does not start: \(code)") }
        _ = fcntl(input, F_SETNOSIGPIPE, 1)
    }

    func send(_ message: [String: Any]) throws {
        let data = try JSONSerialization.data(withJSONObject: message, options: .withoutEscapingSlashes) + Data("\n".utf8)
        var sent = 0
        while sent < data.count {
            let count = data.withUnsafeBytes { write(input, $0.baseAddress! + sent, data.count - sent) }
            guard count > 0 else { throw TestHost.Fault("it does not read") }
            sent += count
        }
    }

    func line(seconds: Double) throws -> [String: Any] {
        let end = Date.now.addingTimeInterval(seconds)
        var part = [UInt8](repeating: 0, count: 1 << 16)
        while true {
            if let stop = rest.firstIndex(of: 10) {
                let line = Data(rest[..<stop])
                rest = Data(rest[(stop + 1)...])
                guard let message = try? JSONSerialization.jsonObject(with: line) as? [String: Any] else { throw TestHost.Fault("not JSON: \(String(decoding: line.prefix(200), as: UTF8.self))") }
                return message
            }
            var wait = pollfd(fd: output, events: Int16(POLLIN), revents: 0)
            guard poll(&wait, 1, Int32(max(end.timeIntervalSinceNow, 0) * 1000)) > 0 else { throw TestHost.Fault("no answer in \(seconds) seconds") }
            let count = read(output, &part, part.count)
            guard count > 0 else { throw TestHost.Fault("it ended during the call") }
            rest += part[..<count]
        }
    }

    /// Closes its input and gives it a moment; then the whole group goes.
    func end() {
        close(input)
        var status: Int32 = 0
        for _ in 0..<100 where waitpid(pid, &status, WNOHANG) == 0 { usleep(10_000) }
        kill(-pid, SIGKILL)
        _ = waitpid(pid, &status, 0)
        close(output)
    }
}
