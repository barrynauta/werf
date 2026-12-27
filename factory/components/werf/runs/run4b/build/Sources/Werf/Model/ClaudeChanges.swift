import AppKit
import Observation
import WerfCore
import WerfSystem

// What a session changed, and the way back (US-21, SC13).

@Observable
final class ChangesModel {
    /// What the two sides of the panel show for the chosen item.
    enum Lines: Equatable { case none, noText, tooLarge, lines(LineDiff) }

    var book = ChangeBook()
    /// The session that the panel shows, by its first conversation.
    var session: String?
    var chosen: String?
    var lines = Lines.none
    /// Items that the user changed after the session did.
    var both: Set<String> = []
    /// Those of them where the user wants to put the old one back, so that Werf asks which one stays.
    var asked: Set<String> = []

    var rows: [ChangeRow] { session.map(book.rows) ?? [] }
    var row: ChangeRow? { rows.first { $0.id == chosen } }
    /// The rows that "Put Everything Back" is about.
    var open: [ChangeRow] { rows.filter { !$0.isBack } }
    var left: [ChangeRow] { open.filter { !$0.canGoBack } }
}

extension AppModel {
    /// The recorder has something new.
    func changesCame(_ book: ChangeBook) {
        changes.book = book
        guard panel == .changes else { return }
        if changes.row == nil { changes.chosen = changes.rows.first?.id }
        showLines()
        checkBoth()
    }

    func useRecorderRules() {
        var rules = Recorder.Rules()
        rules.keepsCopies = preferences.keepCopy
        rules.limits = preferences.changeLimits
        rules.home = home
        rules.clouds = clouds.map(\.folder)
        rules.isAsking = asked.isAsking
        recorder?.use(rules)
    }

    /// The name of a session in the list, also of one that ended long ago.
    func name(ofChanges session: String) -> String {
        let living = claude.book.sessions.values.first { root($0) == session }
        return living?.title.nonEmpty ?? ItemName.visible(changes.book.last(of: session)?.name ?? "")
    }

    func openChanges(of tab: TermTab) { openChanges(of: conversation(of: tab)) }

    /// The first conversation of a tab, under which its changes are listed.
    private func conversation(of tab: TermTab) -> String? {
        root(session(in: tab)) ?? tab.conversation.map { claude.roots[$0] ?? $0 }
    }

    func openChanges(of session: String? = nil) {
        let known = changes.book.sessions
        let front = claudeTab.flatMap(conversation)
        guard let shown = session ?? front ?? known.first else { return say(noChanges) }
        closeBar()
        changes.session = shown
        changes.chosen = changes.rows.first?.id
        changes.lines = .none
        panel = .changes
        area = .panel
        hand = 0
        showLines()
        checkBoth()
    }

    var noChanges: Message { Message("chg.empty", ["days": texts.number(preferences.changeDays)]) }

    func choose(changeOf id: String) {
        guard changes.chosen != id else { return }
        changes.chosen = id
        showLines()
    }

    func moveChosenChange(_ distance: Int) {
        let rows = changes.rows
        guard !rows.isEmpty else { return }
        let index = rows.firstIndex { $0.id == changes.chosen } ?? (distance > 0 ? -1 : rows.count)
        choose(changeOf: rows[min(max(index + distance, 0), rows.count - 1)].id)
    }

    /// Compares the kept version with the file as it is now.
    private func showLines() {
        guard let row = changes.row, let recorder, !row.isFolder else { return changes.lines = changes.row == nil ? .none : .noText }
        let old = row.version.map(recorder.place)
        // Without a version there are no old lines to show; what a session made is all new.
        guard old != nil || row.kind == .made else { return changes.lines = .noText }
        let new = row.kind == .deleted ? nil : row.trashed ?? row.path
        let id = row.id
        lanes["lines"].run {
            await offMain { Self.compare(old, new) }
        } then: { [weak self] lines in if self?.changes.chosen == id { self?.changes.lines = lines } }
    }

    nonisolated private static func compare(_ old: ItemPath?, _ new: ItemPath?) -> ChangesModel.Lines {
        func read(_ path: ItemPath?) -> (text: String?, isLarge: Bool) {
            guard let path else { return ("", false) }
            var info = stat()
            guard lstat(path.absolute, &info) == 0 else { return ("", false) }
            // A link, a pipe or a device has no lines, and reading one could wait for ever.
            guard info.st_mode & S_IFMT == S_IFREG else { return (nil, false) }
            guard info.st_size <= LineDiff.largest else { return (nil, true) }
            return (FileManager.default.contents(atPath: path.absolute).flatMap(LineDiff.text), false)
        }
        let (one, other) = (read(old), read(new))
        if one.isLarge || other.isLarge { return .tooLarge }
        guard let before = one.text, let now = other.text else { return .noText }
        return .lines(LineDiff(old: before, new: now))
    }

    /// Which items the user changed too.
    private func checkBoth() {
        let rows = changes.rows
        let planner = planner
        lanes["both"].run { await offMain { Set(rows.filter(planner.isChangedByUser).map(\.id)) } } then: { [weak self] in self?.changes.both = $0
        }
    }

    /// Makes the plan that brings rows back, and shows its ghost files. `usesOld` is the user's choice
    /// for an item that both changed.
    func putBack(changes rows: [ChangeRow], usesOld: Bool = false) {
        guard mayStart(), let recorder, let session = changes.session else { return }
        let planner = planner
        let name = name(ofChanges: session)
        Task {
            await recovery?.value
            let draft = await offMain { planner.putBack(rows, usesOld: usesOld, place: recorder.place) }
            closePanel()
            guard !draft.plan.steps.isEmpty else {
                guard let first = draft.left.first else { return }
                return notice(Message("moves.notNow", ["name": ItemName.visible(first.path.name), "reason": reason(notBack: first)]))
            }
            var note = RunNote(
                action: "action.putBack", kind: .move, names: draft.rows.sorted { $0.key < $1.key }.map(\.value.home.name),
                folder: draft.plan.steps.first?.target?.parent)
            note.back = draft.rows
            note.leftNames = draft.left.map { ItemName.visible($0.path.name) }
            note.of = rows.filter { !$0.isBack }.count
            note.session = name
            await showPutBack(draft.plan, note)
        }
    }

    /// The user's own version stays, so there is nothing more to ask about it.
    func keepMine(_ row: ChangeRow) { changes.asked.remove(row.id) }

    /// "Put Back" at one row. With a later change of the user both versions are shown first.
    func putBack(one row: ChangeRow) {
        let planner = planner
        lanes["asked"].run { await offMain { planner.isChangedByUser(row) } } then: { [weak self] isBoth in
            guard let self else { return }
            guard isBoth else { return putBack(changes: [row]) }
            changes.both.insert(row.id)
            changes.asked.insert(row.id)
            choose(changeOf: row.id)
        }
    }

    /// Why an item cannot go back.
    func reason(notBack row: ChangeRow) -> String {
        guard let why = row.why else { return texts["chg.noVersion.none"] }
        let size = why == .space ? preferences.changeLimits.space : preferences.changeLimits.size
        return texts["chg.noVersion.\(why.rawValue)", ["size": texts.size(size)]]
    }

    /// Whether the clash of a step is about an item that the user changed after the session did.
    func isBothChanged(_ step: Step) -> Bool { ghosts?.ghost.plan.origin == .putBack && ghosts?.note.back.isEmpty == false && step.clash != nil }

    /// What the runs say about the changes of sessions, when one ends.
    func noteChanges(_ result: RunResult, _ plan: Plan, _ note: RunNote) {
        guard let recorder else { return }
        if note.isUndo {
            if let undone = note.undoes { recorder.undone(run: undone) }
            return
        }
        if !note.back.isEmpty {
            // A row is back when each of its steps is.
            var changes: [String] = []
            var first = 1
            for (last, row) in note.back.sorted(by: { $0.key < $1.key }) {
                let items = result.items.filter { (first...last).contains($0.n) }
                if !items.isEmpty, items.allSatisfy({ $0.state == .done }) { changes += row.changes }
                first = last + 1
            }
            if !changes.isEmpty { recorder.putBack(changes, run: plan.id) }
        }
        if let one = claude.plans.first(where: { $0.plan.id == plan.id }), let session = claude.book.sessions[one.owner], let root = root(session) {
            recorder.planRan(
                plan.steps, result.items,
                Recorder.Context(key: one.owner, session: root, name: session.title, folder: session.startFolder ?? session.folder))
            if session.ended != nil { claude.plans.removeAll { $0.id == one.id } }
        }
    }

    /// The items below what will be deleted for good, by their place and their file.
    nonisolated static func below(_ items: [ItemPath], _ files: any AppFiles) -> [(path: ItemPath, file: String?)] {
        items.flatMap { path -> [(path: ItemPath, file: String?)] in
            guard let item = try? files.read(path) else { return [(path, nil)] }
            var all: [(path: ItemPath, file: String?)] = [(item.path, item.fingerprint.file)]
            guard item.kind == .folder, let inside = Inventory.read(item.path, most: 200_000) else { return all }
            for (name, mark) in inside.items {
                if let place = ItemPath(absolute: item.path.absolute + "/" + name) { all.append((place, mark.file)) }
            }
            return all
        }
    }
}
