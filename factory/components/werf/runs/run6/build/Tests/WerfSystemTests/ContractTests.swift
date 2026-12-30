import Foundation
import Synchronization
import Testing

@testable import WerfCore
@testable import WerfSystem

/// The contract of the file system protocol (5.1): one suite for every backend (NAT-05).
@Suite struct FileSystemContract {
    private func expect(_ code: ErrorCode, location: SourceLocation = #_sourceLocation, _ body: () throws -> Any) {
        #expect(sourceLocation: location) { _ = try body() } throws: { ($0 as? WerfError)?.code == code }
    }

    private func copy(_ disk: any Backend, _ from: ItemPath, _ to: ItemPath) async throws -> [Property] {
        try await disk.fs.copy(from, to: to) { _ in 1 << 20 }
    }

    @Test("Reading: items, lists, gone, the disk", arguments: BackendKind.allCases)
    func reading(_ kind: BackendKind) throws {
        let disk = try kind.make()
        try disk.write(disk.there.appending("b\nline.txt"), "two")
        try disk.write(disk.there.appending("a é.txt"), "one")
        try disk.fs.makeFolder(disk.there.appending("c"))
        let items = try disk.fs.list(disk.there)
        #expect(items.map(\.path.name) == ["a é.txt", "b\nline.txt", "c"])
        #expect(items.map(\.kind) == [.file, .file, .folder] && items.map(\.size) == [3, 3, 0])
        #expect(try disk.fs.read(items[0].path) == items[0])
        expect(.gone) { try disk.fs.read(disk.there.appending("none")) }
        expect(.gone) { try disk.fs.list(disk.there.appending("none")) }
        expect(.gone) { try disk.fs.list(disk.there.appending("a é.txt")) }
        expect(.gone) { try disk.fs.volume(disk.there.appending("none")) }
        let here = try disk.fs.volume(disk.here)
        let there = try disk.fs.volume(disk.there)
        #expect(here.id != there.id && here.mount == .root && there.mount == disk.there.parent)
        #expect(there.trash == there.mount.appending(disk.trashName) && there.free > 0)
        #expect(items[0].fingerprint.volume == there.id)
        #expect(try disk.fs.read(there.mount).fingerprint.volume == there.id)
        #expect(try disk.fs.read(there.mount).path == there.mount)
    }

    @Test("A fingerprint shows a change, and stays the same after a rename", arguments: BackendKind.allCases)
    func fingerprints(_ kind: BackendKind) throws {
        let disk = try kind.make()
        for (name, text) in [("full", "x"), ("empty", "")] {
            let file = disk.there.appending(name)
            try disk.write(file, text)
            let before = try disk.fs.read(file).fingerprint
            try disk.fs.makeFolder(disk.there.appending("in \(name)"))
            let moved = disk.there.appending("in \(name)").appending("other")
            try disk.fs.rename(file, to: moved)
            #expect(try disk.fs.read(moved).fingerprint == before)
            try disk.write(moved, "longer")
            #expect(try disk.fs.read(moved).fingerprint != before)
        }
        let folder = disk.there.appending("in full")
        let before = try disk.fs.read(folder).fingerprint
        try disk.fs.rename(folder, to: disk.there.appending("moved"))
        #expect(try disk.fs.read(disk.there.appending("moved")).fingerprint.mark == before.mark)
    }

    @Test("Nothing replaces: a taken name, for every way to make an item", arguments: BackendKind.allCases)
    func takenName(_ kind: BackendKind) async throws {
        let disk = try kind.make()
        let taken = disk.there.appending("taken")
        let other = disk.there.appending("other")
        try disk.write(taken, "taken")
        try disk.write(other, "other")
        expect(.nameClash) { try disk.fs.rename(other, to: taken) }
        expect(.nameClash) { try disk.fs.makeFile(taken) }
        expect(.nameClash) { try disk.fs.makeFolder(taken) }
        await #expect { _ = try await self.copy(disk, other, taken) } throws: { ($0 as? WerfError)?.code == .nameClash }
        if try disk.fs.volume(disk.there).canClone { expect(.nameClash) { try disk.fs.clone(other, to: taken) } }
        try disk.fs.makeFolder(disk.there.appending("empty"))
        try disk.fs.makeFolder(disk.there.appending("folder"))
        expect(.nameClash) { try disk.fs.rename(disk.there.appending("folder"), to: disk.there.appending("empty")) }
        #expect(try disk.text(taken) == "taken" && disk.text(other) == "other")
    }

    @Test("Capitals: found, spelled as on the disk, and changed by a rename", arguments: BackendKind.allCases)
    func capitals(_ kind: BackendKind) throws {
        let disk = try kind.make()
        try disk.write(disk.there.appending("Photo.jpg"), "p")
        #expect(try !disk.fs.volume(disk.there).isCaseSensitive)
        #expect(try disk.fs.read(disk.there.appending("photo.JPG")).path.name == "Photo.jpg")
        try disk.fs.rename(disk.there.appending("Photo.jpg"), to: disk.there.appending("photo.jpg"))
        #expect(try disk.fs.list(disk.there).map(\.path.name) == ["photo.jpg"])
    }

    @Test("US-31: tags are read back as they were set, with their colour, and none is none", arguments: BackendKind.allCases)
    func tags(_ kind: BackendKind) throws {
        let disk = try kind.make()
        let file = disk.there.appending("a")
        try disk.write(file, "x")
        let before = try disk.fs.read(file).fingerprint
        for tags in [[FileTag("Red", color: 6), FileTag("Work")], [FileTag("Work")], [FileTag("Zeeën", color: 3), FileTag("Red", color: 1)], []] {
            try disk.fs.setTags(tags, on: file)
            #expect(try disk.fs.tags(file) == tags)
        }
        #expect(try disk.fs.read(file).fingerprint == before)
        expect(.gone) { try disk.fs.setTags([], on: disk.there.appending("none")) }
    }

    @Test("O1: no tag of a folder that macOS guards is read before the user opened it")
    func guardedTags() throws {
        let home = ItemPath(absolute: FileManager.default.temporaryDirectory.appending(path: "werf-tags-\(UUID().uuidString)").resolvingSymlinksInPath().path)!
        defer { try? FileManager.default.removeItem(atPath: home.absolute) }
        let fs = try RealFileSystem(root: "/", trash: .folder(".werf-test-trash", start: home))
        for name in ["Desktop", "Work"] {
            try FileManager.default.createDirectory(atPath: home.appending(name).absolute, withIntermediateDirectories: true)
            try fs.setTags([FileTag("Red", color: 6)], on: home.appending(name))
        }
        func tagged() throws -> Set<String> { Set(try fs.browse(home).filter { !$0.tags.isEmpty }.map(\.name)) }
        var asked = AskedFolders(isAsking: true, home: home, mounts: [], clouds: [])
        fs.use(asked)
        #expect(try tagged() == ["Work"])
        _ = asked.open(home.appending("Desktop"))
        fs.use(asked)
        #expect(try tagged() == ["Desktop", "Work"])
    }

    @Test("A clone stays on its disk", arguments: BackendKind.allCases)
    func clone(_ kind: BackendKind) throws {
        let disk = try kind.make()
        try disk.write(disk.here.appending("a"), Data("a".utf8), tagged: true, rights: 0o640)
        try disk.link(disk.here.appending("link"), to: disk.here.appending("a"))
        #expect(try disk.fs.clone(disk.here.appending("a"), to: disk.here.appending("b")) == [])
        #expect(try disk.fs.clone(disk.here.appending("link"), to: disk.here.appending("link 2")) == [])
        #expect(try disk.fs.read(disk.here.appending("link 2")).kind == .link)
        #expect(try disk.text(disk.here.appending("b")) == "a" && disk.isTagged(disk.here.appending("b")))
        expect(.otherDisk) { try disk.fs.clone(disk.here.appending("a"), to: disk.there.appending("a")) }
        expect(.otherDisk) { try disk.fs.rename(disk.here.appending("a"), to: disk.there.appending("a")) }
    }

    @Test("US-7/AC18: what a copy keeps", arguments: BackendKind.allCases)
    func copyKeeps(_ kind: BackendKind) async throws {
        let disk = try kind.make()
        let file = disk.here.appending("a")
        try disk.write(file, Data(repeating: 7, count: 3_000_000), tagged: true, rights: 0o600)
        if let real = disk as? RealBackend {
            let lastYear = Date(timeIntervalSince1970: 1_735_000_000)
            try FileManager.default.setAttributes([.modificationDate: lastYear], ofItemAtPath: real.url(file).path)
        }
        let before = try disk.fs.read(file).fingerprint
        let seen = Mutex<[Int64]>([])
        let lost = try await disk.fs.copy(file, to: disk.there.appending("a")) { done in
            seen.withLock { $0.append(done) }
            return 1_000_000
        }
        #expect(seen.withLock { $0 } == [0, 1_000_000, 2_000_000, 3_000_000])
        let after = try disk.fs.read(disk.there.appending("a")).fingerprint
        #expect(after.size == before.size && after.modified == before.modified)
        #expect(try disk.content(disk.there.appending("a")) == disk.content(file) && disk.isTagged(disk.there.appending("a")))
        // exFAT has no rights: every file there is for its user, with all of them.
        #expect(lost == (kind == .exfat ? [.rights] : []))
        if kind != .exfat { #expect(try disk.rights(disk.there.appending("a")) == 0o600) }
        // A folder gets its dates and rights when it is filled.
        try disk.fs.makeFolder(disk.here.appending("f"))
        try disk.setRights(disk.here.appending("f"), 0o700)
        try disk.fs.makeFolder(disk.there.appending("f"))
        try disk.write(disk.there.sub("f", "x"), "x")
        #expect(try disk.fs.finishFolder(disk.there.appending("f"), like: disk.here.appending("f")) == [])
        #expect(try disk.rights(disk.there.appending("f")) == 0o700)
        try disk.fs.flush(disk.there.appending("f"))
        try disk.fs.flush(disk.there.appending("a"))
    }

    @Test("US-7/AC19, AC22: a disk that cannot keep something says so", arguments: BackendKind.allCases)
    func cannotKeep(_ kind: BackendKind) async throws {
        let disk = try kind.make(cannotKeep: [.tags, .rights, .links])
        try disk.write(disk.here.appending("a"), Data("a".utf8), tagged: true, rights: 0o600)
        try disk.link(disk.here.appending("link"), to: disk.here.appending("a"))
        #expect(try await copy(disk, disk.here.appending("a"), disk.there.appending("a")) == [.tags, .rights])
        #expect(try disk.text(disk.there.appending("a")) == "a" && !disk.isTagged(disk.there.appending("a")))
        await #expect { _ = try await self.copy(disk, disk.here.appending("link"), disk.there.appending("link")) } throws: {
            ($0 as? WerfError)?.code == .cannotKeep
        }
        #expect(!disk.exists(disk.there.appending("link")))
    }

    @Test("US-31/AC11: a file that may not be changed refuses its tags for that reason", arguments: ["rights", "locked"])
    func tagsRefused(_ how: String) throws {
        let folder = try ShortFolder()
        try folder.write("a", "x")
        let file = "\(folder.path)/a"
        if how == "rights" { chmod(file, 0o444) } else { chflags(file, UInt32(UF_IMMUTABLE)) }
        defer { chflags(file, 0) }
        #expect { try RealFileSystem(root: "/", trashName: ".none").setTags([FileTag("Red")], on: folder.item("a")) } throws: {
            ($0 as? WerfError)?.code == .noAccess
        }
        #expect(FinderTags.read(file).isEmpty)
    }

    @Test("The Trash takes items with one name side by side; a disk may have none", arguments: BackendKind.allCases)
    func trash(_ kind: BackendKind) throws {
        let disk = try kind.make()
        let name = "\(UUID()).txt"
        var places: [ItemPath] = []
        for text in ["one", "two", "three"] {
            try disk.write(disk.there.appending(name), text)
            places.append(try disk.fs.trash(disk.there.appending(name)))
        }
        #expect(Set(places).count == 3 && !disk.exists(disk.there.appending(name)))
        #expect(try places.map(disk.text) == ["one", "two", "three"])
        #expect(places.allSatisfy { $0.parent == disk.there.parent.appending(disk.trashName) })
        for place in places { try disk.fs.delete(place) }
        let bare = try kind.make(hasTrash: false)
        try bare.write(bare.there.appending("a"), "a")
        #expect(try bare.fs.volume(bare.there).trash == nil)
        expect(.noTrash) { try bare.fs.trash(bare.there.appending("a")) }
    }

    @Test("Delete takes one item: never a full folder, never what a link leads to", arguments: BackendKind.allCases)
    func delete(_ kind: BackendKind) throws {
        let disk = try kind.make()
        try disk.fs.makeFolder(disk.there.appending("f"))
        try disk.write(disk.there.sub("f", "x"), "x")
        try disk.link(disk.there.appending("link"), to: disk.there.appending("f"))
        expect(.noAccess) { try disk.fs.delete(disk.there.appending("f")) }
        try disk.fs.delete(disk.there.appending("link"))
        #expect(try disk.text(disk.there.sub("f", "x")) == "x")
        try disk.fs.delete(disk.there.sub("f", "x"))
        try disk.fs.delete(disk.there.appending("f"))
        expect(.gone) { try disk.fs.delete(disk.there.appending("f")) }
        #expect(try disk.fs.list(disk.there).isEmpty)
    }

    @Test("Links lead to their real place, and links in a folder are seen as links", arguments: BackendKind.allCases)
    func links(_ kind: BackendKind) throws {
        let disk = try kind.make()
        try disk.fs.makeFolder(disk.here.appending("Real"))
        try disk.link(disk.there.appending("link"), to: disk.here.appending("Real"))
        #expect(try disk.fs.resolve(disk.there.appending("link")) == disk.here.appending("Real"))
        #expect(try disk.fs.resolve(disk.here.appending("real")) == disk.here.appending("Real"))
        #expect(try disk.fs.resolve(.root) == .root)
        #expect(try disk.fs.read(disk.there.appending("link")).kind == .link)
        expect(.gone) { try disk.fs.resolve(disk.here.appending("none")) }
    }

    @Test("A folder in which the user may not write", arguments: [BackendKind.memory, .apfs, .withoutSafeRename])
    func noAccess(_ kind: BackendKind) async throws {
        let disk = try kind.make()
        let locked = disk.there.appending("locked")
        try disk.fs.makeFolder(locked)
        try disk.write(locked.appending("x"), "x")
        try disk.write(disk.there.appending("a"), "a")
        try disk.setRights(locked, 0o555)
        #expect(!disk.fs.mayRemove(locked.appending("x")) && disk.fs.mayRemove(disk.there.appending("a")))
        expect(.noAccess) { try disk.fs.makeFile(locked.appending("y")) }
        expect(.noAccess) { try disk.fs.makeFolder(locked.appending("y")) }
        expect(.noAccess) { try disk.fs.rename(disk.there.appending("a"), to: locked.appending("a")) }
        expect(.noAccess) { try disk.fs.trash(locked.appending("x")) }
        expect(.noAccess) { try disk.fs.delete(locked.appending("x")) }
        await #expect { _ = try await self.copy(disk, disk.there.appending("a"), locked.appending("a")) } throws: {
            ($0 as? WerfError)?.code == .noAccess
        }
        try disk.setRights(locked, 0o755)
    }

    // MARK: Whole runs on each backend

    private func queue(
        _ disk: any Backend, _ store: any StateStore = MemoryStateStore(), waits: Bool = false,
        _ emit: @escaping @Sendable (RunEvent) -> Void = { _ in }
    ) -> WerfCore.OperationQueue {
        WerfCore.OperationQueue(fs: disk.fs, store: store, clock: SystemClock(), waitsWhenFull: waits, keepsJournals: false, emit: emit)
    }

    @Test("A disk that gets full at 50% of a copy", arguments: [BackendKind.memory, .apfs])
    func diskFull(_ kind: BackendKind) async throws {
        let disk = try kind.make(isSmall: true)
        try disk.write(disk.here.appending("a"), Data(repeating: 1, count: 4_000_000), tagged: false, rights: 0o644)
        let plan = try Planner(fs: disk.fs).plan(Request(.move, [disk.here.appending("a")], to: disk.there))
        let queue = queue(disk) { event in
            if case .held = event { try? disk.fill() }
        }
        let task = try await queue.run(plan, by: UserGesture(), .init(pauseAt: RunPoint(call: 3, bytes: 2_000_000)))
        while await queue.isBusy() { await Task.yield() }
        _ = await queue.goOn()
        let result = try await task.value
        #expect(result.items[0].reason == .diskFull && result.state == .cancelled)
        #expect(try disk.fs.list(disk.there).allSatisfy { $0.path.name == "filler" })
        #expect(try disk.content(disk.here.appending("a")).count == 4_000_000)
    }

    @Test("US-7/AC8: a file saved inside a folder while that folder moves to another disk", arguments: BackendKind.allCases)
    func savedDuringMove(_ kind: BackendKind) async throws {
        let disk = try kind.make()
        let folder = disk.here.appending("f")
        try disk.fs.makeFolder(folder)
        for n in 1...100 { try disk.write(folder.appending("\(n)"), "file \(n)") }
        let queue = queue(disk) { event in
            if case .call(let call) = event, call.call == .place { try! disk.write(folder.appending("7"), "a new version") }
        }
        let plan = try Planner(fs: disk.fs).plan(Request(.move, [folder], to: disk.there))
        let result = try await queue.run(plan, by: UserGesture(), .init(trace: true)).value
        #expect(result.items[0].state == .failed && result.items[0].reason == .changedSince)
        #expect(try disk.fs.list(folder).map(\.path.name) == ["7"] && disk.text(folder.appending("7")) == "a new version")
        #expect(try disk.fs.list(disk.there.appending("f")).count == 100)
    }

    @Test("A merge by move with skipped items, and its undo", arguments: BackendKind.allCases)
    func merge(_ kind: BackendKind) async throws {
        let disk = try kind.make()
        for folder in [disk.here.appending("f"), disk.there.appending("f")] {
            try disk.fs.makeFolder(folder)
            for n in folder.isInside(disk.here) ? 1...5 : 1...2 { try disk.write(folder.appending("\(n)"), folder.text) }
        }
        let plan = try Planner(fs: disk.fs).plan(Request(.move, [disk.here.appending("f")], to: disk.there))
        let queue = queue(disk)
        try await #expect(queue.run(plan, Choices(all: .skip, [1: .merge]), by: UserGesture()).value.succeeded)
        #expect(try disk.fs.list(disk.here.appending("f")).map(\.path.name) == ["1", "2"])
        #expect(try disk.fs.list(disk.there.appending("f")).count == 5 && disk.text(disk.there.sub("f", "1")) == disk.there.text + "/f")
        try await #expect(queue.undo(by: UserGesture()).value.succeeded)
        #expect(try disk.fs.list(disk.here.appending("f")).count == 5)
    }

    /// The changes that US-7/AC3 names.
    enum Change: String, CaseIterable, Sendable { case copy, move, replace, merge, undo }

    @Test(
        "US-7/AC3: a stop between any two calls and halfway through a file, on every backend",
        arguments: BackendKind.allCases, Change.allCases)
    func stopEverywhere(_ kind: BackendKind, _ change: Change) async throws {
        // An undo is stopped where the most happens: with an old item that comes back.
        for hasTrash in change == .undo ? [true] : [false, true] {
            var number = 0
            while try await stop(at: RunPoint(call: number), kind, change, hasTrash: hasTrash) { number += 1 }
            #expect(number > 8)
            // The first copy between two disks; an undo begins with the last item, a folder.
            let copy = change == .undo ? 4 : 3
            #expect(try await stop(at: RunPoint(call: copy, bytes: 5), kind, change, hasTrash: hasTrash))
        }
    }

    /// Returns false when there is no such point.
    private func stop(at point: RunPoint, _ kind: BackendKind, _ change: Change, hasTrash: Bool) async throws -> Bool {
        let disk = try kind.make(hasTrash: hasTrash)
        // Each content is found again by its text, in whatever place it ends.
        let id = UUID().uuidString
        var texts: Set<String> = []
        func add(_ place: ItemPath) throws {
            texts.insert("\(id) \(place.text)")
            try disk.write(place, "\(id) \(place.text)")
        }
        for folder in [disk.here, disk.there] {
            for name in ["f", "g"] where folder == disk.here || (name == "f" && change != .copy && change != .move) {
                try disk.fs.makeFolder(folder.appending(name))
                try add(folder.sub(name, "same"))
                try add(folder.sub(name, "only in \(folder == disk.here ? "one" : "two")"))
            }
        }
        try add(disk.here.appending("a"))
        if [.replace, .undo].contains(change) { try add(disk.there.appending("a")) }

        let names = change == .merge ? ["f"] : ["a", "g"]
        let request = Request(change == .copy ? .copy : .move, names.map(disk.here.appending), to: disk.there)
        let choices = change == .merge ? Choices(all: .replace, [1: .merge]) : Choices(all: .replace)
        let store = MemoryStateStore()
        let queue = queue(disk, store)
        let options = CallCounter.Options(stopAfter: point, stop: { throw CancellationError() })
        let plan = try Planner(fs: disk.fs).plan(request)
        do {
            if change == .undo {
                try await #expect(queue.run(plan, choices, by: UserGesture()).value.succeeded)
                _ = try await queue.undo(by: UserGesture(), options).value
            } else {
                _ = try await queue.run(plan, choices, by: UserGesture(), options).value
            }
            Issue.record("the run did not stop")
        } catch is CancellationError {
        } catch let error as WerfError where error.code == .notUnderstood { return false }

        let recovery = Recovery(fs: disk.fs, store: store, clock: SystemClock())
        _ = try await recovery.run()
        let where_ = "\(change) on \(kind), Trash \(hasTrash), stopped at \(point.text)"
        var found: Set<String> = []
        func collect(_ folder: ItemPath) {
            for item in (try? disk.fs.list(folder)) ?? [] {
                if item.kind == .folder { collect(item.path) }
                if item.kind == .file, let text = try? disk.text(item.path) { found.insert(text) }
            }
        }
        for folder in [disk.here, disk.there] {
            collect(folder)
            #expect(try !disk.fs.list(folder).contains { $0.path.name.hasPrefix(".werf-") }, "\(where_)")
            if let trash = try disk.fs.volume(folder).trash { collect(trash) }
        }
        // Without a Trash the user chose to lose the old item, and only that one.
        let lost = texts.subtracting(found)
        let old = Set(["a", "f/same"].map { "\(id) \(disk.there.text)/\($0)" })
        #expect(hasTrash ? lost.isEmpty : lost.isSubset(of: old), "\(where_)")
        for text in lost {
            let name = text.dropFirst("\(id) \(disk.there.text)/".count).split(separator: "/").map(String.init)
            #expect(try disk.text(place(name, in: disk.there)) == "\(id) \(disk.here.text)/\(name.joined(separator: "/"))", "\(where_)")
        }
        #expect(try await recovery.run().isEmpty)
        return true
    }

    private func place(_ parts: [String], in folder: ItemPath) -> ItemPath { parts.reduce(folder) { $0.appending($1) } }
}

/// The contract of the state folder: one suite for the files and for memory (NAT-05, NAT-06).
@Suite struct StateStoreContract {
    private static func folder() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "werf-state-\(UUID().uuidString)")
    }

    @Test("Journals and moves", arguments: [true, false])
    func contract(isReal: Bool) throws {
        let folder = Self.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let store: any StateStore = isReal ? try StateFolder(folder) : MemoryStateStore()
        let run = RunID()
        #expect(try store.journals().isEmpty && store.readMoves().isEmpty)
        try store.createJournal(run, firstLine: Data("one".utf8))
        #expect { try store.createJournal(run, firstLine: Data("x".utf8)) } throws: { ($0 as? WerfError)?.detail == .alreadyRan }
        try store.appendJournal(run, line: Data("two".utf8))
        #expect(try store.readJournal(run) == [Data("one".utf8), Data("two".utf8)] && store.journals() == [run])
        #expect { try store.appendJournal(RunID(), line: Data()) } throws: { ($0 as? WerfError)?.code == .gone }
        // Set aside: whole, under another name, and never over one that is there.
        #expect(try store.setAsideJournal(run, as: "x.broken-1") == "x.broken-1" && store.journals().isEmpty)
        try store.createJournal(run, firstLine: Data("one".utf8))
        #expect(try store.setAsideJournal(run, as: "x.broken-1") == "x.broken-1-2" && store.journals().isEmpty)
        #expect(throws: WerfError.self) { try store.setAsideJournal(run, as: "x.broken-1") }
        if isReal {
            #expect(try String(contentsOf: folder.appending(path: "journal/x.broken-1"), encoding: .utf8) == "one\ntwo\n")
        }
        try store.removeJournal(run)
        #expect(try store.journals().isEmpty)
        try store.updateMoves { $0 + [Data("m1".utf8)] }
        try store.updateMoves { $0 + [Data("m2".utf8)] }
        #expect(throws: CancellationError.self) { try store.updateMoves { _ in throw CancellationError() } }
        #expect(try store.readMoves() == [Data("m1".utf8), Data("m2".utf8)])
    }

    @Test("NAT-06: writes of many at once lose nothing, and files are for the user only")
    func atOnce() async throws {
        let folder = Self.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        await withTaskGroup(of: Void.self) { group in
            for n in 1...50 {
                group.addTask { try? StateFolder(folder).updateMoves { $0 + [Data("\(n)".utf8)] } }
            }
        }
        #expect(try StateFolder(folder).readMoves().count == 50)
        for (name, rights) in [("", 0o700), ("journal", 0o700), ("moves.jsonl", 0o600)] {
            let attributes = try FileManager.default.attributesOfItem(atPath: folder.appending(path: name).path)
            #expect(attributes[.posixPermissions] as? Int == rights)
        }
        #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "moves.jsonl.new").path))
        // A write that a crash cut off left the old list whole; the next write starts afresh.
        try Data("half".utf8).write(to: folder.appending(path: "moves.jsonl.new"))
        try StateFolder(folder).updateMoves { Array($0.prefix(1)) }
        #expect(try StateFolder(folder).readMoves().count == 1)
    }

    @Test("P4, NAT-16: a state file has a version, keeps what it does not know, and one of later is left alone")
    func versions() throws {
        let folder = Self.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = try StateFolder(folder)
        let place = folder.appending(path: "one.json")
        // From before there was a version.
        try Data(#"{"count":1,"odd":"stays"}"#.utf8).write(to: place)
        #expect(store.read([String: JSONValue].self, "one.json")?["count"]?.int == 1)
        store.write(["count": 2], "one.json")
        let now = store.read([String: JSONValue].self, "one.json")
        #expect(now?["count"]?.int == 2 && now?["odd"]?.text == "stays" && now?["version"]?.int == 1)
        let later = Data(#"{"count":9,"version":2}"#.utf8)
        try later.write(to: place)
        #expect(store.read([String: JSONValue].self, "one.json") == nil)
        store.write(["count": 3], "one.json")
        #expect(try Data(contentsOf: place) == later)
    }

    @Test("O6: on a disk that is really full a journal takes a whole line or nothing", arguments: ["APFS", "ExFAT"])
    func fullDisk(type: String) throws {
        let disks = try Disks([("own", type, "16m")])
        let disk = disks.root.appending(path: "own")
        let store = try StateFolder(disk.appending(path: "state"))
        let run = RunID()
        try store.createJournal(run, firstLine: Data("first".utf8))
        // First big blocks, then small ones, so that not even a line fits.
        let filler = open(disk.appending(path: "filler").path, O_WRONLY | O_CREAT, 0o600)
        for size in [1 << 20, 1 << 12, 512] {
            let block = [UInt8](repeating: 1, count: size)
            while write(filler, block, size) == size {}
        }
        fsync(filler)
        close(filler)
        var kept = 1
        var error: WerfError?
        for n in 1...20_000 {
            do { try store.appendJournal(run, line: Data(("\(n) " + String(repeating: "x", count: 700)).utf8)) } catch let full as WerfError {
                error = full
                break
            }
            kept += 1
        }
        #expect(error?.code == .diskFull)
        #expect(try store.readJournal(run).count == kept)
        // A journal that cannot begin leaves nothing in the way of the next try.
        let other = RunID()
        #expect(throws: WerfError.self) { try store.createJournal(other, firstLine: Data(repeating: 120, count: 1 << 20)) }
        #expect(try store.journals() == [run])
        try FileManager.default.removeItem(at: disk.appending(path: "filler"))
        try store.appendJournal(run, line: Data("last".utf8))
        let lines = try store.readJournal(run)
        #expect(lines.count == kept + 1 && lines.last == Data("last".utf8))
        #expect(lines.dropFirst().dropLast().allSatisfy { $0.count > 700 })
        try store.createJournal(other, firstLine: Data("now".utf8))
    }

    @Test("Recovery needs the lock alone; runs share it")
    func lock() throws {
        let folder = Self.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        _ = try StateFolder(folder)
        do {
            let one = try StateLock(folder, isExclusive: false)
            let two = try StateLock(folder, isExclusive: false)
            #expect { _ = try StateLock(folder, isExclusive: true) } throws: { ($0 as? WerfError)?.detail == .running }
            withExtendedLifetime((one, two)) {}
        }
        // A program that another test starts at this moment holds a copy of the file until it runs.
        let end = Date.now + 2
        while (try? StateLock(folder, isExclusive: true)) == nil, Date.now < end { usleep(10_000) }
        _ = try StateLock(folder, isExclusive: true)
    }

    @Test("NAT-07: the data folder, with a conflict copy and a broken file")
    func dataFolder() throws {
        let folder = Self.folder()
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(DataFolder(folder).check().isEmpty && DataFolder(folder).settings() == Settings())
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let good = Data(#"{"format":"werf.settings","version":1,"entries":[{"id":"ghostItems","changed":"2026-12-23T14:05:00Z","value":2}]}"#.utf8)
        try good.write(to: folder.appending(path: "settings.json"))
        try good.write(to: folder.appending(path: "settings (conflicted copy).json"))
        try Data("{".utf8).write(to: folder.appending(path: "places.json"))
        #expect(DataFolder(folder).settings().ghostItems == 2)
        #expect(DataFolder(folder).check().map(\.state) == [.broken, .conflictCopy, .ok])
    }

    @Test("NAT-09: a fixed clock")
    func clock() {
        let moment = Date(timeIntervalSince1970: 1)
        #expect(SystemClock(fixed: moment).now == moment && abs(SystemClock().now.timeIntervalSinceNow) < 1)
        let clock = SystemClock()
        #expect(clock.working < clock.working)
    }
}
