import AppKit
import Observation
import WerfCore
import WerfSystem

/// Not the one of Foundation.
typealias SortOrder = WerfCore.SortOrder

enum Side: String, CaseIterable {
    case left, right
    var other: Side { self == .left ? .right : .left }
}

/// The parts of the window that can have the keyboard, in their order (NAVIGATION 2).
enum Area: CaseIterable {
    case toolbar, places, sidebar, left, right, notices, status, panel

    var side: Side? { self == .left ? .left : self == .right ? .right : nil }
    init(_ side: Side) { self = side == .left ? .left : .right }
}

/// A problem or something to know, above the status line until the user closes it (P1).
struct Notice: Identifiable {
    enum Action { case openPrivacy, openNotifications, showPlan }
    let id: Int
    var message: Message
    var action: Action?
    /// Notices about the same thing replace each other, and go when the cause is gone.
    var about: String?
}

struct Toast: Identifiable, Equatable {
    let id: Int
    var message: Message
}

enum Panel: Equatable {
    case queue
    case moves
    case compare(Int)
    case report(Report)
}

/// All that the window shows, and the only place that acts for the user.
@Observable
final class AppModel {
    @ObservationIgnored let world: any World
    @ObservationIgnored let store: StateFolder
    @ObservationIgnored let log: LogFolder
    @ObservationIgnored let data: UserData
    @ObservationIgnored var queue: WerfCore.OperationQueue
    @ObservationIgnored var saving: Task<Void, Never>?
    @ObservationIgnored var watcher: FolderWatcher?
    @ObservationIgnored var sources: [String: any DispatchSourceFileSystemObject] = [:]
    @ObservationIgnored private var lastID = 0

    var texts: Texts
    var preferences = Preferences()
    var keys = KeyMap()
    var window: WindowState
    var panes: [Side: PaneModel]
    var active = Side.left
    var area = Area.left
    /// The control in hand in an area that is not a pane.
    var hand = 0
    var showsHand = false
    var controls: [Area: [ControlRef]] = [:]
    var panel: Panel?

    // The places around the panes.
    var places: [SavedFolder] = []
    var missing: Set<ItemPath> = []
    var disks: [DiskInfo] = []
    var clouds: [CloudDrive] = []
    var favorites: [Favorite] = []
    var finderFavorites: [ItemPath] = []
    /// The day of the last list, when Finder's favorites cannot be read now.
    var favoritesFrom: Date?
    var favoritesWereNeverRead = false
    var recentFolders: [ItemPath] = []
    var recentDocuments: [ItemPath] = []
    var documentsAreReadable = true
    var trash = TrashState()
    var hasFullAccess = true
    var mayNotify: Bool?
    /// The command whose new key is waited for in the settings, and why the last one was refused.
    var recording: Command?
    var keyRefusal: (command: Command, message: Message)?

    // What Werf says.
    var notices: [Notice] = []
    var toast: Toast?

    var bar: BarModel?
    var ghosts: OpenPlan?
    var runs: [RunInfo] = []
    var moves = MovesModel()
    var undoTitle: String?
    var dropLine: DropLine?
    var isFinishing = false
    var isReady = false
    /// Counts up when the time or the zone changed, so that dates are drawn again.
    var timeTick = 0

    @ObservationIgnored var undoNotes: [RunID: RunNote] = [:]
    @ObservationIgnored var startOfWork: [RunID: Duration] = [:]
    /// Which sources of the open plan are folders.
    @ObservationIgnored var ghostFolders: Set<ItemPath> = []
    /// A drag that started here also landed here.
    @ObservationIgnored var isDropInside = false
    @ObservationIgnored var trashWasEmptied = false
    @ObservationIgnored var deletedNow: Set<ItemPath> = []
    @ObservationIgnored var cut: (count: Int, items: [ItemPath])?
    @ObservationIgnored var openAlert: OpenAlert?
    @ObservationIgnored var folderVersions: [ItemPath: Int] = [:]
    @ObservationIgnored var askedForNotifications = false
    @ObservationIgnored var onQuit: () -> Void = {}
    @ObservationIgnored var onQuitCancelled: () -> Void = {}
    @ObservationIgnored weak var mainWindow: MainWindow?
    @ObservationIgnored var look: LookModel?

    init(world: any World, texts: Texts) throws {
        self.world = world
        self.texts = texts
        store = try StateFolder(world.stateFolder)
        log = try LogFolder(world.stateFolder.appending(path: "log"))
        data = UserData(store: try world.makeUserDataStore(), clock: world.clock)
        let downloads = world.home.appending("Downloads")
        window = WindowState(left: world.home, right: downloads)
        panes = [
            .left: PaneModel(.left, [TabModel(world.home)]), .right: PaneModel(.right, [TabModel(downloads)]),
        ]
        queue = WerfCore.OperationQueue(fs: world.files, store: store, clock: world.clock)
        let (events, feed) = AsyncStream.makeStream(of: RunEvent.self)
        queue = WerfCore.OperationQueue(
            fs: world.files, store: store, clock: world.clock, settings: coreSettings, emit: { feed.yield($0) })
        Task { [weak self] in for await event in events { self?.take(event) } }
    }

    var home: ItemPath { world.home }
    var files: any AppFiles { world.files }
    var now: Date { world.clock.now }
    var pane: PaneModel { panes[active]! }
    var otherPane: PaneModel { panes[active.other]! }
    var tab: TabModel { pane.tab }

    var coreSettings: Settings {
        preferences.settings(ownFolders: [world.configFolder, world.stateFolder].compactMap { ItemPath($0) }.map(files.real))
    }
    var planner: Planner { Planner(fs: files, settings: coreSettings) }

    func nextID() -> Int {
        lastID += 1
        return lastID
    }

    // MARK: Start

    /// Reads the user's data and shows the window; the folders follow by themselves.
    func start() {
        var told = data.readAll()
        #if WERF_TEST
        (world as? TestWorld)?.onHeldSaves = { [weak self] in self?.saveAll() }
        if let test = world as? TestWorld { data.isHeld = { [weak test] in test?.holds($0) ?? false } }
        #endif
        texts.timeZone = world.timeZone
        hasFullAccess = world.hasFullAccess
        preferences = Preferences(data[.settings])
        keys = KeyMap(changes: preferences.keys)
        let isFirst = !data[.window].exists && !data[.places].exists
        window.read(data[.window])
        // The Trash is no folder on the disk; the rest is checked when it is read.
        panes[.left] = PaneModel(.left, window.left.tabs.map { TabModel($0.folder, id: $0.id) }, front: window.left.front)
        panes[.right] = PaneModel(.right, window.right.tabs.map { TabModel($0.folder, id: $0.id) }, front: window.right.front)
        active = window.isRightActive && window.showsSecondPane ? .right : .left
        area = Area(active)
        refreshDisks()
        refreshClouds()
        refreshFinder()
        if !data[.places].exists, data[.places].entries.isEmpty { told += makePlaces() }
        readPlaces()
        for notice in told { tell(notice) }
        if isFirst, !hasFullAccess { notice("msg.firstStart", action: .openPrivacy, about: "access") }
        world.onChange = { [weak self] in self?.worldChanged($0) }
        watcher = FolderWatcher { [weak self] folders in
            Task { @MainActor in self?.foldersChanged(folders) }
        }
        applySettings()
        world.start()
        log.add([LogLine(time: now, kind: "start", result: .done)])
        Task {
            await recover()
            for side in Side.allCases where side == .left || window.showsSecondPane {
                await load(panes[side]!.tab, in: side, step: .restore)
            }
            isReady = true
            refreshTrash()
            watch()
        }
    }

    private func applySettings() {
        let settings = coreSettings
        Task { await queue.use(settings) }
    }

    // MARK: The user's data

    /// Changes one of the files and says what went wrong.
    func change(_ kind: DataFiles.Kind, _ body: (inout DataDocument, Date) -> Void) {
        for notice in data.change(kind, body) { tell(notice) }
        refresh(from: kind)
    }

    func saveAll() { for notice in data.saveAll() { tell(notice) } }

    /// The window is saved a moment after its last change, for a drag changes it many times.
    func windowChanged() {
        saving?.cancel()
        saving = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
            self?.saveWindow()
        }
    }

    func saveWindow() {
        saving?.cancel()
        for side in Side.allCases {
            let pane = panes[side]!
            let saved = WindowState.Pane(tabs: pane.tabs.map { .init(id: $0.id, folder: $0.folder) }, front: pane.front)
            if side == .left { window.left = saved } else { window.right = saved }
        }
        window.isRightActive = active == .right
        for notice in data.change(.window, { [window] in window.write(to: &$0, now: $1) }) { tell(notice) }
    }

    func set(_ name: String, _ value: JSONValue?) {
        change(.settings) { document, now in
            guard let value else { return document.remove(name) }
            var entry = document[name] ?? DataEntry(id: name)
            entry["value"] = value
            document.set(entry, now: now)
        }
    }

    /// Takes over what a file says now.
    func refresh(from kind: DataFiles.Kind) {
        switch kind {
        case .settings:
            let old = preferences
            preferences = Preferences(data[.settings])
            keys = KeyMap(changes: preferences.keys)
            applySettings()
            if old.columns != preferences.columns { for tab in allTabs { useMemory(of: tab) } }
            if old.folderSizes != preferences.folderSizes { for tab in frontTabs { countSizes(tab) } }
            refreshRecent()
        case .places: readPlaces()
        case .favorites: favorites = Favorites.merged(finder: finderFavorites, data[.favorites])
        case .folders: refreshRecent()
        default: break
        }
    }

    private func dataFolderChanged() {
        for kind in DataFiles.Kind.allCases where kind != .window {
            let before = data[kind]
            for notice in data.read(kind) { tell(notice) }
            if data[kind] != before { refresh(from: kind) }
        }
    }

    // MARK: Changes from outside (6.3)

    private func worldChanged(_ changes: Set<WorldChange>) {
        if changes.contains(.time) {
            texts.timeZone = world.timeZone
            if !(world is MacWorld) || texts.locale != .current { texts.locale = .current }
            timeTick += 1
            refreshMoves()
        }
        if changes.contains(.access) || changes.contains(.front) {
            hasFullAccess = world.hasFullAccess
            if hasFullAccess { closeNotice(about: "access") }
        }
        if !changes.isDisjoint(with: [.disks]) { refreshDisks() }
        if changes.contains(.clouds) { refreshClouds() }
        if !changes.isDisjoint(with: [.finder, .access]) { refreshFinder() }
        if !changes.isDisjoint(with: [.disks, .clouds, .access, .wake]) {
            readPlaces()
            for tab in frontTabs { reload(tab) }
            refreshTrash()
        }
        if changes.contains(.front), world.isInFront {
            reloadNetworkFolders()
            checkNotifications()
        }
    }

    /// Which folders macOS must tell about: those that are open, the data folder and the Trash.
    func watch(since moment: UInt64? = nil) {
        var wanted: Set<String> = [world.configFolder.path]
        for tab in frontTabs where !tab.isTrash {
            guard disk(of: tab.folder)?.hasEvents ?? true else { continue }
            wanted.insert(files.real(tab.folder).absolute)
        }
        for place in trashFolders() { wanted.insert(place.absolute) }
        for step in ghosts?.ghost.plan.steps ?? [] {
            for place in [step.source, step.target] { if let place { wanted.insert(place.parent.absolute) } }
        }
        for place in places { wanted.insert(files.real(place.folder.parent).absolute) }
        // The parent of a place is only watched for the place itself. The top of the disk and the
        // home folder see too much happen for that.
        let tops: Set<String> = ["/", files.real(home).absolute]
        let open = Set(frontTabs.map { files.real($0.folder).absolute })
        watcher?.watch(wanted.filter { !tops.contains($0) || open.contains($0) }, since: moment)
        watchFoldersThemselves(open)
    }

    /// The events do not tell when an open folder itself goes away or is moved.
    private func watchFoldersThemselves(_ open: Set<String>) {
        for (place, source) in sources where !open.contains(place) {
            source.cancel()
            sources[place] = nil
        }
        for place in open where sources[place] == nil {
            let file = Darwin.open(place, O_EVTONLY)
            guard file >= 0 else { continue }
            let source = DispatchSource.makeFileSystemObjectSource(
                fileDescriptor: file, eventMask: [.delete, .rename, .revoke], queue: .main)
            source.setEventHandler { [weak self] in
                guard let self else { return }
                sources[place]?.cancel()
                sources[place] = nil
                foldersChanged([place])
            }
            source.setCancelHandler { close(file) }
            source.resume()
            sources[place] = source
        }
    }

    private func foldersChanged(_ folders: [String]) {
        let config = files.real(ItemPath(world.configFolder) ?? .root).absolute
        if folders.contains(where: { $0 == config || $0 == world.configFolder.path }) { dataFolderChanged() }
        for tab in frontTabs {
            if tab.isTrash {
                if folders.contains(where: { place in trashFolders().contains { place == $0.absolute } }) { reload(tab) }
                continue
            }
            let real = files.real(tab.folder).absolute
            if folders.contains(real) || !files.exists(tab.folder) { reload(tab) }
            let below = folders.filter { $0.hasPrefix(real + "/") }.compactMap { place in
                place.dropFirst(real.count + 1).split(separator: "/").first.map(String.init)
            }
            if !below.isEmpty { recount(tab, Set(below)) }
        }
        let trash = trashFolders().map(\.absolute)
        if folders.contains(where: { folder in trash.contains { folder == $0 || folder.hasPrefix($0 + "/") } }) {
            refreshTrash()
        }
        checkPlaces()
        checkGhosts()
    }

    private func reloadNetworkFolders() {
        for tab in frontTabs where disk(of: tab.folder)?.hasEvents == false { reload(tab) }
    }

    var allTabs: [TabModel] { Side.allCases.flatMap { panes[$0]!.tabs } }
    /// The tabs that the user sees.
    var frontTabs: [TabModel] { shownSides.map { panes[$0]!.tab } }
    var shownSides: [Side] { window.showsSecondPane ? [.left, .right] : [.left] }
    func side(of tab: TabModel) -> Side? { Side.allCases.first { side in panes[side]!.tabs.contains { $0 === tab } } }

    /// Whether a side is on the screen. With the second pane hidden the left one stays.
    func isShown(_ side: Side) -> Bool { shownSides.contains(side) }

    // MARK: Saying something (P1)

    func say(_ key: String, _ values: [String: String] = [:]) { say(Message(key, values)) }

    /// It worked, or nothing happened: goes away by itself.
    func say(_ message: Message) {
        let new = Toast(id: nextID(), message: message)
        toast = new
        announce(texts[message])
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(NSWorkspace.shared.isVoiceOverEnabled ? 12 : 4))
            if self?.toast?.id == new.id { self?.toast = nil }
        }
    }

    func notice(_ key: String, _ values: [String: String] = [:], action: Notice.Action? = nil, about: String? = nil) {
        notice(Message(key, values), action: action, about: about)
    }

    func notice(_ message: Message, action: Notice.Action? = nil, about: String? = nil) {
        let about = about ?? texts[message]
        notices.removeAll { $0.about == about }
        notices.append(Notice(id: nextID(), message: message, action: action, about: about))
        announce(texts[message])
    }

    func closeNotice(_ id: Int) { notices.removeAll { $0.id == id } }
    func closeNotice(about: String) { notices.removeAll { $0.about == about } }

    func checkNotifications() { Task { mayNotify = await world.mayNotify() } }

    func press(_ notice: Notice) {
        switch notice.action {
        case .openPrivacy: world.open(.fullDiskAccess)
        case .openNotifications: world.open(.notifications)
        case .showPlan: showPlanAgain()
        case nil: break
        }
    }

    private func announce(_ text: String) {
        NSAccessibility.post(
            element: NSApp.mainWindow ?? NSApp as Any, notification: .announcementRequested,
            userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }

    private func tell(_ notice: DataNotice) {
        func what(_ kind: DataFiles.Kind) -> String { texts["data.kind.\(kind)"] }
        switch notice {
        case .broken(let kind, let file): self.notice("data.broken", ["what": what(kind), "file": file])
        case .newer(let file): self.notice("data.newer", ["file": file])
        case .conflict(let kind, let file):
            let what = what(kind)
            self.notice("data.conflict", ["what": what.prefix(1).uppercased() + what.dropFirst(), "file": file])
        case .notSaved(let kind, let code):
            let reason = texts[Reasons.message(code, nil, .init())]
            self.notice("data.notSaved", ["what": what(kind), "reason": reason], about: "save-\(kind)")
        }
    }

    /// The name of a folder as a person sees it.
    func name(of folder: ItemPath) -> String {
        if folder == .trashList { return texts["trash.name"] }
        if folder == home { return texts["places.home"] }
        if let disk = disks.first(where: { $0.mount == folder }) { return disk.name }
        if let drive = clouds.first(where: { $0.folder == folder }) { return drive.name }
        return ItemName.visible(folder.name)
    }

    func disk(of folder: ItemPath) -> DiskInfo? {
        guard let mount = try? files.volume(folder).mount else { return nil }
        return disks.first { $0.mount == mount }
    }

    func diskName(_ place: ItemPath?) -> String {
        guard let place else { return "" }
        if let disk = disks.first(where: { $0.mount == place }) ?? disk(of: place) { return disk.name }
        return place.isRoot ? disks.first { $0.kind == .start }?.name ?? "/" : place.name
    }
}

extension ItemPath {
    /// The Trash of all disks as one list. No item can have this name (WRF-R28).
    nonisolated static let trashList = ItemPath.root.appending("\u{1}Trash")
}
