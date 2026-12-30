import Foundation

// The boat: items from several folders, to do one thing with all of them (US-15, SC10).

/// A pointer to an item on the boat. The item itself stays in its folder.
public struct BoatItem: Equatable, Sendable, Identifiable {
    public var path: ItemPath
    public var isByClaude: Bool

    public init(path: ItemPath, isByClaude: Bool = false) {
        self.path = path
        self.isByClaude = isByClaude
    }

    public var id: ItemPath { path }

    fileprivate init?(_ entry: DataEntry) {
        guard let path = (entry["path"]?.text ?? entry.id).nonEmpty.flatMap(ItemPath.init(absolute:)), !path.isRoot else { return nil }
        self.init(path: path, isByClaude: entry["addedBy"]?.text == "claude")
    }
}

extension String {
    fileprivate var nonEmpty: String? { isEmpty ? nil : self }
}

extension DataDocument {
    public var boat: [BoatItem] {
        var seen: Set<ItemPath> = []
        return entries.compactMap(BoatItem.init).filter { seen.insert($0.path).inserted }
    }

    /// Puts items on the boat, each one once. Answers which ones are new. What the user puts there
    /// is the user's own, also when a session had put it there first.
    @discardableResult
    public mutating func load(_ paths: [ItemPath], byClaude: Bool, now: Date) -> [ItemPath] {
        let there = Dictionary(boat.map { ($0.path, $0.isByClaude) }) { first, _ in first }
        var new: [ItemPath] = []
        for path in paths where !path.isRoot && !new.contains(path) {
            let old = there[path]
            if old == nil { new.append(path) }
            guard old == nil || old == true && !byClaude else { continue }
            var entry = self[path.absolute] ?? DataEntry(id: path.absolute)
            entry["path"] = .string(path.absolute)
            entry["addedBy"] = .string(byClaude ? "claude" : "user")
            set(entry, now: now)
        }
        return new
    }

    public mutating func unload(_ paths: some Sequence<ItemPath>) {
        let gone = Set(paths)
        for entry in entries where BoatItem(entry).map({ gone.contains($0.path) }) == true { remove(entry.id) }
    }
}

/// How deep the boat lies: one of six pictures, by the total size (SCREENS 7.2).
public enum BoatDepth: Int, CaseIterable, Sendable {
    case empty, upTo10MB, upTo100MB, upTo1GB, upTo10GB, more

    public init(count: Int, bytes: Int64) {
        self =
            switch bytes {
            case _ where count == 0: .empty
            case ...10_000_000: .upTo10MB
            case ...100_000_000: .upTo100MB
            case ...1_000_000_000: .upTo1GB
            case ...10_000_000_000: .upTo10GB
            default: .more
            }
    }

    public var picture: String {
        switch self {
        case .empty: "boat-empty"
        case .upTo10MB: "boat-10mb"
        case .upTo100MB: "boat-100mb"
        case .upTo1GB: "boat-1gb"
        case .upTo10GB: "boat-10gb"
        case .more: "boat-more"
        }
    }

    /// The boat holds this many items from sessions at most (5.4).
    public static let mostFromSessions = 200
}
