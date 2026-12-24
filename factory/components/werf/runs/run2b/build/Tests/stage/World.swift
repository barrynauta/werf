import AppKit
import Foundation
import UserNotifications
import WerfCore
import WerfSystem

/// The file system with what a pane needs besides (I1).
protocol AppFiles: FileSystem {
    nonisolated func browse(_ folder: ItemPath) throws -> [FolderEntry]
    /// The size of all that is in a folder; nothing when it cannot be counted.
    @concurrent nonisolated func size(of folder: ItemPath) async -> Int64?
}

extension AppFiles {
    nonisolated func exists(_ path: ItemPath) -> Bool { (try? read(path)) != nil }

    /// macOS or its rights keep Werf out, so it cannot tell what is there. That is not the same as gone.
    nonisolated func isClosed(_ path: ItemPath) -> Bool {
        do { _ = try read(try resolve(path)) } catch let error as WerfError { return error.code == .noAccess } catch {}
        return false
    }

    /// What a link leads to counts too.
    nonisolated func isFolder(_ path: ItemPath) -> Bool {
        guard let real = try? resolve(path) else { return false }
        return (try? read(real))?.kind == .folder
    }

    nonisolated func real(_ path: ItemPath) -> ItemPath { (try? resolve(path)) ?? path }
}

extension RealFileSystem: AppFiles {
    @concurrent
    nonisolated func size(of folder: ItemPath) async -> Int64? {
        sizeOfFolder(folder) { Task.isCancelled }
    }
}

enum WorldChange: Hashable { case disks, clouds, finder, time, access, wake, front }
enum EjectAnswer { case done, inUse }
enum SystemSetting { case fullDiskAccess, notifications }

/// All that Werf asks of the Mac around it. The test build has another one (5.9).
protocol World: AnyObject {
    var home: ItemPath { get }
    /// Where the apps are.
    var applications: ItemPath { get }
    var configFolder: URL { get }
    var stateFolder: URL { get }
    var files: any AppFiles { get }
    var clock: any WerfClock { get }
    var timeZone: TimeZone { get }
    var hasFullAccess: Bool { get }
    /// Whether macOS asks the user about some folders when there is no full access.
    var asksForFolders: Bool { get }
    /// Whether Werf is the application that the user works in.
    var isInFront: Bool { get }
    var onChange: (Set<WorldChange>) -> Void { get set }

    func start()
    func makeUserDataStore() throws -> any UserDataStore
    /// Comes from the list of macOS itself, so no disk can hold it up.
    func disks() -> [DiskInfo]
    func cloudDrives() async -> [CloudDrive]
    /// Nothing when Finder's list cannot be read. What `asked` does not let Werf touch is not looked up.
    func finderFavorites(_ asked: AskedFolders?) async -> [ItemPath]?
    func recentDocuments(_ asked: AskedFolders?) async -> [ItemPath]?

    /// Answers whether an app could open it.
    func open(_ item: ItemPath, with app: URL?) async -> Bool
    func startApp(_ item: ItemPath) async -> Bool
    func reveal(_ items: [ItemPath])
    func share(_ items: [ItemPath], from view: NSView, at place: NSRect)
    func open(_ setting: SystemSetting)
    func askForNotifications()
    /// Nothing while macOS was not asked yet.
    func mayNotify() async -> Bool?
    func notify(_ text: String)
    func eject(_ disk: DiskInfo) async -> EjectAnswer
    func search(_ search: FileSearch) async -> SearchAnswer
}

extension ItemPath {
    nonisolated var url: URL { URL(fileURLWithPath: absolute) }
    init?(_ url: URL) { self.init(absolute: url.path) }
}

/// This Mac.
final class MacWorld: World {
    let home: ItemPath
    let configFolder: URL
    let stateFolder: URL
    let files: any AppFiles
    let clock: any WerfClock = SystemClock()
    var onChange: (Set<WorldChange>) -> Void = { _ in }
    private var watcher: FolderWatcher?
    private var observers: [any NSObjectProtocol] = []

    init() throws {
        home = ItemPath(absolute: NSHomeDirectory()) ?? .root
        configFolder = home.appending(".config").appending("werf").url
        stateFolder = home.appending("Library").appending("Application Support").appending("Werf").url
        files = try RealFileSystem(root: "/", trash: .macOS(home: home))
    }

    let applications = ItemPath.root.appending("Applications")
    var timeZone: TimeZone { .current }
    var hasFullAccess: Bool { MacPlaces.hasFullAccess(home: home) }
    let asksForFolders = true
    var isInFront: Bool { NSApp.isActive }

    func start() {
        let center = NSWorkspace.shared.notificationCenter
        func on(_ center: NotificationCenter, _ names: [Notification.Name], _ change: WorldChange) {
            for name in names {
                observers.append(
                    center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                        MainActor.assumeIsolated {
                            if change == .time { NSTimeZone.resetSystemTimeZone() }
                            self?.onChange([change])
                        }
                    })
            }
        }
        on(center, [NSWorkspace.didMountNotification, NSWorkspace.didUnmountNotification, NSWorkspace.didRenameVolumeNotification], .disks)
        on(center, [NSWorkspace.didWakeNotification], .wake)
        on(.default, [.NSSystemTimeZoneDidChange, .NSCalendarDayChanged, .NSSystemClockDidChange, NSLocale.currentLocaleDidChangeNotification], .time)
        on(.default, [NSApplication.didBecomeActiveNotification], .front)
        let providers = home.absolute + "/Library/CloudStorage"
        let watcher = FolderWatcher { [weak self] folders in
            let isCloud = folders.contains { $0.hasPrefix(providers) }
            Task { @MainActor in self?.onChange(isCloud ? [.clouds] : [.finder]) }
        }
        watcher.watch([MacPlaces.finderListFolder(home: home)])
        self.watcher = watcher
    }

    func makeUserDataStore() throws -> any UserDataStore { try UserDataFolder(configFolder) }
    func disks() -> [DiskInfo] { MacPlaces.disks() }
    func cloudDrives() async -> [CloudDrive] {
        let home = home
        return await offMain { MacPlaces.cloudDrives(home: home) }
    }
    func finderFavorites(_ asked: AskedFolders?) async -> [ItemPath]? {
        let home = home
        return await offMain { MacPlaces.finderFavorites(home: home) { asked?.mayTouch($0) ?? false } }
    }
    func recentDocuments(_ asked: AskedFolders?) async -> [ItemPath]? {
        let home = home
        return await offMain { MacPlaces.recentDocuments(home: home) { asked?.mayTouch($0) ?? false } }
    }

    func open(_ item: ItemPath, with app: URL?) async -> Bool {
        let found = await offMain { app ?? NSWorkspace.shared.urlForApplication(toOpen: item.url) }
        guard let app = found else { return false }
        let how = NSWorkspace.OpenConfiguration()
        return (try? await NSWorkspace.shared.open([item.url], withApplicationAt: app, configuration: how)) != nil
    }

    func startApp(_ item: ItemPath) async -> Bool {
        (try? await NSWorkspace.shared.openApplication(at: item.url, configuration: .init())) != nil
    }

    func reveal(_ items: [ItemPath]) { NSWorkspace.shared.activateFileViewerSelecting(items.map(\.url)) }

    func share(_ items: [ItemPath], from view: NSView, at place: NSRect) {
        NSSharingServicePicker(items: items.map(\.url)).show(relativeTo: place, of: view, preferredEdge: .minY)
    }

    func open(_ setting: SystemSetting) {
        let place =
            switch setting {
            case .fullDiskAccess: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
            case .notifications: "x-apple.systempreferences:com.apple.Notifications-Settings.extension"
            }
        if let url = URL(string: place) { NSWorkspace.shared.open(url) }
    }

    func askForNotifications() {
        Task { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) }
    }

    func mayNotify() async -> Bool? {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: nil
        case .denied: false
        default: true
        }
    }

    func notify(_ text: String) {
        let content = UNMutableNotificationContent()
        content.body = text
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        Task { try? await UNUserNotificationCenter.current().add(request) }
    }

    func eject(_ disk: DiskInfo) async -> EjectAnswer {
        do {
            try await FileManager.default.unmountVolume(at: disk.mount.url, options: [.allPartitionsAndEjectDisk, .withoutUI])
            return .done
        } catch {
            return .inUse
        }
    }

    func search(_ search: FileSearch) async -> SearchAnswer {
        let files = files
        if let folder = search.folder, let disk = await offMain({ try? files.volume(folder) }), await !Spotlight.indexes(disk.mount.absolute) {
            return .notIndexed(disk: disks().first { $0.mount == disk.mount }?.name ?? disk.mount.name)
        }
        let query = search.query(now: clock.now, timeZone: timeZone)
        let found = await withLimit(FileSearch.patience, clock) {
            await Spotlight.search(query, in: search.folder?.absolute)
        }
        guard let found, let places = found else { return .noAnswer }
        return await Self.answer(places, search, files)
    }

    /// The first results as rows. Of each one only its name and marks are read.
    @concurrent
    nonisolated private static func answer(
        _ places: [String], _ search: FileSearch, _ files: any AppFiles
    ) async -> SearchAnswer {
        let hits = places.lazy.compactMap { ItemPath(absolute: $0) }.prefix(FileSearch.most).map { path in
            Hit(
                path: path, isOnlineOnly: files.isOnlineOnly(path),
                isInName: WordMatch.matches(search.words, path.name))
        }
        return .found(Array(hits), total: places.count)
    }
}

/// The result of some work, or nothing when it takes longer than a limit on Werf's clock.
func withLimit<T: Sendable>(
    _ seconds: TimeInterval, _ clock: any WerfClock, _ work: @escaping @Sendable () async -> T
) async -> T? {
    let start = clock.now
    // The work cannot always be stopped, so its answer is waited for apart from its end.
    let (answers, feed) = AsyncStream.makeStream(of: T?.self)
    let working = Task { feed.yield(await work()) }
    let watching = Task {
        while clock.now.timeIntervalSince(start) < seconds {
            do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
        }
        feed.yield(nil)
    }
    defer {
        working.cancel()
        watching.cancel()
    }
    for await answer in answers { return answer }
    return nil
}
