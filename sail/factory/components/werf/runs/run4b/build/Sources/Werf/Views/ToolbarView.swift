import SwiftUI
import WerfCore

/// The buttons at the top (SC1).
struct ToolbarView: View {
    let app: AppModel

    var body: some View {
        let width = app.window.size.width
        let view = app.tab.view
        HStack(spacing: width < Theme.Size.narrowWindow ? Theme.Space.small : Theme.Space.normal) {
            button(.back, .back, id: "\(app.active.rawValue):back")
            button(.forward, .forward, id: "\(app.active.rawValue):forward")
            views(view)
            if width >= Theme.Size.narrowerWindow { arrange }
            if view == .icons, width >= Theme.Size.narrowWindow { IconSize(app: app, id: "\(app.active.rawValue):iconSize") }
            button(.quickLook, .quickLook, id: "toolbar:cmd.quickLook")
            toggle(.hiddenFiles, .hidden, "tool.hidden", app.window.showsHidden)
            Spacer(minLength: Theme.Space.small)
            field
            Spacer(minLength: Theme.Space.small)
            toggle(.sidebar, .sidebar, "tool.sidebar", app.window.showsSidebar)
            toggle(.placesRow, .places, "tool.places", app.window.showsPlaces)
            toggle(.lowerArea, .lowerArea, "tool.lower", app.lower.area.isShown)
            toggle(.secondPane, .secondPane, "tool.secondPane", app.window.showsSecondPane)
            toggle(.previewArea, .preview, "tool.preview", app.window.showsPreview)
        }
        .padding(.leading, app.window.showsSidebar ? Theme.Space.edge : Theme.Size.lights)
        .padding(.trailing, Theme.Space.edge)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { Color.theme.window.gesture(WindowDragGesture()) }
        .overlay(alignment: .bottom) { Rectangle().fill(Color.theme.line).frame(height: 1) }
        .controls(app, .toolbar)
    }

    /// The three views of the active pane, as one control.
    private func views(_ shown: PaneViewKind) -> some View {
        let all: [(PaneViewKind, Command, Theme.Icon)] = [
            (.icons, .viewIcons, .icons), (.list, .viewList, .list), (.columns, .viewColumns, .columns),
        ]
        return HStack(spacing: 0) {
            ForEach(all, id: \.0) { kind, command, icon in
                let name = app.title(command)
                WButton(
                    id: "\(app.active.rawValue):view:\(kind.rawValue)", name: name, state: app.texts[shown == kind ? "state.on" : "state.off"],
                    isOn: shown == kind, help: help(name, command), look: .plain, act: { [app] in app.run(command) }
                ) { Symbol(icon: icon) }
            }
        }
        .background(Color.theme.control, in: .capsule)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(app.texts["tool.view.aria"])
        .key("toolbar:tool.view")
    }

    private var arrange: some View {
        let obstacle = app.obstacle(.arrangeBy)
        let name = app.texts["tool.arrange.aria"]
        return WButton(
            id: "\(app.active.rawValue):arrange", name: name, state: app.texts["arrange.\(app.tab.group.rawValue)"], isOn: app.tab.group != .none && obstacle == nil,
            isEnabled: obstacle == nil, help: obstacle.map { app.texts[$0] } ?? name, look: .plain,
            act: { [app] in
                guard let window = app.mainWindow, let view = window.contentView else { return }
                Menus.arrange(app).open(at: view.convert(window.mouseLocationOutsideOfEventStream, from: nil), in: view)
            }
        ) { Symbol(icon: .arrange) }
    }

    /// The name, and the key behind it.
    private func help(_ name: String, _ command: Command) -> String {
        app.keys[command].map { "\(name) \($0.symbols)" } ?? name
    }

    private func button(_ command: Command, _ icon: Theme.Icon, id: String) -> some View {
        let obstacle = app.obstacle(command)
        let name = app.title(command)
        return WButton(
            id: id, name: name, isEnabled: obstacle == nil, help: obstacle.map { app.texts[$0] } ?? help(name, command),
            look: .plain, act: { [app] in app.run(command) }
        ) { Symbol(icon: icon) }
    }

    private func toggle(_ command: Command, _ icon: Theme.Icon, _ key: String, _ isOn: Bool) -> some View {
        let name = app.texts["\(key).aria"]
        return WButton(
            id: "toolbar:\(key)", name: name, state: app.texts[isOn ? "state.on" : "state.off"], isOn: isOn,
            help: help(name, command), act: { [app] in app.run(command) }
        ) { Symbol(icon: icon) }
    }

    private var field: some View {
        WButton(
            id: "bar.openField", name: app.texts["bar.openField.aria"], help: help(app.title(.oneBar), .oneBar),
            act: { [app] in app.openBar() }
        ) {
            HStack {
                Symbol(icon: .search)
                Text(verbatim: app.texts["bar.openField"]).lineLimit(1)
                Spacer(minLength: Theme.Space.small)
                if let key = app.keys[.oneBar] { Text(verbatim: key.symbols) }
            }
            .foregroundStyle(Color.theme.textDim)
        }
        .frame(minWidth: Theme.Size.slider, maxWidth: Theme.Size.toolbarSearch)
    }
}

/// How large the icons are (US-29).
private struct IconSize: View {
    let app: AppModel
    let id: String

    var body: some View {
        let range = Preferences.iconSizeRange
        let name = app.texts["tool.iconSize.aria"]
        Slider(
            value: Binding { Double(app.preferences.iconSize) } set: { app.setIconSize(Int($0.rounded())) },
            in: Double(range.lowerBound)...Double(range.upperBound)
        )
        .controlSize(.small)
        .labelsHidden()
        .focusable(false)
        .frame(width: Theme.Size.slider)
        .help(name)
        .accessibilityLabel(name)
        .key(id)
    }
}
