import Foundation

// The three views of a pane, and the groups of what is in a folder (US-29, US-30).

public enum PaneViewKind: String, CaseIterable, Codable, Sendable { case icons, list, columns }

public enum Grouping: Hashable, CaseIterable, Sendable {
    case none, kind, date, size, tag, source
    /// By the column of a plugin (US-49/AC8).
    case plugin(PluginPart)

    /// Those of Werf itself.
    public static let allCases: [Grouping] = [.none, .kind, .date, .size, .tag, .source]
    public var part: PluginPart? { if case .plugin(let part) = self { part } else { nil } }
}

extension Grouping: RawRepresentable, Codable {
    public init?(rawValue: String) {
        if let own = Self.allCases.first(where: { $0.rawValue == rawValue }) {
            self = own
        } else if let part = PluginPart(key: rawValue, .column) {
            self = .plugin(part)
        } else {
            return nil
        }
    }
    /// Spelled out, for the hash of a type with a raw value asks for this one.
    public var rawValue: String {
        switch self {
        case .none: "none"
        case .kind: "kind"
        case .date: "date"
        case .size: "size"
        case .tag: "tag"
        case .source: "source"
        case .plugin(let part): part.key
        }
    }
}

/// The rule of a folder with mostly pictures (WRF-R59): at least 5 files, and more than half of them
/// pictures. The filmstrip and the first view of a folder both follow it.
public enum PictureRule {
    public static let least = 5

    public static func holds(_ entries: [FolderEntry]) -> Bool {
        var files = 0
        var pictures = 0
        for entry in entries where !entry.standsAbove && !entry.isHidden {
            files += 1
            if entry.isPicture { pictures += 1 }
        }
        return files >= least && pictures * 2 > files
    }
}

/// Items under one title. Its rows stand together in the list.
public struct ItemGroup: Equatable, Sendable {
    public var title: String
    public var rows: Range<Int>

    public init(title: String, rows: Range<Int>) { (self.title, self.rows) = (title, rows) }
}

/// Puts the sorted items in groups, and keeps their order inside each group.
public enum Groups {
    public static let large: Int64 = 1_000_000_000
    public static let middle: Int64 = 1_000_000

    private enum Rank: Hashable, Comparable {
        case folders
        /// From new to old, and from large to small.
        case number(Int)
        case value(Double)
        case name(String)
        case last
    }

    /// `sizes` are the counted sizes of the folders, and `values` those of the column of a plugin. An item
    /// with two tags stands in two groups.
    public static func make(
        _ items: [FolderEntry], by grouping: Grouping, order: SortOrder, sizes: [String: Int64] = [:], values: [String: PluginValue] = [:], now: Date,
        _ texts: Texts
    ) -> (rows: [FolderEntry], groups: [ItemGroup]) {
        guard grouping != .none, !items.isEmpty else { return (items, []) }
        var found: [Rank: (title: String, items: [FolderEntry])] = [:]
        func put(_ item: FolderEntry, _ rank: Rank, _ title: @autoclosure () -> String) {
            if found[rank] == nil { found[rank] = (title(), []) }
            found[rank]!.items.append(item)
        }
        let dates = DateGroups(now: now, texts)
        for item in items {
            if item.standsAbove {
                put(item, .folders, texts["group.folders"])
                continue
            }
            switch grouping {
            case .none: break
            case .kind: put(item, .name(TextKey.plain(item.kindName)), item.kindName)
            case .date:
                let date = (order.column == .added ? item.added : item.changed) ?? item.created ?? .distantPast
                let number = dates.number(date)
                put(item, .number(number), dates.title(number))
            case .size:
                let size = item.size ?? sizes[item.id] ?? 0
                let number = size > large ? 0 : size >= middle ? 1 : 2
                put(item, .number(number), texts[["group.sizeLarge", "group.sizeMiddle", "group.sizeSmall"][number]])
            case .tag:
                if item.tags.isEmpty { put(item, .last, texts["group.noTag"]) }
                for tag in item.tags { put(item, .name(TextKey.plain(tag.name)), tag.name) }
            case .source:
                if let source = item.source {
                    put(item, .name(source), ItemName.visible(source))
                } else {
                    put(item, .last, texts["group.noSource"])
                }
            case .plugin:
                switch values[item.id] {
                case nil: put(item, .last, "…")
                case .bool(let isOn)?: put(item, .number(isOn ? 0 : 1), texts[isOn ? "plug.cell.yes" : "plug.cell.no"])
                case .date(let date)?:
                    let number = dates.number(date)
                    put(item, .number(number), dates.title(number))
                case .number(let number)?: put(item, .value(number), number.formatted(.number.locale(texts.locale)))
                case .text(let text)?: put(item, .name(TextKey.plain(text)), text)
                }
            }
        }
        var rows: [FolderEntry] = []
        var groups: [ItemGroup] = []
        for rank in found.keys.sorted() {
            let group = found[rank]!
            groups.append(ItemGroup(title: group.title, rows: rows.count..<(rows.count + group.items.count)))
            rows += group.items
        }
        return (rows, groups)
    }

    /// The groups by date have a number that goes up from new to old.
    private struct DateGroups {
        private let texts: Texts
        private let calendar: Calendar
        private let starts: [Date]
        private let startOfYear: Date
        private let year: Int
        private static let named = ["group.today", "group.yesterday", "group.week", "group.month"]

        init(now: Date, _ texts: Texts) {
            self.texts = texts
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = texts.timeZone
            self.calendar = calendar
            let today = calendar.startOfDay(for: now)
            starts = [0, 1, 7, 30].map { calendar.date(byAdding: .day, value: -$0, to: today) ?? today }
            year = calendar.component(.year, from: now)
            startOfYear = calendar.date(from: DateComponents(year: year)) ?? today
        }

        func number(_ date: Date) -> Int {
            if let index = starts.firstIndex(where: { date >= $0 }) { return index }
            // This year by month, 12 numbers from December down; before that by year.
            if date >= startOfYear { return 100 + 12 - calendar.component(.month, from: date) }
            return 200 + year - calendar.component(.year, from: date)
        }

        func title(_ number: Int) -> String {
            if number < Self.named.count { return texts[Self.named[number]] }
            if number >= 200 { return String(year - (number - 200)) }
            let month = calendar.date(from: DateComponents(year: year, month: 12 - (number - 100))) ?? startOfYear
            return month.formatted(Date.FormatStyle(locale: texts.locale, timeZone: texts.timeZone).month(.wide).year())
        }
    }
}

/// The columns of the third view: the folders from the first one to the one that holds the selection
/// (US-29). That last one is the folder of the pane.
public enum ColumnTrail {
    /// The columns from the left. A first folder that does not lie above the folder counts for nothing.
    public static func folders(from first: ItemPath?, to folder: ItemPath) -> [ItemPath] {
        guard let first, folder.isInside(first) else { return [folder] }
        var trail = [folder]
        while trail[0] != first { trail.insert(trail[0].parent, at: 0) }
        return trail
    }
}

/// How the items of the icons stand in rows, also with titles between them.
public struct GridLayout: Equatable, Sendable {
    public var across: Int
    /// The rows of every group, or one range with everything.
    public var groups: [Range<Int>]

    public init(across: Int, count: Int, groups: [Range<Int>] = []) {
        self.across = max(across, 1)
        self.groups = groups.isEmpty ? [0..<count] : groups
    }

    public enum Direction: Sendable { case left, right, up, down }

    /// Where an arrow key goes from an item. At an edge it stays where it is.
    public func next(_ index: Int, _ direction: Direction) -> Int {
        guard let last = groups.last?.upperBound, last > 0 else { return index }
        switch direction {
        case .left: return max(index - 1, 0)
        case .right: return min(index + 1, last - 1)
        case .up, .down: break
        }
        guard let at = groups.firstIndex(where: { $0.contains(index) }) else { return index }
        let group = groups[at]
        let place = (index - group.lowerBound) % across
        if direction == .down {
            if index + across < group.upperBound { return index + across }
            // The last row of a group can be shorter.
            let lastRow = (group.count - 1) / across
            if (index - group.lowerBound) / across < lastRow { return group.upperBound - 1 }
            guard at + 1 < groups.count else { return index }
            return min(groups[at + 1].lowerBound + place, groups[at + 1].upperBound - 1)
        }
        if index - across >= group.lowerBound { return index - across }
        guard at > 0 else { return index }
        let above = groups[at - 1]
        let lastRow = above.lowerBound + (above.count - 1) / across * across
        return min(lastRow + place, above.upperBound - 1)
    }
}
