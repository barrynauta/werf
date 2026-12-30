import AppKit
import SwiftUI
import WerfCore

/// The one bar over the panes (SC4). The field is there from the start of Werf, so that it opens
/// at once and no typed letter is lost.
final class BarView: NSView, NSTextFieldDelegate {
    private let app: AppModel
    private let field = NSTextField()
    private let lines: NSHostingView<BarLines>
    private var isShown = false

    init(_ app: AppModel) {
        self.app = app
        lines = NSHostingView(rootView: BarLines(app: app) { _ in })
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = Theme.Radius.oneBar
        layer?.borderWidth = 1
        shadow = NSShadow()
        layer?.shadowOpacity = 0.5
        layer?.shadowRadius = Theme.Size.shadow
        layer?.shadowOffset = CGSize(width: 0, height: -6)
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = Theme.oneBar
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.delegate = self
        field.setAccessibilityIdentifier("bar.field")
        field.setAccessibilityLabel(app.texts["one.field.aria"])
        lines.sizingOptions = []
        addSubview(field)
        addSubview(lines)
        isHidden = true
        lines.rootView = BarLines(app: app) { [weak self] height in
            guard let self, height != listHeight else { return }
            listHeight = height
            superview?.needsLayout = true
        }
        follow { [weak self] in self?.sync() }
        follow { [weak self] in self?.dress() }
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    private(set) var listHeight: CGFloat = 0
    /// So low that a filter with one note and one line leaves the first row of the list free.
    static let fieldHeight = Theme.Size.barField

    private func dress() {
        layer?.backgroundColor = Theme.window.cgColor
        layer?.borderColor = Theme.line.cgColor
        field.textColor = Theme.text
        let line = app.bar?.line
        field.setAccessibilityIdentifier(line == nil ? "bar.field" : "bar.input")
        field.setAccessibilityLabel(line.map { app.texts["plug.input.aria", ["name": $0.plugin]] } ?? app.texts["one.field.aria"])
        field.placeholderAttributedString = NSAttributedString(
            string: line.map { app.texts["plug.input.hint", ["label": $0.label]] } ?? app.texts["one.placeholder"], attributes: [.font: Theme.oneBar, .foregroundColor: Theme.textDim])
    }

    /// Shows what the model says, at once.
    func sync() {
        guard let bar = app.bar else {
            guard isShown else { return }
            isShown = false
            isHidden = true
            if field.currentEditor() != nil { window?.makeFirstResponder(nil) }
            return
        }
        if field.stringValue != bar.text {
            field.stringValue = bar.text
            field.currentEditor()?.selectedRange = NSRange(location: (bar.text as NSString).length, length: 0)
        }
        dress()
        if !isShown {
            isShown = true
            isHidden = false
            window?.makeFirstResponder(field)
            field.currentEditor()?.selectedRange = NSRange(location: (bar.text as NSString).length, length: 0)
            superview?.needsLayout = true
            needsDisplay = true
        }
        // The letters go into the field again when it is the one in hand.
        if bar.control == .field, field.currentEditor() == nil, window?.isKeyWindow == true { window?.makeFirstResponder(field) }
    }

    override func layout() {
        super.layout()
        field.frame = NSRect(x: 20, y: 9, width: bounds.width - 40, height: 24)
        lines.frame = NSRect(x: 0, y: Self.fieldHeight, width: bounds.width, height: max(bounds.height - Self.fieldHeight, 0))
    }

    override func draw(_ dirtyRect: NSRect) {
        #if WERF_TEST
        Probe.drawn(bar: true)
        #endif
    }

    func controlTextDidChange(_ notification: Notification) { app.bar?.text = field.stringValue }

    /// The keys that are not text. Answers whether the key was used.
    func take(_ event: NSEvent) -> Bool {
        guard let bar = app.bar, let key = Shortcut(event) else { return false }
        if (field.currentEditor() as? NSTextView)?.hasMarkedText() == true { return false }
        switch (key.key, key.modifiers) {
        case ("esc", _):
            if app.look != nil { app.closeLook() } else { app.closeBar() }
        case ("up", []): bar.move(-1)
        case ("down", []): bar.move(1)
        case ("tab", []): bar.nextControl()
        case ("tab", .shift): bar.nextControl(-1)
        case ("return", []) where bar.control == .field: bar.enter()
        case ("return", []), ("space", []):
            if bar.control == .field { return false }
            press(bar.control)
        default: return bar.control != .field && !key.modifiers.contains(.command)
        }
        return true
    }

    private func press(_ control: BarModel.Control) {
        guard let bar = app.bar else { return }
        switch control {
        case .field: break
        case .scope: bar.toggleScope()
        case .kind: BarMenus.kinds(app).open(at: NSPoint(x: bounds.width - 240, y: Self.fieldHeight + 34), in: self)
        case .date: BarMenus.dates(app).open(at: NSPoint(x: bounds.width - 120, y: Self.fieldHeight + 34), in: self)
        }
    }
}

extension BarModel {
    func toggleScope() { useWholeMac(search.folder != nil) }
}

enum BarMenus {
    static func kinds(_ app: AppModel) -> NSMenu {
        let menu = NSMenu()
        for kind in FileSearch.Kind.allCases {
            menu.add(app.texts[kind.textKey], kind.textKey) { app.bar?.set(kind) }.state = app.bar?.search.kind == kind ? .on : .off
        }
        return menu
    }

    static func dates(_ app: AppModel) -> NSMenu {
        let menu = NSMenu()
        for age in FileSearch.Age.allCases {
            menu.add(app.texts[age.textKey], age.textKey) { app.bar?.set(age) }.state = app.bar?.search.age == age ? .on : .off
        }
        return menu
    }
}

/// The lines, notes and results under the field.
struct BarLines: View {
    let app: AppModel
    let onHeight: (CGFloat) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let bar = app.bar {
                Rectangle().fill(Color.theme.line).frame(height: 1)
                if bar.results != nil { controls(bar) }
                ForEach(bar.notes, id: \.key) { note in
                    Line(app.texts[note], isDim: true)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, Theme.Space.large)
                        .padding(.vertical, 4)
                        .key(note.key)
                }
                list(bar)
            }
        }
        .padding(.bottom, Theme.Space.small)
        .fixedSize(horizontal: false, vertical: true)
        // A click beside a line stays in the bar; the list under it must not get it.
        .contentShape(.rect)
        .onTapGesture {}
        .onGeometryChange(for: CGFloat.self, of: \.size.height, action: onHeight)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func controls(_ bar: BarModel) -> some View {
        let texts = app.texts
        let isWhole = bar.search.folder == nil
        let scope = isWhole ? texts["one.scope.mac"] : texts["one.scope.folder", ["folder": app.name(of: bar.folder)]]
        return HStack(spacing: Theme.Space.normal) {
            WButton(id: "bar.scope", name: scope, state: scope, act: { bar.toggleScope() }) {
                HStack(spacing: Theme.Space.normal) {
                    segment(texts["one.scope.folder", ["folder": app.name(of: bar.folder)]], !isWhole)
                    segment(texts["one.scope.mac"], isWhole)
                }
            }
            Spacer()
            menu("bar.kind", "one.kind", bar.search.kind.textKey) { BarMenus.kinds($0) }
            menu("bar.date", "one.date", bar.search.age.textKey) { BarMenus.dates($0) }
        }
        .environment(\.hand, ["", "bar.scope", "bar.kind", "bar.date"][bar.control.rawValue])
        .padding(.horizontal, Theme.Space.edge)
        .padding(.vertical, 6)
    }

    private func segment(_ text: String, _ isOn: Bool) -> some View {
        Text(verbatim: text).lineLimit(1).fontWeight(isOn ? .bold : .regular).underline(isOn)
            .foregroundStyle(isOn ? Color.theme.accent : Color.theme.textDim)
    }

    private func menu(_ id: String, _ key: String, _ value: String, _ make: @escaping @MainActor @Sendable (AppModel) -> NSMenu) -> some View {
        let texts = app.texts
        return WButton(
            id: id, name: texts[key], state: texts[value],
            act: { [app] in
                guard let window = app.mainWindow, let view = window.contentView else { return }
                make(app).open(at: view.convert(window.mouseLocationOutsideOfEventStream, from: nil), in: view)
            }
        ) {
            HStack(spacing: Theme.Space.small) {
                Text(verbatim: "\(texts[key]): \(texts[value])").lineLimit(1)
                Image(systemName: "chevron.down").accessibilityHidden(true)
            }
        }
        .fixedSize()
    }

    private func list(_ bar: BarModel) -> some View {
        let height = CGFloat(bar.lines.count) * (bar.results == nil ? 30 : 42)
        return ScrollViewReader { reader in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(bar.lines.enumerated()), id: \.offset) { index, line in
                        row(bar, line, index)
                    }
                }
            }
            .frame(height: min(height, Theme.Size.barLines))
            .onChange(of: bar.hand) { _, hand in if let hand { reader.scrollTo(hand) } }
        }
    }

    private func row(_ bar: BarModel, _ line: BarModel.Line, _ index: Int) -> some View {
        let view = content(line)
        return HStack(spacing: Theme.Space.normal) {
            if let icon = view.icon { Symbol(icon: icon).foregroundStyle(Color.theme.textDim).frame(width: Theme.Size.iconPlace) }
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: Theme.Space.small) {
                    Line(view.title).lineLimit(1).truncationMode(.middle)
                    if view.isOnline {
                        Symbol(icon: .onlineOnly).foregroundStyle(Color.theme.textDim)
                            .accessibilityHidden(false)
                            .accessibilityLabel(app.texts["item.onlineOnly.aria"])
                            .key("onlineOnly")
                    }
                }
                if let detail = view.detail { Line(app.texts[detail], Theme.small, isDim: true).lineLimit(1).key(detail.key) }
            }
            Spacer(minLength: Theme.Space.normal)
            if let key = view.key { Line(key, isDim: true) }
        }
        .opacity(view.isOff ? Theme.Strength.disabled : 1)
        .padding(.horizontal, Theme.Space.edge)
        .frame(height: bar.results == nil ? 30 : 42)
        .background(bar.hand == index ? Color.theme.selection : .clear, in: .rect(cornerRadius: Theme.Radius.row))
        .padding(.horizontal, Theme.Space.normal)
        .contentShape(.rect)
        .onTapGesture { bar.run(line) }
        .help(view.reason ?? "")
        .accessibilityElement(children: .contain)
        .accessibilityLabel([view.title, view.reason].compactMap { $0 }.joined(separator: ", "))
        .accessibilityValue(view.key ?? "")
        .accessibilityAddTraits(bar.hand == index ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { bar.run(line) }
        .key(view.isHit ? "bar.result:\(index + 1)" : "bar.line:\(index + 1)")
        .id(index)
    }

    private struct Content {
        var title: String
        var icon: Theme.Icon?
        var key: String?
        var reason: String?
        var isOff = false
        var detail: Message?
        var isOnline = false
        var isHit = false
    }

    private func content(_ line: BarModel.Line) -> Content {
        let texts = app.texts
        switch line {
        case .starter(let key, let icon, let types): return Content(title: texts[key], icon: icon, key: types)
        case .find(let text): return Content(title: texts["one.findFor", ["text": text]], icon: .search)
        case .wholeMac: return Content(title: texts["one.searchMac"], icon: .search)
        case .workspace(let workspace): return Content(title: ItemName.visible(workspace.name), icon: .workspace, key: texts["one.go"])
        case .folder(let path, let title):
            // A folder with a name of its own also shows where it is.
            let place = path.absolute == title ? "" : "  \(ItemName.visible(path.absolute))"
            return Content(title: ItemName.visible(title) + place, icon: .folder, key: texts["one.go"])
        case .command(let command):
            let reason = command.reason.map { texts[$0] }
            return Content(title: command.title, icon: .command, key: command.key, reason: reason, isOff: command.isOff)
        case .hit(let hit):
            let folder = app.name(of: hit.path.parent)
            return Content(
                title: ItemName.visible(hit.path.name),
                detail: Message(hit.isInName ? "one.hitName" : "one.hitText", ["folder": folder]),
                isOnline: hit.isOnlineOnly, isHit: true)
        }
    }
}
