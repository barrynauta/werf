/// The items of a zip that one step takes out.
struct ZipNode {
    var tree: ZipTree
    var index: Int

    /// "Unzip" takes everything into a new folder.
    var isWhole: Bool { index == 0 }
    var isFolder: Bool { tree.nodes[index].kind == .folder }
}

extension Runner {
    /// Where the item of a step is in its zip. The directory of the zip is read again when the zip
    /// is another one than for the step before.
    func zipNode(_ step: Step) throws -> ZipNode {
        guard let zip = step.zip, let source = step.source else { throw WerfError(.notUnderstood) }
        let fingerprint = try fs.read(zip).fingerprint
        if openZip?.path != zip || openZip?.fingerprint != fingerprint {
            openZip = (zip, fingerprint, try fs.zipTree(zip))
        }
        let parts = Array(source.parts.dropFirst(zip.parts.count))
        guard let tree = openZip?.tree, let index = tree.node(at: parts) else { throw WerfError(.gone, path: zip) }
        return ZipNode(tree: tree, index: index)
    }
}

/// Unpacks into a temporary place that did not exist before, so nothing in the zip meets an item that
/// was there. Links come last: then no item can be written through one (6.8, 6.10).
struct Unpacker {
    let node: ZipNode
    let zip: ItemPath
    let temporary: ItemPath
    /// What was left out, because it leads out of the place where the items arrive.
    var refused: [RefusedName]

    init(node: ZipNode, zip: ItemPath, temporary: ItemPath) {
        self.node = node
        self.zip = zip
        self.temporary = temporary
        refused = node.isWhole ? node.tree.refused.map { RefusedName($0) } : []
    }

    mutating func run(in runner: Runner) async throws {
        var open: [(node: Int, below: [String])] = [(node.index, [])]
        var folders: [(place: ItemPath, item: ZipItem?)] = []
        var links: [(item: ZipItem, place: ItemPath, depth: Int)] = []
        while let next = open.popLast() {
            let one = node.tree.nodes[next.node]
            let place = temporary.appending(parts: next.below)
            guard one.kind == .folder else {
                guard let item = one.item else { continue }
                if one.kind == .link {
                    links.append((item, place, next.below.count - (node.isWhole ? 1 : 0)))
                } else {
                    try await unpack(item, to: place, in: runner)
                }
                continue
            }
            try await runner.perform(.makeFolder, place) { try runner.fs.makeFolder(place) }
            folders.append((place, one.item))
            for child in one.children.reversed() { open.append((child, next.below + [node.tree.nodes[child].name])) }
        }
        for link in links {
            guard ZipTree.staysInside(link.item.link, depth: link.depth) else {
                refused.append(RefusedName(link.item.name))
                continue
            }
            try await unpack(link.item, to: link.place, in: runner)
        }
        if !node.isWhole, !node.isFolder, let one = refused.first {
            throw Runner.Halt(state: .failed, reason: .zipUnsafe, refused: [one])
        }
        // The date of a folder comes after everything that goes into it.
        for folder in folders.reversed() {
            try await runner.perform(.setTags, folder.place) { try runner.fs.finishUnpacked(folder.place, like: folder.item, of: zip) }
        }
    }

    private func unpack(_ item: ZipItem, to place: ItemPath, in runner: Runner) async throws {
        let before = runner.bytesOfItem
        do {
            try await runner.perform(.extract, place, bytes: item.size) {
                try await runner.fs.extract(item, of: zip, to: place) { done in try await runner.blockDone(done, before: before) }
            }
        } catch let error as WerfError where error.code == .zipUnsafe || error.code == .zipDamaged || error.code == .nameInvalid {
            throw Runner.Halt(state: .failed, reason: error.code, refused: [RefusedName(item.name, error.code)])
        }
    }
}
