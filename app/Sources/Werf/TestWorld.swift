#if WERF_TEST
import AppKit
import Foundation
import Synchronization
import WerfCore
import WerfSystem

// The world of the test build (ARCHITECTURE 5.9). Nothing of this file is in the release app.

/// `test.json`: what the app is told about the world.
nonisolated struct TestFacts: Decodable, Sendable {
    struct Finder: Decodable, Sendable {
        var readable: Bool?
        var favorites: [String]?
        var recent: [String]?
    }
    struct Cloud: Decodable, Sendable {
        struct Online: Decodable, Sendable {
            var path: String
            var bytes: Int64
        }
        var name: String
        var folder: String
        var available: Bool?
        var onlineOnly: [Online]?
        var downloadSpeed: Double?
        var notUploaded: [String]?
        var offers: [String]?
        var fails: [Failure]?
        struct Failure: Decodable, Sendable {
            var path: String
            var action: String
        }
    }
    struct Appearance: Decodable, Sendable {
        var dark: Bool?
        var accent: String?
    }
    struct Tag: Decodable, Sendable {
        var name: String
        var color: Int?
    }
    struct Disk: Decodable, Sendable {
        var name: String
        var path: String
        var kind: String?
        var indexed: Bool?
        var trash: Bool?
        var safeRename: Bool?
        var cannotKeep: [String]?
        var usedBy: String?
    }
    struct Search: Decodable, Sendable {
        struct File: Decodable, Sendable {
            var path: String
            var text: String?
        }
        var mode: String?
        var files: [File]?
    }
    struct Full: Decodable, Equatable, Sendable {
        var disk: String
        var bytes: Int64
    }

    var now: String?
    var timeZone: String?
    var network: String?
    var finder: Finder?
    var cloud: [Cloud]?
    var disks: [Disk]?
    var search: Search?
    var protected: [String]?
    var speed: Double?
    var fullAfter: Full?
    var inFront: Bool?
    var holdCounting: [String]?
    var holdSaves: [String]?
    /// macOS would ask the user about Desktop, Documents, Downloads, other disks and cloud drives.
    var asks: Bool?
    /// Reading these places does not end while they are in this list, as on a disk that hangs.
    var hangs: [String]?

    // Phase 2
    struct Programs: Decodable, Sendable {
        var terminals: [String]?
        var claude: String?
        /// Nothing when the test does not name it, and `.none` inside when it is not installed.
        var git: String??

        private enum CodingKeys: CodingKey { case terminals, claude, git }

        init(from decoder: any Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            terminals = try values.decodeIfPresent([String].self, forKey: .terminals)
            claude = try values.decodeIfPresent(String.self, forKey: .claude)
            if values.contains(.git) { git = .some(try values.decodeIfPresent(String.self, forKey: .git)) }
        }
    }
    var realInput: Bool?
    var programs: Programs?
    var shell: String?
    var sessions: String?
    var sessionApps: [String: String]?
    var signedAs: [String]?

    // Phase 3
    var appearance: Appearance?
    var finderTags: [Tag]?
    var metadata: [String: [String: JSONValue]]?

    // Phase 4
    var unreadable: [String]?
    var noCaseDisks: [String]?
    var reduceMotion: Bool?

    // Phase 6
    struct PluginTimes: Decodable, Equatable, Sendable {
        var column: Double?
        var preview: Double?
        var source: Double?
        var action: Double?
        var idle: Double?
        var check: Double?
    }
    /// `false`: the Mac acts as if it has no sandbox for plugins.
    var sandbox: Bool?
    var pluginTimes: PluginTimes?

    init() {}

    /// The time with or without parts of a second.
    var moment: Date? {
        now.flatMap { text in
            (try? Date(text, strategy: .iso8601))
                ?? (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
        }
    }
    var isOffline: Bool { network == "offline" }
    var holdsSaves: Set<String> { Set((holdSaves ?? []).map { $0.replacing(".json", with: "") }) }
}

/// `seen.jsonl`: what the app did.
nonisolated final class Witness: Sendable {
    private let file: Int32
    private let lock = Mutex(())

    init(_ place: String) {
        file = open(place, O_WRONLY | O_CREAT | O_APPEND | O_CLOEXEC, 0o600)
    }

    func note(_ seen: String, _ fields: [String: Any] = [:]) {
        var line = fields
        line["seen"] = seen
        guard var data = try? JSONSerialization.data(withJSONObject: line, options: [.sortedKeys, .withoutEscapingSlashes])
        else { return }
        data.append(UInt8(ascii: "\n"))
        lock.withLock { _ in _ = data.withUnsafeBytes { Darwin.write(file, $0.baseAddress, $0.count) } }
    }
}

/// The clock of the test: it stands still until the test changes it.
nonisolated final class TestClock: WerfClock {
    private struct State {
        var now: Date?
        var steps = Duration.zero
        var isAsleep = false
    }
    private let state = Mutex(State())
    private let real = SystemClock()

    var now: Date { state.withLock { $0.now } ?? real.now }
    var working: Duration { state.withLock { $0.now == nil ? nil : $0.steps } ?? real.working }

    func set(_ now: Date?) {
        state.withLock { state in
            if let old = state.now, let now, now > old, !state.isAsleep {
                state.steps += .seconds(now.timeIntervalSince(old))
            }
            state.now = now
        }
    }

    func sleep(_ isAsleep: Bool) { state.withLock { $0.isAsleep = isAsleep } }
}

/// The real file system with the limits of the test around it.
nonisolated final class TestFileSystem: AppFiles {
    private struct State {
        var facts = TestFacts()
        /// Where an online only file is now, by the place that the test gave.
        var moved: [ItemPath: ItemPath] = [:]
        var downloaded: Set<ItemPath> = []
        /// Files of which Werf took the download away, with their size.
        var removed: [ItemPath: Int64] = [:]
        /// Bytes that were copied to the disk since it was said to get full.
        var written: Int64 = 0
        var touched: Set<ItemPath> = []
        var touchedOnMain: Set<ItemPath> = []
        var counts: [(folder: ItemPath, priority: TaskPriority)] = []
    }

    private let base: RealFileSystem
    private let folder: ItemPath
    private let ownMount: ItemPath
    private let state = Mutex(State())
    private let witness: Witness

    init(folder: ItemPath, witness: Witness) throws {
        // Undo compares whole paths, so the Trash must have its place without links.
        let real = try RealFileSystem(root: "/", trash: .folder(".werf-test-trash", start: folder)).resolve(folder)
        base = try RealFileSystem(root: "/", trash: .folder(".werf-test-trash", start: real.appending(".werf-test-trash")))
        self.folder = real
        ownMount = try base.volume(folder).mount
        self.witness = witness
    }

    private var facts: TestFacts { state.withLock { $0.facts } }

    func use(_ facts: TestFacts) {
        var limits: [ItemPath: RealFileSystem.Limits] = [:]
        for disk in facts.disks ?? [] {
            guard let mount = place(disk.path) else { continue }
            var limit = RealFileSystem.Limits()
            limit.hasTrash = disk.trash ?? true
            limit.hasSafeRename = disk.safeRename ?? true
            limit.cannotKeep = Set((disk.cannotKeep ?? []).compactMap(Property.init))
            limit.ignoresCapitals = (facts.noCaseDisks ?? []).contains(disk.name)
            limits[mount] = limit
        }
        base.setLimits(limits)
        base.setZone(facts.timeZone.flatMap(TimeZone.init(identifier:)) ?? .current)
        state.withLock { state in
            if state.facts.fullAfter != facts.fullAfter { state.written = 0 }
            // A file that comes back in the list was taken away by its drive.
            let before = Set((state.facts.cloud ?? []).flatMap { $0.onlineOnly ?? [] }.map(\.path))
            for file in (facts.cloud ?? []).flatMap({ $0.onlineOnly ?? [] }) where !before.contains(file.path) {
                if let given = place(file.path) { state.downloaded.remove(given) }
            }
            state.facts = facts
        }
    }

    /// A place of `test.json` as the disk knows it.
    private func place(_ text: String) -> ItemPath? { ItemPath(absolute: text).map(placed) }

    private func placed(_ path: ItemPath) -> ItemPath {
        if path.isRoot { return path }
        if let folder = try? base.resolve(path.parent) { return folder.appending(path.name) }
        return placed(path.parent).appending(path.name)
    }

    // MARK: Which places count

    private func mountIsGone(_ mount: ItemPath) -> Bool {
        !mount.isRoot && mount != ownMount && !(facts.disks ?? []).contains { place($0.path) == mount }
    }

    /// Every place that the app asked the disk about, and those that it asked on the main thread.
    var touched: Set<ItemPath> { state.withLock { $0.touched } }
    var touchedOnMain: Set<ItemPath> { state.withLock { $0.touchedOnMain } }
    /// The folders whose size was asked, in order.
    var counts: [(folder: ItemPath, priority: TaskPriority)] { state.withLock { $0.counts } }

    private func note(_ path: ItemPath) {
        let isMain = Thread.isMainThread
        state.withLock { state in
            state.touched.insert(path)
            if isMain { state.touchedOnMain.insert(path) }
        }
        // The main thread goes on, so that the test can say so.
        while !isMain, (facts.hangs ?? []).contains(where: { ItemPath(absolute: $0).map(path.isSameOrInside) == true }) {
            usleep(10_000)
        }
    }

    private func check(_ path: ItemPath, isNoted: Bool = true) throws {
        if isNoted { note(path) }
        var near = path
        while !near.isRoot {
            if let volume = try? base.volume(near) {
                if mountIsGone(volume.mount) { throw WerfError(.gone, path: path) }
                break
            }
            near = near.parent
        }
        for text in facts.protected ?? [] {
            if let hidden = place(text), placed(path).isSameOrInside(hidden) {
                throw WerfError(.noAccess, path: path, detail: .protected)
            }
        }
    }

    private func checkChange(_ path: ItemPath) throws {
        try check(path)
        let real = placed(path)
        let isInside = real.isInside(folder) || (facts.disks ?? []).contains { disk in
            place(disk.path).map { !$0.isRoot && real.isInside($0) } ?? false
        }
        if !isInside { throw WerfError(.noAccess, path: path, detail: .outsideRoot) }
    }

    // MARK: Online only files

    /// The files that are only online, with the size that the test gave.
    private var online: [ItemPath: Int64] {
        let state = state.withLock { $0 }
        var online: [ItemPath: Int64] = [:]
        for file in (state.facts.cloud ?? []).flatMap({ $0.onlineOnly ?? [] }) {
            guard let given = place(file.path), !state.downloaded.contains(given) else { continue }
            online[state.moved[given] ?? given] = file.bytes
        }
        for (given, bytes) in state.removed { online[state.moved[given] ?? given] = bytes }
        return online
    }

    func onlineSize(_ path: ItemPath) -> Int64? { online[placed(path)] }

    func isOnlineOnly(_ path: ItemPath) -> Bool {
        note(path)
        return online[placed(path)] != nil
    }

    func download(_ path: ItemPath, check: () async throws -> Void) async throws {
        let real = placed(path)
        guard let bytes = online[real] else { return }
        // The test knows the file by the path that it gave.
        let name = given(real) ?? path.absolute
        witness.note("download", ["path": name, "result": "started"])
        var done = 0.0
        while true {
            let facts = facts
            if facts.isOffline || fails(real, "download") {
                witness.note("download", ["path": name, "result": "failed"])
                throw WerfError(.downloadFailed, path: path)
            }
            guard let speed = drive(of: real)?.downloadSpeed, done < Double(bytes) else { break }
            do { try await check() } catch {
                witness.note("download", ["path": name, "result": "failed"])
                throw error
            }
            try await Task.sleep(for: .milliseconds(20))
            done += speed / 50
        }
        state.withLock { state in
            for file in (state.facts.cloud ?? []).flatMap({ $0.onlineOnly ?? [] }) {
                guard let given = ItemPath(absolute: file.path).map(placed) else { continue }
                if (state.moved[given] ?? given) == real { state.downloaded.insert(given) }
            }
            for given in state.removed.keys where (state.moved[given] ?? given) == real { state.removed[given] = nil }
        }
        witness.note("download", ["path": name, "result": "done"])
    }

    /// The drive that a place is in, by its folder.
    private func drive(of real: ItemPath) -> TestFacts.Cloud? {
        facts.cloud?.first { place($0.folder).map(real.isSameOrInside) ?? false }
    }

    /// The path as the test wrote it.
    private func given(_ real: ItemPath) -> String? {
        let drives = facts.cloud ?? []
        let all = drives.flatMap { $0.onlineOnly ?? [] }.map(\.path) + drives.flatMap { $0.fails ?? [] }.map(\.path)
        return all.first { place($0) == real }
    }

    private func fails(_ real: ItemPath, _ action: String) -> Bool {
        (drive(of: real)?.fails ?? []).contains { $0.action == action && place($0.path) == real }
    }

    func cloudFacts(_ path: ItemPath) -> CloudFacts? {
        note(path)
        let real = placed(path)
        guard let drive = drive(of: real) else { return nil }
        let offers = drive.offers ?? ["keep", "remove"]
        return CloudFacts(
            isOnlineOnly: online[real] != nil, isUploaded: !(drive.notUploaded ?? []).contains { place($0) == real },
            offersKeep: offers.contains("keep"), offersRemove: offers.contains("remove"))
    }

    /// Nothing on the disk changes; the file only counts as online from now on (5.9).
    func removeDownload(_ path: ItemPath) throws {
        let real = placed(path)
        guard cloudFacts(path)?.isUploaded == true, !fails(real, "remove") else { throw WerfError(.cannotKeep, path: path) }
        let size = try base.read(real).size
        state.withLock { $0.removed[real] = size }
        witness.note("removedDownload", ["path": given(real) ?? path.absolute])
    }

    // MARK: Reading

    func lateTags(_ entries: [FolderEntry], in folder: ItemPath) -> [String: [FileTag]]? { base.lateTags(entries, in: folder) }
    func use(_ asked: AskedFolders) { base.use(asked) }
    func tags(_ path: ItemPath) throws -> [FileTag] { try check(path); return try base.tags(path) }
    func setTags(_ tags: [FileTag], on path: ItemPath) throws { try checkChange(path); try base.setTags(tags, on: path) }

    func resolve(_ folder: ItemPath) throws -> ItemPath { try check(folder); return try base.resolve(folder) }
    func read(_ path: ItemPath) throws -> Item { try check(path); return try base.read(path) }
    func list(_ folder: ItemPath) throws -> [Item] { try check(folder); return try base.list(folder) }
    func volume(_ path: ItemPath) throws -> Volume { try check(path); return try base.volume(path) }
    func mayRemove(_ path: ItemPath) -> Bool {
        note(path)
        return base.mayRemove(path)
    }
    /// The place of a disk of the test, without a note: macOS knows this without the disk.
    func top(of path: ItemPath) -> ItemPath { (try? base.resolve(path)) ?? path }
    /// What the search of the test reads. The search of macOS does not come through here.
    func peek(_ path: ItemPath) throws -> Item { try check(path, isNoted: false); return try base.read(path) }
    func details(_ folder: ItemPath) throws -> FolderDetails { try base.details(folder) }

    private var unreadable: Set<ItemPath> { Set((facts.unreadable ?? []).compactMap(place)) }
    private func isUnreadable(_ path: ItemPath) -> Bool { !(facts.unreadable ?? []).isEmpty && unreadable.contains(placed(path)) }

    func survey(_ folder: ItemPath) throws -> Survey {
        try check(folder)
        if isUnreadable(folder) { throw WerfError(.noAccess, path: folder) }
        var survey = try base.survey(folder)
        let unreadable = unreadable
        guard !unreadable.isEmpty else { return survey }
        let closed = survey.items.filter { $0.kind != .folder && unreadable.contains(placed($0.path)) }.map(\.path)
        survey.items.removeAll { closed.contains($0.path) }
        survey.unread += closed.map(\.name)
        return survey
    }

    func linkTarget(_ path: ItemPath) throws -> String { try check(path); return try base.linkTarget(path) }

    func browse(_ folder: ItemPath) throws -> [FolderEntry] {
        try check(folder)
        // macOS looks at the folder that a link leads to.
        if let real = try? base.resolve(folder) { try check(real) }
        if isUnreadable(folder) { throw WerfError(.noAccess, path: folder) }
        var entries = try base.browse(folder)
        let unreadable = unreadable
        if !unreadable.isEmpty, let real = try? base.resolve(folder) {
            for index in entries.indices where entries[index].kind != .folder && unreadable.contains(real.appending(entries[index].name)) {
                (entries[index].size, entries[index].changed) = (nil, nil)
            }
        }
        let online = online
        guard !online.isEmpty, let real = try? base.resolve(folder) else { return entries }
        return entries.map { entry in
            guard let bytes = online[real.appending(entry.name)] else { return entry }
            var entry = entry
            // Of a folder that is only online even the list is not here.
            if entry.kind == .folder {
                entry.hasOnlineList = true
                return entry
            }
            entry.isOnlineOnly = true
            entry.size = bytes
            return entry
        }
    }

    @concurrent
    func size(of folder: ItemPath) async -> Int64? {
        let priority = Task.currentPriority
        state.withLock { $0.counts.append((folder, priority)) }
        guard (try? check(folder)) != nil else { return nil }
        let real = placed(folder)
        while (facts.holdCounting ?? []).contains(where: { place($0) == real }) {
            do { try await Task.sleep(for: .milliseconds(50)) } catch { return nil }
        }
        guard let size = base.sizeOfFolder(folder, isCancelled: { Task.isCancelled }) else { return nil }
        // On disk an online only file may have any size; the one that the test gave counts.
        return online.reduce(size) { total, file in
            guard file.key.isInside(real) else { return total }
            return total + file.value - ((try? base.read(file.key).size) ?? 0)
        }
    }

    // MARK: Changing

    func makeFolder(_ path: ItemPath) throws { try checkChange(path); try base.makeFolder(path) }
    func makeFile(_ path: ItemPath) throws { try checkChange(path); try base.makeFile(path) }
    func clone(_ path: ItemPath, to target: ItemPath) throws -> [Property] {
        try check(path)
        try checkChange(target)
        return try base.clone(path, to: target)
    }

    /// How many bytes the target may still have before its disk is full.
    private func room(_ target: ItemPath) -> Int64? {
        let state = state.withLock { $0 }
        guard let full = state.facts.fullAfter,
            let disk = state.facts.disks?.first(where: { $0.name == full.disk }).flatMap({ place($0.path) }),
            placed(target).isInside(disk)
        else { return nil }
        return max(full.bytes - state.written, 0)
    }

    func copy(
        _ path: ItemPath, to target: ItemPath, next: (Int64) async throws -> Int64
    ) async throws -> [Property] {
        try check(path)
        try checkChange(target)
        let written = Written()
        return try await base.copy(path, to: target) { done in try await step(path, target, done, written, next) }
    }

    /// How far one copy, zip or unpacked item is.
    private final class Written: Sendable {
        let bytes = Mutex<Int64>(0)
    }

    /// Between two blocks: the disks can go away, get full, or be as slow as the test says.
    private func step(
        _ path: ItemPath, _ target: ItemPath, _ done: Int64, _ written: Written, _ next: (Int64) async throws -> Int64
    ) async throws -> Int64 {
        let before = written.bytes.withLock { bytes in
            defer { bytes = done }
            return bytes
        }
        state.withLock { $0.written += done - before }
        while true {
            try check(path)
            try check(target)
            var block = try await next(done)
            if let room = room(target) {
                if room == 0 { throw WerfError(.diskFull, path: target) }
                block = min(block, room)
            }
            guard let speed = facts.speed else { return block }
            if speed > 0 {
                block = min(block, max(Int64(speed / 20), 1))
                try await Task.sleep(for: .seconds(Double(block) / speed))
                return block
            }
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    // MARK: Zip files

    func zipItems(_ zip: ItemPath) throws -> [ZipItem] {
        try check(zip)
        if online[placed(zip)] != nil { throw WerfError(.downloadFailed, path: zip) }
        return try base.zipItems(zip)
    }

    func extract(_ item: ZipItem, of zip: ItemPath, to target: ItemPath, next: (Int64) async throws -> Int64) async throws {
        try check(zip)
        try checkChange(target)
        if online[placed(zip)] != nil { throw WerfError(.downloadFailed, path: zip) }
        let written = Written()
        try await base.extract(item, of: zip, to: target) { done in try await step(zip, target, done, written, next) }
    }

    func finishUnpacked(_ folder: ItemPath, like item: ZipItem?, of zip: ItemPath) throws {
        try checkChange(folder)
        try base.finishUnpacked(folder, like: item, of: zip)
    }

    func writeZip(_ sources: [ZipSource], to target: ItemPath, next: (Int64) async throws -> Int64) async throws {
        try checkChange(target)
        for source in sources where isUnreadable(source.item.path) { throw WerfError(.noAccess, path: source.item.path) }
        guard let first = sources.first?.item.path else { return }
        let written = Written()
        try await base.writeZip(sources, to: target) { done in try await step(first, target, done, written, next) }
    }

    func finishFolder(_ path: ItemPath, like original: ItemPath) throws -> [Property] {
        try checkChange(path)
        return try base.finishFolder(path, like: original)
    }
    func setDetails(_ details: FolderDetails, on folder: ItemPath) throws {
        try checkChange(folder)
        try base.setDetails(details, on: folder)
    }
    func flush(_ path: ItemPath) throws { try base.flush(path) }

    func rename(_ path: ItemPath, to target: ItemPath) throws {
        try checkChange(path)
        try checkChange(target)
        let from = placed(path)
        try base.rename(path, to: target)
        follow(from, to: placed(target))
    }

    func trash(_ path: ItemPath) throws -> ItemPath {
        try checkChange(path)
        let from = placed(path)
        let place = try base.trash(path)
        follow(from, to: placed(place))
        return place
    }

    private func follow(_ from: ItemPath, to target: ItemPath) {
        for file in online.keys where file.isSameOrInside(from) {
            let now = target.appending(parts: Array(file.parts.dropFirst(from.parts.count)))
            state.withLock { state in
                let given = state.moved.first { $0.value == file }?.key ?? file
                state.moved[given] = now
            }
        }
    }

    func delete(_ path: ItemPath) throws { try checkChange(path); try base.delete(path) }
}

final class TestWorld: World {
    let folder: ItemPath
    let home: ItemPath
    nonisolated let witness: Witness
    private let testClock = TestClock()
    let testFiles: TestFileSystem
    private(set) var facts = TestFacts()
    var onChange: (Set<WorldChange>) -> Void = { _ in }
    /// Acts on a line of `do.jsonl` and answers through `answer`.
    var onCommand: ([String: Any]) -> Void = { _ in }
    var onHeldSaves: () -> Void = {}
    private let kill = Mutex<(file: String, moment: UserDataFolder.Moment)?>(nil)
    private var ejected: Set<String> = []
    var poll: (any DispatchSourceTimer)?

    var applications: ItemPath { home.appending("Applications") }
    var clock: any WerfClock { testClock }
    var files: any AppFiles { testFiles }
    var configFolder: URL { folder.appending("config").url }
    var stateFolder: URL { folder.appending("state").url }
    var timeZone: TimeZone { facts.timeZone.flatMap(TimeZone.init(identifier:)) ?? .current }
    var hasFullAccess: Bool { (facts.protected ?? []).isEmpty && facts.finder?.readable != false && !asksForFolders }
    var asksForFolders: Bool { facts.asks ?? false }
    var isInFront: Bool { facts.inFront ?? NSApp.isActive }

    init(folder text: String) throws {
        let full = text.hasPrefix("/") ? text : FileManager.default.currentDirectoryPath + "/" + text
        guard let folder = ItemPath(absolute: full) else { throw WerfError(.notUnderstood) }
        self.folder = folder
        home = folder.appending("home")
        for name in ["home", "home/Downloads", "home/Documents", "home/Desktop", "home/Applications", ".werf-test-trash"] {
            try FileManager.default.createDirectory(atPath: "\(full)/\(name)", withIntermediateDirectories: true)
        }
        witness = Witness("\(full)/seen.jsonl")
        testFiles = try TestFileSystem(folder: folder, witness: witness)
        read()
    }

    // MARK: test.json and do.jsonl

    private var factsPlace: String { folder.absolute + "/test.json" }

    private func read() {
        guard let data = FileManager.default.contents(atPath: factsPlace) else { return use(TestFacts()) }
        do {
            use(try WerfJSON.decode(TestFacts.self, from: data))
        } catch {
            witness.note("error", ["why": "test.json: \(error)"])
        }
    }

    private func use(_ new: TestFacts) {
        facts = new
        ejected.formIntersection((new.disks ?? []).map(\.path))
        testClock.set(new.moment)
        testFiles.use(effective)
    }

    /// The facts without the disks that Werf itself ejected.
    private var effective: TestFacts {
        var facts = facts
        facts.disks = facts.disks?.filter { !ejected.contains($0.path) }
        return facts
    }

    func start() {
        let facts = factsPlace
        let commands = folder.absolute + "/do.jsonl"
        func mark(_ place: String) -> [Int64] {
            var info = stat()
            guard stat(place, &info) == 0 else { return [] }
            return [Int64(info.st_ino), Int64(info.st_mtimespec.tv_sec), Int64(info.st_mtimespec.tv_nsec), info.st_size]
        }
        var seen = mark(facts)
        var offset = UInt64(mark(commands).last ?? 0)
        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + 0.05, repeating: 0.05)
        // The main queue also runs while a menu, a dialog or a drag is open.
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            let now = mark(facts)
            if now != seen {
                seen = now
                read()
                onHeldSaves()
                onChange([.disks, .clouds, .finder, .time, .access, .front, .look, .network])
                witness.note("test")
            }
            guard mark(commands).last ?? 0 > Int64(offset), let file = FileHandle(forReadingAtPath: commands) else { return }
            defer { try? file.close() }
            try? file.seek(toOffset: offset)
            guard let data = try? file.readToEnd(), let end = data.lastIndex(of: UInt8(ascii: "\n")) else { return }
            offset += UInt64(end - data.startIndex + 1)
            for line in data[...end].split(separator: UInt8(ascii: "\n")) {
                guard let command = try? JSONSerialization.jsonObject(with: Data(line)) as? [String: Any] else {
                    witness.note("error", ["id": NSNull(), "why": "not a JSON line"])
                    continue
                }
                onCommand(command)
            }
        }
        timer.resume()
        poll = timer
    }

    func sleep(_ isAsleep: Bool) {
        testClock.sleep(isAsleep)
        if !isAsleep { onChange([.wake]) }
    }

    func holds(_ kind: DataFiles.Kind) -> Bool { facts.holdsSaves.contains(kind.rawValue) }

    func killAtSave(_ file: String, _ moment: UserDataFolder.Moment) {
        kill.withLock { $0 = (file.hasSuffix(".json") ? file : file + ".json", moment) }
    }

    func makeUserDataStore() throws -> any UserDataStore {
        try UserDataFolder(configFolder) { [weak self] file, moment in
            guard let self, let wanted = kill.withLock({ $0 }), wanted.file == file, wanted.moment == moment else { return }
            Darwin.kill(getpid(), SIGKILL)
        }
    }

    // MARK: The places

    func disks() -> [DiskInfo] {
        let start = DiskInfo(name: MacPlaces.disks().first { $0.kind == .start }?.name ?? "Macintosh HD", mount: .root, kind: .start)
        return [start] + (effective.disks ?? []).compactMap { disk in
            guard let mount = ItemPath(absolute: disk.path), FileManager.default.fileExists(atPath: disk.path) else { return nil }
            return DiskInfo(
                name: disk.name, mount: testFiles.top(of: mount), kind: disk.kind.flatMap(DiskInfo.Kind.init) ?? .external,
                isIndexed: disk.indexed ?? true)
        }
    }

    func cloudDrives() async -> [CloudDrive] {
        (facts.cloud ?? []).compactMap { drive in
            guard let folder = ItemPath(absolute: drive.folder) else { return nil }
            return CloudDrive(name: drive.name, folder: folder, isAvailable: drive.available ?? true)
        }
    }

    func finderFavorites(_ asked: AskedFolders?) async -> [ItemPath]? {
        facts.finder?.readable == false ? nil : (facts.finder?.favorites ?? []).compactMap(ItemPath.init(absolute:))
    }

    func recentDocuments(_ asked: AskedFolders?) async -> [ItemPath]? {
        facts.finder?.readable == false ? nil : (facts.finder?.recent ?? []).compactMap(ItemPath.init(absolute:))
    }

    // MARK: Plugins

    var pluginHomes: [URL] { [home.url, FileManager.default.homeDirectoryForCurrentUser] }
    var pluginAround: PluginHost.Around {
        .init(home: home.absolute, environment: ["WERF_TEST_FOLDER": folder.absolute], hasSandbox: facts.sandbox ?? true)
    }
    var pluginLimits: PluginHost.Limits {
        var limits = PluginHost.Limits()
        guard let times = facts.pluginTimes else { return limits }
        let kinds: [(PluginKind, Double?)] = [(.column, times.column), (.preview, times.preview), (.source, times.source), (.action, times.action)]
        for (kind, seconds) in kinds { if let seconds { limits.times[kind] = seconds } }
        limits.idle = times.idle ?? limits.idle
        limits.check = times.check ?? limits.check
        return limits
    }

    func saw(_ event: PluginEvent) {
        switch event {
        case .started(let id, let pid, let level):
            witness.note("pluginStarted", ["plugin": id, "pid": Int(pid), "level": level.rawValue, "sandboxed": true])
        case .called(let part, let items, let ms, _):
            witness.note("pluginCall", ["plugin": part.plugin, "tool": part.tool, "items": items, "ms": ms])
        case .ended(let id, let why): witness.note("pluginEnded", ["plugin": id, "why": why.rawValue])
        case .fault(let id, let code, _, _): witness.note("pluginFault", ["plugin": id, "code": code.rawValue])
        }
    }

    // MARK: What would leave the test

    func open(_ item: ItemPath, with app: URL?) async -> Bool {
        witness.note("opened", ["path": item.absolute, "with": app?.path ?? NSNull()])
        return true
    }
    func startApp(_ item: ItemPath) async -> Bool {
        witness.note("started", ["path": item.absolute])
        return true
    }
    func reveal(_ items: [ItemPath]) { for item in items { witness.note("revealed", ["path": item.absolute]) } }
    func share(_ items: [ItemPath], from view: NSView, at place: NSRect) {
        witness.note("share", ["paths": items.map(\.absolute)])
    }
    func open(_ setting: SystemSetting) {
        witness.note("systemSetting", ["which": setting.rawValue])
    }
    func askForNotifications() {}
    func mayNotify() async -> Bool? { true }
    func notify(_ text: String) { witness.note("notification", ["text": text]) }

    func eject(_ disk: DiskInfo) async -> EjectAnswer {
        guard let given = (facts.disks ?? []).first(where: { ItemPath(absolute: $0.path).map(testFiles.top) == disk.mount }),
            given.usedBy == nil
        else { return .inUse }
        witness.note("ejected", ["disk": given.name])
        ejected.insert(given.path)
        testFiles.use(effective)
        return .done
    }

    // MARK: The terminal and Claude

    /// Where the parts of the bundle are in a test without a bundle.
    static var parts: (helper: String, resources: URL)?
    var helper: String { Self.parts?.helper ?? Bundle.main.bundlePath + "/Contents/Helpers/WerfLink" }
    var resources: URL { Self.parts?.resources ?? Bundle.main.resourceURL ?? Bundle.main.bundleURL }
    var shell: String { facts.shell ?? "/bin/zsh" }
    var environment: [String: String] {
        TabEnvironment.make(home: home.absolute, shell: shell).merging(["WERF_TEST_FOLDER": folder.absolute]) { $1 }
    }
    func terminals() -> [String] { facts.programs?.terminals ?? ["Terminal"] }
    func open(_ folder: ItemPath, in terminal: String) async -> Bool {
        guard terminals().contains(terminal) else { return false }
        witness.note("openedIn", ["app": terminal, "path": folder.absolute])
        return true
    }
    func claude() async -> String? {
        let place = facts.programs?.claude
        return await offMain { place.flatMap { FileManager.default.isExecutableFile(atPath: $0) ? $0 : nil } }
    }
    var sessionsPlace: String { facts.sessions ?? folder.appending("sessions").absolute }
    var sessions: SessionFolder {
        var reader = SessionFolder(sessionsPlace)
        for (pid, app) in facts.sessionApps ?? [:] { if let pid = Int32(pid) { reader.apps[pid] = app } }
        return reader
    }
    var callers: CallerCheck {
        var check = CallerCheck()
        check.testNames = Set(facts.signedAs ?? [])
        check.helperPath = helper
        return check
    }
    func airDrop(_ items: [ItemPath], from view: NSView?) { witness.note("airDrop", ["paths": items.map(\.absolute)]) }
    func bringForward(_ session: ProcessKey) {
        guard Processes.isAlive(session), let app = facts.sessionApps?[String(session.pid)] else { return }
        let tab = app == "Warp" ? TabAddress.inWarp(Processes.value(TabAddress.warp, of: session.pid)) : nil
        witness.note("broughtForward", ["app": app, "tab": tab?.absoluteString ?? ""])
    }

    func openLink(_ url: URL) {
        witness.note("opened", ["path": url.absoluteString, "with": NSNull()])
        witness.note("openedUrl", ["url": url.absoluteString])
    }

    // MARK: Cloud files, tags, metadata and looks

    func cloudFacts(_ items: [ItemPath]) async -> [ItemPath: CloudFacts] {
        let files = testFiles
        return await offMain {
            Dictionary(items.compactMap { item in files.cloudFacts(item).map { (item, $0) } }) { first, _ in first }
        }
    }
    func removeDownload(_ item: ItemPath) async throws {
        let files = testFiles
        try await offMain { Result { try files.removeDownload(item) } }.get()
    }
    var isOffline: Bool { facts.isOffline }
    func finderTags() async -> [FileTag] { facts.finderTags?.map { FileTag($0.name, color: $0.color ?? 0) } ?? FileTag.ofMacOS }
    func metadata(_ item: ItemPath) async -> FileMetadata {
        let files = files
        if let mount = await offMain({ try? files.volume(item).mount }), disks().first(where: { $0.mount == mount })?.isIndexed == false {
            return .notIndexed
        }
        let wanted = testFiles.top(of: item.parent).appending(item.name)
        if let own = facts.metadata {
            let found = own.first { place, _ in
                ItemPath(absolute: place).map { testFiles.top(of: $0.parent).appending($0.name) == wanted } ?? false
            }
            return .values((found?.value ?? [:]).sorted { $0.key < $1.key }.map { .init(name: $0.key, label: Spotlight.label($0.key), value: $0.value) })
        }
        return await offMain { FileMetadata(reading: item) }
    }
    var look: MacLook {
        let mac = MacLook(isDark: NSApp?.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) != .aqua)
        guard let given = facts.appearance else { return mac }
        return MacLook(isDark: given.dark ?? mac.isDark, accent: given.accent.flatMap(ThemeColor.init(text:)))
    }
    var reducesMotion: Bool { facts.reduceMotion ?? NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    func git() async -> String? {
        if let given = facts.programs?.git { return given }
        return await offMain { GitReader.installed() }
    }
    nonisolated func gitStarts(_ folder: ItemPath) { witness.note("git", ["folder": folder.absolute]) }
    func open(_ address: WebAddress) { witness.note("openedUrl", ["url": address.text]) }
    /// A press of an access tool stays one, whatever the test says.
    var press: PressSource {
        let source = Presses.source
        guard let isReal = facts.realInput, source != .accessTool else { return source }
        return isReal ? .real : .program
    }

    func search(_ search: FileSearch) async -> SearchAnswer {
        let query = search.query(now: clock.now, timeZone: timeZone)
        witness.note("search", ["words": search.words, "query": query])
        let files = files
        if let folder = search.folder, let mount = await offMain({ try? files.volume(folder).mount }),
            let disk = disks().first(where: { $0.mount == mount }), disk.isIndexed == false
        {
            return .notIndexed(disk: disk.name)
        }
        switch facts.search?.mode {
        case "silent":
            return await withLimit(FileSearch.patience, clock) {
                while !Task.isCancelled { try? await Task.sleep(for: .milliseconds(100)) }
                return SearchAnswer.noAnswer
            } ?? .noAnswer
        case "real":
            let folder = search.folder.map(testFiles.top)
            let found = await withLimit(FileSearch.patience, clock) { await Spotlight.search(query, in: folder?.absolute) }
            guard let found, let places = found else { return .noAnswer }
            return answer(places.map { (ItemPath(absolute: $0), "") }, search)
        default:
            return fixed(search)
        }
    }

    private func fixed(_ search: FileSearch) -> SearchAnswer {
        let start = search.age.start(now: clock.now, timeZone: timeZone)
        let scope = search.folder.map(testFiles.top)
        let found = (facts.search?.files ?? []).filter { file in
            guard let path = ItemPath(absolute: file.path), let item = try? testFiles.peek(path),
                search.isForTag
                    ? (try? testFiles.tags(path))?.contains(where: { $0.isSame(as: search.words) }) == true
                    : WordMatch.matches(search.words, "\(path.name) \(file.text ?? "")")
            else { return false }
            if let scope, !testFiles.top(of: path.parent).appending(path.name).isInside(scope) { return false }
            if let start, item.fingerprint.modifiedDate < start { return false }
            guard !search.kind.types.isEmpty else { return true }
            let type = try? path.url.resourceValues(forKeys: [.contentTypeKey]).contentType
            return search.kind.types.contains { wanted in type?.identifier == wanted || type?.supertypes.contains { $0.identifier == wanted } == true }
        }
        return answer(found.map { (ItemPath(absolute: $0.path), $0.text ?? "") }, search)
    }

    private func answer(_ found: [(ItemPath?, String)], _ search: FileSearch) -> SearchAnswer {
        let hits = found.compactMap(\.0).prefix(FileSearch.most).map { path in
            Hit(path: path, isOnlineOnly: testFiles.onlineSize(path) != nil, isInName: search.isForTag || WordMatch.matches(search.words, path.name))
        }
        return .found(Array(hits), total: found.count)
    }
}
#endif
