import AppKit
import Foundation
import Network
import UserNotifications
import WerfCore
import WerfSystem

/// The file system with what a pane needs besides (I1).
protocol AppFiles: FileSystem {
    nonisolated func browse(_ folder: ItemPath) throws -> [FolderEntry]
    /// The size of all that is in a folder; nothing when it cannot be counted.
    @concurrent nonisolated func size(of folder: ItemPath) async -> Int64?
    /// The tags of a folder on another computer, which `browse` leaves out; nothing for any other.
    nonisolated func lateTags(_ entries: [FolderEntry], in folder: ItemPath) -> [String: [FileTag]]?
    /// The folders of which `browse` reads no tag, for macOS would ask the user about them.
    nonisolated func use(_ asked: AskedFolders)
}

/// What macOS says about a file in a cloud drive (WRF-R20).
nonisolated struct CloudFacts: Equatable, Sendable {
    var isOnlineOnly = false
    /// Whether it is completely in the cloud.
    var isUploaded = true
    var offersKeep = true
    var offersRemove = true
}

/// What Spotlight knows of a file.
nonisolated enum FileMetadata: Equatable, Sendable {
    struct Value: Equatable, Sendable {
        /// The name that Spotlight uses, and the one that a person reads.
        var name: String
        var label: String
        var value: JSONValue
    }
    /// The disk has no index.
    case notIndexed
    case values([Value])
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

enum WorldChange: Hashable { case disks, clouds, finder, time, access, wake, front, look, network }
enum EjectAnswer { case done, inUse }
enum SystemSetting: String { case fullDiskAccess, filesAndFolders, notifications }

/// All that Werf asks of the Mac around it. The test build has another one (5.9).
protocol World: AnyObject, Sendable {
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

    // The terminal and Claude (US-15 to US-22)

    /// WerfLink in the bundle.
    var helper: String { get }
    /// Where the start file of zsh and the plugin for Claude Code are.
    var resources: URL { get }
    /// The user's own shell.
    var shell: String { get }
    /// The values that every program in a tab starts with.
    var environment: [String: String] { get }
    /// The names of the terminals that are installed, the start value first.
    func terminals() -> [String]
    func open(_ folder: ItemPath, in terminal: String) async -> Bool
    /// The program of Claude Code, when it is on this Mac.
    func claude() async -> String?
    /// Where Claude Code keeps the files of its sessions, and what macOS says about their apps.
    var sessions: SessionFolder { get }
    var sessionsPlace: String { get }
    var callers: CallerCheck { get }
    /// Whether AirDrop could be asked to send these.
    func airDrop(_ items: [ItemPath], from view: NSView?)
    func openLink(_ url: URL)
    /// Brings the app that a session runs in to the front, in Warp with the tab of that session.
    func bringForward(_ session: ProcessKey)

    // Cloud files, tags, metadata and themes (US-24 to US-34)

    /// What each file in a cloud drive offers. Asking downloads nothing.
    func cloudFacts(_ items: [ItemPath]) async -> [ItemPath: CloudFacts]
    /// Leaves the file only in the cloud. Throws `cannotKeep` when macOS refuses.
    func removeDownload(_ item: ItemPath) async throws
    var isOffline: Bool { get }
    /// The tags that Finder knows.
    func finderTags() async -> [FileTag]
    func metadata(_ item: ItemPath) async -> FileMetadata
    /// Light or dark, and the accent colour of macOS.
    var look: MacLook { get }
    /// Whether macOS is asked to leave out what moves.
    var reducesMotion: Bool { get }
    /// The git that is installed; nothing without one.
    func git() async -> String?
    /// A look by git starts now.
    nonisolated func gitStarts(_ folder: ItemPath)
    func open(_ address: WebAddress)

    // Plugins (US-46 to US-53)

    /// The home folders whose `.claude` no plugin touches, the one of Werf's user first.
    var pluginHomes: [URL] { get }
    /// How a plugin sees this Mac.
    var pluginAround: PluginHost.Around { get }
    /// Times that are not those of 5.10.
    var pluginLimits: PluginHost.Limits { get }
    func saw(_ event: PluginEvent)

    /// Where the press that is being handled now came from (6.5).
    var press: PressSource { get }
}

extension World {
    /// The folder of Claude Code itself. No plan of a session may touch it.
    var claudeFolder: ItemPath { home.appending(".claude") }

    /// What git says about a folder, within the time that Werf gives it.
    func gitStatus(of folder: ItemPath) async -> Result<GitStatus, GitSilence> {
        guard let git = await git() else { return .failure(.missing) }
        let clock = clock
        let end = clock.now + GitCall.limit
        let reader = GitReader(git: git, helper: helper, environment: environment) { [self] in gitStarts(folder) }
        return await Task.detached { reader.status(of: folder.absolute) { clock.now >= end } }.value
    }
}

/// The event that is being handled now, so that a press can be told from one that a program sent.
enum Presses {
    private static var current: NSEvent?

    static func during<T>(_ event: NSEvent, _ act: () -> T) -> T {
        let before = current
        current = event
        defer { current = before }
        return act()
    }

    static var source: PressSource {
        guard let current, [.keyDown, .leftMouseDown, .leftMouseUp].contains(current.type) else { return .accessTool }
        // macOS notes which program made an event. One from the keyboard, the mouse or the trackpad has none.
        guard let event = current.cgEvent else { return .program }
        return event.getIntegerValueField(.eventSourceUnixProcessID) == 0 ? .real : .program
    }
}

/// The external terminals that open a folder that they are given.
enum Terminals {
    static let all = [
        ("Terminal", "com.apple.Terminal"), ("iTerm", "com.googlecode.iterm2"), ("Warp", "dev.warp.Warp-Stable"),
        ("Ghostty", "com.mitchellh.ghostty"),
    ]

    static func place(_ name: String) -> URL? {
        all.first { $0.0 == name }.flatMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0.1) }
    }
}

/// What a program in a tab knows from its start: the user's own values, and nothing of the program
/// that started Werf.
nonisolated enum TabEnvironment {
    static let kept: Set<String> = ["USER", "LOGNAME", "PATH", "TMPDIR", "LANG", "SSH_AUTH_SOCK", "XPC_FLAGS", "__CF_USER_TEXT_ENCODING"]

    static func make(home: String, shell: String, from own: [String: String] = ProcessInfo.processInfo.environment) -> [String: String] {
        var all = own.filter { kept.contains($0.key) || $0.key.hasPrefix("LC_") }
        all["HOME"] = home
        all["SHELL"] = shell
        all["TERM"] = "xterm-256color"
        all["COLORTERM"] = "truecolor"
        all["TERM_PROGRAM"] = "Werf"
        if all["PATH"] == nil { all["PATH"] = "/usr/bin:/bin:/usr/sbin:/sbin" }
        if all["LANG"] == nil {
            let own = Locale.current.identifier.prefix { $0 != "@" } + ".UTF-8"
            all["LANG"] = FileManager.default.fileExists(atPath: "/usr/share/locale/\(own)") ? String(own) : "en_US.UTF-8"
        }
        return all
    }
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
    /// Only listens to what macOS says about the network; it connects to nothing.
    private let network = NWPathMonitor()
    private(set) var isOffline = false
    private var looking: NSKeyValueObservation?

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
        on(.default, [NSColor.systemColorsDidChangeNotification], .look)
        looking = NSApp.observe(\.effectiveAppearance) { [weak self] _, _ in Task { @MainActor in self?.onChange([.look]) } }
        network.pathUpdateHandler = { [weak self] path in
            let isOffline = path.status != .satisfied
            Task { @MainActor in
                guard let self, self.isOffline != isOffline else { return }
                self.isOffline = isOffline
                self.onChange([.network])
            }
        }
        network.start(queue: .main)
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
            case .filesAndFolders: "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders"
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
                isInName: search.isForTag || WordMatch.matches(search.words, path.name))
        }
        return .found(Array(hits), total: places.count)
    }
}

// MARK: - The terminal and Claude on this Mac

extension MacWorld {
    var helper: String { Bundle.main.bundlePath + "/Contents/Helpers/WerfLink" }
    var resources: URL { Bundle.main.resourceURL ?? Bundle.main.bundleURL }

    var shell: String {
        guard let user = getpwuid(getuid()), let shell = user.pointee.pw_shell else { return "/bin/zsh" }
        let path = String(cString: shell)
        return path.isEmpty ? "/bin/zsh" : path
    }

    var environment: [String: String] { TabEnvironment.make(home: home.absolute, shell: shell) }

    func terminals() -> [String] { Terminals.all.map(\.0).filter { Terminals.place($0) != nil } }

    func open(_ folder: ItemPath, in terminal: String) async -> Bool {
        guard let app = Terminals.place(terminal) else { return false }
        return (try? await NSWorkspace.shared.open([folder.url], withApplicationAt: app, configuration: .init())) != nil
    }

    /// First the places where its installers put it, then what the user's own shell knows.
    func claude() async -> String? {
        let places = [".local/bin/claude", ".claude/local/claude"].map { "\(home.absolute)/\($0)" } + ["/opt/homebrew/bin/claude", "/usr/local/bin/claude"]
        let (helper, shell, environment, folder) = (helper, shell, environment, home.absolute)
        return await offMain {
            if let place = places.first(where: FileManager.default.isExecutableFile(atPath:)) { return place }
            let answer = Programs.run(
                helper, ["shell", shell, "-l", "-i", "-c", "command -v claude"], environment: environment, folder: folder,
                patience: .seconds(5))
            guard answer.end == .code(0) else { return nil }
            return answer.output.split(separator: "\n").map(String.init).last { $0.hasPrefix("/") && FileManager.default.isExecutableFile(atPath: $0) }
        }
    }

    var sessionsPlace: String { claudeFolder.appending("sessions").absolute }
    var sessions: SessionFolder { SessionFolder(sessionsPlace) }
    var callers: CallerCheck { CallerCheck() }

    func airDrop(_ items: [ItemPath], from view: NSView?) {
        NSSharingService(named: .sendViaAirDrop)?.perform(withItems: items.map(\.url))
    }

    func openLink(_ url: URL) { NSWorkspace.shared.open(url) }

    func bringForward(_ session: ProcessKey) {
        // A session in tmux or screen has no app around it, so there is nothing to bring.
        guard Processes.isAlive(session), let app = Processes.app(session.pid), app != Bundle.main.bundlePath else { return }
        let place = URL(fileURLWithPath: app)
        let how = NSWorkspace.OpenConfiguration()
        how.activates = true
        if Bundle(url: place)?.bundleIdentifier?.hasPrefix("dev.warp.") == true,
            let tab = TabAddress.inWarp(Processes.value(TabAddress.warp, of: session.pid)) {
            NSWorkspace.shared.open([tab], withApplicationAt: place, configuration: how)
        } else {
            NSWorkspace.shared.openApplication(at: place, configuration: how)
        }
    }

    var press: PressSource { Presses.source }

    var pluginHomes: [URL] { [home.url] }
    var pluginAround: PluginHost.Around { .init(home: home.absolute) }
    var pluginLimits: PluginHost.Limits { .init() }
    func saw(_ event: PluginEvent) {}

    // MARK: Cloud files

    func cloudFacts(_ items: [ItemPath]) async -> [ItemPath: CloudFacts] {
        let files = files
        return await offMain {
            var all: [ItemPath: CloudFacts] = [:]
            for item in items {
                let keys: Set<URLResourceKey> = [.isUbiquitousItemKey, .ubiquitousItemIsUploadedKey]
                let values = try? item.url.resourceValues(forKeys: keys)
                let isManaged = values?.isUbiquitousItem == true
                all[item] = CloudFacts(
                    isOnlineOnly: files.isOnlineOnly(item), isUploaded: values?.ubiquitousItemIsUploaded ?? false, offersKeep: isManaged,
                    offersRemove: isManaged)
            }
            return all
        }
    }

    func removeDownload(_ item: ItemPath) async throws {
        try await Task.detached { try FileManager.default.evictUbiquitousItem(at: item.url) }.value
        // The drive does it a moment later.
        let end = ContinuousClock.now + .seconds(10)
        let files = files
        while await offMain({ !files.isOnlineOnly(item) }) {
            guard ContinuousClock.now < end else { throw WerfError(.cannotKeep, path: item) }
            try await Task.sleep(for: .milliseconds(100))
        }
    }

    // MARK: Tags, metadata and looks

    /// The favorite tags of Finder and its seven colours. Finder has no open list of all its tags, so
    /// the others come from the folders that are open.
    func finderTags() async -> [FileTag] {
        let labels = NSWorkspace.shared.fileLabels
        let standard = labels.enumerated().dropFirst().map { FileTag($0.element, color: $0.offset) }
        let favorites = CFPreferencesCopyAppValue("FavoriteTagNames" as CFString, "com.apple.finder" as CFString) as? [String] ?? []
        let named = favorites.filter { !$0.isEmpty }.map { name in standard.first { $0.isSame(as: name) } ?? FileTag(name) }
        let all = named + (standard.isEmpty ? FileTag.ofMacOS : FileTag.ofMacOS.compactMap { one in standard.first { $0.color == one.color } })
        return FileTag.known([], unsorted: all)
    }

    func metadata(_ item: ItemPath) async -> FileMetadata {
        let files = files
        if let disk = await offMain({ try? files.volume(item) }), await !Spotlight.indexes(disk.mount.absolute) { return .notIndexed }
        return await offMain { FileMetadata(reading: item) }
    }

    var look: MacLook {
        let isDark = NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        // Without a choice macOS has blue, and then the theme has its own.
        let hasChoice = UserDefaults.standard.object(forKey: "AppleAccentColor") != nil
        return MacLook(isDark: isDark, accent: hasChoice ? NSColor.controlAccentColor.theme : nil)
    }

    var reducesMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    func git() async -> String? { await offMain { GitReader.installed() } }
    nonisolated func gitStarts(_ folder: ItemPath) {}
    func open(_ address: WebAddress) { if let url = URL(string: address.text) { NSWorkspace.shared.open(url) } }
}

extension FileMetadata {
    /// Everything that Spotlight has, in a form that can be shown.
    nonisolated init(reading item: ItemPath) {
        self = .values(
            Spotlight.metadata(item.absolute).map { Value(name: $0.name, label: $0.label, value: Self.plain($0.value)) })
    }

    nonisolated private static func plain(_ value: Any) -> JSONValue {
        switch value {
        case let list as [Any]: .array(list.map(plain))
        case let date as Date: .string(date.formatted(.iso8601))
        case let text as String: .string(text)
        case let number as NSNumber:
            CFGetTypeID(number) == CFBooleanGetTypeID()
                ? .bool(number.boolValue) : CFNumberIsFloatType(number) ? .number(number.doubleValue) : .int(number.int64Value)
        default: .string("\(value)")
        }
    }
}

extension NSColor {
    /// The same colour in the parts that the core counts with.
    var theme: ThemeColor? {
        usingColorSpace(.sRGB).map {
            ThemeColor(red: $0.redComponent, green: $0.greenComponent, blue: $0.blueComponent, alpha: $0.alphaComponent)
        }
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
