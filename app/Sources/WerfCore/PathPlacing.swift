import Foundation

// Paths at the prompt of a shell or of Claude (6.7, WRF-R89). They are only ever placed as text.

/// How paths are written for a shell: absolute, each in single quotes, one space between them.
public enum PathText {
    public static func quoted(_ text: String) -> String { "'" + text.replacing("'", with: "'\\''") + "'" }

    public static func quoted(_ paths: [ItemPath]) -> String {
        paths.map { quoted($0.absolute) }.joined(separator: " ")
    }

    /// Whether a name could act as a key press: a line end, an escape, any control character.
    public static func couldActAsKey(_ path: ItemPath) -> Bool {
        path.text.unicodeScalars.contains { scalar in
            switch scalar.properties.generalCategory {
            case .control, .lineSeparator, .paragraphSeparator: true
            default: false
            }
        }
    }

    /// A marked paste, so that the program takes it as text and not as keys. The text cannot end the mark itself.
    public static func markedPaste(_ text: String) -> String { "\u{1B}[200~\(harmless(text))\u{1B}[201~" }

    /// What a paste sends. Line ends are what the Return key sends; a program that marks what is pasted does not run them.
    public static func pasted(_ text: String, isMarked: Bool) -> String {
        let lines = text.replacing("\r\n", with: "\r").replacing("\n", with: "\r")
        return isMarked ? markedPaste(lines) : harmless(lines)
    }

    /// Ctrl-V. Claude Code then takes the image from the clipboard itself; nothing is sent.
    public static let imageKey = "\u{16}"

    /// Without control characters, for those act as keys (NAT-18). Tabs and line ends stay.
    private static func harmless(_ text: String) -> String {
        var kept = String.UnicodeScalarView()
        kept.append(contentsOf: text.unicodeScalars.filter { $0.properties.generalCategory != .control || "\t\r\n".unicodeScalars.contains($0) })
        return String(kept)
    }
}

/// Where dropped paths go: at the prompt, or on the clipboard with the reason why.
public enum Placement: Equatable, Sendable {
    case place
    /// The name that could act as a key press.
    case copiedForName(String)
    /// Claude asks something: an answer must not be given by a drop.
    case copiedForQuestion
    /// Nobody can say whether Claude is ready.
    case copiedUnsure
    /// A program runs in front of the shell.
    case copiedForProgram(String)

    /// For a Claude tab: only when its program marks a paste and no question can be open.
    public static func atClaude(_ paths: [ItemPath], state: SessionState, marksPaste: Bool) -> Placement {
        if let odd = paths.first(where: PathText.couldActAsKey) { return .copiedForName(odd.name) }
        if state == .asks { return .copiedForQuestion }
        return marksPaste && (state == .working || state == .turn) ? .place : .copiedUnsure
    }

    /// For a terminal: only while its shell itself waits.
    public static func atShell(_ paths: [ItemPath], program: String?) -> Placement {
        if let odd = paths.first(where: PathText.couldActAsKey) { return .copiedForName(odd.name) }
        return program.map(Placement.copiedForProgram) ?? .place
    }

    /// The message for paths that were copied (SC11).
    public func message(_ texts: Texts, count: Int, session: String) -> Message? {
        func make(_ key: String, _ values: [String: String]) -> Message {
            Message(texts.key(key, count), values.merging(["n": texts.number(count)]) { first, _ in first })
        }
        switch self {
        case .place: return nil
        case .copiedForName(let name): return make("low.nameCopied", ["name": ItemName.visible(name)])
        case .copiedForQuestion: return make("low.asksCopied", ["session": session])
        case .copiedUnsure: return make("low.unsureCopied", ["session": session])
        case .copiedForProgram(let program): return make("low.programCopied", ["program": program])
        }
    }
}
