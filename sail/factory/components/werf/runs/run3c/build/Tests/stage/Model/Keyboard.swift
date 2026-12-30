import AppKit
import SwiftUI
import WerfCore

/// A control of an area, as the keyboard reaches it.
nonisolated struct ControlRef: Equatable, Sendable {
    var id: String
    var isEnabled = true
    var press: @MainActor @Sendable () -> Void

    static func == (one: ControlRef, other: ControlRef) -> Bool {
        one.id == other.id && one.isEnabled == other.isEnabled
    }
}

extension Shortcut {
    private static let names: [UInt16: String] = [
        36: "return", 76: "return", 48: "tab", 49: "space", 51: "delete", 53: "esc", 126: "up", 125: "down",
        123: "left", 124: "right", 122: "f1", 120: "f2", 99: "f3", 118: "f4", 96: "f5", 97: "f6", 98: "f7", 100: "f8",
        101: "f9", 109: "f10", 103: "f11", 111: "f12", 105: "f13", 107: "f14", 113: "f15", 106: "f16", 64: "f17",
        79: "f18", 80: "f19", 90: "f20",
    ]

    init?(_ event: NSEvent) {
        var modifiers: Modifiers = []
        let flags = event.modifierFlags
        if flags.contains(.control) { modifiers.insert(.control) }
        if flags.contains(.option) { modifiers.insert(.option) }
        if flags.contains(.shift) { modifiers.insert(.shift) }
        if flags.contains(.command) { modifiers.insert(.command) }
        if let name = Self.names[event.keyCode] {
            self.init(name, modifiers)
        } else if let key = event.characters(byApplyingModifiers: [])?.lowercased(), key.count == 1 {
            self.init(key, modifiers)
        } else {
            return nil
        }
    }

    /// For the menus, which show the key at the right.
    var menuKey: (String, NSEvent.ModifierFlags)? {
        let special: [String: Int] = [
            "delete": NSBackspaceCharacter, "up": NSUpArrowFunctionKey, "down": NSDownArrowFunctionKey,
            "left": NSLeftArrowFunctionKey, "right": NSRightArrowFunctionKey, "tab": NSTabCharacter,
            "return": NSCarriageReturnCharacter,
        ]
        var flags: NSEvent.ModifierFlags = []
        if modifiers.contains(.control) { flags.insert(.control) }
        if modifiers.contains(.option) { flags.insert(.option) }
        if modifiers.contains(.shift) { flags.insert(.shift) }
        if modifiers.contains(.command) { flags.insert(.command) }
        if key == "space" { return (" ", flags) }
        if key.count == 1 { return (key, flags) }
        if key.hasPrefix("f"), let number = Int(key.dropFirst()), let scalar = UnicodeScalar(NSF1FunctionKey + number - 1) {
            return (String(scalar), flags)
        }
        return special[key].flatMap(UnicodeScalar.init).map { (String($0), flags) }
    }
}

extension AppModel {
    // MARK: Areas (NAVIGATION 2)

    private func isThere(_ area: Area) -> Bool {
        switch area {
        case .toolbar, .status, .left: true
        case .places: window.showsPlaces
        case .sidebar, .boat, .trash: window.showsSidebar
        case .lowerLeft: lower.area.isShown
        case .lowerRight: lower.area.isShown && lower.halves.count > 1
        case .right: window.showsSecondPane
        case .notices: !notices.isEmpty
        case .panel: panel != nil || ghosts != nil && ghostsAreInView
        }
    }

    func goToArea(_ distance: Int) {
        let areas = Area.allCases.filter(isThere)
        let here = areas.firstIndex(of: area) ?? areas.firstIndex(of: Area(active)) ?? 0
        let next = areas[(here + distance + areas.count) % areas.count]
        hand = 0
        if let side = next.side {
            activate(side)
        } else if let half = next.half {
            // A program has the keyboard there, and no control.
            return takeLower(half)
        } else {
            area = next
        }
        showsHand = true
    }

    /// The number of things in hand in an area that is not a pane.
    private var handCount: Int {
        switch area {
        case .places: places.count
        case .sidebar: sideLines.count
        case .trash: 1
        default: controls[area]?.count ?? 0
        }
    }

    /// The lines of the sidebar in their order.
    var sideLines: [SideLine] { sections.flatMap(lines) }
    var sideLineInHand: SideLine? {
        let lines = sideLines
        return area == .sidebar && lines.indices.contains(hand) ? lines[hand] : nil
    }
    var placeInHand: SavedFolder? { area == .places && places.indices.contains(hand) ? places[hand] : nil }
    var favoriteInHand: Favorite? { sideLineInHand?.favorite.flatMap { $0.isOwn ? $0 : nil } }

    func moveInHand(_ distance: Int) {
        if let place = placeInHand {
            let index = hand + distance
            guard places.indices.contains(index) else { return }
            movePlace(place.id, before: distance > 0 ? index + 1 : index)
            hand = index
        } else if let favorite = favoriteInHand {
            moveFavorite(favorite, distance)
            if let index = sideLines.firstIndex(where: { $0.favorite?.id == favorite.id }) { hand = index }
        }
    }

    func moveFavorite(_ favorite: Favorite, _ distance: Int) {
        guard let index = favorites.firstIndex(where: { $0.id == favorite.id }), favorites.indices.contains(index + distance)
        else { return }
        moveFavorite(favorite.id, before: distance > 0 ? index + 2 : index - 1)
    }

    private func pressHand() {
        switch area {
        case .places: if let place = placeInHand { open(place) }
        case .sidebar: if let line = sideLineInHand { open(line) }
        case .trash: go(to: .trashList)
        default:
            guard let all = controls[area], all.indices.contains(hand), all[hand].isEnabled else { return }
            all[hand].press()
        }
    }

    // MARK: Keys

    /// Acts on a key of the main window when no text is being typed. Answers whether it was used.
    func take(_ event: NSEvent) -> Bool {
        guard let key = Shortcut(event) else { return false }
        if key == Shortcut("esc") { return escape() }
        if area.isPane, takeInPane(key, event) { return true }
        if !area.isPane, takeInArea(key) { return true }
        if let command = keys[key] {
            if command.scope == .window || area.isPane {
                run(command)
                return true
            }
            return key.modifiers.contains(.command)
        }
        // A letter, a digit, `/` or `>` opens the one bar with it.
        guard area.isPane, key.modifiers.isSubset(of: [.shift, .option]), let typed = event.characters, typed.count == 1,
            let scalar = typed.unicodeScalars.first, !clashWaits || !ghostsAreInView
        else { return false }
        guard CharacterSet.alphanumerics.contains(scalar) || typed == "/" || typed == ">" else { return false }
        openBar(typed)
        return true
    }

    private var clashWaits: Bool { ghosts?.ghost.isComplete == false }

    private static let choices: [String: Choice] = ["r": .replace, "s": .skip, "k": .keepBoth, "m": .merge]

    private func takeInPane(_ key: Shortcut, _ event: NSEvent) -> Bool {
        if ghosts != nil, takeForGhosts(key) { return true }
        switch (key.key, key.modifiers) {
        case ("up", []): moveHand(-1)
        case ("down", []): moveHand(1)
        case ("up", .shift): moveHand(-1, extends: true)
        case ("down", .shift): moveHand(1, extends: true)
        case ("up", .option): moveHand(-1, onlyHand: true)
        case ("down", .option): moveHand(1, onlyHand: true)
        case ("return", .option):
            if let hand = tab.hand { toggleSelection(hand, in: tab) }
        case ("return", .control): mainWindow?.showContextMenu()
        default: return false
        }
        return true
    }

    private func takeForGhosts(_ key: Shortcut) -> Bool {
        if key == Shortcut("return") {
            acceptGhosts()
            return true
        }
        guard ghostsAreInView, let ghost = ghosts?.ghost, !ghost.clashes.isEmpty else { return false }
        if key.modifiers == .option {
            if let choice = Self.choices[key.key] {
                choose(choice)
                return true
            }
            if key.key == "a" {
                ghosts?.ghost.isForAll.toggle()
                return true
            }
            if key.key == "c" {
                compare()
                return true
            }
        }
        guard clashWaits, key.modifiers.isEmpty, key.key == "up" || key.key == "down" else { return false }
        ghosts?.ghost.go(key.key == "up" ? -1 : 1)
        return true
    }

    private func takeInArea(_ key: Shortcut) -> Bool {
        let isList = area == .panel && (panel == .moves || panel == .changes)
        switch (key.key, key.modifiers) {
        case ("tab", _) where area != .panel && !key.modifiers.contains(.control):
            area = Area(active)
            showsHand = false
        case ("tab", []): stepHand(1)
        case ("tab", .shift): stepHand(-1)
        case ("up", []): isList ? moveInList(-1) : stepHand(-1)
        case ("down", []): isList ? moveInList(1) : stepHand(1)
        case ("left", []): stepHand(-1)
        case ("right", []): stepHand(1)
        case ("space", []): pressHand()
        case ("return", []): enterInArea()
        case ("return", .control): mainWindow?.showContextMenu()
        default:
            if area == .panel, panel == nil, takeForGhosts(key) { return true }
            // A panel keeps the keys of the panes for itself.
            return area == .panel && panel != nil && !key.modifiers.contains(.command)
        }
        return true
    }

    private func stepHand(_ distance: Int) {
        showsHand = true
        // The Trash stands under the list, so the arrows go on to it, and back.
        if area == .sidebar, distance > 0, hand == sideLines.count - 1 {
            area = .trash
            return hand = 0
        }
        if area == .trash, distance < 0, !sideLines.isEmpty {
            area = .sidebar
            return hand = sideLines.count - 1
        }
        let count = handCount
        guard count > 0 else { return }
        hand = area == .panel ? (hand + distance + count) % count : min(max(hand + distance, 0), count - 1)
    }

    private func moveInList(_ distance: Int) { panel == .changes ? moveChosenChange(distance) : moveChosen(distance) }

    /// Keys while a tab of the lower area has the keyboard (NAVIGATION 5). Nothing means that this is
    /// not so; else whether the key was used here.
    func takeInTerminal(_ event: NSEvent) -> Bool? {
        guard let tab = lowerTabInHand, let key = Shortcut(event) else { return area.half == nil ? nil : false }
        guard tab.isLive, let screen = tab.screen else {
            // Nothing runs, so Enter presses the button that starts it again.
            switch (key.key, key.modifiers) {
            case ("return", []), ("space", []): showsHand && hand > 0 ? pressHand() : pressQuietLine(tab)
            case ("tab", []): stepHand(1)
            case ("tab", .shift): stepHand(-1)
            default: return nil
            }
            return true
        }
        switch TerminalKey(key, keys) {
        case .program: screen.keyDown(with: event)
        case .werf(let command): run(command)
        case .copyText: screen.copyText()
        case .pasteText: screen.paste(self)
        case .selectText: screen.selectAll(nil)
        case .nothing: break
        case .macOS: return false
        }
        return true
    }

    private func enterInArea() {
        guard area == .panel else { return pressHand() }
        switch panel {
        case nil: acceptGhosts()
        case .moves: showChosenMove()
        case .report: closePanel()
        case .queue, .compare, .boat, .changes: pressHand()
        }
    }

    /// Esc closes one thing at a time (P7).
    func escape() -> Bool {
        if look != nil { closeLook() }
        else if case .compare = panel { closePanel() }
        else if panel != nil { closePanel() }
        else if ghosts != nil { cancelGhosts() }
        else if !tab.filter.isEmpty { clearFilter() }
        else if !area.isPane {
            area = Area(active)
            showsHand = false
        } else if !tab.selection.isEmpty { tab.selection = [] }
        return true
    }

    func compare() {
        guard let clash = ghosts?.ghost.currentClash else { return }
        panel = .compare(clash.n)
        area = .panel
        hand = 0
    }
}

extension AppModel {
    /// The items that go with the open plan, as they are named on the disk.
    var leaving: Set<ItemPath> { ghosts?.ghost.leaving ?? [] }

    func realPath(_ entry: FolderEntry, in tab: TabModel) -> ItemPath {
        entry.place ?? tab.real.appending(entry.name)
    }

    func isFolderInPlan(_ row: GhostPlan.Row) -> Bool { row.source.map(ghostFolders.contains) ?? false }

    /// A click in a pane leaves the one bar as Enter does: the filter stays.
    func closeBarForClick() {
        guard let bar else { return }
        if case .filter = bar.input, bar.results == nil { closeBar(keepsFilter: true) } else { closeBar() }
    }
}
