import Darwin
import Foundation
import WerfCore

/// Makes the copy of a file or a folder from just before a change (6.6). It runs in WerfLink, so it
/// reads only what the program that started WerfLink may read itself.
public enum CopyMaker {
    /// The list of what was in the folder stands next to its copy, for a copy gets other file ids.
    public static let inventoryName = ".werf-inventory"

    public static func make(_ order: CopyOrder) -> CopyOutcome {
        let source = order.source.absolute
        var info = stat()
        guard stat(source, &info) == 0 else {
            return CopyOutcome(id: order.id, end: errno == ENOENT || errno == ENOTDIR ? .notThere : .failed)
        }
        let isFolder = info.st_mode & S_IFMT == S_IFDIR
        guard isFolder == order.isFolder, isFolder || info.st_mode & S_IFMT == S_IFREG else {
            return CopyOutcome(id: order.id, end: .failed)
        }
        if !isFolder, info.st_size > order.most { return CopyOutcome(id: order.id, end: .tooLarge) }
        let folder = order.target.absolute
        guard mkdir(folder, 0o700) == 0 else { return CopyOutcome(id: order.id, end: .failed) }
        func give(up end: CopyOutcome.End) -> CopyOutcome {
            removefile(folder, nil, removefile_flags_t(REMOVEFILE_RECURSIVE))
            return CopyOutcome(id: order.id, end: end)
        }
        let copy = folder + "/" + (order.source.isRoot ? "root" : order.source.name)
        if isFolder {
            guard let inventory = Inventory.read(order.source, most: NoKeep.mostItems) else { return give(up: .tooMany) }
            guard let list = try? WerfJSON.encode(inventory),
                (try? list.write(to: URL(filePath: folder + "/" + inventoryName))) != nil,
                clonefile(source, copy, 0) == 0
            else { return give(up: .failed) }
        } else if clonefile(source, copy, 0) != 0 {
            let flags = copyfile_flags_t(COPYFILE_DATA | COPYFILE_STAT | COPYFILE_XATTR | COPYFILE_ACL)
            guard copyfile(source, copy, nil, flags) == 0 else { return give(up: .failed) }
        }
        return CopyOutcome(id: order.id, end: .done, size: isFolder ? 0 : Int64(info.st_size), file: String(info.st_ino))
    }
}

extension Inventory {
    /// Everything below a folder. Links are not followed and another disk is not entered. Nothing when
    /// there is more than `most`.
    public static func read(_ folder: ItemPath, most: Int = .max) -> Inventory? {
        guard let path = strdup(folder.absolute + "/.") else { return nil }
        defer { free(path) }
        let start = folder.absolute.utf8.count + 3
        var arguments: [UnsafeMutablePointer<CChar>?] = [path, nil]
        guard let stream = fts_open(&arguments, FTS_PHYSICAL | FTS_XDEV | FTS_NOCHDIR, nil) else { return nil }
        defer { fts_close(stream) }
        var items: [String: Mark] = [:]
        while let item = fts_read(stream) {
            let entry = item.pointee
            let kind: ItemKind
            switch Int32(entry.fts_info) {
            case FTS_D: kind = .folder
            case FTS_F: kind = .file
            case FTS_SL, FTS_SLNONE: kind = .link
            case FTS_DEFAULT: kind = .other
            default: continue
            }
            guard entry.fts_level > 0, let info = entry.fts_statp?.pointee else { continue }
            let bytes = UnsafeRawBufferPointer(start: entry.fts_path, count: Int(entry.fts_pathlen))
            items[String(decoding: bytes.dropFirst(start), as: UTF8.self)] = Mark(
                kind: kind, size: kind == .folder ? 0 : Int64(info.st_size),
                modified: Int64(info.st_mtimespec.tv_sec) * 1_000_000_000 + Int64(info.st_mtimespec.tv_nsec),
                file: String(info.st_ino))
            if items.count > most { return nil }
        }
        return Inventory(items)
    }
}
