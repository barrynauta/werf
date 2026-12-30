import Foundation
import MCP
import WerfCore
import WerfSystem

/// The MCP server: it hands each call to Werf and gives its answer back (5.4).
enum Tools {
    static func serve() async {
        let server = Server(
            name: "werf", version: "0.2",
            instructions: "Werf is the file manager that the user works in. Look at what the user sees, and propose changes; the user decides on every change.",
            capabilities: .init(tools: .init()))
        do {
            await server.setHandler(for: ListTools.self) { _, _ in ListTools.Result(tools: list) }
            await server.setHandler(for: CallTool.self) { params, _ in
                await call(params.name, params.arguments ?? [:])
            }
            try await server.start(transport: StdioTransport())
            try await server.waitUntilFinished()
        } catch { exit(1) }
        exit(0)
    }

    /// One connection for each call, so that Werf sees at once when nobody waits for the answer any more.
    private static func call(_ tool: String, _ input: [String: Value]) async -> CallTool.Result {
        guard let werf = Place.connect() else { return .error(LinkTexts.notRunning) }
        return await withTaskCancellationHandler {
            await withCheckedContinuation { done in
                Thread.detachNewThread { done.resume(returning: ask(werf, tool, input)) }
            }
        } onCancel: {
            werf.hangUp()
        }
    }

    private static func ask(_ werf: LinkConnection, _ tool: String, _ input: [String: Value]) -> CallTool.Result {
        let session = ProcessInfo.processInfo.environment["CLAUDE_CODE_SESSION_ID"]
        var hello = LinkMessage(.hello)
        hello.session = session
        guard werf.send(hello), let welcome = werf.read(LinkReply.self, patience: 10_000) else { return .error(LinkTexts.notRunning) }
        if welcome.isError == true { return .error(welcome.text ?? LinkTexts.notRunning) }
        var message = LinkMessage(.call)
        message.session = session
        message.tool = tool
        message.input = (try? JSONEncoder().encode(input)).flatMap { try? JSONDecoder().decode(JSONValue.self, from: $0) }
        // A plan waits for the user; every other answer is there at once.
        let patience: Int32 = tool == "show_plan" ? Int32(Link.planPatience / .milliseconds(1)) + 15_000 : 20_000
        guard werf.send(message), let reply = werf.read(LinkReply.self, patience: patience), let text = reply.text else {
            return .error(LinkTexts.notRunning)
        }
        return .text(text, isError: reply.isError ?? false)
    }

    // MARK: The list

    private static func text(_ about: String) -> Value { ["type": "string", "description": .string(about)] }
    private static let path = text("An absolute path")
    private static let paths: Value = ["type": "array", "items": path, "minItems": 1]
    private static let tab = text("The id of a tab that open_folder gave you")

    private static func schema(_ fields: [String: Value], _ required: [String] = []) -> Value {
        ["type": "object", "properties": .object(fields), "required": .array(required.map(Value.string))]
    }

    private static let list = [
        Tool(
            name: "look",
            description: "What the user sees in Werf now: both panes with their tabs, the active pane, the selected items and the stack (the boat). Names, places, sizes and dates, never contents.",
            inputSchema: schema([:]), annotations: [.readOnly(true)]),
        Tool(
            name: "open_folder",
            description: "Opens a folder in a tab of your own, behind what the user sees. At most 5 tabs for a session.",
            inputSchema: schema(["folder": path], ["folder"])),
        Tool(
            name: "select_items", description: "Selects items in a tab of your own.",
            inputSchema: schema(["tab": tab, "paths": paths], ["tab", "paths"])),
        Tool(
            name: "set_view", description: "Sets the view and the order of a tab of your own.",
            inputSchema: schema(
                [
                    "tab": tab, "view": ["type": "string", "enum": ["icons", "list", "columns"]],
                    "sort": [
                        "type": "object",
                        "properties": [
                            "column": ["type": "string", "enum": .array(Column.allCases.map { .string($0.rawValue) })],
                            "ascending": ["type": "boolean"],
                        ],
                    ],
                ], ["tab"])),
        Tool(
            name: "add_to_stack", description: "Puts items on the stack of the user, marked as yours. The items stay where they are.",
            inputSchema: schema(["paths": paths], ["paths"])),
        Tool(
            name: "show_plan",
            description:
                "Proposes a plan of file changes. The user sees it before anything changes, and accepts or cancels it. Waits up to 90 seconds, then answers waiting; ask later with plan_result. At most 2,000 steps and 30 folders.",
            inputSchema: schema(
                [
                    "title": text("What the plan does, in a few words"),
                    "steps": [
                        "type": "array",
                        "items": [
                            "type": "object",
                            "properties": [
                                "kind": ["type": "string", "enum": ["copy", "move", "rename", "makeFolder", "trash"]],
                                "from": text("The item, for every kind but makeFolder"),
                                "to": text("The new path with its name, for every kind but trash"),
                            ],
                            "required": ["kind"],
                        ],
                    ],
                ], ["title", "steps"])),
        Tool(
            name: "plan_result", description: "What became of a plan of yours, and the result for each step.",
            inputSchema: schema(["plan": text("The id that show_plan gave you")], ["plan"]), annotations: [.readOnly(true)]),
    ]
}
