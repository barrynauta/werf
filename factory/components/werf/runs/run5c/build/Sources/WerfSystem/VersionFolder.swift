import Darwin
import Foundation
import WerfCore

/// `versions/` in the state folder: the copies from before a change, and their list (5.3, 6.6).
/// All calls come one at a time, from the queue of the change store.
public struct VersionFolder: Sendable {
    public let folder: ItemPath
    private var list: String { folder.appending("changes.jsonl").absolute }

    public init(state: URL) throws {
        guard let place = ItemPath(absolute: state.path) else { throw WerfError(.nameInvalid) }
        folder = place.appending("versions")
        try FileManager.default.createDirectory(
            atPath: folder.absolute, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    }

    public func place(_ version: String) -> ItemPath { folder.appending(version) }
    public func place(_ version: Version) -> ItemPath { folder.appending(version.id).appending(version.name) }

    /// What cannot be read is set aside, never taken for nothing: its copies are still of use, and a later
    /// start may be able to read it.
    public func read() -> ChangeBook {
        var changes: [Change] = []
        if exists(list) {
            if let lines = lines(of: list) {
                let read = lines.map { (line: $0, change: ChangeLine.read($0)) }
                changes = read.compactMap(\.change)
                let bad = read.filter { $0.change == nil }.map(\.line)
                if !bad.isEmpty, (try? Data(bad.joined(separator: [UInt8(ascii: "\n")])).write(to: URL(filePath: unread()), options: .atomic)) != nil {
                    // Out of the list, or each start would set them aside again and they would never grow old.
                    try? write(ChangeBook(changes))
                }
            } else {
                rename(list, unread())
            }
        }
        var known = Set(changes.map(\.id))
        for name in names where Self.isUnread(name) {
            for line in lines(of: folder.appending(name).absolute) ?? [] {
                if let change = ChangeLine.read(line), known.insert(change.id).inserted { changes.append(change) }
            }
        }
        return ChangeBook(changes)
    }

    private var names: [String] { (try? FileManager.default.contentsOfDirectory(atPath: folder.absolute)) ?? [] }
    private func exists(_ path: String) -> Bool { access(path, F_OK) == 0 }
    private func lines(of path: String) -> [Data]? {
        FileManager.default.contents(atPath: path)?.split(separator: UInt8(ascii: "\n")).map { Data($0) }
    }

    /// A new name for what is set aside.
    private func unread() -> String { folder.appending("unread-\(UUID().uuidString.lowercased()).jsonl").absolute }
    private static func isUnread(_ name: String) -> Bool { name.hasPrefix("unread-") && name.hasSuffix(".jsonl") }

    /// Writes the list as a whole, beside the old one, and then takes its place.
    public func write(_ book: ChangeBook) throws {
        var data = Data()
        for change in book.changes { data += try WerfJSON.encode(ChangeLine(change)) + [UInt8(ascii: "\n")] }
        try data.write(to: URL(filePath: list), options: .atomic)
        chmod(list, 0o600)
    }

    /// Removes every copy that the list does not name and that is not in use now. While a part of the list
    /// could not be read, nobody knows which copies that part names: then all stay, until they are past their age.
    public func clean(_ book: ChangeBook, inUse: Set<String> = [], now: Date = .now, days: Int = ChangeBook.Limits().days) {
        var isWhole = !exists(list) || lines(of: list)?.allSatisfy { ChangeLine.read($0) != nil } == true
        for name in names where Self.isUnread(name) {
            var info = stat()
            let isKnown = lstat(folder.appending(name).absolute, &info) == 0
            let age = now.timeIntervalSince1970 - Double(info.st_mtimespec.tv_sec)
            if isKnown, age > Double(days) * 86_400 { remove(name) } else { isWhole = false }
        }
        guard isWhole else { return }
        let named = book.versions
        for name in names
        where name != "changes.jsonl" && !named.contains(name) && !inUse.contains(name) {
            remove(name)
        }
    }

    public func remove(_ version: String) {
        // Only a folder right in `versions/` (F3).
        guard !version.isEmpty, !version.contains("/"), version != ".", version != ".." else { return }
        removefile(place(version).absolute, nil, removefile_flags_t(REMOVEFILE_RECURSIVE))
    }

    public func inventory(of version: String) -> Inventory? {
        FileManager.default.contents(atPath: place(version).appending(CopyMaker.inventoryName).absolute)
            .flatMap { try? WerfJSON.decode(Inventory.self, from: $0) }
    }

    /// Takes one item out of the copy of a folder, to a version of its own. Nothing when it is too large.
    public func keep(_ path: String, of copy: String, named folderName: String, most: Int64) -> (version: Version?, tooLarge: Bool) {
        let source = place(copy).absolute + "/" + folderName + "/" + path
        guard let item = ItemPath(absolute: source) else { return (nil, false) }
        var info = stat()
        guard lstat(source, &info) == 0 else { return (nil, false) }
        var size = Int64(info.st_size)
        if info.st_mode & S_IFMT == S_IFDIR { size = Self.size(source) }
        guard size <= most else { return (nil, true) }
        let version = Version(id: UUID().uuidString.lowercased(), name: item.name, size: size)
        guard mkdir(place(version.id).absolute, 0o700) == 0 else { return (nil, false) }
        guard rename(source, place(version).absolute) == 0 else {
            remove(version.id)
            return (nil, false)
        }
        return (version, false)
    }

    private static func size(_ folder: String) -> Int64 {
        guard let path = strdup(folder) else { return 0 }
        defer { free(path) }
        var arguments: [UnsafeMutablePointer<CChar>?] = [path, nil]
        guard let stream = fts_open(&arguments, FTS_PHYSICAL | FTS_XDEV | FTS_NOCHDIR, nil) else { return 0 }
        defer { fts_close(stream) }
        var total: Int64 = 0
        while let item = fts_read(stream) {
            if Int32(item.pointee.fts_info) == FTS_F, let info = item.pointee.fts_statp { total += Int64(info.pointee.st_size) }
        }
        return total
    }
}

/// Small files of the state folder that hold one value (5.3).
///
/// Each has a `version`. Fields that this version does not know stay, and a file of a newer version is
/// not written over. A file without a version is from before there was one, and is version 1.
extension StateFolder {
    public static let version: Int64 = 1

    private func fields(_ name: String) -> [String: JSONValue]? {
        guard let data = FileManager.default.contents(atPath: place(name).path),
            case .object(let fields)? = try? WerfJSON.decode(JSONValue.self, from: data)
        else { return nil }
        return fields
    }

    public func read<T: Decodable>(_ type: T.Type, _ name: String) -> T? {
        guard let fields = fields(name), !Self.isNewer(fields), let data = try? WerfJSON.encode(JSONValue.object(fields)) else { return nil }
        return try? WerfJSON.decode(type, from: data)
    }

    public func write(_ value: some Encodable, _ name: String) {
        let old = fields(name) ?? [:]
        guard !Self.isNewer(old), let data = try? WerfJSON.encode(value),
            case .object(let new)? = try? WerfJSON.decode(JSONValue.self, from: data)
        else { return }
        var all = old.merging(new) { $1 }
        all["version"] = .int(Self.version)
        guard let data = try? WerfJSON.encode(JSONValue.object(all)) else { return }
        try? data.write(to: place(name), options: .atomic)
        chmod(place(name).path, 0o600)
    }

    private static func isNewer(_ fields: [String: JSONValue]) -> Bool { (fields["version"]?.double ?? 1) > Double(version) }
}
