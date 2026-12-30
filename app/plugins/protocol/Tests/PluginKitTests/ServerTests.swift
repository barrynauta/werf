import Foundation
import Testing
@testable import PluginKit

private let plugin = Plugin(Manifest(id: "echo", name: "Echo", version: "1.0", about: "Says it.", kinds: [.source(name: "say", title: "Say")])) { tool, call in
    call.input == "no" ? .cannot(tool) : .hits([.init(path: "/a", title: call.input)])
}

private func ask(_ message: String) throws -> [String: Any]? {
    try plugin.reply(to: Data(message.utf8)).map { try #require(try JSONSerialization.jsonObject(with: $0) as? [String: Any]) }
}

@Test func speaksTheProtocol() throws {
    let start = try #require(try ask(#"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25"}}"#)?["result"] as? [String: Any])
    #expect(start["protocolVersion"] as? String == "2025-11-25")
    let list = try #require(try ask(#"{"id":2,"method":"tools/list"}"#)?["result"] as? [String: Any])
    #expect((list["tools"] as? [[String: Any]])?.map { $0["name"] as? String } == ["werf.source.say"])
    #expect(try ask(#"{"method":"notifications/initialized"}"#) == nil)
    #expect(try ask("nonsense") == nil)
    #expect((try ask(#"{"id":3,"method":"resources/list"}"#)?["error"] as? [String: Any])?["code"] as? Int == -32601)
    #expect((try ask(#"{"id":3,"method":"tools/call","params":{"name":"werf.source.other"}}"#)?["error"] as? [String: Any])?["code"] as? Int == -32602)
    #expect(try ask(#"{"id":3,"method":"ping"}"#)?["result"] != nil)
}

@Test func answersACall() throws {
    func text(_ input: String) throws -> String? {
        let result = try ask(#"{"id":"x","method":"tools/call","params":{"name":"werf.source.say","arguments":{"input":"\#(input)"}}}"#)?["result"] as? [String: Any]
        return (result?["content"] as? [[String: Any]])?.first?["text"] as? String
    }
    #expect(try text("yes")?.contains(#""title":"yes""#) == true)
    #expect(try text("no")?.contains(#""answer":"cannot""#) == true)
}

@Test func partsOfAName() {
    #expect(Item(path: "/a/b.tar.gz").parts == ("b.tar", ".gz"))
    #expect(Item(path: "/a/.env").parts == (".env", ""))
    #expect(Item(path: "/a/v1.2", kind: "folder").parts == ("v1.2", ""))
    #expect(Item(path: "/a/end.").parts == ("end.", ""))
}
