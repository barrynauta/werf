import AppKit
import Observation
import WerfCore
import WerfSystem

/// What an action of a plugin asks for before it starts.
struct AskedLine {
    var plugin: String
    var label: String
    var send: (String) -> Void
}

/// The one bar: filter, go to a folder, run a command, find in files (SC4).
@Observable
final class BarModel {
    enum Line: Equatable {
        case starter(String, icon: Theme.Icon, types: String)
        case find(String)
        case folder(ItemPath, title: String)
        case command(BarCommand)
        case hit(Hit)
        case workspace(Workspace)
        case wholeMac
    }
    enum Results: Equatable {
        case searching
        case answer(SearchAnswer)
    }
    enum Control: Int, CaseIterable { case field, scope, kind, date }

    var text = "" { didSet { if text != oldValue { textChanged() } } }
    var lines: [Line] = []
    /// What the bar says about the text, with the key of the text.
    var notes: [Message] = []
    /// The line in hand.
    var hand: Int?
    var results: Results?
    var search: FileSearch
    var control = Control.field
    /// Where the search starts when it is not the whole Mac.
    let folder: ItemPath
    /// The bar is a line of text for an action of a plugin, and nothing else (SCREENS 10.5).
    let line: AskedLine?
    @ObservationIgnored private unowned let app: AppModel
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var lookup: Task<Void, Never>?

    init(_ app: AppModel, text: String) {
        self.app = app
        folder = app.tab.isTrash ? app.home : app.tab.holder
        search = FileSearch(words: "", folder: folder)
        line = nil
        self.text = text
        textChanged()
    }

    init(_ app: AppModel, line: AskedLine) {
        self.app = app
        folder = app.tab.holder
        search = FileSearch(words: "", folder: folder)
        self.line = line
        notes = [Message("plug.input.hint", ["label": line.label])]
    }

    /// The files with a tag, on the whole Mac (US-31/AC8). The field shows the name of the tag, and the pane
    /// is not filtered by it.
    init(_ app: AppModel, tag: FileTag) {
        self.app = app
        folder = app.tab.isTrash ? app.home : app.tab.holder
        search = FileSearch(tag: tag.name)
        line = nil
        text = tag.name
        startSearch()
    }

    var input: BarInput { BarInput(text) }

    // MARK: Lines

    private func textChanged() {
        if line != nil { return }
        task?.cancel()
        results = nil
        control = .field
        update()
    }

    func folderChanged() { if line == nil, results == nil, case .filter = input { update() } }

    private func update() {
        lines = []
        notes = []
        hand = nil
        lookup?.cancel()
        let tab = app.tab
        var filter = ""
        switch input {
        case .empty:
            lines = [
                .starter("one.start.folder", icon: .folder, types: "/"),
                .starter("one.start.command", icon: .command, types: ">"),
                .starter("one.start.find", icon: .search, types: ""),
            ]
        case .filter(let text):
            filter = text
        case .folder(let text): findFolders(text)
        case .command(let text):
            lines = app.commands(matching: text).map(Line.command)
            if lines.isEmpty { notes = [Message("one.noCommand", ["text": text])] }
            hand = lines.isEmpty ? nil : 0
        }
        if tab.filter != filter {
            #if WERF_TEST
            Probe.begin(.filterShown)
            #endif
            tab.filter = filter
            tab.arrange(app.listRules)
            #if WERF_TEST
            Probe.applied(.filterShown)
            #endif
        }
        if case .filter(let text) = input {
            let count = tab.rows.count
            let folder = app.name(of: tab.folder)
            notes = [
                count == 0
                    ? Message("one.noMatch", ["text": text])
                    : Message(app.texts.key("one.matches", count), ["n": app.texts.number(count), "folder": folder])
            ]
            let found = app.workspaces.filter { WordMatch.matches(text, $0.name) }
            lines = found.map(Line.workspace) + [.find(text)]
        }
    }

    /// The typed path itself, folders in it that begin so, and the folders that Werf knows.
    private func findFolders(_ text: String) {
        let app = app
        let files = app.files
        let typed = ItemPath(absolute: text)
        let word = String(text.dropFirst())
        var known: [(ItemPath, String)] = app.places.map { ($0.folder, $0.name) }
        known += app.favorites.map { ($0.folder, $0.name) } + app.recentFolders.map { ($0, app.name(of: $0)) }
        let fitting = word.isEmpty ? known : known.filter { WordMatch.matches(word, $0.1) || $0.0.absolute.hasPrefix(text) }
        let parent = text.count > 1 && typed?.isRoot == false ? (text.hasSuffix("/") ? typed : typed?.parent) : nil
        let start = text.hasSuffix("/") ? "" : TextKey.plain(typed?.name ?? "")
        let asked = app.asked
        lookup = Task { [weak self] in
            // What was typed and what Werf knows comes at once; reading a large folder takes longer.
            let first = await Self.existing(text, typed, fitting, asked, files)
            guard !Task.isCancelled, let self else { return }
            show(first, for: text)
            // A folder that macOS asks about is read when it is opened, not while its name is typed.
            guard let parent, asked.mayTouch(parent) else { return }
            if inside?.parent != parent {
                if !first.isEmpty { do { try await Task.sleep(for: .milliseconds(100)) } catch { return } }
                let names = await Self.folders(in: parent, files)
                guard !Task.isCancelled else { return }
                inside = (parent, names)
            }
            let more = (inside?.names ?? []).lazy.filter { TextKey.plain($0).hasPrefix(start) }.prefix(Self.most)
                .map { parent.appending($0) }
            var all = first
            for path in more where !all.contains(where: { $0.0 == path }) { all.append((path, path.absolute)) }
            show(Array(all.prefix(Self.most)), for: text)
        }
    }

    nonisolated private static let most = 12
    /// The folders in the folder that was typed last, for the next letters.
    @ObservationIgnored private var inside: (parent: ItemPath, names: [String])?

    private func show(_ found: [(ItemPath, String)], for text: String) {
        lines = found.map { .folder($0.0, title: $0.1) }
        notes = lines.isEmpty ? [Message("one.noFolder", ["path": text])] : []
        hand = lines.isEmpty ? nil : min(hand ?? 0, lines.count - 1)
    }

    nonisolated private static func existing(
        _ text: String, _ typed: ItemPath?, _ known: [(ItemPath, String)], _ asked: AskedFolders, _ files: any AppFiles
    ) async -> [(ItemPath, String)] {
        await offMain { existingNow(text, typed, known, asked, files) }
    }

    nonisolated private static func existingNow(
        _ text: String, _ typed: ItemPath?, _ known: [(ItemPath, String)], _ asked: AskedFolders, _ files: any AppFiles
    ) -> [(ItemPath, String)] {
        var found: [(ItemPath, String)] = []
        // A closed folder is offered too: opening it says why it cannot be shown (US-3/AC16).
        func isThere(_ path: ItemPath) -> Bool { !asked.mayTouch(path) || files.exists(path) || files.isClosed(path) }
        if let typed, text.count > 1, isThere(typed) { found.append((typed, typed.absolute)) }
        for (path, name) in known where !found.contains(where: { $0.0 == path }) && isThere(path) { found.append((path, name)) }
        return Array(found.prefix(most))
    }

    nonisolated private static func folders(in parent: ItemPath, _ files: any AppFiles) async -> [String] {
        await offMain {
            let all = ((try? files.browse(parent)) ?? []).filter { $0.standsAbove && !$0.isHidden }
            return Listing.sorted(all, by: .init()).map(\.name)
        }
    }

    func move(_ distance: Int) {
        guard !lines.isEmpty else { return }
        control = .field
        guard let hand else { return self.hand = distance > 0 ? 0 : lines.count - 1 }
        let next = hand + distance
        // Above the first line is the field itself, when the text is a filter.
        if next < 0, case .filter = input, results == nil { return self.hand = nil }
        self.hand = min(max(next, 0), lines.count - 1)
    }

    /// Tab goes from the field to the switch and the menus above the results, and back.
    func nextControl(_ distance: Int = 1) {
        guard results != nil else { return }
        let all = Control.allCases
        control = all[(control.rawValue + distance + all.count) % all.count]
    }

    // MARK: Enter

    func enter() {
        if let line {
            // Without a text there is nothing to send, so the line stays.
            guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
            app.closeBar()
            return line.send(text)
        }
        if let hand, lines.indices.contains(hand) { return run(lines[hand]) }
        switch input {
        case .filter: app.closeBar(keepsFilter: true)
        case .folder(let text):
            // The lookup may still be on its way.
            let app = app
            Task {
                await lookup?.value
                if let first = lines.first { run(first) } else { notes = [Message("one.noFolder", ["path": text])] }
                _ = app
            }
        default: break
        }
    }

    func run(_ line: Line) {
        switch line {
        case .starter(let key, _, let types):
            if key == "one.start.find" {
                control = .field
            } else {
                text = types
            }
        case .find(let text): find(text, in: folder)
        case .folder(let path, _):
            let app = app
            app.closeBar()
            let files = app.files
            Task {
                if await offMain({ files.isFolder(path) || files.isClosed(path) }) {
                    app.go(to: path)
                } else {
                    app.go(to: path.parent, select: [path.name])
                }
            }
        case .command(let command):
            // A command about the line in hand in the sidebar still finds it.
            let place = (app.area, app.hand)
            app.closeBar()
            if place.0 == .sidebar || place.0 == .places { (app.area, app.hand) = place }
            app.run(command)
        case .hit(let hit): show(hit)
        case .workspace(let workspace):
            app.closeBar()
            app.open(workspace)
        case .wholeMac: useWholeMac(true)
        }
    }

    private func show(_ hit: Hit) {
        let app = app
        let files = app.files
        Task { [weak self] in
            guard await offMain({ files.exists(hit.path) }) else {
                app.notice("one.fileGone", ["name": ItemName.visible(hit.path.name)], about: "hit")
                return
            }
            // Another bar can be open by now.
            if app.bar === self { app.closeBar() }
            app.go(to: hit.path.parent, select: [hit.path.name])
        }
    }

    // MARK: Find in files

    func find(_ words: String, in folder: ItemPath?) {
        guard !WordMatch.words(words).isEmpty else { return }
        search.words = words.trimmingCharacters(in: .whitespaces)
        search.isForTag = false
        search.folder = folder
        startSearch()
    }

    func useWholeMac(_ isWhole: Bool) {
        search.folder = isWhole ? nil : folder
        startSearch()
    }

    func set(_ kind: FileSearch.Kind) {
        search.kind = kind
        startSearch()
    }

    func set(_ age: FileSearch.Age) {
        search.age = age
        startSearch()
    }

    private func startSearch() {
        task?.cancel()
        results = .searching
        lines = []
        hand = nil
        notes = [Message("one.searching")]
        let search = search
        let app = app
        let start = ContinuousClock.now
        task = Task { [weak self] in
            let answer = await app.world.search(search)
            guard !Task.isCancelled, let self else { return }
            results = .answer(answer)
            show(answer)
            var count = 0
            if case .found(_, let total) = answer { count = total }
            let ms = Int((ContinuousClock.now - start).inSeconds * 1000)
            app.write(LogLine(time: app.now, kind: "search", result: answer == .noAnswer ? .failed : .done, count: count, ms: ms))
        }
    }

    private func show(_ answer: SearchAnswer) {
        switch answer {
        case .found(let hits, let total):
            lines = hits.map(Line.hit)
            notes = []
            if total > hits.count { notes.append(Message("one.more", ["n": app.texts.number(total - hits.count)])) }
            if hits.isEmpty {
                if let folder = search.folder {
                    notes = [Message("one.nothingFolder", ["folder": app.name(of: folder), "words": search.words])]
                    lines = [.wholeMac]
                } else {
                    notes = [Message("one.nothing", ["words": search.words])]
                }
            }
            if let folder = search.folder, app.clouds.contains(where: { folder.isSameOrInside($0.folder) }) {
                notes.append(Message("one.onlineNote"))
            }
        case .notIndexed(let disk): notes = [Message("one.notIndexed", ["disk": disk])]
        case .noAnswer: notes = [Message("one.noAnswer")]
        }
        hand = lines.isEmpty ? nil : 0
    }

    func stop() {
        task?.cancel()
        lookup?.cancel()
    }
}

extension AppModel {
    func openBar(_ text: String = "") {
        #if WERF_TEST
        Probe.begin(.barShown)
        #endif
        if let bar, bar.line == nil {
            bar.text = text
        } else {
            tab.renaming = nil
            bar = BarModel(self, text: text)
        }
        #if WERF_TEST
        Probe.applied(.barShown)
        #endif
    }

    /// The one bar as a line of text for an action. Esc closes it, and then nothing starts.
    func askLine(_ shown: ShownPart, label: String, then send: @escaping (String) -> Void) {
        closeBar(keepsFilter: true)
        tab.renaming = nil
        bar = BarModel(self, line: AskedLine(plugin: shown.plugin, label: label, send: send))
    }

    /// Without `keepsFilter` the list shows all its items again.
    func closeBar(keepsFilter: Bool = false) {
        guard let bar else { return }
        bar.stop()
        self.bar = nil
        if !keepsFilter, bar.line == nil { clearFilter() }
        // A terminal that had the keyboard before gets it back.
        if !area.isPane, area.half == nil { area = Area(active) }
    }

    func clearFilter(in side: Side? = nil) {
        let tab = panes[side ?? active]!.tab
        guard !tab.filter.isEmpty else { return }
        tab.filter = ""
        tab.arrange(listRules)
    }
}
