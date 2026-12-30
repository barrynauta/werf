import Darwin
import Foundation
import MCP
import Synchronization
import WerfCore

/// Something that a plugin process did, for the log, the notices and the test build.
public enum PluginEvent: Equatable, Sendable {
    public enum Why: String, Sendable { case idle, answered, off, fault, quit }

    case started(String, pid: Int32, PluginLevel)
    /// A call ended; `code` says why there was no answer.
    case called(PluginPart, items: Int, ms: Int, code: ErrorCode?)
    case ended(String, Why)
    /// `during` is the call that it broke off; nothing when the plugin did not work then.
    case fault(String, ErrorCode, during: PluginPart?, isSuspended: Bool)
}

/// What a call gives: the checked answer, and the fresh folder that a plan still needs.
public struct PluginReply: Sendable {
    public var result: PluginResult
    /// The answer as the plugin wrote it.
    public var raw: Data
    public var fresh: String?
}

/// Starts plugins, watches them and ends them (6.14). What may run and what an answer means is for the book.
public actor PluginHost {
    public struct Limits: Equatable, Sendable {
        public var times: [PluginKind: TimeInterval] = [:]
        public var idle = PluginLimits.idle
        public var check = PluginLimits.check
        public var memory: Int64 = 300_000_000
        public var data: Int64 = 1_000_000_000
        public var fresh = PluginLimits.freshBytes
        /// How long a start may take, apart from the call.
        public var start: TimeInterval = 10

        /// More names of secret files than those of 6.10.
        public var secretFiles: [String] = []

        public init() {}
        func time(_ kind: PluginKind) -> TimeInterval { times[kind] ?? PluginLimits.time(kind) }
    }

    /// How this Mac and this build look to a plugin.
    public struct Around: Sendable {
        /// The home folder that an open plugin gets.
        public var home: String
        /// Only for the stand-ins of the test build; an open plugin gets them too.
        public var environment: [String: String]
        /// `false` acts as if the Mac has no sandbox.
        public var hasSandbox: Bool

        public init(home: String, environment: [String: String] = [:], hasSandbox: Bool = true) {
            (self.home, self.environment, self.hasSandbox) = (home, environment, hasSandbox)
        }
    }

    /// A process with the client that speaks to it. Only the host changes its state.
    private final class Running: Sendable {
        struct State {
            var fault: PluginFault?
            /// It ends because the user wants that, so what it was doing is no fault.
            var isEnding = false
            var isBusy = true
            var lastCall = SuspendingClock().now
        }
        let id: String
        let process: PluginProcess
        let transport: PluginTransport
        let client: Client
        /// The name of its profile, and of the fresh folder that it may write in.
        let call: String
        private let state = Mutex(State())

        var fault: PluginFault? {
            state.withLock { $0.fault }
        }
        /// The first fault counts.
        func set(_ fault: PluginFault) { state.withLock { $0.fault = $0.fault ?? fault } }
        var isEnding: Bool { state.withLock { $0.isEnding } }
        var isBusy: Bool { state.withLock { $0.isBusy } }
        var lastCall: SuspendingClock.Instant { state.withLock { $0.lastCall } }
        func setBusy(_ isBusy: Bool) { state.withLock { ($0.isBusy, $0.lastCall) = (isBusy, SuspendingClock().now) } }
        func setEnding() { state.withLock { $0.isEnding = true } }

        init(_ id: String, _ process: PluginProcess, call: String) {
            (self.id, self.process, self.call) = (id, process, call)
            transport = PluginTransport(process)
            // No capability, and the plain start of the protocol without a question before it.
            client = Client(
                name: "Werf", version: "1", capabilities: .init(),
                configuration: .init(protocolMode: .handshake, multiRoundTrip: .init(isEnabled: false)))
        }
    }

    private let folders: PluginFolders
    private let book: PluginBook
    private let rules: @Sendable () -> PluginRules
    private var around: Around
    private let events: @Sendable (PluginEvent) -> Void
    private var limits: Limits
    private var running: [String: Running] = [:]
    /// The last thing that each plugin does; the next call waits for it.
    private var lanes: [String: Task<Void, Never>] = [:]
    /// Processes that are on their way out.
    private var endings: [UUID: Task<Void, Never>] = [:]
    private var checkedRuntimes = Set<String>()
    private var isClosed = false
    private var sandbox: Bool?
    private var watch: Task<Void, Never>?

    public init(
        _ folders: PluginFolders, book: PluginBook, limits: Limits = Limits(), around: Around, rules: @escaping @Sendable () -> PluginRules,
        events: @escaping @Sendable (PluginEvent) -> Void = { _ in }
    ) {
        (self.folders, self.book, self.limits, self.around) = (folders, book, limits, around)
        (self.rules, self.events) = (rules, events)
    }

    // MARK: At the start, and when the Plugins tab opens

    /// Removes what an earlier Werf left: fresh folders, profiles, and processes that outlived a crash.
    public func clean() {
        for name in (try? folders.names(PluginPlace.profiles)) ?? [] where name.hasSuffix(".pid") {
            let words = ((try? String(contentsOfFile: folders.folder(PluginPlace.profiles) + "/" + name, encoding: .utf8)) ?? "").split(separator: " ")
            guard words.count == 2, let pid = Int32(words[0]), let start = Int64(words[1]), Processes.isAlive(ProcessKey(pid: pid, start: start))
            else { continue }
            kill(-pid, SIGKILL)
        }
        folders.empty(PluginPlace.fresh)
        folders.empty(PluginPlace.profiles)
        // Data goes only when its plugin is known to be gone, never because a folder could not be read.
        guard let plugins = try? folders.names(PluginPlace.plugins), let data = try? folders.names(PluginPlace.data) else { return }
        let known = Set(plugins)
        for id in data where !known.contains(id) { try? FileManager.default.removeItem(atPath: folders.data(id)) }
    }

    /// Reads the plugins folder. There is no watch on it. When it cannot be read, everything stays as it was.
    @discardableResult
    public func refresh() async throws -> [DataNotice] {
        let found = try folders.read()
        // Without a plugin nothing needs to be known of the sandbox.
        let hasSandbox = found.isEmpty ? around.hasSandbox : await hasSandbox()
        let notices = try await book.take(found, hasSandbox: hasSandbox)
        await endStale()
        return notices
    }

    /// Ends the processes of plugins that are not on any more.
    private func endStale() async {
        let active = Set(await book.active().map(\.id))
        for id in Array(running.keys) where !active.contains(id) { end(id, .off) }
    }

    /// Whether a profile can be used on this Mac, tried once with a program that does nothing (WRF-R104).
    public func hasSandbox() async -> Bool {
        if let sandbox { return sandbox }
        let profile = "(version 1)(deny default)(allow process-exec (literal \"/usr/bin/true\"))(allow file-read* (literal \"/\") (subpath \"/usr/lib\") (subpath \"/System\") (subpath \"/private/var/db/dyld\"))"
        let isThere = around.hasSandbox ? await Task.detached {
            Programs.run(Self.sandboxExec, ["-p", profile, "/usr/bin/true"], environment: [:], folder: "/", patience: .seconds(10)).end == .code(0)
        }.value : false
        sandbox = isThere
        return isThere
    }

    private static let sandboxExec = "/usr/bin/sandbox-exec"

    public func set(_ limits: Limits) { self.limits = limits }

    /// For the test build, which can take the sandbox away while it runs.
    public func use(hasSandbox: Bool) {
        guard around.hasSandbox != hasSandbox else { return }
        (around.hasSandbox, sandbox) = (hasSandbox, nil)
    }

    // MARK: The user's yes

    /// Records the user's yes to the files that the approval screen showed.
    @discardableResult
    public func approve(_ id: String, seen: PluginPrints? = nil) async throws -> [DataNotice] {
        guard let plugin = try folders.read(id) else { throw WerfError(.gone) }
        guard let manifest = plugin.manifest, let files = plugin.files else { throw WerfError(.pluginBroken) }
        guard await hasSandbox() else { throw WerfError(.noSandbox) }
        // The book may know older files; what the user saw decides.
        try await book.take(folders.read(), hasSandbox: true)
        var version: String?
        if files.runtime != nil { version = await runtimeVersion(manifest, files) }
        end(id, .off)
        let notices = try await book.approve(id, seen: seen ?? files.prints, runtimeVersion: version)
        checkedRuntimes.insert(id)
        return notices
    }

    public func takeBack(_ id: String) async throws -> [DataNotice] {
        let notices = try await book.takeBack(id)
        end(id, .off)
        return notices
    }

    public func set(_ id: String, isOn: Bool) async throws -> [DataNotice] {
        let notices = try await book.set(id, isOn: isOn)
        if !isOn { end(id, .off) }
        return notices
    }

    /// The setting "Use plugins".
    public func setEnabled(_ isOn: Bool) async {
        await book.setEnabled(isOn)
        if !isOn { for id in Array(running.keys) { end(id, .off) } }
    }

    /// The first line that the runtime says of itself, read under the profile of the plugin.
    private func runtimeVersion(_ manifest: PluginManifest, _ files: FoundPlugin.Files) async -> String? {
        guard let program = files.runtime else { return nil }
        let name = Self.newName()
        guard (try? folders.make(folders.data(manifest.id))) != nil, let profile = try? write(profile(manifest, files, nil, name), name) else { return nil }
        defer { unlink(folders.profile(name)) }
        let environment = environment(manifest)
        let folder = folders.data(manifest.id)
        let patience = Duration.seconds(2)
        // A Mac that just woke up can be slow once.
        for _ in 0..<2 {
            let run = await Task.detached {
                Programs.run(Self.sandboxExec, profile + [program, "--version"], environment: environment, folder: folder, patience: patience, withErrors: true)
            }.value
            guard run.end != .noAnswer else { continue }
            let line = run.output.split(whereSeparator: \.isNewline).first.map { String($0.prefix(100)) }
            return run.end == .code(0) ? line : nil
        }
        return nil
    }

    // MARK: A call

    private static func newName() -> String { UUID().uuidString.lowercased() }

    /// Sends one call and gives the checked answer. Throws a `PluginFault`, or a `WerfError` when the
    /// plugin may not run or is not to blame. Calls of one plugin wait for each other.
    public func call(_ part: PluginPart, _ request: PluginRequest) async throws -> PluginReply {
        let before = lanes[part.plugin]
        let work = Task { () async throws -> PluginReply in
            await before?.value
            return try await self.run(part, request)
        }
        lanes[part.plugin] = Task { _ = try? await work.value }
        return try await work.value
    }

    private func run(_ part: PluginPart, _ request: PluginRequest) async throws -> PluginReply {
        let id = part.plugin
        guard !isClosed else { throw WerfError(.cancelled) }
        guard await hasSandbox() else { throw WerfError(.noSandbox) }
        let permit: PluginPermit
        do { permit = try await book.permit(part, now: folders.read(id), items: request.items.count) } catch {
            end(id, .off)
            events(.called(part, items: request.items.count, ms: 0, code: (error as? WerfError)?.code))
            throw error
        }
        guard let entry = permit.manifest.entry(part.kind, part.name) else { throw WerfError(.notUnderstood) }
        if permit.files.runtime != nil, !checkedRuntimes.contains(id) {
            guard await runtimeVersion(permit.manifest, permit.files) == permit.runtimeVersion else {
                _ = await book.runtimeChanged(id)
                events(.called(part, items: request.items.count, ms: 0, code: .pluginChanged))
                throw WerfError(.pluginChanged)
            }
            checkedRuntimes.insert(id)
        }
        let start = SuspendingClock().now
        var fresh: String?
        do {
            if PluginFolders.size(folders.data(id)) > limits.data { throw PluginFault(.pluginDisk, "the data folder is full") }
            let run = try await process(permit, entry, request)
            defer { run.setBusy(false) }
            var freshPath: ItemPath?
            if part.kind == .action, entry.answers.contains(.files) {
                fresh = run.call
                try folders.make(folders.fresh(run.call))
                freshPath = rules().paths.path(folders.fresh(run.call))
            }
            let arguments = request.arguments(entry, fresh: fresh.map(folders.fresh), rules().paths)
            let raw = try await limited(run, limits.time(part.kind)) { client in
                guard case .object(let fields) = arguments else { return Data() }
                guard case .completed(let result) = try await client.submitToolCall(name: part.tool, arguments: fields.mapValues(Value.init)),
                    result.isError != true, result.content.count == 1, let text = result.content[0].textValue
                else { throw PluginFault(.pluginForm, "not one text") }
                return Data(text.utf8)
            }
            let result = try book.check(raw, entry, for: request, fresh: freshPath, by: permit.manifest, rules())
            if let fault = diskFault(run) { throw fault }
            // Only a plan that takes its files from there still needs the folder.
            if case .plan(let plan) = result, plan.steps.contains(where: { $0.kind == .place }) {} else { drop(&fresh) }
            events(.called(part, items: request.items.count, ms: Self.ms(start), code: nil))
            if permit.manifest.readsContents { end(id, .answered) }
            return PluginReply(result: result, raw: raw, fresh: fresh)
        } catch {
            drop(&fresh)
            events(.called(part, items: request.items.count, ms: Self.ms(start), code: (error as? PluginFault)?.code ?? (error as? WerfError)?.code))
            if let fault = error as? PluginFault { await failed(id, fault, part) }
            else if permit.manifest.readsContents { end(id, .answered) }
            throw error
        }
    }

    private static func ms(_ start: SuspendingClock.Instant) -> Int { Int((SuspendingClock().now - start) / .milliseconds(1)) }

    private func drop(_ fresh: inout String?) {
        if let name = fresh { release(name) }
        fresh = nil
    }

    /// The plan has run or is cancelled, so its new files are not needed any more.
    public func release(_ fresh: String) {
        guard !fresh.isEmpty, !fresh.contains("/"), fresh != ".", fresh != ".." else { return }
        try? FileManager.default.removeItem(atPath: folders.fresh(fresh))
    }

    /// Does one thing with a plugin within its time. Whatever goes wrong comes out as one fault.
    private func limited<T: Sendable>(_ run: Running, _ seconds: TimeInterval, _ work: @escaping @Sendable (Client) async throws -> T) async throws -> T {
        let client = run.client
        let timer = Task {
            try await Task.sleep(for: .seconds(seconds), clock: .suspending)
            await self.stop(run, PluginFault(.pluginTime))
        }
        defer { timer.cancel() }
        do {
            let value = try await work(client)
            if let fault = run.fault { throw fault }
            return value
        } catch {
            if run.isEnding { throw WerfError(.cancelled) }
            if let fault = run.fault ?? run.transport.seen ?? error as? PluginFault { throw fault }
            if run.process.hasExited { throw PluginFault(.pluginCrash) }
            guard let error = error as? MCPError else { throw PluginFault(.pluginForm, "\(error)") }
            switch error {
            case .connectionClosed, .notConnected, .transportError: throw PluginFault(.pluginCrash)
            default: throw PluginFault(.pluginForm, "\(error)")
            }
        }
    }

    /// Ends a process at once because of a fault; the call that runs then gets that fault.
    private func stop(_ run: Running, _ fault: PluginFault) {
        guard run.fault == nil, !run.isEnding else { return }
        run.set(fault)
        run.process.kill()
        Task { await run.client.disconnect() }
    }

    // MARK: Starting

    private func environment(_ manifest: PluginManifest) -> [String: String] {
        let own = folders.data(manifest.id)
        var values = [
            "HOME": manifest.level == .open ? around.home : own, "TMPDIR": own + "/tmp", "PATH": "/usr/bin:/bin", "WERF_PLUGIN_DATA": own,
            "LANG": ProcessInfo.processInfo.environment["LANG"] ?? "en_US.UTF-8",
        ]
        if manifest.level == .open { values.merge(around.environment) { $1 } }
        return values
    }

    private func profile(_ manifest: PluginManifest, _ files: FoundPlugin.Files, _ request: PluginRequest?, _ call: String) -> PluginProfile {
        let paths = rules().paths
        let secret = SecretFiles(more: limits.secretFiles)
        let items = request?.items ?? []
        // Bringing a file onto this Mac needs the user, who picks an action but not a column.
        let mayFetch = request?.kind == .action
        let readable = items.filter { item in
            manifest.readsContents && item.kind == .file && (mayFetch || !item.isOnlineOnly)
                && !secret.guards(ItemPath(absolute: paths.text(item.path)) ?? item.path, isHidden: item.isHidden)
        }
        return PluginProfile(
            manifest.level, files, own: folders.data(manifest.id), fresh: folders.fresh(call), items: items.map { paths.text($0.path) },
            readable: Set(readable.map { paths.text($0.path) }))
    }

    private func write(_ profile: PluginProfile, _ name: String) throws -> [String] {
        let file = folders.profile(name)
        guard FileManager.default.createFile(atPath: file, contents: Data(profile.text.utf8), attributes: [.posixPermissions: 0o600]) else { throw WerfError(.diskFull) }
        return profile.arguments(file)
    }

    /// The profile that a start for this request would use. Starts nothing.
    public func profileText(_ id: String, _ request: PluginRequest) throws -> String {
        guard let plugin = try folders.read(id) else { throw WerfError(.gone) }
        guard let manifest = plugin.manifest, let files = plugin.files else { throw WerfError(.pluginBroken) }
        return profile(manifest, files, request, "none").text
    }

    /// The process for a call: the one that runs, or a new one.
    private func process(_ permit: PluginPermit, _ entry: PluginManifest.Entry, _ request: PluginRequest) async throws -> Running {
        let id = permit.manifest.id
        if let run = running[id] {
            // The profile knows one fresh folder; while a plan still needs what is in it, a new process gets another.
            let isTaken = entry.answers.contains(.files) && FileManager.default.fileExists(atPath: folders.fresh(run.call))
            if run.fault == nil, !run.process.hasExited, !permit.manifest.readsContents, !isTaken {
                run.setBusy(true)
                return run
            }
            end(id, run.fault == nil && !run.process.hasExited ? .answered : .idle)
        }
        // The one before must be gone: both have the same data folder.
        for ending in Array(endings.values) { await ending.value }
        guard !isClosed else { throw WerfError(.cancelled) }
        let name = Self.newName()
        let own = folders.data(id)
        try folders.make(own)
        try folders.make(own + "/tmp")
        let start = try write(profile(permit.manifest, permit.files, request, name), name)
        lastProfile = try? String(contentsOfFile: folders.profile(name), encoding: .utf8)
        let program = [permit.files.runtime, permit.files.program].compactMap(\.self) + permit.manifest.arguments
        let process: PluginProcess
        do { process = try PluginProcess(Self.sandboxExec, start + program, environment: environment(permit.manifest), folder: own) } catch {
            unlink(folders.profile(name))
            throw PluginFault(.pluginCrash, "cannot be started")
        }
        if let facts = Processes.facts(process.pid) {
            try? Data("\(facts.pid) \(facts.key.start)".utf8).write(to: URL(filePath: folders.folder(PluginPlace.profiles) + "/\(name).pid"))
        }
        let run = Running(id, process, call: name)
        running[id] = run
        events(.started(id, pid: process.pid, permit.manifest.level))
        startWatch()
        let transport = run.transport
        let wanted = permit.manifest.kinds.map { PluginPart(id, $0.kind, $0.name).tool }
        try await limited(run, max(limits.start, limits.time(entry.kind))) { client in
            try await client.connect(transport: transport)
            let tools = Set(try await client.listTools().tools.map(\.name))
            if let missing = wanted.first(where: { !tools.contains($0) }) { throw PluginFault(.pluginForm, "no tool \(missing)") }
        }
        return run
    }

    /// The profile of the last start, for the test program.
    public private(set) var lastProfile: String?

    // MARK: Ending

    private func failed(_ id: String, _ fault: PluginFault, _ part: PluginPart? = nil) async {
        if let run = running[id] {
            run.set(fault)
            run.process.kill()
            end(id, .fault)
        }
        let isSuspended = await book.fault(id, fault.code)
        events(.fault(id, fault.code, during: part, isSuspended: isSuspended))
    }

    /// Lets a process go. At a fault it is killed at once; else it gets the time of 6.14.
    private func end(_ id: String, _ why: PluginEvent.Why) {
        guard let run = running.removeValue(forKey: id) else { return }
        if running.isEmpty {
            watch?.cancel()
            watch = nil
        }
        if why != .fault { run.setEnding() }
        let key = UUID()
        let (folders, events) = (folders, events)
        endings[key] = Task {
            await run.client.disconnect()
            if why == .fault {
                run.process.kill()
                await run.process.reap()
            } else {
                await run.process.end()
            }
            unlink(folders.profile(run.call))
            unlink(folders.folder(PluginPlace.profiles) + "/\(run.call).pid")
            events(.ended(id, why))
            self.endings[key] = nil
        }
    }

    /// Before Werf ends. Returns when no process of any plugin is left.
    /// `keepsFresh` leaves the new files for a plan that runs in another process, as in the test program.
    public func close(keepsFresh: Bool = false) async {
        isClosed = true
        for id in Array(running.keys) { end(id, .quit) }
        for ending in Array(endings.values) { await ending.value }
        if !keepsFresh { folders.empty(PluginPlace.fresh) }
        // The files of another Werf that runs stay; those of this one went with their processes.
    }

    // MARK: The watch while a process runs

    /// The number of timers for plugins: one while a process runs, else none (WRF-R115).
    public var timers: Int { watch == nil ? 0 : 1 }

    public func running(_ id: String) -> (pid: Int32, memory: Int64)? { running[id].map { ($0.process.pid, $0.process.memory) } }

    private func startWatch() {
        guard watch == nil else { return }
        watch = Task {
            var next = SuspendingClock().now + .seconds(limits.check)
            while !Task.isCancelled {
                // The next check, or an idle time that is over before it.
                let idle = running.values.filter { !$0.isBusy }.map { $0.lastCall + .seconds(limits.idle) }.min() ?? next
                try? await Task.sleep(until: min(next, idle), clock: .suspending)
                if Task.isCancelled { return }
                let now = SuspendingClock().now
                for run in Array(running.values) where !run.isBusy && run.lastCall + .seconds(limits.idle) <= now { end(run.id, .idle) }
                guard now >= next else { continue }
                next = now + .seconds(limits.check)
                await check()
            }
        }
    }

    private func diskFault(_ run: Running) -> PluginFault? {
        if PluginFolders.size(folders.data(run.id)) > limits.data { return PluginFault(.pluginDisk, "the data folder is full") }
        if PluginFolders.size(folders.fresh(run.call)) > limits.fresh { return PluginFault(.pluginDisk, "the fresh folder is full") }
        return nil
    }

    private func check() async {
        for run in Array(running.values) {
            let fault = run.process.memory > limits.memory ? PluginFault(.pluginMemory) : diskFault(run)
            // Between two calls nobody waits for it, so its end is no surprise and no fault.
            if fault == nil, !run.isBusy, run.process.hasExited { end(run.id, .idle) }
            guard let fault else { continue }
            if run.isBusy { stop(run, fault) } else { await failed(run.id, fault) }
        }
    }
}
