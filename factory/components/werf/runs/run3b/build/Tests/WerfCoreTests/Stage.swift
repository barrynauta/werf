import Foundation
import Synchronization
import Testing

@testable import WerfCore

/// A clock that only moves when a test says so (NAT-09).
final class FakeClock: WerfClock {
    private let state = Mutex((now: Date(timeIntervalSince1970: 1_766_500_000), working: Duration.zero))
    var now: Date { state.withLock { $0.now } }
    var working: Duration { state.withLock { $0.working } }
    func pass(_ seconds: Double) {
        state.withLock {
            $0.now += seconds
            $0.working += .seconds(seconds)
        }
    }
    /// Sleep: the time of day goes on, the working time does not.
    func sleep(_ seconds: Double) { state.withLock { $0.now += seconds } }
}

struct Stopped: Error {}

func path(_ text: String) -> ItemPath { try! ItemPath(text) }

/// A start disk with `left` and `right`, and a second disk `usb`, all in memory.
final class Stage: Sendable {
    let fs: MemoryFileSystem
    let store = MemoryStateStore()
    let clock = FakeClock()
    let events = Mutex<[RunEvent]>([])
    let queue: WerfCore.OperationQueue

    init(
        hasTrash: Bool = true, canClone: Bool = true, usbTrash: Bool = true, usbClone: Bool = true,
        cannotKeep: Set<Property> = [], usbFree: Int64 = 1 << 40, waitsWhenFull: Bool = true,
        keepsJournals: Bool = true, onEvent: @escaping @Sendable (RunEvent, Stage) -> Void = { _, _ in }
    ) {
        fs = MemoryFileSystem(hasTrash: hasTrash, canClone: canClone)
        try! fs.addFolder(path("left"))
        try! fs.addFolder(path("right"))
        try! fs.addDisk(path("usb"), id: "usb", hasTrash: usbTrash, canClone: usbClone, free: usbFree, cannotKeep: cannotKeep)
        nonisolated(unsafe) weak var stage: Stage?
        queue = WerfCore.OperationQueue(
            fs: fs, store: store, clock: clock, waitsWhenFull: waitsWhenFull, keepsJournals: keepsJournals
        ) { event in
            guard let stage else { return }
            stage.events.withLock { $0.append(event) }
            onEvent(event, stage)
        }
        stage = self
    }

    var planner: Planner { Planner(fs: fs) }
    var moves: MovesBook { MovesBook(store: store, clock: clock) }

    func write(_ files: String...) {
        for file in files { try! fs.write(path(file), Data("content of \(file)".utf8)) }
    }

    func content(_ file: String) -> String? { fs.content(path(file)).map { String(decoding: $0, as: UTF8.self) } }
    func exists(_ file: String) -> Bool { (try? fs.read(path(file))) != nil }

    /// All items outside the Trash.
    var all: [String] {
        try! fs.everything().map(\.text).filter { !$0.contains(MemoryFileSystem.trashName) }
    }
    var trashed: [String] {
        try! fs.everything().map(\.text).filter { $0.contains(MemoryFileSystem.trashName + "/") }
    }

    @discardableResult
    func run(
        _ request: Request, _ choices: Choices = Choices(), _ options: CallCounter.Options = .init()
    ) async throws -> RunResult {
        try await run(planner.plan(request), choices, options)
    }

    @discardableResult
    func run(
        _ plan: Plan, _ choices: Choices = Choices(), _ options: CallCounter.Options = .init()
    ) async throws -> RunResult {
        try await queue.run(plan, choices, by: UserGesture(), options).value
    }

    @discardableResult
    func undo(confirm: Bool = false, _ options: CallCounter.Options = .init()) async throws -> RunResult {
        try await queue.undo(confirm: confirm, by: UserGesture(), options).value
    }

    func recover(_ options: CallCounter.Options = .init()) async throws -> [RunResult] {
        try await Recovery(fs: fs, store: store, clock: clock).run(options)
    }

    func isWaitingForSpace() async -> Bool { await queue.isWaitingForSpace }
    func isEmpty() async -> Bool { await queue.isEmpty }

    var calls: [Call] {
        events.withLock { $0.compactMap { if case .call(let call) = $0 { call } else { nil } } }
    }
}

/// Expects a refusal with this code.
func expectRefusal(
    _ code: ErrorCode, _ detail: ErrorDetail? = nil, location: SourceLocation = #_sourceLocation,
    _ body: () async throws -> Any
) async {
    do {
        _ = try await body()
        Issue.record("nothing was refused", sourceLocation: location)
    } catch let error as WerfError {
        #expect(error.code == code, sourceLocation: location)
        if let detail { #expect(error.detail == detail, sourceLocation: location) }
    } catch {
        Issue.record("another error: \(error)", sourceLocation: location)
    }
}
