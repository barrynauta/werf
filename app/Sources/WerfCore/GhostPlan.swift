import Foundation

/// An open plan with the choices of the user: what the ghost files show (WRF-R31, WRF-R73, SC5).
public struct GhostPlan: Equatable, Sendable {
    public enum State: Equatable, Sendable {
        case new, clash, replaces, skipped, keepBoth, merge, changed, goes, newer

        public var textKey: String {
            switch self {
            case .new: "ghost.row.new"
            case .clash: "ghost.row.clash"
            case .replaces: "ghost.row.replaces"
            case .skipped: "ghost.row.skipped"
            case .keepBoth: "ghost.row.keepBoth"
            case .merge: "ghost.row.merge"
            case .changed: "ghost.row.changed"
            case .goes: "ghost.row.goes"
            case .newer: "ghost.row.newer"
            }
        }
    }

    public struct Row: Equatable, Sendable, Identifiable {
        public var n: Int
        public var name: String
        public var source: ItemPath?
        public var state: State
        public var id: Int { n }
    }

    public private(set) var plan: Plan
    /// The folder that shows the ghost files.
    public let folder: ItemPath
    private var chosen: [Int: Choice] = [:]
    /// The steps with a choice of the plan itself that the user wants to look at.
    private var opened: Set<Int> = []
    /// The items that are not the ones of the plan any more.
    public var changed: Set<Int> = []
    public var isForAll = false
    /// The clash that the keys and the buttons are about.
    public private(set) var current: Int?

    public init(_ plan: Plan) {
        self.plan = plan
        let first = plan.steps.first
        folder = plan.sync?.to ?? first?.target?.parent ?? first?.source?.parent ?? .root
        chosen = Dictionary(uniqueKeysWithValues: plan.steps.compactMap { step in step.choice.map { (step.n, $0) } })
        current = clashes.first?.n
    }

    public var isMove: Bool { plan.steps.contains { $0.kind == .move } }
    /// New files that a plugin made.
    public var isMade: Bool { !plan.steps.isEmpty && plan.steps.allSatisfy { $0.kind == .place } }
    /// Putting back a copy means that the copy goes to the Trash.
    public var goesToTrash: Bool { plan.sync == nil && plan.steps.allSatisfy { $0.kind == .trash } }

    /// Whether the extra items of a sync go to the Trash. It is off in every new plan (US-36/AC21).
    public var movesExtras: Bool {
        get { plan.sync?.extras ?? false }
        set {
            guard plan.sync != nil, newValue != movesExtras else { return }
            plan.sync?.extras = newValue
            if newValue {
                plan.steps += plan.sync?.staying ?? []
                plan.sync?.staying = nil
            } else {
                plan.sync?.staying = plan.steps.filter { $0.why == .extra }
                plan.steps.removeAll { $0.why == .extra }
            }
        }
    }

    public func choice(for step: Step) -> Choice? {
        if changed.contains(step.n) { return .skip }
        if let choice = chosen[step.n] { return choice }
        // A merge goes on for the folders inside it.
        guard let parent = step.parent.flatMap(self.step), step.clash?.offers.contains(.merge) == true,
            choice(for: parent) == .merge
        else { return nil }
        return .merge
    }

    private func step(_ n: Int) -> Step? { plan.steps.first { $0.n == n } }

    /// Whether the step is a part of the run: every folder around it merges.
    private func counts(_ step: Step) -> Bool {
        guard let parent = step.parent else { return true }
        guard let folder = self.step(parent), choice(for: folder) == .merge else { return false }
        return counts(folder)
    }

    private var counted: [Step] { plan.steps.filter(counts) }

    /// Every clash that needs a choice or has one.
    public var clashes: [Step] {
        let merged = Dictionary(plan.steps.map { ($0.n, $0) }) { first, _ in first }
        return counted.filter { step in
            // A choice that the plan itself holds, as when an old version goes back, is no question.
            guard step.clash != nil, step.choice == nil || opened.contains(step.n), !changed.contains(step.n) else { return false }
            // What a merge decides by itself is no question any more.
            let isInherited = chosen[step.n] == nil && choice(for: step) == .merge
            return !(isInherited && step.parent.flatMap { merged[$0] } != nil)
        }
    }

    public var waiting: [Step] { clashes.filter { choice(for: $0) == nil } }
    public var isComplete: Bool { waiting.isEmpty }
    public var allChanged: Bool {
        let steps = plan.steps.filter { $0.parent == nil }
        return !steps.isEmpty && steps.allSatisfy { changed.contains($0.n) }
    }

    public var currentClash: Step? { clashes.first { $0.n == current } ?? clashes.first }
    /// Where the current clash stands in the list, from 1.
    public var currentNumber: Int { (clashes.firstIndex { $0.n == currentClash?.n } ?? 0) + 1 }

    /// The name of a clash: with its path when it lies inside a folder that merges.
    public func name(of step: Step) -> String {
        let own = (step.target ?? step.source)?.name ?? ""
        guard let parent = step.parent.flatMap(self.step) else { return own }
        return "\(name(of: parent))/\(own)"
    }

    /// What can be chosen now: for all, what at least one of the clashes offers.
    public var offers: [Choice] {
        guard isForAll else { return currentClash?.clash?.offers ?? [] }
        let offered = all.flatMap { $0.clash?.offers ?? [] }
        return [.replace, .skip, .keepBoth, .merge].filter(offered.contains)
    }

    /// What "for all" is about: the clashes that still wait and the one that is shown, so a choice
    /// that was made before stays. When none waits it is about all of them.
    public var all: [Step] {
        let open = Set(waiting.map(\.n))
        return open.isEmpty ? clashes : clashes.filter { open.contains($0.n) || $0.n == currentClash?.n }
    }

    public mutating func choose(_ choice: Choice) {
        guard offers.contains(choice) else { return }
        if isForAll {
            for step in all where step.clash?.offers.contains(choice) == true { chosen[step.n] = choice }
        } else if let current = currentClash {
            chosen[current.n] = choice
        }
        // On to the next one without a choice, from here and then from the start.
        let open = waiting
        if let next = open.first(where: { $0.n > current ?? 0 }) ?? open.first { current = next.n }
    }

    public mutating func choose(_ choice: Choice, for n: Int) {
        guard step(n)?.clash?.offers.contains(choice) == true else { return }
        let wasForAll = isForAll
        isForAll = false
        current = n
        choose(choice)
        isForAll = wasForAll
    }

    public mutating func select(_ n: Int) {
        // In a sync, or at a mark of "Compare", the plan chooses beforehand and the user may change it.
        if [.sync, .divider].contains(plan.origin), step(n)?.clash != nil { opened.insert(n) }
        if clashes.contains(where: { $0.n == n }) { current = n }
    }

    public mutating func go(_ distance: Int) {
        // In a sync the keys also reach the items that the plan leaves alone, such as a newer one.
        if plan.sync != nil, waiting.isEmpty {
            let all = counted.filter { $0.clash != nil && !changed.contains($0.n) }.map(\.n)
            guard !all.isEmpty else { return }
            let here = all.firstIndex(of: clashes.isEmpty ? 0 : currentClash?.n ?? 0)
            return select(all[here.map { min(max($0 + distance, 0), all.count - 1) } ?? (distance > 0 ? 0 : all.count - 1)])
        }
        let numbers = clashes.map(\.n)
        guard let here = numbers.firstIndex(of: currentClash?.n ?? 0) else { return }
        current = numbers[min(max(here + distance, 0), numbers.count - 1)]
    }

    public func state(of step: Step) -> State {
        if changed.contains(step.n) { return .changed }
        if step.why == .extra { return .goes }
        if step.why == .newerThere, choice(for: step) == .skip { return .newer }
        switch choice(for: step) {
        case .replace: return .replaces
        case .skip: return .skipped
        case .keepBoth: return .keepBoth
        case .merge: return .merge
        case nil: return step.clash == nil ? .new : .clash
        }
    }

    /// The ghost files in the folder of the target.
    public var rows: [Row] { rows(in: folder) }

    /// Every folder that shows something of this plan. A plan of a session, or one that puts changes
    /// back, can have many.
    public var folders: Set<ItemPath> {
        guard [.session, .putBack, .plugin].contains(plan.origin) else { return [folder] }
        // The fresh folder of a plugin is no place that a person looks at.
        return Set(plan.steps.filter { $0.parent == nil }.flatMap { [$0.kind == .place ? nil : $0.source?.parent, $0.target?.parent] }.compactMap { $0 })
    }

    public func rows(in folder: ItemPath) -> [Row] {
        plan.steps.filter { $0.parent == nil && $0.target?.parent == folder }.map { step in
            Row(n: step.n, name: step.target!.name, source: step.source, state: state(of: step))
        }
    }

    /// What a sync does below the folder in view: a title with the path of a subfolder, and its items.
    public struct Section: Equatable, Sendable {
        public var path: String
        public var rows: [Row]
    }

    public var sections: [Section] {
        guard let sync = plan.sync else { return [] }
        var rows: [String: [Row]] = [:]
        for step in plan.steps {
            guard let path = step.target ?? step.source, path.parent != sync.to else { continue }
            let state = state(of: step)
            let folder = path.parts.dropFirst(sync.to.parts.count).dropLast().joined(separator: "/")
            rows[folder, default: []].append(Row(n: step.n, name: path.name, source: step.source, state: state))
        }
        return rows.sorted { $0.key.localizedStandardCompare($1.key) == .orderedAscending }.map { Section(path: $0.key, rows: $0.value) }
    }

    /// The items that leave their folder.
    public var leaving: Set<ItemPath> {
        Set(
            plan.steps.filter { step in
                step.parent == nil && [.move, .rename, .trash].contains(step.kind) && ![.skip].contains(choice(for: step))
            }.compactMap(\.source))
    }

    public struct Counts: Equatable, Sendable {
        public var going = 0
        public var replaces = 0
        public var skipped = 0
        public var changed = 0
        // Only of a sync.
        public var new = 0
        public var updates = 0
        public var extras = 0
        public var newer = 0
        /// How many of the new and changed items are hidden.
        public var hidden = 0
    }

    public var counts: Counts {
        var counts = Counts()
        counts.extras = plan.sync?.staying?.count ?? 0
        for step in counted {
            switch state(of: step) {
            case .skipped: counts.skipped += 1
            case .changed: counts.changed += 1
            case .replaces: counts.replaces += 1
            case .newer: counts.newer += 1
            default: break
            }
            if let sync = plan.sync {
                switch step.why {
                case .extra: counts.extras += 1
                case .new, .changed, .newerThere:
                    guard ![.skipped, .changed, .newer].contains(state(of: step)) else { break }
                    if step.why == .new { counts.new += 1 } else { counts.updates += 1 }
                    let below = step.target?.parts.dropFirst(sync.to.parts.count) ?? []
                    if below.contains(where: { $0.hasPrefix(".") }) { counts.hidden += 1 }
                case nil: break
                }
            }
            if step.parent == nil, ![.skipped, .changed, .newer].contains(state(of: step)) { counts.going += 1 }
        }
        return counts
    }

    /// The choices for the queue. What changed is left out, as its row says.
    public var choices: Choices {
        var choices = Choices()
        for step in counted {
            if let choice = choice(for: step) { choices.byStep[step.n] = choice }
        }
        return choices
    }

    /// The question of the current clash about replacing: why it is not there, or a warning.
    public var replaceNote: Message? {
        if plan.origin == .divider, let clash = currentClash, clash.clash?.facts?.newer == .target, let target = clash.target,
            clash.clash?.offers.contains(.replace) == true
        {
            return Message("ghost.newer", ["name": target.name, "folder": target.parent.name])
        }
        let disk = plan.warnings.first { $0.code == .noTrash }?.disk
        if let clash = currentClash, let refused = clash.clash?.replaceRefused, let target = clash.target {
            return refused == .noTrash
                ? Message("ghost.folderNoTrash", ["disk": disk?.text ?? ""])
                : Message("ghost.sourceInside", ["name": target.name])
        }
        guard disk != nil, counts.replaces > 0 else { return nil }
        return Message("ghost.noTrash", ["disk": disk?.text ?? ""])
    }
}
