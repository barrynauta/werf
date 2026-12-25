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
}

/// An alert that waits for an answer, with the buttons that the keys press.
struct OpenAlert {
    var alert: NSAlert
    var enter: NSButton
    var escape: NSButton
    var danger: NSButton
    var isAboutQuitting = false
    var titleKey: String
    var bodyKey = ""
}

extension AppModel {
    /// Enter and Esc press Cancel; only Cmd-Backspace or a click does it (P3).
    func ask(_ question: Question, then act: @escaping () -> Void) {
        let alert = alert(question.title, question.lines)
        if let picture = question.picture.flatMap(Theme.picture) {
            picture.size = NSSize(width: Theme.Size.duck * picture.size.width / picture.size.height, height: Theme.Size.duck)
            picture.accessibilityDescription = ""
            alert.icon = picture
        }
        let cancel = alert.addButton(withTitle: texts["common.cancel"])
        cancel.setAccessibilityIdentifier("common.cancel")
        let go = alert.addButton(withTitle: texts[question.go])
        go.setAccessibilityIdentifier(question.go)
        go.hasDestructiveAction = true
        let open = OpenAlert(
            alert: alert, enter: cancel, escape: cancel, danger: go, titleKey: question.titleKey, bodyKey: question.lines.first?.key ?? "")
        show(open) { if $0 == .alertSecondButtonReturn { act() } }
    }

    private func alert(_ title: String, _ lines: [(key: String, text: String)]) -> NSAlert {
        let alert = NSAlert()
        alert.messageText = title
        if lines.count == 1 {
            alert.informativeText = lines[0].text
        } else {
            alert.accessoryView = Self.column(lines)
        }
        alert.window.setAccessibilityIdentifier("dialog")
        alert.window.appearance = NSAppearance(named: .darkAqua)
        return alert
    }

    /// More lines than one each stand alone, so that VoiceOver reads them one by one.
    private static func column(_ lines: [(key: String, text: String)]) -> NSView {
        let labels = lines.map { line in
            let label = NSTextField(wrappingLabelWithString: line.text)
            label.font = Theme.small
            label.alignment = .center
            label.isSelectable = false
            label.preferredMaxLayoutWidth = 260
            label.setAccessibilityIdentifier(line.key)
            return label
        }
        let stack = NSStackView(views: labels)
        stack.orientation = .vertical
        stack.spacing = Theme.Space.normal
        stack.setFrameSize(NSSize(width: 260, height: stack.fittingSize.height))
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
        switch key {
        case Shortcut("return"): open.enter.performClick(nil)
        case Shortcut("esc"): open.escape.performClick(nil)
        case Shortcut("delete", .command): open.danger.performClick(nil)
        default: return false
        }
        return true
    }

    // MARK: Quitting (6.11, D8)

    enum QuitAnswer { case now, later }

    /// The user, or macOS, wants Werf to end. Without work it ends; else one question comes first.
    func quit() -> QuitAnswer {
        if runs.isEmpty { return .now }
        askToQuit(isFull: false)
        return .later
    }

    func askToQuit(isFull: Bool) {
        if openAlert?.isAboutQuitting == true { return }
        let transfers = runs.filter { !$0.isEmptying }
        let isEmptying = transfers.count < runs.count
        let titleKey = transfers.isEmpty && isEmptying ? "quit.titleEmptying" : transfers.allSatisfy(\.isMove) ? "quit.titleMove" : "quit.title"
        var lines = runs.map { run in
            let key = run.isEmptying ? "quit.bodyEmptying" : "quit.body"
            return (key: key,
             text: texts[key, ["what": run.what, "folder": run.folder, "done": texts.number(run.done), "n": texts.number(run.total)]])
        }
        if let disk = runs.compactMap(\.fullDisk).first {
            lines.append(("quit.full", texts["quit.full", ["disk": disk]]))
        }
        if !transfers.isEmpty || !isEmptying { lines.append(("quit.explain", texts["quit.explain"])) }
        if isEmptying { lines.append(("quit.explainEmptying", texts["quit.explainEmptying"])) }
        let alert = alert(texts[titleKey], lines)
        let buttons = ["quit.finish", "quit.now", "common.cancel"].map { key in
            let button = alert.addButton(withTitle: texts[key])
            button.setAccessibilityIdentifier(key)
            return button
        }
        let open = OpenAlert(alert: alert, enter: buttons[0], escape: buttons[2], danger: buttons[1], isAboutQuitting: true, titleKey: titleKey)
        show(open) { [weak self] answer in
            guard let self else { return }
            switch answer {
            case .alertFirstButtonReturn:
                isFinishing = true
                panel = .queue
                Task {
                    await self.queue.close()
                    await self.checkQuit()
                }
            case .alertSecondButtonReturn:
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
        ghosts = nil
        saveWindow()
        saveAll()
        try? await queue.removeJournals()
        log.add([LogLine(time: now, kind: "quit", result: .done)])
        log.finish()
    }
}
