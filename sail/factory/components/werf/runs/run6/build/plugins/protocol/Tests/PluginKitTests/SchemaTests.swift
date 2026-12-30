import Foundation
import Testing
@testable import PluginKit
import PluginSchema

private func schema(_ name: String) throws -> Schema {
    try Schema(URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../schemas/\(name).json").standardized)
}

@Test func theAnswersFitTheirSchemas() throws {
    let encoder = JSONEncoder()
    func fits(_ answer: Answer, _ name: String) throws { #expect(try schema(name).faults(encoder.encode(answer)) == []) }
    try fits(.plan(title: "T", [.rename("/a", to: "/b")]), "action.answer")
    try fits(.files([.init(file: "1", name: "One.pdf")]), "action.answer")
    try fits(.cannot(String(repeating: "x", count: 999)), "action.answer")
    try fits(.cannot("no"), "source.answer")
    try fits(.cells([.init(path: "/a", value: nil), .init(path: "/b", value: "x")]), "column.answer")
    try fits(.hits([.init(path: "/a", title: nil)]), "source.answer")
}

@Test(arguments: [
    (#"{"answer":"plan","title":"T","steps":[]}"#, "fewer"), (#"{"answer":"plan","title":"T","steps":[{"kind":"move","to":"/a"}]}"#, "fits 0"),
    (#"{"answer":"files","files":[{"file":"a/b","name":"c"}]}"#, "fits 0"), (#"{"answer":"text"}"#, "missing"), (#"{"answer":"dance"}"#, "fits 0"),
    (#"{"answer":"text","text":"x","more":1}"#, "belong"), ("nonsense", "JSON"),
])
func aWrongAnswerIsSeen(json: String, word: String) throws {
    #expect(try schema("action.answer").faults(Data(json.utf8)).joined().contains(word))
}
