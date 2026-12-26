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
        if let refusal = question.refusal { open.check = PressCheck(go) { [weak self] in self?.isRealPress(refusal) == true } }
        show(open) { if $0 == .alertSecondButtonReturn { act() } }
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
        alert.window.appearance = NSAppearance(named: .darkAqua)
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

    private func show(_ open: OpenAlert, then answer: @escaping (NSApplication.ModalResponse) -> Void) {
        if let old = openAlert { mainWindow?.endSheet(old.alert.window, returnCode: .cancel) }
        openAlert = open
        guard let mainWindow else { return }
        mainWindow.show()
        // The keys come through the window, so the alert must not have its own.
        for button in open.alert.buttons { button.keyEquivalent = "" }
        open.enter.keyEquivalent = "\r"
        name(open)
        open.alert.beginSheetModal(for: mainWindow) { [weak self] response in
            self?.openAlert = nil
            self?.checks = nil
            if response != .cancel { answer(response) }
        }
    }

    /// The texts of an alert get their keys, so that a screen reader's test can find them.
    private func name(_ open: OpenAlert) {
        let alert = open.alert
        alert.layout()
        func visit(_ view: NSView) {
            if let field = view as? NSTextField {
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
        if let open = openAlert { mainWindow?.endSheet(open.alert.window, returnCode: .cancel) }
        onQuit()
    }

    /// The last work before the end: everything is saved and no journal stays.
    func prepareEnd() async {
        if let delivery = ghosts?.note.delivery { await end(delivery) }
        let hasPlans = claude.plans.contains { $0.state == .waiting }
        cancelPlans()
        closeGhosts()
        saveWindow()
        saveAll()
        isEnding = true
        lower.tick?.invalidate()
        await hangUp(lower.tabs).value
        // The sessions that waited hear it before the socket goes.
        if hasPlans { try? await Task.sleep(for: .milliseconds(200)) }
        linkDesk?.close()
        if let recorder { await offMain { recorder.close() } }
        try? await queue.removeJournals()
        write(LogLine(time: now, kind: "quit", result: .done))
        log.finish()
    }
}

/// The ticks of D10, one for each item.
final class CheckList: NSObject {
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

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}
