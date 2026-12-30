import Darwin
import Foundation
import Testing

@testable import WerfCore

/// Any line that the test program prints.
struct Line: Decodable {
    struct Item: Decodable {
        var n: Int
        var state: String
        var reason: String?
        var detail: String?
        var found: String?
        var notKept: [String]?
        var target: String?
        var trashedTo: String?
    }
    var type: String?
    var id: String?
    var run: String?
    var state: String?
    var reason: String?
    var detail: String?
    var n: Int?
    var call: String?
    var at: String?
    var file: String?
    var bytes: Int64?
    var unfinishedRuns: Int?
    var moves: Int?
    var results: [Item]?
    var count: Int?

    private enum CodingKeys: CodingKey {
        case type, id, run, state, reason, detail, n, call, at, file, bytes, unfinishedRuns, moves, items
    }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        func get<T: Decodable>(_ key: CodingKeys) -> T? { try? values.decode(T.self, forKey: key) }
        (type, id, run, state) = (get(.type), get(.id), get(.run), get(.state))
        (reason, detail, n, call) = (get(.reason), get(.detail), get(.n), get(.call))
        (at, file, bytes) = (get(.at), get(.file), get(.bytes))
        (unfinishedRuns, moves, results, count) = (get(.unfinishedRuns), get(.moves), get(.items), get(.items))
    }

    static func read(_ text: String) -> [Line] {
        text.split(separator: "\n").compactMap { try? JSONDecoder().decode(Line.self, from: Data($0.utf8)) }
    }
}

struct Answer {
    var code: Int32
    var text: String
    var error: String
    var lines: [Line] { Line.read(text) }
    var result: Line? { lines.last { $0.type == "result" } }
}

/// Runs the real test program, as a process of its own.
struct Tool: Sendable {
    let disks: Disks
    var options: [String] = []
    var root: URL { disks.root }

    private final class Place {}
    static let program = Bundle(for: Place.self).bundleURL.deletingLastPathComponent().appending(path: "werfcore-test")

    func process(_ arguments: [String]) -> Process {
        let process = Process()
        process.executableURL = Self.program
        process.arguments = ["--root", root.path, "--json"] + options + arguments
        // The coverage data of these processes is not wanted, and must not land in the working folder.
        process.environment = ProcessInfo.processInfo.environment.merging(["LLVM_PROFILE_FILE": "/dev/null"]) { $1 }
        return process
    }

    @discardableResult
    func run(_ arguments: String..., sandboxed: Bool = false) throws -> Answer {
        let process = process(arguments)
        if sandboxed {
            // The system stops every write outside the root (and /dev, for the output).
            let rules = """
                (version 1)(allow default)(deny file-write*)
                (allow file-write* (subpath "\(root.path)") (subpath "/dev"))
                """
            process.arguments = ["-p", rules, Self.program.path] + process.arguments!
            process.executableURL = URL(fileURLWithPath: "/usr/bin/sandbox-exec")
        }
        let place = FileManager.default.temporaryDirectory.appending(path: "werf-out-\(UUID().uuidString)")
        let files = ["out", "err"].map { place.appendingPathExtension($0) }
        defer { for file in files { try? FileManager.default.removeItem(at: file) } }
        for file in files { FileManager.default.createFile(atPath: file.path, contents: nil) }
        process.standardOutput = try FileHandle(forWritingTo: files[0])
        process.standardError = try FileHandle(forWritingTo: files[1])
        process.standardInput = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        return Answer(
            code: process.terminationReason == .uncaughtSignal ? 128 + process.terminationStatus : process.terminationStatus,
            text: try String(contentsOf: files[0], encoding: .utf8), error: try String(contentsOf: files[1], encoding: .utf8))
    }

    /// Writes a file in `config/` of the root, and returns its place.
    func input(_ text: String) throws -> String {
        let folder = root.appending(path: "input")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: UUID().uuidString)
        try Data(text.utf8).write(to: file)
        return file.path
    }

    func plan(_ request: String) throws -> String {
        let answer = try run("plan", input(request))
        try #require(answer.code == 0, "\(answer.text) \(answer.error)")
        return try input(answer.text)
    }

    func write(_ path: String, _ text: String) throws {
        let file = root.appending(path: path)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: file)
    }

    func text(_ path: String) -> String? { try? String(contentsOf: root.appending(path: path), encoding: .utf8) }
    func names(_ path: String) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: root.appending(path: path).path)) ?? []).sorted()
    }
    func remove(_ paths: String...) { for path in paths { try? FileManager.default.removeItem(at: root.appending(path: path)) } }
}

/// The `session` command, with lines written to it while it runs.
final class ToolSession {
    struct Unexpected: Error { var text: String }

    private let process: Process
    private let input = Pipe()
    private let output = Pipe()
    private var rest = Data()
    private(set) var lines: [Line] = []

    init(_ tool: Tool) throws {
        process = tool.process(["session"])
        process.standardInput = input
        process.standardOutput = output
        try process.run()
    }

    func send(_ line: String) throws { try input.fileHandleForWriting.write(contentsOf: Data((line + "\n").utf8)) }

    /// The next line for which the test holds, with the text it was read from.
    @discardableResult
    func next(_ isWanted: (Line) -> Bool) throws -> (line: Line, text: String) {
        while true {
            while let end = rest.firstIndex(of: 10) {
                let text = String(decoding: rest[..<end], as: UTF8.self)
                rest = Data(rest[(end + 1)...])
                guard let line = Line.read(text).first else { continue }
                lines.append(line)
                if isWanted(line) { return (line, text) }
                // Waiting on would never end.
                if line.type == "refused" || line.type == "error" { throw Unexpected(text: text) }
            }
            let data = output.fileHandleForReading.availableData
            if data.isEmpty { throw CocoaError(.fileReadCorruptFile) }
            rest += data
        }
    }

    func plan(_ request: String) throws -> String {
        try send(#"{"do":"plan","request":\#(request)}"#)
        return try next { $0.type == "plan" }.text
    }

    /// A test that fails halfway does not leave the program behind.
    deinit { if process.isRunning { process.terminate() } }

    /// Ends the input and returns the exit code.
    func end() throws -> Int32 {
        try input.fileHandleForWriting.close()
        while !output.fileHandleForReading.availableData.isEmpty {}
        process.waitUntilExit()
        return process.terminationStatus
    }
}
