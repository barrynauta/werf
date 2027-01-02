import AppKit
import WerfCore
import WerfSystem

// The view of a pane: icons, a list or columns, and the groups (US-29, US-30). All three show the same
// `TabModel`, so the selection, the keys, the drags and the ghost files are written once.

extension TabModel {
    convenience init(saved tab: WindowState.Tab) {
        self.init(tab.folder, id: tab.id)
        selectsAtStart = tab.selected
        columnsFrom = tab.columnsFrom
        if tab.columnsFrom != nil { view = .columns }
    }

    /// Takes over what another column shows, and gives nothing back.
    fileprivate func take(_ other: TabModel) {
        version += 1
        openedVersion = version
        shownVersion = version
        history.replace(other.folder)
        real = other.real
        zip = other.zip
        disk = other.disk
        git = other.git
        gitSilence = other.gitSilence
        marks = other.marks
        order = other.order
        columns = other.columns
        state = other.state
        filter = ""
        renaming = nil
        sizes = zip == nil ? [:] : other.sizes
        cells = other.cells
        entries = other.entries
        rows = other.rows
        folders = other.folders
        groups = []
        selection = other.selection
        hand = other.hand
        handIndex = nil
        anchor = other.anchor
        scroll = other.scroll
    }

    /// The same list as a column of its own.
    fileprivate var asColumn: TabModel {
        let copy = TabModel(folder)
        copy.take(self)
        copy.view = .columns
        return copy
    }
}

extension AppModel {
    // MARK: The view

    /// Changes only this tab, also when the other pane shows the same folder.
    /// What a session does in a tab of its own is not remembered for the folder.
    func setView(_ view: PaneViewKind, of tab: TabModel, isOfUser: Bool = true) {
        // While another folder opens, the choice is for that folder.
        if isOfUser, tab.openings > 0 { return tab.nextView = view }
        guard tab.view != view else { return }
        #if WERF_TEST
        Probe.begin(.viewShown)
        #endif
        tab.view = view
        // Columns go from folder to folder, so there the list of all subfolders ends.
        if view == .columns { setFlat(false, tab) }
        tab.parents = []
        tab.child = nil
        tab.columnsFrom = view == .columns ? tab.folder : nil
        tab.reveal = tab.hand
        arrange(tab)
        if isOfUser { remember(FolderMemory(view: view), of: tab) }
        windowChanged()
        #if WERF_TEST
        Probe.applied(.viewShown)
        #endif
    }

    func setGroup(_ group: Grouping, of tab: TabModel) {
        guard tab.group != group else { return }
        #if WERF_TEST
        Probe.begin(.grouped)
        #endif
        tab.group = group
        arrange(tab)
        tab.reveal = tab.hand
        remember(FolderMemory(group: group), of: tab)
        #if WERF_TEST
        Probe.applied(.grouped)
        #endif
    }

    func setIconSize(_ size: Int) {
        let range = Preferences.iconSizeRange
        let size = min(max(size, range.lowerBound), range.upperBound)
        guard size != preferences.iconSize else { return }
        preferences.iconSize = size
        // The slider changes it many times, and the file needs only the last one.
        lanes["icon size"].run { try? await Task.sleep(for: .milliseconds(300)) } then: { [weak self] _ in
            guard let self else { return }
            set("iconSize", .int(Int64(preferences.iconSize)))
        }
    }

    private func remember(_ memory: FolderMemory, of tab: TabModel) {
        guard !tab.isTrash, tab.zip == nil else { return }
        change(.folders) { [folder = tab.folder] in memory.write(to: &$0, folder, now: $1) }
    }

    /// How a folder opens (WRF-R59). Going through columns never changes the view.
    func chooseView(of tab: TabModel, _ folder: ItemPath, _ entries: [FolderEntry], _ memory: FolderMemory, _ step: Opening) {
        tab.group = memory.group ?? .none
        if tab.view == .columns, let from = tab.columnsFrom, folder.isSameOrInside(from), folder != .trashList {
            return makeTrail(of: tab)
        }
        // A tab that comes back shows what it showed. The rule for pictures is for a folder that the user opens.
        let view = step == .restore ? memory.view ?? .list : memory.startView(entries)
        if memory.view == nil, view == .icons, ZipPlace.find(folder, files) == nil {
            change(.folders) { FolderMemory(view: view).write(to: &$0, folder, now: $1) }
        }
        tab.view = view
        tab.parents = []
        tab.child = nil
        tab.columnsFrom = view == .columns ? folder : nil
    }

    // MARK: Columns

    /// The columns to the left of the folder. Those that are open already stay as they are.
    private func makeTrail(of tab: TabModel) {
        let trail = ColumnTrail.folders(from: tab.columnsFrom, to: tab.folder)
        let old = tab.parents
        tab.child = nil
        tab.parents = Swift.zip(trail, trail.dropFirst()).map { folder, next in
            let column = old.first { $0.folder == folder } ?? TabModel(folder)
            column.view = .columns
            column.selection = [next.name]
            column.hand = next.name
            column.anchor = next.name
            if column.state == .new { read(column) }
            return column
        }
    }

    /// Reads a column besides the one that holds the selection. It is no visit, and it has no history.
    func read(_ column: TabModel) {
        column.version += 1
        let version = column.version
        let folder = column.folder
        let files = files
        let order = FolderMemory(data[.folders], folder).order ?? startOrder(of: folder)
        if column.state == .new { column.state = .loading }
        Task {
            let result = await offMain { FolderContents.read(folder, files, trash: [], order) }
            guard column.version == version else { return }
            switch result {
            case .success(let contents):
                column.order = order
                column.real = contents.real
                column.disk = contents.disk
                column.zip = contents.zip
                if contents.zip != nil { column.sizes = contents.sizes }
                column.state = .ready
                column.use(contents.entries, listRules)
                didOpen([column.holder, column.realHolder])
                watch()
            case .failure(let error):
                // The one that holds the selection says it when a folder went away.
                guard error.code != .gone else { return }
                column.state = .closed(Message(error.detail == .protected ? "msg.noAccess" : "msg.noRights", ["folder": name(of: folder)]))
            }
            enterIfAsked()
        }
    }

    /// The next column follows the selection.
    func followColumns(_ side: Side) {
        guard let tab = panes[side]?.tab, isShown(side), tab.view == .columns, tab.state == .ready else { return }
        let id = tab.selection.count == 1 ? tab.selection.first : nil
        let folder = id.flatMap { id in tab.entries.first { $0.id == id } }.flatMap { $0.standsAbove ? tab.path($0) : nil }
        guard tab.child?.folder != folder else { return }
        if folder == nil { tab.stepsRight = 0 }
        tab.child = folder.map { folder in
            let column = TabModel(folder)
            column.view = .columns
            read(column)
            return column
        }
    }

    /// The user goes on in another column of the active pane: it holds the selection from now on, so its
    /// folder is the one of the pane.
    func work(in column: TabModel, of tab: TabModel) {
        guard tab !== column, column.state == .ready else { return }
        if let index = tab.parents.firstIndex(where: { $0 === column }) {
            tab.take(column)
            tab.parents.removeSubrange(index...)
        } else if tab.child === column {
            let old = tab.asColumn
            old.selection = [column.folder.name]
            old.hand = column.folder.name
            tab.take(column)
            tab.parents.append(old)
        } else {
            return
        }
        tab.child = nil
        tab.stepsRight = 0
        countSizes(tab)
        watch()
        windowChanged()
    }

    /// Left and Right between the columns (NAVIGATION 6).
    func goToColumn(_ distance: Int) {
        let tab = tab
        if distance < 0 {
            // A step to the right that still waits for its folder is taken back first.
            if tab.stepsRight > 0 { return tab.stepsRight -= 1 }
            guard let last = tab.parents.last else { return }
            let id = tab.folder.name
            work(in: last, of: tab)
            selectOnly(id, in: tab)
            tab.reveal = id
        } else {
            if tab.child == nil { followColumns(active) }
            guard let child = tab.child else { return }
            // A folder that is still read is entered when it is there, and so are the ones after it.
            tab.stepsRight += 1
            if child.state == .ready { enterIfAsked() }
        }
        look?.selectionChanged()
    }

    private func enterIfAsked() {
        for tab in frontTabs {
            guard tab.stepsRight > 0, let child = tab.child, child.state == .ready else { continue }
            let rest = tab.stepsRight - 1
            tab.stepsRight = 0
            guard let first = child.rows.first else { continue }
            work(in: child, of: tab)
            selectOnly(first.id, in: tab)
            tab.reveal = first.id
            look?.selectionChanged()
            guard rest > 0, let side = panes.first(where: { $0.value.tab === tab })?.key else { continue }
            followColumns(side)
            if tab.child != nil { tab.stepsRight = rest }
        }
    }
}

extension FolderMemory {
    init(view: PaneViewKind? = nil, group: Grouping? = nil) {
        self.init()
        self.view = view
        self.group = group
    }
}
