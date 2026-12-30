import AppKit
import Foundation
import Testing
import WerfCore
import WerfSystem

@testable import WerfTest

/// The repairs of run 2b: the first start, recovery beside the window, damaged journals, folder sizes.
@Suite(.serialized)
final class RepairTests {
    // MARK: O1

    /// All that the app opened, read or watched in one of these folders.
    private func touched(_ rig: Rig, _ places: [String]) -> [String] {
        let all = rig.world.testFiles.touched.map(\.withoutPrivate.absolute) + (rig.app.watched.union(rig.app.sources.keys)).map {
            ItemPath(absolute: $0)!.withoutPrivate.absolute
        }
        let asked = places.map(rig.plain)
        return all.filter { path in asked.contains { path == $0 || path.hasPrefix($0 + "/") } }.sorted()
    }

    @Test("Nothing that macOS asks about is opened, read or watched before a click", arguments: ["home", "home/Documents"])
    func asksNothingAtTheStart(left: String) async throws {
        let first = try await Rig([
            "home/Documents/work/a.txt", "home/Downloads/old/x.txt", "home/Desktop/", "home/Proton/p.txt", "usb/u.txt", "usb/box/v.txt",
            "home/mine/m.txt",
        ])
        defer { first.end() }
        for place in ["home/Documents/work", "usb/box", "home/Proton", "home/Proton/p"] { await first.app.addPlace(first.path(place)) }
        await first.app.addFavorite(first.path("home/Desktop"))
        try await first.go(.left, left)
        first.app.saveWindow()
        first.stop()
        let (disk, desktop) = (first.world.testFiles, first.path("home/Desktop"))
        try await Task.detached { try disk.setTags([FileTag("Red", color: 6)], on: desktop) }.value

        // Now macOS asks, there is a disk and a cloud drive, and Finder has its lists.
        var facts: [String: Any] = [
            "asks": true, "disks": [["name": "usb", "path": "$/usb"]],
            "cloud": [["name": "Proton Drive", "folder": "$/home/Proton"]],
            "finder": ["favorites": ["$/home/Documents/work"], "recent": ["$/home/Documents/work/a.txt"]],
        ]
        let rig = try await Rig(facts: facts, in: first.folder)
        defer { rig.stop() }
        let asked = ["home/Documents", "home/Downloads", "home/Desktop", "home/Proton", "usb", "home/Library"]
        #expect(rig.app.clouds.count == 1 && rig.app.disks.count == 2)

        // What happens by itself: events, new facts, the front, and what the user does elsewhere.
        try Data().write(to: URL(filePath: "\(rig.folder)/home/mine/new.txt"))
        try Data().write(to: URL(filePath: "\(rig.folder)/home/Documents/work/new.txt"))
        facts["timeZone"] = "Asia/Tokyo"
        try rig.use(facts)
        try await rig.wait("the facts") { rig.app.texts.timeZone.identifier == "Asia/Tokyo" }
        rig.app.toggleSecondPane()
        rig.app.toggleSecondPane()
        rig.app.openTab(rig.path("home/mine"), in: .right)
        try await rig.wait("a tab") { rig.rows(.right).contains("m.txt") }
        rig.app.closeTab(in: .right)
        rig.app.openBar(rig.path("home/D").absolute)
        try await rig.wait("folders") { rig.app.bar?.lines.isEmpty == false }
        rig.app.closeBar()
        try await Task.sleep(for: .milliseconds(700))
        #expect(touched(rig, asked) == [])
        let right = rig.app.panes[.right]!.tab
        guard case .closed(let message) = right.state else {
            Issue.record("the right pane is open: \(right.state)")
            return
        }
        #expect(message.key == "msg.notOpened")
        #expect(rig.app.missing.isEmpty == false || rig.app.places.count > 0)
        if left == "home" {
            // Phase 3: a folder that is only selected stays closed, also for the preview, Info and its tags.
            #expect(rig.app.tab.entries.first { $0.name == "Desktop" }?.tags == [])
            rig.app.openLowerTab(.preview, takesKeyboard: false)
            try await rig.select("Desktop")
            rig.app.getInfo()
            try await rig.wait("Info") { rig.app.info.name == "Desktop" && !rig.app.info.rows.isEmpty }
            try await Task.sleep(for: .milliseconds(500))
            #expect(touched(rig, asked) == [])
            #expect(rig.app.info.size == nil && !rig.app.info.isCounting)
            #expect(rig.rows(.left).contains("mine"))
            #expect(rig.app.tab.sizes["Documents"] == nil && rig.app.tab.sizes["mine"] != nil)
        } else if case .closed = rig.app.panes[.left]!.tab.state {} else {
            Issue.record("the left pane is open")
        }

        // A click opens it. From then on it is watched, and the others are still left alone.
        rig.app.activate(.right)
        try await rig.wait("Downloads") { rig.rows(.right) == ["old"] }
        try await rig.wait("the watching") { touched(rig, ["home/Downloads"]).count > 1 && rig.app.watched.contains(right.real.absolute) }
        try await rig.wait("the folder itself") { rig.app.sources[right.real.absolute] != nil }
        try Data().write(to: URL(filePath: "\(rig.folder)/home/Downloads/new.txt"))
        try await rig.wait("the new file") { rig.rows(.right).contains("new.txt") }
        #expect(touched(rig, asked.filter { $0 != "home/Downloads" }) == [])
        #expect(rig.askedOnMain.isEmpty)
    }

    @Test("A folder that hangs holds up only its own pane")
    func aFolderThatHangs() async throws {
        let disk: [String: Any] = ["name": "far", "path": "$/far", "kind": "network"]
        let rig = try await Rig(
            ["home/a.txt", "home/Downloads/x.txt", "home/one/b.txt", "far/f.txt"],
            facts: ["disks": [disk], "hangs": ["$/home/Downloads", "$/far"]], starts: false)
        defer { rig.end() }
        rig.app.start()
        try await rig.wait("the left pane") { rig.rows(.left).contains("a.txt") }
        #expect(rig.app.panes[.right]!.tab.state != .ready && !rig.app.isReady)
        // The rest works: another folder, its watching, and a change.
        try await rig.go(.left, "home/one")
        try await rig.wait("the watching") { rig.app.watched.contains(rig.app.tab.real.absolute) }
        try await rig.select("b.txt")
        rig.app.run(.duplicate)
        try await rig.wait("the copy") { rig.rows(.left).count == 2 }
        rig.app.go(to: rig.path("far"), in: .left)
        try await rig.wait("the wait for it") { rig.app.tab.state == .loading }
        try await rig.go(.left, "home")
        #expect(rig.askedOnMain.isEmpty)
        try rig.use(["disks": [disk]])
        try await rig.wait("Downloads") { rig.rows(.right) == ["x.txt"] && rig.app.isReady }
    }

    // MARK: O5 and O2

    /// The journal of a copy that a crash stopped, and its hidden half copy.
    private func crash(_ folder: String, _ name: String) throws -> RunID {
        let files = try RealFileSystem(root: "/", trash: .folder(".none"))
        func path(_ text: String) -> ItemPath { ItemPath(absolute: "\(folder)/\(text)")! }
        let plan = try Planner(fs: files).plan(Request(.copy, [path("home/from/\(name)")], to: path("home/to")))
        let half = ".werf-\(plan.id.description.prefix(4))-1.partial"
        try Rig.make("\(folder)/home/to/\(half)", "half")
        let header: [String: Any] = [
            "type": "plan", "version": 1, "action": "run", "time": "2026-12-24T10:00:00Z",
            "plan": try JSONSerialization.jsonObject(with: WerfJSON.encode(plan)),
        ]
        let start: [String: Any] = ["type": "start", "n": 1, "temporary": path("home/to/\(half)").text, "final": path("home/to/\(name)").text]
        let store = try StateFolder(URL(filePath: "\(folder)/state"))
        try store.createJournal(plan.id, firstLine: JSONSerialization.data(withJSONObject: header, options: .withoutEscapingSlashes))
        try store.appendJournal(plan.id, line: JSONSerialization.data(withJSONObject: start, options: .withoutEscapingSlashes))
        return plan.id
    }

    @Test("Recovery runs beside the window, and no change starts before its end")
    func recoversBesideTheWindow() async throws {
        let rig = try await Rig(["home/from/a.txt", "home/to/", "home/b.txt"], facts: ["hangs": ["$/home/to"]], starts: false)
        defer { rig.end() }
        let run = try crash(rig.folder, "a.txt")
        rig.app.start()
        try await rig.wait("the pane") { rig.rows(.left).contains("b.txt") }
        try await rig.select("b.txt")
        rig.app.run(.duplicate)
        try await Task.sleep(for: .milliseconds(300))
        #expect(rig.app.runs.isEmpty && !rig.app.isReady && !FileManager.default.fileExists(atPath: "\(rig.folder)/home/b copy.txt"))
        #expect(rig.askedOnMain.isEmpty)
        try rig.use([:])
        try await rig.wait("recovery") { rig.app.isReady }
        guard case .report(let report) = rig.app.panel else {
            Issue.record("nothing was told")
            return
        }
        #expect(report.title.key == "recover.title" && report.rows.map(\.name) == ["a.txt"])
        try await rig.wait("the copy") { rig.rows(.left).filter { $0.hasPrefix("b") }.count == 2 }
        #expect(try !rig.app.store.journals().contains(run))
        #expect(try FileManager.default.contentsOfDirectory(atPath: "\(rig.folder)/home/to").isEmpty)
    }

    @Test("A damaged journal is kept, told once, and the other run is recovered")
    func tellsOfADamagedJournal() async throws {
        let rig = try await Rig(["home/from/a.txt", "home/from/b.txt", "home/to/"], starts: false)
        defer { rig.end() }
        let bad = try crash(rig.folder, "a.txt")
        _ = try crash(rig.folder, "b.txt")
        let place = "\(rig.folder)/state/journal/\(bad).jsonl"
        let damaged = "garbage\n" + (try String(contentsOfFile: place, encoding: .utf8))
        try damaged.write(toFile: place, atomically: false, encoding: .utf8)
        rig.app.start()
        try await rig.wait("ready") { rig.app.isReady }
        #expect(rig.notices.filter { $0 == "data.broken" }.count == 1)
        let names = try FileManager.default.contentsOfDirectory(atPath: "\(rig.folder)/state/journal")
        #expect(names.count == 1 && names[0].hasPrefix("\(bad).jsonl.broken-"))
        #expect(rig.text("state/journal/\(names[0])") == damaged)
        guard case .report(let report) = rig.app.panel else {
            Issue.record("nothing was recovered")
            return
        }
        #expect(report.rows.map(\.name) == ["b.txt"])
        rig.stop()
        let again = try await Rig(in: rig.folder)
        #expect(!again.notices.contains("data.broken") && again.app.panel == nil)
        again.stop()
    }

    // MARK: O4

    @Test("A folder that changes all the time still gets its size, and is not counted all the time")
    func countsABusyFolder() async throws {
        try await withRig(
            ["home/big/a.bin", "home/small/b.bin", "home/.cache/c.bin"], facts: ["holdCounting": ["$/home/big"]]
        ) { rig in
            @MainActor func counts(_ name: String) -> Int { rig.world.testFiles.counts.count { $0.folder == rig.path("home/\(name)") } }
            let tab = rig.app.tab
            try await rig.wait("the small one") { tab.sizes["small"] != nil && counts("big") == 1 }
            for _ in 0..<30 {
                rig.app.recount(tab, ["big", ".cache"])
                try await Task.sleep(for: .milliseconds(50))
            }
            #expect(counts("big") == 1 && tab.counting == ["big"], "a count that runs goes on")
            #expect(counts(".cache") == 0)
            // Another folder does not wait for the slow one.
            try Data(count: 5_000).write(to: URL(filePath: "\(rig.folder)/home/small/b.bin"))
            try await rig.wait("the small one again") { tab.sizes["small"] == 5_000 }
            try rig.use([:])
            try await rig.wait("the first size") { tab.sizes["big"] != nil }
            // It changed since the count began, so it is counted once more.
            try await rig.wait("the second count") { counts("big") == 2 && tab.counting.isEmpty }
            let before = counts("big")
            for _ in 0..<50 {
                rig.app.recount(tab, ["big"])
                try await Task.sleep(for: .milliseconds(50))
            }
            #expect(counts("big") > before && counts("big") <= before + 4, "at most once a second")
            #expect(rig.world.testFiles.counts.allSatisfy { $0.priority <= .utility })
        }
    }
}
