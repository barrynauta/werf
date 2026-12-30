import Foundation

/// What an undo needs of an item that was done (6.2). It lives in memory only (Q13).
public struct UndoItem: Equatable, Sendable {
    var kind: StepKind
    var source: ItemPath?
    var final: ItemPath
    var fingerprint: Fingerprint?
    var copied: [CopiedItem]?
    /// The old item that was replaced, when it is in the Trash.
    var replaced: Restore?
    /// A folder that a merge emptied and removed.
    var removedFolder: Bool = false
    var details: FolderDetails?
    var tags: [FileTag]?
    var tagsBefore: [FileTag]?
    /// The zip that the item came out of.
    var zip: ItemPath?
}

/// Runs one accepted plan, item by item, by the order of work of ARCHITECTURE 6.2 (AD-03, AD-05).
///
/// An item is always in one of two phases. Until its new name is given, everything can be taken
/// back, and a cancel does that. From then on the item is finished, whatever is asked.
final class Runner {
    struct Environment: Sendable {
        var fs: any FileSystem
        var store: any StateStore
        var clock: any WerfClock
        var settings = Settings()
        var emit: @Sendable (RunEvent) -> Void = { _ in }
    }

    struct Halt: Error {
        var state: ItemState
        var reason: ErrorCode
        var detail: ErrorDetail?
        var left: [ItemPath]?
        var trashedTo: ItemPath?
        var keptAs: ItemPath?
        var refused: [RefusedName]?
    }
    struct Cancelled: Error {}

    let environment: Environment
    let action: RunAction
    let plan: Plan
    let control: RunControl
    let counter: CallCounter
    /// In a session a run waits when the disk is full; outside it, it is cancelled (FD12).
    let waitsWhenFull: Bool
    /// A session keeps its journals until it ends (5.3).
    let keepsJournal: Bool

    var results: [ItemResult]
    /// The place of each step number in the plan.
    private let places: [Int: Int]
    private(set) var undo: [UndoItem] = []
    private var moves: [MoveEntry] = []
    private var bytesDone: Int64 = 0
    private var bytesNow: Int64 = 0
    private let started: Duration
    private var idle: Duration = .zero
    /// Drawing follows real time, also when a test sets the clock (5.9).
    private var lastProgress = ContinuousClock.now
    private var isCancelled = false
    /// A temporary file is on a disk that is gone: the journal stays for the next recovery.
    private(set) var journalIsNeeded = false
    private var fullDisks: Set<String> = []
    /// Ends that the journal could not take, as with a full start disk. They go in before its next
    /// line, so no new item starts while one is missing (O6).
    private var owedLines: [JournalLine] = []
    /// The last line did not fit, so it is the disk of the journal that is full.
    private var journalIsFull = false
    /// The dates and tags of the folders of a merge, from before their items left.
    private var details: [Int: FolderDetails] = [:]
    /// The folders that this undo made again.
    private var madeFolders: Set<Int> = []
    /// The zip that the last step read, for the next one mostly reads the same.
    var openZip: (path: ItemPath, fingerprint: Fingerprint, tree: ZipTree)?

    var fs: any FileSystem { environment.fs }
    var planner: Planner { Planner(fs: fs, settings: environment.settings) }

    init(
        _ environment: Environment, action: RunAction = .run, plan: Plan,
        control: RunControl = RunControl(), counter: CallCounter = CallCounter(.init()),
        waitsWhenFull: Bool = false, keepsJournal: Bool = false
    ) {
        self.environment = environment
        self.action = action
        self.plan = plan
        self.control = control
        self.counter = counter
        self.waitsWhenFull = waitsWhenFull
        self.keepsJournal = keepsJournal
        started = environment.clock.working
        results = plan.steps.map { ItemResult($0) }
        places = Dictionary(zip(plan.steps.map(\.n), plan.steps.indices)) { first, _ in first }
    }

    // MARK: The run

    func run() async throws -> RunResult {
        if control.isCancelled { return finish(state: .cancelled) }
        if action == .undo, let result = undoIsImpossible() { return result }
        if action == .run, let sync = plan.sync, !planner.sourceIsThere(sync) {
            // The folder went away while this run waited in the queue (US-36/AC22).
            for step in plan.steps { record(step, Halt(state: .skipped, reason: .gone, detail: .sourceGone)) }
            return finish(state: .finished)
        }
        try await reach(RunPoint(call: 0))
        emitState(.running)
        let header = JournalHeader(action: action, time: environment.clock.now, plan: plan)
        try await perform(.journal, StatePlace.journal(plan.id)) {
            try environment.store.createJournal(plan.id, firstLine: WerfJSON.encode(header))
        }
        findFullDisks()
        for step in plan.children(of: nil) { try await runStep(step) }
        try await finishFolders(madeFolders)
        var end = JournalLine(.finished)
        end.state = isCancelled ? .cancelled : .finished
        if !journalIsNeeded { try await logOrOwe(end) }
        do { try await writeMoves(moves) } catch is WerfError {
            journalIsNeeded = true  // the next start takes the moves from the journal
        }
        if !keepsJournal, !journalIsNeeded { try await removeJournal() }
        return finish(state: isCancelled ? .cancelled : .finished)
    }

    func finish(state: RunState) -> RunResult {
        // The items inside a folder count only when the user chose to merge it.
        let merged = Set(plan.steps.filter { $0.choice == .merge }.map(\.n))
        let shown = zip(plan.steps, results).filter { $0.0.parent.map(merged.contains) ?? true }.map(\.1)
        let items = shown.map { item in
            var item = item
            if state == .cancelled, item.state == .pending {
                item.state = .cancelled
                item.reason = .cancelled
            }
            return item
        }
        var result = RunResult(
            run: plan.id, state: state, items: items, bytes: bytesDone, seconds: seconds)
        result.action = action
        result.plan = plan
        environment.emit(.result(result))
        return result
    }

    /// The folders that an undo made again get their dates and tags last, for the items that go
    /// back into them change the date (D22).
    func finishFolders(_ made: Set<Int>) async throws {
        let steps = plan.steps.filter { made.contains($0.n) && $0.details != nil }
        for step in steps.sorted(by: { $0.target!.parts.count > $1.target!.parts.count }) {
            guard let target = step.target, let details = step.details else { continue }
            do {
                try await perform(.setTags, target) { try fs.setDetails(details, on: target) }
            } catch is WerfError {
                continue  // the folder and its items are back; only a detail of it is not
            }
        }
    }

    private var seconds: Double {
        let time = (environment.clock.working - started - idle).components
        return Double(time.seconds) + Double(time.attoseconds) / 1e18
    }

    func writeMoves(_ entries: [MoveEntry]) async throws {
        guard !entries.isEmpty else { return }
        let book = MovesBook(
            store: environment.store, clock: environment.clock, days: environment.settings.movesDays)
        try await perform(.journal, StatePlace.moves) { try book.add(entries) }
    }

    func removeJournal() async throws {
        try await perform(.delete, StatePlace.journal(plan.id)) {
            try environment.store.removeJournal(plan.id)
        }
    }

    /// When no item of an undo can go back, nothing at all changes (US-9/AC5).
    private func undoIsImpossible() -> RunResult? {
        var halts: [Int: Halt] = [:]
        let folders = plan.steps.filter { $0.kind == .makeFolder }.compactMap(\.target)
        for var step in plan.steps where step.kind != .makeFolder {
            // A folder that this undo makes first is not there yet; then only the item is checked.
            if let target = step.target, folders.contains(where: target.isInside) { step.target = nil }
            do { _ = try prepare(step) } catch { halts[step.n] = halt(for: error, step) }
        }
        guard plan.steps.allSatisfy({ halts[$0.n] != nil || $0.kind == .makeFolder }) else { return nil }
        for step in plan.steps {
            if let halt = halts[step.n] {
                record(step, halt)
            } else {
                record(step, Halt(state: .skipped, reason: .undoImpossible))
            }
        }
        return finish(state: .finished)
    }

    /// Runs a step, and with a merge the steps inside it. A full disk pauses the run (4.10).
    private func runStep(_ step: Step) async throws {
        while true {
            await waitIfPaused()
            if isCancelled || control.isCancelled {
                isCancelled = true
                record(step, Halt(state: .cancelled, reason: .cancelled))
                for child in plan.children(of: step.n) where step.choice == .merge {
                    try await runStep(child)
                }
                return
            }
            if step.choice == .merge, step.kind == .move, let source = step.source {
                details[step.n] = details[step.n] ?? (try? fs.details(source))
            }
            update(step) { $0.state = .running }
            environment.emit(.item(plan.id, results[index(step)]))
            if step.choice == .merge {
                for child in plan.children(of: step.n) { try await runStep(child) }
            }
            try await runItem(step)
            emitProgress()
            guard results[index(step)].reason == .diskFull else { return }
            await pauseBecauseFull()
            if isCancelled { return }  // the item keeps its own reason
        }
    }

    private func pauseBecauseFull() async {
        if waitsWhenFull {
            control.pause(needsSpace: true)
            await waitIfPaused(reason: .diskFull)
        } else {
            emitState(.paused, reason: .diskFull)
            control.cancel()
        }
        if control.isCancelled { isCancelled = true }
    }

    private func runItem(_ step: Step) async throws {
        if step.choice == .merge, isCancelled { return record(step, Halt(state: .cancelled, reason: .cancelled)) }
        openItem = nil
        bytesNow = 0
        do {
            let done = try await change(step)
            bytesDone += done.bytes
            undo.append(done.undo)
            update(step) { item in
                item.state = .done
                item.reason = nil
                item.detail = nil
                item.target = step.target == nil ? nil : done.undo.final
                item.trashedTo = done.trashedTo ?? done.undo.replaced?.from
                item.keptAs = done.keptAs
                item.refused = done.refused.isEmpty ? nil : done.refused
                item.notKept = Property.allCases.filter { $0 != .rights && done.notKept.contains($0) }  // D22
            }
            try await end(step, move: moveEntry(step, done.undo))
        } catch let error where error is WerfError || error is Halt || error is Cancelled {
            if error is Cancelled { isCancelled = true }
            record(step, halt(for: error, step))
            if openItem != nil, !journalIsNeeded { try await end(step, move: nil) }
        }
        bytesNow = 0
        environment.emit(.item(plan.id, results[index(step)]))
    }

    /// The item that has a start line in the journal and no end line yet.
    private var openItem: Int?

    private func end(_ step: Step, move: MoveEntry?) async throws {
        var line = JournalLine(.end, n: step.n)
        line.result = results[index(step)]
        line.move = move
        if let move { moves.append(move) }
        try await logOrOwe(line)
        openItem = nil
    }

    func index(_ step: Step) -> Int { places[step.n]! }

    private func update(_ step: Step, _ change: (inout ItemResult) -> Void) { change(&results[index(step)]) }

    private func record(_ step: Step, _ halt: Halt) {
        update(step) { item in
            item.state = halt.state
            item.reason = halt.reason
            item.detail = halt.detail
            item.left = halt.left
            item.trashedTo = halt.trashedTo
            item.keptAs = halt.keptAs
            item.refused = halt.refused
        }
    }

    private func halt(for error: any Error, _ step: Step) -> Halt {
        var halt: Halt
        switch error {
        case let error as Halt: halt = error
        case let error as WerfError:
            // Any error of a disk that is not there any more has that one cause.
            halt =
                driveIsGone(step)
                ? Halt(state: .failed, reason: .gone, detail: .driveGone)
                : Halt(state: .failed, reason: error.code, detail: error.detail)
        default: halt = Halt(state: .cancelled, reason: .cancelled)
        }
        guard action == .undo, halt.state != .cancelled else { return halt }
        // An undo names one error, with the cause per item (4.10). What cannot go back stays.
        let causes: [ErrorCode: ErrorDetail] = [
            .nameClash: .placeTaken, .changedSince: .itemChanged, .gone: .itemGone,
            .noTrash: .noTrash, .noAccess: .noAccess,
        ]
        if halt.reason != .diskFull, halt.reason != .undoImpossible {
            halt.detail = halt.detail ?? causes[halt.reason]
            halt.reason = .undoImpossible
        }
        return halt
    }

    func moveEntry(_ step: Step, _ item: UndoItem) -> MoveEntry? {
        guard let source = step.source, let fingerprint = item.fingerprint else { return nil }
        let kind: MoveEntry.Kind
        switch step.kind {
        case .copy, .duplicate, .extract, .place: kind = .copy
        case .move: kind = .move
        case .rename: kind = .rename
        case .trash: kind = .trash
        case .makeFolder, .makeFile, .deleteNow, .setTags, .zip: return nil
        }
        return MoveEntry(
            id: "\(plan.id)-\(step.n)", run: plan.id, time: environment.clock.now, kind: kind,
            itemKind: (try? fs.read(item.final).kind) ?? .file, source: source, target: item.final,
            fingerprint: fingerprint, app: plan.app, plugin: plan.plugin)
    }

    // MARK: One item

    struct Prepared {
        var source: Item
        /// The item that the user chose to replace.
        var old: Item?
        var final: ItemPath
        var canRename: Bool
    }

    private struct Done {
        var undo: UndoItem
        var bytes: Int64 = 0
        var notKept: Set<Property> = []
        var trashedTo: ItemPath?
        var keptAs: ItemPath?
        var refused: [RefusedName] = []
    }

    private func change(_ step: Step) async throws -> Done {
        if step.choice == .skip { throw Halt(state: .skipped, reason: .nameClash) }
        if step.why == .extra { try checkExtra(step) }
        if let refused = step.refused { throw WerfError(refused, path: step.source ?? step.target) }
        try await checkpoint()
        switch step.kind {
        case .makeFolder, .makeFile:
            return try await makeItem(step)
        case .deleteNow:
            return try await deleteItem(step)
        case .setTags:
            return try await changeTags(step)
        case .zip:
            return try await makeZip(step)
        case .extract:
            return step.choice == .merge ? Done(undo: UndoItem(kind: .extract, source: step.source, final: step.target ?? .root)) : try await unpack(step)
        case .copy, .move, .rename, .duplicate, .trash, .place:
            if step.choice == .merge { return try await finishMerge(step) }
            let prepared = try prepare(step)
            if step.kind == .trash { return try await trashItem(step, prepared) }
            let moves = [.move, .rename, .place].contains(step.kind)
            return moves && prepared.canRename
                ? try await renameItem(step, prepared)
                : try await copyItem(step, prepared, removing: moves)
        }
    }

    /// A folder that a plan made has another date once this run took its items back. Only when it is
    /// empty then, it goes away as well.
    private func isEmptiedFolder(_ step: Step, _ source: Item) throws -> Bool {
        guard action == .undo || plan.origin == .putBack, step.zip == nil, step.kind == .trash, step.original == nil, source.kind == .folder,
            step.fingerprint?.mark == source.fingerprint.mark
        else { return false }
        return try fs.list(source.path).isEmpty
    }

    /// Checks the item and its target again, just before the change (6.1, rules 4 and 6).
    private func prepare(_ step: Step) throws -> Prepared {
        guard let path = step.kind == .extract ? step.zip : step.source else { throw WerfError(.notUnderstood) }
        if driveIsGone(step) { throw Halt(state: .failed, reason: .gone, detail: .driveGone) }
        let source: Item
        do {
            source = try fs.read(path)
            guard try fs.resolve(path.parent) == path.parent else { throw WerfError(.changedSince) }
        } catch let error as WerfError where [.gone, .changedSince].contains(error.code) {
            throw Halt(state: .skipped, reason: error.code)
        }
        // Copies that an undo deletes for good are checked file by file, as they go.
        let isCheckedLater = step.kind == .deleteNow && step.copied != nil
        // New contents do not matter for the tags, but it must be the same item.
        let hasOther = step.kind == .setTags && step.fingerprint.map { $0.mark != source.fingerprint.mark } ?? false
        if hasOther { throw Halt(state: .skipped, reason: .changedSince) }
        if step.kind == .setTags { return Prepared(source: source, final: path, canRename: true) }
        guard try isCheckedLater || step.fingerprint == nil || step.fingerprint == source.fingerprint || isEmptiedFolder(step, source),
            try isCheckedLater || step.copied.map({ try isUnchanged($0, at: path) }) ?? true
        else { throw Halt(state: .skipped, reason: .changedSince) }
        if let restore = step.restore {
            guard let old = try? fs.read(restore.from), old.fingerprint == restore.fingerprint else {
                throw Halt(state: .skipped, reason: .gone)
            }
        }
        if [.move, .rename, .trash, .deleteNow, .place].contains(step.kind), !fs.mayRemove(source.path) {
            throw WerfError(.noAccess, path: path)
        }
        guard let target = step.target else {
            if step.kind == .trash, try fs.volume(path.parent).trash == nil {
                throw WerfError(.noTrash, path: path)
            }
            return Prepared(source: source, final: path, canRename: true)
        }
        let isFolder = try step.kind == .extract ? zipNode(step).isFolder : source.kind == .folder
        var final = target
        let folder = try fs.read(target.parent)
        guard try fs.resolve(target.parent) == target.parent,
            step.targetFolder.map({ $0 == folder.fingerprint.mark }) ?? true
        else { throw Halt(state: .skipped, reason: .changedSince) }
        var old = try existing(target)
        if old?.path == source.path { old = nil }  // only the capitals of the name change
        switch step.choice {
        case .replace:
            guard let seen = old, seen.fingerprint == step.targetFingerprint else {
                throw Halt(state: .skipped, reason: .changedSince)
            }
        case .keepBoth:
            final = try planner.freeName(target, style: .copy, isFolder: isFolder)
            old = nil
        default:
            if old != nil, step.freeName == true {
                final = try nextName(step, isFolder: isFolder)
                old = nil
            }
            if old != nil { throw Halt(state: .skipped, reason: .nameClash) }
        }
        let isSameDisk = folder.fingerprint.volume == source.fingerprint.volume
        return Prepared(source: source, old: old, final: final, canRename: isSameDisk)
    }

    private func nextName(_ step: Step, isFolder: Bool) throws -> ItemPath {
        guard let target = step.target else { throw WerfError(.notUnderstood) }
        switch step.kind {
        case .makeFolder: return try planner.freeName(target.sibling(step.baseName ?? Planner.newFolder), style: .number, isFolder: true)
        case .zip, .extract: return try planner.freeName(target.sibling(step.baseName ?? target.name), style: .number, isFolder: isFolder)
        case .makeFile: return try planner.freeName(target.sibling(step.baseName ?? Planner.newFile), style: .number, isFolder: false)
        default:
            let name = step.kind == .duplicate ? step.source?.name : nil
            return try planner.freeName(target.sibling(name ?? target.name), style: .copy, isFolder: isFolder)
        }
    }

    func existing(_ path: ItemPath) throws -> Item? {
        do { return try fs.read(path) } catch let error as WerfError where error.code == .gone { return nil }
    }

    /// Whether a disk that the plan knew is not at its place any more.
    func driveIsGone(_ step: Step) -> Bool {
        func isGone(_ folder: ItemPath?, _ volume: String?) -> Bool {
            guard let volume, var place = folder else { return false }
            while true {
                if let disk = try? fs.volume(place) { return disk.id != volume }
                if place.isRoot { return true }
                place = place.parent
            }
        }
        return isGone(step.source?.parent, step.fingerprint?.volume)
            || isGone(step.target?.parent, step.targetFolder?.volume)
    }

    private func start(_ step: Step, temporary: ItemPath? = nil, old: Item? = nil, final: ItemPath?) async throws {
        var line = JournalLine(.start, n: step.n)
        line.temporary = temporary
        line.old = final.map { hiddenName(step, in: $0.parent, "old") }
        line.final = final
        line.replaces = old?.fingerprint
        line.targetVolume = try final.map { try fs.volume($0.parent).id }
        line.details = details[step.n]
        try await log(line)
        openItem = step.n
    }

    private func hiddenName(_ step: Step, in folder: ItemPath, _ ending: String) -> ItemPath {
        folder.appending(".werf-\(plan.id.description.prefix(4))-\(step.n).\(ending)")
    }

    private func renameItem(_ step: Step, _ item: Prepared) async throws -> Done {
        try await start(step, old: item.old, final: item.final)
        try await checkpoint()
        let placed = try await place(step, item, from: item.source.path)
        try await bringBack(step)
        return Done(
            undo: undoItem(step, item, placed), bytes: item.source.kind == .file ? item.source.size : 0,
            keptAs: placed.keptOld)
    }

    private func undoItem(_ step: Step, _ item: Prepared, _ placed: Placed) -> UndoItem {
        var undo = UndoItem(kind: step.kind, source: item.source.path, final: placed.final)
        undo.fingerprint = try? fs.read(placed.final).fingerprint
        if let old = item.old, let trash = placed.trashedOld {
            undo.replaced = Restore(from: trash, to: old.path, fingerprint: old.fingerprint)
        }
        return undo
    }

    private func copyItem(_ step: Step, _ item: Prepared, removing: Bool) async throws -> Done {
        try checkSpaceOnce(item.final)
        let temporary = try temporaryName(step, in: item.final.parent)
        try await start(step, temporary: temporary, old: item.old, final: item.final)
        var copied: [CopiedItem] = []
        var notKept: Set<Property> = []
        do {
            try await copyTree(item.source, to: temporary, below: [], &copied, &notKept)
            if removing || item.old != nil { try fs.flush(temporary) }
            var line = JournalLine(.copied, n: step.n)
            line.fingerprint = try fs.read(temporary).fingerprint
            try await log(line)
            if let old = item.old, try existing(old.path)?.fingerprint != old.fingerprint {
                throw Halt(state: .skipped, reason: .changedSince)
            }
            try await checkpoint()
        } catch let error where error is WerfError || error is Halt || error is Cancelled {
            try await discard(temporary, step)
            throw error
        }
        let placed: Placed
        do {
            placed = try await place(step, item, from: temporary)
        } catch let error where error is WerfError || error is Halt {
            try await discard(temporary, step)
            throw error
        }
        var undo = undoItem(step, item, placed)
        undo.copied = copied
        if let index = copied.firstIndex(where: \.below.isEmpty), let now = undo.fingerprint {
            undo.copied?[index].copy = now
        }
        if removing {
            let rest = try await remove(copied.map { ($0.below, $0.original) }, at: item.source.path)
            if !rest.left.isEmpty {
                throw Halt(
                    state: .failed, reason: rest.error ?? .changedSince, left: rest.left, trashedTo: step.restore?.from)
            }
        }
        // Only now is the place free for the old item of an undone replace.
        try await bringBack(step)
        return Done(undo: undo, bytes: bytesNow, notKept: notKept, keptAs: placed.keptOld)
    }

    private func temporaryName(_ step: Step, in folder: ItemPath) throws -> ItemPath {
        let name = hiddenName(step, in: folder, "partial")
        return try existing(name) == nil ? name : name.sibling(".werf-\(plan.id)-\(step.n).partial")
    }

    // MARK: Zip files (6.8)

    /// Unpacks an item, or a whole zip, under a temporary name. It gets its own name when all of it
    /// is there, so no half unpacked folder ever shows.
    private func unpack(_ step: Step) async throws -> Done {
        let item = try prepare(step)
        let node = try zipNode(step)
        guard let zip = step.zip else { throw WerfError(.notUnderstood) }
        if fs.isOnlineOnly(zip) {
            environment.emit(.downloading(plan.id, zip))
            try await fs.download(zip) { try await checkpoint() }
        }
        if try fs.volume(item.final.parent).free < node.tree.size(of: node.index) { throw WerfError(.diskFull, path: item.final) }
        let temporary = try temporaryName(step, in: item.final.parent)
        try await start(step, temporary: temporary, old: item.old, final: item.final)
        var unpacker = Unpacker(node: node, zip: zip, temporary: temporary)
        var copied: [CopiedItem] = []
        do {
            try await unpacker.run(in: self)
            copied = try copies(at: temporary, below: [])
            try fs.flush(temporary)
            try await logCopied(step, temporary, replacing: item.old)
        } catch let error where error is WerfError || error is Halt || error is Cancelled {
            try await discard(temporary, step)
            throw error
        }
        let done = try await finishNew(step, item, temporary, copied: copied)
        return Done(undo: done.undo, bytes: bytesNow, keptAs: done.keptAs, refused: unpacker.refused)
    }

    /// The new contents are complete: writes that down, and looks once more at what they replace.
    private func logCopied(_ step: Step, _ temporary: ItemPath, replacing old: Item?) async throws {
        var line = JournalLine(.copied, n: step.n)
        line.fingerprint = try fs.read(temporary).fingerprint
        try await log(line)
        if let old, try existing(old.path)?.fingerprint != old.fingerprint { throw Halt(state: .skipped, reason: .changedSince) }
        try await checkpoint()
    }

    private func finishNew(_ step: Step, _ item: Prepared, _ temporary: ItemPath, copied: [CopiedItem]?) async throws -> Done {
        let placed: Placed
        do { placed = try await place(step, item, from: temporary) } catch let error where error is WerfError || error is Halt {
            try await discard(temporary, step)
            throw error
        }
        var undo = undoItem(step, item, placed)
        undo.source = step.source ?? step.items?.first?.path
        (undo.copied, undo.zip) = (copied, step.zip)
        if let index = copied?.firstIndex(where: \.below.isEmpty), let now = undo.fingerprint { undo.copied?[index].copy = now }
        return Done(undo: undo, bytes: bytesNow, keptAs: placed.keptOld)
    }

    /// Everything below a place that Werf just made, the deepest first.
    private func copies(at place: ItemPath, below: [String]) throws -> [CopiedItem] {
        let item = try fs.read(place)
        var copied: [CopiedItem] = []
        if item.kind == .folder {
            for child in try fs.list(place) { copied += try copies(at: child.path, below: below + [child.path.name]) }
        }
        return copied + [CopiedItem(below: below, kind: item.kind, original: item.fingerprint, copy: item.fingerprint)]
    }

    /// Makes a zip of the items as they are now. When one of them changes meanwhile there is no zip.
    private func makeZip(_ step: Step) async throws -> Done {
        guard let target = step.target, let wanted = step.items else { throw WerfError(.notUnderstood) }
        if driveIsGone(step) { throw Halt(state: .failed, reason: .gone, detail: .driveGone) }
        let folder = try fs.read(target.parent)
        guard try fs.resolve(target.parent) == target.parent, step.targetFolder.map({ $0 == folder.fingerprint.mark }) ?? true
        else { throw Halt(state: .skipped, reason: .changedSince) }
        let sources = try sources(of: wanted)
        for source in sources where fs.isOnlineOnly(source.item.path) {
            environment.emit(.downloading(plan.id, source.item.path))
            try await fs.download(source.item.path) { try await checkpoint() }
        }
        let final = try existing(target) == nil ? target : try nextName(step, isFolder: false)
        let temporary = try temporaryName(step, in: final.parent)
        let item = Prepared(source: sources[0].item, final: final, canRename: false)
        try await start(step, temporary: temporary, final: final)
        do {
            let bytes = sources.reduce(0) { $0 + $1.item.size }
            do {
                try await perform(.zipWrite, temporary, bytes: bytes) {
                    try await fs.writeZip(sources, to: temporary) { done in try await blockDone(done, before: 0) }
                }
            } catch let error as WerfError where error.code != .diskFull && error.path != temporary {
                throw Halt(state: .failed, reason: error.code, left: error.path.map { [$0] })
            }
            let now = try self.sources(of: wanted)
            if let changed = Self.firstChange(sources, now) { throw Halt(state: .failed, reason: .changedSince, left: [changed]) }
            try await logCopied(step, temporary, replacing: nil)
        } catch let error where error is WerfError || error is Halt || error is Cancelled {
            try await discard(temporary, step)
            throw error
        }
        return try await finishNew(step, item, temporary, copied: nil)
    }

    /// The items for a zip as they are now. One that is not the one of the plan, or that cannot be
    /// read, is named.
    private func sources(of wanted: [ZippedItem]) throws -> [ZipSource] {
        do {
            let items = try wanted.map { one in
                guard let item = try existing(one.path) else { throw WerfError(.gone, path: one.path) }
                let isSame = item.kind == .folder ? item.fingerprint.mark == one.fingerprint.mark : item.fingerprint == one.fingerprint
                guard isSame else { throw WerfError(.changedSince, path: one.path) }
                return item
            }
            let sources = try fs.zipSources(items)
            if let odd = sources.first(where: { $0.item.kind == .other }) { throw WerfError(.cannotKeep, path: odd.item.path) }
            return sources
        } catch let error as WerfError {
            throw Halt(state: .failed, reason: error.code, left: error.path.map { [$0] })
        }
    }

    /// The first item that is not the same in both lists. Of a folder only its contents count: the
    /// date of a folder also changes by what stays out of the zip.
    private static func firstChange(_ old: [ZipSource], _ new: [ZipSource]) -> ItemPath? {
        for (one, other) in zip(old, new) {
            if one.item.path != other.item.path || one.item.kind != other.item.kind { return one.item.path }
            let isFolder = one.item.kind == .folder
            if isFolder ? one.item.fingerprint.mark != other.item.fingerprint.mark : one.item.fingerprint != other.item.fingerprint {
                return one.item.path
            }
        }
        return old.count == new.count ? nil : (old.count > new.count ? old[new.count] : new[old.count]).item.path
    }

    /// Between two blocks of a copy, a zip or an unpacked item.
    func blockDone(_ done: Int64, before: Int64) async throws -> Int64 {
        bytesNow = before + done
        try await reach(RunPoint(call: counter.next, bytes: done))
        try await checkpoint()
        if ContinuousClock.now - lastProgress > .milliseconds(250) { emitProgress() }
        return counter.room(after: done, block: Self.block)
    }

    var bytesOfItem: Int64 { bytesNow }

    /// An extra item goes only when the other folder can be read and still has no such item, and only
    /// to a Trash (US-36/AC12, AC23).
    private func checkExtra(_ step: Step) throws {
        guard let sync = plan.sync, let item = step.source else { throw WerfError(.notUnderstood) }
        do { try planner.checkExtra(item, sync) } catch let error as WerfError {
            throw Halt(state: .skipped, reason: error.code, detail: error.detail)
        }
        if try fs.volume(item.parent).trash == nil { throw Halt(state: .skipped, reason: .noTrash) }
    }

    private func copyTree(
        _ source: Item, to target: ItemPath, below: [String],
        _ copied: inout [CopiedItem], _ notKept: inout Set<Property>
    ) async throws {
        try await checkpoint()
        switch source.kind {
        case .folder:
            try await perform(.makeFolder, target) { try fs.makeFolder(target) }
            for child in try fs.list(source.path) {
                let name = child.path.name
                try await copyTree(child, to: target.appending(name), below: below + [name], &copied, &notKept)
            }
            notKept.formUnion(
                try await perform(.setTags, target) { try fs.finishFolder(target, like: source.path) })
        case .file, .link:
            let disk = try fs.volume(target.parent)
            if disk.canClone, disk.id == source.fingerprint.volume {
                notKept.formUnion(
                    try await perform(.clone, target, from: source.path, bytes: source.size) {
                        try fs.clone(source.path, to: target)
                    })
                bytesNow += source.size
            } else {
                if source.size > disk.free { throw WerfError(.diskFull, path: target) }
                notKept.formUnion(try await copyBlocks(source, to: target))
            }
            // The original must be the same after the copy as before it.
            guard try existing(source.path)?.fingerprint == source.fingerprint else {
                throw Halt(state: .failed, reason: .changedSince)
            }
        case .other:
            throw WerfError(.cannotKeep, path: source.path)
        }
        let copy = try fs.read(target).fingerprint
        if source.kind == .file, copy.size != source.size { throw WerfError(.changedSince, path: source.path) }
        copied.append(
            CopiedItem(below: below, kind: source.kind, original: source.fingerprint, copy: copy))
    }

    private static let block: Int64 = 1 << 20

    private func copyBlocks(_ source: Item, to target: ItemPath) async throws -> [Property] {
        if fs.isOnlineOnly(source.path) {
            environment.emit(.downloading(plan.id, source.path))
            try await fs.download(source.path) { try await checkpoint() }
        }
        let before = bytesNow
        return try await perform(.copy, target, from: source.path, bytes: source.size) {
            try await fs.copy(source.path, to: target) { done in try await blockDone(done, before: before) }
        }
    }

    private struct Placed {
        var final: ItemPath
        var trashedOld: ItemPath?
        /// The old item under its second name, when it could not be deleted.
        var keptOld: ItemPath?
    }

    /// Gives an item its final name. An old item goes away first, and comes back when this fails.
    private func place(_ step: Step, _ item: Prepared, from path: ItemPath) async throws -> Placed {
        var final = item.final
        var awayTo: ItemPath?
        var isInTrash = false
        if let old = item.old {
            isInTrash = try fs.volume(final.parent).trash != nil
            awayTo = try await putAway(step, old)
        }
        while true {
            do {
                try await rename(path, to: final, isPlacing: path != item.source.path)
                break
            } catch let error as WerfError {
                if error.code == .nameClash, step.choice == .keepBoth || step.freeName == true {
                    final = try nextName(step, isFolder: step.kind == .extract ? zipNode(step).isFolder : item.source.kind == .folder)
                    try await start(step, temporary: path == item.source.path ? nil : path, final: final)
                    continue
                }
                guard let awayTo, let old = item.old else {
                    if error.code != .nameClash { throw error }
                    throw Halt(state: .skipped, reason: .nameClash)
                }
                if error.code != .nameClash, try await putOldBack(awayTo, to: old.path) { throw error }
                // Another program took the name: both items stay, and both are named.
                throw Halt(
                    state: .skipped, reason: error.code, trashedTo: isInTrash ? awayTo : nil, keptAs: awayTo)
            }
        }
        var keptOld: ItemPath?
        if let awayTo, !isInTrash {
            do {
                try await perform(.delete, awayTo) { try fs.delete(awayTo) }
            } catch is WerfError {
                keptOld = awayTo
            }
        }
        return Placed(final: final, trashedOld: isInTrash ? awayTo : nil, keptOld: keptOld)
    }

    private func putAway(_ step: Step, _ old: Item) async throws -> ItemPath {
        let place: ItemPath
        if try fs.volume(old.path.parent).trash != nil {
            place = try await moveToTrash(old.path)
        } else {
            place = hiddenName(step, in: old.path.parent, "old")
            try await perform(.rename, place, from: old.path) { try fs.rename(old.path, to: place) }
        }
        var line = JournalLine(.oldMoved, n: step.n)
        line.final = place
        do { try await log(line) } catch let error as WerfError {
            // Nothing took its place yet, so it can simply go back.
            if try await putOldBack(place, to: old.path) { throw error }
            throw Halt(
                state: .failed, reason: error.code,
                trashedTo: place.parent == old.path.parent ? nil : place, keptAs: place)
        }
        return place
    }

    /// Answers whether the old item is back.
    func putOldBack(_ place: ItemPath, to path: ItemPath) async throws -> Bool {
        do {
            try await rename(place, to: path, isPlacing: false)
            return true
        } catch is WerfError {
            return false
        }
    }

    private func moveToTrash(_ path: ItemPath) async throws -> ItemPath {
        var place = path
        try await perform(.trash, path, to: { place }) { place = try fs.trash(path) }
        return place
    }

    func rename(_ path: ItemPath, to target: ItemPath, isPlacing: Bool) async throws {
        let trash = try fs.volume(path.parent).trash
        let name: CallName = isPlacing ? .place : trash.map(path.isInside) == true ? .untrash : .rename
        try await perform(name, target, from: path) { try fs.rename(path, to: target) }
    }

    /// An undo of a replace: the old item leaves the Trash for its own place.
    func bringBack(_ step: Step) async throws {
        guard let restore = step.restore else { return }
        do {
            try await rename(restore.from, to: restore.to, isPlacing: false)
        } catch let error as WerfError {
            throw Halt(state: .failed, reason: error.code, trashedTo: restore.from)
        }
    }

    private func trashItem(_ step: Step, _ item: Prepared) async throws -> Done {
        try await start(step, final: nil)
        let place = try await moveToTrash(item.source.path)
        try await bringBack(step)
        var undo = UndoItem(kind: .trash, source: item.source.path, final: place)
        undo.fingerprint = try? fs.read(place).fingerprint
        return Done(undo: undo, trashedTo: place)
    }

    private func makeItem(_ step: Step) async throws -> Done {
        guard var target = step.target else { throw WerfError(.notUnderstood) }
        let isFolder = step.kind == .makeFolder
        if driveIsGone(step) { throw Halt(state: .failed, reason: .gone, detail: .driveGone) }
        if action == .undo, try existing(target)?.kind == .folder {
            return Done(undo: UndoItem(kind: step.kind, final: target))
        }
        try await start(step, final: target)
        while true {
            do {
                try await perform(isFolder ? .makeFolder : .makeFile, target) {
                    if isFolder { try fs.makeFolder(target) } else { try fs.makeFile(target) }
                }
                break
            } catch let error as WerfError where error.code == .nameClash {
                guard step.freeName == true else { throw Halt(state: .skipped, reason: .nameClash) }
                target = try nextName(step, isFolder: isFolder)
            }
        }
        var undo = UndoItem(kind: step.kind, final: target)
        undo.fingerprint = try? fs.read(target).fingerprint
        if action == .undo { madeFolders.insert(step.n) }
        return Done(undo: undo)
    }

    /// After the items of a merge: a source folder that is empty now goes away, with a move.
    private func finishMerge(_ step: Step) async throws -> Done {
        guard let source = step.source, let target = step.target else { throw WerfError(.notUnderstood) }
        if driveIsGone(step) { throw Halt(state: .failed, reason: .gone, detail: .driveGone) }
        var undo = UndoItem(kind: step.kind, source: source, final: target)
        guard step.kind == .move else { return Done(undo: undo) }
        let left = try fs.list(source).map(\.path)
        guard left.isEmpty else {
            // The items that stay have their own line; the folder stays because of them.
            throw Halt(state: .skipped, reason: .nameClash, left: left)
        }
        try await start(step, final: target)
        try await perform(.delete, source) { try fs.delete(source) }
        undo.removedFolder = true
        undo.details = details[step.n]
        return Done(undo: undo)
    }

    // MARK: Tags

    /// All tags of an item change in one call. Tags that another program set in the meantime stay.
    private func changeTags(_ step: Step) async throws -> Done {
        let source = try prepare(step).source
        guard let tags = step.tags, let before = step.tagsBefore else { throw WerfError(.notUnderstood) }
        guard try fs.tags(source.path) == before else { throw Halt(state: .skipped, reason: .changedSince) }
        try await start(step, final: source.path)
        try await perform(.setTags, source.path) { try fs.setTags(tags, on: source.path) }
        var undo = UndoItem(kind: .setTags, source: source.path, final: source.path)
        (undo.fingerprint, undo.tags, undo.tagsBefore) = (source.fingerprint, tags, before)
        return Done(undo: undo)
    }

    // MARK: Deleting

    private func deleteItem(_ step: Step) async throws -> Done {
        let item = try prepare(step)
        try await start(step, final: nil)
        if let copied = step.copied {
            let left = try await removeCopies(step, copied, at: item.source.path)
            if !left.isEmpty { throw Halt(state: .skipped, reason: .changedSince, left: left) }
        } else {
            try await deleteTree(item.source)
        }
        return Done(undo: UndoItem(kind: .deleteNow, source: item.source.path, final: item.source.path))
    }

    /// Undo of a copy on a disk without a Trash: only what Werf copied, only while it is
    /// unchanged, and only while its original is there.
    func removeCopies(_ step: Step, _ copied: [CopiedItem], at path: ItemPath) async throws -> [ItemPath] {
        var alone: [ItemPath] = []
        let safe = try copied.filter { item in
            // The items of a zip are there as long as the zip is.
            if let zip = step.zip { return try existing(zip) != nil }
            guard let original = step.original else { return false }
            if try item.kind == .folder || existing(original.appending(parts: item.below)) != nil {
                return true
            }
            alone.append(path.appending(parts: item.below))
            return false
        }
        let rest = try await remove(safe.map { ($0.below, $0.copy) }, at: path).left
        return alone + rest.filter { !alone.contains($0) }
    }

    /// Deletes the known items below a place, one by one, the deepest first. What is new or changed
    /// stays, and so does every folder that is not empty.
    private func remove(
        _ known: [(below: [String], fingerprint: Fingerprint)], at top: ItemPath
    ) async throws -> (left: [ItemPath], error: ErrorCode?) {
        var left: [ItemPath] = []
        var failure: ErrorCode?
        for (below, fingerprint) in known {
            let path = top.appending(parts: below)
            do {
                guard let item = try existing(path) else { continue }
                if item.kind == .folder {
                    let inside = try fs.list(path).map(\.path)
                    guard inside.isEmpty else {
                        left += inside.filter { child in !left.contains { $0.isSameOrInside(child) } }
                        continue
                    }
                } else if item.fingerprint != fingerprint {
                    left.append(path)
                    continue
                }
                try await perform(.delete, path) { try fs.delete(path) }
            } catch let error as WerfError {
                failure = failure ?? error.code
                left.append(path)
            }
        }
        return (left, failure)
    }

    /// Deletes an item with everything in it, for the user's final delete and for Werf's own
    /// temporary items. It never crosses into another disk.
    func deleteTree(_ item: Item) async throws {
        if item.kind == .folder {
            for child in try fs.list(item.path) {
                guard child.fingerprint.volume == item.fingerprint.volume else {
                    throw WerfError(.noAccess, path: child.path)
                }
                try await deleteTree(child)
            }
        }
        try await perform(.delete, item.path) { try fs.delete(item.path) }
    }

    /// Removes a temporary item. When its disk is gone, the journal stays, so that the next
    /// recovery removes it.
    private func discard(_ temporary: ItemPath, _ step: Step) async throws {
        do {
            if driveIsGone(step) { throw WerfError(.gone) }
            if let item = try existing(temporary) { try await deleteTree(item) }
        } catch is WerfError {
            journalIsNeeded = true
        }
    }

    private func isUnchanged(_ copied: [CopiedItem], at path: ItemPath) throws -> Bool {
        var known = Set<ItemPath>()
        for item in copied {
            let place = path.appending(parts: item.below)
            known.insert(place)
            guard let now = try existing(place), now.fingerprint == item.copy else { return false }
            if now.kind == .folder {
                // Deeper items come first in the list, so the known ones are all in already.
                guard try fs.list(place).allSatisfy({ known.contains($0.path) }) else { return false }
            }
        }
        return true
    }

    // MARK: Space

    /// The first item for a disk that has no room for the whole run fails before anything is
    /// copied; that pauses the run (4.10, "checked before the start").
    private func findFullDisks() {
        var needed: [String: Int64] = [:]
        for step in plan.steps where [.copy, .move, .duplicate, .place].contains(step.kind) {
            guard step.choice != .skip, step.choice != .merge, let source = step.source,
                step.parent.map({ p in plan.steps.contains { $0.n == p && $0.choice == .merge } }) ?? true,
                let item = try? fs.read(source), let folder = step.target?.parent,
                let disk = try? fs.volume(folder)
            else { continue }
            let isSameDisk = disk.id == item.fingerprint.volume
            if isSameDisk, disk.canClone || step.kind == .move || step.kind == .place { continue }
            needed[disk.id, default: 0] += size(of: item)
            if needed[disk.id, default: 0] > disk.free { fullDisks.insert(disk.id) }
        }
    }

    private func size(of item: Item) -> Int64 {
        guard item.kind == .folder else { return item.size }
        return ((try? fs.list(item.path)) ?? []).reduce(0) { $0 + size(of: $1) }
    }

    private func checkSpaceOnce(_ target: ItemPath) throws {
        if !fullDisks.isEmpty, let id = try? fs.volume(target.parent).id, fullDisks.remove(id) != nil {
            throw WerfError(.diskFull, path: target)
        }
    }

    // MARK: Calls, points and events

    func log(_ line: JournalLine) async throws {
        while let owed = owedLines.first {
            try await write(owed)
            owedLines.removeFirst()
        }
        try await write(line)
    }

    /// For what is done on disk already: a journal that takes no line must not make it look undone,
    /// nor cost the user the undo of the run.
    private func logOrOwe(_ line: JournalLine) async throws {
        do { try await log(line) } catch is WerfError { owedLines.append(line) }
    }

    private func write(_ line: JournalLine) async throws {
        journalIsFull = true
        try await perform(.journal, StatePlace.journal(plan.id)) {
            try environment.store.appendJournal(plan.id, line: WerfJSON.encode(line))
        }
        journalIsFull = false
    }

    /// Every change on disk goes through here, so that each has its number (5.8).
    @discardableResult
    func perform<T>(
        _ name: CallName, _ path: ItemPath, from: ItemPath? = nil, to: () -> ItemPath? = { nil },
        bytes: Int64? = nil, _ change: () async throws -> T
    ) async throws -> T {
        let value = try await change()
        let n = counter.add(name, bytes: bytes)
        if counter.options.trace {
            environment.emit(.call(Call(n: n, call: name, path: path, from: from, to: to(), bytes: bytes)))
        }
        try await reach(RunPoint(call: n))
        return value
    }

    private func reach(_ point: RunPoint) async throws {
        if counter.options.stopAfter == point { try counter.stop() }
        guard counter.options.pauseAt == point else { return }
        control.hold()
        let from = environment.clock.working
        await control.wait(forHold: true) {
            emitProgress()
            environment.emit(.held(.init(run: plan.id, at: point.text, bytes: bytesDone + bytesNow)))
        }
        idle += environment.clock.working - from
        await waitIfPaused()
    }

    private func waitIfPaused(reason: ErrorCode? = nil) async {
        guard control.isPaused else { return }
        let from = environment.clock.working
        await control.wait { emitState(.paused, reason: reason) }
        idle += environment.clock.working - from
        if !control.isCancelled { emitState(.running) }
    }

    /// A moment at which the item can still be taken back.
    private func checkpoint() async throws {
        await waitIfPaused()
        if control.isCancelled {
            if !isCancelled { emitState(.stopping) }
            throw Cancelled()
        }
    }

    func emitState(_ state: RunState, reason: ErrorCode? = nil) {
        let isPaused = state == .paused
        environment.emit(
            .state(
                .init(
                    run: plan.id, state: state, reason: reason, items: isPaused ? results : nil,
                    bytes: isPaused ? bytesDone + bytesNow : nil, isOwnDisk: reason == .diskFull && journalIsFull)))
    }

    private func emitProgress() {
        lastProgress = ContinuousClock.now
        environment.emit(
            .progress(
                .init(
                    run: plan.id, done: results.count { $0.state == .done }, of: results.count,
                    bytes: bytesDone + bytesNow, seconds: seconds)))
    }
}
