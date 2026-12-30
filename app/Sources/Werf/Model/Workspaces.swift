import AppKit
import WerfCore

// Workspaces: the folders, files, apps and web pages of a project under one name (US-34, D30).
// Nothing is copied or moved here. An item that the user did not add opens only after a yes (6.10, D15).

extension AppModel {
    func readWorkspaces() {
        let new = data[.workspaces].workspaces
        if new != workspaces { workspaces = new }
        checkPins()
        watch()
    }

    /// Which pinned items are not there. An address that is not one of the web counts as missing.
    func checkPins() {
        let files = files
        lanes["pins"].run { [weak self] in
            guard let self else { return Set<String>() }
            let asked = asked
            var gone: Set<String> = []
            var places: [(String, ItemPath)] = []
            for item in workspaces.flatMap(\.items) {
                switch item.target {
                case .address(let address): if WebAddress(address) == nil { gone.insert(item.id) }
                case .item(let path):
                    if isOnMissingDisk(path) { gone.insert(item.id) } else if asked.mayTouch(path) { places.append((item.id, path)) }
                case .tab(let tab, _):
                    if isOnMissingDisk(tab.folder) { gone.insert(item.id) } else if asked.mayTouch(tab.folder) { places.append((item.id, tab.folder)) }
                }
            }
            return await offMain { [gone, places] in gone.union(places.filter { !files.exists($0.1) }.map(\.0)) }
        } then: { [weak self] in if self?.missingPins != $0 { self?.missingPins = $0 } }
    }

    // MARK: What is in hand

    /// The workspace in hand in the sidebar, or the one of the item in hand.
    var workspaceInHand: Workspace? { sideLineInHand?.workspace }
    var pinInHand: PinnedItem? { sideLineInHand?.pin }

    func workspaceObstacle(_ command: Command) -> Message? {
        let none = Message("")
        switch command {
        case .saveWorkspace, .useFolders:
            if command == .useFolders, workspaceInHand == nil { return none }
            return folders(for: .left) == nil ? none : nil
        case .openAll: return workspaceInHand?.items.isEmpty == false ? nil : none
        case .pinSelected:
            if workspaceInHand == nil { return none }
            return tab.selection.isEmpty ? Message("msg.selectFirst") : nil
        case .editNote, .unpin: return pinInHand == nil ? none : nil
        default: return workspaceInHand == nil ? none : nil
        }
    }

    /// The folder of a pane for a workspace. The Trash is none.
    private func folders(for side: Side) -> ItemPath? {
        guard isShown(side) else { return nil }
        let tab = panes[side]!.tab
        return tab.isTrash ? nil : tab.holder
    }

    // MARK: Saving

    private func write(_ workspace: Workspace) { change(.workspaces) { $0.set(workspace, now: $1) } }

    /// D12. Typing replaces the name that stands there.
    func saveWorkspace() {
        guard let left = folders(for: .left) else { return }
        let right = folders(for: .right)
        askForName("cmd.saveWorkspace", name(of: left), except: nil) { [weak self] name in
            guard let self else { return }
            window.hiddenSections.remove(SideSection.workspaces.rawValue)
            window.folded.remove(SideSection.workspaces.rawValue)
            var workspace = Workspace(name: name, left: left, right: right)
            workspace.items = pins { workspace.takesAlong($0, home: self.home) }
            own(workspace.items)
            write(workspace)
            windowChanged()
            let count = workspace.items.count
            var values = folderNames(name, left, right)
            values["n"] = texts.number(count)
            say((right == nil ? "ws.savedOne" : "ws.saved") + (count == 0 ? "" : ".tabs"), values)
        }
    }

    func renameWorkspace(_ workspace: Workspace) {
        askForName("cmd.renameWorkspace", workspace.name, except: workspace.id) { [weak self] name in
            self?.edit(workspace.id) { $0.name = name }
        }
    }

    private func askForName(_ title: String, _ start: String, except id: String?, then act: @escaping (String) -> Void) {
        ask(
            TextQuestion(title: title, fields: [.init(key: "ws.name", start: start)], go: "ws.save") { [weak self] texts in
                let name = texts[0].trimmingCharacters(in: .whitespaces)
                if name.isEmpty { return Message("name.empty") }
                let isTaken = self?.workspaces.contains { $0.id != id && TextKey.plain($0.name) == TextKey.plain(name) } == true
                return isTaken ? Message("ws.nameTaken", ["name": name]) : nil
            },
            then: { act($0[0].trimmingCharacters(in: .whitespaces)) })
    }

    private func folderNames(_ name: String, _ left: ItemPath, _ right: ItemPath?) -> [String: String] {
        ["name": name, "left": self.name(of: left), "right": right.map(self.name) ?? ""]
    }

    /// Changes a workspace as the file has it now.
    private func edit(_ id: String, _ body: (inout Workspace) -> Void) {
        guard var workspace = workspaces.first(where: { $0.id == id }) else { return }
        body(&workspace)
        write(workspace)
    }

    func useFolders(_ workspace: Workspace) {
        guard let left = folders(for: .left) else { return }
        let right = folders(for: .right)
        edit(workspace.id) { ($0.left, $0.right) = (left, right) }
        say(right == nil ? "ws.updatedOne" : "ws.updated", folderNames(workspace.name, left, right))
    }

    func removeWorkspace(_ workspace: Workspace) {
        change(.workspaces) { document, _ in document.remove(workspace.id) }
        window.unfolded.remove(workspace.id)
        windowChanged()
        forgetPins()
        say("ws.removed", ["name": workspace.name])
    }

    func moveWorkspace(_ id: String, before index: Int) { change(.workspaces) { document, _ in document.moveWorkspace(id, before: index) } }

    func movePin(_ id: String, of workspace: Workspace, before index: Int) {
        edit(workspace.id) { workspace in
            guard let from = workspace.items.firstIndex(where: { $0.id == id }) else { return }
            let item = workspace.items.remove(at: from)
            workspace.items.insert(item, at: min(max(index > from ? index - 1 : index, 0), workspace.items.count))
        }
    }

    // MARK: Opening

    /// Both panes go to their folder, so Back in each returns. A folder that is gone gives the nearest one.
    func open(_ workspace: Workspace) {
        let files = files
        let home = home
        Task {
            let wanted: [(Side, ItemPath)] = [(.left, workspace.left)] + (workspace.right.map { [(.right, $0)] } ?? [])
            if workspace.right != nil, !window.showsSecondPane { toggleSecondPane() }
            for (side, folder) in wanted {
                let place = await offMain { Folders.nearest(to: folder, home: home) { files.isFolder($0) || files.isClosed($0) } }
                if place != folder { notice("ws.folderGone", ["folder": name(of: folder)], about: "gone-\(folder.text)") }
                go(to: place, in: side)
            }
            openPins(workspace.items.filter { $0.tab != nil }, of: workspace)
        }
    }

    /// A click: the item is shown, and only a web page opens.
    func show(_ pin: PinnedItem, of workspace: Workspace) {
        switch pin.target {
        case .address, .tab: openPins([pin], of: workspace)
        case .item(let path):
            let files = files
            Task {
                guard await offMain({ files.exists(path) || files.isClosed(path) }) else {
                    checkPins()
                    return notice("one.fileGone", ["name": pin.name], about: "pin")
                }
                let isFolder = await offMain { files.isFolder(path) }
                isFolder && !Self.isApp(path) ? go(to: path) : go(to: path.parent, select: [path.name])
            }
        }
    }

    /// An app is a folder on the disk, but it is shown and opened as one item.
    private static func isApp(_ path: ItemPath) -> Bool { path.name.lowercased().hasSuffix(".app") }

    func openAll(_ workspace: Workspace) { openPins(workspace.items, of: workspace) }

    /// Opens pinned items. Those that did not come from the user are named first, however few they are,
    /// and nothing opens before the yes.
    func openPins(_ items: [PinnedItem], of workspace: Workspace) {
        let plan = OpenAllPlan(items, isMissing: { missingPins.contains($0.id) }, isOwn: { claude.access.isOwn($0) })
        guard !plan.items.isEmpty else { return }
        guard plan.foreign.isEmpty else { return askAboutForeign(plan, workspace) }
        askAboutMany(plan, workspace)
    }

    private func askAboutForeign(_ plan: OpenAllPlan, _ workspace: Workspace) {
        let list = plan.foreign.enumerated().map { (key: "dialog:\($0.offset + 1)", text: ItemName.visible($0.element.target.text)) }
        ask(
            Question(
                title: texts["ws.notYours", ["name": workspace.name]], titleKey: "ws.notYours",
                lines: [("ws.notYours.body", texts["ws.notYours.body"])] + list, go: "ws.openThese", isWide: true),
            then: { [weak self] in
                self?.own(plan.foreign)
                self?.askAboutMany(plan, workspace)
            })
    }

    private func askAboutMany(_ plan: OpenAllPlan, _ workspace: Workspace) {
        guard plan.asksForMany else { return open(plan.items) }
        let count = texts.number(plan.items.count)
        ask(
            Question(
                title: texts["ws.openMany", ["n": count]], titleKey: "ws.openMany",
                lines: [("ws.openMany.body", texts["ws.openMany.body", ["name": workspace.name, "n": count]])], go: "ws.openAll",
                isDestructive: false),
            then: { [weak self] in self?.open(plan.items) })
    }

    private func open(_ items: [PinnedItem]) {
        let files = files
        let side = active
        openTabs(items.compactMap { if case .tab(let tab, let half) = $0.target { (tab, half) } else { nil } })
        for item in items {
            switch item.target {
            case .address(let address): if let web = WebAddress(address) { world.open(web) }
            case .tab: break
            case .item(let path):
                Task {
                    let isFolder = await offMain { files.isFolder(path) }
                    isFolder && !Self.isApp(path) ? openTab(path, in: side) : openFile(path)
                }
            }
        }
    }

    // MARK: Tabs of the lower area (US-62)

    /// The tabs that are open now, as pinned items.
    private func pins(_ isWanted: (LowerTab) -> Bool) -> [PinnedItem] {
        lower.halves.enumerated().flatMap { number, half in half.tabs.map(\.saved).filter(isWanted).compactMap { PinnedItem($0, half: number) } }
    }

    func isKept(_ tab: TermTab, in workspace: Workspace) -> Bool { workspace.items.contains { $0.id == tab.id } }

    func keep(_ tab: TermTab, in workspace: Workspace) { pin(pins { $0.id == tab.id }, to: workspace, what: name(of: tab)) }

    func letGo(_ tab: TermTab, from workspace: Workspace) {
        guard let pin = workspace.items.first(where: { $0.id == tab.id }) else { return }
        unpin(pin, from: workspace)
    }

    /// A session gets another conversation after /clear, and a tab another name or place: its workspace goes along.
    /// The folder stays the one that the user kept. What another program wrote does not become the user's this way.
    func keepPinnedTabs() {
        for workspace in workspaces {
            var new = workspace.items
            for (index, item) in new.enumerated() {
                guard let old = item.tab, claude.access.isOwn(item), var now = pins({ $0.id == old.id }).first, var tab = now.tab,
                    case .tab(_, let half) = now.target
                else { continue }
                (tab.folder, tab.stays) = (old.folder, old.stays)
                now.target = .tab(tab, half: half)
                now.note = item.note
                new[index] = now
            }
            guard new != workspace.items else { continue }
            own(new.filter { $0.tab != nil && !workspace.items.contains($0) })
            edit(workspace.id) { $0.items = new }
        }
    }

    // MARK: Pinned items

    /// The user added these, so they open without a question.
    private func own(_ items: [PinnedItem]) {
        claude.access.add(items)
        store.write(claude.access, "access.json")
    }

    private func forgetPins() {
        claude.access.keepOnly(workspaces.flatMap(\.items))
        store.write(claude.access, "access.json")
    }

    func pin(_ paths: [ItemPath], to workspace: Workspace) {
        guard !paths.isEmpty else { return }
        pin(paths.map { PinnedItem(.item($0)) }, to: workspace, what: texts.what(paths.map(\.name)), count: paths.count)
    }

    private func pin(_ items: [PinnedItem], to workspace: Workspace, what: String, count: Int = 1) {
        guard let current = workspaces.first(where: { $0.id == workspace.id }) else { return }
        let (there, ids) = (Set(current.items.map(\.target)), Set(current.items.map(\.id)))
        let new = items.filter { !there.contains($0.target) && !ids.contains($0.id) }
        own(items)
        guard !new.isEmpty else { return say(texts.key("ws.already", count), ["what": what, "name": current.name]) }
        edit(current.id) { $0.items += new }
        say(texts.key("ws.pinned", count), ["what": what, "name": current.name])
    }

    /// D13. Werf asks the page for nothing; the browser gets the address when the user opens it.
    func addUrl(to workspace: Workspace) {
        ask(
            TextQuestion(title: "cmd.addUrl", fields: [.init(key: "ws.url"), .init(key: "ws.note")], go: "ws.add") { texts in
                WebAddress(texts[0]) == nil ? Message("ws.urlWrong") : nil
            },
            then: { [weak self] texts in
                guard let address = WebAddress(texts[0]) else { return }
                let item = PinnedItem(.address(address.text), note: texts[1].trimmingCharacters(in: .whitespaces))
                self?.pin([item], to: workspace, what: address.short)
            })
    }

    func editNote(_ pin: PinnedItem, of workspace: Workspace) {
        ask(
            TextQuestion(title: "cmd.editNote", fields: [.init(key: "ws.note", start: pin.note)], go: "ws.save") { _ in nil },
            then: { [weak self] texts in
                self?.edit(workspace.id) { workspace in
                    guard let index = workspace.items.firstIndex(where: { $0.id == pin.id }) else { return }
                    workspace.items[index].note = texts[0].trimmingCharacters(in: .whitespaces)
                }
            })
    }

    func unpin(_ pin: PinnedItem, from workspace: Workspace) {
        edit(workspace.id) { $0.items.removeAll { $0.id == pin.id } }
        forgetPins()
    }

    /// Items that are dropped on a workspace.
    func drop(_ payload: DropPayload, on workspace: Workspace) {
        if payload.files.isEmpty { return say("msg.notAFile") }
        if isFromZip(payload.files) { return say("zip.readOnly") }
        pin(payload.files, to: workspace)
    }

    // MARK: Folding (US-28)

    func isFolded(_ section: SideSection) -> Bool {
        section.part.map { !plugins.source($0).isOpen } ?? window.folded.contains(section.rawValue)
    }

    func fold(_ section: SideSection, _ isFolded: Bool) {
        guard self.isFolded(section) != isFolded else { return }
        // What a plugin shows is not kept, so its section starts folded each time.
        if let part = section.part { return foldSource(part, isFolded) }
        if isFolded { window.folded.insert(section.rawValue) } else { window.folded.remove(section.rawValue) }
        windowChanged()
    }

    func fold(_ workspace: Workspace, _ isFolded: Bool) {
        guard window.unfolded.contains(workspace.id) == isFolded else { return }
        if isFolded { window.unfolded.remove(workspace.id) } else { window.unfolded.insert(workspace.id) }
        windowChanged()
    }

    /// Stands between the ids of the workspaces, which are UUIDs.
    private static let finished = "sessions.finished"
    var showsFinished: Bool { window.unfolded.contains(Self.finished) }

    func foldFinished(_ isFolded: Bool) {
        guard showsFinished == isFolded else { return }
        if isFolded { window.unfolded.remove(Self.finished) } else { window.unfolded.insert(Self.finished) }
        windowChanged()
    }

    /// Left and Right on a title or a workspace. Answers whether the line in hand is one of them.
    func foldInHand(_ isFolded: Bool) -> Bool {
        guard let line = sideLineInHand else { return false }
        if line.isTitle {
            fold(line.section, isFolded)
        } else if line.isFinished {
            foldFinished(isFolded)
        } else if let workspace = line.workspace, line.pin == nil {
            fold(workspace, isFolded)
        } else {
            return false
        }
        return true
    }
}
