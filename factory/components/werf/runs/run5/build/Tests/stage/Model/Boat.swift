import AppKit
import Observation
import WerfCore
import WerfSystem

/// The boat in the sidebar (US-15, SC10).
@Observable
final class BoatModel {
    var items: [BoatItem] = []
    /// Items that are gone now, or whose disk is.
    var missing: Set<ItemPath> = []
    var sizes: [ItemPath: Int64] = [:]
    /// Counts up when something came on board, for the boat to rock once.
    var rocks = 0
    /// Each count of a large folder takes a moment, so it is not done again at once.
    @ObservationIgnored var restsUntil: [ItemPath: ContinuousClock.Instant] = [:]

    var here: [BoatItem] { items.filter { !missing.contains($0.path) } }
    var bytes: Int64 { here.reduce(0) { $0 + (sizes[$1.path] ?? 0) } }
    var isCounting: Bool { here.contains { sizes[$0.path] == nil } }
    var depth: BoatDepth { BoatDepth(count: items.count, bytes: bytes) }
}

/// What is done with all items on the boat.
enum Launch {
    case move, copy, zip, claude, airDrop

    /// The button of D10.
    var key: String {
        switch self {
        case .move: "boat.check.move"
        case .copy: "boat.check.copy"
        case .zip: "boat.check.zip"
        case .claude: "boat.check.send"
        case .airDrop: "boat.check.airDrop"
        }
    }
}

extension AppModel {
    // MARK: The load

    /// The line under the boat.
    var boatLine: Message {
        let count = boat.items.count
        if count == 0 { return Message("boat.empty") }
        if boat.isCounting { return Message("boat.loadCounting", ["n": texts.number(count)]) }
        return Message(texts.key("boat.load", count), ["n": texts.number(count), "size": texts.size(boat.bytes)])
    }

    /// Takes over the list, and looks what is there and how large it is.
    func readBoat() {
        let items = data[.stack].boat
        if items != boat.items { boat.items = items }
        let paths = Set(items.map(\.path))
        boat.sizes = boat.sizes.filter { paths.contains($0.key) }
        boat.restsUntil = boat.restsUntil.filter { paths.contains($0.key) }
        checkBoat()
        watch()
    }

    /// `changed` are the folders in which something happened. Sizes of items there are counted again.
    func checkBoat(changed: [String]? = nil) {
        guard !boat.items.isEmpty || !boat.missing.isEmpty else { return }
        let files = files
        let stale = Set(
            boat.items.map(\.path).filter { path in
                changed?.contains { $0 == path.parent.absolute || $0 == path.absolute || $0.hasPrefix(path.absolute + "/") } == true
            })
        lanes["boat"].run { [weak self] in
            guard let self else { return (gone: Set<ItemPath>(), kinds: [ItemPath: Int64?]()) }
            let asked = asked
            let paths = boat.items.map(\.path)
            let lost = Set(paths.filter(isOnMissingDisk))
            let known = paths.filter { !lost.contains($0) && asked.mayTouch($0) }
            let found = await offMain { Self.look(at: known, files) }
            return (lost.union(known.filter { found[$0] == nil }), found)
        } then: { [weak self] gone, found in
            guard let self else { return }
            if gone != boat.missing { boat.missing = gone }
            for case (let path, let size?) in found where boat.sizes[path] != size { boat.sizes[path] = size }
            let folders = found.filter { $0.value == nil }.map(\.key)
            countOnBoat(folders.filter { boat.sizes[$0] == nil || stale.contains($0) })
        }
    }

    /// The size of each item that is there; of a folder it is not known yet.
    nonisolated private static func look(at paths: [ItemPath], _ files: any AppFiles) -> [ItemPath: Int64?] {
        var found: [ItemPath: Int64?] = [:]
        for path in paths {
            guard let item = try? files.read(path) else { continue }
            if item.kind == .folder {
                found[path] = .some(nil)
            } else if files.isOnlineOnly(path) {
                found[path] = ((try? files.browse(path.parent)) ?? []).first { $0.name == path.name }?.size ?? item.size
            } else {
                found[path] = item.size
            }
        }
        return found
    }

    private func countOnBoat(_ folders: [ItemPath]) {
        let files = files
        let asked = asked
        for folder in folders where asked.mayReadAll(of: folder) {
            lanes["boat \(folder.absolute)"].run { [weak self] in
                if let rest = self?.boat.restsUntil[folder] { try? await Task.sleep(until: rest) }
                let start = ContinuousClock.now
                let size = await files.size(of: folder)
                self?.boat.restsUntil[folder] = .now + min(max(ContinuousClock.now - start, .milliseconds(500)), .seconds(60))
                return size
            } then: { [weak self] size in
                guard let self, boat.items.contains(where: { $0.path == folder }) else { return }
                boat.sizes[folder] = size ?? 0
            }
        }
        for folder in folders where !asked.mayReadAll(of: folder) { boat.sizes[folder] = boat.sizes[folder] ?? 0 }
    }

    func putOnBoat(_ paths: [ItemPath]) {
        guard !paths.isEmpty else { return }
        if isFromZip(paths) { return say("zip.readOnly") }
        var new: [ItemPath] = []
        change(.stack) { new = $0.load(paths, byClaude: false, now: $1) }
        if !new.isEmpty { boat.rocks += 1 }
        let names = new.isEmpty ? paths : new
        say(texts.key(new.isEmpty ? "boat.already" : "boat.added", names.count), ["what": texts.what(names.map(\.name))])
    }

    func takeOff(_ paths: [ItemPath]) {
        guard !paths.isEmpty else { return }
        change(.stack) { document, _ in document.unload(paths) }
    }

    func emptyBoat() {
        takeOff(boat.items.map(\.path))
        if panel == .boat { closePanel() }
        say("boat.unloaded")
    }

    // MARK: Launch

    /// First come the items that Claude put there: the user may leave them out (WRF-R26, 6.10).
    func launch(_ launch: Launch) {
        guard launch == .claude || launch == .airDrop || mayStart() else { return }
        let here = boat.here
        guard !here.isEmpty else { return launch == .zip ? tellMissing() : go(launch, []) }
        let byClaude = here.count(where: \.isByClaude)
        guard byClaude > 0 else { return go(launch, here.map(\.path)) }
        askAboutClaude(here.filter(\.isByClaude) + here.filter { !$0.isByClaude }, count: byClaude, launch.key) { [weak self] ticked in
            self?.go(launch, ticked)
        }
    }

    private func go(_ launch: Launch, _ items: [ItemPath]) {
        if panel == .boat { closePanel() }
        switch launch {
        case .move: carry(items, .move)
        case .copy: carry(items, .copy)
        case .zip: zipBoat(items)
        case .claude: items.isEmpty ? tellMissing() : sendToClaude(items)
        case .airDrop:
            guard !items.isEmpty else { return tellMissing() }
            world.airDrop(items, from: mainWindow?.root)
        }
    }

    private func carry(_ items: [ItemPath], _ action: Request.Action) {
        let folder = tab.folder
        if tab.zip != nil { return say("zip.readOnly") }
        if folder == .trashList {
            return action == .move ? moveToTrash(items) : say("trash.noNew")
        }
        let isMove = action == .move
        Task {
            await recovery?.value
            guard mayStart() else { return }
            let answer = await Self.plan(items, action, to: folder, planner)
            var rows = missingRows
            rows += answer.refused.map { row($0.0, $0.1) }
            let names = answer.items.map(\.name)
            var note = RunNote(
                action: isMove ? "action.move" : "action.copy", kind: isMove ? .move : .copy, names: names, folder: folder,
                done: Message(isMove ? "msg.moved" : "msg.copied", ["what": texts.what(names), "folder": name(of: folder)]))
            note.isFromBoat = true
            note.others = rows
            guard let plan = answer.plan else { return nothingLaunched(rows, answer.refused, folder) }
            await go(plan, note, asked: folder)
        }
    }

    private var missingRows: [Report.Row] {
        boat.items.map(\.path).filter(boat.missing.contains).map { row($0, WerfError(.gone, path: $0)) }
    }

    /// Everything on the boat is gone.
    private func tellMissing() { if !missingRows.isEmpty { nothingLaunched(missingRows, [], tab.folder) } }

    private func nothingLaunched(_ rows: [Report.Row], _ refused: [(ItemPath, WerfError)], _ folder: ItemPath) {
        if !refused.isEmpty, refused.count == rows.count, refused.allSatisfy({ $0.1.detail == .alreadyThere }) {
            let name = ItemName.visible(refused[0].0.name)
            return say(texts.key("msg.alreadyHere", refused.count), ["name": name, "folder": self.name(of: folder)])
        }
        if rows.count == 1 { return notice("msg.itemFailed", ["name": rows[0].name, "reason": rows[0].text]) }
        panel = .report(
            Report(title: Message("result.title", ["done": texts.number(0), "n": texts.number(rows.count)]), lead: Message("result.left"), rows: rows))
    }

    private func row(_ path: ItemPath, _ error: WerfError) -> Report.Row {
        var context = Reasons.Context()
        context.disk = diskName(path.parent)
        let isGone = error.code == .gone
        let text =
            switch error.detail {
            case .alreadyThere: texts["msg.alreadyHere", ["name": ItemName.visible(path.name), "folder": name(of: path.parent)]]
            case .intoItself: texts["msg.intoItself"]
            default: texts[Reasons.message(error.code, error.detail, context)]
            }
        return Report.Row(name: ItemName.visible(path.name), place: isGone ? nil : path, text: text)
    }

    /// The plan for all items that can go. An item that cannot is named, and holds up none of the others.
    @concurrent
    nonisolated private static func plan(
        _ items: [ItemPath], _ action: Request.Action, to folder: ItemPath, _ planner: Planner
    ) async -> (plan: Plan?, items: [ItemPath], refused: [(ItemPath, WerfError)]) {
        var left = items
        var refused: [(ItemPath, WerfError)] = []
        while !left.isEmpty {
            do {
                return (try planner.plan(Request(action, left, to: folder, targetShown: true)), left, refused)
            } catch {
                let error = error as? WerfError ?? WerfError(.noAccess)
                guard let path = error.path, let index = left.firstIndex(where: { $0 == path || $0.withoutPrivate == path.withoutPrivate })
                else { return (nil, left, refused + left.map { ($0, error) }) }
                refused.append((left.remove(at: index), error))
            }
        }
        return (nil, [], refused)
    }
}
