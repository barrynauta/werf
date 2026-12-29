import Foundation

/// The texts of the interface, by the keys of `texts.json` (NAT-13).
public struct Texts: Sendable {
    private let table: [String: String]
    public var locale: Locale
    public var timeZone: TimeZone

    public init(_ table: [String: String], locale: Locale = .current, timeZone: TimeZone = .current) {
        self.table = table
        self.locale = locale
        self.timeZone = timeZone
    }

    public func has(_ key: String) -> Bool { table[key] != nil }

    /// A text with its values filled in. A value is never read as a template itself.
    public subscript(key: String, values: [String: String]) -> String {
        guard let template = table[key] else { return key }
        var rest = template[...]
        var result = ""
        while let open = rest.firstIndex(of: "{"), let close = rest[open...].firstIndex(of: "}") {
            let name = String(rest[rest.index(after: open)..<close])
            result += rest[..<open] + (values[name] ?? "{\(name)}")
            rest = rest[rest.index(after: close)...]
        }
        return result + rest
    }

    public subscript(message: Message) -> String { self[message.key, message.values] }
    public subscript(key: String) -> String { self[key, [:]] }

    /// The key of a text that has a form for one, such as `status.items.one`.
    public func key(_ key: String, _ count: Int) -> String {
        count == 1 && has("\(key).one") ? "\(key).one" : count > 1 && has("\(key).many") ? "\(key).many" : key
    }

    public func items(_ count: Int) -> String { self[key("common.items", count), ["n": number(count)]] }

    /// One item by its name, more by their number.
    public func what(_ names: [String]) -> String {
        names.count == 1 ? ItemName.visible(names[0]) : items(names.count)
    }

    public func number(_ count: Int) -> String { count.formatted(.number.locale(locale)) }

    /// Sizes as macOS counts them, 1 KB is 1,000 bytes, with one decimal from 1 MB on (P9).
    public func size(_ bytes: Int64) -> String {
        if bytes < 1000 { return bytes == 1 ? "1 byte" : "\(bytes) bytes" }
        let units = ["KB", "MB", "GB", "TB", "PB"]
        var value = Double(bytes) / 1000
        var unit = 0
        while unit < units.count - 1, unit == 0 ? value.rounded() >= 1000 : (value * 10).rounded() >= 10_000 {
            value /= 1000
            unit += 1
        }
        let digits = unit == 0 ? 0 : 1
        return "\(value.formatted(.number.precision(.fractionLength(digits)).locale(locale))) \(units[unit])"
    }

    // MARK: Dates

    private var style: Date.FormatStyle { Date.FormatStyle(locale: locale, timeZone: timeZone) }

    public func time(_ date: Date) -> String { date.formatted(style.hour().minute()) }
    public func day(_ date: Date) -> String { date.formatted(style.day().month(.abbreviated).year()) }

    /// "Today, 14:00", "Yesterday, 09:12", "18 Nov 2025, 09:12". In a narrow column the time goes.
    public func date(_ date: Date, now: Date, isNarrow: Bool = false) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let days = calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)
        ).day
        let time = time(date)
        let named = days == 0 ? "item.today" : days == 1 ? "item.yesterday" : nil
        if let named {
            let text = self[named, ["time": time]]
            return isNarrow ? String(text.prefix { $0 != "," }) : text
        }
        return isNarrow ? day(date) : "\(day(date)), \(time)"
    }

    /// The whole date with seconds, for the text under the pointer.
    public func fullDate(_ date: Date) -> String {
        "\(date.formatted(style.weekday(.wide).day().month(.wide).year())), \(date.formatted(style.hour().minute().second()))"
    }

    /// A rounded time that is left: "4 minutes".
    public func duration(_ seconds: Double) -> String {
        let rounded = seconds < 60 ? max((seconds / 10).rounded(.up) * 10, 10) : (seconds / 60).rounded() * 60
        let units: Set<Duration.UnitsFormatStyle.Unit> = rounded < 60 ? [.seconds] : [.hours, .minutes]
        return Duration.seconds(rounded).formatted(.units(allowed: units, width: .wide).locale(locale))
    }
}

/// A text key with its values: what to say, apart from how it is shown.
public struct Message: Equatable, Sendable {
    public var key: String
    public var values: [String: String]

    public init(_ key: String, _ values: [String: String] = [:]) {
        self.key = key
        self.values = values
    }
}

/// Why an item was left alone, in the words of `reason.*` (4.10, P4).
public enum Reasons {
    /// What the app knows besides the result of the run.
    public struct Context: Sendable {
        public var isUndo = false
        public var kind: StepKind = .copy
        public var disk = ""
        /// The user may not write in the folder where the item should go.
        public var targetIsReadOnly = false
        /// The item itself is locked, or belongs to another user.
        public var isLocked = false
        public var trashWasEmptied = false
        public var wasDeletedNow = false

        public init() {}
    }

    public static func message(_ code: ErrorCode?, _ detail: ErrorDetail?, _ context: Context) -> Message {
        let key: String =
            switch detail {
            case .blocked: "blocked"
            case .placeTaken: "placeTaken"
            case .itemChanged: "changed"
            case .itemGone where context.wasDeletedNow: "deletedNow"
            case .itemGone where context.trashWasEmptied: "trashEmptied"
            case .itemGone, .originalGone: "gone"
            case .driveGone: "diskGone"
            case .backAgain: "back"
            case .noTrash: "noTrash"
            default: key(code, context)
            }
        switch key {
        case "noTrash", "linkNotKept": return Message("reason.\(key)", ["disk": context.disk])
        case "unknown": return Message("reason.unknown", ["code": code?.rawValue ?? "?"])
        default: return Message("reason.\(key)")
        }
    }

    private static func key(_ code: ErrorCode?, _ context: Context) -> String {
        switch code {
        case nil: "skipped"
        case .noAccess:
            context.isLocked ? "locked" : context.targetIsReadOnly ? "noAccessTarget" : "noAccess"
        case .gone:
            context.wasDeletedNow ? "deletedNow" : context.trashWasEmptied ? "trashEmptied" : "gone"
        case .nameClash: context.isUndo ? "placeTaken" : "nameTaken"
        case .diskFull: "diskFull"
        case .cannotKeep: context.kind == .setTags ? "unknown" : "linkNotKept"
        case .driveUnavailable: "diskGone"
        case .noTrash: "noTrash"
        case .changedSince: "changed"
        case .downloadFailed: "notDownloaded"
        case .compareUnreadable: "noAccess"
        default: "unknown"
        }
    }

    /// What recovery did with an item, in the words of `recover.state.*` (D6).
    public static func recovered(_ item: ItemResult, _ kind: StepKind, app: String?) -> Message {
        if item.reason == .nothingReceived { return Message("recover.state.notArrived", ["app": app ?? ""]) }
        let place = (item.target ?? item.source)?.parent.name ?? ""
        switch item.found {
        case .cleaned:
            return Message([.move, .rename, .trash].contains(kind) ? "recover.state.notMoved" : "recover.state.notCopied")
        case .completed: return Message("recover.state.finished")
        case .putBack: return Message("recover.state.putBack")
        case .bothKept:
            guard let old = item.keptAs else { return Message("recover.state.both") }
            return Message("recover.state.twoItems", ["name": old.name])
        case .untouched, nil:
            if item.reason == nil, item.state == .pending {
                return Message([.move, .rename, .trash].contains(kind) ? "recover.state.notMoved" : "recover.state.notCopied")
            }
            return Message("recover.state.unknown", ["folder": place])
        }
    }
}
