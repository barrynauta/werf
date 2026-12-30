import SwiftUI
import WerfCore

/// The panel that is open over the panes: a list of runs, of moves, or of items (SC6, SC7, D5 to D7).
struct PanelView: View {
    let app: AppModel

    var body: some View {
        ZStack(alignment: app.panel == .queue ? .bottomTrailing : .center) {
            Color.clear
            switch app.panel {
            case nil: EmptyView()
            case .queue: QueuePanel(app: app).panel(width: Theme.Size.queuePanel)
            case .moves: MovesPanel(app: app).panel(width: Theme.Size.movesPanel.width).frame(maxHeight: Theme.Size.movesPanel.height)
            case .compare: ComparePanel(app: app).panel(width: Theme.Size.widePanel)
            case .boat: BoatPanel(app: app).panel(width: Theme.Size.boatPanel)
            case .changes: ChangesPanel(app: app).panel(width: Theme.Size.changesPanel.width).frame(maxHeight: Theme.Size.changesPanel.height)
            case .tags: TagsPanel(app: app).panel(width: Theme.Size.tagsPanel)
            case .report(let report): ReportPanel(app: app, report: report).panel(width: Theme.Size.widePanel)
            }
        }
        .padding(Theme.Space.edge)
        .controls(app, app.panel == nil ? nil : .panel)
    }
}

extension View {
    fileprivate func panel(width: CGFloat) -> some View {
        padding(Theme.Space.edge)
            .frame(maxWidth: width)
            .background(Color.theme.window, in: .rect(cornerRadius: Theme.Radius.panel))
            .overlay { RoundedRectangle(cornerRadius: Theme.Radius.panel).strokeBorder(Color.theme.line) }
            .shadow(radius: Theme.Size.shadow)
            .contentShape(.rect(cornerRadius: Theme.Radius.panel))
            .onTapGesture {}
    }
}

// MARK: Tags (US-31)

/// The tags with their colour and a tick. It stays open, so several go in one visit.
private struct TagsPanel: View {
    let app: AppModel
    @State private var text = ""
    @FocusState private var isTyping: Bool

    var body: some View {
        let texts = app.texts
        let tags = app.knownTags
        VStack(alignment: .leading, spacing: Theme.Space.small) {
            HStack {
                Title(text: texts["cmd.tags"], id: "tags.title")
                Spacer()
                WButton("common.close", texts, look: .plain) { [app] in app.closePanel() }
            }
            Line(texts.what(app.tab.selected.map(\.name)), Theme.small, isDim: true).lineLimit(1).truncationMode(.middle)
            ScrollView {
                VStack(alignment: .leading, spacing: 1) { ForEach(tags, id: \.name) { row($0) } }
            }
            .frame(maxHeight: min(CGFloat(tags.count) * (Theme.Size.toolbarButton + 1), Theme.Size.tagsList))
            TextField(
                texts["tags.new"], text: $text, prompt: Text(verbatim: texts["tags.new"]).foregroundStyle(Color.theme.textDim)
            )
            .textFieldStyle(.plain)
            .padding(.horizontal, Theme.Space.normal)
            .frame(height: Theme.Size.toolbarButton)
            .background(Color.theme.control, in: .capsule)
            .foregroundStyle(Color.theme.text)
            .focused($isTyping)
            .onSubmit { if app.addTag(text) { text = "" } }
            .accessibilityLabel(texts["tags.new"])
            .key("tags.new")
            .preference(key: ControlsKey.self, value: [ControlRef(id: "tags.new", press: { isTyping = true })])
        }
        .accessibilityElement(children: .contain)
        .key("tags")
    }

    private func row(_ tag: FileTag) -> some View {
        let share = app.share(of: tag)
        let texts = app.texts
        return WButton(
            id: "tags:\(tag.name)", name: share == .some ? texts["tags.partly.aria", ["tag": tag.name]] : tag.name,
            state: texts[share == .all ? "state.on" : "state.off"], look: .plain, act: { [app] in app.toggle(tag) }
        ) {
            HStack(spacing: Theme.Space.normal) {
                Text(verbatim: share == .all ? "✓" : share == .some ? "–" : "").frame(width: Theme.Size.icon)
                TagDot(tag: tag)
                Text(verbatim: tag.name).lineLimit(1)
                Spacer(minLength: 0)
            }
        }
    }
}

/// The colour of a tag. A tag without one is a ring.
struct TagDot: View {
    let tag: FileTag
    var body: some View {
        let color = Color(nsColor: Theme.tag(tag.color))
        Circle().fill(tag.color == 0 ? .clear : color).overlay { Circle().strokeBorder(color) }
            .frame(width: Theme.Size.tagDot, height: Theme.Size.tagDot)
            .accessibilityHidden(true)
    }
}

struct Title: View {
    let text: String
    let id: String
    var body: some View { Line(text, Theme.bodyBold).key(id).accessibilityAddTraits(.isHeader) }
}

// MARK: Copies and Moves

private struct QueuePanel: View {
    let app: AppModel

    var body: some View {
        let texts = app.texts
        VStack(alignment: .leading, spacing: Theme.Space.normal) {
            HStack {
                Title(text: texts["queue.title"], id: "queue.title")
                Spacer()
                WButton("common.close", texts, look: .plain) { [app] in app.closePanel() }
            }
            if app.isFinishing {
                Line(texts["msg.quitting"], isDim: true).fixedSize(horizontal: false, vertical: true).key("msg.quitting")
            }
            if app.runs.isEmpty { Line(texts["queue.empty"], isDim: true).key("queue.empty") }
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.edge) {
                    ForEach(Array(app.runs.enumerated()), id: \.element.id) { index, run in row(run, index + 1) }
                }
            }
            .frame(maxHeight: min(CGFloat(app.runs.count) * 100, 340))
        }
        .accessibilityElement(children: .contain)
        .key("queue")
    }

    private func row(_ run: RunInfo, _ number: Int) -> some View {
        let texts = app.texts
        let key = run.titleKey
        let title = texts[key, ["what": run.what, "folder": run.folder]]
        return VStack(alignment: .leading, spacing: Theme.Space.small) {
            Line(title, Theme.bodyMedium).lineLimit(2).key(key)
            HStack(spacing: Theme.Space.normal) {
                ProgressBar(share: run.share)
                // Only the first row has the picture, for one duck is enough.
                if number == 1, app.lastingRun?.hasDuck == true { DuckPicture() }
            }
            ForEach(facts(run), id: \.key) { fact in
                Line(texts[fact], isDim: true).fixedSize(horizontal: false, vertical: true).key(fact.key)
            }
            HStack(spacing: Theme.Space.normal) {
                if run.isPaused {
                    WButton("queue.goOn", texts, name: texts["queue.goOn.aria", ["what": run.what]], id: id("queue.goOn", number)) {
                        [app] in app.goOn(run.id)
                    }
                } else {
                    WButton(
                        "queue.pause", texts, name: texts["queue.pause.aria", ["what": run.what]], id: id("queue.pause", number),
                        isEnabled: run.state == .running
                    ) { [app] in app.pause(run.id) }
                }
                WButton(
                    "queue.cancel", texts, name: texts["queue.cancel.aria", ["what": run.what]], id: id("queue.cancel", number),
                    isEnabled: run.state != .stopping
                ) { [app] in app.cancel(run.id) }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
        .key("queue:\(number)")
    }

    /// The first run has the plain names; the others need a number to be told apart.
    private func id(_ key: String, _ number: Int) -> String { number == 1 ? key : "\(key):\(number)" }

    private func facts(_ run: RunInfo) -> [Message] {
        let texts = app.texts
        var facts: [Message] = []
        switch run.state {
        case .queued: facts.append(Message("queue.waiting"))
        case .paused: facts.append(run.fullDisk.map { Message("queue.pausedFull", ["disk": $0]) } ?? Message("queue.paused"))
        case .stopping: facts.append(Message("queue.stopping"))
        default: if let name = run.downloading { facts.append(Message("queue.downloading", ["name": name])) }
        }
        if run.state != .queued, let total = run.totalBytes {
            facts.append(
                Message(
                    "queue.progress",
                    ["done": texts.number(run.done), "n": texts.number(run.total), "size": texts.size(run.bytes), "total": texts.size(total)]))
        }
        if let left = run.left { facts.append(Message("queue.left", ["time": texts.duration(left)])) }
        if run.state == .running, let now = run.now { facts.append(Message("queue.now", ["name": now])) }
        return facts
    }
}

extension RunInfo {
    var titleKey: String {
        if isEmptying { return "queue.emptying" }
        switch kind {
        case .zip: return "queue.zip"
        case .extract where isUnzip: return "queue.unzip"
        default: return isMove ? "queue.move" : "queue.copy"
        }
    }
}

/// The duck that keeps the user company during a long run (US-42). VoiceOver skips it.
struct DuckPicture: View {
    var body: some View {
        if let picture = Theme.picture("duck-long-copy", width: (Theme.Size.duckAtCopy * 2 / 3).rounded()) {
            Image(nsImage: picture).resizable().scaledToFit().frame(height: Theme.Size.duckAtCopy).allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}

extension AppModel {
    func pause(_ run: RunID) { Task { _ = await queue.pause(run) } }
    func goOn(_ run: RunID) { Task { _ = await queue.resume(run) } }
    func cancel(_ run: RunID) { Task { _ = await queue.cancel(run) } }
}

// MARK: Recent Moves

private struct MovesPanel: View {
    let app: AppModel
    @FocusState private var isTyping: Bool

    var body: some View {
        let texts = app.texts
        let moves = app.moves
        let chosen = moves.chosenRow
        VStack(alignment: .leading, spacing: Theme.Space.normal) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Title(text: texts["moves.title"], id: "moves.title")
                    Line(texts["moves.intro", ["days": texts.number(app.preferences.movesDays)]], isDim: true).key("moves.intro")
                }
                Spacer()
                TextField(
                    texts["moves.filter"], text: Binding { moves.filter } set: { [app] in app.filterMoves($0) },
                    prompt: Text(verbatim: texts["moves.filter"]).foregroundStyle(Color.theme.textDim)
                )
                .textFieldStyle(.plain)
                .padding(.horizontal, 10)
                .frame(width: Theme.Size.filterField, height: Theme.Size.toolbarButton)
                .background(Color.theme.control, in: .capsule)
                .foregroundStyle(Color.theme.text)
                .focused($isTyping)
                .accessibilityLabel(texts["moves.filter.aria"])
                .key("moves.filter")
                .preference(key: ControlsKey.self, value: [ControlRef(id: "moves.filter", press: { isTyping = true })])
            }
            header
            if moves.groups.isEmpty {
                let isFiltered = !moves.filter.isEmpty
                Line(isFiltered ? texts["pane.noMatch", ["text": moves.filter]] : texts["moves.empty"], isDim: true)
                    .frame(maxWidth: .infinity, minHeight: 120)
                    .key(isFiltered ? "pane.noMatch" : "moves.empty")
            } else {
                list
            }
            if let note = moves.note {
                HStack {
                    Symbol(icon: .warning).foregroundStyle(Color.theme.accent)
                    Line(texts[note]).fixedSize(horizontal: false, vertical: true).key(note.key)
                }
            }
            HStack(spacing: Theme.Space.normal) {
                WButton("moves.show", texts, isEnabled: chosen != nil) { [app] in app.showChosenMove() }
                WButton(
                    "moves.putBack", texts, name: chosen.map { texts["moves.putBack.aria", ["name": what($0)]] },
                    isEnabled: chosen != nil
                ) { [app] in if let row = app.moves.chosenRow { app.putBack(row) } }
                Spacer()
                WButton("moves.emptyButton", texts, isEnabled: !moves.all.isEmpty) { [app] in app.askToForgetMoves() }
                WButton("common.close", texts) { [app] in app.closePanel() }
            }
        }
        .accessibilityElement(children: .contain)
        .key("moves")
    }

    private func what(_ row: MovesModel.Row) -> String { app.texts.what(row.entries.map(\.target.name)) }

    private static let widths: (when: CGFloat, what: CGFloat) = (132, 86)

    private func columns<A: View, B: View, C: View, D: View, E: View>(
        _ a: A, _ b: B, _ c: C, _ d: D, _ e: E
    ) -> some View {
        HStack(spacing: Theme.Space.normal) {
            a.frame(width: Self.widths.when, alignment: .leading)
            b.frame(width: Self.widths.what, alignment: .leading)
            c.frame(maxWidth: .infinity, alignment: .leading)
            d.frame(maxWidth: .infinity, alignment: .leading)
            e.frame(maxWidth: .infinity, alignment: .leading)
        }
        .lineLimit(1)
        .truncationMode(.middle)
    }

    private func head(_ key: String) -> some View { Line(app.texts[key], Theme.header, isDim: true).key(key) }

    private var header: some View {
        columns(head("moves.when"), head("moves.what"), head("moves.item"), head("moves.from"), head("moves.to"))
            .padding(.leading, 28)
            .padding(.trailing, Theme.Space.normal)
    }

    private var list: some View {
        ScrollViewReader { reader in
            ScrollView {
                LazyVStack(spacing: 1) {
                    ForEach(Array(app.moves.rows.enumerated()), id: \.element.id) { index, row in
                        self.row(row, index + 1)
                    }
                }
            }
            .frame(minHeight: 180)
            .onChange(of: app.moves.chosen) { _, chosen in if let chosen { reader.scrollTo(chosen) } }
        }
    }

    private func row(_ row: MovesModel.Row, _ number: Int) -> some View {
        let texts = app.texts
        let moves = app.moves
        let isChosen = moves.chosen == row.id
        let hasMore = row.entry == nil && row.group.entries.count > 1
        let isOpen = moves.opened.contains(row.group.run)
        let first = row.entries[0]
        let when = texts.date(row.group.time, now: app.now)
        let kind = row.entries.first?.plugin.map {
            texts["action.plugin", ["name": ItemName.visible($0.name), "title": ItemName.visible($0.title)]]
        } ?? texts["moves.kind.\(row.group.kind.rawValue)"]
        let from = app.name(of: first.source.parent)
        let to = app.trashFolders.contains(first.target.parent) ? texts["trash.name"] : app.name(of: first.target.parent)
        return HStack(spacing: Theme.Space.small) {
            Group {
                if hasMore {
                    Button {
                        if isOpen { moves.opened.remove(row.group.run) } else { moves.opened.insert(row.group.run) }
                    } label: {
                        Image(systemName: isOpen ? "chevron.down" : "chevron.right").foregroundStyle(Color.theme.textDim)
                    }
                    .buttonStyle(.plain)
                    .focusable(false)
                    .accessibilityLabel(texts["common.show"])
                    .key("moves:\(number):open")
                }
            }
            .frame(width: Theme.Size.icon)
            columns(
                Line(when, isDim: true).key("moves.when"), Line(kind).key("moves.what").help(kind),
                Line(what(row), row.entry == nil ? Theme.body : Theme.small).key("moves.item"),
                Line(from, isDim: true).key("moves.from").help(first.source.parent.absolute),
                Line(to, isDim: true).key("moves.to").help(first.target.parent.absolute))
        }
        .padding(.horizontal, Theme.Space.normal)
        .frame(height: Theme.Size.row(.compact))
        .background(isChosen ? Color.theme.selection : .clear, in: .rect(cornerRadius: Theme.Radius.row))
        .outlined(isChosen && app.area == .panel)
        .contentShape(.rect)
        .onTapGesture(count: 2) {
            app.choose(row)
            app.showChosenMove()
        }
        .simultaneousGesture(
            TapGesture().onEnded {
                isTyping = false
                app.area = .panel
                app.choose(row)
            })
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(kind) \(what(row))")
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityAction { app.choose(row) }
        .key("moves:\(number)")
        .id(row.id)
    }
}

// MARK: Compare (D5)

/// What one of the two files looks like.
private struct ComparedContents: NSViewRepresentable {
    let app: AppModel
    let side: Int
    func makeNSView(context: Context) -> PreviewView {
        PreviewView(app, app.compared[side], prefix: side == 0 ? "compare.new:" : "compare.old:", isBare: true)
    }
    func updateNSView(_ view: PreviewView, context: Context) {}
}

private struct ComparePanel: View {
    let app: AppModel

    /// What the two items are, once the disk answered.
    @State private var known: [ItemPath: Facts] = [:]

    nonisolated private struct Facts: Sendable {
        var size: Int64?
        var changed: Date
        var created: Date?
        var folder: ItemPath
        var entry: FolderEntry
    }

    var body: some View {
        let texts = app.texts
        if let ghost = app.ghosts?.ghost, let clash = ghost.currentClash, let source = clash.source, let target = clash.target {
            let new = known[source]
            let old = known[target]
            let name = ItemName.visible(target.name)
            VStack(alignment: .leading, spacing: Theme.Space.edge) {
                Title(text: texts["compare.title"], id: "compare.title")
                Line(ghost.name(of: clash), Theme.bodyMedium).lineLimit(1).truncationMode(.middle).key("ghost.current")
                HStack(alignment: .top, spacing: Theme.Space.edge) {
                    column(ghost.isMove ? "compare.newMove" : "compare.new", new, old, 0)
                    column("compare.old", old, new, 1)
                }
                if let note = app.ghostNote {
                    Line(texts[note]).fixedSize(horizontal: false, vertical: true).key(note.key)
                }
                HStack(spacing: Theme.Space.normal) {
                    ForEach(ghost.offers, id: \.self) { choice in
                        WButton(choice.textKey, texts, id: "\(choice.textKey):\(name)") { [app] in
                            app.closePanel()
                            app.choose(choice)
                        }
                    }
                    Spacer()
                    WButton("common.close", texts) { [app] in app.closePanel() }
                }
            }
            .accessibilityElement(children: .contain)
            .key("dialog")
            .task(id: Asked(paths: [source, target], changed: ghost.changed)) {
                let files = app.files
                known = await offMain {
                    Dictionary(uniqueKeysWithValues: Set([source, target]).compactMap { path in Self.facts(path, files).map { (path, $0) } })
                }
                for (side, path) in [source, target].enumerated() {
                    app.compared[side].show(known[path].map { PreviewModel.Subject(path: path, entry: $0.entry) })
                }
            }
            .onDisappear { [app] in for side in app.compared { side.clear() } }
        }
    }

    private struct Asked: Equatable {
        var paths: [ItemPath]
        var changed: Set<Int>
    }

    nonisolated private static func facts(_ path: ItemPath, _ files: any AppFiles) -> Facts? {
        guard let item = try? files.read(path) else { return nil }
        let size = item.kind == .folder ? nil : item.size
        var entry = FolderEntry(name: path.name, kind: item.kind, size: size, changed: item.fingerprint.modifiedDate, created: item.created)
        entry.isOnlineOnly = files.isOnlineOnly(path)
        return Facts(size: size, changed: item.fingerprint.modifiedDate, created: item.created, folder: path.parent, entry: entry)
    }

    private func column(_ key: String, _ one: Facts?, _ other: Facts?, _ side: Int) -> some View {
        let texts = app.texts
        var rows: [(String, String, String?)] = []
        if let one {
            if let size = one.size {
                rows.append(("compare.size", texts.size(size), (other?.size).map { size > $0 } == true ? "compare.larger" : nil))
            }
            let mark = other.flatMap { other -> String? in
                one.changed == other.changed ? "compare.same" : one.changed > other.changed ? "compare.newer" : nil
            }
            rows.append(("compare.changed", texts.date(one.changed, now: app.now), mark))
            if let created = one.created { rows.append(("compare.created", texts.date(created, now: app.now), nil)) }
            rows.append(("compare.folder", one.folder.absolute, nil))
        }
        return VStack(alignment: .leading, spacing: Theme.Space.small) {
            Line(texts[key, ["folder": one.map { app.name(of: $0.folder) } ?? ""]], Theme.bodyMedium)
                .fixedSize(horizontal: false, vertical: true).key(key)
            ComparedContents(app: app, side: side).frame(height: Theme.Size.compared)
            ForEach(rows, id: \.0) { row in
                HStack(alignment: .firstTextBaseline) {
                    Line(texts[row.0], isDim: true).frame(width: Theme.Size.compareLabel, alignment: .leading)
                    Line(row.1).lineLimit(2).truncationMode(.middle).key(row.0)
                    if let mark = row.2 {
                        Text(verbatim: texts[mark])
                            .font(Font(Theme.small as CTFont))
                            .foregroundStyle(Color.theme.onAccent)
                            .padding(.horizontal, 6)
                            .background(Color.theme.accent, in: .capsule)
                            .key(mark)
                    }
                }
            }
        }
        .padding(Theme.Space.edge)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Color.theme.control, in: .rect(cornerRadius: Theme.Radius.row * 2))
        .accessibilityElement(children: .contain)
        .key("\(key).facts")
    }
}

// MARK: What was left (D6, D7)

private struct ReportPanel: View {
    let app: AppModel
    let report: Report
    private static let most = 200

    var body: some View {
        let texts = app.texts
        VStack(alignment: .leading, spacing: Theme.Space.normal) {
            Title(text: texts[report.title], id: report.title.key)
            if let lead = report.lead { Line(texts[lead], isDim: true).key(lead.key) }
            ScrollView {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(Array(report.rows.prefix(Self.most).enumerated()), id: \.offset) { index, row in
                        self.row(row, index + 1)
                    }
                    if report.rows.count > Self.most {
                        Line(texts["common.moreItems", ["n": texts.number(report.rows.count - Self.most)]], isDim: true)
                            .key("common.moreItems")
                    }
                }
            }
            .frame(maxHeight: min(CGFloat(report.rows.count) * 38, 320))
            ForEach(report.after, id: \.values) { message in
                Line(texts[message]).fixedSize(horizontal: false, vertical: true).key(message.key)
            }
            HStack(spacing: Theme.Space.normal) {
                WButton("result.copyList", texts) { [app, report] in
                    Clipboard.write(text: report.rows.map { "\($0.place?.absolute ?? $0.name): \($0.text)" }.joined(separator: "\n"))
                    _ = app
                }
                Spacer()
                WButton("common.ok", texts, look: .main) { [app] in app.closePanel() }
            }
        }
        .accessibilityElement(children: .contain)
        .key("dialog")
    }

    private func row(_ row: Report.Row, _ number: Int) -> some View {
        let texts = app.texts
        return HStack(spacing: Theme.Space.normal) {
            Line(row.name).lineLimit(1).truncationMode(.middle).key("dialog.item").help(row.name)
            Line(row.text, isDim: true).fixedSize(horizontal: false, vertical: true).key("dialog.reason")
            Spacer(minLength: Theme.Space.small)
            if let place = row.place {
                WButton("common.show", texts, id: number == 1 ? "common.show" : "common.show:\(number)") { [app] in
                    app.show(place)
                }
            }
        }
        .frame(minHeight: Theme.Size.panelRow)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(row.name)
        .key("dialog:\(number)")
    }
}

extension AppModel {
    /// Shows an item in the active pane, with the panel still open.
    func show(_ item: ItemPath) {
        if trashFolders.contains(item.parent) {
            go(to: .trashList, select: [item.name])
        } else {
            go(to: item.parent, select: [item.name])
        }
    }
}
