import Foundation

// The actions of the menus, the one bar and the keyboard (WRF-R33, WRF-R36, WRF-R44).

/// A key with its modifiers. The key is the character of the key without modifiers, or a name.
public struct Shortcut: Hashable, Sendable {
    public struct Modifiers: OptionSet, Hashable, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let control = Modifiers(rawValue: 1)
        public static let option = Modifiers(rawValue: 2)
        public static let shift = Modifiers(rawValue: 4)
        public static let command = Modifiers(rawValue: 8)

        static let all: [(Modifiers, name: String, symbol: String)] = [
            (.control, "ctrl", "⌃"), (.option, "opt", "⌥"), (.shift, "shift", "⇧"), (.command, "cmd", "⌘"),
        ]
    }

    public var key: String
    public var modifiers: Modifiers

    public init(_ key: String, _ modifiers: Modifiers = []) {
        self.key = key
        self.modifiers = modifiers
    }

    static let symbols = [
        "return": "↩", "tab": "⇥", "space": "Space", "delete": "⌫", "esc": "⎋", "up": "↑", "down": "↓",
        "left": "←", "right": "→",
    ]
    static let functionKeys = (1...20).map { "f\($0)" }

    /// The form in `settings.json`, such as "cmd+shift+n".
    public init?(text: String) {
        // The key itself can be a plus.
        let parts = text.hasSuffix("++") ? text.dropLast(2).split(separator: "+") + ["+"] : text.split(separator: "+")
        guard let key = parts.last.map(String.init) else { return nil }
        guard key.count == 1 || Self.symbols[key] != nil || Self.functionKeys.contains(key) else { return nil }
        var modifiers: Modifiers = []
        for part in parts.dropLast() {
            guard let found = Modifiers.all.first(where: { $0.name == part }) else { return nil }
            modifiers.insert(found.0)
        }
        self.init(key.lowercased(), modifiers)
    }

    public var text: String {
        (Modifiers.all.filter { modifiers.contains($0.0) }.map(\.name) + [key]).joined(separator: "+")
    }

    /// The form that a person sees, such as "⇧⌘N".
    public var symbols: String {
        Modifiers.all.filter { modifiers.contains($0.0) }.map(\.symbol).joined()
            + (Self.symbols[key] ?? key.uppercased())
    }

    public enum Refusal: Equatable, Sendable { case ofMacOS, letterAlone }

    /// Keys that macOS keeps, and keys with one fixed meaning in Werf.
    private static let kept: Set<Shortcut> = Set(
        [
            "cmd+q", "cmd+h", "opt+cmd+h", "cmd+m", "ctrl+cmd+f", "cmd+tab", "shift+cmd+tab", "cmd+space",
            "opt+cmd+space", "ctrl+space", "ctrl+opt+space", "ctrl+cmd+space", "ctrl+up", "ctrl+down", "ctrl+left",
            "ctrl+right", "shift+cmd+3", "shift+cmd+4", "shift+cmd+5", "ctrl+shift+cmd+3", "ctrl+shift+cmd+4",
            "ctrl+cmd+q", "shift+cmd+q", "opt+shift+cmd+q", "opt+cmd+esc", "opt+cmd+d", "ctrl+cmd+d", "cmd+`",
            "ctrl+return", "up", "down", "left", "right", "shift+up", "shift+down", "opt+up", "opt+down", "opt+return",
            "f11",
        ].compactMap(Shortcut.init(text:)))

    /// Why no action can have this key.
    public var refusal: Refusal? {
        if Self.kept.contains(self) { return .ofMacOS }
        return key.count == 1 && modifiers.isSubset(of: .shift) ? .letterAlone : nil
    }
}

/// Every action. The raw value is the key of its text after `cmd.`, and its name in the settings.
public enum Command: String, CaseIterable, Sendable {
    // File
    case newTab, newFolder, newTextFile, newMarkdownFile
    case open, openWith, openNewTab, openOtherPane, showInFinder, quickLook
    case rename, duplicate
    case copyAcross, copyAcross2, moveAcross, moveAcross2
    case addPlace, addFavorite, share, putOnBoat, openIn
    case trash, deleteNow, emptyTrash, eject, closeTab, closeWindow
    // Edit
    case undo, cut, copy, paste, copyPath, selectAll, selectSame, oneBar, findInFiles
    // View
    case hiddenFiles, folderSizes, columns, sortBy, reverseSort, flatten
    case sidebar, sections, placesRow, secondPane, paneFollows, equalPanes, widerPane, narrowerPane, queue
    // Terminal
    case lowerArea, newTerminal, newClaude, split, closeHalf, stayHere, renameTab
    case continueClaude = "continue"
    case newSessionHere
    // The boat
    case launch, boatMove, boatCopy, boatToClaude, boatAirDrop, boatUnload
    // Go
    case back, forward, up, goToFolder, goTrash, recentMoves, changes
    case switchPane, nextArea, previousArea, nextTab, previousTab
    case removePlace = "remove.place"
    case removeFavorite = "remove.favorite"
    case earlier, later
    // Werf and Help
    case settings, guide, shareLog
    // Preview, views, cloud files, tags and workspaces (build phase 3)
    case thirdPart, getInfo, viewIcons, viewList, viewColumns, arrangeBy
    case keepOffline, stopKeeping, removeDownload, tags
    case newPreviewTab, newInfoTab
    case saveWorkspace, openAll, useFolders, addUrl, pinSelected, renameWorkspace, removeWorkspace, editNote, unpin
    case workspace1, workspace2, workspace3, workspace4, workspace5, workspace6, workspace7, workspace8, workspace9
    // Compare, zip and lenses (build phase 4)
    case compare, makeSame, zip, unzip, lensSize, lensAge, lensGit, boatZip

    /// Where the keyboard must be for the key to work (NAVIGATION 3).
    public enum Scope: Sendable { case pane, window }

    public var textKey: String {
        switch self {
        case .copyAcross2: "cmd.copyAcross"
        case .moveAcross2: "cmd.moveAcross"
        case .launch: "boat.launch"
        case .boatMove: "boat.moveHere"
        case .boatCopy: "boat.copyHere"
        case .boatToClaude: "boat.toClaude"
        case .boatAirDrop: "boat.airDrop"
        case .boatZip: "boat.zip"
        case .boatUnload: "boat.unload"
        default: "cmd.\(rawValue)"
        }
    }

    /// The workspaces that a key opens, in the order of the sidebar (US-62).
    public static let toWorkspace: [Command] = [
        .workspace1, .workspace2, .workspace3, .workspace4, .workspace5, .workspace6, .workspace7, .workspace8, .workspace9,
    ]
    /// The place in the list of the workspace that the command opens.
    public var workspace: Int? { Self.toWorkspace.firstIndex(of: self) }

    /// The second key of an action is a row in the settings, but not a line in a menu.
    public var isSecondKey: Bool { self == .copyAcross2 || self == .moveAcross2 }

    public var scope: Scope {
        switch self {
        case .switchPane, .copyAcross, .copyAcross2, .moveAcross, .moveAcross2, .open, .openWith, .openNewTab,
            .openOtherPane, .rename, .quickLook, .selectAll, .selectSame, .copy, .cut, .paste, .copyPath, .duplicate, .trash,
            .deleteNow, .newFolder, .newTextFile, .newMarkdownFile, .addFavorite, .addPlace, .up, .share, .showInFinder,
            .putOnBoat, .getInfo, .viewIcons, .viewList, .viewColumns, .arrangeBy, .keepOffline, .stopKeeping, .removeDownload,
            .tags, .zip, .unzip:
            .pane
        default: .window
        }
    }

    public var defaultKey: Shortcut? { Self.defaults[self] }

    private static let defaults: [Command: Shortcut] = [
        .oneBar: "cmd+k", .goToFolder: "shift+cmd+g", .switchPane: "tab", .nextArea: "ctrl+cmd+down",
        .previousArea: "ctrl+cmd+up", .copyAcross: "f5", .moveAcross: "f6", .copyAcross2: "ctrl+cmd+c",
        .moveAcross2: "ctrl+cmd+m", .open: "cmd+down", .rename: "return", .quickLook: "space", .selectAll: "cmd+a",
        .copy: "cmd+c", .cut: "cmd+x", .paste: "cmd+v", .copyPath: "opt+cmd+c", .duplicate: "cmd+d", .undo: "cmd+z",
        .recentMoves: "opt+cmd+z", .trash: "cmd+delete", .deleteNow: "opt+cmd+delete", .emptyTrash: "shift+cmd+delete",
        .newFolder: "shift+cmd+n", .addFavorite: "ctrl+cmd+t", .eject: "cmd+e", .up: "cmd+up", .back: "cmd+[",
        .forward: "cmd+]", .newTab: "cmd+t", .closeTab: "cmd+w", .nextTab: "ctrl+tab", .previousTab: "ctrl+shift+tab",
        .secondPane: "cmd+\\", .sidebar: "opt+cmd+s", .hiddenFiles: "shift+cmd+.", .settings: "cmd+,", .putOnBoat: "cmd+b",
        .lowerArea: "cmd+j", .newClaude: "opt+cmd+j", .thirdPart: "shift+cmd+p", .getInfo: "cmd+i", .viewIcons: "cmd+1",
        .viewList: "cmd+2", .viewColumns: "cmd+3",
        .workspace1: "ctrl+cmd+1", .workspace2: "ctrl+cmd+2", .workspace3: "ctrl+cmd+3", .workspace4: "ctrl+cmd+4", .workspace5: "ctrl+cmd+5",
        .workspace6: "ctrl+cmd+6", .workspace7: "ctrl+cmd+7", .workspace8: "ctrl+cmd+8", .workspace9: "ctrl+cmd+9",
    ].compactMapValues(Shortcut.init(text:))
}

/// The keys as they are now: the start values with the changes of the user.
public struct KeyMap: Equatable, Sendable {
    private var keys: [Command: Shortcut] = [:]
    private var commands: [Shortcut: Command] = [:]
    /// The actions of plugins, by the key of their part. None has a key at the start.
    private var parts: [Shortcut: String] = [:]

    public init(changes: [String: String] = [:], actions: [String] = []) {
        // A key that the user chose in an earlier version goes before a new start value.
        let order = Command.allCases
        let isNew: (Command) -> Bool = { Self.ofPhase3.contains($0) && changes[$0.rawValue] == nil }
        for command in order.filter({ !isNew($0) }) + order.filter(isNew) {
            let key = changes[command.rawValue].map { Shortcut(text: $0) } ?? command.defaultKey
            // A key can have one action. In a file that says otherwise the first one keeps it.
            guard let key, commands[key] == nil else { continue }
            keys[command] = key
            commands[key] = command
        }
        for action in actions {
            guard let key = changes[action].flatMap(Shortcut.init(text:)), commands[key] == nil, parts[key] == nil else { continue }
            parts[key] = action
        }
    }

    private static let ofPhase3 = Set<Command>([.thirdPart, .getInfo, .viewIcons, .viewList, .viewColumns] + Command.toWorkspace)

    public subscript(command: Command) -> Shortcut? { keys[command] }
    public subscript(key: Shortcut) -> Command? { commands[key] }
    public subscript(action action: String) -> Shortcut? { parts.first { $0.value == action }?.key }
    /// The action of a plugin that has a key.
    public func action(_ key: Shortcut) -> String? { parts[key] }

    public enum Refusal: Equatable, Sendable { case taken(Command), takenBy(String), ofMacOS, letterAlone }

    public func refusal(of key: Shortcut, for command: Command) -> Refusal? { refusal(of: key, for: command.rawValue) }

    /// `name` is the raw value of a command, or the key of an action of a plugin.
    public func refusal(of key: Shortcut, for name: String) -> Refusal? {
        switch key.refusal {
        case .ofMacOS: return .ofMacOS
        case .letterAlone: return .letterAlone
        case nil: break
        }
        if let other = commands[key], other.rawValue != name { return .taken(other) }
        if let other = parts[key], other != name { return .takenBy(other) }
        return nil
    }
}
