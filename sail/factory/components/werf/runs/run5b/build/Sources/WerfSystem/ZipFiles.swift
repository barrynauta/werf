import Darwin
import Foundation
import Synchronization
import WerfCore
import ZIPFoundation

/// The one place of Werf that knows ZIPFoundation (ARCHITECTURE 6.8). The rules for what a zip may do
/// are in WerfCore; here only bytes go in and out, and every size is counted.
final class ZipFile: @unchecked Sendable {
    // Only one step at a time has an open zip: `RealFileSystem` hands it out and takes it back.
    private let archive: Archive
    private let entries: [Entry]
    private static let block = 1 << 20

    /// The list ends without a word at an item that the package cannot read, so a number that is
    /// missing later means a damaged zip.
    init(reading path: String) throws {
        do { archive = try Archive(url: URL(fileURLWithPath: path), accessMode: .read) } catch { throw WerfError(.zipDamaged) }
        entries = Array(archive)
    }

    private func entry(_ item: ZipItem) throws -> Entry {
        guard entries.indices.contains(item.number) else { throw WerfError(.zipDamaged) }
        return entries[item.number]
    }

    /// Gives the contents of an item in blocks, never more than the zip says that there are.
    func read(_ item: ZipItem, most: Int64, _ block: (Data) throws -> Void) throws {
        let entry = try entry(item)
        var done: Int64 = 0
        do {
            let checksum = try archive.extract(entry, bufferSize: Self.block) { data in
                guard done + Int64(data.count) <= most else { throw WerfError(.zipUnsafe) }
                if !data.isEmpty { try block(data) }
                done += Int64(data.count)
            }
            guard checksum == entry.checksum, done == item.size else { throw WerfError(.zipDamaged) }
        } catch where !(error is WerfError || error is CancellationError) {
            // Whatever the package says: the bytes are not those of this item.
            throw WerfError(.zipDamaged)
        }
    }

    /// Where a link leads. More than a path can be is no link.
    func link(_ item: ZipItem) throws -> String {
        guard item.size <= Int64(MAXPATHLEN) else { throw WerfError(.zipUnsafe) }
        var target = Data()
        try read(item, most: item.size) { target += $0 }
        return String(decoding: target, as: UTF8.self)
    }

    /// One item for a new zip. `read` fills a whole block, or gives less at the end of the file.
    struct Source {
        var name: String
        var kind: ItemKind
        var size: Int64
        /// The date as the time on the clock of this Mac, which is what a zip keeps.
        var modified: Date
        var rights: Int
        var read: (Int) throws -> Data
    }

    static func write(_ sources: [(prepare: () throws -> Source, finish: () -> Void)], to path: String) throws {
        let archive = try Archive(url: URL(fileURLWithPath: path), accessMode: .create)
        for source in sources {
            let one = try source.prepare()
            defer { source.finish() }
            let type: Entry.EntryType = one.kind == .folder ? .directory : one.kind == .link ? .symlink : .file
            try archive.addEntry(
                with: (one.kind == .folder ? one.name + "/" : one.name) + ZipDirectory.roomForDate, type: type, uncompressedSize: one.size,
                modificationDate: one.modified, permissions: UInt16(truncatingIfNeeded: one.rights & 0o777),
                compressionMethod: one.size == 0 ? .none : .deflate, bufferSize: block
            ) { _, count in type == .directory ? Data() : try one.read(count) }
        }
    }
}

/// Lets a package that only waits work for a caller that must not wait. The work gets a thread of its
/// own; between two blocks it asks the caller, who may stop it.
enum Blocking {
    private enum Event: Sendable { case ask(Int64), end(Result<Void, any Error>) }

    static func run(
        next: (Int64) async throws -> Int64, _ work: @escaping @Sendable (_ ask: @escaping (Int64) throws -> Int64) throws -> Void
    ) async throws {
        let (events, sender) = AsyncStream<Event>.makeStream()
        let shared = Shared()
        Thread.detachNewThread {
            let result = Result {
                try work { done in
                    sender.yield(.ask(done))
                    shared.answered.wait()
                    guard let room = shared.answer.withLock({ $0 }) else { throw CancellationError() }
                    return max(room, 1)
                }
            }
            sender.yield(.end(result))
            sender.finish()
        }
        var stopped: (any Error)?
        for await event in events {
            switch event {
            case .ask(let done):
                do {
                    let room = try await next(done)
                    shared.answer.withLock { $0 = room }
                } catch {
                    stopped = error
                    shared.answer.withLock { $0 = nil }
                }
                shared.answered.signal()
            case .end(let result):
                if let stopped { throw stopped }
                try result.get()
            }
        }
    }

    private final class Shared: Sendable {
        let answer = Mutex<Int64?>(nil)
        let answered = DispatchSemaphore(value: 0)
    }
}

extension RealFileSystem {
    /// The zip that was used last, for a zip with many items is read item by item.
    struct OpenZip: Sendable {
        var path: ItemPath
        var fingerprint: Fingerprint
        var file: ZipFile
    }

    private func withZip<T>(_ path: ItemPath, _ body: (ZipFile) throws -> T) throws -> T {
        // Opening a file that is only in the cloud would download it without a question.
        if isOnlineOnly(path) { throw WerfError(.downloadFailed, path: path) }
        let fingerprint = try read(path).fingerprint
        var known = openZip.withLock { open in
            defer { open = nil }
            return open
        }
        if known?.path != path || known?.fingerprint != fingerprint {
            known = OpenZip(path: path, fingerprint: fingerprint, file: try ZipFile(reading: full(path)))
        }
        defer { openZip.withLock { $0 = known } }
        do { return try body(known!.file) } catch var error as WerfError {
            error.path = error.path ?? path
            throw error
        }
    }

    public func zipItems(_ zip: ItemPath) throws -> [ZipItem] {
        if isOnlineOnly(zip) { throw WerfError(.downloadFailed, path: zip) }
        let file = open(full(zip), O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard file >= 0 else { throw failure(zip) }
        defer { close(file) }
        var info = stat()
        guard fstat(file, &info) == 0, info.st_mode & S_IFMT == S_IFREG else { throw WerfError(.zipDamaged, path: zip) }
        var items: [ZipItem]
        do {
            items = try ZipDirectory.items(size: info.st_size, zone: zone.withLock { $0 }) { start, count in
                try self.bytes(of: file, zip, from: start, count)
            }
        } catch var error as WerfError {
            error.path = zip
            throw error
        }
        let links = items.indices.filter { items[$0].kind == .link }
        if !links.isEmpty {
            // A link that cannot be read has no target, and then it is left out as an unsafe one.
            try withZip(zip) { file in for index in links { items[index].link = try? file.link(items[index]) } }
        }
        return items
    }

    public func extract(
        _ item: ZipItem, of zip: ItemPath, to target: ItemPath, next: (Int64) async throws -> Int64
    ) async throws {
        if item.kind == .link {
            if limit(target).cannotKeep.contains(.links) { throw WerfError(.cannotKeep, path: target) }
            _ = try await next(0)
            guard let link = item.link else { throw WerfError(.zipDamaged, path: target) }
            guard symlink(link, full(target)) == 0 else {
                throw [ENOTSUP, EPERM].contains(errno) ? WerfError(.cannotKeep, path: target) : failure(target)
            }
            _ = try await next(item.size)
            return try finishUnpacked(target, like: item, of: zip)
        }
        let copy = open(full(target), O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard copy >= 0 else { throw failure(target) }
        defer { close(copy) }
        try await Blocking.run(next: next) { ask in
            var done: Int64 = 0
            try self.withZip(zip) { file in
                try file.read(item, most: item.size) { data in
                    var rest = data[...]
                    while !rest.isEmpty {
                        let room = Int(clamping: try ask(done))
                        let part = rest.prefix(room)
                        try part.withUnsafeBytes { bytes in
                            var written = 0
                            while written < bytes.count {
                                let result = Darwin.write(copy, bytes.baseAddress! + written, bytes.count - written)
                                guard result > 0 else { throw self.failure(target) }
                                written += result
                            }
                        }
                        rest = rest.dropFirst(part.count)
                        done += Int64(part.count)
                    }
                }
            }
            _ = try ask(done)
        }
        guard fsync(copy) == 0 else { throw failure(target) }
        try finishUnpacked(target, like: item, of: zip)
    }

    public func finishUnpacked(_ path: ItemPath, like item: ZipItem?, of zip: ItemPath) throws {
        // A file that came with a download keeps the check of macOS (6.10).
        keepDownloadMark(path, of: zip)
        if item?.kind != .link {
            // Never more than the rights of a plain file, and always enough to use and remove it.
            let isFolder = item.map { $0.kind == .folder } ?? true
            let rights = isFolder ? (item?.rights ?? 0o755) | 0o700 : (item?.rights ?? 0o644) | 0o600
            if !limit(path).cannotKeep.contains(.rights) { chmod(full(path), mode_t(rights & 0o777)) }
        }
        guard let date = item?.modified else { return }
        let whole = date.timeIntervalSince1970.rounded(.down)
        let time = timespec(tv_sec: Int(whole), tv_nsec: 0)
        var times = [time, time]
        guard utimensat(AT_FDCWD, full(path), &times, AT_SYMLINK_NOFOLLOW) == 0 else { throw failure(path) }
    }

    public func writeZip(_ sources: [ZipSource], to target: ItemPath, next: (Int64) async throws -> Int64) async throws {
        let zone = zone.withLock { $0 }
        try await Blocking.run(next: next) { ask in
            var total: Int64 = 0
            let parts = sources.map { source in
                let path = source.item.path
                var file: Int32 = -1
                return (
                    prepare: { () throws -> ZipFile.Source in
                        var info = stat()
                        guard lstat(self.full(path), &info) == 0 else { throw self.failure(path) }
                        var one = ZipFile.Source(
                            name: source.name, kind: source.item.kind, size: source.item.size,
                            modified: ZipDirectory.clockTime(source.item.fingerprint.modifiedDate, zone: zone),
                            rights: Int(info.st_mode), read: { _ in Data() })
                        if source.item.kind == .link {
                            let link = Data(try self.linkTarget(path).utf8)
                            one.size = Int64(link.count)
                            one.read = { _ in link }
                        }
                        guard source.item.kind == .file else { return one }
                        try self.coordinateReading(path)
                        file = open(self.full(path), O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
                        guard file >= 0 else { throw self.failure(path) }
                        var left = source.item.size
                        one.read = { count in
                            // The package wants whole blocks; only the last one may be shorter.
                            let wanted = Int(min(Int64(count), left))
                            var data = Data(count: wanted)
                            var done = 0
                            while done < wanted {
                                let room = Int(clamping: min(try ask(total), Int64(wanted - done)))
                                let result = data.withUnsafeMutableBytes { Darwin.read(file, $0.baseAddress! + done, room) }
                                guard result >= 0 else { throw self.failure(path) }
                                guard result > 0 else { throw WerfError(.changedSince, path: path) }
                                done += result
                                total += Int64(result)
                            }
                            left -= Int64(done)
                            return data
                        }
                        return one
                    },
                    finish: { if file >= 0 { close(file) } }
                )
            }
            do { try ZipFile.write(parts, to: self.full(target)) } catch where !(error is WerfError || error is CancellationError) {
                throw self.zipFailure(target)
            }
            do { try self.writeDates(sources.map(\.item.fingerprint.modifiedDate), to: target) } catch { throw self.zipFailure(target) }
            // The package does not say when its last bytes did not arrive, so the directory is read back.
            guard (try? self.zipItems(target).count) == sources.count else { throw self.zipFailure(target) }
            _ = try ask(total)
        }
        let file = open(full(target), O_RDONLY | O_NOFOLLOW | O_CLOEXEC)
        guard file >= 0 else { throw failure(target) }
        defer { close(file) }
        guard fsync(file) == 0 else { throw failure(target) }
    }

    /// Each item of a new zip gets its exact date.
    private func writeDates(_ dates: [Date], to zip: ItemPath) throws {
        let file = open(full(zip), O_RDWR | O_NOFOLLOW | O_CLOEXEC)
        guard file >= 0 else { throw failure(zip) }
        defer { close(file) }
        var info = stat()
        guard fstat(file, &info) == 0 else { throw failure(zip) }
        try ZipDirectory.writeDates(dates, size: info.st_size) { start, count in
            try self.bytes(of: file, zip, from: start, count)
        } write: { start, data in
            var done = 0
            while done < data.count {
                let result = data.withUnsafeBytes { pwrite(file, $0.baseAddress! + done, data.count - done, off_t(start) + off_t(done)) }
                guard result > 0 else { throw self.failure(zip) }
                done += result
            }
        }
    }

    /// So many bytes of an open file, or fewer at its end.
    private func bytes(of file: Int32, _ path: ItemPath, from start: Int64, _ count: Int) throws -> Data {
        var data = Data(count: count)
        var done = 0
        while done < count {
            let result = data.withUnsafeMutableBytes { pread(file, $0.baseAddress! + done, count - done, off_t(start) + off_t(done)) }
            guard result >= 0 else { throw failure(path) }
            if result == 0 { break }
            done += result
        }
        return data.prefix(done)
    }

    /// The package names no reason; a disk with hardly any room is the one that can be seen.
    private func zipFailure(_ target: ItemPath) -> WerfError {
        let free = (try? volume(target.parent).free) ?? .max
        return WerfError(free < 4 << 20 ? .diskFull : .noAccess, path: target)
    }
}
