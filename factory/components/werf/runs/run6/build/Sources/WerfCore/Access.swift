import CryptoKit
import Foundation

// Only the user's own Enter, and values that widen access (6.5). This file is a barrier against
// other programs, so its answer in doubt is always no.

/// Where a press came from, as the app can tell.
public enum PressSource: Equatable, Sendable {
    /// A key or a click from the keyboard, the mouse or the trackpad itself.
    case real
    /// macOS marks it as sent by a program.
    case program
    /// No key and no click stands behind it, as when an access tool presses a button.
    case accessTool
}

public enum RealInput {
    /// Whether a press may give access or run a plan of a session.
    public static func accepts(_ source: PressSource, remoteIsAllowed: Bool) -> Bool {
        source == .real || remoteIsAllowed
    }
}

/// The settings that give more access when they are on.
public enum GuardedSetting: String, CaseIterable, Codable, Sendable {
    case claudeOn, terminalAccess, remoteInput, pluginsOn
    public var atStart: Bool { self == .claudeOn || self == .pluginsOn }
}

/// What the user last chose for these values. It is in the state folder, apart from the files that
/// another program or a restore may change.
public struct AccessMemory: Codable, Equatable, Sendable {
    public var settings: [String: Bool]
    /// Folders whose sessions are always allowed.
    public var always: Set<String>
    /// The SHA-256 of the target of every pinned item that the user added in Werf (6.10).
    public var pinned: Set<String>
    /// Every yes to a plugin that Werf recorded itself, by id: the fingerprints that it was for (S35).
    public var plugins: [String: String]

    public init(settings: [String: Bool] = [:], always: Set<String> = [], pinned: Set<String> = [], plugins: [String: String] = [:]) {
        self.settings = settings
        self.always = always
        self.pinned = pinned
        self.plugins = plugins
    }

    private static func fingerprint(_ target: PinnedItem.Target) -> String {
        SHA256.hash(data: Data(target.text.utf8)).map { ($0 < 16 ? "0" : "") + String($0, radix: 16) }.joined()
    }

    public mutating func add(_ items: some Sequence<PinnedItem>) { pinned.formUnion(items.map { Self.fingerprint($0.target) }) }
    /// Whether the user added it in Werf. Any other program can write in the file of the workspaces.
    public func isOwn(_ item: PinnedItem) -> Bool { pinned.contains(Self.fingerprint(item.target)) }
    /// Forgets the items that no workspace has any more.
    public mutating func keepOnly(_ items: some Sequence<PinnedItem>) { pinned.formIntersection(items.map { Self.fingerprint($0.target) }) }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        settings = (try? values.decode([String: Bool].self, forKey: .settings)) ?? [:]
        always = (try? values.decode(Set<String>.self, forKey: .always)) ?? []
        pinned = (try? values.decode(Set<String>.self, forKey: .pinned)) ?? []
        plugins = (try? values.decode([String: String].self, forKey: .plugins)) ?? [:]
    }

    public subscript(setting: GuardedSetting) -> Bool {
        get { settings[setting.rawValue] ?? setting.atStart }
        set { settings[setting.rawValue] = newValue }
    }

    public struct Verdict: Equatable, Sendable {
        /// The values that count now.
        public var settings: [GuardedSetting: Bool] = [:]
        public var always: Set<ItemPath> = []
        public init() {}
        /// Settings that a file switched on without the user.
        public var widened: [GuardedSetting] = []
        /// Folders that a file put on the list without the user.
        public var added: [ItemPath] = []
    }

    /// Compares what the files say with what the user chose. More access keeps the safe value; less
    /// access counts at once, and is remembered as the new choice.
    public mutating func judge(settings file: DataDocument, permissions: DataDocument) -> Verdict {
        var verdict = Verdict()
        for setting in GuardedSetting.allCases {
            let wanted = file[setting.rawValue]?["value"]?.bool ?? setting.atStart
            if wanted, !self[setting] {
                verdict.widened.append(setting)
                verdict.settings[setting] = false
            } else {
                self[setting] = wanted
                verdict.settings[setting] = wanted
            }
        }
        let folders = permissions.alwaysFolders
        always.formIntersection(folders.map(\.absolute))
        for folder in folders {
            if always.contains(folder.absolute) { verdict.always.insert(folder) } else { verdict.added.append(folder) }
        }
        return verdict
    }
}

/// `permissions.json` (5.3).
extension DataDocument {
    public var alwaysFolders: [ItemPath] {
        entries.filter { $0["kind"]?.text == "alwaysFolder" }.compactMap { $0["folder"]?.text.flatMap(ItemPath.init(absolute:)) }
    }

    public mutating func allowAlways(_ folder: ItemPath, now: Date) {
        set(DataEntry(id: "always:\(folder.absolute)", ["kind": "alwaysFolder", "folder": .string(folder.absolute)]), now: now)
    }

    public mutating func removeAlways(_ folder: ItemPath) {
        for entry in entries
        where entry["kind"]?.text == "alwaysFolder" && entry["folder"]?.text.flatMap(ItemPath.init(absolute:)) == folder {
            remove(entry.id)
        }
    }

    /// Whether Werf added its plugin to Claude Code for sessions in other apps.
    public var isConnected: Bool { self["connected"]?["on"]?.bool == true }
    public mutating func setConnected(_ isOn: Bool, now: Date) {
        set(DataEntry(id: "connected", ["kind": "plugin", "on": .bool(isOn)]), now: now)
    }

    /// Whether the user was already asked to connect sessions in other apps (US-19/AC17).
    public var wasOffered: Bool { self["offered"]?["on"]?.bool == true }
    public mutating func setOffered(now: Date) { set(DataEntry(id: "offered", ["kind": "plugin", "on": .bool(true)]), now: now) }
}

extension JSONValue: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) { self = .string(value) }
}
