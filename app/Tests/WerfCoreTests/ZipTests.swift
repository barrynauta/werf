import Foundation
import Testing

@testable import WerfCore

/// Bytes of a zip directory, as small as they can be, so that every field can be a wrong one.
struct ZipBytes {
    struct Entry {
        var name: [UInt8]
        var flags = 0x800
        var size = 5
        var mode = 0o100644
        var system: UInt8 = 3
        var day = (2024 - 1980) << 9 | 7 << 5 | 3
        var time = 13 << 11 | 5 << 5 | 4
        var extra: [UInt8] = []
        var dos = 0
        init(_ name: String) { self.name = Array(name.utf8) }
    }

    static func number(_ value: Int, _ count: Int) -> [UInt8] { (0..<count).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) } }

    static func directory(_ entries: [Entry]) -> [UInt8] {
        entries.flatMap { entry -> [UInt8] in
            number(0x0201_4B50, 4) + [20, entry.system] + number(20, 2) + number(entry.flags, 2) + number(0, 2)
                + number(entry.time, 2) + number(entry.day, 2) + number(0, 4) + number(5, 4) + number(entry.size, 4)
                + number(entry.name.count, 2) + number(entry.extra.count, 2) + number(0, 2) + number(0, 2) + number(0, 2)
                + number(entry.mode << 16 | entry.dos, 4) + number(0, 4) + entry.name + entry.extra
        }
    }

    static func end(count: Int, length: Int, start: Int, comment: [UInt8] = []) -> [UInt8] {
        number(0x0605_4B50, 4) + number(0, 4) + number(count, 2) + number(count, 2) + number(length, 4) + number(start, 4)
            + number(comment.count, 2) + comment
    }

    static func zip(_ entries: [Entry], before: [UInt8] = [1, 2, 3], comment: [UInt8] = []) -> [UInt8] {
        let list = directory(entries)
        return before + list + end(count: entries.count, length: list.count, start: before.count, comment: comment)
    }

    static func read(_ bytes: [UInt8], zone: TimeZone = .gmt, most: Int? = nil) throws -> [ZipItem] {
        try ZipDirectory.items(size: Int64(bytes.count), zone: zone, most: most) { start, count in
            guard start >= 0, start <= bytes.count else { return Data() }
            return Data(bytes[Int(start)..<min(Int(start) + count, bytes.count)])
        }
    }
}

@Suite struct ZipDirectoryTests {
    @Test("Names, kinds, sizes, rights and dates of the directory")
    func items() throws {
        var folder = ZipBytes.Entry("f/")
        folder.mode = 0o040755
        var link = ZipBytes.Entry("f/link")
        link.mode = 0o120777
        var dos = ZipBytes.Entry("dos")
        (dos.system, dos.mode, dos.dos) = (0, 0, 0x10)
        var bad = ZipBytes.Entry("bad date")
        bad.day = 0
        let items = try ZipBytes.read(ZipBytes.zip([.init("a.txt"), folder, link, dos, bad], comment: Array("PK hello".utf8)))
        #expect(items.map(\.name) == ["a.txt", "f/", "f/link", "dos", "bad date"])
        #expect(items.map(\.kind) == [.file, .folder, .link, .folder, .file])
        #expect(items[0].size == 5 && items[0].rights == 0o644 && items[1].size == 0 && items[4].modified == nil)
        #expect(try ZipBytes.read(ZipBytes.zip([])).isEmpty)
    }

    @Test("US-37/AC24: a date is the time on the clock of this Mac, also in summer")
    func dates() throws {
        let zone = TimeZone(identifier: "Europe/Amsterdam")!
        let date = try #require(try ZipBytes.read(ZipBytes.zip([.init("a")]), zone: zone)[0].modified)
        // 3 July 2024, 13:05:08 on the clock is 11:05:08 UTC.
        #expect(date.formatted(.iso8601) == "2024-07-03T11:05:08Z")
        #expect(ZipDirectory.clockTime(date, zone: zone).formatted(.iso8601) == "2024-07-03T13:05:08Z")
    }

    @Test("Names in the old code page, and UTF-8 without the sign for it")
    func names() throws {
        var old = ZipBytes.Entry("")
        (old.flags, old.name) = (0, [0x63, 0x61, 0x66, 0x82])
        var mac = ZipBytes.Entry("café")
        mac.flags = 0
        #expect(try ZipBytes.read(ZipBytes.zip([old, mac])).map(\.name) == ["café", "café"])
    }

    @Test("US-37/AC11: one protected item makes the whole zip protected", arguments: [0x1, 0x2000])
    func protected(_ flag: Int) async {
        var entry = ZipBytes.Entry("secret")
        entry.flags = flag
        await expectRefusal(.zipProtected) { try ZipBytes.read(ZipBytes.zip([.init("a"), entry])) }
    }

    @Test("US-37/AC10: whatever is cut off or wrong gives damaged, never a crash")
    func damaged() async throws {
        let good = ZipBytes.zip([.init("a.txt"), .init("b.txt")])
        for length in 0..<good.count { await expectRefusal(.zipDamaged) { try ZipBytes.read(Array(good.prefix(length))) } }
        // Every byte of the directory wrong: another answer or a refusal, but always an answer.
        for place in good.indices {
            for value in [0, 0x7F, 0xFF] as [UInt8] {
                var bytes = good
                bytes[place] = value
                _ = try? ZipBytes.read(bytes)
            }
        }
        let list = ZipBytes.directory([.init("a")])
        await expectRefusal(.zipDamaged) { try ZipBytes.read(list + ZipBytes.end(count: 2, length: list.count, start: 0)) }
        await expectRefusal(.zipDamaged) { try ZipBytes.read(list + ZipBytes.end(count: 1, length: list.count, start: 999)) }
    }

    @Test("A zip of more than 4 GB names its sizes and its directory elsewhere")
    func large() async throws {
        var entry = ZipBytes.Entry("big")
        entry.size = 0xFFFF_FFFF
        entry.extra = ZipBytes.number(1, 2) + ZipBytes.number(8, 2) + ZipBytes.number(5 << 32, 8)
        let list = ZipBytes.directory([entry])
        let record = ZipBytes.number(0x0606_4B50, 4) + ZipBytes.number(44, 8) + ZipBytes.number(0, 12) + ZipBytes.number(1, 8)
            + ZipBytes.number(1, 8) + ZipBytes.number(list.count, 8) + ZipBytes.number(0, 8)
        let locator = ZipBytes.number(0x0706_4B50, 4) + ZipBytes.number(0, 4) + ZipBytes.number(list.count, 8) + ZipBytes.number(1, 4)
        let end = ZipBytes.end(count: 0xFFFF, length: 0xFFFF_FFFF, start: 0xFFFF_FFFF)
        #expect(try ZipBytes.read(list + record + locator + end).map(\.size) == [5 << 32])
        // A number of items that cannot be true is refused before room for so many is taken.
        let many = Array(record[..<24]) + ZipBytes.number(1 << 60, 8) + ZipBytes.number(1 << 60, 8) + Array(record[40...])
        await expectRefusal(.zipDamaged) { try ZipBytes.read(list + many + locator + end) }
    }
}

@Suite struct ZipTreeTests {
    func file(_ number: Int, _ name: String, _ kind: ItemKind = .file, link: String? = nil) -> ZipItem {
        ZipItem(number: number, name: name, kind: kind, size: kind == .file ? 3 : 0, link: link)
    }

    @Test("US-37/AC12: a name that points out of the zip is left out", arguments: ["../out", "/etc/x", "a/../../out", "a/..", "..", "a/b\0c", "//x"])
    func outside(_ name: String) {
        let tree = ZipTree([file(0, "good"), file(1, name)])
        #expect(tree.nodes.count == 2 && tree.refused == [name])
    }

    @Test("Folders without an item of their own, doubles, and what macOS adds")
    func tree() throws {
        let tree = ZipTree([
            file(0, "a/b/c"), file(1, "a/", .folder), file(2, "same"), file(3, "same"), file(4, "Same"), file(5, "__MACOSX/a/._c"),
            file(6, "a/._c"), file(7, "./dot//x"),
        ])
        #expect(tree.nodes[0].children.map { tree.nodes[$0].name } == ["a", "same", "same 2", "Same 3", "dot"])
        let folder = try #require(tree.node(at: ["a"]))
        #expect(tree.nodes[folder].item?.number == 1 && tree.nodes[tree.node(at: ["a", "b"])!].item == nil)
        #expect(tree.node(at: ["a", "b", "c"]) != nil && tree.node(at: ["none"]) == nil && tree.node(at: ["dot", "x"]) != nil)
        #expect(tree.size(of: 0) == 15 && tree.size(of: folder) == 3 && tree.refused.isEmpty)
    }

    @Test("US-37/AC12: a link must stay inside", arguments: [
        ("a", 0, true), ("a/b", 0, true), ("..", 0, false), ("../a", 1, true), ("../../a", 1, false), ("/etc", 5, false),
        ("a/../../b", 3, false), ("", 0, false), ("./a", 0, true), ("a\0", 0, false),
    ])
    func links(_ link: String, _ depth: Int, _ stays: Bool) { #expect(ZipTree.staysInside(link, depth: depth) == stays) }
}

@Suite struct ZipDateTests {
    /// A zip with one item without contents; its place stands in the extra field when `isFar`.
    private func zip(_ name: String, isFar: Bool = false) -> [UInt8] {
        let number = ZipBytes.number, full = Array(name.utf8)
        let local = number(0x0403_4B50, 4) + [UInt8](repeating: 0, count: 22) + number(full.count, 2) + number(0, 2) + full
        let extra = isFar ? number(1, 2) + number(8, 2) + number(3, 8) : []
        let entry = number(0x0201_4B50, 4) + [UInt8](repeating: 0, count: 24) + number(full.count, 2) + number(extra.count, 2)
            + [UInt8](repeating: 0, count: 10) + number(isFar ? 0xFFFF_FFFF : 3, 4) + full + extra
        return [1, 2, 3] + local + entry + ZipBytes.end(count: 1, length: entry.count, start: 3 + local.count)
    }
    private func dated(_ bytes: [UInt8], _ dates: [Date]) throws -> [UInt8] {
        var bytes = bytes
        let old = bytes
        try ZipDirectory.writeDates(dates, size: Int64(bytes.count)) { start, count in
            Data(old[min(Int(start), old.count)..<min(Int(start) + count, old.count)])
        } write: { start, data in bytes.replaceSubrange(Int(start)..<(Int(start) + data.count), with: data) }
        return bytes
    }

    @Test("US-38/AC3: the exact date takes the room behind the name, in the list and before the item", arguments: [false, true])
    func dates(isFar: Bool) throws {
        let bytes = zip("é/a" + ZipDirectory.roomForDate, isFar: isFar)
        let made = try dated(bytes, [Date(timeIntervalSince1970: 1_782_901_020)])
        #expect(made.count == bytes.count)
        #expect(try ZipBytes.read(made).map(\.name) == ["é/a"])
        let field = ZipBytes.number(0x5855, 2) + ZipBytes.number(8, 2) + ZipBytes.number(1_782_901_020, 4) + ZipBytes.number(1_782_901_020, 4)
        #expect(made.indices.count { made[$0...].starts(with: Array("é/a".utf8) + field) } == 2)
        // After 2038 the field says nothing.
        let far = try dated(bytes, [Date(timeIntervalSince1970: 4_000_000_000)])
        #expect(try ZipBytes.read(far).map(\.name) == ["é/a"] && !far.indices.contains { far[$0...].starts(with: ZipBytes.number(0x5855, 2)) })
    }

    @Test("A zip that is not what was written gets no dates")
    func wrong() {
        let bytes = zip("a" + ZipDirectory.roomForDate)
        #expect(throws: WerfError.self) { try dated(bytes, []) }
        #expect(throws: WerfError.self) { try dated(zip("short"), [.now]) }
        for place in [3, 29, 46] {
            var odd = bytes
            odd[place] ^= 0xFF
            if place < 40 { #expect(throws: WerfError.self) { try dated(odd, [.now]) } }
        }
    }
}

@Suite struct ZipRunTests {
    let stage = Stage(keepsJournals: false)

    static func item(_ number: Int, _ name: String, _ kind: ItemKind = .file, size: Int64? = nil, link: String? = nil) -> (item: ZipItem, content: Data) {
        let content = Data("in zip \(name)".utf8)
        return (
            ZipItem(
                number: number, name: name, kind: kind, size: size ?? (kind == .file ? Int64(content.count) : 0),
                modified: Date(timeIntervalSince1970: 1_600_000_000), rights: 0o755, link: link), content
        )
    }

    static func fill(_ stage: Stage) {
        try! stage.fs.addZip(
            path("left/z.zip"),
            [
                item(0, "a.txt"), item(1, "f/", .folder), item(2, "f/b"), item(3, "f/sub/c"), item(4, "../out"),
                item(5, "f/link", .link, link: "b"), item(6, "bad", .link, link: "../../far"),
            ])
        stage.write("right/keep")
    }

    @Test("US-37/AC9, AC12: Unzip makes one folder; what points outside is left out and named; undo takes it away")
    func unzip() async throws {
        Self.fill(stage)
        let before = try stage.snapshot()
        let result = try await stage.run(.extract(nil, of: path("left/z.zip"), to: path("left")))
        #expect(result.succeeded && result.items[0].refused?.map(\.name) == ["../out", "bad"])
        #expect(stage.content("left/z/a.txt") == "in zip a.txt" && stage.content("left/z/f/sub/c") == "in zip f/sub/c")
        #expect(try stage.fs.linkTarget(path("left/z/f/link")) == "b" && !stage.exists("left/z/bad") && !stage.exists("out"))
        #expect(try stage.fs.read(path("left/z/a.txt")).fingerprint.modifiedDate == Date(timeIntervalSince1970: 1_600_000_000))
        #expect(!stage.all.contains { $0.contains(".werf-") })
        try await stage.undo()
        #expect(try stage.snapshot() == before)
        // A second one next to it gets a number.
        stage.write("left/z/there")
        try await stage.run(.extract(nil, of: path("left/z.zip"), to: path("left")))
        #expect(stage.exists("left/z 2/a.txt"))
    }

    @Test("US-37/AC12: the plan already names every item that will be refused, also a link, with the reason")
    func refusedInPlan() throws {
        Self.fill(stage)
        func names(_ items: [ItemPath]?) throws -> [String?] {
            try stage.planner.plan(.extract(items, of: path("left/z.zip"), to: path("right"))).warnings.filter { $0.code == .zipUnsafe }.map(\.name)
        }
        #expect(try names(nil) == ["../out", "bad"] && names([path("bad")]) == ["bad"] && names([path("f")]).isEmpty)
    }

    @Test("US-37/AC18: thousands of items with one name each get a number, and quickly")
    func manyDoubles() {
        let tree = ZipTree((0..<20_000).map { ZipItem(number: $0, name: "same.txt", kind: .file) })
        #expect(tree.nodes[1].name == "same.txt" && tree.nodes[2].name == "same 2.txt" && tree.nodes[20_000].name == "same 20000.txt")
        #expect(Set(tree.nodes.map(\.name)).count == 20_001)
    }

    @Test("US-37/AC5, AC16: items come out with their folders, and a clash waits as for any copy")
    func some() async throws {
        Self.fill(stage)
        stage.write("right/a.txt")
        let request = Request.extract([path("a.txt"), path("f")], of: path("left/z.zip"), to: path("right"))
        let plan = try stage.planner.plan(request)
        #expect(plan.steps.map { $0.clash != nil } == [true, false])
        await expectRefusal(.nameClash) { try await stage.run(plan) }
        try await stage.run(plan, Choices(all: .replace))
        #expect(stage.content("right/a.txt") == "in zip a.txt" && stage.content("right/f/b") == "in zip f/b")
        try await stage.undo()
        #expect(stage.content("right/a.txt") == "content of right/a.txt" && !stage.exists("right/f"))
        await expectRefusal(.gone) { try stage.planner.plan(.extract([path("none")], of: path("left/z.zip"), to: path("right"))) }
    }

    @Test("US-37: a merge of a folder in the zip with one on the disk")
    func merge() async throws {
        Self.fill(stage)
        stage.write("right/f/b", "right/f/own")
        let before = try stage.snapshot()
        let plan = try stage.planner.plan(.extract([path("f")], of: path("left/z.zip"), to: path("right")))
        try await stage.run(plan, Choices(all: .replace, [plan.steps[0].n: .merge]))
        #expect(stage.content("right/f/b") == "in zip f/b" && stage.exists("right/f/own") && stage.exists("right/f/sub/c"))
        try await stage.undo()
        #expect(try stage.snapshot() == before)
    }

    @Test("US-37/AC13: an item larger than the zip says stops the unpacking, and nothing stays")
    func lyingSize() async throws {
        try stage.fs.addZip(path("left/bomb.zip"), [Self.item(0, "a"), Self.item(1, "bomb", size: 2)])
        let before = try stage.snapshot()
        let result = try await stage.run(.extract(nil, of: path("left/bomb.zip"), to: path("right")))
        #expect(result.items[0].state == .failed && result.items[0].reason == .zipUnsafe && result.items[0].refused == [RefusedName("bomb")])
        #expect(try stage.snapshot() == before)
    }

    @Test("US-37/AC14: without room nothing starts, and the size is named")
    func noRoom() async throws {
        Self.fill(stage)
        stage.fs.setFree(10, on: "usb")
        do {
            _ = try stage.planner.plan(.extract(nil, of: path("left/z.zip"), to: path("usb")))
            Issue.record("not refused")
        } catch let error as WerfError { #expect(error.code == .diskFull && error.bytes ?? 0 > 10) }
    }

    @Test("US-37: a zip that changed since the plan, or is no zip")
    func changed() async throws {
        Self.fill(stage)
        let plan = try stage.planner.plan(.extract([path("a.txt")], of: path("left/z.zip"), to: path("right")))
        try stage.fs.addZip(path("left/z.zip"), [Self.item(0, "a.txt")])
        #expect(try await stage.run(plan).items[0].reason == .changedSince)
        #expect(!stage.exists("right/a.txt"))
        await expectRefusal(.zipDamaged) { try stage.planner.plan(.extract(nil, of: path("right/keep"), to: path("right"))) }
        await expectRefusal(.zipDamaged) { try stage.planner.plan(.extract(nil, of: path("right"), to: path("right"))) }
    }

    @Test("US-38/AC1, AC2, AC4, AC8: one item names the zip, several make Archive, and a taken name gets a number")
    func zip() async throws {
        stage.write("left/Report.pdf", "left/f/x", "left/f/.DS_Store", "right/Report.pdf")
        try stage.fs.addLink(path("left/f/link"), to: path("right"))
        let before = try stage.snapshot()
        try await stage.run(Request(.zip, [path("left/Report.pdf")], to: path("left")))
        #expect(stage.exists("left/Report.zip"))
        try await stage.undo()
        #expect(try stage.snapshot() == before)
        for name in ["Archive", "Archive 2"] {
            try await stage.run(Request(.zip, [path("left/Report.pdf"), path("right/Report.pdf"), path("left/f")], to: path("left")))
            #expect(try stage.fs.zipItems(path("left/\(name).zip")).map(\.name) == ["Report.pdf", "Report 2.pdf", "f", "f/link", "f/x"])
        }
        #expect(try stage.fs.zipItems(path("left/Archive.zip")).first { $0.name == "f/link" }?.kind == .link)
    }

    @Test("US-38/AC11, AC13: a source that cannot be read, or that changes, gives no zip")
    func noZip() async throws {
        stage.write("left/f/a", "left/f/b")
        stage.fs.setUnread([path("left/f/b")])
        let before = try stage.snapshot()
        var item = try await stage.run(Request(.zip, [path("left/f")], to: path("left"))).items[0]
        #expect(item.state == .failed && item.reason == .noAccess)
        #expect(try stage.snapshot() == before)
        let busy = Stage(keepsJournals: false) { event, stage in
            if case .call(let call) = event, call.call == .zipWrite { stage.put("left/f/a", "changed meanwhile", 5000) }
        }
        busy.write("left/f/a", "left/f/b")
        item = try await busy.run(Request(.zip, [path("left/f")], to: path("left")), Choices(), .init(trace: true)).items[0]
        #expect(item.state == .failed && item.reason == .changedSince)
        #expect(!busy.all.contains { $0.hasSuffix(".zip") || $0.contains(".werf-") })
    }

    @Test("US-37/AC6, AC9, US-38/AC5: a zip or an unpacked folder that the user changed since stays at an undo")
    func undoKeepsChanges() async throws {
        Self.fill(stage)
        try await stage.run(.extract(nil, of: path("left/z.zip"), to: path("left")))
        stage.put("left/z/f/b", "my own words", 9000)
        stage.write("left/z/mine")
        _ = try? await stage.undo(confirm: true)
        #expect(stage.content("left/z/f/b") == "my own words" && stage.exists("left/z/mine"))
        try await stage.run(Request(.zip, [path("left/z.zip")], to: path("right")))
        stage.put("right/z.zip", "changed by the user", 9000)
        _ = try? await stage.undo(confirm: true)
        #expect(stage.content("right/z.zip") == "changed by the user")
    }

    enum Kind: CaseIterable { case unzip, some, replace, zip }

    @Test("Zip and Unzip that are stopped at every step, and their undo, leave no half item", arguments: Kind.allCases, [false, true])
    func stopEverywhere(_ kind: Kind, undo: Bool) async throws {
        func make() -> Stage {
            let stage = Stage(keepsJournals: false)
            Self.fill(stage)
            stage.write("left/g/x", "left/g/y")
            if kind == .replace { stage.write("right/a.txt", "right/f/old") }
            return stage
        }
        func start(_ stage: Stage, _ options: CallCounter.Options, isOnlyDone: Bool = false) async throws {
            let zip = path("left/z.zip")
            let request: Request = switch kind {
            case .unzip: .extract(nil, of: zip, to: path("right"))
            case .some, .replace: .extract([path("a.txt"), path("f")], of: zip, to: path("right"))
            case .zip: Request(.zip, [path("left/g"), path("left/z.zip")], to: path("right"))
            }
            let choices = kind == .replace ? Choices(all: .replace) : Choices()
            try await stage.run(request, choices, undo ? .init() : options)
            if undo, !isOnlyDone {
                stage.events.withLock { $0 = [] }
                try await stage.undo(confirm: true, options)
            }
        }
        // What an undo starts from is what the run made.
        let first = make()
        if undo { try await start(first, .init(), isOnlyDone: true) }
        let before = try first.snapshot()
        let whole = make()
        try await start(whole, .init(trace: true))
        let after = try whole.snapshot()
        #expect(whole.calls.count > 3)
        var points = (0...whole.calls.count).map { RunPoint(call: $0) }
        points += whole.calls.filter { ($0.bytes ?? 0) > 1 }.map { RunPoint(call: $0.n, bytes: $0.bytes! / 2) }
        for point in points {
            let stage = make()
            await #expect(throws: Stopped.self) { try await start(stage, .init(stopAfter: point, stop: { throw Stopped() })) }
            _ = try await stage.recover()
            #expect(!stage.all.contains { $0.contains(".werf-") }, "\(point.text): \(stage.all)")
            #expect(stage.store.journals().isEmpty)
            let now = try stage.snapshot()
            // Whatever stands there is whole: as before, or as after.
            for (name, content) in now { #expect(before[name] == content || after[name] == content, "\(name) at \(point.text)") }
            for name in before.keys where now[name] == nil && after[name] != nil { Issue.record("\(name) is gone at \(point.text)") }
        }
    }

    @Test("Zip and Unzip as JSON")
    func json() throws {
        let some = try JSONDecoder().decode(Request.self, from: Data(#"{"action":"extract","zip":"z.zip","items":["a"],"to":"x"}"#.utf8))
        #expect(!some.isWholeZip && some.zip == path("z.zip") && some.items == [path("a")])
        let all = try JSONDecoder().decode(Request.self, from: Data(#"{"action":"extract","zip":"z.zip","items":null,"to":"x"}"#.utf8))
        #expect(all.isWholeZip)
    }

    @Test("Claude plans no sync, zip or unzip")
    func notForClaude() async {
        for action in [Request.Action.sync, .zip, .extract] {
            await expectRefusal(.notPermittedAction) { try stage.planner.plan(Request(action, [path("left")], to: path("right"), origin: .session)) }
        }
    }
}
