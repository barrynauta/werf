import Foundation

/// The file system as the core needs it (I1, ARCHITECTURE 5.1).
///
/// All operations throw `WerfError`. Nothing here ever replaces an item. `place` and the way back
/// from the Trash are `rename`; the runner names them apart in the trace.
public protocol FileSystem: Sendable {
    /// The real place of a folder: links resolved, names as the disk spells them.
    func resolve(_ folder: ItemPath) throws -> ItemPath
    /// The item itself; a link is not followed.
    func read(_ path: ItemPath) throws -> Item
    /// The items of a folder, sorted by name.
    func list(_ folder: ItemPath) throws -> [Item]
    /// The disk that an existing folder or item is on.
    func volume(_ path: ItemPath) throws -> Volume
    /// Whether the item may leave its folder.
    func mayRemove(_ path: ItemPath) -> Bool

    func makeFolder(_ path: ItemPath) throws
    func makeFile(_ path: ItemPath) throws
    /// Copies a file or a link on the same disk at once. Returns what the disk could not keep.
    func clone(_ path: ItemPath, to: ItemPath) throws -> [Property]
    /// Copies a file or a link in blocks. `next` gets the bytes done, before each block and once at
    /// the end, and answers how many bytes the next block may have. When it throws, the copy stops
    /// and leaves its partial file for the caller to remove.
    func copy(
        _ path: ItemPath, to: ItemPath, next: (Int64) async throws -> Int64
    ) async throws -> [Property]
    /// Gives a copied folder the dates, tags and rights of the original.
    func finishFolder(_ path: ItemPath, like original: ItemPath) throws -> [Property]
    /// The dates, tags and rights of a folder, and the way to give them to another one (D22).
    func details(_ folder: ItemPath) throws -> FolderDetails
    func setDetails(_ details: FolderDetails, on folder: ItemPath) throws
    /// The Finder tags of an item, in their order; a link has its own.
    func tags(_ path: ItemPath) throws -> [FileTag]
    /// Gives an item these tags and no others, in one change.
    func setTags(_ tags: [FileTag], on path: ItemPath) throws
    /// Whether the contents of a file are only in the cloud (WRF-R18). Asking never downloads.
    func isOnlineOnly(_ path: ItemPath) -> Bool
    /// Brings an online only file onto this Mac. `check` is called while it waits, and stops the
    /// download when it throws. Throws `downloadFailed` when the file does not come.
    func download(_ path: ItemPath, check: () async throws -> Void) async throws
    /// Waits until the contents of the item are on the disk itself.
    func flush(_ path: ItemPath) throws
    /// Renames on the same disk; throws `nameClash` when the name is taken.
    func rename(_ path: ItemPath, to: ItemPath) throws
    /// Moves an item to the Trash of its disk and says where it is now.
    func trash(_ path: ItemPath) throws -> ItemPath
    /// Deletes one file, one link or one empty folder.
    func delete(_ path: ItemPath) throws

    /// The items of a folder, and the names of those whose size and date cannot be read.
    func survey(_ folder: ItemPath) throws -> Survey
    /// Where a link leads, as it stands in the link.
    func linkTarget(_ path: ItemPath) throws -> String
    /// The directory of a zip. Throws `zipDamaged` or `zipProtected`.
    func zipItems(_ zip: ItemPath) throws -> [ZipItem]
    /// Unpacks one file or link of a zip to a new place, with its date, its rights and the download
    /// mark of the zip. `next` is as for `copy`. Throws `zipUnsafe` as soon as the item is larger than
    /// the zip says, and leaves its partial file for the caller to remove.
    func extract(_ item: ZipItem, of zip: ItemPath, to: ItemPath, next: (Int64) async throws -> Int64) async throws
    /// Gives an unpacked folder its date, its rights and the download mark of the zip.
    func finishUnpacked(_ folder: ItemPath, like item: ZipItem?, of zip: ItemPath) throws
    /// Writes a new zip and waits until it is on the disk. `next` counts the bytes of the sources.
    func writeZip(_ sources: [ZipSource], to: ItemPath, next: (Int64) async throws -> Int64) async throws
}

/// What a look into a folder gives.
public struct Survey: Equatable, Sendable {
    public var items: [Item]
    public var unread: [String]

    public init(items: [Item], unread: [String] = []) {
        self.items = items
        self.unread = unread
    }
}

extension FileSystem {
    public func isOnlineOnly(_ path: ItemPath) -> Bool { false }
    public func download(_ path: ItemPath, check: () async throws -> Void) async throws {}
    public func survey(_ folder: ItemPath) throws -> Survey { Survey(items: try list(folder)) }
}

/// The clock of the core (NAT-09).
public protocol WerfClock: Sendable {
    /// The moment, for dates.
    var now: Date { get }
    /// Time that this Mac worked, for durations: it stands still during sleep.
    var working: Duration { get }
}

/// Werf's own files in the state folder: the journals and the list of recent moves (5.3).
/// Lines go in and out as JSON, so that a file keeps what this version does not know.
public protocol StateStore: Sendable {
    func journals() throws -> [RunID]
    func readJournal(_ run: RunID) throws -> [Data]
    /// Makes the journal with its first line. Throws `notPermittedAction` when it is there already.
    func createJournal(_ run: RunID, firstLine: Data) throws
    /// Adds one line and waits until it is on the disk.
    func appendJournal(_ run: RunID, line: Data) throws
    func removeJournal(_ run: RunID) throws
    /// Gives a journal that cannot be understood another name in the same folder, or that name with
    /// a number when it is taken. It is no journal any more. Returns the name.
    func setAsideJournal(_ run: RunID, as name: String) throws -> String

    func readMoves() throws -> [Data]
    /// Changes the whole list in one step, also when another program changes it at the same time.
    func updateMoves(_ change: ([Data]) throws -> [Data]) throws
}

/// The places of the files of the state folder, as the trace names them.
enum StatePlace {
    static let folder = ItemPath.root.appending("state")
    static let config = ItemPath.root.appending("config")
    static let moves = folder.appending("moves.jsonl")
    static func journal(_ run: RunID) -> ItemPath {
        folder.appending("journal").appending("\(run).jsonl")
    }
}

/// The names in the state folder that belong to plugins (5.10).
public enum PluginPlace {
    public static let plugins = "plugins"
    public static let data = "plugin-data"
    public static let fresh = "plugin-fresh"
    public static let profiles = "plugin-profiles"
}

/// One way to write and read JSON for every file and every line of output.
public enum WerfJSON {
    public static func encode(_ value: some Encodable) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(value)
    }

    public static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(type, from: data)
    }
}

/// The settings that the core uses, with their defaults (PRIN-06).
public struct Settings: Equatable, Sendable {
    /// More items than this are shown as ghost files first (WRF-R73).
    public var ghostItems = 10
    /// How long the list of recent moves goes back (WRF-R90).
    public var movesDays = 30
    /// Werf's own folders, which no plan may change (6.10).
    public var ownFolders = [StatePlace.config, StatePlace.folder]
    /// Holds a fresh folder per call of a plugin. The one place in Werf's folders that items leave from.
    public var pluginFresh: ItemPath? = StatePlace.folder.appending(PluginPlace.fresh)

    public init() {}

    public static let ghostItemsRange = 0...2000
    public static let movesDaysRange = 1...365
}

// MARK: - Journal

/// `receive` is the wait for items that another application delivers (6.12).
public enum RunAction: String, Codable, Sendable { case run, undo, receive }

struct JournalHeader: Codable {
    var type = "plan"
    var version = 1
    var action: RunAction
    var time: Date
    var plan: Plan
    /// The temporary folder that another application writes in.
    var incoming: ItemPath?
}

struct JournalLine: Codable {
    enum Kind: String, Codable {
        /// An item starts: the names it will use.
        case start
        /// The temporary copy is complete; its fingerprint.
        case copied
        /// The old item has left its place; where it is now.
        case oldMoved
        /// The item ended.
        case end
        /// Recovery dealt with the item.
        case settled
        /// The run ended.
        case finished
    }

    var type: Kind
    var n: Int?
    var temporary: ItemPath?
    var old: ItemPath?
    var final: ItemPath?
    /// The item that the run replaces.
    var replaces: Fingerprint?
    var targetVolume: String?
    var fingerprint: Fingerprint?
    var result: ItemResult?
    var move: MoveEntry?
    var state: RunState?
    /// Of a folder that a merge is about to remove.
    var details: FolderDetails?

    init(_ type: Kind, n: Int? = nil) {
        self.type = type
        self.n = n
    }
}

/// A journal as recovery reads it.
struct JournalRecord {
    var header: JournalHeader
    var lines: [JournalLine]

    /// A last line that the crash cut off is left out: it announced nothing that happened.
    /// Returns nothing when even the first line is not complete, for then nothing had started.
    init?(_ data: [Data]) throws {
        guard let first = data.first else { return nil }
        guard let header = try? WerfJSON.decode(JournalHeader.self, from: first) else {
            // One line that was cut off is no JSON. A whole line in another form is a journal of another version.
            if data.count == 1, (try? WerfJSON.decode(JSONValue.self, from: first)) == nil { return nil }
            throw WerfError(.notUnderstood)
        }
        guard header.version == 1 else { throw WerfError(.notUnderstood) }
        self.header = header
        lines = []
        for (index, line) in data.enumerated().dropFirst() {
            do {
                lines.append(try WerfJSON.decode(JournalLine.self, from: line))
            } catch where index == data.count - 1 {
                break
            }
        }
    }
}

// MARK: - Recent moves

/// One line of `moves.jsonl`: an item that moved, was copied, renamed or put in the Trash.
public struct MoveEntry: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable { case copy, move, rename, trash }

    public var version = 1
    public var id: String
    public var run: RunID
    public var time: Date
    public var kind: Kind
    public var itemKind: ItemKind
    public var source: ItemPath
    public var target: ItemPath
    /// The item at its new place.
    public var fingerprint: Fingerprint
    /// The other application that the item came from.
    public var app: String?
    /// The plugin that proposed it.
    public var plugin: PluginMark?
}

/// The list of recent moves (WRF-R90).
public struct MovesBook: Sendable {
    let store: any StateStore
    let clock: any WerfClock
    let days: Int

    public init(store: any StateStore, clock: any WerfClock, days: Int = Settings().movesDays) {
        self.store = store
        self.clock = clock
        self.days = days
    }

    private var oldest: Date { clock.now.addingTimeInterval(-Double(days) * 86_400) }

    private static func entry(_ line: Data) -> MoveEntry? {
        try? WerfJSON.decode(MoveEntry.self, from: line)
    }

    /// The moves of the last days, the newest first.
    public func list() throws -> [MoveEntry] {
        let from = oldest
        return try store.readMoves().compactMap(Self.entry).reversed().filter { $0.time >= from }
    }

    /// Adds entries. One that is in the list already is written again, not twice, so that a
    /// recovery can be repeated. A line that this version cannot read is kept.
    func add(_ entries: [MoveEntry]) throws {
        let from = oldest
        let ids = Set(entries.map(\.id))
        let new = try entries.map { try WerfJSON.encode($0) }
        try store.updateMoves { lines in
            lines.filter { line in
                guard let entry = Self.entry(line) else { return true }
                return entry.time >= from && !ids.contains(entry.id)
            } + new
        }
    }

    public func clear() throws { try store.updateMoves { _ in [] } }

    /// The entries for one id: of one item, or of a whole action.
    public func entries(_ id: String) throws -> [MoveEntry] {
        let found = try list().filter { $0.id == id || $0.run.description == id }
        if found.isEmpty { throw WerfError(.gone) }
        return found
    }
}
