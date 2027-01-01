import AppKit
import Foundation
import Testing
import WerfCore

@testable import WerfTest

@Suite("Small comforts of the list, in the model", .serialized)
struct ListComfortAppTests {
    @Test("US-65/AC1, AC4: a long name makes the other columns narrower, a short one does not")
    func longNames() async throws {
        let long = "A very long name of a file that says everything about what is in it.txt"
        try await withRig(["home/Downloads/", "S/a.txt", "L/a.txt", "L/\(long)"]) { rig in
            @MainActor func width(_ column: Column) -> CGFloat {
                let columns = PaneColumns([.name, .size, .changed, .kind], width: 560, name: rig.app.tab.widestName)
                return columns.frames(in: NSRect(x: 0, y: 0, width: 560, height: 20))[column]!.width
            }
            try await rig.go(.left, "S")
            let (name, kind) = (width(.name), width(.kind))
            try await rig.go(.left, "L")
            #expect(width(.name) > name && width(.kind) < kind && width(.size) == Theme.Size.columnSize)
            rig.app.tab.filter = "a.txt"
            rig.app.arrange(rig.app.tab)
            #expect(width(.kind) == kind)
        }
    }

    @Test("US-66/AC1, AC3: the command selects what is in view, and needs something selected")
    func sameKind() async throws {
        try await withRig(["home/Downloads/", "P/a.txt", "P/b.txt", "P/c.pdf", "P/.hidden.txt"]) { rig in
            try await rig.go(.left, "P")
            #expect(rig.app.obstacle(.selectSame)?.key == "msg.selectFirst")
            try await rig.select("a.txt")
            rig.app.run(.selectSame)
            #expect(Set(rig.app.tab.selected.map(\.name)) == ["a.txt", "b.txt"])
        }
    }

    @Test("US-67/AC1, AC6: the site stands on the file itself, and a broken note is no source")
    func source() async throws {
        try await withRig(["home/Downloads/", "P/a.pdf", "P/b.pdf", "P/c.pdf"]) { rig in
            @MainActor func note(_ data: Data, _ name: String) {
                let path = rig.path("P/\(name)").absolute
                let done = data.withUnsafeBytes { setxattr(path, "com.apple.metadata:kMDItemWhereFroms", $0.baseAddress, data.count, 0, 0) }
                #expect(done == 0)
            }
            let noted = ["https://files.example.net/a.pdf", "https://www.example.org/page"]
            note(try PropertyListSerialization.data(fromPropertyList: noted, format: .binary, options: 0), "a.pdf")
            note(Data("no list".utf8), "b.pdf")
            try await rig.go(.left, "P")
            let found = Dictionary(uniqueKeysWithValues: rig.app.tab.entries.map { ($0.name, $0.source) })
            #expect(found["a.pdf"] == "example.org" && found["b.pdf"] == .some(nil) && found["c.pdf"] == .some(nil))
        }
    }
}
