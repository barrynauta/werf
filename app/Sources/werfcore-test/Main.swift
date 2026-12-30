import ArgumentParser
import Foundation
import WerfCore

@main
struct WerfCoreTest: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "werfcore-test",
        abstract: "Tests the core of Werf inside one folder.",
        discussion: """
            It refuses every path outside --root and never uses the real Trash. The options of
            --root, --json, --now and the disks may stand before or after the command.

            Exit codes: 0 done, also when items were skipped; 1 refused, cancelled, or an item
            failed; 2 wrong use; 137 stopped by --stop-after.
            """,
        subcommands: [PlanCommand.self, RunCommand.self, RecoverCommand.self, SessionCommand.self,
            MovesCommand.self, TrashCommand.self, DataCommand.self, CompareCommand.self,
            PluginCommand.self])

    static func main() async {
        do {
            var command = try parseAsRoot(GlobalOptions.moveToEnd(Array(CommandLine.arguments.dropFirst())))
            if var command = command as? any AsyncParsableCommand {
                try await command.run()
            } else {
                try command.run()
            }
        } catch let failure as Failure {
            if let message = failure.message { Output.error(message) }
            Foundation.exit(failure.code)
        } catch {
            let message = fullMessage(for: error)
            if exitCode(for: error) == .success {
                print(message)
                Foundation.exit(0)
            }
            Output.error(message)
            Foundation.exit(2)
        }
    }
}

/// The end of a command with an exit code of 5.8.
struct Failure: Error {
    var code: Int32
    var message: String?

    static func wrongUse(_ message: String) -> Failure { Failure(code: 2, message: "werfcore-test: \(message)") }

    /// A refusal ends with 1; what cannot be understood is wrong use and ends with 2.
    init(_ error: any Error) {
        switch error {
        case let error as Failure: self = error
        case let error as WerfError where error.code == .notUnderstood:
            self = .wrongUse("this is not a request, plan, choice or point that can be used")
        case let error as WerfError:
            let parts = [error.detail?.rawValue, error.path?.text].compactMap(\.self)
            self.init(
                code: 1,
                message: "werfcore-test: \(error.code.rawValue)" + (parts.isEmpty ? "" : " (\(parts.joined(separator: ", ")))"))
        case is DecodingError: self = .wrongUse("the JSON does not have the right form")
        default: self.init(code: 1, message: "werfcore-test: \(error.localizedDescription)")
        }
    }

    init(code: Int32, message: String? = nil) {
        self.code = code
        self.message = message
    }
}

struct GlobalOptions: ParsableArguments {
    @Option(help: "The folder to work in. Its config/ and state/ hold Werf's own files.")
    var root: String

    @Flag(help: "Print JSON lines.")
    var json = false

    @Option(help: "Set the clock to this moment (UTC, ISO 8601).")
    var now: String?

    @Option(name: .customLong("no-trash"), help: ArgumentHelp("This disk has no Trash.", valueName: "disk"))
    var noTrash: [String] = []

    @Option(
        name: .customLong("no-safe-rename"),
        help: ArgumentHelp("This disk cannot rename without replacing.", valueName: "disk"))
    var noSafeRename: [String] = []

    @Option(
        name: .customLong("cannot-keep"),
        help: ArgumentHelp("This disk cannot keep tags, rights or links.", valueName: "what> <disk"))
    var cannotKeep: [String] = []

    /// Puts these options behind the command, where the parser looks for them, and joins the two
    /// values of `--cannot-keep`.
    static func moveToEnd(_ arguments: [String]) -> [String] {
        var rest: [String] = []
        var moved: [String] = []
        var index = 0
        func value(_ offset: Int) -> [String] {
            index + offset < arguments.count ? [arguments[index + offset]] : []
        }
        while index < arguments.count {
            let argument = arguments[index]
            switch argument {
            case "--json":
                moved.append(argument)
                index += 1
            case "--root", "--now", "--no-trash", "--no-safe-rename":
                moved += [argument] + value(1)
                index += 2
            case "--cannot-keep":
                moved += [argument] + [(value(1) + value(2)).joined(separator: ":")]
                index += 3
            case _ where ["--root=", "--now=", "--no-trash=", "--no-safe-rename="].contains(where: argument.hasPrefix):
                moved.append(argument)
                index += 1
            default:
                rest.append(argument)
                index += 1
            }
        }
        return rest + moved
    }
}

struct RunPoints: ParsableArguments {
    @Flag(help: "Print one line per change on disk, with its number.")
    var trace = false

    @Option(
        name: .customLong("stop-after"),
        help: ArgumentHelp("End with KILL right after this call: <n>, or <n>+<bytes> inside copy n.", valueName: "point"))
    var stopAfter: String?

    func options() throws -> CallCounter.Options {
        .init(trace: trace, stopAfter: try stopAfter.map { try RunPoint($0) }, stop: World.kill)
    }
}

struct PlanCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "plan", abstract: "Print the plan for a request, with its clashes. Changes nothing.")
    @Argument(help: "A file with the request.") var request: String
    @OptionGroup var global: GlobalOptions

    func run() async throws {
        let world = try World(global)
        try world.orRefuse {
            let request = try world.read(Request.self, from: request)
            world.output.print(try world.planner.plan(request))
        }
    }
}

struct RunCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "run", abstract: "Run an accepted plan.")
    @Argument(help: "A file with the plan, as `plan --json` prints it.") var plan: String
    @Option(help: "A file with the choices for the clashes.") var choices: String?
    @OptionGroup var points: RunPoints
    @OptionGroup var global: GlobalOptions

    func run() async throws {
        let world = try World(global)
        try await world.orRefuse {
            let lock = try world.lock(isExclusive: false)
            defer { withExtendedLifetime(lock) {} }
            let plan = try world.read(Plan.self, from: plan)
            let choices = try choices.map { try world.read(Choices.self, from: $0) } ?? Choices()
            let queue = world.queue(inSession: false)
            let result = try await queue.run(plan, choices, by: UserGesture(), points.options()).value
            world.releaseFresh(of: plan)
            if !result.succeeded { throw Failure(code: 1) }
        }
    }
}

struct RecoverCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "recover", abstract: "Settle the runs that a crash stopped, as Werf does at a start.")
    @OptionGroup var points: RunPoints
    @OptionGroup var global: GlobalOptions

    func run() async throws {
        let world = try World(global)
        try await world.orRefuse {
            let lock = try world.lock(isExclusive: true)
            defer { withExtendedLifetime(lock) {} }
            let output = world.output
            let recovery = Recovery(
                fs: world.fs, store: world.store, clock: world.clock, settings: world.settings,
                emit: { output.print($0) },
                tellBroken: { Output.error("werfcore-test: a journal cannot be understood and is kept as \($0)") })
            let isEmpty = try await recovery.run(points.options()).isEmpty
            if world.hasPlugins { await (try PluginWorld(world)).host.clean() }
            if isEmpty { output.print(.result(RunResult(run: nil, state: .finished, items: []))) }
        }
    }
}

struct CompareCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "compare", abstract: "Compare two folders by name, size and date. Opens and changes nothing.")
    @Argument(help: "The folder on the left.") var left: String
    @Argument(help: "The folder on the right.") var right: String
    @OptionGroup var global: GlobalOptions

    func run() async throws {
        let world = try World(global)
        try world.orRefuse {
            let comparison = try world.planner.compare(try ItemPath(left), try ItemPath(right))
            for mark in comparison.marks { world.output.print(Output.Difference(name: mark.name, what: mark.what, newer: mark.newer)) }
            world.output.print(Output.Counts(comparison))
        }
    }
}

struct MovesCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "moves", abstract: "The list of recent moves.",
        subcommands: [List.self, PutBack.self, Clear.self])

    struct List: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Print the moves of the last days, the newest first.")
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try world.orRefuse { for entry in try world.moves.list() { world.output.print(Output.Move(entry: entry)) } }
        }
    }

    struct PutBack: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "put-back", abstract: "Print a plan that puts an item, or a whole action, back.")
        @Argument(help: "The id of the move, or of its run.") var id: String
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try world.orRefuse { world.output.print(try world.planner.putBack(world.moves.entries(id))) }
        }
    }

    struct Clear: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Empty the list. The files are not touched.")
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try world.orRefuse {
                try world.moves.clear()
                world.output.print(Output.Cleared())
            }
        }
    }
}

struct TrashCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "trash", abstract: "The test Trash of every disk inside --root.",
        subcommands: [List.self, Empty.self])

    struct List: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Print the items and sizes per disk.")
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try world.orRefuse {
                let items = try world.trash.list()
                for item in items { world.output.print(Output.TrashItem(item)) }
                for disk in world.disks where try world.fs.volume(disk).trash != nil {
                    world.output.print(Output.TrashTotal(disk: disk, items.filter { $0.disk == disk }))
                }
                world.output.print(Output.TrashTotal(disk: nil, items))
            }
        }
    }

    struct Empty: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            abstract: "Delete what is in the Trash for good.",
            discussion: """
                Without --confirm it only asks: it prints the number of items and their size, and
                deletes nothing. A --confirm after that deletes the items of that question, and
                leaves what came later.
                """)
        @Flag(help: "Yes, delete them. This cannot be undone.") var confirm = false
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try await world.orRefuse {
                guard confirm else {
                    let items = try world.trash.list()
                    try world.store.saveQuestion(items)
                    world.output.print(Output.Question(items: items.count, bytes: items.reduce(0) { $0 + $1.size }))
                    throw Failure(code: 1, message: "werfcore-test: nothing is deleted without --confirm")
                }
                let items = try world.store.takeQuestion() ?? world.trash.list()
                let result = try await world.trash.empty(items, store: world.store, clock: world.clock, by: UserGesture())
                world.output.print(.result(result))
                if !result.succeeded { throw Failure(code: 1) }
            }
        }
    }
}

struct DataCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "data", abstract: "Werf's own files.", subcommands: [Check.self])

    struct Check: AsyncParsableCommand {
        static let configuration = CommandConfiguration(abstract: "Read the data folder and report on each file.")
        @OptionGroup var global: GlobalOptions

        func run() async throws {
            let world = try World(global)
            try world.orRefuse {
                let reports = world.data.check()
                for report in reports { world.output.print(report) }
                world.output.print(
                    Output.StateReport(
                        unfinishedRuns: try world.store.journals().count, moves: try world.moves.list().count))
                if reports.contains(where: { $0.state == .broken }) { throw Failure(code: 1) }
            }
        }
    }
}
