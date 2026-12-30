import AppKit
import Synchronization
import WerfCore
import WerfSystem

// The desk behind the local socket: who calls, what they may, and the seven tools (4.3, 5.4, 5.5).

/// One answer that a thread of the socket waits for.
nonisolated final class Answer: @unchecked Sendable {
    // `reply` is behind the lock; `id` and `session` are only used on the main thread.
    private let lock = Mutex<LinkReply?>(nil)
    private let ready = DispatchSemaphore(value: 0)
    /// The plan that this call waits for.
    @MainActor var id: String?
    @MainActor var onAnswer: (@MainActor (String?) -> Void)?

    @MainActor private func send(_ reply: LinkReply, _ key: String?) {
        let isFirst = lock.withLock { old in
            defer { old = old ?? reply }
            return old == nil
        }
        guard isFirst else { return }
        onAnswer?(key)
        ready.signal()
    }

    @MainActor func give(_ json: JSONValue, key: String? = nil) {
        let text = (try? WerfJSON.encode(json)).map { String(decoding: $0, as: UTF8.self) } ?? "{}"
        send(LinkReply(text: text, isError: false), key)
    }

    @MainActor func refuse(_ key: String, _ texts: Texts) { refuse(ToolRefusal(key), texts) }
    @MainActor func refuse(_ refusal: ToolRefusal, _ texts: Texts) {
        send(LinkReply(text: texts[refusal.message], isError: true), refusal.message.key)
    }

    /// Nothing when there is no answer within the time.
    func wait(_ time: Duration) -> LinkReply? {
        guard ready.wait(timeout: .now() + time / .seconds(1)) == .success else { return nil }
        return lock.withLock { $0 }
    }
}

/// Serves each caller on its own thread, and asks the model on the main thread.
nonisolated final class LinkDesk: Sendable {
    private let server: Mutex<LinkServer?> = Mutex(nil)
    private let check: Mutex<CallerCheck>
    private let recorder: Recorder
    private let newer: String
    private let refused: String
    /// Runs on the main thread.
    private let model: @MainActor @Sendable () -> AppModel?

    init(_ check: CallerCheck, _ recorder: Recorder, _ texts: Texts, _ model: @escaping @MainActor @Sendable () -> AppModel?) {
        self.check = Mutex(check)
        self.recorder = recorder
        self.model = model
        newer = texts["ans.version"]
        refused = texts["ans.refused"]
    }

    func open(at path: String) throws {
        let new = try LinkServer(at: path) { [weak self] connection in self?.serve(connection) }
        server.withLock { $0 = new }
    }

    func close() { server.withLock { $0?.close() } }
    func use(_ new: CallerCheck) { check.withLock { $0 = new } }

    private func onMain(_ body: @escaping @MainActor @Sendable (AppModel) -> Void) {
        DispatchQueue.main.async { [model] in MainActor.assumeIsolated { if let app = model() { body(app) } } }
    }

    private func serve(_ connection: LinkConnection) {
        guard let peer = connection.peer, let first = connection.read(LinkMessage.self, patience: 10_000) else { return }
        let isTool = first.type == .hello
        func refuse(_ text: String, _ key: String) {
            onMain { $0.toldNo(first.session, key) }
            connection.send(LinkReply(text: text, isError: true))
        }
        guard first.version == Link.version else { return refuse(newer, "ans.version") }
        guard let caller = check.withLock({ $0 }).caller(peer) else { return refuse(refused, "ans.refused") }
        guard isTool else { return serve(hook: first, caller, connection) }
        connection.send(LinkReply())
        guard let message = connection.read(LinkMessage.self, patience: 10_000), message.type == .call, let tool = message.tool else { return }
        let answer = Answer()
        onMain { $0.serve(tool, message.input ?? .null, caller, message.session, answer) }
        guard tool == "show_plan" else {
            if let reply = answer.wait(.seconds(18)) { connection.send(reply) }
            return
        }
        let end = ContinuousClock.now + Link.planPatience
        while ContinuousClock.now < end {
            if let reply = answer.wait(.milliseconds(250)) { return _ = connection.send(reply) }
            // The helper lives but does not listen any more: Claude stopped its question.
            if connection.isHungUp {
                usleep(300_000)
                if Processes.facts(peer.pid) != nil { onMain { $0.stopped(answer) } }
                return
            }
        }
        onMain { $0.stopWaiting(answer) }
        if let reply = answer.wait(.seconds(10)) { connection.send(reply) }
    }

    // MARK: Hooks

    /// A hook always gets an answer, for the tool of Claude waits for it.
    private func serve(hook message: LinkMessage, _ caller: Caller, _ connection: LinkConnection) {
        // What an unknown program reports counts for nothing.
        guard caller.kind == .claude, let report = message.report else { return _ = connection.send(LinkReply()) }
        let told = DispatchSemaphore(value: 0)
        let context = Mutex<Recorder.Context?>(nil)
        onMain { app in
            let found = app.take(report, caller)
            context.withLock { $0 = found }
            told.signal()
        }
        guard told.wait(timeout: .now() + 1.5) == .success, let context = context.withLock({ $0 }) else {
            return _ = connection.send(LinkReply())
        }
        guard let order = recorder.take(report, context) else { return _ = connection.send(LinkReply()) }
        connection.send(LinkReply(copy: order))
        let outcome = connection.read(LinkMessage.self, patience: 2500)?.copied
        recorder.copied(order.id, outcome)
        connection.send(LinkReply())
    }
}

extension AppModel {
    /// The one that knows the shells of the tabs.
    var callerCheck: CallerCheck {
        var check = world.callers
        check.tabs = Set(lower.tabs.compactMap { $0.process?.pid })
        return check
    }

    func startDesk() {
        guard let folder = try? VersionFolder(state: world.stateFolder) else { return }
        let recorder = Recorder(folder, files, world.clock, state: world.stateFolder) { [weak self] book in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.changesCame(book) } }
        }
        self.recorder = recorder
        useRecorderRules()
        recorder.start()
        let desk = LinkDesk(callerCheck, recorder, texts) { [weak self] in self }
        try? desk.open(at: world.stateFolder.appending(path: Link.socketName).path)
        linkDesk = desk
    }

    private func saw(_ session: String?, _ key: ProcessKey?, _ text: String?) {
        #if WERF_TEST
        let id = key.flatMap { claude.book.sessions[$0]?.conversation } ?? session
        (world as? TestWorld)?.witness.note("answer", ["session": id.map { $0 as Any } ?? NSNull(), "key": text.map { $0 as Any } ?? NSNull()])
        #endif
    }

    /// A caller that is refused before anything else (6.4).
    func toldNo(_ session: String?, _ key: String) {
        if key == "ans.refused" { write(.security(.callRefused, .refused, time: now)) }
        saw(session, nil, key)
    }

    /// The report of a hook. Answers what the recorder must know, when Werf records.
    func take(_ report: HookReport, _ caller: Caller) -> Recorder.Context? {
        var book = claude.book
        let pid = caller.key.pid
        let isTaken = book.take(report, from: caller.key, app: Processes.appName(pid), now: now) { folder in
            // The folder that macOS gives for the process, both as real paths: a made-up report cannot pass (C1).
            guard let running = Processes.folder(pid) else { return false }
            return realpath(folder.absolute, nil).map { defer { free($0) }; return String(cString: $0) } == running.absolute
        }
        use(book)
        if !isTaken { write(.security(.startRefused, .refused, time: now)) }
        guard claude.isOn(.claudeOn), let session = claude.book.sessions[caller.key], let root = root(session) else { return nil }
        if report.event == .sessionStart, ["startup", "resume"].contains(report.source ?? "") { tellNoKeep(session) }
        return Recorder.Context(key: caller.key, session: root, name: session.title, folder: session.startFolder ?? report.folder ?? session.folder)
    }

    /// Says once, at the start of a session, that nothing can be kept for its commands (low.noKeep).
    private func tellNoKeep(_ session: Session) {
        guard let folder = session.startFolder ?? session.folder, let recorder else { return }
        let key = session.key
        Task {
            guard let (why, hasOwn) = await offMain({ recorder.whyNoKeep(folder).map { ($0, $0 == .large && !recorder.isInRepository(folder)) } })
            else { return }
            let message = hasOwn ? Message("low.keepsRepository") : Message("low.noKeep", ["why": texts[why.textKey]])
            if let session = claude.book.sessions[key], let tab = tab(of: session), tab.kind == .claude {
                tab.say(QuietLine(kind: .noKeep, message: message))
            } else {
                tellInStatus(message)
            }
        }
    }

    /// A line for 10 seconds at the bottom of the window.
    func tellInStatus(_ message: Message) {
        let id = nextID()
        statusNote = Toast(id: id, message: message)
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(10))
            if self?.statusNote?.id == id { self?.statusNote = nil }
        }
    }

    /// A cancelled question in Claude withdraws its plan.
    func stopped(_ answer: Answer) {
        if let id = answer.id, let one = plan(id), one.state == .waiting { withdraw(one) }
    }

    // MARK: The tools (5.4)

    func serve(_ tool: String, _ input: JSONValue, _ caller: Caller, _ session: String?, _ answer: Answer) {
        let key = caller.key
        claude.callers[key] = caller
        watchEnds()
        answer.onAnswer = { [weak self] in self?.saw(session, key, $0) }
        switch claude.gate.answer(
            caller, startFolder: claude.book.sessions[key]?.startFolder, isOn: claude.isOn(.claudeOn), always: claude.verdict.always)
        {
        case .off: return answer.refuse("ans.off", texts)
        case .refused: return answer.refuse("ans.refused", texts)
        case .ask(let isNew):
            if isNew { askAbout(caller) }
            return answer.refuse("ans.notAllowed", texts)
        case .allowed: break
        }
        do throws(ToolRefusal) {
            switch try ToolCall(tool, input, texts) {
            case .look: Task { await look(for: key, answer) }
            case .openFolder(let folder):
                try reach([folder])
                try open(folder, for: key, answer)
            case .selectItems(let id, let paths):
                let tab = try ownTab(id, key)
                let wanted = Set(paths)
                let rows = tab.rows.filter { wanted.contains(tab.path($0)) || wanted.contains(realPath($0, in: tab)) }
                tab.selection = Set(rows.map(\.id))
                tab.hand = rows.first?.id
                answer.give(.object(["selected": .int(Int64(rows.count))]))
            case .setView(let id, let view, let order):
                let tab = try ownTab(id, key)
                if let view { setView(view, of: tab, isOfUser: false) }
                if let order {
                    tab.order = order
                    arrange(tab)
                }
                answer.give(.object(["done": .bool(true)]))
            case .addToStack(let paths):
                try reach(paths)
                addToStack(paths, answer)
            case .showPlan(let title, let steps):
                if let limit = planLimit(key) { throw limit }
                try reach(steps.flatMap { [$0.from, $0.to].compactMap(\.self) })
                Task { await makePlan(steps, title, key, answer) }
            case .planResult(let id):
                guard let one = plan(id), one.owner == key else {
                    throw ToolRefusal("ans.badStep", ["n": "1", "reason": texts["reason.unknown", ["code": ErrorCode.gone.rawValue]]])
                }
                let (json, text) = one.answer(texts)
                answer.give(json, key: text)
            }
        } catch {
            answer.refuse(error, texts)
        }
    }

    /// A tab that the session opened itself, and that the user is not working in now.
    private func ownTab(_ id: String, _ owner: ProcessKey) throws(ToolRefusal) -> TabModel {
        guard let tab = allTabs.first(where: { $0.id == id }), tab.owner == owner, !tab.isOfPlan else { throw ToolRefusal("ans.userTab") }
        if tab === self.tab { throw ToolRefusal("ans.inUse") }
        return tab
    }

    private func look(for key: ProcessKey, _ answer: Answer) async {
        func facts(_ side: Side) -> JSONValue {
            let pane = panes[side]!
            let tabs = pane.tabs.enumerated().map { index, tab in
                JSONValue.object([
                    "id": .string(tab.id), "folder": .string(tab.isTrash ? texts["trash.name"] : tab.holder.absolute),
                    "owner": .string(tab.owner == nil ? "user" : "claude"), "front": .bool(index == pane.front), "view": .string(tab.view.rawValue),
                    "sort": .object(["column": .string(tab.order.column.rawValue), "ascending": .bool(tab.order.ascending)]),
                ])
            }
            return .object(["shown": .bool(isShown(side)), "tabs": .array(tabs)])
        }
        // "These two" can stand in two panes, so both selections count, the active pane first.
        let chosen = [active, active.other].filter(isShown).flatMap { side in
            panes[side]!.tab.selected.map { (panes[side]!.tab.path($0), $0) }
        }
        let selected = chosen.prefix(ToolCall.mostSelected).map { path, entry in
            Self.item(path, entry.kind, entry.size ?? 0, entry.changed)
        }
        let sides = JSONValue.object(["left": facts(.left), "right": facts(.right)])
        let boat = boat.items
        let missing = self.boat.missing
        let asked = asked
        let files = files
        let stack = await offMain {
            boat.map { item -> JSONValue in
                let known = missing.contains(item.path) || !asked.mayTouch(item.path) ? nil : try? files.read(item.path)
                let fields = Self.item(item.path, known?.kind ?? .file, known?.size ?? 0, known?.fingerprint.modifiedDate)
                guard case .object(var all) = fields else { return fields }
                all["addedBy"] = .string(item.isByClaude ? "claude" : "user")
                return .object(all)
            }
        }
        answer.give(
            .object([
                "activePane": .string(active.rawValue), "panes": sides, "selected": .array(selected),
                "selectedTotal": .int(Int64(chosen.count)), "stack": .array(stack),
            ]))
        let message = Message("low.sees", ["session": name(of: key), "time": texts.time(now)])
        if let session = claude.book.sessions[key], let tab = tab(of: session), tab.kind == .claude {
            tab.say(QuietLine(kind: .sees, message: message))
        } else {
            tellInStatus(message)
        }
    }

    /// Its place and marks, never what is in it.
    nonisolated private static func item(_ path: ItemPath, _ kind: ItemKind, _ size: Int64, _ modified: Date?) -> JSONValue {
        .object([
            "path": .string(path.absolute), "name": .string(path.name), "size": .int(size),
            "modified": modified.map { .string($0.formatted(.iso8601)) } ?? .null,
            "kind": .string(kind == .folder ? "folder" : kind == .link ? "link" : "file"),
        ])
    }

    /// The tab stands behind the folder in view, in the pane that is not active.
    private func open(_ folder: ItemPath, for key: ProcessKey, _ answer: Answer) throws(ToolRefusal) {
        if allTabs.count(where: { $0.owner == key && !$0.isOfPlan }) >= ToolCall.mostTabs { throw ToolRefusal("ans.tabsFull") }
        let files = files
        let side = active.other
        Task { [weak self] in
            let problem = await offMain { () -> WerfError? in
                do {
                    guard files.isFolder(folder) else { return WerfError(.gone, path: folder) }
                    _ = try files.browse(folder)
                    return nil
                } catch { return error as? WerfError ?? WerfError(.noAccess) }
            }
            guard let self else { return }
            if let problem {
                let reason = texts[Reasons.message(problem.code, problem.detail, .init())]
                return answer.refuse(ToolRefusal("ans.badStep", ["n": "1", "reason": reason]), texts)
            }
            let tab = TabModel(folder)
            tab.owner = key
            panes[side]!.tabs.append(tab)
            await load(tab, in: side, step: .restore)
            answer.give(.object(["tab": .string(tab.id)]))
            guard !isShown(side) else { return }
            notice(
                Message("plan.tabHidden", ["session": name(of: key), "folder": name(of: folder)]), about: "tabHidden",
                buttons: [
                    Notice.Button("common.show") { [weak self] in
                        self?.closeNotice($0)
                        if self?.window.showsSecondPane == false { self?.toggleSecondPane() }
                    }
                ])
        }
    }

    /// A path in a folder that macOS asks about, which the user has not opened in Werf, is refused before
    /// anything of it is touched, so that macOS asks nothing (C3). The refusal is the same as for an item that is
    /// not there, so that a session cannot learn what exists there.
    private func reach(_ paths: [ItemPath]) throws(ToolRefusal) {
        let asked = asked
        for (n, path) in paths.enumerated()
        where !asked.mayReach(path, link: { try? FileManager.default.destinationOfSymbolicLink(atPath: $0) }) {
            write(.security(.accessRefused, .refused, time: now))
            throw ToolRefusal("ans.badStep", ["n": String(n + 1), "reason": texts["reason.notReachable"]])
        }
    }

    private func addToStack(_ paths: [ItemPath], _ answer: Answer) {
        let files = files
        Task {
            let gone = await offMain { paths.firstIndex { !files.exists($0) } }
            if let gone {
                return answer.refuse(ToolRefusal("ans.badStep", ["n": String(gone + 1), "reason": texts["reason.notReachable"]]), texts)
            }
            let there = data[.stack].boat
            let new = Set(paths).subtracting(there.map(\.path))
            if there.count(where: \.isByClaude) + new.count > BoatDepth.mostFromSessions { return answer.refuse("ans.boatFull", texts) }
            var added = 0
            change(.stack) { added = $0.load(paths, byClaude: true, now: $1).count }
            if added > 0 { boat.rocks += 1 }
            answer.give(.object(["added": .int(Int64(added))]))
        }
    }

    private func makePlan(_ steps: [SessionStep], _ title: String, _ key: ProcessKey, _ answer: Answer) async {
        let (planner, texts, files) = (planner, texts, files)
        let own = [world.claudeFolder, home.appending(".claude.json")]
        let made = await offMain { () -> Result<Plan, ToolRefusal> in
            do throws(ToolRefusal) {
                return .success(try planner.plan(session: steps, guarded: own + own.map(files.real), texts))
            } catch { return .failure(error) }
        }
        switch made {
        case .failure(let refusal): answer.refuse(refusal, texts)
        case .success(let plan):
            // Another plan can have come while this one was checked.
            if let limit = planLimit(key) { return answer.refuse(limit, texts) }
            guard claude.gate.given[key] == .allowed, claude.isOn(.claudeOn) else { return answer.refuse("ans.off", texts) }
            if isFinishing { return answer.refuse("ans.notRunning", texts) }
            propose(plan, title, from: key, answer)
        }
    }
}
