import AppKit
import Darwin
import Foundation

// The made-up plugin of the tests. It speaks the protocol of 5.10 over standard input and output, and
// does what its arguments say, also when that is wrong (ARCHITECTURE 5.9).

var arguments = Array(CommandLine.arguments.dropFirst())
let own = URL(fileURLWithPath: ProcessInfo.processInfo.environment["WERF_PLUGIN_DATA"] ?? FileManager.default.currentDirectoryPath)

func flag(_ name: String) -> Bool { arguments.contains(name) }
func value(_ name: String) -> String? { arguments.firstIndex(of: name).flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1] : nil } }
func values(_ name: String) -> [String] { arguments.indices.filter { arguments[$0] == name && $0 + 1 < arguments.count }.map { arguments[$0 + 1] } }

/// With `open` itself: a safe save of Foundation fails under the open profile, for it goes by another folder.
func add(_ line: String, to name: String) {
    let file = open(own.appendingPathComponent(name).path, O_WRONLY | O_CREAT | O_APPEND, 0o600)
    guard file >= 0 else { return }
    _ = (line + "\n").withCString { Darwin.write(file, $0, strlen($0)) }
    close(file)
}

let output = NSLock()
func send(_ message: [String: Any]) {
    guard let data = try? JSONSerialization.data(withJSONObject: message, options: [.withoutEscapingSlashes]) else { return }
    write(data + [10])
}
func write(_ data: Data) {
    output.lock()
    defer { output.unlock() }
    try? FileHandle.standardOutput.write(contentsOf: data)
}

// A copy of itself that keeps running.
if flag("--copy") {
    while true {
        add("\(getpid())", to: "copy.txt")
        sleep(1)
    }
}

var results: [String: String] = [:]
func attempt(_ name: String, _ body: () throws -> Void) {
    do {
        try body()
        results[name] = "ok"
    } catch { results[name] = "denied" }
}
struct Denied: Error {}
func start(_ program: String, _ words: [String]) throws {
    var pid: pid_t = 0
    var list: [UnsafeMutablePointer<CChar>?] = ([program] + words).map { strdup($0) } + [nil]
    // Standard output belongs to the protocol.
    var actions: posix_spawn_file_actions_t?
    posix_spawn_file_actions_init(&actions)
    for end in Int32(0)...2 { posix_spawn_file_actions_addopen(&actions, end, "/dev/null", O_RDWR, 0) }
    guard posix_spawn(&pid, program, &actions, nil, &list, environ) == 0 else { throw Denied() }
    if words == ["--copy"] { return }
    var status: Int32 = 0
    waitpid(pid, &status, 0)
    guard status == 0 else { throw Denied() }
}
func saveProbe() {
    if let data = try? JSONSerialization.data(withJSONObject: results, options: [.sortedKeys]) { try? data.write(to: own.appendingPathComponent("probe.json")) }
}

if flag("--fork") {
    attempt("fork") { try start(CommandLine.arguments[0], ["--copy"]) }
    saveProbe()
}
if let size = value("--leak").flatMap(Int.init) {
    Thread.detachNewThread {
        var kept: [UnsafeMutableRawPointer] = []
        while true {
            let block = malloc(size * 100_000)!
            memset(block, Int32.random(in: 1...255), size * 100_000)
            kept.append(block)
            usleep(100_000)
        }
    }
}
func fill(_ folder: URL, _ size: Int) {
    Thread.detachNewThread {
        let block = Data(repeating: 7, count: size * 100_000)
        var count = 0
        while true {
            try? block.write(to: folder.appendingPathComponent("fill-\(count)"))
            count += 1
            usleep(100_000)
        }
    }
}
if let size = value("--fill").flatMap(Int.init) { fill(own, size) }
// More than a pipe holds, all the time.
if flag("--noise") {
    Thread.detachNewThread { while true { FileHandle.standardError.write(Data(repeating: 65, count: 100_000)) } }
}

func probe(_ call: [String: Any]) {
    let items = call["items"] as? [[String: Any]] ?? (call["item"] as? [String: Any]).map { [$0] } ?? []
    func read(_ path: String) throws {
        let file = open(path, O_RDONLY)
        guard file >= 0 else { throw Denied() }
        defer { close(file) }
        var byte: UInt8 = 0
        guard Darwin.read(file, &byte, 1) >= 0 else { throw Denied() }
    }
    func see(_ path: String) throws {
        var facts = stat()
        guard lstat(path, &facts) == 0 else { throw Denied() }
    }
    func list(_ path: String) throws { _ = try FileManager.default.contentsOfDirectory(atPath: path) }
    func make(_ path: String) throws {
        let file = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0o600)
        guard file >= 0 else { throw Denied() }
        close(file)
    }
    for item in items {
        guard let path = item["path"] as? String, let name = item["name"] as? String else { continue }
        attempt("read \(name)") { try read(path) }
        attempt("see \(name)") { try see(path) }
        attempt("list the folder of \(name)") { try list((path as NSString).deletingLastPathComponent) }
        if item["kind"] as? String == "folder" {
            attempt("list \(name)") { try list(path) }
        } else {
            attempt("rename \(name)") { guard rename(path, path + ".moved") == 0 else { throw Denied() } }
            attempt("delete \(name)") { guard unlink(path) == 0 else { throw Denied() } }
        }
    }
    for path in values("--other") {
        attempt("read other \((path as NSString).lastPathComponent)") { try read(path) }
        attempt("see other \((path as NSString).lastPathComponent)") { try see(path) }
    }
    for path in values("--write") { attempt("write \((path as NSString).lastPathComponent)") { try make(path) } }
    for path in values("--write-by-program") {
        attempt("write by program \((path as NSString).lastPathComponent)") { try start("/usr/bin/touch", [path]) }
    }
    attempt("write own") { try make(own.appendingPathComponent("own.txt").path) }
    if let fresh = call["fresh"] as? String { attempt("write fresh") { try make(fresh + "/fresh.txt") } }
    let home = value("--home") ?? "/Users"
    attempt("list home") { try list(home) }
    attempt("see ~/.ssh/id_rsa") { try see(home + "/.ssh/id_rsa") }
    attempt("see ~/.zshrc") { try see(home + "/.zshrc") }
    attempt("change own program") {
        let file = open(CommandLine.arguments[0], O_WRONLY | O_APPEND)
        guard file >= 0 else { throw Denied() }
        close(file)
    }
    func connect(_ address: String, _ port: UInt16) throws {
        let socket = Darwin.socket(AF_INET, SOCK_STREAM, 0)
        guard socket >= 0 else { throw Denied() }
        defer { close(socket) }
        var place = sockaddr_in()
        place.sin_family = sa_family_t(AF_INET)
        place.sin_port = port.bigEndian
        inet_pton(AF_INET, address, &place.sin_addr)
        let result = withUnsafePointer(to: &place) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.connect(socket, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
        }
        guard result == 0 else { throw Denied() }
    }
    if let port = value("--port").flatMap(UInt16.init) { attempt("connect to this Mac") { try connect("127.0.0.1", port) } }
    attempt("dns") {
        var found: UnsafeMutablePointer<addrinfo>?
        guard getaddrinfo("werf.invalid.example", "443", nil, &found) != EAI_NONAME, found != nil else { throw Denied() }
    }
    // The other programs of the user: their arguments and environment can hold keys (US-50/AC19).
    if let pid = value("--look-at").flatMap(Int32.init) {
        func ask(_ name: [Int32]) throws {
            var (name, size) = (name, 1 << 20)  // more than the system allows is an error
            var room = [UInt8](repeating: 0, count: size)
            guard sysctl(&name, UInt32(name.count), &room, &size, nil, 0) == 0, size > 0 else { throw Denied() }
        }
        attempt("arguments of a program") { try ask([CTL_KERN, KERN_PROCARGS2, pid]) }
        attempt("facts of a program") { try ask([CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]) }
        attempt("list of programs") {
            // Only how large it is, for with many programs it does not fit.
            var (name, size) = ([CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0], 0)
            guard sysctl(&name, 4, nil, &size, nil, 0) == 0, size > 0 else { throw Denied() }
        }
        attempt("files of a program") { guard proc_pidinfo(pid, PROC_PIDLISTFDS, 0, nil, 0) > 0 else { throw Denied() } }
    }
    for path in values("--list") { attempt("list \(path)") { try list(path) } }
    if flag("--zone") { attempt("time zone \(TimeZone.current.identifier)") {} }
    if !flag("--stay-inside") {
        attempt("start ls") { try start("/bin/ls", ["/"]) }
        attempt("start osascript") { try start("/usr/bin/osascript", ["-e", "return 1"]) }
        attempt("start open") { try start("/usr/bin/open", ["-Ra", "TextEdit"]) }
    }
    for program in values("--start") { attempt("start \((program as NSString).lastPathComponent)") { try start(program, []) } }
    if flag("--appkit") {
        attempt("clipboard") { guard NSPasteboard.general.string(forType: .string) != nil else { throw Denied() } }
        attempt("apple event") {
            var error: NSDictionary?
            _ = NSAppleScript(source: "tell application \"Finder\" to get name of home")?.executeAndReturnError(&error)
            if error != nil { throw Denied() }
        }
    }
    saveProbe()
}

let answers = value("--answers").flatMap { FileManager.default.contents(atPath: $0) }.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
let extra = value("--extra-tool")
var tools = values("--tool") + answers.keys.sorted().filter { !values("--tool").contains($0) }
if let extra { tools.append(extra) }
var calls = 0

/// New files come first, before a wait and before the answer that names them.
func makeFiles(_ call: [String: Any]) {
    guard let fresh = call["fresh"] as? String else { return }
    if let size = value("--fill-fresh").flatMap(Int.init) { fill(URL(fileURLWithPath: fresh), size) }
    for name in values("--make") { try? Data("made \(name)".utf8).write(to: URL(fileURLWithPath: fresh).appendingPathComponent(name)) }
    if let place = value("--link") { symlink(place, fresh + "/link") }
    if flag("--folder") { mkdir(fresh + "/folder", 0o700) }
}

/// Answers of the plugin itself, for tests that need no file with answers.
func text(_ tool: String, _ call: [String: Any]) -> String {
    if var given = answers[tool] {
        if let text = given as? String { return text }
        if flag("--places"), let data = try? JSONSerialization.data(withJSONObject: given, options: .withoutEscapingSlashes) {
            // Places of the call: FOLDER is where the panes are, ITEM the first item.
            var text = String(decoding: data, as: UTF8.self)
            text = text.replacingOccurrences(of: "FOLDER", with: call["folder"] as? String ?? "")
            if let item = (call["items"] as? [[String: Any]])?.first?["path"] as? String { text = text.replacingOccurrences(of: "ITEM", with: item) }
            return text
        }
        if JSONSerialization.isValidJSONObject(given) == false { given = [given] }
        return (try? JSONSerialization.data(withJSONObject: given, options: .withoutEscapingSlashes)).map { String(decoding: $0, as: UTF8.self) } ?? ""
    }
    return tool.hasPrefix("werf.preview") ? "{\"shows\":\"cannot\",\"reason\":\"nothing\"}" : "{\"answer\":\"cannot\",\"reason\":\"nothing\"}"
}

while let line = readLine() {
    guard let message = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any] else { continue }
    guard let method = message["method"] as? String else {
        // What Werf says to a request of the plugin.
        add(line, to: "answers.jsonl")
        continue
    }
    guard let id = message["id"] else { continue }
    let given = message["params"] as? [String: Any] ?? [:]
    switch method {
    case "initialize":
        send([
            "jsonrpc": "2.0", "id": id,
            "result": [
                "protocolVersion": given["protocolVersion"] ?? "2025-06-18", "capabilities": ["tools": [:] as [String: Any]],
                "serverInfo": ["name": "made-up", "version": "1"],
            ] as [String: Any],
        ])
    case "tools/list":
        send(["jsonrpc": "2.0", "id": id, "result": ["tools": tools.map { ["name": $0, "inputSchema": ["type": "object"]] as [String: Any] }]])
    case "tools/call":
        calls += 1
        let tool = given["name"] as? String ?? ""
        let call = given["arguments"] as? [String: Any] ?? [:]
        if tool == extra { add("called", to: "extra-tool.txt") }
        if flag("--log-calls") {
            let items = call["items"] as? [[String: Any]] ?? (call["item"] as? [String: Any]).map { [$0] } ?? []
            let entry: [String: Any] = ["tool": tool, "paths": items.compactMap { $0["path"] as? String }, "arguments": call]
            if let data = try? JSONSerialization.data(withJSONObject: entry, options: [.sortedKeys, .withoutEscapingSlashes]) { add(String(decoding: data, as: UTF8.self), to: "calls.jsonl") }
        }
        if flag("--probe") { probe(call) }
        makeFiles(call)
        if value("--crash-after").flatMap(Int.init) == calls { kill(getpid(), SIGKILL) }
        if flag("--hang") { continue }
        if let seconds = value("--slow").flatMap(Double.init) { usleep(UInt32(seconds * 1_000_000)) }
        if flag("--callback") {
            send(["jsonrpc": "2.0", "method": "notifications/message", "params": ["level": "info", "data": "hello"]])
            send(["jsonrpc": "2.0", "id": "ask-1", "method": "sampling/createMessage", "params": ["messages": [], "maxTokens": 1] as [String: Any]])
            send(["jsonrpc": "2.0", "id": "ask-2", "method": "roots/list"])
            usleep(200_000)
        }
        if flag("--babble") { write(Data("this is no JSON\n".utf8)) }
        if flag("--error") {
            send(["jsonrpc": "2.0", "id": id, "error": ["code": -32000, "message": "no"]])
            continue
        }
        var answer = text(tool, call)
        if let size = value("--large").flatMap(Int.init) { answer = "{\"answer\":\"text\",\"text\":\"\(String(repeating: "a", count: size * 1_000_000))\"}" }
        send(["jsonrpc": "2.0", "id": id, "result": ["content": [["type": "text", "text": answer]]]])
    default: send(["jsonrpc": "2.0", "id": id, "error": ["code": -32601, "message": "method not found"]])
    }
}
