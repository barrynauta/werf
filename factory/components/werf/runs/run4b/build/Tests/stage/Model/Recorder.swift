import Foundation
import Synchronization
import os
import WerfCore
import WerfSystem

/// Keeps what a session changes (4.5, 6.6). The copies are made by WerfLink, just before a change; this
/// says what to copy, compares afterwards, and keeps only what changed.
///
/// All work is on one queue, away from the main thread. A hook waits for that queue, so what is slow
/// and can wait, such as removing a copy, happens on another one.
nonisolated final class Recorder: @unchecked Sendable {
    // Everything below `rules` is only used on `queue`.

    /// Whose change it is.
    struct Context: Sendable, Equatable {
        var key: ProcessKey
        /// The first conversation.
        var session: String
        var name: String
        /// Where the session started; its commands are followed there.
        var folder: ItemPath?
    }

    /// What the recorder must know of Werf.
    struct Rules: Sendable {
        var keepsCopies = true
        var limits = ChangeBook.Limits()
        var home = ItemPath.root
        var clouds: [ItemPath] = []
        /// macOS asks the user about some folders, so Werf does not look around by itself.
        var isAsking = false
    }

    private struct Edit {
        var use: String?
        var path: ItemPath
        var context: Context
        var before: Fingerprint?
        var outcome: CopyOutcome?
    }

    /// The folder of a session from before a command. Commands of the same moment share it.
    private final class Watch {
        let id: String
        let folder: ItemPath
        var contexts: [Context]
        var uses: Set<String> = []
        /// Without a copy the effects are only listed.
        var isCopy: Bool
        var inventory: Inventory?
        /// What a tool of Claude changed in the meantime; that is listed as its own change.
        var edited: Set<ItemPath> = []
        var isReady = false
        let ready = DispatchGroup()

        init(_ id: String, _ folder: ItemPath, _ context: Context, isCopy: Bool) {
            self.id = id
            self.folder = folder
            contexts = [context]
            self.isCopy = isCopy
        }
    }

    private let folder: VersionFolder
    private let files: any AppFiles
    private let clock: any WerfClock
    private let state: URL
    private let tell: @Sendable (ChangeBook) -> Void
    private let queue = DispatchQueue(label: "be.nauta.werf.changes", qos: .userInitiated)
    private let cleaning = DispatchQueue(label: "be.nauta.werf.versions", qos: .utility)
    private let rules = Mutex(Rules())

    private var book = ChangeBook()
    /// The list on disk is older than the one here.
    private var isOwed = false
    private var edits: [String: Edit] = [:]
    private var watches: [Watch] = []
    /// Folders with more items than Werf copies.
    private var large: Set<ItemPath> = []
    /// Folders with more than Werf can look at in the time that a command may wait.
    private var huge: Set<ItemPath> = []

    init(
        _ folder: VersionFolder, _ files: any AppFiles, _ clock: any WerfClock, state: URL,
        tell: @escaping @Sendable (ChangeBook) -> Void
    ) {
        self.folder = folder
        self.files = files
        self.clock = clock
        self.state = state
        self.tell = tell
    }

    func use(_ new: Rules) { rules.withLock { $0 = new } }
    private var now: Rules { rules.withLock { $0 } }

    /// Reads the list and removes copies that a crash left behind.
    func start() {
        queue.async { [self] in
            book = folder.read()
            let old = book
            book.expire(now: clock.now, now.limits)
            if book != old { save() }
            clean()
            tell(book)
        }
    }

    /// Waits for the work that was asked before, for the end of Werf and for tests.
    func settle() {
        queue.sync {}
        cleaning.sync {}
    }

    /// A list that could not be written, as on a full disk, is written again at the next change and at the end:
    /// the next start removes the copies that it does not name.
    private func save() {
        do {
            try folder.write(book)
            isOwed = false
        } catch {
            if !isOwed { Logger(subsystem: Bundle.main.bundleIdentifier ?? "be.nauta.werf", category: "changes").error("The list of changes cannot be written.") }
            isOwed = true
        }
        tell(book)
    }

    private var inUse: Set<String> { Set(edits.values.compactMap(\.outcome?.id) + edits.keys + watches.map(\.id)) }

    private func clean() {
        let (book, inUse, time, days) = (book, inUse, clock.now, now.limits.days)
        cleaning.async { [folder] in folder.clean(book, inUse: inUse, now: time, days: days) }
    }

    private func remove(_ version: String) { cleaning.async { [folder] in folder.remove(version) } }

    private func change(_ body: (inout ChangeBook) -> Void) {
        let old = book
        body(&book)
        guard book != old else { return }
        save()
        for gone in old.versions.subtracting(book.versions) { remove(gone) }
    }

    // MARK: Reports of hooks

    /// Answers what WerfLink must copy before the tool goes on.
    func take(_ report: HookReport, _ context: Context) -> CopyOrder? {
        switch report.event {
        case .preToolUse where report.editsFile: return queue.sync { beforeEdit(report, context) }
        case .preToolUse where report.runsCommand: return beforeCommand(report, context)
        case .postToolUse, .postToolUseFailure:
            let didFail = report.event == .postToolUseFailure
            queue.async { [self] in
                if report.editsFile { endEdit(report.use, report.file, context, didFail: didFail) }
                if report.runsCommand { endCommand(report.use, context) }
            }
        case .stop, .stopFailure, .interrupt, .sessionEnd: end(process: context.key)
        default: break
        }
        return nil
    }

    /// How the copy went. Nothing when WerfLink ended before it was complete.
    func copied(_ id: String, _ outcome: CopyOutcome?) {
        queue.sync {
            if edits[id] != nil {
                edits[id]?.outcome = outcome ?? CopyOutcome(id: id, end: .failed)
                if outcome?.end != .done { remove(id) }
            } else if let watch = watches.first(where: { $0.id == id }) {
                if outcome?.end == .done {
                    watch.inventory = folder.inventory(of: id)
                    watch.isCopy = watch.inventory != nil
                } else {
                    if outcome?.end == .tooMany { large.insert(watch.folder) }
                    watch.isCopy = false
                    remove(id)
                    // Without a copy its effects can still be listed.
                    if outcome?.end == .tooMany { watch.inventory = look(at: watch.folder) }
                }
                watch.isReady = true
                watch.ready.leave()
            } else {
                remove(id)
            }
        }
    }

    /// The turn or the process ended: a tool without a last report is settled now.
    func end(process key: ProcessKey) {
        queue.async { [self] in
            for (id, edit) in edits where edit.context.key == key { settle(id, edit, didFail: false) }
            for watch in watches where watch.contexts.contains(where: { $0.key == key }) {
                watch.contexts.count == 1 ? finish(watch) : ()
            }
        }
    }

    // MARK: Edits of one file

    private func beforeEdit(_ report: HookReport, _ context: Context) -> CopyOrder? {
        guard let given = report.file else { return nil }
        let path = files.real(given.parent).appending(given.name)
        let id = UUID().uuidString.lowercased()
        edits[id] = Edit(use: report.use, path: path, context: context, before: try? files.read(path).fingerprint)
        for watch in watches { watch.edited.insert(path) }
        return CopyOrder(id: id, source: path, isFolder: false, target: folder.place(id), most: now.limits.size)
    }

    private func endEdit(_ use: String?, _ file: ItemPath?, _ context: Context, didFail: Bool) {
        let mine = edits.filter { $0.value.context.key == context.key }
        guard let (id, edit) = mine.first(where: { use != nil && $0.value.use == use }) ?? mine.first(where: { $0.value.path.name == file?.name })
        else { return }
        settle(id, edit, didFail: didFail)
    }

    private func settle(_ id: String, _ edit: Edit, didFail: Bool) {
        edits[id] = nil
        let after = try? files.read(edit.path)
        guard let after, after.fingerprint != edit.before else { return remove(id) }
        let end = edit.outcome?.end ?? .failed
        // It was not there before, so there is nothing to keep.
        let isNew = end == .notThere || edit.before == nil && end != .done
        var version: Version?
        if end == .done, let outcome = edit.outcome { version = Version(id: id, name: edit.path.name, size: outcome.size, file: outcome.file) }
        let new = Change(
            session: edit.context.session, name: edit.context.name, folder: edit.context.folder, time: clock.now,
            kind: isNew ? .made : .changed, certainty: .reported, path: after.path, version: version,
            why: end == .tooLarge ? .size : .noVersion, after: after.fingerprint)
        change { $0.add([new], limits: now.limits) }
    }

    // MARK: Commands

    /// Why the effects of a command in this folder can only be listed, or nothing.
    func whyNoKeep(_ folder: ItemPath) -> NoKeep? {
        if let known = knownReason(folder) { return known }
        return Inventory.read(files.real(folder), most: NoKeep.mostItems) == nil ? .large : nil
    }

    private func knownReason(_ folder: ItemPath) -> NoKeep? {
        let now = now
        let real = files.real(folder)
        guard let disk = try? files.volume(real) else { return nil }
        let own = ItemPath(absolute: state.path).flatMap { try? files.volume($0).id }
        return NoKeep.reason(
            for: real, home: files.real(now.home), mount: disk.mount, isOwnDisk: disk.id == own, clouds: now.clouds.map(files.real),
            isOn: now.keepsCopies)
    }

    private func beforeCommand(_ report: HookReport, _ context: Context) -> CopyOrder? {
        guard let given = context.folder else { return nil }
        let use = report.use ?? UUID().uuidString
        // The comparison after the last command comes first, for it is ahead in the queue.
        let (order, shared) = queue.sync { () -> (CopyOrder?, DispatchGroup?) in
            let real = files.real(given)
            if let watch = watches.first(where: { $0.folder == real }) {
                watch.uses.insert(use)
                if !watch.contexts.contains(context) { watch.contexts.append(context) }
                return (nil, watch.isReady ? nil : watch.ready)
            }
            let id = UUID().uuidString.lowercased()
            let why = large.contains(real) ? .large : knownReason(real)
            let watch = Watch(id, real, context, isCopy: why == nil)
            watch.uses = [use]
            guard why == nil else {
                watch.isReady = true
                // Of the home folder and of a whole disk macOS would ask, for Werf itself reads them here.
                if now.isAsking, why == .home || why == .disk { return (nil, nil) }
                guard let inventory = look(at: real) else { return (nil, nil) }
                watch.inventory = inventory
                watches.append(watch)
                return (nil, nil)
            }
            watch.ready.enter()
            watches.append(watch)
            return (CopyOrder(id: id, source: real, isFolder: true, target: folder.place(id), most: now.limits.size), nil)
        }
        // Another command makes the copy that this one needs too.
        _ = shared?.wait(timeout: .now() + 1.4)
        return order
    }

    /// The items of a folder that is only listed; nothing when it holds too much to look at in time.
    private func look(at folder: ItemPath) -> Inventory? {
        if huge.contains(folder) { return nil }
        let found = Inventory.read(folder, most: 150_000)
        if found == nil { huge.insert(folder) }
        return found
    }

    private func endCommand(_ use: String?, _ context: Context) {
        let mine = watches.filter { $0.contexts.contains { $0.key == context.key } }
        guard let watch = mine.first(where: { use.map($0.uses.contains) == true }) ?? mine.first else { return }
        if let use { watch.uses.remove(use) } else { watch.uses = [] }
        if watch.uses.isEmpty { finish(watch) }
    }

    private func finish(_ watch: Watch) {
        watches.removeAll { $0 === watch }
        defer { if watch.isCopy { remove(watch.id) } }
        guard let before = watch.inventory, let after = Inventory.read(watch.folder, most: 400_000) else { return }
        let rules = now
        var new: [Change] = []
        for difference in before.differences(to: after) {
            guard let change = change(difference, watch, before, after, rules) else { continue }
            for context in watch.contexts {
                var own = change
                own.id = UUID().uuidString.lowercased()
                (own.session, own.name, own.folder) = (context.session, context.name, context.folder)
                new.append(own)
            }
        }
        guard !new.isEmpty else { return }
        change { $0.add(new, limits: rules.limits) }
    }

    private func change(
        _ difference: Inventory.Difference, _ watch: Watch, _ before: Inventory, _ after: Inventory, _ rules: Rules
    ) -> Change? {
        func place(_ text: String) -> ItemPath { ItemPath(absolute: watch.folder.absolute + "/" + text) ?? watch.folder }
        let (kind, text, old): (Change.Kind, String, String?) =
            switch difference {
            case .changed(let path): (.changed, path, nil)
            case .made(let path): (.made, path, nil)
            case .deleted(let path): (.deleted, path, nil)
            case .moved(let from, let to): ((from as NSString).deletingLastPathComponent == (to as NSString).deletingLastPathComponent ? .renamed : .moved, to, from)
            }
        let path = place(text)
        guard !watch.edited.contains(path) else { return nil }
        let was = kind == .made ? nil : old ?? text
        let mark = was.flatMap { before.items[$0] } ?? after.items[text]
        var version: Version?
        var why = Change.Missing.noVersion
        if let was, watch.isCopy {
            let kept = folder.keep(was, of: watch.id, named: watch.folder.name, most: rules.limits.size)
            version = kept.version
            version?.file = mark?.file
            if kept.tooLarge { why = .size }
        }
        return Change(
            session: "", name: "", folder: nil, time: clock.now, kind: kind, certainty: .probably, path: path, old: old.map(place),
            isFolder: mark?.kind == .folder, version: version, why: why, after: try? files.read(path).fingerprint)
    }

    // MARK: Plans, putting back, deleting

    /// A plan of a session ran: its items are listed as the session's own changes, without a copy.
    func planRan(_ steps: [Step], _ results: [ItemResult], _ context: Context) {
        queue.async { [self] in
            let kinds: [StepKind: Change.Kind] = [.move: .moved, .rename: .renamed, .copy: .made, .makeFolder: .made, .trash: .trashed]
            let new = steps.compactMap { step -> Change? in
                guard let result = results.first(where: { $0.n == step.n }), result.state == .done, let kind = kinds[step.kind] else { return nil }
                let place = kind == .trashed ? step.source : result.keptAs ?? result.target ?? step.target
                guard let place else { return nil }
                let item = try? files.read(kind == .trashed ? result.trashedTo ?? place : place)
                return Change(
                    session: context.session, name: context.name, folder: context.folder, time: clock.now, kind: kind, certainty: .reported,
                    path: place, old: kind == .made ? nil : step.source, isFolder: item?.kind == .folder,
                    trashed: result.trashedTo, after: item?.fingerprint)
            }
            change { $0.add(new, limits: now.limits) }
        }
    }

    func putBack(_ changes: [String], run: RunID) { queue.async { [self] in change { $0.markBack(changes, run: run) } } }
    func undone(run: RunID) { queue.async { [self] in change { $0.markNotBack(run: run) } } }

    /// Items that were deleted for good lose their earlier versions too (WRF-R27).
    func forget(_ gone: [(path: ItemPath, file: String?)]) { queue.async { [self] in change { $0.forget(gone) } } }

    func expire() { queue.async { [self] in change { $0.expire(now: clock.now, now.limits) } } }

    /// Where a version is; also asked from the main thread.
    func place(_ version: Version) -> ItemPath { folder.place(version) }

    /// Copies that are still in use go when Werf ends.
    func close() {
        queue.sync {
            for id in inUse { folder.remove(id) }
            edits = [:]
            watches = []
            if isOwed { save() }
        }
        cleaning.sync {}
    }
}
