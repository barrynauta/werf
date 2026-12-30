import Foundation
import Synchronization
import Testing

@testable import WerfCore

/// Werf's own folder on a start disk that gets full: writing fails, reading and removing do not.
private final class FillingStore: StateStore {
    enum Write: Equatable { case create, append(String), moves }
    let inner = MemoryStateStore()
    private let isFull = Mutex<@Sendable (Write) -> Bool>({ _ in false })

    func fill(_ rule: @escaping @Sendable (Write) -> Bool) { isFull.withLock { $0 = rule } }
    func makeRoom() { fill { _ in false } }
    private func check(_ write: Write) throws {
        if isFull.withLock({ $0(write) }) { throw WerfError(.diskFull) }
    }

    func journals() throws -> [RunID] { inner.journals() }
    func readJournal(_ run: RunID) throws -> [Data] { try inner.readJournal(run) }
    func createJournal(_ run: RunID, firstLine: Data) throws {
        try check(.create)
        try inner.createJournal(run, firstLine: firstLine)
    }
    func appendJournal(_ run: RunID, line: Data) throws {
        try check(.append(WerfJSON.decode(JournalLine.self, from: line).type.rawValue))
        try inner.appendJournal(run, line: line)
    }
    func removeJournal(_ run: RunID) throws { try inner.removeJournal(run) }
    func setAsideJournal(_ run: RunID, as name: String) throws -> String { try inner.setAsideJournal(run, as: name) }
    func readMoves() throws -> [Data] { try inner.readMoves() }
    func updateMoves(_ change: ([Data]) throws -> [Data]) throws {
        try check(.moves)
        try inner.updateMoves(change)
    }
}

/// O6: a start disk without room for the journal must not cost the user the undo.
@Suite struct FullStartDiskTests {
    private let stage = Stage()
    private let store = FillingStore()
    private let events = Shared()

    private final class Shared: Sendable {
        private let states = Mutex<[RunEvent.State]>([])
        func withLock<T>(_ body: (inout sending [RunEvent.State]) -> sending T) -> sending T { states.withLock(body) }
    }

    private func makeQueue(waits: Bool = false) -> WerfCore.OperationQueue {
        WerfCore.OperationQueue(fs: stage.fs, store: store, clock: stage.clock, waitsWhenFull: waits) { [events] event in
            if case .state(let state) = event { events.withLock { $0.append(state) } }
        }
    }

    private func moveTwo(_ queue: WerfCore.OperationQueue) async throws -> Task<RunResult, any Error> {
        stage.write("left/a", "left/b")
        let plan = try stage.planner.plan(Request(.move, [path("left/a"), path("left/b")], to: path("right")))
        return try await queue.run(plan, by: UserGesture())
    }

    private func undo(_ queue: WerfCore.OperationQueue) async throws -> RunResult {
        try await queue.undo(by: UserGesture()).value
    }

    @Test("The end line of an item cannot be written: the item is done, and can be undone")
    func endLine() async throws {
        store.fill { $0 != .create && $0 != .append("start") }
        let queue = makeQueue()
        let result = try await moveTwo(queue).value
        #expect(result.items.map(\.state) == [.done, .failed] && result.items[1].reason == .diskFull)
        #expect(stage.exists("right/a") && stage.exists("left/b"))
        store.makeRoom()
        #expect(try await undo(queue).succeeded)
        #expect(stage.exists("left/a") && !stage.exists("right/a"))
    }

    @Test("In a session the run waits for room, and then every line is there")
    func waits() async throws {
        store.fill { $0 != .create && $0 != .append("start") }
        let queue = makeQueue(waits: true)
        let task = try await moveTwo(queue)
        let end = ContinuousClock.now + .seconds(5)
        while await !queue.isWaitingForSpace, await !queue.isEmpty, ContinuousClock.now < end { await Task.yield() }
        #expect(await queue.isWaitingForSpace)
        #expect(events.withLock { $0.last?.isOwnDisk } == true)
        store.makeRoom()
        _ = await queue.resume()
        let result = try await task.value
        #expect(result.succeeded && result.items.map(\.state) == [.done, .done])
        let record = try #require(JournalRecord(store.readJournal(try store.journals()[0])))
        #expect(record.lines.map(\.type) == [.start, .end, .start, .end, .finished])
        #expect(try MovesBook(store: store, clock: stage.clock).list().count == 2)
        #expect(try await undo(queue).succeeded)
        #expect(stage.exists("left/a") && stage.exists("left/b"))
    }

    @Test("The last lines of a run cannot be written: undo still works", arguments: ["finished", "moves"])
    func lastLines(what: String) async throws {
        store.fill { what == "moves" ? $0 == .moves : $0 == .append(what) }
        let queue = makeQueue()
        #expect(try await moveTwo(queue).value.succeeded)
        store.makeRoom()
        // The list of recent moves is written at the next start, from the journal that stayed.
        try await queue.removeJournals()
        #expect(try store.journals().count == (what == "moves" ? 1 : 0))
        _ = try await Recovery(fs: stage.fs, store: store, clock: stage.clock).run()
        #expect(try MovesBook(store: store, clock: stage.clock).list().count == 2)
        #expect(try await undo(queue).succeeded)
        #expect(stage.exists("left/a") && stage.exists("left/b"))
    }

    @Test("An undo that cannot begin is not used up")
    func undoStaysThere() async throws {
        let queue = makeQueue()
        _ = try await moveTwo(queue).value
        store.fill { _ in true }
        await expectRefusal(.diskFull) { try await undo(queue) }
        #expect(stage.exists("right/a") && stage.exists("right/b"))
        store.makeRoom()
        #expect(try await undo(queue).succeeded)
        #expect(stage.exists("left/a") && stage.exists("left/b"))
    }

    @Test("A replace of which the old item cannot be noted puts the old item back", arguments: [true, false])
    func replace(hasTrash: Bool) async throws {
        let stage = Stage(usbTrash: hasTrash)
        stage.write("left/a", "usb/a")
        let queue = WerfCore.OperationQueue(fs: stage.fs, store: store, clock: stage.clock, waitsWhenFull: false)
        store.fill { $0 == .append("oldMoved") }
        let plan = try stage.planner.plan(Request(.copy, [path("left/a")], to: path("usb")))
        let result = try await queue.run(plan, Choices(all: .replace), by: UserGesture()).value
        #expect(result.items[0].state == .failed && result.items[0].reason == .diskFull)
        #expect(stage.content("usb/a") == "content of usb/a" && stage.trashed.isEmpty)
        #expect(stage.all.filter { $0.hasPrefix("usb/") } == ["usb/a"])
    }
}
