import Foundation
import Testing

@testable import WerfCore

private let now = Date(timeIntervalSince1970: 1_766_500_000)

/// Rules of which a sample of small faults showed that no other test looked at them.
@Suite("Small rules that need a test of their own")
struct SmallRulesTests {
    private func change(_ kind: Change.Kind, _ place: String, _ id: String, version: String? = nil, old: String? = nil) -> Change {
        Change(
            id: id, session: "s", name: "s", folder: nil, time: now + (Double(id) ?? 0), kind: kind, certainty: .reported,
            path: path(place), old: old.map(path), version: version.map { Version(id: $0, name: "x", size: 1) })
    }

    @Test("US-21/AC9, AC11: after the undo of a put back a line is what it was, with a version or only listed")
    func notBack() {
        var book = ChangeBook([change(.changed, "a", "1", version: "v"), change(.changed, "b", "2")])
        let run = RunID()
        book.markBack(["1", "2"], run: run)
        book.markNotBack(run: run)
        #expect(book.changes.map(\.state) == [.kept, .listedOnly])
    }

    @Test("US-21/AC9: a deleted item says why there is no version, and only then")
    func whyDeleted() {
        var first = change(.changed, "a", "1")
        first.why = .size
        #expect(ChangeBook([first, change(.deleted, "a", "2")]).rows(of: "s")[0].why == .size)
        #expect(ChangeBook([change(.changed, "a", "1", version: "v"), change(.deleted, "a", "2")]).rows(of: "s")[0].why == nil)
    }

    @Test("US-21/AC8: an item that is not there was not changed by the user")
    func goneIsNotChanged() throws {
        let stage = Stage()
        stage.write("left/a")
        var changed = change(.changed, "left/a", "1", version: "v")
        changed.after = try stage.fs.read(path("left/a")).fingerprint
        let row = ChangeBook([changed]).rows(of: "s")[0]
        #expect(!stage.planner.isChangedByUser(row))
        stage.put("left/a", "other words", 9)
        #expect(stage.planner.isChangedByUser(row))
        try stage.fs.delete(path("left/a"))
        #expect(!stage.planner.isChangedByUser(row))
    }

    @Test("US-21/AC3: ghost files of a put back stand in each folder that it changes")
    func foldersOfPutBack() throws {
        let stage = Stage()
        stage.write("right/m", "left/n")
        var moved = change(.moved, "right/m", "1", old: "left/m"), made = change(.made, "left/n", "2")
        moved.after = try stage.fs.read(path("right/m")).fingerprint
        made.after = try stage.fs.read(path("left/n")).fingerprint
        let draft = stage.planner.putBack(ChangeBook([moved, made]).rows(of: "s")) { path("kept/\($0.id)") }
        #expect(GhostPlan(draft.plan).folders == [path("left"), path("right")])
    }

    @Test("US-16/AC1: a file of an earlier version shows by its height or its tabs that the lower area was in use")
    func lowerAreaWasUsed() {
        func wasUsed(_ entries: DataEntry...) -> Bool {
            var file = DataDocument(.window), area = LowerArea()
            for entry in entries { file.set(entry, now: now) }
            area.read(file)
            return area.wasUsed
        }
        let tab = DataEntry(id: "t", ["half": .int(0), "kind": "terminal", "folder": "/a"])
        #expect(!wasUsed(DataEntry(id: "lower", ["shown": .bool(false)])))
        #expect(wasUsed(DataEntry(id: "lower", ["height": .int(300)])) && wasUsed(DataEntry(id: "lower", [:]), tab))
        #expect(!wasUsed(DataEntry(id: "lower", ["used": .bool(false), "height": .int(300)])))
    }

    @Test("US-37/AC26, US-38/AC6: a zip that is made or unpacked waits for long work, and quick work passes it", arguments: [true, false])
    func zipIsLongWork(isMade: Bool) async throws {
        let stage = Stage()
        stage.write("left/a", "right/b", "right/f/x")
        try stage.fs.addZip(path("right/f/z.zip"), [ZipRunTests.item(0, "in")])
        let copy = try await stage.queue.run(
            stage.planner.plan(Request(.copy, [path("left/a")], to: path("usb"))), by: UserGesture(), .init(pauseAt: RunPoint(call: 3)))
        while await stage.queue.isBusy() { await Task.yield() }
        let request: Request = isMade ? Request(.zip, [path("right/f/x")], to: path("right/f")) : .extract(nil, of: path("right/f/z.zip"), to: path("right/f"))
        let zip = try await stage.queue.run(stage.planner.plan(request), by: UserGesture())
        try await stage.run(Request(.rename, [path("right/b")], name: "c"))
        while await stage.queue.isBusy() { await Task.yield() }
        let made = isMade ? "right/f/x.zip" : "right/f/z/in"
        #expect(stage.exists("right/c") && !stage.exists(made))
        _ = await stage.queue.goOn()
        #expect(try await copy.value.succeeded)
        #expect(try await zip.value.succeeded)
        #expect(stage.exists(made))
    }

    @Test("US-10/AC11: the items of a delivery have the numbers 1, 2 and on")
    func numbersOfDelivery() async throws {
        let stage = Stage()
        _ = try await stage.queue.receive(["a", "b"], from: "Mail", into: path("right"), by: UserGesture()) {
            try stage.fs.write($0.appending("a"), Data())
        }
        #expect(try await stage.recover()[0].items.map(\.n) == [1, 2])
    }

    @Test("SC9: what the settings are without a file, and that each is read from it")
    func settings() {
        let start = Preferences()
        #expect(start.notify && start.folderSizes && start.keepCopy && !start.ownPicture && start.movesDays == 30)
        var file = DataDocument(.settings)
        let numbers: [String: Int64] = [
            "ghostItems": 3, "movesDays": 12, "recentCount": 4, "terminalLines": 2000, "changeDays": 2, "changeSpaceGB": 3, "changeSizeMB": 5,
            "previewLimitMB": 6, "previewWaitSeconds": 7, "previewFolderMB": 80, "iconSize": 64,
        ]
        for (id, value) in numbers { file.set(DataEntry(id: id, ["value": .int(value)]), now: now) }
        let read = Preferences(file)
        #expect(read.ghostItems == 3 && read.movesDays == 12 && read.recentCount == 4 && read.terminalLines == 2000)
        #expect(read.changeDays == 2 && read.changeSpaceGB == 3 && read.changeSizeMB == 5)
        #expect(read.previewLimitMB == 6 && read.previewWaitSeconds == 7 && read.previewFolderMB == 80 && read.iconSize == 64)
    }

    @Test("US-25/AC14: many control characters, or one zero, is no text; a few are")
    func noText() {
        let words = Data(String(repeating: "words ", count: 20).utf8)
        #expect(TextReader.text(Data([1, 2, 3, 4, 5, 6]) + words) == nil && TextReader.text(words + Data([0])) == nil)
        #expect(TextReader.text(words + Data([1])) != nil)
    }

    @Test("US-2/AC1: a word is looked for in the text and in the name")
    func query() {
        #expect(
            FileSearch(words: "plan", folder: nil).query(now: now, timeZone: .gmt)
                == #"(kMDItemTextContent == "plan*"cdw || kMDItemFSName == "*plan*"cd)"#)
    }

    @Test("AD-17: the number of sessions that wait for the user")
    func waiting() {
        func file(_ pid: Int32, _ word: String) -> SessionFile {
            SessionFile(name: "\(pid).json", Data(#"{"pid":\#(pid),"sessionId":"s\#(pid)","cwd":"/a","kind":"interactive","status":"\#(word)"}"#.utf8))!
        }
        var book = SessionBook()
        let words = ["busy", "idle", "waiting", "busy", "busy"]
        book.read(words.enumerated().map { (file(Int32($0 + 1), $1), ProcessKey(pid: Int32($0 + 1), start: 1), nil) }, isAlive: { _ in true }, now: now)
        #expect(book.waiting == 2)
    }

    @Test("6.10: a step from outside that unpacks without a zip, or an item that is not in it, is refused")
    func unpackFromOutside() async throws {
        let stage = Stage()
        stage.write("left/a")
        try stage.fs.addZip(path("left/z.zip"), [ZipRunTests.item(0, "in")])
        for (zip, source) in [(nil, "left/a"), ("left/z.zip", "left/a"), ("left/z.zip", nil)] as [(String?, String?)] {
            var step = Step(n: 1, kind: .extract, source: source.map(path), target: path("right/new"))
            step.zip = zip.map(path)
            await expectRefusal(.notUnderstood) { try stage.planner.accept(Plan(origin: .user, steps: [step])) }
        }
        #expect(!stage.exists("right/new"))
    }

    @Test("US-6/AC16: only a folder merges, and only with a folder", arguments: [("left/f", "right/a"), ("left/a", "right/f")])
    func mergeOfFolders(source: String, target: String) async throws {
        let stage = Stage()
        stage.write("left/f/x", "left/a", "right/f/x", "right/a")
        var step = Step(n: 1, kind: .copy, source: path(source), target: path(target))
        step.clash = Clash(with: .folder, offers: [.merge])
        await expectRefusal(.changedSince) {
            try stage.planner.accept(Plan(origin: .user, steps: [step]), Choices(all: .merge))
        }
    }
}
