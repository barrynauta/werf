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
        case .lowerThird: lower.area.isShown && lower.halves.count > 2
        case .right: window.showsSecondPane
        case .compare: comparing?.marks.isEmpty == false
        case .notices: !notices.isEmpty
        case .panel: panel != nil || ghosts != nil && ghostsAreInView
        }
    }

    func goToArea(_ distance: Int) {
        let areas = Area.allCases.filter(isThere)
        let here = areas.firstIndex(of: area) ?? areas.firstIndex(of: Area(active)) ?? 0
        let next = areas[(here + distance + areas.count) % areas.count]
        hand = 0
        // The right pane and a terminal stand between the left one and the preview. Who only walks past it keeps the
        // selection that the preview shows (US-33).
        let walked = walkedFrom
        let from = area.isPane ? active : nil
        walkedFrom = nil
        if let walked, walked != active, next.half.map({ lower.halves[$0].tab?.kind.hasProgram == false }) == true {
            activate(walked)
        }
        if let side = next.side {
            activate(side)
            walkedFrom = from
        } else if let half = next.half {
            // Who walks past a terminal on the way to the preview still keeps the selection.
            if lower.halves[half].tab?.kind.hasProgram == true { walkedFrom = walked ?? from }
            // A program has the keyboard there, and no control.
            return takeLower(half)
        } else {
            area = next
            // The titles stand above the lines, but the first line is what the user mostly wants.
            if next == .sidebar { hand = sideStops.firstIndex { !$0.isTitle } ?? 0 }
            if next == .compare { moveMark(1) }
        }
        showsHand = true
    }

    /// The number of things in hand in an area that is not a pane.
    private var handCount: Int {
        switch area {
        case .places: places.count
        case .sidebar: sideStops.count
        case .trash: 1
        default: controls[area]?.count ?? 0
        }
    }

    /// Where there is nothing under a title there is nothing to fold, and the arrows pass it.
    func hasFold(_ section: SideSection) -> Bool { section.part != nil || isFolded(section) || !lines(section).isEmpty }

    /// The titles and lines of the sidebar in their order, as the arrows go through them.
    var sideStops: [SideLine] {
        sections.flatMap { section in
            let lines = isFolded(section) ? [] : lines(section)
            let title = SideLine(section: section, number: 0, title: title(section), icon: .unfolded, isTitle: true)
            return hasFold(section) ? [title] + lines : lines
        }
    }
    var sideLineInHand: SideLine? {
        guard area == .sidebar else { return nil }
        let lines = sideStops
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
            if let index = sideStops.firstIndex(where: { $0.favorite?.id == favorite.id }) { hand = index }
        } else if let line = sideLineInHand, let workspace = line.workspace {
            if let pin = line.pin {
                guard let index = workspace.items.firstIndex(where: { $0.id == pin.id }), workspace.items.indices.contains(index + distance) else { return }
                movePin(pin.id, of: workspace, before: distance > 0 ? index + 2 : index - 1)
            } else {
                guard let index = workspaces.firstIndex(where: { $0.id == workspace.id }), workspaces.indices.contains(index + distance) else { return }
                moveWorkspace(workspace.id, before: distance > 0 ? index + 2 : index - 1)
            }
            if let index = sideStops.firstIndex(where: { $0.workspace?.id == workspace.id && $0.pin?.id == line.pin?.id }) { hand = index }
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
        if takeLens(event) { return true }
        if keys[key] != .nextArea, keys[key] != .previousArea { walkedFrom = nil }
        if area.isPane, takeInPane(key, event) { return true }
        if !area.isPane, takeInArea(key) { return true }
        if area.isPane, let id = keys.action(key) {
            if let shown = pluginActions.first(where: { $0.id == id }) { runAction(shown) } else if tab.selection.isEmpty { say("msg.selectFirst") }
            return true
        }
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
        if key.modifiers.isSubset(of: .shift) || key.modifiers == .option, takeInView(key) { return true }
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

    /// The arrows that icons and columns have more than a list (NAVIGATION 6).
    private func takeInView(_ key: Shortcut) -> Bool {
        let directions: [String: WerfCore.GridLayout.Direction] = ["left": .left, "right": .right, "up": .up, "down": .down]
        guard tab.view != .list, let direction = directions[key.key] else { return false }
        if tab.view == .icons {
            moveHand(direction, extends: key.modifiers == .shift, onlyHand: key.modifiers == .option)
        } else if key.modifiers.isEmpty, direction == .left || direction == .right {
            goToColumn(direction == .left ? -1 : 1)
        } else {
            return false
        }
        return true
    }

    /// The keys of the preview, in its area and in its tab (NAVIGATION 6). A key that changes files does nothing.
    private func takeInPreview(_ key: Shortcut) -> Bool? {
        switch (key.key, key.modifiers) {
        case ("left", []): moveInFilm(-1)
        case ("right", []): moveInFilm(1)
        case ("up", []): for scroll in preview.onScroll { scroll(-Theme.Size.scrollStep) }
        case ("down", []): for scroll in preview.onScroll { scroll(Theme.Size.scrollStep) }
        case ("space", []): preview.player == nil ? pressHand() : preview.togglePlay()
        case ("return", []): pressHand()
        case ("tab", []): nextOrPanes(1)
        case ("tab", .shift): nextOrPanes(-1)
        case ("c", .command): mainWindow?.copyPreviewText()
        case ("a", .command): mainWindow?.selectPreviewText()
        default: return ofQuietArea(key)
        }
        return true
    }

    private func takeInInfo(_ key: Shortcut) -> Bool? {
        switch (key.key, key.modifiers) {
        case ("up", []): stepHand(-1)
        case ("down", []): stepHand(1)
        case ("return", []), ("space", []): pressHand()
        case ("tab", []): nextOrPanes(1)
        case ("tab", .shift): nextOrPanes(-1)
        default: return ofQuietArea(key)
        }
        return true
    }

    /// Commands of the window work there too, and those of the panes and all that change files do not.
    private func ofQuietArea(_ key: Shortcut) -> Bool? {
        guard let command = keys[key] else { return key.modifiers.contains(.command) ? nil : true }
        if command.scope == .window, !TerminalKey.changesFiles(command) { return nil }
        return true
    }

    /// The next control, and after the last one the panes.
    private func nextOrPanes(_ distance: Int) {
        let next = showsHand ? hand + distance : distance > 0 ? 0 : handCount - 1
        guard next >= 0, next < handCount else {
            area = Area(active)
            return showsHand = false
        }
        hand = next
        showsHand = true
    }

    private func takeForGhosts(_ key: Shortcut) -> Bool {
        if key == Shortcut("return") {
            acceptGhosts()
            return true
        }
        guard ghostsAreInView, let ghost = ghosts?.ghost, !ghost.clashes.isEmpty || ghost.plan.sync != nil else { return false }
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
        guard clashWaits || ghost.plan.sync != nil, key.modifiers.isEmpty, key.key == "up" || key.key == "down" else { return false }
        ghosts?.ghost.go(key.key == "up" ? -1 : 1)
        return true
    }

    private func takeInArea(_ key: Shortcut) -> Bool {
        if area == .compare { return takeInCompare(key) }
        if area == .sidebar, key.modifiers.isEmpty, key.key == "left" || key.key == "right", foldInHand(key.key == "left") { return true }
        let isList = area == .panel && (panel == .moves || panel == .changes)
        switch (key.key, key.modifiers) {
        case ("tab", _) where area != .panel && !key.modifiers.contains(.control):
            area = Area(active)
            showsHand = false
        case ("tab", []): stepHand(1)
        case ("tab", .shift): stepHand(-1)
        case ("up", []): isList ? moveInList(-1) : stepHand(-1)
        case ("down", []): isList ? moveInList(1) : stepHand(1)
        case ("left", []) where area == .sidebar: goToTitle()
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

    /// The marks of "Compare" (NAVIGATION 7).
    private func takeInCompare(_ key: Shortcut) -> Bool {
        switch (key.key, key.modifiers) {
        case ("up", []): moveMark(-1)
        case ("down", []): moveMark(1)
        case ("return", []) where ghosts != nil: acceptGhosts()
        case ("return", []), ("space", []): pressMarkInHand()
        case ("tab", []), ("tab", .shift):
            area = Area(active)
            showsHand = false
            markInHand = nil
        default: return false
        }
        return true
    }

    /// Left on a line goes to what it stands under: the workspace of a pinned item, the line of the finished sessions, or the title.
    private func goToTitle() {
        let stops = sideStops
        guard stops.indices.contains(hand) else { return }
        let isPin = stops[hand].pin != nil, isFinished = stops[hand].session?.ended != nil
        if let above = stops[..<hand].lastIndex(where: { $0.isTitle || isFinished && $0.isFinished || isPin && $0.workspace != nil && $0.pin == nil }) { hand = above }
        showsHand = true
    }

    /// Tab in the field of a section goes on to the next control.
    func leaveField(_ distance: Int) { stepHand(distance) }

    /// Up and Down go from line to line, and past the title of an open section, as they always did. A folded
    /// one is a stop, and so is the title above the first line.
    private func stepInSidebar(_ distance: Int) {
        let stops = sideStops
        func isStop(_ line: SideLine) -> Bool { !line.isTitle || isFolded(line.section) }
        if distance > 0 {
            if let next = stops.indices.first(where: { $0 > hand && isStop(stops[$0]) }) { return hand = next }
            // The Trash stands under the list, so the arrows go on to it, and back.
            area = .trash
            hand = 0
        } else {
            hand = stops[..<min(max(hand, 0), stops.count)].lastIndex(where: isStop) ?? 0
        }
    }

    private func stepHand(_ distance: Int) {
        showsHand = true
        if area == .sidebar { return stepInSidebar(distance) }
        if area == .trash, distance < 0, !sideStops.isEmpty {
            area = .sidebar
            return hand = sideStops.count - 1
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
        if key == Shortcut("esc"), !tab.kind.hasProgram { return nil }
        if tab.kind == .preview { return takeInPreview(key) }
        if tab.kind == .info { return takeInInfo(key) }
        guard tab.isLive, let screen = tab.screen else {
            // The text that a program left can still be copied, such as an error.
            if let screen = tab.screen, key == Shortcut("c", .command) || key == Shortcut("a", .command) {
                key.key == "c" ? screen.copyText() : screen.selectAll(nil)
                return true
            }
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
        case .queue, .compare, .boat, .changes, .tags: pressHand()
        }
    }

    /// Esc closes one thing at a time (P7).
    func escape() -> Bool {
        if look != nil { closeLook() }
        else if case .compare = panel { closePanel() }
        else if panel != nil { closePanel() }
        else if ghosts != nil { cancelGhosts() }
        else if lens.stays { closeLens() }
        else if comparing != nil { stopComparing() }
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

    func isFolderInPlan(_ row: GhostPlan.Row) -> Bool {
        guard let source = row.source else { return ghosts?.ghost.plan.steps.contains { $0.n == row.n && $0.kind == .makeFolder } ?? false }
        return ghostFolders.contains(source)
    }

    /// A click in a pane leaves the one bar as Enter does: the filter stays.
    func closeBarForClick() {
        guard let bar else { return }
        if case .filter = bar.input, bar.results == nil { closeBar(keepsFilter: true) } else { closeBar() }
    }
}
