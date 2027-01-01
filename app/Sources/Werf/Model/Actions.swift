import AppKit
import WerfCore
import WerfSystem

/// A command as a menu or the one bar offers it. Some have a part of their own, such as a column.
struct BarCommand: Equatable {
    enum Part: Equatable {
        case column(Column)
        case order(Column)
        case section(SideSection)
        case group(Grouping)
        case action(ShownPart)
    }
    /// Nothing for an action of a plugin.
    var command: Command?
    var part: Part?
    var title: String
    var key: String?
    /// Why it cannot be done now; `isOff` without a reason is just grey.
    var reason: Message?
    var isOff = false
}

extension AppModel {
    // MARK: What can be done now (P2)

    /// Nothing when the command can run, else the reason, which may be without words.
    func obstacle(_ command: Command) -> Message? {
        let tab = tab
        let none = Message("")
        let isTrash = tab.isTrash
        // A zip is no place on the disk: what needs one, or would change the zip, is refused (US-37/AC7).
        if tab.zip != nil, Self.notInZip.contains(command) { return Message("zip.readOnly") }
        switch command {
        case .compare: return compareObstacle
        case .makeSame: return compareObstacle
        case .zip:
            if isTrash { return Message("trash.noNew") }
            return tab.selection.isEmpty ? Message("msg.selectFirst") : nil
        case .unzip:
            if isTrash { return Message("trash.noNew") }
            if tab.selection.isEmpty { return Message("msg.selectFirst") }
            return tab.selected.allSatisfy { $0.kind == .file && ZipPlace.isZip($0.name) } ? nil : none
        case .open, .quickLook, .selectSame, .copyAcross, .copyAcross2, .moveAcross, .moveAcross2, .cut, .copy, .copyPath, .share,
            .showInFinder, .deleteNow, .openWith:
            return tab.selection.isEmpty ? Message("msg.selectFirst") : nil
        case .rename:
            if isTrash { return Message("trash.noNew") }
            return tab.selection.count == 1 ? nil : Message(tab.selection.isEmpty ? "msg.selectFirst" : "msg.oneToRename")
        case .duplicate, .trash:
            if isTrash { return Message("trash.noNew") }
            return tab.selection.isEmpty ? Message("msg.selectFirst") : nil
        case .newFolder, .newTextFile, .newMarkdownFile:
            if isTrash { return Message("trash.noNew") }
            // A new folder would not be in the list, and a new file could stand anywhere between the others.
            return tab.isFlat ? Message("flat.noNew") : nil
        case .flatten: return tab.isFlat ? nil : flatObstacle
        case .paste:
            if isTrash { return Message("trash.noNew") }
            return Clipboard.files().isEmpty && Clipboard.zipItems() == nil ? Message("msg.nothingToPaste") : nil
        case .openNewTab, .openOtherPane, .addPlace, .addFavorite:
            if tab.selection.isEmpty { return Message("msg.selectFirst") }
            return selectedFolder == nil ? Message("places.onlyFolders") : nil
        case .undo: return undoTitle == nil && runs.isEmpty ? Message("msg.undoNothing") : nil
        case .back: return tab.history.back.isEmpty ? Message("msg.noBack") : nil
        case .forward: return tab.history.forward.isEmpty ? Message("msg.noForward") : nil
        case .up: return isTrash || tab.folder.isRoot ? none : nil
        case .emptyTrash:
            if trash.canEmpty { return nil }
            return Message(
                trash.reading == .counting ? "trash.counting" : trash.reading == .unreadable ? "trash.unreadable" : "trash.empty")
        case .eject: return diskToEject == nil ? none : nil
        case .equalPanes, .widerPane, .narrowerPane, .switchPane: return window.showsSecondPane ? nil : none
        case .nextTab, .previousTab:
            return (area.half.map { lower.halves.indices.contains($0) ? lower.halves[$0].tabs.count : 0 } ?? pane.tabs.count) > 1 ? nil : none
        case .removePlace: return placeInHand == nil ? none : nil
        case .removeFavorite: return favoriteInHand == nil ? none : nil
        case .earlier, .later: return placeInHand == nil && favoriteInHand == nil && workspaceInHand == nil ? none : nil
        case .putOnBoat: return tab.selection.isEmpty ? Message("msg.selectFirst") : nil
        case .openIn: return isTrash ? none : nil
        case .split: return lower.halves.count > 1 ? none : nil
        case .closeHalf: return lower.halves.count < 2 ? none : nil
        case .stayHere: return terminalInHand == nil ? none : nil
        case .renameTab: return lowerTabInHand?.kind.hasProgram == true ? nil : none
        case .continueClaude: return claudeTab.map(\.isLive) == false ? nil : none
        case .boatMove, .boatCopy, .boatZip:
            if boat.items.isEmpty { return Message("boat.empty") }
            if tab.zip != nil { return Message("zip.readOnly") }
            return command == .boatZip && isTrash ? Message("trash.noNew") : nil
        case .launch, .boatToClaude, .boatAirDrop, .boatUnload:
            return boat.items.isEmpty ? Message("boat.empty") : nil
        case .changes: return changes.book.sessions.isEmpty ? noChanges : nil
        case .getInfo: return isTrash && tab.selection.isEmpty ? Message("msg.selectFirst") : nil
        case .arrangeBy: return tab.view == .columns ? Message("arrange.notColumns") : nil
        case .keepOffline: return cloudObstacle(.keep)
        case .removeDownload: return cloudObstacle(.remove)
        case .stopKeeping: return tab.selected.contains { isKept(tab.path($0)) } ? nil : none
        case .tags:
            if isTrash { return Message("trash.noNew") }
            return tab.selection.isEmpty ? Message("msg.selectFirst") : nil
        case .saveWorkspace, .openAll, .useFolders, .addUrl, .pinSelected, .renameWorkspace, .removeWorkspace, .editNote, .unpin:
            return workspaceObstacle(command)
        case _ where command.workspace != nil: return workspaces.indices.contains(command.workspace!) ? nil : none
        default: return nil
        }
    }

    /// What cannot be done with the inside of a zip.
    private static let notInZip: Set<Command> = [
        .openWith, .openNewTab, .openOtherPane, .showInFinder, .rename, .duplicate, .moveAcross, .moveAcross2, .addPlace, .addFavorite,
        .share, .trash, .deleteNow, .cut, .paste, .newFolder, .newTextFile, .newMarkdownFile, .putOnBoat, .keepOffline, .stopKeeping,
        .removeDownload, .tags, .pinSelected, .zip, .unzip,
    ]

    /// The name of a command, with what it is about.
    func title(_ command: Command) -> String {
        switch command {
        case .undo: undoTitle.map { texts["cmd.undo", ["action": $0]] } ?? texts["cmd.undoNone"]
        case .eject:
            texts["cmd.eject", ["disk": diskToEject?.name ?? ""]].trimmingCharacters(in: .whitespaces)
        case .openIn: texts["cmd.openIn", ["app": preferences.terminalApp]]
        case _ where command.workspace.map(workspaces.indices.contains) == true: ItemName.visible(workspaces[command.workspace!].name)
        default: texts[command.textKey]
        }
    }

    func isOn(_ command: Command) -> Bool? {
        switch command {
        case .hiddenFiles: window.showsHidden
        case .folderSizes: preferences.folderSizes
        case .sidebar: window.showsSidebar
        case .placesRow: window.showsPlaces
        case .secondPane: window.showsSecondPane
        case .flatten: tab.isFlat
        case .paneFollows: leading != nil
        case .lowerArea: lower.area.isShown
        case .stayHere: terminalInHand?.stays ?? false
        case .thirdPart: lower.area.isShown && lower.halves.count == LowerArea.mostHalves
        case .viewIcons: tab.view == .icons
        case .viewList: tab.view == .list
        case .viewColumns: tab.view == .columns
        case .compare: comparing != nil
        case .lensSize: lens == LensState(name: .size, stays: true)
        case .lensAge: lens == LensState(name: .age, stays: true)
        case .lensGit: lens == LensState(name: .git, stays: true)
        default: nil
        }
    }

    /// The only selected item, when it is a folder.
    var selectedFolder: ItemPath? {
        let selected = tab.selected
        guard selected.count == 1, let one = selected.first else { return nil }
        let path = tab.path(one)
        return one.standsAbove || one.kind == .link && leadsToFolder(path) ? path : nil
    }

    /// Whether a selected link leads to a folder. The disk is asked once, and the answer comes later.
    private func leadsToFolder(_ link: ItemPath) -> Bool {
        if let known = linkedFolders[link] { return known }
        let files = files
        let asked = asked
        lanes["link"].run {
            await offMain {
                // A link into a folder that macOS asks about is not followed before it is opened.
                !asked.mayFollow(link) || files.isFolder(link)
            }
        } then: { [weak self] in self?.linkedFolders[link] = $0 }
        return false
    }

    // MARK: The one bar

    func commands(matching text: String) -> [BarCommand] {
        var all: [BarCommand] = []
        // A workspace has a line of its own in the bar.
        for command in Command.allCases where !command.isSecondKey && command.workspace == nil {
            func add(_ title: String, _ part: BarCommand.Part?) {
                guard WordMatch.matches(text, title) else { return }
                let reason = obstacle(command)
                all.append(
                    BarCommand(
                        command: command, part: part, title: title, key: part == nil ? keys[command]?.symbols : nil,
                        reason: reason?.key.isEmpty == true ? nil : reason, isOff: reason != nil))
            }
            let title = title(command)
            switch command {
            case .columns:
                for column in Column.allCases + plugins.columns.map({ .plugin($0.part) }) where column != .name {
                    add("\(title): \(self.title(column))", .column(column))
                }
            case .sortBy:
                for column in Column.allCases + pluginColumns(tab).map({ .plugin($0.part) }) { add("\(title): \(self.title(column))", .order(column)) }
            case .arrangeBy:
                for group in Grouping.allCases + pluginColumns(tab).map({ .plugin($0.part) }) { add("\(title): \(self.title(group))", .group(group)) }
            case .sections:
                for section in allSections {
                    let isHidden = window.hiddenSections.contains(section.rawValue)
                    let name = texts[isHidden ? "cmd.showSection" : "cmd.hideSection", ["section": self.title(section)]]
                    add("\(title): \(name)", .section(section))
                }
            default: add(title, nil)
            }
        }
        for shown in pluginActions where WordMatch.matches(text, shown.title) {
            all.append(BarCommand(part: .action(shown), title: shown.title, key: keys[action: shown.id]?.symbols))
        }
        // What the user typed in full comes first.
        let typed = TextKey.plain(text)
        return all.filter { TextKey.plain($0.title) == typed } + all.filter { TextKey.plain($0.title) != typed }
    }

    func run(_ command: BarCommand) {
        switch command.part {
        case .column(let column): toggle(column)
        case .order(let column): sort(by: column)
        case .section(let section): toggle(section)
        case .group(let group): if obstacle(.arrangeBy) == nil { setGroup(group, of: tab) }
        case .action(let shown): runAction(shown)
        case nil: if let command = command.command { run(command) }
        }
    }

    // MARK: Running a command

    func run(_ command: Command) {
        if let obstacle = obstacle(command) {
            if !obstacle.key.isEmpty { say(obstacle) }
            return
        }
        switch command {
        case .newTab: area.half == nil ? openTab(tab.folder, in: active) : newTerminal()
        case .newFolder: makeNew(.makeFolder, "name.newFolder")
        case .newTextFile: makeNew(.makeFile, "name.newText")
        case .newMarkdownFile: makeNew(.makeFile, "name.newMarkdown")
        case .open: openSelection()
        case .openWith: mainWindow?.showOpenWith()
        case .openNewTab: if let folder = selectedFolder { openTab(folder, in: active) }
        case .openOtherPane: if let folder = selectedFolder { openInOtherPane(folder) }
        case .showInFinder: world.reveal(tab.selectedPaths)
        case .quickLook: toggleLook()
        case .rename: startRename()
        case .duplicate: duplicate()
        case .copyAcross, .copyAcross2: across(.copy)
        case .moveAcross, .moveAcross2: across(.move)
        case .addPlace: if let folder = selectedFolder { Task { await addPlace(folder) } }
        case .addFavorite: if let folder = selectedFolder { Task { await addFavorite(folder) } }
        case .share: mainWindow?.showShare(tab.selectedPaths)
        case .trash: moveToTrash(tab.selectedPaths)
        case .deleteNow: askToDelete()
        case .emptyTrash: askToEmptyTrash()
        case .eject: if let disk = diskToEject { eject(disk) }
        case .closeTab: if let one = lowerTabInHand { closeLowerTab(one) } else { closeTab() }
        case .closeWindow: mainWindow?.hide()
        case .undo: undo()
        case .cut: copyToClipboard(isCut: true)
        case .copy: copyToClipboard(isCut: false)
        case .paste: paste()
        case .copyPath: copyPaths()
        case .selectAll: selectAll()
        case .selectSame: selectSame()
        case .oneBar: openBar()
        case .findInFiles: openBar(tab.filter)
        case .goToFolder: openBar("/")
        case .hiddenFiles: toggleHidden()
        case .folderSizes: toggleFolderSizes()
        case .columns, .sortBy, .sections: mainWindow?.showMenu(command)
        case .reverseSort: reverseOrder()
        case .sidebar: toggle(\.showsSidebar, .sidebar)
        case .placesRow: toggle(\.showsPlaces, .places)
        case .secondPane: toggleSecondPane()
        case .flatten: toggleFlat()
        case .paneFollows: toggleFollow()
        case .equalPanes:
            window.layout.leftShare = 0.5
            windowChanged()
        case .widerPane: widen(0.05)
        case .narrowerPane: widen(-0.05)
        case .queue: togglePanel(.queue)
        case .back: goBack()
        case .forward: goForward()
        case .up: goUp()
        case .goTrash: go(to: .trashList)
        case .recentMoves: if panel == .moves { closePanel() } else { openMoves() }
        case .switchPane: activate(active.other)
        case .nextArea: goToArea(1)
        case .previousArea: goToArea(-1)
        case .nextTab: area.half == nil ? nextTab(1) : nextLowerTab(1)
        case .previousTab: area.half == nil ? nextTab(-1) : nextLowerTab(-1)
        case .removePlace: if let place = placeInHand { removePlace(place) }
        case .removeFavorite: if let favorite = favoriteInHand { removeFavorite(favorite) }
        case .earlier: moveInHand(-1)
        case .later: moveInHand(1)
        case .settings: mainWindow?.showSettings()
        case .guide: world.openLink(URL(string: "https://github.com/barrynauta/werf/blob/main/docs/GUIDE.md")!)
        case .shareLog: mainWindow?.showShareLog()
        case .putOnBoat: putOnBoat(tab.selectedPaths)
        case .openIn: openInTerminal(tab.zip == nil ? selectedFolder ?? tab.folder : tab.holder)
        case .lowerArea: toggleLower()
        case .newTerminal: newTerminal()
        case .newClaude, .newSessionHere: newClaude()
        case .split: splitLower()
        case .closeHalf: closeHalf(lower.activeHalf)
        case .stayHere: if let one = terminalInHand { toggleStay(one) }
        case .renameTab: if let one = lowerTabInHand { startRenaming(one) }
        case .continueClaude: if let one = claudeTab { continueClaude(one) }
        case .launch: mainWindow?.showMenu(command)
        case .boatMove: launch(.move)
        case .boatCopy: launch(.copy)
        case .boatZip: launch(.zip)
        case .compare: compareFolders()
        case .makeSame: makeSame()
        case .zip: makeZip(tab.selectedPaths, in: tab.folder)
        case .unzip: unzip()
        case .lensSize: toggleLens(.size)
        case .lensAge: toggleLens(.age)
        case .lensGit: toggleLens(.git)
        case .boatToClaude: launch(.claude)
        case .boatAirDrop: launch(.airDrop)
        case .boatUnload: emptyBoat()
        case .changes: if panel == .changes { closePanel() } else { openChanges() }
        case .thirdPart: toggleThird()
        case .getInfo: getInfo()
        case .viewIcons: setView(.icons, of: tab)
        case .viewList: setView(.list, of: tab)
        case .viewColumns: setView(.columns, of: tab)
        case .arrangeBy: mainWindow?.showMenu(command)
        case .keepOffline: keepOffline()
        case .stopKeeping: stopKeeping()
        case .removeDownload: removeDownload()
        case .tags: openTags()
        case .newPreviewTab: openLowerTab(.preview, takesKeyboard: true)
        case .newInfoTab: openLowerTab(.info, takesKeyboard: true)
        case .saveWorkspace: saveWorkspace()
        case .openAll: if let one = workspaceInHand { openAll(one) }
        case .workspace1, .workspace2, .workspace3, .workspace4, .workspace5, .workspace6, .workspace7, .workspace8, .workspace9:
            if let place = command.workspace, workspaces.indices.contains(place) { open(workspaces[place]) }
        case .useFolders: if let one = workspaceInHand { useFolders(one) }
        case .addUrl: if let one = workspaceInHand { addUrl(to: one) }
        case .pinSelected: if let one = workspaceInHand { pin(tab.selectedPaths, to: one) }
        case .renameWorkspace: if let one = workspaceInHand { renameWorkspace(one) }
        case .removeWorkspace: if let one = workspaceInHand { removeWorkspace(one) }
        case .editNote: if let one = workspaceInHand, let pin = pinInHand { editNote(pin, of: one) }
        case .unpin: if let one = workspaceInHand, let pin = pinInHand { unpin(pin, from: one) }
        }
    }

    /// The terminal that "Stay in This Folder" is about.
    var terminalInHand: TermTab? {
        guard lower.area.isShown else { return nil }
        let tab = lowerTabInHand ?? lower.half.tab
        return tab?.kind == .terminal ? tab : nil
    }

    /// The external terminal of the settings; when it is not installed another one is offered.
    func openInTerminal(_ folder: ItemPath) {
        let app = preferences.terminalApp
        Task { [weak self] in
            guard let self else { return }
            if await world.open(folder, in: app) { return }
            let other = world.terminals().first { $0 != app }
            notice(
                Message("low.appMissing", ["app": app]), about: "terminalApp",
                buttons: other.map { other in
                    [
                        Notice.Button("low.useOther", ["app": other]) { [weak self] in
                            self?.closeNotice($0)
                            Task { _ = await self?.world.open(folder, in: other) }
                        }
                    ]
                } ?? [])
        }
    }

    private func toggle(_ area: WritableKeyPath<WindowState, Bool>, _ part: Area) {
        window[keyPath: area].toggle()
        if !window[keyPath: area], self.area == part || part == .sidebar && [.boat, .trash].contains(self.area) { self.area = Area(active) }
        windowChanged()
    }

    private func widen(_ step: Double) {
        let share = window.layout.leftShare + (active == .left ? step : -step)
        window.layout.dragDivider(toLeftWidth: share * 1000, both: 1000)
        windowChanged()
    }

    // MARK: Opening

    func openSelection() {
        let selected = tab.selected
        if selected.count == 1 { return open(selected[0]) }
        for entry in selected where !entry.standsAbove { open(entry) }
    }

    func open(_ entry: FolderEntry) {
        let path = tab.path(entry)
        if entry.standsAbove || opensInWerf(entry) && tab.zip == nil { return go(to: path) }
        // An item in a zip is no file yet that a program could open (US-37/AC30).
        if tab.zip != nil { return openLook() }
        guard entry.kind == .link else { return openFile(path) }
        let files = files
        let side = active
        Task { if await offMain({ files.isFolder(path) }) { go(to: path, in: side) } else { openFile(path) } }
    }

    func openFile(_ path: ItemPath, with app: URL? = nil) {
        Task {
            let isApp = app == nil && path.name.lowercased().hasSuffix(".app")
            let isOpen = isApp ? await world.startApp(path) : await world.open(path, with: app)
            if !isOpen { notice("msg.noProgram", ["name": ItemName.visible(path.name)]) }
        }
    }

    func openInOtherPane(_ folder: ItemPath) {
        let side = active.other
        if !window.showsSecondPane, side == .right { toggleSecondPane() }
        openTab(folder, in: side)
    }

    // MARK: Copying and moving

    /// F5 and F6 (WRF-R05).
    func across(_ action: Request.Action) {
        guard mayStart() else { return }
        let target = otherPane.tab
        let items = tab.selectedPaths
        if target.zip != nil { return say("zip.readOnly") }
        if let zip = tab.zip {
            Task { await takeOut(items, of: zip, to: target.folder, isShown: window.showsSecondPane) }
            return
        }
        if target.isTrash {
            return action == .move ? moveToTrash(items) : say("trash.noNew")
        }
        transfer(items, action, to: target.folder, isShown: window.showsSecondPane)
    }

    private func transfer(_ items: [ItemPath], _ action: Request.Action, to folder: ItemPath, isShown: Bool) {
        let isMove = action == .move
        let names = items.map(\.name)
        let note = RunNote(
            action: isMove ? "action.move" : "action.copy", kind: isMove ? .move : .copy, names: names, folder: folder,
            done: Message(isMove ? "msg.moved" : "msg.copied", ["what": texts.what(names), "folder": name(of: folder)]))
        Task { await perform(Request(action, items, to: folder, targetShown: isShown), note) }
    }

    /// What a drop does, as the planner decides it: a move on the same disk, unless a key or the
    /// sender says otherwise (WRF-R06, WRF-R91).
    func isMove(_ items: [ItemPath], to folder: ItemPath, key: Request.Key, from: Request.Sender) -> Bool {
        if from == .other || key == .option { return false }
        if key == .command { return true }
        guard let first = items.first, let one = diskID(first.parent), let other = diskID(folder) else { return false }
        return one == other
    }

    /// The disk of a folder by what is known already, for the pointer of a drag.
    private func diskID(_ folder: ItemPath) -> String? {
        if let tab = allTabs.first(where: { $0.folder == folder }), let facts = tab.disk { return facts.id }
        return disk(of: folder).map { diskFacts[$0.mount]?.id ?? $0.mount.absolute }
    }

    /// The same, from the disks themselves, for the drop.
    private func isMoveNow(_ items: [ItemPath], to folder: ItemPath, key: Request.Key, from: Request.Sender) async -> Bool {
        guard from != .other, key == .none, let first = items.first else { return isMove(items, to: folder, key: key, from: from) }
        let files = files
        return await offMain {
            guard let one = try? files.volume(first.parent).id, let other = try? files.volume(folder).id else { return false }
            return one == other
        }
    }

    func drop(
        _ items: [ItemPath], on folder: ItemPath, key: Request.Key = .none, from: Request.Sender = .werf,
        app: String? = nil, delivery: WerfCore.OperationQueue.Delivery? = nil
    ) async {
        if isInZip(folder) { return say("zip.readOnly") }
        if let zip = items.first.flatMap(zip(of:)) { return await takeOut(items, of: zip, to: folder) }
        if folder == .trashList {
            guard mayStart() else { return }
            if from == .other { return say("trash.noNew") }
            return await trash(items)
        }
        let isMove = await isMoveNow(items, to: folder, key: key, from: from)
        let names = items.map(\.name)
        let note = RunNote(
            action: isMove ? "action.move" : "action.copy", kind: isMove ? .move : .copy, names: names, folder: folder,
            done: Message(isMove ? "msg.moved" : "msg.copied", ["what": texts.what(names), "folder": name(of: folder)]),
            delivery: delivery)
        var request = Request(.drop, items, to: folder, key: key, from: from)
        request.app = app
        await perform(request, note)
    }

    func moveToTrash(_ items: [ItemPath]) {
        guard mayStart() else { return }
        Task { await trash(items) }
    }

    private func trash(_ items: [ItemPath]) async {
        let names = items.map(\.name)
        let note = RunNote(
            action: "action.trash", kind: .trash, names: names,
            done: Message("msg.trashed", ["what": texts.what(names)]))
        await perform(Request(.trash, items), note)
    }

    func duplicate() {
        guard mayStart() else { return }
        let items = tab.selectedPaths
        let note = RunNote(
            action: "action.duplicate", kind: .duplicate, names: items.map(\.name), folder: tab.folder, selects: true)
        Task { await perform(Request(.duplicate, items), note) }
    }

    func askToDelete() {
        guard mayStart() else { return }
        let items = tab.selectedPaths
        guard let first = items.first else { return }
        let count = items.count
        let titleKey = texts.key("delete.title", count)
        let hasTrash = selectionHasTrash
        let isInTrash = tab.isTrash
        let bodyKey = hasTrash || isInTrash ? texts.key("delete.body", count) : "delete.bodyNoTrash"
        let body = texts[bodyKey, ["disk": diskName(first.parent)]]
        ask(
            Question(
                title: texts[titleKey, ["name": ItemName.visible(first.name), "n": texts.number(count)]], titleKey: titleKey,
                lines: [(bodyKey, body)], go: "delete.go"),
            then: { [weak self] in
                guard let self else { return }
                let note = RunNote(action: "", kind: .deleteNow, names: items.map(\.name))
                Task { await self.perform(Request(.deleteNow, items, confirm: true), note) }
            })
    }

    // MARK: New items and names (WRF-R67)

    private func makeNew(_ action: Request.Action, _ name: String) {
        guard mayStart() else { return }
        let folder = tab.folder
        var request = Request(action, to: folder, name: texts[name])
        request.isSuggestion = true
        let note = RunNote(
            action: "action.new", kind: action == .makeFolder ? .makeFolder : .makeFile, names: [texts[name]],
            folder: folder, isNewItem: true)
        Task { await perform(request, note) }
    }

    func startRename() {
        let tab = tab
        guard let id = tab.selection.first, tab.selection.count == 1, !tab.isTrash else { return }
        tab.reveal = id
        tab.renaming = .init(id: id)
    }

    /// Answers whether the name was taken over, or else keeps the field open with the reason.
    func rename(_ id: String, to name: String, in tab: TabModel) {
        guard let entry = tab.rows.first(where: { $0.id == id }) else { return tab.renaming = nil }
        func refuse(_ key: String) { tab.renaming?.refused = Message(key, ["name": ItemName.visible(name)]) }
        if name.utf8.elementsEqual(entry.name.utf8) { return tab.renaming = nil }
        if name.trimmingCharacters(in: .whitespaces).isEmpty { return refuse("name.empty") }
        if name.utf8.contains(UInt8(ascii: "/")) { return refuse("name.slash") }
        if name == "." || name == ".." { return refuse("name.dots") }
        if name.utf8.count > 255 { return refuse("name.long") }
        guard mayStart() else { return tab.renaming = nil }
        let path = tab.path(entry)
        let planner = planner
        let note = RunNote(
            action: "action.rename", kind: .rename, names: [name], folder: tab.folder,
            done: Message("msg.renamed", ["name": ItemName.visible(name)]), selects: true)
        Task {
            do {
                // The planner knows what counts as the same name on this disk.
                _ = try await Self.plan(Request(.rename, [path], name: name), planner)
            } catch let error as WerfError where error.code == .nameClash {
                return refuse("name.taken")
            } catch let error as WerfError where error.code == .nameInvalid {
                return refuse("name.dots")
            } catch {
                tab.renaming = nil
                return nameStays(entry.name, error)
            }
            tab.renaming = nil
            await perform(Request(.rename, [path], name: name), note)
        }
    }

    private func nameStays(_ name: String, _ error: any Error) {
        let error = error as? WerfError ?? WerfError(.noAccess)
        notice(
            "name.renameFailed",
            ["name": ItemName.visible(name), "reason": texts[Reasons.message(error.code, error.detail, .init())]])
    }

    // MARK: The clipboard (WRF-R67)

    private func copyToClipboard(isCut: Bool) {
        let items = tab.selectedPaths
        let count = tab.zip.map { Clipboard.write(items, of: $0) } ?? Clipboard.write(items)
        cut = isCut ? (count, items) : nil
    }

    private func copyPaths() {
        let paths = tab.selectedPaths
        Clipboard.write(text: paths.map(\.absolute).joined(separator: "\n"))
        say(texts.key("msg.pathCopied", paths.count), ["n": texts.number(paths.count)])
    }

    private func paste() {
        guard mayStart() else { return }
        let folder = tab.folder
        if let (zip, items) = Clipboard.zipItems() {
            Task { await takeOut(items, of: zip, to: folder) }
            return
        }
        var items = Clipboard.files()
        var isCut = false
        if let cut, cut.count == Clipboard.board.changeCount {
            items = cut.items
            isCut = true
        }
        let names = items.map(\.name)
        let note = RunNote(
            action: isCut ? "action.move" : "action.copy", kind: isCut ? .move : .copy, names: names, folder: folder,
            done: Message(isCut ? "msg.moved" : "msg.copied", ["what": texts.what(names), "folder": name(of: folder)]))
        cut = nil
        Task { await perform(Request(.paste, items, to: folder, from: isCut ? .werf : .finder, cut: isCut), note) }
    }

    // MARK: Panels

    func togglePanel(_ new: Panel) {
        if panel == new { return closePanel() }
        closeBar()
        panel = new
        area = .panel
        hand = 0
    }

    func closePanel() {
        panel = nil
        if area == .panel { area = Area(active) }
    }
}

enum Clipboard {
    static var board = NSPasteboard.general

    /// The files that this or another application put there.
    static func files() -> [ItemPath] {
        let options: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
        let urls = board.readObjects(forClasses: [NSURL.self], options: options) as? [URL] ?? []
        return urls.compactMap { ItemPath($0) }
    }

    static var hasImage: Bool { board.availableType(from: [.png, .tiff]) != nil }

    @discardableResult
    static func write(_ items: [ItemPath]) -> Int {
        let board = board
        board.clearContents()
        board.writeObjects(items.map { $0.url as NSURL })
        return board.changeCount
    }

    /// Items in a zip are no files. Only Werf can paste them; another program gets their paths as text.
    private static let inZip = NSPasteboard.PasteboardType("be.nauta.werf.zip")

    static func write(_ items: [ItemPath], of zip: ItemPath) -> Int {
        board.clearContents()
        board.setPropertyList([zip.absolute] + items.map(\.absolute), forType: inZip)
        board.setString(items.map(\.absolute).joined(separator: "\n"), forType: .string)
        return board.changeCount
    }

    static func zipItems() -> (zip: ItemPath, items: [ItemPath])? {
        guard let names = board.propertyList(forType: inZip) as? [String], names.count > 1, let zip = ItemPath(absolute: names[0]) else { return nil }
        let items = names.dropFirst().compactMap { ItemPath(absolute: $0) }.filter { $0.isInside(zip) }
        return items.isEmpty ? nil : (zip, items)
    }

    static func write(text: String) {
        board.clearContents()
        board.setString(text, forType: .string)
    }
}
