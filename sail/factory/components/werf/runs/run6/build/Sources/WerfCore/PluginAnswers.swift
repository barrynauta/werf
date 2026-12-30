import Foundation

// What Werf asks a plugin, and the fixed types that its answers are read into (5.10, OWT-A08).

/// A fault of a plugin (6.14). It ends the process and counts; nothing of its answer is used.
public struct PluginFault: Error, Equatable, Sendable {
    public var code: ErrorCode
    /// What was wrong, for the test program. It never goes in the log.
    public var why: String

    public init(_ code: ErrorCode, _ why: String = "") { (self.code, self.why) = (code, why) }
    static func form(_ why: String) -> PluginFault { PluginFault(.pluginForm, why) }
    static func rule(_ why: String) -> PluginFault { PluginFault(.pluginRule, why) }

    public static let codes: Set<ErrorCode> = [.pluginCrash, .pluginTime, .pluginLarge, .pluginForm, .pluginRule, .pluginMemory, .pluginDisk]
}

/// An item as a plugin gets it. The place is the real one, with links in the folders above resolved.
public struct PluginItem: Equatable, Sendable {
    public var path: ItemPath
    public var size: Int64
    public var modified: Date?
    public var kind: ItemKind
    public var isHidden: Bool
    /// Reading it would bring the file onto this Mac.
    public var isOnlineOnly: Bool

    public init(_ path: ItemPath, size: Int64 = 0, modified: Date? = nil, kind: ItemKind = .file, isHidden: Bool = false, isOnlineOnly: Bool = false) {
        (self.path, self.size, self.modified) = (path, size, modified)
        (self.kind, self.isHidden, self.isOnlineOnly) = (kind, isHidden, isOnlineOnly)
    }

    public init(_ item: Item) { self.init(item.path, size: item.size, modified: item.fingerprint.modifiedDate, kind: item.kind) }

    func value(_ paths: PluginPaths) -> JSONValue {
        .object([
            "path": .string(paths.text(path)), "name": .string(path.name), "size": .int(size),
            "modified": modified.map { .string($0.formatted(.iso8601)) } ?? .null,
            "kind": .string(kind == .folder ? "folder" : kind == .link ? "link" : "file"),
        ])
    }
}

/// How the places of the core stand on the disk. In the app both are the same; the test program keeps
/// everything below one folder, and a plugin always gets whole paths.
public struct PluginPaths: Equatable, Sendable {
    /// The forms of the top folder; the first one is the real one.
    public var tops: [ItemPath]
    public init(tops: [ItemPath] = [.root]) { self.tops = tops }

    public func text(_ path: ItemPath) -> String { tops[0].appending(parts: path.parts).absolute }

    /// A place that a plugin names; nothing when it lies outside, or leads up.
    public func path(_ text: String) -> ItemPath? {
        guard let path = ItemPath(absolute: text), let top = tops.first(where: path.isSameOrInside) else { return nil }
        return ItemPath.root.appending(parts: Array(path.parts.dropFirst(top.parts.count)))
    }
}

public enum PluginRequest: Equatable, Sendable {
    /// `otherFolder` is known also when the plugin does not get it: a plan may put items there.
    case action([PluginItem], folder: ItemPath, otherFolder: ItemPath?, input: String?)
    case column([PluginItem])
    case preview(PluginItem)
    case source(input: String?)

    public var kind: PluginKind {
        switch self {
        case .action: .action
        case .column: .column
        case .preview: .preview
        case .source: .source
        }
    }

    public var items: [PluginItem] {
        switch self {
        case .action(let items, _, _, _), .column(let items): items
        case .preview(let item): [item]
        case .source: []
        }
    }

    /// The arguments of the call. `fresh` is the whole path of the folder for new files.
    public func arguments(_ entry: PluginManifest.Entry, fresh: String?, _ paths: PluginPaths) -> JSONValue {
        func text(_ text: String?) -> JSONValue { text.map { .string($0) } ?? .null }
        switch self {
        case .action(let items, let folder, let other, let input):
            return .object([
                "items": .array(items.map { $0.value(paths) }), "folder": .string(paths.text(folder)),
                "otherFolder": entry.target ? text(other.map(paths.text)) : .null, "input": text(input),
                "fresh": entry.answers.contains(.files) ? text(fresh) : .null,
            ])
        case .column(let items): return .object(["items": .array(items.map { $0.value(paths) })])
        case .preview(let item): return .object(["item": item.value(paths)])
        case .source(let input): return .object(["input": text(input)])
        }
    }
}

public enum PluginLimits {
    public static let answer = 4_000_000
    public static let items = 5000
    public static let columnItems = 200
    public static let sourceItems = 5000
    public static let text = 2000
    public static let reason = 300
    public static let title = 100
    public static let tableColumns = 50
    public static let tableRows = 2000
    public static let files = 2000
    public static let freshBytes: Int64 = 500_000_000
    public static let idle: TimeInterval = 30
    public static let check: TimeInterval = 5
    public static let faultTime: TimeInterval = 600
    public static let faults = 3
    public static let cache = 20_000

    /// How long a call may take, in seconds.
    public static func time(_ kind: PluginKind) -> TimeInterval {
        switch kind {
        case .column: 2
        case .preview: 5
        case .source: 10
        case .action: 60
        }
    }
}

/// A value in a column of a plugin.
public enum PluginValue: Equatable, Sendable {
    case text(String), number(Double), date(Date), bool(Bool)

    /// What a list sorts by: the number, or else the words. No stands before yes.
    var number: Double {
        switch self {
        case .text: 0
        case .number(let number): number
        case .date(let date): date.timeIntervalSinceReferenceDate
        case .bool(let isOn): isOn ? 1 : 0
        }
    }
    var words: String { if case .text(let text) = self { text } else { "" } }

    public var json: JSONValue {
        switch self {
        case .text(let text): .string(text)
        case .number(let number): Int64(exactly: number).map { .int($0) } ?? .number(number)
        case .date(let date): .string(date.formatted(.iso8601))
        case .bool(let bool): .bool(bool)
        }
    }
}

public enum PluginPreview: Equatable, Sendable {
    case text(String), markdown(String), png(Data)
    case table(columns: [String], rows: [[String]])
}

/// A place that a source section shows.
public struct PluginHit: Equatable, Sendable {
    public var path: ItemPath
    public var title: String?
    public init(_ path: ItemPath, title: String? = nil) { (self.path, self.title) = (path, title) }
}

/// What macOS kept from the plugin (WRF-R117).
public enum PluginAccess: String, Codable, Sendable { case fullDisk, files }

/// An answer that has its form. Paths are still as the plugin wrote them, so nothing here is trusted.
public enum PluginAnswer: Equatable, Sendable {
    case plan(title: String, [PlanStep])
    case files([NewFile])
    case text(String)
    case cannot(String, PluginAccess?)
    case values([Cell])
    case shows(PluginPreview)
    case places([Place])

    public struct PlanStep: Equatable, Sendable {
        public var kind: SessionStep.Kind
        public var from: String?
        public var to: String?
    }
    public struct NewFile: Equatable, Sendable {
        public var file: String
        public var name: String
    }
    public struct Cell: Equatable, Sendable {
        public var path: String
        public var value: PluginValue?
    }
    public struct Place: Equatable, Sendable {
        public var path: String
        public var title: String?
    }

    // MARK: The form

    /// Reads an answer as the form of its tool says. A field that the form does not know is left out.
    public init(_ data: Data, for entry: PluginManifest.Entry) throws(PluginFault) {
        if data.count > PluginLimits.answer { throw PluginFault(.pluginLarge, "the answer is larger than 4 MB") }
        guard case .object(let fields)? = try? WerfJSON.decode(JSONValue.self, from: data) else { throw .form("not a JSON object") }
        let form = Fields(fields)
        if fields[entry.kind == .preview ? "shows" : "answer"]?.text == "cannot" {
            var access: PluginAccess?
            if let given = form["access"] {
                guard let known = given.text.flatMap(PluginAccess.init) else { throw .form("access") }
                access = known
            }
            self = .cannot(try form.text("reason", PluginLimits.reason), access)
            return
        }
        switch entry.kind {
        case .action: self = try Self.action(form, entry)
        case .column:
            self = .values(
                try form.objects("values", PluginLimits.columnItems).map { cell throws(PluginFault) in
                    Cell(path: try cell.text("path", .max), value: try Self.value(cell["value"], entry.value))
                })
        case .preview: self = .shows(try Self.preview(form))
        case .source:
            // Too many places break a rule, not the form (5.10), so that is not looked at here.
            self = .places(
                try form.objects("items", .max).map { place throws(PluginFault) in
                    Place(path: try place.text("path", .max), title: place["title"] == nil ? nil : try place.text("title", PluginLimits.title))
                })
        }
    }

    private static func action(_ form: Fields, _ entry: PluginManifest.Entry) throws(PluginFault) -> PluginAnswer {
        guard let answer = form["answer"]?.text.flatMap(PluginManifest.Answer.init) else { throw .form("answer") }
        guard entry.answers.contains(answer) else { throw .form("the manifest does not name the answer \(answer.rawValue)") }
        switch answer {
        case .text: return .text(try form.text("text", PluginLimits.text))
        case .files:
            let files = try form.objects("files", .max).map { file throws(PluginFault) in
                NewFile(file: try file.text("file", .max), name: try file.text("name", .max))
            }
            if files.isEmpty { throw .form("files") }
            return .files(files)
        case .plan:
            let steps = try form.objects("steps", .max).map { step throws(PluginFault) in
                guard let kind = step["kind"]?.text.flatMap(SessionStep.Kind.init) else { throw .form("the kind of a step") }
                func path(_ name: String) throws(PluginFault) -> String {
                    let path = try step.text(name, .max)
                    guard path.utf8.first == UInt8(ascii: "/") else { throw .form("\(name) is not a whole path") }
                    return path
                }
                return PlanStep(
                    kind: kind, from: kind == .makeFolder ? nil : try path("from"), to: kind == .trash ? nil : try path("to"))
            }
            if steps.isEmpty { throw .form("steps") }
            return .plan(title: try form.text("title", PluginLimits.title), steps)
        }
    }

    private static func value(_ value: JSONValue?, _ type: PluginManifest.ValueType) throws(PluginFault) -> PluginValue? {
        guard let value, value != .null else { return nil }
        switch type {
        case .text: if let text = value.text, text.unicodeScalars.count <= PluginLimits.text { return .text(text) }
        case .number: if let number = value.double, number.isFinite { return .number(number) }
        case .bool: if let bool = value.bool { return .bool(bool) }
        case .date: if let date = value.text.flatMap(Self.date) { return .date(date) }
        }
        throw .form("a value is not \(type.rawValue)")
    }

    private static func date(_ text: String) -> Date? {
        (try? Date(text, strategy: .iso8601)) ?? (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
    }

    private static func preview(_ form: Fields) throws(PluginFault) -> PluginPreview {
        switch form["shows"]?.text {
        case "text": return .text(try form.text("text", PluginLimits.text))
        case "markdown": return .markdown(try form.text("text", PluginLimits.text))
        case "png":
            guard let data = form["data"]?.text.flatMap({ Data(base64Encoded: $0) }),
                data.starts(with: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
            else { throw .form("data is not a PNG") }
            return .png(data)
        case "table":
            let columns = try form.texts("columns", PluginLimits.tableColumns)
            guard let given = form["rows"]?.list, given.count <= PluginLimits.tableRows else { throw .form("rows") }
            var rows: [[String]] = []
            for row in given {
                let row = try Fields(["rows": row]).texts("rows", PluginLimits.tableColumns)
                guard row.count <= columns.count else { throw .form("a row has more cells than the table") }
                rows.append(row)
            }
            return .table(columns: columns, rows: rows)
        default: throw .form("shows")
        }
    }

    /// The fields of one object. A field that is null counts as left out.
    private struct Fields {
        var fields: [String: JSONValue]
        init(_ fields: [String: JSONValue]) { self.fields = fields }

        subscript(name: String) -> JSONValue? { fields[name] == .null ? nil : fields[name] }

        func text(_ name: String, _ most: Int) throws(PluginFault) -> String {
            guard let text = self[name]?.text, !text.utf8.contains(0) else { throw .form(name) }
            guard text.utf8.count <= most || text.unicodeScalars.count <= most else { throw .form("\(name) is too long") }
            return text
        }
        func texts(_ name: String, _ most: Int) throws(PluginFault) -> [String] {
            guard let list = self[name]?.list, list.count <= most else { throw .form(name) }
            let texts = list.compactMap(\.text)
            guard texts.count == list.count, texts.allSatisfy({ $0.unicodeScalars.count <= PluginLimits.text }) else { throw .form(name) }
            return texts
        }
        func objects(_ name: String, _ most: Int) throws(PluginFault) -> [Fields] {
            guard let list = self[name]?.list, list.count <= most else { throw .form(name) }
            var objects: [Fields] = []
            for value in list {
                guard case .object(let fields) = value else { throw .form(name) }
                objects.append(Fields(fields))
            }
            return objects
        }
    }
}

/// What Werf shows or does after a call: an answer that passed every check.
public enum PluginResult: Equatable, Sendable {
    /// Has the origin `plugin`, and waits for the user's own Enter.
    case plan(Plan)
    case text(String)
    case cannot(String, PluginAccess?)
    /// By the place that was sent; an item without a value is left out.
    case values([ItemPath: PluginValue])
    case shows(PluginPreview)
    case places([PluginHit])
}

/// The rules of 5.10 for an answer that has its form.
public struct PluginRules: Sendable {
    public var planner: Planner
    /// Places that no plan may touch and no section shows, besides Werf's own folders.
    public var guarded: [ItemPath]
    public var paths: PluginPaths

    public init(planner: Planner, guarded: [ItemPath], paths: PluginPaths = PluginPaths()) {
        (self.planner, self.guarded, self.paths) = (planner, guarded, paths)
    }

    /// Throws a `PluginFault`, or a `WerfError` when the disk changed meanwhile and the plugin is not to blame.
    public func check(_ answer: PluginAnswer, for request: PluginRequest, fresh: ItemPath?, mark: PluginMark) throws -> PluginResult {
        switch answer {
        case .text(let text): return .text(text)
        case .cannot(let reason, let access): return .cannot(reason, access)
        case .shows(let preview): return .shows(preview)
        case .values(let cells):
            let sent = Set(request.items.map(\.path))
            var values: [ItemPath: PluginValue] = [:]
            for cell in cells {
                guard let path = paths.path(cell.path), sent.contains(path) else { throw PluginFault.rule("a value for an item that was not sent") }
                values[path] = cell.value
            }
            return .values(values)
        case .places(let places):
            guard places.count <= PluginLimits.sourceItems else { throw PluginFault.rule("more than 5,000 items") }
            return .places(try hits(places))
        case .plan(let title, let steps):
            guard case .action(let items, let folder, let other, _) = request else { throw PluginFault.form("answer") }
            var plan = try planner.plan(plugin: steps, items: items.map(\.path), bases: [folder] + [other].compactMap(\.self), guarded: guarded, paths)
            plan.plugin = PluginMark(id: mark.id, name: mark.name, title: mark.title)
            return .plan(plan)
        case .files(let files):
            guard case .action(_, let folder, _, _) = request, let fresh else { throw PluginFault.form("answer") }
            var plan = try planner.plan(files: files, fresh: fresh, into: folder, guarded: guarded)
            plan.plugin = mark
            return .plan(plan)
        }
    }

    /// Only what is there and is not Werf's own (6.14). A last link is not followed.
    private func hits(_ places: [PluginAnswer.Place]) throws -> [PluginHit] {
        let own = planner.settings.ownFolders + guarded
        return try places.compactMap { place in
            guard place.path.utf8.first == UInt8(ascii: "/") else { throw PluginFault.rule("a place that is not a whole path") }
            guard let path = paths.path(place.path), !path.isRoot, let item = try? planner.item(at: path),
                !own.contains(where: item.path.isSameOrInside)
            else { return nil }
            return PluginHit(item.path, title: place.title)
        }
    }
}

extension Planner {
    /// The plan of a plugin (5.10): every item was sent, and every target is a folder that the user sees.
    /// A step that breaks a rule is a fault, and the plan is refused as a whole.
    func plan(plugin steps: [PluginAnswer.PlanStep], items: [ItemPath], bases: [ItemPath], guarded: [ItemPath], _ paths: PluginPaths) throws -> Plan {
        guard steps.count <= ToolCall.mostSteps else { throw PluginFault.rule("more than 2,000 steps") }
        let sent = Set(items)
        let own = settings.ownFolders + guarded
        let open = Set((items.map(\.parent) + bases).map { (try? fs.resolve($0)) ?? $0 })
        /// Folders of this plan in which items may go.
        var made = Set<ItemPath>()
        var given: [SessionStep] = []
        for (index, step) in steps.enumerated() {
            func broken(_ why: String) -> PluginFault { .rule("step \(index + 1): \(why)") }
            /// The place with the links in its folders resolved. A folder that is not there stays as it is.
            func place(_ text: String?) throws -> ItemPath? {
                guard let text else { return nil }
                guard let path = paths.path(text), !path.isRoot else { throw broken("not a place that a plan can name") }
                let place = ((try? fs.resolve(path.parent)) ?? path.parent).appending(path.name)
                guard !own.contains(where: { place.isSameOrInside($0) || $0.isInside(place) }) else { throw broken("Werf's own folders, or those of Claude Code") }
                return place
            }
            let (from, to) = (try place(step.from), try place(step.to))
            if let from, !sent.contains(from) { throw broken("an item that was not sent") }
            if let to {
                guard (try? ItemName.validate(to.name)) != nil else { throw broken("a name that no item can have") }
                guard open.contains(to.parent) || made.contains(to.parent) else { throw broken("a folder that is not in view") }
                if step.kind == .rename, from?.parent != to.parent { throw broken("a new name in another folder") }
                if step.kind == .makeFolder, open.contains(to.parent) { made.insert(to) }
            }
            given.append(SessionStep(step.kind, from: from, to: to))
        }
        let draft: [Step]
        let warnings: [Warning]
        // What is gone or taken since the call is no fault of the plugin.
        do { (draft, warnings) = try self.steps(given, origin: .plugin) } catch let odd as OddStep { throw odd.error }
        // A folder that the plan makes counts too, also when nothing goes into it.
        let makes = draft.count { $0.kind == .makeFolder }
        guard max(Self.folders(of: draft).count, makes) <= ToolCall.mostFolders else { throw PluginFault.rule("more than 30 folders") }
        return Plan(origin: .plugin, showGhosts: true, steps: draft, warnings: warnings)
    }

    /// New files that a plugin made in its fresh folder go into the folder of the active pane.
    func plan(files: [PluginAnswer.NewFile], fresh: ItemPath, into: ItemPath, guarded: [ItemPath]) throws -> Plan {
        guard files.count <= PluginLimits.files else { throw PluginFault.rule("more than 2,000 files") }
        var draft = Draft(origin: .plugin)
        let real = try fs.resolve(fresh)
        var used = Set<ItemPath>()
        let folder: Item
        do { folder = try targetFolder(into) } catch let error as WerfError where error.detail == .ownFolder {
            throw PluginFault.rule("Werf's own folders, or those of Claude Code")
        }
        guard !guarded.contains(where: folder.path.isSameOrInside) else { throw PluginFault.rule("Werf's own folders, or those of Claude Code") }
        let disk = try fs.volume(folder.path)
        for new in files {
            guard (try? ItemName.validate(new.file)) != nil, (try? ItemName.validate(new.name)) != nil else {
                throw PluginFault.rule("a name that no file can have")
            }
            guard let source = try? fs.read(real.appending(new.file)), source.kind == .file, source.path.parent == real,
                used.insert(source.path).inserted
            else { throw PluginFault.rule("a file that is not in the fresh folder") }
            try addTransfer(.place, source, to: folder, disk, parent: nil, name: new.name, &draft)
        }
        return Plan(origin: .plugin, showGhosts: true, steps: draft.steps, warnings: draft.warnings)
    }
}
