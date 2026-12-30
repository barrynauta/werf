import Foundation

// The lower area with its parts and their tabs, as it comes back after a restart (US-16, SC11).

public struct LowerTab: Equatable, Sendable, Identifiable {
    public enum Kind: String, Sendable {
        case terminal, claude, preview, info
        /// Whether a program runs in it.
        public var hasProgram: Bool { self == .terminal || self == .claude }
    }
    public var id: String
    public var kind: Kind
    public var folder: ItemPath
    /// The user pinned it to its folder.
    public var stays: Bool
    /// The latest conversation of a Claude tab, for "Continue".
    public var conversation: String?
    /// The user's own name for it (US-54).
    public var name: String?
    /// What Claude Code called the session the last time that it ran here.
    public var sessionName: String?
    /// Claude ended in it before Werf did, so it does not go on by itself at the next start (US-57).
    public var hasEnded: Bool

    public init(
        id: String = UUID().uuidString.lowercased(), kind: Kind, folder: ItemPath = .root, stays: Bool = false, conversation: String? = nil,
        name: String? = nil, sessionName: String? = nil, hasEnded: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.folder = folder
        self.stays = stays
        self.conversation = conversation
        self.name = name
        self.sessionName = sessionName
        self.hasEnded = hasEnded
    }

    /// A typed name as it is kept: one line, without spaces around it. Nothing gives the tab its automatic name back.
    public static func cleaned(_ typed: String) -> String? {
        let line = typed.components(separatedBy: .controlCharacters.union(.newlines)).joined(separator: " ")
        let name = String(line.trimmingCharacters(in: .whitespaces).prefix(80)).trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? nil : ItemName.visible(name)
    }
}

public struct LowerArea: Equatable, Sendable {
    public struct Half: Equatable, Sendable {
        public var tabs: [LowerTab]
        public var front: Int
        public init(tabs: [LowerTab] = [], front: Int = 0) {
            self.tabs = tabs
            self.front = tabs.indices.contains(front) ? front : 0
        }
    }

    public static let leastHeight = 120.0
    public static let leastWidth = 240.0
    public static let leastPanes = 160.0
    public static let mostHalves = 3
    public static let thirdAtStart = 0.25

    public var isShown = false
    /// It was open once, so the user's own tabs count and not those of the first time.
    public var wasUsed = false
    /// Nothing means a third of the height, as at the first start.
    public var height: Double?
    /// Of the room that the third part leaves.
    public var leftShare = 0.5
    /// The third part at the right, of the whole width.
    public var thirdShare = Self.thirdAtStart
    /// One, two or three parts.
    public var halves = [Half()]

    public init() {}

    /// What stands in the area when it opens for the first time (WRF-R63).
    public static func first(terminalIn folder: ItemPath) -> [Half] {
        [Half(tabs: [LowerTab(kind: .terminal, folder: folder)]), Half(tabs: [LowerTab(kind: .preview), LowerTab(kind: .info)])]
    }

    /// The height in a window with this much room for the panes and the lower area together.
    public func height(in room: Double) -> Double {
        let most = max(room - Self.leastPanes, 0)
        return min(max(height ?? (room / 3).rounded(), Self.leastHeight), most)
    }

    /// The width of the third part, and nothing without one.
    public func thirdWidth(in width: Double, divider: Double) -> Double {
        guard halves.count > 2 else { return 0 }
        return min(max((width * thirdShare).rounded(), Self.leastWidth), max(width - 2 * (Self.leastWidth + divider), 0))
    }

    /// What the first two parts have together.
    private func room(in width: Double, divider: Double) -> Double {
        halves.count > 2 ? width - thirdWidth(in: width, divider: divider) - divider : width
    }

    public func leftWidth(in width: Double, divider: Double) -> Double {
        guard halves.count > 1 else { return width }
        let both = room(in: width, divider: divider) - divider
        return min(max((both * leftShare).rounded(), Self.leastWidth), max(both - Self.leastWidth, Self.leastWidth))
    }

    public mutating func drag(top height: Double, in room: Double) {
        self.height = min(max(height, Self.leastHeight), max(room - Self.leastPanes, Self.leastHeight))
    }

    public mutating func drag(divider x: Double, in width: Double, divider: Double) {
        let both = max(room(in: width, divider: divider) - divider, 1)
        leftShare = min(max(x, Self.leastWidth), max(both - Self.leastWidth, Self.leastWidth)) / both
    }

    /// The edge of the third part, to a place from the left.
    public mutating func drag(third x: Double, in width: Double, divider: Double) {
        thirdShare = min(max(width - x, Self.leastWidth), max(width - 2 * (Self.leastWidth + divider), Self.leastWidth)) / max(width, 1)
    }

    static let entry = "lower"

    /// Takes what `window.json` knows.
    public mutating func read(_ document: DataDocument) {
        guard let entry = document[Self.entry] else { return }
        isShown = entry["shown"]?.bool ?? false
        height = entry["height"]?.double.flatMap { $0 >= Self.leastHeight ? $0 : nil }
        leftShare = entry["leftShare"]?.double.flatMap { (0.05...0.95).contains($0) ? $0 : nil } ?? 0.5
        thirdShare = entry["thirdShare"]?.double.flatMap { (0.05...0.95).contains($0) ? $0 : nil } ?? Self.thirdAtStart
        let count = min(max(Int(entry["halves"]?.int ?? 1), 1), Self.mostHalves)
        halves = (0..<count).map { half in
            let tabs = document.entries.filter { $0["half"]?.int == half }.sorted { ($0["order"]?.int ?? 0) < ($1["order"]?.int ?? 0) }
            let read: [(LowerTab, Bool)] = tabs.compactMap { tab in
                guard let kind = tab["kind"]?.text.flatMap(LowerTab.Kind.init),
                    let folder = kind.hasProgram ? tab["folder"]?.text.flatMap(ItemPath.init(absolute:)) : .root
                else { return nil }
                let read = LowerTab(
                    id: tab.id, kind: kind, folder: folder, stays: tab["stays"]?.bool ?? false, conversation: tab["conversation"]?.text,
                    name: tab["name"]?.text.flatMap(LowerTab.cleaned), sessionName: tab["sessionName"]?.text.flatMap(LowerTab.cleaned),
                    hasEnded: tab["ended"]?.bool ?? false)
                return (read, tab["front"]?.bool ?? false)
            }
            return Half(tabs: read.map(\.0), front: read.firstIndex { $0.1 } ?? 0)
        }
        halves.removeAll { $0.tabs.isEmpty }
        if halves.isEmpty { halves = [Half()] }
        if halves.allSatisfy(\.tabs.isEmpty) { isShown = false }
        // A version before this one did not write it down, but its tabs and height show it.
        wasUsed = entry["used"]?.bool ?? (height != nil || !halves.allSatisfy(\.tabs.isEmpty))
    }

    public func write(to document: inout DataDocument, now: Date) {
        var kept: Set<String> = []
        for (number, half) in halves.enumerated() {
            for (order, tab) in half.tabs.enumerated() {
                var entry = document[tab.id] ?? DataEntry(id: tab.id)
                entry["half"] = .int(Int64(number))
                entry["order"] = .int(Int64(order))
                entry["kind"] = .string(tab.kind.rawValue)
                entry["folder"] = tab.kind.hasProgram ? .string(tab.folder.absolute) : nil
                entry["stays"] = .bool(tab.stays)
                entry["front"] = .bool(order == half.front)
                entry["conversation"] = tab.conversation.map { .string($0) }
                entry["name"] = tab.name.map { .string($0) }
                entry["sessionName"] = tab.sessionName.map { .string($0) }
                entry["ended"] = tab.hasEnded ? .bool(true) : nil
                document.set(entry, now: now)
                kept.insert(tab.id)
            }
        }
        for entry in document.entries where entry["half"] != nil && !kept.contains(entry.id) { document.remove(entry.id) }
        var entry = document[Self.entry] ?? DataEntry(id: Self.entry)
        entry["shown"] = .bool(isShown)
        entry["used"] = .bool(wasUsed)
        entry["height"] = height.map { .number($0) }
        entry["leftShare"] = .number(leftShare)
        entry["thirdShare"] = .number(thirdShare)
        entry["halves"] = .int(Int64(halves.count))
        document.set(entry, now: now)
    }
}

/// A new order by dragging (US-58).
public enum TabOrder {
    /// The gap that is nearest to a place, from 0 for before the first to the count for after the last.
    public static func gap(at x: Double, middles: [Double]) -> Int { middles.count { $0 < x } }

    /// Where an item stands after it went into a gap of its own row; nothing when it stays.
    public static func place(of index: Int, into gap: Int) -> Int? {
        let new = gap > index ? gap - 1 : gap
        return new == index ? nil : new
    }
}

/// Which terminals go along when the active pane shows another folder (6.7, WRF-R14).
public enum Following {
    public static let shells: Set<String> = ["zsh"]

    /// The folder to send to a tab, or nothing. The Trash is no folder that a shell can be in.
    public static func target(_ folder: ItemPath, isTrash: Bool, tab: LowerTab, shell: String) -> ItemPath? {
        guard tab.kind == .terminal, !tab.stays, !isTrash, shells.contains(shell) else { return nil }
        return folder
    }
}

/// What a key does while a program in the lower area has the keyboard (NAVIGATION 5).
public enum TerminalKey: Equatable, Sendable {
    /// The program gets it.
    case program
    /// Werf's own action.
    case werf(Command)
    /// For the text in the terminal.
    case copyText, pasteText, selectText
    /// Nothing happens, so that no file changes by a key that was meant for the text.
    case nothing
    /// macOS or the menu bar.
    case macOS

    private static let ofText: [Shortcut: TerminalKey] = [
        Shortcut("c", .command): .copyText, Shortcut("v", .command): .pasteText, Shortcut("a", .command): .selectText,
    ]
    /// These change files, wherever the user has put their keys.
    static let dead: Set<Command> = [
        .undo, .cut, .duplicate, .putOnBoat, .trash, .deleteNow, .emptyTrash, .copy, .paste, .selectAll, .rename, .copyAcross,
        .copyAcross2, .moveAcross, .moveAcross2, .newFolder, .newTextFile, .newMarkdownFile,
    ]

    /// Whether a command does something with files, wherever the user has put its key.
    public static func changesFiles(_ command: Command) -> Bool { dead.contains(command) }

    public init(_ key: Shortcut, _ keys: KeyMap) {
        let isOfWerf = key.modifiers.contains(.command) || key.key == "tab" && key.modifiers.contains(.control)
        guard isOfWerf else {
            self = .program
            return
        }
        if let text = Self.ofText[key] {
            self = text
        } else if key.key == "delete" {
            self = .nothing
        } else if let command = keys[key] {
            // A key of the panes has no items here to act on.
            self = Self.dead.contains(command) || command.scope == .pane ? .nothing : .werf(command)
        } else if key.refusal == .ofMacOS {
            self = .macOS
        } else {
            self = [Shortcut("z", .command), Shortcut("x", .command), Shortcut("d", .command), Shortcut("b", .command)].contains(key)
                ? .nothing : .macOS
        }
    }
}
