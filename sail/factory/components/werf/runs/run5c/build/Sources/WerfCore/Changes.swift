import Foundation

// What Claude sessions changed, with the earlier versions (US-21, 6.6). This file only decides; the
// copies themselves are made by WerfLink and kept by `VersionFolder`.

/// The kept copy of an item from just before a change.
public struct Version: Codable, Equatable, Sendable {
    /// The folder in `versions/`.
    public var id: String
    /// The name of the copy in that folder.
    public var name: String
    public var size: Int64
    /// The item as it was, to find its version again after it moved (6.6).
    public var file: String?

    /// Whether a text can be the folder of a version: one valid name, so that it stays right in `versions/` (F3).
    public static func isId(_ text: String) -> Bool {
        text != "." && text != ".." && !text.contains("/") && (try? ItemName.validate(text)) != nil
    }

    /// Whether this version stays inside `versions/`: an id as Werf makes them, and a valid name (F3).
    public var isSound: Bool { Self.isId(id) && (try? ItemName.validate(name)) != nil }

    public init(id: String, name: String, size: Int64, file: String? = nil) {
        self.id = id
        self.name = name
        self.size = size
        self.file = file
    }
}

/// One item that a session changed.
public struct Change: Codable, Equatable, Sendable, Identifiable {
    public enum Kind: String, Codable, Sendable { case changed, made, moved, renamed, trashed, deleted }
    /// Whether the session said so itself, or Werf saw it after a command.
    public enum Certainty: String, Codable, Sendable { case reported, probably }
    public enum State: String, Codable, Sendable { case kept, listedOnly, putBack }
    /// Why there is no earlier version.
    public enum Missing: String, Codable, Sendable { case size, space, noVersion = "none", trash }

    public var id: String
    /// The first conversation of the session, which stays the same after `/clear` and `--resume`.
    public var session: String
    public var name: String
    public var folder: ItemPath?
    public var time: Date
    public var kind: Kind
    public var certainty: Certainty
    /// Where the item is after the change, or was when it is gone.
    public var path: ItemPath
    /// Where it was before a move or a rename.
    public var old: ItemPath?
    public var isFolder: Bool
    public var version: Version?
    public var state: State
    public var why: Missing?
    /// The place in the Trash.
    public var trashed: ItemPath?
    /// The item as the session left it, to see that the user changed it later.
    public var after: Fingerprint?
    /// The run that put it back.
    public var run: RunID?

    /// In the file `version` is the version of the line itself (NAT-16), and the earlier version is `copy`.
    enum CodingKeys: String, CodingKey {
        case id, session, name, folder, time, kind, certainty, path, old, isFolder, state, why, trashed, after, run
        case version = "copy"
    }

    public init(
        id: String = UUID().uuidString.lowercased(), session: String, name: String, folder: ItemPath?, time: Date, kind: Kind,
        certainty: Certainty, path: ItemPath, old: ItemPath? = nil, isFolder: Bool = false, version: Version? = nil,
        why: Missing? = nil, trashed: ItemPath? = nil, after: Fingerprint? = nil
    ) {
        self.id = id
        self.session = session
        self.name = name
        self.folder = folder
        self.time = time
        self.kind = kind
        self.certainty = certainty
        self.path = path
        self.old = old
        self.isFolder = isFolder
        self.version = version
        let needsVersion = kind == .changed || kind == .deleted
        self.why = version == nil && needsVersion ? why ?? .noVersion : nil
        state = self.why == nil ? .kept : .listedOnly
        self.trashed = trashed
        self.after = after
    }
}

/// One line of `changes.jsonl`: the change, and the version of the format (NAT-16).
public struct ChangeLine: Codable, Sendable {
    public static let version = 1
    public var change: Change

    private enum Key: String, CodingKey { case version }

    public init(_ change: Change) { self.change = change }

    public init(from decoder: any Decoder) throws {
        change = try Change(from: decoder)
        let line = try decoder.container(keyedBy: Key.self)
        if let version = try? line.decode(Int.self, forKey: .version) {
            guard version <= Self.version else {
                throw DecodingError.dataCorruptedError(forKey: .version, in: line, debugDescription: "a newer line")
            }
        } else {
            // Before the lines had a version, this was the place of the earlier version of the item.
            change.version = try line.decodeIfPresent(Version.self, forKey: .version)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        try change.encode(to: encoder)
        var line = encoder.container(keyedBy: Key.self)
        try line.encode(Self.version, forKey: .version)
    }

    /// Nothing for a line that is broken, or of a newer version.
    /// An earlier version whose id or name would lead out of `versions/` is dropped: the item then says that it
    /// has none, and nothing outside is read or removed for it (F3).
    public static func read(_ line: Data) -> Change? {
        guard var change = try? WerfJSON.decode(Self.self, from: line).change else { return nil }
        if let version = change.version, !version.isSound {
            change.version = nil
            change.why = .noVersion
        }
        return change
    }
}

/// One line of the changes view: all that happened to one item, in one.
public struct ChangeRow: Equatable, Sendable, Identifiable {
    public var path: ItemPath
    public var kind: Change.Kind
    public var isBack = false
    public var certainty: Change.Certainty
    /// Where the item was before the session touched it.
    public var old: ItemPath?
    public var isFolder: Bool
    public var version: Version?
    public var why: Change.Missing?
    public var trashed: ItemPath?
    public var after: Fingerprint?
    public var time: Date
    public var changes: [String]

    public var id: String { changes[0] }
    /// Where it goes back to.
    public var home: ItemPath { old ?? path }
    public var canGoBack: Bool { !isBack && why == nil }

    fileprivate init(_ change: Change) {
        path = change.path
        kind = change.kind
        isBack = change.state == .putBack
        certainty = change.certainty
        old = change.old
        isFolder = change.isFolder
        version = change.version
        why = change.why
        trashed = change.trashed
        after = change.after
        time = change.time
        changes = [change.id]
    }
}

/// The list of `changes.jsonl`.
public struct ChangeBook: Equatable, Sendable {
    public struct Limits: Equatable, Sendable {
        public var days = 7
        public var space: Int64 = 1_000_000_000
        public var size: Int64 = 100_000_000
        public init() {}
    }

    /// The oldest first.
    public private(set) var changes: [Change] = []

    public init(_ changes: [Change] = []) { self.changes = changes.sorted { $0.time < $1.time } }

    public init(lines: [Data]) { self.init(lines.compactMap(ChangeLine.read)) }

    /// The versions that the list names. Any other copy may go.
    public var versions: Set<String> { Set(changes.compactMap(\.version?.id)) }

    private var used: Int64 {
        var seen: Set<String> = []
        return changes.compactMap(\.version).filter { seen.insert($0.id).inserted }.reduce(0) { $0 + $1.size }
    }

    public mutating func add(_ new: [Change], limits: Limits) {
        changes = (changes + new).sorted { $0.time < $1.time }
        fit(limits)
    }

    /// Above the space the oldest versions go first; their change stays in the list, with the reason.
    public mutating func fit(_ limits: Limits) {
        var used = used
        for index in changes.indices {
            guard used > limits.space else { return }
            guard let version = changes[index].version else { continue }
            used -= version.size
            drop(version.id, .space)
        }
    }

    private mutating func drop(_ version: String, _ why: Change.Missing) {
        for index in changes.indices where changes[index].version?.id == version {
            changes[index].version = nil
            // A move that a plan reported goes back without a version.
            if [.changed, .deleted].contains(changes[index].kind) || changes[index].certainty == .probably {
                changes[index].why = why
                if changes[index].state == .kept { changes[index].state = .listedOnly }
            }
        }
    }

    /// Everything past its age goes, with its version.
    public mutating func expire(now: Date, _ limits: Limits) {
        let first = now.addingTimeInterval(-Double(limits.days) * 86_400)
        changes.removeAll { $0.time < first }
        fit(limits)
    }

    /// An item that was deleted for good has no earlier version either, nor has anything below it.
    /// It is found by its place, by the places that it had, and by its file id.
    public mutating func forget(_ gone: [(path: ItemPath, file: String?)]) {
        let files = Set(gone.compactMap(\.file).filter { !$0.isEmpty })
        for change in changes {
            let places = [change.path, change.old, change.trashed].compactMap { $0 }
            let isGone = gone.contains { item in places.contains { $0.isSameOrInside(item.path) } }
                || change.after.map { files.contains($0.file) } == true || change.version?.file.map(files.contains) == true
            guard isGone else { continue }
            if let version = change.version { drop(version.id, .noVersion) }
            guard let index = changes.firstIndex(where: { $0.id == change.id }) else { continue }
            if changes[index].kind == .trashed {
                changes[index].why = .trash
                changes[index].state = .listedOnly
            }
        }
        // The same item can have changed before it went to the Trash, under its old name.
        for place in changes.filter({ $0.why == .trash }).compactMap(\.old) {
            for change in changes where change.path == place || change.old == place {
                if let version = change.version { drop(version.id, .noVersion) }
            }
        }
    }

    // MARK: Putting back

    public mutating func markBack(_ ids: some Sequence<String>, run: RunID) {
        let ids = Set(ids)
        for index in changes.indices where ids.contains(changes[index].id) {
            changes[index].state = .putBack
            changes[index].run = run
        }
    }

    /// An undo of that run: the items are as the session left them.
    public mutating func markNotBack(run: RunID) {
        for index in changes.indices where changes[index].run == run && changes[index].state == .putBack {
            changes[index].state = changes[index].why == nil ? .kept : .listedOnly
            changes[index].run = nil
        }
    }

    // MARK: The view

    /// The sessions with changes, the one that changed something last first.
    public var sessions: [String] {
        var seen: Set<String> = []
        return changes.reversed().map(\.session).filter { seen.insert($0).inserted }
    }

    public func last(of session: String) -> Change? { changes.last { $0.session == session } }

    /// The lines of a session, the newest first. A file that changed more than once is one line, with
    /// the version from before the first time.
    public func rows(of session: String) -> [ChangeRow] {
        var rows: [ChangeRow] = []
        for change in changes where change.session == session {
            let new = ChangeRow(change)
            let place = change.old.flatMap { old in [.moved, .renamed, .trashed].contains(change.kind) ? old : nil } ?? change.path
            guard let index = rows.lastIndex(where: { $0.path == place && !$0.isBack && ![.trashed].contains($0.kind) }), !new.isBack else {
                rows.append(new)
                continue
            }
            var row = rows.remove(at: index)
            let wasMade = row.kind == .made
            let wasDeleted = row.kind == .deleted
            row.time = change.time
            row.changes.append(change.id)
            row.certainty = [row.certainty, change.certainty].contains(.probably) ? .probably : .reported
            row.after = change.after
            row.isFolder = change.isFolder
            switch change.kind {
            case .changed:
                if row.kind == .deleted { row.kind = .changed }
                // Before a move nothing was kept; the first copy after it is still the old text.
                if [.moved, .renamed].contains(row.kind), row.version == nil {
                    row.version = change.version
                    row.why = change.why
                }
            case .made: if wasDeleted { row.kind = .changed }
            case .moved, .renamed:
                row.old = wasMade ? nil : row.home
                row.path = change.path
                if !wasMade {
                    row.kind = row.old?.parent == change.path.parent ? .renamed : .moved
                    if row.version == nil { row.version = change.version }
                }
            case .trashed:
                // What the session made and threw away again needs nothing.
                row.old = row.home
                row.kind = .trashed
                row.path = change.path
                row.trashed = change.trashed
                if change.why == .trash { row.why = .trash } else if row.version == nil, !wasMade { row.why = nil }
            case .deleted:
                if wasMade { continue }
                row.kind = .deleted
                row.version = row.version ?? change.version
                row.why = row.version == nil ? row.why ?? change.why : nil
            }
            rows.append(row)
        }
        return rows.sorted { $0.time > $1.time }
    }
}

// MARK: - What a command did

/// The items below a folder, with what is needed to see a change.
public struct Inventory: Codable, Equatable, Sendable {
    public struct Mark: Codable, Equatable, Sendable {
        public var kind: ItemKind
        public var size: Int64
        /// Nanoseconds since 1970.
        public var modified: Int64
        public var file: String

        public init(kind: ItemKind, size: Int64, modified: Int64, file: String) {
            self.kind = kind
            self.size = size
            self.modified = modified
            self.file = file
        }

        fileprivate func hasSameContents(as other: Mark) -> Bool {
            kind == other.kind && (kind == .folder || size == other.size && modified == other.modified)
        }
    }

    /// By the path below the folder.
    public var items: [String: Mark]
    public init(_ items: [String: Mark] = [:]) { self.items = items }

    // It is kept beside the copy of a folder, so it has a version too (NAT-16). Without one it is the first.
    private static let version = 1
    private enum CodingKeys: String, CodingKey { case items, version }

    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        guard try fields.decodeIfPresent(Int.self, forKey: .version) ?? 1 <= Self.version else {
            throw DecodingError.dataCorruptedError(forKey: .version, in: fields, debugDescription: "a newer list")
        }
        items = try fields.decode([String: Mark].self, forKey: .items)
    }

    public func encode(to encoder: any Encoder) throws {
        var fields = encoder.container(keyedBy: CodingKeys.self)
        try fields.encode(items, forKey: .items)
        try fields.encode(Self.version, forKey: .version)
    }

    public enum Difference: Equatable, Sendable {
        case changed(String), made(String), deleted(String)
        case moved(from: String, to: String)
    }

    private static func parent(_ path: String) -> String? { path.lastIndex(of: "/").map { String(path[..<$0]) } }
    private static func isNoise(_ path: String) -> Bool { path == ".DS_Store" || path.hasSuffix("/.DS_Store") }

    /// What happened between two moments. Of a folder that came or went only the folder is named.
    public func differences(to now: Inventory) -> [Difference] {
        var gone = Set(items.keys.filter { now.items[$0] == nil && !Self.isNoise($0) })
        var new = Set(now.items.keys.filter { items[$0] == nil && !Self.isNoise($0) })
        var answers: [Difference] = []
        for (path, mark) in items {
            guard let other = now.items[path], !Self.isNoise(path), !mark.hasSameContents(as: other) else { continue }
            answers.append(.changed(path))
        }
        // An item that is found again under its own file id was moved, not deleted.
        let byFile = Dictionary(new.map { (now.items[$0]!.file, $0) }) { first, _ in first }
        for path in gone.sorted() where gone.contains(path) {
            let mark = items[path]!
            guard !mark.file.isEmpty, let target = byFile[mark.file], new.contains(target), now.items[target]!.kind == mark.kind,
                mark.kind == .folder || mark.hasSameContents(as: now.items[target]!)
            else { continue }
            answers.append(.moved(from: path, to: target))
            gone.remove(path)
            new.remove(target)
            guard mark.kind == .folder else { continue }
            for inner in gone.filter({ $0.hasPrefix(path + "/") }) {
                let moved = target + inner.dropFirst(path.count)
                guard new.remove(moved) != nil else { continue }
                gone.remove(inner)
                if !items[inner]!.hasSameContents(as: now.items[moved]!) { answers.append(.changed(moved)) }
            }
        }
        func isTop(_ path: String, in set: Set<String>) -> Bool {
            var place = Self.parent(path)
            while let folder = place {
                if set.contains(folder) { return false }
                place = Self.parent(folder)
            }
            return true
        }
        answers += gone.filter { isTop($0, in: gone) }.map(Difference.deleted)
        answers += new.filter { isTop($0, in: new) }.map(Difference.made)
        return answers.sorted { $0.place < $1.place }
    }
}

extension Inventory.Difference {
    var place: String {
        switch self {
        case .changed(let path), .made(let path), .deleted(let path), .moved(_, let path): path
        }
    }
}

/// Why nothing can be kept for the commands of a session (low.why.*).
public enum NoKeep: String, Codable, Sendable {
    case home, disk, large, cloud, otherDisk, off
    public var textKey: String { "low.why.\(rawValue)" }
    public static let mostItems = 20_000

    /// What is known before the items are counted.
    public static func reason(
        for folder: ItemPath, home: ItemPath, mount: ItemPath, isOwnDisk: Bool, clouds: [ItemPath], isOn: Bool
    ) -> NoKeep? {
        if !isOn { return .off }
        if folder == home || home.isInside(folder) && folder != mount { return .home }
        if folder == mount || folder.isRoot { return .disk }
        if clouds.contains(where: { folder.isSameOrInside($0) || $0.isInside(folder) }) { return .cloud }
        return isOwnDisk ? nil : .otherDisk
    }
}

// MARK: - Put back

extension Planner {
    /// What a row would do when it goes back.
    public struct BackDraft: Sendable {
        public var plan: Plan
        /// The rows that a run of this plan puts back, by the number of their last step.
        public var rows: [Int: ChangeRow]
        /// The rows that cannot go back.
        public var left: [ChangeRow]
        /// The steps of items that the user changed after the session did.
        public var both: Set<Int>
    }

    /// Whether the item is not as the session left it: the user changed it since.
    public func isChangedByUser(_ row: ChangeRow) -> Bool {
        guard let after = row.after, !row.isBack, row.kind != .trashed, row.kind != .deleted else { return false }
        guard let now = try? existing(row.path) else { return false }
        return row.isFolder ? now.fingerprint.file != after.file : now.fingerprint != after
    }

    /// The plan that brings rows back. `place` says where a version is. With `usesOld` the user has
    /// already picked the old one of an item that both changed.
    public func putBack(_ rows: [ChangeRow], usesOld: Bool = false, place: (Version) -> ItemPath) -> BackDraft {
        var steps: [Step] = []
        var warnings: [Warning] = []
        var byStep: [Int: ChangeRow] = [:]
        var left: [ChangeRow] = []
        var both: Set<Int> = []
        // The top folders first, for what was in them goes back into them. What the session made goes
        // last and from the inside out, for the items in it leave it first.
        func rank(_ row: ChangeRow) -> (Int, Int) { row.kind == .made ? (1, -row.path.parts.count) : (0, row.home.parts.count) }
        for row in rows.sorted(by: { rank($0) < rank($1) }) where !row.isBack {
            guard row.canGoBack, let new = try? backSteps(row, usesOld: usesOld, place: place), !new.isEmpty else {
                left.append(row)
                continue
            }
            for var step in new {
                step.n = steps.count + 1
                if step.clash != nil, step.choice == nil { both.insert(step.n) }
                if step.refused == .noTrash {
                    let warning = Warning(.noTrash, disk: (step.target ?? step.source).flatMap { try? fs.volume($0.parent).mount })
                    if !warnings.contains(warning) { warnings.append(warning) }
                }
                steps.append(step)
            }
            byStep[steps.count] = row
        }
        let plan = Plan(origin: .putBack, showGhosts: true, steps: steps, warnings: warnings)
        return BackDraft(plan: plan, rows: byStep, left: left, both: both)
    }

    private func backSteps(_ row: ChangeRow, usesOld: Bool, place: (Version) -> ItemPath) throws -> [Step] {
        let current = row.kind == .deleted || row.kind == .trashed ? nil : try existing(row.path)
        if row.kind == .made {
            guard let current else { return [] }
            return [try toTrash(current, isChanged: isChangedByUser(row), usesOld)]
        }
        guard let version = row.version else {
            // Without a version only an item that is still there can go back.
            let from = row.kind == .trashed ? row.trashed : row.path
            guard let from, let item = try existing(from), row.old != nil else { return [] }
            if let after = row.after, !row.isFolder, row.kind == .trashed, item.fingerprint != after { return [] }
            var step = Step(n: 0, kind: row.kind == .renamed ? .rename : .move, source: item.path, target: row.home)
            step.fingerprint = item.fingerprint
            try settle(&step, item, isPreset: false)
            return [step]
        }
        let kept = try fs.read(place(version))
        var step = Step(n: 0, kind: .copy, source: kept.path, target: row.home)
        step.fingerprint = kept.fingerprint
        // An old version that takes the place of the new one is what the user asked for, unless the
        // user changed that one since. Another item at the old place is a question.
        let isOwnPlace = current != nil && row.path == row.home || row.kind == .deleted && usesOld
        let isPreset = isOwnPlace && (usesOld || !isChangedByUser(row))
        try settle(&step, kept, isPreset: isPreset)
        var steps = [step]
        if row.path != row.home, let current { steps.append(try toTrash(current, isChanged: isChangedByUser(row), usesOld)) }
        return steps
    }

    private func toTrash(_ item: Item, isChanged: Bool, _ usesOld: Bool) throws -> Step {
        var step = Step(n: 0, kind: .trash, source: item.path)
        step.fingerprint = item.fingerprint
        if try fs.volume(item.path.parent).trash == nil { step.refused = .noTrash }
        // The user worked on it since, so it does not go without a yes.
        if isChanged, !usesOld { step.clash = Clash(with: item.kind, offers: [.replace, .skip]) }
        return step
    }

    private func settle(_ step: inout Step, _ source: Item, isPreset: Bool) throws {
        guard let target = step.target else { return }
        let folder = try targetFolder(target.parent)
        step.target = folder.path.appending(target.name)
        step.targetFolder = folder.fingerprint.mark
        guard let old = try existing(step.target!), old.path != source.path else { return }
        step.targetFingerprint = old.fingerprint
        guard try fs.volume(folder.path).trash != nil else { return step.refused = .noTrash }
        step.clash = Clash(
            with: old.kind, offers: [.replace, .skip], facts: ClashFacts(source: source, target: old))
        if isPreset { step.choice = .replace }
    }
}
