import AppKit
import Observation
import WerfCore
import WerfSystem

/// One folder that is open in a pane.
@Observable
final class TabModel: Identifiable {
    enum State: Equatable { case new, ready, loading, closed(Message) }

    let id: String
    /// The session that opened it; nothing for a tab of the user.
    var owner: ProcessKey?
    /// It shows a folder of a plan, and goes when the plan is decided.
    var isOfPlan = false
    var history: FolderHistory
    /// The folder with its links resolved, to compare it with a plan.
    var real: ItemPath
    /// The zip that the folder is in; `folder` is then the zip with the folders in it behind it (US-37).
    var zip: ItemPath?
    /// The user wants the files of all subfolders in one list (US-63).
    var isFlat = false
    /// The rows are such a list now. While a folder is read this is behind `isFlat`.
    var showsFlat = false
    /// Not everything fits in that list.
    var flatIsCut = false
    /// What to select when the folder of the last start is there.
    @ObservationIgnored var selectsAtStart: String?
    /// The disk of the folder, read together with it.
    var disk: DiskFacts?
    var entries: [FolderEntry] = []
    /// The items in order, without those that a filter or the setting hides. An item with two tags
    /// stands twice in it when the items are arranged by tag.
    var rows: [FolderEntry] = []
    /// The width that the longest name of the rows needs in a list (US-65).
    var widestName: CGFloat = 0
    var view = PaneViewKind.list
    var group = Grouping.none
    /// The titles between the rows, when the items are arranged (US-30).
    var groups: [ItemGroup] = []
    /// How many icons stand next to each other in the view of this tab.
    @ObservationIgnored var across = 1
    /// Which of the rows of the item in hand has the outline.
    @ObservationIgnored var handIndex: Int?

    // The columns next to the one that holds the selection (US-29). That one is this tab itself.
    var columnsFrom: ItemPath?
    var parents: [TabModel] = []
    /// What is in the selected folder.
    var child: TabModel?
    /// The arrow to the right came before the folder was read.
    @ObservationIgnored var stepsRight = 0
    /// A folder, or the whole list, that a drag would drop on.
    var dropRow: String?
    var isDropTarget = false
    var selection: Set<String> = []
    /// The row with the outline.
    var hand: String?
    @ObservationIgnored var anchor: String?
    var filter = ""
    var order = SortOrder()
    var columns = Column.atStart
    var sizes: [String: Int64] = [:]
    /// What the columns of plugins show, by item.
    var cells: [PluginPart: [String: PluginCell]] = [:]
    /// Goes up when the list should look again which cells need a value.
    var cellsWanted = 0
    /// What git said about the folder, or why it said nothing.
    var git: GitStatus?
    var gitSilence: GitSilence?
    @ObservationIgnored var repository: String?
    @ObservationIgnored var gitRests: ContinuousClock.Instant?
    var marks = TabMarks()
    /// Its folder was compared with the last visit already.
    @ObservationIgnored var wasSeen = false
    /// The tab was behind another one, or its pane was hidden.
    @ObservationIgnored var isBack = false
    var counting: Set<String> = []
    var state = State.new
    /// The folder that was in view last; `folder` is ahead of it while another one opens.
    @ObservationIgnored var lastShown: ItemPath?
    /// The name that is being typed: the item and the reason why a name was refused.
    var renaming: Renaming?
    /// Asks the list to bring this row into view.
    var reveal: String?
    @ObservationIgnored var scroll: CGFloat = 0
    @ObservationIgnored var version = 0
    /// The read that the list shows, and the last one that opened a folder.
    @ObservationIgnored var shownVersion = 0
    @ObservationIgnored var openedVersion = 0
    /// The view that the user chose while a folder was opening.
    @ObservationIgnored var nextView: PaneViewKind?
    /// The same for the list of all subfolders.
    @ObservationIgnored var nextFlat = false
    /// The folders that are being counted now, and the sizes that are not shown yet.
    @ObservationIgnored var counts: [String: Task<Void, Never>] = [:]
    @ObservationIgnored var counted: [(String, Int64?)] = []
    @ObservationIgnored var showing: Task<Void, Never>?
    /// The folders of the list, for the events of what happens in them.
    @ObservationIgnored var folders: Set<String> = []
    /// Folders whose count did not start yet, the next one last.
    @ObservationIgnored var toCount: [(String, ItemPath)] = []
    /// Folders in which something changed since their last count began.
    @ObservationIgnored var changed: Set<String> = []
    @ObservationIgnored var recounting: Task<Void, Never>?
    /// A folder is not counted again before this moment.
    @ObservationIgnored var restsUntil: [String: ContinuousClock.Instant] = [:]
    /// Folders that could not be counted, so that every change does not try them again.
    @ObservationIgnored var uncounted: Set<String> = []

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
    var selected: [FolderEntry] {
        let all = rows.filter { selection.contains($0.id) }
        guard group == .tag, all.count > selection.count else { return all }
        var seen: Set<String> = []
        return all.filter { seen.insert($0.id).inserted }
    }
    /// How many items there are, each counted once.
    var count: Int { group == .tag ? Set(rows.map(\.id)).count : rows.count }
    /// All columns from the left, for a tab that shows them; else only itself.
    var columnTabs: [TabModel] { view == .columns ? parents + [self] + (child.map { [$0] } ?? []) : [self] }
    /// The place of the item in hand in the rows.
    var handRow: Int? {
        guard let hand else { return nil }
        if let handIndex, rows.indices.contains(handIndex), rows[handIndex].id == hand { return handIndex }
        return rows.firstIndex { $0.id == hand }
    }
    var selectedPaths: [ItemPath] { selected.map(path) }
    var hiddenCount: Int { entries.count { $0.isHidden } }

    /// What the groups need to know besides the items.
    struct Rules {
        var showsHidden: Bool
        var now: Date
        var texts: Texts
    }

    func arrange(_ rules: Rules) { use(Listing.sorted(entries, by: order, values: values(order.column.part)), rules) }

    /// The values of the column of a plugin that are known now.
    func values(_ part: PluginPart?) -> [String: PluginValue] {
        guard let part, let cells = cells[part] else { return [:] }
        return cells.compactMapValues { if case .value(let value) = $0 { value } else { nil } }
    }

    /// Only the names with the most letters are measured, for a folder can have 20,000. In the list of all
    /// subfolders the folder behind the name counts too.
    private static func widest(_ rows: [FolderEntry], in folder: ItemPath?) -> CGFloat {
        func words(_ entry: FolderEntry) -> String? { folder.flatMap { folder in entry.place.flatMap { FlatList.words($0, in: folder) } } }
        let letters = rows.map { $0.name.utf16.count + (words($0)?.utf16.count ?? 0) }
        guard let most = letters.max() else { return 0 }
        let (name, small) = (Ink(font: Theme.body, color: Theme.text), Ink(font: Theme.small, color: Theme.textDim))
        let long = rows.indices.lazy.filter { letters[$0] * 5 >= most * 4 }.prefix(24)
        let width = long.map { index in
            let dots = TagDots.width(min(rows[index].tags.count, 3))
            return name.width(ItemName.visible(rows[index].name)) + (words(rows[index]).map { small.width($0) + Theme.Space.normal } ?? 0) + dots
        }.max() ?? 0
        // The icon stands before the name.
        return width + 20 + 2 * Theme.Space.normal
    }

    /// Shows the items that are sorted already. What is not shown leaves the selection (WRF-R34).
    func use(_ sorted: [FolderEntry], _ rules: Rules) {
        entries = sorted
        let visible = Listing.filtered(sorted, text: filter, showsHidden: rules.showsHidden)
        // Columns have no place for groups.
        let arranged = Groups.make(visible, by: view == .columns ? .none : group, order: order, sizes: sizes, values: values(group.part), now: rules.now, rules.texts)
        rows = arranged.rows
        if groups != arranged.groups { groups = arranged.groups }
        let widest = view == .list ? Self.widest(rows, in: showsFlat ? folder : nil) : 0
        if widestName != widest { widestName = widest }
        let showsHidden = rules.showsHidden
        folders = Set(sorted.lazy.filter { $0.kind == .folder && (showsHidden || !$0.isHidden) }.map(\.id))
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
        Probe.begin(.zipShown)
        #endif
        // It counts from the key or the click on, so what the user does next is for the new folder.
        if step != .reload { tab.openings += 1 }
        Task {
            await load(tab, in: side, folder: folder, step: step, select: select)
            if step != .reload { endOpening(tab) }
        }
    }

    private func endOpening(_ tab: TabModel) {
        tab.openings -= 1
        guard tab.openings == 0 else { return }
        if let view = tab.nextView {
            tab.nextView = nil
            setView(view, of: tab)
        }
        if tab.nextFlat {
            tab.nextFlat = false
            if !tab.isTrash, tab.zip == nil, tab.view != .columns, tab.state == .ready { setFlat(true, tab) }
        }
        if !tab.isReloading, tab.next != nil {
            tab.next = nil
            reload(tab)
        }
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
        defer { if step != .reload { endOpening(tab) } }
        let folder = folder ?? tab.folder
        tab.version += 1
        let version = tab.version
        if step != .reload { tab.openedVersion = version }
        let waiting = Task {
            try await Task.sleep(for: .milliseconds(500))
            if tab.version == version, step != .reload { tab.state = .loading }
        }
        defer { waiting.cancel() }
        var memory = FolderMemory(data[.folders], folder)
        if step == .reload { memory = FolderMemory(columns: tab.columns, order: tab.order) }
        let order = memory.order ?? startOrder(of: folder)
        let moment = FolderWatcher.moment
        // Another folder always opens as itself.
        let flat = step == .reload && tab.isFlat ? FlatRule(showsHidden: window.showsHidden, asked: asked) : nil
        let result = await offMain { [files, trash = folder == .trashList ? trashFolders : []] in
            FolderContents.read(folder, files, trash: trash, order, flat: flat)
        }
        var select = select
        if step == .restore, let one = tab.selectsAtStart {
            tab.selectsAtStart = nil
            if select.isEmpty { select = [one] }
        }
        // Who waits for a reload finds its rows here, also when the next reload began already.
        let isOvertaken = tab.version != version
        guard !isOvertaken || step == .reload && version > max(tab.shownVersion, tab.openedVersion) else { return }
        switch result {
        case .success(let contents):
            tab.shownVersion = version
            show(contents, of: folder, in: tab, step, order, memory, select, moment)
        case .failure(let error):
            guard !isOvertaken else { return }
            await refuse(error, folder, tab, side, step)
        }
    }

    /// Opens the folder that a side had at the last start. One that macOS asks about stays closed until
    /// the user opens it, for reading it now would make macOS ask something (build.yaml, finish line).
    func restore(_ side: Side) async {
        let tab = panes[side]!.tab
        guard asked.mayTouch(tab.folder) || isOnMissingDisk(tab.folder) else {
            tab.state = .closed(Message("msg.notOpened", ["folder": name(of: tab.folder)]))
            return
        }
        await load(tab, in: side, step: .restore)
    }

    private func show(
        _ contents: FolderContents, of folder: ItemPath, in tab: TabModel, _ step: Opening, _ order: SortOrder,
        _ memory: FolderMemory, _ select: [String], _ moment: UInt64
    ) {
        let isNew = step != .reload
        let sizesOfZip = contents.zip == nil ? nil : contents.sizes
        if isNew {
            leave(tab)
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
            if tab === self.tab { bar?.folderChanged() }
        }
        let isOtherList = tab.showsFlat != (contents.flat != nil)
        if isNew { tab.isFlat = false }
        tab.showsFlat = contents.flat != nil
        tab.flatIsCut = contents.flat?.isCut ?? false
        // What the user chose during a reload stays.
        if isNew {
            chooseView(of: tab, folder, contents.entries, memory, step)
            if tab.order != order { tab.order = order }
            let columns = memory.columns ?? preferences.columns
            if tab.columns != columns { tab.columns = columns }
        }
        tab.real = contents.real
        if tab.zip != contents.zip { tab.zip = contents.zip }
        if tab.disk != contents.disk { tab.disk = contents.disk }
        tab.state = .ready
        if let sizesOfZip { tab.sizes = sizesOfZip }
        // The marks go by the names of one folder. Going to or from the flat list is no change of the files.
        if isNew || !isOtherList && !tab.showsFlat {
            noteChanges(contents.entries, in: tab, isNew: isNew, memory)
        } else if tab.marks != TabMarks() {
            tab.marks = TabMarks()
        }
        if isNew { cellsOpened(folder, tab) }
        let before = tab.entries
        tab.use(contents.entries, listRules)
        if !isNew { cellsReloaded(tab, before) }
        if tab.order != order || order.column.part != nil { arrange(tab) }
        didOpen([tab.holder, tab.realHolder])
        if !linkedFolders.isEmpty { linkedFolders = [:] }
        if !select.isEmpty { self.select(select, in: tab) }
        bringBackKept(tab)
        if isOtherList, let flat = contents.flat { tellFlat(flat, folder) }
        gitChanged(tab)
        if isNew {
            tab.lastShown = folder
            if tab.zip == nil { visited(folder, step) }
            windowChanged()
            watch(since: moment)
        }
        countSizes(tab, onlyNew: !isNew)
        #if WERF_TEST
        if isNew {
            Probe.applied(tab.zip == nil ? .folderShown : .zipShown)
            Probe.dropped(tab.zip == nil ? .zipShown : .folderShown)
        }
        #endif
    }

    private func visited(_ folder: ItemPath, _ step: Opening) {
        guard folder != .trashList else { return }
        if step == .restore { return change(.folders) { FolderMemory.look(folder, in: &$0, now: $1) } }
        change(.folders) { FolderMemory.visit(folder, in: &$0, now: $1) }
    }

    /// The pane keeps its folder, or goes to the nearest one that exists (4.10).
    private func refuse(_ error: WerfError, _ folder: ItemPath, _ tab: TabModel, _ side: Side, _ step: Opening) async {
        if await refuseZip(error, folder, tab, side, step) { return }
        let name = name(of: folder)
        guard error.code == .gone else {
            if step == .back { _ = tab.history.goForward() }
            if step == .forward { _ = tab.history.goBack() }
            let isOwn = tab.folder == folder
            if error.detail == .protected { didRefuse(folder) }
            let message = Message(error.detail == .protected ? "msg.noAccess" : "msg.noRights", ["folder": name])
            if tab.entries.isEmpty, isOwn { tab.state = .closed(message) } else { tab.state = .ready }
            notice(message, action: error.detail == .protected ? .openPrivacy : nil, about: "folder-\(folder.text)")
            return
        }
        let nearest = await Self.nearest(to: folder.parent, home, files)
        let disk = await goneDisk(folder)
        await load(tab, in: side, folder: nearest, step: step == .reload ? .restore : step == .open ? .open : step)
        if step == .reload { visited(nearest, .reload) }
        if let disk {
            notice("msg.diskGone", ["disk": disk], about: "gone-\(disk)")
        } else {
            notice("msg.folderGone", ["folder": name], about: "gone-\(folder.text)")
        }
    }

    /// Reading a very large folder takes a while, so not on the main thread.
    nonisolated private static func nearest(to folder: ItemPath, _ home: ItemPath, _ files: any AppFiles) async -> ItemPath {
        await offMain { Folders.nearest(to: folder, home: home) { (try? files.browse($0)) != nil } }
    }

    /// The name of the disk that a folder was on, when the disk itself is gone.
    private func goneDisk(_ folder: ItemPath) async -> String? {
        if let known = knownDisks.first(where: { folder.isSameOrInside($0.mount) && !$0.mount.isRoot }) {
            return disks.contains(known) ? nil : known.name
        }
        let volumes = ItemPath.root.appending("Volumes")
        guard folder.isInside(volumes) else { return nil }
        let mount = volumes.appending(folder.parts[1])
        let files = files
        return await offMain { files.exists(mount) } ? nil : mount.name
    }

    func reload(_ tab: TabModel, select: [String] = []) {
        guard let side = side(of: tab) else {
            // One of the columns next to the one that works.
            if shownFolders.contains(where: { $0 === tab }) { read(tab) }
            return
        }
        if tab.state == .new { return }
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
            let isBelow = tab.isFlat && changed.contains { $0.isInside(tab.real) || $0.isInside(tab.folder) }
            if tab.isTrash || isBelow || changed.contains(tab.realHolder) || changed.contains(tab.holder) {
                await load(tab, in: side, step: .reload)
            }
            for column in tab.columnTabs where column !== tab && (changed.contains(column.realHolder) || changed.contains(column.holder)) { read(column) }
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
        if isShown(side) { goBehind(pane.tab) }
        pane.tabs.insert(tab, at: pane.front + 1)
        pane.front += 1
        Task { await load(tab, in: side, step: .open, select: select) }
        windowChanged()
    }

    func showTab(_ index: Int, in side: Side) {
        let pane = panes[side]!
        guard pane.tabs.indices.contains(index), pane.front != index else { return }
        goBehind(pane.tab)
        pane.front = index
        tabCameToFront(side, isChosen: true)
    }

    /// Another place in the row of its own pane, by dragging (US-58).
    func moveTab(_ id: String, to gap: Int, in side: Side) {
        let pane = panes[side]!
        guard let old = pane.tabs.firstIndex(where: { $0.id == id }), let new = TabOrder.place(of: old, into: gap) else { return }
        let front = pane.tab
        var tabs = pane.tabs
        tabs.insert(tabs.remove(at: old), at: min(new, tabs.count))
        pane.tabs = tabs
        pane.front = tabs.firstIndex { $0 === front } ?? 0
        windowChanged()
    }

    /// The user does not see this tab any more.
    private func goBehind(_ tab: TabModel) {
        leave(tab)
        tab.isBack = true
    }

    private func tabCameToFront(_ side: Side, isChosen: Bool) {
        let tab = panes[side]!.tab
        bar = nil
        Task {
            if !isChosen, tab.state == .new || !asked.mayTouch(tab.folder) { return await restore(side) }
            await load(tab, in: side, step: tab.state == .new ? .restore : .reload)
        }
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
        if wasFront, isShown(side) { leave(pane.tab) }
        pane.tabs.remove(at: index)
        if index < pane.front || pane.front == pane.tabs.count { pane.front -= 1 }
        if wasFront { tabCameToFront(side, isChosen: false) }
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
            walkedFrom = nil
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
        if window.showsSecondPane {
            goBehind(panes[.right]!.tab)
            leading = nil
        }
        window.showsSecondPane.toggle()
        if window.showsSecondPane {
            let tab = panes[.right]!.tab
            Task {
                if tab.state == .new || !asked.mayTouch(tab.folder) { return await restore(.right) }
                await load(tab, in: .right, step: .reload)
            }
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
        guard !tab.isTrash, tab.zip == nil else { return }
        change(.folders) { [folder = tab.folder] in
            FolderMemory(order: order).write(to: &$0, folder, now: $1)
        }
    }

    func toggle(_ column: Column, in side: Side? = nil) {
        let tab = panes[side ?? active]!.tab
        guard column != .name else { return }
        let columns = tab.columns.contains(column) ? tab.columns.filter { $0 != column } : tab.columns + [column]
        tab.columns = Column.allCases.filter(columns.contains) + columns.filter { $0.part != nil }
        if column == .git { gitChanged(tab) }
        guard !tab.isTrash, tab.zip == nil else { return }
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
        tab.arrange(listRules)
    }

    var listRules: TabModel.Rules { .init(showsHidden: window.showsHidden, now: now, texts: texts) }

    func toggleHidden() {
        window.showsHidden.toggle()
        for tab in allTabs.flatMap(\.columnTabs) where tab.state == .ready { tab.arrange(listRules) }
        for tab in frontTabs { countSizes(tab, onlyNew: true) }
        // The hidden folders are not in the flat list, or should go from it.
        for tab in frontTabs where tab.isFlat { reload(tab) }
        windowChanged()
    }

    // MARK: Selecting

    func select(_ ids: [String], in tab: TabModel) {
        let wanted = Set(ids)
        // A name is that of an item in the folder itself, also when the files of its subfolders stand in the list.
        let rows = tab.rows.filter { row in
            wanted.contains(row.id) || wanted.contains(row.name) && (!tab.showsFlat || tab.path(row).parent == tab.folder)
        }
        tab.selection = Set(rows.map(\.id))
        tab.hand = rows.first?.id
        tab.anchor = tab.hand
        tab.handIndex = nil
        tab.reveal = tab.hand
    }

    func selectAll() {
        tab.selection = Set(tab.rows.map(\.id))
        tab.hand = tab.hand ?? tab.rows.first?.id
    }

    /// Everything in view of the same kind as what is selected (US-66).
    func selectSame() { tab.selection = Listing.sameKind(tab.rows, as: tab.selection) }

    /// Up and Down: `extends` selects more, `onlyHand` moves the outline alone.
    func moveHand(_ distance: Int, extends: Bool = false, onlyHand: Bool = false) {
        let tab = tab
        guard !tab.rows.isEmpty else { return }
        #if WERF_TEST
        Probe.begin(.selected)
        #endif
        let next = tab.handRow.map { min(max($0 + distance, 0), tab.rows.count - 1) } ?? (distance > 0 ? 0 : tab.rows.count - 1)
        moveHand(toRow: next, extends: extends, onlyHand: onlyHand)
    }

    /// The four arrows through the icons, also from group to group (NAVIGATION 6).
    func moveHand(_ direction: GridLayout.Direction, extends: Bool = false, onlyHand: Bool = false) {
        guard let index = tab.handRow else { return moveHand(1, extends: extends, onlyHand: onlyHand) }
        #if WERF_TEST
        Probe.begin(.selected)
        #endif
        let grid = GridLayout(across: tab.across, count: tab.rows.count, groups: tab.groups.map(\.rows))
        moveHand(toRow: grid.next(index, direction), extends: extends, onlyHand: onlyHand)
    }

    private func moveHand(toRow next: Int, extends: Bool, onlyHand: Bool) {
        let tab = tab
        let id = tab.rows[next].id
        tab.hand = id
        tab.handIndex = next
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

    /// Counts the folders of a list, a few at a time, in the order of the list. With `onlyNew` a count
    /// that runs goes on, and the folders without a size join it.
    func countSizes(_ tab: TabModel, onlyNew: Bool = false) {
        if tab.zip != nil { return stopCounting(tab) }
        guard preferences.folderSizes || lens.name == .size, tab.state == .ready, frontTabs.contains(where: { $0 === tab }) else {
            stopCounting(tab)
            if !preferences.folderSizes, lens.name != .size, !tab.sizes.isEmpty { tab.sizes = [:] }
            return
        }
        if !onlyNew { stopCounting(tab) }
        count(
            tab.rows.filter { entry in
                !onlyNew || tab.sizes[entry.id] == nil && !tab.counting.contains(entry.id) && !tab.uncounted.contains(entry.id)
            }, in: tab)
    }

    private func stopCounting(_ tab: TabModel) {
        for one in tab.counts.values { one.cancel() }
        tab.counts = [:]
        tab.counted = []
        tab.showing?.cancel()
        tab.showing = nil
        tab.recounting?.cancel()
        tab.recounting = nil
        tab.toCount = []
        tab.changed = []
        tab.restsUntil = [:]
        tab.uncounted = []
        if !tab.counting.isEmpty { tab.counting = [] }
    }

    /// Adds these folders to those that wait for their count.
    private func count(_ entries: [FolderEntry], in tab: TabModel) {
        let asked = asked
        let work = entries.filter { $0.kind == .folder && asked.mayReadAll(of: tab.path($0)) }.map { ($0.id, tab.path($0)) }
        guard !work.isEmpty else { return }
        tab.counting.formUnion(work.map(\.0))
        tab.toCount = work.reversed() + tab.toCount
        startCounts(tab)
    }

    private func startCounts(_ tab: TabModel) {
        let files = files
        while tab.counts.count < 4, let (id, path) = tab.toCount.popLast() {
            if tab.counts[id] != nil { continue }
            // What changed until now is in this count.
            tab.changed.remove(id)
            tab.counts[id] = Task(priority: .utility) { [weak self, weak tab] in
                let start = ContinuousClock.now
                let size = await files.size(of: path)
                guard !Task.isCancelled, let self, let tab else { return }
                tab.counts[id] = nil
                // A folder that changes all the time takes at most half of the time of one reader.
                tab.restsUntil[id] = .now + min(max(ContinuousClock.now - start, .seconds(1)), .seconds(60))
                tab.counted.append((id, size))
                startCounts(tab)
                if tab.counts.isEmpty { showCounted(tab) } else { showCountedSoon(tab) }
            }
        }
    }

    /// Many small folders are shown together, so the list is not drawn for each.
    private func showCountedSoon(_ tab: TabModel) {
        guard tab.showing == nil else { return }
        tab.showing = Task { [weak self, weak tab] in
            do { try await Task.sleep(for: .milliseconds(50)) } catch { return }
            if let self, let tab { showCounted(tab) }
        }
    }

    private func showCounted(_ tab: TabModel) {
        tab.showing?.cancel()
        tab.showing = nil
        var sizes = tab.sizes
        var counting = tab.counting
        for (id, size) in tab.counted {
            sizes[id] = size
            if size == nil { tab.uncounted.insert(id) } else { tab.uncounted.remove(id) }
            counting.remove(id)
        }
        tab.counted = []
        tab.sizes = sizes
        tab.counting = counting
        if tab.order.column == .size || tab.group == .size { arrange(tab) }
        recountLater(tab)
    }

    /// Something changed deeper in these folders. A folder is counted again when its count has ended,
    /// at most once a second, and a folder that is not in the list is not counted at all.
    func recount(_ tab: TabModel, _ names: Set<String>) {
        guard preferences.folderSizes || lens.name == .size, tab.zip == nil else { return }
        for name in names where !tab.folders.contains(name) && tab.sizes[name] != nil {
            tab.sizes[name] = nil  // it is hidden now, and counted when it shows again
        }
        let shown = names.intersection(tab.folders)
        guard !shown.isEmpty else { return }
        tab.changed.formUnion(shown)
        recountLater(tab)
    }

    private func recountLater(_ tab: TabModel) {
        guard tab.recounting == nil else { return }
        // A folder that is being counted now waits for the end of that.
        let next = tab.changed.subtracting(tab.counting).map { tab.restsUntil[$0] ?? .now }.min()
        guard let next else { return }
        tab.recounting = Task { [weak self, weak tab] in
            do { try await Task.sleep(until: max(next, .now + .milliseconds(500))) } catch { return }
            guard let self, let tab else { return }
            tab.recounting = nil
            guard frontTabs.contains(where: { $0 === tab }) else { return }
            let now = ContinuousClock.now
            let due = tab.changed.subtracting(tab.counting).filter { tab.restsUntil[$0] ?? now <= now }
            tab.changed.subtract(due)
            count(tab.entries.filter { due.contains($0.id) }, in: tab)
            recountLater(tab)
        }
    }
}

/// What a folder has in it: on the disk, in the Trash of all disks, or in a zip.
/// How the files of all subfolders are read (US-63).
nonisolated struct FlatRule: Sendable {
    var showsHidden: Bool
    var asked: AskedFolders
}

/// What the user should know of such a list.
nonisolated struct FlatFacts: Equatable, Sendable {
    var isCut: Bool
    var unread: Int
}

nonisolated struct FolderContents: Sendable {
    var entries: [FolderEntry]
    var real: ItemPath
    var disk: DiskFacts?
    var zip: ItemPath?
    var sizes: [String: Int64] = [:]
    /// Only for the list of all subfolders; its items are in `entries`, in order.
    var flat: FlatFacts?

    static func read(
        _ folder: ItemPath, _ files: any AppFiles, trash: [ItemPath], _ order: SortOrder, flat: FlatRule? = nil
    ) -> Result<FolderContents, WerfError> {
        do {
            if folder != .trashList {
                if let place = ZipPlace.find(folder, files) {
                    let list = try ZipFolder(place, files)
                    let real = place.inside.reduce(files.real(place.zip)) { $0.appending($1) }
                    let disk = (try? files.volume(place.zip.parent)).map(DiskFacts.init)
                    return .success(FolderContents(entries: Listing.sorted(list.entries, by: order), real: real, disk: disk, zip: place.zip, sizes: list.sizes))
                }
                let disk = (try? files.volume(folder)).map(DiskFacts.init)
                if let flat {
                    let list = try FlatList(folder, showsHidden: flat.showsHidden, mayRead: flat.asked.mayTouch) { try files.browse($0) }
                    return .success(
                        FolderContents(
                            entries: Listing.sorted(list.entries, by: order), real: files.real(folder), disk: disk,
                            flat: FlatFacts(isCut: list.isCut, unread: list.unread)))
                }
                let entries = Listing.sorted(try files.browse(folder), by: order)
                return .success(FolderContents(entries: entries, real: files.real(folder), disk: disk))
            }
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
            return .success(FolderContents(entries: Listing.sorted(all, by: order), real: folder))
        } catch {
            return .failure(error as? WerfError ?? WerfError(.noAccess, path: folder))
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
