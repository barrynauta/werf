// Making one folder like the other (US-36, ARCHITECTURE 6.8). The planner reads both trees first and
// follows no link on either side.

extension Item {
    /// Two items with one name are the same when their sizes are equal and their dates are at most
    /// 2 seconds apart (V5). Two folders are always the same by name.
    func isLike(_ other: Item) -> Bool {
        guard kind == other.kind else { return false }
        return kind == .folder || size == other.size && ClashFacts(source: self, target: other).newer == .same
    }
}

extension Planner {
    /// What macOS keeps at the top of a disk for itself. It is neither copied nor an extra item.
    private static let ofMacOS: Set<String> = [
        ".Spotlight-V100", ".fseventsd", ".TemporaryItems", ".DocumentRevisions-V100", ".Trashes", ".Trash",
    ]

    func planSync(_ request: Request, into draft: inout Draft) throws -> SyncFacts {
        guard let from = request.source, let to = request.to else { throw WerfError(.notUnderstood) }
        let source = try fs.read(try fs.resolve(from))
        guard source.kind == .folder else { throw WerfError(.gone, path: from) }
        let target = try targetFolder(to)
        if source.path == target.path { throw WerfError(.refusedSource, path: source.path, detail: .alreadyThere) }
        if source.path.isInside(target.path) || target.path.isInside(source.path) {
            let inner = source.path.isInside(target.path) ? source.path : target.path
            throw WerfError(.refusedSource, path: inner, detail: .intoItself)
        }
        // One of the two that cannot be read at all is no plan with nothing in it.
        for folder in [source.path, target.path] { _ = try fs.survey(folder) }
        var trees = Trees(planner: self, disk: try fs.volume(target.path))
        try trees.compare(source.path, target, draft: &draft)
        // The extra items go last, after all copies. Without the switch they stay, and the plan has no step for them.
        var staying: [Step]?
        if request.extras {
            for step in trees.extras { _ = draft.add(step) }
        } else if !trees.extras.isEmpty {
            staying = trees.extras.enumerated().map { index, step in
                var step = step
                step.n = draft.steps.count + 1 + index
                return step
            }
        }
        for path in trees.unread { draft.warn(Warning(.compareUnreadable, item: path)) }
        return SyncFacts(
            from: source.path, to: target.path, source: source.fingerprint.mark, target: target.fingerprint.mark,
            extras: request.extras, staying: staying, unread: trees.unread)
    }

    /// The two trees while they are read.
    private struct Trees {
        let planner: Planner
        let disk: Volume
        var extras: [Step] = []
        var unread: [ItemPath] = []

        init(planner: Planner, disk: Volume) {
            self.planner = planner
            self.disk = disk
        }

        /// The items of a folder that a sync looks at; nothing when the folder cannot be read.
        private mutating func survey(_ folder: ItemPath) throws -> Survey? {
            var survey: Survey
            do { survey = try planner.fs.survey(folder) } catch is WerfError {
                unread.append(folder)
                return nil
            }
            let disk = try planner.fs.volume(folder)
            let own = planner.settings.ownFolders + [disk.trash].compactMap { $0 }
            survey.items.removeAll { item in
                own.contains(item.path) || folder == disk.mount && Planner.ofMacOS.contains(item.path.name)
                    || item.kind == .folder && item.path != folder && (try? planner.fs.volume(item.path).mount) == item.path
            }
            for name in survey.unread { unread.append(folder.appending(name)) }
            return survey
        }

        mutating func compare(_ source: ItemPath, _ target: Item, draft: inout Draft) throws {
            guard let here = try survey(source), let there = try survey(target.path) else { return }
            // What cannot be read stays as it is on both sides.
            let closed = Set((here.unread + there.unread).map(disk.key))
            let old = Dictionary(there.items.map { (disk.key($0.path.name), $0) }) { first, _ in first }
            var met = Set<String>()
            for item in here.items {
                let key = disk.key(item.path.name)
                if closed.contains(key) { continue }
                let isFirst = met.insert(key).inserted
                guard isFirst, let other = old[key] else {
                    try add(item, to: target, isFirst: isFirst, draft: &draft)
                    continue
                }
                if item.kind == .folder, other.kind == .folder {
                    try compare(item.path, other, draft: &draft)
                } else if try !item.isLike(other) || item.kind == .link && planner.fs.linkTarget(item.path) != planner.fs.linkTarget(other.path) {
                    try change(item, other, in: target, draft: &draft)
                }
            }
            for item in there.items where !met.contains(disk.key(item.path.name)) && !closed.contains(disk.key(item.path.name)) {
                var step = Step(n: 0, kind: .trash, source: item.path)
                step.fingerprint = item.fingerprint
                step.why = .extra
                extras.append(step)
            }
        }

        private func step(_ kind: StepKind, _ item: Item, in folder: Item, _ why: Why) -> Step {
            var step = Step(n: 0, kind: kind, source: item.path, target: folder.path.appending(item.path.name))
            step.fingerprint = item.fingerprint
            step.targetFolder = folder.fingerprint.mark
            step.why = why
            return step
        }

        private mutating func add(_ item: Item, to folder: Item, isFirst: Bool, draft: inout Draft) throws {
            if item.kind == .folder, isFirst, try !isReadable(item.path) {
                return try make(item.path, folder.path.appending(item.path.name), draft: &draft)
            }
            var step = step(.copy, item, in: folder, .new)
            // Two names that are one name on the receiving disk: the second must not replace the first.
            if !isFirst { step.clash = Clash(with: item.kind, offers: [.skip, .keepBoth], replaceRefused: .refusedSource) }
            _ = draft.add(step)
        }

        /// Whether everything in a new folder can be read. Then it is copied as one item.
        private func isReadable(_ folder: ItemPath) throws -> Bool {
            guard let survey = try? planner.fs.survey(folder), survey.unread.isEmpty else { return false }
            return try survey.items.allSatisfy { try $0.kind != .folder || isReadable($0.path) }
        }

        /// A new folder with something in it that cannot be read: the rest is copied one by one.
        private mutating func make(_ source: ItemPath, _ target: ItemPath, draft: inout Draft) throws {
            guard let here = try survey(source) else { return }
            var folder = Step(n: 0, kind: .makeFolder, target: target)
            folder.why = .new
            _ = draft.add(folder)
            for item in here.items {
                if item.kind == .folder, try !isReadable(item.path) {
                    try make(item.path, target.appending(item.path.name), draft: &draft)
                    continue
                }
                var step = Step(n: 0, kind: .copy, source: item.path, target: target.appending(item.path.name))
                step.fingerprint = item.fingerprint
                step.why = .new
                _ = draft.add(step)
            }
        }

        private func change(_ item: Item, _ old: Item, in folder: Item, draft: inout Draft) throws {
            var step = step(.copy, item, in: folder, .changed)
            let clash = try planner.clash(item, old, disk, origin: .sync)
            step.clash = clash
            step.targetFingerprint = old.fingerprint
            // Only a file, or a link, takes the place of an older one of its own kind without a question.
            if item.kind == old.kind {
                switch clash.facts?.newer {
                case .source: if clash.offers.contains(.replace) { step.choice = .replace }
                case .target: (step.why, step.choice) = (.newerThere, .skip)
                case .same, nil: break
                }
            }
            if disk.trash == nil { draft.warn(Warning(.noTrash, disk: disk.mount)) }
            _ = draft.add(step)
        }
    }

    /// Whether the folder that a sync copies from is still the same one on the same disk.
    func sourceIsThere(_ sync: SyncFacts) -> Bool {
        guard let folder = try? fs.read(sync.from), folder.kind == .folder, (try? fs.resolve(sync.from)) == sync.from else { return false }
        return folder.fingerprint.mark == sync.source
    }

    /// Looks into the source folder once more, just before an extra item goes to the Trash. Throws
    /// unless the folder can be read and has no item with that name.
    func checkExtra(_ item: ItemPath, _ sync: SyncFacts) throws {
        guard item.isInside(sync.to), sourceIsThere(sync) else { throw WerfError(.gone, path: sync.from, detail: .sourceGone) }
        let disk = try fs.volume(sync.to)
        var folder = sync.from
        for name in item.parts.dropFirst(sync.to.parts.count).dropLast() {
            // A folder in between that is gone, or no folder any more, says nothing about the item.
            guard let next = try fs.survey(folder).items.first(where: { disk.key($0.path.name) == disk.key(name) }), next.kind == .folder
            else { throw WerfError(.changedSince, path: item) }
            folder = next.path
        }
        let survey = try fs.survey(folder)
        let names = survey.items.map(\.path.name) + survey.unread
        if names.contains(where: { disk.key($0) == disk.key(item.name) }) {
            throw WerfError(.changedSince, path: item, detail: .backAgain)
        }
    }
}
