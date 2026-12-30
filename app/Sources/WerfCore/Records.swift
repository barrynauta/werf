import Foundation

/// One action of the user in the list of recent moves, with its items (SC7).
public struct MoveGroup: Equatable, Sendable, Identifiable {
    public var run: RunID
    public var entries: [MoveEntry]
    public var id: RunID { run }
    public var time: Date { entries[0].time }
    public var kind: MoveEntry.Kind { entries[0].kind }

    /// The actions, the newest first, from entries in that order.
    public static func groups(_ entries: [MoveEntry], filter: String = "") -> [MoveGroup] {
        var groups: [MoveGroup] = []
        var index: [RunID: Int] = [:]
        for entry in entries
        where filter.isEmpty || WordMatch.matches(filter, entry.source.name) || WordMatch.matches(filter, entry.target.name) {
            if let at = index[entry.run] {
                groups[at].entries.append(entry)
            } else {
                index[entry.run] = groups.count
                groups.append(MoveGroup(run: entry.run, entries: [entry]))
            }
        }
        return groups
    }
}

/// The events about who may do what (OWT-A09).
public enum SecurityCode: String, Sendable { case callRefused, permissionGiven, permissionTakenBack, notRealRefused, contentsGiven, accessRefused, startRefused, listenerRefused, pluginApproved, pluginTakenBack, pluginOn, pluginOff }

/// A line of the log: what happened and how it ended, never a name, a path or contents (WRF-R58).
public struct LogLine: Encodable, Equatable, Sendable {
    public enum Result: String, Encodable, Sendable { case done, skipped, failed, cancelled, refused }

    public var time: Date
    public var kind: String
    public var result: Result
    public var count: Int
    public var code: ErrorCode?
    /// What a line of the kind `security` is about.
    public var security: SecurityCode?
    public var ms: Int
    /// The id of a plugin, and which kind of its parts, for a line of the kind `plugin`.
    public var plugin: String?
    public var pluginKind: PluginKind?

    public init(time: Date, kind: String, result: Result, count: Int = 0, code: ErrorCode? = nil, ms: Int = 0) {
        self.time = time
        self.kind = kind
        self.result = result
        self.count = count
        self.code = code
        self.ms = ms
    }

    public static func security(_ code: SecurityCode, _ result: Result, time: Date) -> LogLine {
        var line = LogLine(time: time, kind: "security", result: result, count: 1)
        line.security = code
        return line
    }

    /// A call of a plugin, or why there was none.
    public static func plugin(
        _ id: String, _ kind: PluginKind?, _ result: Result, count: Int, code: ErrorCode? = nil, ms: Int = 0, time: Date
    ) -> LogLine {
        var line = LogLine(time: time, kind: "plugin", result: result, count: count, code: code, ms: ms)
        (line.plugin, line.pluginKind) = (id, kind)
        return line
    }

    /// The same event for the log of macOS (6.9): no name and no path either.
    public var plain: String {
        "kind=\(kind) result=\(result.rawValue) code=\(code?.rawValue ?? security?.rawValue ?? "none") count=\(count)"
    }

    private enum CodingKeys: CodingKey { case time, kind, result, count, code, ms, plugin, pluginKind }

    public func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(time, forKey: .time)
        try values.encode(kind, forKey: .kind)
        try values.encode(result, forKey: .result)
        try values.encode(count, forKey: .count)
        try values.encode(code?.rawValue ?? security?.rawValue, forKey: .code)
        try values.encode(ms, forKey: .ms)
        try values.encodeIfPresent(plugin, forKey: .plugin)
        try values.encodeIfPresent(pluginKind, forKey: .pluginKind)
    }

    /// The lines of a run: one for each kind of end that its items had.
    public static func lines(_ result: RunResult, kind: String, time: Date) -> [LogLine] {
        func end(_ item: ItemResult) -> Result? {
            switch item.state {
            case .done: .done
            case .skipped: .skipped
            case .failed, .interrupted: .failed
            case .cancelled: .cancelled
            case .pending, .running: nil
            }
        }
        var lines: [LogLine] = []
        for item in result.items {
            guard let end = end(item) else { continue }
            if let index = lines.firstIndex(where: { $0.result == end && $0.code == item.reason }) {
                lines[index].count += 1
            } else {
                lines.append(
                    LogLine(
                        time: time, kind: kind, result: end, count: 1, code: item.reason, ms: Int(result.seconds * 1000)))
            }
        }
        return lines
    }
}
