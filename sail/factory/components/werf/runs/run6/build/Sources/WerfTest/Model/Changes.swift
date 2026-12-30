import AppKit
import Synchronization
import WerfCore
import WerfSystem

/// A run as the window shows it (SC6).
struct RunInfo: Identifiable, Equatable {
    let id: RunID
    var isMove: Bool
    var kind = StepKind.copy
    /// The Trash is being emptied: nothing goes anywhere, and nothing of it can be undone.
    var isEmptying = false
    var what: String
    var folder: String
    var now: String?
    var state = RunState.queued
    var done = 0
    var total: Int
    var bytes: Int64 = 0
    var totalBytes: Int64?
    var seconds = 0.0
    var fullDisk: String?
    var downloading: String?
    /// Longer than a second, so that the status line shows it (P5).
    var isLasting = false
    /// A whole zip goes into a new folder.
    var isUnzip = false
    /// It takes so long that the duck keeps the user company (US-42).
    var hasDuck = false

    var isPaused: Bool { state == .paused }

    /// The time that is left, after 5 seconds of work.
    var left: Double? {
        guard state == .running, seconds >= 5, let totalBytes, bytes > 0, totalBytes > bytes else { return nil }
        return seconds / Double(bytes) * Double(totalBytes - bytes)
    }
}

/// What to say when a run ends, and how its undo is called.
struct RunNote {
    /// The text key of the action, such as `action.copy`.
    var action: String
    var kind: StepKind
    var names: [String] = []
    var folder: ItemPath?
    /// What the user is told when all went well.
    var done: Message?
    /// The disk without a Trash on which an item was replaced for good.
    var replacedOn: String?
    var delivery: WerfCore.OperationQueue.Delivery?
    /// The new item gets its name typed, or is selected.
    var isNewItem = false
    var selects = false
    var isUndo = false
    /// One folder is made like another one (US-36).
    var isSync = false
    /// The kind of a run in the log.
    var logKind: String { isUndo ? "undo" : isSync ? "sync" : back.isEmpty ? kind.rawValue : "putBack" }
    var undone = ""
    var skipped: Set<Int> = []
    /// What was selected when the user asked for this.
    var selection: Set<String>?
    var changed: Set<Int> = []
    /// Why items that failed could not be reached, by their number.
    var closed: [Int: Closed] = [:]
    /// What moved leaves the boat.
    var isFromBoat = false
    /// Items that no plan could take, with their reason (US-15/AC7).
    var others: [Report.Row] = []
    /// The changes of a session that go back, by the number of their last step, and those that cannot.
    var back: [Int: ChangeRow] = [:]
    var leftNames: [String] = []
    var of = 0
    /// The name of the session that this is about, and its plan.
    var session = ""
    var plan: String?
    /// The plugin that proposed it (5.10).
    var plugin: PluginMark?
    /// The folder with its new files, until they have their places.
    var fresh: String?
    /// The run that this one undoes.
    var undoes: RunID?
    /// What will be deleted for good, also below its folders.
    var gone: [(path: ItemPath, file: String?)] = []

    enum Closed { case item, target }
}

/// Ghost files that wait for Enter (SC5).
struct OpenPlan {
    var ghost: GhostPlan
    var note: RunNote
    var download: Int64 = 0
    /// The real folder, when the one that the user chose is a link.
    var linkTarget: ItemPath?
    /// The plan of a session, by its id, with the folders that it touches (7.3).
    var session: String?
    /// The plan of a plugin, and the folder with the new files that it made.
    var plugin: PluginMark?
    var fresh: String?
    /// Somebody else than the user proposed it, so it names every folder and needs a real Enter.
    var isProposed: Bool { session != nil || plugin != nil }
    var folders: [PlanFolder] = []
    /// The tabs that the user had in front before.
    var before: [Side: String] = [:]

    func uses(_ mount: ItemPath) -> Bool {
        ghost.plan.steps.contains { step in
            [step.source, step.target].contains { $0?.isSameOrInside(mount) == true }
        }
    }
}

/// A folder that items leave or go to, as the second row of a plan names it.
struct PlanFolder: Equatable, Identifiable {
    var id: Int
    var folder: ItemPath
    var isTarget: Bool
    var marks: [FolderMarks]
}

struct Report: Equatable {
    struct Row: Equatable {
        var name: String
        var place: ItemPath?
        var text: String
    }
    var title: Message
    var lead: Message?
    var rows: [Row]
    var after: [Message] = []
}

extension AppModel {
    // MARK: Asking for a change (6.1)

    /// Whether a new change may start now; says why not.
    func mayStart() -> Bool {
        if isFinishing {
            say("msg.quitting")
            return false
        }
        if ghosts != nil {
            say("msg.planOpen")
            return false
        }
        return true
    }

    /// Makes a plan. It runs at once, or shows ghost files first, as the planner says.
    func perform(_ request: Request, _ note: RunNote) async {
        await recovery?.value
        guard mayStart() else { return await end(note.delivery) }
        var note = note
        note.selection = tab.selection
        let planner = planner
        do {
            let plan = try await Self.plan(request, planner)
            if let sync = plan.sync, plan.steps.isEmpty, sync.staying == nil, sync.unread.isEmpty, let from = request.source, let to = request.to {
                let isToRight = panes[.left]!.tab.folder == from
                let names = names(isToRight ? from : to, isToRight ? to : from)
                write(LogLine(time: now, kind: note.logKind, result: .done, count: 0))
                return say("sync.nothing", ["left": names.left, "right": names.right])
            }
            await go(plan, note, asked: request.to)
        } catch {
            await end(note.delivery)
            refused(error, request, note)
        }
    }

    func go(_ plan: Plan, _ note: RunNote, asked: ItemPath?) async {
        if plan.showGhosts { await showGhosts(plan, note, asked: asked) } else { await start(plan, Choices(), note) }
    }

    @concurrent
    nonisolated static func plan(_ request: Request, _ planner: Planner) async throws -> Plan {
        try planner.plan(request)
    }

    private func refused(_ error: any Error, _ request: Request, _ note: RunNote) {
        guard let error = error as? WerfError else { return report(error, about: nil) }
        if tellSync(error, request) || tellZip(error, request, note) {
            return write(LogLine(time: now, kind: note.logKind, result: .refused, count: max(request.items.count, 1), code: error.code))
        }
        let name = error.path.map { ItemName.visible($0.name) } ?? texts.what(note.names)
        write(LogLine(time: now, kind: note.kind.rawValue, result: .refused, count: request.items.count, code: error.code))
        switch (error.code, error.detail) {
        case (.refusedSource, .alreadyThere):
            let folder = self.name(of: request.to ?? error.path?.parent ?? .root)
            say(texts.key("msg.alreadyHere", request.items.count), ["name": name, "folder": folder])
        case (.refusedSource, .intoItself): say("msg.intoItself")
        case (.noTrash, _): say("msg.noTrash", ["disk": diskName(error.path?.parent)])
        case (.notPermittedAction, .ownFolder) where request.to.map(isInTrash) == true: say("trash.noNew")
        case _ where note.isNewItem:
            notice(
                "name.failed",
                ["folder": self.name(of: request.to ?? .root), "reason": reason(error, target: request.to)])
        default: report(error, about: name)
        }
    }

    private func isInTrash(_ path: ItemPath) -> Bool {
        let place = (allTabs.first { $0.folder == path }?.real ?? path).withoutPrivate
        return path == .trashList || trashFolders.contains { place.isSameOrInside($0.withoutPrivate) }
    }

    func report(_ error: any Error, about name: String?) {
        let error = error as? WerfError ?? WerfError(.noAccess)
        let name = name ?? error.path?.name ?? ""
        notice("msg.itemFailed", ["name": name, "reason": reason(error, target: nil)])
    }

    private func reason(_ error: WerfError, target: ItemPath?) -> String {
        var context = Reasons.Context()
        context.disk = diskName(error.path)
        context.targetIsReadOnly = target != nil
        return texts[Reasons.message(error.code, error.detail, context)]
    }

    // MARK: Ghost files (SC5)

    /// Shows a plan in the folder where the items go: in a pane that has it, else in a new tab of
    /// the other pane, which comes back when it was hidden (6.1).
    private func showGhosts(_ plan: Plan, _ note: RunNote, asked: ItemPath?) async {
        #if WERF_TEST
        Probe.begin(.ghostsShown)
        #endif
        var open = OpenPlan(ghost: GhostPlan(plan), note: note)
        open.download = await Self.onlineSize(plan, files)
        if let asked, await Self.isLink(asked, to: open.ghost.folder, files) { open.linkTarget = open.ghost.folder }
        ghostFolders = await Self.folders(plan, files)
        closeBar()
        panel = nil
        ghosts = open
        await bringIntoView(asked ?? open.ghost.folder)
        if !area.isPane { area = Area(active) }
        #if WERF_TEST
        Probe.applied(.ghostsShown)
        #endif
        watch()
    }

    // MARK: A plan of a session (7.3)

    /// Shows a plan in tabs of its own: where most items come from, and next to it where most go.
    func showGhosts(of one: SessionPlan) async {
        let plan = one.plan
        let kinds = Set(plan.steps.map(\.kind))
        let kind = kinds.count == 1 ? kinds.first! : .move
        let actions: [StepKind: String] = [.copy: "action.copy", .rename: "action.rename", .trash: "action.trash", .makeFolder: "action.new"]
        var note = RunNote(
            action: actions[kind] ?? "action.move", kind: kind, names: plan.steps.compactMap { ($0.source ?? $0.target)?.name })
        note.plan = one.id
        note.session = one.session
        var open = OpenPlan(ghost: GhostPlan(plan), note: note)
        open.session = one.id
        let (files, planner, home, clouds) = (files, planner, home, clouds.map(\.folder))
        // The user sees the items as they are now, not as they were when the session asked.
        open.ghost.changed = await Self.changed(plan, planner)
        open.download = await Self.onlineSize(plan, files)
        let folders = await Self.folders(plan, files)
        let (named, source, target) = await offMain { Self.places(plan, files, home: home, clouds: clouds) }
        open.folders = named
        guard mayStart(), self.plan(one.id)?.state == .waiting else { return }
        closeBar()
        panel = nil
        ghostFolders = folders
        if target != nil, !window.showsSecondPane { toggleSecondPane() }
        for side in Side.allCases { open.before[side] = panes[side]!.tab.id }
        ghosts = open
        closeNotice(about: "plan-\(one.id)")
        if let source { showPlanTab(source, in: active) }
        if let target { showPlanTab(target, in: source == nil ? active : active.other) }
        area = Area(active)
        showsHand = false
        watch()
    }

    // MARK: A plan of a plugin (US-48)

    /// Shows what a plugin proposes as a plan of a session. The panes that show its folders already stay
    /// as they are. Answers whether it is open now.
    func showGhosts(_ plan: Plan, of shown: ShownPart, fresh: String?) async -> Bool {
        await recovery?.value
        let kinds = Set(plan.steps.map(\.kind))
        var note = RunNote(
            action: "action.plugin", kind: kinds.count == 1 ? kinds.first! : .move, names: plan.steps.compactMap { ($0.source ?? $0.target)?.name })
        note.plugin = plan.plugin
        note.fresh = fresh
        var open = OpenPlan(ghost: GhostPlan(plan), note: note)
        (open.plugin, open.fresh) = (plan.plugin, fresh)
        let (files, planner, home, clouds) = (files, planner, home, clouds.map(\.folder))
        open.ghost.changed = await Self.changed(plan, planner)
        open.download = await Self.onlineSize(plan, files)
        let folders = await Self.folders(plan, files)
        let (named, source, target) = await offMain { Self.places(plan, files, home: home, clouds: clouds) }
        open.folders = named
        guard mayStart() else { return false }
        closeBar()
        panel = nil
        ghostFolders = folders
        for side in Side.allCases { open.before[side] = panes[side]!.tab.id }
        let isInView = { [self] (folder: ItemPath) in frontTabs.contains { $0.real == folder } }
        let hidden = [source, target].compactMap(\.self).filter { !isInView($0) }
        if hidden.isEmpty == false, !window.showsSecondPane { toggleSecondPane() }
        ghosts = open
        // What the user selected is in the active pane, so another folder goes next to it.
        if let folder = hidden.first { showPlanTab(folder, in: active.other) }
        area = Area(active)
        showsHand = false
        watch()
        return true
    }

    private func showPlanTab(_ folder: ItemPath, in side: Side) {
        let pane = panes[side]!
        if !pane.tab.isOfPlan {
            let tab = TabModel(folder)
            tab.isOfPlan = true
            pane.tabs.insert(tab, at: pane.front + 1)
            pane.front += 1
        }
        let tab = pane.tab
        Task { await load(tab, in: side, folder: folder, step: .restore) }
    }

    /// A click on a folder in the second row shows that one.
    func show(_ folder: PlanFolder) {
        guard ghosts?.isProposed == true else { return }
        let files = files
        Task {
            // A folder that the plan still has to make cannot be shown; the one around it can.
            let near = await offMain { () -> ItemPath in
                var near = folder.folder
                while !near.isRoot, !files.exists(near) { near = near.parent }
                return near
            }
            showPlanTab(near, in: folder.isTarget ? active.other : active)
        }
    }

    /// Every folder with its marks, and the two that most items leave and go to.
    nonisolated private static func places(
        _ plan: Plan, _ files: any AppFiles, home: ItemPath, clouds: [ItemPath]
    ) -> (all: [PlanFolder], source: ItemPath?, target: ItemPath?) {
        let made = Set(plan.steps.filter { $0.kind == .makeFolder }.compactMap(\.target))
        func count(_ folders: [ItemPath]) -> [(ItemPath, Int)] {
            Dictionary(grouping: folders) { $0 }.map { ($0.key, $0.value.count) }.sorted { ($1.1, $0.0.text) < ($0.1, $1.0.text) }
        }
        // The fresh folder of a plugin is no place that a person knows.
        let sources = count(plan.steps.filter { $0.kind != .place }.compactMap(\.source?.parent))
        let targets = count(plan.steps.filter { $0.kind != .rename }.compactMap(\.target?.parent))
        let home = files.real(home)
        let drives = clouds.map(files.real)
        var all: [PlanFolder] = []
        for (folders, isTarget) in [(sources, false), (targets, true)] {
            for (folder, _) in folders {
                let marks = FolderMarks.of(folder, home: home, clouds: drives, isTarget: isTarget)
                all.append(PlanFolder(id: all.count + 1, folder: folder, isTarget: isTarget, marks: marks))
            }
        }
        if plan.steps.contains(where: { $0.kind == .trash }) {
            all.append(PlanFolder(id: all.count + 1, folder: .trashList, isTarget: true, marks: []))
        }
        let source = sources.first?.0
        let target = targets.first { !made.contains($0.0) }?.0
        return (all, source ?? target, source == nil ? nil : target)
    }

    /// The plan is decided: its tabs go, and the user's own are in front again.
    func closeGhosts() {
        guard let open = ghosts else { return }
        ghosts = nil
        guard open.isProposed else { return }
        for side in Side.allCases {
            let pane = panes[side]!
            let wasShown = pane.tab
            let left = pane.tabs.filter { !$0.isOfPlan }
            guard left.count < pane.tabs.count else { continue }
            if left.isEmpty {
                for tab in pane.tabs { tab.isOfPlan = false }
                continue
            }
            let front = left.firstIndex { $0 === wasShown } ?? left.firstIndex { $0.id == open.before[side] } ?? 0
            pane.tabs = left
            pane.front = front
            reload(pane.tab)
        }
        windowChanged()
    }

    nonisolated private static func isLink(_ asked: ItemPath, to folder: ItemPath, _ files: any AppFiles) async -> Bool {
        await offMain {
            let real = files.real(asked)
            guard !asked.isRoot, real != folder || files.real(asked.parent).appending(asked.name) != real else { return false }
            return (try? files.read(asked))?.kind == .link
        }
    }

    @concurrent
    nonisolated private static func onlineSize(_ plan: Plan, _ files: any AppFiles) async -> Int64 {
        if plan.sync != nil { return onlineSize(ofSync: plan, files) }
        // A zip that is open was downloaded before.
        if plan.steps.contains(where: { $0.zip != nil }) { return 0 }
        return plan.steps.reduce(0) { total, step in
            guard let source = step.source, let target = step.target, files.isOnlineOnly(source),
                (try? files.volume(target.parent).id) != step.fingerprint?.volume
            else { return total }
            return total + (((try? files.browse(source.parent)) ?? []).first { $0.name == source.name }?.size ?? 0)
        }
    }

    /// A sync copies the contents of a file that is only online, so all of them come in first (US-36/AC17).
    nonisolated private static func onlineSize(ofSync plan: Plan, _ files: any AppFiles) -> Int64 {
        var known: [ItemPath: [FolderEntry]] = [:]
        func entries(_ folder: ItemPath) -> [FolderEntry] {
            if let old = known[folder] { return old }
            let new = (try? files.browse(folder)) ?? []
            known[folder] = new
            return new
        }
        var total: Int64 = 0
        for step in plan.steps where step.kind == .copy && step.why != .newerThere {
            guard let source = step.source, let own = entries(source.parent).first(where: { $0.name == source.name }) else { continue }
            if own.isOnlineOnly { total += own.size ?? 0 }
            var open = own.kind == .folder ? [source] : []
            while let folder = open.popLast() {
                for entry in entries(folder) {
                    if entry.isOnlineOnly { total += entry.size ?? 0 }
                    if entry.kind == .folder { open.append(folder.appending(entry.name)) }
                }
            }
        }
        return total
    }

    func showPutBack(_ plan: Plan, _ note: RunNote) async { await showGhosts(plan, note, asked: nil) }

    private func bringIntoView(_ folder: ItemPath) async {
        let files = files
        let real = await offMain { files.real(folder) }
        if frontTabs.contains(where: { $0.real == real }) { return }
        if !window.showsSecondPane {
            window.showsSecondPane = true
            let tab = panes[.right]!.tab
            if tab.folder == folder || tab.real == real {
                await load(tab, in: .right, step: .restore)
                return
            }
            await load(tab, in: .right, step: .restore)
        }
        let side = active.other
        if let index = panes[side]!.tabs.firstIndex(where: { $0.real == real || $0.folder == folder }) {
            showTab(index, in: side)
            return
        }
        let pane = panes[side]!
        let tab = TabModel(folder)
        pane.tabs.insert(tab, at: pane.front + 1)
        pane.front += 1
        await load(tab, in: side, step: .open)
    }

    @concurrent
    nonisolated private static func folders(_ plan: Plan, _ files: any AppFiles) async -> Set<ItemPath> {
        Set(plan.steps.filter { $0.parent == nil }.compactMap(\.source).filter { (try? files.read($0))?.kind == .folder })
    }

    var ghostsAreInView: Bool {
        guard let ghosts else { return false }
        let folders = ghosts.ghost.folders
        return frontTabs.contains { folders.contains($0.real) }
    }

    func showPlanAgain() {
        guard let ghosts else { return }
        if ghosts.isProposed {
            guard let first = ghosts.folders.first(where: { $0.folder != .trashList }) else { return }
            return show(first)
        }
        Task { await bringIntoView(ghosts.ghost.folder) }
    }

    /// Enter, or "Make it real".
    func acceptGhosts() {
        guard var open = ghosts else { return }
        guard ghostsAreInView else { return showPlanAgain() }
        guard open.ghost.isComplete else { return }
        // Only the user's own key or click runs what a session asked (6.5).
        if open.isProposed, !isRealPress(open.plugin == nil ? "plan.notReal" : "plug.notReal") { return }
        closeNotice(about: "plan.notReal")
        closeNotice(about: "plug.notReal")
        let planner = planner
        Task {
            open.ghost.changed = await Self.changed(open.ghost.plan, planner)
            guard ghosts?.ghost.plan.id == open.ghost.plan.id else { return }
            if open.ghost.allChanged {
                closeGhosts()
                if let id = open.session {
                    accept(plan: id)
                    for step in open.ghost.plan.steps {
                        var item = ItemResult(step, state: .skipped)
                        item.reason = .changedSince
                        self.note(item, ofRun: open.ghost.plan.id)
                    }
                }
                release(open.fresh)
                await end(open.note.delivery)
                return notice("ghost.allChanged")
            }
            closeGhosts()
            if let id = open.session { accept(plan: id) }
            var note = open.note
            note.changed = open.ghost.changed
            note.skipped = Set(open.ghost.choices.byStep.filter { $0.value == .skip }.keys)
            if open.ghost.counts.replaces > 0, let disk = open.ghost.plan.warnings.first(where: { $0.code == .noTrash })?.disk {
                note.replacedOn = diskName(disk)
            }
            await start(open.ghost.plan, open.ghost.choices, note)
        }
    }

    func cancelGhosts() {
        guard let open = ghosts else { return }
        closeGhosts()
        if let id = open.session { cancel(plan: id) }
        release(open.fresh)
        Task { await end(open.note.delivery) }
        watch()
    }

    /// Another program changed something: the rows of the plan say so (4.7).
    func checkGhosts() {
        guard let plan = ghosts?.ghost.plan else { return }
        let planner = planner
        Task {
            let changed = await Self.changed(plan, planner)
            if ghosts?.ghost.plan.id == plan.id, ghosts?.ghost.changed != changed { ghosts?.ghost.changed = changed }
        }
    }

    @concurrent
    nonisolated private static func changed(_ plan: Plan, _ planner: Planner) async -> Set<Int> { planner.changedSteps(plan) }

    func choose(_ choice: Choice) { ghosts?.ghost.choose(choice) }

    // MARK: Running

    private func start(_ plan: Plan, _ choices: Choices, _ note: RunNote) async {
        var note = note
        if note.kind == .deleteNow {
            // Afterwards nobody can tell any more what was in a folder.
            let files = files
            let items = plan.steps.compactMap(\.source)
            note.gone = await offMain { Self.below(items, files) }
        }
        let steps = plan.steps.filter { $0.parent == nil && choices.byStep[$0.n] != .skip }
        beginOwn(plan)
        track(plan, steps.compactMap { ($0.source ?? $0.target)?.name }, isMove: note.kind == .move, note)
        do {
            let task = try await queue.run(plan, choices, by: UserGesture())
            Task { [note] in await finish(plan, note) { try await task.value } }
        } catch {
            runs.removeAll { $0.id == plan.id }
            endOwn(plan.id)
            release(note.isUndo ? nil : note.fresh)
            await end(note.delivery)
            if !tellSync(error, plan.sync) { report(error, about: texts.what(note.names)) }
        }
    }

    private func track(_ plan: Plan, _ names: [String], isMove: Bool, _ note: RunNote) {
        let folder = note.folder ?? plan.steps.first?.target?.parent
        runs.append(
            RunInfo(
                id: plan.id, isMove: isMove, kind: note.isUndo ? .move : note.kind, what: texts.what(note.names.isEmpty || note.isSync ? names : note.names),
                folder: folder.map(name) ?? texts["trash.name"], total: max(names.count, 1), isUnzip: note.action == "action.unzip"))
        lastAfterASecond(plan.id)
        let files = files
        Task { [weak self] in
            let bytes = await Self.bytes(plan, files)
            self?.change(run: plan.id) { $0.totalBytes = bytes }
        }
    }

    private func lastAfterASecond(_ run: RunID) {
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            self?.change(run: run) { $0.isLasting = true }
            // From the tenth second of its work on Werf's clock.
            while let self, let info = runs.first(where: { $0.id == run }), !info.hasDuck {
                let worked = startOfWork[run].map { (world.clock.working - $0).inSeconds } ?? 0
                if Duck.isAtCopy(seconds: worked) { change(run: run) { $0.hasDuck = true } }
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
    }

    func trackEmptying(_ plan: Plan) {
        let name = texts["trash.name"]
        runs.append(RunInfo(id: plan.id, isMove: false, isEmptying: true, what: name, folder: name, total: plan.steps.count))
        lastAfterASecond(plan.id)
    }

    @concurrent
    nonisolated private static func bytes(_ plan: Plan, _ files: any AppFiles) async -> Int64? {
        var total: Int64 = 0
        for step in plan.steps where step.parent == nil && step.choice != .skip {
            if let items = step.items {
                for one in items {
                    guard let item = try? files.read(one.path) else { continue }
                    total += item.kind == .folder ? await files.size(of: one.path) ?? 0 : item.size
                }
                continue
            }
            if let zip = step.zip, let source = step.source {
                guard let tree = try? ZipShelf.shared.tree(zip, files), let node = tree.node(at: Array(source.parts.dropFirst(zip.parts.count)))
                else { return nil }
                total += tree.size(of: node)
                continue
            }
            if plan.sync != nil, step.target == nil { continue }
            guard let source = step.source, step.target != nil else { return nil }
            guard let item = try? files.read(source) else { continue }
            total += item.kind == .folder ? await files.size(of: source) ?? 0 : item.size
        }
        return total
    }

    private func change(run id: RunID, _ change: (inout RunInfo) -> Void) {
        guard let index = runs.firstIndex(where: { $0.id == id }) else { return }
        change(&runs[index])
    }

    /// News from the queue.
    func take(_ event: RunEvent) {
        switch event {
        case .state(let state):
            guard let run = state.run else { return }
            change(run: run) { info in
                info.state = state.state
                info.fullDisk = nil
                if state.state == .running { info.downloading = nil }
            }
            if state.state == .running {
                startOfWork[run] = startOfWork[run] ?? world.clock.working
                ranOnOtherDisk(run)
            }
            if state.state == .paused, state.reason == .diskFull { diskIsFull(run, isOwn: state.isOwnDisk) }
        case .downloading(let run, let path):
            change(run: run) { $0.downloading = ItemName.visible(path.name) }
        case .item(let run, let item):
            guard let run else { return }
            self.note(item, ofRun: run)
            change(run: run) { info in
                info.downloading = nil
                if item.state == .running { info.now = (item.source ?? item.target).map { ItemName.visible($0.name) } }
            }
        case .progress(let progress):
            guard let run = progress.run else { return }
            change(run: run) { info in
                info.bytes = max(progress.bytes, info.bytes)
                info.seconds = progress.seconds
                if progress.of >= info.total { info.total = progress.of }
                info.done = progress.done
                info.downloading = nil
            }
        case .call, .held, .result: break
        }
    }

    /// macOS asks the user about notifications the first time that long work starts (6.9).
    private func ranOnOtherDisk(_ run: RunID) {
        guard preferences.notify, !askedForNotifications else { return }
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard let self, runs.contains(where: { $0.id == run && $0.state == .running }), !askedForNotifications else { return }
            askedForNotifications = true
            if await world.mayNotify() == nil { world.askForNotifications() }
        }
    }

    private func diskIsFull(_ run: RunID, isOwn: Bool) {
        // Werf's own folder is on the start disk; then room on the target would not help.
        let target = isOwn ? .root : undoNotes[run]?.folder
        change(run: run) { $0.fullDisk = diskName(target) }
        if let note = undoNotes[run] {
            write(LogLine(time: now, kind: note.logKind, result: .failed, count: 1, code: .diskFull))
        }
        // A folder can be a link to another disk.
        let files = files
        Task {
            guard let target else { return }
            let real = await offMain { files.real(target) }
            if runs.contains(where: { $0.id == run && $0.state == .paused && $0.fullDisk != nil }) {
                change(run: run) { $0.fullDisk = diskName(real) }
            }
        }
        if let info = runs.first(where: { $0.id == run }) {
            tellOutside(info.seconds, Message("note.paused"), run)
        }
        if isFinishing { askToQuit(isFull: true) }
    }

    /// A notification of macOS, when the run was long and the user works somewhere else.
    private func tellOutside(_ seconds: Double, _ message: Message, _ run: RunID) {
        let seconds = max(seconds, startOfWork[run].map { (world.clock.working - $0).inSeconds } ?? 0)
        guard preferences.notify, seconds > 10, !world.isInFront || mainWindow?.isVisible == false else { return }
        world.notify(texts[message])
    }

    // MARK: The end of a run

    private func finish(_ plan: Plan, _ note: RunNote, _ work: () async throws -> RunResult) async {
        undoNotes[plan.id] = note
        let result: RunResult
        do {
            result = try await work()
        } catch {
            runs.removeAll { $0.id == plan.id }
            endOwn(plan.id)
            release(note.isUndo ? nil : note.fresh)
            await end(note.delivery)
            if !tellSync(error, plan.sync) { report(error, about: texts.what(note.names)) }
            await checkQuit()
            return
        }
        logEnd(result, plan, note)
        if !note.isUndo { release(note.fresh) }
        for item in result.items { self.note(item, ofRun: plan.id) }
        noteChanges(result, plan, note)
        rememberOwn(plan, result)
        endOwn(plan.id)
        let done = Set(result.items.filter { $0.state == .done }.map(\.n))
        if note.isFromBoat, note.kind == .move, !note.isUndo {
            takeOff(plan.steps.filter { $0.parent == nil && done.contains($0.n) }.compactMap { step in
                boat.items.map(\.path).first { $0 == step.source || $0.withoutPrivate == step.source?.withoutPrivate }
            })
        }
        if note.kind == .deleteNow {
            let deleted = result.items.filter { $0.state == .done }.compactMap(\.source)
            recorder?.forget(note.gone.filter { item in deleted.contains(where: item.path.isSameOrInside) })
        }
        await end(note.delivery)
        let changed = Set(
            plan.steps.flatMap { [$0.source?.parent, $0.target?.parent, $0.restore?.to.parent] }.compactMap { $0 })
        await reload(where: changed)
        let wasCancelled = result.state == .cancelled
        if note.kind == .deleteNow { deletedNow.formUnion(result.items.filter { $0.state == .done }.compactMap(\.source)) }
        let isLong = runs.first { $0.id == plan.id }?.isLasting ?? false
        if !wasCancelled, isLong || result.seconds > 10 {
            let done = result.items.count { $0.state == .done && !isMergeStep($0.n, plan) }
            tellOutside(result.seconds, Message(texts.key("note.done", done), ["n": texts.number(done)]), plan.id)
        }
        if note.kind == .deleteNow { await queue.forgetUndo(plan.id) }
        await refreshUndo()
        runs.removeAll { $0.id == plan.id }
        startOfWork[plan.id] = nil
        if changed.contains(where: isTrashFolder) || [.trash, .deleteNow].contains(note.kind) || note.isUndo { refreshTrash() }
        else if result.items.contains(where: { $0.trashedTo != nil }) { refreshTrash() }
        if !plan.steps.isEmpty { closeNotice(about: "eject-\(diskName(note.folder))") }
        var shown = note
        shown.closed = await Self.closed(result, note, files)
        show(result, plan, shown)
        checkPlaces()
        await checkQuit()
    }

    /// One line for each end; the plan of a session can have steps of several kinds.
    private func logEnd(_ result: RunResult, _ plan: Plan, _ note: RunNote) {
        guard note.plan != nil || note.plugin != nil, !note.isUndo else {
            return write(LogLine.lines(result, kind: note.logKind, time: now))
        }
        let kinds = Dictionary(plan.steps.map { ($0.n, $0.kind) }) { first, _ in first }
        for (kind, items) in Dictionary(grouping: result.items, by: { kinds[$0.n] ?? .move }).sorted(by: { $0.key.rawValue < $1.key.rawValue }) {
            var part = result
            part.items = items
            write(LogLine.lines(part, kind: kind.rawValue, time: now))
        }
    }

    private func isTrashFolder(_ folder: ItemPath) -> Bool { trashFolders.contains { folder.isSameOrInside($0) } }

    private func isMergeStep(_ n: Int, _ plan: Plan) -> Bool { plan.steps.contains { $0.parent == n } }

    func end(_ delivery: WerfCore.OperationQueue.Delivery?) async {
        guard let delivery else { return }
        try? await queue.end(delivery)
    }

    /// Says how it ended: a message, a notice for one item, or a list (P4).
    private func show(_ result: RunResult, _ plan: Plan, _ note: RunNote) {
        let steps = Dictionary(plan.steps.map { ($0.n, $0) }) { first, _ in first }
        let items = result.items.filter { item in
            // Of a merge the items inside count, and the folder only when it has none.
            !(isMergeStep(item.n, plan) && item.state == .done)
        }
        let ran = items.filter { $0.state != .pending || result.state == .cancelled }
        let done = ran.count { $0.state == .done }
        let what = texts.what(note.names)
        if result.state == .cancelled {
            say(
                "queue.cancelled",
                ["done": texts.number(done), "n": texts.number(ran.filter { steps[$0.n]?.parent == nil || $0.state != .pending }.count)])
            return
        }
        let problems = ran.filter { item in
            guard [.failed, .skipped, .interrupted].contains(item.state) else { return false }
            // What a sync leaves out by its own rule was told before Enter.
            let step = steps[item.n]
            return !(note.isSync && item.state == .skipped && item.reason == nil && step?.why == .newerThere)
        }
        if note.isSync, let from = plan.sync?.from, !problems.isEmpty, problems.allSatisfy({ $0.detail == .sourceGone }) {
            return notice("sync.sourceGone", ["folder": name(of: from)])
        }
        if note.isUndo { return showUndo(result, ran, problems, plan, note) }
        if note.isNewItem || note.selects, problems.isEmpty { showNew(result, note) }
        let lost = ran.filter { item in item.state == .done && item.notKept.contains { $0 != .rights } }
        if !lost.isEmpty {
            let name = lost[0].source?.name ?? ""
            notice(
                texts.key("msg.attributes", lost.count),
                ["name": ItemName.visible(name), "n": texts.number(lost.count), "disk": diskName(note.folder)])
        }
        if !note.isUndo, showZip(ran, problems, steps, note) { return }
        guard !problems.isEmpty || !note.others.isEmpty else {
            if let plugin = note.plugin {
                say(Message("plug.done", ["n": texts.number(done), "name": ItemName.visible(plugin.name)]))
            } else if note.plan != nil {
                say(Message(texts.key("plan.done", done), ["n": texts.number(done)]))
            } else if let message = note.done { say(message) }
            return
        }
        // One item that failed needs no list.
        if note.others.isEmpty, note.plan == nil, note.plugin == nil, problems.count == 1, let item = problems.first, item.state == .failed, item.left == nil || item.left?.isEmpty == true {
            let name = ItemName.visible((item.source ?? item.target)?.name ?? what)
            let reason = reason(item, steps[item.n], note)
            if note.isNewItem {
                notice("name.failed", ["folder": self.name(of: note.folder ?? .root), "reason": reason])
            } else if note.kind == .rename {
                notice("name.renameFailed", ["name": name, "reason": reason])
            } else if item.reason == .downloadFailed {
                notice("msg.downloadFailed", ["name": name])
            } else {
                notice("msg.itemFailed", ["name": name, "reason": reason])
            }
            return
        }
        panel = .report(
            Report(
                title: Message("result.title", ["done": texts.number(done), "n": texts.number(ran.count + note.others.count)]),
                lead: Message("result.left"), rows: problems.flatMap { rows($0, steps[$0.n], note) } + note.others))
    }

    private func showNew(_ result: RunResult, _ note: RunNote) {
        let new = result.items.filter { $0.state == .done }.compactMap(\.target)
        guard let first = new.first, let side = shownSides.first(where: { panes[$0]!.tab.real == first.parent }) else { return }
        let tab = panes[side]!.tab
        // Who selected something else in the meantime keeps that.
        if let old = note.selection, !tab.selection.isEmpty, tab.selection != old { return }
        select(new.map(\.name), in: tab)
        if note.isNewItem, tab.selection.count == 1 {
            activate(side)
            startRename()
        }
    }

    private func rows(_ item: ItemResult, _ step: Step?, _ note: RunNote) -> [Report.Row] {
        let place = item.state == .done ? item.target : item.source ?? item.target
        let name = place?.name ?? ""
        if let left = item.left, !left.isEmpty, note.isUndo || item.reason == .changedSince {
            // What stayed behind is named itself: it is new, or it changed.
            return left.map { path in
                let below = step?.source.map { Array(path.parts.dropFirst($0.parts.count)) }
                let wasCopied = note.isUndo && step?.copied?.contains { $0.below == below } == true
                let key = wasCopied ? "reason.changed" : note.isUndo ? "reason.newInside" : "reason.sourceChanged"
                return Report.Row(name: ItemName.visible(path.name), place: path, text: texts[key])
            }
        }
        return [Report.Row(name: ItemName.visible(name), place: place, text: reason(item, step, note))]
    }

    private func reason(_ item: ItemResult, _ step: Step?, _ note: RunNote) -> String {
        if note.changed.contains(item.n) { return texts["reason.changed"] }
        if note.skipped.contains(item.n), item.state == .skipped { return texts["reason.skipped"] }
        var context = Reasons.Context()
        context.isUndo = note.isUndo
        context.kind = note.kind
        let folder = item.target?.parent ?? note.folder
        context.disk = diskName(item.reason == .noTrash && note.isUndo ? item.source : folder ?? item.source)
        if item.reason == .noAccess {
            context.isLocked = note.closed[item.n] == .item
            context.targetIsReadOnly = note.closed[item.n] == .target
        }
        if note.isUndo, let source = item.source {
            context.trashWasEmptied = trashWasEmptied && isTrashFolder(source.parent)
            context.wasDeletedNow = deletedNow.contains(source)
        }
        return texts[Reasons.message(item.reason, item.detail, context)]
    }

    nonisolated private static func closed(
        _ result: RunResult, _ note: RunNote, _ files: any AppFiles
    ) async -> [Int: RunNote.Closed] {
        let items = result.items.filter { $0.reason == .noAccess }
        if items.isEmpty { return [:] }
        let isCopy = note.kind == .copy
        let home = note.folder
        return await offMain {
            var closed: [Int: RunNote.Closed] = [:]
            for item in items {
                // The folder does not let it go; the item itself is not locked (US-15 AC19).
                if note.kind == .move, let source = item.source, Darwin.access(source.parent.absolute, W_OK) != 0 { continue }
                if let source = item.source, !isCopy, !files.mayRemove(source) || !isOwn(source) {
                    closed[item.n] = .item
                } else if let folder = item.target?.parent ?? home, Darwin.access(folder.absolute, W_OK) != 0 {
                    closed[item.n] = .target
                }
            }
            return closed
        }
    }

    nonisolated private static func isOwn(_ path: ItemPath) -> Bool {
        var info = stat()
        return lstat(path.absolute, &info) != 0 || info.st_uid == getuid()
    }

    // MARK: Undo (WRF-R32)

    func refreshUndo() async {
        let run = await queue.undoRun
        undoTitle = run.flatMap { undoNotes[$0] }.map(title)
    }

    private func title(_ note: RunNote) -> String {
        if let plugin = note.plugin { return texts["action.plugin", ["name": ItemName.visible(plugin.name), "title": ItemName.visible(plugin.title)]] }
        return texts[note.action, ["what": texts.what(note.names), "folder": note.folder.map(name) ?? ""]]
    }

    func undo() {
        guard mayStart() else { return }
        Task {
            await recovery?.value
            await quickRunsEnd()
            guard let run = await queue.undoRun, let note = undoNotes[run] else { return say("msg.undoNothing") }
            do {
                let next = try await queue.nextUndo()
                guard let next, next.plan.confirm == true else { return await undo(note, of: run, confirmed: false) }
                let count = next.plan.steps.count { $0.kind == .deleteNow }
                let disk = diskName(next.plan.warnings.first?.disk)
                let body = texts.key("undoCopy.body", count)
                var lines = [(body, texts[body, ["disk": disk, "n": texts.number(count)]])]
                if note.replacedOn != nil { lines.append(("undo.replacedGone", texts["undo.replacedGone", ["disk": disk]])) }
                ask(
                    Question(title: texts["undoCopy.title"], titleKey: "undoCopy.title", lines: lines, go: "undoCopy.go"),
                    then: { [self] in Task { await undo(note, of: run, confirmed: true) } })
            } catch {
                report(error, about: title(note))
            }
        }
    }

    /// Cmd-Z right behind a quick change means that change, so it waits a moment for its end.
    private func quickRunsEnd() async {
        for _ in 0..<50 where runs.contains(where: { $0.state != .paused && !$0.isLasting }) {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    private func undo(_ note: RunNote, of run: RunID, confirmed: Bool) async {
        var undo = note
        undo.isUndo = true
        undo.undoes = run
        undo.others = []
        undo.undone = title(note)
        undo.delivery = nil
        undo.skipped = []
        undo.changed = []
        do {
            let (plan, task) = try await queue.startUndo(confirm: confirmed, by: UserGesture())
            undo.kind = .move
            beginOwn(plan)
            track(plan, plan.steps.compactMap { ($0.source ?? $0.target)?.name }, isMove: true, undo)
            await finish(plan, undo) { try await task.value }
        } catch let error as WerfError where error.code == .undoImpossible {
            await refreshUndo()
            notice("undo.failed", ["reason": reason(error, target: nil)])
        } catch {
            report(error, about: title(note))
        }
    }

    private func showUndo(
        _ result: RunResult, _ ran: [ItemResult], _ problems: [ItemResult], _ plan: Plan, _ note: RunNote
    ) {
        let steps = Dictionary((result.plan ?? plan).steps.map { ($0.n, $0) }) { first, _ in first }
        let isPartial = problems.contains { $0.left?.isEmpty == false }
        if problems.isEmpty {
            say("msg.undone", ["action": note.undone])
            if let disk = note.replacedOn, plan.confirm != true { notice("undo.replacedGone", ["disk": disk]) }
        } else if problems.count == ran.count, !isPartial {
            notice("undo.failed", ["reason": reason(problems[0], steps[problems[0].n], note)])
        } else {
            let rows = problems.flatMap { rows($0, steps[$0.n], note) }
            panel = .report(
                Report(
                    title: Message(texts.key("undo.part", rows.count), ["n": texts.number(rows.count)]),
                    lead: Message("result.left"), rows: rows))
        }
    }

    // MARK: After a crash (4.2)

    /// Settles the runs that a crash stopped. It works on a thread of its own, for it reads and
    /// changes the user's files, and the window must go on meanwhile (NAT-12).
    @concurrent
    nonisolated private static func settle(
        _ files: any AppFiles, _ store: any StateStore, _ clock: any WerfClock, _ settings: Settings
    ) async throws -> (answers: [RunResult], broken: [String]) {
        let broken = Mutex<[String]>([])
        let recovery = Recovery(fs: files, store: store, clock: clock, settings: settings) { _ in
        } tellBroken: { name in broken.withLock { $0.append(name) } }
        return (try await recovery.run(), broken.withLock { $0 })
    }

    func recover() async {
        let answers: [RunResult]
        do {
            let settled = try await Self.settle(files, store, world.clock, coreSettings)
            answers = settled.answers
            if !settled.broken.isEmpty {
                notice("data.broken", ["what": "unfinished work", "file": settled.broken.joined(separator: ", ")])
            }
        } catch {
            return report(error, about: "journal")
        }
        // The panes were read at the same time and may show what was only there for the run.
        if !answers.isEmpty { for tab in frontTabs { reload(tab) } }
        var rows: [Report.Row] = []
        var waiting: [Message] = []
        for answer in answers {
            let plan = answer.plan
            let kinds = Dictionary((plan?.steps ?? []).map { ($0.n, $0.kind) }) { first, _ in first }
            for item in answer.items where item.found != nil || [.pending, .interrupted, .running].contains(item.state) {
                if plan?.steps.contains(where: { $0.parent == item.n }) == true, item.found == nil { continue }
                // Only what the crash stopped is named, and what did not start because of it.
                let place = item.found == .completed ? item.target ?? item.source : item.source ?? item.target
                rows.append(
                    Report.Row(
                        name: ItemName.visible((item.source ?? item.target)?.name ?? ""), place: place,
                        text: texts[Reasons.recovered(item, kinds[item.n] ?? .copy, app: plan?.app)]))
                if item.reason == .driveUnavailable {
                    let disk = DiskMemory.name(item.target ?? item.source)
                    let message = Message("recover.waitDisk", ["disk": disk])
                    if !waiting.contains(message) { waiting.append(message) }
                }
            }
        }
        guard !rows.isEmpty else { return }
        write(LogLine(time: now, kind: "start", result: .failed, count: rows.count))
        panel = .report(
            Report(title: Message("recover.title"), lead: Message("recover.body"), rows: rows, after: waiting))
    }
}

extension DiskMemory {
    static func name(_ path: ItemPath?) -> String {
        guard let path else { return "" }
        if let disk = known.first(where: { !$0.mount.isRoot && path.isSameOrInside($0.mount) }) { return disk.name }
        return path.parts.count > 1 && path.parts[0] == "Volumes" ? path.parts[1] : path.parent.name
    }
}

extension Area { var isPane: Bool { self == .left || self == .right } }

extension Duration {
    var inSeconds: Double { Double(components.seconds) + Double(components.attoseconds) / 1e18 }
}
