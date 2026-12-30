import Foundation

// The seven tools of a session, and the plans that it proposes (5.4, WRF-R83).

/// A plan of a session is another type than one of the user: it has no word for what only the user
/// may do, so "Delete Now" cannot be said in it (AD-04).
public struct SessionStep: Equatable, Sendable {
    public enum Kind: String, Sendable { case copy, move, rename, makeFolder, trash }
    public var kind: Kind
    public var from: ItemPath?
    public var to: ItemPath?

    public init(_ kind: Kind, from: ItemPath? = nil, to: ItemPath? = nil) {
        self.kind = kind
        self.from = from
        self.to = to
    }
}

/// Why a session does not get what it asked, in the words of `ans.*`.
public struct ToolRefusal: Error, Equatable, Sendable {
    public var message: Message
    public init(_ key: String, _ values: [String: String] = [:]) { message = Message(key, values) }
    static func step(_ n: Int, _ reason: String) -> ToolRefusal { .init("ans.badStep", ["n": String(n), "reason": reason]) }
}

public enum ToolCall: Equatable, Sendable {
    case look
    case openFolder(ItemPath)
    case selectItems(tab: String, [ItemPath])
    case setView(tab: String, view: PaneViewKind?, sort: SortOrder?)
    case addToStack([ItemPath])
    case showPlan(title: String, [SessionStep])
    case planResult(String)

    public static let names = ["look", "open_folder", "select_items", "set_view", "add_to_stack", "show_plan", "plan_result"]
    public static let mostSteps = 2000
    public static let mostFolders = 30
    public static let mostWaitingPerSession = 3
    public static let mostWaiting = 10
    public static let mostTabs = 5
    public static let mostSelected = 500

    /// Reads the input of a call into fixed types. What does not fit is refused with a reason.
    public init(_ tool: String, _ input: JSONValue, _ texts: Texts) throws(ToolRefusal) {
        var fields: [String: JSONValue] = [:]
        if case .object(let given) = input { fields = given }
        func missing(_ name: String) -> ToolRefusal { .step(1, texts["reason.unknown", ["code": "\(name): \(ErrorCode.notUnderstood.rawValue)"]]) }
        func path(_ name: String) throws(ToolRefusal) -> ItemPath {
            guard let path = fields[name]?.text.flatMap(ItemPath.init(absolute:)) else { throw missing(name) }
            return path
        }
        func paths() throws(ToolRefusal) -> [ItemPath] {
            let given = fields["paths"]?.list ?? []
            let paths = given.compactMap { $0.text.flatMap(ItemPath.init(absolute:)) }
            guard !paths.isEmpty, paths.count == given.count else { throw missing("paths") }
            return paths
        }
        func text(_ name: String) throws(ToolRefusal) -> String {
            guard let text = fields[name]?.text else { throw missing(name) }
            return text
        }
        switch tool {
        case "look": self = .look
        case "open_folder": self = .openFolder(try path("folder"))
        case "select_items": self = .selectItems(tab: try text("tab"), try paths())
        case "set_view":
            var view: PaneViewKind?
            if let wanted = fields["view"]?.text {
                view = PaneViewKind(rawValue: wanted)
                if view == nil { throw missing("view") }
            }
            var order: SortOrder?
            if case .object(let sort)? = fields["sort"] {
                guard let column = sort["column"]?.text.flatMap(Column.init), column.part == nil else { throw missing("sort") }
                order = SortOrder(column, ascending: sort["ascending"]?.bool ?? true)
            }
            self = .setView(tab: try text("tab"), view: view, sort: order)
        case "add_to_stack": self = .addToStack(try paths())
        case "show_plan":
            let given = fields["steps"]?.list ?? []
            if given.count > Self.mostSteps { throw ToolRefusal("ans.tooLong") }
            guard !given.isEmpty else { throw missing("steps") }
            var steps: [SessionStep] = []
            for (index, value) in given.enumerated() { steps.append(try Self.step(index + 1, value, texts)) }
            self = .showPlan(title: String((fields["title"]?.text ?? "").prefix(80)), steps)
        case "plan_result": self = .planResult(try text("plan"))
        default: throw ToolRefusal("ans.noTool")
        }
    }

    private static func step(_ n: Int, _ value: JSONValue, _ texts: Texts) throws(ToolRefusal) -> SessionStep {
        func odd(_ code: ErrorCode) -> ToolRefusal { .step(n, texts["reason.unknown", ["code": code.rawValue]]) }
        guard case .object(let fields) = value else { throw odd(.notUnderstood) }
        // Any other kind, also one that only the user has, is no step at all here.
        guard let kind = fields["kind"]?.text.flatMap(SessionStep.Kind.init) else { throw odd(.notPermittedAction) }
        func path(_ name: String) throws(ToolRefusal) -> ItemPath {
            guard let path = fields[name]?.text.flatMap(ItemPath.init(absolute:)), !path.isRoot else { throw odd(.notUnderstood) }
            return path
        }
        switch kind {
        case .makeFolder: return SessionStep(kind, to: try path("to"))
        case .trash: return SessionStep(kind, from: try path("from"))
        case .copy, .move: return SessionStep(kind, from: try path("from"), to: try path("to"))
        case .rename:
            let (from, to) = (try path("from"), try path("to"))
            guard from.parent == to.parent else { throw odd(.notUnderstood) }
            return SessionStep(kind, from: from, to: to)
        }
    }
}

extension Planner {
    /// The plan of a session, or why it is refused (4.4). Nothing is changed and nothing is asked.
    ///
    /// `guarded` are places that no plan may touch besides Werf's own folders, such as `~/.claude`.
    public func plan(session steps: [SessionStep], guarded: [ItemPath], _ texts: Texts) throws(ToolRefusal) -> Plan {
        if steps.count > ToolCall.mostSteps { throw ToolRefusal("ans.tooLong") }
        let own = settings.ownFolders + guarded
        let (draft, warnings) = try { () throws(ToolRefusal) in
            do {
                return try self.steps(steps, origin: .session) { place in
                    if own.contains(where: { place.isSameOrInside($0) || $0.isInside(place) }) { throw ToolRefusal("ans.ownData") }
                }
            } catch let error as ToolRefusal {
                throw error
            } catch {
                let odd = error as? OddStep
                let error = odd?.error ?? WerfError(.noAccess)
                if error.detail == .ownFolder { throw ToolRefusal("ans.ownData") }
                throw .step(odd?.n ?? 1, texts[Reasons.message(error.code, error.detail, .init())])
            }
        }()
        if Self.folders(of: draft).count > ToolCall.mostFolders { throw ToolRefusal("ans.tooManyFolders") }
        return Plan(origin: .session, showGhosts: true, steps: draft, warnings: warnings)
    }

    /// The step that cannot be, and why.
    struct OddStep: Error {
        var n: Int
        var error: WerfError
    }

    /// The steps of a proposed plan as they are on the disk now. `isAllowed` throws for a place that no plan may touch.
    func steps(
        _ steps: [SessionStep], origin: Origin, isAllowed: (ItemPath) throws -> Void = { _ in }
    ) throws -> (steps: [Step], warnings: [Warning]) {
        var draft: [Step] = []
        var warnings: [Warning] = []
        /// Folders that this plan makes, and names that it takes.
        var made: Set<ItemPath> = []
        var taken: Set<ItemPath> = []
        for (index, given) in steps.enumerated() {
            let n = index + 1
            do {
                var step = try step(n, given, made)
                for place in [step.source, step.target] { if let place { try isAllowed(place) } }
                if step.kind == .makeFolder {
                    if let old = try existing(step.target!) { throw WerfError(.nameClash, path: old.path) }
                    made.insert(step.target!)
                } else {
                    try check(&step, taken, origin, &warnings)
                }
                if let target = step.target, step.clash == nil, step.refused == nil { taken.insert(target) }
                draft.append(step)
            } catch let error as WerfError {
                throw OddStep(n: n, error: error)
            }
        }
        return (draft, warnings)
    }

    /// Every folder that items leave or go to.
    public static func folders(of steps: [Step]) -> Set<ItemPath> {
        Set(steps.filter { $0.kind != .makeFolder }.compactMap(\.source?.parent) + steps.compactMap(\.target?.parent))
    }

    private func step(_ n: Int, _ given: SessionStep, _ made: Set<ItemPath>) throws -> Step {
        let kinds: [SessionStep.Kind: StepKind] = [
            .copy: .copy, .move: .move, .rename: .rename, .makeFolder: .makeFolder, .trash: .trash,
        ]
        var step = Step(n: n, kind: kinds[given.kind]!)
        if let from = given.from {
            let source = try item(at: from)
            step.source = source.path
            step.fingerprint = source.fingerprint
        }
        if let to = given.to {
            try ItemName.validate(to.name)
            let parent = made.contains(to.parent) ? to.parent : try targetFolder(to.parent).path
            step.target = parent.appending(to.name)
            if !made.contains(parent) { step.targetFolder = try fs.read(parent).fingerprint.mark }
        }
        return step
    }

    /// Finds clashes, and what cannot be done on a disk without a Trash.
    private func check(_ step: inout Step, _ taken: Set<ItemPath>, _ origin: Origin, _ warnings: inout [Warning]) throws {
        guard let path = step.source else { throw WerfError(.notUnderstood) }
        let source = try item(at: path)
        if step.kind != .copy { try refuseLeaving(source) }
        guard let target = step.target else {
            if try fs.volume(path.parent).trash == nil { refuse(&step, .noTrash, path, &warnings) }
            return
        }
        if target.parent.isSameOrInside(path) { throw WerfError(.refusedSource, path: path, detail: .intoItself) }
        if target == path { throw WerfError(.refusedSource, path: path, detail: .alreadyThere) }
        if taken.contains(target) {
            step.clash = Clash(with: source.kind, offers: [.skip, .keepBoth], replaceRefused: .refusedSource)
        } else if let old = try existing(target), old.path != path {
            step.targetFingerprint = old.fingerprint
            let disk = try fs.volume(target.parent)
            // There an old item would be gone for good, so nothing is asked: the item stays (V1).
            if disk.trash == nil { return refuse(&step, .noTrash, disk.mount, &warnings) }
            step.clash = try clash(source, old, disk, origin: origin)
            // Two folders are replaced or left; merging them needs steps that this plan does not name.
            step.clash?.offers.removeAll { $0 == .merge }
        }
    }

    private func refuse(_ step: inout Step, _ code: ErrorCode, _ place: ItemPath, _ warnings: inout [Warning]) {
        step.refused = code
        let warning = Warning(code, disk: (try? fs.volume(place).mount) ?? place)
        if !warnings.contains(warning) { warnings.append(warning) }
    }
}

/// What a session is told about its plan.
public enum SessionPlanState: String, Codable, Sendable { case waiting, accepted, cancelled }

/// The marks behind a folder of a plan (7.3, 6.10).
public enum FolderMarks: String, Sendable {
    case leavesMac, hidden, system

    public var textKey: String { "plan.\(rawValue)" }

    /// `clouds` are the folders of the cloud drives, also when a link leads there.
    public static func of(_ folder: ItemPath, home: ItemPath, clouds: [ItemPath], isTarget: Bool) -> [FolderMarks] {
        var marks: [FolderMarks] = []
        if isTarget, clouds.contains(where: folder.isSameOrInside) { marks.append(.leavesMac) }
        let library = [home.appending("Library"), ItemPath.root.appending("Library"), ItemPath.root.appending("System")]
        if library.contains(where: folder.isSameOrInside), !marks.contains(.leavesMac) { marks.append(.system) }
        if folder.parts.contains(where: { $0.hasPrefix(".") }) { marks.append(.hidden) }
        return marks
    }
}
