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

    public func read() -> ChangeBook {
        let data = FileManager.default.contents(atPath: list) ?? Data()
        return ChangeBook(lines: data.split(separator: UInt8(ascii: "\n")).map { Data($0) })
    }

    /// Writes the list as a whole, beside the old one, and then takes its place.
    public func write(_ book: ChangeBook) throws {
        var data = Data()
        for change in book.changes { data += try WerfJSON.encode(change) + [UInt8(ascii: "\n")] }
        try data.write(to: URL(filePath: list), options: .atomic)
        chmod(list, 0o600)
    }

    /// Removes every copy that the list does not name and that is not in use now.
    public func clean(_ book: ChangeBook, inUse: Set<String> = []) {
        let named = book.versions
        for name in (try? FileManager.default.contentsOfDirectory(atPath: folder.absolute)) ?? []
        where name != "changes.jsonl" && !named.contains(name) && !inUse.contains(name) {
            remove(name)
        }
    }

    public func remove(_ version: String) {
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
extension StateFolder {
    public func read<T: Decodable>(_ type: T.Type, _ name: String) -> T? {
        FileManager.default.contents(atPath: place(name).path).flatMap { try? WerfJSON.decode(type, from: $0) }
    }

    public func write(_ value: some Encodable, _ name: String) {
        guard let data = try? WerfJSON.encode(value) else { return }
        try? data.write(to: place(name), options: .atomic)
        chmod(place(name).path, 0o600)
    }
}
