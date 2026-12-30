import Foundation
import Synchronization
import Testing

@testable import WerfCore

extension Stage {
    /// A file with this text and a date, in seconds after a fixed moment.
    func put(_ file: String, _ text: String, _ seconds: Double = 0) {
        try! fs.write(path(file), Data(text.utf8))
        try! fs.setTags([String](), modified: 1_700_000_000_000_000_000 + Int64(seconds * 1e9), on: path(file))
    }

    func snapshot() throws -> [String: String] {
        try fs.everything().reduce(into: [:]) { all, item in
            guard !item.text.contains(MemoryFileSystem.trashName) else { return }
            all[item.text] = try fs.read(item).kind == .folder ? "folder" : content(item.text)
        }
    }

    /// Two folders with everything that a sync has to do.
    static func forSync(usbTrash: Bool = true) -> (Stage, to: String) {
        let stage = Stage(usbTrash: usbTrash, keepsJournals: false)
        let to = usbTrash ? "right" : "usb/right"
        try! stage.fs.addFolder(path(to))
        for side in ["left", to] {
            stage.put("\(side)/same", "same")
            stage.put("\(side)/sub/deep/same", "same")
        }
        stage.put("left/new", "new")
        stage.put("left/dir/inner", "inner")
        stage.put("left/changed", "changed", 100)
        stage.put("\(to)/changed", "old")
        stage.put("left/sub/deep/file", "deep new", 100)
        stage.put("\(to)/sub/deep/file", "deep old")
        stage.put("left/newer", "older")
        stage.put("\(to)/newer", "newer there", 100)
        stage.put("\(to)/extra", "extra")
        stage.put("\(to)/sub/extra", "extra in sub")
        return (stage, to)
    }
}

private let stop: @Sendable () throws -> Void = { throw Stopped() }

@Suite struct SyncTests {
    let stage = Stage()

    func plan(_ from: String = "left", _ to: String = "right", extras: Bool = false) throws -> Plan {
        try stage.planner.plan(.sync(from: path(from), to: path(to), extras: extras))
    }

    @Test("US-36/AC2, AC3, AC5, AC7, AC8, AC11: new, changed, newer and extra, also in subfolders, and undo")
    func whole() async throws {
        let (stage, _) = Stage.forSync()
        let before = try stage.snapshot()
        let plan = try stage.planner.plan(.sync(from: path("left"), to: path("right")))
        #expect(plan.showGhosts && plan.origin == .sync)
        func steps(_ why: Why) -> [String] { plan.steps.filter { $0.why == why }.map { ($0.target ?? $0.source)!.text }.sorted() }
        #expect(steps(.new) == ["right/dir", "right/new"])
        #expect(steps(.changed) == ["right/changed", "right/sub/deep/file"])
        #expect(steps(.newerThere) == ["right/newer"])
        #expect(steps(.extra).isEmpty)
        #expect(try stage.snapshot() == before)
        let result = try await stage.run(plan)
        #expect(result.succeeded)
        #expect(stage.content("right/new") == "new" && stage.content("right/dir/inner") == "inner")
        #expect(stage.content("right/changed") == "changed" && stage.content("right/sub/deep/file") == "deep new")
        #expect(stage.content("right/newer") == "newer there" && stage.exists("right/extra") && stage.exists("right/sub/extra"))
        #expect(try stage.fs.read(path("right/changed")).fingerprint.modified == stage.fs.read(path("left/changed")).fingerprint.modified)
        #expect(stage.trashed.compactMap { stage.content($0) }.sorted() == ["deep old", "old"])
        try await stage.undo()
        #expect(try stage.snapshot() == before)
    }

    @Test("US-36/AC5, AC21, D32: without the switch the plan has no step for the Trash, and names what stays")
    func extrasStay() async throws {
        let (stage, _) = Stage.forSync()
        let plan = try stage.planner.plan(.sync(from: path("left"), to: path("right")))
        #expect(!plan.steps.contains { $0.kind == .trash || $0.why == .extra })
        let staying = try #require(plan.sync?.staying)
        #expect(staying.map(\.source) == [path("right/extra"), path("right/sub/extra")] || staying.map(\.source) == [path("right/sub/extra"), path("right/extra")])
        #expect(staying.map(\.n) == [plan.steps.count + 1, plan.steps.count + 2])
        #expect(try WerfJSON.decode(Plan.self, from: WerfJSON.encode(plan)).sync == plan.sync)
        // A step for the Trash in a plan whose switch is off does not fit.
        var forged = plan
        forged.steps += staying
        await expectRefusal(.notUnderstood) { try stage.planner.accept(forged) }
        for index in forged.steps.indices { forged.steps[index].why = forged.steps[index].why == .extra ? nil : forged.steps[index].why }
        await expectRefusal(.notUnderstood) { try stage.planner.accept(forged) }
        // Only extra items: nothing to do, and still a plan in which the switch can be used.
        let only = Stage()
        only.write("right/extra")
        var ghosts = GhostPlan(try only.planner.plan(.sync(from: path("left"), to: path("right"))))
        #expect(ghosts.plan.steps.isEmpty && ghosts.counts.extras == 1)
        #expect(try await only.run(ghosts.plan).succeeded && only.exists("right/extra"))
        ghosts = GhostPlan(try only.planner.plan(.sync(from: path("left"), to: path("right"))))
        ghosts.movesExtras = true
        ghosts.movesExtras = true
        #expect(ghosts.plan.steps.count == 1 && ghosts.counts.extras == 1)
        try await only.run(ghosts.plan, ghosts.choices)
        #expect(!only.exists("right/extra"))
    }

    @Test("US-36/AC6: the extra items go last, and to the Trash only when that is on")
    func extras() async throws {
        let (stage, _) = Stage.forSync()
        let before = try stage.snapshot()
        let plan = try stage.planner.plan(.sync(from: path("left"), to: path("right"), extras: true))
        let kinds = plan.steps.map(\.kind)
        #expect(kinds.suffix(2) == [.trash, .trash] && !kinds.dropLast(2).contains(.trash))
        #expect(try await stage.run(plan).succeeded)
        #expect(!stage.exists("right/extra") && !stage.exists("right/sub/extra"))
        #expect(stage.trashed.contains { stage.content($0) == "extra in sub" })
        try await stage.undo()
        #expect(try stage.snapshot() == before)
    }

    @Test("US-36/AC9: nothing to do, also not for folders with other dates")
    func nothing() throws {
        for side in ["left", "right"] { stage.put("\(side)/sub/a", "a", side == "left" ? 2 : 0) }
        #expect(try plan().steps.isEmpty)
        stage.put("left/sub/a", "a", 2.1)
        #expect(try plan().steps.map(\.why) == [.changed])
        // The same date with another size is a clash without an answer beforehand.
        stage.put("left/sub/a", "aa", 0)
        #expect(try plan().steps.map(\.choice) == [nil])
    }

    @Test("US-36/AC12, AC13: a disk without a Trash loses no extra item, and the plan warns for a replace")
    func noTrash() async throws {
        let (stage, to) = Stage.forSync(usbTrash: false)
        let plan = try stage.planner.plan(.sync(from: path("left"), to: path(to), extras: true))
        #expect(plan.warnings.contains { $0.code == .noTrash })
        let result = try await stage.run(plan)
        #expect(stage.content("\(to)/extra") == "extra" && stage.content("\(to)/sub/extra") == "extra in sub")
        #expect(result.items.suffix(2).allSatisfy { $0.state == .skipped && $0.reason == .noTrash })
        #expect(stage.content("\(to)/changed") == "changed")
    }

    @Test("US-36/AC14: one folder inside the other, or the same one, is refused")
    func inside() async {
        stage.write("left/in/a")
        await expectRefusal(.refusedSource, .intoItself) { try plan("left", "left/in") }
        await expectRefusal(.refusedSource, .intoItself) { try plan("left/in", "left") }
        await expectRefusal(.refusedSource, .alreadyThere) { try plan("left", "left") }
        try! stage.fs.addLink(path("right/link"), to: path("left/in"))
        await expectRefusal(.refusedSource, .intoItself) { try plan("left", "right/link") }
        await expectRefusal(.gone) { try plan("left/in/a", "right") }
        await expectRefusal(.gone) { try plan("left/none", "right") }
    }

    @Test("US-36/AC15, AC25: another kind waits for a choice, and nothing behind a link changes")
    func otherKind() async throws {
        stage.put("left/Notes", "file")
        stage.put("right/Notes/a", "a")
        stage.put("left/Drafts/a", "new", 100)
        stage.put("far/a", "far")
        stage.put("far/b", "far too")
        try stage.fs.addLink(path("right/Drafts"), to: path("far"))
        let plan = try plan(extras: true)
        #expect(plan.steps.map(\.choice) == [nil, nil] && plan.steps.allSatisfy { $0.clash != nil })
        await expectRefusal(.nameClash) { try await stage.run(plan) }
        try await stage.run(plan, Choices(all: .replace))
        #expect(stage.content("right/Notes") == "file" && stage.content("right/Drafts/a") == "new")
        #expect(stage.content("far/a") == "far" && stage.content("far/b") == "far too")
        #expect(!stage.trashed.contains { stage.content($0) == "far" })
    }

    @Test("US-36/AC19: a link is copied as a link, and an equal one is no change")
    func links() async throws {
        stage.put("far/a", "far")
        try stage.fs.addLink(path("left/link"), to: path("far"))
        try stage.fs.addLink(path("left/equal"), to: path("far"))
        try stage.fs.addLink(path("right/equal"), to: path("far"))
        let plan = try plan()
        #expect(plan.steps.map(\.target) == [path("right/link")])
        try await stage.run(plan)
        #expect(try stage.fs.read(path("right/link")).kind == .link && stage.fs.linkTarget(path("right/link")) == "/far")
    }

    @Test("US-36/AC16: what cannot be read is left alone on both sides", arguments: [true, false])
    func unread(isLeft: Bool) async throws {
        let (stage, _) = Stage.forSync()
        stage.put("left/closed/a", "a")
        stage.put("left/closed/new", "new")
        stage.put("right/closed/a", "other", 10)
        stage.put("right/closed/extra", "extra")
        let closed = path(isLeft ? "left/closed" : "right/closed")
        stage.fs.setUnread([closed, path(isLeft ? "left/changed" : "right/changed")])
        let plan = try stage.planner.plan(.sync(from: path("left"), to: path("right"), extras: true))
        #expect(plan.sync?.unread.count == 2 && plan.sync?.unread.contains(closed) == true)
        // The plan itself promises nothing for them: neither a copy nor the Trash.
        let named = plan.steps.flatMap { [$0.source, $0.target].compactMap(\.self) }
        #expect(named.allSatisfy { $0.name != "changed" && !$0.isSameOrInside(path("left/closed")) && !$0.isSameOrInside(path("right/closed")) })
        try await stage.run(plan)
        #expect(stage.content("right/closed/a") == "other" && stage.exists("right/closed/extra") && !stage.exists("right/closed/new"))
        #expect(stage.content("right/changed") == "old")
        #expect(!stage.exists("right/extra"))
    }

    @Test("A folder that cannot be read inside a new one: the rest is copied")
    func unreadInNew() async throws {
        stage.put("left/dir/a", "a")
        stage.put("left/dir/closed/b", "b")
        stage.fs.setUnread([path("left/dir/closed")])
        let plan = try plan(extras: true)
        #expect(plan.sync?.unread == [path("left/dir/closed")])
        try await stage.run(plan)
        #expect(stage.content("right/dir/a") == "a" && !stage.exists("right/dir/closed"))
        try await stage.undo()
        #expect(!stage.exists("right/dir"))
        // A source or a target that cannot be read at all is no plan in which everything is extra.
        stage.fs.setUnread([path("left")])
        await expectRefusal(.noAccess) { try self.plan(extras: true) }
    }

    @Test("US-36/AC18: an item that changed since is skipped and listed, the others are done")
    func changedSince() async throws {
        stage.put("left/a", "a")
        stage.put("left/b", "b")
        let plan = try plan()
        stage.put("left/a", "another", 50)
        let result = try await stage.run(plan)
        #expect(result.items.map(\.state) == [.skipped, .done] && result.items[0].reason == .changedSince)
        #expect(!stage.exists("right/a") && stage.content("right/b") == "b")
    }

    @Test("US-36/AC22: the source folder is gone, or another one, at Enter: nothing goes to the Trash")
    func sourceGone() async throws {
        stage.write("usb/from/a", "right/extra")
        let plan = try stage.planner.plan(.sync(from: path("usb/from"), to: path("right"), extras: true))
        let before = try stage.fs.everything(below: path("right"))
        let putBack = try stage.fs.removeDisk(path("usb"))
        await expectRefusal(.gone, .sourceGone) { try await stage.run(plan) }
        #expect(try stage.fs.everything(below: path("right")) == before && stage.trashed.isEmpty)
        putBack()
        // A new, empty folder with the same name is another folder.
        try stage.fs.delete(path("usb/from/a"))
        try stage.fs.delete(path("usb/from"))
        try stage.fs.addFolder(path("usb/from"))
        await expectRefusal(.gone, .sourceGone) { try await stage.run(plan) }
        #expect(try stage.fs.everything(below: path("right")) == before && stage.trashed.isEmpty)
    }

    @Test("US-36/AC22: the source disk goes away while the run is busy: no extra item goes to the Trash")
    func sourceGoneMeanwhile() async throws {
        let stage = Stage { event, stage in
            if case .call(let call) = event, call.call == .copy || call.call == .clone { _ = try? stage.fs.removeDisk(path("usb")) }
        }
        stage.write("usb/from/a", "right/extra")
        let plan = try stage.planner.plan(.sync(from: path("usb/from"), to: path("right"), extras: true))
        _ = try? await stage.run(plan, Choices(), .init(trace: true))
        #expect(stage.exists("right/extra") && stage.trashed.isEmpty)
    }

    @Test("US-36/AC22: another folder came in the place of the source while the run is busy: no extra item goes")
    func sourceReplacedMeanwhile() async throws {
        let stage = Stage { event, stage in
            guard case .call(let call) = event, call.call == .copy || call.call == .clone, stage.exists("left/a") else { return }
            try! stage.fs.rename(path("left"), to: path("elsewhere"))
            try! stage.fs.addFolder(path("left"))
        }
        stage.write("left/a", "right/extra")
        _ = try? await stage.run(stage.planner.plan(.sync(from: path("left"), to: path("right"), extras: true)), Choices(), .init(trace: true))
        #expect(stage.exists("elsewhere/a") && stage.exists("right/extra") && stage.trashed.isEmpty)
    }

    @Test("US-36/AC22: another folder came in the place of the source while the run waited: nothing is copied")
    func sourceReplacedInTheQueue() async throws {
        stage.put("left/a", "a")
        stage.write("right/extra")
        try stage.fs.write(path("usb/big"), Data(count: 3_000_000))
        let first = try stage.planner.plan(Request(.copy, [path("usb/big")], to: path("right")))
        let busy = try await stage.queue.run(first, by: UserGesture(), .init(pauseAt: RunPoint(call: 3, bytes: 1_500_000)))
        let waiting = try await stage.queue.run(plan(extras: true), by: UserGesture())
        // The new folder even holds the very same file.
        try stage.fs.rename(path("left"), to: path("elsewhere"))
        try stage.fs.addFolder(path("left"))
        try stage.fs.rename(path("elsewhere/a"), to: path("left/a"))
        while await stage.queue.isBusy() { await Task.yield() }
        #expect(await stage.queue.goOn())
        _ = try await busy.value
        let result = try await waiting.value
        #expect(result.items.allSatisfy { $0.state == .skipped && $0.detail == .sourceGone } && result.items.count == 2)
        #expect(stage.exists("right/big") && !stage.exists("right/a") && stage.exists("right/extra") && stage.trashed.isEmpty)
    }

    @Test("Werf's own folders are never extra items")
    func ownFolders() throws {
        stage.write("left/a", "right/own/settings", "right/extra")
        var settings = Settings()
        settings.ownFolders = [path("right/own")]
        let plan = try Planner(fs: stage.fs, settings: settings).plan(.sync(from: path("left"), to: path("right"), extras: true))
        #expect(plan.steps.filter { $0.kind == .trash }.map(\.source) == [path("right/extra")])
    }

    @Test("US-36/AC23: an extra item that the source has again stays and is listed")
    func backAgain() async throws {
        stage.write("left/sub/a", "right/sub/a", "right/sub/extra", "right/other")
        stage.put("left/sub/a", "a")
        stage.put("right/sub/a", "a")
        let plan = try plan(extras: true)
        stage.write("left/sub/EXTRA")
        let result = try await stage.run(plan)
        let item = try #require(result.items.first { $0.source == path("right/sub/extra") })
        #expect(item.state == .skipped && item.reason == .changedSince && item.detail == .backAgain)
        #expect(stage.exists("right/sub/extra") && !stage.exists("right/other"))
    }

    @Test("Just before the Trash the source must be readable, down to the folder of the item")
    func extraCheckedAgain() async throws {
        for side in ["left", "right"] { stage.put("\(side)/sub/a", "a") }
        stage.write("right/sub/extra")
        let plan = try plan(extras: true)
        stage.fs.setUnread([path("left/sub")])
        let result = try await stage.run(plan)
        #expect(result.items[0].state != .done && stage.exists("right/sub/extra") && stage.trashed.isEmpty)
        stage.fs.setUnread([])
        // The source has the item again, but it cannot be read.
        let third = try self.plan(extras: true)
        stage.write("left/sub/extra")
        stage.fs.setUnread([path("left/sub/extra")])
        try await stage.run(third)
        #expect(stage.exists("right/sub/extra") && stage.trashed.isEmpty)
        stage.fs.setUnread([])
        try stage.fs.delete(path("left/sub/extra"))
        // The folder in between is gone from the source.
        let again = try self.plan(extras: true)
        try stage.fs.delete(path("left/sub/a"))
        try stage.fs.delete(path("left/sub"))
        try await stage.run(again)
        #expect(stage.exists("right/sub/extra"))
    }

    @Test("US-36/AC24: names match by the rule of the receiving disk")
    func capitals() async throws {
        stage.put("left/a.txt", "left", 100)
        stage.put("right/A.txt", "right one")
        stage.put("left/Cafe\u{301}", "same")
        stage.put("right/Caf\u{e9}", "same")
        let plan = try plan(extras: true)
        #expect(plan.steps.map(\.why) == [.changed])
        try await stage.run(plan)
        #expect(try stage.fs.list(path("right")).count == 2)
        #expect(stage.content("right/a.txt") == "left")
        // A disk that tells capitals apart has two items.
        try stage.fs.addDisk(path("strict"), id: "strict", isCaseSensitive: true)
        stage.put("strict/A.txt", "left", 100)
        #expect(try Set(self.plan("left", "strict", extras: true).steps.map(\.why)) == [.new, .extra])
        // From such a disk two names can be one on the other side: the second must not take the place of the first.
        stage.put("strict/a.txt", "small", 100)
        try stage.fs.addFolder(path("empty"))
        let both = try self.plan("strict", "empty")
        #expect(both.steps.map(\.clash?.offers) == [nil, [.skip, .keepBoth]])
    }

    @Test("US-36/AC17: making the plan downloads nothing")
    func download() throws {
        stage.put("left/online", "12345")
        stage.fs.setOnlineOnly(path("left/online"))
        #expect(try plan().steps.map(\.why) == [.new])
        #expect(stage.fs.isOnlineOnly(path("left/online")))
    }

    @Test("US-36/AC10: a cancel keeps what is done, and undo takes that back")
    func cancel() async throws {
        let cancelled = Mutex(0)
        let stage = Stage { event, stage in
            guard case .call(let call) = event, call.call == .place || call.call == .clone else { return }
            if cancelled.withLock({ $0 += 1; return $0 }) == 40 { Task { await stage.queue.cancel() } }
        }
        for n in 0..<100 { stage.put("left/\(n)", "\(n)") }
        let before = try stage.snapshot()
        let result = try await stage.run(stage.planner.plan(.sync(from: path("left"), to: path("right"))))
        let done = result.items.count { $0.state == .done }
        #expect(done >= 40 && (result.state == .cancelled || done == 100))
        #expect(try stage.fs.list(path("right")).count == done)
        try await stage.undo()
        #expect(try stage.snapshot() == before)
    }

    @Test("A sync that is stopped at every step loses nothing and leaves no partial file", arguments: [true, false])
    func stopEverywhere(usbTrash: Bool) async throws {
        func start(_ stage: Stage, _ to: String, _ options: CallCounter.Options) async throws {
            let plan = try stage.planner.plan(.sync(from: path("left"), to: path(to), extras: true))
            try await stage.run(plan, Choices(), options)
        }
        let (whole, to) = Stage.forSync(usbTrash: usbTrash)
        let before = Set(try whole.snapshot().values)
        try await start(whole, to, .init(trace: true))
        #expect(whole.calls.count > 8)
        for call in 0...whole.calls.count {
            let (stage, _) = Stage.forSync(usbTrash: usbTrash)
            await #expect(throws: Stopped.self) { try await start(stage, to, .init(stopAfter: RunPoint(call: call), stop: stop)) }
            _ = try await stage.recover()
            let after = try stage.fs.everything().compactMap { stage.content($0.text) }
            for content in before where content != "folder" && !(usbTrash == false && content.hasSuffix("old")) {
                #expect(after.contains(content), "\(content) is gone after \(call)")
            }
            #expect(!stage.all.contains { $0.contains(".werf-") })
            #expect(stage.store.journals().isEmpty)
        }
    }

    @Test("A plan from outside with other numbers, or without its facts, is refused")
    func plansFromOutside() async throws {
        stage.write("left/a")
        var plan = try plan()
        plan.origin = .user
        await expectRefusal(.notUnderstood) { try stage.planner.accept(plan) }
        // A plan with nothing in it is fine for a sync.
        #expect(try stage.planner.accept(self.plan("right", "left")).steps.allSatisfy { $0.choice == .skip })
        let data = try JSONEncoder().encode(self.plan())
        #expect(try JSONDecoder().decode(Plan.self, from: data).sync == self.plan().sync)
        let request = try JSONDecoder().decode(
            Request.self, from: Data(#"{"action":"sync","from":"left","to":"right","extras":true}"#.utf8))
        #expect(request.source == path("left") && request.extras && request.origin == .sync)
    }
}

@Suite struct SyncGhostTests {
    @Test("US-36/AC5, AC6, AC21: the switch strikes the extra items through and counts them")
    func switchExtras() async throws {
        let (stage, _) = Stage.forSync()
        stage.put("left/.hidden", "h")
        var ghosts = GhostPlan(try stage.planner.plan(.sync(from: path("left"), to: path("right"))))
        #expect(!ghosts.movesExtras && ghosts.isComplete && ghosts.folder == path("right"))
        #expect(ghosts.counts.new == 3 && ghosts.counts.updates == 2 && ghosts.counts.extras == 2 && ghosts.counts.newer == 1)
        #expect(ghosts.counts.hidden == 1 && ghosts.leaving.isEmpty && !ghosts.goesToTrash)
        #expect(ghosts.sections.map(\.path) == ["sub/deep"])
        ghosts.movesExtras = true
        #expect(ghosts.leaving == [path("right/extra"), path("right/sub/extra")])
        #expect(ghosts.sections.map(\.path) == ["sub", "sub/deep"] && ghosts.sections[0].rows.map(\.state) == [.goes])
        #expect(ghosts.rows.contains { $0.name == "newer" && $0.state == .newer })
        try await stage.run(ghosts.plan, ghosts.choices)
        #expect(!stage.exists("right/extra") && !stage.exists("right/sub/extra") && stage.content("right/newer") == "newer there")
        ghosts.movesExtras = false
        #expect(ghosts.leaving.isEmpty && ghosts.plan.sync?.extras == false && ghosts.counts.extras == 2 && !ghosts.plan.steps.contains { $0.why == .extra })
    }

    @Test("US-36/AC11: a newer item waits for nobody, and a click gives the choices")
    func newer() async throws {
        let (stage, _) = Stage.forSync()
        var ghosts = GhostPlan(try stage.planner.plan(.sync(from: path("left"), to: path("right"))))
        let row = try #require(ghosts.rows.first { $0.name == "newer" })
        #expect(ghosts.clashes.isEmpty)
        ghosts.select(row.n)
        #expect(ghosts.isComplete && ghosts.clashes.map(\.n) == [row.n] && ghosts.offers == [.replace, .skip, .keepBoth])
        ghosts.choose(.replace)
        #expect(ghosts.counts.newer == 0 && ghosts.counts.updates == 3)
        try await stage.run(ghosts.plan, ghosts.choices)
        #expect(stage.content("right/newer") == "older")
    }

    @Test("US-35/AC9, AC10: at a mark Replace is chosen beforehand, unless the file there is newer")
    func divider() throws {
        let (stage, _) = Stage.forSync()
        func ghosts(_ name: String) throws -> GhostPlan {
            GhostPlan(try stage.planner.plan(Request(.copy, [path("left/\(name)")], to: path("right"), origin: .divider)))
        }
        let older = try ghosts("changed")
        #expect(older.isComplete && older.plan.showGhosts && older.rows.map(\.state) == [.replaces] && older.replaceNote == nil)
        let newer = try ghosts("newer")
        #expect(!newer.isComplete && newer.replaceNote?.key == "ghost.newer")
    }
}
