import AppKit
import Observation
import WerfCore
import WerfSystem

// The lower area: terminals and Claude next to the files (US-16, US-17, SC11).

/// A line at the top of a tab, small and with at most one button.
struct QuietLine: Equatable {
    enum Kind: Equatable { case stopped, ended, cannotContinue, noFollow, otherFolder, sees, noKeep }
    var kind: Kind
    var message: Message
    var button: Message?
    /// Only one that says why nothing runs stays until something does.
    var isClosable: Bool { ![.stopped, .ended, .cannotContinue].contains(kind) }
}

/// A terminal, or Claude, in the lower area.
@Observable
final class TermTab: Identifiable {
    enum Life: Equatable { case notStarted, running, ended, cannotContinue }

    let id: String
    let kind: LowerTab.Kind
    /// Where the shell or Claude is now.
    var folder: ItemPath
    var stays: Bool
    var conversation: String?
    var life = Life.notStarted
    /// The program in front of the shell.
    var program: String?
    /// The lines that the user did not close yet, the newest last.
    var lines: [QuietLine] = []
    var isDropTarget = false

    @ObservationIgnored var process: TerminalProcess?
    @ObservationIgnored var channel: FollowChannel?
    @ObservationIgnored var screen: TerminalScreen?
    /// Counts up with every use, for "the tab that was used last".
    @ObservationIgnored var lastUse = 0
    /// Claude Code wrote a session file or sent a report from this process.
    @ObservationIgnored var hadSession = false
    @ObservationIgnored var wasContinued = false
    /// The folder of which the user closed the offer of a new session.
    @ObservationIgnored var closedOffer: ItemPath?
    /// Paths for the first empty prompt, and until when they wait.
    @ObservationIgnored var pending: (paths: [ItemPath], until: Date)?
    /// macOS tells when the program of this tab starts another one.
    @ObservationIgnored var watch: ProcessWatch?
    @ObservationIgnored var look: Task<Void, Never>?

    init(_ tab: LowerTab) {
        id = tab.id
        kind = tab.kind
        folder = tab.folder
        stays = tab.stays
        conversation = tab.conversation
    }

    var saved: LowerTab { LowerTab(id: id, kind: kind, folder: folder, stays: stays, conversation: conversation) }
    var isLive: Bool { life == .running }

    /// The line that is shown now.
    var line: QuietLine? {
        switch life {
        case .notStarted where kind == .claude: QuietLine(kind: .stopped, message: Message("low.stopped"), button: Message("low.continue"))
        case .ended where kind == .claude: QuietLine(kind: .ended, message: Message("low.ended"), button: Message("low.continue"))
        case .cannotContinue:
            QuietLine(
                kind: .cannotContinue, message: Message("low.cannotContinue"),
                button: Message("low.newSession", ["folder": ItemName.visible(folder.name)]))
        default: lines.last
        }
    }

    func say(_ line: QuietLine) {
        lines.removeAll { $0.kind == line.kind }
        lines.append(line)
    }
}

@Observable
final class LowerHalf {
    var tabs: [TermTab] = []
    var front = 0
    init(_ tabs: [TermTab] = [], front: Int = 0) {
        self.tabs = tabs
        self.front = tabs.indices.contains(front) ? front : 0
    }
    var tab: TermTab? { tabs.indices.contains(front) ? tabs[front] : nil }
}

@Observable
final class LowerModel {
    /// The sizes; the tabs are in `halves`.
    var area = LowerArea()
    var halves = [LowerHalf()]
    var activeHalf = 0
    @ObservationIgnored var uses = 0
    /// The folder of the active pane that the terminals know.
    @ObservationIgnored var followed: ItemPath?

    var tabs: [TermTab] { halves.flatMap(\.tabs) }
    var half: LowerHalf { halves[min(activeHalf, halves.count - 1)] }

    func place(of tab: TermTab) -> (half: Int, index: Int)? {
        for (half, one) in halves.enumerated() { if let index = one.tabs.firstIndex(where: { $0 === tab }) { return (half, index) } }
        return nil
    }

    func read(_ document: DataDocument) {
        area.read(document)
        halves = area.halves.map { LowerHalf($0.tabs.map(TermTab.init), front: $0.front) }
    }

    var saved: LowerArea {
        var saved = area
        saved.halves = halves.map { .init(tabs: $0.tabs.map(\.saved), front: $0.front) }
        return saved
    }
}

extension Area {
    var half: Int? { self == .lowerLeft ? 0 : self == .lowerRight ? 1 : nil }
    init(half: Int) { self = half == 0 ? .lowerLeft : .lowerRight }
}

extension AppModel {
    // MARK: Showing the area

    /// The tab that has the keyboard, when that is in the lower area.
    var lowerTabInHand: TermTab? {
        guard let half = area.half, lower.area.isShown, lower.halves.indices.contains(half) else { return nil }
        return lower.halves[half].tab
    }

    func toggleLower() {
        if lower.area.isShown {
            lower.area.isShown = false
            leaveLower()
            windowChanged()
        } else {
            showLower()
            takeLower(lower.activeHalf)
        }
    }

    /// Shows the area. Terminals get their shell now; without a tab there comes one.
    func showLower() {
        lower.area.isShown = true
        useFirstTabs()
        if lower.tabs.isEmpty { newTerminal(takesKeyboard: false) }
        startShells()
        windowChanged()
    }

    /// The very first time: a terminal at the left, and the preview and the facts at the right (WRF-R63).
    private func useFirstTabs() {
        guard !lower.area.wasUsed else { return }
        lower.area.wasUsed = true
        guard lower.tabs.isEmpty else { return }
        lower.halves = LowerArea.first(terminalIn: folderForTab).map { LowerHalf($0.tabs.map(TermTab.init), front: $0.front) }
        lower.activeHalf = 0
        noteUse(lower.halves[0].tab)
    }

    /// A new tab with the preview or the facts.
    func openLowerTab(_ kind: LowerTab.Kind, takesKeyboard: Bool) {
        if !lower.area.isShown { showLower() }
        // The first opening may have brought one already.
        if !takesKeyboard, let there = lower.tabs.first(where: { $0.kind == kind }) { return showLowerTab(there, takesKeyboard: false) }
        add(TermTab(LowerTab(kind: kind)), takesKeyboard: takesKeyboard)
    }

    private func leaveLower() { if area.half != nil { area = Area(active) } }

    /// The keyboard goes to a half.
    func takeLower(_ half: Int) {
        guard lower.halves.indices.contains(half) else { return }
        if bar != nil { closeBar() }
        lower.activeHalf = half
        area = Area(half: half)
        // Without a program the first control has the keyboard.
        hand = 0
        showsHand = lower.halves[half].tab?.kind.hasProgram == false
        noteUse(lower.halves[half].tab)
    }

    private func noteUse(_ tab: TermTab?) {
        lower.uses += 1
        tab?.lastUse = lower.uses
    }

    /// The folder for a new tab: that of the active pane, and Home when that is the Trash or gone.
    var folderForTab: ItemPath { tab.isTrash || isOnMissingDisk(tab.holder) ? home : tab.holder }

    // MARK: New tabs

    func newTerminal(in folder: ItemPath? = nil, takesKeyboard: Bool = true) {
        let tab = TermTab(LowerTab(kind: .terminal, folder: folder ?? folderForTab))
        add(tab, takesKeyboard: takesKeyboard)
    }

    private func add(_ tab: TermTab, takesKeyboard: Bool) {
        let half = lower.half
        half.tabs.insert(tab, at: half.tabs.isEmpty ? 0 : half.front + 1)
        half.front = half.tabs.firstIndex { $0 === tab }!
        noteUse(tab)
        lower.area.isShown = true
        lower.area.wasUsed = true
        startShells()
        if takesKeyboard { takeLower(min(lower.activeHalf, lower.halves.count - 1)) }
        windowChanged()
    }

    /// Terminals that came back from the last time have no shell yet.
    func startShells() {
        guard lower.area.isShown else { return }
        for tab in lower.tabs where tab.kind == .terminal && tab.life == .notStarted { startShell(tab) }
    }

    var shellName: String { (world.shell as NSString).lastPathComponent }

    private func startShell(_ tab: TermTab) {
        var environment = world.environment
        if Following.shells.contains(shellName) {
            let place = world.stateFolder.appending(path: "follow")
            try? FileManager.default.createDirectory(at: place, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            tab.channel = try? FollowChannel(place.appending(path: tab.id).path)
            environment["ZDOTDIR"] = world.resources.appending(path: "zsh").path
            environment["WERF_USER_ZDOTDIR"] = ProcessInfo.processInfo.environment["ZDOTDIR"]
            environment["WERF_FOLLOW"] = tab.channel?.path
        } else {
            tab.say(QuietLine(kind: .noFollow, message: Message("low.noFollow", ["shell": shellName])))
        }
        run([world.shell, "-l"], environment, in: tab)
    }

    /// Starts a program in a tab, through the helper, which leaves Werf's own access behind (A3).
    private func run(_ words: [String], _ environment: [String: String], in tab: TermTab) {
        let screen = tab.screen ?? TerminalScreen(lines: preferences.terminalLines, font: Theme.terminal)
        screen.owner = tab
        screen.app = self
        tab.screen = screen
        let access = claude.isOn(.terminalAccess) ? ["--access"] : []
        let (helper, folder, home) = (world.helper, tab.folder.absolute, home.absolute)
        let feed = ScreenFeed(screen)
        tab.life = .running
        Task { [weak self, weak tab] in
            // A folder that went away meanwhile must not keep the shell from starting.
            let start = await offMain { FileManager.default.fileExists(atPath: folder) ? folder : home }
            guard let self, let tab, lower.place(of: tab) != nil else { return }
            let size = screen.getTerminal()
            do {
                tab.process = try TerminalProcess(
                    helper, ["shell"] + access + words, environment: environment, folder: start, columns: size.cols, rows: size.rows,
                    isShell: tab.kind == .terminal
                ) { data, readsKeys in
                    feed.show(data, readsKeys)
                } ended: { [weak self, weak tab] code in
                    Task { @MainActor in if let tab { self?.ended(tab, code) } }
                }
            } catch {
                tab.life = .ended
                notice("msg.itemFailed", ["name": words[0], "reason": texts["reason.gone"]])
            }
            // The window can have changed while the program started.
            let now = screen.getTerminal()
            if (now.cols, now.rows) != (size.cols, size.rows) { tab.process?.resize(columns: now.cols, rows: now.rows) }
            linkDesk?.use(callerCheck)
            watchProgram(of: tab)
        }
    }

    private func ended(_ tab: TermTab, _ code: Int32) {
        tab.process = nil
        tab.watch = nil
        tab.channel = nil
        tab.program = nil
        linkDesk?.use(callerCheck)
        if isEnding { return }
        guard tab.kind == .claude else { return remove(tab) }
        // Claude Code that knows no such conversation ends at once, before it has a session.
        tab.life = code != 0 && !tab.hadSession && tab.wasContinued ? .cannotContinue : .ended
        if let pending = tab.pending {
            tab.pending = nil
            copyInstead(pending.paths, .copiedUnsure, name(of: tab))
        }
        refreshSessions()
    }

    // MARK: Claude in a tab (US-17)

    func newClaude(in folder: ItemPath? = nil, pending: [ItemPath] = []) {
        let folder = folder ?? folderForTab
        Task {
            guard let program = await world.claude() else { return notice("low.noClaudeCode", about: "claude") }
            let tab = TermTab(LowerTab(kind: .claude, folder: folder))
            if !pending.isEmpty {
                tab.pending = (pending, now.addingTimeInterval(30))
                Task { [weak tab] in
                    try? await Task.sleep(for: .seconds(30.1))
                    if let tab { placePending(tab) }
                }
            }
            add(tab, takesKeyboard: true)
            startClaude(tab, program, continues: false)
        }
    }

    /// The button of a tab that stopped: the same conversation goes on (WRF-R88).
    func continueClaude(_ tab: TermTab) {
        guard tab.kind == .claude, !tab.isLive else { return }
        Task {
            guard let program = await world.claude() else { return notice("low.noClaudeCode", about: "claude") }
            guard !tab.isLive else { return }
            startClaude(tab, program, continues: true)
        }
    }

    private func startClaude(_ tab: TermTab, _ program: String, continues: Bool) {
        let conversation = tab.conversation ?? UUID().uuidString.lowercased()
        let isOld = continues && tab.conversation != nil
        tab.conversation = conversation
        tab.wasContinued = isOld
        tab.hadSession = false
        tab.lines = []
        let plugin = world.resources.appending(path: "claude/werf").path
        let words = ["exec", PathText.quoted(program), isOld ? "--resume" : "--session-id", conversation, "--plugin-dir", PathText.quoted(plugin)]
        run([world.shell, "-l", "-i", "-c", words.joined(separator: " ")], world.environment, in: tab)
        offerSession(tab)
        windowChanged()
    }

    /// The Claude tab that the command is about: the one with the keyboard, else the front one.
    var claudeTab: TermTab? {
        if let tab = lowerTabInHand { return tab.kind == .claude ? tab : nil }
        guard lower.area.isShown else { return nil }
        return ([lower.half] + lower.halves).compactMap(\.tab).first { $0.kind == .claude }
    }

    func name(of tab: TermTab) -> String { session(in: tab)?.title.nonEmpty ?? name(of: tab.folder) }

    func title(of tab: TermTab) -> String {
        if !tab.kind.hasProgram { return texts[tab.kind == .preview ? "look.tab" : "info.tab"] }
        if tab.kind == .claude { return texts["low.claudeTab", ["folder": name(of: tab.folder)]] }
        return tab.program ?? name(of: tab.folder)
    }

    /// What Claude does in a tab; nothing when none runs there.
    func state(of tab: TermTab) -> SessionState? {
        guard tab.kind == .claude, tab.isLive else { return nil }
        return session(in: tab)?.state ?? .unknown
    }

    // MARK: The quiet line

    /// Offers a session in the folder of the active pane, when Claude works in another one.
    private func offerSession(_ tab: TermTab) {
        let folder = self.tab.holder
        guard tab.kind == .claude, tab.isLive else { return }
        if folder == tab.folder || self.tab.isTrash || self.tab.realHolder == tab.folder {
            tab.lines.removeAll { $0.kind == .otherFolder }
            tab.closedOffer = nil
        } else if tab.closedOffer != folder {
            tab.say(
                QuietLine(
                    kind: .otherFolder, message: Message("low.otherFolder", ["folder": name(of: tab.folder)]),
                    button: Message("low.newSession", ["folder": name(of: folder)])))
        }
    }

    func pressQuietLine(_ tab: TermTab) {
        switch tab.line?.kind {
        case .stopped, .ended: continueClaude(tab)
        case .cannotContinue: newClaude(in: tab.folder)
        case .otherFolder: newClaude()
        default: break
        }
    }

    func closeQuietLine(_ tab: TermTab) {
        guard let line = tab.line, line.isClosable else { return }
        if line.kind == .otherFolder { tab.closedOffer = self.tab.holder }
        tab.lines.removeAll { $0.kind == line.kind }
    }

    // MARK: Following (4.8)

    /// The active pane shows another folder now. Only that moment moves a terminal.
    func activeFolderChanged() {
        let folder = tab.holder
        defer { lower.followed = folder }
        guard isReady, let old = lower.followed, old != folder else { return }
        for one in lower.tabs {
            offerSession(one)
            if let target = Following.target(folder, isTrash: tab.isTrash, tab: one.saved, shell: shellName) { one.channel?.send(target) }
        }
    }

    func toggleStay(_ tab: TermTab) {
        guard tab.kind == .terminal else { return }
        tab.stays.toggle()
        // A folder that waits for the prompt is not for a tab that stays.
        if tab.stays { tab.channel?.forget() }
        windowChanged()
    }

    // MARK: Halves and tabs

    func splitLower() {
        guard lower.halves.count == 1 else { return }
        if !lower.area.isShown { showLower() }
        lower.halves.append(LowerHalf())
        lower.activeHalf = 1
        newTerminal()
    }

    /// The tabs of a half go to the other one, so nothing stops.
    func closeHalf(_ half: Int) {
        guard lower.halves.count == 2, lower.halves.indices.contains(half) else { return }
        let going = lower.halves[half]
        let staying = lower.halves[1 - half]
        let front = going.tab ?? staying.tab
        staying.tabs = half == 0 ? going.tabs + staying.tabs : staying.tabs + going.tabs
        staying.front = staying.tabs.firstIndex { $0 === front } ?? 0
        lower.halves = [staying]
        lower.activeHalf = 0
        if area.half != nil { area = .lowerLeft }
        windowChanged()
    }

    func showLowerTab(_ tab: TermTab, takesKeyboard: Bool) {
        guard let place = lower.place(of: tab) else { return }
        lower.halves[place.half].front = place.index
        lower.area.isShown = true
        startShells()
        if takesKeyboard { takeLower(place.half) }
        windowChanged()
    }

    func nextLowerTab(_ distance: Int) {
        guard let half = area.half, lower.halves.indices.contains(half) else { return }
        let count = lower.halves[half].tabs.count
        guard count > 1 else { return }
        lower.halves[half].front = (lower.halves[half].front + distance + count) % count
        takeLower(half)
        windowChanged()
    }

    /// What still runs in a tab, as it is now, in the words of the question about it.
    func running(in tab: TermTab) -> SessionState? {
        guard let state = state(of: tab) else { return nil }
        return state == .turn || state == .finished ? nil : state == .asks ? .asks : .working
    }

    /// D9 comes first when something runs in it.
    func closeLowerTab(_ tab: TermTab) {
        refreshProgram(tab)
        let title: (key: String, values: [String: String])
        var body = "low.end.body"
        if let program = tab.program {
            title = ("low.end.title", ["program": program])
        } else if let state = running(in: tab) {
            title = (state == .asks ? "low.end.titleAsks" : "low.end.titleClaude", ["session": name(of: tab)])
            body = "low.end.bodyClaude"
        } else {
            return end(tab)
        }
        ask(
            Question(title: texts[title.key, title.values], titleKey: title.key, lines: [(body, texts[body])], go: "low.end.go"),
            then: { [weak self] in self?.end(tab) })
    }

    private func end(_ tab: TermTab) {
        hangUp([tab])
        remove(tab)
    }

    /// As when the window of a terminal closes. What does not end within 5 seconds is stopped.
    @discardableResult
    func hangUp(_ tabs: [TermTab]) -> Task<Void, Never> {
        let processes = tabs.compactMap(\.process)
        for process in processes { process.hangUp() }
        return Task {
            let end = ContinuousClock.now + .seconds(5)
            while processes.contains(where: \.isRunning), ContinuousClock.now < end { try? await Task.sleep(for: .milliseconds(50)) }
            for process in processes { process.end() }
        }
    }

    private func remove(_ tab: TermTab) {
        guard let place = lower.place(of: tab) else { return }
        let half = lower.halves[place.half]
        half.tabs.remove(at: place.index)
        if place.index < half.front || half.front == half.tabs.count { half.front = max(half.front - 1, 0) }
        if half.tabs.isEmpty, lower.halves.count == 2 {
            lower.halves.remove(at: place.half)
            lower.activeHalf = 0
            if area.half != nil { area = .lowerLeft }
        }
        if lower.tabs.isEmpty {
            lower.area.isShown = false
            leaveLower()
        }
        windowChanged()
    }

    // MARK: Paths at a prompt (6.7)

    /// Items land on a tab. Only text is placed, and nothing is sent.
    func drop(_ items: [ItemPath], on tab: TermTab) {
        guard !items.isEmpty, tab.isLive else { return }
        if isFromZip(items) { return say("zip.readOnly") }
        place(items, in: tab)
    }

    @discardableResult
    func place(_ items: [ItemPath], in tab: TermTab) -> Bool {
        refreshProgram(tab)
        guard let process = tab.process, let screen = tab.screen else { return false }
        let marksPaste = screen.getTerminal().bracketedPasteMode
        let placement =
            tab.kind == .claude
            ? Placement.atClaude(items, state: state(of: tab) ?? .unknown, marksPaste: marksPaste)
            : Placement.atShell(items, program: tab.program)
        guard placement == .place else {
            copyInstead(items, placement, name(of: tab))
            return false
        }
        let text = PathText.quoted(items)
        process.write(Data((marksPaste ? PathText.markedPaste(text) : text).utf8))
        return true
    }

    func copyInstead(_ items: [ItemPath], _ placement: Placement, _ session: String) {
        Clipboard.write(text: PathText.quoted(items))
        if let message = placement.message(texts, count: items.count, session: session) { notice(message, about: "placed") }
    }

    /// "Send to Claude": the tab that was used last gets the paths (S9).
    func sendToClaude(_ items: [ItemPath]) {
        guard !items.isEmpty else { return }
        guard let tab = lower.tabs.filter({ $0.kind == .claude && $0.isLive }).max(by: { $0.lastUse < $1.lastUse }) else {
            let folder = folderForTab
            return notice(
                Message("boat.noClaude", ["folder": name(of: folder)]), about: "noClaude",
                buttons: [
                    Notice.Button("boat.openClaude") { [weak self] notice in
                        self?.closeNotice(notice)
                        self?.newClaude(in: folder, pending: items)
                    }
                ])
        }
        send(items, to: tab)
    }

    private func send(_ items: [ItemPath], to tab: TermTab) {
        showLowerTab(tab, takesKeyboard: false)
        if place(items, in: tab) { sent(items, tab) }
    }

    private func sent(_ items: [ItemPath], _ tab: TermTab) {
        say(texts.key("boat.sent", items.count), ["n": texts.number(items.count), "session": name(of: tab)])
    }

    /// Paths that wait for the prompt of a tab that just started.
    func placePending(_ tab: TermTab) {
        guard let pending = tab.pending else { return }
        let state = state(of: tab) ?? .unknown
        let isReady = state == .turn && tab.screen?.getTerminal().bracketedPasteMode == true
        guard isReady || state == .asks || now >= pending.until else { return }
        tab.pending = nil
        if place(pending.paths, in: tab) { sent(pending.paths, tab) }
    }

    // MARK: Looking at the programs

    func refreshProgram(_ tab: TermTab) {
        guard let process = tab.process else {
            if tab.program != nil { tab.program = nil }
            return
        }
        if tab.kind == .terminal {
            let program = process.front.flatMap(Processes.name)
            if tab.program != program { tab.program = program }
        }
        // Before the helper became the shell there is nothing to see.
        if let folder = Processes.folder(process.pid), folder != tab.folder, folder != tab.folder.withoutPrivate {
            tab.folder = folder
            windowChanged()
        }
    }

    /// Something may have changed in the program of a tab: it wrote something, or it started another program.
    /// Several signs close together are one look, a moment after the last change can be seen.
    func programChanged(_ tab: TermTab) {
        guard tab.look == nil else { return }
        tab.look = Task { [weak self, weak tab] in
            try? await Task.sleep(for: .milliseconds(200))
            guard let self, let tab else { return }
            tab.look = nil
            refreshProgram(tab)
            placePending(tab)
        }
    }

    /// The shell of a tab starts a program without writing a word, so macOS tells it.
    private func watchProgram(of tab: TermTab) {
        tab.watch = tab.process.map { process in
            ProcessWatch(process.pid, [.fork, .exec]) { [weak self, weak tab] in if let tab { self?.programChanged(tab) } }
        }
        programChanged(tab)
    }
}

extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}

/// Brings what a program writes to its screen. The program waits while the screen is busy.
nonisolated final class ScreenFeed: @unchecked Sendable {
    // Only used on the main thread.
    private weak var screen: TerminalScreen?

    init(_ screen: TerminalScreen) { self.screen = screen }

    func show(_ data: Data, _ readsKeys: Bool) {
        DispatchQueue.main.sync {
            MainActor.assumeIsolated {
                guard let screen else { return }
                screen.feed(ArraySlice(data), mayAnswer: readsKeys)
                if let tab = screen.owner { screen.app?.programChanged(tab) }
            }
        }
    }
}
