import Foundation
import Synchronization

// The user's own data: files with entries that merge by id (5.2, 5.3, NAT-06, NAT-07, NAT-16).

/// Any JSON value, so that what this version does not know is kept and written back.
public enum JSONValue: Equatable, Sendable, Codable {
    case null, bool(Bool), int(Int64), number(Double), string(String), array([JSONValue])
    case object([String: JSONValue])

    public init(from decoder: any Decoder) throws {
        let value = try decoder.singleValueContainer()
        if value.decodeNil() {
            self = .null
        } else if let bool = try? value.decode(Bool.self) {
            self = .bool(bool)
        } else if let int = try? value.decode(Int64.self) {
            self = .int(int)
        } else if let number = try? value.decode(Double.self) {
            self = .number(number)
        } else if let text = try? value.decode(String.self) {
            self = .string(text)
        } else if let list = try? value.decode([JSONValue].self) {
            self = .array(list)
        } else {
            self = .object(try value.decode([String: JSONValue].self))
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var value = encoder.singleValueContainer()
        switch self {
        case .null: try value.encodeNil()
        case .bool(let bool): try value.encode(bool)
        case .int(let int): try value.encode(int)
        case .number(let number): try value.encode(number)
        case .string(let text): try value.encode(text)
        case .array(let list): try value.encode(list)
        case .object(let fields): try value.encode(fields)
        }
    }

    public var text: String? { if case .string(let text) = self { text } else { nil } }
    public var bool: Bool? { if case .bool(let bool) = self { bool } else { nil } }
    public var int: Int? { if case .int(let int) = self { Int(exactly: int) } else { nil } }
    public var double: Double? {
        switch self {
        case .int(let int): Double(int)
        case .number(let number): number
        default: nil
        }
    }
    public var list: [JSONValue]? { if case .array(let list) = self { list } else { nil } }
}

/// One entry of a data file: an id, the time of its last change and any other fields.
public struct DataEntry: Equatable, Sendable, Identifiable {
    public private(set) var fields: [String: JSONValue]

    public init(id: String, _ fields: [String: JSONValue] = [:]) {
        self.fields = fields
        self.fields["id"] = .string(id)
    }

    init?(_ value: JSONValue) {
        guard case .object(let fields) = value, fields["id"]?.text != nil, let time = fields["changed"]?.text,
            (try? Date(time, strategy: .iso8601)) != nil
                || (try? Date(time, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))) != nil
        else { return nil }
        self.fields = fields
    }

    public var id: String { fields["id"]?.text ?? "" }

    public subscript(name: String) -> JSONValue? {
        get { fields[name] }
        set { fields[name] = newValue }
    }

    /// The same contents, whatever the time of the change.
    func hasSameContents(as other: DataEntry) -> Bool {
        var mine = fields
        var theirs = other.fields
        mine["changed"] = nil
        theirs["changed"] = nil
        return mine == theirs
    }
}

/// Where the files of the data folder are (I2). A save replaces a file in one step.
public protocol UserDataStore: Sendable {
    /// The contents of a file, or nothing when it is not there.
    func load(_ file: String) throws -> Data?
    func save(_ file: String, _ data: Data) throws
    /// Gives a file another name, so that a broken one is kept.
    func setAside(_ file: String, as name: String) throws
    func names() throws -> [String]
}

/// Something about the user's data that the user must know (4.7).
public enum DataNotice: Equatable, Sendable {
    case broken(DataFiles.Kind, file: String)
    case newer(file: String)
    case conflict(DataFiles.Kind, file: String)
    case notSaved(DataFiles.Kind, ErrorCode)
}

/// One data file with the changes that are not saved yet.
public struct DataDocument: Equatable, Sendable {
    public let kind: DataFiles.Kind
    public private(set) var entries: [DataEntry] = []
    /// The entries as they are in the file, as far as Werf knows.
    private var saved: [DataEntry] = []
    private var extra: [String: JSONValue] = [:]
    /// The file as it was read or written last.
    private(set) var seen: Data?
    /// A newer Werf made the file: read only.
    public private(set) var isReadOnly = false
    public private(set) var exists = false

    public init(_ kind: DataFiles.Kind) { self.kind = kind }

    public var file: String { "\(kind).json" }
    public var hasChanges: Bool { !isReadOnly && entries != saved }

    public subscript(id: String) -> DataEntry? { entries.first { $0.id == id } }

    // MARK: Changes by the user

    /// Adds or changes an entry, at its place or at the end.
    public mutating func set(_ entry: DataEntry, now: Date) {
        var entry = entry
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            if entries[index].hasSameContents(as: entry) { return }
            entry["changed"] = .string(now.formatted(.iso8601))
            entries[index] = entry
        } else {
            entry["changed"] = .string(now.formatted(.iso8601))
            entries.append(entry)
        }
    }

    public mutating func remove(_ id: String) { entries.removeAll { $0.id == id } }

    /// Puts an entry before the one that is at `index` now.
    public mutating func move(_ id: String, to index: Int) {
        guard let from = entries.firstIndex(where: { $0.id == id }) else { return }
        let entry = entries.remove(at: from)
        entries.insert(entry, at: min(max(index > from ? index - 1 : index, 0), entries.count))
    }

    // MARK: The file

    private struct File {
        var entries: [DataEntry]
        var extra: [String: JSONValue]
        var version: Int
    }

    private func parse(_ data: Data) -> File? {
        guard case .object(var fields)? = try? WerfJSON.decode(JSONValue.self, from: data),
            fields["format"]?.text == "werf.\(kind)", let version = fields["version"]?.int, version >= 1,
            let list = fields["entries"]?.list
        else { return nil }
        let entries = list.compactMap(DataEntry.init)
        guard entries.count == list.count else { return nil }
        fields["entries"] = nil
        return File(entries: entries, extra: fields, version: version)
    }

    func encoded() throws -> Data {
        var fields = extra
        fields["format"] = .string("werf.\(kind)")
        fields["version"] = .int(Int64(DataFiles.version))
        fields["entries"] = .array(entries.map { .object($0.fields) })
        return try WerfJSON.encode(JSONValue.object(fields)) + [UInt8(ascii: "\n")]
    }

    enum Reading: Equatable { case same, taken, conflict, broken }

    /// Takes the file as it is now, and merges it by id with changes that are not saved yet.
    mutating func read(_ data: Data) -> Reading {
        if data == seen { return .same }
        guard let file = parse(data) else { return .broken }
        seen = data
        exists = true
        extra = file.extra
        isReadOnly = file.version > DataFiles.version
        let base = Dictionary(saved.map { ($0.id, $0) }) { first, _ in first }
        let mine = Dictionary(entries.map { ($0.id, $0) }) { first, _ in first }
        let theirs = Set(file.entries.map(\.id))
        var hasConflict = false
        var merged: [DataEntry] = file.entries.compactMap { other in
            guard let own = mine[other.id] else {
                // Werf removed it, and it did not change outside since.
                return base[other.id] == other ? nil : other
            }
            if own == base[other.id] || own.hasSameContents(as: other) { return other }
            if let old = base[other.id], old == other { return own }
            hasConflict = true
            return own
        }
        // What is missing outside goes, unless Werf changed it after its last save.
        merged += entries.filter { !theirs.contains($0.id) && base[$0.id] != $0 }
        saved = file.entries
        entries = merged
        return hasConflict ? .conflict : .taken
    }

    mutating func wasSaved(_ data: Data) {
        seen = data
        saved = entries
        exists = true
    }
}

/// Reads and saves the user's data (I2). It belongs to one owner, the main actor of the app.
public final class UserData {
    private let store: any UserDataStore
    private let clock: any WerfClock
    private var documents: [DataFiles.Kind: DataDocument] = [:]
    private var knownCopies = Set<String>()
    /// Files that the user must not lose hold here for a while, for a test (5.9).
    public var isHeld: (DataFiles.Kind) -> Bool = { _ in false }

    public init(store: any UserDataStore, clock: any WerfClock) {
        self.store = store
        self.clock = clock
        for kind in DataFiles.Kind.allCases { documents[kind] = DataDocument(kind) }
    }

    public subscript(kind: DataFiles.Kind) -> DataDocument { documents[kind]! }

    /// Reads one file, at the start or after a change from outside.
    public func read(_ kind: DataFiles.Kind) -> [DataNotice] {
        let file = documents[kind]!.file
        guard let data = try? store.load(file) else { return [] }
        let wasReadOnly = documents[kind]!.isReadOnly
        var document = documents[kind]!
        let reading = document.read(data)
        if reading == .conflict { return keepBoth(document, data) }
        documents[kind] = document
        switch reading {
        case .same: return []
        case .taken:
            return documents[kind]!.isReadOnly && !wasReadOnly ? [.newer(file: file)] : []
        case .broken:
            guard let name = try? freeName("\(file).broken-\(clock.now.fileStamp)"),
                (try? store.setAside(file, as: name)) != nil
            else { return [] }
            return [.broken(kind, file: name)]
        case .conflict: return []  // above
        }
    }

    /// Both sides changed the same entry. The file may be written only when the other side is really
    /// kept. Until then Werf knows nothing of the file, so every save asks again and writes nothing.
    private func keepBoth(_ merged: DataDocument, _ other: Data) -> [DataNotice] {
        let kind = merged.kind
        let name: String
        do {
            name = try freeName("\(merged.file).conflict-\(clock.now.fileStamp)")
            try store.save(name, other)
            guard try store.load(name) == other else { throw WerfError(.noAccess) }
        } catch {
            return [.notSaved(kind, (error as? WerfError)?.code ?? .noAccess)]
        }
        knownCopies.insert(name)
        documents[kind] = merged
        return [.conflict(kind, file: name)] + save(kind)
    }

    private func freeName(_ name: String) throws -> String {
        let taken = Set(try store.names())
        var count = 1
        var free = name
        while taken.contains(free) {
            count += 1
            free = "\(name)-\(count)"
        }
        return free
    }

    /// Reads every file, and looks for the copies that a sync app makes when two sides changed.
    public func readAll() -> [DataNotice] {
        var notices = DataFiles.Kind.allCases.flatMap { read($0) }
        for name in ((try? store.names()) ?? []).sorted() where !knownCopies.contains(name) {
            guard let kind = DataFiles.conflictCopy(name) else { continue }
            knownCopies.insert(name)
            notices.append(.conflict(kind, file: name))
        }
        return notices
    }

    /// Changes one kind of data and saves it, unless the change waits.
    @discardableResult
    public func change(
        _ kind: DataFiles.Kind, saving: Bool = true, _ body: (inout DataDocument, Date) -> Void
    ) -> [DataNotice] {
        body(&documents[kind]!, clock.now)
        return saving ? save(kind) : []
    }

    /// Saves what changed. The file is read first, so that a change from outside is never lost.
    @discardableResult
    public func save(_ kind: DataFiles.Kind) -> [DataNotice] {
        guard documents[kind]!.hasChanges || !documents[kind]!.exists && !documents[kind]!.entries.isEmpty,
            !isHeld(kind)
        else { return [] }
        let file = documents[kind]!.file
        var notices: [DataNotice] = []
        do {
            if let data = try store.load(file), data != documents[kind]!.seen {
                notices = read(kind)
                // What is still there and not taken could not be kept elsewhere, so it is not overwritten.
                if let data = try store.load(file), data != documents[kind]!.seen {
                    let isTold = notices.contains { if case .notSaved = $0 { true } else { false } }
                    return notices + (isTold ? [] : [.notSaved(kind, .noAccess)])
                }
            }
            guard documents[kind]!.hasChanges else { return notices }
            let data = try documents[kind]!.encoded()
            try store.save(file, data)
            documents[kind]!.wasSaved(data)
        } catch {
            notices.append(.notSaved(kind, (error as? WerfError)?.code ?? .noAccess))
        }
        return notices
    }

    @discardableResult
    public func saveAll() -> [DataNotice] { DataFiles.Kind.allCases.flatMap { save($0) } }
}

extension Date {
    /// The moment in the name of a file that is kept.
    var fileStamp: String { formatted(.iso8601.timeSeparator(.omitted).dateSeparator(.omitted)) }
}

extension DataFiles {
    /// The kind of a file that a sync app made because two sides changed, by the patterns of
    /// iCloud Drive ("places 2.json"), Dropbox ("conflicted copy") and Syncthing ("sync-conflict").
    static func conflictCopy(_ name: String) -> Kind? {
        guard name.contains(".json"), !name.contains(".broken-"),
            let kind = Kind.allCases.first(where: { name.hasPrefix($0.rawValue) }), name != "\(kind).json"
        else { return nil }
        let rest = name.dropFirst(kind.rawValue.count)
        let isNumbered = rest.hasSuffix(".json") && Int(rest.dropLast(5).drop { $0 == " " }) != nil
        return isNumbered || rest.lowercased().contains("conflict") ? kind : nil
    }
}

/// The data folder in memory: the second backend of the contract suite.
public final class MemoryUserStore: UserDataStore {
    private let files = Mutex<[String: Data]>([:])
    private let failure = Mutex<ErrorCode?>(nil)

    public init() {}

    public func fail(with code: ErrorCode?) { failure.withLock { $0 = code } }
    public func load(_ file: String) -> Data? { files.withLock { $0[file] } }
    public func save(_ file: String, _ data: Data) throws {
        if let code = failure.withLock({ $0 }) { throw WerfError(code) }
        files.withLock { $0[file] = data }
    }
    public func setAside(_ file: String, as name: String) throws {
        try files.withLock { files in
            guard let data = files.removeValue(forKey: file) else { throw WerfError(.gone) }
            files[name] = data
        }
    }
    public func names() -> [String] { files.withLock { Array($0.keys) } }
}
