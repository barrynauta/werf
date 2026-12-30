import ArgumentParser
import Foundation
import Synchronization
import WerfCore
import WerfSystem

/// The plugins of `--root`: `state/plugins`. Their user is the one who runs the program (6.14, step 3).
struct PluginWorld {
    let world: World
    let book: PluginBook
    let host: PluginHost
    let folders: PluginFolders
    let paths: PluginPaths
    private let rules: PluginRules

    init(_ world: World) throws {
        self.world = world
        // A test may also have a made-up home folder in its root. That one is guarded as well.
        let made = world.folder.appending(path: "home")
        let real = FileManager.default.homeDirectoryForCurrentUser
        folders = try PluginFolders(state: world.state, homes: [made, real], own: [world.folder.appending(path: "config")])
        paths = PluginPaths(tops: [world.folder.path, world.given].compactMap(ItemPath.init(absolute:)))
        rules = PluginRules(
            planner: world.planner, guarded: [made, real].compactMap { [paths] in paths.path($0.path + "/.claude") }, paths: paths)
        book = PluginBook(store: try UserDataFolder(world.state), clock: world.clock, records: world.store.readAccess().plugins)
        let preferences = world.data.preferences()
        var limits = PluginHost.Limits()
        limits.memory = Int64(preferences.pluginMemoryMB) * 1_000_000
        limits.data = Int64(preferences.pluginDataMB) * 1_000_000
        limits.secretFiles = preferences.secretFiles
        host = PluginHost(
            folders, book: book, limits: limits,
            around: .init(home: real.path, environment: ["WERF_TEST_FOLDER": world.folder.path]),
            rules: { [rules] in rules })
    }

    /// Reads the folder, and says when `plugins.json` itself could not be used.
    func refresh() async throws {
        tell(try await host.refresh())
        if world.data.preferences().pluginsOn == false { await host.setEnabled(false) }
        try await keep()
    }

    private func tell(_ notices: [DataNotice]) {
        for case .broken(_, let file) in notices { Output.error("werfcore-test: plugins.json cannot be read and is kept as \(file)") }
    }

    /// Werf's own record of each yes is a file of its own (S35).
    private func keep() async throws {
        var access = world.store.readAccess()
        let records = await book.records
        guard access.plugins != records else { return }
        access.plugins = records
        try world.store.writeAccess(access)
    }

    func change(_ id: String, _ change: (PluginHost) async throws -> [DataNotice]) async throws {
        try await refresh()
        tell(try await change(host))
        try await keep()
        if let info = await book.info(id) { world.output.print(Output.Plugin(info)) }
    }

    /// Prints what a call gives; answers whether it was no fault.
    func call(_ id: String, _ tool: String, _ json: JSONValue, profileOut: String? = nil) async throws -> Bool {
        guard let part = PluginPart(plugin: id, tool: tool) else { throw WerfError(.notUnderstood) }
        try await refresh()
        let request = try request(json, part.kind).request
        do {
            let reply = try await host.call(part, request)
            try await keepProfile(profileOut)
            try await keep()
            try show(reply.result, reply.raw, part)
            return true
        } catch let fault as PluginFault {
            try await keepProfile(profileOut)
            let info = await book.info(id)
            try await keep()
            world.output.print(Output.Fault(part, fault, isSuspended: info?.state == .suspended, faults: info?.faults ?? 0))
            return false
        } catch {
            // The yes can be gone since, as when the runtime is another one.
            try await keep()
            throw error
        }
    }

    private func keepProfile(_ file: String?) async throws {
        guard let file, let text = await host.lastProfile else { return }
        try Data(text.utf8).write(to: URL(fileURLWithPath: file))
    }

    func show(_ result: PluginResult, _ raw: Data, _ part: PluginPart) throws {
        world.output.print(Output.PluginAnswer(part, try WerfJSON.decode(JSONValue.self, from: raw), result, paths))
        if case .plan(let plan) = result { world.output.print(plan) }
    }

    /// A request as 5.10 has it, with the paths of 5.8. An item may also be only its path; what is on the
    /// disk goes before what the request says.
    func request(_ json: JSONValue, _ kind: PluginKind) throws -> (request: PluginRequest, fresh: ItemPath?) {
        guard case .object(let fields) = json else { throw WerfError(.notUnderstood) }
        func path(_ text: String) throws -> ItemPath { try text.hasPrefix("/") ? paths.path(text) ?? ItemPath(text) : ItemPath(text) }
        func place(_ name: String) throws -> ItemPath? {
            guard let text = fields[name]?.text else { return nil }
            let folder = try path(text)
            return (try? world.fs.resolve(folder)) ?? folder
        }
        func item(_ value: JSONValue) throws -> PluginItem {
            var given: [String: JSONValue] = [:]
            if case .object(let fields) = value { given = fields }
            guard let text = value.text ?? given["path"]?.text else { throw WerfError(.notUnderstood) }
            let place = try path(text)
            if place.isRoot { throw WerfError(.notUnderstood) }
            let real = ((try? world.fs.resolve(place.parent)) ?? place.parent).appending(place.name)
            if let item = try? world.fs.read(real) { return PluginItem(item) }
            return PluginItem(
                real, size: Int64(given["size"]?.int ?? 0), modified: given["modified"]?.text.flatMap { try? Date($0, strategy: .iso8601) },
                kind: given["kind"]?.text.flatMap(ItemKind.init) ?? .file)
        }
        func items() throws -> [PluginItem] {
            guard let list = fields["items"]?.list else { throw WerfError(.notUnderstood) }
            return try list.map(item)
        }
        let input = fields["input"]?.text
        switch kind {
        case .action:
            let items = try items()
            guard let folder = try place("folder") ?? items.first?.path.parent else { throw WerfError(.notUnderstood) }
            return (.action(items, folder: folder, otherFolder: try place("otherFolder"), input: input), try place("fresh"))
        case .column: return (.column(try items()), nil)
        case .preview:
            guard let value = fields["item"] ?? fields["items"]?.list?.first else { throw WerfError(.notUnderstood) }
            return (.preview(try item(value)), nil)
        case .source: return (.source(input: input), nil)
        }
    }

    /// Checks an answer without a plugin that runs.
    func check(_ id: String, _ tool: String, _ json: JSONValue, _ answer: Data) throws {
        guard let part = PluginPart(plugin: id, tool: tool) else { throw WerfError(.notUnderstood) }
        guard let found = try folders.read(id) else { throw WerfError(.gone) }
        guard let manifest = found.manifest, found.broken == nil else { throw WerfError(.pluginBroken) }
        guard let entry = manifest.entry(part.kind, part.name) else { throw WerfError(.notUnderstood) }
        let (request, fresh) = try request(json, part.kind)
        guard request.items.count <= PluginLimits.items else { throw WerfError(.tooManyItems) }
        try show(try book.check(answer, entry, for: request, fresh: fresh, by: manifest, rules), answer, part)
    }
}

extension World {
    var hasPlugins: Bool { FileManager.default.fileExists(atPath: state.appending(path: PluginPlace.fresh).path) }

    /// The new files of a plan have their places, or never get one.
    func releaseFresh(of plan: Plan) {
        for folder in Set(plan.steps.filter { $0.kind == .place }.compactMap(\.source?.parent)) where folder.parent == settings.pluginFresh {
            try? FileManager.default.removeItem(at: state.appending(path: PluginPlace.fresh).appending(path: folder.name))
        }
    }

    func readData(_ path: String) throws -> Data {
        guard let file = FileHandle(forReadingAtPath: path), let data = try? file.read(upToCount: 64_000_000) else {
            throw Failure.wrongUse("cannot read \(path)")
        }
        return data
    }
}

struct PluginCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "plugin", abstract: "The plugins in state/plugins.",
        subcommands: [
            List.self, Approve.self, TakeBack.self, On.self, Off.self, Check.self, Call.self, Profile.self,
        ])

    struct List: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Print every plugin with its state, or why it is broken.")
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try await world.orRefuse {
                let plugins = try PluginWorld(world)
                try await plugins.refresh()
                for info in await plugins.book.list() { world.output.print(Output.Plugin(info)) }
            }
        }
    }

    struct Approve: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Say yes to a plugin, for its files as they are now.")
        @Argument(help: "The id of the plugin.") var id: String
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try await world.orRefuse { try await PluginWorld(world).change(id) { try await $0.approve(id) } }
        }
    }

    struct TakeBack: AsyncParsableCommand {
        static let configuration = CommandConfiguration(commandName: "take-back", abstract: "Take the yes back.")
        @Argument(help: "The id of the plugin.") var id: String
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try await world.orRefuse { try await PluginWorld(world).change(id) { try await $0.takeBack(id) } }
        }
    }

    struct On: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Switch a plugin on; its faults count from zero.")
        @Argument(help: "The id of the plugin.") var id: String
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try await world.orRefuse { try await PluginWorld(world).change(id) { try await $0.set(id, isOn: true) } }
        }
    }

    struct Off: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Switch a plugin off.")
        @Argument(help: "The id of the plugin.") var id: String
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try await world.orRefuse { try await PluginWorld(world).change(id) { try await $0.set(id, isOn: false) } }
        }
    }

    struct Check: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Check an answer against its form and the rules. Starts nothing.")
        @Argument(help: "The id of the plugin.") var id: String
        @Argument(help: "The tool, such as werf.action.rename.") var tool: String
        @Argument(help: "A file with the request.") var request: String
        @Argument(help: "A file with the answer.") var answer: String
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try await world.orRefuse {
                let request = try world.read(JSONValue.self, from: request)
                let answer = try world.readData(answer)
                do { try PluginWorld(world).check(id, tool, request, answer) } catch let fault as PluginFault {
                    world.output.print(Output.Refused(fault))
                    throw Failure(code: 1, message: "werfcore-test: \(fault.code.rawValue) (\(fault.why))")
                }
            }
        }
    }

    struct Call: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Start a plugin, send one call, and print what it gives.")
        @Argument(help: "The id of the plugin.") var id: String
        @Argument(help: "The tool, such as werf.action.rename.") var tool: String
        @Argument(help: "A file with the request.") var request: String
        @Option(name: .customLong("profile-out"), help: "Keep a copy of the sandbox profile in this file.") var profileOut: String?
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try await world.orRefuse {
                let plugins = try PluginWorld(world)
                let request = try world.read(JSONValue.self, from: request)
                var isDone = false
                // Whatever happens, no process stays behind.
                do { isDone = try await plugins.call(id, tool, request, profileOut: profileOut) } catch {
                    await plugins.host.close(keepsFresh: true)
                    throw error
                }
                // A plan with new files still needs its fresh folder.
                await plugins.host.close(keepsFresh: true)
                if !isDone { throw Failure(code: 1) }
            }
        }
    }

    struct Profile: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Print the sandbox profile for a request. Starts nothing.")
        @Argument(help: "The id of the plugin.") var id: String
        @Argument(help: "A file with the request.") var request: String
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try await world.orRefuse {
                let plugins = try PluginWorld(world)
                let json = try world.read(JSONValue.self, from: request)
                guard case .object(let fields) = json else { throw WerfError(.notUnderstood) }
                // The command names no tool, so the form of the request tells its kind.
                let kind: PluginKind = fields["item"] != nil ? .preview : fields["items"] == nil ? .source : fields["folder"] != nil ? .action : .column
                world.output.print(Output.Profile(profile: try await plugins.host.profileText(id, plugins.request(json, kind).request)))
            }
        }
    }
}

// MARK: Lines

extension Output {
    struct Plugin: OutputLine {
        struct Kind: Encodable {
            var kind: PluginKind
            var name: String
            var title: String?
            var types: [String]?
        }
        var type = "plugin"
        var id: String
        var name: String?
        var version: String?
        var state: PluginState
        var why: ErrorCode?
        /// Why it is broken.
        var reason: PluginBroken?
        var level: PluginLevel?
        var contents: Bool?
        var writes: [String]?
        var kinds: [Kind]?
        var manifest: String?
        var program: String?
        var runtime: String?
        var faults: Int
        var suspendedBy: ErrorCode?
        var approvedAt: Date?

        init(_ info: PluginInfo) {
            (id, state, why, reason) = (info.id, info.state, info.why, info.broken)
            (faults, suspendedBy, approvedAt) = (info.faults, info.suspendedBy, info.approvedAt)
            if let manifest = info.manifest {
                (name, version, level, contents) = (manifest.name, manifest.pluginVersion, manifest.level, manifest.contents)
                writes = info.files?.writes ?? manifest.writes
                kinds = manifest.kinds.map { Kind(kind: $0.kind, name: $0.name, title: $0.title.isEmpty ? nil : $0.title, types: $0.types.isEmpty ? nil : $0.types) }
            }
            if let prints = info.files?.prints { (manifest, program, runtime) = (prints.manifest, prints.program, prints.runtime) }
        }

        var text: String {
            var line = "\(id)  \(state.rawValue)"
            if let reason { line += " (\(reason.rawValue))" }
            if let level { line += "  \(level.rawValue)" }
            if let kinds { line += "  " + kinds.map { "\($0.kind.rawValue).\($0.name)" }.joined(separator: ", ") }
            if let manifest { line += "\n  manifest \(manifest)" }
            if let program { line += "\n  program  \(program)" }
            if let runtime { line += "\n  runtime  \(runtime)" }
            return line
        }
    }

    /// The answer as the plugin gave it, after it passed every check.
    struct PluginAnswer: OutputLine {
        var type = "answer"
        var plugin: String
        var tool: String
        var answer: JSONValue
        /// What a section shows: only what is there and is not Werf's own.
        var items: [ItemPath]?

        init(_ part: PluginPart, _ answer: JSONValue, _ result: PluginResult, _ paths: PluginPaths) {
            (plugin, tool, self.answer) = (part.plugin, part.tool, answer)
            if case .places(let hits) = result { items = hits.map(\.path) }
        }

        var text: String { "\(tool): " + ((try? WerfJSON.encode(answer)).map { String(decoding: $0, as: UTF8.self) } ?? "") }
    }

    struct Fault: OutputLine {
        var type = "fault"
        var plugin: String
        var tool: String
        var code: ErrorCode
        var reason: ErrorCode
        var why: String?
        var suspended: Bool
        var faults: Int

        init(_ part: PluginPart, _ fault: PluginFault, isSuspended: Bool, faults: Int) {
            (plugin, tool, code, reason) = (part.plugin, part.tool, fault.code, fault.code)
            (why, suspended, self.faults) = (fault.why.isEmpty ? nil : fault.why, isSuspended, faults)
        }

        var text: String { "\(tool): \(code.rawValue)" + (why.map { " (\($0))" } ?? "") + (suspended ? ", suspended" : "") }
    }

    struct Profile: OutputLine {
        var type = "profile"
        var profile: String
        var text: String { profile }
    }
}

extension Output.Refused {
    init(_ fault: PluginFault) { self.init(WerfError(fault.code)) }
}
