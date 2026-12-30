import AppKit
import Observation
import WerfCore
import WerfSystem

/// One folder that is open in a pane.
@Observable
final class TabModel: Identifiable {
    enum State: Equatable { case new, ready, loading, closed(Message) }

    let id: String
    var history: FolderHistory
    /// The folder with its links resolved, to compare it with a plan.
    var real: ItemPath
    var entries: [FolderEntry] = []
    /// The items in order, without those that a filter or the setting hides.
    var rows: [FolderEntry] = []
    var selection: Set<String> = []
    /// The row with the outline.
    var hand: String?
    @ObservationIgnored var anchor: String?
    var filter = ""
    var order = SortOrder()
    var columns = Column.atStart
    var sizes: [String: Int64] = [:]
    var counting: Set<String> = []
    var state = State.new
    /// The name that is being typed: the item and the reason why a name was refused.
    var renaming: Renaming?
    /// Asks the list to bring this row into view.
    var reveal: String?
    @ObservationIgnored var scroll: CGFloat = 0
    @ObservationIgnored var version = 0
    @ObservationIgnored var count: Task<Void, Never>?

    struct Renaming: Equatable {
        var id: String
        var refused: Message?
    }

    @ObservationIgnored var isReloading = false
    /// How many folders are being opened in this tab now.
    @ObservationIgnored var openings = 0
    /// Asked while a reload was busy, with what to select then.
    @ObservationIgnored var next: [String]?

    init(_ folder: ItemPath, id: String = UUID().uuidString.lowercased()) {
        self.id = id
        history = FolderHistory(folder)
        real = folder
    }

    var folder: ItemPath { history.folder }
    var isTrash: Bool { folder == .trashList }

    func path(_ entry: FolderEntry) -> ItemPath { entry.place ?? folder.appending(entry.name) }
    var selected: [FolderEntry] { rows.filter { selection.contains($0.id) } }
    var selectedPaths: [ItemPath] { selected.map(path) }
    var hiddenCount: Int { entries.count { $0.isHidden } }

    func arrange(showsHidden: Bool) {
        use(Listing.sorted(entries, by: order), showsHidden)
    }

    /// Shows the items that are sorted already. What is not shown leaves the selection (WRF-R34).
    func use(_ sorted: [FolderEntry], _ showsHidden: Bool) {
        entries = sorted
        rows = Listing.filtered(sorted, text: filter, showsHidden: showsHidden)
        if selection.isEmpty, hand == nil { return }
        let shown = Set(rows.map(\.id))
        selection.formIntersection(shown)
        if let hand, !shown.contains(hand) { self.hand = nil }
    }
}

@Observable
final class PaneModel {
    let side: Side
    var tabs: [TabModel]
    var front: Int
    /// A folder, or the whole pane, that a drag would drop on.
    var dropRow: String?
    var isDropTarget = false

    init(_ side: Side, _ tabs: [TabModel], front: Int = 0) {
        self.side = side
        self.tabs = tabs
        self.front = tabs.indices.contains(front) ? front : 0
    }

    var tab: TabModel { tabs[front] }
}

extension AppModel {
    enum Opening { case open, back, forward, restore, reload }

    // MARK: Going to a folder (FLOW.01)

    func go(to folder: ItemPath, in side: Side? = nil, step: Opening = .open, select: [String] = []) {
        let side = side ?? active
        let tab = panes[side]!.tab
        #if WERF_TEST
        Probe.begin(.folderShown)
        #endif
        Task { await load(tab, in: side, folder: folder, step: step, select: select) }
    }

    /// Reads a folder off the main thread. The old folder stays until the new one is there, and
    /// when it cannot be read.
    func load(
        _ tab: TabModel, in side: Side, folder: ItemPath? = nil, step: Opening, select: [String] = []
    ) async {
        if step == .reload {
            // A change in the old folder must not stop the opening of another one.
            if tab.openings > 0 { return tab.next = (tab.next ?? []) + select }
        } else {
            tab.openings += 1
        }
        defer {
            if step != .reload {
                tab.openings -= 1
                if tab.openings == 0, !tab.isReloading, tab.next != nil {
                    tab.next = nil
                    reload(tab)
                }
            }
        }
        let folder = folder ?? tab.folder
        tab.version += 1
        let version = tab.version
        if step == .restore, isAskedByMacOS(folder), side != active {
            // Reading it now would make macOS ask the user something at the start.
            tab.state = .closed(Message("msg.noAccess", ["folder": name(of: folder)]))
            return
        }
        let waiting = Task {
            try await Task.sleep(for: .milliseconds(500))
            if tab.version == version, step != .reload { tab.state = .loading }
        }
        defer { waiting.cancel() }
        var memory = FolderMemory(data[.folders], folder)
        if step == .reload { memory = FolderMemory(columns: tab.columns, order: tab.order) }
        let order = memory.order ?? startOrder(of: folder)
        let moment = FolderWatcher.moment
        let result = await Self.read(folder, files, trash: folder == .trashList ? trashFolders() : [], order)
        guard tab.version == version else { return }
        switch result {
        case .success(let entries):
            show(entries, of: folder, in: tab, step, order, memory, select, moment)
        case .failure(let error):
            await refuse(error, folder, tab, side, step)
        }
    }

    @concurrent
    nonisolated private static func read(
        _ folder: ItemPath, _ files: any AppFiles, trash: [ItemPath], _ order: SortOrder
    ) async -> Result<[FolderEntry], WerfError> {
        do {
            if folder != .trashList { return .success(Listing.sorted(try files.browse(folder), by: order)) }
            var all: [FolderEntry] = []
            for place in trash {
                do {
                    all += try files.browse(place).filter { $0.name != ".DS_Store" }.map { entry in
                        var entry = entry
                        entry.place = place.appending(entry.name)
                        return entry
                    }
                } catch let error as WerfError where error.code == .gone { continue }
            }
            return .success(Listing.sorted(all, by: order))
        } catch {
            return .failure(error as? WerfError ?? WerfError(.noAccess, path: folder))
        }
    }

    private func show(
        _ entries: [FolderEntry], of folder: ItemPath, in tab: TabModel, _ step: Opening, _ order: SortOrder,
        _ memory: FolderMemory, _ select: [String], _ moment: UInt64
    ) {
        let isNew = step != .reload
        if isNew {
            switch step {
            case .open: tab.history.open(folder)
            case .back, .forward, .restore, .reload: if tab.folder != folder { tab.history.replace(folder) }
            }
            tab.filter = ""
            tab.selection = []
            tab.hand = nil
            tab.anchor = nil
            tab.sizes = [:]
            tab.scroll = 0
            tab.renaming = nil
            bar?.folderChanged()
        }
        if tab.order != order { tab.order = order }
        let columns = memory.columns ?? preferences.columns
        if tab.columns != columns { tab.columns = columns }
        tab.real = folder == .trashList ? folder : files.real(folder)
        tab.state = .ready
        tab.use(entries, window.showsHidden)
        if !select.isEmpty { self.select(select, in: tab) }
        if isNew {
            visited(folder, step)
            windowChanged()
            watch(since: moment)
        }
        countSizes(tab, onlyNew: !isNew)
        #if WERF_TEST
        if isNew { Probe.applied(.folderShown) }
        #endif
    }

    private func visited(_ folder: ItemPath, _ step: Opening) {
        guard folder != .trashList, step != .restore else { return }
        change(.folders) { FolderMemory.visit(folder, in: &$0, now: $1) }
    }

    /// The pane keeps its folder, or goes to the nearest one that exists (4.10).
    private func refuse(_ error: WerfError, _ folder: ItemPath, _ tab: TabModel, _ side: Side, _ step: Opening) async {
        let name = name(of: folder)
        guard error.code == .gone else {
            if step == .back { _ = tab.history.goForward() }
            if step == .forward { _ = tab.history.goBack() }
            let isOwn = tab.folder == folder
            let message = Message(error.detail == .protected ? "msg.noAccess" : "msg.noRights", ["folder": name])
            if tab.entries.isEmpty, isOwn { tab.state = .closed(message) } else { tab.state = .ready }
            notice(message, action: error.detail == .protected ? .openPrivacy : nil, about: "folder-\(folder.text)")
            return
        }
        let nearest = await Self.nearest(to: folder.parent, home, files)
        let disk = goneDisk(folder)
        await load(tab, in: side, folder: nearest, step: step == .reload ? .restore : step == .open ? .open : step)
        if step == .reload { visited(nearest, .reload) }
        if let disk {
            notice("msg.diskGone", ["disk": disk], about: "gone-\(disk)")
        } else {
            notice("msg.folderGone", ["folder": name], about: "gone-\(folder.text)")
        }
    }

    /// Reading a very large folder takes a while, so not on the main thread.
    @concurrent
    nonisolated private static func nearest(to folder: ItemPath, _ home: ItemPath, _ files: any AppFiles) async -> ItemPath {
        Folders.nearest(to: folder, home: home) { (try? files.browse($0)) != nil }
    }

    /// The name of the disk that a folder was on, when the disk itself is gone.
    private func goneDisk(_ folder: ItemPath) -> String? {
        if let known = knownDisks.first(where: { folder.isSameOrInside($0.mount) && !$0.mount.isRoot }) {
            return disks.contains(known) ? nil : known.name
        }
        let volumes = ItemPath.root.appending("Volumes")
        guard folder.isInside(volumes) else { return nil }
        let mount = volumes.appending(folder.parts[1])
        return files.exists(mount) ? nil : mount.name
    }

    /// Folders for which macOS asks the user when Werf reads them without Full Disk Access.
    func isAskedByMacOS(_ folder: ItemPath) -> Bool {
        guard !hasFullAccess, world is MacWorld else { return false }
        let asked = ["Desktop", "Documents", "Downloads"].map(home.appending)
            + [home.appending("Library")] + disks.filter { $0.kind != .start }.map(\.mount) + clouds.map(\.folder)
        return asked.contains { folder.isSameOrInside($0) }
    }

    func reload(_ tab: TabModel, select: [String] = []) {
        guard let side = side(of: tab), tab.state != .new else { return }
        if case .closed = tab.state { return }
        // A large folder that changes all the time is read once more after this time, not at every change.
        if tab.isReloading {
            tab.next = (tab.next ?? []) + select
            return
        }
        tab.isReloading = true
        Task {
            await load(tab, in: side, step: .reload, select: select)
            tab.isReloading = false
            guard let next = tab.next else { return }
            tab.next = nil
            reload(tab, select: next)
        }
    }

    /// Shows the folders of a run at once, without waiting for the events of macOS.
    func reload(where changed: Set<ItemPath>) async {
        for side in shownSides {
            let tab = panes[side]!.tab
            if tab.isTrash || changed.contains(files.real(tab.folder)) || changed.contains(tab.folder) {
                await load(tab, in: side, step: .reload)
            }
        }
    }

    func startOrder(of folder: ItemPath) -> SortOrder {
        folder == home.appending("Downloads") ? .newestFirst : SortOrder()
    }

    func useMemory(of tab: TabModel) {
        let memory = FolderMemory(data[.folders], tab.folder)
        tab.columns = memory.columns ?? preferences.columns
    }

    func goBack() {
        let tab = tab
        guard !tab.history.back.isEmpty else { return say("msg.noBack") }
        if let folder = tab.history.goBack() { go(to: folder, step: .back) }
    }

    func goForward() {
        let tab = tab
        guard !tab.history.forward.isEmpty else { return say("msg.noForward") }
        if let folder = tab.history.goForward() { go(to: folder, step: .forward) }
    }

    func goUp() {
        let tab = tab
        guard !tab.isTrash, !tab.folder.isRoot else { return }
        let folder = tab.folder
        go(to: folder.parent, select: [folder.name])
    }

    // MARK: Tabs

    func openTab(_ folder: ItemPath, in side: Side, select: [String] = []) {
        let pane = panes[side]!
        let tab = TabModel(folder)
        pane.tabs.insert(tab, at: pane.front + 1)
        pane.front += 1
        Task { await load(tab, in: side, step: .open, select: select) }
        visited(folder, .open)
        windowChanged()
    }

    func showTab(_ index: Int, in side: Side) {
        let pane = panes[side]!
        guard pane.tabs.indices.contains(index), pane.front != index else { return }
        pane.front = index
        tabCameToFront(side)
    }

    private func tabCameToFront(_ side: Side) {
        let tab = panes[side]!.tab
        bar = nil
        Task { await load(tab, in: side, step: tab.state == .new ? .restore : .reload) }
        watch()
        windowChanged()
    }

    func closeTab(_ index: Int? = nil, in side: Side? = nil) {
        let side = side ?? active
        let pane = panes[side]!
        guard pane.tabs.count > 1 else {
            mainWindow?.hide()
            return
        }
        let index = index ?? pane.front
        let wasFront = index == pane.front
        pane.tabs.remove(at: index)
        if index < pane.front || pane.front == pane.tabs.count { pane.front -= 1 }
        if wasFront { tabCameToFront(side) }
        windowChanged()
    }

    func nextTab(_ distance: Int) {
        let count = pane.tabs.count
        showTab((pane.front + distance + count) % count, in: active)
    }

    // MARK: Which pane works

    func activate(_ side: Side, takesKeyboard: Bool = true) {
        let side = isShown(side) ? side : side.other
        if takesKeyboard {
            area = Area(side)
            showsHand = false
        }
        guard active != side || panes[side]!.tab.state != .ready else { return }
        if active != side, bar != nil { closeBar() }
        active = side
        let tab = tab
        if case .closed = tab.state {
            Task { await load(tab, in: side, step: .open) }
        } else if disk(of: tab.folder)?.hasEvents == false {
            reload(tab)
        }
        windowChanged()
    }

    func toggleSecondPane() {
        window.showsSecondPane.toggle()
        if window.showsSecondPane {
            let tab = panes[.right]!.tab
            Task { await load(tab, in: .right, step: tab.state == .new ? .restore : .reload) }
        } else if active == .right {
            // One pane stays, and it is the left one.
            activate(.left)
        }
        watch()
        windowChanged()
    }

    // MARK: Order and columns

    func sort(by column: Column, in side: Side? = nil) {
        let tab = panes[side ?? active]!.tab
        setOrder(tab.order.clicked(column), tab)
    }

    func reverseOrder() { setOrder(SortOrder(tab.order.column, ascending: !tab.order.ascending), tab) }

    private func setOrder(_ order: SortOrder, _ tab: TabModel) {
        tab.order = order
        arrange(tab)
        guard !tab.isTrash else { return }
        change(.folders) { [folder = tab.folder] in
            FolderMemory(order: order).write(to: &$0, folder, now: $1)
        }
    }

    func toggle(_ column: Column, in side: Side? = nil) {
        let tab = panes[side ?? active]!.tab
        guard column != .name else { return }
        let columns = tab.columns.contains(column) ? tab.columns.filter { $0 != column } : tab.columns + [column]
        tab.columns = Column.allCases.filter(columns.contains)
        guard !tab.isTrash else { return }
        change(.folders) { [folder = tab.folder, columns = tab.columns] in
            FolderMemory(columns: columns).write(to: &$0, folder, now: $1)
        }
    }

    /// Sorts again with the sizes that are counted so far.
    func arrange(_ tab: TabModel) {
        if tab.order.column == .size {
            tab.entries = tab.entries.map { entry in
                guard entry.kind == .folder else { return entry }
                var entry = entry
                entry.size = tab.sizes[entry.id]
                return entry
            }
        }
        tab.arrange(showsHidden: window.showsHidden)
    }

    func toggleHidden() {
        window.showsHidden.toggle()
        for tab in allTabs where tab.state == .ready { tab.arrange(showsHidden: window.showsHidden) }
        windowChanged()
    }

    // MARK: Selecting

    func select(_ ids: [String], in tab: TabModel) {
        let rows = tab.rows.filter { ids.contains($0.id) || ids.contains($0.name) }
        tab.selection = Set(rows.map(\.id))
        tab.hand = rows.first?.id
        tab.anchor = tab.hand
        tab.reveal = tab.hand
    }

    func selectAll() {
        tab.selection = Set(tab.rows.map(\.id))
        tab.hand = tab.hand ?? tab.rows.first?.id
    }

    /// Up and Down: `extends` selects more, `onlyHand` moves the outline alone.
    func moveHand(_ distance: Int, extends: Bool = false, onlyHand: Bool = false) {
        let tab = tab
        guard !tab.rows.isEmpty else { return }
        #if WERF_TEST
        Probe.begin(.selected)
        #endif
        let index = tab.hand.flatMap { hand in tab.rows.firstIndex { $0.id == hand } }
        let next = index.map { min(max($0 + distance, 0), tab.rows.count - 1) } ?? (distance > 0 ? 0 : tab.rows.count - 1)
        let id = tab.rows[next].id
        tab.hand = id
        tab.reveal = id
        if !onlyHand { extends ? extendSelection(to: id, in: tab) : selectOnly(id, in: tab) }
        look?.selectionChanged()
        #if WERF_TEST
        Probe.applied(.selected)
        #endif
    }

    func selectOnly(_ id: String, in tab: TabModel) {
        tab.selection = [id]
        tab.hand = id
        tab.anchor = id
    }

    func toggleSelection(_ id: String, in tab: TabModel) {
        if tab.selection.remove(id) == nil { tab.selection.insert(id) }
        tab.hand = id
        tab.anchor = id
    }

    func extendSelection(to id: String, in tab: TabModel) {
        let ids = tab.rows.map(\.id)
        guard let to = ids.firstIndex(of: id) else { return }
        let from = tab.anchor.flatMap { ids.firstIndex(of: $0) } ?? to
        if tab.anchor == nil { tab.anchor = id }
        tab.selection = Set(ids[min(from, to)...max(from, to)])
        tab.hand = id
    }

    // MARK: Folder sizes (WRF-R09)

    func toggleFolderSizes() { set("folderSizes", .bool(!preferences.folderSizes)) }

    /// Counts the folders of a list, a few at a time, in the order of the list.
    func countSizes(_ tab: TabModel, onlyNew: Bool = false, _ wanted: Set<String>? = nil) {
        tab.count?.cancel()
        tab.counting = []
        guard preferences.folderSizes, tab.state == .ready, frontTabs.contains(where: { $0 === tab }) else {
            if !preferences.folderSizes, !tab.sizes.isEmpty { tab.sizes = [:] }
            return
        }
        let folders = tab.rows.filter { entry in
            entry.kind == .folder && !isAskedByMacOS(tab.path(entry))
                && (wanted?.contains(entry.id) ?? false || !onlyNew || tab.sizes[entry.id] == nil)
        }
        guard !folders.isEmpty else { return }
        tab.counting = Set(folders.map(\.id))
        let work = folders.map { ($0.id, tab.path($0)) }
        let files = files
        tab.count = Task { [weak self, weak tab] in
            await withTaskGroup(of: (String, Int64?).self) { group in
                var rest = work.makeIterator()
                func add() {
                    guard let (id, path) = rest.next() else { return }
                    group.addTask { (id, await files.size(of: path)) }
                }
                for _ in 0..<4 { add() }
                var counted: [(String, Int64?)] = []
                var last = ContinuousClock.now
                for await one in group {
                    if Task.isCancelled { break }
                    counted.append(one)
                    // Many small folders are shown together, so the list is not drawn for each.
                    if counted.count >= 100 || ContinuousClock.now - last > .milliseconds(50) || counted.count == work.count {
                        if let self, let tab { self.use(counted, in: tab) }
                        counted = []
                        last = .now
                    }
                    add()
                }
                if !Task.isCancelled, let self, let tab { self.use(counted, in: tab) }
                group.cancelAll()
            }
        }
    }

    private func use(_ counted: [(String, Int64?)], in tab: TabModel) {
        guard !counted.isEmpty else { return }
        var sizes = tab.sizes
        var counting = tab.counting
        for (id, size) in counted {
            sizes[id] = size
            counting.remove(id)
        }
        tab.sizes = sizes
        tab.counting = counting
        if tab.order.column == .size { arrange(tab) }
    }

    /// Something changed deeper in these folders. A folder that is busy is counted once a second.
    func recount(_ tab: TabModel, _ names: Set<String>) {
        guard preferences.folderSizes else { return }
        let still = tab.counting
        Task { [weak self, weak tab] in
            try? await Task.sleep(for: .milliseconds(500))
            guard let self, let tab else { return }
            countSizes(tab, onlyNew: true, names.union(still))
        }
    }
}

extension FolderMemory {
    init(columns: [Column]? = nil, order: SortOrder? = nil) {
        self.init()
        self.columns = columns
        self.order = order
    }
}
