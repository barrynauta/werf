import Darwin
import Foundation
import MCP
import Synchronization
import System
import WerfCore

/// Lets a program that Werf starts answer for itself to macOS, so that it does not get the Full Disk
/// Access of Werf (A3).
public enum Disclaim {
    public static func set(_ attributes: inout posix_spawnattr_t?) -> Bool {
        typealias Disclaim = @convention(c) (UnsafeMutablePointer<posix_spawnattr_t?>, Int32) -> Int32
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "responsibility_spawnattrs_setdisclaim") else { return false }
        return unsafeBitCast(symbol, to: Disclaim.self)(&attributes, 1) == 0
    }
}

/// One process of a plugin, with its group and the pipes to it.
final class PluginProcess: Sendable {
    let pid: Int32
    /// Werf writes in `input` and reads from `output`.
    let input: Int32
    let output: Int32
    private struct Facts {
        var hasExited = false
        var isReaped = false
        var isInputOpen = true
        var isOutputOpen = true
        var waiting: [CheckedContinuation<Void, Never>] = []
    }
    private let facts = Mutex(Facts())
    private let source: any DispatchSourceProcess

    /// Starts a program in a process group of its own, without a shell. What it writes to standard error
    /// goes to `/dev/null`, so that it never waits for a reader.
    init(_ program: String, _ arguments: [String], environment: [String: String], folder: String) throws {
        var ends: [Int32] = [-1, -1, -1, -1]
        guard pipe(&ends) == 0 else { throw WerfError(.pluginCrash) }
        guard ends.withUnsafeMutableBufferPointer({ pipe($0.baseAddress! + 2) }) == 0 else {
            ends.prefix(2).forEach { close($0) }
            throw WerfError(.pluginCrash)
        }
        for end in ends { _ = fcntl(end, F_SETFD, FD_CLOEXEC) }
        var actions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&actions)
        defer { posix_spawn_file_actions_destroy(&actions) }
        posix_spawn_file_actions_adddup2(&actions, ends[0], 0)
        posix_spawn_file_actions_adddup2(&actions, ends[3], 1)
        posix_spawn_file_actions_addopen(&actions, 2, "/dev/null", O_WRONLY, 0)
        posix_spawn_file_actions_addchdir(&actions, folder)
        var attributes: posix_spawnattr_t?
        posix_spawnattr_init(&attributes)
        defer { posix_spawnattr_destroy(&attributes) }
        var all = sigset_t()
        var none = sigset_t()
        sigfillset(&all)
        sigemptyset(&none)
        posix_spawnattr_setsigdefault(&attributes, &all)
        posix_spawnattr_setsigmask(&attributes, &none)
        posix_spawnattr_setpgroup(&attributes, 0)
        let flags = POSIX_SPAWN_SETPGROUP | POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK
        posix_spawnattr_setflags(&attributes, Int16(flags))
        var words: [UnsafeMutablePointer<CChar>?] = ([program] + arguments).map { strdup($0) } + [nil]
        var values: [UnsafeMutablePointer<CChar>?] = environment.map { strdup("\($0.key)=\($0.value)") } + [nil]
        defer { (words + values).forEach { free($0) } }
        var pid: pid_t = 0
        // Without the first step it would have more access than the user said yes to.
        let isStarted = Disclaim.set(&attributes) && posix_spawn(&pid, program, &actions, &attributes, &words, &values) == 0
        close(ends[0])
        close(ends[3])
        guard isStarted else {
            close(ends[1])
            close(ends[2])
            throw WerfError(.pluginCrash)
        }
        (self.pid, input, output) = (pid, ends[1], ends[2])
        source = DispatchSource.makeProcessSource(identifier: pid, eventMask: .exit, queue: .global(qos: .userInitiated))
        source.setEventHandler { [weak self] in self?.exited() }
        source.activate()
        // It can have ended before anybody listened.
        if isGone { exited() }
    }

    deinit { source.cancel() }

    /// Whether the process has ended; it is not reaped here, so its number stays its own.
    private var isGone: Bool {
        var info = siginfo_t()
        return waitid(P_PID, id_t(pid), &info, WEXITED | WNOHANG | WNOWAIT) == 0 && info.si_pid == pid
    }

    private func exited() {
        let waiting = facts.withLock { facts in
            facts.hasExited = true
            defer { facts.waiting = [] }
            return facts.waiting
        }
        waiting.forEach { $0.resume() }
    }

    var hasExited: Bool { facts.withLock { $0.hasExited } }

    /// The processes of the group that still run. A group keeps its number as long as the first one is not reaped.
    private var members: [Int32] {
        var list = [Int32](repeating: 0, count: 1024)
        let count = proc_listpgrppids(pid, &list, Int32(list.count * MemoryLayout<Int32>.size))
        return list.prefix(Int(max(count, 0))).filter { Processes.facts($0) != nil }
    }

    /// What macOS counts as the memory of the whole group.
    var memory: Int64 {
        members.reduce(0) { total, pid in
            var usage = rusage_info_v4()
            let isRead = withUnsafeMutablePointer(to: &usage) {
                $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) == 0 }
            }
            return isRead ? total + Int64(clamping: usage.ri_phys_footprint) : total
        }
    }

    private func signal(_ number: Int32) { facts.withLock { if !$0.isReaped { _ = Darwin.kill(-pid, number) } } }

    func closeInput() {
        facts.withLock { facts in
            if facts.isInputOpen { close(input) }
            facts.isInputOpen = false
        }
    }

    /// At a fault: at once, for the whole group.
    func kill() { signal(SIGKILL) }

    /// The way to end a plugin that did nothing wrong: its input closes, then TERM, then KILL (6.14).
    /// Returns when no process of the group is left.
    func end(patience: Duration = .seconds(2)) async {
        closeInput()
        await wait(patience) { self.members.isEmpty }
        if !members.isEmpty {
            signal(SIGTERM)
            await wait(patience) { self.members.isEmpty }
        }
        kill()
        await reap()
    }

    private func wait(_ patience: Duration, until isDone: () -> Bool) async {
        let end = SuspendingClock().now + patience
        while !isDone(), SuspendingClock().now < end { try? await Task.sleep(for: .milliseconds(20), clock: .suspending) }
    }

    /// After KILL. The first process goes last, for its number is that of the group.
    func reap() async {
        await withCheckedContinuation { continuation in
            let isDone = facts.withLock { facts in
                if !facts.hasExited { facts.waiting.append(continuation) }
                return facts.hasExited
            }
            if isDone { continuation.resume() }
        }
        kill()
        await wait(.seconds(2)) { self.members.isEmpty }
        closeInput()
        facts.withLock { facts in
            guard !facts.isReaped else { return }
            facts.isReaped = true
            var status: Int32 = 0
            while waitpid(pid, &status, 0) < 0, errno == EINTR {}
            if facts.isOutputOpen { close(output) }
            facts.isOutputOpen = false
        }
    }
}

/// The standard transport of the SDK, with an eye on what comes in: a message that is too large, or no
/// JSON, is told apart from a process that ended.
actor PluginTransport: Transport {
    private let inner: StdioTransport
    private nonisolated let fault = Mutex<PluginFault?>(nil)
    /// What was wrong with a message, when something was.
    nonisolated var seen: PluginFault? { fault.withLock { $0 } }

    init(_ process: PluginProcess) {
        inner = StdioTransport(
            input: FileDescriptor(rawValue: process.output), output: FileDescriptor(rawValue: process.input), maximumMessageLength: PluginLimits.answer)
    }

    /// The silent one of the SDK; the type is that of a package that Werf does not name itself.
    nonisolated let logger = StdioTransport().logger
    func connect() async throws { try await inner.connect() }
    func disconnect() async { await inner.disconnect() }
    func send(_ data: Data, options: TransportSendOptions) async throws { try await inner.send(data, options: options) }

    func receive() async -> AsyncThrowingStream<Data, any Error> {
        let messages = await inner.receive()
        return AsyncThrowingStream { continuation in
            let reading = Task {
                do {
                    for try await message in messages {
                        guard (try? JSONSerialization.jsonObject(with: message)) != nil else {
                            fault.withLock { $0 = PluginFault(.pluginForm, "a message is not JSON") }
                            return continuation.finish()
                        }
                        continuation.yield(message)
                    }
                    continuation.finish()
                } catch {
                    if case MCPError.internalError = error { fault.withLock { $0 = PluginFault(.pluginLarge, "a message is larger than 4 MB") } }
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in reading.cancel() }
        }
    }
}

extension Value {
    init(_ value: JSONValue) {
        switch value {
        case .null: self = .null
        case .bool(let bool): self = .bool(bool)
        case .int(let int): self = Int(exactly: int).map { .int($0) } ?? .double(Double(int))
        case .number(let number): self = .double(number)
        case .string(let text): self = .string(text)
        case .array(let list): self = .array(list.map(Value.init))
        case .object(let fields): self = .object(fields.mapValues(Value.init))
        }
    }
}
