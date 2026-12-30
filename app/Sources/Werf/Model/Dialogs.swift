import AppKit
import WerfCore

/// A question before something that cannot be undone (P3).
struct Question {
    var title: String
    var titleKey = "empty.title"
    var lines: [(key: String, text: String)]
    /// The text key of the button that does it.
    var go: String
    var picture: String?
    /// Lines that hold commands need more room.
    var isWide = false
    var isDestructive = true
    /// Why a yes that no key or click gave does not count (6.5). The question then stays open.
    var refusal: String?
}

/// A question that is answered with a line of text, or two (D12, D13).
struct TextQuestion {
    struct Field {
        /// The key of its label, and its identifier.
        var key: String
        var start = ""
    }
    /// The key of the command that asks.
    var title: String
    var fields: [Field]
    var go: String
    /// Why these texts cannot be used.
    var check: ([String]) -> Message?
}

/// Looks at the press of a button before the alert closes, for afterwards nobody can tell who pressed.
final class PressCheck: NSObject {
    private let old: (target: AnyObject?, action: Selector?)
    private let mayPress: () -> Bool

    init(_ button: NSButton, _ mayPress: @escaping () -> Bool) {
        old = (button.target, button.action)
        self.mayPress = mayPress
        super.init()
        button.target = self
        button.action = #selector(press)
    }

    @objc private func press(_ button: NSButton) {
        if mayPress(), let action = old.action { NSApp.sendAction(action, to: old.target, from: button) }
    }
}

/// An alert that waits for an answer, with the buttons that the keys press.
struct OpenAlert {
    var alert: NSAlert
    var enter: NSButton
    var escape: NSButton
    var danger: NSButton?
    var isAboutQuitting = false
    var titleKey: String
    var bodyKey = ""
    var check: PressCheck?
}

extension AppModel {
    /// Enter and Esc press Cancel; only Cmd-Backspace or a click does it (P3).
    func ask(_ question: Question, then act: @escaping () -> Void) {
        let alert = alert(question.title, question.lines, isWide: question.isWide)
        if let picture = question.picture.flatMap(Theme.picture) {
            picture.size = NSSize(width: Theme.Size.duck * picture.size.width / picture.size.height, height: Theme.Size.duck)
            picture.accessibilityDescription = ""
            alert.icon = picture
        }
        let cancel = alert.addButton(withTitle: texts["common.cancel"])
        cancel.setAccessibilityIdentifier("common.cancel")
        let go = alert.addButton(withTitle: texts[question.go])
        go.setAccessibilityIdentifier(question.go)
        go.hasDestructiveAction = question.isDestructive
        var open = OpenAlert(
            alert: alert, enter: cancel, escape: cancel, danger: go, titleKey: question.titleKey, bodyKey: question.lines.first?.key ?? "")
        if let refusal = question.refusal { open.check = PressCheck(go) { [weak self] in self?.isRealPress(refusal, .accessRefused) == true } }
        show(open) { if $0 == .alertSecondButtonReturn { act() } }
    }

    /// Enter takes the text over, and the question stays open while it cannot be used.
    func ask(_ question: TextQuestion, then act: @escaping ([String]) -> Void) {
        let title = texts[question.title].replacing("…", with: "")
        let alert = alert(title, [(question.title, "")])
        let go = alert.addButton(withTitle: texts[question.go])
        go.setAccessibilityIdentifier(question.go)
        let cancel = alert.addButton(withTitle: texts["common.cancel"])
        cancel.setAccessibilityIdentifier("common.cancel")
        let form = TextForm(question.fields.map { (texts[$0.key], $0.key, $0.start) })
        alert.accessoryView = form.view
        var open = OpenAlert(alert: alert, enter: go, escape: cancel, titleKey: "dialog.title")
        open.check = PressCheck(go) { [weak self] in
            guard let self else { return false }
            let problem = question.check(form.texts)
            form.show(problem.map { (self.texts[$0], $0.key) })
            return problem == nil
        }
        show(open) { if $0 == .alertFirstButtonReturn { act(form.texts) } }
        form.start(in: alert.window)
    }

    private func alert(_ title: String, _ lines: [(key: String, text: String)], isWide: Bool = false) -> NSAlert {
        let alert = NSAlert()
        alert.messageText = title
        if lines.count == 1 {
            alert.informativeText = lines[0].text
        } else {
            alert.accessoryView = Self.column(lines, width: isWide ? 460 : 260)
        }
        alert.window.setAccessibilityIdentifier("dialog")
        alert.window.appearance = Theme.appearance
        return alert
    }

    /// More lines than one each stand alone, so that VoiceOver reads them one by one.
    private static func column(_ lines: [(key: String, text: String)], width: CGFloat) -> NSView {
        let labels = lines.map { line in
            let label = NSTextField(wrappingLabelWithString: line.text)
            let isCode = line.key.hasPrefix("dialog:")
            label.font = isCode ? Theme.code : Theme.small
            label.alignment = isCode ? .left : .center
            label.isSelectable = false
            label.preferredMaxLayoutWidth = width
            label.setAccessibilityIdentifier(line.key)
            return label
        }
        let stack = NSStackView(views: labels)
        stack.orientation = .vertical
        stack.spacing = Theme.Space.normal
        stack.setFrameSize(NSSize(width: width, height: stack.fittingSize.height))
        return stack
    }

    private func show(_ open: OpenAlert, over settings: NSWindow? = nil, then answer: @escaping (NSApplication.ModalResponse) -> Void) {
        endAlert()
        openAlert = open
        guard let mainWindow else { return }
        if let settings { settings.makeKeyAndOrderFront(nil) } else { mainWindow.show() }
        // The keys come through the window, so the alert must not have its own.
        for button in open.alert.buttons { button.keyEquivalent = "" }
        open.enter.keyEquivalent = "\r"
        name(open)
        open.alert.beginSheetModal(for: settings ?? mainWindow) { [weak self] response in
            self?.openAlert = nil
            self?.checks = nil
            if response != .cancel { answer(response) }
        }
    }

    private func endAlert() {
        guard let old = openAlert?.alert.window else { return }
        (old.sheetParent ?? mainWindow)?.endSheet(old, returnCode: .cancel)
    }

    /// D18: what a plugin adds and may do, before it may start. Enter and Esc press Cancel, for a yes gives
    /// it more than it had (P3).
    func showApproval(_ info: PluginInfo) {
        guard let manifest = info.manifest, let settings = mainWindow?.settings else { return }
        let alert = alert(texts["plug.ok.title", ["name": ItemName.visible(info.name)]], [("plug.ok.title", "")])
        alert.window.setAccessibilityIdentifier("dialog:approve")
        let go = alert.addButton(withTitle: texts["plug.ok.go"])
        go.setAccessibilityIdentifier("plug.ok.go")
        let cancel = alert.addButton(withTitle: texts["common.cancel"])
        cancel.setAccessibilityIdentifier("common.cancel")
        alert.accessoryView = ApprovalText(self, info, manifest)
        var open = OpenAlert(alert: alert, enter: cancel, escape: cancel, titleKey: "plug.ok.title")
        open.check = PressCheck(go) { [weak self] in self?.isRealPress("plug.ok.notReal", .accessRefused) == true }
        show(open, over: settings) { [weak self] in if $0 == .alertFirstButtonReturn { self?.approve(info) } }
        checks = ButtonKeys([cancel, go])
    }

    /// The texts of an alert get their keys, so that a screen reader's test can find them.
    private func name(_ open: OpenAlert) {
        let alert = open.alert
        alert.layout()
        func visit(_ view: NSView) {
            if let field = view as? NSTextField, !field.isEditable {
                if field.stringValue == alert.messageText { field.setAccessibilityIdentifier(open.titleKey) }
                if !alert.informativeText.isEmpty, field.stringValue == alert.informativeText { field.setAccessibilityIdentifier(open.bodyKey) }
            }
            for part in view.subviews { visit(part) }
        }
        if let content = alert.window.contentView { visit(content) }
    }

    /// Keys while an alert is open.
    func takeInAlert(_ event: NSEvent) -> Bool {
        guard let open = openAlert, let key = Shortcut(event) else { return false }
        if let checks, checks.take(key) { return true }
        switch key {
        case Shortcut("return"): open.enter.performClick(nil)
        case Shortcut("esc"): open.escape.performClick(nil)
        case Shortcut("delete", .command): open.danger?.performClick(nil)
        default: return false
        }
        return true
    }

    /// D10: what Claude put on the boat is named first, and the user leaves out what must stay. Enter
    /// goes on, for the user has just seen the list.
    func askAboutClaude(_ items: [BoatItem], count: Int, _ goKey: String, then act: @escaping ([ItemPath]) -> Void) {
        let titleKey = texts.key("boat.check.title", count)
        let alert = alert(texts[titleKey, ["n": texts.number(count)]], [("boat.check.body", texts["boat.check.body"])])
        let go = alert.addButton(withTitle: texts[goKey, ["n": texts.number(items.count)]])
        go.setAccessibilityIdentifier(goKey)
        let cancel = alert.addButton(withTitle: texts["common.cancel"])
        cancel.setAccessibilityIdentifier("common.cancel")
        let list = CheckList(items, mark: texts["boat.byClaude"]) { [weak self] ticked in
            guard let self else { return }
            go.title = texts[goKey, ["n": texts.number(ticked)]]
            go.isEnabled = ticked > 0
        }
        alert.accessoryView = list.view
        show(
            OpenAlert(alert: alert, enter: go, escape: cancel, titleKey: titleKey, bodyKey: "boat.check.body")
        ) { if $0 == .alertFirstButtonReturn, !list.ticked.isEmpty { act(list.ticked) } }
        checks = list
    }

    /// D16: which of two folders is right. Enter shows the plan, which changes nothing yet.
    func askDirection(_ names: (left: String, right: String), toRight: Bool, then act: @escaping (Bool) -> Void) {
        let alert = alert(texts["sync.title"], [("sync.body", texts["sync.body"])])
        let go = alert.addButton(withTitle: texts["sync.show"])
        go.setAccessibilityIdentifier("sync.show")
        let cancel = alert.addButton(withTitle: texts["common.cancel"])
        cancel.setAccessibilityIdentifier("common.cancel")
        let values = ["left": names.left, "right": names.right]
        let directions = Directions([("sync.toRight", texts["sync.toRight", values]), ("sync.toLeft", texts["sync.toLeft", values])], first: toRight ? 0 : 1)
        alert.accessoryView = directions.view
        show(OpenAlert(alert: alert, enter: go, escape: cancel, titleKey: "sync.title", bodyKey: "sync.body")) {
            if $0 == .alertFirstButtonReturn { act(directions.chosen == 0) }
        }
        checks = directions
    }

    // MARK: Quitting (6.11, D8)

    /// The tabs in which something would stop, as it is now.
    var runningTabs: [TermTab] {
        for tab in lower.tabs { refreshProgram(tab) }
        return lower.tabs.filter { $0.program != nil || running(in: $0) != nil }
    }

    enum QuitAnswer { case now, later }

    /// The user, or macOS, wants Werf to end. Without work it ends; else one question comes first.
    func quit() -> QuitAnswer {
        if runs.isEmpty, runningTabs.isEmpty { return .now }
        askToQuit(isFull: false)
        return .later
    }

    func askToQuit(isFull: Bool) {
        if openAlert?.isAboutQuitting == true { return }
        let transfers = runs.filter { !$0.isEmptying }
        let isEmptying = transfers.count < runs.count
        let programs = runningTabs
        let titleKey = !programs.isEmpty ? "quit.titleRunning" : transfers.isEmpty && isEmptying ? "quit.titleEmptying" : transfers.allSatisfy(\.isMove) ? "quit.titleMove" : "quit.title"
        var lines = runs.map { run in
            let key = run.isEmptying ? "quit.bodyEmptying" : "quit.body"
            return (key: key,
             text: texts[key, ["what": run.what, "folder": run.folder, "done": texts.number(run.done), "n": texts.number(run.total)]])
        }
        if let disk = runs.compactMap(\.fullDisk).first {
            lines.append(("quit.full", texts["quit.full", ["disk": disk]]))
        }
        for tab in programs {
            let folder = name(of: tab.folder)
            if let program = tab.program {
                lines.append(("quit.program", texts["quit.program", ["program": program, "tab": folder]]))
            } else {
                let key = running(in: tab) == .asks ? "quit.sessionAsks" : "quit.session"
                lines.append((key, texts[key, ["session": name(of: tab), "folder": folder]]))
            }
        }
        if !transfers.isEmpty { lines.append(("quit.explain", texts["quit.explain"])) }
        if isEmptying { lines.append(("quit.explainEmptying", texts["quit.explainEmptying"])) }
        if !programs.isEmpty {
            lines.append(("quit.explainPrograms", texts["quit.explainPrograms"]))
            if !runs.isEmpty { lines.append(("quit.explainAfter", texts["quit.explainAfter"])) }
        }
        let alert = alert(texts[titleKey], lines)
        // Without work to finish there is nothing to wait for, and Enter is Cancel (7.5).
        let keys = (runs.isEmpty ? [] : ["quit.finish"]) + ["quit.now", "common.cancel"]
        let buttons = keys.map { key in
            let button = alert.addButton(withTitle: texts[key])
            button.setAccessibilityIdentifier(key)
            return button
        }
        let open = OpenAlert(alert: alert, enter: runs.isEmpty ? buttons[1] : buttons[0], escape: buttons.last!, danger: buttons[keys.count - 2], isAboutQuitting: true, titleKey: titleKey)
        show(open) { [weak self] answer in
            guard let self else { return }
            let index = answer.rawValue - NSApplication.ModalResponse.alertFirstButtonReturn.rawValue
            switch keys.indices.contains(index) ? keys[index] : "" {
            case "quit.finish":
                isFinishing = true
                panel = .queue
                Task {
                    await self.queue.close()
                    await self.checkQuit()
                }
            case "quit.now":
                isFinishing = true
                Task {
                    await self.queue.cancelAll()
                    await self.checkQuit()
                }
            default:
                isFinishing = false
                Task { await self.queue.reopen() }
                onQuitCancelled()
            }
        }
    }

    /// Ends Werf when it was asked to, and nothing runs any more.
    func checkQuit() async {
        guard isFinishing, runs.isEmpty, await queue.isEmpty else { return }
        endAlert()
        onQuit()
    }

    /// The last work before the end: everything is saved and no journal stays.
    func prepareEnd() async {
        if let delivery = ghosts?.note.delivery { await end(delivery) }
        let hasPlans = claude.plans.contains { $0.state == .waiting }
        cancelPlans()
        closeGhosts()
        for tab in frontTabs { leave(tab) }
        saveWindow()
        saveAll()
        isEnding = true
        emptyPreviews()
        await hangUp(lower.tabs).value
        // The sessions that waited hear it before the socket goes.
        if hasPlans { try? await Task.sleep(for: .milliseconds(200)) }
        linkDesk?.close()
        await endPlugins()
        if let recorder { await offMain { recorder.close() } }
        try? await queue.removeJournals()
        write(LogLine(time: now, kind: "quit", result: .done))
        log.finish()
    }
}

/// The part of a dialog that takes keys of its own.
protocol AlertKeys: AnyObject { func take(_ key: Shortcut) -> Bool }

/// Tab goes through the buttons, and Space presses the one that has the keyboard.
final class ButtonKeys: AlertKeys {
    private let buttons: [NSButton]
    private var hand: Int?

    init(_ buttons: [NSButton]) { self.buttons = buttons }

    func take(_ key: Shortcut) -> Bool {
        switch key {
        case Shortcut("tab"): go(hand.map { ($0 + 1) % buttons.count } ?? 0)
        case Shortcut("tab", .shift): go(hand.map { ($0 + buttons.count - 1) % buttons.count } ?? buttons.count - 1)
        case Shortcut("space"): if let hand { buttons[hand].performClick(nil) }
        default: return false
        }
        return true
    }

    private func go(_ index: Int) {
        hand = index
        for (number, button) in buttons.enumerated() {
            button.wantsLayer = true
            button.layer?.cornerRadius = Theme.Radius.row
            button.layer?.borderWidth = number == index ? Theme.Outline.focus : 0
            button.layer?.borderColor = Theme.accent.cgColor
            button.setAccessibilityFocused(number == index)
        }
    }
}

/// The lines of D18. The level stands in a box of its own, larger than the rest (SCREENS 10.3).
private final class ApprovalText: NSStackView {
    private static let width: CGFloat = 420

    init(_ app: AppModel, _ info: PluginInfo, _ manifest: PluginManifest) {
        super.init(frame: .zero)
        let texts = app.texts
        orientation = .vertical
        alignment = .leading
        spacing = Theme.Space.edge
        let parts = manifest.kinds.map { entry in
            let about = entry.kind == .preview ? entry.types.map { ".\($0)" }.joined(separator: " ") : ItemName.visible(entry.title)
            return "\(texts["plug.kind.\(entry.kind.rawValue)"]) (\(about))"
        }
        addArrangedSubview(Self.label("plug.ok.adds", texts["plug.ok.adds", ["kinds": parts.joined(separator: ", ")]]))
        var level: [(String, String)] = []
        if manifest.level == .contained {
            level.append(("plug.ok.contained", texts["plug.ok.contained"]))
            // Its box is open for all of that folder, so the user sees which one, by its real path (D43).
            let runtime = info.files?.runtimeFolder ?? manifest.runtime?.folder
            let contents = runtime == nil ? "plug.ok.contents" : "plug.ok.contentsToo"
            if manifest.contents { level.append((contents, texts[contents])) }
            if let runtime { level.append(("plug.ok.runtime", texts["plug.ok.runtime", ["folder": "\n" + ItemName.visible(runtime)]])) }
        } else {
            level.append(("plug.ok.open", texts["plug.ok.open"]))
            let folders = (info.files?.writes ?? manifest.writes).map { "\n" + ItemName.visible($0) }.joined()
            level.append(folders.isEmpty ? ("plug.ok.writesNone", texts["plug.ok.writesNone"]) : ("plug.ok.writes", texts["plug.ok.writes", ["folders": folders]]))
        }
        addArrangedSubview(Self.box(level))
        if manifest.level == .open || manifest.contents { addArrangedSubview(Self.label("plug.ok.protected", texts["plug.ok.protected"])) }
        if !manifest.about.isEmpty { addArrangedSubview(Self.label("plug.ok.its", texts["plug.ok.its", ["about": ItemName.visible(manifest.about)]])) }
        let folder = info.files?.folder ?? "\(app.pluginsFolder)/\(info.id)"
        addArrangedSubview(
            Self.label("plug.ok.from", texts["plug.ok.from", ["version": ItemName.visible(manifest.pluginVersion), "folder": ItemName.visible(folder)]]))
        addArrangedSubview(Self.label("plug.ok.once", texts["plug.ok.once"]))
        setFrameSize(NSSize(width: Self.width, height: fittingSize.height))
    }

    required init?(coder: NSCoder) { nil }

    private static func label(_ key: String, _ text: String, _ font: NSFont = Theme.body, width: CGFloat = width) -> NSTextField {
        let label = NSTextField(wrappingLabelWithString: text)
        label.font = font
        label.isSelectable = false
        label.preferredMaxLayoutWidth = width
        label.setAccessibilityIdentifier(key)
        return label
    }

    private static func box(_ lines: [(String, String)]) -> NSView {
        let inside = width - 2 * Theme.Space.edge
        let stack = NSStackView(views: lines.map { label($0.0, $0.1, Theme.large, width: inside) })
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = Theme.Space.normal
        stack.edgeInsets = NSEdgeInsets(top: Theme.Space.edge, left: Theme.Space.edge, bottom: Theme.Space.edge, right: Theme.Space.edge)
        stack.wantsLayer = true
        stack.layer?.cornerRadius = Theme.Radius.row
        stack.layer?.borderWidth = Theme.Outline.focus
        stack.layer?.borderColor = Theme.accent.cgColor
        stack.widthAnchor.constraint(equalToConstant: width).isActive = true
        return stack
    }
}

/// The two large buttons of D16. The arrows go from one to the other.
final class Directions: NSObject, AlertKeys {
    private var buttons: [TextPress] = []
    private(set) var chosen: Int
    let view: NSView

    init(_ lines: [(key: String, text: String)], first: Int) {
        chosen = first
        let size = Theme.Size.direction
        view = FlippedView(frame: NSRect(x: 0, y: 0, width: size.width, height: 2 * size.height + Theme.Space.normal))
        super.init()
        for (index, line) in lines.enumerated() {
            let button = TextPress()
            button.frame = NSRect(x: 0, y: CGFloat(index) * (size.height + Theme.Space.normal), width: size.width, height: size.height)
            button.name = line.text
            button.toolTip = line.text
            button.radius = Theme.Radius.row * 2
            button.role = .radioButton
            button.setAccessibilityIdentifier(line.key)
            button.onPress = { [weak self] in self?.choose(index) }
            view.addSubview(button)
            buttons.append(button)
        }
        choose(first)
    }

    private func choose(_ index: Int) {
        chosen = index
        for (number, button) in buttons.enumerated() {
            let isOn = number == index
            button.back = isOn ? Theme.accent : Theme.control
            button.ink = Ink(font: Theme.bodyMedium, color: isOn ? Theme.onAccent : Theme.text, alignment: .center)
            button.isOn = isOn
            button.needsDisplay = true
        }
    }

    func take(_ key: Shortcut) -> Bool {
        guard key.modifiers.isEmpty || key.key == "tab", ["up", "down", "left", "right", "tab"].contains(key.key) else { return false }
        choose(key.key == "tab" ? 1 - chosen : ["up", "left"].contains(key.key) ? 0 : 1)
        NSAccessibility.post(element: buttons[chosen], notification: .focusedUIElementChanged)
        return true
    }
}

/// The ticks of D10, one for each item.
final class CheckList: NSObject, AlertKeys {
    private let items: [BoatItem]
    private var boxes: [NSButton] = []
    private let changed: (Int) -> Void
    private var hand: Int?
    let view: NSView

    init(_ items: [BoatItem], mark: String, changed: @escaping (Int) -> Void) {
        self.items = items
        self.changed = changed
        let stack = NSStackView()
        let scroll = NSScrollView()
        view = scroll
        super.init()
        for item in items {
            let name = ItemName.visible(item.path.name)
            let box = NSButton(checkboxWithTitle: item.isByClaude ? "\(name)  (\(mark))" : name, target: self, action: #selector(tick))
            box.state = .on
            box.font = Theme.small
            box.lineBreakMode = .byTruncatingMiddle
            box.toolTip = ItemName.visible(item.path.absolute)
            box.setAccessibilityIdentifier("boat.check:\(item.path.name)")
            box.refusesFirstResponder = true
            box.widthAnchor.constraint(lessThanOrEqualToConstant: 270).isActive = true
            boxes.append(box)
            stack.addArrangedSubview(box)
        }
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = Theme.Space.small
        stack.setFrameSize(NSSize(width: 280, height: stack.fittingSize.height))
        let document = FlippedView(frame: stack.frame)
        document.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = true
        scroll.documentView = document
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = stack.frame.height > 200
        scroll.setFrameSize(NSSize(width: 290, height: min(stack.frame.height, 200)))
    }

    var ticked: [ItemPath] { zip(items, boxes).filter { $0.1.state == .on }.map(\.0.path) }

    @objc private func tick() { changed(ticked.count) }

    func take(_ key: Shortcut) -> Bool {
        switch (key.key, key.modifiers) {
        case ("up", []), ("down", []):
            let next = hand.map { min(max($0 + (key.key == "up" ? -1 : 1), 0), boxes.count - 1) } ?? 0
            if let hand { boxes[hand].layer?.borderWidth = 0 }
            hand = next
            let box = boxes[next]
            box.wantsLayer = true
            box.layer?.borderColor = Theme.accent.cgColor
            box.layer?.borderWidth = Theme.Outline.focus
            box.layer?.cornerRadius = Theme.Radius.row
            box.scrollToVisible(box.bounds)
            NSAccessibility.post(element: box, notification: .focusedUIElementChanged)
        case ("space", []): if !boxes.isEmpty { boxes[hand ?? 0].performClick(nil) }
        default: return false
        }
        return true
    }
}

/// The labels and fields of a `TextQuestion`, with the reason why a text cannot be used under them.
private final class TextForm {
    private var fields: [NSTextField] = []
    private let reason = NSTextField(wrappingLabelWithString: "")
    let view: NSStackView
    var texts: [String] { fields.map(\.stringValue) }

    init(_ lines: [(label: String, key: String, start: String)]) {
        let width = Theme.Size.dialog
        view = NSStackView()
        view.orientation = .vertical
        view.alignment = .leading
        view.spacing = Theme.Space.small
        for line in lines {
            let label = NSTextField(labelWithString: line.label)
            label.font = Theme.small
            label.setAccessibilityElement(false)
            let field = NSTextField(string: line.start)
            field.font = Theme.body
            field.usesSingleLineMode = true
            field.cell?.isScrollable = true
            field.setAccessibilityIdentifier(line.key)
            field.setAccessibilityLabel(line.label)
            field.widthAnchor.constraint(equalToConstant: width).isActive = true
            view.addArrangedSubview(label)
            view.addArrangedSubview(field)
            fields.append(field)
        }
        for (field, next) in zip(fields, fields.dropFirst() + fields.prefix(1)) { field.nextKeyView = next }
        reason.font = Theme.small
        reason.isSelectable = false
        reason.preferredMaxLayoutWidth = width
        reason.setAccessibilityElement(false)
        view.addArrangedSubview(reason)
        // Room for two lines, so that the alert does not grow when a reason comes.
        let room = 2 * ceil(Theme.small.ascender - Theme.small.descender + Theme.small.leading) + Theme.Space.small
        view.setFrameSize(NSSize(width: width, height: view.fittingSize.height + room))
        view.addArrangedSubview(NSView())
    }

    func show(_ problem: (text: String, key: String)?) {
        reason.stringValue = problem?.text ?? ""
        reason.setAccessibilityElement(problem != nil)
        reason.setAccessibilityIdentifier(problem?.key)
        guard let problem else { return }
        NSAccessibility.post(element: reason, notification: .announcementRequested, userInfo: [.announcement: problem.text])
        fields.first?.selectText(nil)
    }

    func start(in window: NSWindow) {
        window.initialFirstResponder = fields.first
        window.makeFirstResponder(fields.first)
        fields.first?.selectText(nil)
    }
}

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}
