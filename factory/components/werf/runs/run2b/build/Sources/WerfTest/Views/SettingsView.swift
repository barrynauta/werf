import SwiftUI
import WerfCore

/// How Werf works (SC9). Each change counts at once.
struct SettingsView: View {
    enum Tab: String, CaseIterable { case general, sidebar, lists, keys }
    let app: AppModel
    @State private var tab = Tab.general

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Theme.Space.normal) {
                ForEach(Tab.allCases, id: \.self) { one in
                    WButton("set.tab.\(one.rawValue)", app.texts, isOn: tab == one) {
                        app.stopRecording()
                        tab = one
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
            case .keys: KeysTab(app: app)
            }
        }
        .frame(width: 620, height: 520, alignment: .top)
        .background(Color.theme.window)
        .foregroundStyle(Color.theme.text)
        .tint(Color.theme.accent)
    }
}

/// A scroll area with one setting under the other.
private struct Rows<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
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

/// A number with its limits. What is out of range is refused, and the old value comes back.
private struct NumberSetting: View {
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
                    .frame(width: 70, height: 24)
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
        ["ghostItems": ghostItems, "movesDays": movesDays, "recentCount": recentCount][name]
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
                ForEach(SideSection.allCases, id: \.self) { section in
                    Check(
                        title: texts[section.textKey], id: "settings:sections:\(section.rawValue)",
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
        }
    }
}

private struct KeysTab: View {
    let app: AppModel
    @State private var words = ""

    /// The second key of an action stands on a row of its own.
    private var commands: [Command] {
        Command.allCases.filter { words.isEmpty || WordMatch.matches(words, app.plainTitle($0)) }
    }

    var body: some View {
        let texts = app.texts
        VStack(alignment: .leading, spacing: Theme.Space.normal) {
            HStack {
                TextField(texts["set.keys.search"], text: $words, prompt: Text(verbatim: texts["set.keys.search"]).foregroundStyle(Color.theme.textDim))
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 10)
                    .frame(width: 240, height: 28)
                    .background(Color.theme.control, in: .capsule)
                    .accessibilityLabel(texts["set.keys.search"])
                    .key("set.keys.search")
                Spacer()
                WButton("set.keys.reset", texts, isEnabled: !app.preferences.keys.isEmpty) { [app] in app.resetKeys() }
            }
            HStack {
                Line(texts["set.keys.action"], Theme.header, isDim: true).key("set.keys.action")
                Spacer()
                Line(texts["set.keys.key"], Theme.header, isDim: true).frame(width: 190, alignment: .leading).key("set.keys.key")
            }
            ScrollView {
                VStack(spacing: 2) { ForEach(commands, id: \.self) { row($0) } }
            }
        }
        .padding(20)
    }

    private func row(_ command: Command) -> some View {
        let texts = app.texts
        let title = app.plainTitle(command)
        let isRecording = app.recording == command
        let key = app.keys[command]
        let shown = isRecording ? texts["set.keys.type"] : key?.symbols ?? texts["set.keys.none"]
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Line(title)
                Spacer()
                HStack(spacing: Theme.Space.small) {
                    WButton(
                        id: "settings:key:\(command.rawValue)", name: title, state: shown, isOn: isRecording,
                        act: { [app] in app.record(command) }
                    ) { Text(verbatim: shown) }
                    if key != nil {
                        WButton(
                            id: "set.keys.remove:\(command.rawValue)", name: texts["set.keys.remove.aria", ["action": title]],
                            look: .plain, act: { [app] in app.setKey(nil, of: command) }
                        ) { Symbol(icon: .close) }
                    }
                }
                .frame(width: 190, alignment: .leading)
            }
            if let refusal = app.keyRefusal, refusal.command == command {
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
        default: texts[command.textKey]
        }
    }

    // MARK: Changing keys (US-12, US-14)

    func record(_ command: Command) {
        keyRefusal = nil
        recording = recording == command ? nil : command
    }

    func stopRecording() {
        recording = nil
        keyRefusal = nil
    }

    /// The next key while a key is recorded. Esc leaves it as it was.
    func takeRecorded(_ event: NSEvent) {
        guard let command = recording, let key = Shortcut(event) else { return }
        recording = nil
        if key == Shortcut("esc") { return }
        guard let refusal = keys.refusal(of: key, for: command) else { return setKey(key, of: command) }
        let message =
            switch refusal {
            case .taken(let other): Message("set.keys.taken", ["key": key.symbols, "action": plainTitle(other)])
            case .ofMacOS: Message("set.keys.macos", ["key": key.symbols])
            case .letterAlone: Message("set.keys.letter")
            }
        keyRefusal = (command, message)
    }

    /// Only a key that differs from the first one is kept; an empty text means no key.
    func setKey(_ key: Shortcut?, of command: Command) {
        keyRefusal = nil
        set("key:\(command.rawValue)", key == command.defaultKey ? nil : .string(key?.text ?? ""))
    }

    func resetKeys() {
        stopRecording()
        let changed = preferences.keys.keys
        change(.settings) { document, _ in for name in changed { document.remove("key:\(name)") } }
    }
}
