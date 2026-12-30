import AppKit
import Foundation
import Testing
@testable import WerfTest
@testable import WerfCore

/// What a plugin draws cannot send anything out (US-49/AC17).
@MainActor struct PluginPreviewTests {
    private let text = """
        [read more](https://example.com/?q=secret) <https://example.com/secret> [there](file:///etc/hosts) [next](b.md)

        | a |
        | - |
        | [cell](https://example.com/cell) |
        """

    private func links(_ page: MarkdownPage) -> Int {
        var count = 0
        let text = page.content
        text.enumerateAttributes(in: NSRange(location: 0, length: text.length)) { looks, _, _ in
            if looks[.link] != nil || looks[MarkdownPage.target] != nil { count += 1 }
        }
        return count
    }

    @Test func aPageOfAPluginHasNoLinks() async throws {
        let rig = try await Rig(["a.md"])
        let place = try #require(ItemPath(absolute: rig.folder + "/a.md"))
        guard case .page(let page)? = PreviewReader.content(.markdown(text), place, files: rig.app.files) else { throw WerfError(.notUnderstood) }
        #expect(links(page) == 0)
        // The words stay, and so does the address that the page itself shows.
        #expect(page.content.string.contains("read more") && page.content.string.contains("https://example.com/secret"))
        // The user's own page keeps its links.
        #expect(links(MarkdownPage(text, in: place.parent, files: rig.app.files)) > 0)
    }

    /// The properties of a note are no heading, and stand on lines of their own (US-25/AC15).
    @Test func thePropertiesOfANoteAreNoHeading() async throws {
        let rig = try await Rig(["a.md"])
        let place = try #require(ItemPath(absolute: rig.folder))
        let page = MarkdownPage("---\ntitle: A note\ndate: 2026-12-30\n---\nText", in: place, files: rig.app.files)
        #expect(page.blocks.isEmpty && page.content.string == "title: A note\u{2028}date: 2026-12-30\nText\n")
        #expect(page.content.attribute(MarkdownPage.role, at: 0, effectiveRange: nil) as? MarkdownPage.Role == .dim)
        #expect(MarkdownPage("---\n# Text", in: place, files: rig.app.files).blocks == [.heading])
    }

    @Test func aHugeDrawingIsNotRead() throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "werf-\(UUID().uuidString).svg")
        defer { try? FileManager.default.removeItem(at: file) }
        let svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"9\" height=\"9\"><rect width=\"9\" height=\"9\"/></svg>"
        try Data(svg.utf8).write(to: file)
        #expect(Pictures.drawing(file) != nil)
        let handle = try FileHandle(forWritingTo: file)
        try handle.truncate(atOffset: 1 << 40)  // holes, which take no place on the disk
        try handle.close()
        #expect(Pictures.drawing(file) == nil)
    }
}
