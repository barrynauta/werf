import Foundation
import Testing
import PluginKit
import PluginTestHost
@testable import RenamePattern

private let built = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../build/rename-pattern").standardized

private func names(_ items: [Item], _ pattern: String) -> [String]? {
    guard case .plan(_, let steps) = rename(items, by: pattern, in: .gmt) else { return nil }
    return steps.compactMap { $0.to.map { ($0 as NSString).lastPathComponent } }
}

@Test func numbersKeepTheEnding() {
    #expect(names(["a", "b", "c"].map { Item(path: "/p/\($0).jpg") }, "Trip {n}") == ["Trip 1.jpg", "Trip 2.jpg", "Trip 3.jpg"])
}

@Test func theDayAndTheOldName() {
    #expect(names([Item(path: "/a.txt", modified: "2026-12-29T10:00:00Z")], "{date} {name}") == ["2026-12-29 a.txt"])
    #expect(names([Item(path: "/x/{n}.txt")], "{name} {n} {no}") == ["{n} 1 {no}.txt"])
    #expect(names([Item(path: "/x/v1.2", kind: "folder"), Item(path: "/x/.env")], "{name}-{n}") == ["v1.2-1", ".env-2"])
}

@Test func whatItRefuses() {
    let one = [Item(path: "/x/a.txt")]
    #expect(rename(one, by: "a/b") == .cannot("a name cannot hold / or :"))
    #expect(rename(one, by: "12:30") == .cannot("a name cannot hold / or :"))
    #expect(rename(one, by: String(repeating: "é", count: 130)) == .cannot(Texts.long))
    #expect(rename([Item(path: "/x/a", kind: "file")], by: "..") == .cannot(Texts.dots))
    #expect(rename(one, by: "{name}") == .cannot(Texts.same))
}

/// Under the profile of a contained plugin, as Werf starts it.
@Test func answersUnderTheProfile() throws {
    let host = try TestHost(built)
    let files = try ["a.jpg", "b.jpg"].map { name in
        let file = host.files.appending(path: name)
        try Data(name.utf8).write(to: file)
        return file
    }
    let answer = try host.action("rename", files, input: "Trip {n}")
    #expect((answer["steps"] as? [[String: Any]])?.map { $0["to"] as? String } == ["Trip 1.jpg", "Trip 2.jpg"].map { host.files.path + "/" + $0 })
    let same = try host.action("rename", files, input: "Trip")
    #expect((same["steps"] as? [[String: Any]])?.count == 2)
    #expect(try host.action("rename", files, input: "a:b")["reason"] as? String == "a name cannot hold / or :")
    #expect(host.manifest["contents"] as? Bool == false)
}
