import Foundation
import Synchronization
import Testing

@testable import WerfCore

@Suite struct RunTests {
    let stage = Stage()

    @Test("US-6/AC1, AC2, US-10/AC3: copy and move")
    func copyAndMove() async throws {
        stage.write("left/a.txt", "left/f/x", "left/f/g/y")
        let copy = try await stage.run(Request(.copy, [path("left/a.txt")], to: path("usb")))
        #expect(copy.state == .finished && copy.succeeded && copy.items[0].state == .done)
        #expect(copy.bytes == Int64("content of left/a.txt".utf8.count))
        #expect(stage.content("usb/a.txt") == "content of left/a.txt" && stage.exists("left/a.txt"))
        try await stage.run(Request(.move, [path("left/f")], to: path("right")))
        #expect(!stage.exists("left/f") && stage.content("right/f/g/y") == "content of left/f/g/y")
        try await stage.run(Request(.move, [path("right/f")], to: path("usb")))
        #expect(!stage.exists("right/f") && stage.content("usb/f/g/y") == "content of left/f/g/y")
        #expect(stage.store.journals().count == 3)
        try await stage.queue.removeJournals()
        #expect(stage.store.journals().isEmpty)
    }

    @Test("US-6/AC9, AC10, AC27: replace, keep both, and a folder as one item in the Trash")
    func clashes() async throws {
        stage.write("left/a.txt", "right/a.txt", "left/f/new", "right/f/old")
        let request = Request(.copy, [path("left/a.txt")], to: path("right"))
        try await stage.run(request, Choices(all: .keepBoth))
        #expect(stage.content("right/a.txt") == "content of right/a.txt")
        #expect(stage.content("right/a copy.txt") == "content of left/a.txt")
        let replaced = try await stage.run(request, Choices(all: .replace))
        #expect(stage.content("right/a.txt") == "content of left/a.txt")
        #expect(replaced.items[0].trashedTo == path(".trash-in-memory/a.txt"))
        #expect(stage.content(".trash-in-memory/a.txt") == "content of right/a.txt")
        try await stage.run(Request(.move, [path("left/f")], to: path("right")), Choices(all: .replace))
        #expect(try stage.fs.list(path("right/f")).map(\.path.name) == ["new"])
        #expect(stage.trashed == [".trash-in-memory/a.txt", ".trash-in-memory/f", ".trash-in-memory/f/old"])
    }

    @Test("A replace on a disk without a Trash removes the old item only after the new one is there")
    func replaceWithoutTrash() async throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/a.txt", "usb/a.txt", "usb/f/a.txt")
        try await stage.run(Request(.copy, [path("left/a.txt")], to: path("usb")), Choices(all: .replace), .init(trace: true))
        #expect(stage.content("usb/a.txt") == "content of left/a.txt")
        #expect(stage.calls.map(\.call) == [.journal, .journal, .copy, .journal, .rename, .journal, .place, .delete, .journal, .journal, .journal])
        #expect(stage.calls.map(\.n) == Array(1...11))
        #expect(stage.calls[2].path.name.hasPrefix(".werf-") && stage.calls[2].path.name.hasSuffix("-1.partial"))
        #expect(stage.calls[4].path.name.hasSuffix("-1.old"))
        try await stage.run(Request(.move, [path("usb/f/a.txt")], to: path("usb")), Choices(all: .replace))
        #expect(stage.content("usb/a.txt") == "content of usb/f/a.txt")
        #expect(stage.all == ["left", "left/a.txt", "right", "usb", "usb/a.txt", "usb/f"])
    }

    @Test("US-6/AC12: merge; a merge by copy leaves the source")
    func mergeByCopy() async throws {
        stage.write("left/f/new", "left/f/sub/deep", "right/f/old", "right/f/sub/other")
        let result = try await stage.run(Request(.copy, [path("left/f")], to: path("right")), Choices([1: .merge]))
        #expect(result.succeeded)
        #expect(stage.all.filter { $0.hasPrefix("right/") } == ["right/f", "right/f/new", "right/f/old", "right/f/sub", "right/f/sub/deep", "right/f/sub/other"])
        #expect(stage.exists("left/f/sub/deep"))
        try await stage.undo()
        #expect(stage.all.filter { $0.hasPrefix("right/") } == ["right/f", "right/f/old", "right/f/sub", "right/f/sub/other"])
    }

    @Test("US-7/AC9, US-6/AC15: a merge by move leaves exactly what was skipped", arguments: ["right", "usb"])
    func mergeByMove(to: String) async throws {
        for n in 1...10 { stage.write("left/f/\(n)") }
        for n in 1...3 { stage.write("\(to)/f/\(n)") }
        let plan = try stage.planner.plan(Request(.move, [path("left/f")], to: path(to)))
        let clashes = plan.steps.filter { $0.clash != nil && $0.parent != nil }
        #expect(clashes.count == 3)
        let result = try await stage.run(plan, Choices([1: .merge].merging(clashes.map { ($0.n, .skip) }) { $1 }))
        #expect(try stage.fs.list(path("left/f")).map(\.path.name) == ["1", "2", "3"])
        #expect(result.succeeded && result.items.count { $0.state == .skipped } == 4)
        #expect(result.items[0].left?.count == 3)
        #expect(stage.content("\(to)/f/1") == "content of \(to)/f/1")
    }

    @Test("A merge by move removes the empty folders, and undo makes them again")
    func mergeEmptiesFolder() async throws {
        stage.write("left/f/new", "left/f/sub/deep", "right/f/old", "right/f/sub/other", "left/f/sub/same", "right/f/sub/same")
        let plan = try stage.planner.plan(Request(.move, [path("left/f")], to: path("right")))
        let same = plan.steps.first { $0.source == path("left/f/sub/same") }!
        try await stage.run(plan, Choices([1: .merge, same.n: .replace]))
        #expect(!stage.exists("left/f") && stage.content("right/f/sub/same") == "content of left/f/sub/same")
        let undone = try await stage.undo()
        #expect(undone.succeeded)
        #expect(stage.content("left/f/sub/deep") != nil && stage.content("left/f/new") != nil)
        #expect(stage.content("left/f/sub/same") == "content of left/f/sub/same")
        #expect(stage.content("right/f/sub/same") == "content of right/f/sub/same")
        #expect(!stage.exists("right/f/new"))
    }

    @Test("US-6/AC16, US-7/AC16: what changed after the plan is skipped and listed")
    func changedSince() async throws {
        stage.write("left/a.txt", "left/b.txt", "right/b.txt", "left/c.txt", "left/d.txt")
        let items = ["a", "b", "c", "d"].map { path("left/\($0).txt") }
        let plan = try stage.planner.plan(Request(.copy, items, to: path("right")))
        try stage.fs.write(path("left/a.txt"), Data("newer".utf8))
        try stage.fs.write(path("right/b.txt"), Data("newer too".utf8))
        try stage.fs.delete(path("left/c.txt"))
        let result = try await stage.run(plan, Choices(all: .replace))
        #expect(result.items.map(\.state) == [.skipped, .skipped, .skipped, .done])
        #expect(result.items.map(\.reason) == [.changedSince, .changedSince, .gone, nil])
        #expect(result.succeeded)
        #expect(!stage.exists("right/a.txt") && stage.content("right/b.txt") == "newer too")
    }

    @Test("US-7/AC7: a name that another program took in the meantime")
    func nameTaken() async throws {
        stage.write("left/a.txt", "left/f/x")
        let plan = try stage.planner.plan(Request(.move, [path("left/a.txt"), path("left/f")], to: path("right")))
        stage.write("right/a.txt")
        let result = try await stage.run(plan)
        #expect(result.items.map(\.state) == [.skipped, .done] && result.items[0].reason == .nameClash)
        #expect(stage.content("right/a.txt") == "content of right/a.txt" && stage.exists("left/a.txt"))
        // Another folder under the name of the target folder.
        let other = try stage.planner.plan(Request(.copy, [path("left/a.txt")], to: path("right/f")))
        try stage.fs.rename(path("right/f"), to: path("right/g"))
        try stage.fs.makeFolder(path("right/f"))
        #expect(try await stage.run(other).items[0].reason == .changedSince)
    }

    @Test("A name taken in the last moment, in every way that a run uses a name", arguments: ["right", "usb"])
    func nameTakenLate(to: String) async throws {
        for (choice, move) in [(Choice.replace, false), (.replace, true), (.keepBoth, false), (.keepBoth, true)] {
            let stage = Stage(usbTrash: false) { event, stage in
                // Just before the final name is given, another program takes it.
                if case .call(let call) = event, call.call == .journal, stage.exists("\(to)/ready") {
                    try? stage.fs.delete(path("\(to)/ready"))
                    stage.write("\(to)/a.txt", "\(to)/a copy.txt")
                }
                if case .call(let call) = event, [.trash, .rename].contains(call.call), choice == .replace,
                    !stage.exists("\(to)/a.txt")
                { stage.write("\(to)/ready") }
            }
            stage.write("left/a.txt")
            try stage.fs.write(path("\(to)/a.txt"), Data("old".utf8))
            if choice == .keepBoth { stage.write("\(to)/ready") }
            let plan = try stage.planner.plan(Request(move ? .move : .copy, [path("left/a.txt")], to: path(to)))
            let result = try await stage.run(plan, Choices(all: choice), .init(trace: true))
            let item = result.items[0]
            if choice == .replace {
                #expect(item.state == .skipped && item.reason == .nameClash)
                #expect(stage.content(item.keptAs!.text) == "old")
                #expect(stage.content("left/a.txt") == "content of left/a.txt")
                #expect(stage.content("\(to)/a.txt") == "content of \(to)/a.txt")
            } else {
                #expect(item.state == .done && item.target == path("\(to)/a copy 2.txt"))
            }
            #expect(!stage.all.contains { $0.hasSuffix(".partial") })
        }
    }

    @Test("US-7/AC8: a file saved while its folder moves to another disk stays")
    func savedDuringMove() async throws {
        let stage = Stage { event, stage in
            if case .call(let call) = event, call.call == .place {
                try! stage.fs.write(path("left/f/7"), Data("new version".utf8))
                stage.write("left/f/extra")
            }
        }
        for n in 1...100 { stage.write("left/f/\(n)") }
        let result = try await stage.run(Request(.move, [path("left/f")], to: path("usb")), .init(), .init(trace: true))
        #expect(result.items[0].state == .failed && result.items[0].reason == .changedSince)
        #expect(result.items[0].left == [path("left/f/7"), path("left/f/extra")])
        #expect(stage.content("left/f/7") == "new version" && !result.succeeded)
        #expect(try stage.fs.list(path("usb/f")).count == 100)
    }

    @Test("A file that changes while it is copied fails, and leaves nothing behind")
    func savedDuringCopy() async throws {
        let stage = Stage(canClone: false) { event, stage in
            if case .call(let call) = event, call.call == .journal, call.n == 2 { stage.write("go") }
        }
        try stage.fs.write(path("left/a.txt"), Data(count: 3_000_000))
        let plan = try stage.planner.plan(Request(.copy, [path("left/a.txt")], to: path("right")))
        let task = try await stage.queue.run(plan, by: UserGesture(), .init(pauseAt: RunPoint(call: 3, bytes: 1_500_000)))
        while await !stage.queue.isEmpty, await stage.queue.isBusy() { await Task.yield() }
        try stage.fs.write(path("left/a.txt"), Data("short".utf8))
        #expect(await stage.queue.goOn())
        let result = try await task.value
        #expect(result.items[0].state == .failed && stage.all.count { $0.hasPrefix("right/") } == 0)
    }

    @Test("US-7/AC12: links are moved as links")
    func links() async throws {
        stage.write("left/f/x", "right/other/y")
        try stage.fs.addLink(path("left/f/link"), to: path("right/other"))
        try await stage.run(Request(.move, [path("left/f")], to: path("usb")))
        #expect(try stage.fs.read(path("usb/f/link")).kind == .link)
        #expect(stage.exists("right/other/y"))
    }

    @Test("US-7/AC19, AC22: what a disk cannot keep")
    func cannotKeep() async throws {
        let stage = Stage(cannotKeep: [.tags, .links, .rights])
        try stage.fs.write(path("left/a.txt"), Data("a".utf8), tags: ["Red"], rights: 0o600)
        try stage.fs.addLink(path("left/link"), to: path("left/a.txt"))
        stage.write("left/f/x")
        try stage.fs.addLink(path("left/f/link"), to: path("left/a.txt"))
        let result = try await stage.run(
            Request(.move, [path("left/a.txt"), path("left/link"), path("left/f")], to: path("usb")))
        #expect(result.items.map(\.state) == [.done, .failed, .failed])
        #expect(result.items[0].notKept == [.tags])
        #expect(result.items[1].reason == .cannotKeep)
        #expect(stage.content("usb/a.txt") == "a")
        #expect(stage.all == ["left", "left/f", "left/f/link", "left/f/x", "left/link", "right", "usb", "usb/a.txt"])
    }

    @Test("US-7/AC6, US-13/AC10, US-11/AC10: no access")
    func noAccess() async throws {
        stage.write("left/a.txt", "locked/b.txt")
        try stage.fs.addFolder(path("locked"), rights: 0o555)
        try stage.fs.addFolder(path("usb/locked"), rights: 0o555)
        for target in ["locked", "usb/locked"] {
            let result = try await stage.run(Request(.move, [path("left/a.txt")], to: path(target)))
            #expect(result.items[0].state == .failed && result.items[0].reason == .noAccess && !result.succeeded)
        }
        #expect(try await stage.run(Request(.makeFolder, to: path("locked"))).items[0].reason == .noAccess)
        let trash = try await stage.run(Request(.trash, [path("left/a.txt"), path("locked/b.txt")]))
        #expect(trash.items.map(\.state) == [.done, .failed] && trash.items[1].reason == .noAccess)
        #expect(try await stage.run(Request(.move, [path("locked/b.txt")], to: path("usb"))).items[0].reason == .noAccess)
        #expect(!stage.exists("usb/b.txt"))
    }

    @Test("US-13/AC1, AC2, AC7, AC8: make, rename, duplicate, and undo each")
    func makeRenameDuplicate() async throws {
        stage.write("left/a.txt")
        try await stage.run(Request(.makeFolder, to: path("left")))
        try await stage.run(Request(.makeFile, to: path("left"), name: "n.md"))
        try await stage.run(Request(.rename, [path("left/a.txt")], name: "A.txt"))
        #expect(try stage.fs.read(path("left/a.txt")).path.name == "A.txt")
        try await stage.run(Request(.duplicate, [path("left/A.txt")]))
        #expect(stage.content("left/A copy.txt") == "content of left/a.txt")
        for _ in 1...4 { #expect(try await stage.undo().succeeded) }
        #expect(stage.all == ["left", "left/a.txt", "right", "usb"])
        #expect(stage.trashed.count == 3)
        // Names taken after the plan: Werf's own name moves on, the user's name does not.
        let own = try stage.planner.plan(Request(.makeFile, to: path("left")))
        let typed = try stage.planner.plan(Request(.makeFile, to: path("left"), name: "t"))
        let copy = try stage.planner.plan(Request(.duplicate, [path("left/a.txt")]))
        stage.write("left/New file.txt", "left/t", "left/a copy.txt")
        #expect(try await stage.run(own).items[0].target == path("left/New file 2.txt"))
        #expect(try await stage.run(typed).items[0].reason == .nameClash)
        #expect(try await stage.run(copy).items[0].target == path("left/a copy 2.txt"))
    }

    @Test("US-11/AC1, AC11, AC12: Trash and delete now")
    func removal() async throws {
        stage.write("left/a.txt", "left/f/x", "left/f/y", "left/f/z")
        try stage.fs.addLink(path("left/link"), to: path("left/f"))
        try await stage.run(Request(.deleteNow, [path("left/link"), path("left/f/x")], confirm: true))
        #expect(!stage.exists("left/link") && !stage.exists("left/f/x"))
        #expect(try stage.fs.list(path("left/f")).count == 2 && stage.trashed.isEmpty)
        await expectRefusal(.undoImpossible) { try await stage.undo() }
        try await stage.run(Request(.trash, [path("left/a.txt"), path("left/f")]))
        #expect(stage.trashed.count == 4)
        try await stage.undo()
        #expect(stage.exists("left/a.txt") && stage.exists("left/f/y") && stage.trashed.isEmpty)
        try await stage.run(Request(.deleteNow, [path("left/f")], confirm: true))
        #expect(!stage.exists("left/f"))
    }

    @Test("US-11/AC5, AC8, AC9: the Trash of all disks, emptied as it was counted")
    func trash() async throws {
        stage.write("left/a", "left/b", "usb/c", "left/f/x")
        try await stage.run(Request(.trash, ["left/a", "left/f", "usb/c"].map(path)))
        let keeper = TrashKeeper(fs: stage.fs, disks: [.root, path("usb")])
        #expect(try TrashKeeper(fs: Stage().fs, disks: [.root, path("usb")]).list().isEmpty)
        let counted = try keeper.list()
        #expect(counted.map(\.name) == ["a", "f", "c"] && counted.map(\.disk) == [.root, .root, path("usb")])
        #expect(counted[1].size == Int64("content of left/f/x".utf8.count))
        try await stage.run(Request(.trash, [path("left/b")]))
        let result = try await keeper.empty(counted, store: MemoryStateStore(), clock: stage.clock, by: UserGesture())
        #expect(result.succeeded && result.bytes == counted.reduce(0) { $0 + $1.size })
        #expect(try keeper.list().map(\.name) == ["b"])
        #expect(try await keeper.empty([], store: MemoryStateStore(), clock: stage.clock, by: UserGesture()).items.isEmpty)
        // The first undo brings b back; the second one finds an empty Trash.
        #expect(try await stage.undo().succeeded)
        let undone = try await stage.undo()
        #expect(undone.items.allSatisfy { $0.reason == .undoImpossible && $0.detail == .itemGone })
        #expect(TrashKeeper(fs: Stage(hasTrash: false).fs, disks: [.root]).isEmpty)
    }

    @Test("A run ends with its errors when the disk fails at any call", arguments: [CallName.copy, .rename, .trash, .delete, .makeFolder, .setTags])
    func failures(at name: CallName) async throws {
        for move in [false, true] {
            for to in ["right", "usb"] {
                let stage = Stage()
                stage.write("left/a.txt", "left/f/x", "\(to)/a.txt")
                stage.fs.failWhen { call, _ in call == name ? .noAccess : nil }
                let request = Request(move ? .move : .copy, [path("left/a.txt"), path("left/f")], to: path(to))
                _ = try await stage.run(request, Choices(all: .replace))
                stage.fs.failWhen(nil)
                _ = try await stage.recover()
                // Whatever failed, both contents are still somewhere.
                let contents = Set(try stage.fs.everything().compactMap { stage.fs.content($0) }.map { String(decoding: $0, as: UTF8.self) })
                #expect(contents.isSuperset(of: ["content of left/a.txt", "content of \(to)/a.txt", "content of left/f/x"]))
            }
        }
    }
}

extension TrashKeeper { var isEmpty: Bool { (try? list().isEmpty) ?? false } }

@Suite struct QueueTests {
    /// A session command after the run stands still.
    private func standStill(_ stage: Stage) async {
        while await stage.queue.isBusy() { await Task.yield() }
    }

    private func bigFiles(_ stage: Stage, _ count: Int, size: Int = 4_000_000) -> [ItemPath] {
        (1...count).map { n in
            let file = path("left/\(n)")
            try! stage.fs.write(file, Data(repeating: UInt8(n), count: size))
            return file
        }
    }

    @Test("US-7/AC4, US-8/AC16, US-9/AC16: a cancel halfway, and its undo", arguments: [false, true])
    func cancel(move: Bool) async throws {
        let stage = Stage()
        let files = bigFiles(stage, 5)
        let plan = try stage.planner.plan(Request(move ? .move : .copy, files, to: path("usb")))
        // The third copy: header, then per item start, copy, copied, place, (delete), end.
        let third = move ? 2 + 2 * 6 + 2 - 1 : 2 + 2 * 5 + 2 - 1
        let task = try await stage.queue.run(
            plan, by: UserGesture(), .init(trace: true, pauseAt: RunPoint(call: third, bytes: 2_000_000)))
        await standStill(stage)
        #expect(await stage.queue.cancel())
        let result = try await task.value
        #expect(result.state == .cancelled && !result.succeeded)
        #expect(result.items.map(\.state) == [.done, .done, .cancelled, .cancelled, .cancelled])
        #expect(stage.all.filter { $0.hasPrefix("usb/") } == ["usb/1", "usb/2"])
        #expect(stage.all.count { $0.hasPrefix("left/") } == (move ? 3 : 5))
        try await stage.undo()
        #expect(stage.all.count { $0.hasPrefix("left/") } == 5 && stage.all.count { $0.hasPrefix("usb/") } == 0)
    }

    @Test("US-8/AC2, AC3, AC15: pause halfway, then go on")
    func pause() async throws {
        let stage = Stage()
        let files = bigFiles(stage, 3)
        let plan = try stage.planner.plan(Request(.copy, files, to: path("usb")))
        let task = try await stage.queue.run(plan, by: UserGesture(), .init(pauseAt: RunPoint(call: 8, bytes: 2_000_000)))
        await standStill(stage)
        #expect(await stage.queue.pause())
        await standStill(stage)
        #expect(await stage.queue.goOn(), "a hold is over after a pause; only resume goes on")
        await standStill(stage)
        #expect(try stage.fs.list(path("usb")).map(\.size) == [2_000_000, 4_000_000])
        stage.clock.pass(100)
        #expect(await stage.queue.resume(plan.id))
        let result = try await task.value
        #expect(result.items.allSatisfy { $0.state == .done } && result.seconds == 0)
        for n in 1...3 { #expect(stage.fs.content(path("usb/\(n)")) == Data(repeating: UInt8(n), count: 4_000_000)) }
        let progress = stage.events.withLock { $0.compactMap { if case .progress(let line) = $0 { line } else { nil } } }
        #expect(progress.contains { $0.done == 1 && $0.of == 3 && $0.bytes == 6_000_000 })
        #expect(await !stage.queue.pause())
    }

    @Test("US-8/AC3: a pause works inside a file, and progress is told while a file is copied")
    func pauseInFile() async throws {
        let stage = Stage { event, stage in
            if case .held = event { stage.clock.pass(1) }
        }
        let task = try await stage.queue.run(
            stage.planner.plan(Request(.copy, bigFiles(stage, 1), to: path("usb"))), by: UserGesture(),
            .init(pauseAt: RunPoint(call: 3, bytes: 1_000_000)))
        await standStill(stage)
        #expect(await !stage.queue.isBeforeHold)
        _ = await stage.queue.pause()
        _ = await stage.queue.goOn()
        for _ in 1...200 { await Task.yield() }
        #expect(try stage.fs.list(path("usb")).map(\.size) == [1_000_000])
        // The pause is told, also when it takes the place of a hold.
        #expect(await !stage.queue.isBeforePause)
        #expect(stage.events.withLock { $0.contains { if case .state(let line) = $0 { line.state == .paused } else { false } } })
        _ = await stage.queue.resume()
        #expect(try await task.value.succeeded)
        let progress = stage.events.withLock { $0.compactMap { if case .progress(let line) = $0 { line } else { nil } } }
        #expect(progress.contains { $0.done == 0 && $0.bytes > 0 && $0.bytes < 4_000_000 })
    }

    @Test("A run that nobody pauses never says so, and tells its progress at most four times a second")
    func plainRun() async throws {
        let stage = Stage()
        #expect(try await stage.run(Request(.copy, bigFiles(stage, 2), to: path("usb"))).succeeded)
        let states = stage.events.withLock { $0.compactMap { if case .state(let line) = $0 { line.state } else { nil } } }
        #expect(states == [.queued, .running])
        #expect(stage.events.withLock { $0.count { if case .progress = $0 { true } else { false } } } == 2)
        #expect(await !stage.queue.isBeforeHold)
        #expect(await !stage.queue.isBusy())
    }

    @Test("US-7/AC4: after a cancel nothing new is started")
    func cancelBetweenItems() async throws {
        for to in ["usb", "right"] {
            let stage = Stage()
            let files = bigFiles(stage, 3, size: 10)
            let task = try await stage.queue.run(
                stage.planner.plan(Request(.move, files, to: path(to))), by: UserGesture(),
                .init(trace: true, pauseAt: RunPoint(call: 2)))
            await standStill(stage)
            _ = await stage.queue.cancel()
            #expect(try await task.value.items.map(\.state) == [.cancelled, .cancelled, .cancelled])
            #expect(stage.calls.allSatisfy { $0.call == .journal || $0.call == .delete }, "\(stage.calls.map(\.call))")
            #expect(stage.all.count { $0.hasPrefix("\(to)/") } == 0)
        }
    }

    @Test("An original goes only after its copy is flushed to the disk")
    func flushFirst() async throws {
        let stage = Stage { event, stage in
            guard case .call(let call) = event, call.call == .place else { return }
            #expect(stage.fs.flushed.contains { $0 == call.from }, "\(call.path)")
        }
        stage.write("left/a.txt", "left/b.txt", "usb/b.txt")
        try await stage.run(Request(.move, [path("left/a.txt")], to: path("usb")), .init(), .init(trace: true))
        try await stage.run(Request(.copy, [path("left/b.txt")], to: path("usb")), Choices(all: .replace), .init(trace: true))
        #expect(stage.fs.flushed.count == 2)
    }

    @Test("A replace of which nothing works any more: the result names where the old item is")
    func nothingGoesBack() async throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/a.txt", "usb/a.txt")
        let renames = Mutex(0)
        stage.fs.failWhen { call, _ in
            guard call == .rename else { return nil }
            return renames.withLock { $0 += 1; return $0 > 1 ? .noAccess : nil }
        }
        let item = try await stage.run(Request(.copy, [path("left/a.txt")], to: path("usb")), Choices(all: .replace)).items[0]
        #expect(item.reason == .noAccess && stage.content(item.keptAs?.text ?? "") == "content of usb/a.txt")
        #expect(stage.exists("left/a.txt"))
    }

    @Test("A replace that fails at the final name brings the old item back", arguments: [false, true])
    func oldComesBack(hasTrash: Bool) async throws {
        let stage = Stage(usbTrash: hasTrash)
        stage.write("left/a.txt", "usb/a.txt")
        let hasFailed = Mutex(false)
        stage.fs.failWhen { call, item in
            guard call == .rename, item.name.hasSuffix(".partial") else { return nil }
            return hasFailed.withLock { failed in
                defer { failed = true }
                return failed ? nil : .noAccess
            }
        }
        let item = try await stage.run(Request(.move, [path("left/a.txt")], to: path("usb")), Choices(all: .replace)).items[0]
        #expect(item.state == .failed && item.reason == .noAccess && item.keptAs == nil && item.trashedTo == nil)
        #expect(stage.all == ["left", "left/a.txt", "right", "usb", "usb/a.txt"] && stage.trashed.isEmpty)
        #expect(stage.content("usb/a.txt") == "content of usb/a.txt")
    }

    @Test("An old item that cannot be deleted after a replace is named")
    func oldStays() async throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/a.txt", "usb/a.txt")
        stage.fs.failWhen { call, item in call == .delete && item.name.hasSuffix(".old") ? .noAccess : nil }
        let item = try await stage.run(Request(.copy, [path("left/a.txt")], to: path("usb")), Choices(all: .replace)).items[0]
        #expect(item.state == .done && stage.content(item.keptAs?.text ?? "") == "content of usb/a.txt")
        #expect(stage.content("usb/a.txt") == "content of left/a.txt")
    }

    @Test("A duplicate whose name is taken in the last moment gets the next one")
    func duplicateLate() async throws {
        let stage = Stage { event, stage in
            if case .call(let call) = event, call.call == .clone { stage.write("left/a copy.txt") }
        }
        stage.write("left/a.txt")
        let item = try await stage.run(Request(.duplicate, [path("left/a.txt")]), .init(), .init(trace: true)).items[0]
        #expect(item.state == .done && item.target == path("left/a copy 2.txt"))
        #expect(stage.content("left/a copy.txt") == "content of left/a copy.txt")
    }

    @Test("US-7/AC14: working time leaves out sleep, and counts work (NAT-09)")
    func workingTime() async throws {
        let stage = Stage { event, stage in
            if case .call(let call) = event, call.call == .copy {
                stage.clock.pass(2)
                stage.clock.sleep(300)
            }
        }
        let result = try await stage.run(Request(.copy, bigFiles(stage, 2), to: path("usb")), .init(), .init(trace: true))
        #expect(result.seconds == 4 && result.succeeded)
    }

    @Test("US-7/AC5: the disk gets full; the run waits, and goes on when there is room")
    func diskFull() async throws {
        let stage = Stage(usbFree: 20_000_000)
        let files = bigFiles(stage, 3)
        let plan = try stage.planner.plan(Request(.copy, files, to: path("usb")))
        let task = try await stage.queue.run(plan, by: UserGesture(), .init(pauseAt: RunPoint(call: 8, bytes: 2_000_000)))
        await standStill(stage)
        stage.fs.setFree(1_000_000, on: "usb")
        _ = await stage.queue.goOn()
        await standStill(stage)
        #expect(await stage.isWaitingForSpace())
        #expect(stage.all.filter { $0.hasPrefix("usb/") } == ["usb/1"])
        let paused = stage.events.withLock { events in
            events.compactMap { event -> RunEvent.State? in
                if case .state(let state) = event, state.state == .paused { state } else { nil }
            }
        }
        #expect(paused.last?.reason == .diskFull && paused.last?.items?[1].state == .failed)
        #expect(paused.last?.items?[1].reason == .diskFull)
        stage.fs.setFree(20_000_000, on: "usb")
        _ = await stage.queue.resume()
        #expect(try await task.value.items.allSatisfy { $0.state == .done })
    }

    @Test("FD12: outside a session a full disk ends the run; nothing is copied when it cannot fit")
    func diskFullOutsideSession() async throws {
        let stage = Stage(usbFree: 9_000_000, waitsWhenFull: false)
        let result = try await stage.run(Request(.copy, bigFiles(stage, 3), to: path("usb")))
        #expect(result.state == .cancelled)
        #expect(result.items.map(\.state) == [.failed, .cancelled, .cancelled] && result.items[0].reason == .diskFull)
        #expect(stage.all.count { $0.hasPrefix("usb/") } == 0)
    }

    @Test("O7: emptying the Trash is in the queue, holds up no other work, and is not undone")
    func emptyingInTheQueue() async throws {
        let stage = Stage()
        stage.write("usb/c", "usb/d", "right/a.txt")
        try await stage.run(Request(.trash, [path("usb/c")]))
        try await stage.run(Request(.rename, [path("right/a.txt")], name: "b.txt"))
        let counted = try TrashKeeper(fs: stage.fs, disks: [.root, path("usb")]).list()
        let plan = TrashKeeper.plan(counted)
        let first = try await stage.queue.run(plan, by: UserGesture(), .init(pauseAt: RunPoint(call: 1)), isAside: true)
        await standStill(stage)
        #expect(await stage.queue.uses(path("usb")))
        #expect(await !stage.isEmpty())
        try await stage.run(Request(.rename, [path("right/b.txt")], name: "c.txt"))
        try await stage.run(Request(.copy, [path("right/c.txt")], to: path("usb")))
        #expect(stage.exists("usb/c.txt") && counted.allSatisfy { stage.exists($0.path.text) })
        _ = await stage.queue.goOn(plan.id)
        #expect(try await first.value.succeeded)
        #expect(await !stage.queue.uses(path("usb")))
        #expect(await stage.queue.undoRun == plan.id)
        await stage.queue.forgetUndo(plan.id)
        // Through the keeper nothing is left to forget.
        try await stage.run(Request(.trash, [path("usb/d")]))
        let before = await stage.queue.undoRun
        let more = try TrashKeeper(fs: stage.fs, disks: [path("usb")]).list()
        let result = try await TrashKeeper.empty(more, TrashKeeper.plan(more), in: stage.queue, by: UserGesture())
        #expect(result.succeeded && result.bytes == more.reduce(0) { $0 + $1.size })
        #expect(await stage.queue.undoRun == before)
    }

    @Test("US-8/AC11: quick work passes a long copy, unless the folders overlap")
    func lanes() async throws {
        let stage = Stage()
        stage.write("right/a.txt")
        let plan = try stage.planner.plan(Request(.copy, bigFiles(stage, 1), to: path("usb")))
        let copy = try await stage.queue.run(plan, by: UserGesture(), .init(pauseAt: RunPoint(call: 3, bytes: 1)))
        await standStill(stage)
        try await stage.run(Request(.rename, [path("right/a.txt")], name: "b.txt"))
        #expect(stage.exists("right/b.txt"))
        let inside = try await stage.queue.run(
            stage.planner.plan(Request(.rename, [path("left/1")], name: "one")), by: UserGesture())
        let second = try await stage.queue.run(
            stage.planner.plan(Request(.copy, [path("right/b.txt")], to: path("usb"))), by: UserGesture())
        await standStill(stage)
        #expect(stage.exists("left/1") && !stage.exists("usb/b.txt"))
        #expect(await !stage.isEmpty())
        // A cancel means the run that works, not the ones behind it.
        #expect(await stage.queue.cancel())
        #expect(try await copy.value.state == .cancelled)
        #expect(try await inside.value.succeeded)
        #expect(try await second.value.succeeded)
        #expect(stage.exists("left/one") && stage.exists("usb/b.txt") && !stage.exists("usb/1"))
    }

    @Test("US-8/AC11: a folder and what is inside it overlap, both ways; the Trash is quick work")
    func overlap() async throws {
        for (copied, trashed, waits) in [("left/f", "left/f/x", true), ("left/f/x", "left/f", true), ("left/f/x", "left/g", false)] {
            let stage = Stage()
            stage.write("left/f/x", "left/g")
            let copy = try await stage.queue.run(
                stage.planner.plan(Request(.copy, [path(copied)], to: path("usb"))), by: UserGesture(),
                .init(pauseAt: RunPoint(call: 3)))
            await standStill(stage)
            let trash = try await stage.queue.run(
                stage.planner.plan(Request(.trash, [path(trashed)])), by: UserGesture())
            if waits { await standStill(stage) } else { _ = try await trash.value }
            #expect(stage.exists(trashed) == waits, "\(trashed) during a copy of \(copied)")
            _ = await stage.queue.goOn()
            #expect(try await copy.value.succeeded)
            #expect(try await trash.value.succeeded)
            #expect(!stage.exists(trashed))
        }
    }

    @Test("A temporary name that is taken: the file there is not Werf's, and stays")
    func temporaryNameTaken() async throws {
        let stage = Stage()
        stage.write("left/a.txt")
        let plan = try stage.planner.plan(Request(.copy, [path("left/a.txt")], to: path("usb")))
        let taken = "usb/.werf-\(plan.id.description.prefix(4))-1.partial"
        stage.write(taken)
        try await #expect(stage.run(plan).succeeded)
        #expect(stage.content(taken) == "content of \(taken)" && stage.content("usb/a.txt") == "content of left/a.txt")
    }

    @Test("Cancel means the run that works now, also when an earlier run is done")
    func cancelSecond() async throws {
        let stage = Stage()
        let files = bigFiles(stage, 3)
        var tasks: [Task<RunResult, any Error>] = []
        for (n, file) in files.enumerated() {
            let plan = try stage.planner.plan(Request(.copy, [file], to: path("usb")))
            tasks.append(
                try await stage.queue.run(plan, by: UserGesture(), n < 2 ? .init(pauseAt: RunPoint(call: 3)) : .init()))
        }
        await standStill(stage)
        _ = await stage.queue.goOn()
        #expect(try await tasks[0].value.succeeded)
        while await !stage.queue.isEmpty, await stage.queue.isBusy() { await Task.yield() }
        #expect(await stage.queue.cancel())
        #expect(try await tasks[1].value.state == .cancelled)
        #expect(try await tasks[2].value.state == .finished)
        let states = stage.events.withLock { $0.compactMap { if case .state(let state) = $0 { state.state } else { nil } } }
        #expect(states.contains(.stopping))
    }

    @Test("An original that cannot be deleted after its copy: failed, and named")
    func originalStays() async throws {
        let stage = Stage()
        stage.write("left/a.txt")
        stage.fs.failWhen { call, item in call == .delete && item == path("left/a.txt") ? .noAccess : nil }
        let item = try await stage.run(Request(.move, [path("left/a.txt")], to: path("usb"))).items[0]
        #expect(item.reason == .noAccess && item.left == [path("left/a.txt")])
        #expect(stage.exists("left/a.txt") && stage.exists("usb/a.txt"))
    }

    @Test("The trace tells an item that leaves the Trash from another rename")
    func callNames() async throws {
        let stage = Stage()
        stage.write("left/a.txt", "right/a.txt")
        try await stage.run(Request(.move, [path("left/a.txt")], to: path("right")), Choices(all: .replace), .init(trace: true))
        #expect(stage.calls.map(\.call).filter { $0 != .journal } == [.trash, .rename])
        stage.events.withLock { $0 = [] }
        try await stage.undo(.init(trace: true))
        #expect(stage.calls.map(\.call).filter { $0 != .journal } == [.rename, .untrash])
    }

    @Test("A waiting run can be cancelled by its id before it starts")
    func cancelQueued() async throws {
        let stage = Stage()
        let files = bigFiles(stage, 2)
        let first = try await stage.queue.run(
            stage.planner.plan(Request(.copy, [files[0]], to: path("usb"))), by: UserGesture(), .init(pauseAt: RunPoint(call: 1)))
        let plan = try stage.planner.plan(Request(.copy, [files[1]], to: path("usb")))
        let second = try await stage.queue.run(plan, by: UserGesture())
        #expect(await stage.queue.cancel(plan.id))
        while await stage.queue.isBeforeHold { await Task.yield() }
        _ = await stage.queue.goOn()
        #expect(try await first.value.succeeded)
        let result = try await second.value
        #expect(result.state == .cancelled && result.items[0].state == .cancelled)
        #expect(stage.store.journals().count == 1)
    }

    @Test("US-8/AC7, AC13: finish and then quit takes no new work")
    func close() async throws {
        let stage = Stage()
        let files = bigFiles(stage, 3)
        let task = try await stage.queue.run(
            stage.planner.plan(Request(.copy, files, to: path("usb"))), by: UserGesture(), .init(pauseAt: RunPoint(call: 4)))
        await standStill(stage)
        _ = await stage.queue.pause()
        await standStill(stage)
        await stage.queue.close()
        await expectRefusal(.cancelled, .quitting) {
            try await stage.run(Request(.rename, [files[0]], name: "x"))
        }
        #expect(try await task.value.items.count { $0.state == .done } == 3)
        #expect(await stage.isEmpty())
    }

    @Test("US-8/AC14: a disk that is pulled out; its temporary file goes at the next recovery")
    func pulledOut() async throws {
        let stage = Stage(keepsJournals: false)
        let files = bigFiles(stage, 2)
        let task = try await stage.queue.run(
            stage.planner.plan(Request(.move, files, to: path("usb"))), by: UserGesture(),
            .init(pauseAt: RunPoint(call: 3, bytes: 2_000_000)))
        await standStill(stage)
        let putIn = try stage.fs.removeDisk(path("usb"))
        _ = await stage.queue.goOn()
        let result = try await task.value
        #expect(result.items.allSatisfy { $0.state == .failed && $0.reason == .gone && $0.detail == .driveGone })
        #expect(stage.all == ["left", "left/1", "left/2", "right"])
        let waiting = try await stage.recover()
        #expect(waiting[0].items[0].reason == .driveUnavailable && stage.store.journals().count == 1)
        putIn()
        #expect(try await stage.recover()[0].items[0].found == .cleaned)
        #expect(stage.all == ["left", "left/1", "left/2", "right", "usb"] && stage.store.journals().isEmpty)
    }

    @Test("A plan runs once; a point that does not exist runs nothing")
    func refusals() async throws {
        let stage = Stage()
        stage.write("left/a.txt")
        let plan = try stage.planner.plan(Request(.copy, [path("left/a.txt")], to: path("usb")))
        for point in [RunPoint(call: 99), RunPoint(call: 2, bytes: 1), RunPoint(call: 3, bytes: 1000), RunPoint(call: 99, bytes: 0)] {
            await expectRefusal(.notUnderstood) { try await stage.run(plan, .init(), .init(stopAfter: point)) }
            await expectRefusal(.notUnderstood) { try await stage.run(plan, .init(), .init(pauseAt: point)) }
        }
        #expect(!stage.exists("usb/a.txt") && stage.store.journals().isEmpty)
        try await stage.run(plan)
        await expectRefusal(.notPermittedAction, .alreadyRan) { try await stage.run(plan) }
        await expectRefusal(.undoImpossible) { try await Stage().undo() }
    }
}
