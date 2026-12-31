import AppKit
import SwiftTermView
import WerfCore

/// The screen of a program in a tab. It draws and takes keys; the program itself is in `TerminalProcess`.
final class TerminalScreen: TerminalView {
    weak var owner: TermTab?
    weak var app: AppModel?

    init(lines: Int, font: NSFont) {
        super.init(
            frame: NSRect(x: 0, y: 0, width: 640, height: 320), font: font, options: TerminalOptions(cols: 80, rows: 24, scrollback: lines))
        // On many keyboards Option makes characters such as [ and @.
        optionAsMetaKey = false
        terminalDelegate = self
        setAccessibilityElement(false)
        follow { [weak self] in self?.dress() }
    }

    /// The colours of the theme, also for what is on the screen already (US-32).
    private func dress() {
        nativeForegroundColor = Theme.text
        nativeBackgroundColor = Theme.window
        caretColor = Theme.accent
        caretTextColor = Theme.onAccent
        selectedTextBackgroundColor = Theme.selection
        installColors(
            Theme.terminalColors.map { color in
                func part(_ value: CGFloat) -> UInt16 { UInt16((min(max(value, 0), 1) * 65535).rounded()) }
                return Color(red: part(color.redComponent), green: part(color.greenComponent), blue: part(color.blueComponent))
            })
        needsDisplay = true
    }

    required init?(coder: NSCoder) { nil }

    /// Whether what the screen sends now is an answer that nobody asked for.
    private var isMute = false

    /// What a program wrote can ask the terminal something. The answer goes only to a program that can take it.
    func feed(_ data: ArraySlice<UInt8>, mayAnswer: Bool) {
        isMute = !mayAnswer
        feed(byteArray: data)
        isMute = false
    }

    func keep(_ lines: Int) { changeScrollback(lines) }

    /// Claude Code's own words when it cannot find what it has to go on with.
    func saysNoConversation(_ id: String) -> Bool {
        let text = lastText(8).replacing("\n", with: "")
        return text.contains("No conversation found") && text.contains(id)
    }

    /// Takes away what an earlier program wrote.
    func wipe() { feed(Array("\u{1b}[H\u{1b}[2J\u{1b}[3J".utf8)[...], mayAnswer: false) }

    /// The copied text goes where all that Werf copies goes.
    func copyText() { if let text = getSelection(), !text.isEmpty { Clipboard.write(text: text) } }

    override func copy(_ sender: Any) { copyText() }

    override func paste(_ sender: Any) {
        if let owner { app?.paste(in: owner) }
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        if let app, let owner, let place = app.lower.place(of: owner) { app.takeLower(place.half) }
        window?.makeFirstResponder(self)
        super.mouseDown(with: event)
    }

    /// The lines in view, also when the user scrolled back.
    var visibleText: String {
        let terminal = getTerminal()
        return Self.trimmed((0..<terminal.rows).map { terminal.getLine(row: $0)?.translateToString(trimRight: true) ?? "" })
    }

    /// The last lines that the program wrote.
    func lastText(_ most: Int) -> String {
        let terminal = getTerminal()
        let all = String(decoding: terminal.getBufferAsData(), as: UTF8.self).split(separator: "\n", omittingEmptySubsequences: false)
        let lines = Self.trimmed(all.map(String.init)).split(separator: "\n", omittingEmptySubsequences: false)
        return lines.suffix(most).joined(separator: "\n")
    }

    private static func trimmed(_ lines: [String]) -> String {
        let last = lines.lastIndex { !$0.trimmingCharacters(in: .whitespaces.union(.controlCharacters)).isEmpty }
        return lines[..<(last.map { $0 + 1 } ?? 0)].joined(separator: "\n").replacing("\0", with: "")
    }
}

extension TerminalScreen: @MainActor TerminalViewDelegate {
    func sizeChanged(source: TerminalView, newCols: Int, newRows: Int) { owner?.process?.resize(columns: newCols, rows: newRows) }
    func send(source: TerminalView, data: ArraySlice<UInt8>) { if !isMute { owner?.process?.write(Data(data)) } }
    /// Only web addresses open; a program must not start other apps with an address of its own.
    func requestOpenLink(source: TerminalView, link: String, params: [String: String]) {
        guard let url = URL(string: link), ["http", "https"].contains(url.scheme?.lowercased()) else { return }
        app?.world.openLink(url)
    }
    func setTerminalTitle(source: TerminalView, title: String) {}
    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
    func scrolled(source: TerminalView, position: Double) {}
    /// A program does not get to the clipboard by itself.
    func clipboardCopy(source: TerminalView, content: Data) {}
    func clipboardRead(source: TerminalView) -> Data? { nil }
    func iTermContent(source: TerminalView, content: ArraySlice<UInt8>) {}
    func rangeChanged(source: TerminalView, startY: Int, endY: Int) {}
}
