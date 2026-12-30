import Foundation
import Testing
import PluginTestHost
@testable import NoteFacts

private let built = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../build/note-facts").standardized

@Test func readsSimpleValues() {
    let note = "---\r\ntype: \"blog post\"\r\nDate: 2026-12-29 # the day\r\ntags: [a, 'b']\r\nmore:\r\n  type: inner\r\n---\r\ntype: text\r\n"
    #expect(frontMatter(note) == ["type": "blog post", "date": "2026-12-29", "tags": "a, b"])
    #expect(frontMatter("\u{FEFF}---\ntype: x\n...\n") == ["type": "x"])
}

@Test(arguments: ["", "# Title\n---\ntype: a\n---", "---\ntype: a\n", "----\ntype: a\n---", "---\ntype:\n---", "---\ntype: null\n---"])
func noFrontMatterIsNoValue(note: String) { #expect(frontMatter(note)["type"] == nil) }

@Test func times() {
    let zone = TimeZone(secondsFromGMT: 3600)!
    #expect(time("2026-12-29", in: zone) == "2026-12-28T23:00:00Z")
    #expect(time("2026-12-29 10:30", in: zone) == "2026-12-29T09:30:00Z")
    #expect(time("2026-12-29T10:30:05", in: zone) == "2026-12-29T09:30:05Z")
    #expect(time("2026-12-29T10:30:05+02:00", in: zone) == "2026-12-29T08:30:05Z")
    #expect(time("2026-12-29T10:30:05Z", in: zone) == "2026-12-29T10:30:05Z")
    for wrong in ["soon", "2026-02-31", "2026-12", "29-12-2026", "2026-12-29 25:00"] { #expect(time(wrong, in: zone) == nil, "\(wrong)") }
}

@Test func answersUnderTheProfile() throws {
    let host = try TestHost(built)
    func note(_ name: String, _ text: String) throws -> URL {
        let file = host.files.appending(path: name)
        try Data(text.utf8).write(to: file)
        return file
    }
    let notes = try [
        note("a.md", "---\ntype: diary\ndate: 2026-12-29T10:00:00Z\n---\nText"), note("b.md", "No front matter"),
        // Werf gives a hidden file no read rule, so its cells stay empty.
        note(".hidden.md", "---\ntype: secret\n---\n"),
    ]
    #expect(try host.column("type", notes) as? [String: String] == ["a.md": "diary"])
    #expect(try host.column("date", notes) as? [String: String] == ["a.md": "2026-12-29T10:00:00Z"])
    #expect(host.manifest["contents"] as? Bool == true)
}
