import Darwin
import Foundation
import WerfCore

/// The data folder on disk (5.2, 5.3): readable by the user only, saved in one step, and told to
/// the other programs that use it (NAT-06).
public struct UserDataFolder: UserDataStore {
    /// The two moments around the step in which a new file takes its name.
    public enum Moment: Sendable { case before, after }

    private let folder: URL
    private let atSave: @Sendable (String, Moment) -> Void

    public init(_ folder: URL, atSave: @escaping @Sendable (String, Moment) -> Void = { _, _ in }) throws {
        self.folder = folder
        self.atSave = atSave
        try FileManager.default.createDirectory(
            at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        chmod(folder.path, 0o700)
    }

    /// Larger files than this are not Werf's (NFR-04).
    private static let largest = 16_000_000

    public func load(_ file: String) throws -> Data? {
        let place = folder.appending(path: file)
        // Only what is not there is nothing; what cannot be looked at throws.
        var facts = stat()
        if stat(place.path, &facts) != 0 {
            if [ENOENT, ENOTDIR].contains(errno) { return nil }
            throw failure()
        }
        let handle = try FileHandle(forReadingFrom: place)
        defer { try? handle.close() }
        let data = try handle.read(upToCount: Self.largest + 1) ?? Data()
        return data.count > Self.largest ? Data() : data
    }

    public func save(_ file: String, _ data: Data) throws {
        let place = folder.appending(path: file)
        try coordinate(place) { place in
            let new = folder.appending(path: ".\(file).new")
            unlink(new.path)
            let handle = open(new.path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0o600)
            guard handle >= 0 else { throw failure() }
            defer { close(handle) }
            var rest = data[...]
            while !rest.isEmpty {
                let count = rest.withUnsafeBytes { Darwin.write(handle, $0.baseAddress, $0.count) }
                guard count > 0 else {
                    let error = failure()
                    unlink(new.path)
                    throw error
                }
                rest = rest.dropFirst(count)
            }
            guard fsync(handle) == 0 else { throw failure() }
            atSave(file, .before)
            guard rename(new.path, place.path) == 0 else { throw failure() }
            atSave(file, .after)
        }
    }

    public func setAside(_ file: String, as name: String) throws {
        let place = folder.appending(path: file)
        try coordinate(place) { place in
            guard renamex_np(place.path, folder.appending(path: name).path, UInt32(RENAME_EXCL)) == 0 else {
                throw failure()
            }
        }
    }

    public func names() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { !$0.hasPrefix(".") }
    }

    private func coordinate(_ place: URL, _ change: (URL) throws -> Void) throws {
        var outcome: Result<Void, any Error> = .failure(WerfError(.noAccess, detail: .blocked))
        var error: NSError?
        NSFileCoordinator().coordinate(writingItemAt: place, options: .forReplacing, error: &error) { place in
            outcome = Result { try change(place) }
        }
        try outcome.get()
    }

    private func failure() -> WerfError {
        switch errno {
        case ENOSPC, EDQUOT: WerfError(.diskFull)
        case ENOENT: WerfError(.gone)
        default: WerfError(.noAccess)
        }
    }
}

/// The log on this Mac (5.3): one JSON line per event, five files of 1 MB.
public final class LogFolder: Sendable {
    private let folder: URL
    private let queue = DispatchQueue(label: "be.nauta.werf.log", qos: .utility)
    private static let largest = 1_000_000
    private static let files = 5

    public init(_ folder: URL) throws {
        self.folder = folder
        try FileManager.default.createDirectory(
            at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    }

    private func place(_ number: Int) -> URL {
        folder.appending(path: number == 0 ? "werf.log" : "werf.\(number).log")
    }

    public func add(_ lines: [LogLine]) {
        queue.async { [self] in
            let data = Data(lines.compactMap { try? WerfJSON.encode($0) + [UInt8(ascii: "\n")] }.joined())
            var info = stat()
            if stat(place(0).path, &info) == 0, Int(info.st_size) + data.count > Self.largest { rotate() }
            let file = open(place(0).path, O_WRONLY | O_CREAT | O_APPEND | O_NOFOLLOW, 0o600)
            guard file >= 0 else { return }
            defer { close(file) }
            _ = data.withUnsafeBytes { Darwin.write(file, $0.baseAddress, $0.count) }
        }
    }

    private func rotate() {
        for number in stride(from: Self.files - 1, through: 1, by: -1) {
            rename(place(number - 1).path, place(number).path)
        }
    }

    /// Waits until every line is written.
    public func finish() { queue.sync {} }

    /// The whole log as one text, the oldest line first.
    public func contents() -> Data {
        queue.sync {
            Data((0..<Self.files).reversed().compactMap { try? Data(contentsOf: place($0)) }.joined())
        }
    }
}
