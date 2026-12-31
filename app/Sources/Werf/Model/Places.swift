import AppKit
import WerfCore
import WerfSystem

/// The sections of the sidebar in their order (SC3, D18).
enum SideSection: Hashable, CaseIterable {
    case workspaces, favorites, devices, shared, cloud, sessions, recent, tags
    /// A section of a plugin (US-49).
    case plugin(PluginPart)

    /// Those of Werf itself.
    static let allCases: [SideSection] = [.workspaces, .favorites, .devices, .shared, .cloud, .sessions, .recent, .tags]
    var part: PluginPart? { if case .plugin(let part) = self { part } else { nil } }

    /// Its name in the files, in the state of the test build and in the identifiers.
    var rawValue: String {
        switch self {
        case .workspaces: "workspaces"
        case .favorites: "favorites"
        case .devices: "devices"
        case .shared: "shared"
        case .cloud: "cloud"
        case .sessions: "sessions"
        case .recent: "recent"
        case .tags: "tags"
        case .plugin(let part): part.key
        }
    }
}

/// One line under a title.
struct SideLine: Identifiable, Equatable {
    var section: SideSection
    var number: Int
    var title: String
    var icon: Theme.Icon
    var folder: ItemPath?
    var isDocument = false
    var favorite: Favorite?
    var disk: DiskInfo?
    /// A word behind the name, for a drive that is not available.
    var suffix: String?
    var session: Session?
    /// The line above the finished sessions, which folds them (US-59).
    var isFinished = false
    /// The title of the section itself.
    var isTitle = false
    /// The workspace, also of a pinned item.
    var workspace: Workspace?
    var pin: PinnedItem?
    var isMissing = false
    var tag: FileTag?
    /// What a plugin found, or a control of its section.
    var source: PluginSource.Line?
    enum Extra: String { case again, field }
    var extra: Extra?
    var id: String {
        let section = "sidebar:\(section.rawValue)"
        if isTitle { return "\(section):title" }
        if isFinished { return "\(section):finished" }
        if let extra { return "\(section):\(extra.rawValue)" }
        return pin == nil ? "\(section):\(number)" : "\(section):\(number):item:\(pinNumber)"
    }
    var pinNumber = 0
}

struct TrashState: Equatable {
    enum Reading: Equatable { case counting, known, unreadable }
    var reading = Reading.counting
    var entries: [TrashKeeper.Entry] = []
    var isBusy = false
    var isStale = false

    var size: Int64 { entries.reduce(0) { $0 + $1.size } }
    var isEmpty: Bool { entries.isEmpty }
    var canEmpty: Bool { reading == .known && !entries.isEmpty }
}

enum DropLine: Equatable {
    /// The place in the row where something would land, from 0.
    case places(Int)
    case favorites(Int)
    /// A new order of the workspaces, or of the items of one.
    case workspaces(Int)
    case pins(String, Int)
}

extension AppModel {
    // MARK: Disks, drives, Finder's lists

    /// Every disk that Werf saw, to name one that is gone.
    var knownDisks: [DiskInfo] { DiskMemory.known }

    func refreshDisks() {
        let new = world.disks()
        if new == disks, !disks.isEmpty { return }
        disks = new
        DiskMemory.known = new + DiskMemory.known.filter { old in !new.contains { $0.mount == old.mount } }
        refreshDiskFacts()
    }

    /// Asks each disk about itself, apart from the others, for one of them can hang.
    func refreshDiskFacts() {
        let mounts = Set(disks.map(\.mount))
        for mount in diskFacts.keys where !mounts.contains(mount) { diskFacts[mount] = nil }
        let files = files
        for mount in mounts where asked.mayTouch(mount) {
            lanes["disk \(mount.absolute)"].run {
                await offMain { (try? files.volume(mount)).map(DiskFacts.init) }
            } then: { [weak self] facts in
                guard let self, disks.contains(where: { $0.mount == mount }), diskFacts[mount] != facts else { return }
                diskFacts[mount] = facts
                trashFoldersChanged()
            }
        }
        guard world is MacWorld else { return }
        let place = home.appending("Library").appending("Mobile Documents").appending("com~apple~CloudDocs").appending(".Trash")
        guard hasFullAccess else { return iCloudTrash = nil }
        lanes["iCloud"].run {
            await offMain { FileManager.default.fileExists(atPath: place.absolute) }
        } then: { [weak self] isThere in
            guard let self else { return }
            let new = isThere && hasFullAccess ? place : nil
            guard new != iCloudTrash else { return }
            iCloudTrash = new
            trashFoldersChanged()
        }
    }

    private func trashFoldersChanged() {
        refreshTrash()
        for tab in frontTabs where tab.isTrash { reload(tab) }
        watch()
    }

    func refreshClouds() {
        let world = world
        lanes["clouds"].run { await world.cloudDrives() } then: { [weak self] in self?.use($0) }
    }

    private func use(_ found: [CloudDrive]) {
        // A drive that was there before and is not now: its app does not run.
        var memory = FinderMemory.read(store)
        let gone = memory.drives.filter { old in !found.contains { $0.name == old.name || $0.folder.absolute == old.folder } }
        clouds = found + gone.compactMap { old in
            ItemPath(absolute: old.folder).map { CloudDrive(name: old.name, folder: $0, isAvailable: false) }
        }
        if makesCloudPlaces {
            makesCloudPlaces = false
            let new = clouds.map { ($0.name, $0.folder) }
            if !new.isEmpty {
                for notice in makePlaces(new) { tell(notice) }
                readPlaces()
            }
        }
        let drives = found.map { FinderMemory.Drive(name: $0.name, folder: $0.folder.absolute) }
        guard world is MacWorld, drives != memory.drives, !drives.isEmpty else { return }
        memory.drives = drives + memory.drives.filter { old in !drives.contains { $0.name == old.name } }
        memory.write(store)
    }

    func refreshFinder() {
        let world = world
        lanes["finder"].run { [weak self] in await world.finderFavorites(self?.asked) } then: { [weak self] in self?.use($0) }
        refreshRecent()
    }

    private func use(_ list: [ItemPath]?) {
        var memory = FinderMemory.read(store)
        if let list {
            finderFavorites = list
            favoritesFrom = nil
            favoritesWereNeverRead = false
            if memory.favorites != list.map(\.absolute) || memory.read == nil {
                memory.favorites = list.map(\.absolute)
                memory.read = now
                memory.write(store)
            }
        } else {
            finderFavorites = memory.favorites.compactMap(ItemPath.init(absolute:))
            favoritesFrom = memory.read
            favoritesWereNeverRead = memory.read == nil
        }
        favorites = Favorites.merged(finder: finderFavorites, data[.favorites])
    }

    func refreshRecent() {
        let folders = FolderMemory.recent(data[.folders], count: preferences.recentCount)
        if folders != recentFolders { recentFolders = folders }
        let world = world
        lanes["documents"].run { [weak self] in await world.recentDocuments(self?.asked) } then: { [weak self] documents in
            guard let self else { return }
            documentsAreReadable = documents != nil
            recentDocuments = Array((documents ?? []).prefix(preferences.recentCount))
        }
    }

    /// The sections of Werf, with those of plugins after the sessions (SC3).
    var allSections: [SideSection] {
        SideSection.allCases.flatMap { $0 == .sessions ? [$0] + plugins.sources.map { .plugin($0.part) } : [$0] }
    }

    func title(_ section: SideSection) -> String {
        guard let part = section.part else { return texts["side.\(section.rawValue)"] }
        return plugins.sources.first { $0.part == part }?.title ?? part.name
    }

    var sections: [SideSection] {
        allSections.filter { section in
            guard !window.hiddenSections.contains(section.rawValue) else { return false }
            return section.part != nil || [.workspaces, .favorites, .recent, .sessions].contains(section) || !lines(section).isEmpty
        }
    }

    func lines(_ section: SideSection) -> [SideLine] {
        var lines: [SideLine] = []
        func add(_ title: String, _ icon: Theme.Icon, _ change: (inout SideLine) -> Void) {
            var line = SideLine(section: section, number: lines.count + 1, title: title, icon: icon)
            change(&line)
            lines.append(line)
        }
        switch section {
        case .workspaces:
            for (index, workspace) in workspaces.enumerated() {
                add(workspace.name, .workspace) {
                    $0.number = index + 1
                    $0.workspace = workspace
                }
                guard window.unfolded.contains(workspace.id) else { continue }
                for (place, pin) in workspace.items.enumerated() {
                    add(pin.name, Self.icon(of: pin)) {
                        $0.number = index + 1
                        $0.pinNumber = place + 1
                        ($0.workspace, $0.pin) = (workspace, pin)
                        $0.isMissing = missingPins.contains(pin.id)
                    }
                }
            }
        case .tags: for tag in knownTags { add(tag.name, .tag) { $0.tag = tag } }
        case .favorites:
            for favorite in favorites {
                let name = favorite.isOwn ? favorite.name : name(of: favorite.folder)
                add(name, favorite.folder == home ? .home : .folder) { $0.folder = favorite.folder; $0.favorite = favorite }
            }
        case .devices, .shared:
            for disk in disks where (disk.kind == .start || disk.kind == .external) == (section == .devices) {
                add(disk.name, disk.kind == .start ? .disk : section == .devices ? .externalDisk : .shared) {
                    $0.folder = disk.mount
                    $0.disk = disk
                }
            }
        case .cloud:
            for drive in clouds {
                add(drive.name, .cloud) {
                    $0.folder = drive.folder
                    if !drive.isAvailable { $0.suffix = texts["side.driveUnavailable"] }
                }
            }
        case .sessions:
            // The finished ones are the last of the list, under a line of their own.
            let finished = claude.book.list.count { $0.ended != nil }
            for (index, session) in claude.book.list.enumerated() {
                if session.ended != nil {
                    if !lines.contains(where: \.isFinished) {
                        add(texts["sess.finishedCount", ["n": texts.number(finished)]], .claude) { $0.isFinished = true }
                    }
                    if !showsFinished { break }
                }
                add(session.title.nonEmpty ?? texts["sess.unknown"], .claude) {
                    $0.number = index + 1
                    $0.folder = session.folder
                    $0.session = session
                }
            }
        case .plugin(let part):
            let source = plugins.source(part)
            guard source.isOpen, let shown = plugins.sources.first(where: { $0.part == part }) else { break }
            add(texts["plug.source.again"], .folder) { $0.extra = .again }
            if let label = shown.entry.asks { add(ItemName.visible(label), .search) { $0.extra = .field } }
            for (index, line) in source.lines.enumerated() {
                add(line.title, .folder) {
                    $0.number = index + 1
                    $0.source = line
                    $0.folder = line.path
                    $0.isDocument = !line.isFolder
                }
            }
        case .recent:
            for folder in recentFolders { add(name(of: folder), .folder) { $0.folder = folder } }
            for file in recentDocuments { add(name(of: file), .folder) { $0.folder = file; $0.isDocument = true } }
        }
        return lines
    }

    private static func icon(of pin: PinnedItem) -> Theme.Icon {
        if let tab = pin.tab { return tab.kind == .claude ? .conversation : .terminal }
        guard case .item(let path) = pin.target else { return .webPage }
        return path.name.lowercased().hasSuffix(".app") ? .app : .file
    }

    /// The line under the title of a section, when there is something to say.
    func note(_ section: SideSection) -> Message? {
        switch section {
        case .favorites:
            if favoritesWereNeverRead { return Message("side.favoritesNone") }
            return favoritesFrom.map { Message("side.favoritesOld", ["date": texts.day($0)]) }
        case .sessions:
            if claude.book.isUnreadable { return Message("sess.unreadable") }
            return claude.book.list.isEmpty ? Message("sess.none") : nil
        case .recent:
            if !documentsAreReadable { return Message("side.documentsUnreadable") }
            return recentFolders.isEmpty && recentDocuments.isEmpty ? Message("side.recentEmpty") : nil
        case .plugin(let part):
            let source = plugins.source(part)
            let name = plugins.sources.first { $0.part == part }?.plugin ?? ""
            if source.showsAsking { return Message("plug.source.asking", ["name": name]) }
            if let reason = source.cannot { return Message("plug.cannot", ["name": name, "reason": reason]) }
            return source.isEmpty ? Message("plug.source.empty") : nil
        default: return nil
        }
    }

    func open(_ line: SideLine) {
        if line.isTitle { return fold(line.section, !isFolded(line.section)) }
        if line.isFinished { return foldFinished(showsFinished) }
        if let part = line.section.part {
            if let source = line.source { return openSource(source) }
            if line.extra == .again { askSource(part) } else { plugins.wantsField = part }
            return
        }
        if let workspace = line.workspace { return line.pin.map { show($0, of: workspace) } ?? open(workspace) }
        if let tag = line.tag { return find(tag) }
        if let session = line.session { return open(session) }
        guard let folder = line.folder else { return }
        if line.suffix != nil {
            return notice("side.driveUnavailable.help", ["drive": line.title], about: "drive-\(line.title)")
        }
        if line.isDocument { return openFile(folder) }
        go(to: folder)
    }

    func hide(_ section: SideSection) {
        window.hiddenSections.insert(section.rawValue)
        windowChanged()
        say("side.sectionHidden", ["section": title(section)])
    }

    func toggle(_ section: SideSection) {
        if window.hiddenSections.remove(section.rawValue) == nil { return hide(section) }
        windowChanged()
    }

    // MARK: Favorites

    func addFavorite(_ folder: ItemPath, at index: Int? = nil) async {
        let name = name(of: folder)
        let files = files
        guard await offMain({ files.isFolder(folder) }) else { return say("side.favoriteOnlyFolders") }
        var isNew = false
        change(.favorites) { [finderFavorites] in
            isNew = Favorites.add(folder, at: index, finder: finderFavorites, to: &$0, now: $1)
        }
        say(isNew ? "side.favoriteAdded" : "side.favoriteAlready", ["name": name])
    }

    func moveFavorite(_ id: String, before index: Int) {
        change(.favorites) { [finderFavorites] in
            Favorites.move(id, before: index, finder: finderFavorites, in: &$0, now: $1)
        }
    }

    func removeFavorite(_ favorite: Favorite) {
        change(.favorites) { [finderFavorites] in
            Favorites.remove(favorite.id, finder: finderFavorites, from: &$0, now: $1)
        }
        say("side.favoriteRemoved", ["name": favorite.name])
    }

    // MARK: Places (WRF-R07, WRF-R08)

    /// The places of the first start. The cloud drives follow when they are found.
    func makePlaces() -> [DataNotice] {
        makesCloudPlaces = true
        return makePlaces(
            [(texts["places.home"], home)] + ["Downloads", "Documents", "Desktop"].map { ($0, home.appending($0)) }
                + [("Applications", world.applications)])
    }

    private func makePlaces(_ folders: [(String, ItemPath)]) -> [DataNotice] {
        data.change(.places) { document, now in
            for (name, folder) in folders {
                _ = document.add(SavedFolder(name: name, folder: folder), at: nil, now: now)
            }
        }
    }

    func readPlaces() {
        places = data[.places].savedFolders
        checkPlaces()
    }

    /// Looks off the main thread whether the places are there, for a drive can be slow. A place that
    /// macOS would ask about counts as there, unless its disk is gone.
    func checkPlaces() {
        let files = files
        lanes["places"].run { [weak self] in
            guard let self else { return Set<ItemPath>() }
            let asked = asked
            let folders = Set(places.map(\.folder))
            let gone = folders.filter(isOnMissingDisk)
            let known = folders.subtracting(gone).filter(asked.mayTouch)
            return await offMain { gone.union(Self.missing(known, files)) }
        } then: { [weak self] gone in
            if let self, gone != missing { missing = gone }
        }
    }

    nonisolated private static func missing(_ folders: Set<ItemPath>, _ files: any AppFiles) -> Set<ItemPath> {
        folders.filter { folder in
            do { _ = try files.resolve(folder) } catch let error as WerfError { return error.code == .gone } catch {}
            return false
        }
    }

    func open(_ place: SavedFolder) {
        guard missing.contains(place.folder) else { return go(to: place.folder) }
        let files = files
        Task {
            if await offMain({ files.exists(place.folder) }) { return go(to: place.folder) }
            notice("places.missing.help", ["name": place.name], about: "place-\(place.id)")
        }
    }

    func addPlace(_ folder: ItemPath, at index: Int? = nil) async {
        let files = files
        guard await offMain({ files.isFolder(folder) }) else { return say("places.onlyFolders") }
        let name = name(of: folder)
        var isNew = false
        change(.places) { isNew = $0.add(SavedFolder(name: name, folder: folder), at: index, now: $1) }
        say(isNew ? "places.added" : "places.already", ["name": name])
        watch()
    }

    func movePlace(_ id: String, before index: Int) {
        change(.places) { document, _ in document.moveFolder(id, before: index) }
    }

    func removePlace(_ place: SavedFolder) {
        change(.places) { document, _ in document.remove(place.id) }
        say("places.removed", ["name": place.name])
    }

    // MARK: The Trash (6.13)

    /// The Trash of each disk that answered, and that macOS does not ask about first.
    var trashFolders: [ItemPath] {
        let asked = asked
        return disks.filter { asked.mayTouch($0.mount) }.compactMap { diskFacts[$0.mount]?.trash } + (iCloudTrash.map { [$0] } ?? [])
    }

    private var trashKeeper: TrashKeeper {
        let asked = asked
        return TrashKeeper(
            fs: files, disks: disks.map(\.mount).filter { asked.mayTouch($0) && diskFacts[$0] != nil },
            others: iCloudTrash.map { [$0] } ?? [])
    }

    func refreshTrash() {
        if trash.isBusy {
            trash.isStale = true
            return
        }
        // Before a disk answered there is nothing to count.
        guard !diskFacts.isEmpty else { return }
        trash.isBusy = true
        let keeper = trashKeeper
        Task {
            let result = await Self.count(keeper)
            var new = TrashState()
            if let result {
                new.reading = .known
                new.entries = result
            } else {
                new.reading = .unreadable
            }
            let isStale = trash.isStale
            if new.reading != trash.reading || new.entries != trash.entries || trash.isBusy { trash = new }
            if isStale { refreshTrash() }
        }
    }

    nonisolated private static func count(_ keeper: TrashKeeper) async -> [TrashKeeper.Entry]? {
        await offMain { try? keeper.list() }
    }

    func askToEmptyTrash() {
        guard trash.canEmpty else { return }
        let counted = trash.entries
        let size = texts.size(trash.size)
        let count = counted.count
        ask(
            Question(
                title: texts["empty.title"],
                lines: [
                    (texts.key("empty.body", count),
                     texts[texts.key("empty.body", count), ["n": texts.number(count), "size": size, "disks": texts["empty.disks"]]])
                ],
                go: "empty.go", picture: "trash-duck"),
            then: { [weak self] in self?.emptyTrash(counted) })
    }

    func emptyTrash(_ counted: [TrashKeeper.Entry]) {
        let plan = TrashKeeper.plan(counted)
        // From now on quit asks first, also while recovery still works.
        trackEmptying(plan)
        trash.reading = .counting
        Task {
            await recovery?.value
            let files = files
            let gone = await offMain { Self.below(counted.map(\.path), files) }
            do {
                let result = try await TrashKeeper.empty(counted, plan, in: queue, by: UserGesture())
                runs.removeAll { $0.id == plan.id }
                write(LogLine.lines(result, kind: "deleteNow", time: now))
                recorder?.forget(gone.filter { item in result.items.contains { $0.state == .done && $0.source.map(item.path.isSameOrInside) == true } })
                trashWasEmptied = true
                let left = result.items.filter { $0.state != .done }
                if left.isEmpty {
                    say("empty.done")
                } else {
                    var context = Reasons.Context()
                    context.kind = .deleteNow
                    panel = .report(
                        Report(
                            title: Message(texts.key("empty.left", left.count), ["n": texts.number(left.count)]),
                            lead: Message("result.left"),
                            rows: left.map { item in
                                Report.Row(
                                    name: item.source?.name ?? "", place: item.source,
                                    text: texts[Reasons.message(item.reason, item.detail, context)])
                            }))
                }
            } catch {
                runs.removeAll { $0.id == plan.id }
                report(error, about: nil)
            }
            startOfWork[plan.id] = nil
            refreshTrash()
            for tab in frontTabs where tab.isTrash { reload(tab) }
            await checkQuit()
        }
    }

    // MARK: Eject (WRF-R66)

    /// The disk in hand in the sidebar, else the one of the active pane.
    var diskToEject: DiskInfo? {
        if area == .sidebar, let line = sideLineInHand { return line.disk?.canEject == true ? line.disk : nil }
        let disk = disk(of: tab.folder)
        return disk?.canEject == true ? disk : nil
    }

    func eject(_ disk: DiskInfo) {
        Task {
            if await queue.uses(disk.mount) {
                return notice("side.ejectBusy", ["disk": disk.name], about: "eject-\(disk.name)")
            }
            if let ghosts, ghosts.uses(disk.mount) {
                return notice("side.ejectPlan", ["disk": disk.name], about: "eject-\(disk.name)")
            }
            // Werf itself must not keep the disk in use.
            ejecting = disk.mount
            for (place, source) in sources where ItemPath(absolute: place)?.isSameOrInside(disk.mount) == true {
                source.cancel()
                sources[place] = nil
            }
            watcher?.watch([])
            let answer = await world.eject(disk)
            ejecting = nil
            write(LogLine(time: now, kind: "eject", result: answer == .done ? .done : .refused))
            switch answer {
            case .done:
                closeNotice(about: "eject-\(disk.name)")
                refreshDisks()
                readPlaces()
                checkBoat()
                for tab in frontTabs where tab.folder.isSameOrInside(disk.mount) || tab.real.isSameOrInside(disk.mount) {
                    reload(tab)
                }
                refreshTrash()
                say("side.ejected", ["disk": disk.name])
            case .inUse:
                notice("side.ejectOther", ["disk": disk.name], about: "eject-\(disk.name)")
            }
            watch()
        }
    }
}

enum DiskMemory { static var known: [DiskInfo] = [] }

/// What Werf saw last of Finder's favorites and of the cloud drives, on this Mac only.
struct FinderMemory: Codable {
    struct Drive: Codable, Equatable {
        var name: String
        var folder: String
    }
    var favorites: [String] = []
    var read: Date?
    var drives: [Drive] = []

    static func read(_ store: StateFolder) -> FinderMemory { store.read(Self.self, "finder.json") ?? .init() }
    func write(_ store: StateFolder) { store.write(self, "finder.json") }
}
