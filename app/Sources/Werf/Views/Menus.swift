import AppKit
import Synchronization
import WerfCore

/// A line of a menu with what it does.
nonisolated final class MenuLine: NSMenuItem {
    @MainActor private var act: () -> Void = {}
    @MainActor var command: Command?

    @MainActor convenience init(_ title: String, _ id: String, _ act: @escaping () -> Void) {
        self.init(title: title, action: #selector(go), keyEquivalent: "")
        self.act = act
        target = self
        setAccessibilityIdentifier(id)
    }

    /// Why the line is grey: under the pointer, and for who listens to the screen.
    @MainActor var reason: String? {
        didSet {
            toolTip = reason
            setAccessibilityHelp(reason)
        }
    }

    @MainActor @objc private func go() { act() }

    @MainActor func show(_ key: Shortcut?) {
        let shown = key?.menuKey
        keyEquivalent = shown?.0 ?? ""
        keyEquivalentModifierMask = shown?.1 ?? []
    }
}

extension NSMenu {
    @discardableResult
    func add(_ title: String, _ id: String, _ act: @escaping () -> Void) -> MenuLine {
        autoenablesItems = false
        let line = MenuLine(title, id, act)
        addItem(line)
        return line
    }

    /// Opens after the event or question that asked for it is answered.
    func open(at place: NSPoint, in view: NSView) {
        nonisolated(unsafe) let menu = self
        RunLoop.main.perform(inModes: [.common]) {
            MainActor.assumeIsolated { _ = menu.popUp(positioning: nil, at: place, in: view) }
        }
    }

    /// No lines twice, and none at the ends.
    func addLine() {
        if let last = items.last, !last.isSeparatorItem { addItem(.separator()) }
    }
}

/// The menus at the right mouse button.
enum Menus {
    private static func add(_ command: Command, to menu: NSMenu, _ app: AppModel) {
        let line = menu.add(app.title(command), "context:\(command.textKey)") { app.run(command) }
        line.command = command
        dress(line, command, app)
    }

    /// Grey with its reason, a tick, and the key (P2).
    static func dress(_ line: MenuLine, _ command: Command, _ app: AppModel) {
        let obstacle = app.obstacle(command)
        line.isEnabled = obstacle == nil
        line.reason = obstacle.flatMap { $0.key.isEmpty ? nil : app.texts[$0] }
        if let isOn = app.isOn(command) { line.state = isOn ? .on : .off }
        line.show(app.keys[command])
    }

    static func emptySpace(_ app: AppModel) -> NSMenu {
        let menu = NSMenu()
        for command in [Command.newFolder, .newTextFile, .newMarkdownFile] { add(command, to: menu, app) }
        menu.addLine()
        add(.paste, to: menu, app)
        if !app.tab.isTrash {
            menu.addLine()
            for command in [Command.openIn, .newClaude] { add(command, to: menu, app) }
            menu.addLine()
            add(.flatten, to: menu, app)
            menu.addLine()
            menu.add(app.title(.getInfo), "context:cmd.getInfo") { app.getInfoOfFolder() }.show(app.keys[.getInfo])
        }
        return menu
    }

    static func items(_ app: AppModel) -> NSMenu {
        let menu = NSMenu()
        let isFolder = app.selectedFolder != nil
        func add(_ commands: Command...) {
            for command in commands { Self.add(command, to: menu, app) }
        }
        add(.open)
        if isFolder { add(.openNewTab, .openOtherPane) }
        let with = menu.add(app.title(.openWith), "context:cmd.openWith") {}
        if app.tab.zip == nil {
            with.submenu = openWith(app, "context")
        } else {
            // In a zip this menu has only what needs no file on the disk (US-37/AC7); Enter still opens an item.
            dress(with, .openWith, app)
            for case let line as MenuLine in menu.items where line.command == .open { line.isEnabled = false }
        }
        add(.quickLook, .getInfo)
        menu.addLine()
        if !app.tab.isTrash { add(.tags) }
        addCloud(to: menu, app)
        menu.addLine()
        add(.copyAcross, .moveAcross, .putOnBoat)
        menu.addLine()
        add(.rename, .duplicate, .cut, .copy, .paste, .copyPath, .zip)
        if app.tab.selected.contains(where: { $0.kind == .file && ZipPlace.isZip($0.name) }) { add(.unzip) }
        menu.addLine()
        if let folder = app.selectedFolder {
            add(.addPlace, .addFavorite)
            menu.addLine()
            add(.openIn)
            menu.add(app.title(.newClaude), "context:cmd.newClaude") { app.newClaude(in: folder) }.isEnabled = app.tab.zip == nil
            menu.addLine()
        }
        add(.share, .showInFinder)
        menu.addLine()
        for line in actions(app, "context") { menu.addItem(line) }
        menu.addLine()
        if app.selectionHasTrash { add(.trash) }
        add(.deleteNow)
        return menu
    }

    /// The actions of plugins for what is selected (US-48).
    static func actions(_ app: AppModel, _ place: String) -> [MenuLine] {
        app.pluginActions.map { shown in
            let line = MenuLine(shown.title, "\(place):\(shown.id)") { app.runAction(shown) }
            line.toolTip = shown.plugin
            line.show(app.keys[action: shown.id])
            return line
        }
    }

    /// What a cloud drive can do with the selected files. macOS can answer while the menu is open already.
    private static func addCloud(to menu: NSMenu, _ app: AppModel) {
        guard app.selectionIsInCloud else { return }
        // A selection where only some stay on this Mac can still be kept as a whole.
        let isKept = !app.tab.selection.isEmpty && app.tab.selected.allSatisfy { app.isKept(app.tab.path($0)) }
        for command in [isKept ? Command.stopKeeping : .keepOffline, .removeDownload] { add(command, to: menu, app) }
        follow { [weak menu] in
            _ = app.cloudFacts
            for case let line as MenuLine in menu?.items ?? [] {
                guard let command = line.command, [.keepOffline, .stopKeeping, .removeDownload].contains(command) else { continue }
                dress(line, command, app)
            }
        }
    }

    static func arrange(_ app: AppModel) -> NSMenu {
        let menu = NSMenu()
        let tab = app.tab
        for group in Grouping.allCases + app.pluginColumns(tab).map({ .plugin($0.part) }) {
            let line = menu.add(app.title(group), "arrange.\(group.rawValue)") { app.setGroup(group, of: tab) }
            line.state = tab.group == group ? .on : .off
            if let obstacle = app.obstacle(.arrangeBy) {
                line.isEnabled = false
                line.reason = app.texts[obstacle]
            }
            if group == .none { menu.addLine() }
        }
        return menu
    }

    /// The apps that can open the selected items, and "Other…".
    static func openWith(_ app: AppModel, _ place: String) -> NSMenu {
        let menu = NSMenu()
        let items = app.tab.selectedPaths
        func fill(_ programs: [Program]) {
            menu.removeAllItems()
            for (index, program) in programs.enumerated() {
                let line = menu.add(program.name, "\(place):app:\(program.name)") { for item in items { app.openFile(item, with: program.url) } }
                line.image = program.icon
                if index == 0, program.isBest { menu.addLine() }
            }
            menu.addLine()
            menu.add(app.texts["cmd.openWithOther"], "\(place):cmd.openWithOther") { app.mainWindow?.chooseApp(items) }.isEnabled = app.tab.zip == nil
        }
        fill([])
        if let first = items.first, app.tab.selected.first?.isOnlineOnly == false, app.tab.zip == nil {
            // Mostly the disk answers at once. When it does not, the apps come in the menu later.
            let answer = Program.Answer()
            let file = first.url
            let finding = Task.detached { await offMain { answer.give(Program.all(for: file)) } }
            if let programs = answer.wait() {
                fill(programs)
            } else {
                Task { fill(await finding.value) }
            }
        }
        return menu
    }

    /// What can be done with the load. "Here" is the folder of the active pane, so its name stands behind it.
    static func launch(_ app: AppModel, in place: String = "") -> NSMenu {
        let menu = NSMenu()
        for command in [Command.boatMove, .boatCopy, .boatZip, .boatToClaude, .boatAirDrop, .boatUnload] {
            if command == .boatUnload { menu.addLine() }
            let line = menu.add(app.title(command), "\(place)\(command.textKey)") { app.run(command) }
            dress(line, command, app)
            guard [.boatMove, .boatCopy, .boatZip].contains(command) else { continue }
            let title = NSMutableAttributedString(string: line.title + "  ", attributes: [.font: NSFont.menuFont(ofSize: 0)])
            title.append(
                NSAttributedString(
                    string: app.name(of: app.tab.holder),
                    attributes: [.font: NSFont.menuFont(ofSize: 0),   .foregroundColor: Theme.menuDim]))
            line.attributedTitle = title
        }
        return menu
    }

    /// The sessions with kept changes, the last one first.
    static func sessionsWithChanges(_ app: AppModel) -> NSMenu {
        let menu = NSMenu()
        for (index, session) in app.changes.book.sessions.enumerated() {
            menu.add(app.name(ofChanges: session), "chg.which:\(index + 1)") { app.openChanges(of: session) }
                .state = app.changes.session == session ? .on : .off
        }
        return menu
    }

    /// A row of the list of sessions (SC12).
    static func session(_ app: AppModel, _ session: Session) -> NSMenu {
        let menu = NSMenu()
        let root = app.root(session)
        let hasChanges = root.map(app.changes.book.sessions.contains) == true
        let line = menu.add(app.texts["cmd.changes"], "context:cmd.changes") { app.openChanges(of: root) }
        line.isEnabled = hasChanges
        line.reason = hasChanges ? nil : app.texts[app.noChanges]
        if app.allowedSessions.contains(session.key) {
            menu.add(app.texts["cmd.takeBackYes"], "context:cmd.takeBackYes") { app.takeBack(session.key) }
        }
        if session.ended != nil {
            menu.addLine()
            menu.add(app.texts["cmd.removeSession"], "context:cmd.removeSession") { app.remove(session) }
        }
        return menu
    }

    static func columns(_ app: AppModel, _ side: Side) -> NSMenu {
        let menu = NSMenu()
        let shown = app.panes[side]!.tab.columns
        for column in Column.allCases + app.plugins.columns.map({ .plugin($0.part) }) where column != .name {
            let line = menu.add(app.title(column), "col.\(column.rawValue)") { app.toggle(column, in: side) }
            line.state = shown.contains(column) ? .on : .off
        }
        return menu
    }

    static func order(_ app: AppModel, _ side: Side) -> NSMenu {
        let menu = NSMenu()
        for column in Column.allCases + app.pluginColumns(app.panes[side]!.tab).map({ .plugin($0.part) }) {
            let line = menu.add(app.title(column), "col.\(column.rawValue)") { app.sort(by: column, in: side) }
            line.state = app.panes[side]!.tab.order.column == column ? .on : .off
        }
        return menu
    }

    // MARK: Around the panes

    static func place(_ app: AppModel, _ place: SavedFolder, _ index: Int) -> NSMenu {
        let menu = NSMenu()
        menu.add(app.texts["cmd.remove.place"], "context:cmd.remove.place") { app.removePlace(place) }
        menu.addLine()
        menu.add(app.texts["cmd.earlier"], "context:cmd.earlier") { app.movePlace(place.id, before: index - 1) }
            .isEnabled = index > 0
        menu.add(app.texts["cmd.later"], "context:cmd.later") { app.movePlace(place.id, before: index + 2) }
            .isEnabled = index < app.places.count - 1
        return menu
    }

    static func line(_ app: AppModel, _ line: SideLine) -> NSMenu? {
        if let session = line.session { return Self.session(app, session) }
        if line.isTitle { return sections(app, line.section) }
        if line.isFinished {
            let menu = NSMenu()
            menu.add(app.texts["cmd.clearFinished"], "context:cmd.clearFinished") { app.clearFinished() }
            return menu
        }
        if let workspace = line.workspace { return Self.workspace(app, workspace, line.pin) }
        let menu = NSMenu()
        if let favorite = line.favorite {
            guard favorite.isOwn else {
                menu.add(app.texts["cmd.fromFinder"], "context:cmd.fromFinder") {}.isEnabled = false
                return menu
            }
            menu.add(app.texts["cmd.remove.favorite"], "context:cmd.remove.favorite") { app.removeFavorite(favorite) }
            menu.addLine()
            let index = app.favorites.firstIndex { $0.id == favorite.id } ?? 0
            menu.add(app.texts["cmd.earlier"], "context:cmd.earlier") { app.moveFavorite(favorite, -1) }.isEnabled = index > 0
            menu.add(app.texts["cmd.later"], "context:cmd.later") { app.moveFavorite(favorite, 1) }
                .isEnabled = index < app.favorites.count - 1
            return menu
        }
        if let disk = line.disk, disk.canEject {
            menu.add(app.texts["cmd.eject", ["disk": disk.name]], "context:cmd.eject") { app.eject(disk) }
            return menu
        }
        return sections(app, nil)
    }

    /// What a workspace can do, and first of all the item that was pointed at.
    static func workspace(_ app: AppModel, _ workspace: Workspace, _ pin: PinnedItem?) -> NSMenu {
        let menu = NSMenu()
        func add(_ command: Command, isOn: Bool = true, _ act: @escaping () -> Void) {
            menu.add(app.title(command), "context:\(command.textKey)", act).isEnabled = isOn
        }
        if let pin {
            let isMissing = app.missingPins.contains(pin.id)
            add(.open, isOn: !isMissing) { app.openPins([pin], of: workspace) }
            add(.editNote) { app.editNote(pin, of: workspace) }
            add(.unpin) { app.unpin(pin, from: workspace) }
            let index = workspace.items.firstIndex { $0.id == pin.id } ?? 0
            menu.addLine()
            add(.earlier, isOn: index > 0) { app.movePin(pin.id, of: workspace, before: index - 1) }
            add(.later, isOn: index < workspace.items.count - 1) { app.movePin(pin.id, of: workspace, before: index + 2) }
            return menu
        }
        add(.openAll, isOn: !workspace.items.isEmpty) { app.openAll(workspace) }
        menu.addLine()
        add(.pinSelected, isOn: !app.tab.selection.isEmpty) { app.pin(app.tab.selectedPaths, to: workspace) }
        add(.addUrl) { app.addUrl(to: workspace) }
        menu.addLine()
        add(.useFolders) { app.useFolders(workspace) }
        add(.renameWorkspace) { app.renameWorkspace(workspace) }
        add(.removeWorkspace) { app.removeWorkspace(workspace) }
        menu.addLine()
        let index = app.workspaces.firstIndex { $0.id == workspace.id } ?? 0
        add(.earlier, isOn: index > 0) { app.moveWorkspace(workspace.id, before: index - 1) }
        add(.later, isOn: index < app.workspaces.count - 1) { app.moveWorkspace(workspace.id, before: index + 2) }
        return menu
    }

    /// Hides or brings back the sections; on a title only the one that was pointed at (SC3).
    static func sections(_ app: AppModel, _ only: SideSection?) -> NSMenu {
        let menu = NSMenu()
        for section in only.map({ [$0] }) ?? app.allSections {
            let isHidden = app.window.hiddenSections.contains(section.rawValue)
            let key = isHidden ? "cmd.showSection" : "cmd.hideSection"
            menu.add(app.texts[key, ["section": app.title(section)]], "context:\(key)") {
                app.toggle(section)
            }
        }
        if only != nil {
            let hidden = app.allSections.filter { app.window.hiddenSections.contains($0.rawValue) }
            if !hidden.isEmpty { menu.addLine() }
            for section in hidden {
                menu.add(
                    app.texts["cmd.showSection", ["section": app.title(section)]],
                    "context:cmd.showSection") { app.toggle(section) }
            }
        }
        return menu
    }
}

extension AppModel {
    /// Whether macOS can move the selected items to a Trash (WRF-R27).
    var selectionHasTrash: Bool {
        guard !tab.isTrash, !tab.selection.isEmpty, let disk = tab.disk else { return true }
        return disk.trash != nil
    }
}

/// The menu bar. Every action has a line here (NAVIGATION 3).
final class MainMenu: NSObject, NSMenuDelegate {
    /// Keys without Cmd are only shown by the menu; the window acts on them.
    private nonisolated final class Bar: NSMenu {
        override func performKeyEquivalent(with event: NSEvent) -> Bool {
            event.modifierFlags.contains(.command) && super.performKeyEquivalent(with: event)
        }
    }

    private let app: AppModel
    private var lines: [MenuLine] = []
    private var openWith = NSMenu()
    private var columns = NSMenu()
    private var order = NSMenu()
    private var sections = NSMenu()
    private var launch = NSMenu()
    private var arrange = NSMenu()
    /// The actions of plugins stand after Share, as in the right-click menu.
    private var file: NSMenu?
    private var actions: [NSMenuItem] = []

    private static let file: [[Command]] = [
        [.newTab, .newFolder, .newTextFile, .newMarkdownFile],
        [.open, .openWith, .openNewTab, .openOtherPane, .showInFinder, .quickLook, .getInfo],
        [.rename, .duplicate, .copyAcross, .moveAcross, .tags, .zip, .unzip],
        [.keepOffline, .stopKeeping, .removeDownload],
        [.putOnBoat, .launch],
        [.addPlace, .addFavorite, .share],
        [.trash, .deleteNow, .emptyTrash],
        [.eject, .closeTab, .closeWindow],
    ]
    private static let edit: [[Command]] = [
        [.undo], [.cut, .copy, .paste, .copyPath, .selectAll, .selectSame], [.oneBar, .findInFiles],
    ]
    private static let view: [[Command]] = [
        [.viewIcons, .viewList, .viewColumns],
        [.compare, .makeSame], [.lensSize, .lensAge, .lensGit],
        [.hiddenFiles, .folderSizes, .flatten, .columns, .sortBy, .reverseSort, .arrangeBy],
        [.sidebar, .sections, .placesRow, .secondPane, .paneFollows, .thirdPart, .equalPanes, .widerPane, .narrowerPane], [.queue],
    ]
    private static let go: [[Command]] = [
        [.back, .forward, .up], [.goToFolder, .goTrash, .recentMoves, .changes],
        [.switchPane, .nextArea, .previousArea, .nextTab, .previousTab],
        [.removePlace, .removeFavorite, .earlier, .later],
        Command.toWorkspace, [.saveWorkspace, .openAll, .pinSelected, .addUrl, .useFolders, .renameWorkspace, .removeWorkspace], [.editNote, .unpin],
    ]

    private static let terminal: [[Command]] = [
        [.lowerArea], [.newTerminal, .newClaude, .newPreviewTab, .newInfoTab, .newSessionHere, .continueClaude], [.split, .closeHalf, .stayHere, .renameTab], [.openIn],
    ]

    init(_ app: AppModel) {
        self.app = app
        super.init()
        let bar = Bar()
        // The titles that every Mac app has; they are no part of the texts of Werf.
        add("Werf", to: bar) { menu in
            system("About Werf", #selector(NSApplication.orderFrontStandardAboutPanel(_:)), "", menu)
            menu.addLine()
            command(.settings, menu)
            menu.addLine()
            system("Hide Werf", #selector(NSApplication.hide(_:)), "h", menu)
            system("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", menu, [.command, .option])
            system("Show All", #selector(NSApplication.unhideAllApplications(_:)), "", menu)
            menu.addLine()
            system("Quit Werf", #selector(NSApplication.terminate(_:)), "q", menu)
        }
        for (title, groups) in [("File", Self.file), ("Edit", Self.edit), ("View", Self.view), ("Go", Self.go), (app.texts["menu.terminal"], Self.terminal)] {
            add(title, to: bar) { menu in
                for group in groups {
                    menu.addLine()
                    for command in group { self.command(command, menu) }
                }
                if groups == Self.file { file = menu }
            }
        }
        add("Window", to: bar) { menu in
            system("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m", menu)
            system("Zoom", #selector(NSWindow.performZoom(_:)), "", menu)
            system("Enter Full Screen", #selector(NSWindow.toggleFullScreen(_:)), "f", menu, [.command, .control])
            NSApp.windowsMenu = menu
        }
        add("Help", to: bar) { menu in
            command(.guide, menu)
            menu.addLine()
            command(.shareLog, menu)
            NSApp.helpMenu = menu
        }
        NSApp.mainMenu = bar
        follow { [weak self] in self?.update() }
    }

    private func add(_ title: String, to bar: NSMenu, _ fill: (NSMenu) -> Void) {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu = NSMenu(title: title)
        menu.autoenablesItems = false
        menu.delegate = self
        fill(menu)
        item.submenu = menu
        bar.addItem(item)
    }

    private func system(_ title: String, _ action: Selector, _ key: String, _ menu: NSMenu, _ flags: NSEvent.ModifierFlags = .command) {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = flags
        menu.addItem(item)
    }

    private func command(_ command: Command, _ menu: NSMenu) {
        let line = menu.add(app.title(command), "menu:\(command.textKey)") { [app] in app.choose(command) }
        line.command = command
        switch command {
        case .openWith: line.submenu = openWith
        case .columns: line.submenu = columns
        case .sortBy: line.submenu = order
        case .sections: line.submenu = sections
        case .launch: line.submenu = launch
        case .arrangeBy: line.submenu = arrange
        default: break
        }
        for menu in [openWith, columns, order, sections, launch, arrange] { menu.delegate = self }
        lines.append(line)
    }

    private func update() {
        for line in lines {
            guard let command = line.command else { continue }
            let title = app.title(command)
            if line.title != title { line.title = title }
            Menus.dress(line, command, app)
            if Command.ofText.contains(command), app.isEditingText { line.isEnabled = true }
            if app.isInPreview, [.copy, .selectAll].contains(command) { line.isEnabled = true }
            if command.workspace != nil { line.isHidden = app.obstacle(command) != nil }
            if command == .trash { line.isHidden = !app.selectionHasTrash }
        }
        fill(columns, Menus.columns(app, app.active), "menu")
        fill(order, Menus.order(app, app.active), "menu")
        fill(sections, Menus.sections(app, nil), "menu")
        fill(launch, Menus.launch(app, in: "menu:"), "menu")
        fill(arrange, Menus.arrange(app), "menu")
        updateActions()
    }

    private func updateActions() {
        guard let file, let share = file.items.firstIndex(where: { ($0 as? MenuLine)?.command == .share }) else { return }
        for old in actions { file.removeItem(old) }
        let lines = Menus.actions(app, "menu")
        actions = lines.isEmpty ? [] : [.separator()] + lines
        for (index, line) in actions.enumerated() { file.insertItem(line, at: share + 1 + index) }
    }

    private func fill(_ menu: NSMenu, _ from: NSMenu, _ place: String) {
        menu.removeAllItems()
        menu.autoenablesItems = false
        for item in from.items {
            from.removeItem(item)
            item.setAccessibilityIdentifier(item.accessibilityIdentifier().replacing("context:", with: "\(place):"))
            menu.addItem(item)
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        if menu === openWith { return fill(openWith, Menus.openWith(app, "menu"), "menu") }
        if menu === columns || menu === order || menu === sections || menu === launch || menu === arrange { return }
        update()
    }
}

extension Command {
    /// What the text that is typed takes for itself (P7).
    static let ofText: [Command] = [.undo, .cut, .copy, .paste, .selectAll]

    var textAction: Selector? {
        switch self {
        case .undo: Selector(("undo:"))
        case .cut: #selector(NSText.cut(_:))
        case .copy: #selector(NSText.copy(_:))
        case .paste: #selector(NSText.paste(_:))
        case .selectAll: #selector(NSResponder.selectAll(_:))
        default: nil
        }
    }
}

extension AppModel {
    /// The text of a preview can be selected, but nothing is typed there.
    var isEditingText: Bool {
        guard let text = NSApp.keyWindow?.firstResponder as? NSText else { return false }
        return !(text is ReadText)
    }

    /// Whether the keyboard is in a preview, so that copying is for its text.
    var isInPreview: Bool { area.half.map { lower.halves[$0].tab?.kind == .preview } == true }

    /// A line of the menu bar was chosen.
    func choose(_ command: Command) {
        if let action = command.textAction, isEditingText {
            NSApp.sendAction(action, to: nil, from: nil)
            return
        }
        if isInPreview {
            if command == .copy { mainWindow?.copyPreviewText() }
            if command == .selectAll { mainWindow?.selectPreviewText() }
            if [.copy, .selectAll, .cut, .paste].contains(command) { return }
        }
        if command == .closeTab || command == .closeWindow, let key = NSApp.keyWindow, key !== mainWindow, key.isVisible {
            return key.performClose(nil)
        }
        if command != .settings, mainWindow?.isVisible == false { mainWindow?.show() }
        run(command)
    }
}

/// An app that can open an item.
nonisolated struct Program: @unchecked Sendable {
    var url: URL
    var name: String
    /// Made on another thread and only used on the main one after that.
    var icon: NSImage
    var isBest: Bool

    /// The best app first.
    static func all(for file: URL) -> [Program] {
        let best = NSWorkspace.shared.urlForApplication(toOpen: file)
        var seen: Set<String> = []
        let all = [best].compactMap { $0 } + NSWorkspace.shared.urlsForApplications(toOpen: file)
        return all.filter { seen.insert($0.path).inserted }.map { url in
            let icon = NSWorkspace.shared.icon(forFile: url.path)
            icon.size = NSSize(width: 16, height: 16)
            return Program(
                url: url, name: FileManager.default.displayName(atPath: url.path).replacing(/\.app$/, with: ""), icon: icon,
                isBest: url == best)
        }
    }

    /// An answer that is waited for only a moment.
    final class Answer: Sendable {
        private let programs = Mutex<[Program]?>(nil)
        private let isThere = DispatchSemaphore(value: 0)

        func give(_ new: [Program]) -> [Program] {
            programs.withLock { $0 = new }
            isThere.signal()
            return new
        }

        func wait() -> [Program]? {
            isThere.wait(timeout: .now() + 0.3) == .success ? programs.withLock { $0 } : nil
        }
    }
}
