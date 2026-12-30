import AppKit
import Observation
import WerfCore
import WerfSystem

// The plugins as the window knows them (US-46 to US-53). PluginBook decides what may run and PluginHost
// runs it; here are the parts that show, what the user does with them, and what Werf says of it.

/// What a cell of a plugin column shows.
enum PluginCell: Equatable {
    case waiting
    /// Nothing inside: the plugin has no value for the item.
    case value(PluginValue?)
}

/// One part of a plugin that is on, with the words of its manifest.
struct ShownPart: Equatable, Identifiable {
    var part: PluginPart
    var entry: PluginManifest.Entry
    var plugin: String
    var id: String { part.key }
    var title: String { ItemName.visible(entry.title) }
}

/// A sidebar section of a plugin while Werf runs. It always starts folded, so nobody is asked at the start.
struct PluginSource: Equatable {
    struct Line: Equatable {
        var path: ItemPath
        var title: String
        var isFolder: Bool
    }
    var isOpen = false
    var text = ""
    var lines: [Line] = []
    /// The last answer had nothing in it.
    var isEmpty = false
    /// Why there is no answer, in the words of the plugin.
    var cannot: String?
    var isAsking = false
    /// It takes longer than a moment.
    var showsAsking = false
    /// Goes up with each question, so that an old answer is not shown.
    var number = 0
}

@Observable
final class PluginsModel {
    /// Every plugin that was found, by name.
    fileprivate(set) var list: [PluginInfo] = []
    /// The parts that show now, by title.
    fileprivate(set) var actions: [ShownPart] = []
    fileprivate(set) var columns: [ShownPart] = []
    fileprivate(set) var previews: [ShownPart] = []
    fileprivate(set) var sources: [ShownPart] = []
    var sections: [PluginPart: PluginSource] = [:]
    /// The field of a section that must get the keyboard.
    var wantsField: PluginPart?
    /// The row of the settings that has the keyboard, and which of its controls; 0 is the row itself.
    var row: String?
    var control = 0
    /// Where the button with the three dots of each row is.
    @ObservationIgnored var menuPlaces: [String: CGPoint] = [:]
    /// The processes that run, by plugin.
    fileprivate(set) var running: [String: Int32] = [:]
    fileprivate(set) var hasSandbox = true
    @ObservationIgnored fileprivate(set) var host: PluginHost?
    @ObservationIgnored fileprivate(set) var book: PluginBook?
    /// The columns that are asked now.
    @ObservationIgnored fileprivate var asking: Set<PluginPart> = []
    /// Folders in which a column was too slow, so that it is said once.
    @ObservationIgnored fileprivate var saidSlow: Set<String> = []
    @ObservationIgnored fileprivate var saidNoSandbox = false
    /// The preview that is asked for now; the next one waits for it.
    @ObservationIgnored fileprivate var previewing: Task<Void, Never>?

    func column(_ part: PluginPart) -> ShownPart? { columns.first { $0.part == part } }
    func info(_ id: String) -> PluginInfo? { list.first { $0.id == id } }
    func source(_ part: PluginPart) -> PluginSource { sections[part] ?? PluginSource() }
}

extension AppModel {
    // MARK: Start and end

    /// After the runs of a crash are settled, for one of them can still need a file of a plugin.
    func startPlugins() async {
        let around = world.pluginAround
        guard let folders = try? PluginFolders(state: world.stateFolder, homes: world.pluginHomes, own: [world.configFolder]),
            let yes = try? UserDataFolder(world.stateFolder)
        else { return }
        let book = PluginBook(store: yes, clock: world.clock, records: claude.access.plugins)
        let (events, feed) = AsyncStream.makeStream(of: PluginEvent.self)
        let files = files
        let guarded = world.pluginHomes.compactMap { ItemPath($0) }.map { $0.appending(".claude") }
        let settings = coreSettings
        let host = PluginHost(
            folders, book: book, limits: pluginLimits, around: around,
            rules: { PluginRules(planner: Planner(fs: files, settings: settings), guarded: guarded) }, events: { feed.yield($0) })
        (plugins.host, plugins.book) = (host, book)
        Task { [weak self] in for await event in events { self?.take(event) } }
        await host.clean()
        await host.setEnabled(claude.isOn(.pluginsOn))
        await readPlugins()
    }

    /// Reads the plugins folder: at the start, and each time that the tab Plugins opens (WRF-R102).
    func readPlugins() async {
        guard let host = plugins.host else { return }
        #if WERF_TEST
        await host.use(hasSandbox: world.pluginAround.hasSandbox)
        #endif
        do {
            tell(try await host.refresh())
            closeNotice(about: "plug.unread")
        } catch {
            let reason = texts[Reasons.message((error as? WerfError)?.code ?? .noAccess, nil, .init())]
            notice("plug.unread", ["reason": reason], about: "plug.unread")
        }
        await syncPlugins()
        if plugins.list.contains(where: { $0.state == .noSandbox && $0.isWanted }), claude.isOn(.pluginsOn), !plugins.saidNoSandbox {
            plugins.saidNoSandbox = true
            notice("plug.noSandbox", about: "plug.noSandbox")
        }
    }

    private func tell(_ notices: [DataNotice]) { for notice in notices { tell(notice) } }

    /// Takes over what the book says now, and keeps Werf's own record of each yes (S35).
    private func syncPlugins() async {
        guard let book = plugins.book, let host = plugins.host else { return }
        let list = await book.list().sorted { ($0.name.lowercased(), $0.id) < ($1.name.lowercased(), $1.id) }
        let active = await book.active()
        let records = await book.records
        if list.contains(where: { $0.state != .broken }) { plugins.hasSandbox = await host.hasSandbox() }
        if claude.access.plugins != records {
            claude.access.plugins = records
            store.write(claude.access, "access.json")
        }
        func parts(_ kind: PluginKind) -> [ShownPart] {
            active.flatMap { info in (info.manifest?.parts(kind) ?? []).map { ShownPart(part: $0.part, entry: $0.entry, plugin: ItemName.visible(info.name)) } }
                .sorted { ($0.title.lowercased(), $0.id) < ($1.title.lowercased(), $1.id) }
        }
        let old = plugins.columns
        if plugins.list != list { plugins.list = list }
        if plugins.actions != parts(.action) { plugins.actions = parts(.action) }
        if plugins.columns != parts(.column) { plugins.columns = parts(.column) }
        // Of two plugins for one type the first one by name draws it.
        let previews = parts(.preview).sorted { ($0.plugin.lowercased(), $0.id) < ($1.plugin.lowercased(), $1.id) }
        if plugins.previews != previews {
            plugins.previews = previews
            preview.read()
            look?.preview.read()
        }
        if plugins.sources != parts(.source) { plugins.sources = parts(.source) }
        for part in plugins.sections.keys where !plugins.sources.contains(where: { $0.part == part }) { plugins.sections[part] = nil }
        keys = KeyMap(changes: preferences.keys, actions: plugins.actions.map(\.id))
        for (id, info) in Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) }) where info.state == .on {
            closeNotice(about: "plug-changed-\(id)")
            closeNotice(about: "plug-suspended-\(id)")
        }
        guard old != plugins.columns else { return }
        // What left with its plugin is not shown, and is asked again when it comes back.
        for tab in allTabs.flatMap(\.columnTabs) {
            for part in tab.cells.keys where plugins.column(part) == nil { tab.cells[part] = nil }
            if tab.order.column.part != nil || tab.group.part != nil { arrange(tab) }
        }
    }

    var pluginLimits: PluginHost.Limits {
        var limits = world.pluginLimits
        limits.memory = Int64(preferences.pluginMemoryMB) * 1_000_000
        limits.data = Int64(preferences.pluginDataMB) * 1_000_000
        limits.secretFiles = preferences.secretFiles
        return limits
    }

    /// The settings changed, or the world of the test did.
    func usePluginRules() {
        guard let host = plugins.host else { return }
        let (limits, isOn) = (pluginLimits, claude.isOn(.pluginsOn))
        lanes["plugins"].run {
            await host.set(limits)
            await host.setEnabled(isOn)
        } then: { [weak self] in Task { await self?.syncPlugins() } }
    }

    /// Ends every process of a plugin. The new files that no plan placed go too.
    func endPlugins() async { await plugins.host?.close() }

    // MARK: What a plugin did

    private func take(_ event: PluginEvent) {
        switch event {
        case .started(let id, let pid, _): plugins.running[id] = pid
        case .called(let part, let items, let ms, let code):
            write(.plugin(part.plugin, part.kind, code == nil ? .done : .failed, count: items, code: code, ms: ms, time: now))
        case .ended(let id, _): plugins.running[id] = nil
        case .fault(let id, let code, let part, let isSuspended):
            if part == nil { write(.plugin(id, nil, .failed, count: 0, code: code, time: now)) }
            Task { await faulted(id, code, part, isSuspended) }
        }
        world.saw(event)
    }

    private func faulted(_ id: String, _ code: ErrorCode, _ part: PluginPart?, _ isSuspended: Bool) async {
        await syncPlugins()
        let name = ItemName.visible(plugins.info(id)?.name ?? id)
        let fault = texts[faultText(code, part?.kind)]
        guard !isSuspended else {
            closeNotice(about: "plug-suspended-\(id)")
            return notice(
                Message("plug.suspended", ["name": name, "fault": fault]), about: "plug-suspended-\(id)",
                buttons: [
                    Notice.Button("plug.suspended.on") { [weak self] number in self?.switchPlugin(id, isOn: true) { self?.closeNotice(number) } },
                ])
        }
        // A slow column says so in the status line, once in a folder.
        if part?.kind == .column, code == .pluginTime { return }
        say("plug.fault.msg", ["name": name, "fault": fault])
    }

    /// The words for a fault, with the limit that it went over.
    func faultText(_ code: ErrorCode, _ kind: PluginKind?) -> Message {
        switch code {
        case .pluginTime:
            let seconds = kind.map { pluginLimits.times[$0] ?? PluginLimits.time($0) } ?? 0
            return Message("plug.fault.time", ["n": seconds.formatted(.number.locale(texts.locale))])
        case .pluginLarge: return Message("plug.fault.large")
        case .pluginForm: return Message("plug.fault.form")
        case .pluginRule: return Message("plug.fault.rule")
        case .pluginMemory: return Message("plug.fault.memory", ["n": texts.number(preferences.pluginMemoryMB)])
        case .pluginDisk: return Message("plug.fault.disk", ["n": texts.number(preferences.pluginDataMB)])
        default: return Message("plug.fault.crash")
        }
    }

    /// A call that did not start. A fault was told already by its event.
    private func refusedPlugin(_ error: any Error, _ part: PluginPart) async {
        await syncPlugins()
        guard !(error is PluginFault), let code = (error as? WerfError)?.code, code != .cancelled else { return }
        let name = ItemName.visible(plugins.info(part.plugin)?.name ?? part.plugin)
        switch code {
        case .pluginChanged:
            notice(
                Message("plug.changed", ["name": name]), about: "plug-changed-\(part.plugin)",
                buttons: [
                    Notice.Button("plug.changed.go") { [weak self] number in
                        self?.closeNotice(number)
                        self?.mainWindow?.showSettings(.plugins)
                    }
                ])
        case .noSandbox: notice("plug.noSandbox", about: "plug.noSandbox")
        case .tooManyItems: say("plug.tooMany", ["name": name])
        // It was switched off or went away in the meantime; then its parts are gone too.
        case .declined, .gone, .pluginSuspended, .pluginBroken: break
        default: report(error, about: name)
        }
    }

    // MARK: The user decides (US-46, US-47)

    /// Shows D18 for the files as they are now.
    func approvePlugin(_ id: String) {
        Task {
            await readPlugins()
            guard let info = plugins.info(id), [.waiting, .changed].contains(info.state) else { return }
            showApproval(info)
        }
    }

    /// The user pressed Approve, and the press was real (WRF-R103).
    func approve(_ info: PluginInfo) {
        guard let seen = info.files?.prints, let host = plugins.host else { return }
        closeNotice(about: "plug.ok.notReal")
        Task {
            do {
                tell(try await host.approve(info.id, seen: seen))
                write(.security(.pluginApproved, .done, time: now))
                await syncPlugins()
            } catch {
                await refusedPlugin(error, PluginPart(info.id, .action, ""))
            }
        }
    }

    /// Off always works; on needs the user's own press (WRF-R105).
    func switchPlugin(_ id: String, isOn: Bool, then: @escaping () -> Void = {}) {
        if isOn, !isRealPress("set.realClick", .accessRefused) { return }
        closeNotice(about: "set.realClick")
        changePlugin(id, isOn ? .pluginOn : .pluginOff) { try await $0.set(id, isOn: isOn) }
        then()
    }

    func takeBackPlugin(_ id: String) {
        changePlugin(id, .pluginTakenBack) { try await $0.takeBack(id) }
    }

    /// The log says it only after it happened.
    private func changePlugin(_ id: String, _ code: SecurityCode, _ change: @escaping (PluginHost) async throws -> [DataNotice]) {
        guard let host = plugins.host else { return }
        Task {
            do { tell(try await change(host)) } catch {
                write(.security(code, .failed, time: now))
                return await refusedPlugin(error, PluginPart(id, .action, ""))
            }
            write(.security(code, .done, time: now))
            await syncPlugins()
        }
    }

    func showPlugin(_ id: String?) {
        let folder = world.stateFolder.appending(path: PluginPlace.plugins)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        guard let place = ItemPath(id.map { folder.appending(path: $0) } ?? folder) else { return }
        world.reveal([place])
    }

    // MARK: Actions (US-48)

    /// The actions for what is selected: every item must have one of their types.
    var pluginActions: [ShownPart] {
        let tab = tab
        guard !plugins.actions.isEmpty, !tab.isTrash, tab.zip == nil, tab.state == .ready else { return [] }
        let selected = tab.selected
        guard !selected.isEmpty else { return [] }
        return plugins.actions.filter { shown in selected.allSatisfy { shown.entry.takes($0.name, $0.kind) } }
    }

    func pluginItem(_ entry: FolderEntry, in tab: TabModel) -> PluginItem {
        PluginItem(
            realPath(entry, in: tab), size: entry.kind == .folder ? 0 : entry.size ?? 0, modified: entry.changed, kind: entry.kind,
            isHidden: entry.isHidden, isOnlineOnly: entry.isOnlineOnly)
    }

    func runAction(_ shown: ShownPart) {
        guard mayStart(), pluginActions.contains(where: { $0.part == shown.part }) else { return }
        let tab = tab
        let items = tab.selected.map { pluginItem($0, in: tab) }
        guard items.count <= PluginLimits.items else {
            write(.plugin(shown.part.plugin, .action, .refused, count: items.count, code: .tooManyItems, time: now))
            return say("plug.tooMany", ["name": shown.plugin])
        }
        // The folder of the other pane must be one that the user sees.
        if shown.entry.target, !window.showsSecondPane { toggleSecondPane() }
        let folder = tab.real
        guard let label = shown.entry.asks else { return send(shown, items, folder, input: nil) }
        askLine(shown, label: ItemName.visible(label)) { [weak self] text in self?.send(shown, items, folder, input: text) }
    }

    private func send(_ shown: ShownPart, _ items: [PluginItem], _ folder: ItemPath, input: String?) {
        guard let host = plugins.host else { return }
        let about = "plug-working-\(shown.part.plugin)"
        let working = Task { [weak self] in
            try await Task.sleep(for: .milliseconds(500))
            self?.notice(Message("plug.working", ["name": shown.plugin]), about: about, hasClose: false)
        }
        Task {
            let other = shownSides.count > 1 ? await folderOfOtherPane() : nil
            defer {
                working.cancel()
                closeNotice(about: about)
            }
            do {
                let reply = try await host.call(shown.part, .action(items, folder: folder, otherFolder: other, input: input))
                await take(reply, shown)
            } catch {
                await refusedPlugin(error, shown.part)
            }
        }
    }

    /// A pane that came back a moment ago first reads its folder.
    private func folderOfOtherPane() async -> ItemPath? {
        let tab = otherPane.tab
        let files = files
        guard !tab.isTrash, tab.zip == nil else { return nil }
        let folder = tab.folder
        return await offMain { files.real(folder) }
    }

    private func take(_ reply: PluginReply, _ shown: ShownPart) async {
        switch reply.result {
        case .plan(let plan):
            if await showGhosts(plan, of: shown, fresh: reply.fresh) { return }
            release(reply.fresh)
        case .text(let text): notice(Message("plug.says", ["name": shown.plugin, "text": ItemName.visible(text)]))
        case .cannot(let reason, let access): tellCannot(reason, access, shown)
        case .values, .shows, .places: break
        }
    }

    private func tellCannot(_ reason: String, _ access: PluginAccess?, _ shown: ShownPart, about: String? = nil) {
        guard let access else { return notice("plug.cannot", ["name": shown.plugin, "reason": ItemName.visible(reason)], about: about) }
        tellAccess(access, shown)
    }

    /// The user gives a plugin access to a folder of macOS, never Werf (WRF-R117).
    private func tellAccess(_ access: PluginAccess, _ shown: ShownPart) {
        let info = plugins.info(shown.part.plugin)
        // macOS looks at the program that runs, which is the runtime when there is one. Its real path, for many
        // programs share a name such as python3 (US-50/AC18).
        let program = info?.files?.runtimeProgram ?? info?.files?.program ?? shown.plugin
        let place = texts[access == .fullDisk ? "plug.access.fullDisk" : "plug.access.files"]
        notice(
            Message("plug.access", ["name": shown.plugin, "program": ItemName.visible(program), "place": place]), about: "plug-access-\(shown.part.plugin)",
            buttons: [Notice.Button("plug.access.open") { [weak self] _ in self?.world.open(access == .fullDisk ? .fullDiskAccess : .filesAndFolders) }])
    }

    /// The plan has its places or is cancelled, so the folder with the new files goes (WRF-R108).
    func release(_ fresh: String?) {
        guard let fresh, let host = plugins.host else { return }
        Task { await host.release(fresh) }
    }

    // MARK: Columns (US-49)

    /// The columns of plugins that a tab shows, in the order of their titles.
    func pluginColumns(_ tab: TabModel) -> [ShownPart] { plugins.columns.filter { tab.columns.contains(.plugin($0.part)) } }

    /// The columns to draw: a plugin that is off or gone has none.
    func shownColumns(_ tab: TabModel) -> [Column] {
        guard tab.columns.contains(where: { $0.part != nil }) else { return tab.columns }
        return tab.columns.filter { $0.part == nil } + pluginColumns(tab).map { .plugin($0.part) }
    }

    /// Whether the values of a column stand at the right.
    func isNumber(_ column: Column) -> Bool { column.part.flatMap(plugins.column)?.entry.value == .number }

    /// The name of a column, also of one whose plugin is gone.
    func title(_ column: Column) -> String {
        guard let part = column.part else { return texts["col.\(column.rawValue)"] }
        return plugins.column(part)?.title ?? part.name
    }

    func title(_ group: Grouping) -> String {
        guard let part = group.part else { return texts["arrange.\(group.rawValue)"] }
        return title(Column.plugin(part))
    }

    func cell(_ part: PluginPart, _ entry: FolderEntry, in tab: TabModel) -> PluginCell? { tab.cells[part]?[entry.id] }

    func cellText(_ cell: PluginCell?) -> String {
        switch cell {
        case nil, .value(nil): ""
        case .waiting: texts["plug.cell.waiting"]
        case .value(.text(let text)?): ItemName.visible(text)
        case .value(.number(let number)?): number.formatted(.number.locale(texts.locale).precision(.fractionLength(0...6)))
        case .value(.date(let date)?): texts.date(date, now: now)
        case .value(.bool(let isOn)?): texts[isOn ? "plug.cell.yes" : "plug.cell.no"]
        }
    }

    /// The rows that a person sees now; their cells get a value (WRF-R109). Asks nothing for a column that
    /// is not on, and never twice for the same item.
    func fillCells(_ tab: TabModel, _ entries: [FolderEntry]) {
        guard tab.zip == nil, tab.state == .ready, !entries.isEmpty else { return }
        for shown in pluginColumns(tab) { fill(shown, tab, entries) }
    }

    private func fill(_ shown: ShownPart, _ tab: TabModel, _ entries: [FolderEntry]) {
        let part = shown.part
        let cells = tab.cells[part] ?? [:]
        let fitting = entries.filter { shown.entry.takes($0.name, $0.kind) && (cells[$0.id] == nil || cells[$0.id] == .waiting) }
        guard !fitting.isEmpty, let host = plugins.host, let book = plugins.book else { return }
        // One question at a time, also for two panes; after its answer each list asks for what is in view then.
        guard plugins.asking.insert(part).inserted else { return }
        let folder = tab.folder
        Task {
            let items = fitting.map { (entry: $0, item: pluginItem($0, in: tab)) }
            var isAgain = false
            defer {
                plugins.asking.remove(part)
                if isAgain { for one in shownFolders { one.cellsWanted += 1 } }
            }
            @MainActor func show(_ values: [ItemPath: PluginValue?]) {
                guard tab.folder == folder, plugins.column(part) != nil else { return }
                var cells = tab.cells[part] ?? [:]
                for (entry, item) in items { if let value = values[item.path] { cells[entry.id] = .value(value) } }
                guard cells != tab.cells[part] ?? [:] else { return }
                tab.cells[part] = cells
                if tab.order.column.part == part || tab.group.part == part { arrange(tab) }
            }
            show(await book.known(part, items.map(\.item)))
            let next = await book.next(part, items.map(\.item), in: folder)
            guard tab.folder == folder, !next.isEmpty else {
                return isAgain = tab.folder != folder
            }
            let asked = Set(next.map(\.path))
            for (entry, item) in items where asked.contains(item.path) { tab.cells[part, default: [:]][entry.id] = .waiting }
            do {
                let reply = try await host.call(part, .column(next))
                if case .values(let values) = reply.result { await book.keep(part, next, values) }
                if case .cannot(_, let access) = reply.result {
                    await book.keep(part, next, [:])
                    if let access { tellAccess(access, shown) }
                }
                show(await book.known(part, next))
                isAgain = true
            } catch {
                if error is PluginFault { await book.columnFailed(part, in: folder) }
                for (id, cell) in tab.cells[part] ?? [:] where cell == .waiting { tab.cells[part]?[id] = nil }
                if (error as? PluginFault)?.code == .pluginTime, plugins.saidSlow.insert("\(part.key) \(folder.text)").inserted {
                    tellInStatus(Message("plug.column.slow", ["name": shown.plugin]))
                }
                if tab.folder != folder { isAgain = true } else { await refusedPlugin(error, part) }
            }
        }
    }

    /// The user opened a folder, so a column that failed there is asked again.
    func cellsOpened(_ folder: ItemPath, _ tab: TabModel) {
        tab.cells = [:]
        guard !plugins.columns.isEmpty, let book = plugins.book else { return }
        for shown in plugins.columns { plugins.saidSlow.remove("\(shown.part.key) \(folder.text)") }
        Task {
            await book.opened(folder)
            tab.cellsWanted += 1
        }
    }

    /// After a reload: what is still the same keeps its value, and what changed is asked again.
    func cellsReloaded(_ tab: TabModel, _ old: [FolderEntry]) {
        guard !tab.cells.isEmpty else { return }
        let before = Dictionary(old.map { ($0.id, $0) }) { first, _ in first }
        let changed = Set(tab.entries.filter { new in
            guard let old = before[new.id] else { return true }
            return old.size != new.size && new.kind != .folder || old.changed != new.changed
        }.map(\.id))
        let there = Set(tab.entries.map(\.id))
        for part in tab.cells.keys {
            tab.cells[part] = tab.cells[part]?.filter { there.contains($0.key) && !changed.contains($0.key) }
        }
    }

    // MARK: Previews (US-49/AC9)

    /// The plugin that draws this file, when Werf itself does not.
    func previewPlugin(_ entry: FolderEntry) -> ShownPart? {
        guard !entry.standsAbove else { return nil }
        return plugins.previews.first { $0.entry.takes(entry.name, entry.isPackage ? .file : entry.kind) }
    }

    /// Asks for one preview at a time: who goes through a folder quickly gets only the last one.
    func askPreview(_ shown: ShownPart, _ item: PluginItem) async -> PluginPreview? {
        guard let host = plugins.host else { return nil }
        let before = plugins.previewing
        let work = Task { () -> PluginPreview? in
            await before?.value
            guard !Task.isCancelled else { return nil }
            // What it said of the file before goes, so one line is enough for a walk through many files.
            let about = "plug-preview-\(shown.part.plugin)"
            closeNotice(about: about)
            do {
                switch try await host.call(shown.part, .preview(item)).result {
                case .shows(let preview): return preview
                case .cannot(let reason, let access):
                    if !Task.isCancelled { tellCannot(reason, access, shown, about: about) }
                    return nil
                default: return nil
                }
            } catch {
                await refusedPlugin(error, shown.part)
                return nil
            }
        }
        plugins.previewing = Task { _ = await work.value }
        return await withTaskCancellationHandler { await work.value } onCancel: { work.cancel() }
    }

    // MARK: Sections of the sidebar (US-49/AC12, US-53)

    func foldSource(_ part: PluginPart, _ isFolded: Bool) {
        guard let shown = plugins.sources.first(where: { $0.part == part }), plugins.source(part).isOpen == isFolded else { return }
        guard !isFolded else {
            // What it found goes with it, so that unfolding asks again.
            let number = plugins.source(part).number
            plugins.sections[part] = PluginSource(number: number + 1)
            return
        }
        plugins.sections[part, default: PluginSource()].isOpen = true
        if shown.entry.asks == nil { askSource(part) }
    }

    func askSource(_ part: PluginPart) {
        guard let shown = plugins.sources.first(where: { $0.part == part }), let host = plugins.host else { return }
        var section = plugins.source(part)
        let text = section.text.trimmingCharacters(in: .whitespaces)
        if shown.entry.asks != nil, text.isEmpty { return }
        section.isOpen = true
        section.number += 1
        (section.isAsking, section.showsAsking, section.lines, section.isEmpty, section.cannot) = (true, false, [], false, nil)
        plugins.sections[part] = section
        let number = section.number
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard let self, plugins.source(part).number == number, plugins.source(part).isAsking else { return }
            plugins.sections[part]?.showsAsking = true
        }
        let files = files
        Task {
            var new = PluginSource()
            do {
                let reply = try await host.call(part, .source(input: shown.entry.asks == nil ? nil : text))
                switch reply.result {
                case .places(let hits):
                    new.lines = await offMain {
                        hits.map { hit in
                            PluginSource.Line(path: hit.path, title: ItemName.visible(hit.title ?? hit.path.name), isFolder: files.isFolder(hit.path))
                        }
                    }
                    new.isEmpty = new.lines.isEmpty
                case .cannot(let reason, let access):
                    new.cannot = ItemName.visible(reason)
                    if let access { tellAccess(access, shown) }
                default: break
                }
            } catch {
                await refusedPlugin(error, part)
            }
            // Folded or asked again in the meantime: then this answer is an old one.
            guard var section = plugins.sections[part], section.number == number else { return }
            (section.lines, section.isEmpty, section.cannot) = (new.lines, new.isEmpty, new.cannot)
            (section.isAsking, section.showsAsking) = (false, false)
            plugins.sections[part] = section
        }
    }

    /// A folder opens in the active pane; of a file its folder opens, with the file selected.
    func openSource(_ line: PluginSource.Line) {
        let files = files
        Task {
            guard await offMain({ files.exists(line.path) }) else { return notice("one.fileGone", ["name": ItemName.visible(line.path.name)], about: "hit") }
            if line.isFolder { go(to: line.path) } else { go(to: line.path.parent, select: [line.path.name]) }
        }
    }
}
