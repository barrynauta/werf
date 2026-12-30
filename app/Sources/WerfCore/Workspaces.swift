import Foundation

// The folders, files, apps and web pages of a project under one name (US-34, D30).

public struct PinnedItem: Equatable, Sendable, Identifiable {
    public enum Target: Hashable, Sendable {
        case item(ItemPath)
        /// The address as it is in the file. Only one of the web may be opened.
        case address(String)
        /// A terminal or a Claude session with its folder, and the part of the lower area that it stands in (US-62).
        case tab(LowerTab, half: Int)

        /// What the fingerprint of the item is made of (6.10).
        public var text: String {
            switch self {
            case .item(let path): path.absolute
            case .address(let address): address
            case .tab(let tab, _): [tab.kind.rawValue, tab.conversation, tab.folder.absolute].compactMap { $0 }.joined(separator: " ")
            }
        }
    }

    public var id: String
    public var target: Target
    public var note: String

    public init(id: String = UUID().uuidString.lowercased(), _ target: Target, note: String = "") {
        self.id = id
        self.target = target
        self.note = note
    }

    /// A tab of the lower area, under its own id, so that Werf knows whether it is open.
    public init?(_ tab: LowerTab, half: Int, note: String = "") {
        guard tab.kind.hasProgram else { return nil }
        var tab = tab
        tab.hasEnded = false
        self.init(id: tab.id, .tab(tab, half: half), note: note)
    }

    public var tab: LowerTab? { if case .tab(let tab, _) = target { tab } else { nil } }

    private static func tab(_ id: String, _ fields: [String: JSONValue]) -> (LowerTab, Int)? {
        guard let kind = fields["tab"]?.text.flatMap(LowerTab.Kind.init(rawValue:)), kind.hasProgram,
            let folder = fields["folder"]?.text.flatMap(ItemPath.init(absolute:))
        else { return nil }
        // Any program can write in this file, and a conversation becomes a word of a command: only a UUID is one.
        let conversation = fields["conversation"]?.text.flatMap { UUID(uuidString: $0) }?.uuidString.lowercased()
        let tab = LowerTab(
            id: id, kind: kind, folder: folder, stays: fields["stays"]?.bool ?? false, conversation: kind == .claude ? conversation : nil,
            name: fields["name"]?.text.flatMap(LowerTab.cleaned), sessionName: fields["sessionName"]?.text.flatMap(LowerTab.cleaned))
        let half = Int(fields["half"]?.int ?? 0)
        return (tab, (0..<LowerArea.mostHalves).contains(half) ? half : 0)
    }

    init?(_ value: JSONValue) {
        guard case .object(let fields) = value, let id = fields["id"]?.text else { return nil }
        if let path = fields["path"]?.text.flatMap(ItemPath.init(absolute:)) {
            self.init(id: id, .item(path), note: fields["note"]?.text ?? "")
        } else if let address = fields["url"]?.text {
            self.init(id: id, .address(address), note: fields["note"]?.text ?? "")
        } else if let (tab, half) = Self.tab(id, fields) {
            self.init(id: id, .tab(tab, half: half), note: fields["note"]?.text ?? "")
        } else {
            return nil
        }
    }

    public var name: String {
        switch target {
        case .item(let path): path.name
        case .address(let address): WebAddress(address).map(\.short) ?? address
        case .tab(let tab, _): tab.name ?? tab.sessionName ?? tab.folder.name
        }
    }
}

/// An address that Werf may give to the browser: http or https, with a host.
public struct WebAddress: Equatable, Sendable {
    public let url: URL

    public init?(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.contains(where: { $0.isWhitespace || $0.isNewline }), let url = URL(string: text),
            ["http", "https"].contains(url.scheme?.lowercased()), url.host()?.isEmpty == false
        else { return nil }
        self.url = url
    }

    public var text: String { url.absoluteString }

    /// The name of a pinned web page: the address without what says little.
    public var short: String {
        let path = url.path() == "/" ? "" : url.path()
        return (url.host() ?? "") + path
    }
}

public struct Workspace: Equatable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var left: ItemPath
    public var right: ItemPath?
    public var items: [PinnedItem]

    public init(id: String = UUID().uuidString.lowercased(), name: String, left: ItemPath, right: ItemPath?, items: [PinnedItem] = []) {
        self.id = id
        self.name = name
        self.left = left
        self.right = right
        self.items = items
    }

    init?(_ entry: DataEntry) {
        guard let name = entry["name"]?.text, let left = entry["left"]?.text.flatMap(ItemPath.init(absolute:)) else { return nil }
        self.init(
            id: entry.id, name: name, left: left, right: entry["right"]?.text.flatMap(ItemPath.init(absolute:)),
            items: entry["items"]?.list?.compactMap(PinnedItem.init) ?? [])
    }
}

extension Workspace {
    /// Whether a tab goes along when the workspace is saved: its folder is one of the two or stands inside one.
    /// Everything stands inside the home folder, so of that one only the tabs in the folder itself.
    public func takesAlong(_ tab: LowerTab, home: ItemPath) -> Bool {
        tab.kind.hasProgram && [left, right].compactMap { $0 }.contains { folder in
            tab.folder == folder || folder != home && !home.isInside(folder) && tab.folder.isInside(folder)
        }
    }
}

extension DataDocument {
    public var workspaces: [Workspace] { entries.compactMap(Workspace.init) }

    /// Writes a workspace. Fields and items that this version does not know stay as they are.
    public mutating func set(_ workspace: Workspace, now: Date) {
        var entry = self[workspace.id] ?? DataEntry(id: workspace.id)
        entry["name"] = .string(workspace.name)
        entry["left"] = .string(workspace.left.absolute)
        entry["right"] = workspace.right.map { .string($0.absolute) } ?? .null
        var unknown: [JSONValue] = []
        var known: [String: [String: JSONValue]] = [:]
        for value in entry["items"]?.list ?? [] {
            if case .object(let fields) = value, let item = PinnedItem(value) { known[item.id] = fields } else { unknown.append(value) }
        }
        entry["items"] = .array(
            workspace.items.map { item in
                var fields = known[item.id] ?? ["id": .string(item.id)]
                switch item.target {
                case .item(let path): fields["path"] = .string(path.absolute)
                case .address(let address): fields["url"] = .string(address)
                case .tab(let tab, let half):
                    fields["tab"] = .string(tab.kind.rawValue)
                    fields["folder"] = .string(tab.folder.absolute)
                    fields["half"] = .int(Int64(half))
                    fields["stays"] = .bool(tab.stays)
                    fields["conversation"] = tab.conversation.map { .string($0) }
                    fields["name"] = tab.name.map { .string($0) }
                    fields["sessionName"] = tab.sessionName.map { .string($0) }
                }
                fields["note"] = .string(item.note)
                return .object(fields)
            } + unknown)
        set(entry, now: now)
    }

    /// Puts a workspace before the one that is at `index` now.
    public mutating func moveWorkspace(_ id: String, before index: Int) {
        let shown = workspaces
        move(id, to: index < shown.count ? entries.firstIndex { $0.id == shown[index].id } ?? entries.count : entries.count)
    }
}

/// What "Open All" and a double click do, before anything opens (6.10, D14, D15).
public struct OpenAllPlan: Equatable, Sendable {
    /// Above this many Werf asks first.
    public static let most = 10

    /// The items that can be opened: they are there, and an address is one of the web.
    public var items: [PinnedItem] = []
    /// Those that did not come from the user in Werf. They never open without a yes, however few there are.
    public var foreign: [PinnedItem] = []
    public var asksForMany: Bool { items.count > Self.most }

    public init(_ items: [PinnedItem], isMissing: (PinnedItem) -> Bool, isOwn: (PinnedItem) -> Bool) {
        self.items = items.filter { item in
            if case .address(let address) = item.target, WebAddress(address) == nil { return false }
            return !isMissing(item)
        }
        foreign = self.items.filter { !isOwn($0) }
    }
}
