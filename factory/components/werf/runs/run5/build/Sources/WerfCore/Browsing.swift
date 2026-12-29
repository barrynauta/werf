import Foundation

// What a pane shows of a folder, and how it goes through folders (WRF-R09, WRF-R60, WRF-R70, WRF-R81).

/// One item of a folder as a list shows it. It is read in one go with the folder and never with
/// the contents of a file, so showing it downloads nothing.
public struct FolderEntry: Equatable, Sendable, Identifiable {
    public var name: String
    public var kind: ItemKind
    /// Of a folder this stays empty until it is counted.
    public var size: Int64?
    public var changed: Date?
    public var created: Date?
    public var added: Date?
    public var isHidden = false
    public var isOnlineOnly = false
    public var isLocked = false
    /// A folder that macOS shows as one file, such as an app.
    public var isPackage = false
    /// The kind in words, such as "PDF document".
    public var kindName = ""
    /// A photo or another picture, by its name.
    public var isPicture = false
    public var tags: [FileTag] = []
    /// Where the item is, when the list is not one folder: the Trash of all disks.
    public var place: ItemPath?

    public var id: String { place?.text ?? name }
    /// Folders stand above the files, but an app is a file to the user.
    public var standsAbove: Bool { kind == .folder && !isPackage }

    public init(name: String, kind: ItemKind, size: Int64? = nil, changed: Date? = nil, created: Date? = nil, added: Date? = nil) {
        self.name = name
        self.kind = kind
        self.size = size
        self.changed = changed
        self.created = created
        self.added = added
        isHidden = name.hasPrefix(".")
    }
}

/// The columns, with the names of the `col.*` texts.
public enum Column: String, CaseIterable, Codable, Sendable {
    case name, size, changed, kind, added, created, tags, git

    /// The columns give way in this order, the first one first. The name always stays.
    static let givesWay: [Column] = [.created, .added, .kind, .tags, .git, .changed, .size]
    public static let atStart: [Column] = [.name, .size, .changed, .kind]

    /// The columns that fit in a width, in the order of the list.
    public static func fitting(_ chosen: [Column], in width: Double, needs: (Column) -> Double) -> [Column] {
        var shown = allCases.filter { chosen.contains($0) || $0 == .name }
        for column in givesWay {
            if shown.reduce(0, { $0 + needs($1) }) <= width { break }
            shown.removeAll { $0 == column }
        }
        return shown
    }
}

public struct SortOrder: Equatable, Codable, Sendable {
    public var column: Column
    public var ascending: Bool

    public init(_ column: Column = .name, ascending: Bool = true) {
        self.column = column
        self.ascending = ascending
    }

    public static let newestFirst = SortOrder(.added, ascending: false)

    /// A click on a header sorts by it; a second click reverses the order.
    public func clicked(_ column: Column) -> SortOrder {
        column == self.column ? SortOrder(column, ascending: !ascending) : SortOrder(column)
    }
}

/// Text as it is compared: without capitals, accents and the two ways to store an accent.
public enum TextKey {
    public static func plain(_ text: String) -> String {
        if text.utf8.allSatisfy({ $0 < 0x80 }) { return text.lowercased() }
        return text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    /// Bytes that sort names as Finder does: "file 2" before "file 10".
    static func sorting(_ name: String) -> [UInt8] {
        var key: [UInt8] = []
        let text = Array(plain(name).utf8)
        key.reserveCapacity(text.count + 4)
        var index = 0
        while index < text.count {
            guard (48...57).contains(text[index]) else {
                key.append(text[index])
                index += 1
                continue
            }
            var end = index
            while end < text.count, (48...57).contains(text[end]) { end += 1 }
            let digits = text[index..<end].drop { $0 == 48 }
            // A number stands where digits stand; a longer number is a larger one.
            key += [48, UInt8(clamping: digits.count)] + digits
            index = end
        }
        return key
    }
}

public enum Listing {
    /// The items in order, the folders first in every order, also a reversed one (D18).
    public static func sorted(_ items: [FolderEntry], by order: SortOrder) -> [FolderEntry] {
        struct Key {
            var index: Int
            var isAbove: Bool
            var value: Double
            var kind: String
            var name: [UInt8]
        }
        let keys = items.indices.map { index in
            let item = items[index]
            let value: Double =
                switch order.column {
                case .size: Double(item.size ?? -1)
                case .changed: item.changed?.timeIntervalSinceReferenceDate ?? -.infinity
                case .created: item.created?.timeIntervalSinceReferenceDate ?? -.infinity
                case .added: item.added?.timeIntervalSinceReferenceDate ?? -.infinity
                case .name, .kind, .tags, .git: 0
                }
            let words = order.column == .kind ? item.kindName : order.column == .tags ? item.tags.map(\.name).joined(separator: ", ") : ""
            return Key(
                index: index, isAbove: item.standsAbove, value: value,
                kind: words.isEmpty ? "" : TextKey.plain(words), name: TextKey.sorting(item.name))
        }
        return keys.sorted { one, other in
            if one.isAbove != other.isAbove { return one.isAbove }
            if one.value != other.value { return (one.value < other.value) == order.ascending }
            if one.kind != other.kind { return (one.kind < other.kind) == order.ascending }
            // Equal sizes and dates stand by name, always from a to z.
            let isUp = order.column == .name ? order.ascending : true
            if one.name != other.name { return one.name.lexicographicallyPrecedes(other.name) == isUp }
            return (items[one.index].name < items[other.index].name) == isUp
        }.map { items[$0.index] }
    }

    public static func filtered(_ items: [FolderEntry], text: String, showsHidden: Bool) -> [FolderEntry] {
        let wanted = TextKey.plain(text)
        return items.filter { item in
            (showsHidden || !item.isHidden) && (wanted.isEmpty || TextKey.plain(item.name).contains(wanted))
        }
    }
}

/// The folders that one tab went through (WRF-R70).
public struct FolderHistory: Equatable, Sendable {
    public private(set) var back: [ItemPath] = []
    public private(set) var forward: [ItemPath] = []
    public private(set) var folder: ItemPath
    static let longest = 200

    public init(_ folder: ItemPath) { self.folder = folder }

    public mutating func open(_ next: ItemPath) {
        guard next != folder else { return }
        back.append(folder)
        if back.count > Self.longest { back.removeFirst() }
        forward = []
        folder = next
    }

    /// One step in the history. The folder that is really shown may be a nearer one that exists.
    public mutating func goBack() -> ItemPath? {
        guard let last = back.popLast() else { return nil }
        forward.append(folder)
        folder = last
        return last
    }

    public mutating func goForward() -> ItemPath? {
        guard let last = forward.popLast() else { return nil }
        back.append(folder)
        folder = last
        return last
    }

    /// The folder is gone, and a nearer one takes its place without a step.
    public mutating func replace(_ folder: ItemPath) { self.folder = folder }
}

public enum Folders {
    /// The nearest folder above a place that exists, else the home folder (4.10, `gone`).
    public static func nearest(to path: ItemPath, home: ItemPath, exists: (ItemPath) -> Bool) -> ItemPath {
        var place = path
        while !place.isRoot {
            if exists(place) { return place }
            place = place.parent
        }
        return home
    }

    /// The folders of a path from the top of its disk (WRF-R62).
    public static func parts(of folder: ItemPath, mount: ItemPath) -> [ItemPath] {
        let isBelow = folder.isSameOrInside(mount)
        var parts: [ItemPath] = []
        var place = folder
        while !place.isRoot, !(isBelow && place == mount) {
            parts.append(place)
            place = place.parent
        }
        return [isBelow ? mount : .root] + parts.reversed()
    }
}

/// The widths of the areas (WRF-R92).
public struct WindowLayout: Equatable, Sendable {
    public static let paneMinimum = 280.0
    public static let sidebarRange = 160.0...360.0
    public static let sidebarAtStart = 212.0

    public static let previewMinimum = 220.0
    public static let previewAtStart = 320.0

    /// The part of both panes that the left one has.
    public var leftShare = 0.5
    public var sidebar = sidebarAtStart
    /// The width that the user gave the preview area.
    public var preview = previewAtStart

    public init(leftShare: Double = 0.5, sidebar: Double = sidebarAtStart, preview: Double = previewAtStart) {
        self.leftShare = min(max(leftShare, 0.05), 0.95)
        self.sidebar = min(max(sidebar, Self.sidebarRange.lowerBound), Self.sidebarRange.upperBound)
        self.preview = max(preview, Self.previewMinimum)
    }

    /// The width that the panes and a sidebar need at least.
    private static func needed(divider: Double, showsSidebar: Bool, showsBoth: Bool) -> Double {
        (showsBoth ? 2 * paneMinimum + divider : paneMinimum) + (showsSidebar ? sidebarRange.lowerBound : 0)
    }

    /// The width of the preview area in a window; nothing when the panes would get too narrow (8.2).
    public func previewWidth(total: Double, divider: Double, showsSidebar: Bool, showsBoth: Bool) -> Double? {
        let room = total - Self.needed(divider: divider, showsSidebar: showsSidebar, showsBoth: showsBoth)
        guard room >= Self.previewMinimum else { return nil }
        return max(min(preview, room, (total / 2).rounded(.down)), Self.previewMinimum)
    }

    public mutating func dragPreview(to width: Double, total: Double, divider: Double, showsSidebar: Bool, showsBoth: Bool) {
        let room = total - Self.needed(divider: divider, showsSidebar: showsSidebar, showsBoth: showsBoth)
        preview = max(min(width, room, (total / 2).rounded(.down)), Self.previewMinimum)
    }

    /// The sidebar gives way first, then the panes, each down to its smallest width.
    public func widths(
        total: Double, divider: Double, showsSidebar: Bool, showsBoth: Bool
    ) -> (sidebar: Double, left: Double, right: Double) {
        let needed = showsBoth ? 2 * Self.paneMinimum + divider : Self.paneMinimum
        let side = showsSidebar ? max(Self.sidebarRange.lowerBound, min(sidebar, total - needed)) : 0
        let rest = total - side
        guard showsBoth else { return (side, rest, rest) }
        let both = rest - divider
        let left = min(max((both * leftShare).rounded(), Self.paneMinimum), max(both - Self.paneMinimum, Self.paneMinimum))
        return (side, left, both - left)
    }

    /// The share after a drag of the divider to a width of the left pane.
    public mutating func dragDivider(toLeftWidth width: Double, both: Double) {
        guard both > 2 * Self.paneMinimum else { return }
        leftShare = min(max(width, Self.paneMinimum), both - Self.paneMinimum) / both
    }

    public mutating func dragSidebar(to width: Double, total: Double, divider: Double, showsBoth: Bool) {
        let needed = showsBoth ? 2 * Self.paneMinimum + divider : Self.paneMinimum
        let most = max(Self.sidebarRange.lowerBound, min(Self.sidebarRange.upperBound, total - needed))
        sidebar = min(max(width, Self.sidebarRange.lowerBound), most)
    }
}
