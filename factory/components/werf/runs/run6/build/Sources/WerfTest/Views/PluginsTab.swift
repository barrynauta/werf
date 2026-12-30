import AppKit
import SwiftUI
import WerfCore

/// The plugins with their state, and what the user decides about each (SCREENS 10.2).
struct PluginsTab: View {
    let app: AppModel

    var body: some View {
        let texts = app.texts
        let preferences = app.preferences
        Rows {
            VStack(alignment: .leading, spacing: Theme.Space.small) {
                GuardedCheck(title: texts["set.pluginsOn"], id: "settings:pluginsOn", isOn: app.claude.isOn(.pluginsOn)) {
                    app.setGuarded(.pluginsOn, $0)
                }
                Line(texts["set.pluginsOn.help"], isDim: true).fixedSize(horizontal: false, vertical: true).key("set.pluginsOn.help")
            }
            NumberSetting(
                app: app, name: "pluginMemoryMB", titleKey: "set.pluginMemory", unitKey: nil, value: preferences.pluginMemoryMB,
                range: Preferences.pluginMemoryRange)
            NumberSetting(
                app: app, name: "pluginDataMB", titleKey: "set.pluginData", unitKey: nil, value: preferences.pluginDataMB,
                range: Preferences.pluginDataRange)
            HStack(alignment: .firstTextBaseline, spacing: Theme.Space.normal) {
                Line(texts["set.pluginsFolder", ["folder": app.pluginsFolder]])
                    .fixedSize(horizontal: false, vertical: true).textSelection(.enabled).key("set.pluginsFolder")
                Spacer(minLength: Theme.Space.normal)
                WButton("set.pluginsShow", texts) { [app] in app.showPlugin(nil) }.fixedSize()
            }
            Rectangle().fill(Color.theme.line).frame(height: 1)
            if app.plugins.list.isEmpty { Line(texts["set.pluginsNone"], isDim: true).key("set.pluginsNone") }
            ForEach(app.plugins.list) { PluginRow(app: app, info: $0) }
        }
        .environment(\.hand, app.pluginHand)
        .accessibilityElement(children: .contain)
        .key("settings:plugins")
        .task { await app.readPlugins() }
    }
}

private struct PluginRow: View {
    let app: AppModel
    let info: PluginInfo

    private var id: String { "settings:plugin:\(info.id)" }
    private var name: String { ItemName.visible(info.name) }

    var body: some View {
        let texts = app.texts
        HStack(alignment: .top, spacing: Theme.Space.edge) {
            VStack(alignment: .leading, spacing: 2) {
                Line(name, Theme.bodyMedium).lineLimit(2).truncationMode(.middle).key("\(id):name")
                if let version = info.manifest?.pluginVersion {
                    Line(texts["plug.version", ["version": ItemName.visible(version)]], Theme.small, isDim: true).lineLimit(1).key("plug.version")
                }
            }
            .frame(width: Theme.Size.pluginName, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                if let manifest = info.manifest {
                    Line(texts["plug.adds", ["kinds": app.kinds(manifest)]]).fixedSize(horizontal: false, vertical: true).key("plug.adds")
                    let key = "plug.level.\(manifest.level.rawValue)"
                    Line(texts[key]).fixedSize(horizontal: false, vertical: true).key(key)
                }
                HStack(alignment: .firstTextBaseline, spacing: Theme.Space.small) {
                    Image(systemName: sign).foregroundStyle(isWarning ? Color.theme.accent : Color.theme.textDim).accessibilityHidden(true)
                    Line(state).fixedSize(horizontal: false, vertical: true).key("plug.state.\(info.state.rawValue)")
                }
            }
            Spacer(minLength: 0)
            HStack(spacing: Theme.Space.small) {
                ForEach(app.controls(of: info), id: \.self) { control($0) }
            }
            .fixedSize()
        }
        .padding(Theme.Space.normal)
        .background(Color.theme.control.opacity(0.4), in: .rect(cornerRadius: Theme.Radius.row))
        .outlined(app.pluginHand == id)
        .accessibilityElement(children: .contain)
        .accessibilityLabel([name, state].joined(separator: ", "))
        .key(id)
    }

    private var isWarning: Bool { [.waiting, .changed, .suspended, .broken, .noSandbox].contains(info.state) }

    /// A sign that goes with the words, never in place of them.
    private var sign: String {
        switch info.state {
        case .on: "checkmark.circle.fill"
        case .off: "circle"
        case .waiting: "questionmark.circle.fill"
        case .changed, .suspended: Theme.Icon.warning.rawValue
        case .broken, .noSandbox: "xmark.octagon.fill"
        }
    }

    private var state: String {
        let texts = app.texts
        let key = "plug.state.\(info.state.rawValue)"
        switch info.state {
        case .suspended: return texts[key, ["fault": info.suspendedBy.map { texts[app.faultText($0, nil)] } ?? ""]]
        case .broken: return texts[key, ["reason": info.broken.map { texts["plug.why.\($0.rawValue)"] } ?? ""]]
        default: return texts[key]
        }
    }

    @ViewBuilder private func control(_ one: PluginControl) -> some View {
        let texts = app.texts
        switch one {
        case .turn:
            PluginSwitch(name: texts["plug.switch.aria", ["name": name]], id: "\(id):switch", isOn: info.isOn) { [app, info] in
                app.switchPlugin(info.id, isOn: $0)
            }
        case .approve:
            WButton("plug.approve", texts, name: "\(texts["plug.approve"]) \(name)", id: "\(id):approve", look: .main) { [app, info] in
                app.approvePlugin(info.id)
            }
        case .more:
            WButton(id: "\(id):more", name: "\(name) …", look: .plain, act: { [app, info] in app.showPluginMenu(info) }) { Symbol(icon: .more) }
                .onGeometryChange(for: CGPoint.self) { space in
                    let frame = space.frame(in: .global)
                    return CGPoint(x: frame.minX, y: frame.maxY)
                } action: { [app, info] in app.plugins.menuPlaces[info.id] = $0 }
                // Who listens to the screen gets the two lines of the menu as buttons.
                .overlay {
                    HStack(spacing: 0) {
                        if info.approvedAt != nil {
                            spoken("plug.takeBack", "takeBack") { [app, info] in app.takeBackPlugin(info.id) }
                        }
                        spoken("plug.show", "show") { [app, info] in app.showPlugin(info.id) }
                    }
                    .allowsHitTesting(false)
                }
        }
    }

    private func spoken(_ key: String, _ part: String, _ act: @escaping @MainActor () -> Void) -> some View {
        Color.clear
            .accessibilityElement()
            .accessibilityLabel("\(app.texts[key]) \(name)")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, act)
            .key("\(id):\(part)")
    }
}

/// A switch that acts while its click is being handled, as `GuardedCheck` does.
private struct PluginSwitch: View {
    let name: String
    let id: String
    let isOn: Bool
    let set: (Bool) -> Void
    @Environment(\.hand) private var hand

    var body: some View {
        Toggle(isOn: .constant(isOn)) { EmptyView() }
            .toggleStyle(.switch).controlSize(.small).labelsHidden().allowsHitTesting(false).focusable(false)
            .frame(minHeight: Theme.Size.toolbarButton)
            // The switch of macOS keeps a click for itself, so the button lies over it.
            .overlay {
                Button {
                    set(!isOn)
                } label: {
                    Color.clear.contentShape(.rect)
                }
                .buttonStyle(.plain)
                .focusable(false)
            }
        .outlined(hand == id)
        .accessibilityRepresentation {
            Toggle(isOn: Binding { isOn } set: { set($0) }) { Text(verbatim: name) }.toggleStyle(.switch).labelsHidden().accessibilityLabel(name).key(id)
        }
    }
}

/// What stands at the right of a row.
enum PluginControl: String { case turn = "switch", approve, more }

extension PluginInfo {
    /// Whether its switch is on. A Mac without a sandbox changes nothing about the user's choice.
    var isOn: Bool { state == .on || state == .noSandbox && isWanted }
}

extension AppModel {
    var pluginsFolder: String { ItemName.visible(world.stateFolder.appending(path: PluginPlace.plugins).path) }

    /// The kinds, each once: "an action, a column".
    func kinds(_ manifest: PluginManifest) -> String {
        let all = manifest.kinds.map(\.kind)
        return PluginKind.allCases.filter(all.contains).map { texts["plug.kind.\($0.rawValue)"] }.joined(separator: ", ")
    }

    func controls(of info: PluginInfo) -> [PluginControl] {
        switch info.state {
        case .waiting, .changed: [.approve, .more]
        case .on, .off, .suspended: [.turn, .more]
        case .noSandbox: info.approvedAt == nil ? [.more] : [.turn, .more]
        case .broken: [.more]
        }
    }

    func showPluginMenu(_ info: PluginInfo) {
        guard let view = mainWindow?.settings?.contentView else { return }
        let menu = NSMenu()
        let id = "settings:plugin:\(info.id)"
        if info.approvedAt != nil { menu.add(texts["plug.takeBack"], "\(id):takeBack") { [weak self] in self?.takeBackPlugin(info.id) } }
        menu.add(texts["plug.show"], "\(id):show") { [weak self] in self?.showPlugin(info.id) }
        menu.open(at: plugins.menuPlaces[info.id] ?? NSPoint(x: view.bounds.midX, y: view.bounds.midY), in: view)
    }

    // MARK: The keyboard (NAVIGATION 8)

    /// The identifier of what has the keyboard in the tab.
    var pluginHand: String? {
        guard let info = plugins.row.flatMap(plugins.info) else { return nil }
        let id = "settings:plugin:\(info.id)"
        let all = controls(of: info)
        return plugins.control == 0 ? id : all.indices.contains(plugins.control - 1) ? "\(id):\(all[plugins.control - 1].rawValue)" : id
    }

    /// Keys while the tab is in front and no text is typed. Answers whether the key was used.
    func takeInPlugins(_ event: NSEvent) -> Bool {
        guard let key = Shortcut(event) else { return false }
        let list = plugins.list
        let index = list.firstIndex { $0.id == plugins.row }
        func move(_ distance: Int) -> Bool {
            guard !list.isEmpty else { return false }
            plugins.row = list[index.map { min(max($0 + distance, 0), list.count - 1) } ?? (distance > 0 ? 0 : list.count - 1)].id
            plugins.control = 0
            return true
        }
        switch key {
        case Shortcut("up"): return move(-1)
        case Shortcut("down"): return move(1)
        case Shortcut("esc"):
            mainWindow?.settings?.close()
            return true
        default: break
        }
        guard let index else { return false }
        let info = list[index]
        let all = controls(of: info)
        let control = plugins.control == 0 ? nil : all.indices.contains(plugins.control - 1) ? all[plugins.control - 1] : nil
        switch key {
        case Shortcut("tab"): plugins.control = (plugins.control + 1) % (all.count + 1)
        case Shortcut("tab", .shift): plugins.control = (plugins.control + all.count) % (all.count + 1)
        case Shortcut("space"), Shortcut("return"):
            let isReturn = key.key == "return"
            switch control {
            case nil where isReturn: if all.contains(.approve) { approvePlugin(info.id) }
            case nil: if all.contains(.turn) { switchPlugin(info.id, isOn: !info.isOn) }
            case .turn: switchPlugin(info.id, isOn: !info.isOn)
            case .approve: approvePlugin(info.id)
            case .more: showPluginMenu(info)
            }
        default: return false
        }
        return true
    }
}
