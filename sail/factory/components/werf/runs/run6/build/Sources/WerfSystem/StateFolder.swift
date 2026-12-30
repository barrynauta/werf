import Darwin
import Foundation
import WerfCore

/// The state folder on disk (5.3): readable by the user only, and not in a backup.
public struct StateFolder: StateStore {
    private let folder: URL
    private var journalFolder: URL { folder.appending(path: "journal") }
    private var moves: URL { folder.appending(path: "moves.jsonl") }

    public init(_ folder: URL) throws {
        self.folder = folder
        for place in [folder, folder.appending(path: "journal")] {
            try FileManager.default.createDirectory(
                at: place, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        }
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var place = folder
        try? place.setResourceValues(values)
    }

    func place(_ name: String) -> URL { folder.appending(path: name) }

    private func journal(_ run: RunID) -> URL { journalFolder.appending(path: "\(run).jsonl") }

    private func lines(_ url: URL) throws -> [Data] {
        try Data(contentsOf: url).split(separator: UInt8(ascii: "\n")).map { Data($0) }
    }

    public func journals() throws -> [RunID] {
        try FileManager.default.contentsOfDirectory(atPath: journalFolder.path).sorted().compactMap { name in
            guard name.hasSuffix(".jsonl") else { return nil }
            return try? RunID(String(name.dropLast(6)))
        }
    }

    public func readJournal(_ run: RunID) throws -> [Data] { try lines(journal(run)) }

    public func createJournal(_ run: RunID, firstLine: Data) throws {
        let place = journal(run)
        do { try write(firstLine, to: place, flags: O_CREAT | O_EXCL) } catch let error as WerfError {
            // A journal without its first line would stand in the way of the same plan later.
            if error.code != .notPermittedAction { unlink(place.path) }
            throw error
        }
    }

    public func appendJournal(_ run: RunID, line: Data) throws {
        try write(line, to: journal(run), flags: O_APPEND)
    }

    public func removeJournal(_ run: RunID) throws {
        guard unlink(journal(run).path) == 0 || errno == ENOENT else { throw failure() }
    }

    public func setAsideJournal(_ run: RunID, as name: String) throws -> String {
        var free = name
        var count = 1
        while renamex_np(journal(run).path, journalFolder.appending(path: free).path, UInt32(RENAME_EXCL)) != 0 {
            guard errno == EEXIST, count < 1000 else { throw failure() }
            count += 1
            free = "\(name)-\(count)"
        }
        return free
    }

    private func write(_ line: Data, to url: URL, flags: Int32) throws {
        let file = open(url.path, O_WRONLY | O_NOFOLLOW | flags, 0o600)
        guard file >= 0 else { throw failure() }
        defer { close(file) }
        let end = lseek(file, 0, SEEK_END)
        do { try write(line + [UInt8(ascii: "\n")], to: file) } catch {
            // Half a line would make the journal unreadable once another line follows it.
            if end >= 0 { ftruncate(file, end) }
            throw error
        }
    }

    private func write(_ data: Data, to file: Int32) throws {
        var rest = data[...]
        while !rest.isEmpty {
            let count = rest.withUnsafeBytes { Darwin.write(file, $0.baseAddress, $0.count) }
            guard count > 0 else { throw failure() }
            rest = rest.dropFirst(count)
        }
        // A barrier: nothing that is written later reaches the disk before this line.
        if fcntl(file, F_BARRIERFSYNC) != 0, fsync(file) != 0 { throw failure() }
    }

    private func failure() -> WerfError {
        switch errno {
        case ENOSPC, EDQUOT: WerfError(.diskFull)
        case EEXIST: WerfError(.notPermittedAction, detail: .alreadyRan)
        case ENOENT: WerfError(.gone)
        default: WerfError(.noAccess)
        }
    }

    public func readMoves() throws -> [Data] {
        FileManager.default.fileExists(atPath: moves.path) ? try lines(moves) : []
    }

    public func updateMoves(_ change: ([Data]) throws -> [Data]) throws {
        let lock = try StateLock(folder, name: "moves.lock", isExclusive: true, waits: true)
        defer { withExtendedLifetime(lock) {} }
        let lines = try change(readMoves())
        let new = moves.appendingPathExtension("new")
        let file = open(new.path, O_WRONLY | O_CREAT | O_TRUNC | O_NOFOLLOW, 0o600)
        guard file >= 0 else { throw failure() }
        defer { close(file) }
        try write(Data(lines.map { $0 + [UInt8(ascii: "\n")] }.joined()), to: file)
        guard rename(new.path, moves.path) == 0 else { throw failure() }
    }

    /// The question of "Empty" that waits for its answer: the items that were counted for it.
    private var question: URL { folder.appending(path: "trash-question.json") }

    public func saveQuestion(_ items: [TrashKeeper.Entry]) throws {
        try WerfJSON.encode(items).write(to: question, options: .atomic)
        chmod(question.path, 0o600)
    }

    public func takeQuestion() -> [TrashKeeper.Entry]? {
        guard let data = try? Data(contentsOf: question) else { return nil }
        try? FileManager.default.removeItem(at: question)
        return try? WerfJSON.decode([TrashKeeper.Entry].self, from: data)
    }
}

extension StateFolder {
    /// What the user chose in the state folder (6.5), such as each yes to a plugin.
    public func readAccess() -> AccessMemory {
        (try? Data(contentsOf: place("access.json"))).flatMap { try? WerfJSON.decode(AccessMemory.self, from: $0) } ?? AccessMemory()
    }

    public func writeAccess(_ access: AccessMemory) throws {
        try WerfJSON.encode(access).write(to: place("access.json"), options: .atomic)
        chmod(place("access.json").path, 0o600)
    }
}

/// A lock on a file, which ends with the process. Runs share the lock of the state folder; a
/// recovery needs it alone, so it never touches the files of a run that is alive.
public final class StateLock: Sendable {
    private let file: Int32

    public init(_ folder: URL, name: String = "lock", isExclusive: Bool, waits: Bool = false) throws {
        file = open(folder.appending(path: name).path, O_RDWR | O_CREAT | O_CLOEXEC, 0o600)
        guard file >= 0 else { throw WerfError(.noAccess) }
        guard flock(file, (isExclusive ? LOCK_EX : LOCK_SH) | (waits ? 0 : LOCK_NB)) == 0 else {
            throw WerfError(.notPermittedAction, detail: .running)
        }
    }

    deinit { close(file) }
}

/// The data folder (5.3), read only in this build.
public struct DataFolder: Sendable {
    private let folder: URL

    public init(_ folder: URL) { self.folder = folder }

    /// Larger files than this are not Werf's (NFR-04).
    private static let largest = 16_000_000

    private func read(_ name: String) throws -> Data {
        let file = try FileHandle(forReadingFrom: folder.appending(path: name))
        defer { try? file.close() }
        let data = try file.read(upToCount: Self.largest + 1) ?? Data()
        return data.count > Self.largest ? Data() : data
    }

    public func settings() -> Settings {
        (try? read("settings.json")).map(DataFiles.settings) ?? Settings()
    }

    /// All settings, for the parts that are not in the core.
    public func preferences() -> Preferences { Preferences((try? read("settings.json")) ?? Data()) }

    public func check() -> [DataFiles.Report] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return names.sorted().filter { $0.contains(".json") }.map { name in
            DataFiles.check(name, (try? read(name)) ?? Data())
        }
    }
}

/// The clock of this Mac. The time of `now` can be fixed for a test.
public struct SystemClock: WerfClock {
    private let fixed: Date?
    private let start = SuspendingClock().now

    public init(fixed: Date? = nil) { self.fixed = fixed }

    public var now: Date { fixed ?? Date() }
    /// Stands still while the Mac sleeps.
    public var working: Duration { SuspendingClock().now - start }
}
