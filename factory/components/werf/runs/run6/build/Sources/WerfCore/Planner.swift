import Foundation

/// Makes plans, and checks a plan again when the user accepts it (WRF-R31, WRF-R73).
///
/// The planner only reads. Every refusal is thrown as a `WerfError`, and then nothing has changed.
public struct Planner: Sendable {
    let fs: any FileSystem
    let settings: Settings

    public init(fs: any FileSystem, settings: Settings = Settings()) {
        self.fs = fs
        self.settings = settings
    }

    // MARK: Making a plan

    public func plan(_ request: Request) throws -> Plan {
        if request.origin.isProposed, ![.copy, .move, .drop, .paste, .rename, .makeFolder, .trash].contains(request.action) {
            throw WerfError(.notPermittedAction)
        }
        var seen = Set<ItemPath>()
        let items = request.items.filter { seen.insert($0).inserted }
        var draft = Draft(origin: request.origin)
        var sync: SyncFacts?
        switch request.action {
        case .sync:
            sync = try planSync(request, into: &draft)
        case .zip:
            try planZip(request, items, into: &draft)
        case .extract:
            try planExtract(request, into: &draft)
        case .copy, .move, .drop, .paste:
            try planTransfer(request, items, into: &draft)
        case .rename:
            try planRename(request, items, into: &draft)
        case .duplicate:
            try planDuplicates(items, into: &draft)
        case .makeFolder, .makeFile:
            try planNewItem(request, into: &draft)
        case .trash, .deleteNow:
            try planRemoval(request, items, into: &draft)
        case .setTags:
            try planTags(try needed(request.tag), items, into: &draft)
        }
        return Plan(
            origin: sync == nil ? request.origin : .sync, showGhosts: showsGhosts(request, count: items.count, draft),
            steps: draft.steps, warnings: draft.warnings,
            confirm: request.action == .deleteNow ? true : nil, app: request.app, sync: sync)
    }

    struct Draft {
        var origin: Origin
        var steps: [Step] = []
        var warnings: [Warning] = []
        /// The names that earlier steps of this plan take, per folder.
        var taken: [ItemPath: [String: ItemKind]] = [:]

        mutating func add(_ step: Step) -> Int {
            var step = step
            step.n = steps.count + 1
            steps.append(step)
            return step.n
        }

        mutating func warn(_ warning: Warning) {
            if !warnings.contains(warning) { warnings.append(warning) }
        }
    }

    /// The rule of 6.1: a clash, more items than the setting, or F5 and F6 with a hidden pane.
    private func showsGhosts(_ request: Request, count: Int, _ draft: Draft) -> Bool {
        // A click on a mark of the divider copies at once, unless there is something to replace.
        if request.origin == .divider { return draft.steps.contains { $0.clash != nil } }
        if request.action == .sync { return true }
        if request.origin != .user { return true }
        switch request.action {
        case .copy, .move, .drop, .paste, .extract:
            let paneIsHidden = !request.targetShown && [.copy, .move, .extract].contains(request.action)
            return paneIsHidden || count > settings.ghostItems || draft.steps.contains { $0.clash != nil }
        default:
            return false
        }
    }

    private func needed<T>(_ value: T?) throws -> T {
        guard let value else { throw WerfError(.notUnderstood) }
        return value
    }

    private func planTransfer(_ request: Request, _ items: [ItemPath], into draft: inout Draft) throws {
        guard !items.isEmpty else { throw WerfError(.notUnderstood) }
        let folder = try targetFolder(try needed(request.to))
        let disk = try fs.volume(folder.path)
        for path in items {
            let source = try item(at: path)
            let kind = transferKind(request, sameDisk: source.fingerprint.volume == disk.id)
            try refuse(kind, source: source, folder: folder.path)
            try addTransfer(kind, source, to: folder, disk, parent: nil, &draft)
        }
    }

    /// WRF-R06 and WRF-R91: a drag moves on one disk and copies to another; Option copies and Cmd
    /// moves; from another application than Finder, and for a paste without a cut, always a copy.
    private func transferKind(_ request: Request, sameDisk: Bool) -> StepKind {
        switch request.action {
        case .move:
            return .move
        case .paste:
            return request.cut && request.from == .werf ? .move : .copy
        case .drop where request.from != .other:
            switch request.key {
            case .none: return sameDisk ? .move : .copy
            case .option: return .copy
            case .command: return .move
            }
        default:
            return .copy
        }
    }

    /// The refusals that no choice can change (`refusedSource` of 4.10, and Werf's own folders).
    private func refuse(_ kind: StepKind, source: Item, folder: ItemPath) throws {
        if folder.isSameOrInside(source.path) {
            throw WerfError(.refusedSource, path: source.path, detail: .intoItself)
        }
        if source.path.parent == folder {
            throw WerfError(.refusedSource, path: source.path, detail: .alreadyThere)
        }
        if kind == .move { try refuseLeaving(source) }
    }

    func refuseLeaving(_ source: Item) throws {
        let isOwn = settings.ownFolders.contains { source.path.isSameOrInside($0) || $0.isInside(source.path) }
        let mount = try fs.volume(source.path).mount
        let isTrash = source.path == mount.appending(Self.trashName(of: try fs.volume(source.path)))
        if isOwn || isTrash || source.path == mount {
            throw WerfError(.notPermittedAction, path: source.path, detail: .ownFolder)
        }
    }

    /// Only a plain file directly in the fresh folder of a call can be placed (5.10).
    func refuseUnfresh(_ source: Item) throws {
        guard let fresh = settings.pluginFresh, source.kind == .file, source.path.parent.parent == fresh else {
            throw WerfError(.notPermittedAction, path: source.path, detail: .ownFolder)
        }
    }

    static func trashName(of volume: Volume) -> String { volume.trash?.name ?? "" }

    /// The real folder behind a target, when Werf may put something there.
    func targetFolder(_ path: ItemPath) throws -> Item {
        let folder = try fs.read(try fs.resolve(path))
        guard folder.kind == .folder else { throw WerfError(.gone, path: path) }
        let trash = try fs.volume(folder.path).trash
        let own = settings.ownFolders + [trash].compactMap { $0 }
        if own.contains(where: folder.path.isSameOrInside) {
            throw WerfError(.notPermittedAction, path: folder.path, detail: .ownFolder)
        }
        return folder
    }

    /// The item itself, with the real place of its folder and the name as the disk spells it.
    func item(at path: ItemPath) throws -> Item {
        if path.isRoot { throw WerfError(.notPermittedAction, path: path) }
        return try fs.read(try fs.resolve(path.parent).appending(path.name))
    }

    func existing(_ path: ItemPath) throws -> Item? {
        do { return try fs.read(path) } catch let error as WerfError where error.code == .gone { return nil }
    }

    /// `name` is the name of the item in its new folder, when that is another one.
    func addTransfer(
        _ kind: StepKind, _ source: Item, to folder: Item, _ disk: Volume, parent: Int?, name: String? = nil, _ draft: inout Draft
    ) throws {
        let name = name ?? source.path.name
        let target = folder.path.appending(name)
        var step = Step(n: 0, kind: kind, source: source.path, target: target)
        step.fingerprint = source.fingerprint
        step.targetFolder = folder.fingerprint.mark
        step.parent = parent
        let old = try existing(target)
        let key = disk.key(name)
        if let old {
            step.clash = try clash(source, old, disk, origin: draft.origin)
            // The user pointed at this one difference, so an older file gives way without a question.
            if draft.origin == .divider, parent == nil, source.kind == .file, old.kind == .file,
                step.clash?.offers.contains(.replace) == true, step.clash?.facts?.newer != .target
            {
                step.choice = .replace
            }
            step.targetFingerprint = old.fingerprint
        } else if let kind = draft.taken[folder.path]?[key] {
            // An item of this same plan takes the name first; it must not be replaced.
            step.clash = Clash(with: kind, offers: [.skip, .keepBoth], replaceRefused: .refusedSource)
        }
        draft.taken[folder.path, default: [:]][key] = source.kind
        if let refused = step.clash?.replaceRefused, refused != .noTrash {
            draft.warn(Warning(refused, item: target))
        }
        if step.clash != nil, disk.trash == nil { draft.warn(Warning(.noTrash, disk: disk.mount)) }
        let n = draft.add(step)
        if let old, step.clash?.offers.contains(.merge) == true {
            for child in try fs.list(source.path) {
                try addTransfer(kind, child, to: old, disk, parent: n, &draft)
            }
        }
    }

    func clash(_ source: Item, _ old: Item, _ disk: Volume, origin: Origin) throws -> Clash {
        let refused = replaceRefusal(source, old, disk, origin: origin)
        var offers: [Choice] = refused == nil ? [.replace] : []
        offers += [.skip, .keepBoth]
        if source.kind == .folder, old.kind == .folder, try mayMerge(source, into: old, disk) {
            offers.append(.merge)
        }
        return Clash(
            with: old.kind, offers: offers, replaceRefused: refused,
            facts: ClashFacts(source: source, target: old))
    }

    private func replaceRefusal(_ source: Item, _ old: Item, _ disk: Volume, origin: Origin) -> ErrorCode? {
        if source.path.isSameOrInside(old.path) { return .refusedSource }
        let hasFolder = source.kind == .folder || old.kind == .folder
        return disk.trash == nil && (hasFolder || origin.neverReplacesWithoutTrash) ? .noTrash : nil
    }

    /// Two folders can merge, unless an item inside would land on the way to the source itself.
    private func mayMerge(_ source: Item, into old: Item, _ disk: Volume) throws -> Bool {
        guard source.path.isInside(old.path) else { return true }
        let onTheWay = disk.key(source.path.parts[old.path.parts.count])
        return !(try fs.list(source.path).contains { disk.key($0.path.name) == onTheWay })
    }

    private func planRename(_ request: Request, _ items: [ItemPath], into draft: inout Draft) throws {
        guard items.count == 1 else { throw WerfError(.notUnderstood) }
        let name = try needed(request.name)
        try ItemName.validate(name)
        let source = try item(at: items[0])
        try refuseLeaving(source)
        let target = source.path.sibling(name)
        if target.name.utf8.elementsEqual(source.path.name.utf8) {
            throw WerfError(.refusedSource, path: source.path, detail: .alreadyThere)
        }
        // Another capital in the same name is still the same item, not a clash.
        if let old = try existing(target), old.path != source.path {
            throw WerfError(.nameClash, path: target)
        }
        _ = draft.add(try step(.rename, source, to: target))
    }

    private func planDuplicates(_ items: [ItemPath], into draft: inout Draft) throws {
        guard !items.isEmpty else { throw WerfError(.notUnderstood) }
        for path in items {
            let source = try item(at: path)
            _ = try targetFolder(source.path.parent)
            let target = try freeName(
                source.path, style: .copy, isFolder: source.kind == .folder,
                taken: draft.steps.compactMap(\.target))
            var step = try step(.duplicate, source, to: target)
            step.freeName = true
            _ = draft.add(step)
        }
    }

    private func step(_ kind: StepKind, _ source: Item, to target: ItemPath) throws -> Step {
        var step = Step(n: 0, kind: kind, source: source.path, target: target)
        step.fingerprint = source.fingerprint
        step.targetFolder = try fs.read(target.parent).fingerprint.mark
        return step
    }

    /// The names of a new item. The app may give them in the language of the user.
    static let newFolder = "New folder"
    static let newFile = "New file.txt"

    private func planNewItem(_ request: Request, into draft: inout Draft) throws {
        let folder = try targetFolder(try needed(request.to))
        let isFolder = request.action == .makeFolder
        if let name = request.name { try ItemName.validate(name) }
        var target = folder.path.appending(request.name ?? (isFolder ? Self.newFolder : Self.newFile))
        if try existing(target) != nil {
            if request.name != nil, !request.isSuggestion { throw WerfError(.nameClash, path: target) }
            target = try freeName(target, style: .number, isFolder: isFolder)
        }
        var step = Step(n: 0, kind: isFolder ? .makeFolder : .makeFile, target: target)
        step.targetFolder = folder.fingerprint.mark
        step.freeName = request.name == nil || request.isSuggestion ? true : nil
        step.baseName = request.isSuggestion ? request.name : nil
        _ = draft.add(step)
    }

    private func planRemoval(_ request: Request, _ items: [ItemPath], into draft: inout Draft) throws {
        guard !items.isEmpty else { throw WerfError(.notUnderstood) }
        if request.action == .deleteNow, !request.confirm { throw WerfError(.declined) }
        for path in items {
            let source = try item(at: path)
            try refuseLeaving(source)
            let disk = try fs.volume(source.path.parent)
            if disk.trash == nil {
                if request.action == .trash {
                    throw WerfError(.noTrash, path: source.path)
                }
                draft.warn(Warning(.noTrash, disk: disk.mount))
            }
            if request.action == .trash, let trash = disk.trash, source.path.isInside(trash) {
                throw WerfError(.refusedSource, path: source.path, detail: .alreadyThere)
            }
            var step = Step(n: 0, kind: request.action == .trash ? .trash : .deleteNow, source: source.path)
            step.fingerprint = source.fingerprint
            _ = draft.add(step)
        }
    }

    /// Items that have the tag already, or that lack it, are no part of the plan (US-31/AC5).
    private func planTags(_ change: TagChange, _ items: [ItemPath], into draft: inout Draft) throws {
        guard !items.isEmpty else { throw WerfError(.notUnderstood) }
        for path in items {
            let source = try item(at: path)
            var step = Step(n: 0, kind: .setTags, source: source.path)
            step.fingerprint = source.fingerprint
            let before = try fs.tags(source.path)
            (step.tagsBefore, step.tags) = (before, change.applied(to: before))
            if step.tags != before { _ = draft.add(step) }
        }
    }

    /// The first free name next to `path`; names in `taken` count as taken.
    func freeName(
        _ path: ItemPath, style: ItemName.Style, isFolder: Bool, taken: [ItemPath] = []
    ) throws -> ItemPath {
        var count = 1
        while true {
            let name = ItemName.variant(of: path.name, count, style: style, isFolder: isFolder)
            let candidate = path.sibling(name)
            if try !taken.contains(candidate) && existing(candidate) == nil { return candidate }
            count += 1
        }
    }

    // MARK: Putting back from the list of recent moves

    /// A reverse plan for entries of the list. Items that cannot go back are named as warnings;
    /// when none can, the reason is thrown (US-9/AC10, AC18, AC19).
    public func putBack(_ entries: [MoveEntry]) throws -> Plan {
        var draft = Draft(origin: .putBack)
        var refusals: [WerfError] = []
        for entry in entries {
            do {
                _ = draft.add(try putBackStep(entry))
            } catch let error as WerfError {
                refusals.append(error)
            }
        }
        if let first = refusals.first, draft.steps.isEmpty { throw first }
        for refusal in refusals { draft.warn(Warning(refusal.code, item: refusal.path)) }
        return Plan(origin: .putBack, showGhosts: true, steps: draft.steps, warnings: draft.warnings)
    }

    private func putBackStep(_ entry: MoveEntry) throws -> Step {
        guard let current = try existing(entry.target) else {
            throw WerfError(.gone, path: entry.target)
        }
        guard current.fingerprint == entry.fingerprint else {
            throw WerfError(.changedSince, path: entry.target)
        }
        if entry.kind == .copy {
            guard try fs.volume(entry.target.parent).trash != nil else {
                throw WerfError(.noTrash, path: entry.target)
            }
            var step = Step(n: 0, kind: .trash, source: entry.target)
            step.fingerprint = entry.fingerprint
            return step
        }
        guard try existing(entry.source.parent) != nil else {
            throw WerfError(.gone, path: entry.source.parent)
        }
        if let taken = try existing(entry.source), taken.path != current.path {
            throw WerfError(.nameClash, path: entry.target)
        }
        return try step(entry.kind == .rename ? .rename : .move, current, to: entry.source)
    }

    // MARK: Looking at an open plan again

    /// The steps whose item is not the one of the plan any more, or is gone (4.7).
    public func changedSteps(_ plan: Plan) -> Set<Int> {
        // Also the extra items of a sync that stay, for the switch can still bring them in.
        Set((plan.steps + (plan.sync?.staying ?? [])).filter { step in
            guard let source = step.zip ?? step.source, let seen = step.fingerprint else { return false }
            if (try? existing(source))??.fingerprint != seen { return true }
            guard let target = step.target else { return false }
            let old = (try? existing(target)) ?? nil
            return old?.path == source ? false : old?.fingerprint != step.targetFingerprint
        }.map(\.n))
    }

    // MARK: Accepting a plan

    /// The plan with the user's choices, checked against the disk as it is now. A plan comes from
    /// outside this process, so nothing in it is trusted: places, refusals and choices are worked
    /// out again.
    public func accept(_ plan: Plan, _ choices: Choices = Choices()) throws -> Plan {
        var plan = plan
        if let sync = plan.sync {
            guard plan.origin == .sync, try targetFolder(sync.to).path == sync.to else { throw WerfError(.notUnderstood) }
            guard sourceIsThere(sync) else { throw WerfError(.gone, path: sync.from, detail: .sourceGone) }
        }
        let numbers = Set(plan.steps.map(\.n))
        let made = Dictionary(plan.steps.compactMap { step in step.kind == .makeFolder ? step.target.map { ($0, step.n) } : nil }) { min($0, $1) }
        guard numbers.count == plan.steps.count, !plan.steps.isEmpty || plan.sync != nil,
            numbers.isSuperset(of: choices.byStep.keys),
            plan.steps.allSatisfy({ step in
                step.parent.map { numbers.contains($0) && $0 < step.n } ?? true
            })
        else { throw WerfError(.notUnderstood) }
        var chosen: [Int: Choice] = [:]
        for index in plan.steps.indices {
            var step = plan.steps[index]
            if let parent = step.parent, chosen[parent] != .merge { continue }  // not a part of the run
            step.choice = try choice(for: step, choices, parent: step.parent.flatMap { chosen[$0] })
            chosen[step.n] = step.choice
            if step.choice != .skip, step.refused == nil { step = try checked(step, in: plan, made) }
            plan.steps[index] = step
        }
        return plan
    }

    private func choice(for step: Step, _ choices: Choices, parent: Choice?) throws -> Choice? {
        guard let clash = step.clash else {
            let choice = choices.byStep[step.n] ?? step.choice
            // Without a clash only leaving the item out has a meaning.
            guard choice == nil || choice == .skip else { throw WerfError(.notUnderstood) }
            return choice
        }
        // A merge of two folders goes on for the pairs of folders inside them.
        let inherited: Choice? = parent == .merge && clash.offers.contains(.merge) ? .merge : nil
        let all = choices.all.flatMap { inherited != nil && !clash.offers.contains($0) ? nil : $0 }
        guard let choice = choices.byStep[step.n] ?? all ?? step.choice ?? inherited else {
            throw WerfError(.nameClash, path: step.target)
        }
        guard clash.offers.contains(choice) else {
            let why = choice == .replace ? clash.replaceRefused : nil
            throw WerfError(why ?? .nameClash, path: step.target)
        }
        return choice
    }

    private func checked(_ step: Step, in plan: Plan, _ made: [ItemPath: Int]) throws -> Step {
        var step = step
        guard (step.why == .extra) == (plan.sync?.extras == true && step.kind == .trash), plan.sync == nil || step.kind != .trash || step.why == .extra else { throw WerfError(.notUnderstood) }
        if plan.origin.isProposed, step.kind.isForUserOnly { throw WerfError(.notPermittedAction) }
        if step.kind == .place, plan.origin != .plugin { throw WerfError(.notPermittedAction) }
        if step.kind == .deleteNow, plan.confirm != true { throw WerfError(.declined) }
        var folder: Item?
        if let target = step.target {
            if target.isRoot { throw WerfError(.notPermittedAction, path: target) }
            // A folder that an earlier step of this plan makes is not there yet.
            let isMade = made[target.parent].map { $0 < step.n } ?? false
            if !isMade {
                let real = try targetFolder(target.parent)
                folder = real
                step.target = real.path.appending(target.name)
            }
        } else if ![.trash, .deleteNow, .setTags].contains(step.kind) {
            throw WerfError(.notUnderstood)
        }
        guard ![.makeFolder, .makeFile].contains(step.kind) else { return step }
        if step.kind == .setTags, step.tags == nil || step.tagsBefore == nil { throw WerfError(.notUnderstood) }
        if step.kind == .zip {
            // What goes into the zip is checked one by one when it is made.
            guard step.items?.isEmpty == false else { throw WerfError(.notUnderstood) }
            return step
        }
        if step.kind == .extract, step.zip == nil || step.source?.isSameOrInside(step.zip!) != true { throw WerfError(.notUnderstood) }

        let path = try needed(step.zip ?? step.source)
        let source: Item
        do {
            source = try item(at: path)
        } catch let error as WerfError where error.code == .gone {
            return step  // the queue skips it and names it
        }
        if let zip = step.zip, let inside = step.source {
            step.source = source.path.appending(parts: Array(inside.parts.dropFirst(zip.parts.count)))
            step.zip = source.path
        } else {
            step.source = source.path
        }
        step.fingerprint = step.fingerprint ?? source.fingerprint
        if let folder, let target = step.target {
            if step.zip == nil, folder.path.isSameOrInside(source.path) {
                throw WerfError(.refusedSource, path: source.path, detail: .intoItself)
            }
            if let old = try existing(target) {
                try refuseChoice(step, source: source, old: old, folder: folder, origin: plan.origin)
                if step.clash != nil { step.targetFingerprint = step.targetFingerprint ?? old.fingerprint }
            }
        }
        if step.kind == .place {
            try refuseUnfresh(source)
        } else if ![.copy, .duplicate, .setTags, .extract].contains(step.kind) {
            try refuseLeaving(source)
        }
        return step
    }

    private func refuseChoice(_ step: Step, source: Item, old: Item, folder: Item, origin: Origin) throws {
        if old.path == source.path, step.kind != .rename, step.zip == nil {
            throw WerfError(.refusedSource, path: source.path, detail: .alreadyThere)
        }
        if step.choice == .replace {
            let disk = try fs.volume(folder.path)
            if let refused = replaceRefusal(source, old, disk, origin: origin) {
                throw WerfError(refused, path: source.path, detail: refused == .refusedSource ? .sourceInside : nil)
            }
        }
        if step.choice == .merge, step.zip == nil && source.kind != .folder || old.kind != .folder {
            throw WerfError(.changedSince, path: source.path)
        }
    }
}
