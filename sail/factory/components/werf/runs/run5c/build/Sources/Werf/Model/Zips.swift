import AppKit
import Synchronization
import UniformTypeIdentifiers
import WerfCore
import WerfSystem

// A zip in a pane (US-37) and the making of one (US-38). Its folders are no place on the disk: nothing goes
// into them, and an item is copied out before another program gets it.

/// A place inside a zip: the zip itself and the folders in it.
nonisolated struct ZipPlace: Equatable, Sendable {
    var zip: ItemPath
    var inside: [String]

    /// Where a path goes into a zip. The disk is asked, for a folder can have such a name too.
    static func find(_ path: ItemPath, _ files: any AppFiles) -> ZipPlace? {
        for (index, name) in path.parts.enumerated() where isZip(name) {
            let zip = ItemPath.root.appending(parts: Array(path.parts[...index]))
            guard let item = try? files.read(zip) else { return nil }
            if item.kind == .file { return ZipPlace(zip: zip, inside: Array(path.parts[(index + 1)...])) }
        }
        return nil
    }

    static func isZip(_ name: String) -> Bool { name.count > 4 && name.lowercased().hasSuffix(".zip") }
}

/// The lists of the zips that were opened last, so that a step between their folders reads nothing.
nonisolated final class ZipShelf: Sendable {
    static let shared = ZipShelf()
    private struct Known { var zip: ItemPath; var fingerprint: Fingerprint; var tree: ZipTree }
    private let known = Mutex<[Known]>([])

    func tree(_ zip: ItemPath, _ files: any AppFiles) throws -> ZipTree {
        let fingerprint = try files.read(zip).fingerprint
        if let old = known.withLock({ $0.first { $0.zip == zip && $0.fingerprint == fingerprint }?.tree }) { return old }
        let tree = try files.zipTree(zip)
        known.withLock { $0 = Array(($0.filter { $0.zip != zip } + [Known(zip: zip, fingerprint: fingerprint, tree: tree)]).suffix(2)) }
        return tree
    }
}

/// One folder of a zip, as a pane shows it.
nonisolated struct ZipFolder: Sendable {
    var entries: [FolderEntry] = []
    /// The folders have their size at once, for the zip names it.
    var sizes: [String: Int64] = [:]

    init(_ place: ZipPlace, _ files: any AppFiles) throws {
        let tree = try ZipShelf.shared.tree(place.zip, files)
        guard let here = tree.node(at: place.inside), tree.nodes[here].kind == .folder else { throw WerfError(.gone, path: place.zip) }
        let folder = UTType.folder.localizedDescription ?? ""
        // macOS works out the name of a kind anew each time, so with 20,000 items it is asked once for each ending.
        var kinds: [String: (name: String, isPicture: Bool)] = [:]
        entries = tree.nodes[here].children.map { index in
            let node = tree.nodes[index]
            var entry = FolderEntry(name: node.name, kind: node.kind, size: node.kind == .folder ? nil : node.item?.size, changed: node.item?.modified)
            if node.kind == .folder {
                entry.kindName = folder
                sizes[node.name] = tree.size(of: index)
            } else {
                let ending = (node.name as NSString).pathExtension.lowercased()
                let kind = kinds[ending] ?? {
                    let type = UTType(filenameExtension: ending)
                    return (type?.localizedDescription ?? "", type?.conforms(to: .image) == true)
                }()
                kinds[ending] = kind
                (entry.kindName, entry.isPicture) = kind
            }
            return entry
        }
    }
}

extension TabModel {
    /// The folder on the disk: the one that is open, or the one that holds the open zip.
    var holder: ItemPath { zip?.parent ?? folder }
    /// The same with its links resolved.
    var realHolder: ItemPath { zip.map { zip in folder.parts.indices.dropFirst(zip.parts.count - 1).reduce(real) { path, _ in path.parent } } ?? real }
}

extension AppModel {
    // MARK: Looking into a zip

    /// The open zip that a path goes into.
    func zip(of path: ItemPath) -> ItemPath? {
        allTabs.lazy.flatMap(\.columnTabs).compactMap(\.zip).first { path.isInside($0) }
    }

    /// Items in a zip are no files, so another program, a session or a list of places cannot have them (US-37/AC29).
    func isFromZip(_ items: [ItemPath]) -> Bool { items.contains { zip(of: $0) != nil } }

    /// Whether a drop on this folder would go into a zip.
    func isInZip(_ folder: ItemPath) -> Bool { allTabs.contains { $0.zip == folder } || zip(of: folder) != nil }

    /// Only in a pane, and only when the user wants it (US-37, `set.zipInWerf`).
    func opensInWerf(_ entry: FolderEntry) -> Bool { preferences.zipInWerf && entry.kind == .file && ZipPlace.isZip(entry.name) && !tab.isTrash }

    /// Why a zip did not open: the pane stays where it was.
    func tellZip(_ code: ErrorCode, _ zip: ItemPath) {
        let values = ["name": ItemName.visible(zip.name)]
        let key = code == .zipProtected ? "zip.protected" : code == .zipTooMany ? "zip.tooMany" : "zip.damaged"
        var all = values
        if code == .zipTooMany { all["most"] = preferences.zipMostItems.formatted() }
        notice(Message(key, all), about: "zip-\(zip.text)")
    }

    /// What to do when a place in a zip cannot be read. Answers whether that was the case.
    func refuseZip(_ error: WerfError, _ folder: ItemPath, _ tab: TabModel, _ side: Side, _ step: Opening) async -> Bool {
        let files = files
        let old = tab.zip
        let found = await offMain { () -> (zip: ItemPath, isThere: Bool)? in
            if let place = ZipPlace.find(folder, files) { return (place.zip, true) }
            if let old, folder.isSameOrInside(old), !files.exists(old) { return (old, false) }
            // A step back to a zip that went away meanwhile.
            guard let index = folder.parts.firstIndex(where: ZipPlace.isZip) else { return nil }
            let zip = ItemPath.root.appending(parts: Array(folder.parts[...index]))
            return files.exists(zip) || !files.exists(zip.parent) ? nil : (zip, false)
        }
        guard let (zip, isThere) = found else { return false }
        func stepBack() {
            if step == .back { _ = tab.history.goForward() }
            if step == .forward { _ = tab.history.goBack() }
            if tab.state == .loading { tab.state = tab.lastShown == nil ? .closed(Message("zip.damaged", ["name": ItemName.visible(zip.name)])) : .ready }
        }
        let after: Opening = step == .reload ? .restore : step
        switch error.code {
        case .gone:
            await load(tab, in: side, folder: isThere ? zip : zip.parent, step: after)
            if !isThere { notice("zip.gone", ["name": ItemName.visible(zip.name)], about: "gone-\(zip.text)") }
        case .downloadFailed:
            stepBack()
            fetchZip(zip) { [weak self] in self?.go(to: folder, in: side) }
        case .zipDamaged, .zipProtected, .zipTooMany:
            stepBack()
            write(LogLine(time: now, kind: "zipOpen", result: .failed, code: error.code))
            // The zip that is open was made anew, and this one cannot be read.
            if step == .reload { await load(tab, in: side, folder: zip.parent, step: .restore, select: [zip.name]) }
            tellZip(error.code, zip)
        default: return false
        }
        return true
    }

    /// Only a folder on the disk is remembered for the columns.
    static func outside(_ tab: TabModel) -> (ItemPath) -> ItemPath? {
        { tab.holder.isSameOrInside($0) ? $0 : nil }
    }

    /// D17: something must come from the cloud first. Enter is Cancel (P3).
    func askToDownload(_ bytes: Int64, _ names: [String], then act: @escaping () -> Void) {
        ask(
            Question(
                title: texts["zip.download.title", ["size": texts.size(bytes)]], titleKey: "zip.download.title",
                lines: [("zip.download.body", texts["zip.download.body", ["what": texts.what(names)]])], go: "zip.download.go",
                isDestructive: false),
            then: act)
    }

    /// Downloads a zip that the user said yes to, and goes on when it is there.
    func fetchZip(_ zip: ItemPath, then act: @escaping () -> Void) {
        Task {
            let files = files
            let size = await offMain { ((try? files.browse(zip.parent)) ?? []).first { $0.name == zip.name }?.size ?? 0 }
            askToDownload(size, [zip.name]) { [weak self] in Task { if await self?.bringIn(zip) == true { act() } } }
        }
    }

    // MARK: Copying out

    /// Items of a zip go to a folder. The zip stays as it is, whatever key is held.
    func takeOut(_ items: [ItemPath], of zip: ItemPath, to folder: ItemPath, isShown: Bool = true) async {
        guard mayStart() else { return }
        if folder == .trashList { return say("zip.readOnly") }
        let inside = items.map { ItemPath.root.appending(parts: Array($0.parts.dropFirst(zip.parts.count))) }
        let names = items.map(\.name)
        let note = RunNote(
            action: "action.copy", kind: .extract, names: names, folder: folder,
            done: Message("msg.copied", ["what": texts.what(names), "folder": name(of: folder)]))
        var request = Request.extract(inside, of: zip, to: folder)
        request.targetShown = isShown
        await perform(request, note)
    }

    /// "Unzip": a new folder next to the zip, for each of the selected ones.
    func unzip() {
        guard mayStart() else { return }
        let zips = tab.selectedPaths
        Task { for zip in zips { await unzip(zip) } }
    }

    private func unzip(_ zip: ItemPath) async {
        let files = files
        if await offMain({ files.isOnlineOnly(zip) }) { return fetchZip(zip) { [weak self] in Task { await self?.unzip(zip) } } }
        let note = RunNote(action: "action.unzip", kind: .extract, names: [zip.name], folder: zip.parent, selects: true)
        await perform(Request.extract(nil, of: zip, to: zip.parent), note)
    }

    // MARK: Making a zip

    /// The items go into one zip in this folder. What is only online is asked about first.
    func makeZip(_ items: [ItemPath], in folder: ItemPath) {
        guard mayStart(), !items.isEmpty else { return }
        let files = files
        Task {
            let (bytes, names) = await Self.online(items, files)
            if bytes > 0 {
                askToDownload(bytes, names) { [weak self] in self?.startZip(items, in: folder) }
            } else {
                startZip(items, in: folder)
            }
        }
    }

    private func startZip(_ items: [ItemPath], in folder: ItemPath) {
        var request = Request(.zip, items, to: folder, name: texts["zip.archive"])
        request.targetShown = true
        let note = RunNote(
            action: "action.zip", kind: .zip, names: items.map(\.name), folder: folder, isNewItem: items.count > 1, selects: items.count == 1)
        Task { await perform(request, note) }
    }

    /// What must be downloaded for a zip, also deep in the folders. Links are not followed.
    @concurrent
    nonisolated private static func online(_ items: [ItemPath], _ files: any AppFiles) async -> (Int64, [String]) {
        var bytes: Int64 = 0
        var names: [String] = []
        for item in items {
            let own = (try? files.read(item))?.kind
            var open = own == .folder ? [item] : []
            var part: Int64 = 0
            var isOnline = false
            if own != .folder, files.isOnlineOnly(item) {
                isOnline = true
                part = ((try? files.browse(item.parent)) ?? []).first { $0.name == item.name }?.size ?? 0
            }
            while let folder = open.popLast() {
                for entry in (try? files.browse(folder)) ?? [] {
                    if entry.kind == .folder { open.append(folder.appending(entry.name)) }
                    if entry.isOnlineOnly {
                        isOnline = true
                        part += entry.size ?? 0
                    }
                }
            }
            if isOnline { names.append(item.name) }
            bytes += max(part, isOnline ? 1 : 0)
        }
        return (bytes, names)
    }

    /// The load of the boat. Missing items are named first, and the user can go on without them (US-38/AC15).
    func zipBoat(_ items: [ItemPath]) {
        let folder = tab.holder
        let missing = boat.items.map(\.path).filter(boat.missing.contains)
        guard !missing.isEmpty else { return makeZip(items, in: folder) }
        let titleKey = texts.key("zip.missing.title", missing.count)
        let names = missing.map { ItemName.visible($0.name) }
        ask(
            Question(
                title: texts[titleKey, ["n": texts.number(missing.count)]], titleKey: titleKey,
                lines: [("zip.missing.names", names.prefix(12).joined(separator: "\n") + (names.count > 12 ? "\n…" : ""))], go: "zip.missing.go",
                isDestructive: false),
            then: { [weak self] in self?.makeZip(items, in: folder) })
    }

    // MARK: What went wrong

    /// The words for an error of a zip, before anything was written. Answers whether there were some.
    func tellZip(_ error: WerfError, _ request: Request, _ note: RunNote) -> Bool {
        guard note.kind == .zip || note.kind == .extract else { return false }
        let name = ItemName.visible(error.path?.name ?? note.names.first ?? "")
        switch error.code {
        case .zipDamaged, .zipProtected, .zipTooMany: tellZip(error.code, request.zip ?? error.path ?? .root)
        case .diskFull:
            notice("zip.noRoom", ["disk": diskName(error.path), "size": texts.size(error.bytes ?? 0)])
        case .noAccess where note.kind == .zip && error.path != nil && error.path != request.to: notice("zip.unread", ["name": name])
        default: return false
        }
        return true
    }

    /// The same for a run. A step that was stopped names what stopped it.
    func message(ofZip item: ItemResult, _ step: Step?, _ note: RunNote) -> Message? {
        let name = ItemName.visible(item.left?.first?.name ?? item.refused?.first.map { String($0.name.split(separator: "/").last ?? "") } ?? item.source?.name ?? "")
        switch (note.kind, item.reason) {
        case (.zip, .noAccess), (.zip, .gone), (.zip, .cannotKeep): return Message("zip.unread", ["name": name])
        case (.zip, .changedSince): return Message("zip.changed", ["name": name])
        case (.extract, .zipDamaged): return Message("zip.damaged", ["name": ItemName.visible(step?.zip?.name ?? name)])
        case (.extract, .zipUnsafe):
            let isLink = step?.zip.flatMap { zip in
                try? ZipShelf.shared.tree(zip, files).nodes.contains { $0.kind == .link && $0.item.map { item.refused?.map(\.name).contains($0.name) == true } == true }
            }
            return isLink == true ? Message("zip.outside.one") : Message("zip.larger", ["name": name])
        default: return nil
        }
    }

    /// How the making or the unpacking of a zip ended. Answers whether all is said.
    func showZip(_ ran: [ItemResult], _ problems: [ItemResult], _ steps: [Int: Step], _ note: RunNote) -> Bool {
        guard note.kind == .zip || note.kind == .extract else { return false }
        for item in problems {
            guard let message = message(ofZip: item, steps[item.n], note) else { continue }
            notice(message)
            if problems.count == 1, ran.count == 1 || note.kind == .zip { return true }
        }
        let refused = ran.flatMap { $0.state == .done ? $0.refused ?? [] : [] }
        if !refused.isEmpty {
            let key = texts.key("zip.outside", refused.count)
            let done = ran.count { $0.state == .done }
            panel = .report(
                Report(
                    title: Message("result.title", ["done": texts.number(done), "n": texts.number(ran.count)]),
                    lead: Message(key, ["n": texts.number(refused.count)]),
                    rows: refused.map { Report.Row(name: ItemName.visible($0.name), place: nil, text: texts["zip.outside.one"]) }))
            return problems.isEmpty
        }
        guard problems.isEmpty, note.others.isEmpty, let made = ran.first(where: { $0.state == .done })?.target else { return false }
        let name = ItemName.visible(note.names.first ?? "")
        switch note.action {
        case "action.zip": say("zip.made", ["name": ItemName.visible(made.name)])
        case "action.unzip": say("zip.unpacked", ["name": name, "folder": ItemName.visible(made.name)])
        default: return false
        }
        return true
    }

    // MARK: One item for a preview

    /// The items that were unpacked to look at them, the last one last. The folder is emptied at the start
    /// and at the end (5.3).
    private var previewFolder: URL { world.stateFolder.appending(path: "preview") }

    func emptyPreviews() {
        unpacked = []
        let folder = previewFolder
        for one in (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [] {
            try? FileManager.default.removeItem(at: one)
        }
    }

    struct Unpacked: Equatable {
        var place: ZipPlace
        var changed: Date?
        var size: Int64?
        var file: ItemPath
    }

    /// Where the item stands on the disk now. The same rules hold as for copying it out: a size that is not
    /// true stops it, and the mark of a download goes along.
    func unpack(_ subject: PreviewModel.Subject, of zip: ItemPath) async throws -> ItemPath {
        let place = ZipPlace(zip: zip, inside: Array(subject.path.parts.dropFirst(zip.parts.count)))
        if let old = unpacked.first(where: { $0.place == place && $0.changed == subject.entry.changed && $0.size == subject.entry.size }) { return old.file }
        let own = previewFolder.appending(path: UUID().uuidString.lowercased())
        let files = files
        let file: ItemPath
        do { file = try await Self.unpack(place, files, into: own) } catch {
            try? FileManager.default.removeItem(at: own)
            throw error
        }
        guard !isEnding else {
            try? FileManager.default.removeItem(at: own)
            throw CancellationError()
        }
        unpacked.append(Unpacked(place: place, changed: subject.entry.changed, size: subject.entry.size, file: file))
        while unpacked.count > 8 { try? FileManager.default.removeItem(at: unpacked.removeFirst().file.parent.url) }
        return file
    }

    @concurrent
    nonisolated private static func unpack(_ place: ZipPlace, _ files: any AppFiles, into folder: URL) async throws -> ItemPath {
        let tree = try ZipShelf.shared.tree(place.zip, files)
        guard let node = tree.node(at: place.inside), let item = tree.nodes[node].item, item.kind == .file, item.size <= PreviewLimits.zip
        else { throw WerfError(.gone) }
        let own = await ItemPath(folder)
        guard let own else { throw WerfError(.gone) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let target = files.real(own).appending(tree.nodes[node].name)
        try await files.extract(item, of: place.zip, to: target) { _ in
            try Task.checkCancellation()
            return 1 << 20
        }
        return target
    }
}
