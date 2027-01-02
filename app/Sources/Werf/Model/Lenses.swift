import AppKit
import WerfCore
import WerfSystem

// The lenses, what git says, and the marks of what changed (US-39, US-40, US-41). They change only how the
// rows are drawn: the order, the selection and the place in the list stay.

/// The lens that is on. One that is held goes with its key or button; one from a menu stays.
struct LensState: Equatable {
    var name: Lens?
    var stays = false
}

/// The marks in one list. The date of a visit is on Werf's clock; the moving mark counts real seconds.
struct TabMarks: Equatable {
    var visit = VisitMarks()
    var since: Date?
    /// The items that change now, and until when that is shown, in seconds since the Mac started.
    var now: [String: TimeInterval] = [:]
    var byClaude = false

    var isEmpty: Bool { since == nil && now.isEmpty }

    /// How strong the dot of an item is, from 0 to 1.
    func strength(_ name: String, at date: Date, reducesMotion: Bool) -> Double {
        guard let since, visit.names.contains(name) else { return 0 }
        return VisitMarks.strength(after: max(date.timeIntervalSince(since), 0), reducesMotion: reducesMotion)
    }

    func isChanging(_ name: String) -> Bool { now[name].map { Self.clock < $0 } ?? false }

    static var clock: TimeInterval { ProcessInfo.processInfo.systemUptime }
}

/// What one lens or mark says about one row, for the drawing, for VoiceOver and for the tests.
struct RowFacts {
    var bar: Double?
    var isCounting = false
    var age: String?
    /// How far the row fades with its age, from 0 to 1.
    var fading = 0.0
    var git: GitWord?
}

extension AppModel {
    // MARK: Lenses

    /// Whether the active pane can show a lens at all (US-40/AC14).
    var lensHasList: Bool { tab.view == .list }

    /// A key or a button goes down.
    func hold(_ name: Lens) { use(LensState(name: name, stays: false)) }

    /// It is let go. A lens that stays on is not touched by that.
    func letGo(_ name: Lens? = nil) {
        guard lens.name != nil, !lens.stays, name == nil || name == lens.name else { return }
        use(LensState())
    }

    /// From the menu or the one bar: on until it is picked again.
    func toggleLens(_ name: Lens) { use(lens == LensState(name: name, stays: true) ? LensState() : LensState(name: name, stays: true)) }

    func closeLens() { use(LensState()) }

    private func use(_ new: LensState) {
        guard new != lens else { return }
        let old = lens
        lens = new
        if [old.name, new.name].contains(.size) { for tab in frontTabs { countSizes(tab, onlyNew: true) } }
        if [old.name, new.name].contains(.git) { for tab in frontTabs { gitChanged(tab) } }
    }

    /// The keys count by their place on the keyboard, so every layout has them (NAVIGATION 7).
    private static let lensKeys: [UInt16: Lens] = [18: .size, 19: .age, 20: .git]

    /// Option-1 to Option-3 while a pane has the keyboard. Answers whether the key was one of them.
    func takeLens(_ event: NSEvent) -> Bool {
        guard let name = Self.lensKeys[event.keyCode], event.modifierFlags.intersection([.option, .command, .control, .shift]) == .option,
            area.half == nil, area != .panel
        else { return false }
        if !event.isARepeat { hold(name) }
        return true
    }

    /// A key went up, or Option did.
    func releaseLens(_ event: NSEvent) {
        guard lens.name != nil, !lens.stays else { return }
        if event.type == .keyUp, let name = Self.lensKeys[event.keyCode] { letGo(name) }
        if event.type == .flagsChanged, !event.modifierFlags.contains(.option), !lensIsPressed { letGo() }
    }

    /// The largest item of a list, against which the others are measured.
    func largest(_ tab: TabModel) -> Int64 {
        tab.rows.reduce(0) { max($0, ($1.kind == .folder ? tab.sizes[$1.id] : $1.size) ?? 0) }
    }

    /// Only a list has lenses. `largest` is the size that a whole bar stands for.
    func facts(_ entry: FolderEntry, in tab: TabModel, largest: Int64) -> RowFacts {
        var facts = RowFacts()
        guard tab.view == .list else { return facts }
        switch lens.name {
        case .size:
            let size = entry.kind == .folder ? tab.sizes[entry.id] : entry.size
            facts.isCounting = size == nil && tab.counting.contains(entry.id)
            facts.bar = LensRule.bar(size, largest: largest)
        case .age:
            guard let changed = entry.changed else { break }
            let days = LensRule.days(changed, now: now, zone: world.timeZone)
            let age = LensRule.age(days)
            facts.age = texts[age.key, ["n": texts.number(age.count)]]
            facts.fading = LensRule.fading(days)
        case .git: facts.git = gitWord(entry, in: tab)
        case nil: break
        }
        return facts
    }

    /// How strong a row of this age is drawn, so that its text still has a contrast of 4.5 (US-40/AC13).
    func strength(fading: Double, on back: ThemeColor? = nil) -> Double {
        let theme = ThemeStore.shared.values
        let window = theme.window
        let least = theme.text.leastStrength(on: (back ?? window).over(window), contrast: ThemeValues.least + 0.05)
        return 1 - (1 - least) * fading
    }

    // MARK: Git (US-39)

    func gitWord(_ entry: FolderEntry, in tab: TabModel) -> GitWord? { tab.git?.word(entry.name) }

    /// Only while someone looks at it (US-39/AC13).
    private func wantsGit(_ tab: TabModel) -> Bool {
        tab.view == .list && tab.zip == nil && !tab.isTrash && !tab.isFlat && tab.state == .ready && (tab.columns.contains(.git) || lens.name == .git)
            && frontTabs.contains { $0 === tab }
    }

    /// Whether one of these is a cloud drive itself or lies in one.
    private func isDriveOrInside(_ folders: [ItemPath]) -> Bool {
        clouds.contains { drive in folders.contains { $0.isSameOrInside(drive.folder) } }
    }

    /// Asks git again. With `folders` only when something happened in the folder or in the repository.
    func gitChanged(_ tab: TabModel, _ folders: [String]? = nil) {
        guard wantsGit(tab) else {
            if tab.git != nil { tab.git = nil }
            if tab.gitSilence != nil { tab.gitSilence = nil }
            tab.repository = nil
            return
        }
        let (folder, real) = (tab.folder, tab.real)
        if let folders {
            let places = [real.absolute, tab.repository].compactMap(\.self)
            guard folders.contains(where: { folder in places.contains { folder == $0 || folder.hasPrefix($0 + "/") } }) else { return }
        }
        if isDriveOrInside([folder, real]) {
            tab.git = nil
            tab.gitSilence = .cloud
            return
        }
        guard asked.mayTouch(folder), asked.mayTouch(real), !isOnMissingDisk(folder) else { return }
        let world = world
        lanes["git \(tab.id)"].run { [weak self, weak tab] () -> (ItemPath, Result<GitStatus, GitSilence>)? in
            // What comes close together is one question.
            if let rest = tab?.gitRests { try? await Task.sleep(until: rest) }
            // Right after the start the cloud drives may not be known yet, and git is never asked in one.
            while self?.lanes.areBusy(["clouds"]) == true { try? await Task.sleep(for: .milliseconds(10)) }
            guard let self, let tab, wantsGit(tab) else { return nil }
            let place = tab.real
            if isDriveOrInside([tab.folder, place]) { return (place, .failure(.cloud)) }
            let start = ContinuousClock.now
            let answer = await world.gitStatus(of: place)
            tab.gitRests = .now + min(max(ContinuousClock.now - start, .milliseconds(300)), .seconds(2))
            return (place, answer)
        } then: { [weak self, weak tab] answer in
            guard let self, let tab, let (place, status) = answer, tab.real == place, wantsGit(tab) else { return }
            use(status, in: tab)
        }
    }

    private func use(_ answer: Result<GitStatus, GitSilence>, in tab: TabModel) {
        switch answer {
        case .success(let status):
            if tab.git != status { tab.git = status }
            if tab.gitSilence != nil { tab.gitSilence = nil }
            if tab.repository != status.repository {
                tab.repository = status.repository
                watch()
            }
        case .failure(let why):
            let isNews = tab.gitSilence != why
            tab.git = nil
            tab.gitSilence = why
            if isNews, why == .slow || why == .failed { write(LogLine(time: now, kind: "git", result: .failed)) }
            if why == .missing, !saidGitIsMissing {
                saidGitIsMissing = true
                write(LogLine(time: now, kind: "git", result: .failed))
                say(Message(why.textKey))
            }
        }
    }

    /// The line at the bottom about git: the branch and what was deleted, or why there is nothing.
    var gitLine: [Message] {
        let tab = tab
        guard wantsGit(tab) else { return [] }
        if let git = tab.git {
            let branch = git.branch.map { Message("git.branch", ["name": ItemName.visible($0)]) } ?? Message("git.noBranch")
            return [branch] + (git.deleted > 0 ? [Message("git.deleted", ["n": texts.number(git.deleted)])] : [])
        }
        return tab.gitSilence.map { [Message($0.textKey)] } ?? []
    }

    // MARK: Marks (US-41)

    /// The user looks away from a folder: from now on changes in it are news.
    func leave(_ tab: TabModel) {
        guard let folder = tab.lastShown, folder != .trashList, tab.zip == nil else { return }
        if tab.marks != TabMarks() { tab.marks = TabMarks() }
        change(.folders) { FolderMemory.look(folder, in: &$0, now: $1) }
    }

    /// Compares a list with the last visit when it opens, and with the list before when something changed.
    func noteChanges(_ entries: [FolderEntry], in tab: TabModel, isNew: Bool, _ memory: FolderMemory) {
        guard preferences.changeMarks, !tab.isTrash, tab.zip == nil else {
            if tab.marks != TabMarks() { tab.marks = TabMarks() }
            return
        }
        if isNew || tab.isBack {
            let memory = isNew ? memory : FolderMemory(data[.folders], tab.folder)
            tab.isBack = false
            var marks = TabMarks()
            // The other pane has the same folder in view, so it has the same marks (AC15).
            if let twin = twin(of: tab), !twin.marks.isEmpty || twin.wasSeen {
                marks = twin.marks
            } else {
                marks.visit = VisitMarks(
                    entries.filter { window.showsHidden || !$0.isHidden }, since: memory.lastVisit, own: memory.own, now: now)
                if !marks.visit.names.isEmpty || marks.visit.count != nil { marks.since = now }
            }
            tab.wasSeen = true
            if tab.marks != marks { tab.marks = marks }
        } else {
            let old = Dictionary(tab.entries.map { ($0.name, $0) }) { first, _ in first }
            // A list that was empty until now was only not read yet.
            let changed = entries.filter { entry in
                guard let before = old[entry.name] else { return true }
                return before.changed != entry.changed || entry.kind != .folder && before.size != entry.size
            }.map(\.name)
            markNow(changed, in: tab)
        }
        followMarks()
    }

    private func twin(of tab: TabModel) -> TabModel? {
        frontTabs.first { $0 !== tab && $0.state == .ready && $0.real == tab.real && $0.zip == nil && !$0.showsFlat }
    }

    /// Something happened below these folders of a list.
    func changedBelow(_ tab: TabModel, _ names: Set<String>) {
        guard preferences.changeMarks else { return }
        // Git works in its own folder all the time.
        markNow(names.filter { $0 != ".git" && tab.folders.contains($0) }, in: tab)
        followMarks()
    }

    private func markNow(_ names: some Collection<String>, in tab: TabModel) {
        guard !names.isEmpty else { return }
        let end = TabMarks.clock + Self.markLasts
        let real = tab.real
        let own = ownTargets.values.flatMap(\.self)
        for name in names {
            // What Werf does itself is no news.
            let path = real.appending(name).withoutPrivate
            if !own.isEmpty, own.contains(where: { $0.isSameOrInside(path) || path.isInside($0) }) { continue }
            tab.marks.now[name] = end
        }
        let byClaude = claudeWorks(in: tab)
        if tab.marks.byClaude != byClaude { tab.marks.byClaude = byClaude }
        holdChanging(tab)
    }

    private static let markLasts = 2.0

    /// A session works in this folder or in one around it. Home says nothing: every session is below it (AC10).
    private func claudeWorks(in tab: TabModel) -> Bool {
        let home = home.withoutPrivate
        let places = [tab.folder.withoutPrivate, tab.real.withoutPrivate]
        return claude.book.sessions.values.contains { session in
            guard session.state == .working, session.ended == nil, let folder = session.folder?.withoutPrivate, folder != home else { return false }
            return places.contains { $0.isSameOrInside(folder) }
        }
    }

    /// A file that stays open tells the events of macOS nothing before it is closed, so the file itself is
    /// watched while its mark is there. Nothing is read, and nothing is downloaded.
    private func holdChanging(_ tab: TabModel) {
        guard changingFiles.count < Self.mostHeld else { return }
        for (name, _) in tab.marks.now.prefix(Self.mostHeld) {
            let place = tab.real.appending(name).absolute
            guard changingFiles[place] == nil, !tab.folders.contains(name), asked.mayTouch(tab.real) else { continue }
            let file = Darwin.open(place, O_EVTONLY | O_NONBLOCK | O_NOFOLLOW)
            guard file >= 0 else { continue }
            let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: file, eventMask: [.write, .extend], queue: .main)
            source.setEventHandler { [weak self, weak tab] in
                guard let self, let tab, tab.marks.now[name] != nil else { return }
                tab.marks.now[name] = TabMarks.clock + Self.markLasts
            }
            source.setCancelHandler { close(file) }
            source.resume()
            changingFiles[place] = source
        }
    }

    private static let mostHeld = 32

    /// Takes the marks away when their time is over. Nothing runs while there are none.
    private func followMarks() {
        guard marksTask == nil, shownFolders.contains(where: { !$0.marks.isEmpty }) else { return }
        marksTask = Task { [weak self] in
            while let self {
                let now = now
                for tab in allTabs.flatMap(\.columnTabs) where !tab.marks.isEmpty {
                    if let since = tab.marks.since, now.timeIntervalSince(since) >= VisitMarks.seconds {
                        (tab.marks.since, tab.marks.visit) = (nil, VisitMarks())
                    }
                    let ended = tab.marks.now.filter { $0.value <= TabMarks.clock }.map(\.key)
                    if !ended.isEmpty { for name in ended { tab.marks.now[name] = nil } }
                    // Often Werf hears that a session went to work just after its first file changed.
                    if !tab.marks.now.isEmpty, !tab.marks.byClaude, claudeWorks(in: tab) { tab.marks.byClaude = true }
                }
                let held = Set(shownFolders.flatMap { tab in tab.marks.now.keys.map { tab.real.appending($0).absolute } })
                for (place, source) in changingFiles where !held.contains(place) {
                    source.cancel()
                    changingFiles[place] = nil
                }
                guard shownFolders.contains(where: { !$0.marks.isEmpty }) else {
                    marksTask = nil
                    return
                }
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
    }

    /// "6 items changed since your last visit", for as long as marks would be there (AC3).
    var changedLine: Message? {
        let marks = tab.marks
        guard marks.since != nil, let count = marks.visit.count else { return nil }
        return Message("mark.count", ["n": texts.number(count)])
    }

    /// What Werf changed itself, with the dates that the items have now (S22).
    func rememberOwn(_ plan: Plan, _ result: RunResult) {
        let done = result.items.filter { $0.state == .done }
        let targets = done.compactMap { $0.target ?? $0.trashedTo } + done.compactMap(\.source)
        var folders: [ItemPath: Set<String>] = [:]
        for target in targets where !target.isRoot {
            folders[target.parent, default: []].insert(target.name)
            // The folder around it has a new date too.
            if !target.parent.isRoot { folders[target.parent.parent, default: []].insert(target.parent.name) }
        }
        let known = data[.folders]
        // A folder can be remembered by a name with a link in it.
        let open = Dictionary(allTabs.map { ($0.real, $0.folder) }) { first, _ in first }
        var wanted: [(ItemPath, ItemPath, Set<String>)] = []
        for (folder, names) in folders {
            for name in Set([folder, folder.withoutPrivate, open[folder] ?? folder]) where FolderMemory(known, name).lastVisit != nil {
                wanted.append((folder, name, names))
            }
        }
        guard !wanted.isEmpty else { return }
        let files = files
        Task { [wanted] in
            let found = await offMain {
                wanted.map { folder, name, names in
                    (name, ((try? files.browse(folder)) ?? []).filter { names.contains($0.name) }.compactMap { entry in
                        entry.lastChange.map { OwnChange(name: entry.name, date: $0) }
                    })
                }
            }
            change(.folders) { document, now in
                for (folder, own) in found { FolderMemory.addOwn(own, to: folder, in: &document, now: now) }
            }
        }
    }

    /// While a run works, and a moment longer, its targets are not marked as changing.
    func beginOwn(_ plan: Plan) {
        ownTargets[plan.id] = Set(plan.steps.flatMap { [$0.target, $0.source, $0.restore?.to] }.compactMap { $0?.withoutPrivate })
    }

    func endOwn(_ run: RunID) {
        Task {
            try? await Task.sleep(for: .seconds(2))
            ownTargets[run] = nil
        }
    }
}
