import Foundation

// Which plugins may run (WRF-R101 to WRF-R105, WRF-R113). The book starts nothing and reads no plugin:
// PluginHost tells it what is on the disk.

public enum PluginState: String, Codable, Sendable {
    /// `noSandbox`: this Mac cannot keep a plugin in its box, so none starts.
    case broken, noSandbox, waiting, changed, suspended, off, on
}

/// A plugin as the Plugins tab and the test program show it.
public struct PluginInfo: Equatable, Sendable, Identifiable {
    /// The name of its folder, which is the id of a plugin that is not broken.
    public var id: String
    public var state: PluginState
    public var manifest: PluginManifest?
    public var files: FoundPlugin.Files?
    public var broken: PluginBroken?
    /// The fault that suspended it.
    public var suspendedBy: ErrorCode?
    public var approvedAt: Date?
    public var faults = 0
    /// The user switched it on and nothing changed since, also when this Mac cannot start it.
    public var isWanted = false

    public var name: String { manifest?.name ?? id }

    /// The code of 4.10 for a plugin that cannot start by itself.
    public var why: ErrorCode? {
        switch state {
        case .broken: .pluginBroken
        case .noSandbox: .noSandbox
        case .changed: .pluginChanged
        case .suspended: .pluginSuspended
        case .waiting, .off, .on: nil
        }
    }
}

/// What PluginHost needs for one start, when the book allows it.
public struct PluginPermit: Equatable, Sendable {
    public var manifest: PluginManifest
    public var files: FoundPlugin.Files
    /// The version of the runtime at the yes.
    public var runtimeVersion: String?
}

public actor PluginBook {
    fileprivate struct Yes: Equatable {
        enum State: String { case on, off, suspended }
        var state = State.on
        var prints: PluginPrints
        var runtimeVersion: String?
        var level: PluginLevel
        var contents: Bool
        var approvedAt: Date
        var faults: [Date] = []
        var suspendedBy: ErrorCode?
    }

    private let store: any UserDataStore
    private let clock: any WerfClock
    private var document = DataDocument(.plugins)
    private var found: [FoundPlugin] = []
    /// What Werf itself recorded of each yes, apart from `plugins.json` (S35).
    public private(set) var records: [String: String]
    private var hasSandbox = true
    /// The setting "Use plugins".
    private var isEnabled = true
    private var columns = PluginColumns()

    public init(store: any UserDataStore, clock: any WerfClock, records: [String: String]) {
        (self.store, self.clock, self.records) = (store, clock, records)
    }

    // MARK: What is there

    /// Takes the plugins folder as it is now. A plugin that is gone takes its yes with it (US-46/AC11).
    /// Answers the notices about `plugins.json` itself. When that cannot be read, no yes goes and this throws.
    @discardableResult
    public func take(_ found: [FoundPlugin], hasSandbox: Bool) throws -> [DataNotice] {
        self.found = found.sorted { $0.name < $1.name }
        self.hasSandbox = hasSandbox
        var notices = try load()
        let names = Set(found.map(\.name))
        for id in Set(document.entries.map(\.id) + records.keys) where !names.contains(id) {
            document.remove(id)
            records[id] = nil
        }
        notices += save()
        columns.keepOnly(Set(list().filter { $0.state == .on }.map(\.id)))
        return notices
    }

    public func setEnabled(_ isOn: Bool) {
        isEnabled = isOn
        if !isOn { columns.keepOnly([]) }
    }

    public func list() -> [PluginInfo] { found.map(info) }
    public func info(_ id: String) -> PluginInfo? { found.first { $0.name == id }.map(info) }

    /// The plugins whose parts show now.
    public func active() -> [PluginInfo] { isEnabled ? list().filter { $0.state == .on } : [] }

    private func info(_ plugin: FoundPlugin) -> PluginInfo {
        var info = PluginInfo(id: plugin.name, state: .waiting, manifest: plugin.manifest, files: plugin.files, broken: plugin.broken)
        let yes = yes(plugin.name)
        if let yes {
            info.approvedAt = yes.approvedAt
            info.faults = yes.faults.count { !isOld($0) }
            info.isWanted = yes.state == .on && yes.prints == plugin.files?.prints
        }
        if plugin.broken != nil { info.state = .broken; return info }
        if !hasSandbox { info.state = .noSandbox; return info }
        guard let yes else { return info }
        if yes.prints != plugin.files?.prints { info.state = .changed; return info }
        switch yes.state {
        case .on: info.state = .on
        case .off: info.state = .off
        case .suspended: (info.state, info.suspendedBy) = (.suspended, yes.suspendedBy)
        }
        return info
    }

    // MARK: The user decides

    /// The user's own yes to the files as they are now (WRF-R103). `seen` are the files that the
    /// approval screen showed, so a change behind that screen gets no yes.
    public func approve(_ id: String, seen: PluginPrints, runtimeVersion: String?) throws -> [DataNotice] {
        guard let plugin = found.first(where: { $0.name == id }) else { throw WerfError(.gone) }
        guard plugin.broken == nil, let manifest = plugin.manifest, let files = plugin.files else { throw WerfError(.pluginBroken) }
        guard files.prints == seen else { throw WerfError(.pluginChanged) }
        guard manifest.runtime == nil || runtimeVersion != nil else { throw WerfError(.pluginTime) }
        return try write(
            Yes(prints: files.prints, runtimeVersion: runtimeVersion, level: manifest.level, contents: manifest.contents, approvedAt: clock.now),
            for: id)
    }

    public func takeBack(_ id: String) throws -> [DataNotice] {
        guard found.contains(where: { $0.name == id }) || document[id] != nil else { throw WerfError(.gone) }
        // It works also when the list cannot be read: without its record there is no yes.
        var unread: WerfError?
        do { _ = try load() } catch { unread = error }
        document.remove(id)
        records[id] = nil
        columns.forget(id)
        return unread.map { [.notSaved(.plugins, $0.code)] } ?? save()
    }

    /// Switches a plugin on or off. On again counts its faults from zero (US-47/AC11).
    public func set(_ id: String, isOn: Bool) throws -> [DataNotice] {
        guard let info = info(id) else { throw WerfError(.gone) }
        guard var yes = yes(id), info.state != .changed || !isOn else { throw WerfError(info.why ?? .declined) }
        guard info.state != .broken else { throw WerfError(.pluginBroken) }
        yes.state = isOn ? .on : .off
        if isOn { yes.faults = [] }
        yes.suspendedBy = nil
        columns.forget(id)
        return try write(yes, for: id, always: !isOn)
    }

    // MARK: Before a start, and after a fault

    /// Whether a call may go out, with the files as they are at this moment.
    public func permit(_ part: PluginPart, now plugin: FoundPlugin?, items: Int) throws -> PluginPermit {
        guard isEnabled else { throw WerfError(.declined) }
        if let plugin, let index = found.firstIndex(where: { $0.name == plugin.name }), found[index] != plugin {
            found[index] = plugin
        } else if plugin == nil {
            found.removeAll { $0.name == part.plugin }
        }
        guard let info = info(part.plugin) else { throw WerfError(.gone) }
        guard info.state == .on, let manifest = info.manifest, let files = info.files else {
            if info.state != .off { columns.forget(part.plugin) }
            throw WerfError(info.why ?? .declined)
        }
        guard manifest.entry(part.kind, part.name) != nil else { throw WerfError(.notUnderstood) }
        guard items <= PluginLimits.items else { throw WerfError(.tooManyItems) }
        return PluginPermit(manifest: manifest, files: files, runtimeVersion: yes(part.plugin)?.runtimeVersion)
    }

    /// The runtime is another version than at the yes, though its program is the same (A20).
    public func runtimeChanged(_ id: String) -> [DataNotice] {
        guard var yes = yes(id) else { return [] }
        yes.prints.runtime = "version"
        columns.forget(id)
        return (try? write(yes, for: id, always: true)) ?? []
    }

    /// Counts a fault, and answers whether the plugin is suspended now.
    public func fault(_ id: String, _ code: ErrorCode) -> Bool {
        guard var yes = yes(id), yes.state == .on else { return false }
        yes.faults = yes.faults.filter { !isOld($0) } + [clock.now]
        if yes.faults.count >= PluginLimits.faults {
            (yes.state, yes.suspendedBy) = (.suspended, code)
            columns.forget(id)
        }
        // A list that cannot be saved still counts while Werf runs.
        _ = try? write(yes, for: id, always: true)
        return yes.state == .suspended
    }

    private func isOld(_ time: Date) -> Bool { abs(clock.now.timeIntervalSince(time)) >= PluginLimits.faultTime }

    // MARK: Answers

    /// Reads an answer and checks it (5.10). Nothing of a refused answer comes out.
    public nonisolated func check(
        _ data: Data, _ entry: PluginManifest.Entry, for request: PluginRequest, fresh: ItemPath?, by manifest: PluginManifest,
        _ rules: PluginRules
    ) throws -> PluginResult {
        try rules.check(
            PluginAnswer(data, for: entry), for: request, fresh: fresh,
            mark: PluginMark(id: manifest.id, name: manifest.name, title: entry.title))
    }

    // MARK: Columns

    public func known(_ part: PluginPart, _ items: [PluginItem]) -> [ItemPath: PluginValue?] { columns.known(part, items) }
    /// The items to ask for now: at most 200, each only once.
    public func next(_ part: PluginPart, _ items: [PluginItem], in folder: ItemPath) -> [PluginItem] { columns.next(part, items, in: folder) }
    public func keep(_ part: PluginPart, _ items: [PluginItem], _ values: [ItemPath: PluginValue]) { columns.keep(part, items, values) }
    /// This folder is not asked again until it is opened again (Q46).
    public func columnFailed(_ part: PluginPart, in folder: ItemPath) { columns.failed(part, in: folder) }
    public func opened(_ folder: ItemPath) { columns.opened(folder) }

    // MARK: The file

    /// Throws when the file is there and cannot be read: that is no empty list, and nothing may be saved over it.
    private func load() throws(WerfError) -> [DataNotice] {
        let read: Data?
        do { read = try store.load(document.file) } catch { throw error as? WerfError ?? WerfError(.noAccess) }
        guard let data = read else {
            // The file is gone: then there is no yes any more.
            if document.exists { document = DataDocument(.plugins) }
            return []
        }
        guard document.read(data) == .broken else { return [] }
        document = DataDocument(.plugins)
        let name = "\(document.file).broken-\(clock.now.fileStamp)"
        guard (try? store.setAside(document.file, as: name)) != nil else { return [] }
        return [.broken(.plugins, file: name)]
    }

    private func save() -> [DataNotice] {
        guard document.hasChanges else { return [] }
        do {
            let data = try document.encoded()
            try store.save(document.file, data)
            document.wasSaved(data)
            return []
        } catch { return [.notSaved(.plugins, (error as? WerfError)?.code ?? .noAccess)] }
    }

    /// `always`: what takes something away from a plugin counts while Werf runs, also when the list cannot be read.
    private func write(_ yes: Yes, for id: String, always: Bool = false) throws -> [DataNotice] {
        var notices: [DataNotice]
        do { notices = try load() } catch {
            guard always else { throw error }
            put(yes, for: id)
            return [.notSaved(.plugins, error.code)]
        }
        if document.isReadOnly { return [.newer(file: document.file)] }
        put(yes, for: id)
        notices += save()
        return notices
    }

    private func put(_ yes: Yes, for id: String) {
        var entry = document[id] ?? DataEntry(id: id)
        func text(_ text: String?) -> JSONValue { text.map { .string($0) } ?? .null }
        entry["state"] = .string(yes.state.rawValue)
        entry["manifest"] = .string(yes.prints.manifest)
        entry["program"] = .string(yes.prints.program)
        entry["runtime"] = text(yes.prints.runtime)
        entry["runtimeVersion"] = text(yes.runtimeVersion)
        entry["level"] = .string(yes.level.rawValue)
        entry["contents"] = .bool(yes.contents)
        entry["approvedAt"] = .string(yes.approvedAt.formatted(.iso8601))
        entry["faults"] = .array(yes.faults.map { .string($0.formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true))) })
        entry["suspendedBy"] = text(yes.suspendedBy?.rawValue)
        document.set(entry, now: clock.now)
        records[id] = Self.record(yes)
    }

    /// The yes for a plugin: only one that Werf recorded itself, for exactly these files and this state.
    private func yes(_ id: String) -> Yes? {
        guard let entry = document[id], let yes = Yes(entry), records[id] == Self.record(yes) else { return nil }
        return yes
    }

    /// The state is part of it, so that no other program switches a plugin on that the user switched off.
    private static func record(_ yes: Yes) -> String {
        [yes.prints.manifest, yes.prints.program, yes.prints.runtime ?? "-", yes.state.rawValue, yes.runtimeVersion ?? "-"].joined(separator: " ")
    }
}

extension PluginBook.Yes {
    fileprivate init?(_ entry: DataEntry) {
        func date(_ value: JSONValue?) -> Date? {
            value?.text.flatMap {
                (try? Date($0, strategy: .iso8601)) ?? (try? Date($0, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
            }
        }
        guard let state = entry["state"]?.text.flatMap(State.init), let manifest = entry["manifest"]?.text,
            let program = entry["program"]?.text, let level = entry["level"]?.text.flatMap(PluginLevel.init),
            let approvedAt = date(entry["approvedAt"])
        else { return nil }
        self.init(
            state: state, prints: PluginPrints(manifest: manifest, program: program, runtime: entry["runtime"]?.text),
            runtimeVersion: entry["runtimeVersion"]?.text, level: level, contents: entry["contents"]?.bool ?? false, approvedAt: approvedAt,
            faults: entry["faults"]?.list?.compactMap(date) ?? [], suspendedBy: entry["suspendedBy"]?.text.flatMap(ErrorCode.init))
    }
}

/// The values of the columns, in memory (6.14).
struct PluginColumns {
    private struct Key: Hashable {
        var part: PluginPart
        var path: ItemPath
        var size: Int64
        var modified: Date?

        init(_ part: PluginPart, _ item: PluginItem) { (self.part, path, size, modified) = (part, item.path, item.size, item.modified) }
    }

    /// When each value was used last, as a number that goes up.
    private var values: [Key: (value: PluginValue?, used: Int)] = [:]
    private var used = 0
    private var failed: [PluginPart: Set<ItemPath>] = [:]
    private let most: Int

    init(most: Int = PluginLimits.cache) { self.most = most }

    mutating func known(_ part: PluginPart, _ items: [PluginItem]) -> [ItemPath: PluginValue?] {
        var known: [ItemPath: PluginValue?] = [:]
        used += 1
        for item in items {
            let key = Key(part, item)
            guard let value = values[key]?.value else {
                if values[key] != nil { known[item.path] = .some(nil); values[key]?.used = used }
                continue
            }
            known[item.path] = value
            values[key]?.used = used
        }
        return known
    }

    func next(_ part: PluginPart, _ items: [PluginItem], in folder: ItemPath) -> [PluginItem] {
        if failed[part]?.contains(folder) == true { return [] }
        return Array(items.lazy.filter { values[Key(part, $0)] == nil }.prefix(PluginLimits.columnItems))
    }

    mutating func keep(_ part: PluginPart, _ items: [PluginItem], _ new: [ItemPath: PluginValue]) {
        used += 1
        for item in items { values[Key(part, item)] = (new[item.path], used) }
        guard values.count > most else { return }
        // A tenth goes at once, so that not every answer sorts them all.
        let old = values.sorted { $0.value.used < $1.value.used }.prefix(values.count - most * 9 / 10)
        for one in old { values[one.key] = nil }
    }

    mutating func failed(_ part: PluginPart, in folder: ItemPath) { failed[part, default: []].insert(folder) }
    mutating func opened(_ folder: ItemPath) { for part in failed.keys { failed[part]?.remove(folder) } }

    mutating func forget(_ id: String) {
        values = values.filter { $0.key.part.plugin != id }
        failed = failed.filter { $0.key.plugin != id }
    }
    mutating func keepOnly(_ ids: Set<String>) {
        values = values.filter { ids.contains($0.key.part.plugin) }
        failed = failed.filter { ids.contains($0.key.plugin) }
    }
}
