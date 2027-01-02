import AppKit
import Observation
import OSLog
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
    case toolbar, places, sidebar, boat, trash, left, compare, right, lowerLeft, lowerRight, lowerThird, notices, status, panel

    var side: Side? { self == .left ? .left : self == .right ? .right : nil }
    init(_ side: Side) { self = side == .left ? .left : .right }
}

/// A problem or something to know, above the status line until the user closes it (P1).
struct Notice: Identifiable {
    enum Action { case openPrivacy, openNotifications, showPlan }
    /// A button of its own, with its text key and what it does with this notice.
    struct Button {
        var label: Message
        var act: (Int) -> Void
        init(_ key: String, _ values: [String: String] = [:], _ act: @escaping (Int) -> Void) {
            label = Message(key, values)
            self.act = act
        }
    }
    let id: Int
    var message: Message
    var action: Action?
    var buttons: [Button] = []
    /// A second line, smaller.
    var explain: Message?
    /// One that waits for an answer has no cross, for closing is no answer.
    var hasClose = true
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
    case boat
    case changes
    case tags
}

/// What does not change of a disk while it is there.
nonisolated struct DiskFacts: Equatable, Sendable {
    var id: String
    var mount: ItemPath
    var trash: ItemPath?
    var tellsCapitals: Bool

    init(_ volume: Volume) { (id, mount, trash, tellsCapitals) = (volume.id, volume.mount, volume.trash, volume.isCaseSensitive) }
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
    /// What the watcher was told last.
    @ObservationIgnored var watched: Set<String> = []
    /// Open folders of which the file is being opened now, to watch the folder itself.
    @ObservationIgnored private var opening: Set<String> = []
    @ObservationIgnored private var watchFrom: UInt64?
    /// The disk that Werf lets go of.
    @ObservationIgnored var ejecting: ItemPath?
    @ObservationIgnored let lanes = Lanes()
    /// Ends when the runs that a crash stopped are settled. No change starts before that.
    @ObservationIgnored var recovery: Task<Void, Never>?
    /// The folders that macOS asks about and that the user opened, now or before the last quit (D48).
    @ObservationIgnored var openedFolders: Set<ItemPath> = [] { didSet { files.use(asked) } }
    /// The cloud drives get a place when they are found after the first start.
    @ObservationIgnored var makesCloudPlaces = false
    /// Which selected links lead to a folder.
    var linkedFolders: [ItemPath: Bool] = [:]
    @ObservationIgnored private var lastID = 0

    var texts: Texts
    var preferences = Preferences() {
        didSet { ZipDirectory.mostItems.withLock { $0 = preferences.zipMostItems } }
    }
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
    var disks: [DiskInfo] = [] { didSet { files.use(asked) } }
    /// What the disks said about themselves, by their top folder. One that did not answer is not here.
    var diskFacts: [ItemPath: DiskFacts] = [:]
    var iCloudTrash: ItemPath?
    var clouds: [CloudDrive] = [] { didSet { files.use(asked) } }
    var favorites: [Favorite] = []
    var finderFavorites: [ItemPath] = []
    /// The day of the last list, when Finder's favorites cannot be read now.
    var favoritesFrom: Date?
    var favoritesWereNeverRead = false
    var recentFolders: [ItemPath] = []
    var recentDocuments: [ItemPath] = []
    var documentsAreReadable = true
    var trash = TrashState()
    let boat = BoatModel()

    // The lower area and Claude.
    let lower = LowerModel()
    let claude = ClaudeModel()
    let changes = ChangesModel()
    let plugins = PluginsModel()

    // The preview, the cloud files, the tags and the workspaces.
    @ObservationIgnored private(set) lazy var preview = PreviewModel(self, .pane)
    let info = InfoModel()
    /// The active pane before a walk through the areas came past the other one.
    @ObservationIgnored var walkedFrom: Side?
    /// The new and the old file of "Compare".
    @ObservationIgnored private(set) lazy var compared = [PreviewModel(self, .compare), PreviewModel(self, .compare)]
    /// The files that come in for a preview now.
    var previewsLoading: Set<ItemPath> = []
    @ObservationIgnored var previewDownloads = PreviewDownloads()
    /// What macOS says about the selected files of a cloud drive.
    var cloudFacts: [ItemPath: CloudFacts] = [:]
    var keptFiles: Set<ItemPath> = []
    @ObservationIgnored var bringingBack: Set<ItemPath> = []
    var finderTags: [FileTag] = []
    var workspaces: [Workspace] = []
    /// The pinned items that are not there.
    var missingPins: Set<String> = []
    @ObservationIgnored var recorder: Recorder?
    @ObservationIgnored var linkDesk: LinkDesk?
    var hasFullAccess = true { didSet { files.use(asked) } }
    var mayNotify: Bool?
    /// The command whose new key is waited for in the settings, and why the last one was refused.
    /// The raw value of a command, or the key of an action of a plugin.
    var recording: String?
    var keyRefusal: (name: String, message: Message)?
    var settingsTab = SettingsTab.general

    // Compare, the lenses and the marks (build phase 4).
    var comparing: ComparingFolders?
    /// Whether the two folders look alike, and how many names are the same.
    var looksAlike: Int?
    /// The mark in hand on the divider, or under the pointer.
    var markInHand: String?
    var lens = LensState()
    /// A button of a lens is held down.
    @ObservationIgnored var lensIsPressed = false
    @ObservationIgnored var saidGitIsMissing = false
    @ObservationIgnored var marksTask: Task<Void, Never>?
    @ObservationIgnored var changingFiles: [String: any DispatchSourceFileSystemObject] = [:]
    @ObservationIgnored var ownTargets: [RunID: Set<ItemPath>] = [:]
    @ObservationIgnored var unpacked: [Unpacked] = []

    // What Werf says.
    var notices: [Notice] = []
    var toast: Toast?
    /// Something to know for some seconds, in the status line.
    var statusNote: Toast?

    // The other pane shows the selected folder (US-64).
    /// The pane that leads; nothing when the panes are on their own.
    var leading: Side?
    @ObservationIgnored var toFollow: ItemPath?
    /// The wait for the end of a walk through the list.
    @ObservationIgnored var following: Task<Void, Never>?
    /// The tab that follows and the folder that it got.
    @ObservationIgnored var followed: (tab: String, folder: ItemPath)?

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
    /// The list with ticks of the question that is open now (D10).
    @ObservationIgnored var checks: (any AlertKeys)?
    /// The last work goes on: a shell that ends now closes no tab.
    @ObservationIgnored var isEnding = false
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

    /// Werf's own folders, which are there since `init`.
    @ObservationIgnored private lazy var ownFolders = [world.configFolder, world.stateFolder].compactMap { ItemPath($0) }.map(files.real)
    var coreSettings: Settings {
        let state = ItemPath(world.stateFolder).map(files.real)
        return preferences.settings(ownFolders: ownFolders, pluginFresh: state?.appending(PluginPlace.fresh))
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
        openedFolders = Set(store.read(OpenedFolders.self, OpenedFolders.file)?.folders ?? [])
        preferences = Preferences(data[.settings])
        keys = KeyMap(changes: preferences.keys)
        let isFirst = !data[.window].exists && !data[.places].exists
        window.read(data[.window])
        lower.read(data[.window])
        // The Trash is no folder on the disk; the rest is checked when it is read.
        panes[.left] = PaneModel(.left, window.left.tabs.map(TabModel.init(saved:)), front: window.left.front)
        panes[.right] = PaneModel(.right, window.right.tabs.map(TabModel.init(saved:)), front: window.right.front)
        active = window.isRightActive && window.showsSecondPane ? .right : .left
        area = Area(active)
        refreshDisks()
        refreshClouds()
        refreshFinder()
        if !data[.places].exists, data[.places].entries.isEmpty { told += makePlaces() }
        readPlaces()
        for notice in told { tell(notice) }
        readBoat()
        readKept()
        readFinderTags()
        useTheme()
        readOwnPicture()
        if isFirst, !hasFullAccess { notice("msg.firstStart", action: .openPrivacy, about: "access") }
        world.onChange = { [weak self] in self?.worldChanged($0) }
        for side in Side.allCases { follow { [weak self] in self?.followColumns(side) } }
        follow { [weak self] in self?.followSelection() }
        follow { [weak self] in self?.updatePreview() }
        follow { [weak self] in self?.followCompare() }
        emptyPreviews()
        follow { [weak self] in self?.updateInfo() }
        follow { [weak self] in self?.readCloudFacts() }
        watcher = FolderWatcher { [weak self] folders in
            Task { @MainActor in self?.foldersChanged(folders) }
        }
        applySettings()
        Icons.shared.rule = { [weak self] in self?.asked }
        Thumbnails.shared.rule = { [weak self] in self?.asked }
        world.start()
        startClaude()
        readWorkspaces()
        startShells()
        write(LogLine(time: now, kind: "start", result: .done))
        // A disk that hangs, or a question of macOS, holds up only the part that waits for it.
        let recovery = Task { await recover() }
        self.recovery = recovery
        let starting = Task {
            await recovery.value
            await startPlugins()
        }
        let loading = shownSides.map { side in Task { await restore(side) } }
        watch()
        Task { [weak self] in
            guard let self else { return }
            await starting.value
            for one in loading { await one.value }
            // The lists around the panes mostly come at once. A slow one comes later.
            let end = ContinuousClock.now + .seconds(1)
            while lanes.areBusy(["clouds", "finder", "documents", "disk /"]), ContinuousClock.now < end {
                try? await Task.sleep(for: .milliseconds(5))
            }
            lower.followed = tab.holder
            isReady = true
            continueInView()
            follow { [weak self] in
                _ = self?.tab.holder
                Task { @MainActor in self?.activeFolderChanged() }
            }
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
        // Every change of the tab in front comes by here.
        for tab in lower.tabs where tab.isUnseen && isInView(tab) { tab.isUnseen = false }
        saving?.cancel()
        saving = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
            self?.saveWindow()
        }
    }

    func saveWindow() {
        keepPinnedTabs()
        saving?.cancel()
        for side in Side.allCases {
            let pane = panes[side]!
            // The tabs of sessions and of plans are not the user's own.
            let tabs = pane.tabs.filter { $0.owner == nil && !$0.isOfPlan }
            guard !tabs.isEmpty else { continue }
            let front = tabs.firstIndex { $0 === pane.tab } ?? pane.tabs.prefix(pane.front).count { $0.owner == nil && !$0.isOfPlan } - 1
            let saved = WindowState.Pane(tabs: tabs.map { .init(id: $0.id, folder: $0.holder, columnsFrom: $0.view == .columns ? $0.columnsFrom.flatMap(Self.outside($0)) : nil, selected: $0.zip?.name) }, front: max(front, 0))
            if side == .left { window.left = saved } else { window.right = saved }
        }
        window.isRightActive = active == .right
        for notice in data.change(
            .window,
            { [window, saved = lower.saved] in
                window.write(to: &$0, now: $1)
                saved.write(to: &$0, now: $1)
            })
         { tell(notice) }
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
            keys = KeyMap(changes: preferences.keys, actions: plugins.actions.map(\.id))
            applySettings()
            judgeAccess()
            if old.pluginsOn != preferences.pluginsOn || old.pluginMemoryMB != preferences.pluginMemoryMB || old.pluginDataMB != preferences.pluginDataMB
                || old.secretFiles != preferences.secretFiles
            { usePluginRules() }
            useRecorderRules()
            if old.terminalLines != preferences.terminalLines { for tab in lower.tabs { tab.screen?.keep(preferences.terminalLines) } }
            if old.changeLimits != preferences.changeLimits { recorder?.expire() }
            if old.columns != preferences.columns { for tab in allTabs { useMemory(of: tab) } }
            if old.folderSizes != preferences.folderSizes { for tab in frontTabs { countSizes(tab) } }
            if old.changeMarks != preferences.changeMarks, !preferences.changeMarks { for tab in allTabs.flatMap(\.columnTabs) { tab.marks = TabMarks() } }
            if old.theme != preferences.theme { useTheme() }
            if old.ownPicture != preferences.ownPicture { readOwnPicture() }
            if old.previewLimits != preferences.previewLimits { preview.lookAgain() }
            refreshRecent()
        case .places: readPlaces()
        case .favorites: favorites = Favorites.merged(finder: finderFavorites, data[.favorites])
        case .folders:
            refreshRecent()
            readKept()
        case .workspaces: readWorkspaces()
        case .stack: readBoat()
        case .permissions: judgeAccess()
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
            checkAges()
            for tab in lower.tabs { placePending(tab) }
        }
        if changes.contains(.wake) { checkAges(isForced: true) }
        if changes.contains(.look) { useTheme() }
        if changes.contains(.network) { networkChanged() }
        if world is MacWorld == false {
            refreshSessions()
            usePluginRules()
        }
        useRecorderRules()
        if changes.contains(.access) || changes.contains(.front) {
            hasFullAccess = world.hasFullAccess
            if hasFullAccess { closeNotice(about: "access") }
        }
        if !changes.isDisjoint(with: [.disks]) { refreshDisks() }
        if changes.contains(.clouds) { refreshClouds() }
        if !changes.isDisjoint(with: [.finder, .access]) { refreshFinder() }
        if !changes.isDisjoint(with: [.disks, .clouds, .access, .wake]) {
            readPlaces()
            for tab in frontTabs {
                tab.uncounted = []
                reload(tab)
            }
            refreshDiskFacts()
            refreshTrash()
            checkBoat()
            checkPins()
            watch()
        }
        if changes.contains(.front), !world.isInFront { letGo() }
        if changes.contains(.front), world.isInFront {
            reloadNetworkFolders()
            checkNotifications()
            readFinderTags()
            checkBoat()
            checkPins()
            refreshSessions()
        }
    }

    /// The folders for which macOS asks the user. Both worlds follow this one rule.
    var asked: AskedFolders {
        AskedFolders(
            isAsking: !hasFullAccess && world.asksForFolders, home: home,
            mounts: disks.filter { $0.kind != .start }.map(\.mount), clouds: clouds.map(\.folder), opened: openedFolders)
    }

    /// The user opened a folder. What macOS let Werf in to is followed from now on.
    func didOpen(_ folders: [ItemPath]) {
        var asked = asked
        guard asked.isAsking, folders.map({ asked.open($0) }).contains(true) else { return }
        remember(asked)
        refreshDiskFacts()
        checkPlaces()
        watch()
    }

    /// macOS keeps a folder closed that was open to Werf before, for the user changed that in System Settings.
    func didRefuse(_ folder: ItemPath) {
        var asked = asked
        if asked.isAsking, asked.close(folder) { remember(asked) }
    }

    private func remember(_ asked: AskedFolders) {
        let old = self.asked.remembered(home: home)
        openedFolders = asked.openedFolders
        let new = asked.remembered(home: home)
        if new != old { store.write(OpenedFolders(folders: new), OpenedFolders.file) }
    }

    /// Which folders macOS must tell about: those that are open, the data folder and the Trash.
    /// Nothing here asks a disk on the main thread, and nothing asks about a folder that the user did
    /// not open and that macOS would ask about.
    func watch(since moment: UInt64? = nil) {
        if let moment { watchFrom = min(watchFrom ?? moment, moment) }
        guard ejecting == nil else { return }
        let files = files
        lanes["watch"].run { [weak self] in
            guard let self else { return Set<String>() }
            let asked = asked
            let open = shownFolders.filter { !$0.isTrash && $0.state != .new && asked.mayTouch($0.holder) && asked.mayTouch($0.realHolder) }
            var wanted: Set<String> = [world.configFolder.path]
            wanted.formUnion(open.filter { disk(of: $0.holder)?.hasEvents ?? true }.map(\.realHolder.absolute))
            wanted.formUnion(open.compactMap(\.repository))
            wanted.formUnion(trashFolders.map(\.absolute))
            for step in ghosts?.ghost.plan.steps ?? [] {
                for place in [step.source, step.target] { if let place { wanted.insert(place.parent.absolute) } }
            }
            // The parent of a place is only watched for the place itself. The top of the disk and the
            // home folder see too much happen for that.
            let pinned = workspaces.flatMap(\.items).compactMap { item -> ItemPath? in if case .item(let path) = item.target { path } else { nil } }
            let parents = Set((places.map(\.folder) + boat.items.map(\.path) + pinned).map(\.parent)).filter { asked.mayTouch($0) && disk(of: $0)?.hasEvents ?? true }
            let shown = Set(open.map(\.realHolder.absolute))
            let home = home
            return await offMain { [wanted] in
                let tops: Set<String> = ["/", files.real(home).absolute]
                return wanted.union(parents.map { files.real($0).absolute }).filter { !tops.contains($0) || shown.contains($0) }
            }
        } then: { [weak self] wanted in
            guard let self, ejecting == nil else { return }
            watched = wanted
            watcher?.watch(wanted, since: watchFrom)
            watchFrom = nil
        }
        watchFoldersThemselves()
    }

    private var foldersToHold: Set<String> {
        guard watcher != nil, ejecting == nil else { return [] }
        let asked = asked
        return Set(
            shownFolders.filter { !$0.isTrash && $0.state != .new && asked.mayTouch($0.holder) && asked.mayTouch($0.realHolder) }
                .map(\.realHolder.absolute))
    }

    /// The events do not tell when an open folder itself goes away or is moved.
    private func watchFoldersThemselves() {
        let open = foldersToHold
        for (place, source) in sources where !open.contains(place) {
            source.cancel()
            sources[place] = nil
        }
        for place in open where sources[place] == nil && opening.insert(place).inserted {
            Task { [weak self] in
                let (file, isGone) = await offMain {
                    let file = Darwin.open(place, O_EVTONLY)
                    return (file, file < 0 && errno == ENOENT)
                }
                self?.opening.remove(place)
                guard file >= 0 else {
                    // It went away before it was watched.
                    if isGone { self?.foldersChanged([place]) }
                    return
                }
                guard let self, sources[place] == nil, foldersToHold.contains(place) else { return _ = close(file) }
                hold(place, file)
            }
        }
    }

    private func hold(_ place: String, _ file: Int32) {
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

    private func foldersChanged(_ folders: [String]) {
        let config = ownFolders.first?.absolute
        if folders.contains(where: { $0 == config || $0 == world.configFolder.path }) { dataFolderChanged() }
        let trash = trashFolders.map(\.absolute)
        for tab in shownFolders {
            if tab.isTrash {
                if folders.contains(where: trash.contains) { reload(tab) }
                continue
            }
            let real = tab.realHolder.absolute
            if tab.isFlat {
                if folders.contains(where: { $0 == real || $0.hasPrefix(real + "/") }) { rereadFlat(tab) }
                continue
            }
            if folders.contains(real) { reload(tab) }
            gitChanged(tab, folders)
            if tab.zip != nil { continue }
            let below = folders.filter { $0.hasPrefix(real + "/") }.compactMap { place in
                place.dropFirst(real.count + 1).split(separator: "/").first.map(String.init)
            }
            if !below.isEmpty {
                recount(tab, Set(below))
                changedBelow(tab, Set(below))
            }
        }
        if folders.contains(where: { folder in trash.contains { folder == $0 || folder.hasPrefix($0 + "/") } }) {
            refreshTrash()
        }
        checkOpenFolders()
        checkPlaces()
        checkPins()
        checkGhosts()
        checkBoat(changed: folders)
        recountInfo(folders)
    }

    /// An open folder can go away with a folder above it.
    private func checkOpenFolders() {
        let files = files
        lanes["open"].run { [weak self] in
            guard let self else { return Set<ItemPath>() }
            let asked = asked
            let open = frontTabs.filter { !$0.isTrash && $0.state == .ready }.map { $0.zip ?? $0.folder }.filter(asked.mayTouch)
            return await offMain { Set(open.filter { !files.exists($0) }) }
        } then: { [weak self] gone in
            guard let self, !gone.isEmpty else { return }
            for tab in frontTabs where gone.contains(tab.zip ?? tab.folder) { reload(tab) }
        }
    }

    private func reloadNetworkFolders() {
        for tab in frontTabs where disk(of: tab.folder)?.hasEvents == false { reload(tab) }
    }

    var allTabs: [TabModel] { Side.allCases.flatMap { panes[$0]!.tabs } }
    /// The tabs that the user sees.
    var frontTabs: [TabModel] { shownSides.map { panes[$0]!.tab } }
    /// Those, and the other columns next to them.
    var shownFolders: [TabModel] { frontTabs.flatMap(\.columnTabs) }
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

    func notice(
        _ message: Message, action: Notice.Action? = nil, about: String? = nil, buttons: [Notice.Button] = [],
        explain: Message? = nil, hasClose: Bool = true
    ) {
        let about = about ?? texts[message]
        notices.removeAll { $0.about == about }
        notices.append(
            Notice(
                id: nextID(), message: message, action: action, buttons: buttons, explain: explain, hasClose: hasClose, about: about))
        announce(texts[message])
    }

    func closeNotice(_ id: Int) { notices.removeAll { $0.id == id } }
    func closeNotice(about: String) { notices.removeAll { $0.about == about } }

    /// One event, for the log folder and for the log of macOS (6.9). Neither has a name or a path.
    func write(_ lines: LogLine...) { write(lines) }
    func write(_ lines: [LogLine]) {
        log.add(lines)
        for line in lines {
            Logger(subsystem: Bundle.main.bundleIdentifier ?? "be.nauta.werf", category: line.kind).log("\(line.plain, privacy: .public)")
        }
    }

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

    func tell(_ notice: DataNotice) {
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

    /// The disk of a folder, by what is known already: this never asks the disk.
    func disk(of folder: ItemPath) -> DiskInfo? {
        if let tab = allTabs.first(where: { $0.folder == folder }), let facts = tab.disk {
            return disks.first { $0.mount == facts.mount }
        }
        let place = folder.withoutPrivate
        func holds(_ disk: DiskInfo) -> Bool { place.isSameOrInside(disk.mount.withoutPrivate) }
        // A disk of the test can be a plain folder; then it is part of the disk around it.
        let found = disks.filter { holds($0) && diskFacts[$0.mount].map(\.mount) ?? $0.mount == $0.mount }
            .max { $0.mount.parts.count < $1.mount.parts.count }
        guard let found, found.mount.isRoot else { return found }
        let isGone = isOnMissingDisk(folder) || knownDisks.contains { !$0.mount.isRoot && holds($0) && !disks.contains($0) }
        return isGone ? nil : found
    }

    /// Whether a place is on a disk that is not there. The list of disks knows that without the disk.
    func isOnMissingDisk(_ folder: ItemPath) -> Bool {
        guard folder.parts.count > 1, folder.parts[0] == "Volumes" else { return false }
        let mount = ItemPath.root.appending("Volumes").appending(folder.parts[1])
        return !disks.contains { $0.mount == mount || $0.kind == .start && $0.name == mount.name }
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

/// The folders that macOS let Werf in to, for the next start (D48).
nonisolated private struct OpenedFolders: Codable {
    static let file = "opened.json"
    var folders: [ItemPath]
}
