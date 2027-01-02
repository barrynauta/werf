import Foundation
import Testing
import WerfCore

@testable import WerfTest

@Suite("All subfolders in one list", .serialized)
struct FlatTests {
    private let files = ["home/Downloads/", "P/a.txt", "P/Sub/a.txt", "P/Sub/Deep/c.txt"]

    private func flat(_ rig: Rig) async throws {
        try await rig.go(.left, "P")
        rig.app.run(.flatten)
        try await rig.wait("the flat list") { rig.app.tab.showsFlat }
    }

    @Test("US-63/AC1, AC3, AC4: on, off, and another folder opens as itself")
    func onAndOff() async throws {
        try await withRig(files) { rig in
            try await flat(rig)
            #expect(rig.rows(.left).sorted() == ["a.txt", "a.txt", "c.txt"] && rig.app.isOn(.flatten) == true)
            rig.app.run(.flatten)
            try await rig.wait("the folder") { !rig.app.tab.showsFlat }
            #expect(rig.rows(.left) == ["Sub", "a.txt"] && rig.app.tab.marks.isEmpty)
            try await flat(rig)
            try await rig.go(.left, "P/Sub")
            #expect(!rig.app.tab.isFlat && rig.rows(.left) == ["Deep", "a.txt"])
        }
    }

    @Test("US-63/AC1: the choice while a folder opens is for that folder")
    func whileOpening() async throws {
        try await withRig(files) { rig in
            rig.app.go(to: rig.path("P"), in: .left)
            rig.app.run(.flatten)
            try await rig.wait("the flat list of P") { rig.app.tab.showsFlat && rig.app.tab.folder == rig.path("P") }
            #expect(rig.rows(.left).count == 3)
        }
    }

    @Test("US-63/AC2: a change is for the file that is selected, not for the other one with its name")
    func rightFile() async throws {
        try await withRig(files) { rig in
            try await flat(rig)
            let tab = rig.app.tab
            let deep = try #require(tab.rows.first { tab.path($0) == rig.path("P/Sub/a.txt") })
            rig.app.select([deep.id], in: tab)
            #expect(tab.selectedPaths == [rig.path("P/Sub/a.txt")])
            rig.app.run(.trash)
            try await rig.wait("gone") { !rig.has("P/Sub/a.txt") }
            try await rig.idle()
            #expect(rig.has("P/a.txt"))
            try await rig.wait("the list follows") { rig.rows(.left).sorted() == ["a.txt", "c.txt"] }
        }
    }

    @Test("US-63/AC9: a file that comes deep in the folder comes in the list")
    func changes() async throws {
        try await withRig(files) { rig in
            try await flat(rig)
            try Rig.make("\(rig.folder)/P/Sub/Deep/new.txt", "new")
            try await rig.wait("the new file") { rig.rows(.left).contains("new.txt") }
        }
    }

    @Test("US-63/AC10: what does not fit this list says why")
    func refusals() async throws {
        try await withRig(files) { rig in
            try await flat(rig)
            #expect(rig.app.obstacle(.newFolder)?.key == "flat.noNew" && rig.app.obstacle(.compare)?.key == "flat.noCompare")
            rig.app.run(.viewColumns)
            try await rig.wait("columns of the folder") { !rig.app.tab.showsFlat && rig.app.tab.view == .columns }
            #expect(rig.app.obstacle(.flatten)?.key == "flat.notHere")
        }
    }
}

@Suite("The other pane follows", .serialized)
struct FollowTests {
    private let files = ["home/Downloads/", "P/A/a.txt", "P/B/b.txt", "P/f.txt", "Q/q.txt"]

    private func start(_ rig: Rig) async throws {
        try await rig.go(.right, "Q")
        try await rig.go(.left, "P")
        rig.app.activate(.left)
        rig.app.run(.paneFollows)
    }
    private func right(_ rig: Rig) -> TabModel { rig.app.panes[.right]!.tab }

    @Test("US-64/AC1, AC2, AC3: a folder is shown, a file changes nothing, and Back goes to the user's own folder")
    func follows() async throws {
        try await withRig(files) { rig in
            try await start(rig)
            try await rig.select("A")
            try await rig.wait("A at the right") { right(rig).folder == rig.path("P/A") && right(rig).state == .ready }
            try await rig.select("f.txt")
            try await Task.sleep(for: .milliseconds(400))
            #expect(right(rig).folder == rig.path("P/A") && rig.app.active == .left)
            try await rig.select("B")
            try await rig.wait("B at the right") { right(rig).folder == rig.path("P/B") }
            #expect(right(rig).history.back.last == rig.path("Q"))
        }
    }

    @Test("US-64/AC4: who walks past folders opens only the last one")
    func walking() async throws {
        try await withRig(files) { rig in
            try await start(rig)
            try await rig.select("A")
            try await rig.select("B")
            try await rig.wait("B at the right") { right(rig).folder == rig.path("P/B") }
            #expect(right(rig).history.back.last == rig.path("Q") && !right(rig).history.back.contains(rig.path("P/A")))
        }
    }

    @Test("US-64/AC4: also a walk that takes longer than the wait opens nothing on the way")
    func longWalk() async throws {
        let names = (0..<8).map { "F\($0)" }
        try await withRig(names.map { "P/\($0)/x.txt" } + ["home/Downloads/", "Q/q.txt"]) { rig in
            try await start(rig)
            for name in names {
                #expect(right(rig).folder == rig.path("Q"))
                try await rig.select(name)
                try await Task.sleep(for: .milliseconds(50))
            }
            try await rig.wait("the last one at the right") { right(rig).folder == rig.path("P/F7") }
            #expect(right(rig).history.back.last == rig.path("Q"))
        }
    }

    @Test("US-64/AC5: the other pane can go its own way")
    func ownWay() async throws {
        try await withRig(files) { rig in
            try await start(rig)
            try await rig.select("A")
            try await rig.wait("A at the right") { right(rig).folder == rig.path("P/A") }
            try await rig.go(.right, "Q")
            try await Task.sleep(for: .milliseconds(400))
            #expect(right(rig).folder == rig.path("Q"))
            try await rig.select("B")
            try await rig.wait("B at the right") { right(rig).folder == rig.path("P/B") }
        }
    }

    @Test("US-64/AC6: off again, also by hiding the second pane")
    func ends() async throws {
        try await withRig(files) { rig in
            try await start(rig)
            rig.app.run(.paneFollows)
            try await rig.select("A")
            try await Task.sleep(for: .milliseconds(400))
            #expect(right(rig).folder == rig.path("Q") && rig.app.isOn(.paneFollows) == false)
            rig.app.run(.paneFollows)
            rig.app.run(.secondPane)
            #expect(rig.app.leading == nil)
        }
    }
}
