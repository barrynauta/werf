import Foundation

// Claude sessions on this Mac: their list (US-18) and who may ask Werf something (US-19, 6.4).

public enum SessionState: String, Codable, Sendable, CaseIterable {
    case working, turn, asks, finished, unknown
    /// Who needs the user stands first.
    var rank: Int {
        switch self {
        case .asks: 0
        case .turn: 1
        case .working: 2
        case .unknown: 3
        case .finished: 4
        }
    }
}

/// A process that cannot be mixed up with a later one that gets the same number.
public struct ProcessKey: Hashable, Codable, Sendable {
    public var pid: Int32
    /// Microseconds since 1970.
    public var start: Int64

    public init(pid: Int32, start: Int64) {
        self.pid = pid
        self.start = start
    }
}

/// One file of Claude Code, `<pid>.json` (5.7). The format is not documented, so every field that is
/// missing or odd makes the state unknown, and nothing else.
public struct SessionFile: Equatable, Sendable {
    public var pid: Int32
    public var id: String?
    public var folder: ItemPath?
    public var name: String?
    public var state: SessionState
    public var updated: Date?

    /// Nothing for a file that is no session that a person can see.
    public init?(name file: String, _ data: Data) {
        guard file.hasSuffix(".json"), let number = Int32(file.dropLast(5)), number > 0 else { return nil }
        pid = number
        state = .unknown
        guard case .object(let fields)? = try? WerfJSON.decode(JSONValue.self, from: data) else { return }
        if let kind = fields["kind"]?.text, !["interactive", "bg"].contains(kind) { return nil }
        id = fields["sessionId"]?.text
        folder = fields["cwd"]?.text.flatMap(ItemPath.init(absolute:))
        name = fields["name"]?.text.flatMap { $0.isEmpty ? nil : $0 }
        updated = fields["updatedAt"]?.double.map { Date(timeIntervalSince1970: $0 / 1000) }
        state =
            switch fields["status"]?.text {
            case "busy", "shell": .working
            case "idle": .turn
            case "waiting": .asks
            default: .unknown
            }
    }
}

/// What a hook of a session told (5.5).
public struct HookReport: Codable, Equatable, Sendable {
    public enum Event: String, Codable, Sendable {
        case preToolUse = "PreToolUse"
        case postToolUse = "PostToolUse"
        case postToolUseFailure = "PostToolUseFailure"
        case permissionRequest = "PermissionRequest"
        case notification = "Notification"
        case sessionStart = "SessionStart"
        case stop = "Stop"
        case stopFailure = "StopFailure"
        case interrupt = "Interrupt"
        case sessionEnd = "SessionEnd"
        var endsTurn: Bool { [.stop, .stopFailure, .interrupt, .sessionEnd].contains(self) }
    }
    public var event: Event
    public var session: String
    public var folder: ItemPath?
    public var tool: String?
    public var use: String?
    public var file: ItemPath?
    public var command: String?
    public var source: String?
    public var notification: String?

    public init(_ event: Event, session: String, folder: ItemPath? = nil) {
        self.event = event
        self.session = session
        self.folder = folder
    }

    /// Reads what Claude Code gives a hook. Nothing for an event that Werf does not know.
    public init?(hook data: Data) {
        guard case .object(let fields)? = try? WerfJSON.decode(JSONValue.self, from: data),
            let event = fields["hook_event_name"]?.text.flatMap(Event.init), let session = fields["session_id"]?.text
        else { return nil }
        self.init(event, session: session, folder: fields["cwd"]?.text.flatMap(ItemPath.init(absolute:)))
        tool = fields["tool_name"]?.text
        use = fields["tool_use_id"]?.text
        if case .object(let input)? = fields["tool_input"] {
            file = (input["file_path"] ?? input["notebook_path"])?.text.flatMap { text in
                ItemPath(absolute: text) ?? folder.flatMap { ItemPath(absolute: "\($0.absolute)/\(text)") }
            }
            command = input["command"]?.text
        }
        source = fields["source"]?.text
        notification = fields["notification_type"]?.text
    }

    /// A tool that writes a file itself, so that Werf knows which one.
    public var editsFile: Bool { file != nil && ["Edit", "Write", "MultiEdit", "NotebookEdit"].contains(tool ?? "") }
    public var runsCommand: Bool { tool == "Bash" }
    var asksUser: Bool { tool == "AskUserQuestion" || tool == "ExitPlanMode" }
}

/// One session as the sidebar shows it.
public struct Session: Codable, Equatable, Sendable, Identifiable {
    public var key: ProcessKey
    /// The conversation now. It changes with `/clear`.
    public var conversation: String?
    /// The conversations of this process, the first one first. Its changes are in all of them.
    public var conversations: [String] = []
    public var folder: ItemPath?
    /// Where it was started, from its own report; only this counts for "always allow" (6.4).
    public var startFolder: ItemPath?
    /// Whether its first start report came: a later one never changes the start folder (C1).
    public var hadStart: Bool?
    public var name: String?
    public var state = SessionState.unknown
    public var app: String?
    public var ended: Date?

    public var id: ProcessKey { key }

    public init(key: ProcessKey) { self.key = key }

    /// Plain text of at most 80 characters (P10).
    public var title: String { ItemName.visible(String((name ?? folder?.name ?? "").prefix(80))) }

    fileprivate mutating func note(conversation id: String?) {
        guard let id, !id.isEmpty else { return }
        conversation = id
        if !conversations.contains(id) { conversations.append(id) }
    }
}

/// All sessions that Werf knows of, from their files and from the reports of their hooks.
public struct SessionBook: Equatable, Sendable {
    public static let keptAfterEnd: TimeInterval = 86_400

    public private(set) var sessions: [ProcessKey: Session] = [:]
    /// Processes with a question open, as a hook said.
    private var asking: Set<ProcessKey> = []
    /// What the file said last, apart from an open question.
    private var fileState: [ProcessKey: SessionState] = [:]
    /// When a report gave the newest conversation, for a file can still hold the old one.
    private var reported: [ProcessKey: Date] = [:]
    public var isUnreadable = false

    public init(kept: [Session] = []) {
        for session in kept where session.ended != nil { sessions[session.key] = session }
    }

    /// Takes over what the session files say now. `living` are the processes that these files name.
    public mutating func read(_ files: [(file: SessionFile, key: ProcessKey, app: String?)], isAlive: (ProcessKey) -> Bool, now: Date) {
        var seen: Set<ProcessKey> = []
        for (file, key, app) in files {
            seen.insert(key)
            var session = sessions[key] ?? Session(key: key)
            // A report that is newer than the file knows the conversation better.
            if reported[key].map({ file.updated ?? .distantPast >= $0 }) ?? true || session.conversation == nil {
                session.note(conversation: file.id)
            }
            if let folder = file.folder { session.folder = folder }
            if let name = file.name { session.name = name }
            session.app = app ?? session.app
            session.ended = nil
            fileState[key] = file.state
            sessions[key] = session
            settle(key)
        }
        for key in sessions.keys where sessions[key]?.ended == nil {
            if !isAlive(key) { end(key, now: now) } else if !seen.contains(key) {
                fileState[key] = nil
                settle(key)
            }
        }
        forget(now: now)
    }

    private mutating func end(_ key: ProcessKey, now: Date) {
        sessions[key]?.ended = now
        sessions[key]?.state = .finished
        asking.remove(key)
        fileState[key] = nil
        reported[key] = nil
    }

    /// Sessions that ended more than a day ago go away.
    public mutating func forget(now: Date) {
        for (key, session) in sessions where session.ended.map({ now.timeIntervalSince($0) > Self.keptAfterEnd }) == true {
            sessions[key] = nil
        }
    }

    private mutating func settle(_ key: ProcessKey) {
        sessions[key]?.state = asking.contains(key) ? .asks : fileState[key] ?? .unknown
    }

    /// A hook report counts only while it says that a question is open; for the rest the file counts.
    /// `isWhereItRuns` says whether a folder is the one that macOS gives for the process now. The start folder
    /// counts for "Always allow", so it is taken once, from the first report, and only when macOS agrees (C1).
    /// Answers false when a start report was not taken for that reason.
    @discardableResult
    public mutating func take(
        _ report: HookReport, from key: ProcessKey, app: String?, now: Date, isWhereItRuns: (ItemPath) -> Bool = { _ in true }
    ) -> Bool {
        var isTaken = true
        var session = sessions[key] ?? Session(key: key)
        session.note(conversation: report.session)
        reported[key] = now
        session.app = session.app ?? app
        if session.folder == nil { session.folder = report.folder }
        if report.event == .sessionStart, ["startup", "resume"].contains(report.source ?? ""), session.startFolder == nil,
            session.hadStart != true
        {
            session.hadStart = true
            if let folder = report.folder, isWhereItRuns(folder) { session.startFolder = folder } else { isTaken = false }
        }
        sessions[key] = session
        switch report.event {
        case .permissionRequest: asking.insert(key)
        case .preToolUse where report.asksUser: asking.insert(key)
        case .notification where report.notification == "permission_prompt" || report.notification == "elicitation_dialog":
            asking.insert(key)
        case .postToolUse, .postToolUseFailure, .stop, .stopFailure, .interrupt, .sessionEnd, .sessionStart: asking.remove(key)
        default: break
        }
        settle(key)
        return isTaken
    }

    /// How many sessions wait for the user: for the next words, or for an answer (AD-17).
    public var waiting: Int { sessions.values.count { $0.state == .turn || $0.state == .asks } }

    /// The list of the sidebar.
    public var list: [Session] {
        sessions.values.sorted { one, other in
            if one.state != other.state { return one.state.rank < other.state.rank }
            if one.title != other.title { return one.title.localizedStandardCompare(other.title) == .orderedAscending }
            return one.key.pid < other.key.pid
        }
    }

    public var finished: [Session] { sessions.values.filter { $0.ended != nil }.sorted { $0.key.pid < $1.key.pid } }
}

// MARK: - Who may ask

/// The program that calls Werf, as macOS tells who it is (6.4).
public struct Caller: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case claude
        /// It is not Claude Code as Anthropic signed it; the name is that of its process.
        case unknown(String)
    }
    public var key: ProcessKey
    public var kind: Kind
    /// It came from the shell of a tab in Werf, so the user opened it.
    public var isInTab: Bool

    public init(key: ProcessKey, kind: Kind, isInTab: Bool = false) {
        self.key = key
        self.kind = kind
        self.isInTab = isInTab
    }
}

public enum Permission: String, Sendable { case none, asked, allowed, refused }

/// The permission of each running process (3.2). It ends with the process.
public struct Gate: Equatable, Sendable {
    public enum Answer: Equatable, Sendable {
        case allowed
        /// Not allowed; `isNew` says that the user must be asked now.
        case ask(isNew: Bool)
        case refused
        case off
    }

    public private(set) var given: [ProcessKey: Permission] = [:]

    public init() {}

    public mutating func answer(
        _ caller: Caller, startFolder: ItemPath?, isOn: Bool, always: Set<ItemPath>
    ) -> Answer {
        guard isOn else { return .off }
        switch given[caller.key] ?? .none {
        case .refused: return .refused
        case .allowed: return .allowed
        case .asked: 
            // The folder may have come on the list meanwhile, by the user's own hand.
            if isAlways(caller, startFolder, always) { break }
            return .ask(isNew: false)
        case .none: break
        }
        guard caller.kind == .claude, caller.isInTab || isAlways(caller, startFolder, always) else {
            given[caller.key] = .asked
            return .ask(isNew: true)
        }
        given[caller.key] = .allowed
        return .allowed
    }

    private func isAlways(_ caller: Caller, _ startFolder: ItemPath?, _ always: Set<ItemPath>) -> Bool {
        caller.kind == .claude && startFolder.map(always.contains) == true
    }

    public mutating func allow(_ key: ProcessKey) { given[key] = .allowed }
    /// Also takes a permission back: the process stays refused until it ends.
    public mutating func refuse(_ key: ProcessKey) { given[key] = .refused }
    public mutating func forget(_ key: ProcessKey) { given[key] = nil }
    public var allowed: [ProcessKey] { given.filter { $0.value == .allowed }.map(\.key) }
}
