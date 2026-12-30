import Foundation
import Synchronization

/// The file system in memory: the second backend of the contract suite (NAT-05), which can fail at
/// every point, and the stage on which a run is rehearsed (see `Rehearsal`).
public final class MemoryFileSystem: FileSystem {
    public struct Disk: Sendable {
        var volume: Volume
        var cannotKeep: Set<Property>
    }

    private struct Node: Sendable {
        var name: String
        var kind: ItemKind
        var volume: String
        var file: String
        var size: Int64 = 0
        var modified: Int64
        var created: Date?
        var content = Data()
        var tags: [String] = []
        var rights = 0o644
        /// The folder that a link leads to; nothing for a link that leads nowhere here.
        var link: ItemPath?
        /// What the link says, when it is not the place itself.
        var linkText: String?
        /// Of a zip: its items with their contents.
        var zip: [(item: ZipItem, content: Data)]?
        /// Children by the key of their name on this disk.
        var children: [String: Int] = [:]
        /// In a mirror: where the item is on the real disk, and whether its children are read.
        var origin: ItemPath?
        var isLoaded = true
    }

    private struct State {
        var nodes: [Int: Node] = [:]
        var disks: [String: Disk] = [:]
        var next = 1
        var time: Int64 = 1_700_000_000_000_000_000
        var flushed: [ItemPath] = []
        var onlineOnly: [ItemPath: Bool] = [:]
        var unread: Set<ItemPath> = []
        var fail: (@Sendable (CallName, ItemPath) -> ErrorCode?)?
    }

    private let state = Mutex(State())
    private let base: (any FileSystem)?

    public init(hasTrash: Bool = true, canClone: Bool = true, isCaseSensitive: Bool = false) {
        base = nil
        state.withLock { state in
            state.nodes[0] = Node(name: "", kind: .folder, volume: "start", file: "0", modified: state.time, rights: 0o755)
            state.disks["start"] = Disk(
                volume: Volume(
                    id: "start", mount: .root,
                    trash: hasTrash ? .root.appending(Self.trashName) : nil, canClone: canClone,
                    isCaseSensitive: isCaseSensitive, free: 1 << 40),
                cannotKeep: [])
        }
    }

    /// A stage that looks like another file system and reads from it only what is needed. Changes
    /// stay in memory. File contents are not read, only their sizes.
    init(mirroring base: any FileSystem) throws {
        self.base = base
        let root = try base.read(.root)
        let volume = try base.volume(.root)
        state.withLock { state in
            state.nodes[0] = Self.node(mirroring: root)
            state.nodes[0]!.name = ""
            state.disks[volume.id] = Disk(volume: volume, cannotKeep: [])
        }
    }

    public static let trashName = ".trash-in-memory"

    // MARK: Making a stage for a test

    public func addDisk(
        _ mount: ItemPath, id: String, hasTrash: Bool = true, canClone: Bool = true,
        isCaseSensitive: Bool = false, free: Int64 = 1 << 40, cannotKeep: Set<Property> = []
    ) throws {
        try state.withLock { state in
            state.disks[id] = Disk(
                volume: Volume(
                    id: id, mount: mount, trash: hasTrash ? mount.appending(Self.trashName) : nil,
                    canClone: canClone, isCaseSensitive: isCaseSensitive, free: free),
                cannotKeep: cannotKeep)
            try add(mount, kind: .folder, volume: id, &state)
        }
    }

    /// Takes a disk away, as when it is pulled out. Gives back what puts it in again.
    public func removeDisk(_ mount: ItemPath) throws -> @Sendable () -> Void {
        let (parent, key, id) = try state.withLock { state in
            let parent = try find(mount.parent, &state)
            let key = self.key(mount.name, in: parent, state)
            guard let id = state.nodes[parent]!.children.removeValue(forKey: key) else {
                throw WerfError(.gone, path: mount)
            }
            return (parent, key, id)
        }
        return { [self] in state.withLock { $0.nodes[parent]!.children[key] = id } }
    }

    public func setFree(_ free: Int64, on id: String) { state.withLock { $0.disks[id]!.volume.free = free } }

    /// Lets every operation for which this returns a code fail with it.
    public func failWhen(_ fail: (@Sendable (CallName, ItemPath) -> ErrorCode?)?) {
        state.withLock { $0.fail = fail }
    }

    /// What another program does: writes a file, and makes the folders above it.
    public func write(_ path: ItemPath, _ content: Data, tags: [String] = [], rights: Int = 0o644) throws {
        try state.withLock { state in
            try addFolders(path.parent, &state)
            let id = try (try? find(path, &state)) ?? add(path, kind: .file, volume: nil, &state)
            state.time += 1_000_000_000
            state.nodes[id]!.content = content
            state.nodes[id]!.size = Int64(content.count)
            state.nodes[id]!.modified = state.time
            state.nodes[id]!.tags = tags
            state.nodes[id]!.rights = rights
        }
    }

    public func addFolder(_ path: ItemPath, rights: Int = 0o755) throws {
        try state.withLock { state in
            try addFolders(path, &state)
            state.nodes[try find(path, &state)]!.rights = rights
        }
    }

    public func addLink(_ path: ItemPath, to target: ItemPath?) throws {
        try state.withLock { state in
            let id = try add(path, kind: .link, volume: nil, &state)
            state.nodes[id]!.link = target
        }
    }

    /// A zip with these items. One can hold more than its size says.
    public func addZip(_ path: ItemPath, _ items: [(item: ZipItem, content: Data)]) throws {
        try write(path, Data(repeating: 0, count: 100 + items.count))
        try state.withLock { $0.nodes[try find(path, &$0)]!.zip = items }
    }

    /// Items whose size and date cannot be read; of a folder also its list.
    public func setUnread(_ paths: Set<ItemPath>) { state.withLock { $0.unread = paths } }

    public func content(_ path: ItemPath) -> Data? {
        state.withLock { state in (try? find(path, &state)).flatMap { state.nodes[$0]?.content } }
    }

    public func tagsAndRights(_ path: ItemPath) throws -> (tags: [String], rights: Int) {
        try state.withLock { state in
            let node = state.nodes[try find(path, &state)]!
            return (node.tags, node.rights)
        }
    }

    /// Every item, for comparing the disk before and after.
    public func everything(below folder: ItemPath = .root) throws -> [ItemPath] {
        try list(folder).flatMap { item in
            [item.path] + (item.kind == .folder ? try everything(below: item.path) : [])
        }
    }

    // MARK: Nodes

    private static func node(mirroring item: Item) -> Node {
        var node = Node(
            name: item.path.name, kind: item.kind, volume: item.fingerprint.volume,
            file: item.fingerprint.file, size: item.size, modified: item.fingerprint.modified)
        node.created = item.created
        node.origin = item.path
        node.isLoaded = item.kind != .folder
        return node
    }

    private func load(_ id: Int, _ state: inout State) throws {
        guard let base, let node = state.nodes[id], !node.isLoaded, let origin = node.origin else { return }
        state.nodes[id]!.isLoaded = true
        for item in try base.list(origin) {
            let child = state.next
            state.next += 1
            state.nodes[child] = Self.node(mirroring: item)
            if state.disks[item.fingerprint.volume] == nil {
                state.disks[item.fingerprint.volume] = Disk(volume: try base.volume(item.path), cannotKeep: [])
            }
            state.nodes[id]!.children[key(item.path.name, in: id, state)] = child
        }
    }

    private func key(_ name: String, in folder: Int, _ state: State) -> String {
        state.disks[state.nodes[folder]!.volume]!.volume.key(name)
    }

    private func find(_ path: ItemPath, _ state: inout State) throws -> Int {
        var id = 0
        for part in path.parts {
            try load(id, &state)
            guard state.nodes[id]!.kind == .folder,
                let child = state.nodes[id]!.children[key(part, in: id, state)]
            else { throw WerfError(.gone, path: path) }
            id = child
        }
        return id
    }

    private func isWritable(_ id: Int, _ state: State) -> Bool {
        let node = state.nodes[id]!
        if let base, let origin = node.origin { return base.mayRemove(origin.appending("any name")) }
        return node.rights & 0o200 != 0
    }

    @discardableResult
    private func add(_ path: ItemPath, kind: ItemKind, volume: String?, _ state: inout State) throws -> Int {
        let parent = try find(path.parent, &state)
        try load(parent, &state)
        let key = key(path.name, in: parent, state)
        if !isWritable(parent, state) { throw WerfError(.noAccess, path: path) }
        if state.nodes[parent]!.children[key] != nil { throw WerfError(.nameClash, path: path) }
        let id = state.next
        state.next += 1
        state.time += 1_000_000_000
        var node = Node(
            name: path.name, kind: kind, volume: volume ?? state.nodes[parent]!.volume, file: "m\(id)",
            modified: state.time)
        if kind == .folder { node.rights = 0o755 }
        state.nodes[id] = node
        state.nodes[parent]!.children[key] = id
        state.nodes[parent]!.modified = state.time
        return id
    }

    private func addFolders(_ path: ItemPath, _ state: inout State) throws {
        var place = ItemPath.root
        for part in path.parts {
            place = place.appending(part)
            if (try? find(place, &state)) == nil { try add(place, kind: .folder, volume: nil, &state) }
        }
    }

    private func remove(_ path: ItemPath, _ state: inout State) throws -> Int {
        let parent = try find(path.parent, &state)
        let id = try find(path, &state)
        state.time += 1_000_000_000
        state.nodes[parent]!.children[key(path.name, in: parent, state)] = nil
        state.nodes[parent]!.modified = state.time
        return id
    }

    private func item(_ id: Int, _ path: ItemPath, _ state: State) -> Item {
        let node = state.nodes[id]!
        return Item(
            path: path.isRoot ? path : path.sibling(node.name), kind: node.kind,
            fingerprint: Fingerprint(volume: node.volume, file: node.file, size: node.size, modified: node.modified),
            created: node.created)
    }

    private func change<T>(_ call: CallName, _ path: ItemPath, _ body: (inout State) throws -> T) throws -> T {
        try state.withLock { state in
            if let code = state.fail?(call, path) { throw WerfError(code, path: path) }
            return try body(&state)
        }
    }

    // MARK: FileSystem

    public func resolve(_ folder: ItemPath) throws -> ItemPath {
        var place = ItemPath.root
        for part in folder.parts {
            let next = place.appending(part)
            let found = try read(next)
            guard found.kind == .link else {
                place = found.path
                continue
            }
            if let base {
                guard let origin = try state.withLock({ $0.nodes[try find(next, &$0)]!.origin }) else {
                    throw WerfError(.gone, path: next)
                }
                place = try base.resolve(origin)
            } else {
                guard let target = try state.withLock({ $0.nodes[try find(next, &$0)]!.link }) else {
                    throw WerfError(.gone, path: next)
                }
                place = try resolve(target)
            }
        }
        return place
    }

    public func read(_ path: ItemPath) throws -> Item {
        try state.withLock { state in item(try find(path, &state), path, state) }
    }

    public func list(_ folder: ItemPath) throws -> [Item] {
        try state.withLock { state in
            let id = try find(folder, &state)
            guard state.nodes[id]!.kind == .folder else { throw WerfError(.gone, path: folder) }
            try load(id, &state)
            return state.nodes[id]!.children.values
                .map { item($0, folder.appending(state.nodes[$0]!.name), state) }
                .sorted { $0.path.name < $1.path.name }
        }
    }

    public func survey(_ folder: ItemPath) throws -> Survey {
        let unread = state.withLock { $0.unread }
        if unread.contains(folder) { throw WerfError(.noAccess, path: folder) }
        if let base, let origin = try state.withLock({ $0.nodes[try find(folder, &$0)]!.origin }) { _ = try base.survey(origin) }
        let items = try list(folder)
        return Survey(
            items: items.filter { $0.kind == .folder || !unread.contains($0.path) },
            unread: items.filter { $0.kind != .folder && unread.contains($0.path) }.map(\.path.name))
    }

    public func linkTarget(_ path: ItemPath) throws -> String {
        let node = try state.withLock { $0.nodes[try find(path, &$0)]! }
        if let base, let origin = node.origin { return try base.linkTarget(origin) }
        return node.linkText ?? node.link.map { "/" + $0.text } ?? "nowhere"
    }

    // MARK: Zip files

    public func zipItems(_ zip: ItemPath) throws -> [ZipItem] {
        let node = try state.withLock { $0.nodes[try find(zip, &$0)]! }
        if let base, let origin = node.origin { return try base.zipItems(origin) }
        guard let items = node.zip else { throw WerfError(.zipDamaged, path: zip) }
        return items.map(\.item)
    }

    public func extract(
        _ item: ZipItem, of zip: ItemPath, to target: ItemPath, next: (Int64) async throws -> Int64
    ) async throws {
        try change(.extract, target) { _ = try add(target, kind: item.kind, volume: nil, &$0) }
        let content = state.withLock { state in (try? find(zip, &state)).flatMap { state.nodes[$0]?.zip?.first { $0.item.number == item.number }?.content } }
        // On the stage of a rehearsal only the size counts.
        let size = item.kind == .link ? Int64((item.link ?? "").utf8.count) : content.map { Int64($0.count) } ?? item.size
        try await grow(target, to: size, .extract) { done in
            if item.kind == .file, done > item.size { throw WerfError(.zipUnsafe, path: target) }
            return try await next(done)
        }
        try state.withLock { state in
            let id = try find(target, &state)
            state.nodes[id]!.content = content ?? Data()
            state.nodes[id]!.linkText = item.link
        }
        try finishUnpacked(target, like: item, of: zip)
    }

    /// Lets a new file grow block by block, as a real one does.
    private func grow(_ target: ItemPath, to size: Int64, _ call: CallName, next: (Int64) async throws -> Int64) async throws {
        var done: Int64 = 0
        while true {
            let room = try await next(done)
            if done == size { return }
            let block = min(room, size - done)
            try change(call, target) { state in
                let id = try find(target, &state)
                let volume = state.nodes[id]!.volume
                guard state.disks[volume]!.volume.free >= block else { throw WerfError(.diskFull, path: target) }
                state.disks[volume]!.volume.free -= block
                state.nodes[id]!.size += block
            }
            done += block
        }
    }

    public func finishUnpacked(_ folder: ItemPath, like item: ZipItem?, of zip: ItemPath) throws {
        try state.withLock { state in
            let id = try find(folder, &state)
            if let date = item?.modified { state.nodes[id]!.modified = Int64(date.timeIntervalSince1970 * 1e9) }
            if let rights = item?.rights { state.nodes[id]!.rights = rights | 0o600 }
        }
    }

    public func writeZip(
        _ sources: [ZipSource], to target: ItemPath, next: (Int64) async throws -> Int64
    ) async throws {
        try change(.zipWrite, target) { _ = try add(target, kind: .file, volume: nil, &$0) }
        var items: [(item: ZipItem, content: Data)] = []
        for (number, source) in sources.enumerated() {
            let path = source.item.path
            if state.withLock({ $0.unread.contains(path) }) { throw WerfError(.noAccess, path: path) }
            let link = source.item.kind == .link ? try linkTarget(path) : nil
            items.append(
                (
                    ZipItem(
                        number: number, name: source.name, kind: source.item.kind, size: source.item.size,
                        modified: source.item.fingerprint.modifiedDate, link: link), content(path) ?? Data()
                ))
        }
        try await grow(target, to: sources.reduce(0) { $0 + $1.item.size }, .zipWrite, next: next)
        try state.withLock { $0.nodes[try find(target, &$0)]!.zip = items }
    }

    public func volume(_ path: ItemPath) throws -> Volume {
        try state.withLock { state in state.disks[state.nodes[try find(path, &state)]!.volume]!.volume }
    }

    public func mayRemove(_ path: ItemPath) -> Bool {
        state.withLock { state in
            guard let parent = try? find(path.parent, &state), isWritable(parent, state) else { return false }
            guard let base, let id = try? find(path, &state), let origin = state.nodes[id]!.origin else {
                return true
            }
            return base.mayRemove(origin)
        }
    }

    public func makeFolder(_ path: ItemPath) throws {
        try change(.makeFolder, path) { _ = try add(path, kind: .folder, volume: nil, &$0) }
    }

    public func makeFile(_ path: ItemPath) throws {
        try change(.makeFile, path) { _ = try add(path, kind: .file, volume: nil, &$0) }
    }

    public func clone(_ path: ItemPath, to target: ItemPath) throws -> [Property] {
        try change(.clone, path) { state in
            let source = state.nodes[try find(path, &state)]!
            guard state.nodes[try find(target.parent, &state)]!.volume == source.volume else {
                throw WerfError(.otherDisk, path: target)
            }
            return try fill(target, like: source, &state)
        }
    }

    public func copy(
        _ path: ItemPath, to target: ItemPath, next: (Int64) async throws -> Int64
    ) async throws -> [Property] {
        let size = try read(path).size
        try change(.copy, path) { state in
            let source = state.nodes[try find(path, &state)]!
            let volume = state.nodes[try find(target.parent, &state)]!.volume
            if source.kind == .link, state.disks[volume]!.cannotKeep.contains(.links) {
                throw WerfError(.cannotKeep, path: path)
            }
            _ = try add(target, kind: source.kind, volume: nil, &state)
        }
        var done: Int64 = 0
        while true {
            let room = try await next(done)
            if done == size { break }
            let block = min(room, size - done)
            try change(.copy, path) { state in
                let id = try find(target, &state)
                let volume = state.nodes[id]!.volume
                guard state.disks[volume]!.volume.free >= block else { throw WerfError(.diskFull, path: target) }
                state.disks[volume]!.volume.free -= block
                state.nodes[id]!.size += block
            }
            done += block
        }
        return try change(.copy, path) { state in
            let source = state.nodes[try find(path, &state)]!
            _ = try remove(target, &state)
            return try fill(target, like: source, &state)
        }
    }

    private func fill(_ target: ItemPath, like source: Node, _ state: inout State) throws -> [Property] {
        let id = try add(target, kind: source.kind, volume: nil, &state)
        state.nodes[id]!.size = source.size
        state.nodes[id]!.content = source.content
        state.nodes[id]!.link = source.link
        (state.nodes[id]!.linkText, state.nodes[id]!.zip) = (source.linkText, source.zip)
        return keep(id, like: source, &state)
    }

    private func keep(_ id: Int, like source: Node, _ state: inout State) -> [Property] {
        let cannotKeep = state.disks[state.nodes[id]!.volume]!.cannotKeep
        var lost: [Property] = []
        state.nodes[id]!.modified = source.modified
        if cannotKeep.contains(.tags), !source.tags.isEmpty {
            lost.append(.tags)
        } else {
            state.nodes[id]!.tags = source.tags
        }
        if cannotKeep.contains(.rights), source.rights != state.nodes[id]!.rights {
            lost.append(.rights)
        } else {
            state.nodes[id]!.rights = source.rights
        }
        return lost
    }

    public func finishFolder(_ path: ItemPath, like original: ItemPath) throws -> [Property] {
        try change(.setTags, path) { state in
            let source = state.nodes[try find(original, &state)]!
            return keep(try find(path, &state), like: source, &state)
        }
    }

    public func details(_ folder: ItemPath) throws -> FolderDetails {
        try state.withLock { state in
            let node = state.nodes[try find(folder, &state)]!
            let tags = node.tags.isEmpty ? [:] : ["tags": try WerfJSON.encode(node.tags)]
            return FolderDetails(modified: node.modified, rights: node.rights, attributes: tags)
        }
    }

    public func setDetails(_ details: FolderDetails, on folder: ItemPath) throws {
        try change(.setTags, folder) { state in
            let id = try find(folder, &state)
            state.nodes[id]!.modified = details.modified
            state.nodes[id]!.rights = details.rights
            state.nodes[id]!.tags =
                try details.attributes["tags"].map { try WerfJSON.decode([String].self, from: $0) } ?? []
        }
    }

    /// Marks a file as online only; `comes` says whether a download works.
    public func setOnlineOnly(_ path: ItemPath, comes: Bool = true) {
        state.withLock { $0.onlineOnly[path] = comes }
    }

    public func isOnlineOnly(_ path: ItemPath) -> Bool { state.withLock { $0.onlineOnly[path] != nil } }

    public func download(_ path: ItemPath, check: () async throws -> Void) async throws {
        try await check()
        try state.withLock { state in
            if state.onlineOnly[path] == false { throw WerfError(.downloadFailed, path: path) }
            state.onlineOnly[path] = nil
        }
    }

    /// Tags and a date for a folder, as another program sets them.
    public func setTags(_ tags: [String], modified: Int64, on path: ItemPath) throws {
        try state.withLock { state in
            let id = try find(path, &state)
            state.nodes[id]!.tags = tags
            state.nodes[id]!.modified = modified
        }
    }

    public func tags(_ path: ItemPath) throws -> [FileTag] {
        try state.withLock { state in state.nodes[try find(path, &state)]!.tags.map(FileTag.init(stored:)) }
    }

    public func setTags(_ tags: [FileTag], on path: ItemPath) throws {
        try change(.setTags, path) { state in
            let id = try find(path, &state)
            guard state.nodes[id]!.rights & 0o200 != 0 else { throw WerfError(.noAccess, path: path) }
            state.nodes[id]!.tags = tags.map(\.stored)
        }
    }

    public func flush(_ path: ItemPath) throws { state.withLock { $0.flushed.append(path) } }

    /// What was flushed so far, in order.
    public var flushed: [ItemPath] { state.withLock { $0.flushed } }

    public func rename(_ path: ItemPath, to target: ItemPath) throws {
        try change(.rename, path) { state in
            let id = try find(path, &state)
            let from = try find(path.parent, &state)
            let parent = try find(target.parent, &state)
            try load(parent, &state)
            guard state.nodes[parent]!.volume == state.nodes[id]!.volume else {
                throw WerfError(.otherDisk, path: target)
            }
            guard isWritable(from, state), isWritable(parent, state) else { throw WerfError(.noAccess, path: path) }
            let taken = state.nodes[parent]!.children[key(target.name, in: parent, state)]
            guard taken == nil || taken == id else { throw WerfError(.nameClash, path: target) }
            _ = try remove(path, &state)
            state.nodes[id]!.name = target.name
            state.nodes[parent]!.children[key(target.name, in: parent, state)] = id
            state.nodes[parent]!.modified = state.time
        }
    }

    public func trash(_ path: ItemPath) throws -> ItemPath {
        guard let trash = try volume(path.parent).trash else { throw WerfError(.noTrash, path: path) }
        if let code = state.withLock({ $0.fail?(.trash, path) }) { throw WerfError(code, path: path) }
        try state.withLock { try addFolders(trash, &$0) }
        var count = 0
        while true {
            let isFolder = try read(path).kind == .folder
            let name = count == 0 ? path.name : ItemName.variant(of: path.name, count, style: .number, isFolder: isFolder)
            do {
                try rename(path, to: trash.appending(name))
                return trash.appending(name)
            } catch let error as WerfError where error.code == .nameClash {
                count += 1
            }
        }
    }

    public func delete(_ path: ItemPath) throws {
        try change(.delete, path) { state in
            let id = try find(path, &state)
            try load(id, &state)
            guard isWritable(try find(path.parent, &state), state), state.nodes[id]!.children.isEmpty else {
                throw WerfError(.noAccess, path: path)
            }
            _ = try remove(path, &state)
            state.disks[state.nodes[id]!.volume]!.volume.free += state.nodes[id]!.size
            state.nodes[id] = nil
        }
    }
}

/// The state folder in memory.
public final class MemoryStateStore: StateStore {
    private struct State {
        var journals: [RunID: [Data]] = [:]
        var broken: [String: [Data]] = [:]
        var moves: [Data] = []
    }
    private let state = Mutex(State())

    public init() {}

    init(copying other: any StateStore) throws {
        var copy = State()
        // One that cannot be read is no reason to stop here; recovery leaves it out as well.
        for run in try other.journals() { copy.journals[run] = try? other.readJournal(run) }
        copy.moves = try other.readMoves()
        state.withLock { [copy] in $0 = copy }
    }

    public func journals() -> [RunID] {
        state.withLock { $0.journals.keys.sorted { $0.description < $1.description } }
    }

    public func readJournal(_ run: RunID) throws -> [Data] {
        try state.withLock { state in
            guard let lines = state.journals[run] else { throw WerfError(.gone) }
            return lines
        }
    }

    public func createJournal(_ run: RunID, firstLine: Data) throws {
        try state.withLock { state in
            guard state.journals[run] == nil else { throw WerfError(.notPermittedAction, detail: .alreadyRan) }
            state.journals[run] = [firstLine]
        }
    }

    public func appendJournal(_ run: RunID, line: Data) throws {
        try state.withLock { state in
            guard state.journals[run] != nil else { throw WerfError(.gone) }
            state.journals[run]!.append(line)
        }
    }

    public func removeJournal(_ run: RunID) throws { state.withLock { $0.journals[run] = nil } }

    public func setAsideJournal(_ run: RunID, as name: String) throws -> String {
        try state.withLock { state in
            guard let lines = state.journals.removeValue(forKey: run) else { throw WerfError(.gone) }
            var free = name
            var count = 1
            while state.broken[free] != nil {
                count += 1
                free = "\(name)-\(count)"
            }
            state.broken[free] = lines
            return free
        }
    }

    /// The journals that were set aside, by name.
    var broken: [String: [Data]] { state.withLock { $0.broken } }

    public func readMoves() -> [Data] { state.withLock { $0.moves } }

    public func updateMoves(_ change: ([Data]) throws -> [Data]) throws {
        try state.withLock { $0.moves = try change($0.moves) }
    }
}

/// Finds out whether a point of `--stop-after` or `pauseAt` exists, before anything runs (5.8).
///
/// The same run is done once in memory, on a mirror of the disk, and its calls are counted.
enum Rehearsal {
    static func check(
        _ options: CallCounter.Options, fs: any FileSystem, store: any StateStore,
        _ rehearse: (any FileSystem, any StateStore) async throws -> CallCounter
    ) async throws {
        let points = [options.stopAfter, options.pauseAt].compactMap(\.self).filter { $0.call > 0 }
        guard !points.isEmpty else { return }
        let counter = try await rehearse(MemoryFileSystem(mirroring: fs), MemoryStateStore(copying: store))
        guard points.allSatisfy(counter.contains) else { throw WerfError(.notUnderstood) }
    }
}
