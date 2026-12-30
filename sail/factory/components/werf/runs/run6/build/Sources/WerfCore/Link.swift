import Foundation

// The messages between WerfLink and Werf: one line of JSON each (5.5).

public enum Link {
    public static let version = 1
    /// A longer line is not read (NFR-04).
    public static let longest = 4_000_000
    public static let socketName = "link.sock"

    /// Whether a copy may go to this folder: a new folder with an id of Werf, right in `versions/` next to the
    /// socket (C2). Whoever listens at the socket, nothing else is written.
    public static func isVersionTarget(_ target: ItemPath, socket: String) -> Bool {
        guard let state = ItemPath(absolute: (socket as NSString).deletingLastPathComponent) else { return false }
        // `/tmp` and `/private/tmp` are one place.
        return target.parent.withoutPrivate == state.appending("versions").withoutPrivate && Version.isId(target.name)
    }
    /// The time for all that a hook does. A tool has one before and one after it, together below
    /// 2 seconds; at the end of a session Claude Code gives less.
    public static let patienceBefore: Duration = .milliseconds(1350)
    public static let patienceAfter: Duration = .milliseconds(500)
    public static let patienceAtEnd: Duration = .milliseconds(950)
    /// How long `show_plan` waits for the user.
    public static let planPatience: Duration = .seconds(90)
}

/// What WerfLink sends.
public struct LinkMessage: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable { case hello, call, before, copied, after, state }
    public var type: Kind
    public var version: Int
    /// Only a hint: the id in the environment stays the old one after `/clear` (6.4).
    public var session: String?
    public var tool: String?
    public var input: JSONValue?
    public var report: HookReport?
    public var copied: CopyOutcome?

    public init(_ type: Kind) {
        self.type = type
        version = Link.version
    }
}

/// What Werf wants a copy of, before a tool changes it.
public struct CopyOrder: Codable, Equatable, Sendable {
    public var id: String
    public var source: ItemPath
    public var isFolder: Bool
    /// The folder of this version in `versions/`.
    public var target: ItemPath
    /// Larger files are not kept.
    public var most: Int64

    public init(id: String, source: ItemPath, isFolder: Bool, target: ItemPath, most: Int64) {
        self.id = id
        self.source = source
        self.isFolder = isFolder
        self.target = target
        self.most = most
    }
}

/// How the copy went.
public struct CopyOutcome: Codable, Equatable, Sendable {
    public enum End: String, Codable, Sendable { case done, notThere, tooLarge, tooMany, failed }
    public var id: String
    public var end: End
    public var size: Int64
    public var file: String?

    public init(id: String, end: End, size: Int64 = 0, file: String? = nil) {
        self.id = id
        self.end = end
        self.size = size
        self.file = file
    }
}

/// What Werf answers.
public struct LinkReply: Codable, Equatable, Sendable {
    /// The answer of a tool, or the text of a refusal.
    public var text: String?
    public var isError: Bool?
    public var copy: CopyOrder?

    public init(text: String? = nil, isError: Bool? = nil, copy: CopyOrder? = nil) {
        self.text = text
        self.isError = isError
        self.copy = copy
    }
}

/// The one answer that WerfLink gives by itself. It is the same as in `texts.json`; a test compares them.
public enum LinkTexts {
    public static let notRunning = "Werf is not running. Ask the user to start it."
}
