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

/// How a tab of the lower area says that its session needs the user (US-56).
public enum TabCall: String, Equatable, Sendable {
    /// It asks something: the whole tab glows, slowly.
    case asks
    /// The question stands in the tab where the user is, so nothing moves.
    case asksHere
    /// It was working and is ready, and the user has not looked since.
    case ready

    public init?(_ state: SessionState?, isHere: Bool, isUnseen: Bool) {
        switch state {
        case .asks: self = isHere ? .asksHere : .asks
        case .turn where isUnseen: self = .ready
        default: return nil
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

/// The address that a terminal gives each of its tabs, so that another program can bring that tab to the front.
public enum TabAddress {
    /// The name of the value that Warp gives every program in a tab.
    public static let warp = "WARP_FOCUS_URL"

    /// The program in the tab could have changed the value, so only the exact form of Warp counts: it can bring
    /// a tab to the front, and nothing else.
    public static func inWarp(_ value: String?) -> URL? {
        let start = "warp://session/"
        guard let value, value.hasPrefix(start) else { return nil }
        let id = value.dropFirst(start.count)
        guard id.count == 32, id.allSatisfy({ $0.isASCII && $0.isHexDigit }) else { return nil }
        return URL(string: value)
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
    /// A program started it with `claude -p` or the Agent SDK, so nobody can talk to it (US-18/AC13).
    public var isFromProgram = false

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
        // `sdk-cli`, `sdk-ts`, `sdk-py`. Any other word, or none, may be a person's.
        isFromProgram = fields["entrypoint"]?.text?.hasPrefix("sdk-") == true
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

    /// Where a command does its work: the folder that it starts in, or the one that it first goes to with `cd`.
    /// Only a plain `cd` counts. What the shell would still have to work out leaves the folder that it starts in.
    public func workFolder(_ start: ItemPath) -> ItemPath {
        let start = folder ?? start
        guard let command = command?.trimmingCharacters(in: .whitespacesAndNewlines), command.hasPrefix("cd ") else { return start }
        var rest = command.dropFirst(3).drop { $0 == " " }
        var word = ""
        if let quote = rest.first, quote == "\"" || quote == "'" {
            rest = rest.dropFirst()
            guard let end = rest.firstIndex(of: quote) else { return start }
            word = String(rest[..<end])
            rest = rest[rest.index(after: end)...]
            guard quote == "'" || !word.contains(where: { "$`\\".contains($0) }) else { return start }
        } else {
            word = String(rest.prefix { !" ;&|\n".contains($0) })
            rest = rest.dropFirst(word.count)
            guard !word.contains(where: { "$`\\*?[]{}()<>~\"'".contains($0) }) else { return start }
        }
        rest = rest.drop { $0 == " " }
        guard !word.isEmpty, word != "-", rest.isEmpty || rest.hasPrefix("&&") || rest.hasPrefix(";") || rest.hasPrefix("\n") else { return start }
        var parts = word.hasPrefix("/") ? [] : start.parts
        for part in word.split(separator: "/") where part != "." {
            if part == ".." { _ = parts.popLast() } else { parts.append(String(part)) }
        }
        return ItemPath(absolute: "/" + parts.joined(separator: "/")) ?? start
    }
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
    /// Started by a program: known for its permission and its changes, but not in the list (US-18/AC13).
    public var isFromProgram: Bool?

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
            // Never back: a file that is half written says nothing about it.
            if file.isFromProgram { session.isFromProgram = true }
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
        replaceFinished()
        forget(now: now)
    }

    /// A conversation that goes on in another process, as after `claude --resume`, has one row: that of the newer
    /// process (US-59/AC1). Two that run both stay.
    private mutating func replaceFinished() {
        for old in finished {
            guard let conversation = old.conversation, let ended = old.ended else { continue }
            let hasNewer = shown.contains { new in
                guard new.key != old.key, new.conversations.contains(conversation) else { return false }
                guard let end = new.ended else { return true }
                return (end, new.key.start, new.key.pid) > (ended, old.key.start, old.key.pid)
            }
            if hasNewer { sessions[old.key] = nil }
        }
    }

    /// Takes a finished session out of the list. Its conversation stays with Claude Code, and its changes with Werf (US-59/AC6).
    @discardableResult
    public mutating func remove(_ key: ProcessKey) -> Bool {
        guard sessions[key]?.ended != nil else { return false }
        sessions[key] = nil
        return true
    }

    /// Takes out all finished sessions of the list, and says how many (US-59/AC5).
    @discardableResult
    public mutating func clearFinished() -> Int {
        let all = finished
        for session in all { remove(session.key) }
        return all.count
    }

    private mutating func end(_ key: ProcessKey, now: Date) {
        sessions[key]?.ended = now
        sessions[key]?.state = .finished
        asking.remove(key)
        fileState[key] = nil
        reported[key] = nil
    }

    /// Sessions that ended more than a day ago go away; one of a program goes at the next look, when its end was handled.
    public mutating func forget(now: Date) {
        for (key, session) in sessions {
            guard let ended = session.ended, now.timeIntervalSince(ended) > (session.isFromProgram == true ? 0 : Self.keptAfterEnd) else { continue }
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
    public var waiting: Int { shown.count { $0.state == .turn || $0.state == .asks } }

    /// What a person can talk to.
    private var shown: [Session] { sessions.values.filter { $0.isFromProgram != true } }

    /// The list of the sidebar.
    public var list: [Session] {
        shown.sorted { one, other in
            if one.state != other.state { return one.state.rank < other.state.rank }
            if one.title != other.title { return one.title.localizedStandardCompare(other.title) == .orderedAscending }
            return one.key.pid < other.key.pid
        }
    }

    public var finished: [Session] { shown.filter { $0.ended != nil }.sorted { $0.key.pid < $1.key.pid } }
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
