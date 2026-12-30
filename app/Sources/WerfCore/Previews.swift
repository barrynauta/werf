import Foundation

// What the preview shows of a file, and what it may do for that (US-24, US-25, US-27, 6.8).

/// The words of `shows` in the state of 5.9.
public enum PreviewShows: String, Sendable {
    case picture, page, code, text, quickLook, facts, folder, none, cannot
}

/// How a file is drawn. The name decides first, for some kinds may never go to Quick Look: it loaded
/// parts of them from the web (6.8).
public enum PreviewWay: Equatable, Sendable {
    case markdown
    case code(language: String)
    /// A picture that Werf draws itself.
    case drawing
    /// A web page or a mail: its text, with a line that says so.
    case asText
    /// macOS says what kind it is.
    case byKind

    public init(name: String) {
        let ending = Self.ending(name)
        if Self.markdowns.contains(ending) {
            self = .markdown
        } else if Self.drawings.contains(ending) {
            self = .drawing
        } else if Self.web.contains(ending) {
            self = .asText
        } else if let language = Self.languages[ending] ?? Self.names[name.lowercased()] {
            self = .code(language: language)
        } else {
            self = .byKind
        }
    }

    public static func ending(_ name: String) -> String {
        guard let dot = name.lastIndex(of: "."), dot != name.startIndex else { return "" }
        return name[name.index(after: dot)...].lowercased()
    }

    private static let markdowns: Set<String> = ["md", "markdown", "mdown", "mkd", "mkdn"]
    private static let drawings: Set<String> = ["svg"]
    private static let web: Set<String> = [
        "html", "htm", "xhtml", "xht", "shtml", "webarchive", "mht", "mhtml", "eml", "emlx", "mbox", "webloc", "url", "svgz",
        // A list of films or sounds can name addresses, and macOS would open them.
        "m3u", "m3u8", "pls", "xspf", "smil", "ram", "asx",
    ]
    /// The names of the languages are those of the package for the colours.
    private static let languages: [String: String] = [
        "swift": "swift", "py": "python", "pyw": "python", "sh": "bash", "bash": "bash", "zsh": "bash", "command": "bash",
        "js": "javascript", "mjs": "javascript", "cjs": "javascript", "jsx": "javascript", "ts": "typescript", "tsx": "typescript",
        "json": "json", "jsonl": "json", "c": "c", "h": "c", "cpp": "cpp", "cc": "cpp", "cxx": "cpp", "hpp": "cpp", "m": "objectivec",
        "mm": "objectivec", "cs": "csharp", "java": "java", "kt": "kotlin", "kts": "kotlin", "go": "go", "rs": "rust", "rb": "ruby",
        "php": "php", "pl": "perl", "pm": "perl", "lua": "lua", "r": "r", "scala": "scala", "sql": "sql", "css": "css", "scss": "scss",
        "less": "less", "yaml": "yaml", "yml": "yaml", "toml": "ini", "ini": "ini", "conf": "ini", "xml": "xml", "xsl": "xml",
        "xsd": "xml", "plist": "xml", "diff": "diff", "patch": "diff", "dart": "dart", "gradle": "gradle", "hs": "haskell",
        "ex": "elixir", "exs": "elixir", "erl": "erlang", "clj": "clojure", "vb": "vbnet", "tex": "latex", "feature": "gherkin",
        "graphql": "graphql", "proto": "protobuf", "awk": "awk", "applescript": "applescript", "mk": "makefile", "nix": "nix",
    ]
    private static let names: [String: String] = [
        "makefile": "makefile", "dockerfile": "dockerfile", ".zshrc": "bash", ".zprofile": "bash", ".zshenv": "bash", ".bashrc": "bash",
        ".bash_profile": "bash", ".profile": "bash", ".gitconfig": "ini",
    ]
}

public enum PreviewLimits {
    /// Code above this size has no colours (6.8).
    public static let colour = 1_000_000
    /// Text above this size is cut, so that one file does not fill the memory.
    public static let text = 20_000_000
    public static let page = 5_000_000
    /// An item in a zip is unpacked for a preview up to this size (US-37).
    public static let zip: Int64 = 100_000_000
    /// The time that a changed file waits before it is read again, so that a series of saves is one.
    public static let settles = 0.3
}

/// Reads text in the encoding that it seems to have. Nothing means: this is no text.
public enum TextReader {
    /// `isCut` says that the file goes on after these bytes.
    public static func text(_ data: Data, isCut: Bool = false) -> String? {
        if data.isEmpty { return "" }
        let marks: [([UInt8], String.Encoding)] = [
            ([0xEF, 0xBB, 0xBF], .utf8), ([0xFF, 0xFE, 0, 0], .utf32LittleEndian), ([0xFF, 0xFE], .utf16LittleEndian),
            ([0xFE, 0xFF], .utf16BigEndian),
        ]
        for (mark, encoding) in marks where data.starts(with: mark) {
            return String(data: data.dropFirst(mark.count), encoding: encoding)
        }
        let part = data.prefix(100_000)
        // Text has no zero bytes, and hardly any control characters.
        let odd = part.count { $0 < 9 || $0 > 13 && $0 < 32 && $0 != 27 }
        if part.contains(0) || odd * 50 > part.count { return nil }
        if let text = String(data: data, encoding: .utf8) { return text }
        // A cut in the middle of a character is no reason to read it as something else.
        for less in 1...3 where isCut && data.count > less {
            if let text = String(data: data.dropLast(less), encoding: .utf8) { return text }
        }
        return String(data: data, encoding: .windowsCP1252) ?? String(data: data, encoding: .isoLatin1)
    }
}

/// Downloads for a preview: what comes by itself, and when Werf asks first (WRF-R19).
public struct PreviewDownloads: Equatable, Sendable {
    public struct Limits: Equatable, Sendable {
        /// Larger files wait for a click.
        public var file: Int64 = 10_000_000
        public var folder: Int64 = 100_000_000
        public var wait: TimeInterval = 1
        public init() {}
    }

    public enum Answer: Equatable, Sendable {
        /// Load it after the wait.
        case load
        /// Only a click loads it.
        case click
        /// So much came in for this folder already; the user says whether to go on.
        case ask(Int64)
        case stopped
    }

    private var loaded: [ItemPath: Int64] = [:]
    private var goesOn: Set<ItemPath> = []
    private var stopped: Set<ItemPath> = []

    public init() {}

    public func answer(size: Int64, in folder: ItemPath, _ limits: Limits) -> Answer {
        if size > limits.file { return .click }
        if stopped.contains(folder) { return .stopped }
        let done = loaded[folder] ?? 0
        return done >= limits.folder && !goesOn.contains(folder) ? .ask(done) : .load
    }

    public mutating func add(_ bytes: Int64, in folder: ItemPath) { loaded[folder, default: 0] += bytes }
    /// The answer counts until Werf closes.
    public mutating func goOn(_ folder: ItemPath) { goesOn.insert(folder) }
    public mutating func stop(_ folder: ItemPath) { stopped.insert(folder) }
}

/// What a Markdown file may point to. Text of someone else decides this, so the answer in doubt is no
/// (WRF-R12, WRF-R52, WRF-R53).
public enum MarkdownRules {
    /// The properties at the top of a note, between two lines `---`, and the text after them. Markdown itself
    /// does not know them, and makes one large heading of them. A line without a name before a `:` is no
    /// property, so a page that only starts with a line stays as it is.
    public static func parts(_ text: String) -> (properties: String?, text: String) {
        let whole = text.first == "\u{FEFF}" ? text.dropFirst() : text[...]
        let isLine = { (line: Substring) in line.trimmingCharacters(in: .whitespaces) == "---" }
        guard let end = whole.firstIndex(where: \.isNewline), isLine(whole[..<end]) else { return (nil, text) }
        let start = whole.index(after: end)
        var place = start
        while place < whole.endIndex {
            let stop = whole[place...].firstIndex(where: \.isNewline) ?? whole.endIndex
            let line = whole[place..<stop]
            if isLine(line) {
                let properties = whole[start..<place].trimmingCharacters(in: .newlines)
                let name = properties.prefix { $0 != ":" }
                guard name.count < properties.count, !name.isEmpty, name.allSatisfy({ $0.isLetter || $0.isNumber || "_-. ".contains($0) })
                else { return (nil, text) }
                return (properties, String(stop < whole.endIndex ? whole[whole.index(after: stop)...] : ""))
            }
            // An empty line at once: then it is a line of the page, and no properties.
            if place == start, line.allSatisfy(\.isWhitespace) { return (nil, text) }
            guard stop < whole.endIndex else { break }
            place = whole.index(after: stop)
        }
        return (nil, text)
    }

    /// The place of a picture in the folder of the file or below it; nothing for any other place, also
    /// for one on the web. The caller resolves links on the disk and asks again with `mayShow`.
    public static func picture(_ source: String?, in folder: ItemPath) -> ItemPath? {
        guard let place = place(source, in: folder), place.isInside(folder) else { return nil }
        return place
    }

    /// The real places of both, after the links on the disk.
    public static func mayShow(_ real: ItemPath, in folder: ItemPath) -> Bool { real.isInside(folder) }

    public enum Link: Equatable, Sendable {
        case web(WebAddress)
        /// Werf only shows it in the active pane; it never opens.
        case item(ItemPath)
        case none
    }

    public static func link(_ destination: String?, in folder: ItemPath) -> Link {
        guard let destination, !destination.hasPrefix("#") else { return .none }
        if let address = WebAddress(destination) { return .web(address) }
        return place(destination, in: folder).map { .item($0) } ?? .none
    }

    private static func place(_ text: String?, in folder: ItemPath) -> ItemPath? {
        guard var text = text?.trimmingCharacters(in: .whitespaces), !text.isEmpty else { return nil }
        if text.lowercased().hasPrefix("file://") {
            text = String(text.dropFirst(7))
            if text.lowercased().hasPrefix("localhost/") { text = String(text.dropFirst(9)) }
            guard text.hasPrefix("/") else { return nil }
        } else if let colon = text.firstIndex(of: ":"), !text[..<colon].contains("/") {
            return nil  // another scheme, such as http: or javascript:
        }
        // Two slashes at the start name a server.
        if text.hasPrefix("//") { return nil }
        text = String(text.prefix { $0 != "#" && $0 != "?" })
        text = text.removingPercentEncoding ?? text
        guard !text.isEmpty else { return nil }
        var parts = text.hasPrefix("/") ? [] : folder.parts
        for part in text.split(separator: "/") {
            switch part {
            case ".": continue
            case "..": if parts.popLast() == nil { return nil }
            default: parts.append(String(part))
            }
        }
        return parts.isEmpty ? nil : ItemPath(absolute: "/" + parts.joined(separator: "/"))
    }
}
