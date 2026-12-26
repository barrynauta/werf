import Synchronization

/// Pause, go on and cancel for one run, from any thread. A hold is the `pauseAt` of the test program.
public final class RunControl: Sendable {
    private struct State {
        var isHeld = false
        var isPaused = false
        var isCancelled = false
        /// The run stands still now, because of a hold or a pause.
        var isWaiting = false
        /// The pause is there because the disk is full.
        var needsSpace = false
        /// A pause was asked for, and the run did not say yet that it stands still.
        var pauseIsAhead = false
        /// The run has a point to hold at, and did not come there yet.
        var holdIsAhead: Bool
        var sleepers: [CheckedContinuation<Void, Never>] = []

        var mustWait: Bool { !isCancelled && (isHeld || isPaused) }
        var mustHold: Bool { !isCancelled && isHeld }
    }

    private let state: Mutex<State>

    public init(holds: Bool = false) { state = Mutex(State(holdIsAhead: holds)) }

    public var isCancelled: Bool { state.withLock { $0.isCancelled } }
    public var isWaiting: Bool { state.withLock { $0.isWaiting } }
    var isWaitingForSpace: Bool { state.withLock { $0.needsSpace && $0.isWaiting } }
    var isPaused: Bool { state.withLock { $0.isPaused && !$0.isCancelled } }

    public func pause() { pause(needsSpace: false) }
    func pause(needsSpace: Bool) {
        change { $0.isPaused = true; $0.pauseIsAhead = true; $0.isHeld = false; $0.needsSpace = needsSpace }
    }
    public func resume() { change { $0.isPaused = false; $0.pauseIsAhead = false; $0.needsSpace = false } }
    public func cancel() { change { $0.isCancelled = true } }
    /// Ends a hold.
    public func goOn() { change { $0.isHeld = false } }
    func hold() { change { $0.isHeld = true; $0.holdIsAhead = false } }
    var pauseIsAhead: Bool { state.withLock { $0.pauseIsAhead && !$0.isCancelled } }
    var holdIsAhead: Bool { state.withLock { $0.holdIsAhead } }

    private func change(_ body: (inout State) -> Void) {
        let sleepers = state.withLock { state in
            body(&state)
            state.isWaiting = state.isWaiting && state.mustWait
            defer { state.sleepers = [] }
            return state.sleepers
        }
        for sleeper in sleepers { sleeper.resume() }
    }

    /// Returns when the run may go on or is cancelled. `ready` is called when the run stands still,
    /// so that whoever hears it can act on a run that waits. A wait for a hold ends at a pause too,
    /// because the pause has a line of its own.
    func wait(forHold: Bool = false, ready: () -> Void) async {
        state.withLock { $0.isWaiting = $0.mustWait }
        ready()
        if !forHold { state.withLock { $0.pauseIsAhead = false } }
        func mustWait(_ state: State) -> Bool { forHold ? state.mustHold : state.mustWait }
        while state.withLock({ mustWait($0) }) {
            await withCheckedContinuation { continuation in
                let goesOn = state.withLock { state in
                    if mustWait(state) { state.sleepers.append(continuation) }
                    return !mustWait(state)
                }
                if goesOn { continuation.resume() }
            }
        }
    }
}

/// A moment in a run: right after call n, or inside copy n after a number of bytes (5.8).
public struct RunPoint: Equatable, Codable, Sendable {
    public var call: Int
    public var bytes: Int64?

    public init(call: Int, bytes: Int64? = nil) {
        self.call = call
        self.bytes = bytes
    }

    public init(_ text: String) throws(WerfError) {
        let parts = text.split(separator: "+", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count), parts.allSatisfy({ $0.utf8.allSatisfy { (48...57).contains($0) } }),
            let call = Int(parts[0])
        else { throw WerfError(.notUnderstood) }
        self.init(call: call)
        if parts.count == 2 {
            guard let bytes = Int64(parts[1]), call > 0 else { throw WerfError(.notUnderstood) }
            self.bytes = bytes
        }
    }

    public init(from decoder: any Decoder) throws {
        let value = try decoder.singleValueContainer()
        if let call = try? value.decode(Int.self), call >= 0 {
            self.init(call: call)
        } else {
            try self.init(value.decode(String.self))
        }
    }

    var text: String { bytes.map { "\(call)+\($0)" } ?? "\(call)" }
}

/// Counts the changes on disk of one run or one recovery, and stops or holds at a point.
public final class CallCounter {
    public struct Options: Sendable {
        public var trace = false
        public var stopAfter: RunPoint?
        public var pauseAt: RunPoint?
        /// Ends the process. In a test it throws an error that nothing catches.
        public var stop: @Sendable () throws -> Void

        public init(
            trace: Bool = false, stopAfter: RunPoint? = nil, pauseAt: RunPoint? = nil,
            stop: @escaping @Sendable () throws -> Void = {}
        ) {
            self.trace = trace
            self.stopAfter = stopAfter
            self.pauseAt = pauseAt
            self.stop = stop
        }
    }

    let options: Options
    private(set) var calls: [(name: CallName, bytes: Int64?)] = []

    /// The point of `stopAfter` was reached: nothing may go on.
    private(set) var hasStopped = false

    init(_ options: Options) { self.options = options }

    func stop() throws {
        hasStopped = true
        try options.stop()
    }

    var next: Int { calls.count + 1 }

    func add(_ name: CallName, bytes: Int64?) -> Int {
        calls.append((name, bytes))
        return calls.count
    }

    /// The largest block that does not pass a point inside this copy.
    func room(after done: Int64, block: Int64) -> Int64 {
        [options.stopAfter, options.pauseAt].reduce(block) { room, point in
            guard let point, point.call == next, let bytes = point.bytes, bytes > done else { return room }
            return min(room, bytes - done)
        }
    }

    func contains(_ point: RunPoint) -> Bool {
        guard let bytes = point.bytes else { return point.call <= calls.count }
        guard point.call >= 1, point.call <= calls.count else { return false }
        let call = calls[point.call - 1]
        return call.name == .copy && bytes <= call.bytes ?? 0
    }
}
