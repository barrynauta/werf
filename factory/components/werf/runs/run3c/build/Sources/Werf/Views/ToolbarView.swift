import SwiftUI
import WerfCore

/// The buttons at the top (SC1).
struct ToolbarView: View {
    let app: AppModel

    var body: some View {
        HStack(spacing: Theme.Space.normal) {
            button(.back, .back, id: "\(app.active.rawValue):back")
            button(.forward, .forward, id: "\(app.active.rawValue):forward")
            button(.quickLook, .quickLook, id: "toolbar:cmd.quickLook")
            toggle(.hiddenFiles, .hidden, "tool.hidden", app.window.showsHidden)
            Spacer(minLength: Theme.Space.small)
            field
            Spacer(minLength: Theme.Space.small)
            toggle(.sidebar, .sidebar, "tool.sidebar", app.window.showsSidebar)
            toggle(.placesRow, .places, "tool.places", app.window.showsPlaces)
            toggle(.lowerArea, .lowerArea, "tool.lower", app.lower.area.isShown)
            toggle(.secondPane, .secondPane, "tool.secondPane", app.window.showsSecondPane)
        }
        .padding(.leading, app.window.showsSidebar ? Theme.Space.edge : Theme.Size.lights)
        .padding(.trailing, Theme.Space.edge)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { Color.theme.window.gesture(WindowDragGesture()) }
        .overlay(alignment: .bottom) { Rectangle().fill(Color.theme.line).frame(height: 1) }
        .controls(app, .toolbar)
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
        .frame(minWidth: 180, maxWidth: 380)
    }
}
