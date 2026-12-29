import Darwin
import Foundation
import Synchronization
import WerfCore

/// Asks the installed git about one folder (I7). The options that keep it quiet are in `GitCall`.
public struct GitReader: Sendable {
    let git: String
    /// WerfLink, which starts git without the right to download online only files.
    let helper: String
    let environment: [String: String]
    /// Hears about every start of git.
    let willStart: @Sendable () -> Void

    public init(git: String, helper: String, environment: [String: String], willStart: @escaping @Sendable () -> Void = {}) {
        self.git = git
        self.helper = helper
        self.environment = environment
        self.willStart = willStart
    }

    /// The git that is on this Mac. `/usr/bin/git` itself is only a door: without Apple's command line
    /// tools it opens an install window, so it is never started.
    public static func installed() -> String? {
        let developer = ["/var/db/xcode_select_link", "/Library/Developer/CommandLineTools", "/Applications/Xcode.app/Contents/Developer"]
        let places = developer.map { $0 + "/usr/bin/git" } + ["/opt/homebrew/bin/git", "/usr/local/bin/git"]
        return places.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    /// Blocks until git answered or `isOver` says that it takes too long.
    public func status(of folder: String, isOver: @escaping @Sendable () -> Bool) -> Result<GitStatus, GitSilence> {
        func ask(_ arguments: [String], filters: Data = Data()) -> (end: Programs.End, output: Data, error: Data) {
            willStart()
            return Programs.read(
                helper, ["git", git] + arguments, environment: GitCall.environment(environment, filters: filters), folder: folder, isOver: isOver)
        }
        let place = ask(GitCall.place(of: folder))
        guard place.end == .code(0) else {
            if place.end == .noAnswer { return .failure(.slow) }
            let why = String(decoding: place.error, as: UTF8.self)
            return .failure(why.contains("not a git repository") ? .none : .failed)
        }
        // The folder can have a line break in its name, so the last line is taken off from behind.
        var lines = String(decoding: place.output, as: UTF8.self).split(separator: "\n", omittingEmptySubsequences: false)
        while lines.last?.isEmpty == true { lines.removeLast() }
        // Only "false" says that this is a place without files of a repository, as `.git` itself.
        let isInside = lines.popLast()
        guard isInside == "true" else { return .failure(isInside == "false" ? .none : .failed) }
        let prefix = lines.joined(separator: "\n")
        guard prefix.isEmpty || prefix.hasSuffix("/") else { return .failure(.failed) }
        let filters = ask(GitCall.filters(in: folder))
        // 1 means that no setting has such a name.
        guard filters.end == .code(0) || filters.end == .code(1) else { return .failure(filters.end == .noAnswer ? .slow : .failed) }
        let status = ask(GitCall.status(in: folder, filters: filters.output), filters: filters.output)
        guard status.end == .code(0) else { return .failure(status.end == .noAnswer ? .slow : .failed) }
        guard var answer = GitStatus(status.output, prefix: prefix) else { return .failure(.failed) }
        answer.repository = Self.repository(folder, prefix)
        return .success(answer)
    }

    /// `.git` at the top of the repository. In a second work tree it is a file that names the place.
    private static func repository(_ folder: String, _ prefix: String) -> String? {
        var top = URL(filePath: folder)
        for _ in prefix.split(separator: "/") { top.deleteLastPathComponent() }
        let place = top.appending(path: ".git")
        guard let text = try? String(contentsOf: place, encoding: .utf8), text.hasPrefix("gitdir: ") else { return place.path }
        let named = text.dropFirst(8).trimmingCharacters(in: .newlines)
        return named.hasPrefix("/") ? named : top.appending(path: named).standardized.path
    }
}

extension GitSilence: Error {}

extension Programs {
    /// More than this no answer has.
    private static let most = 256_000_000

    /// Runs a program and gives all that it wrote. It is stopped as soon as `isOver` says so.
    public static func read(
        _ program: String, _ arguments: [String], environment: [String: String], folder: String, isOver: () -> Bool
    ) -> (end: End, output: Data, error: Data) {
        let process = Process()
        process.executableURL = URL(filePath: program)
        process.arguments = arguments
        process.environment = environment.merging(["PWD": folder]) { $1 }
        process.currentDirectoryURL = URL(filePath: folder)
        process.standardInput = FileHandle.nullDevice
        let ended = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in ended.signal() }
        let read = DispatchGroup()
        let streams = [Stream(), Stream()]
        process.standardOutput = streams[0].pipe
        process.standardError = streams[1].pipe
        do { try process.run() } catch { return (.notStarted, Data(), Data()) }
        for stream in streams {
            read.enter()
            Thread.detachNewThread {
                stream.readAll(most: most)
                read.leave()
            }
        }
        while ended.wait(timeout: .now() + .milliseconds(20)) != .success {
            guard isOver() else { continue }
            process.terminate()
            if ended.wait(timeout: .now() + 0.5) != .success { kill(process.processIdentifier, SIGKILL) }
            return (.noAnswer, Data(), Data())
        }
        // A child of the program could keep the pipe open.
        guard read.wait(timeout: .now() + 2) == .success else { return (.noAnswer, Data(), Data()) }
        let code = process.terminationReason == .exit ? process.terminationStatus : 128 + process.terminationStatus
        return (.code(code), streams[0].data.withLock { $0 }, streams[1].data.withLock { $0 })
    }

    private final class Stream: Sendable {
        let pipe = Pipe()
        let data = Mutex(Data())

        func readAll(most: Int) {
            let file = pipe.fileHandleForReading
            while let block = try? file.read(upToCount: 1 << 18), !block.isEmpty {
                data.withLock { if $0.count < most { $0 += block } }
            }
        }
    }
}
