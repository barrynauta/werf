import Foundation
import Synchronization
import Testing
import WerfCore

@testable import WerfSystem

/// A folder of its own that goes when the test ends.
private final class Place {
    let url: URL
    init() throws {
        url = FileManager.default.temporaryDirectory.resolvingSymlinksInPath().appending(path: "werf-part-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }
    deinit { try? FileManager.default.removeItem(at: url) }

    var path: ItemPath { ItemPath(absolute: url.path)! }
    func write(_ name: String, _ text: String = "") throws {
        let file = url.appending(path: name)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: file)
    }
    func rights(_ name: String) throws -> Int {
        try #require(FileManager.default.attributesOfItem(atPath: url.appending(path: name).path)[.posixPermissions] as? Int)
    }
}

/// The same tests for the data folder on disk and the one in memory (NAT-10).
@Suite struct UserDataStoreContract {
    @Test("Save, load, set aside and names", arguments: [true, false])
    func contract(isReal: Bool) throws {
        let place = try Place()
        let store: any UserDataStore = isReal ? try UserDataFolder(place.url.appending(path: "config")) : MemoryUserStore()
        #expect(try store.load("places.json") == nil && store.names().isEmpty)
        try store.save("places.json", Data("one".utf8))
        try store.save("places.json", Data("two".utf8))
        #expect(try store.load("places.json") == Data("two".utf8))
        try store.setAside("places.json", as: "places.json.broken-1")
        #expect(try store.load("places.json") == nil && store.load("places.json.broken-1") == Data("two".utf8))
        #expect(throws: (any Error).self) { try store.setAside("places.json", as: "x") }
        #expect(try store.names() == ["places.json.broken-1"])
        // The whole way, with a change from outside in between.
        let data = UserData(store: store, clock: SystemClock())
        data.change(.places) { _ = $0.add(SavedFolder(id: "a", name: "a", folder: ItemPath(absolute: "/a")!), at: nil, now: $1) }
        let other = UserData(store: store, clock: SystemClock())
        _ = other.readAll()
        other.change(.places) { _ = $0.add(SavedFolder(id: "b", name: "b", folder: ItemPath(absolute: "/b")!), at: nil, now: $1) }
        data.change(.places) { _ = $0.add(SavedFolder(id: "c", name: "c", folder: ItemPath(absolute: "/c")!), at: nil, now: $1) }
        #expect(data[.places].entries.map(\.id) == ["a", "b", "c"])
    }

    @Test("US-14/AC13, AC15: a save is one step, and only the user can read the files")
    func onDisk() throws {
        let place = try Place()
        let seen = Mutex<[String]>([])
        let config = place.url.appending(path: "config")
        let store = try UserDataFolder(config) { file, moment in
            let now = (try? String(contentsOf: config.appending(path: file), encoding: .utf8)) ?? "none"
            seen.withLock { $0.append("\(moment) \(now)") }
        }
        try store.save("settings.json", Data("one".utf8))
        try store.save("settings.json", Data("two".utf8))
        #expect(seen.withLock { $0 } == ["before none", "after one", "before one", "after two"])
        #expect(try place.rights("config") == 0o700 && place.rights("config/settings.json") == 0o600)
        #expect(try store.names() == ["settings.json"])
        try store.save("other.json", Data("three".utf8))
        #expect(throws: (any Error).self) { try store.setAside("settings.json", as: "other.json") }
        // A folder that anyone could read is closed at the next start.
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: config.path)
        _ = try UserDataFolder(config)
        #expect(try place.rights("config") == 0o700)
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: config.path)
        #expect(throws: WerfError.self) { try store.save("settings.json", Data()) }
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: config.path)
    }

    @Test("The log keeps five files of 1 MB")
    func log() throws {
        let place = try Place()
        let log = try LogFolder(place.url.appending(path: "log"))
        let line = LogLine(time: .now, kind: "copy", result: .done, count: 1)
        for _ in 0..<7 { log.add(Array(repeating: line, count: 9000)) }
        log.finish()
        #expect(try FileManager.default.contentsOfDirectory(atPath: place.url.appending(path: "log").path).count == 5)
        #expect(try place.rights("log/werf.log") == 0o600 && place.rights("log") == 0o700)
        #expect(log.contents().count > 4_000_000)
    }
}

@Suite struct FolderParts {
    @Test("A folder is read with dates, kinds, links and apps, and nothing is opened")
    func browse() throws {
        let place = try Place()
        try place.write("a.txt", "12345")
        try place.write(".hidden")
        try place.write("box/x")
        try place.write("Tool.app/Contents/Info.plist")
        try FileManager.default.createSymbolicLink(at: place.url.appending(path: "link"), withDestinationURL: place.url.appending(path: "box"))
        let files = try RealFileSystem(root: "/", trashName: ".werf-test-trash")
        let items = Dictionary(uniqueKeysWithValues: try files.browse(place.path).map { ($0.name, $0) })
        #expect(Set(items.keys) == ["a.txt", ".hidden", "box", "Tool.app", "link"])
        #expect(items["a.txt"]?.size == 5 && items["a.txt"]?.kind == .file && items["a.txt"]?.changed != nil && items["a.txt"]?.added != nil)
        #expect(items[".hidden"]?.isHidden == true && items["box"]?.standsAbove == true && items["box"]?.size == nil)
        #expect(items["Tool.app"]?.isPackage == true && items["link"]?.kind == .link)
        #expect(items.values.allSatisfy { !$0.kindName.isEmpty && !$0.isOnlineOnly })
        #expect(throws: WerfError.self) { try files.browse(place.path.appending("nothing")) }
        #expect(files.sizeOfFolder(place.path, isCancelled: { false }) == 5)
        for index in 0..<300 { try place.write("many/\(index)") }
        #expect(files.sizeOfFolder(place.path, isCancelled: { true }) == nil)
    }

    @Test("US-3/AC13: a change of another program is told", .timeLimit(.minutes(1)))
    func watch() async throws {
        let place = try Place()
        let (news, feed) = AsyncStream.makeStream(of: [String].self)
        let watcher = FolderWatcher { feed.yield($0) }
        watcher.watch([place.url.path])
        try await Task.sleep(for: .milliseconds(300))
        try place.write("new")
        // macOS names the real folder: /private/var for /var.
        for await folders in news where folders.contains(where: { $0.hasSuffix(place.url.path) }) { break }
        watcher.watch([])
    }

    @Test("What macOS says about disks and cloud drives")
    func places() throws {
        let disks = MacPlaces.disks()
        #expect(disks.filter { $0.kind == .start }.count == 1 && disks.first { $0.kind == .start }?.canEject == false)
        // The table of macOS has the same disks as the slower question that asks each disk.
        let known = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: .skipHiddenVolumes) ?? []
        #expect(Set(disks.map(\.mount.absolute)) == Set(known.map(\.path)))
        let place = try Place()
        for name in ["Library/CloudStorage/GoogleDrive-somebody", "Library/CloudStorage/Box-Box", "pCloud Drive"] { try place.write("\(name)/x") }
        #expect(MacPlaces.cloudDrives(home: place.path).map(\.name).filter { $0 != "Dropbox" && $0 != "OneDrive" } == ["Box", "Google Drive", "pCloud Drive"])
        #expect(!MacPlaces.hasFullAccess(home: place.path))
        #expect(MacPlaces.finderFavorites(home: place.path) == nil && MacPlaces.recentDocuments(home: place.path) == nil)
    }
}
