import Foundation

/// How two folders differ, by name, size and date only (US-35). It gets two lists that are read
/// already, so it never opens or downloads a file.
public struct Comparison: Equatable, Sendable {
    public enum What: String, Codable, Sendable { case onlyLeft, onlyRight, differs, unread }
    public enum Newer: String, Codable, Sendable { case left, right, same }

    public struct Mark: Equatable, Sendable, Identifiable {
        public var what: What
        /// The item in the lists; one of them is nothing when the item is only on the other side.
        public var left: FolderEntry?
        public var right: FolderEntry?
        /// Only of `differs`.
        public var newer: Newer?
        public var name: String { (left ?? right)?.name ?? "" }
        public var id: String { "\(left == nil ? "right" : "left"):\(name)" }
    }

    /// By name. An item that could not be compared has `unread`, and is no mark on the divider.
    public private(set) var marks: [Mark] = []
    /// How many hidden items were left out.
    public private(set) var hidden = 0
    /// Two folders with one name can still differ inside (AC13).
    public private(set) var hasSameFolders = false

    public func count(_ what: What) -> Int { marks.count { $0.what == what } }
    public var onlyHere: Int { count(.onlyLeft) + count(.onlyRight) }
    public var differing: Int { count(.differs) }
    public var isSame: Bool { onlyHere == 0 && differing == 0 }

    /// Two names are one name when the disk that would receive the copy says so. Either side can be
    /// that one, so one disk that does not tell capitals apart is enough. Swift compares accents in
    /// one form by itself.
    static func key(_ name: String, tellsCapitals: Bool) -> String { tellsCapitals ? name : name.lowercased() }

    public init(_ left: [FolderEntry], _ right: [FolderEntry], tellsCapitals: Bool, showsHidden: Bool) {
        let shownLeft = showsHidden ? left : left.filter { !$0.isHidden }
        let shownRight = showsHidden ? right : right.filter { !$0.isHidden }
        hidden = left.count - shownLeft.count + right.count - shownRight.count
        var others: [String: FolderEntry] = [:]
        var doubles: [FolderEntry] = []
        for entry in shownRight {
            let key = Self.key(entry.name, tellsCapitals: tellsCapitals)
            if others[key] == nil { others[key] = entry } else { doubles.append(entry) }
        }
        for entry in shownLeft {
            guard let other = others.removeValue(forKey: Self.key(entry.name, tellsCapitals: tellsCapitals)) else {
                marks.append(Mark(what: entry.isUnread ? .unread : .onlyLeft, left: entry))
                continue
            }
            if entry.kind == .folder, other.kind == .folder {
                hasSameFolders = true
            } else if entry.isUnread || other.isUnread {
                marks.append(Mark(what: .unread, left: entry, right: other))
            } else {
                let newer = Self.newer(entry.changed, other.changed)
                if entry.kind != other.kind || entry.size != other.size || newer != .same {
                    marks.append(Mark(what: .differs, left: entry, right: other, newer: newer))
                }
            }
        }
        for entry in others.values + doubles { marks.append(Mark(what: entry.isUnread ? .unread : .onlyRight, right: entry)) }
        marks = marks.map { ($0, TextKey.sorting($0.name)) }.sorted {
            $0.1 == $1.1 ? $0.0.name < $1.0.name : $0.1.lexicographicallyPrecedes($1.1)
        }.map(\.0)
    }

    /// Exactly 2 seconds apart is the same, for some disks keep no finer time (V5).
    static func newer(_ left: Date?, _ right: Date?) -> Newer {
        guard let left, let right else { return .same }
        let apart = left.timeIntervalSince(right)
        // A date is a number with a fraction; half a millisecond takes away its rounding.
        return abs(apart) <= 2.0005 ? .same : apart > 0 ? .left : .right
    }

    /// Whether two folders look alike: at least 3 names are in both, and at least half of those of
    /// the smaller one (WRF-R74).
    public static func looksAlike(_ left: [FolderEntry], _ right: [FolderEntry], tellsCapitals: Bool, showsHidden: Bool) -> Bool {
        sameNames(left, right, tellsCapitals: tellsCapitals, showsHidden: showsHidden) != nil
    }

    /// How many names are the same in two folders that look alike, else nothing.
    public static func sameNames(_ left: [FolderEntry], _ right: [FolderEntry], tellsCapitals: Bool, showsHidden: Bool) -> Int? {
        func names(_ entries: [FolderEntry]) -> Set<String> {
            Set(entries.lazy.filter { showsHidden || !$0.isHidden }.map { key($0.name, tellsCapitals: tellsCapitals) })
        }
        let (one, other) = (names(left), names(right))
        let same = one.intersection(other).count
        return same >= 3 && same * 2 >= min(one.count, other.count) ? same : nil
    }
}

extension FolderEntry {
    /// The size or the date of a file could not be read.
    public var isUnread: Bool { kind != .folder && (size == nil || changed == nil) }

    init(_ item: Item) {
        self.init(
            name: item.path.name, kind: item.kind, size: item.kind == .folder ? nil : item.size, changed: item.fingerprint.modifiedDate,
            created: item.created)
    }
}

extension Planner {
    /// Compares two folders on the disk, for the test program (5.8).
    public func compare(_ left: ItemPath, _ right: ItemPath, showsHidden: Bool = false) throws -> Comparison {
        let (left, right) = (try fs.resolve(left), try fs.resolve(right))
        for path in [left, right] where try fs.read(path).kind != .folder { throw WerfError(.gone, path: path) }
        if left == right { throw WerfError(.refusedSource, path: left, detail: .alreadyThere) }
        func entries(_ folder: ItemPath) throws -> [FolderEntry] {
            let survey = try fs.survey(folder)
            return survey.items.map { FolderEntry($0) } + survey.unread.map { FolderEntry(name: $0, kind: .file) }
        }
        let tellsCapitals = try fs.volume(left).isCaseSensitive && fs.volume(right).isCaseSensitive
        return Comparison(try entries(left), try entries(right), tellsCapitals: tellsCapitals, showsHidden: showsHidden)
    }
}
