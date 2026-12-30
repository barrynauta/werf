import AppKit
import Observation
import WerfCore
import WerfSystem

// The Claude sessions on this Mac, what each one may do, and the plans that they propose
// (US-18 to US-20, 6.4, 6.5).

/// A plan of a session, from its question to its result.
struct SessionPlan: Identifiable {
    let id: String
    let owner: ProcessKey
    /// The name of the session and its own words about the plan, as plain text.
    var session: String
    var title: String
    var plan: Plan
    var state = SessionPlanState.waiting
    var steps: [ItemResult]
    /// Calls of `show_plan` that still wait for the user.
    var waiters: [Answer] = []

    /// The answer of 5.4. A cancelled plan also says so in words, for that is all that Claude reads.
    func answer(_ texts: Texts) -> (json: JSONValue, key: String?) {
        let steps = steps.map { step in
            JSONValue.object([
                "n": .int(Int64(step.n)), "state": .string(state == .cancelled ? "cancelled" : step.state.rawValue),
                "reason": step.reason.map { .string($0.rawValue) } ?? .null,
            ])
        }
        var fields: [String: JSONValue] = ["state": .string(state.rawValue), "plan": .string(id), "steps": .array(steps)]
        let key: String? = state == .waiting ? "ans.waiting" : state == .cancelled ? "ans.cancelled" : nil
        if let key { fields["text"] = .string(texts[key]) }
        return (.object(fields), key)
    }
}

/// What the state folder remembers of sessions (5.3).
nonisolated struct SessionMemory: Codable {
    var finished: [Session] = []
    /// The first conversation of one that went on under a new id.
    var roots: [String: String] = [:]
}

@Observable
final class ClaudeModel {
    var book = SessionBook()
    var gate = Gate()
    /// The values that count, after a comparison with what the user chose (6.5).
    var verdict = AccessMemory.Verdict()
    @ObservationIgnored var access = AccessMemory()
    var plans: [SessionPlan] = []
    /// The first conversation of each one, so that the changes of a session stay together.
    @ObservationIgnored var roots: [String: String] = [:]
    /// The session files as they were read last.
    @ObservationIgnored var watcher: FolderWatcher?
    /// macOS tells when a session or a program that asked ends.
    @ObservationIgnored var ends: [ProcessKey: ProcessWatch] = [:]
    @ObservationIgnored var nextAgeCheck: Task<Void, Never>?
    @ObservationIgnored var lastAgeCheck: Date?
    /// The kind of each caller that asked, for its name.
    @ObservationIgnored var callers: [ProcessKey: Caller] = [:]
    @ObservationIgnored var isConnecting = false
    /// Whether sessions in other apps have the plugin of Werf.
    var isConnected = false

    func isOn(_ setting: GuardedSetting) -> Bool { verdict.settings[setting] ?? false }
}

extension AppModel {
    // MARK: Start

    func startClaude() {
        let memory = store.read(SessionMemory.self, "sessions.json") ?? SessionMemory()
        claude.book = SessionBook(kept: memory.finished)
        claude.roots = memory.roots
        claude.book.forget(now: now)
        claude.access = store.read(AccessMemory.self, "access.json") ?? AccessMemory()
        judgeAccess()
        let watcher = FolderWatcher { [weak self] _ in Task { @MainActor in self?.refreshSessions() } }
        claude.watcher = watcher
        startDesk()
        refreshSessions()
        checkAges()
    }

    // MARK: Values that widen access (6.5)

    /// Compares the files with what the user chose. A file that gives more keeps the safe value.
    func judgeAccess() {
        let old = claude.verdict
        let before = claude.access
        let verdict = claude.access.judge(settings: data[.settings], permissions: data[.permissions])
        claude.verdict = verdict
        claude.isConnected = data[.permissions].isConnected
        if claude.access != before { store.write(claude.access, "access.json") }
        for setting in verdict.widened {
            set(setting.rawValue, .bool(false))
            notice("set.realClick", about: "set.realClick")
        }
        for folder in verdict.added where !old.added.contains(folder) {
            notice(
                Message("allow.fileChanged", ["folder": name(of: folder)]), about: "always-\(folder.text)",
                buttons: [
                    Notice.Button("allow.yes") { [weak self] in self?.keepAlways(folder, $0) },
                    Notice.Button("allow.remove") { [weak self] in
                        self?.closeNotice($0)
                        self?.removeAlways(folder)
                    },
                ])
        }
        for folder in old.added where !verdict.added.contains(folder) { closeNotice(about: "always-\(folder.text)") }
    }

    /// Whether the press that is being handled now may give access. Says why not.
    func isRealPress(_ refusal: String, _ code: SecurityCode = .notRealRefused) -> Bool {
        if RealInput.accepts(world.press, remoteIsAllowed: claude.isOn(.remoteInput)) { return true }
        write(.security(code, .refused, time: now))
        notice(refusal, about: refusal)
        return false
    }

    /// The user's own switch in the settings.
    func setGuarded(_ setting: GuardedSetting, _ isOn: Bool) {
        if isOn, !isRealPress("set.realClick", .accessRefused) { return }
        closeNotice(about: "set.realClick")
        claude.access[setting] = isOn
        store.write(claude.access, "access.json")
        write(.security(isOn ? .permissionGiven : .permissionTakenBack, .done, time: now))
        set(setting.rawValue, .bool(isOn))
        judgeAccess()
    }

    private func keepAlways(_ folder: ItemPath, _ id: Int) {
        guard isRealPress("allow.notReal", .accessRefused) else { return }
        closeNotice(id)
        rememberAlways(folder)
        judgeAccess()
    }

    private func rememberAlways(_ folder: ItemPath) {
        claude.access.always.insert(folder.absolute)
        store.write(claude.access, "access.json")
        write(.security(.permissionGiven, .done, time: now))
    }

    func removeAlways(_ folder: ItemPath) {
        change(.permissions) { document, _ in document.removeAlways(folder) }
        write(.security(.permissionTakenBack, .done, time: now))
    }

    // MARK: The list (US-18)

    /// Reads the session files, off the main thread.
    func refreshSessions() {
        let reader = world.sessions
        let check = callerCheck
        // First the watching, then the reading, so that nothing falls in between.
        claude.watcher?.watch([world.sessionsPlace])
        lanes["sessions"].run {
            await offMain { reader.read(isClaude: check.isClaude) }
        } then: { [weak self] found in
            guard let self else { return }
            var book = claude.book
            book.isUnreadable = found == nil
            book.read(found ?? [], isAlive: Processes.isAlive, now: now)
            use(book)
            watchEnds()
            for tab in lower.tabs { placePending(tab) }
        }
    }

    /// Takes over a new list, and does what follows from its changes.
    func use(_ book: SessionBook) {
        let old = claude.book
        guard book != old else { return }
        claude.book = book
        // One that ended can be out of the list at once, when another process went on with it.
        for (key, session) in old.sessions where session.ended == nil && (book.sessions[key].map { $0.ended != nil } ?? true) {
            ended(key)
        }
        for tab in lower.tabs {
            guard let session = session(in: tab) else { continue }
            tab.hadSession = true
            if session.state == .turn, let before = old.sessions[session.key]?.state, before == .working || before == .asks, !isInView(tab) {
                tab.isUnseen = true
            }
            if session.state == .working, tab.isUnseen { tab.isUnseen = false }
            if tab.kind == .claude, let name = session.name.flatMap(LowerTab.cleaned), tab.sessionName != name {
                tab.sessionName = name
                windowChanged()
            }
            if let new = session.conversation, tab.conversation != new {
                remember(new, after: session.conversations.first ?? tab.conversation)
                tab.conversation = new
                windowChanged()
            }
        }
        renameQuestions()
        if book.finished != old.finished { saveSessions() }
    }

    /// A session can get its name after it asked; the open question then names it too.
    private func renameQuestions() {
        for index in notices.indices where notices[index].message.key == "allow.ask" {
            guard let key = claude.callers.keys.first(where: { notices[index].about == Self.question($0) }) else { continue }
            notices[index].message = Message("allow.ask", ["session": name(of: key), "app": app(of: key)])
        }
    }

    private static func question(_ key: ProcessKey) -> String { "ask-\(key.pid)-\(key.start)" }

    private func remember(_ conversation: String, after first: String?) {
        guard let first, first != conversation else { return }
        claude.roots[conversation] = claude.roots[first] ?? first
        saveSessions()
    }

    private func saveSessions() {
        store.write(SessionMemory(finished: claude.book.finished, roots: claude.roots), "sessions.json")
    }

    /// The process of a session is gone, and with it all that was allowed to it.
    private func ended(_ key: ProcessKey) {
        claude.gate.forget(key)
        closeNotice(about: Self.question(key))
        withdraw(plansOf: key)
        recorder?.end(process: key)
    }

    /// Follows the end of every session, and of every program that asked and has no session file.
    func watchEnds() {
        let keys = Set(claude.book.sessions.values.filter { $0.ended == nil }.map(\.key)).union(claude.callers.keys)
        for key in claude.ends.keys where !keys.contains(key) { claude.ends[key] = nil }
        for key in keys where claude.ends[key] == nil {
            claude.ends[key] = ProcessWatch(key.pid, .exit) { [weak self] in self?.processEnded(key) }
            // Its number may belong to another one by now.
            if !Processes.isAlive(key) { Task { processEnded(key) } }
        }
    }

    private func processEnded(_ key: ProcessKey) {
        guard claude.ends.removeValue(forKey: key) != nil else { return }
        if claude.callers.removeValue(forKey: key) != nil, claude.book.sessions[key].map({ $0.ended != nil }) ?? true { ended(key) }
        refreshSessions()
    }

    func session(in tab: TermTab) -> Session? {
        guard let pid = tab.process?.pid else { return nil }
        let living = claude.book.sessions.values.filter { $0.ended == nil }
        return living.first { $0.key.pid == pid } ?? living.first { Processes.above($0.key.pid).contains { $0.pid == pid } }
    }

    func tab(of session: Session) -> TermTab? {
        guard session.ended == nil else { return nil }
        let above = Set([session.key.pid] + Processes.above(session.key.pid).map(\.pid))
        return lower.tabs.first { $0.process.map { above.contains($0.pid) } == true }
    }

    /// The name of a caller that has no session file yet is that of its folder.
    func name(of key: ProcessKey) -> String {
        if case .unknown(let name)? = claude.callers[key]?.kind { return ItemName.visible(name) }
        return claude.book.sessions[key]?.title.nonEmpty ?? Processes.folder(key.pid).map(name) ?? Processes.name(key.pid) ?? "Claude"
    }

    func app(of key: ProcessKey) -> String { claude.book.sessions[key]?.app ?? Processes.appName(key.pid) ?? "" }

    func open(_ session: Session) {
        if let folder = session.folder { go(to: folder) }
        if let tab = tab(of: session) { return showLowerTab(tab, takesKeyboard: false) }
        guard session.ended == nil else { return }
        world.bringForward(session.key)
        guard !data[.permissions].isConnected, !data[.permissions].wasOffered else { return }
        change(.permissions) { $0.setOffered(now: $1) }
        notice(
            Message("sess.offer", ["session": session.title]), about: "offer",
            buttons: [
                Notice.Button("sess.offerGo") { [weak self] in
                    self?.closeNotice($0)
                    self?.askToConnect()
                }
            ])
    }

    func remove(_ session: Session) {
        var book = claude.book
        guard book.remove(session.key) else { return }
        use(book)
        sayCleared(1)
    }

    func clearFinished() {
        var book = claude.book
        let count = book.clearFinished()
        guard count > 0 else { return }
        use(book)
        sayCleared(count)
    }

    private func sayCleared(_ count: Int) { say(texts.key("sess.cleared", count), ["n": texts.number(count)]) }

    /// Items land on a row of the list.
    func drop(_ items: [ItemPath], on session: Session) {
        guard !items.isEmpty, session.ended == nil else { return }
        if isFromZip(items) { return say("zip.readOnly") }
        if let tab = tab(of: session) {
            showLowerTab(tab, takesKeyboard: false)
            place(items, in: tab)
            return
        }
        Clipboard.write(text: PathText.quoted(items))
        say(
            items.count == 1 ? "sess.copied" : "sess.copied.many",
            ["n": texts.number(items.count), "session": session.title, "app": session.app ?? ""])
    }

    // MARK: Permission (US-19)

    /// Asks the user about a session, once.
    func askAbout(_ caller: Caller) {
        let key = caller.key
        let session = claude.book.sessions[key]
        let folder = session?.folder ?? Processes.folder(key.pid)
        let start = session?.startFolder
        var buttons = [Notice.Button("allow.yes") { [weak self] in self?.allow(caller, $0, always: nil) }]
        var message = Message("allow.ask", ["session": name(of: key), "app": app(of: key)])
        if case .unknown(let process) = caller.kind {
            message = Message("allow.askUnknown", ["process": ItemName.visible(Processes.whole(key.pid) ?? process)])
        } else if let start {
            buttons.append(
                Notice.Button("allow.always", ["folder": name(of: start)]) { [weak self] in self?.allow(caller, $0, always: start) })
        }
        buttons.append(
            Notice.Button("allow.no") { [weak self] id in
                guard let self else { return }
                claude.gate.refuse(key)
                closeNotice(id)
                write(.security(.callRefused, .refused, time: now))
                say("allow.refused", ["session": name(of: key)])
            })
        notice(
            message, about: Self.question(key), buttons: buttons,
            explain: Message("allow.explain", ["folder": folder.map { ItemName.visible($0.absolute) } ?? "?"]), hasClose: false)
    }

    private func allow(_ caller: Caller, _ id: Int, always folder: ItemPath?) {
        guard isRealPress("allow.notReal") else { return }
        closeNotice(id)
        closeNotice(about: "allow.notReal")
        claude.gate.allow(caller.key)
        if let folder {
            rememberAlways(folder)
            change(.permissions) { $0.allowAlways(folder, now: $1) }
        } else {
            write(.security(.permissionGiven, .done, time: now))
        }
        say("allow.done", ["session": name(of: caller.key)])
    }

    /// Until it ends the session stays refused; Werf does not ask again.
    func takeBack(_ key: ProcessKey) {
        claude.gate.refuse(key)
        write(.security(.permissionTakenBack, .done, time: now))
        say("allow.takenBack", ["session": name(of: key)])
    }

    /// The running sessions that may look now, for the settings and the menu of a row.
    var allowedSessions: [ProcessKey] {
        guard claude.isOn(.claudeOn) else { return [] }
        return claude.gate.allowed.filter { claude.book.sessions[$0]?.ended == nil }.sorted { $0.pid < $1.pid }
    }

    // MARK: Plans (US-20)

    func plan(_ id: String) -> SessionPlan? { claude.plans.first { $0.id == id } }

    private func change(plan id: String, _ body: (inout SessionPlan) -> Void) {
        guard let index = claude.plans.firstIndex(where: { $0.id == id }) else { return }
        body(&claude.plans[index])
    }

    /// Why a session may not propose one more, or nothing.
    func planLimit(_ owner: ProcessKey) -> ToolRefusal? {
        let waiting = claude.plans.filter { $0.state == .waiting }
        if waiting.count(where: { $0.owner == owner }) >= ToolCall.mostWaitingPerSession { return ToolRefusal("ans.waitOwn") }
        return waiting.count >= ToolCall.mostWaiting ? ToolRefusal("ans.waitAll") : nil
    }

    func propose(_ plan: Plan, _ title: String, from owner: ProcessKey, _ answer: Answer) {
        var new = SessionPlan(
            id: UUID().uuidString.lowercased(), owner: owner, session: name(of: owner), title: ItemName.visible(title), plan: plan,
            steps: plan.steps.map { ItemResult($0) })
        new.waiters = [answer]
        // Old plans that are decided are only kept for `plan_result`.
        let decided = claude.plans.filter { $0.state != .waiting && $0.owner == owner }
        if decided.count > 20 { claude.plans.removeAll { $0.id == decided[0].id } }
        claude.plans.append(new)
        let id = new.id
        answer.id = id
        notice(
            Message(
                texts.key("plan.notice", plan.steps.count),
                ["session": new.session, "n": texts.number(plan.steps.count), "title": new.title]),
            about: "plan-\(id)",
            buttons: [
                Notice.Button("plan.look") { [weak self] _ in self?.look(atPlan: id) },
                Notice.Button("plan.dismiss") { [weak self] _ in self?.cancel(plan: id) },
            ], hasClose: false)
    }

    /// Shows the ghost files. It is the user's own step, so the keyboard goes to the panes.
    func look(atPlan id: String) {
        guard let one = plan(id), one.state == .waiting, mayStart() else { return }
        Task { await showGhosts(of: one) }
    }

    /// The user said no.
    func cancel(plan id: String, isSaid: Bool = true) {
        guard let one = plan(id), one.state == .waiting else { return }
        closeNotice(about: "plan-\(id)")
        decide(id, .cancelled)
        if isSaid { say("plan.cancelled", ["session": one.session]) }
    }

    func accept(plan id: String) {
        closeNotice(about: "plan-\(id)")
        decide(id, .accepted)
    }

    private func decide(_ id: String, _ state: SessionPlanState) {
        change(plan: id) { $0.state = state }
        guard let one = plan(id) else { return }
        change(plan: id) { $0.waiters = [] }
        for waiter in one.waiters { reply(one, to: waiter) }
    }

    func reply(_ plan: SessionPlan, to answer: Answer) {
        let (json, key) = plan.answer(texts)
        answer.give(json, key: key)
    }

    /// The 90 seconds are over; the plan still waits.
    func stopWaiting(_ answer: Answer) {
        guard let id = answer.id, let one = plan(id) else { return answer.refuse("ans.waiting", texts) }
        change(plan: id) { $0.waiters.removeAll { $0 === answer } }
        reply(one, to: answer)
    }

    /// A session ended, or stopped its own question: its plans go, and nothing has changed.
    func withdraw(plansOf owner: ProcessKey) {
        for one in claude.plans where one.owner == owner && one.state == .waiting { withdraw(one) }
        claude.plans.removeAll { $0.owner == owner && $0.state != .accepted }
    }

    func withdraw(_ one: SessionPlan) {
        closeNotice(about: "plan-\(one.id)")
        decide(one.id, .cancelled)
        guard ghosts?.session == one.id else { return }
        closeGhosts()
        notice("plan.withdrawn", ["session": one.session], about: "withdrawn-\(one.id)")
    }

    /// Werf ends: each session that waits is told (6.11).
    func cancelPlans() { for one in claude.plans where one.state == .waiting { cancel(plan: one.id, isSaid: false) } }

    /// What became of each step, for the session and for the list of its changes.
    func note(_ item: ItemResult, ofRun run: RunID) {
        guard let index = claude.plans.firstIndex(where: { $0.plan.id == run }),
            let step = claude.plans[index].steps.firstIndex(where: { $0.n == item.n })
        else { return }
        claude.plans[index].steps[step] = item
    }

    /// The first conversation of a session, which its changes are listed under.
    func root(_ session: Session?) -> String? {
        guard let first = session?.conversations.first ?? session?.conversation else { return nil }
        return claude.roots[first] ?? first
    }

    // MARK: Ages (5.3)

    /// Every hour of the clock: old versions and old sessions go.
    func checkAges(isForced: Bool = false) {
        let now = now
        if !isForced, let last = claude.lastAgeCheck, abs(now.timeIntervalSince(last)) < 3600 { return }
        claude.lastAgeCheck = now
        claude.nextAgeCheck?.cancel()
        claude.nextAgeCheck = Task { [weak self] in
            // It does not count the time that the Mac sleeps; the end of the sleep has its own check.
            do { try await Task.sleep(for: .seconds(3600)) } catch { return }
            self?.checkAges(isForced: true)
        }
        recorder?.expire()
        var book = claude.book
        book.forget(now: now)
        use(book)
    }
}
