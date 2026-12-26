import AppKit
import Observation
import WerfCore

/// The list of recent moves (SC7).
@Observable
final class MovesModel {
    /// A row is one action of the user, or one item of an action that is open.
    struct Row: Identifiable, Equatable {
        var group: MoveGroup
        var entry: MoveEntry?
        var id: String { entry?.id ?? group.id.description }
        var entries: [MoveEntry] { entry.map { [$0] } ?? group.entries }
    }

    var groups: [MoveGroup] = []
    var filter = ""
    var chosen: String?
    var opened: Set<RunID> = []
    /// Why the chosen row could not go back, or be shown.
    var note: Message?
    @ObservationIgnored var all: [MoveEntry] = []

    var rows: [Row] {
        groups.flatMap { group -> [Row] in
            let row = Row(group: group)
            guard group.entries.count > 1, opened.contains(group.run) else { return [row] }
            return [row] + group.entries.map { Row(group: group, entry: $0) }
        }
    }

    func use(_ entries: [MoveEntry]) {
        all = entries
        groups = MoveGroup.groups(entries, filter: filter)
    }

    var chosenRow: Row? { rows.first { $0.id == chosen } }
}

extension AppModel {
    private var book: MovesBook { MovesBook(store: store, clock: world.clock, days: preferences.movesDays) }

    func openMoves() {
        moves.filter = ""
        moves.opened = []
        moves.chosen = nil
        moves.note = nil
        moves.use((try? book.list()) ?? [])
        closeBar()
        panel = .moves
        area = .panel
    }

    /// The time went on while the list is open, so rows can be too old now.
    func refreshMoves() {
        guard panel == .moves, let all = try? book.list() else { return }
        moves.use(all)
    }

    func filterMoves(_ text: String) {
        moves.filter = text
        moves.use(moves.all)
    }

    /// A click shows the item in the pane behind the panel (WRF-R90).
    func choose(_ row: MovesModel.Row) {
        moves.chosen = row.id
        moves.note = nil
        Task { await showItem(of: row) }
    }

    private func showItem(of row: MovesModel.Row) async {
        guard let entry = row.entries.first else { return }
        let files = files
        let isThere = await offMain { files.exists(entry.target) }
        guard moves.chosen == row.id else { return }
        guard isThere else {
            moves.note = Message("moves.cannotShow", ["name": ItemName.visible(entry.target.name)])
            return
        }
        let folder = entry.target.parent
        let names = row.entries.filter { $0.target.parent == folder }.map(\.target.name)
        if trashFolders.contains(folder) {
            go(to: .trashList, select: names)
        } else {
            go(to: folder, select: names)
        }
    }

    func showChosenMove() {
        guard let row = moves.chosenRow else { return }
        Task {
            await showItem(of: row)
            if moves.note == nil { closePanel() }
        }
    }

    func moveChosen(_ distance: Int) {
        let rows = moves.rows
        guard !rows.isEmpty else { return }
        let index = rows.firstIndex { $0.id == moves.chosen }
        let next = index.map { min(max($0 + distance, 0), rows.count - 1) } ?? (distance > 0 ? 0 : rows.count - 1)
        choose(rows[next])
    }

    /// Makes the reverse plan and shows its ghost files, always (6.2).
    func putBack(_ row: MovesModel.Row) {
        guard mayStart() else { return }
        moves.chosen = row.id
        let planner = planner
        let entries = row.entries
        let names = entries.map(\.target.name)
        Task {
            await recovery?.value
            do {
                let plan = try await Self.plan(entries, planner)
                let note = RunNote(action: "action.putBack", kind: .move, names: names, folder: plan.steps.first?.target?.parent)
                panel = nil
                await showPutBack(plan, note)
                // What cannot go back stays, and is named (D21).
                let left = plan.warnings.compactMap { warning in warning.item.map { ($0, warning.code) } }
                if let first = left.first {
                    notice(notNow(WerfError(first.1, path: first.0), first.0.name))
                }
            } catch {
                let error = error as? WerfError ?? WerfError(.noAccess)
                moves.note = notNow(error, (error.path ?? entries[0].target).name)
            }
        }
    }

    private func notNow(_ error: WerfError, _ name: String) -> Message {
        var context = Reasons.Context()
        context.isUndo = true
        context.disk = diskName(error.path)
        return Message(
            "moves.notNow",
            ["name": ItemName.visible(name), "reason": texts[Reasons.message(error.code, error.detail, context)]])
    }

    @concurrent
    nonisolated private static func plan(_ entries: [MoveEntry], _ planner: Planner) async throws -> Plan {
        try planner.putBack(entries)
    }

    func askToForgetMoves() {
        ask(
            Question(
                title: texts["forget.title"], titleKey: "forget.title", lines: [("forget.body", texts["forget.body"])],
                go: "forget.go"),
            then: { [weak self] in
                guard let self else { return }
                do {
                    try book.clear()
                    moves.use([])
                    moves.chosen = nil
                } catch {
                    report(error, about: texts["moves.title"])
                }
            })
    }
}
