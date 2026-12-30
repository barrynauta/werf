import AppKit
import WerfCore
import WerfSystem

/// The sections of the sidebar in their order (SC3, D18).
enum SideSection: String, CaseIterable {
    case favorites, devices, shared, cloud, recent
    var textKey: String { "side.\(rawValue)" }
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
    var id: String { "sidebar:\(section.rawValue):\(number)" }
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
    }

    func refreshClouds() {
        let found = world.cloudDrives()
        // A drive that was there before and is not now: its app does not run.
        var memory = FinderMemory.read(world.stateFolder)
        let gone = memory.drives.filter { old in !found.contains { $0.name == old.name || $0.folder.absolute == old.folder } }
        clouds = found + gone.compactMap { old in
            ItemPath(absolute: old.folder).map { CloudDrive(name: old.name, folder: $0, isAvailable: false) }
        }
        let drives = found.map { FinderMemory.Drive(name: $0.name, folder: $0.folder.absolute) }
        guard world is MacWorld, drives != memory.drives, !drives.isEmpty else { return }
        memory.drives = drives + memory.drives.filter { old in !drives.contains { $0.name == old.name } }
        memory.write(world.stateFolder)
    }

    func refreshFinder() {
        var memory = FinderMemory.read(world.stateFolder)
        if let list = world.finderFavorites() {
            finderFavorites = list
            favoritesFrom = nil
            favoritesWereNeverRead = false
            if memory.favorites != list.map(\.absolute) || memory.read == nil {
                memory.favorites = list.map(\.absolute)
                memory.read = now
                memory.write(world.stateFolder)
            }
        } else {
            finderFavorites = memory.favorites.compactMap(ItemPath.init(absolute:))
            favoritesFrom = memory.read
            favoritesWereNeverRead = memory.read == nil
        }
        favorites = Favorites.merged(finder: finderFavorites, data[.favorites])
        refreshRecent()
    }

    func refreshRecent() {
        let folders = FolderMemory.recent(data[.folders], count: preferences.recentCount)
        if folders != recentFolders { recentFolders = folders }
        let documents = world.recentDocuments()
        documentsAreReadable = documents != nil
        recentDocuments = Array((documents ?? []).prefix(preferences.recentCount))
    }

    var sections: [SideSection] {
        SideSection.allCases.filter { section in
            guard !window.hiddenSections.contains(section.rawValue) else { return false }
            return section == .favorites || section == .recent || !lines(section).isEmpty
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
        case .recent:
            for folder in recentFolders { add(name(of: folder), .folder) { $0.folder = folder } }
            for file in recentDocuments { add(name(of: file), .folder) { $0.folder = file; $0.isDocument = true } }
        }
        return lines
    }

    /// The line under the title of a section, when there is something to say.
    func note(_ section: SideSection) -> Message? {
        switch section {
        case .favorites:
            if favoritesWereNeverRead { return Message("side.favoritesNone") }
            return favoritesFrom.map { Message("side.favoritesOld", ["date": texts.day($0)]) }
        case .recent:
            if !documentsAreReadable { return Message("side.documentsUnreadable") }
            return recentFolders.isEmpty && recentDocuments.isEmpty ? Message("side.recentEmpty") : nil
        default: return nil
        }
    }

    func open(_ line: SideLine) {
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
        say("side.sectionHidden", ["section": texts[section.textKey]])
    }

    func toggle(_ section: SideSection) {
        if window.hiddenSections.remove(section.rawValue) == nil { return hide(section) }
        windowChanged()
    }

    // MARK: Favorites

    func addFavorite(_ folder: ItemPath, at index: Int? = nil) {
        let name = name(of: folder)
        guard files.isFolder(folder) else { return say("side.favoriteOnlyFolders") }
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

    func makePlaces() -> [DataNotice] {
        var folders = [(texts["places.home"], home)]
        folders += ["Downloads", "Documents", "Desktop"].map { ($0, home.appending($0)) }
        folders.append(("Applications", world.applications))
        folders += clouds.map { ($0.name, $0.folder) }
        return data.change(.places) { document, now in
            for (name, folder) in folders {
                _ = document.add(SavedFolder(name: name, folder: folder), at: nil, now: now)
            }
        }
    }

    func readPlaces() {
        places = data[.places].savedFolders
        checkPlaces()
    }

    /// Looks off the main thread whether the places are there, for a drive can be slow.
    func checkPlaces() {
        let folders = places.map(\.folder)
        let files = files
        Task {
            let gone = await Self.missing(folders, files)
            if gone != missing { missing = gone }
        }
    }

    @concurrent
    nonisolated private static func missing(_ folders: [ItemPath], _ files: any AppFiles) async -> Set<ItemPath> {
        Set(folders.filter { folder in
            do { _ = try files.resolve(folder) } catch let error as WerfError { return error.code == .gone } catch {}
            return false
        })
    }

    func open(_ place: SavedFolder) {
        if missing.contains(place.folder), !files.exists(place.folder) {
            return notice("places.missing.help", ["name": place.name], about: "place-\(place.id)")
        }
        go(to: place.folder)
    }

    func addPlace(_ folder: ItemPath, at index: Int? = nil) {
        guard files.isFolder(folder) else { return say("places.onlyFolders") }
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

    func trashFolders() -> [ItemPath] {
        var folders = disks.compactMap { try? files.volume($0.mount).trash }
        if let iCloud = iCloudTrash { folders.append(iCloud) }
        return folders
    }

    private var iCloudTrash: ItemPath? {
        guard world is MacWorld, hasFullAccess else { return nil }
        let place = home.appending("Library").appending("Mobile Documents").appending("com~apple~CloudDocs").appending(".Trash")
        return FileManager.default.fileExists(atPath: place.absolute) ? place : nil
    }

    private var trashKeeper: TrashKeeper {
        TrashKeeper(fs: files, disks: disks.map(\.mount), others: iCloudTrash.map { [$0] } ?? [])
    }

    func refreshTrash() {
        if trash.isBusy {
            trash.isStale = true
            return
        }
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

    @concurrent
    nonisolated private static func count(_ keeper: TrashKeeper) async -> [TrashKeeper.Entry]? { try? keeper.list() }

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

    private func emptyTrash(_ counted: [TrashKeeper.Entry]) {
        let keeper = trashKeeper
        Task {
            trash.reading = .counting
            do {
                let result = try await keeper.empty(counted, store: store, clock: world.clock, by: UserGesture())
                log.add(LogLine.lines(result, kind: "deleteNow", time: now))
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
                report(error, about: nil)
            }
            refreshTrash()
            for tab in frontTabs where tab.isTrash { reload(tab) }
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
            for (place, source) in sources where ItemPath(absolute: place)?.isSameOrInside(disk.mount) == true {
                source.cancel()
                sources[place] = nil
            }
            watcher?.watch([])
            let answer = await world.eject(disk)
            log.add([LogLine(time: now, kind: "eject", result: answer == .done ? .done : .refused)])
            switch answer {
            case .done:
                closeNotice(about: "eject-\(disk.name)")
                refreshDisks()
                readPlaces()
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

    private static func place(_ folder: URL) -> URL { folder.appending(path: "finder.json") }

    static func read(_ folder: URL) -> FinderMemory {
        (try? Data(contentsOf: place(folder))).flatMap { try? WerfJSON.decode(FinderMemory.self, from: $0) } ?? .init()
    }

    func write(_ folder: URL) {
        let place = Self.place(folder)
        try? WerfJSON.encode(self).write(to: place, options: .atomic)
        chmod(place.path, 0o600)
    }
}
