import Foundation

/// What the text in the one bar means (WRF-R71).
public enum BarInput: Equatable, Sendable {
    case empty
    case filter(String)
    case folder(String)
    case command(String)

    public init(_ text: String) {
        switch text.first {
        case nil: self = .empty
        case "/": self = .folder(text)
        case ">": self = .command(text.dropFirst().trimmingCharacters(in: .whitespaces))
        default: self = .filter(text)
        }
    }
}

public enum WordMatch {
    /// Whether every word of the typed text is somewhere in the name.
    public static func matches(_ typed: String, _ name: String) -> Bool {
        let name = TextKey.plain(name)
        return words(typed).allSatisfy { name.contains(TextKey.plain($0)) }
    }

    public static func words(_ text: String) -> [String] { text.split(whereSeparator: \.isWhitespace).map(String.init) }
}

/// A question for Spotlight: words, a kind and an age (WRF-R86).
public struct FileSearch: Equatable, Sendable {
    public enum Kind: String, CaseIterable, Sendable {
        case any, folder, pdf, image, text, document, film

        /// The content types of macOS that this kind stands for.
        public var types: [String] {
            switch self {
            case .any: []
            case .folder: ["public.folder"]
            case .pdf: ["com.adobe.pdf"]
            case .image: ["public.image"]
            case .text: ["public.text"]
            case .document: ["public.composite-content", "public.presentation", "public.spreadsheet"]
            case .film: ["public.audiovisual-content"]
            }
        }
        public var textKey: String { "one.kind.\(rawValue)" }
    }

    public enum Age: String, CaseIterable, Sendable {
        case any, today, week, month, year
        public var textKey: String { "one.date.\(rawValue)" }

        /// The first moment that counts.
        public func start(now: Date, timeZone: TimeZone) -> Date? {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            switch self {
            case .any: return nil
            case .today: return calendar.startOfDay(for: now)
            case .week: return calendar.date(byAdding: .day, value: -7, to: now)
            case .month: return calendar.date(byAdding: .day, value: -30, to: now)
            case .year: return calendar.date(byAdding: .month, value: -12, to: now)
            }
        }
    }

    public var words: String
    /// Nothing for the whole Mac.
    public var folder: ItemPath?
    public var kind = Kind.any
    public var age = Age.any
    /// Looks for a tag instead of words; `words` is its name then.
    public var isForTag = false

    public static let most = 200
    public static let patience: TimeInterval = 10

    public init(words: String, folder: ItemPath?) {
        self.words = words
        self.folder = folder
    }

    /// The files with a tag, on the whole Mac.
    public init(tag: String) {
        self.init(words: tag, folder: nil)
        isForTag = true
    }

    /// Characters with a meaning in the query lose it, so that a text is only a text (WRF-R52).
    static func escaped(_ word: String) -> String {
        var result = ""
        // Per scalar: a quote with a mark after it is one character, and would not be escaped (F1).
        for scalar in word.unicodeScalars {
            if "\\\"*?'".unicodeScalars.contains(scalar) { result.unicodeScalars.append("\\") }
            result.unicodeScalars.append(scalar)
        }
        return result
    }

    public func query(now: Date, timeZone: TimeZone) -> String {
        var parts = isForTag ? ["kMDItemUserTags == \"\(Self.escaped(words))\"cd"] : WordMatch.words(words).map { word in
            let word = Self.escaped(word)
            return "(kMDItemTextContent == \"\(word)*\"cdw || kMDItemFSName == \"*\(word)*\"cd)"
        }
        if !kind.types.isEmpty {
            parts.append("(" + kind.types.map { "kMDItemContentTypeTree == \"\($0)\"" }.joined(separator: " || ") + ")")
        }
        if let start = age.start(now: now, timeZone: timeZone) {
            parts.append("kMDItemFSContentChangeDate >= $time.iso(\(start.formatted(.iso8601)))")
        }
        return parts.joined(separator: " && ")
    }
}

/// A file that a search found.
public struct Hit: Equatable, Sendable, Identifiable {
    public var path: ItemPath
    public var isOnlineOnly: Bool
    /// Whether the words are in the name, or else in the text.
    public var isInName: Bool
    public var id: ItemPath { path }

    public init(path: ItemPath, isOnlineOnly: Bool, isInName: Bool) {
        self.path = path
        self.isOnlineOnly = isOnlineOnly
        self.isInName = isInName
    }
}

public enum SearchAnswer: Equatable, Sendable {
    /// The first results, and how many there are in all.
    case found([Hit], total: Int)
    case notIndexed(disk: String)
    case noAnswer
}
