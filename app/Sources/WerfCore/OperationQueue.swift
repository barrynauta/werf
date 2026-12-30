import Foundation

/// Proof that a person agreed to a plan (6.1, rule 2). Only the front end's own handling of keys
/// and clicks makes one; the test program stands in for the user.
public struct UserGesture: Sendable {
    public init() {}
}

/// The only way to change files (AD-03).
///
/// Two lanes (AD-06): long work that copies to another disk runs one run at a time, and quick work
/// does not wait behind it, unless their folders overlap.
public actor OperationQueue {
    private struct Entry {
        var id: RunID
        var isLong: Bool
        /// Waits only for work on the same items, and holds up no other work.
        var isAside: Bool
        var folders: Set<ItemPath>
        var control: RunControl
        var blockers: [RunID]
        var task: Task<RunResult, any Error>
    }

    private var environment: Runner.Environment
    private let waitsWhenFull: Bool
    private let keepsJournals: Bool
    private var entries: [Entry] = []
    private var undoStack: [(run: RunID, items: [UndoItem])] = []
    private var isClosing = false
    /// Journals that no recovery needs any more.
    private var closedJournals: [RunID] = []

    /// `waitsWhenFull` and `keepsJournals` are for a session; a single run ends by itself.
    public init(
        fs: any FileSystem, store: any StateStore, clock: any WerfClock, settings: Settings = Settings(),
        waitsWhenFull: Bool = true, keepsJournals: Bool = true,
        emit: @escaping @Sendable (RunEvent) -> Void = { _ in }
    ) {
        environment = .init(fs: fs, store: store, clock: clock, settings: settings, emit: emit)
        self.waitsWhenFull = waitsWhenFull
        self.keepsJournals = keepsJournals
    }

    private var planner: Planner { Planner(fs: environment.fs, settings: environment.settings) }

    /// Takes a plan that the user accepted. The task ends with the run; a refusal is thrown here.
    @discardableResult
    public func run(
        _ plan: Plan, _ choices: Choices = Choices(), by _: UserGesture, _ options: CallCounter.Options = .init(),
        isAside: Bool = false
    ) async throws -> Task<RunResult, any Error> {
        try await submit(.run, try planner.accept(plan, choices), options, isAside: isAside)
    }

    private func submit(
        _ action: RunAction, _ plan: Plan, _ options: CallCounter.Options, isAside: Bool = false,
        onNothingDone: @escaping () -> Void = {}
    ) async throws -> Task<RunResult, any Error> {
        if isClosing { throw WerfError(.cancelled, detail: .quitting) }
        if try environment.store.journals().contains(plan.id) {
            throw WerfError(.notPermittedAction, detail: .alreadyRan)
        }
        try await Rehearsal.check(options, fs: environment.fs, store: environment.store) {
            [environment] fs, store in
            let copy = Runner.Environment(
                fs: fs, store: store, clock: environment.clock, settings: environment.settings)
            let runner = Runner(copy, action: action, plan: plan, keepsJournal: keepsJournals)
            _ = try await runner.run()
            return runner.counter
        }
        let folders = Self.folders(of: plan)
        let isLong = crossesDisks(plan)
        let blockers = entries.filter { earlier in
            (earlier.isLong == isLong && !earlier.isAside && !isAside) || Self.overlap(earlier.folders, folders)
        }
        let control = RunControl(holds: options.pauseAt != nil)
        environment.emit(.state(.init(run: plan.id, state: .queued)))
        let waitsWhenFull = waitsWhenFull
        let keepsJournals = keepsJournals
        let environment = environment
        let task = Task {
            for blocker in blockers { _ = try? await blocker.task.value }
            let (result, undo, isClosed) = await Self.work(
                environment, action, plan, control, options, waitsWhenFull, keepsJournals)
            // What was done can be undone, also when the run broke off (O6).
            ended(plan, action, undo)
            if case .failure = result, undo.isEmpty { onNothingDone() }
            if case .success = result, keepsJournals, isClosed { closedJournals.append(plan.id) }
            return try result.get()
        }
        entries.append(
            Entry(
                id: plan.id, isLong: isLong, isAside: isAside, folders: folders, control: control,
                blockers: blockers.map(\.id), task: task))
        return task
    }

    /// The work itself, off this actor, so that a pause or a cancel gets through.
    @concurrent
    private static func work(
        _ environment: Runner.Environment, _ action: RunAction, _ plan: Plan, _ control: RunControl,
        _ options: CallCounter.Options, _ waitsWhenFull: Bool, _ keepsJournal: Bool
    ) async -> (Result<RunResult, any Error>, [UndoItem], isClosed: Bool) {
        let runner = Runner(
            environment, action: action, plan: plan, control: control, counter: CallCounter(options),
            waitsWhenFull: waitsWhenFull, keepsJournal: keepsJournal)
        do { return (.success(try await runner.run()), runner.undo, !runner.journalIsNeeded) } catch {
            return (.failure(error), runner.undo, false)
        }
    }

    private func ended(_ plan: Plan, _ action: RunAction, _ undo: [UndoItem]) {
        entries.removeAll { $0.id == plan.id }
        if action == .run, !undo.isEmpty { undoStack.append((plan.id, undo)) }
    }

    /// Making a zip and unpacking one take long as well.
    private func crossesDisks(_ plan: Plan) -> Bool {
        plan.steps.contains { step in
            if step.kind == .zip || step.kind == .extract { return true }
            guard let from = step.fingerprint?.volume, let folder = step.target?.parent else { return false }
            return (try? environment.fs.volume(folder).id) != from
        }
    }

    /// The items that a run takes and the folders that it changes.
    private static func folders(of plan: Plan) -> Set<ItemPath> {
        Set(plan.steps.flatMap { [$0.source, $0.target, $0.restore?.to].compactMap { $0 } + ($0.items ?? []).map(\.path) })
    }

    private static func overlap(_ one: Set<ItemPath>, _ other: Set<ItemPath>) -> Bool {
        func touches(_ one: Set<ItemPath>, _ other: Set<ItemPath>) -> Bool {
            one.contains { path in
                var place = path
                while !place.isRoot {
                    if other.contains(place) { return true }
                    place = place.parent
                }
                return false
            }
        }
        return touches(one, other) || touches(other, one)
    }

    // MARK: Undo

    /// Takes back the last run of this session that is not taken back yet. The step is then used
    /// up, also when some items could not go back (D21).
    @discardableResult
    public func undo(
        confirm: Bool = false, by gesture: UserGesture, _ options: CallCounter.Options = .init()
    ) async throws -> Task<RunResult, any Error> {
        try await startUndo(confirm: confirm, by: gesture, options).task
    }

    /// The same, with the plan that the undo follows.
    public func startUndo(
        confirm: Bool = false, by _: UserGesture, _ options: CallCounter.Options = .init()
    ) async throws -> (plan: Plan, task: Task<RunResult, any Error>) {
        guard let last = undoStack.last else {
            throw WerfError(.undoImpossible, detail: .nothingToUndo)
        }
        let plan = try UndoPlanner(fs: environment.fs).plan(last.items)
        if plan.steps.isEmpty {
            undoStack.removeLast()
            throw WerfError(.undoImpossible)
        }
        if plan.confirm == true, !confirm { throw WerfError(.declined, path: plan.warnings.first?.disk) }
        let place = undoStack.count - 1
        // An undo that broke off before its first change is not used up.
        let task = try await submit(.undo, plan, options) { [self] in
            undoStack.insert(last, at: min(place, undoStack.count))
        }
        undoStack.removeAll { $0.run == last.run }
        return (plan, task)
    }

    /// A run that nobody can undo, such as "Delete Now", does not stand before the ones that can.
    public func forgetUndo(_ run: RunID) { undoStack.removeAll { $0.run == run } }

    /// The run that an undo would take back.
    public var undoRun: RunID? { undoStack.last?.run }

    /// The plan that an undo would run now, so that a question can name what it does.
    public func nextUndo() throws -> (run: RunID, plan: Plan)? {
        try undoStack.last.map { ($0.run, try UndoPlanner(fs: environment.fs).plan($0.items)) }
    }

    // MARK: Items that another application delivers (6.12)

    /// A temporary folder on the target disk that only the other application writes in.
    public struct Delivery: Sendable {
        public let run: RunID
        public let folder: ItemPath
        /// What arrived, ready for a drop from another application.
        public let items: [ItemPath]
    }

    /// Takes in items that are not files yet. `deliver` writes them in the folder that it gets.
    /// The folder is in the journal before it is made. What arrives goes on through a plan like
    /// any other drop; then the caller ends the delivery with `end`.
    public func receive(
        _ names: [String], from app: String, into target: ItemPath, by _: UserGesture,
        deliver: @Sendable (ItemPath) async throws -> Void
    ) async throws -> Delivery {
        if isClosing { throw WerfError(.cancelled, detail: .quitting) }
        let fs = environment.fs
        let real = try fs.resolve(target)
        let id = RunID()
        let folder = real.appending(".werf-\(id.description.prefix(4))-0.incoming")
        let steps = names.enumerated().map { index, name in
            let name = ItemName.fromOutside(name)
            return Step(
                n: index + 1, kind: .copy, source: folder.appending(name), target: real.appending(name))
        }
        let header = JournalHeader(
            action: .receive, time: environment.clock.now,
            plan: Plan(id: id, origin: .user, steps: steps, app: app), incoming: folder)
        try environment.store.createJournal(id, firstLine: WerfJSON.encode(header))
        do {
            try fs.makeFolder(folder)
            try await deliver(folder)
            let items = try fs.list(folder).map(\.path)
            if items.isEmpty { throw WerfError(.nothingReceived) }
            return Delivery(run: id, folder: folder, items: items)
        } catch {
            try await end(Delivery(run: id, folder: folder, items: []))
            throw error is WerfError ? error : WerfError(.nothingReceived)
        }
    }

    /// Removes the temporary folder. When that fails the journal stays, and the next start does it.
    public func end(_ delivery: Delivery) async throws {
        let runner = Runner(environment, plan: Plan(id: delivery.run, origin: .user, steps: []))
        if let item = try runner.existing(delivery.folder) { try await runner.deleteTree(item) }
        try environment.store.removeJournal(delivery.run)
    }

    // MARK: Pause, go on, cancel, quit

    /// New values of the settings, for the runs that come after this.
    public func use(_ settings: Settings) { environment.settings = settings }

    /// Whether a run works on this disk or waits for it (6.13).
    public func uses(_ mount: ItemPath) -> Bool {
        entries.contains { $0.folders.contains { $0.isSameOrInside(mount) } }
    }

    /// "Quit now": every run stops as a cancel does, also those that wait.
    public func cancelAll() {
        isClosing = true
        for entry in entries { entry.control.cancel() }
    }

    /// The user wants to go on after all, so new work is taken again.
    public func reopen() { isClosing = false }

    /// The runs that `pause`, `resume` and `cancel` mean: the named one, else those that started,
    /// else those that wait.
    private func meant(_ id: RunID?) -> [Entry] {
        if let id { return entries.filter { $0.id == id } }
        let started = entries.filter { entry in !entry.blockers.contains { isOpen($0) } }
        return started.isEmpty ? entries : started
    }

    private func isOpen(_ id: RunID) -> Bool { entries.contains { $0.id == id } }

    /// These answer whether there was a run to act on.
    public func pause(_ id: RunID? = nil) -> Bool { act(id) { $0.pause() } }
    public func resume(_ id: RunID? = nil) -> Bool { act(id) { $0.resume() } }
    public func cancel(_ id: RunID? = nil) -> Bool { act(id) { $0.cancel() } }
    public func goOn(_ id: RunID? = nil) -> Bool { act(id) { $0.goOn() } }

    private func act(_ id: RunID?, _ change: (RunControl) -> Void) -> Bool {
        let meant = meant(id)
        for entry in meant { change(entry.control) }
        return !meant.isEmpty
    }

    /// "Finish and then quit": takes no new work, and lets a paused run go on (6.11).
    public func close() {
        isClosing = true
        for entry in entries { entry.control.resume() }
    }

    public var isEmpty: Bool { entries.isEmpty }

    /// Whether a run works now, and does not stand still because of a pause or a hold.
    public func isBusy(quickOnly: Bool = false) -> Bool {
        entries.contains { !(quickOnly && $0.isLong) && !isStuck($0) }
    }

    private func isStuck(_ entry: Entry) -> Bool {
        entry.control.isWaiting
            || entries.contains { entry.blockers.contains($0.id) && isStuck($0) }
    }

    /// Whether a run stands still because its disk is full.
    public var isWaitingForSpace: Bool { entries.contains { $0.control.isWaitingForSpace } }

    /// Whether a run is on its way to the point where it must hold.
    public var isBeforeHold: Bool { entries.contains { $0.control.holdIsAhead && !isStuck($0) } }

    /// Whether a run that works was asked to pause, and did not say yet that it stands still.
    public var isBeforePause: Bool {
        entries.contains { entry in entry.control.pauseIsAhead && !entry.blockers.contains { isOpen($0) } }
    }

    /// After a normal end the journals are not needed any more (5.3).
    public func removeJournals() throws {
        for run in closedJournals { try environment.store.removeJournal(run) }
        closedJournals = []
    }
}

/// Makes the reverse plan of a run (6.2).
struct UndoPlanner {
    let fs: any FileSystem

    func plan(_ items: [UndoItem]) throws -> Plan {
        var steps: [Step] = []
        var warnings: [Warning] = []
        var needsConfirm = false
        // Folders that a merge removed come first, the outer ones before the inner ones, for the
        // items go back into them.
        for item in items where item.removedFolder {
            guard let source = item.source else { continue }
            var step = Step(n: 0, kind: .makeFolder, target: source)
            step.details = item.details
            steps.append(step)
        }
        steps.sort { $0.target!.parts.count < $1.target!.parts.count }
        for item in items.reversed() {
            guard var step = step(for: item) else { continue }
            step.fingerprint = item.fingerprint
            step.restore = item.replaced
            step.copied = item.kind == .place ? nil : item.copied
            if step.kind == .trash { step.zip = item.zip }
            (step.tags, step.tagsBefore) = (item.tagsBefore, item.tags)
            if step.kind == .trash, let disk = try? fs.volume(item.final.parent), disk.trash == nil,
                item.source != nil
            {
                step.kind = .deleteNow
                needsConfirm = true
                let warning = Warning(.noTrash, disk: disk.mount)
                if !warnings.contains(warning) { warnings.append(warning) }
            }
            steps.append(step)
        }
        for index in steps.indices { steps[index].n = index + 1 }
        return Plan(origin: .user, steps: steps, warnings: warnings, confirm: needsConfirm ? true : nil)
    }

    private func step(for item: UndoItem) -> Step? {
        switch item.kind {
        case .copy, .duplicate:
            // A merge by copy changed nothing itself; its items have their own steps.
            guard item.fingerprint != nil else { return nil }
            var step = Step(n: 0, kind: .trash, source: item.final)
            step.original = item.source
            return step
        case .zip, .extract, .place:
            guard item.fingerprint != nil else { return nil }
            return Step(n: 0, kind: .trash, source: item.final)
        case .makeFolder, .makeFile:
            return Step(n: 0, kind: .trash, source: item.final)
        case .move, .rename, .trash:
            guard item.fingerprint != nil else { return nil }
            return Step(n: 0, kind: item.kind == .rename ? .rename : .move, source: item.final, target: item.source)
        case .setTags:
            return Step(n: 0, kind: .setTags, source: item.final)
        case .deleteNow:
            return nil
        }
    }
}
