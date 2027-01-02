import SwiftUI
import WerfCore

/// What stands under the panes: the notices, the ghost line and the status line.
struct BottomView: View {
    let app: AppModel
    let onHeight: (CGFloat) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if !app.notices.isEmpty { NoticesView(app: app) }
            if let open = app.ghosts { GhostLine(app: app, open: open) }
            StatusView(app: app)
        }
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self, of: \.size.height, action: onHeight)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
}

/// Problems, until the user closes them or their cause is gone (P1).
struct NoticesView: View {
    let app: AppModel
    @State private var showsAll = false
    private static let most = 3

    var body: some View {
        let texts = app.texts
        let all = app.notices
        let folded = showsAll || all.count <= Self.most ? 0 : all.count - Self.most + 1
        VStack(spacing: 1) {
            if folded > 0 {
                HStack {
                    Symbol(icon: .warning).foregroundStyle(Color.theme.accent)
                    WButton(
                        id: "common.moreItems", name: texts["common.moreItems", ["n": texts.number(folded)]], look: .plain,
                        act: { showsAll = true }
                    ) { Text(verbatim: texts["common.moreItems", ["n": texts.number(folded)]]) }
                    Spacer()
                }
                .padding(.horizontal, Theme.Space.edge)
                .background(Color.theme.control)
            }
            ForEach(Array(all.enumerated().dropFirst(folded)), id: \.element.id) { index, notice in
                row(notice, index + 1)
            }
        }
        .controls(app, .notices)
    }

    private func row(_ notice: Notice, _ number: Int) -> some View {
        let texts = app.texts
        return HStack(spacing: Theme.Space.normal) {
            Symbol(icon: .warning).foregroundStyle(Color.theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Line(texts[notice.message])
                    .fixedSize(horizontal: false, vertical: true)
                    .key(notice.message.key)
                if let explain = notice.explain {
                    Line(texts[explain], Theme.small, isDim: true).fixedSize(horizontal: false, vertical: true).key(explain.key)
                }
            }
            Spacer(minLength: Theme.Space.normal)
            if notice.action == .openPrivacy || notice.action == .openNotifications {
                WButton("common.openPrivacy", texts) { [app] in app.press(notice) }
                    .named("notice:\(number):common.openPrivacy") { [app] in app.press(notice) }
            }
            ForEach(Array(notice.buttons.enumerated()), id: \.offset) { index, button in
                let text = texts[button.label]
                WButton(
                    id: "notice:\(number):\(button.label.key)", name: text, look: index == 0 ? .main : .pill,
                    act: { button.act(notice.id) }
                ) { Text(verbatim: text).lineLimit(1) }
                .fixedSize()
            }
            if notice.hasClose {
                WButton("common.close", texts) { [app] in app.closeNotice(notice.id) }
                    .named("notice:\(number):common.close") { [app] in app.closeNotice(notice.id) }
            }
        }
        .padding(.horizontal, Theme.Space.edge)
        .padding(.vertical, Theme.Space.small)
        .background(Color.theme.control)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(texts[notice.message])
        .key("notice:\(number)")
    }
}

extension View {
    /// A second name around a control, by its place in a list.
    fileprivate func named(_ id: String, _ act: @escaping @MainActor () -> Void) -> some View {
        accessibilityElement(children: .contain).accessibilityAction(.default, act).key(id)
    }
}

/// How many items there are, and what runs (SC1).
struct StatusView: View {
    let app: AppModel

    var body: some View {
        HStack(spacing: Theme.Space.edge) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                Line(app.texts[part], isDim: true).lineLimit(1).truncationMode(.middle).help(app.texts[part]).key(part.key)
            }
            Spacer(minLength: Theme.Space.small)
            if let note = app.statusNote {
                Line(app.texts[note.message], isDim: true).lineLimit(1).truncationMode(.middle).key(note.message.key)
            }
            if let run = app.lastingRun {
                running(run)
                if run.hasDuck { DuckPicture() }
            }
            LensButtons(app: app)
            WButton(
                id: "status:cmd.recentMoves", name: app.texts["cmd.recentMoves"],
                help: [app.texts["cmd.recentMoves"], app.keys[.recentMoves]?.symbols].compactMap { $0 }.joined(separator: " "),
                look: .plain, act: { [app] in app.run(.recentMoves) }
            ) {
                HStack(spacing: Theme.Space.small) {
                    Symbol(icon: .recentMoves)
                    Text(verbatim: app.texts["cmd.recentMoves"])
                }
            }
        }
        .padding(.horizontal, Theme.Space.edge)
        .frame(height: app.lastingRun?.hasDuck == true ? Theme.Size.statusWithDuck : Theme.Size.status)
        .background(Color.theme.window)
        .overlay(alignment: .top) { Rectangle().fill(Color.theme.line).frame(height: 1) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(parts.map { app.texts[$0] }.joined(separator: ", "))
        .key("status")
        .controls(app, .status)
    }

    private var parts: [Message] {
        let texts = app.texts
        let tab = app.tab
        guard tab.state == .ready else { return [] }
        var parts: [Message] = []
        // A lens and the marks of "Compare" say what is seen now, and that is more than the number of items.
        if let lens = app.lens.name { parts.append(Message(app.lensHasList ? "\(lens.textKey).help" : "lens.listOnly")) }
        parts += app.gitLine
        if app.comparing != nil { parts += app.compareLine }
        if let changed = app.changedLine { parts.append(changed) }
        if app.lens.name != nil || app.comparing != nil { return parts }
        let news = parts
        parts = []
        if tab.showsFlat { parts.append(Message(tab.flatIsCut ? "status.flatCut" : "status.flat", ["n": texts.number(FlatList.most)])) }
        let count = ["n": texts.number(tab.count)]
        if tab.order == .newestFirst, !tab.columns.contains(.added) {
            parts.append(Message("status.sortedAdded", count))
        } else {
            parts.append(Message(texts.key("status.items", tab.count), count))
        }
        if !tab.selection.isEmpty {
            let size = tab.selected.reduce(Int64(0)) { $0 + ($1.kind == .folder ? tab.sizes[$1.id] ?? 0 : $1.size ?? 0) }
            parts.append(Message("status.selected", ["n": texts.number(tab.selection.count), "size": texts.size(size)]))
        }
        if tab.hiddenCount > 0, !app.window.showsHidden {
            parts.append(Message("status.hidden", ["n": texts.number(tab.hiddenCount)]))
        }
        return parts + news
    }

    private func running(_ run: RunInfo) -> some View {
        let texts = app.texts
        let isStopped = run.state == .paused
        let isZip = run.kind == .zip || run.isUnzip
        let key = isStopped ? "status.paused" : run.isEmptying ? "status.emptying" : isZip ? run.titleKey : run.isMove ? "status.moving" : "status.copying"
        let text = texts[key, ["done": texts.number(run.done), "n": texts.number(run.total), "what": run.what]]
        let waiting = app.runs.count - 1
        return HStack(spacing: Theme.Space.small) {
            WButton(
                id: "status.showQueue", name: texts["status.showQueue.aria"], state: text, look: .plain,
                act: { [app] in app.togglePanel(.queue) }
            ) {
                HStack(spacing: Theme.Space.normal) {
                    if run.fullDisk != nil { Symbol(icon: .warning).foregroundStyle(Color.theme.accent) }
                    ProgressBar(share: run.share).frame(width: Theme.Size.progress)
                    Text(verbatim: text).hidden()
                }
            }
            // A button is one thing for VoiceOver, so its text stands over it and is read by itself too.
            .overlay(alignment: .trailing) {
                Line(text).lineLimit(1).key(key).padding(.trailing, Theme.Space.normal).allowsHitTesting(false)
                    .accessibilityAction { [app] in app.togglePanel(.queue) }
            }
            if waiting > 0 {
                Line(texts["status.waiting", ["n": texts.number(waiting)]], isDim: true).key("status.waiting")
            }
        }
    }
}

/// The three lenses. A button works as long as it is held; with the keyboard or VoiceOver a lens stays (US-40).
private struct LensButtons: View {
    let app: AppModel

    var body: some View {
        HStack(spacing: 2) { ForEach(Lens.allCases, id: \.self) { LensButton(app: app, lens: $0) } }
    }
}

private struct LensButton: View {
    let app: AppModel
    let lens: Lens
    @Environment(\.hand) private var hand

    var body: some View {
        let texts = app.texts
        let isOn = app.lens.name == lens
        let text = texts[lens.textKey]
        let toggle: @MainActor @Sendable () -> Void = { [app, lens] in app.toggleLens(lens) }
        Text(verbatim: text)
            .font(Font(Theme.small as CTFont))
            .foregroundStyle(isOn ? Color.theme.onAccent : Color.theme.text)
            .measured(isOn ? Theme.onAccent : Theme.text, text)
            .padding(.horizontal, Theme.Space.normal)
            .frame(height: 22)
            .background(isOn ? Color.theme.accent : Color.theme.control, in: .capsule)
            .fixedSize()
            .contentShape(.capsule)
            .outlined(hand == "lens:\(lens.rawValue)", radius: 11)
            .overlay {
                HoldArea { [app, lens] isDown in
                    app.lensIsPressed = isDown
                    if !isDown { return app.letGo(lens) }
                    // A lens that stays on goes with a click on its button.
                    if app.lens == LensState(name: lens, stays: true) { app.closeLens() } else { app.hold(lens) }
                }
            }
            .help(texts["\(lens.textKey).aria"])
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(texts["\(lens.textKey).aria"])
            .accessibilityValue(texts[isOn ? "state.on" : "state.off"])
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, toggle)
            .key("lens:\(lens.rawValue)")
            .preference(key: ControlsKey.self, value: [ControlRef(id: "lens:\(lens.rawValue)", press: toggle)])
    }
}

struct ProgressBar: View {
    let share: Double
    var body: some View {
        GeometryReader { space in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.theme.line)
                Capsule().fill(Color.theme.accent).frame(width: space.size.width * min(max(share, 0), 1))
            }
        }
        .frame(height: 5)
        .accessibilityHidden(true)
    }
}

extension RunInfo {
    var share: Double {
        if let totalBytes, totalBytes > 0 { return Double(bytes) / Double(totalBytes) }
        return total == 0 ? 0 : Double(done) / Double(total)
    }
}

extension AppModel {
    /// The run for the status line: one that is longer than a second (P5).
    var lastingRun: RunInfo? { runs.first { $0.isLasting && $0.state != .queued } ?? runs.first { $0.isLasting } }
}

/// The line under the ghost files, with a second one while names clash (SC5).
struct GhostLine: View {
    let app: AppModel
    let open: OpenPlan

    var body: some View {
        let texts = app.texts
        let ghost = open.ghost
        VStack(alignment: .leading, spacing: Theme.Space.small) {
            if app.ghostsAreInView {
                HStack(spacing: Theme.Space.normal) {
                    Line(sentence).fixedSize(horizontal: false, vertical: true).key(lead.key)
                    Spacer(minLength: Theme.Space.normal)
                    buttons
                }
                if open.isProposed { PlanFolders(app: app, open: open) }
                if !open.note.leftNames.isEmpty {
                    let left = open.note.leftNames
                    Line(texts["chg.cannot", ["n": texts.number(left.count), "m": texts.number(open.note.of)]], isDim: true)
                        .help(left.prefix(30).joined(separator: "\n")).key("chg.cannot")
                }
                if ghost.plan.sync != nil { SyncLines(app: app, open: open) }
                if !ghost.clashes.isEmpty { choices }
                if let note = app.ghostNote {
                    HStack(spacing: Theme.Space.small) {
                        Symbol(icon: .warning).foregroundStyle(Color.theme.accent)
                        Line(texts[note]).fixedSize(horizontal: false, vertical: true).key(note.key)
                    }
                }
            } else {
                HStack {
                    Line(texts["ghost.outOfView", ["folder": app.name(of: ghost.folder)]]).key("ghost.outOfView")
                    Spacer()
                    buttons
                }
            }
        }
        .padding(.horizontal, Theme.Space.edge)
        .padding(.vertical, 6)
        .background(Color.theme.control)
        .accessibilityElement(children: .contain)
        .key("ghost")
        .controls(app, app.panel == nil ? .panel : nil)
    }

    private var lead: Message {
        let texts = app.texts
        let ghost = open.ghost
        let count = ghost.counts.going
        if let sync = ghost.plan.sync {
            let counts = ghost.counts
            return Message("sync.line", ["folder": app.name(of: sync.to), "n": texts.number(counts.new), "m": texts.number(counts.updates)])
        }
        if let plan = open.session.flatMap(app.plan) {
            let all = plan.plan.steps.count
            return Message(texts.key("plan.ghost", all), ["session": plan.session, "n": texts.number(all)])
        }
        if let plugin = open.plugin {
            let all = ghost.plan.steps.count
            let name = ItemName.visible(plugin.name)
            // New files that the plugin made go to one folder; else each change is counted.
            if !ghost.plan.steps.isEmpty, ghost.plan.steps.allSatisfy({ $0.kind == .place }) {
                return Message(texts.key("plug.files", all), ["name": name, "n": texts.number(all), "folder": app.name(of: ghost.folder)])
            }
            return Message(texts.key("plug.ghost", all), ["name": name, "n": texts.number(all)])
        }
        let key = open.note.action == "action.putBack" ? "ghost.putBack" : ghost.isMove ? "ghost.move" : "ghost.copy"
        return Message(texts.key(key, count), ["n": texts.number(count), "folder": app.name(of: ghost.folder)])
    }

    /// One sentence; parts that are 0 are left out.
    private var sentence: String {
        let texts = app.texts
        let counts = open.ghost.counts
        var parts = [texts[lead]]
        func add(_ key: String, _ count: Int) {
            if count > 0 { parts.append(texts[texts.key(key, count), ["n": texts.number(count)]]) }
        }
        if open.ghost.plan.sync != nil {
            if counts.hidden > 0 { parts.append(texts["sync.hidden", ["n": texts.number(counts.hidden)]]) }
            if open.download > 0 { parts.append(texts["ghost.download", ["size": texts.size(open.download)]]) }
            return parts.joined(separator: ", ")
        }
        add("ghost.replaces", counts.replaces)
        let hasTrash = !open.ghost.plan.warnings.contains { $0.code == .noTrash }
        if hasTrash { add("ghost.toTrash", counts.replaces) }
        if counts.skipped > 0 { parts.append(texts["ghost.skipped", ["n": texts.number(counts.skipped)]]) }
        if open.download > 0 { parts.append(texts["ghost.download", ["size": texts.size(open.download)]]) }
        if let real = open.linkTarget { parts.append(texts["ghost.linkTarget", ["path": real.absolute]]) }
        return parts.joined(separator: ", ")
    }

    private var buttons: some View {
        let texts = app.texts
        let ghost = open.ghost
        let isReady = ghost.isComplete
        return HStack(spacing: Theme.Space.normal) {
            WButton(
                "ghost.go", texts, look: .main, isEnabled: isReady,
                help: isReady ? nil : texts[texts.key("ghost.choose", ghost.waiting.count), ["n": texts.number(ghost.waiting.count)]]
            ) { [app] in app.acceptGhosts() }
            WButton("ghost.cancel", texts) { [app] in app.cancelGhosts() }
        }
        .fixedSize()
    }

    @ViewBuilder private var choices: some View {
        let texts = app.texts
        let ghost = open.ghost
        let waiting = ghost.waiting.count
        VStack(alignment: .leading, spacing: Theme.Space.small) {
            if waiting > 0 {
                let key = texts.key("ghost.choose", waiting)
                Line(texts[key, ["n": texts.number(waiting)]], isDim: true).key(key)
            }
            if let clash = ghost.currentClash {
                HStack(spacing: Theme.Space.normal) {
                    let place = ["name": ItemName.visible(ghost.name(of: clash)), "i": texts.number(ghost.currentNumber),
                        "n": texts.number(ghost.clashes.count)]
                    let isBoth = app.isBothChanged(clash)
                    let title =
                        isBoth
                        ? texts["chg.both", ["name": ItemName.visible(clash.target?.name ?? ""), "session": open.note.session]]
                        : texts["ghost.current", place]
                    Line(title, Theme.bodyMedium).lineLimit(1).truncationMode(.middle).key(isBoth ? "chg.both" : "ghost.current")
                    let name = clash.target?.name ?? ""
                    if isBoth {
                        ForEach([Choice.skip, .replace].filter(ghost.offers.contains), id: \.self) { choice in
                            let key = choice == .skip ? "chg.mine" : "chg.old"
                            WButton(key, texts, id: ghost.isForAll ? key : "\(key):\(name)", isOn: ghost.choice(for: clash) == choice) {
                                [app] in app.choose(choice)
                            }
                            .fixedSize()
                        }
                    }
                    ForEach(isBoth ? [] : ghost.offers, id: \.self) { choice in
                        WButton(
                            choice.textKey, texts, id: ghost.isForAll ? choice.textKey : "\(choice.textKey):\(name)",
                            isOn: ghost.choice(for: clash) == choice
                        ) { [app] in app.choose(choice) }
                        .fixedSize()
                    }
                    WButton("ghost.compare", texts, look: .plain) { [app] in app.compare() }.fixedSize()
                    if ghost.clashes.count > 1 {
                        let text = texts["ghost.forAll", ["n": texts.number(ghost.all.count)]]
                        WButton(
                            id: "ghost.forAll", name: text, state: texts[ghost.isForAll ? "state.on" : "state.off"],
                            isOn: ghost.isForAll, act: { [app] in app.ghosts?.ghost.isForAll.toggle() }
                        ) { Text(verbatim: text) }
                        .fixedSize()
                    }
                }
            }
        }
    }
}

/// What a sync leaves alone, with the switch for the extra items (SCREENS 9.2).
private struct SyncLines: View {
    let app: AppModel
    let open: OpenPlan

    var body: some View {
        let texts = app.texts
        let ghost = open.ghost
        let counts = ghost.counts
        let folder = app.name(of: ghost.folder)
        if counts.newer > 0 {
            let key = texts.key("sync.newer", counts.newer)
            Line(texts[key, ["n": texts.number(counts.newer), "folder": folder]], isDim: true).fixedSize(horizontal: false, vertical: true).key(key)
        }
        ForEach(Array((ghost.plan.sync?.unread ?? []).prefix(5).enumerated()), id: \.offset) { _, path in
            HStack(spacing: Theme.Space.small) {
                Symbol(icon: .warning).foregroundStyle(Color.theme.accent)
                Line(texts["sync.unread", ["name": ItemName.visible(path.name)]]).fixedSize(horizontal: false, vertical: true).key("sync.unread")
            }
        }
        if counts.extras > 0 {
            let isOn = ghost.movesExtras
            let key = texts.key(isOn ? "sync.extraGo" : "sync.extraStay", counts.extras)
            HStack(spacing: Theme.Space.normal) {
                WButton(
                    id: "sync.extra", name: texts["sync.extra"], state: texts[isOn ? "state.on" : "state.off"], isOn: isOn,
                    act: { [app] in app.toggleExtras() }
                ) {
                    HStack(spacing: Theme.Space.small) {
                        Image(systemName: isOn ? "checkmark.square.fill" : "square")
                        Text(verbatim: texts["sync.extra"])
                    }
                }
                .fixedSize()
                Line(texts[key, ["n": texts.number(counts.extras)]], isDim: !isOn).key(key)
            }
        }
    }
}

/// Every folder that a plan of a session touches, so that none is a surprise (7.3).
private struct PlanFolders: View {
    let app: AppModel
    let open: OpenPlan

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            row("plan.from", "ghost.plan.from", open.folders.filter { !$0.isTarget })
            row("plan.to", "ghost.plan.to", open.folders.filter(\.isTarget))
        }
    }

    @ViewBuilder private func row(_ key: String, _ id: String, _ folders: [PlanFolder]) -> some View {
        if !folders.isEmpty {
            HStack(alignment: .top, spacing: Theme.Space.normal) {
                Line(app.texts[key], isDim: true).frame(width: Theme.Size.ghostLabel, height: Theme.Size.ghostLine, alignment: .leading).key(id)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: Theme.Space.normal, alignment: .leading)], alignment: .leading, spacing: 1) {
                    ForEach(folders) { cell($0) }
                }
            }
        }
    }

    private func cell(_ folder: PlanFolder) -> some View {
        let texts = app.texts
        let isHere = folder.folder == app.tab.folder || app.window.showsSecondPane && folder.folder == app.otherPane.tab.folder
        return HStack(spacing: Theme.Space.small) {
            Button { app.show(folder) } label: {
                Line(name(folder), isHere ? Theme.bodyMedium : Theme.body).lineLimit(1).truncationMode(.middle).underline(!isHere)
            }
            .buttonStyle(.plain)
            .focusable(false)
            .help(ItemName.visible(folder.folder.absolute))
            .accessibilityLabel(folder.folder == .trashList ? texts["plan.trash"] : ItemName.visible(folder.folder.absolute))
            .key("ghost.plan.folder:\(folder.id)")
            if !folder.marks.isEmpty {
                Text(verbatim: folder.marks.map { texts[$0.textKey] }.joined(separator: ", "))
                    .font(Font(Theme.small as CTFont))
                    .foregroundStyle(Color.theme.onAccent)
                    .lineLimit(1)
                    .padding(.horizontal, 6)
                    .background(Color.theme.accent, in: .capsule)
                    .fixedSize()
                    .key("ghost.plan.mark:\(folder.id)")
            }
        }
        .frame(height: Theme.Size.ghostLine)
    }

    /// The name, with the folder around it when the name alone does not tell which one it is.
    private func name(_ folder: PlanFolder) -> String {
        if folder.folder == .trashList { return app.texts["plan.trash"] }
        let own = app.name(of: folder.folder)
        let isAlone = !open.folders.contains { $0.folder != folder.folder && app.name(of: $0.folder) == own }
        if isAlone && folder.marks.isEmpty || folder.folder.isRoot || folder.folder.parent.isRoot { return own }
        return "\(app.name(of: folder.folder.parent))/\(own)"
    }
}

extension AppModel {
    /// Why something cannot be replaced, or what is lost when it is.
    var ghostNote: Message? {
        guard let ghost = ghosts?.ghost, var note = ghost.replaceNote else { return nil }
        if note.key != "ghost.sourceInside" { note.values["disk"] = diskName(ghost.folder) }
        return note
    }
}

/// It worked, or nothing happened (P1).
struct ToastView: View {
    let app: AppModel
    var body: some View {
        if let toast = app.toast {
            Text(verbatim: app.texts[toast.message])
                .font(Font(Theme.body as CTFont))
                .foregroundStyle(Color(nsColor: Theme.messageText))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Theme.Space.edge)
                .padding(.vertical, Theme.Space.normal)
                .background(Color(nsColor: Theme.messageBack), in: .rect(cornerRadius: Theme.Radius.row * 2))
                .frame(maxWidth: Theme.Size.toastText, alignment: .trailing)
                .key("message")
                .onTapGesture { app.toast = nil }
                .padding(Theme.Space.edge)
        }
    }
}
