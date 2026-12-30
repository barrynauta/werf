import Darwin
import Foundation
import WerfCore
import WerfSystem
import os

/// The parts of Werf that a command works with, all inside `--root`.
struct World {
    let fs: RealFileSystem
    let store: StateFolder
    let clock: SystemClock
    let data: DataFolder
    let settings: Settings
    let output: Output
    /// The start disk, and the disks that are mounted inside the root.
    let disks: [ItemPath]
    let state: URL
    let folder: URL
    /// `--root` as it was given; its links are resolved in `folder`.
    let given: String

    static let trashName = ".werf-test-trash"

    init(_ options: GlobalOptions) throws {
        guard let real = realpath(options.root, nil) else { throw Failure.wrongUse("there is no folder \(options.root)") }
        defer { free(real) }
        let root = String(cString: real)
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: root, isDirectory: &isFolder), isFolder.boolValue else {
            throw Failure.wrongUse("\(options.root) is not a folder")
        }
        var fixed: Date?
        if let now = options.now {
            guard let date = Self.date(now) else { throw Failure.wrongUse("--now needs a time such as 2026-12-23T14:05:00Z") }
            fixed = date
        }
        folder = URL(fileURLWithPath: root)
        given = URL(fileURLWithPath: options.root).standardized.path
        do {
            fs = try RealFileSystem(root: root, trashName: Self.trashName, limits: Self.limits(options, root))
            state = folder.appending(path: "state")
            store = try StateFolder(state)
        } catch {
            throw Failure(error)
        }
        clock = SystemClock(fixed: fixed)
        data = DataFolder(folder.appending(path: "config"))
        settings = data.settings()
        output = Output(isJSON: options.json)
        disks = [.root] + Self.mounts(inside: root)
    }

    private static func date(_ text: String) -> Date? {
        (try? Date(text, strategy: .iso8601))
            ?? (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
    }

    private static func limits(_ options: GlobalOptions, _ root: String) throws -> [ItemPath: RealFileSystem.Limits] {
        var limits: [ItemPath: RealFileSystem.Limits] = [:]
        func disk(_ text: String) throws -> ItemPath {
            // A full path to a mount point inside the root is understood too.
            var text = text
            if text == root || text == "/" { text = "" }
            if text.hasPrefix(root + "/") { text = String(text.dropFirst(root.count + 1)) }
            guard let path = try? ItemPath(text) else { throw Failure.wrongUse("the disk \(text) is not inside --root") }
            return path
        }
        for name in options.noTrash { limits[try disk(name), default: .init()].hasTrash = false }
        for name in options.noSafeRename { limits[try disk(name), default: .init()].hasSafeRename = false }
        for pair in options.cannotKeep {
            let parts = pair.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
            guard parts.count == 2, let what = Property(rawValue: parts[0]), what != .attributes else {
                throw Failure.wrongUse("--cannot-keep needs tags, rights or links, and a disk")
            }
            limits[try disk(parts[1]), default: .init()].cannotKeep.insert(what)
        }
        return limits
    }

    private static func mounts(inside root: String) -> [ItemPath] {
        var list: UnsafeMutablePointer<statfs>?
        let count = getmntinfo(&list, MNT_NOWAIT)
        return (0..<Int(count)).compactMap { index in
            guard var info = list?[index] else { return nil }
            let place = withUnsafePointer(to: &info.f_mntonname) {
                $0.withMemoryRebound(to: CChar.self, capacity: Int(MAXPATHLEN)) { String(cString: $0) }
            }
            guard place.hasPrefix(root + "/") else { return nil }
            return try? ItemPath(String(place.dropFirst(root.count + 1)))
        }
    }

    var planner: Planner { Planner(fs: fs, settings: settings) }
    var moves: MovesBook { MovesBook(store: store, clock: clock, days: settings.movesDays) }
    var trash: TrashKeeper { TrashKeeper(fs: fs, disks: disks) }

    func queue(inSession: Bool) -> WerfCore.OperationQueue {
        WerfCore.OperationQueue(
            fs: fs, store: store, clock: clock, settings: settings, waitsWhenFull: inSession,
            keepsJournals: inSession, emit: { [output] in output.print($0) })
    }

    func lock(isExclusive: Bool) throws -> StateLock { try StateLock(state, isExclusive: isExclusive) }

    /// Larger input than this is refused (NFR-04).
    private static let largestInput = 64_000_000

    func read<T: Decodable>(_ type: T.Type, from path: String) throws -> T {
        guard let file = FileHandle(forReadingAtPath: path), let data = try? file.read(upToCount: Self.largestInput + 1)
        else { throw Failure.wrongUse("cannot read \(path)") }
        guard data.count <= Self.largestInput else { throw Failure.wrongUse("\(path) is too large") }
        return try WerfJSON.decode(type, from: data)
    }

    /// Runs a command, and turns an error into its output and exit code.
    func orRefuse(_ body: () throws -> Void) throws {
        do { try body() } catch { throw refusal(error) }
    }

    func orRefuse(_ body: () async throws -> Void) async throws {
        do { try await body() } catch { throw refusal(error) }
    }

    private static let log = Logger(subsystem: "be.nauta.werf", category: "security")

    private func refusal(_ error: any Error) -> Failure {
        let failure = Failure(error)
        if let error = error as? WerfError, failure.code == 1 {
            // A code and no path: names are never logged (WRF-R58, NAT-11).
            Self.log.notice("refused: \(error.code.rawValue, privacy: .public)")
            output.print(Output.Refused(error))
        }
        return failure
    }

    /// Ends this process as a crash would, so that nothing is cleaned up or flushed.
    static let kill: @Sendable () throws -> Void = {
        Darwin.kill(getpid(), SIGKILL)
        while true { sleep(1) }
    }
}
