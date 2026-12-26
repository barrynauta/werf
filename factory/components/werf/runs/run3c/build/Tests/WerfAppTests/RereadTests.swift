import Foundation
import Testing
import WerfCore

@testable import WerfTest

/// macOS tells about a change while Werf already reads the folder again.
@Suite(.serialized) struct RereadTests {
    @Test("US-13 AC2: after a run its folder is up to date, also when macOS asks for a second read")
    func twoReads() async throws {
        try await withRig(["A/a.txt"]) { rig in
            try await rig.go(.left, "A")
            let tab = rig.app.tab
            for n in 1...60 {
                try Rig.make("\(rig.folder)/A/new \(n).txt", "")
                let first = Task { await rig.app.reload(where: [rig.path("A")]) }
                await Task.yield()
                rig.app.reload(tab)
                await first.value
                #expect(tab.rows.contains { $0.name == "new \(n).txt" }, "round \(n)")
                try await rig.wait("no read") { !tab.isReloading }
            }
        }
    }

    @Test("US-13 AC2: a new file always waits for its name")
    func newFiles() async throws {
        try await withRig(["A/a.txt"]) { rig in
            try await rig.go(.left, "A")
            let tab = rig.app.tab
            for n in 1...30 {
                tab.selection = []
                rig.app.run(.newTextFile)
                for _ in 1...40 where tab.renaming == nil {
                    rig.app.reload(tab)
                    try await Task.sleep(for: .milliseconds(1))
                }
                try await rig.wait("the name field, round \(n)", seconds: 3) { tab.renaming != nil }
                #expect(tab.selection.count == 1)
                tab.renaming = nil
                try await rig.idle()
            }
        }
    }

    @Test("US-3 AC7: an order that the user picks during a read stays")
    func sortDuringRead() async throws {
        try await withRig(["A/a.txt", "A/b.txt", "A/c.txt"]) { rig in
            try await rig.go(.left, "A")
            let tab = rig.app.tab
            for _ in 1...20 {
                let read = Task { await rig.app.reload(where: [rig.path("A")]) }
                await Task.yield()
                rig.app.reverseOrder()
                let (order, rows) = (tab.order, tab.rows.map(\.name))
                await read.value
                #expect(tab.order == order)
                #expect(tab.rows.map(\.name) == rows)
            }
        }
    }
}
