import ArgumentParser
import Foundation
import WerfCore

struct SessionCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "session",
        abstract: "Read one JSON command per line and answer with JSON lines, until quit.",
        discussion: """
            Commands: plan, run, undo, pause, resume, cancel, continue, putBack, pluginCall, quit.
            Undo lives in one session. docs/CLI.md has the fields.
            """)
    @OptionGroup var global: GlobalOptions

    func run() async throws {
        var global = global
        global.json = true
        let world = try World(global)
        try await world.orRefuse {
            let lock = try world.lock(isExclusive: false)
            defer { withExtendedLifetime(lock) {} }
            let session = Session(world)
            if try await !session.run() { throw Failure(code: 2) }
        }
    }
}

/// One line of the session.
private struct Line: Decodable {
    enum Command: String, Decodable {
        case plan, run, undo, pause, resume, cancel, putBack, quit
        case goOn = "continue"
    }

    var `do`: Command
    var request: Request?
    var plan: Plan?
    var choices: Choices?
    var confirm: Bool?
    var id: String?
    /// The run that pause, resume, cancel or continue means; without it, the one that is busy.
    var run: RunID?
    var trace: Bool?
    var stopAfter: RunPoint?
    var pauseAt: RunPoint?

    var options: CallCounter.Options {
        .init(trace: trace ?? false, stopAfter: stopAfter, pauseAt: pauseAt, stop: World.kill)
    }
}

/// The one command whose request is that of a plugin.
private struct PluginLine: Decodable {
    enum Command: String, Decodable { case pluginCall }
    var `do`: Command
    var plugin: String
    var tool: String
    var request: JSONValue
}

private actor Session {
    private let world: World
    /// The plugins, from the first call on.
    private var plugins: PluginWorld?
    /// Runs whose fresh folder goes when they end.
    private var releases: [Task<Void, Never>] = []
    private let queue: WerfCore.OperationQueue
    private var allUnderstood = true
    private var isQuitting = false

    init(_ world: World) {
        self.world = world
        queue = world.queue(inSession: true)
    }

    /// Returns whether every line was understood.
    func run() async throws -> Bool {
        let lines = Self.input()
        for await line in lines {
            if line.allSatisfy(\.isWhitespace) { continue }
            await handle(line)
            if isQuitting {
                if await queue.isEmpty { break }
                // The end does not wait for more input when nothing runs any more.
                Task {
                    await waitUntilEmpty(releasing: false)
                    Self.stopReading()
                }
            }
        }
        // The end of the input: what is held or paused goes on, for nobody can say so any more.
        await queue.close()
        isQuitting = true
        await waitUntilEmpty(releasing: true)
        for release in releases { await release.value }
        await plugins?.host.close()
        try await queue.removeJournals()
        return allUnderstood
    }

    private static let (lines, feed) = AsyncStream.makeStream(of: String.self)

    /// Lines from stdin, read on a thread of their own because reading blocks.
    private static func input() -> AsyncStream<String> {
        Thread.detachNewThread {
            while let line = readLine() { feed.yield(line) }
            feed.finish()
        }
        return lines
    }

    private static func stopReading() { feed.finish() }

    private func waitUntilEmpty(releasing: Bool) async {
        while await !queue.isEmpty {
            if releasing { _ = await queue.goOn() }
            // A disk that is full after quit: nobody makes room, so the run ends as a cancel does.
            if await queue.isWaitingForSpace { _ = await queue.cancel() }
            try? await Task.sleep(for: .milliseconds(5))
        }
    }

    private func settle(while isBusy: () async -> Bool) async {
        while await isBusy() { try? await Task.sleep(for: .milliseconds(2)) }
    }

    private func call(_ line: PluginLine) async {
        await settle { await queue.isBusy() }
        do {
            if plugins == nil { plugins = try PluginWorld(world) }
            _ = try await plugins!.call(line.plugin, line.tool, line.request)
        } catch let error as WerfError where error.code != .notUnderstood {
            world.output.print(Output.Refused(error, do: line.do.rawValue))
        } catch { misunderstood("this is not a call of a plugin") }
    }

    private func handle(_ text: String) async {
        if let line = try? WerfJSON.decode(PluginLine.self, from: Data(text.utf8)) { return await call(line) }
        let line: Line
        do {
            line = try WerfJSON.decode(Line.self, from: Data(text.utf8))
        } catch let error as WerfError where error.code != .notUnderstood {
            return world.output.print(Output.Refused(error))
        } catch {
            return misunderstood("this line is not a command")
        }
        do {
            try await act(line)
        } catch let error as WerfError where error.code == .notUnderstood {
            misunderstood("\(line.do.rawValue) cannot be done with these fields")
        } catch let error as WerfError {
            world.output.print(Output.Refused(error, do: line.do.rawValue, run: line.plan?.id))
        } catch {
            misunderstood(error.localizedDescription)
        }
    }

    private func misunderstood(_ message: String) {
        allUnderstood = false
        world.output.print(Output.NotUnderstood(message: message))
    }

    private func needed<T>(_ value: T?) throws -> T {
        guard let value else { throw WerfError(.notUnderstood) }
        return value
    }

    /// Commands that come in one go must mean the same as when they are typed one by one. So a
    /// command waits for quick work, and for a run that is on its way to a hold.
    private func act(_ line: Line) async throws {
        switch line.do {
        case .plan:
            let request = try needed(line.request)
            await settle { await queue.isBusy(quickOnly: true) }
            await settle { await queue.isBeforeHold }
            world.output.print(try world.planner.plan(request))
        case .run:
            let plan = try needed(line.plan)
            let run = try await queue.run(plan, line.choices ?? Choices(), by: UserGesture(), line.options)
            if plan.origin == .plugin {
                releases.append(Task { [world] in
                    _ = try? await run.value
                    world.releaseFresh(of: plan)
                })
            }
        case .undo:
            await settle { await queue.isBusy() }
            try await queue.undo(confirm: line.confirm ?? false, by: UserGesture(), line.options)
        case .putBack:
            await settle { await queue.isBusy() }
            let plan = try world.planner.putBack(world.moves.entries(needed(line.id)))
            world.output.print(plan)
            try await queue.run(plan, by: UserGesture(), line.options)
        case .pause, .resume, .cancel, .goOn:
            await settle { await queue.isBeforeHold }
            let hasRun =
                switch line.do {
                case .pause: await queue.pause(line.run)
                case .resume: await queue.resume(line.run)
                case .cancel: await queue.cancel(line.run)
                default: await queue.goOn(line.run)
                }
            if !hasRun { throw WerfError(.gone) }
            // The run says that it is paused before the next command can take that back.
            if line.do == .pause { await settle { await queue.isBeforePause } }
        case .quit:
            await settle { await queue.isBeforeHold }
            isQuitting = true
            await queue.close()
        }
    }
}
