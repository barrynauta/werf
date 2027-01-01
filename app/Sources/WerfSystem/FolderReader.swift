import Darwin
import Foundation
import Synchronization
import UniformTypeIdentifiers
import WerfCore

/// Reads a folder for a list: names, dates, sizes and marks in one go, many items per call.
///
/// Nothing here opens a file, so nothing is downloaded (6.1, rule 5).
extension RealFileSystem {
    private struct Attribute {
        static let returned = attrgroup_t(ATTR_CMN_RETURNED_ATTRS)
        static let error = attrgroup_t(ATTR_CMN_ERROR)
        static let name = attrgroup_t(ATTR_CMN_NAME)
        static let type = attrgroup_t(ATTR_CMN_OBJTYPE)
        static let created = attrgroup_t(ATTR_CMN_CRTIME)
        static let modified = attrgroup_t(ATTR_CMN_MODTIME)
        static let flags = attrgroup_t(ATTR_CMN_FLAGS)
        static let access = attrgroup_t(ATTR_CMN_USERACCESS)
        static let added = attrgroup_t(ATTR_CMN_ADDEDTIME)
        static let length = attrgroup_t(ATTR_FILE_DATALENGTH)
    }

    public func browse(_ folder: ItemPath) throws -> [FolderEntry] {
        let file = open(full(folder), O_RDONLY | O_DIRECTORY | O_CLOEXEC)
        guard file >= 0 else {
            let isProtected = errno == EPERM
            var error = failure(folder)
            if isProtected { error.detail = .protected }
            throw error
        }
        defer { close(file) }
        var request = attrlist()
        request.bitmapcount = u_short(ATTR_BIT_MAP_COUNT)
        request.commonattr =
            Attribute.returned | Attribute.error | Attribute.name | Attribute.type | Attribute.created
            | Attribute.modified | Attribute.flags | Attribute.access | Attribute.added
        request.fileattr = Attribute.length
        let buffer = UnsafeMutableRawBufferPointer.allocate(byteCount: 1 << 18, alignment: 8)
        defer { buffer.deallocate() }
        var entries: [FolderEntry] = []
        while true {
            let count = getattrlistbulk(file, &request, buffer.baseAddress!, buffer.count, 0)
            guard count >= 0 else { throw failure(folder) }
            if count == 0 { break }
            var offset = 0
            for _ in 0..<count {
                let length = Int(buffer.loadUnaligned(fromByteOffset: offset, as: UInt32.self))
                if let entry = Self.entry(buffer, offset) { entries.append(entry) }
                offset += length
            }
        }
        var disk = statfs()
        let isKnown = fstatfs(file, &disk) == 0
        if isKnown, Self.keepsAttributesInFiles(disk) { entries = withoutHelpers(entries) }
        // Another computer answers for one file at a time, so its tags come after the list.
        guard isKnown, disk.f_flags & UInt32(MNT_LOCAL) != 0 else { return entries }
        return withSources(withTags(entries, in: folder), in: folder)
    }

    /// Where each download came from (US-67). A folder on another computer does without.
    private func withSources(_ entries: [FolderEntry], in folder: ItemPath) -> [FolderEntry] {
        let place = full(folder)
        let start = place.hasSuffix("/") ? place : place + "/"
        var entries = entries
        // An app is a folder to the disk, and can be a download too.
        let items = entries.indices.filter { entries[$0].kind == .file || entries[$0].kind == .folder && entries[$0].isPackage }
        for (index, site) in DownloadNotes.sites(items.map { start + entries[$0].name }) { entries[items[index]].source = site }
        return entries
    }

    /// The tags of a folder of which `browse` did not read them; nothing when it did.
    public func lateTags(_ entries: [FolderEntry], in folder: ItemPath) -> [String: [FileTag]]? {
        var disk = statfs()
        guard statfs(full(folder), &disk) == 0, disk.f_flags & UInt32(MNT_LOCAL) == 0 else { return nil }
        let tagged = withTags(entries, in: folder).filter { !$0.tags.isEmpty }
        return Dictionary(tagged.map { ($0.id, $0.tags) }) { first, _ in first }
    }

    private func withTags(_ entries: [FolderEntry], in folder: ItemPath) -> [FolderEntry] {
        let place = full(folder)
        let start = place.hasSuffix("/") ? place : place + "/"
        var entries = entries
        // Even the marks of a folder that macOS guards count for it as looking inside.
        let asked = asked.withLock { $0 }
        let open = entries.indices.filter { entries[$0].kind != .folder || asked?.mayTouch(folder.appending(entries[$0].name)) ?? true }
        for (index, tags) in zip(open, FinderTags.read(open.map { start + entries[$0].name })) where !tags.isEmpty {
            entries[index].tags = tags
        }
        return entries
    }

    public func use(_ folders: AskedFolders) { asked.withLock { $0 = folders } }

    private static func entry(_ buffer: UnsafeMutableRawBufferPointer, _ start: Int) -> FolderEntry? {
        var place = start + 4
        func take<T: BitwiseCopyable>(_ type: T.Type) -> T {
            defer { place += MemoryLayout<T>.size }
            return buffer.loadUnaligned(fromByteOffset: place, as: type)
        }
        func date() -> Date {
            let time = take(timespec.self)
            return Date(timeIntervalSince1970: Double(time.tv_sec) + Double(time.tv_nsec) / 1e9)
        }
        let has = take(attribute_set_t.self)
        if has.commonattr & Attribute.error != 0, take(UInt32.self) != 0 { return nil }
        guard has.commonattr & Attribute.name != 0 else { return nil }
        let nameStart = place
        let reference = take(attrreference_t.self)
        let nameBytes = buffer[(nameStart + Int(reference.attr_dataoffset))...].prefix(Int(reference.attr_length) - 1)
        var entry = FolderEntry(name: String(decoding: nameBytes, as: UTF8.self), kind: .other)
        if has.commonattr & Attribute.type != 0 {
            switch take(fsobj_type_t.self) {
            case VREG.rawValue: entry.kind = .file
            case VDIR.rawValue: entry.kind = .folder
            case VLNK.rawValue: entry.kind = .link
            default: break
            }
        }
        if has.commonattr & Attribute.created != 0 { entry.created = date() }
        if has.commonattr & Attribute.modified != 0 { entry.changed = date() }
        if has.commonattr & Attribute.flags != 0 {
            let flags = take(UInt32.self)
            entry.isHidden = entry.isHidden || flags & UInt32(UF_HIDDEN) != 0
            entry.isOnlineOnly = entry.kind == .file && flags & UInt32(SF_DATALESS) != 0
            entry.hasOnlineList = entry.kind == .folder && flags & UInt32(SF_DATALESS) != 0
        }
        if has.commonattr & Attribute.access != 0 { entry.isLocked = take(UInt32.self) & UInt32(R_OK) == 0 }
        // Older formats do not keep the date added; there the date created is the nearest.
        entry.added = has.commonattr & Attribute.added != 0 ? date() : entry.created
        if entry.kind == .file, has.fileattr & Attribute.length != 0 { entry.size = take(Int64.self) }
        let type = KindNames.shared.kind(of: entry.name, entry.kind)
        entry.kindName = type.name
        entry.isPackage = type.isPackage
        entry.isPicture = type.isPicture
        return entry
    }

    /// Without the hidden `._name` that macOS keeps next to `name` on exFAT and FAT (D22).
    private func withoutHelpers(_ entries: [FolderEntry]) -> [FolderEntry] {
        guard entries.contains(where: { $0.name.hasPrefix("._") }) else { return entries }
        let names = Set(entries.map(\.name))
        return entries.filter { !($0.name.hasPrefix("._") && names.contains(String($0.name.dropFirst(2)))) }
    }

    /// The size of everything in a folder. Links are not followed, another disk is not entered, and
    /// an online only file counts with its full size (WRF-R09).
    public func sizeOfFolder(_ folder: ItemPath, isCancelled: () -> Bool) -> Int64? {
        guard let paths = strdup(full(folder)) else { return nil }
        defer { free(paths) }
        var arguments: [UnsafeMutablePointer<CChar>?] = [paths, nil]
        guard let stream = fts_open(&arguments, FTS_PHYSICAL | FTS_XDEV | FTS_NOCHDIR, nil) else { return nil }
        defer { fts_close(stream) }
        var total: Int64 = 0
        var count = 0
        while let item = fts_read(stream) {
            count += 1
            if count % 256 == 0, isCancelled() { return nil }
            if Int32(item.pointee.fts_info) == FTS_F, let info = item.pointee.fts_statp {
                total += Int64(info.pointee.st_size)
            }
        }
        return total
    }
}

/// The kind of an item in words, asked from macOS once per extension.
final class KindNames: Sendable {
    struct Kind: Sendable {
        var name: String
        var isPackage: Bool
        var isPicture = false
    }

    static let shared = KindNames()
    private let known = Mutex<[String: Kind]>([:])

    func kind(of name: String, _ kind: ItemKind) -> Kind {
        switch kind {
        case .link: return Kind(name: "Alias", isPackage: false)
        case .other: return Kind(name: "", isPackage: false)
        case .file, .folder: break
        }
        let ending = name.lastIndex(of: ".").flatMap { $0 == name.startIndex ? nil : name[name.index(after: $0)...] }
        let key = (kind == .folder ? "/" : "") + (ending?.lowercased() ?? "")
        if let found = known.withLock({ $0[key] }) { return found }
        var result = Kind(name: (kind == .folder ? UTType.folder : UTType.data).localizedDescription ?? "", isPackage: false)
        if let ending, kind == .folder {
            if let type = UTType(filenameExtension: String(ending), conformingTo: .directory), type.conforms(to: .package) {
                result = Kind(name: type.localizedDescription ?? result.name, isPackage: true)
            }
        } else if let ending, let type = UTType(filenameExtension: String(ending)) {
            result.name = type.localizedDescription ?? "\(ending.uppercased())"
            result.isPicture = type.conforms(to: .image)
        }
        result.name = result.name.prefix(1).uppercased() + result.name.dropFirst()
        known.withLock { $0[key] = result }
        return result
    }
}
