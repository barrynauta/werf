import Foundation

/// What Werf does at a start with the runs that a crash stopped (ARCHITECTURE 6.2).
///
/// Each step looks at the disk first and can be done again, so a recovery that is stopped can be
/// run again from the start and ends in the same state.
public struct Recovery: Sendable {
    let environment: Runner.Environment
    /// Told once for each journal that could not be understood: the name that it is kept under.
    private let tellBroken: @Sendable (String) -> Void

    public init(
        fs: any FileSystem, store: any StateStore, clock: any WerfClock, settings: Settings = Settings(),
        emit: @escaping @Sendable (RunEvent) -> Void = { _ in },
        tellBroken: @escaping @Sendable (String) -> Void = { _ in }
    ) {
        environment = .init(fs: fs, store: store, clock: clock, settings: settings, emit: emit)
        self.tellBroken = tellBroken
    }

    public func run(_ options: CallCounter.Options = .init()) async throws -> [RunResult] {
        try await Rehearsal.check(options, fs: environment.fs, store: environment.store) { fs, store in
            var environment = environment
            environment.fs = fs
            environment.store = store
            environment.emit = { _ in }
            let counter = CallCounter(.init())
            _ = try await Self.run(environment, counter) { _ in }
            return counter
        }
        if options.stopAfter == RunPoint(call: 0) { try options.stop() }
        return try await Self.run(environment, CallCounter(options), tellBroken)
    }

    /// What the journals that could not be used may still hold on to.
    private struct Unknown {
        var isUnread = false
        var broken: [[Data]] = []

        /// Whether a broken journal may be about the items of this delivery. The name is in its first line.
        func mayUse(_ folder: ItemPath) -> Bool {
            broken.contains { lines in
                guard let first = lines.first, (try? WerfJSON.decode(JSONValue.self, from: first)) != nil else { return true }
                return lines.contains { $0.range(of: Data(folder.name.utf8)) != nil }
            }
        }
    }

    /// One journal that cannot be read, understood or settled never stops the others (NAT-16).
    private static func run(
        _ environment: Runner.Environment, _ counter: CallCounter, _ tellBroken: (String) -> Void
    ) async throws -> [RunResult] {
        let store = environment.store
        var unknown = Unknown()
        var answers: [RunResult] = []
        var deliveries: [(Runner, JournalRecord)] = []
        /// What a run took from a delivery is settled, and named, with that run.
        var taken = Set<ItemPath>()
        for run in try store.journals() {
            guard let lines = try? store.readJournal(run) else {
                unknown.isUnread = true  // it stays, and the next start tries again
                continue
            }
            let found: JournalRecord?
            do { found = try JournalRecord(lines) } catch {
                unknown.broken.append(lines)
                let name = "\(StatePlace.journal(run).name).broken-\(environment.clock.now.fileStamp)"
                if let kept = try? store.setAsideJournal(run, as: name) { tellBroken(kept) }
                continue
            }
            guard let record = found else {
                // The crash came before the first line was complete, so nothing had started.
                try? store.removeJournal(run)
                continue
            }
            let runner = Runner(
                environment, action: record.header.action, plan: record.header.plan, counter: counter)
            if record.header.action == .receive {
                deliveries.append((runner, record))
                continue
            }
            taken.formUnion(record.header.plan.steps.compactMap(\.source))
            do { answers.append(try await runner.recover(record)) } catch {
                if counter.hasStopped { throw error }
                answers.append(runner.notSettled(error))
            }
        }
        for (runner, record) in deliveries where !unknown.isUnread {
            let isKept = record.header.incoming.map(unknown.mayUse) ?? false
            do { answers.append(try await runner.recoverDelivery(record, taken: taken, isKept: isKept)) } catch {
                if counter.hasStopped { throw error }
                answers.append(runner.notSettled(error))
            }
        }
        return answers
    }
}

extension Runner {
    /// How far an item came, from the lines of the journal.
    private struct Progress {
        var start: JournalLine?
        var copied: Fingerprint?
        var oldMoved: ItemPath?
        var ended: JournalLine?

        init(_ lines: [JournalLine], n: Int) {
            for line in lines where line.n == n {
                switch line.type {
                case .start:
                    // Another start of the same item: a retry, or another free name.
                    if ended != nil { self = Progress([], n: n) }
                    start = line
                case .copied: copied = line.fingerprint
                case .oldMoved: oldMoved = line.final
                case .end, .settled: ended = line
                case .finished: break
                }
            }
        }
    }

    private struct Settled {
        var found: Found
        var final: ItemPath?
        var trashedTo: ItemPath?
        var keptAs: ItemPath?
        var left: [ItemPath]?
    }

    func recover(_ record: JournalRecord) async throws -> RunResult {
        let finished = record.lines.last { $0.type == .finished }
        if finished == nil { emitState(.interrupted) }
        var moves: [MoveEntry] = []
        var isWaitingForDisk = false
        for (index, step) in plan.steps.enumerated() {
            let progress = Progress(record.lines, n: step.n)
            if let ended = progress.ended {
                results[index] = ended.result ?? results[index]
                if let move = ended.move { moves.append(move) }
                continue
            }
            guard let start = progress.start else { continue }
            results[index].state = .interrupted
            if driveIsGone(step) {
                isWaitingForDisk = true
                results[index].reason = .driveUnavailable
                results[index].found = .untouched
                results[index].keptAs = progress.oldMoved
                continue
            }
            do {
                let settled = try await settle(step, start, progress)
                let move = apply(settled, to: index, step)
                var line = JournalLine(.settled, n: step.n)
                line.result = results[index]
                line.move = move
                if let move { moves.append(move) }
                try await log(line)
            } catch let error as WerfError {
                // It could not be settled now; the journal stays, so that the next start tries again.
                isWaitingForDisk = true
                results[index].reason = error.code
                results[index].found = .untouched
            }
            environment.emit(.item(plan.id, results[index]))
        }
        if action == .undo {
            try await finishFolders(Set(record.lines.filter { $0.type == .start }.compactMap(\.n)))
        }
        try await writeMoves(moves)
        if !isWaitingForDisk { try await removeJournal() }
        return finish(state: finished?.state ?? .finished)
    }

    /// The recovery of this run failed. Its journal stays, so that the next start tries again.
    func notSettled(_ error: any Error) -> RunResult {
        for index in results.indices where results[index].state == .interrupted && results[index].found == nil {
            results[index].reason = (error as? WerfError)?.code ?? .noAccess
            results[index].found = .untouched
        }
        return finish(state: .finished)
    }

    /// The temporary folder of a delivery goes; the other application still has the items (6.2).
    /// It stays when a journal that nobody can read may be about its items.
    func recoverDelivery(_ record: JournalRecord, taken: Set<ItemPath>, isKept: Bool) async throws -> RunResult {
        if isKept {
            for index in results.indices {
                results[index].state = .interrupted
                results[index].found = .untouched
            }
            try await removeJournal()
            return finish(state: .finished)
        }
        for (index, step) in plan.steps.enumerated() {
            let wasTaken = step.source.map(taken.contains) ?? false
            results[index].state = wasTaken ? .done : .interrupted
            results[index].reason = wasTaken ? nil : .nothingReceived
            results[index].found = .cleaned
        }
        do {
            if let folder = record.header.incoming, let item = try existing(folder) { try await deleteTree(item) }
            try await removeJournal()
        } catch is WerfError {
            for index in results.indices { results[index].found = .untouched }  // the next start tries again
        }
        return finish(state: .finished)
    }

    private func apply(_ settled: Settled, to index: Int, _ step: Step) -> MoveEntry? {
        results[index].found = settled.found
        results[index].trashedTo = settled.trashedTo
        results[index].keptAs = settled.keptAs
        results[index].left = settled.left
        guard settled.found == .completed, let final = settled.final else { return nil }
        if step.target != nil { results[index].target = final }
        var item = UndoItem(kind: step.kind, source: step.source, final: final)
        item.fingerprint = try? fs.read(final).fingerprint
        return step.choice == .merge ? nil : moveEntry(step, item)
    }

    private func settle(_ step: Step, _ start: JournalLine, _ progress: Progress) async throws -> Settled {
        switch step.kind {
        case .makeFolder, .makeFile:
            return Settled(found: .untouched)
        case .deleteNow:
            return try await settleDelete(step)
        case .trash:
            return try await settleTrash(step)
        case .setTags:
            let isDone = try step.source.map { try existing($0) != nil && fs.tags($0) == step.tags } ?? false
            return Settled(found: isDone ? .completed : .untouched, final: step.source)
        case .copy, .move, .rename, .duplicate, .zip, .extract, .place:
            if step.choice == .merge {
                let isGone = try step.source.map { try existing($0) == nil } ?? false
                return Settled(found: isGone ? .completed : .untouched, final: step.target)
            }
            return try await settleTransfer(step, start, progress)
        }
    }

    private func settleDelete(_ step: Step) async throws -> Settled {
        guard let source = step.source, try existing(source) != nil else { return Settled(found: .completed) }
        // The user's own final delete is not continued without them; an undo is finished.
        guard let copied = step.copied else { return Settled(found: .untouched) }
        let left = try await removeCopies(step, copied, at: source)
        return Settled(found: .completed, left: left.isEmpty ? nil : left)
    }

    private func settleTrash(_ step: Step) async throws -> Settled {
        guard let source = step.source, let fingerprint = step.fingerprint else { return Settled(found: .untouched) }
        if try existing(source)?.fingerprint == fingerprint { return Settled(found: .untouched) }
        guard let place = try findInTrash(fingerprint, like: source) else { return Settled(found: .untouched) }
        try await finishRestore(step)
        return Settled(found: .completed, final: place, trashedTo: place)
    }

    /// The old item of an undone replace goes back, when its place is free.
    private func finishRestore(_ step: Step) async throws {
        guard let restore = step.restore, try existing(restore.to) == nil,
            try existing(restore.from)?.fingerprint == restore.fingerprint
        else { return }
        try await rename(restore.from, to: restore.to, isPlacing: false)
    }

    private func findInTrash(_ fingerprint: Fingerprint, like path: ItemPath) throws -> ItemPath? {
        guard let trash = try fs.volume(path.parent).trash, try existing(trash) != nil else { return nil }
        let stem = path.name.prefix { $0 != "." }
        return try fs.list(trash).last { item in
            // Without a file id the name must be like the old one too.
            item.fingerprint == fingerprint && (!fingerprint.file.isEmpty || item.path.name.hasPrefix(stem))
        }?.path
    }

    /// Where the old item of a replace is after a crash.
    private enum OldItem: Equatable {
        case none, inPlace, secondName(ItemPath), inTrash(ItemPath)

        var away: ItemPath? {
            switch self {
            case .none, .inPlace: nil
            case .secondName(let place), .inTrash(let place): place
            }
        }
    }

    private func oldItem(_ start: JournalLine, _ progress: Progress, final: ItemPath) throws -> OldItem {
        guard let fingerprint = start.replaces else { return .none }
        if try existing(final)?.fingerprint == fingerprint { return .inPlace }
        if let second = start.old, try existing(second)?.fingerprint == fingerprint { return .secondName(second) }
        if let place = progress.oldMoved, try existing(place)?.fingerprint == fingerprint { return .inTrash(place) }
        return try findInTrash(fingerprint, like: final).map { .inTrash($0) } ?? .none
    }

    private func isOurs(_ item: Item, final: ItemPath, _ step: Step, _ start: JournalLine, _ copied: Fingerprint?) -> Bool {
        guard item.path == final else { return false }  // other capitals: the rename did not happen
        if start.temporary != nil { return item.fingerprint == copied }
        guard let own = step.fingerprint else { return false }
        // A rename keeps the file id, so the id alone is certain.
        return own.file.isEmpty ? item.fingerprint == own : item.fingerprint.mark == own.mark
    }

    /// The table of 6.2.
    private func settleTransfer(_ step: Step, _ start: JournalLine, _ progress: Progress) async throws -> Settled {
        // What makes a zip, or comes out of one, is still there: nothing is lost with a partial item.
        let isMade = step.kind == .zip || step.kind == .extract
        guard let final = start.final, let source = isMade ? final : step.source else { return Settled(found: .untouched) }
        let old = try oldItem(start, progress, final: final)
        let now = try existing(final)
        if let now, old != .inPlace, isOurs(now, final: final, step, start, progress.copied) {
            return try await complete(step, start, final, old)
        }
        if let temporary = start.temporary, let partial = try existing(temporary) {
            let isComplete = progress.copied != nil && partial.fingerprint == progress.copied
            let sourceIsGone = try !isMade && existing(source) == nil
            if isComplete, now == nil, old.away != nil || sourceIsGone {
                do {
                    try await rename(temporary, to: final, isPlacing: true)
                    return try await complete(step, start, final, old)
                } catch let error as WerfError where error.code != .nameClash {
                    // Falls through: the old item goes back.
                }
            }
            if isComplete, sourceIsGone { return Settled(found: .bothKept, keptAs: temporary) }
            try await deleteTree(partial)
            if old.away == nil { return Settled(found: .cleaned) }
        }
        guard let away = old.away else { return Settled(found: .untouched) }
        if try existing(final) == nil, try await putOldBack(away, to: final) { return Settled(found: .putBack) }
        if case .inTrash = old { return Settled(found: .bothKept, trashedTo: away) }
        return Settled(found: .bothKept, keptAs: away)
    }

    private func complete(_ step: Step, _ start: JournalLine, _ final: ItemPath, _ old: OldItem) async throws -> Settled {
        var settled = Settled(found: .completed, final: final)
        switch old {
        case .secondName(let place): try await perform(.delete, place) { try fs.delete(place) }
        case .inTrash(let place): settled.trashedTo = place
        case .none, .inPlace: break
        }
        if step.kind == .move, start.temporary != nil, let source = step.source, try existing(source) != nil {
            settled.found = .bothKept
            settled.keptAs = source
        }
        try await finishRestore(step)
        return settled
    }
}
