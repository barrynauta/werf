import SwiftUI
import WerfCore

/// The controls of an area in their order, for the keyboard.
nonisolated struct ControlsKey: PreferenceKey {
    static let defaultValue: [ControlRef] = []
    static func reduce(value: inout [ControlRef], nextValue: () -> [ControlRef]) { value += nextValue() }
}

extension EnvironmentValues {
    /// The control that has the keyboard.
    @Entry var hand: String?
}

/// Tells the model which controls an area has, and the controls which one is in hand.
private struct AreaControls: ViewModifier {
    let app: AppModel
    /// Nothing while another part of the window is that area.
    let area: Area?

    func body(content: Content) -> some View {
        let all = area.flatMap { app.controls[$0] } ?? []
        let isHere = app.area == area && (app.showsHand || area == .panel)
        content
            .environment(\.hand, isHere && all.indices.contains(app.hand) ? all[app.hand].id : nil)
            .onPreferenceChange(ControlsKey.self) { [app, area] controls in
                MainActor.assumeIsolated {
                    guard let area else { return }
                    app.controls[area] = controls
                    if app.area == area { app.hand = min(app.hand, max(controls.count - 1, 0)) }
                }
            }
    }
}

extension View {
    func controls(_ app: AppModel, _ area: Area?) -> some View { modifier(AreaControls(app: app, area: area)) }

    /// The yellow outline of what has the keyboard (P7).
    func outlined(_ isInHand: Bool, radius: CGFloat = Theme.Radius.row) -> some View {
        overlay {
            if isInHand {
                RoundedRectangle(cornerRadius: radius).strokeBorder(Color.theme.accent, lineWidth: Theme.Outline.focus)
            }
        }
    }

    /// Lets the test build find this text to measure its contrast. Grey controls do not count.
    @ViewBuilder func measured(_ color: NSColor, _ words: String?) -> some View {
        #if WERF_TEST
        if let words { background(InkMark(color: color, words: words).accessibilityHidden(true)) } else { self }
        #else
        self
        #endif
    }

    /// A text with its key as its name.
    func key(_ id: String) -> some View { accessibilityIdentifier(id) }
}

/// A button of Werf: a symbol, a text or both, that the keyboard reaches too.
struct WButton<Label: View>: View {
    enum Look { case plain, pill, main }
    let id: String
    let name: String
    var state: String?
    var isOn = false
    var isEnabled = true
    var help: String?
    var look = Look.pill
    let act: @MainActor @Sendable () -> Void
    @ViewBuilder var label: Label
    @Environment(\.hand) private var hand
    @State private var isUnderPointer = false

    /// Grey on yellow cannot be read, so a main button that does nothing yet is not yellow.
    private var isYellow: Bool { look == .main && isEnabled || isOn }

    private var back: Color {
        if isYellow { return Color.theme.accent }
        return look != .plain ? Color.theme.control : .clear
    }

    var body: some View {
        Button(action: act) {
            label
                .font(Font(Theme.body as CTFont))
                .foregroundStyle(isYellow ? Color.theme.onAccent : Color.theme.text)
                .measured(isYellow ? Theme.onAccent : Theme.text, isEnabled ? name : nil)
                .padding(.horizontal, Theme.Space.normal)
                .frame(minWidth: Theme.Size.toolbarButton, minHeight: Theme.Size.toolbarButton)
                .background(back, in: .capsule)
                .overlay { if isUnderPointer && isEnabled { Capsule().fill(Color(nsColor: Theme.hover)) } }
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .opacity(isEnabled ? 1 : Theme.Strength.disabled)
        .outlined(hand == id, radius: Theme.Size.toolbarButton / 2)
        .onHover { isUnderPointer = $0 }
        .help(help ?? name)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue(state ?? "")
        .accessibilityHint(help.flatMap { $0 == name ? nil : $0 } ?? "")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default) { if isEnabled { act() } }
        .accessibilityIdentifier(id)
        .disabled(!isEnabled)
        .preference(key: ControlsKey.self, value: [ControlRef(id: id, isEnabled: isEnabled, press: act)])
    }
}

extension WButton where Label == Text {
    /// A button with a text from `texts.json`; the key is its identifier.
    init(
        _ key: String, _ texts: Texts, name: String? = nil, id: String? = nil, look: Look = .pill, isOn: Bool = false,
        isEnabled: Bool = true, help: String? = nil, act: @escaping @MainActor @Sendable () -> Void
    ) {
        let text = texts[key]
        self.init(
            id: id ?? key, name: name ?? text, isOn: isOn, isEnabled: isEnabled, help: help, look: look, act: act,
            label: { Text(verbatim: text) })
    }
}

/// A symbol of the theme.
struct Symbol: View {
    let icon: Theme.Icon
    var body: some View { Image(systemName: icon.rawValue).accessibilityHidden(true) }
}

/// A text line of Werf. File names in it are never read as markup.
struct Line: View {
    let text: String
    var font = Theme.body
    var isDim = false
    init(_ text: String, _ font: NSFont = Theme.body, isDim: Bool = false) {
        self.text = text
        self.font = font
        self.isDim = isDim
    }
    var body: some View {
        Text(verbatim: text)
            .font(Font(font as CTFont))
            .foregroundStyle(isDim ? Color.theme.textDim : Color.theme.text)
            .measured(isDim ? Theme.textDim : Theme.text, text)
    }
}
