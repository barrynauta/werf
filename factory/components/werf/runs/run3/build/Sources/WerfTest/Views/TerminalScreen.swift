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
        nativeForegroundColor = Theme.text
        nativeBackgroundColor = Theme.window
        caretColor = Theme.accent
        caretTextColor = Theme.onAccent
        selectedTextBackgroundColor = Theme.selection
        terminalDelegate = self
        setAccessibilityElement(false)
    }

    required init?(coder: NSCoder) { nil }

    func keep(_ lines: Int) { changeScrollback(lines) }

    /// The copied text goes where all that Werf copies goes.
    func copyText() { if let text = getSelection(), !text.isEmpty { Clipboard.write(text: text) } }

    override func copy(_ sender: Any) { copyText() }

    override func paste(_ sender: Any) {
        guard let text = Clipboard.board.string(forType: .string), !text.isEmpty else { return }
        // Line ends are what the Return key sends. A program that marks what is pasted does not run them.
        let lines = text.replacing("\r\n", with: "\r").replacing("\n", with: "\r")
        let isMarked = getTerminal().bracketedPasteMode
        owner?.process?.write(Data((isMarked ? PathText.markedPaste(lines) : lines).utf8))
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
    func send(source: TerminalView, data: ArraySlice<UInt8>) { owner?.process?.write(Data(data)) }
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
