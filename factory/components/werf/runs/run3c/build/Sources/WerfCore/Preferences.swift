import Foundation

// The typed view on the entries of the data files: settings, places, favorites, folders, window.

/// All settings of the app with their defaults (SC9). The names are those in `settings.json`.
public struct Preferences: Equatable, Sendable {
    public var ghostItems = Settings().ghostItems
    public var movesDays = Settings().movesDays
    public var recentCount = 10
    public var notify = true
    public var folderSizes = true
    public var columns = Column.atStart
    /// Only the keys that the user changed; an empty text means no key.
    public var keys: [String: String] = [:]

    // Terminal and Claude
    public var terminalApp = "Terminal"
    public var terminalLines = 10_000
    public var keepCopy = true
    public var changeDays = 7
    public var changeSpaceGB = 1
    public var changeSizeMB = 100
    /// What the file says; `AccessMemory` decides whether it counts.
    public var claudeOn = GuardedSetting.claudeOn.atStart
    public var terminalAccess = GuardedSetting.terminalAccess.atStart
    public var remoteInput = GuardedSetting.remoteInput.atStart

    public static let recentRange = 0...50
    public static let linesRange = 1000...100_000
    public static let changeDaysRange = 1...30
    public static let changeSpaceRange = 1...20
    public static let changeSizeRange = 1...1000

    public init() {}

    public init(_ document: DataDocument) {
        func number(_ id: String, _ range: ClosedRange<Int>, _ start: Int) -> Int {
            document[id]?["value"]?.int.flatMap { range.contains($0) ? $0 : nil } ?? start
        }
        ghostItems = number("ghostItems", Settings.ghostItemsRange, ghostItems)
        movesDays = number("movesDays", Settings.movesDaysRange, movesDays)
        recentCount = number("recentCount", Self.recentRange, recentCount)
        notify = document["notify"]?["value"]?.bool ?? notify
        folderSizes = document["folderSizes"]?["value"]?.bool ?? folderSizes
        terminalApp = document["terminalApp"]?["value"]?.text ?? terminalApp
        terminalLines = number("terminalLines", Self.linesRange, terminalLines)
        keepCopy = document["keepCopy"]?["value"]?.bool ?? keepCopy
        changeDays = number("changeDays", Self.changeDaysRange, changeDays)
        changeSpaceGB = number("changeSpaceGB", Self.changeSpaceRange, changeSpaceGB)
        changeSizeMB = number("changeSizeMB", Self.changeSizeRange, changeSizeMB)
        claudeOn = document["claudeOn"]?["value"]?.bool ?? claudeOn
        terminalAccess = document["terminalAccess"]?["value"]?.bool ?? terminalAccess
        remoteInput = document["remoteInput"]?["value"]?.bool ?? remoteInput
        let chosen = document["columns"]?["value"]?.list?.compactMap { $0.text.flatMap(Column.init) }
        columns = chosen ?? columns
        for entry in document.entries where entry.id.hasPrefix("key:") {
            keys[String(entry.id.dropFirst(4))] = entry["value"]?.text
        }
    }

    public var changeLimits: ChangeBook.Limits {
        var limits = ChangeBook.Limits()
        limits.days = changeDays
        limits.space = Int64(changeSpaceGB) * 1_000_000_000
        limits.size = Int64(changeSizeMB) * 1_000_000
        return limits
    }

    /// The part that the core uses.
    public func settings(ownFolders: [ItemPath]) -> Settings {
        var settings = Settings()
        settings.ghostItems = ghostItems
        settings.movesDays = movesDays
        settings.ownFolders = ownFolders
        return settings
    }
}

/// A folder that the user keeps in the places row or the favorites.
public struct SavedFolder: Equatable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var folder: ItemPath

    public init(id: String = UUID().uuidString.lowercased(), name: String, folder: ItemPath) {
        self.id = id
        self.name = name
        self.folder = folder
    }

    init?(_ entry: DataEntry) {
        guard let text = (entry["folder"] ?? entry["path"])?.text, let folder = ItemPath(absolute: text) else { return nil }
        self.init(id: entry.id, name: entry["name"]?.text ?? folder.name, folder: folder)
    }

    var entry: DataEntry {
        DataEntry(id: id, ["name": .string(name), "folder": .string(folder.absolute)])
    }
}

extension ItemPath {
    /// A place on the whole Mac; nothing for a text that is not a full path.
    public init?(absolute text: String) {
        guard text.utf8.first == UInt8(ascii: "/") else { return nil }
        let rest = String(decoding: text.utf8.drop { $0 == UInt8(ascii: "/") }, as: UTF8.self)
        guard let path = try? ItemPath(rest) else { return nil }
        self = path
    }

    public var absolute: String { isRoot ? "/" : "/" + text }
}

/// The places row: the order of the entries is the order of the buttons (WRF-R08).
extension DataDocument {
    public var savedFolders: [SavedFolder] { entries.compactMap(SavedFolder.init) }

    /// Adds a folder before the button at `index`; answers whether it was not there yet.
    public mutating func add(_ folder: SavedFolder, at index: Int?, now: Date) -> Bool {
        if savedFolders.contains(where: { $0.folder == folder.folder }) { return false }
        set(folder.entry, now: now)
        if let index {
            // Entries that this version cannot read keep their place.
            let shown = savedFolders.dropLast()
            let next = index < shown.count ? entries.firstIndex { $0.id == shown[index].id } : nil
            if let next { move(folder.id, to: next) }
        }
        return true
    }

    /// Moves a button so that it stands before the one that is at `index` now.
    public mutating func moveFolder(_ id: String, before index: Int) {
        let shown = savedFolders
        let next = index < shown.count ? entries.firstIndex { $0.id == shown[index].id } : nil
        move(id, to: next ?? entries.count)
    }
}

/// One line of the section with favorites: from Finder, or the user's own.
public struct Favorite: Equatable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var folder: ItemPath
    public var isOwn: Bool

    public init(id: String, name: String, folder: ItemPath, isOwn: Bool) {
        self.id = id
        self.name = name
        self.folder = folder
        self.isOwn = isOwn
    }
}

/// Finder's favorites with the user's own between them. An own favorite remembers after which
/// line it stands, so it keeps its place when Finder's list changes.
public enum Favorites {
    static let top = "top"

    public static func merged(finder: [ItemPath], _ document: DataDocument) -> [Favorite] {
        var lines = finder.map { Favorite(id: "finder:\($0.text)", name: $0.isRoot ? "/" : $0.name, folder: $0, isOwn: false) }
        for entry in document.entries {
            guard let own = SavedFolder(entry), !lines.contains(where: { $0.folder == own.folder }) else { continue }
            let line = Favorite(id: own.id, name: own.name, folder: own.folder, isOwn: true)
            switch entry["after"]?.text {
            case Self.top: lines.insert(line, at: 0)
            case let after?:
                let anchor = lines.firstIndex { $0.folder.absolute == after }
                lines.insert(line, at: anchor.map { $0 + 1 } ?? lines.count)
            case nil: lines.append(line)
            }
        }
        return lines
    }

    /// Writes the own favorites in the order of `lines`, each with the line before it.
    static func write(_ lines: [Favorite], to document: inout DataDocument, now: Date) {
        for (index, line) in lines.enumerated() where line.isOwn {
            var entry = document[line.id] ?? SavedFolder(id: line.id, name: line.name, folder: line.folder).entry
            entry["after"] = .string(index == 0 ? top : lines[index - 1].folder.absolute)
            document.set(entry, now: now)
            document.move(line.id, to: document.entries.count)
        }
    }

    /// Answers whether the folder was not a favorite yet.
    public static func add(
        _ folder: ItemPath, at index: Int?, finder: [ItemPath], to document: inout DataDocument, now: Date
    ) -> Bool {
        var lines = merged(finder: finder, document)
        if lines.contains(where: { $0.folder == folder }) { return false }
        let new = Favorite(id: UUID().uuidString.lowercased(), name: folder.name, folder: folder, isOwn: true)
        lines.insert(new, at: min(index ?? lines.count, lines.count))
        write(lines, to: &document, now: now)
        return true
    }

    /// Puts an own favorite before the line that is at `index` now.
    public static func move(
        _ id: String, before index: Int, finder: [ItemPath], in document: inout DataDocument, now: Date
    ) {
        var lines = merged(finder: finder, document)
        guard let from = lines.firstIndex(where: { $0.id == id && $0.isOwn }) else { return }
        let line = lines.remove(at: from)
        lines.insert(line, at: min(max(index > from ? index - 1 : index, 0), lines.count))
        write(lines, to: &document, now: now)
    }

    /// The favorites that stood behind the one that goes keep their place.
    public static func remove(_ id: String, finder: [ItemPath], from document: inout DataDocument, now: Date) {
        let lines = merged(finder: finder, document).filter { $0.id != id }
        document.remove(id)
        write(lines, to: &document, now: now)
    }
}

/// What Werf remembers of a folder (WRF-R60, WRF-R81). The last visited one is the last entry.
public struct FolderMemory: Equatable, Sendable {
    public var columns: [Column]?
    public var order: SortOrder?

    static let most = 5000

    public init() {}

    public init(_ document: DataDocument, _ folder: ItemPath) {
        guard let entry = document[folder.absolute] else { return }
        columns = entry["columns"]?.list?.compactMap { $0.text.flatMap(Column.init) }
        if let column = entry["sort"]?.text.flatMap(Column.init) {
            order = SortOrder(column, ascending: entry["ascending"]?.bool ?? true)
        }
    }

    public func write(to document: inout DataDocument, _ folder: ItemPath, now: Date) {
        var entry = document[folder.absolute] ?? DataEntry(id: folder.absolute)
        if let columns { entry["columns"] = .array(columns.map { .string($0.rawValue) }) }
        if let order {
            entry["sort"] = .string(order.column.rawValue)
            entry["ascending"] = .bool(order.ascending)
        }
        document.set(entry, now: now)
    }

    public static func visit(_ folder: ItemPath, in document: inout DataDocument, now: Date) {
        var entry = document[folder.absolute] ?? DataEntry(id: folder.absolute)
        entry["visited"] = .string(now.formatted(.iso8601))
        document.set(entry, now: now)
        document.move(folder.absolute, to: document.entries.count)
        while document.entries.count > most { document.remove(document.entries[0].id) }
    }

    /// The folders that were opened last, the newest first.
    public static func recent(_ document: DataDocument, count: Int) -> [ItemPath] {
        document.entries.reversed().lazy.filter { $0["visited"] != nil }.compactMap { ItemPath(absolute: $0.id) }
            .prefix(count).map(\.self)
    }
}

/// The window as it comes back after a restart (WRF-R37, WRF-R61, WRF-R92).
public struct WindowState: Equatable, Sendable {
    public struct Tab: Equatable, Sendable {
        public var id: String
        public var folder: ItemPath

        public init(id: String = UUID().uuidString.lowercased(), folder: ItemPath) {
            self.id = id
            self.folder = folder
        }
    }

    public struct Pane: Equatable, Sendable {
        public var tabs: [Tab]
        public var front: Int

        public init(tabs: [Tab], front: Int = 0) {
            self.tabs = tabs
            self.front = tabs.indices.contains(front) ? front : 0
        }
    }

    public var left: Pane
    public var right: Pane
    public var layout = WindowLayout()
    public var showsSidebar = true
    public var showsPlaces = true
    public var showsSecondPane = true
    public var showsHidden = false
    public var isRightActive = false
    public var hiddenSections: Set<String> = []
    public var size: (width: Double, height: Double) = (1280, 800)

    public init(left: ItemPath, right: ItemPath) {
        self.left = Pane(tabs: [Tab(folder: left)])
        self.right = Pane(tabs: [Tab(folder: right)])
    }

    public static func == (one: WindowState, other: WindowState) -> Bool {
        one.left == other.left && one.right == other.right && one.layout == other.layout
            && one.showsSidebar == other.showsSidebar && one.showsPlaces == other.showsPlaces
            && one.showsSecondPane == other.showsSecondPane && one.showsHidden == other.showsHidden
            && one.isRightActive == other.isRightActive && one.hiddenSections == other.hiddenSections
            && one.size == other.size
    }

    static let window = "window"

    /// Takes what the file knows; the rest stays as it is.
    public mutating func read(_ document: DataDocument) {
        for (name, pane) in [("left", \WindowState.left), ("right", \WindowState.right)] {
            let entries = document.entries.filter { $0["pane"]?.text == name }
                .sorted { ($0["order"]?.int ?? 0) < ($1["order"]?.int ?? 0) }
            let tabs = entries.compactMap { entry in
                entry["folder"]?.text.flatMap(ItemPath.init(absolute:)).map { Tab(id: entry.id, folder: $0) }
            }
            if tabs.isEmpty { continue }
            let front = entries.firstIndex { $0["front"]?.bool == true } ?? 0
            self[keyPath: pane] = Pane(tabs: tabs, front: front)
        }
        guard let entry = document[Self.window] else { return }
        layout = WindowLayout(
            leftShare: entry["leftShare"]?.double ?? layout.leftShare, sidebar: entry["sidebarWidth"]?.double ?? layout.sidebar)
        showsSidebar = entry["sidebar"]?.bool ?? showsSidebar
        showsPlaces = entry["places"]?.bool ?? showsPlaces
        showsSecondPane = entry["secondPane"]?.bool ?? showsSecondPane
        showsHidden = entry["hiddenFiles"]?.bool ?? showsHidden
        isRightActive = entry["active"]?.text == "right"
        hiddenSections = Set(entry["hiddenSections"]?.list?.compactMap(\.text) ?? [])
        if let width = entry["width"]?.double, let height = entry["height"]?.double, width >= 100, height >= 100 {
            size = (width, height)
        }
    }

    public func write(to document: inout DataDocument, now: Date) {
        var tabs = Set<String>()
        for (name, pane) in [("left", left), ("right", right)] {
            for (index, tab) in pane.tabs.enumerated() {
                var entry = document[tab.id] ?? DataEntry(id: tab.id)
                entry["pane"] = .string(name)
                entry["order"] = .int(Int64(index))
                entry["folder"] = .string(tab.folder.absolute)
                entry["front"] = .bool(index == pane.front)
                document.set(entry, now: now)
                tabs.insert(tab.id)
            }
        }
        for entry in document.entries where entry["pane"] != nil && !tabs.contains(entry.id) { document.remove(entry.id) }
        var entry = document[Self.window] ?? DataEntry(id: Self.window)
        entry["leftShare"] = .number(layout.leftShare)
        entry["sidebarWidth"] = .number(layout.sidebar)
        entry["sidebar"] = .bool(showsSidebar)
        entry["places"] = .bool(showsPlaces)
        entry["secondPane"] = .bool(showsSecondPane)
        entry["hiddenFiles"] = .bool(showsHidden)
        entry["active"] = .string(isRightActive ? "right" : "left")
        entry["hiddenSections"] = .array(hiddenSections.sorted().map { .string($0) })
        entry["width"] = .number(size.width)
        entry["height"] = .number(size.height)
        document.set(entry, now: now)
    }
}
