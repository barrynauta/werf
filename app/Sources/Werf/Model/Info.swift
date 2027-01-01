import Foundation
import Observation
import UniformTypeIdentifiers
import WerfCore

// All about what is selected (US-26, SC15). Nothing is downloaded for it.

@Observable
final class InfoModel {
    struct Row: Equatable, Identifiable {
        /// The name in the identifiers, such as `created`, or the name that Spotlight uses.
        var field: String
        var label: String
        var value: String
        var id: String { field }
    }

    /// One item, or the only one of several that is not named.
    var path: ItemPath?
    var name = ""
    var count = 0
    /// Nothing while a folder is counted.
    var size: Int64?
    var isCounting = false
    var rows: [Row] = []
    var isMetaOpen = false
    /// Nothing while Spotlight looks.
    var metadata: FileMetadata?

    @ObservationIgnored fileprivate var known: [Item] = []
    @ObservationIgnored fileprivate var counting: Task<Void, Never>?
    @ObservationIgnored fileprivate var recounting: Task<Void, Never>?
    @ObservationIgnored fileprivate var number = 0

    fileprivate struct Item: Equatable {
        var path: ItemPath
        var entry: FolderEntry
        /// What the list counted already.
        var size: Int64?
    }

    fileprivate func clear() {
        counting?.cancel()
        number += 1
        known = []
        path = nil
        name = ""
        count = 0
        size = nil
        isCounting = false
        rows = []
        metadata = nil
    }
}

extension AppModel {
    /// Goes along with the selection while an Info tab is in view. Without one it shows the folder.
    func updateInfo() {
        guard lowerShows(.info) else {
            if info.count > 0 { info.clear() }
            return
        }
        let tab = tab
        _ = timeTick
        guard tab.state == .ready else { return }
        let selected = tab.selected
        if selected.isEmpty {
            guard !tab.isTrash else { return info.clear() }
            let folder = tab.folder
            let files = files
            let place = tab.zip ?? folder
            _ = tab.entries
            lanes["info folder"].run {
                await offMain { try? files.read(files.real(place)) }
            } then: { [weak self] item in
                guard let self, self.tab.folder == folder, self.tab.selection.isEmpty, let item else { return }
                let isZip = place != folder || self.tab.zip != nil
                var entry = FolderEntry(name: place.name, kind: isZip ? .file : .folder, changed: item.fingerprint.modifiedDate, created: item.created)
                entry.kindName = isZip ? UTType.zip.localizedDescription ?? "" : texts["one.kind.folder"]
                show([.init(path: place, entry: entry, size: isZip ? item.size : nil)])
            }
            return
        }
        if selected.count == 1 { fillCells(tab, selected) }
        show(selected.map { .init(path: tab.path($0), entry: $0, size: $0.kind == .folder ? tab.sizes[$0.id] : $0.size) })
    }

    private func show(_ items: [InfoModel.Item]) {
        let info = info
        guard items != info.known else { return }
        let isSame = items.map(\.path) == info.known.map(\.path)
        info.known = items
        info.number += 1
        info.count = items.count
        info.path = items.count == 1 ? items[0].path : nil
        info.name = items.count == 1 ? items[0].path.isRoot ? diskName(.root) : ItemName.visible(items[0].path.name) : ""
        count(items, isSame: isSame)
        guard items.count == 1 else {
            info.rows = []
            info.metadata = nil
            return
        }
        readRows(items[0], info.number, isSame: isSame)
    }

    /// Folders that the list did not count are counted here.
    private func count(_ items: [InfoModel.Item], isSame: Bool) {
        let info = info
        info.counting?.cancel()
        let asked = asked
        let open = items.filter { $0.size == nil && $0.entry.kind == .folder && asked.mayReadAll(of: $0.path) }.map(\.path)
        let known = items.reduce(0) { $0 + ($1.size ?? 0) }
        // The size of a folder that Werf may not read by itself is not known, and that is not zero.
        let isUnknown = items.contains { $0.size == nil && $0.entry.kind == .folder && !asked.mayReadAll(of: $0.path) }
        guard !isUnknown else {
            info.size = nil
            info.isCounting = false
            return
        }
        guard !open.isEmpty else {
            info.size = known
            info.isCounting = false
            return
        }
        if !isSame { info.size = nil }
        info.isCounting = true
        let files = files
        info.counting = Task { [weak info] in
            var total = known
            for folder in open {
                total += await files.size(of: folder) ?? 0
                if Task.isCancelled { return }
            }
            info?.size = total
            info?.isCounting = false
        }
    }

    /// Something changed deep in a folder that is shown. A count that runs ends first, and changes that come
    /// close together are one count.
    func recountInfo(_ changed: [String]) {
        let info = info
        // Events have the real place. That is known from the pane, so the disk is not asked for it.
        let tab = tab
        let folders = info.known.filter { $0.size == nil && $0.entry.kind == .folder }.map { item in
            (item.path == tab.folder
                ? tab.real
                : tab.showsFlat && item.path.isInside(tab.folder)
                    ? tab.real.appending(parts: Array(item.path.parts.dropFirst(tab.folder.parts.count))) : tab.real.appending(item.entry.name)).absolute
        }
        guard info.recounting == nil,
            folders.contains(where: { folder in changed.contains { $0 == folder || $0.hasPrefix(folder + "/") } })
        else { return }
        let number = info.number
        info.recounting = Task { [weak self] in
            await info.counting?.value
            try? await Task.sleep(for: .milliseconds(300))
            info.recounting = nil
            guard let self, info.number == number else { return }
            count(info.known, isSame: true)
        }
    }

    nonisolated private struct Rights: Sendable {
        var key: String?
        var lastOpened: Date?
    }

    private func readRows(_ item: InfoModel.Item, _ number: Int, isSame: Bool) {
        let info = info
        let files = files
        let (path, entry) = (item.path, item.entry)
        if !isSame {
            info.rows = []
            info.metadata = nil
        }
        let (world, asked) = (world, asked)
        if zip(of: path) != nil {
            // Inside a zip nothing is read from the disk, and nothing can be changed.
            info.rows = [
                ("changed", entry.changed.map { texts.fullDate($0) }), ("kind", entry.kindName), ("path", path.absolute), ("rights", texts["info.rights.read"]),
            ].compactMap { field, value in value.flatMap(\.nonEmpty).map { .init(field: field, label: texts["info.\(field)"], value: $0) } }
            return info.metadata = .values([])
        }
        Task {
            let (rights, metadata) = await (
                offMain { () -> Rights in
                    guard asked.mayTouch(path) else { return Rights(key: nil) }
                    let place = files.real(path).absolute
                    let key = Darwin.access(place, W_OK) == 0 ? "write" : Darwin.access(place, R_OK) == 0 ? "read" : "none"
                    return Rights(key: "info.rights.\(key)", lastOpened: try? path.url.resourceValues(forKeys: [.contentAccessDateKey]).contentAccessDate)
                }, asked.mayTouch(path) ? world.metadata(path) : .values([])
            )
            guard info.number == number else { return }
            var opened = rights.lastOpened
            if case .values(let all) = metadata, case .string(let text)? = all.first(where: { $0.name == "kMDItemLastUsedDate" })?.value {
                opened = (try? Date(text, strategy: .iso8601)) ?? opened
            }
            let texts = texts
            func row(_ field: String, _ value: String?) -> InfoModel.Row {
                .init(field: field, label: texts["info.\(field)"], value: value ?? "")
            }
            let fullDate: (Date) -> String = { texts.fullDate($0) }
            info.rows = [
                row("created", entry.created.map(fullDate)), row("changed", entry.changed.map(fullDate)),
                row("added", entry.added.map(fullDate)), row("opened", opened.map(fullDate)), row("kind", entry.kindName),
                row("path", path.absolute), row("tags", entry.tags.map(\.name).joined(separator: ", ")), row("rights", rights.key.map { texts[$0] } ?? ""),
            ].filter { !$0.value.isEmpty || $0.field == "tags" }
            info.metadata = metadata
        }
    }

    /// The facts, with the plugin columns that are on after the kind (SC15).
    var infoRows: [InfoModel.Row] {
        let tab = tab
        guard info.count == 1, let entry = tab.selected.first, tab.selected.count == 1, info.path == tab.path(entry), tab.zip == nil else { return info.rows }
        let cells = pluginColumns(tab).compactMap { shown -> InfoModel.Row? in
            guard shown.entry.takes(entry.name, entry.kind), let cell = cell(shown.part, entry, in: tab) else { return nil }
            var value = cellText(cell)
            if case .value(.date(let date)?) = cell { value = texts.fullDate(date) }
            return value.isEmpty ? nil : .init(field: shown.id, label: shown.title, value: value)
        }
        guard !cells.isEmpty, let kind = info.rows.firstIndex(where: { $0.field == "kind" }) else { return info.rows }
        return Array(info.rows[...kind]) + cells + info.rows[(kind + 1)...]
    }

    /// What Spotlight knows, as rows.
    var metaRows: [InfoModel.Row] {
        guard case .values(let values)? = info.metadata else { return [] }
        return values.map { .init(field: $0.name, label: $0.label, value: text($0.value)) }
    }

    private func text(_ value: JSONValue) -> String {
        switch value {
        case .string(let text): (try? Date(text, strategy: .iso8601)).map(texts.fullDate) ?? text
        case .int(let number): String(number)
        case .number(let number): number.formatted(.number.precision(.fractionLength(0...4)).grouping(.never).locale(Locale(identifier: "en_US_POSIX")))
        case .bool(let isOn): isOn ? "1" : "0"
        case .array(let all): all.map(text).joined(separator: ", ")
        default: ""
        }
    }

    /// The size as it is copied: what stands there.
    var infoSize: String {
        let info = info
        guard let size = info.size else { return info.isCounting ? texts["item.counting"] : " " }
        guard info.count > 1 else { return texts.size(size) }
        return texts["info.several", ["n": texts.number(info.count), "size": texts.size(size)]]
    }

    func copyInfo(_ row: InfoModel.Row) {
        Clipboard.write(text: row.value)
        say("info.copied", ["field": row.label])
    }

    /// "Get Info": the tab comes to the front, and is made when there is none (US-26/AC6, AC8).
    func getInfo() {
        guard let tab = lower.tabs.first(where: { $0.kind == .info }) else { return openLowerTab(.info, takesKeyboard: false) }
        showLowerTab(tab, takesKeyboard: false)
    }

    /// The menu of the empty space is about the folder, so nothing stays selected.
    func getInfoOfFolder() {
        tab.selection = []
        getInfo()
    }
}
