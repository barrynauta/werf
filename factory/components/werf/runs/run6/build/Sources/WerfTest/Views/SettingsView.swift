import SwiftUI
import WerfCore

/// How Werf works (SC9). Each change counts at once.
enum SettingsTab: String, CaseIterable { case general, sidebar, lists, look, keys, claude, plugins }

struct SettingsView: View {
    let app: AppModel

    var body: some View {
        let tab = app.settingsTab
        VStack(spacing: 0) {
            HStack(spacing: Theme.Space.normal) {
                ForEach(SettingsTab.allCases, id: \.self) { one in
                    WButton("set.tab.\(one.rawValue)", app.texts, isOn: tab == one) {
                        app.stopRecording()
                        app.settingsTab = one
                    }
                    .accessibilityAddTraits(tab == one ? .isSelected : [])
                }
            }
            .padding(Theme.Space.edge)
            Rectangle().fill(Color.theme.line).frame(height: 1)
            switch tab {
            case .general: GeneralTab(app: app)
            case .sidebar: SidebarTab(app: app)
            case .lists: ListsTab(app: app)
            case .look: LookTab(app: app)
            case .keys: KeysTab(app: app)
            case .claude: ClaudeTab(app: app)
            case .plugins: PluginsTab(app: app)
            }
        }
        .frame(width: Theme.Size.settings.width, height: tab == .claude || tab == .plugins ? Theme.Size.settingsHigh : Theme.Size.settings.height, alignment: .top)
        .background(Color.theme.window)
        .foregroundStyle(Color.theme.text)
        .tint(Color.theme.accent)
    }
}

/// A scroll area with one setting under the other.
struct Rows<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Theme.Space.large)
        }
    }
}

/// A setting that is on or off.
private struct Check: View {
    let title: String
    let id: String
    let isOn: Bool
    let set: (Bool) -> Void
    var body: some View {
        Toggle(isOn: Binding { isOn } set: { set($0) }) { Line(title).fixedSize(horizontal: false, vertical: true) }
            .toggleStyle(.checkbox)
            .accessibilityLabel(title)
            .key(id)
    }
}

/// A setting that only the user's own click switches on. A button acts while its click is being handled;
/// a toggle acts later, when nobody can tell any more where the click came from.
struct GuardedCheck: View {
    let title: String
    let id: String
    let isOn: Bool
    let set: (Bool) -> Void
    var body: some View {
        Button {
            set(!isOn)
        } label: {
            Toggle(isOn: .constant(isOn)) { Line(title).fixedSize(horizontal: false, vertical: true) }
                .toggleStyle(.checkbox).allowsHitTesting(false).focusable(false).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: Binding { isOn } set: { set($0) }) { Text(verbatim: title) }.toggleStyle(.checkbox).accessibilityLabel(title).key(id)
        }
    }
}

/// A number with its limits. What is out of range is refused, and the old value comes back.
struct NumberSetting: View {
    let app: AppModel
    let name: String
    let titleKey: String
    let unitKey: String?
    let value: Int
    let range: ClosedRange<Int>
    @State private var text = ""
    @State private var isRefused = false
    @FocusState private var isTyping: Bool

    var body: some View {
        let texts = app.texts
        VStack(alignment: .leading, spacing: Theme.Space.small) {
            HStack(spacing: Theme.Space.normal) {
                Line(texts[titleKey])
                TextField("", text: $text)
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.trailing)
                    .padding(.horizontal, Theme.Space.normal)
                    .frame(width: Theme.Size.numberField.width, height: Theme.Size.numberField.height)
                    .background(Color.theme.control, in: .rect(cornerRadius: Theme.Radius.row))
                    .outlined(isTyping)
                    .focused($isTyping)
                    .onSubmit(take)
                    .onChange(of: isTyping) { _, isTyping in if !isTyping { take() } }
                    .onChange(of: value, initial: true) { text = String(value) }
                    // VoiceOver and other tools give the field a value without typing in it.
                    .onChange(of: text) { if !isTyping { take() } }
                    .accessibilityLabel(texts[titleKey])
                    .key("settings:\(name)")
                if let unitKey { Line(texts[unitKey]) }
            }
            if isRefused {
                Line(texts["set.number", ["min": texts.number(range.lowerBound), "max": texts.number(range.upperBound)]])
                    .key("set.number")
            }
        }
    }

    private func take() {
        guard text != String(value) else { return }
        if let number = Int(text.trimmingCharacters(in: .whitespaces)), range.contains(number) {
            isRefused = false
            app.set(name, .int(Int64(number)))
        } else {
            isRefused = true
        }
        text = String(app.preferences.number(name) ?? value)
    }
}

extension Preferences {
    fileprivate func number(_ name: String) -> Int? {
        [
            "ghostItems": ghostItems, "movesDays": movesDays, "recentCount": recentCount, "terminalLines": terminalLines,
            "changeDays": changeDays, "changeSpaceGB": changeSpaceGB, "changeSizeMB": changeSizeMB, "previewLimitMB": previewLimitMB,
            "previewWaitSeconds": previewWaitSeconds, "previewFolderMB": previewFolderMB, "zipMostItems": zipMostItems,
            "pluginMemoryMB": pluginMemoryMB, "pluginDataMB": pluginDataMB,
        ][name]
    }
}

private struct GeneralTab: View {
    let app: AppModel

    var body: some View {
        let texts = app.texts
        let preferences = app.preferences
        Rows {
            VStack(alignment: .leading, spacing: Theme.Space.small) {
                NumberSetting(
                    app: app, name: "ghostItems", titleKey: "set.ghost", unitKey: "set.ghostUnit", value: preferences.ghostItems,
                    range: Settings.ghostItemsRange)
                Line(texts["set.ghost.help"], isDim: true).key("set.ghost.help")
            }
            VStack(alignment: .leading, spacing: Theme.Space.small) {
                Check(title: texts["set.notify"], id: "settings:notify", isOn: preferences.notify) { app.set("notify", .bool($0)) }
                if app.mayNotify == false, preferences.notify {
                    Line(texts["set.notify.refused"], isDim: true).fixedSize(horizontal: false, vertical: true)
                        .key("set.notify.refused")
                    WButton("common.openPrivacy", texts, id: "set.notify:common.openPrivacy") { [app] in
                        app.world.open(.notifications)
                    }
                }
            }
            NumberSetting(
                app: app, name: "movesDays", titleKey: "set.movesDays", unitKey: "set.days", value: preferences.movesDays,
                range: Settings.movesDaysRange)
            VStack(alignment: .leading, spacing: Theme.Space.small) {
                let key = app.hasFullAccess ? "set.access.on" : "set.access.off"
                Line(texts[key]).key(key)
                if !app.hasFullAccess {
                    WButton("common.openPrivacy", texts) { [app] in app.world.open(.fullDiskAccess) }
                }
            }
            VStack(alignment: .leading, spacing: Theme.Space.small) {
                Line(texts["set.dataFolder", ["path": app.world.configFolder.path]])
                    .fixedSize(horizontal: false, vertical: true).textSelection(.enabled).key("set.dataFolder")
                WButton("set.dataShow", texts) { [app] in
                    app.mainWindow?.show()
                    if let folder = ItemPath(app.world.configFolder) { app.go(to: folder) }
                }
            }
        }
    }
}

private struct SidebarTab: View {
    let app: AppModel

    var body: some View {
        let texts = app.texts
        Rows {
            VStack(alignment: .leading, spacing: Theme.Space.small) {
                Line(texts["set.placesList"], Theme.bodyMedium).key("set.placesList")
                ForEach(Array(app.places.enumerated()), id: \.element.id) { index, place in row(place, index) }
                WButton("set.placeAdd", texts) { [app] in app.mainWindow?.choosePlace() }
            }
            VStack(alignment: .leading, spacing: Theme.Space.small) {
                Line(texts["set.sections"], Theme.bodyMedium).key("set.sections")
                ForEach(app.allSections, id: \.self) { section in
                    Check(
                        title: app.title(section), id: "settings:sections:\(section.rawValue)",
                        isOn: !app.window.hiddenSections.contains(section.rawValue)
                    ) { _ in app.toggle(section) }
                }
            }
            NumberSetting(
                app: app, name: "recentCount", titleKey: "set.recentCount", unitKey: nil, value: app.preferences.recentCount,
                range: Preferences.recentRange)
        }
    }

    private func row(_ place: SavedFolder, _ index: Int) -> some View {
        let texts = app.texts
        func button(_ key: String, _ symbol: String, _ isEnabled: Bool, _ act: @escaping @MainActor @Sendable () -> Void) -> some View {
            WButton(
                id: "settings:places:\(index + 1):\(key)", name: "\(texts[key]) \(place.name)", isEnabled: isEnabled, look: .plain,
                act: act
            ) { Image(systemName: symbol) }
        }
        return HStack(spacing: Theme.Space.small) {
            Line(ItemName.visible(place.name)).lineLimit(1).truncationMode(.middle).help(place.folder.absolute)
            Spacer()
            button("cmd.earlier", "chevron.up", index > 0) { [app] in app.movePlace(place.id, before: index - 1) }
            button("cmd.later", "chevron.down", index < app.places.count - 1) { [app] in app.movePlace(place.id, before: index + 2) }
            button("cmd.remove.place", "xmark", true) { [app] in app.removePlace(place) }
        }
        .accessibilityElement(children: .contain)
        .key("settings:places:\(index + 1)")
    }
}

private struct ListsTab: View {
    let app: AppModel

    var body: some View {
        let texts = app.texts
        let columns = app.preferences.columns
        Rows {
            VStack(alignment: .leading, spacing: Theme.Space.small) {
                Line(texts["set.columnsStart"], Theme.bodyMedium).key("set.columnsStart")
                ForEach(Column.allCases.filter { $0 != .name }, id: \.self) { column in
                    Check(
                        title: texts["col.\(column.rawValue)"], id: "settings:columns:\(column.rawValue)",
                        isOn: columns.contains(column)
                    ) { isOn in
                        let new = Column.allCases.filter { $0 == column ? isOn : columns.contains($0) }
                        app.set("columns", .array(new.map { .string($0.rawValue) }))
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .key("settings:columns")
            Check(title: texts["set.sizes"], id: "settings:folderSizes", isOn: app.preferences.folderSizes) {
                app.set("folderSizes", .bool($0))
            }
            Check(title: texts["set.compareButton"], id: "settings:compareButton", isOn: app.preferences.compareButton) {
                app.set("compareButton", .bool($0))
            }
            Check(title: texts["set.changeMarks"], id: "settings:changeMarks", isOn: app.preferences.changeMarks) {
                app.set("changeMarks", .bool($0))
            }
            Check(title: texts["set.zipInWerf"], id: "settings:zipInWerf", isOn: app.preferences.zipInWerf) {
                app.set("zipInWerf", .bool($0))
            }
            VStack(alignment: .leading, spacing: Theme.Space.normal) {
                let preferences = app.preferences
                Line(texts["set.preview"], Theme.bodyMedium).key("set.preview")
                NumberSetting(
                    app: app, name: "previewLimitMB", titleKey: "set.previewLimit", unitKey: nil, value: preferences.previewLimitMB,
                    range: Preferences.previewLimitRange)
                NumberSetting(
                    app: app, name: "previewWaitSeconds", titleKey: "set.previewWait", unitKey: nil, value: preferences.previewWaitSeconds,
                    range: Preferences.previewWaitRange)
                NumberSetting(
                    app: app, name: "previewFolderMB", titleKey: "set.previewFolder", unitKey: nil, value: preferences.previewFolderMB,
                    range: Preferences.previewFolderRange)
                NumberSetting(
                    app: app, name: "zipMostItems", titleKey: "set.zipMost", unitKey: nil, value: preferences.zipMostItems,
                    range: Preferences.zipMostRange)
            }
        }
    }
}

/// The theme, the own picture and the rows (8.6). Everything changes at once.
private struct LookTab: View {
    let app: AppModel

    var body: some View {
        let texts = app.texts
        let preferences = app.preferences
        Rows {
            VStack(alignment: .leading, spacing: Theme.Space.normal) {
                Line(texts["set.theme"], Theme.bodyMedium).key("set.theme")
                HStack(alignment: .top, spacing: Theme.Space.edge) { ForEach(ThemeName.allCases, id: \.self) { theme($0) } }
            }
            .accessibilityElement(children: .contain)
            .key("settings:theme")
            VStack(alignment: .leading, spacing: Theme.Space.normal) {
                Line(texts["set.picture"], Theme.bodyMedium).key("set.picture")
                HStack(spacing: Theme.Space.normal) {
                    WButton("set.picture.choose", texts) { [app] in app.mainWindow?.choosePicture() }
                    WButton("set.picture.remove", texts, isEnabled: preferences.ownPicture) { [app] in app.removePicture() }
                }
            }
            .accessibilityElement(children: .contain)
            .key("settings:ownPicture")
            VStack(alignment: .leading, spacing: Theme.Space.normal) {
                Line(texts["set.rows"], Theme.bodyMedium).key("set.rows")
                HStack(spacing: Theme.Space.normal) {
                    ForEach(RowHeight.allCases, id: \.self) { height in
                        let isOn = preferences.rowHeight == height
                        let key = "set.rows.\(height.rawValue)"
                        WButton(
                            id: key, name: texts[key], state: texts[isOn ? "state.on" : "state.off"], isOn: isOn,
                            act: { [app] in app.set("rowHeight", .string(height.rawValue)) }
                        ) { Text(verbatim: texts[key]) }
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .key("settings:rowHeight")
        }
    }

    private func theme(_ name: ThemeName) -> some View {
        let texts = app.texts
        let isOn = app.preferences.theme == name
        let title = texts["theme.\(name.rawValue)"]
        return Button { app.set("theme", .string(name.rawValue)) } label: {
            VStack(spacing: Theme.Space.small) {
                ThemePicture(palette: Palette(ThemeValues(name, app.world.look, hasOwnPicture: false)))
                    .frame(width: Theme.Size.themePicture.width, height: Theme.Size.themePicture.height)
                    .clipShape(.rect(cornerRadius: Theme.Radius.row))
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.Radius.row)
                            .strokeBorder(isOn ? Color.theme.accent : Color.theme.line, lineWidth: isOn ? Theme.Outline.focus : Theme.Outline.current)
                    }
                Line(title, isOn ? Theme.bodyMedium : Theme.body)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(texts[isOn ? "state.on" : "state.off"])
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { app.set("theme", .string(name.rawValue)) }
        .key("settings:theme:\(name.rawValue)")
    }
}

/// A small window in the colours of a theme.
private struct ThemePicture: View {
    let palette: Palette

    var body: some View {
        let row = Theme.Space.small
        HStack(spacing: 0) {
            LinearGradient(
                colors: [palette.sidebarTop, palette.sidebarMiddle, palette.sidebarBottom].map(Color.init(nsColor:)), startPoint: .top,
                endPoint: .bottom
            )
            .overlay { Color(nsColor: palette.sidebarVeil) }
            .overlay(alignment: .topLeading) { lines(palette.sidebarText, 3).padding(Theme.Space.normal) }
            .frame(width: Theme.Size.themePicture.width / 4)
            VStack(alignment: .leading, spacing: 0) {
                Rectangle().fill(Color(nsColor: palette.accent)).frame(height: Theme.Outline.focus)
                lines(palette.text, 5).padding(Theme.Space.normal)
                    .background(alignment: .top) {
                        RoundedRectangle(cornerRadius: Theme.Outline.focus).fill(Color(nsColor: palette.selection)).frame(height: 3 * row).padding(row)
                    }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
            .background(Color(nsColor: palette.window))
        }
    }

    private func lines(_ color: NSColor, _ count: Int) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.normal) {
            ForEach(0..<count, id: \.self) { _ in Capsule().fill(Color(nsColor: color)).frame(height: Theme.Outline.focus) }
        }
    }
}

/// The terminal, and what Claude may do (7.4).
private struct ClaudeTab: View {
    let app: AppModel
    /// The terminals that are installed, once macOS answered.
    @State private var terminals: [String] = []

    var body: some View {
        let texts = app.texts
        let preferences = app.preferences
        let isConnected = app.claude.isConnected
        Rows {
            HStack {
                Line(texts["set.terminalApp"])
                Picker(texts["set.terminalApp"], selection: Binding { preferences.terminalApp } set: { app.set("terminalApp", .string($0)) }) {
                    ForEach(terminals.contains(preferences.terminalApp) ? terminals : [preferences.terminalApp] + terminals, id: \.self) {
                        Text(verbatim: $0)
                    }
                }
                .labelsHidden().fixedSize().key("settings:terminalApp")
            }
            number("terminalLines", "set.lines", nil, preferences.terminalLines, Preferences.linesRange)
            guarded(.terminalAccess, "set.terminalAccess")
            Rectangle().fill(Color.theme.line).frame(height: 1)
            guarded(.claudeOn, "set.claudeOn")
            HStack {
                let key = isConnected ? "set.connected" : "set.notConnected"
                Line(texts[key]).key(key)
                Spacer()
                if isConnected {
                    WButton("set.disconnect", texts) { [app] in app.askToDisconnect() }
                } else {
                    WButton("set.connect", texts, look: .main, isEnabled: !app.claude.isConnecting) { [app] in app.askToConnect() }
                }
            }
            always
            allowed
            help("set.keepCopy.help") {
                Check(title: texts["set.keepCopy"], id: "settings:keepCopy", isOn: preferences.keepCopy) { app.set("keepCopy", .bool($0)) }
            }
            number("changeDays", "set.changeDays", "set.days", preferences.changeDays, Preferences.changeDaysRange)
            number("changeSpaceGB", "set.changeSpace", nil, preferences.changeSpaceGB, Preferences.changeSpaceRange)
            number("changeSizeMB", "set.changeSize", nil, preferences.changeSizeMB, Preferences.changeSizeRange)
            guarded(.remoteInput, "set.remote")
        }
        .task { terminals = app.world.terminals() }
    }

    private func number(_ name: String, _ title: String, _ unit: String?, _ value: Int, _ range: ClosedRange<Int>) -> some View {
        NumberSetting(app: app, name: name, titleKey: title, unitKey: unit, value: value, range: range)
    }

    private func help(_ key: String, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.small) {
            content()
            Line(app.texts[key], isDim: true).fixedSize(horizontal: false, vertical: true).key(key)
        }
    }

    /// Only the user's own click switches it on (6.5).
    private func guarded(_ setting: GuardedSetting, _ key: String) -> some View {
        help("\(key).help") {
            GuardedCheck(title: app.texts[key], id: "settings:\(setting.rawValue)", isOn: app.claude.isOn(setting)) { app.setGuarded(setting, $0) }
        }
    }

    private var always: some View {
        let texts = app.texts
        let folders = app.claude.verdict.always.sorted { $0.absolute < $1.absolute }
        return VStack(alignment: .leading, spacing: Theme.Space.small) {
            Line(texts["set.always"], Theme.bodyMedium).key("set.always")
            if folders.isEmpty { Line(texts["set.none"], isDim: true).key("set.always:set.none") }
            ForEach(Array(folders.enumerated()), id: \.element) { index, folder in
                let id = "settings:always:\(index + 1)"
                let path = ItemName.visible(folder.absolute)
                row(path, id) {
                    WButton("set.remove", texts, name: texts["set.remove.aria", ["folder": path]], id: "\(id):remove") { [app] in
                        app.removeAlways(folder)
                    }
                }
            }
        }
    }

    private var allowed: some View {
        let texts = app.texts
        let sessions = app.allowedSessions
        return VStack(alignment: .leading, spacing: Theme.Space.small) {
            Line(texts["set.now"], Theme.bodyMedium).key("set.now")
            if sessions.isEmpty { Line(texts["set.none"], isDim: true).key("set.now:set.none") }
            ForEach(Array(sessions.enumerated()), id: \.element) { index, key in
                let id = "settings:now:\(index + 1)"
                let name = app.name(of: key)
                row([name, app.app(of: key).nonEmpty].compactMap { $0 }.joined(separator: ", "), id) {
                    WButton("set.takeBack", texts, name: texts["set.takeBack.aria", ["name": name]], id: "\(id):takeBack") { [app] in
                        app.takeBack(key)
                    }
                }
            }
        }
    }

    private func row(_ text: String, _ id: String, @ViewBuilder _ button: () -> some View) -> some View {
        HStack {
            Line(text).lineLimit(1).truncationMode(.middle).help(text)
            Spacer()
            button()
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(text)
        .key(id)
    }
}

private struct KeysTab: View {
    let app: AppModel
    @State private var words = ""

    /// The second key of an action stands on a row of its own.
    private var commands: [Command] {
        Command.allCases.filter { words.isEmpty || WordMatch.matches(words, app.plainTitle($0)) }
    }

    /// The actions of plugins that are on; none has a key at the start (NAVIGATION 8).
    private var actions: [ShownPart] { app.plugins.actions.filter { words.isEmpty || WordMatch.matches(words, $0.title) } }

    var body: some View {
        let texts = app.texts
        VStack(alignment: .leading, spacing: Theme.Space.normal) {
            HStack {
                TextField(texts["set.keys.search"], text: $words, prompt: Text(verbatim: texts["set.keys.search"]).foregroundStyle(Color.theme.textDim))
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 10)
                    .frame(width: Theme.Size.searchField, height: Theme.Size.toolbarButton)
                    .background(Color.theme.control, in: .capsule)
                    .accessibilityLabel(texts["set.keys.search"])
                    .key("set.keys.search")
                Spacer()
                WButton("set.keys.reset", texts, isEnabled: !app.preferences.keys.isEmpty) { [app] in app.resetKeys() }
            }
            HStack {
                Line(texts["set.keys.action"], Theme.header, isDim: true).key("set.keys.action")
                Spacer()
                Line(texts["set.keys.key"], Theme.header, isDim: true).frame(width: Theme.Size.keyColumn, alignment: .leading).key("set.keys.key")
            }
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(commands, id: \.self) { row($0.rawValue, app.plainTitle($0), app.keys[$0]) }
                    ForEach(actions) { row($0.id, $0.title, app.keys[action: $0.id]) }
                }
            }
        }
        .padding(Theme.Space.large)
    }

    private func row(_ name: String, _ title: String, _ key: Shortcut?) -> some View {
        let texts = app.texts
        let isRecording = app.recording == name
        let shown = isRecording ? texts["set.keys.type"] : key?.symbols ?? texts["set.keys.none"]
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Line(title)
                Spacer()
                HStack(spacing: Theme.Space.small) {
                    WButton(
                        id: "settings:key:\(name)", name: title, state: shown, isOn: isRecording,
                        act: { [app] in app.record(name) }
                    ) { Text(verbatim: shown) }
                    if key != nil {
                        WButton(
                            id: "set.keys.remove:\(name)", name: texts["set.keys.remove.aria", ["action": title]],
                            look: .plain, act: { [app] in app.setKey(nil, of: name) }
                        ) { Symbol(icon: .close) }
                    }
                }
                .frame(width: Theme.Size.keyColumn, alignment: .leading)
            }
            if let refusal = app.keyRefusal, refusal.name == name {
                Line(texts[refusal.message]).fixedSize(horizontal: false, vertical: true).key(refusal.message.key)
            }
        }
        .padding(.vertical, 1)
    }
}

extension AppModel {
    /// The name of a command without what it is about now.
    func plainTitle(_ command: Command) -> String {
        switch command {
        case .undo: texts["cmd.undoNone"]
        case .eject: texts["cmd.eject", ["disk": ""]].trimmingCharacters(in: .whitespaces)
        case .openIn: texts["cmd.openIn", ["app": preferences.terminalApp]]
        default: texts[command.textKey]
        }
    }

    // MARK: Changing keys (US-12, US-14)

    /// `name` is the raw value of a command, or the key of an action of a plugin.
    func record(_ name: String) {
        keyRefusal = nil
        recording = recording == name ? nil : name
    }

    func stopRecording() {
        recording = nil
        keyRefusal = nil
    }

    /// The next key while a key is recorded. Esc leaves it as it was.
    func takeRecorded(_ event: NSEvent) {
        guard let name = recording, let key = Shortcut(event) else { return }
        recording = nil
        if key == Shortcut("esc") { return }
        guard let refusal = keys.refusal(of: key, for: name) else { return setKey(key, of: name) }
        let message =
            switch refusal {
            case .taken(let other): Message("set.keys.taken", ["key": key.symbols, "action": plainTitle(other)])
            case .takenBy(let id): Message("set.keys.taken", ["key": key.symbols, "action": plugins.actions.first { $0.id == id }?.title ?? id])
            case .ofMacOS: Message("set.keys.macos", ["key": key.symbols])
            case .letterAlone: Message("set.keys.letter")
            }
        keyRefusal = (name, message)
    }

    /// Only a key that differs from the first one is kept; an empty text means no key.
    func setKey(_ key: Shortcut?, of name: String) {
        keyRefusal = nil
        set("key:\(name)", key == Command(rawValue: name)?.defaultKey ? nil : .string(key?.text ?? ""))
    }

    func resetKeys() {
        stopRecording()
        let changed = preferences.keys.keys
        change(.settings) { document, _ in for name in changed { document.remove("key:\(name)") } }
    }
}
