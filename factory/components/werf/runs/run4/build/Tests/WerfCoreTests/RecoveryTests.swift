import Foundation
import Synchronization
import Testing

@testable import WerfCore

/// A state folder in which one journal cannot be read, or cannot be written.
private struct FailingStore: StateStore {
    let store: MemoryStateStore
    let run: RunID
    let reads: Bool

    init(_ store: MemoryStateStore, _ run: RunID, reads: Bool) { (self.store, self.run, self.reads) = (store, run, reads) }

    func journals() -> [RunID] { store.journals() }
    func readJournal(_ run: RunID) throws -> [Data] {
        if reads, run == self.run { throw CocoaError(.fileReadUnknown) }
        return try store.readJournal(run)
    }
    func createJournal(_ run: RunID, firstLine: Data) throws { try store.createJournal(run, firstLine: firstLine) }
    func appendJournal(_ run: RunID, line: Data) throws {
        if !reads, run == self.run { throw CocoaError(.fileWriteUnknown) }
        try store.appendJournal(run, line: line)
    }
    func removeJournal(_ run: RunID) throws { try store.removeJournal(run) }
    func setAsideJournal(_ run: RunID, as name: String) throws -> String { try store.setAsideJournal(run, as: name) }
    func readMoves() -> [Data] { store.readMoves() }
    func updateMoves(_ change: ([Data]) throws -> [Data]) throws { try store.updateMoves(change) }
}

/// One kind of change, on one kind of disk, for the stop at every step (US-7/AC3).
struct CrashCase: Sendable, CustomTestStringConvertible {
    var name: String
    var action: Request.Action
    var items: [String]
    var to: String
    var choices = Choices()
    var undo = false
    var usbTrash = true
    var usbClone = true
    var canClone = true

    var testDescription: String {
        "\(undo ? "undo of " : "")\(name) to \(to)\(usbTrash ? "" : ", no Trash")\(canClone ? "" : ", no clones")"
    }

    static let all: [CrashCase] = {
        let kinds: [(String, Request.Action, [String], Choices)] = [
            ("copy", .copy, ["left/new.txt", "left/g"], Choices()),
            ("move", .move, ["left/new.txt", "left/g"], Choices()),
            ("replace by copy", .copy, ["left/a.txt"], Choices(all: .replace)),
            ("replace by move", .move, ["left/a.txt"], Choices(all: .replace)),
            ("merge by copy", .copy, ["left/f"], Choices(all: .replace, [1: .merge])),
            ("merge by move", .move, ["left/f"], Choices(all: .replace, [1: .merge])),
            ("keep both by move", .move, ["left/a.txt", "left/f"], Choices(all: .keepBoth)),
            ("replace a folder", .move, ["left/f"], Choices(all: .replace)),
        ]
        var cases: [CrashCase] = []
        for (name, action, items, choices) in kinds {
            for undo in [false, true] {
                let base = CrashCase(name: name, action: action, items: items, to: "right", choices: choices, undo: undo)
                cases.append(base)
                var usb = base
                usb.to = "usb"
                cases.append(usb)
                usb.usbClone = false
                usb.usbTrash = false
                if name != "replace a folder" { cases.append(usb) }
                var plain = base
                plain.canClone = false
                cases.append(plain)
            }
        }
        cases.append(CrashCase(name: "trash", action: .trash, items: ["left/a.txt", "left/f"], to: "right"))
        cases.append(CrashCase(name: "trash", action: .trash, items: ["left/a.txt", "left/f"], to: "right", undo: true))
        cases.append(CrashCase(name: "duplicate", action: .duplicate, items: ["left/a.txt", "left/f"], to: "right"))
        cases.append(CrashCase(name: "duplicate", action: .duplicate, items: ["left/a.txt", "left/f"], to: "right", undo: true))
        return cases
    }()

    func makeStage() -> Stage {
        let stage = Stage(canClone: canClone, usbTrash: usbTrash, usbClone: usbClone, keepsJournals: false)
        stage.write("left/a.txt", "left/new.txt", "left/f/same", "left/f/new", "left/f/sub/deep", "left/g/x", "left/g/sub/y")
        stage.write("\(to)/a.txt", "\(to)/f/same", "\(to)/f/old", "\(to)/f/sub/other")
        return stage
    }

    /// Runs the change, stopped at a point. An undo is stopped, not the run before it.
    func start(_ stage: Stage, _ options: CallCounter.Options) async throws {
        let request = Request(
            action, items.map(path), to: [.trash, .duplicate].contains(action) ? nil : path(to))
        if undo {
            try await stage.run(request, choices)
            stage.events.withLock { $0 = [] }
            try await stage.undo(confirm: true, options)
        } else {
            try await stage.run(request, choices, options)
        }
    }

    /// The contents that may be gone in the end: the old item of a replace without a Trash.
    func mayBeGone(_ content: String) -> Bool {
        !usbTrash && content.hasPrefix("content of usb/") && (name.hasPrefix("replace") || name.hasPrefix("merge"))
    }
}

@Suite struct RecoveryTests {
    private static let stop: @Sendable () throws -> Void = { throw Stopped() }

    private func snapshot(_ stage: Stage) throws -> [String: String] {
        try stage.fs.everything().reduce(into: [:]) { all, item in
            all[item.text] = try stage.fs.read(item).kind == .folder ? "folder" : stage.content(item.text)
        }
    }

    private func check(_ stage: Stage, _ crash: CrashCase, _ before: Set<String>, _ point: RunPoint) throws {
        let after = try snapshot(stage)
        for content in before where !crash.mayBeGone(content) {
            #expect(after.values.contains(content), "\(content) is gone after a stop at \(point.text)")
        }
        #expect(Set(after.values).subtracting(before).isEmpty, "half a file after a stop at \(point.text)")
        #expect(!after.keys.contains { $0.contains(".werf-") && !$0.contains(MemoryFileSystem.trashName) }, "a temporary file after a stop at \(point.text): \(after.keys.sorted())")
        #expect(stage.store.journals().isEmpty)
    }

    @Test("US-7/AC3, AC21: a stop at every step, and a recovery that is stopped at every step", arguments: CrashCase.all)
    func stopEverywhere(_ crash: CrashCase) async throws {
        let whole = crash.makeStage()
        let before = Set(try snapshot(whole).values)
        try await crash.start(whole, .init(trace: true))
        let calls = whole.calls
        #expect(calls.count > 4)
        var points = (0...calls.count).map { RunPoint(call: $0) }
        points += calls.filter { $0.call == .copy }.map { RunPoint(call: $0.n, bytes: $0.bytes! / 2) }
        for point in points {
            let stage = crash.makeStage()
            await #expect(throws: Stopped.self) { try await crash.start(stage, .init(stopAfter: point, stop: Self.stop)) }
            let recovered = try await stage.recover()
            try check(stage, crash, before, point)
            #expect(try await stage.recover().isEmpty)
            if point.call > 0, point.call < calls.count - 2 {
                #expect(recovered.count == 1 && recovered[0].state == .finished)
            }
            // The same crash, and a recovery that crashes too, after each of its own calls.
            var call = 1
            while true {
                let again = crash.makeStage()
                await #expect(throws: Stopped.self) { try await crash.start(again, .init(stopAfter: point, stop: Self.stop)) }
                do {
                    _ = try await again.recover(.init(stopAfter: RunPoint(call: call), stop: Self.stop))
                    Issue.record("the recovery did not stop")
                } catch is Stopped {
                } catch let error as WerfError where error.code == .notUnderstood {
                    break  // the recovery has fewer calls
                }
                _ = try await again.recover()
                #expect(try snapshot(again) == snapshot(stage), "a recovery stopped at \(call) after a stop at \(point.text)")
                call += 1
            }
        }
    }

    @Test("US-7/AC2, US-8/AC10, US-9/AC13: recovery names what was not finished, and lists what was")
    func names() async throws {
        let stage = Stage(keepsJournals: false)
        for n in 1...5 { stage.write("left/\(n)") }
        let request = Request(.move, (1...5).map { path("left/\($0)") }, to: path("right"))
        // Header, then start, rename and end per item; stopped after the rename of the fourth.
        await #expect(throws: Stopped.self) {
            try await stage.run(request, .init(), .init(stopAfter: RunPoint(call: 12), stop: Self.stop))
        }
        #expect(try stage.moves.list().isEmpty)
        let result = try await stage.recover()[0]
        #expect(result.items.map(\.state) == [.done, .done, .done, .interrupted, .pending])
        #expect(result.items[3].found == .completed)
        #expect(try stage.moves.list().map(\.source.name) == ["4", "3", "2", "1"])
        #expect(stage.exists("left/5") && stage.exists("right/4"))
    }

    private func stopped(_ crash: CrashCase, after name: CallName, bytes: Int64? = nil) async throws -> Stage {
        let whole = crash.makeStage()
        try await crash.start(whole, .init(trace: true))
        let call = whole.calls.first { $0.call == name }!
        let stage = crash.makeStage()
        await #expect(throws: Stopped.self) {
            try await crash.start(stage, .init(stopAfter: RunPoint(call: call.n, bytes: bytes), stop: Self.stop))
        }
        return stage
    }

    @Test("US-7/AC10: another program took the name while the old item was away", arguments: [Request.Action.copy, .move])
    func nameTakenBeforeRecovery(_ action: Request.Action) async throws {
        var crash = CrashCase(name: "replace", action: action, items: ["left/a.txt"], to: "usb", choices: Choices(all: .replace))
        crash.usbTrash = false
        let stage = try await stopped(crash, after: .rename)
        try stage.fs.write(path("usb/a.txt"), Data("other".utf8))
        let item = try await stage.recover()[0].items[0]
        #expect(item.found == .bothKept && item.target == path("usb/a.txt"))
        #expect(stage.content(item.keptAs!.text) == "content of usb/a.txt")
        #expect(stage.content("usb/a.txt") == "other" && stage.content("left/a.txt") == "content of left/a.txt")
        #expect(!stage.all.contains { $0.hasSuffix(".partial") })
        // With a Trash the old item stays there.
        crash.usbTrash = true
        let second = try await stopped(crash, after: .trash)
        try second.fs.write(path("usb/a.txt"), Data("other".utf8))
        let kept = try await second.recover()[0].items[0]
        #expect(kept.found == .bothKept && second.content(kept.trashedTo!.text) == "content of usb/a.txt")
    }

    @Test("What recovery did is named: cleaned, completed, put back, both kept, untouched")
    func found() async throws {
        let copy = CrashCase(name: "copy", action: .copy, items: ["left/new.txt"], to: "usb")
        #expect(try await stopped(copy, after: .copy, bytes: 3).recover()[0].items[0].found == .cleaned)
        #expect(try await stopped(copy, after: .place).recover()[0].items[0].found == .completed)
        let move = CrashCase(name: "move", action: .move, items: ["left/new.txt"], to: "usb")
        let both = try await stopped(move, after: .place)
        let item = try await both.recover()[0].items[0]
        #expect(item.found == .bothKept && item.keptAs == path("left/new.txt"))
        #expect(both.exists("left/new.txt") && both.exists("usb/new.txt"))
        let replace = CrashCase(name: "replace", action: .move, items: ["left/a.txt"], to: "right", choices: Choices(all: .replace))
        let back = try await stopped(replace, after: .trash)
        #expect(try await back.recover()[0].items[0].found == .putBack)
        #expect(back.content("right/a.txt") == "content of right/a.txt" && back.trashed.isEmpty)
        let late = try await stopped(replace, after: .rename)
        let done = try await late.recover()[0].items[0]
        #expect(done.found == .completed && done.trashedTo == path(".trash-in-memory/a.txt"))
    }

    @Test("A complete copy whose original is gone since is not thrown away")
    func originalGone() async throws {
        let copy = CrashCase(name: "copy", action: .copy, items: ["left/new.txt"], to: "usb")
        let whole = copy.makeStage()
        try await copy.start(whole, .init(trace: true))
        let place = whole.calls.first { $0.call == .place }!.n
        for isTaken in [false, true] {
            let stage = copy.makeStage()
            await #expect(throws: Stopped.self) {
                try await copy.start(stage, .init(stopAfter: RunPoint(call: place - 1), stop: Self.stop))
            }
            try stage.fs.delete(path("left/new.txt"))
            if isTaken { try stage.fs.write(path("usb/new.txt"), Data("other".utf8)) }
            let item = try await stage.recover()[0].items[0]
            #expect(item.found == (isTaken ? .bothKept : .completed))
            #expect(stage.content((item.keptAs ?? path("usb/new.txt")).text) == "content of left/new.txt")
        }
    }

    @Test("A merged folder that was removed just before the stop is done")
    func mergeRemoved() async throws {
        let crash = CrashCase(
            name: "merge", action: .move, items: ["left/f"], to: "right", choices: Choices(all: .replace, [1: .merge]))
        let whole = crash.makeStage()
        try await crash.start(whole, .init(trace: true))
        let last = whole.calls.last { $0.call == .delete && $0.path == path("left/f") }!
        for (call, found) in [(last.n, Found.completed), (last.n - 1, .untouched)] {
            let stage = crash.makeStage()
            await #expect(throws: Stopped.self) {
                try await crash.start(stage, .init(stopAfter: RunPoint(call: call), stop: Self.stop))
            }
            #expect(try await stage.recover()[0].items.first { $0.n == 1 }?.found == found)
        }
    }

    @Test("An undo of a replace that was stopped halfway: the old item comes back too")
    func undoFinished() async throws {
        for (action, to) in [(Request.Action.move, "right"), (.move, "usb"), (.copy, "usb")] {
            var crash = CrashCase(name: "replace", action: action, items: ["left/a.txt"], to: to, choices: Choices(all: .replace))
            crash.undo = true
            let whole = crash.makeStage()
            try await crash.start(whole, .init(trace: true))
            #expect(whole.content("\(to)/a.txt") == "content of \(to)/a.txt" && whole.trashed.count == (action == .copy ? 1 : 0))
            let back = try #require(whole.calls.first { $0.call == .untrash }, "\(whole.calls.map { "\($0.call) \($0.path) from \(String(describing: $0.from))" })")
            let stage = crash.makeStage()
            await #expect(throws: Stopped.self) {
                try await crash.start(stage, .init(stopAfter: RunPoint(call: back.n - 1), stop: Self.stop))
            }
            #expect(!stage.exists("\(to)/a.txt"))
            _ = try await stage.recover()
            #expect(stage.content("\(to)/a.txt") == "content of \(to)/a.txt", "\(action) \(to)")
            #expect(stage.content("left/a.txt") == "content of left/a.txt")
        }
    }

    @Test("A copy that cannot get its name at recovery: the old item goes back")
    func placeFails() async throws {
        let stage = try await stopped(
            CrashCase(name: "replace", action: .copy, items: ["left/a.txt"], to: "usb", choices: Choices(all: .replace)),
            after: .trash)
        let failed = Mutex(false)
        stage.fs.failWhen { call, _ in
            guard call == .rename else { return nil }
            return failed.withLock { was in
                defer { was = true }
                return was ? nil : .noAccess
            }
        }
        let item = try await stage.recover()[0].items[0]
        #expect(item.found == .putBack && stage.content("usb/a.txt") == "content of usb/a.txt" && stage.trashed.isEmpty)
        #expect(!stage.all.contains { $0.hasSuffix(".partial") })
    }

    @Test("A point of recovery that does not exist, and the point before the first call")
    func recoveryPoints() async throws {
        let stage = try await stopped(
            CrashCase(name: "copy", action: .copy, items: ["left/new.txt"], to: "usb"), after: .copy, bytes: 3)
        let before = stage.all
        await expectRefusal(.notUnderstood) { try await stage.recover(.init(stopAfter: RunPoint(call: 99))) }
        await #expect(throws: Stopped.self) {
            try await stage.recover(.init(stopAfter: RunPoint(call: 0), stop: Self.stop))
        }
        #expect(stage.all == before)
        #expect(try await stage.recover()[0].items[0].found == .cleaned)
    }

    @Test("The item in the Trash is found by what it is, not by its place in the list")
    func otherTrash() async throws {
        let stage = Stage(keepsJournals: false)
        stage.write("left/a.txt", "left/z.txt")
        try await stage.run(Request(.trash, [path("left/z.txt")]))
        await #expect(throws: Stopped.self) {
            try await stage.run(Request(.trash, [path("left/a.txt")]), .init(), .init(stopAfter: RunPoint(call: 3), stop: Self.stop))
        }
        let item = try await stage.recover()[0].items[0]
        #expect(item.found == .completed && item.trashedTo == path(".trash-in-memory/a.txt"))
    }

    @Test("A rename of only the capitals that did not happen is not called done")
    func capitals() async throws {
        for (call, found) in [(2, Found.untouched), (3, .completed)] {
            let stage = Stage(keepsJournals: false)
            stage.write("left/a.txt")
            await #expect(throws: Stopped.self) {
                try await stage.run(
                    Request(.rename, [path("left/a.txt")], name: "A.txt"), .init(),
                    .init(stopAfter: RunPoint(call: call), stop: Self.stop))
            }
            #expect(try await stage.recover()[0].items[0].found == found)
            #expect(try stage.fs.list(path("left")).map(\.path.name) == [found == .completed ? "A.txt" : "a.txt"])
        }
    }

    @Test("New items, deletes and merges that were stopped")
    func others() async throws {
        let stage = Stage(keepsJournals: false)
        stage.write("left/f/x", "left/f/y", "left/z")
        await #expect(throws: Stopped.self) {
            try await stage.run(Request(.makeFolder, to: path("left")), .init(), .init(stopAfter: RunPoint(call: 3), stop: Self.stop))
        }
        let made = try await stage.recover()[0].items[0]
        #expect(made.found == .untouched && made.state == .interrupted)
        await #expect(throws: Stopped.self) {
            try await stage.run(Request(.deleteNow, [path("left/f")], confirm: true), .init(), .init(stopAfter: RunPoint(call: 3), stop: Self.stop))
        }
        #expect(try await stage.recover()[0].items[0].found == .untouched)
        #expect(stage.exists("left/f/y") && !stage.exists("left/f/x"))
        await #expect(throws: Stopped.self) {
            try await stage.run(Request(.deleteNow, [path("left/z")], confirm: true), .init(), .init(stopAfter: RunPoint(call: 3), stop: Self.stop))
        }
        #expect(try await stage.recover()[0].items[0].found == .completed)
    }

    @Test("NAT-16, NAT-18: a journal with a line that was cut off, or that is not Werf's")
    func journals() async throws {
        let stage = Stage()
        let empty = RunID()
        try stage.store.createJournal(empty, firstLine: Data("{\"type\":\"pl".utf8))
        #expect(try await stage.recover().isEmpty && stage.store.journals().isEmpty)
        let bad = RunID()
        try stage.store.createJournal(bad, firstLine: Data("{}".utf8))
        try stage.store.appendJournal(bad, line: Data("{}".utf8))
        #expect(try await stage.recover().isEmpty && stage.store.journals().isEmpty && stage.store.broken.count == 1)
        // The last line is cut off; the one before it counts.
        stage.write("left/a.txt")
        let crash = try stage.planner.plan(Request(.copy, [path("left/a.txt")], to: path("usb")))
        await #expect(throws: Stopped.self) {
            try await stage.run(crash, .init(), .init(stopAfter: RunPoint(call: 3), stop: Self.stop))
        }
        try stage.store.appendJournal(crash.id, line: Data("{\"type\":\"cop".utf8))
        #expect(try await stage.recover()[0].items[0].found == .cleaned)
        #expect(stage.all == ["left", "left/a.txt", "right", "usb"])
        // A newer journal is kept whole, also when it has one line of a form that is not known.
        let newer = RunID()
        let header = JournalHeader(version: 2, action: .run, time: Date(), plan: crash)
        try stage.store.createJournal(newer, firstLine: WerfJSON.encode(header))
        let other = RunID()
        try stage.store.createJournal(other, firstLine: Data(#"{"type":"plan","version":3}"#.utf8))
        #expect(try await stage.recover().isEmpty && stage.store.journals().isEmpty)
        #expect(stage.store.broken.values.contains([try WerfJSON.encode(header)]) && stage.store.broken.count == 3)
    }

    /// Two stopped copies, with something wrong with the journal of the first one.
    private func twoStopped() async throws -> (stage: Stage, runs: [RunID]) {
        let stage = Stage(keepsJournals: false)
        stage.write("left/a.txt", "left/b.txt")
        var runs: [RunID] = []
        for name in ["a.txt", "b.txt"] {
            let plan = try stage.planner.plan(Request(.copy, [path("left/\(name)")], to: path("usb")))
            await #expect(throws: Stopped.self) {
                try await stage.run(plan, .init(), .init(stopAfter: RunPoint(call: 3), stop: Self.stop))
            }
            runs.append(plan.id)
        }
        return (stage, runs)
    }

    @Test("O2, NAT-16: a damaged journal is kept whole and told once, and the others are recovered", arguments: [
        "first", "inside", "newer",
    ])
    func damaged(_ how: String) async throws {
        for index in 0...1 {
            let (stage, runs) = try await twoStopped()
            var lines = try stage.store.readJournal(runs[index])
            switch how {
            case "first": lines[0] = Data("garbage".utf8)
            case "inside": lines.insert(Data("garbage".utf8), at: 1)
            default:
                lines[0] = Data(String(decoding: lines[0], as: UTF8.self).replacing(#""version":1"#, with: #""version":2"#).utf8)
            }
            try stage.store.removeJournal(runs[index])
            try stage.store.createJournal(runs[index], firstLine: lines[0])
            for line in lines.dropFirst() { try stage.store.appendJournal(runs[index], line: line) }
            let told = Mutex<[String]>([])
            let recovery = Recovery(fs: stage.fs, store: stage.store, clock: stage.clock) { _ in
            } tellBroken: { name in told.withLock { $0.append(name) } }
            let results = try await recovery.run()
            #expect(results.map(\.run) == [runs[1 - index]] && results.first?.items[0].found == .cleaned)
            #expect(stage.store.journals().isEmpty && Array(stage.store.broken.values) == [lines])
            let name = told.withLock { $0 }
            #expect(name.count == 1 && name[0].hasPrefix("\(runs[index]).jsonl.broken-") && stage.store.broken[name[0]] != nil)
            // What the damaged run left is not touched: its temporary copy is still there.
            #expect(stage.all.count { $0.hasPrefix("usb/") } == 1 && stage.exists("left/a.txt") && stage.exists("left/b.txt"))
            #expect(try await recovery.run().isEmpty && told.withLock { $0.count } == 1)
        }
    }

    @Test("O2: a failed read of a journal, and a run whose recovery throws, do not stop the others", arguments: [
        true, false,
    ])
    func failingStore(reads: Bool) async throws {
        for index in 0...1 {
            let (stage, runs) = try await twoStopped()
            let store = FailingStore(stage.store, runs[index], reads: reads)
            let results = try await Recovery(fs: stage.fs, store: store, clock: stage.clock).run()
            #expect(results.first { $0.run == runs[1 - index] }?.items[0].found == .cleaned)
            #expect(stage.store.journals() == [runs[index]] && stage.store.broken.isEmpty)
            #expect(results.count == (reads ? 1 : 2))
            #expect(try await stage.recover().count == 1 && stage.store.journals().isEmpty)
            #expect(stage.all.count { $0.hasPrefix("usb/") } == 0)
        }
    }

    @Test("O2: what another application delivered stays when a damaged journal may be about it")
    func damagedAndDelivery() async throws {
        let stage = Stage(keepsJournals: false)
        let arrived = try await stage.queue.receive(["a.pdf"], from: "Mail", into: path("right"), by: UserGesture()) { folder in
            try stage.fs.write(folder.appending("a.pdf"), Data("a".utf8))
        }
        let plan = try stage.planner.plan(Request(.move, arrived.items, to: path("usb")))
        await #expect(throws: Stopped.self) {
            try await stage.run(plan, .init(), .init(stopAfter: RunPoint(call: 3), stop: Self.stop))
        }
        let lines = try stage.store.readJournal(plan.id)
        try stage.store.removeJournal(plan.id)
        for (index, line) in ([lines[0], Data("garbage".utf8)] + lines.dropFirst()).enumerated() {
            if index == 0 { try stage.store.createJournal(plan.id, firstLine: line) } else { try stage.store.appendJournal(plan.id, line: line) }
        }
        let results = try await stage.recover()
        #expect(results.map(\.run) == [arrived.run] && results[0].items[0].found == .untouched)
        #expect(stage.exists(arrived.items[0].text) && stage.store.journals().isEmpty)
        #expect(try await stage.recover().isEmpty && stage.exists(arrived.items[0].text))
    }

    @Test("Several journals, and an error while one is settled")
    func several() async throws {
        let stage = Stage(keepsJournals: false)
        stage.write("left/a.txt", "left/b.txt")
        for name in ["a.txt", "b.txt"] {
            await #expect(throws: Stopped.self) {
                try await stage.run(Request(.copy, [path("left/\(name)")], to: path("usb")), .init(), .init(stopAfter: RunPoint(call: 3), stop: Self.stop))
            }
        }
        stage.fs.failWhen { call, _ in call == .delete ? .noAccess : nil }
        let failed = try await stage.recover()
        #expect(failed.count == 2 && failed.allSatisfy { $0.items[0].reason == .noAccess } && stage.store.journals().count == 2)
        stage.fs.failWhen(nil)
        #expect(try await stage.recover().allSatisfy { $0.items[0].found == .cleaned })
        #expect(stage.all.count { $0.hasPrefix("usb/") } == 0)
    }
}

@Suite struct UndoTests {
    let stage = Stage()

    @Test("US-9/AC1, AC20: 200 files, of which one changed")
    func many() async throws {
        let items = (1...200).map { path("left/\($0)") }
        for item in items { stage.write(item.text) }
        try await stage.run(Request(.move, items, to: path("right")))
        #expect(try await stage.undo().items.count { $0.state == .done } == 200)
        #expect(try stage.fs.list(path("left")).count == 200)
        try await stage.run(Request(.move, items, to: path("right")))
        try stage.fs.write(path("right/7"), Data("changed".utf8))
        let result = try await stage.undo()
        let left = result.items.filter { $0.state != .done }
        #expect(left.map(\.source) == [path("right/7")] && left[0].state == .skipped)
        #expect(left[0].reason == .undoImpossible && left[0].detail == .itemChanged)
        #expect(stage.content("right/7") == "changed" && result.succeeded)
        #expect(try stage.fs.list(path("left")).count == 199)
        // The step is used up.
        await expectRefusal(.undoImpossible, .nothingToUndo) { try await stage.undo() }
    }

    @Test("US-9/AC2 to AC4: copies go to the Trash, a replace comes back, the last action first")
    func order() async throws {
        stage.write("left/a.txt", "right/a.txt", "left/b", "left/c", "left/f/x")
        try await stage.run(Request(.copy, [path("left/b"), path("left/f")], to: path("right")))
        try await stage.run(Request(.move, [path("left/a.txt")], to: path("right")), Choices(all: .replace))
        try await stage.run(Request(.rename, [path("left/c")], name: "d"))
        try await stage.run(Request(.trash, [path("left/d")]))
        try await stage.undo()
        #expect(stage.exists("left/d"))
        try await stage.undo()
        #expect(stage.exists("left/c"))
        try await stage.undo()
        #expect(stage.content("left/a.txt") == "content of left/a.txt" && stage.content("right/a.txt") == "content of right/a.txt")
        try await stage.undo()
        #expect(stage.all == ["left", "left/a.txt", "left/b", "left/c", "left/f", "left/f/x", "right", "right/a.txt", "usb"])
        #expect(stage.trashed.count == 3)
    }

    @Test("US-9/AC5: nothing changes when the only item cannot go back")
    func placeTaken() async throws {
        stage.write("left/a.txt")
        try await stage.run(Request(.move, [path("left/a.txt")], to: path("right")))
        try stage.fs.write(path("left/a.txt"), Data("other".utf8))
        let journals = stage.store.journals()
        let result = try await stage.undo()
        #expect(result.items[0].state == .skipped && result.items[0].reason == .undoImpossible && result.items[0].detail == .placeTaken)
        #expect(stage.content("left/a.txt") == "other" && stage.content("right/a.txt") == "content of left/a.txt")
        #expect(stage.store.journals() == journals)
    }

    @Test("US-9/AC12: without a Trash an undo deletes only what Werf copied")
    func withoutTrash() async throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/f/x", "left/f/y", "left/f/sub/z", "left/one")
        try await stage.run(Request(.copy, [path("left/f"), path("left/one")], to: path("usb")))
        stage.write("usb/f/new")
        try stage.fs.write(path("usb/f/y"), Data("changed".utf8))
        await expectRefusal(.declined) { try await stage.undo() }
        #expect(stage.exists("usb/f/x"))
        let result = try await stage.undo(confirm: true)
        #expect(stage.all.filter { $0.hasPrefix("usb/") } == ["usb/f", "usb/f/new", "usb/f/y"])
        let folder = try #require(result.items.first { $0.source == path("usb/f") })
        #expect(folder.reason == .undoImpossible && Set(folder.left ?? []) == [path("usb/f/new"), path("usb/f/y")])
    }

    @Test("US-9/AC12: one copied file that changed stays, and the result names it")
    func changedCopy() async throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/one")
        try await stage.run(Request(.copy, [path("left/one")], to: path("usb")))
        try stage.fs.write(path("usb/one"), Data("changed".utf8))
        let item = try await stage.undo(confirm: true).items[0]
        #expect(item.state == .skipped && item.left == [path("usb/one")] && stage.content("usb/one") == "changed")
    }

    @Test("A copy whose original is gone is never deleted for good")
    func onlyCopy() async throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/f/x", "left/f/y", "left/one")
        try await stage.run(Request(.copy, [path("left/f"), path("left/one")], to: path("usb")))
        try stage.fs.delete(path("left/f/x"))
        try stage.fs.delete(path("left/one"))
        let result = try await stage.undo(confirm: true)
        #expect(stage.all.filter { $0.hasPrefix("usb/") } == ["usb/f", "usb/f/x", "usb/one"])
        #expect(result.items.allSatisfy { $0.state == .skipped && $0.left?.isEmpty == false })
    }

    @Test("With a Trash, a copied folder that has something new inside stays")
    func newInside() async throws {
        stage.write("left/f/sub/x", "left/b")
        try await stage.run(Request(.copy, [path("left/f"), path("left/b")], to: path("right")))
        stage.write("right/f/sub/new")
        let result = try await stage.undo()
        #expect(result.items.map(\.state) == [.done, .skipped] && stage.exists("right/f/sub/x"))
    }

    @Test("A new item stays on a disk without a Trash; a replace there does not bring the old one back")
    func limits() async throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/a", "usb/a")
        try await stage.run(Request(.makeFolder, to: path("usb")))
        #expect(try await stage.undo().items[0].detail == .noTrash)
        #expect(stage.exists("usb/New folder"))
        try await stage.run(Request(.move, [path("left/a")], to: path("usb")), Choices(all: .replace))
        #expect(try await stage.undo().succeeded)
        #expect(stage.content("left/a") == "content of left/a" && !stage.exists("usb/a"))
        // The old folder is gone.
        try await stage.run(Request(.move, [path("left/a")], to: path("usb")))
        try stage.fs.delete(path("left"))
        #expect(try await stage.undo().items[0].reason == .undoImpossible)
        #expect(stage.exists("usb/a"))
    }
}

@Suite struct MovesTests {
    let stage = Stage()

    @Test("US-9/AC7, AC11, AC14: the list, its age and emptying it")
    func list() async throws {
        stage.write("left/a", "left/b", "left/c", "left/d")
        try await stage.run(Request(.move, [path("left/a")], to: path("right")))
        stage.clock.pass(2 * 86_400)
        try await stage.run(Request(.copy, [path("left/b")], to: path("right")))
        try await stage.run(Request(.rename, [path("left/c")], name: "e"))
        try await stage.run(Request(.trash, [path("left/d")]))
        try await stage.run(Request(.makeFolder, to: path("left")))
        let all = try stage.moves.list()
        #expect(all.map(\.kind) == [.trash, .rename, .copy, .move])
        #expect(all[1].source == path("left/c") && all[1].target == path("left/e"))
        #expect(all[0].target == path(".trash-in-memory/d") && all[0].time == stage.clock.now)
        stage.clock.pass(29 * 86_400)
        #expect(try stage.moves.list().map(\.kind) == [.trash, .rename, .copy])
        #expect(try MovesBook(store: stage.store, clock: stage.clock, days: 40).list().count == 4)
        // A line of a newer Werf stays; what is too old goes with the next entry.
        try stage.store.updateMoves { $0 + [Data("{\"new\":1}".utf8)] }
        try await stage.run(Request(.move, [path("left/b")], to: path("usb")))
        #expect(stage.store.readMoves().count == 5 && stage.store.readMoves().contains(Data("{\"new\":1}".utf8)))
        try stage.moves.clear()
        #expect(try stage.moves.list().isEmpty && stage.exists("right/a"))
    }

    private func putBack(_ stage: Stage, _ id: String? = nil) throws -> Plan {
        try stage.planner.putBack(stage.moves.entries(id ?? stage.moves.list()[0].id))
    }

    @Test("US-9/AC9, AC17: put back shows first, then does it", arguments: ["right", "usb"])
    func putBack(to: String) async throws {
        stage.write("left/a", "left/b")
        try await stage.run(Request(.move, [path("left/a"), path("left/b")], to: path(to)))
        let run = try stage.moves.list()[0].run
        let plan = try putBack(stage, run.description)
        #expect(plan.showGhosts && plan.origin == .putBack && plan.steps.count == 2 && stage.exists("\(to)/a"))
        #expect(try await stage.run(plan).succeeded)
        #expect(stage.all == ["left", "left/a", "left/b", "right", "usb"])
        await expectRefusal(.gone) { try putBack(stage, "nothing") }
    }

    @Test("Put back of a rename, of a copy and from the Trash")
    func putBackOthers() async throws {
        stage.write("left/a", "left/b", "left/c")
        try await stage.run(Request(.rename, [path("left/a")], name: "A"))
        try await stage.run(putBack(stage))
        #expect(try stage.fs.read(path("left/a")).path.name == "a")
        try await stage.run(Request(.copy, [path("left/b")], to: path("right")))
        try await stage.run(putBack(stage))
        #expect(!stage.exists("right/b") && stage.trashed.count == 1)
        try await stage.run(Request(.trash, [path("left/c")]))
        try await stage.run(putBack(stage))
        #expect(stage.exists("left/c"))
        // Cmd-Z takes a "Put back" back too (WRF-R32).
        try await stage.undo()
        #expect(!stage.exists("left/c"))
    }

    @Test("US-9/AC10, AC18, AC19: what cannot go back stays, with the reason")
    func cannotPutBack() async throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/a", "left/b", "left/c")
        try await stage.run(Request(.move, [path("left/a"), path("left/b")], to: path("right")))
        let run = try stage.moves.list()[0].run.description
        try stage.fs.write(path("right/a"), Data("changed".utf8))
        let partly = try putBack(stage, run)
        #expect(partly.steps.map(\.source) == [path("right/b")])
        #expect(partly.warnings == [Warning(.changedSince, item: path("right/a"))])
        stage.write("left/b")
        await expectRefusal(.nameClash) { try putBack(stage, "\(run)-2") }
        try stage.fs.delete(path("right/b"))
        await expectRefusal(.gone) { try putBack(stage, "\(run)-2") }
        try await stage.run(Request(.copy, [path("left/c")], to: path("usb")))
        await expectRefusal(.noTrash) { try putBack(stage) }
        #expect(stage.exists("usb/c"))
        try await stage.run(Request(.move, [path("left/c")], to: path("right")))
        try stage.fs.delete(path("left/b"))
        try stage.fs.delete(path("left"))
        await expectRefusal(.gone) { try putBack(stage) }
    }
}
