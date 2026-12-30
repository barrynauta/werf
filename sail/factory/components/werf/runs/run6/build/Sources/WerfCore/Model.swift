import Foundation

// The terms of ARCHITECTURE 3.1. The words in the files and in the output are the raw values here.

/// The closed set of errors of ARCHITECTURE 4.10, as far as file changes use it.
public enum ErrorCode: String, Codable, Sendable {
    case noAccess, gone, nameClash, nameInvalid, diskFull, cannotKeep, refusedSource, cancelled
    case undoImpossible, noTrash, declined, notPermittedAction, changedSince, driveUnavailable
    case notUnderstood
    /// An online only file did not come in, and another application delivered nothing (4.10).
    case downloadFailed, nothingReceived
    /// A zip that cannot be read, one with a password, and an item that would leave its folder or is
    /// larger than the zip says (6.8).
    case zipDamaged, zipProtected, zipUnsafe
    /// A zip with more items than the setting allows (S24).
    case zipTooMany
    /// A folder or a file that a comparison could not read.
    case compareUnreadable
    /// Only between the core and a file system (5.1): a clone cannot go to another disk.
    case otherDisk
    // Plugins (6.14): the faults first, then what keeps one from starting.
    case pluginCrash, pluginTime, pluginLarge, pluginForm, pluginRule, pluginMemory, pluginDisk
    case pluginBroken, pluginChanged, pluginSuspended, noSandbox, tooManyItems
}

/// What stands behind a code, where one code has more than one cause.
public enum ErrorDetail: String, Codable, Sendable {
    case outsideRoot, alreadyThere, intoItself, sourceInside, ownFolder, quitting, alreadyRan
    case blocked, nothingToUndo, running
    /// macOS keeps the folder from Werf until the user gives it Full Disk Access.
    case protected
    /// The folder that a sync copies from is not the one of the plan any more.
    case sourceGone
    /// An extra item of a sync is in the other folder again.
    case backAgain
    // The cause of `undoImpossible`, named per item.
    case placeTaken, itemChanged, itemGone, driveGone, noTrash, noAccess, originalGone
}

public struct WerfError: Error, Equatable, Sendable {
    public var code: ErrorCode
    public var path: ItemPath?
    public var detail: ErrorDetail?
    /// How much room is needed, when there is not enough.
    public var bytes: Int64?
    /// The name in a zip that the error is about. It can be no place on the disk.
    public var name: String?

    public init(
        _ code: ErrorCode, path: ItemPath? = nil, detail: ErrorDetail? = nil, bytes: Int64? = nil, name: String? = nil
    ) {
        self.code = code
        self.path = path
        self.detail = detail
        self.bytes = bytes
        self.name = name
    }
}

public enum ItemKind: String, Codable, Sendable { case file, folder, link, other }

/// What Werf remembers to see that an item changed. Of a folder it shows no change deeper inside.
///
/// `file` is empty for an empty file on a disk that gives it another id at a rename (exFAT):
/// there it is known by its name, size and date.
public struct Fingerprint: Hashable, Codable, Sendable {
    public var volume: String
    public var file: String
    public var size: Int64
    /// Nanoseconds since 1970, UTC.
    public var modified: Int64

    public init(volume: String, file: String, size: Int64, modified: Int64) {
        self.volume = volume
        self.file = file
        self.size = size
        self.modified = modified
    }

    public var modifiedDate: Date { Date(timeIntervalSince1970: Double(modified) / 1e9) }
    var mark: FolderMark { FolderMark(volume: volume, file: file) }
}

/// Which folder it is, whatever happens inside it.
public struct FolderMark: Hashable, Codable, Sendable {
    public var volume: String
    public var file: String
}

public struct Item: Equatable, Sendable {
    /// The place, with the name as the disk spells it.
    public var path: ItemPath
    public var kind: ItemKind
    public var fingerprint: Fingerprint
    public var created: Date?
    public var size: Int64 { fingerprint.size }

    public init(path: ItemPath, kind: ItemKind, fingerprint: Fingerprint, created: Date? = nil) {
        self.path = path
        self.kind = kind
        self.fingerprint = fingerprint
        self.created = created
    }
}

public struct Volume: Equatable, Sendable {
    public var id: String
    /// The top folder of the disk; the root for the start disk.
    public var mount: ItemPath
    /// The Trash folder of this disk, or nothing when the disk has no Trash.
    public var trash: ItemPath?
    public var canClone: Bool
    public var isCaseSensitive: Bool
    public var free: Int64

    public init(
        id: String, mount: ItemPath, trash: ItemPath?, canClone: Bool, isCaseSensitive: Bool, free: Int64
    ) {
        self.id = id
        self.mount = mount
        self.trash = trash
        self.canClone = canClone
        self.isCaseSensitive = isCaseSensitive
        self.free = free
    }

    /// Two names are one name on this disk when their keys are equal.
    func key(_ name: String) -> String { isCaseSensitive ? name : name.lowercased() }
}

/// What a disk may not be able to keep of an item.
public enum Property: String, Codable, Sendable, CaseIterable { case tags, rights, attributes, links }

// MARK: - Request and plan

public enum Origin: String, Codable, Sendable {
    case user, sync, divider, putBack, request, recipe, session, plugin

    /// Plans that never replace on a disk without a Trash (6.2, V1).
    var neverReplacesWithoutTrash: Bool { [.putBack, .request, .recipe, .session, .plugin].contains(self) }
    var isClaude: Bool { [.request, .recipe, .session].contains(self) }
    /// Not made by the user: it may hold only the steps that a program may propose.
    public var isProposed: Bool { isClaude || self == .plugin }
}

public enum StepKind: String, Codable, Sendable {
    case copy, move, rename, makeFolder, trash, deleteNow, duplicate, makeFile, setTags, zip, extract
    /// Only in a plan of a plugin: a new file leaves the fresh folder of the call (5.10).
    case place

    var isForUserOnly: Bool { [.deleteNow, .duplicate, .makeFile, .setTags, .zip, .extract].contains(self) }
}

public enum Choice: String, Codable, Sendable { case replace, skip, keepBoth, merge }

public struct Request: Decodable, Sendable {
    public enum Action: String, Decodable, Sendable {
        case copy, move, drop, paste, rename, duplicate, makeFolder, makeFile, trash, deleteNow, setTags
        case sync, zip, extract
    }
    public enum Key: String, Decodable, Sendable { case none, option, command }
    public enum Sender: String, Decodable, Sendable { case werf, finder, other }

    public var origin: Origin
    public var action: Action
    public var items: [ItemPath]
    public var to: ItemPath?
    public var name: String?
    public var key: Key
    public var from: Sender
    public var cut: Bool
    public var targetShown: Bool
    public var confirm: Bool
    /// `name` is only a start: when it is taken, a new item gets the next free name.
    public var isSuggestion = false
    /// The other application that the items come from (WRF-R91).
    public var app: String?
    /// What `setTags` does.
    public var tag: TagChange?
    /// The folder that a sync copies from.
    public var source: ItemPath?
    /// Whether a sync moves the extra items to the Trash.
    public var extras = false
    /// The zip that items come out of.
    public var zip: ItemPath?
    /// Everything in the zip goes into a new folder ("Unzip").
    public var isWholeZip = false

    /// "Make the Same": `to` becomes like `from`.
    public static func sync(from: ItemPath, to: ItemPath, extras: Bool = false) -> Request {
        var request = Request(.sync, to: to, origin: .sync)
        (request.source, request.extras) = (from, extras)
        return request
    }

    /// Copies items out of a zip, by their place in it, or everything into a new folder.
    public static func extract(_ items: [ItemPath]?, of zip: ItemPath, to: ItemPath) -> Request {
        var request = Request(.extract, items ?? [], to: to)
        (request.zip, request.isWholeZip) = (zip, items == nil)
        return request
    }

    public init(
        _ action: Action, _ items: [ItemPath] = [], to: ItemPath? = nil, name: String? = nil,
        origin: Origin = .user, key: Key = .none, from: Sender = .werf, cut: Bool = false,
        targetShown: Bool = true, confirm: Bool = false
    ) {
        self.origin = origin
        self.action = action
        self.items = items
        self.to = to
        self.name = name
        self.key = key
        self.from = from
        self.cut = cut
        self.targetShown = targetShown
        self.confirm = confirm
    }

    private enum CodingKeys: CodingKey {
        case origin, action, items, to, name, key, from, cut, targetShown, confirm, extras, zip
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let action = try values.decode(Action.self, forKey: .action)
        // Of a sync `from` is a folder, of a drop it is a kind of program (5.8).
        let isSync = action == .sync
        self.init(
            action,
            try values.decodeIfPresent([ItemPath].self, forKey: .items) ?? [],
            to: try values.decodeIfPresent(ItemPath.self, forKey: .to),
            name: try values.decodeIfPresent(String.self, forKey: .name),
            origin: try values.decodeIfPresent(Origin.self, forKey: .origin) ?? (isSync ? .sync : .user),
            key: try values.decodeIfPresent(Key.self, forKey: .key) ?? .none,
            from: isSync ? .werf : try values.decodeIfPresent(Sender.self, forKey: .from) ?? .werf,
            cut: try values.decodeIfPresent(Bool.self, forKey: .cut) ?? false,
            targetShown: try values.decodeIfPresent(Bool.self, forKey: .targetShown) ?? true,
            confirm: try values.decodeIfPresent(Bool.self, forKey: .confirm) ?? false)
        if isSync { source = try values.decode(ItemPath.self, forKey: .from) }
        extras = try values.decodeIfPresent(Bool.self, forKey: .extras) ?? false
        zip = try values.decodeIfPresent(ItemPath.self, forKey: .zip)
        isWholeZip = try action == .extract && (!values.contains(.items) || values.decodeNil(forKey: .items))
    }
}

/// The facts that "Compare" shows of the two items of a clash (US-6/AC19).
public struct ClashFacts: Equatable, Codable, Sendable {
    public struct Side: Equatable, Codable, Sendable {
        public var folder: ItemPath
        public var size: Int64
        public var modified: Date
        public var created: Date?
    }
    public enum Newer: String, Codable, Sendable { case source, target, same }

    public var source: Side
    public var target: Side
    public var newer: Newer

    init(source: Item, target: Item) {
        func side(_ item: Item) -> Side {
            Side(
                folder: item.path.parent, size: item.size, modified: item.fingerprint.modifiedDate,
                created: item.created)
        }
        self.source = side(source)
        self.target = side(target)
        // Dates less than 2 seconds apart count as the same: some disks keep no finer time (V5).
        let apart = source.fingerprint.modified - target.fingerprint.modified
        newer = abs(apart) <= 2_000_000_000 ? .same : apart > 0 ? .source : .target
    }
}

public struct Clash: Equatable, Codable, Sendable {
    public var with: ItemKind
    public var offers: [Choice]
    /// Why "replace" is not offered.
    public var replaceRefused: ErrorCode?
    public var facts: ClashFacts?

    public init(with kind: ItemKind, offers: [Choice], replaceRefused: ErrorCode? = nil, facts: ClashFacts? = nil) {
        self.with = kind
        self.offers = offers
        self.replaceRefused = replaceRefused
        self.facts = facts
    }
}

/// What a folder has besides its contents: dates, rights, tags and other attributes.
public struct FolderDetails: Equatable, Codable, Sendable {
    /// Nanoseconds since 1970, UTC.
    public var modified: Int64
    public var created: Int64?
    public var rights: Int
    public var attributes: [String: Data]

    public init(modified: Int64, created: Int64? = nil, rights: Int, attributes: [String: Data] = [:]) {
        self.modified = modified
        self.created = created
        self.rights = rights
        self.attributes = attributes
    }
}

/// One item that Werf copied, with the fingerprint of the original and of the copy.
public struct CopiedItem: Equatable, Codable, Sendable {
    /// The place below the copied item; empty for the item itself.
    public var below: [String]
    public var kind: ItemKind
    public var original: Fingerprint
    public var copy: Fingerprint
}

/// An old item that an undo brings back after the new one has left its place.
public struct Restore: Equatable, Codable, Sendable {
    public var from: ItemPath
    public var to: ItemPath
    public var fingerprint: Fingerprint
}

/// Why a step is in the plan of a sync.
public enum Why: String, Codable, Sendable { case new, changed, newerThere, extra }

/// An item that goes into a zip.
public struct ZippedItem: Equatable, Codable, Sendable {
    public var path: ItemPath
    public var fingerprint: Fingerprint
}

/// What the plan of a sync is about, for the check at Enter and for the line above the ghost files.
public struct SyncFacts: Equatable, Codable, Sendable {
    public var from: ItemPath
    public var to: ItemPath
    public var source: FolderMark
    public var target: FolderMark
    /// Whether the extra items go to the Trash.
    public var extras: Bool
    /// The extra items while they stay. They are no part of the plan then, and nothing happens to them.
    public var staying: [Step]? = nil
    /// What could not be read. Nothing in it changes, on either side.
    public var unread: [ItemPath]
}

public struct Step: Equatable, Sendable {
    public var n: Int
    public var kind: StepKind
    public var source: ItemPath?
    public var target: ItemPath?
    public var clash: Clash?
    public var choice: Choice?
    public var fingerprint: Fingerprint?
    public var targetFingerprint: Fingerprint?
    /// The folder of the target when the plan was made.
    public var targetFolder: FolderMark?
    /// The step of the folder that this item lies in, for the items of a merge.
    public var parent: Int?
    /// Werf made up the name, so it may take the next free one.
    public var freeName: Bool?
    /// The name that a free name is made from.
    public var baseName: String?
    /// Why this step cannot be done, known before the run. It then changes nothing and says so.
    public var refused: ErrorCode?
    // Only in the plan of an undo.
    /// What a folder that a merge removed had: its dates, tags and rights (D22).
    public var details: FolderDetails?
    public var restore: Restore?
    public var copied: [CopiedItem]?
    public var original: ItemPath?
    // Only of `setTags`: the tags that the item gets, and those that it had.
    public var tags: [FileTag]?
    public var tagsBefore: [FileTag]?
    /// Only in a sync.
    public var why: Why?
    /// The zip that the item comes out of. `source` is then the place in it, or the zip itself.
    public var zip: ItemPath?
    /// What goes into a new zip.
    public var items: [ZippedItem]?

    public init(n: Int, kind: StepKind, source: ItemPath? = nil, target: ItemPath? = nil) {
        self.n = n
        self.kind = kind
        self.source = source
        self.target = target
    }
}

extension Step: Codable {
    enum CodingKeys: CodingKey {
        case n, kind, source, target, clash, choice, fingerprint, targetFingerprint, targetFolder
        case parent, freeName, baseName, refused, details, restore, copied, original, tags, tagsBefore
        case why, zip, items
    }

    public func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(n, forKey: .n)
        try values.encode(kind, forKey: .kind)
        // The fields that 5.8 names are always there, also when they are empty.
        try values.encode(source, forKey: .source)
        try values.encode(target, forKey: .target)
        try values.encode(clash, forKey: .clash)
        try values.encode(choice, forKey: .choice)
        try values.encode(fingerprint, forKey: .fingerprint)
        try values.encode(targetFingerprint, forKey: .targetFingerprint)
        try values.encodeIfPresent(targetFolder, forKey: .targetFolder)
        try values.encodeIfPresent(parent, forKey: .parent)
        try values.encodeIfPresent(freeName, forKey: .freeName)
        try values.encodeIfPresent(baseName, forKey: .baseName)
        try values.encodeIfPresent(refused, forKey: .refused)
        try values.encodeIfPresent(details, forKey: .details)
        try values.encodeIfPresent(restore, forKey: .restore)
        try values.encodeIfPresent(copied, forKey: .copied)
        try values.encodeIfPresent(original, forKey: .original)
        try values.encodeIfPresent(tags, forKey: .tags)
        try values.encodeIfPresent(tagsBefore, forKey: .tagsBefore)
        try values.encodeIfPresent(why, forKey: .why)
        try values.encodeIfPresent(zip, forKey: .zip)
        try values.encodeIfPresent(items, forKey: .items)
    }
}

public struct Warning: Equatable, Codable, Sendable {
    public var code: ErrorCode
    public var disk: ItemPath?
    public var item: ItemPath?
    /// The name in a zip of an item that is left out. It can be no place on the disk.
    public var name: String?

    public init(_ code: ErrorCode, disk: ItemPath? = nil, item: ItemPath? = nil, name: String? = nil) {
        self.code = code
        self.disk = disk
        self.item = item
        self.name = name
    }
}

/// The id of a plan and of its run: a uuid in small letters. It names files, so it is checked.
public struct RunID: Hashable, Codable, Sendable, CustomStringConvertible {
    public let description: String

    public init() { description = UUID().uuidString.lowercased() }

    public init(_ text: String) throws(WerfError) {
        guard let id = UUID(uuidString: text) else { throw WerfError(.notUnderstood) }
        description = id.uuidString.lowercased()
    }

    public init(from decoder: any Decoder) throws {
        try self.init(decoder.singleValueContainer().decode(String.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}

public struct Plan: Equatable, Codable, Sendable {
    public private(set) var type = "plan"
    public var id: RunID
    public var origin: Origin
    public var showGhosts: Bool
    public var steps: [Step]
    public var warnings: [Warning]
    /// The user confirmed that something is deleted for good.
    public var confirm: Bool?
    /// The other application that the items come from.
    public var app: String?
    public var sync: SyncFacts?
    /// The plugin that proposed it, and its part.
    public var plugin: PluginMark?

    public init(
        id: RunID = RunID(), origin: Origin, showGhosts: Bool = false, steps: [Step],
        warnings: [Warning] = [], confirm: Bool? = nil, app: String? = nil, sync: SyncFacts? = nil, plugin: PluginMark? = nil
    ) {
        self.id = id
        self.origin = origin
        self.showGhosts = showGhosts
        self.steps = steps
        self.warnings = warnings
        self.confirm = confirm
        self.app = app
        self.sync = sync
        self.plugin = plugin
    }

    private enum CodingKeys: CodingKey { case type, id, origin, showGhosts, steps, warnings, confirm, app, sync, plugin }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try values.decode(RunID.self, forKey: .id),
            origin: try values.decodeIfPresent(Origin.self, forKey: .origin) ?? .user,
            showGhosts: try values.decodeIfPresent(Bool.self, forKey: .showGhosts) ?? false,
            steps: try values.decode([Step].self, forKey: .steps),
            warnings: try values.decodeIfPresent([Warning].self, forKey: .warnings) ?? [],
            confirm: try values.decodeIfPresent(Bool.self, forKey: .confirm),
            app: try values.decodeIfPresent(String.self, forKey: .app),
            sync: try values.decodeIfPresent(SyncFacts.self, forKey: .sync),
            plugin: try values.decodeIfPresent(PluginMark.self, forKey: .plugin))
    }

    func children(of n: Int?) -> [Step] { steps.filter { $0.parent == n } }
}

/// Which plugin a plan or a recent move comes from: its id, its name and the title of its action.
public struct PluginMark: Equatable, Codable, Sendable {
    public var id: String
    public var name: String
    public var title: String

    public init(id: String, name: String, title: String) { (self.id, self.name, self.title) = (id, name, title) }
}

/// The user's choices: per step number, or one for all clashes.
public struct Choices: Decodable, Equatable, Sendable {
    public var all: Choice?
    public var byStep: [Int: Choice]

    public init(all: Choice? = nil, _ byStep: [Int: Choice] = [:]) {
        self.all = all
        self.byStep = byStep
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.singleValueContainer().decode([String: Choice].self)
        self.init()
        for (key, choice) in values {
            if key == "all" {
                all = choice
            } else if let n = Int(key) {
                byStep[n] = choice
            } else {
                throw WerfError(.notUnderstood)
            }
        }
    }
}

// MARK: - Run

/// The states of a run and of its items (3.1, 3.2). `interrupted` is an item that a crash stopped.
public enum RunState: String, Codable, Sendable {
    case queued, running, paused, stopping, cancelled, finished, interrupted
}

public enum ItemState: String, Codable, Sendable {
    case pending, running, done, skipped, failed, cancelled, interrupted
}

/// What recovery did with an item that was not finished.
public enum Found: String, Codable, Sendable { case cleaned, completed, putBack, bothKept, untouched }

/// An item of a zip that Werf did not unpack, by its name in the zip, which can be no place on the disk.
public struct RefusedName: Equatable, Codable, Sendable {
    public var name: String
    public var reason: ErrorCode

    public init(_ name: String, _ reason: ErrorCode = .zipUnsafe) {
        self.name = name
        self.reason = reason
    }
}

public struct ItemResult: Equatable, Sendable {
    public var n: Int
    public var source: ItemPath?
    public var target: ItemPath?
    public var state: ItemState
    public var reason: ErrorCode?
    public var detail: ErrorDetail?
    public var notKept: [Property] = []
    public var trashedTo: ItemPath?
    public var keptAs: ItemPath?
    /// What stayed behind of this item, because it is new or changed.
    public var left: [ItemPath]?
    /// What was left out of a zip, or the one item that stopped the unpacking.
    public var refused: [RefusedName]?
    public var found: Found?

    public init(_ step: Step, state: ItemState = .pending) {
        n = step.n
        source = step.source
        target = step.target
        self.state = state
    }
}

extension ItemResult: Codable {
    enum CodingKeys: CodingKey {
        case n, source, target, state, reason, detail, notKept, trashedTo, keptAs, left, refused, found
    }

    public func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(n, forKey: .n)
        try values.encode(source, forKey: .source)
        try values.encode(target, forKey: .target)
        try values.encode(state, forKey: .state)
        try values.encode(reason, forKey: .reason)
        try values.encodeIfPresent(detail, forKey: .detail)
        try values.encode(notKept, forKey: .notKept)
        try values.encode(trashedTo, forKey: .trashedTo)
        try values.encode(keptAs, forKey: .keptAs)
        try values.encodeIfPresent(left, forKey: .left)
        try values.encodeIfPresent(refused, forKey: .refused)
        try values.encodeIfPresent(found, forKey: .found)
    }
}

public struct RunResult: Equatable, Encodable, Sendable {
    public private(set) var type = "result"
    public var run: RunID?
    public var state: RunState
    public var items: [ItemResult]
    public var bytes: Int64
    /// Working time: without sleep, pauses and holds (NAT-09).
    public var seconds: Double
    /// Not in the output: which kind of run it was, and the plan that it followed.
    public var action = RunAction.run
    public var plan: Plan?

    public init(run: RunID?, state: RunState, items: [ItemResult], bytes: Int64 = 0, seconds: Double = 0) {
        self.run = run
        self.state = state
        self.items = items
        self.bytes = bytes
        self.seconds = seconds
    }

    private enum CodingKeys: CodingKey { case type, run, state, items, bytes, seconds }

    public func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(type, forKey: .type)
        try values.encode(run, forKey: .run)
        try values.encode(state, forKey: .state)
        try values.encode(items, forKey: .items)
        try values.encode(bytes, forKey: .bytes)
        try values.encode((seconds * 1000).rounded() / 1000, forKey: .seconds)
    }

    /// Whether the run did all that it was asked, apart from what was skipped.
    public var succeeded: Bool {
        state != .cancelled && !items.contains { $0.state == .failed || $0.state == .cancelled }
    }
}

/// The names of the changes on disk that `--trace` numbers (5.8).
public enum CallName: String, Codable, Sendable {
    case journal, makeFolder, makeFile, clone, copy, place, rename, trash, untrash, delete, setTags
    case zipWrite, extract

    /// Whether the call goes on for some bytes, so that a point can lie inside it.
    var hasBytes: Bool { [.copy, .zipWrite, .extract].contains(self) }
}

public struct Call: Equatable, Encodable, Sendable {
    public private(set) var type = "call"
    public var n: Int
    public var call: CallName
    /// Where the item is after the call; for `delete` and `trash` the item that goes.
    public var path: ItemPath
    public var from: ItemPath?
    public var to: ItemPath?
    public var bytes: Int64?
}

public enum RunEvent: Sendable {
    public struct State: Encodable, Sendable {
        public private(set) var type = "state"
        public var run: RunID?
        public var state: RunState
        public var reason: ErrorCode?
        /// The items so far, when the run pauses.
        public var items: [ItemResult]?
        public var bytes: Int64?
        /// The full disk is the one with Werf's own folder, not the one of the run. For the window only.
        public var isOwnDisk = false

        private enum CodingKeys: CodingKey { case type, run, state, reason, items, bytes }
    }
    public struct Progress: Encodable, Sendable {
        public private(set) var type = "progress"
        public var run: RunID?
        public var done: Int
        public var of: Int
        public var bytes: Int64
        public var seconds: Double
    }
    public struct Held: Encodable, Sendable {
        public private(set) var type = "held"
        public var run: RunID?
        public var at: String
        public var bytes: Int64
    }

    case state(State)
    /// An online only file comes in before it is copied.
    case downloading(RunID, ItemPath)
    case item(RunID?, ItemResult)
    case progress(Progress)
    case call(Call)
    case held(Held)
    case result(RunResult)
}
