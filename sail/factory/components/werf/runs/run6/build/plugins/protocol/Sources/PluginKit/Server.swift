import Foundation

/// A plugin: what it says of itself, and what it does at a call. Each message is one line of JSON-RPC, on
/// standard input and output, as MCP asks.
public struct Plugin: Sendable {
    public var manifest: Manifest
    var answer: @Sendable (_ tool: String, _ call: Call) -> Answer

    public init(_ manifest: Manifest, answer: @escaping @Sendable (_ tool: String, _ call: Call) -> Answer) {
        (self.manifest, self.answer) = (manifest, answer)
    }

    /// With `--manifest` it writes its `plugin.json`; else it answers until standard input closes.
    public func run(_ arguments: [String] = Array(CommandLine.arguments.dropFirst())) {
        if arguments == ["--manifest"] {
            FileHandle.standardOutput.write(manifest.json + Data("\n".utf8))
            return
        }
        while let line = readLine() {
            guard let reply = autoreleasepool(invoking: { reply(to: Data(line.utf8)) }) else { continue }
            FileHandle.standardOutput.write(reply + Data("\n".utf8))
        }
    }

    /// The answer to one message, or nothing for one that asks for none.
    func reply(to line: Data) -> Data? {
        guard let message = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any], let id = message["id"], let method = message["method"] as? String
        else { return nil }
        let given = message["params"] as? [String: Any] ?? [:]
        var fields: [String: Any] = ["jsonrpc": "2.0", "id": id]
        switch method {
        case "initialize":
            fields["result"] = [
                "protocolVersion": given["protocolVersion"] as? String ?? "2025-06-18", "capabilities": ["tools": [String: Any]()],
                "serverInfo": ["name": manifest.id, "version": manifest.pluginVersion],
            ] as [String: Any]
        case "ping": fields["result"] = [String: Any]()
        case "tools/list": fields["result"] = ["tools": manifest.kinds.map { ["name": $0.tool, "inputSchema": ["type": "object"]] as [String: Any] }]
        case "tools/call":
            guard let tool = given["name"] as? String, manifest.kinds.contains(where: { $0.tool == tool }),
                let data = try? JSONSerialization.data(withJSONObject: given["arguments"] ?? [String: Any]()),
                let call = try? JSONDecoder().decode(Call.self, from: data)
            else {
                fields["error"] = ["code": -32602, "message": "Unknown tool or arguments"] as [String: Any]
                break
            }
            let encoder = JSONEncoder()
            encoder.outputFormatting = .withoutEscapingSlashes
            let text = (try? encoder.encode(answer(tool, call))).map { String(decoding: $0, as: UTF8.self) } ?? ""
            fields["result"] = ["content": [["type": "text", "text": text]]]
        default: fields["error"] = ["code": -32601, "message": "Method not found"] as [String: Any]
        }
        return try? JSONSerialization.data(withJSONObject: fields, options: .withoutEscapingSlashes)
    }
}
