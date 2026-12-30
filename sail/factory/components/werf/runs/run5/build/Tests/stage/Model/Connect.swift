import AppKit
import WerfCore
import WerfSystem

// Sessions in other apps get the plugin of Werf with Claude Code's own commands (5.5, D11).

extension AppModel {
    private var marketplace: String { world.resources.appending(path: "claude").path }

    /// The commands as they run, for the user to read first.
    private func commands(_ connects: Bool) -> [[String]] {
        connects
            ? [["plugin", "marketplace", "add", marketplace], ["plugin", "install", "werf@werf", "--scope", "user"]]
            : [["plugin", "uninstall", "werf@werf", "--scope", "user"], ["plugin", "marketplace", "remove", "werf"]]
    }

    private func text(_ commands: [[String]]) -> String {
        commands.map { words in
            "claude " + words.map { $0.contains { " '\"$\\()&;".contains($0) } ? PathText.quoted($0) : $0 }.joined(separator: " ")
        }.joined(separator: "\n")
    }

    /// What the plugin adds, read from the files that will be added.
    nonisolated static func entries(_ place: String) -> String {
        func fields(_ name: String) -> [String: Any] {
            FileManager.default.contents(atPath: "\(place)/werf/\(name)")
                .flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
        }
        let servers = (fields(".mcp.json")["mcpServers"] as? [String: Any] ?? [:]).sorted { $0.key < $1.key }.map { name, server in
            let server = server as? [String: Any] ?? [:]
            return "MCP server \(name): \(server["command"] ?? "") \((server["args"] as? [String] ?? []).joined(separator: " "))"
        }
        let hooks = (fields("hooks/hooks.json")["hooks"] as? [String: Any] ?? [:]).keys.sorted()
        return (servers + ["Hooks: " + hooks.joined(separator: ", ") + ": WerfLink hook"]).joined(separator: "\n")
    }

    /// The dialog only shows what will happen; the yes in it needs the user's own click (6.5).
    func askToConnect() {
        let place = marketplace
        Task { [weak self] in
            let entries = await offMain { Self.entries(place) }
            guard let self else { return }
            ask(
                Question(
                    title: texts["conn.title"], titleKey: "conn.title",
                    lines: [
                        ("conn.body", texts["conn.body"]), ("conn.commands", texts["conn.commands"]), ("dialog:commands", text(commands(true))),
                        ("conn.entries", texts["conn.entries"]), ("dialog:entries", entries),
                    ], go: "conn.go", isWide: true, isDestructive: false, refusal: "allow.notReal"),
                then: { [weak self] in Task { await self?.connect() } })
        }
    }

    func askToDisconnect() {
        ask(
            Question(
                title: texts["conn.outTitle"], titleKey: "conn.outTitle",
                lines: [("conn.outBody", texts["conn.outBody"]), ("conn.commands", texts["conn.commands"]), ("dialog:commands", text(commands(false)))],
                go: "conn.outGo", isWide: true),
            then: { [weak self] in if let self { Task { await self.disconnect() } } })
    }

    /// Runs one command of Claude Code; answers why it did not work, or nothing.
    private func run(_ words: [String], _ program: String) async -> String? {
        let (helper, environment, folder) = (world.helper, world.environment, home.absolute)
        let answer = await offMain {
            Programs.run(helper, ["shell", program] + words, environment: environment, folder: folder, patience: .seconds(30))
        }
        switch answer.end {
        case .code(0): return nil
        case .code, .notStarted: return "conn.why.refused"
        case .noAnswer: return "conn.why.noAnswer"
        }
    }

    private func connect() async {
        guard !claude.isConnecting else { return }
        claude.isConnecting = true
        defer { claude.isConnecting = false }
        func fail(_ why: String) { notice("conn.failed", ["reason": texts[why]], about: "connect") }
        guard let program = await world.claude() else { return fail("conn.why.notFound") }
        let commands = commands(true)
        if let why = await run(commands[0], program) { return fail(why) }
        if let why = await run(commands[1], program) {
            // What the first one added goes out again.
            _ = await run(self.commands(false)[1], program)
            return fail(why)
        }
        change(.permissions) { $0.setConnected(true, now: $1) }
        write(.security(.permissionGiven, .done, time: now))
        closeNotice(about: "connect")
        say("conn.done")
    }

    private func disconnect() async {
        guard !claude.isConnecting else { return }
        claude.isConnecting = true
        defer { claude.isConnecting = false }
        func fail(_ why: String) { notice("conn.outFailed", ["reason": texts[why]], about: "connect") }
        guard let program = await world.claude() else { return fail("conn.why.notFound") }
        for command in commands(false) { if let why = await run(command, program) { return fail(why) } }
        change(.permissions) { $0.setConnected(false, now: $1) }
        write(.security(.permissionTakenBack, .done, time: now))
        closeNotice(about: "connect")
        say("conn.outDone")
    }
}
