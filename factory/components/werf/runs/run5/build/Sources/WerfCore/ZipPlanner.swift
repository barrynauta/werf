// Plans that make a zip or take items out of one (US-37, US-38).

extension FileSystem {
    /// A zip as a folder with folders in it.
    public func zipTree(_ zip: ItemPath) throws -> ZipTree { ZipTree(try zipItems(zip)) }
}

extension ItemName {
    /// The name for the folder of "Unzip", and the first part of the name of a new zip.
    static func stem(_ name: String, isFolder: Bool = false) -> String {
        guard !isFolder, let dot = name.lastIndex(of: "."), dot != name.startIndex else { return name }
        return String(name[..<dot])
    }
}

extension Planner {
    static let archive = "Archive"

    /// One item gives the zip its name, several give the name in the request.
    func planZip(_ request: Request, _ items: [ItemPath], into draft: inout Draft) throws {
        guard !items.isEmpty, let to = request.to else { throw WerfError(.notUnderstood) }
        let folder = try targetFolder(to)
        let sources = try items.map(item(at:))
        let only = sources.count == 1 ? sources[0] : nil
        let name = only.map { ItemName.stem($0.path.name, isFolder: $0.kind == .folder) } ?? request.name ?? Self.archive
        try ItemName.validate(name + ".zip")
        var target = folder.path.appending(name + ".zip")
        if try existing(target) != nil { target = try freeName(target, style: .number, isFolder: false) }
        var step = Step(n: 0, kind: .zip, source: only?.path, target: target)
        step.items = sources.map { ZippedItem(path: $0.path, fingerprint: $0.fingerprint) }
        step.fingerprint = only?.fingerprint
        step.targetFolder = folder.fingerprint.mark
        step.freeName = true
        step.baseName = name + ".zip"
        _ = draft.add(step)
    }

    func planExtract(_ request: Request, into draft: inout Draft) throws {
        guard let place = request.zip, let to = request.to else { throw WerfError(.notUnderstood) }
        let zip = try fs.read(try fs.resolve(place))
        guard zip.kind == .file else { throw WerfError(.zipDamaged, path: place) }
        let tree = try fs.zipTree(zip.path)
        let folder = try targetFolder(to)
        let disk = try fs.volume(folder.path)
        var needed: Int64 = 0
        if request.isWholeZip {
            needed = tree.size(of: 0)
            var target = folder.path.appending(ItemName.stem(zip.path.name))
            let base = target.name
            if try existing(target) != nil { target = try freeName(target, style: .number, isFolder: true) }
            var step = Step(n: 0, kind: .extract, source: zip.path, target: target)
            (step.zip, step.fingerprint, step.targetFolder) = (zip.path, zip.fingerprint, folder.fingerprint.mark)
            (step.freeName, step.baseName) = (true, base)
            _ = draft.add(step)
            for name in tree.refused + tree.linksOutside(0) { draft.warn(Warning(.zipUnsafe, name: name)) }
        } else {
            guard !request.items.isEmpty else { throw WerfError(.notUnderstood) }
            var seen = Set<Int>()
            for path in request.items {
                guard !path.isRoot, let node = tree.node(at: path.parts) else { throw WerfError(.gone, path: zip.path, name: path.text) }
                guard seen.insert(node).inserted else { continue }
                let (sum, isTooLarge) = needed.addingReportingOverflow(tree.size(of: node))
                needed = isTooLarge ? .max : sum
                for name in tree.linksOutside(node) { draft.warn(Warning(.zipUnsafe, name: name)) }
                try addExtract(tree, node, path.parts, of: zip, to: folder, disk, parent: nil, &draft)
            }
        }
        // Unpacking always writes everything, so without room for it nothing starts.
        if needed > disk.free { throw WerfError(.diskFull, path: folder.path, bytes: needed) }
    }

    private func addExtract(
        _ tree: ZipTree, _ node: Int, _ parts: [String], of zip: Item, to folder: Item, _ disk: Volume, parent: Int?, _ draft: inout Draft
    ) throws {
        let one = tree.nodes[node]
        let target = folder.path.appending(one.name)
        var step = Step(n: 0, kind: .extract, source: zip.path.appending(parts: parts), target: target)
        (step.zip, step.fingerprint, step.targetFolder, step.parent) = (zip.path, zip.fingerprint, folder.fingerprint.mark, parent)
        let old = try existing(target)
        let key = disk.key(one.name)
        if let old {
            let source = Item(
                path: zip.path.appending(parts: parts), kind: one.kind,
                fingerprint: Fingerprint(
                    volume: zip.fingerprint.volume, file: "", size: one.item?.size ?? 0,
                    modified: one.item?.modified.map { Int64($0.timeIntervalSince1970 * 1e9) } ?? zip.fingerprint.modified))
            // The zip itself must not give way to an item that comes out of it.
            let holdsZip = zip.path.isSameOrInside(old.path)
            var offers: [Choice] = [.skip, .keepBoth]
            let refused: ErrorCode? = holdsZip ? .refusedSource : disk.trash == nil && (one.kind == .folder || old.kind == .folder) ? .noTrash : nil
            if refused == nil { offers.insert(.replace, at: 0) }
            let isOnTheWay = holdsZip && zip.path != old.path
                && one.children.contains { disk.key(tree.nodes[$0].name) == disk.key(zip.path.parts[old.path.parts.count]) }
            if one.kind == .folder, old.kind == .folder, !isOnTheWay { offers.append(.merge) }
            step.clash = Clash(with: old.kind, offers: offers, replaceRefused: refused, facts: ClashFacts(source: source, target: old))
            step.targetFingerprint = old.fingerprint
        } else if let kind = draft.taken[folder.path]?[key] {
            step.clash = Clash(with: kind, offers: [.skip, .keepBoth], replaceRefused: .refusedSource)
        }
        draft.taken[folder.path, default: [:]][key] = one.kind
        if step.clash != nil, disk.trash == nil { draft.warn(Warning(.noTrash, disk: disk.mount)) }
        let n = draft.add(step)
        if let old, step.clash?.offers.contains(.merge) == true {
            for child in one.children {
                try addExtract(tree, child, parts + [tree.nodes[child].name], of: zip, to: old, disk, parent: n, &draft)
            }
        }
    }
}
