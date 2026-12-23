import Darwin
import Foundation
import Synchronization
import WerfCore

/// The file system of this Mac below one root folder.
///
/// Nothing outside the root can be reached: an `ItemPath` cannot name it, and `resolve` refuses a
/// link that leads out of it.
public final class RealFileSystem: FileSystem {
    /// What a disk is made to lack, for tests (5.8).
    public struct Limits: Sendable {
        public var hasTrash = true
        public var hasSafeRename = true
        public var cannotKeep: Set<Property> = []

        public init() {}
    }

    private struct Disk {
        var id: String
        /// On exFAT and FAT an empty file gets another id at a rename and at a mount (T5).
        var keepsIDs: Bool
    }

    private let root: String
    private let trashName: String
    private let limits: [ItemPath: Limits]
    private let disks = Mutex<[dev_t: Disk]>([:])

    /// `trashName` is the folder at the top of each disk that serves as its Trash. The Trash of
    /// macOS comes with the app.
    public init(root: String, trashName: String, limits: [ItemPath: Limits] = [:]) throws {
        guard let real = realpath(root, nil) else { throw WerfError(.gone) }
        defer { free(real) }
        self.root = String(cString: real)
        self.trashName = trashName
        self.limits = limits
    }

    private func full(_ path: ItemPath) -> String {
        path.isRoot ? root : root == "/" ? "/" + path.text : root + "/" + path.text
    }

    // MARK: Reading

    public func resolve(_ folder: ItemPath) throws -> ItemPath {
        guard let real = realpath(full(folder), nil) else { throw failure(folder) }
        defer { free(real) }
        let text = String(cString: real)
        if text == root { return .root }
        let top = root == "/" ? "/" : root + "/"
        guard text.utf8.starts(with: top.utf8) else {
            throw WerfError(.noAccess, path: folder, detail: .outsideRoot)
        }
        return try ItemPath(String(decoding: text.utf8.dropFirst(top.utf8.count), as: UTF8.self))
    }

    public func read(_ path: ItemPath) throws -> Item {
        let item = try item(path)
        guard !path.isRoot, let name = spelledName(path), name != path.name,
            name.lowercased() == path.name.lowercased()
        else { return item }
        // The top folder of a disk answers with the name of the disk; that one fails the test above.
        var spelled = item
        spelled.path = path.sibling(name)
        return spelled
    }

    private func item(_ path: ItemPath) throws -> Item {
        var info = stat()
        guard lstat(full(path), &info) == 0 else { throw failure(path) }
        let kind: ItemKind =
            switch info.st_mode & S_IFMT {
            case S_IFREG: .file
            case S_IFDIR: .folder
            case S_IFLNK: .link
            default: .other
            }
        let disk = try disk(info.st_dev, path)
        let size = kind == .folder ? 0 : info.st_size
        let hasID = disk.keepsIDs || size > 0 || kind == .folder
        let modified = Int64(info.st_mtimespec.tv_sec) * 1_000_000_000 + Int64(info.st_mtimespec.tv_nsec)
        let born = info.st_birthtimespec
        return Item(
            path: path, kind: kind,
            fingerprint: Fingerprint(
                volume: disk.id, file: hasID ? String(info.st_ino) : "", size: size, modified: modified),
            created: Date(timeIntervalSince1970: Double(born.tv_sec) + Double(born.tv_nsec) / 1e9))
    }

    /// The name as the disk has it.
    private func spelledName(_ path: ItemPath) -> String? {
        var request = attrlist()
        request.bitmapcount = u_short(ATTR_BIT_MAP_COUNT)
        request.commonattr = attrgroup_t(ATTR_CMN_NAME)
        var buffer = [UInt8](repeating: 0, count: 1100)
        let result = buffer.withUnsafeMutableBytes {
            getattrlist(full(path), &request, $0.baseAddress!, $0.count, UInt32(FSOPT_NOFOLLOW))
        }
        guard result == 0 else { return nil }
        return buffer.withUnsafeBytes { raw in
            let offset = raw.loadUnaligned(fromByteOffset: 4, as: Int32.self)
            let length = raw.loadUnaligned(fromByteOffset: 8, as: UInt32.self)
            let start = 4 + Int(offset)
            guard length > 0, start + Int(length) <= raw.count else { return nil }
            return String(decoding: raw[start..<(start + Int(length) - 1)], as: UTF8.self)
        }
    }

    public func list(_ folder: ItemPath) throws -> [Item] {
        guard let stream = opendir(full(folder)) else { throw failure(folder) }
        defer { closedir(stream) }
        var items: [Item] = []
        while let entry = readdir(stream) {
            let name = withUnsafePointer(to: &entry.pointee.d_name) {
                $0.withMemoryRebound(to: CChar.self, capacity: Int(MAXNAMLEN) + 1) { String(cString: $0) }
            }
            if name == "." || name == ".." { continue }
            do {
                items.append(try item(folder.appending(name)))
            } catch let error as WerfError where error.code == .gone {
                continue  // deleted while the folder was read
            }
        }
        return withoutCompanions(items).sorted { $0.path.name < $1.path.name }
    }

    /// exFAT and FAT have no place for tags. macOS keeps them for `a` in a hidden file `._a`, and
    /// moves, copies and deletes that file along with `a`. So it is not an item of its own.
    private func withoutCompanions(_ items: [Item]) -> [Item] {
        guard let first = items.first,
            disks.withLock({ $0.values.contains { $0.id == first.fingerprint.volume && !$0.keepsIDs } })
        else { return items }
        let names = Set(items.map(\.path.name))
        return items.filter { item in
            !(item.kind == .file && item.path.name.hasPrefix("._") && names.contains(String(item.path.name.dropFirst(2))))
        }
    }

    public func volume(_ path: ItemPath) throws -> Volume {
        var info = statfs()
        guard statfs(full(path), &info) == 0 else { throw failure(path) }
        let top = withUnsafePointer(to: &info.f_mntonname) {
            $0.withMemoryRebound(to: CChar.self, capacity: Int(MAXPATHLEN)) { String(cString: $0) }
        }
        let isInside = top.utf8.starts(with: (root + "/").utf8)
        let mount = isInside ? try ItemPath(String(top.dropFirst(root.count + 1))) : .root
        let values = try? URL(fileURLWithPath: full(path)).resourceValues(forKeys: [
            .volumeSupportsFileCloningKey, .volumeSupportsCaseSensitiveNamesKey,
        ])
        var item = stat()
        guard stat(full(path), &item) == 0 else { throw failure(path) }
        let disk = Self.identify(full(path), info)
        disks.withLock { $0[item.st_dev] = disk }
        let limit = limits[mount]
        return Volume(
            id: disk.id, mount: mount,
            trash: limit?.hasTrash ?? true ? mount.appending(trashName) : nil,
            canClone: values?.volumeSupportsFileCloning ?? false,
            isCaseSensitive: values?.volumeSupportsCaseSensitiveNames ?? false,
            free: Int64(clamping: UInt64(info.f_bavail) * UInt64(info.f_bsize)))
    }

    private func disk(_ device: dev_t, _ path: ItemPath) throws -> Disk {
        if let known = disks.withLock({ $0[device] }) { return known }
        var info = statfs()
        // Of a link the folder counts, not what the link leads to.
        let place = full(path.isRoot ? path : path.parent)
        var parent = stat()
        let isTop = stat(place, &parent) == 0 && parent.st_dev != device
        guard statfs(isTop ? full(path) : place, &info) == 0 else { throw failure(path) }
        let disk = Self.identify(isTop ? full(path) : place, info)
        disks.withLock { $0[device] = disk }
        return disk
    }

    /// The uuid of a disk stays the same when it is connected again; its device number does not.
    private static func identify(_ place: String, _ info: statfs) -> Disk {
        var info = info
        let type = withUnsafePointer(to: &info.f_fstypename) {
            $0.withMemoryRebound(to: CChar.self, capacity: Int(MFSTYPENAMELEN)) { String(cString: $0) }
        }
        let uuid = try? URL(fileURLWithPath: place).resourceValues(forKeys: [.volumeUUIDStringKey]).volumeUUIDString
        return Disk(
            id: uuid ?? "\(type)-\(info.f_blocks)-\(info.f_fsid.val.0)",
            keepsIDs: !["exfat", "msdos"].contains(type))
    }

    public func mayRemove(_ path: ItemPath) -> Bool {
        guard access(full(path.parent), W_OK) == 0 else { return false }
        var info = stat()
        guard lstat(full(path), &info) == 0 else { return true }
        return info.st_flags & Self.locked == 0
    }

    private static let locked = UInt32(UF_IMMUTABLE | UF_APPEND) | UInt32(SF_IMMUTABLE | SF_APPEND | SF_NOUNLINK)

    // MARK: Making and copying

    public func makeFolder(_ path: ItemPath) throws {
        guard mkdir(full(path), 0o755) == 0 else { throw failure(path) }
    }

    public func makeFile(_ path: ItemPath) throws {
        let file = open(full(path), O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0o644)
        guard file >= 0 else { throw failure(path) }
        close(file)
    }

    public func clone(_ path: ItemPath, to target: ItemPath) throws -> [Property] {
        guard clonefile(full(path), full(target), UInt32(CLONE_NOFOLLOW | CLONE_ACL)) == 0 else {
            throw errno == EXDEV ? WerfError(.otherDisk, path: target) : failure(path)
        }
        return try settle(target, like: path)
    }

    public func copy(
        _ path: ItemPath, to target: ItemPath, next: (Int64) async throws -> Int64
    ) async throws -> [Property] {
        try coordinateReading(path)
        if try item(path).kind == .link { return try await copyLink(path, to: target, next: next) }
        let source = open(full(path), O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
        guard source >= 0 else { throw failure(path) }
        defer { close(source) }
        let copy = open(full(target), O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0o600)
        guard copy >= 0 else { throw failure(target) }
        defer { close(copy) }
        var buffer = [UInt8](repeating: 0, count: 1 << 20)
        var done: Int64 = 0
        while true {
            let room = Int(min(try await next(done), Int64(buffer.count)))
            let count = Darwin.read(source, &buffer, room)
            guard count >= 0 else { throw failure(path) }
            if count == 0 { break }
            var written = 0
            while written < count {
                let result = buffer.withUnsafeBytes { Darwin.write(copy, $0.baseAddress! + written, count - written) }
                guard result > 0 else { throw failure(target) }
                written += result
            }
            done += Int64(count)
        }
        // What the target disk cannot keep is found by comparing, not by the answer of this call.
        _ = fcopyfile(source, copy, nil, copyfile_flags_t(COPYFILE_METADATA))
        guard fsync(copy) == 0 else { throw failure(target) }
        return try settle(target, like: path)
    }

    private func copyLink(
        _ path: ItemPath, to target: ItemPath, next: (Int64) async throws -> Int64
    ) async throws -> [Property] {
        if limit(target).cannotKeep.contains(.links) { throw WerfError(.cannotKeep, path: path) }
        _ = try await next(0)
        let flags = copyfile_flags_t(COPYFILE_ALL | COPYFILE_NOFOLLOW | COPYFILE_EXCL)
        guard copyfile(full(path), full(target), nil, flags) == 0 else {
            throw [ENOTSUP, EPERM, EINVAL].contains(errno) ? WerfError(.cannotKeep, path: path) : failure(target)
        }
        _ = try await next(try item(path).size)
        return try settle(target, like: path)
    }

    public func finishFolder(_ path: ItemPath, like original: ItemPath) throws -> [Property] {
        _ = copyfile(full(original), full(path), nil, copyfile_flags_t(COPYFILE_METADATA | COPYFILE_NOFOLLOW))
        return try settle(path, like: original)
    }

    private func limit(_ path: ItemPath) -> Limits {
        limits.isEmpty ? Limits() : limits[(try? volume(path.parent).mount) ?? .root] ?? Limits()
    }

    private static let tags = "com.apple.metadata:_kMDItemUserTags"
    /// Notes that macOS keeps for itself; a copy does not have them, and nobody misses them.
    private static let ofMacOS = [
        "com.apple.provenance", "com.apple.lastuseddate", "com.apple.macl", "com.apple.decmpfs",
        "com.apple.fs.", "com.apple.rootless", "com.apple.system.",
    ]

    /// Applies the limits of the disk to a copy, and compares it with the original.
    /// macOS writes a new download mark on a copy, without the time and the program that the
    /// original names. The mark goes over as it is (WRF-R91).
    private func keepDownloadMark(_ copy: ItemPath, of original: ItemPath) {
        let name = "com.apple.quarantine"
        var mark = [UInt8](repeating: 0, count: 4096)
        let count = getxattr(full(original), name, &mark, mark.count, 0, XATTR_NOFOLLOW)
        if count > 0 { setxattr(full(copy), name, mark, count, 0, XATTR_NOFOLLOW) }
    }

    private func settle(_ copy: ItemPath, like original: ItemPath) throws -> [Property] {
        var before = stat()
        var after = stat()
        guard lstat(full(original), &before) == 0 else { throw failure(original) }
        guard lstat(full(copy), &after) == 0 else { throw failure(copy) }
        let isLink = after.st_mode & S_IFMT == S_IFLNK
        var lost: Set<Property> = []
        if after.st_flags & Self.locked != 0 {
            // A locked copy could not get its final name.
            lchflags(full(copy), after.st_flags & ~Self.locked)
        }
        if before.st_flags & Self.locked != 0 { lost.insert(.attributes) }
        keepDownloadMark(copy, of: original)
        let cannotKeep = limit(copy).cannotKeep
        if cannotKeep.contains(.tags) { removexattr(full(copy), Self.tags, XATTR_NOFOLLOW) }
        if cannotKeep.contains(.attributes) {
            for name in attributes(copy) where name != Self.tags { removexattr(full(copy), name, XATTR_NOFOLLOW) }
        }
        if cannotKeep.contains(.rights), !isLink {
            chmod(full(copy), after.st_mode & S_IFMT == S_IFDIR ? 0o755 : 0o644)
        }
        guard lstat(full(copy), &after) == 0 else { throw failure(copy) }
        if !isLink, before.st_mode & 0o7777 != after.st_mode & 0o7777 { lost.insert(.rights) }
        for name in attributes(original).subtracting(attributes(copy)) {
            lost.insert(name == Self.tags ? .tags : .attributes)
        }
        return Property.allCases.filter(lost.contains)
    }

    private func attributes(_ path: ItemPath) -> Set<String> {
        let size = listxattr(full(path), nil, 0, XATTR_NOFOLLOW)
        guard size > 0 else { return [] }
        var buffer = [UInt8](repeating: 0, count: size)
        let count = buffer.withUnsafeMutableBytes {
            listxattr(full(path), $0.baseAddress!.assumingMemoryBound(to: CChar.self), size, XATTR_NOFOLLOW)
        }
        guard count > 0 else { return [] }
        let names = buffer.prefix(count).split(separator: 0).map { String(decoding: $0, as: UTF8.self) }
        return Set(names.filter { name in !Self.ofMacOS.contains { name.hasPrefix($0) } })
    }

    public func flush(_ path: ItemPath) throws {
        // Each file was handed to the disk when it was copied; this empties the disk's own memory.
        // A copy may have rights that do not let it be opened; its folder does as well then.
        var file = open(full(path), O_RDONLY | O_NOFOLLOW)
        if file < 0 { file = open(full(path.parent), O_RDONLY) }
        guard file >= 0 else { throw failure(path) }
        defer { close(file) }
        if fcntl(file, F_FULLFSYNC) != 0, fsync(file) != 0 { throw failure(path) }
    }

    // MARK: Changing names, deleting

    public func rename(_ path: ItemPath, to target: ItemPath) throws {
        let isPlacing = isTemporary(path)
        try coordinate(isPlacing ? [target] : [path, target]) {
            try self.renameSafely(path, to: target)
        }
    }

    private func renameSafely(_ path: ItemPath, to target: ItemPath) throws {
        if limit(target).hasSafeRename {
            if renamex_np(full(path), full(target), UInt32(RENAME_EXCL)) == 0 { return }
            guard errno == ENOTSUP else { throw failure(path, target) }
        }
        // This disk cannot rename without replacing, so the name is checked just before (6.2).
        var info = stat()
        if lstat(full(target), &info) == 0 {
            let isOtherCapital =
                path.parent == target.parent && spelledName(path) == spelledName(target) && path != target
            guard isOtherCapital else { throw WerfError(.nameClash, path: target) }
        }
        guard Darwin.rename(full(path), full(target)) == 0 else { throw failure(path, target) }
    }

    public func trash(_ path: ItemPath) throws -> ItemPath {
        guard let trash = try volume(path.parent).trash else { throw WerfError(.noTrash, path: path) }
        if mkdir(full(trash), 0o700) != 0, errno != EEXIST { throw failure(trash) }
        var isFolder: Bool?
        var place = trash.appending(path.name)
        var count = 1
        while true {
            do {
                try rename(path, to: place)
                return place
            } catch let error as WerfError where error.code == .nameClash {
                let folder = try isFolder ?? (item(path).kind == .folder)
                isFolder = folder
                place = trash.appending(ItemName.variant(of: path.name, count, style: .number, isFolder: folder))
                count += 1
            }
        }
    }

    public func delete(_ path: ItemPath) throws {
        let isFolder = try item(path).kind == .folder
        try coordinate(isTemporary(path) ? [] : [path], isDeleting: true) {
            guard (isFolder ? rmdir(self.full(path)) : unlink(self.full(path))) == 0 else {
                throw self.failure(path)
            }
        }
    }

    // MARK: Coordination with other programs (NAT-06)

    private func isTemporary(_ path: ItemPath) -> Bool { path.parts.contains { $0.hasPrefix(".werf-") && $0 != trashName } }

    /// An item that another program holds for this long fails.
    private static let patience = 30.0

    private func coordinate(
        _ paths: [ItemPath], isDeleting: Bool = false, _ change: () throws -> Void
    ) throws {
        guard let first = paths.first else { return try change() }
        try withCoordinator(paths) { coordinator, error in
            var outcome: Result<Void, any Error>?
            let url = URL(fileURLWithPath: full(first))
            if paths.count == 1 {
                coordinator.coordinate(
                    writingItemAt: url, options: isDeleting ? .forDeleting : .forReplacing, error: error
                ) { _ in outcome = Result { try change() } }
            } else {
                let target = URL(fileURLWithPath: full(paths[1]))
                coordinator.coordinate(
                    writingItemAt: url, options: .forMoving, writingItemAt: target, options: .forReplacing,
                    error: error
                ) { from, to in
                    outcome = Result { try change() }
                    if case .success = outcome { coordinator.item(at: from, didMoveTo: to) }
                }
            }
            return outcome
        }
    }

    /// Lets another program write what it still has in memory for this file.
    private func coordinateReading(_ path: ItemPath) throws {
        try withCoordinator([path]) { coordinator, error in
            var outcome: Result<Void, any Error>?
            coordinator.coordinate(
                readingItemAt: URL(fileURLWithPath: full(path)), options: .withoutChanges, error: error
            ) { _ in outcome = .success(()) }
            return outcome
        }
    }

    private func withCoordinator(
        _ paths: [ItemPath],
        _ body: (NSFileCoordinator, NSErrorPointer) -> Result<Void, any Error>?
    ) throws {
        let coordinator = NSFileCoordinator()
        // `cancel` is the one call that may come from another thread.
        nonisolated(unsafe) let waiting = coordinator
        let stop = DispatchWorkItem { waiting.cancel() }
        DispatchQueue.global().asyncAfter(deadline: .now() + Self.patience, execute: stop)
        defer { stop.cancel() }
        var error: NSError?
        guard let outcome = body(coordinator, &error) else {
            throw WerfError(.noAccess, path: paths.first, detail: .blocked)
        }
        try outcome.get()
    }

    // MARK: Errors

    private func failure(_ path: ItemPath, _ other: ItemPath? = nil) -> WerfError {
        let code: ErrorCode =
            switch errno {
            case ENOENT, ENOTDIR, ENXIO, ENODEV, EIO, ESTALE: .gone
            case ENOSPC, EDQUOT: .diskFull
            case EEXIST: .nameClash
            case ENOTEMPTY: other == nil ? .noAccess : .nameClash
            case ENAMETOOLONG, EILSEQ: .nameInvalid
            case ENOTSUP, EFBIG: .cannotKeep
            case EXDEV: .otherDisk
            default: .noAccess
            }
        return WerfError(code, path: other ?? path)
    }
}
