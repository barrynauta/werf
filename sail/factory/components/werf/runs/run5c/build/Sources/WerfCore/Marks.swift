import Foundation

/// What changed in a folder since the user last looked (US-41). Only the date of the last visit is
/// kept, never a list of what was in the folder.
public struct VisitMarks: Equatable, Sendable {
    /// The items with a mark, by name.
    public var names: Set<String> = []
    /// More than half changed: a line says how many, and no item has a mark.
    public var count: Int?

    public static let seconds = 10.0
    public static let fades = 2.0

    public init() {}

    /// `now` is the clock: a date in the future says nothing about a visit, else such an item would be marked
    /// at every one. A day of room is for clocks that differ.
    public init(_ entries: [FolderEntry], since visit: Date?, own: [OwnChange], now: Date) {
        guard let visit else { return }
        let own = Dictionary(own.map { ($0.name, $0.date) }) { max($0, $1) }
        let changed = entries.filter { entry in
            guard let date = [entry.changed, entry.added].compactMap(\.self).filter({ $0 < now + 86_400 }).max(), date > visit else { return false }
            return own[entry.name].map { date.timeIntervalSince($0) > 0.0005 } ?? true
        }
        if changed.count * 2 > entries.count { count = changed.count } else { names = Set(changed.map(\.name)) }
    }

    /// How strong a mark is after some seconds, from 1 down to 0. Without motion it is there or not.
    public static func strength(after seconds: Double, reducesMotion: Bool) -> Double {
        if seconds >= Self.seconds { return 0 }
        return reducesMotion ? 1 : min((Self.seconds - seconds) / fades, 1)
    }
}

extension FolderEntry {
    /// When the contents changed or the item came into the folder.
    public var lastChange: Date? { [changed, added].compactMap(\.self).max() }
}

/// An item that Werf itself changed for the user, with the dates that it had then.
public struct OwnChange: Equatable, Sendable {
    public var name: String
    public var date: Date

    public init(name: String, date: Date) {
        self.name = name
        self.date = date
    }

    public static let most = 200
}

/// The lens that shows one thing about all items (US-40).
public enum Lens: String, CaseIterable, Codable, Sendable {
    case size, age, git

    public var textKey: String { "lens.\(rawValue)" }
}

public enum LensRule {
    /// How long ago, in whole days of the calendar. A day less than 0 is in the future.
    public static func days(_ date: Date, now: Date, zone: TimeZone) -> Int {
        if date > now { return -1 }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
    }

    /// The age in words: days up to 2 months, months up to 2 years, then years.
    public static func age(_ days: Int) -> (key: String, count: Int) {
        switch days {
        case ..<0: ("age.future", 0)
        case 0: ("age.today", 0)
        case 1: ("age.days.one", 1)
        case ..<60: ("age.days", days)
        case ..<730: ("age.months", days * 12 / 365)
        default: ("age.years", days / 365)
        }
    }

    /// How much of the fading a row gets: 0 for today and the future, 1 for a year and more.
    public static func fading(_ days: Int) -> Double { min(max(Double(days) / 365, 0), 1) }

    /// The share of the largest item, for the bar behind a name.
    public static func bar(_ size: Int64?, largest: Int64) -> Double? {
        guard let size else { return nil }
        return largest > 0 ? min(max(Double(size) / Double(largest), 0), 1) : 0
    }
}

/// Where the duck stands (US-42).
public enum Duck {
    public static let lowestPane = 260.0
    public static let afterSeconds = 10.0

    /// In an empty folder, not where a filter leaves nothing, where all items are hidden, or in the Trash.
    public static func isInPane(items: Int, hasFilter: Bool, isTrash: Bool, height: Double) -> Bool {
        items == 0 && !hasFilter && !isTrash && height >= lowestPane
    }

    public static func isAtCopy(seconds: Double) -> Bool { seconds >= afterSeconds }
}
