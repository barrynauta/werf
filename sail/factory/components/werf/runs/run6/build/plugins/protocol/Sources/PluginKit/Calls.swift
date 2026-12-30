import Foundation

/// An item as Werf sends it. A plugin without contents gets no more than this.
public struct Item: Decodable, Equatable, Sendable {
    public var path: String
    public var name: String
    public var size: Int64?
    public var modified: String?
    public var kind: String

    public init(path: String, name: String? = nil, size: Int64? = nil, modified: String? = nil, kind: String = "file") {
        (self.path, self.name) = (path, name ?? (path as NSString).lastPathComponent)
        (self.size, self.modified, self.kind) = (size, modified, kind)
    }

    public var isFolder: Bool { kind == "folder" }
    public var date: Date? { modified.flatMap(Time.date) }

    /// The name before the ending, and the ending with its dot. A folder and a hidden name have none.
    public var parts: (stem: String, ending: String) {
        guard !isFolder, let dot = name.lastIndex(of: "."), dot != name.startIndex, name.index(after: dot) != name.endIndex else { return (name, "") }
        return (String(name[..<dot]), String(name[dot...]))
    }
}

/// The times of Werf's files: UTC, to the second.
public enum Time {
    public static func date(_ text: String) -> Date? {
        (try? Date(text, strategy: .iso8601)) ?? (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
    }
    public static func text(_ date: Date) -> String { date.formatted(.iso8601) }
}

/// What Werf sends with a call of any kind; what a kind does not have stays empty.
public struct Call: Decodable, Sendable {
    public var items: [Item]
    /// The folder of the active pane.
    public var folder: String
    public var otherFolder: String?
    public var input: String?
    /// The folder for new files.
    public var fresh: String?

    public init(items: [Item] = [], folder: String = "/", otherFolder: String? = nil, input: String? = nil, fresh: String? = nil) {
        (self.items, self.folder, self.otherFolder, self.input, self.fresh) = (items, folder, otherFolder, input, fresh)
    }

    private enum CodingKeys: CodingKey { case items, item, folder, otherFolder, input, fresh }

    public init(from decoder: any Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        items = try fields.decodeIfPresent([Item].self, forKey: .items) ?? fields.decodeIfPresent(Item.self, forKey: .item).map { [$0] } ?? []
        folder = try fields.decodeIfPresent(String.self, forKey: .folder) ?? "/"
        otherFolder = try fields.decodeIfPresent(String.self, forKey: .otherFolder)
        input = try fields.decodeIfPresent(String.self, forKey: .input)
        fresh = try fields.decodeIfPresent(String.self, forKey: .fresh)
    }
}

/// The answers of ARCHITECTURE 5.10.
public enum Answer: Encodable, Equatable, Sendable {
    public struct Step: Encodable, Equatable, Sendable {
        public var kind: String
        public var from: String?
        public var to: String?
        public static func rename(_ from: String, to: String) -> Step { Step(kind: "rename", from: from, to: to) }
    }
    public struct NewFile: Encodable, Equatable, Sendable {
        /// Its name in the fresh folder, and the name that it gets.
        public var file: String
        public var name: String
        public init(file: String, name: String) { (self.file, self.name) = (file, name) }
    }
    public struct Cell: Encodable, Equatable, Sendable {
        public var path: String
        public var value: String?
        public init(path: String, value: String?) { (self.path, self.value) = (path, value) }

        private enum CodingKeys: CodingKey { case path, value }
        public func encode(to encoder: any Encoder) throws {
            var fields = encoder.container(keyedBy: CodingKeys.self)
            try fields.encode(path, forKey: .path)
            try fields.encode(value, forKey: .value)
        }
    }
    public struct Hit: Encodable, Equatable, Sendable {
        public var path: String
        public var title: String?
        public init(path: String, title: String?) { (self.path, self.title) = (path, title) }
    }
    case plan(title: String, [Step])
    case files([NewFile])
    case cells([Cell])
    case hits([Hit])
    case cannot(String)

    private enum CodingKeys: CodingKey { case answer, title, steps, files, values, items, reason }

    public func encode(to encoder: any Encoder) throws {
        var fields = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .plan(let title, let steps):
            try fields.encode("plan", forKey: .answer)
            try fields.encode(String(title.prefix(100)), forKey: .title)
            try fields.encode(steps, forKey: .steps)
        case .files(let files):
            try fields.encode("files", forKey: .answer)
            try fields.encode(files, forKey: .files)
        case .cells(let cells): try fields.encode(cells, forKey: .values)
        case .hits(let hits): try fields.encode(hits, forKey: .items)
        case .cannot(let reason):
            try fields.encode("cannot", forKey: .answer)
            try fields.encode(String(reason.prefix(300)), forKey: .reason)
        }
    }
}
