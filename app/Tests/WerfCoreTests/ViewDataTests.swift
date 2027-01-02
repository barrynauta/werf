import Foundation
import Testing

@testable import WerfCore

private let now = Date(timeIntervalSince1970: 1_766_500_000)

@Suite("What a list shows")
struct BrowsingTests {
    private func item(_ name: String, _ kind: ItemKind = .file, size: Int64? = nil, day: Double = 0) -> FolderEntry {
        let date = now + day * 86400
        return FolderEntry(name: name, kind: kind, size: size, changed: date, created: date, added: date)
    }

    @Test("US-3/AC23: folders stand above the files in every order", arguments: Column.allCases, [true, false])
    func foldersFirst(_ column: Column, _ ascending: Bool) {
        let items = [item("a.txt", size: 9, day: 5), item("B", .folder, size: 1), item("c.txt", size: 1, day: 1), item("D", .folder, day: 9)]
        let names = Listing.sorted(items, by: SortOrder(column, ascending: ascending)).map(\.name)
        #expect(Set(names.prefix(2)) == ["B", "D"])
        let expected: [String]? =
            switch column {
            case .name: ["a.txt", "c.txt"]
            case .size, .changed, .added, .created: ["c.txt", "a.txt"]
            case .kind, .tags, .git, .source, .plugin: nil
            }
        if let expected { #expect(Array(names.suffix(2)) == (ascending ? expected : expected.reversed())) }
    }

    @Test("Names in the order of Finder, and ties by name")
    func names() {
        let names = ["file 10", "file 2", "File 1", "éa", "eb", "file 02"]
        #expect(Listing.sorted(names.map { item($0) }, by: SortOrder()).map(\.name) == ["éa", "eb", "File 1", "file 02", "file 2", "file 10"])
        let same = [item("b", size: 1), item("a", size: 1), item("c")]
        #expect(Listing.sorted(same, by: SortOrder(.size, ascending: false)).map(\.name) == ["a", "b", "c"])
        var app = item("Tool.app", .folder)
        app.isPackage = true
        #expect(!app.standsAbove && Listing.sorted([app, item("b", .folder)], by: SortOrder()).map(\.name) == ["b", "Tool.app"])
        var kinds = [item("1"), item("2")]
        kinds[0].kindName = "Text"
        kinds[1].kindName = "image"
        #expect(Listing.sorted(kinds, by: SortOrder(.kind)).map(\.name) == ["2", "1"])
    }

    @Test("US-12/AC2, AC14: the filter, and hidden files")
    func filter() {
        let items = [item("Invoice.pdf"), item(".inv"), item("De\u{301}ja\u{300} vu.txt"), item("other")]
        #expect(Listing.filtered(items, text: "inv", showsHidden: false).map(\.name) == ["Invoice.pdf"])
        #expect(Listing.filtered(items, text: "INV", showsHidden: true).count == 2)
        #expect(Listing.filtered(items, text: "déjà", showsHidden: false).count == 1)
        #expect(Listing.filtered(items, text: "", showsHidden: false).count == 3)
        #expect(items[1].isHidden && items[0].id == "Invoice.pdf")
    }

    @Test("US-4/AC5: columns give way, the name never")
    func columns() {
        func fit(_ width: Double) -> [Column] { Column.fitting([.kind, .size, .changed], in: width) { $0 == .name ? 150 : 100 } }
        #expect(fit(450) == [.name, .size, .changed, .kind] && fit(449) == [.name, .size, .changed] && fit(250) == [.name, .size] && fit(10) == [.name])
        #expect(SortOrder().clicked(.name) == SortOrder(.name, ascending: false))
    }

    @Test("US-49: a column of a plugin gives way after Kind and before Changed, and keeps its name in the files")
    func pluginColumns() throws {
        let (one, two) = (Column.plugin(PluginPart("a", .column, "x")), Column.plugin(PluginPart("b", .column, "y")))
        func fit(_ width: Double) -> [Column] { Column.fitting([one, .git, .kind, .size, .changed, two], in: width) { _ in 100 } }
        #expect(fit(700) == [.name, .size, .changed, .kind, .git, one, two])
        #expect(fit(500) == [.name, .size, .changed, one, two] && fit(400) == [.name, .size, .changed, one] && fit(300) == [.name, .size, .changed])
        for column in Column.allCases + [one] {
            #expect(Column(rawValue: column.rawValue) == column)
            #expect(try JSONDecoder().decode([Column].self, from: JSONEncoder().encode([column])) == [column])
        }
        for group in Grouping.allCases + [.plugin(PluginPart("a", .column, "x"))] { #expect(Grouping(rawValue: group.rawValue) == group) }
        #expect(Column(rawValue: "plugin:") == nil && Column(rawValue: "other") == nil && Grouping(rawValue: "other") == nil)
    }

    @Test("US-48: an action of a plugin can have a key, and a command keeps its own")
    func pluginKeys() throws {
        let actions = ["plugin:a.x", "plugin:b.y", "plugin:c.z"]
        let key = try #require(Shortcut(text: "cmd+u"))
        let map = KeyMap(changes: ["plugin:a.x": "cmd+u", "plugin:b.y": "cmd+u", "plugin:c.z": "cmd+c"], actions: actions)
        #expect(map[action: "plugin:a.x"] == key && map.action(key) == "plugin:a.x")
        #expect(map[action: "plugin:b.y"] == nil && map[action: "plugin:c.z"] == nil)
        #expect(map.refusal(of: key, for: Command.trash) == .takenBy("plugin:a.x") && map.refusal(of: key, for: "plugin:a.x") == nil)
        #expect(try map.refusal(of: #require(Shortcut(text: "cmd+c")), for: "plugin:a.x") == .taken(.copy))
    }

    @Test("The order of a click on a header")
    func headers() {
        #expect(SortOrder(.size, ascending: false).clicked(.name) == SortOrder())
    }

    @Test("US-3/AC5, AC6: back and forward")
    func history() {
        var tab = FolderHistory(path("a"))
        #expect(tab.goBack() == nil && tab.goForward() == nil)
        tab.open(path("a"))
        tab.open(path("b"))
        tab.open(path("c"))
        #expect(tab.goBack() == path("b") && tab.goBack() == path("a") && tab.back.isEmpty)
        #expect(tab.goForward() == path("b") && tab.forward == [path("c")])
        tab.open(path("d"))
        #expect(tab.forward.isEmpty && tab.back == [path("a"), path("b")])
        tab.replace(path("e"))
        #expect(tab.folder == path("e") && tab.back.count == 2)
        for index in 0..<300 { tab.open(path("n\(index)")) }
        #expect(tab.back.count == FolderHistory.longest)
    }

    @Test("US-3/AC17, AC4: the nearest folder and the parts of the path")
    func folders() {
        let there: Set = [path("a"), path("a/b")]
        #expect(Folders.nearest(to: path("a/b/c/d"), home: path("h"), exists: there.contains) == path("a/b"))
        #expect(Folders.nearest(to: path("x/y"), home: path("h"), exists: there.contains) == path("h"))
        #expect(Folders.parts(of: path("Volumes/S/a/b"), mount: path("Volumes/S")) == [path("Volumes/S"), path("Volumes/S/a"), path("Volumes/S/a/b")])
        #expect(Folders.parts(of: path("a"), mount: path("Volumes/S")) == [.root, path("a")])
        #expect(ItemPath(absolute: "/a/b") == path("a/b") && ItemPath(absolute: "a") == nil && ItemPath(absolute: "/")?.absolute == "/")
        #expect(ItemPath(absolute: "/a/../b") == nil)
    }
}

@Suite("Finding files")
struct SearchTests {
    @Test("WRF-R71: what the typed text means")
    func input() {
        #expect(BarInput("") == .empty && BarInput("a >b") == .filter("a >b") && BarInput("/a b") == .folder("/a b"))
        #expect(BarInput(">  new fold ") == .command("new fold"))
        #expect(WordMatch.matches("fold new", "New Folder") && !WordMatch.matches("new x", "New Folder"))
    }

    @Test("US-2/AC10: a text never becomes a part of the query")
    func escaping() {
        let search = FileSearch(words: #"x" || kMDItemFSName == "*"#, folder: nil)
        let query = search.query(now: now, timeZone: .gmt)
        #expect(query.contains(#"kMDItemTextContent == "x\"*"cdw"#) && query.contains(#""*\"\**"cd"#))
        #expect(FileSearch.escaped(#"a\b'c?"#) == #"a\\b\'c\?"#)
    }

    @Test("US-2/AC3: kind and date")
    func limits() {
        var search = FileSearch(words: "a", folder: path("f"))
        #expect(!search.query(now: now, timeZone: .gmt).contains("&&"))
        search.kind = .document
        search.age = .week
        let query = search.query(now: now, timeZone: .gmt)
        #expect(query.contains("public.spreadsheet") && query.contains("2025-12-16T14:26:40Z"))
        #expect(FileSearch.Kind.allCases.filter { $0.types.isEmpty } == [.any])
        #expect(FileSearch.Kind.pdf.textKey == "one.kind.pdf" && FileSearch.Age.year.textKey == "one.date.year")
        let starts = FileSearch.Age.allCases.map { $0.start(now: now, timeZone: .gmt) }
        #expect(starts[0] == nil && starts[1] == (try? Date("2025-12-23T00:00:00Z", strategy: .iso8601)))
        #expect(starts[3] == now - 30 * 86400 && starts[4] == (try? Date("2024-12-23T14:26:40Z", strategy: .iso8601)))
        #expect(Hit(path: path("a"), isOnlineOnly: false, isInName: true).id == path("a"))
    }
}

@Suite("Recent moves and the log")
struct RecordsTests {
    @Test("US-9/AC7: one line per action")
    func groups() async throws {
        let stage = Stage()
        stage.write("left/a", "left/b", "left/c")
        try await stage.run(Request(.move, [path("left/a"), path("left/b")], to: path("right")))
        stage.clock.pass(60)
        try await stage.run(Request(.copy, [path("left/c")], to: path("right")))
        let entries = try stage.moves.list()
        let groups = MoveGroup.groups(entries)
        #expect(groups.map(\.entries.count) == [1, 2] && groups.map(\.kind) == [.copy, .move])
        #expect(groups[0].time > groups[1].time && groups[0].id == groups[0].run)
        #expect(MoveGroup.groups(entries, filter: "B").map(\.entries.count) == [1])
        #expect(MoveGroup.groups(entries, filter: "zz").isEmpty)
    }

    @Test("US-14/AC10: a line of the log has kinds and numbers, no names")
    func log() async throws {
        let stage = Stage()
        stage.write("left/zebra", "left/quokka")
        let plan = try stage.planner.plan(Request(.move, [path("left/zebra"), path("left/quokka")], to: path("right")))
        try stage.fs.delete(path("left/quokka"))
        let result = try await stage.run(plan)
        let lines = LogLine.lines(result, kind: "move", time: now)
        #expect(lines.map(\.result) == [.done, .skipped] && lines.map(\.count) == [1, 1] && lines[1].code != nil, "\(lines)")
        let text = String(decoding: try WerfJSON.encode(lines), as: UTF8.self)
        #expect(!text.contains("zebra") && text.contains(#""kind":"move""#))
        var odd = result
        odd.items[0].state = .cancelled
        odd.items[1].state = .skipped
        #expect(LogLine.lines(odd, kind: "move", time: now).map(\.result) == [.cancelled, .skipped])
        odd.items[0].state = .pending
        #expect(LogLine.lines(odd, kind: "move", time: now).count == 1)
    }
}

@Suite("Ghost files and their choices")
struct GhostPlanTests {
    let stage = Stage()

    private func ghosts(_ request: Request) throws -> GhostPlan { GhostPlan(try stage.planner.plan(request)) }

    @Test("US-6/AC8, AC10, AC11: every clash needs a choice, one by one or for all")
    func choices() throws {
        stage.write("left/a", "left/b", "left/c", "right/a", "right/b")
        var plan = try ghosts(Request(.copy, [path("left/a"), path("left/b"), path("left/c")], to: path("right")))
        #expect(plan.folder == path("right") && !plan.isMove && !plan.goesToTrash && !plan.isComplete)
        #expect(plan.rows.map(\.state) == [.clash, .clash, .new] && plan.waiting.count == 2 && plan.currentNumber == 1)
        #expect(plan.offers == [.replace, .skip, .keepBoth] && plan.name(of: plan.currentClash!) == "a")
        plan.choose(.merge)
        #expect(plan.waiting.count == 2)
        plan.choose(.keepBoth)
        #expect(plan.currentNumber == 2 && plan.rows[0].state == .keepBoth)
        plan.choose(.skip)
        #expect(plan.isComplete && plan.counts == .init(going: 2, replaces: 0, skipped: 1, changed: 0))
        plan.go(-9)
        #expect(plan.currentNumber == 1)
        plan.go(9)
        #expect(plan.currentNumber == 2)
        plan.isForAll = true
        plan.choose(.replace)
        #expect(plan.counts.replaces == 2 && plan.choices.byStep.values.allSatisfy { $0 == .replace })
        plan.choose(.skip, for: plan.clashes[0].n)
        #expect(plan.rows.map(\.state) == [.skipped, .replaces, .new] && plan.isForAll)
        plan.choose(.merge, for: plan.clashes[0].n)
        plan.select(plan.clashes[0].n)
        plan.select(99)
        #expect(plan.currentNumber == 1 && plan.rows[0].state == .skipped && plan.rows[0].id == plan.clashes[0].n)
        #expect(plan.replaceNote == nil)
    }

    @Test("US-6/AC12, AC15: what is inside a folder counts when the folder merges")
    func merging() throws {
        stage.write("left/f/x", "left/f/new", "left/f/in/y", "right/f/x", "right/f/in/y")
        var plan = try ghosts(Request(.move, [path("left/f")], to: path("right")))
        #expect(plan.isMove && plan.clashes.count == 1 && plan.leaving == [path("left/f")])
        plan.choose(.merge)
        #expect(plan.clashes.map(plan.name) == ["f", "f/in/y", "f/x"] && plan.waiting.count == 2)
        plan.isForAll = true
        plan.choose(.skip)
        // For all means the folder too; it is chosen again for itself.
        plan.choose(.merge, for: plan.plan.steps[0].n)
        #expect(plan.isComplete && plan.rows.map(\.state) == [.merge])
        plan.choose(.skip, for: plan.plan.steps[0].n)
        #expect(plan.clashes.count == 1 && plan.leaving.isEmpty && plan.counts.going == 0)
    }

    @Test("US-6/AC16: an item that changed is skipped")
    func changed() throws {
        stage.write("left/a", "left/b", "right/a")
        var plan = try ghosts(Request(.move, [path("left/a"), path("left/b")], to: path("right")))
        plan.changed = [1]
        #expect(plan.rows.map(\.state) == [.changed, .new] && plan.isComplete && !plan.allChanged)
        #expect(plan.choices.byStep == [1: .skip] && plan.counts.changed == 1 && plan.counts.going == 1)
        plan.changed = [1, 2]
        #expect(plan.allChanged && plan.currentClash == nil && plan.offers.isEmpty)
        plan.go(1)
        #expect(plan.currentNumber == 1)
    }

    @Test("US-6/AC13, AC28, AC29: why replacing is not there, or a warning")
    func notes() throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/a", "left/f/x", "usb/a", "usb/f/y", "left/d/d/x")
        var file = GhostPlan(try stage.planner.plan(Request(.copy, [path("left/a")], to: path("usb"))))
        #expect(file.replaceNote == nil)
        file.choose(.replace)
        #expect(file.replaceNote == Message("ghost.noTrash", ["disk": "usb"]))
        let folder = GhostPlan(try stage.planner.plan(Request(.copy, [path("left/f")], to: path("usb"))))
        #expect(folder.replaceNote == Message("ghost.folderNoTrash", ["disk": "usb"]) && !folder.offers.contains(.replace))
        let inner = GhostPlan(try stage.planner.plan(Request(.move, [path("left/d/d")], to: path("left"))))
        #expect(inner.replaceNote == Message("ghost.sourceInside", ["name": "d"]))
        let states: [GhostPlan.State] = [.new, .clash, .replaces, .skipped, .keepBoth, .merge, .changed]
        #expect(Set(states.map(\.textKey)).count == 7)
    }
}

@Suite("What the app adds to the queue")
struct AppQueueTests {
    @Test("US-10/AC7, AC11: items of another application")
    func delivery() async throws {
        let stage = Stage()
        let arrived = try await stage.queue.receive(["../../up.txt"], from: "Mail", into: path("right"), by: UserGesture()) { folder in
            try stage.fs.write(folder.appending("up.txt"), Data("up".utf8))
        }
        #expect(arrived.items.map(\.name) == ["up.txt"] && arrived.folder.parent == path("right"))
        try await stage.run(Request(.move, arrived.items, to: path("right")))
        try await stage.queue.end(arrived)
        #expect(stage.content("right/up.txt") == "up" && stage.all == ["left", "right", "right/up.txt", "usb"])
        #expect(try !stage.store.journals().contains(arrived.run))
        // Nothing arrives, or the other application breaks.
        await expectRefusal(.nothingReceived) {
            try await stage.queue.receive(["a"], from: "Mail", into: path("right"), by: UserGesture()) { _ in }
        }
        await expectRefusal(.nothingReceived) {
            try await stage.queue.receive(["a"], from: "Mail", into: path("right"), by: UserGesture()) { _ in throw Stopped() }
        }
        #expect(stage.all == ["left", "right", "right/up.txt", "usb"])
        await stage.queue.cancelAll()
        await expectRefusal(.cancelled, .quitting) {
            try await stage.queue.receive(["a"], from: "Mail", into: path("right"), by: UserGesture()) { _ in }
        }
        await stage.queue.reopen()
        stage.write("left/z")
        #expect(try await stage.run(Request(.copy, [path("left/z")], to: path("right"))).items[0].state == .done)
    }

    @Test("A crash while another application delivers: the next start cleans up and says so")
    func deliveryCrash() async throws {
        let stage = Stage()
        let arrived = try await stage.queue.receive(["a.pdf", "b.pdf"], from: "Mail", into: path("right"), by: UserGesture()) { folder in
            try stage.fs.write(folder.appending("a.pdf"), Data())
        }
        #expect(arrived.items.count == 1)
        let results = try await stage.recover()
        #expect(stage.all == ["left", "right", "usb"])
        #expect(results.count == 1 && results[0].items.allSatisfy { $0.reason == .nothingReceived })
        #expect(try await stage.recover().isEmpty)
    }

    @Test("US-11: Delete Now does not stand before the runs that can be undone")
    func forget() async throws {
        let stage = Stage()
        stage.write("left/a", "left/b")
        try await stage.run(Request(.move, [path("left/a")], to: path("right")))
        #expect(try await stage.queue.nextUndo()?.plan.steps.count == 1)
        let gone = try await stage.run(Request(.deleteNow, [path("left/b")], confirm: true))
        if let run = gone.run { await stage.queue.forgetUndo(run) }
        #expect(await stage.queue.undoRun != gone.run)
        try await stage.undo()
        #expect(stage.exists("left/a"))
        #expect(try await stage.queue.nextUndo() == nil)
    }

    @Test("6.13: the disks that a run uses")
    func uses() async throws {
        let stage = Stage(usbFree: 5)
        stage.write("left/a")
        let plan = try stage.planner.plan(Request(.copy, [path("left/a")], to: path("usb")))
        #expect(await !stage.queue.uses(path("usb")))
        let task = try await stage.queue.run(plan, Choices(), by: UserGesture())
        while await !stage.isWaitingForSpace() { try await Task.sleep(for: .milliseconds(5)) }
        #expect(await stage.queue.uses(path("usb")))
        await stage.queue.use(Settings())
        await stage.queue.cancelAll()
        let end = try await task.value.items[0]
        #expect(end.state == .failed && end.reason == .diskFull)
        #expect(await !stage.queue.uses(path("usb")))
    }

    @Test("US-6/AC21: an online only file that cannot come")
    func downloads() async throws {
        let stage = Stage()
        stage.write("left/far", "left/near")
        stage.fs.setOnlineOnly(path("left/far"), comes: false)
        let result = try await stage.run(Request(.move, [path("left/far"), path("left/near")], to: path("usb")))
        #expect(result.items.map(\.state) == [.failed, .done] && result.items[0].reason == .downloadFailed)
        #expect(stage.exists("left/far") && stage.fs.isOnlineOnly(path("left/far")) && !stage.exists("usb/far"))
        stage.fs.setOnlineOnly(path("left/far"), comes: true)
        #expect(try await stage.run(Request(.move, [path("left/far")], to: path("usb"))).items[0].state == .done)
        #expect(stage.content("usb/far") == "content of left/far")
    }
}

/// Tests that a sample of small faults asked for (WRF-R57).
@Suite("Small things that a fault could hide in")
struct SharpTests {
    @Test func ghostSelect() throws {
        let stage = Stage()
        stage.write("left/a", "left/b", "left/c", "left/n", "right/a", "right/b", "right/c")
        var plan = GhostPlan(try stage.planner.plan(Request(.copy, ["a", "b", "c", "n"].map { path("left/\($0)") }, to: path("right"))))
        #expect(plan.current == 1)
        plan.select(3)
        #expect(plan.current == 3 && plan.currentNumber == 3)
        plan.select(4)
        #expect(plan.current == 3)
        plan.go(-1)
        #expect(plan.current == 2)
        // On from here to the next one without a choice, and then from the start.
        plan.choose(.skip)
        #expect(plan.current == 3)
        plan.choose(.skip)
        #expect(plan.current == 1)
    }

    @Test func startValues() throws {
        var folders = DataDocument(.folders)
        folders.set(DataEntry(id: "/a", ["sort": .string("size")]), now: now)
        #expect(FolderMemory(folders, path("a")).order == SortOrder(.size, ascending: true))
        #expect(!folders.exists)
        let store = MemoryUserStore()
        let data = UserData(store: store, clock: FakeClock())
        #expect(!data[.places].exists)
        data.change(.places) { _ = $0.add(SavedFolder(name: "a", folder: path("a")), at: nil, now: $1) }
        #expect(data[.places].exists)
        let again = UserData(store: store, clock: FakeClock())
        _ = again.readAll()
        #expect(again[.places].exists && !again[.settings].exists)
        let line = String(decoding: try WerfJSON.encode(LogLine(time: now, kind: "copy", result: .done, count: 7, ms: 9)), as: UTF8.self)
        #expect(line == #"{"code":null,"count":7,"kind":"copy","ms":9,"result":"done","time":"2025-12-23T14:26:40Z"}"#)
    }

    @Test("The filter of recent moves looks at the old and the new name")
    func movesFilter() async throws {
        let stage = Stage()
        stage.write("left/zebra")
        try await stage.run(Request(.rename, [path("left/zebra")], name: "quokka"))
        let entries = try stage.moves.list()
        #expect(["zebra", "quokka", ""].map { MoveGroup.groups(entries, filter: $0).count } == [1, 1, 1])
    }

    @Test("An undo with nothing left to do goes away, and the one before it is next")
    func emptyUndo() async throws {
        let stage = Stage()
        stage.write("left/a", "left/b")
        try await stage.run(Request(.move, [path("left/a")], to: path("right")))
        try await stage.run(Request(.deleteNow, [path("left/b")], confirm: true))
        if try await stage.queue.nextUndo()?.plan.steps.isEmpty == true {
            await expectRefusal(.undoImpossible) { try await stage.undo() }
        }
        try await stage.undo()
        #expect(stage.exists("left/a"))
    }

    @Test("A cancel during a pause stops at once, and nothing says that it runs")
    func cancelInPause() async throws {
        let stage = Stage()
        stage.write("left/a", "left/b", "left/c")
        let plan = try stage.planner.plan(Request(.copy, [path("left/a"), path("left/b"), path("left/c")], to: path("usb")))
        let task = try await stage.queue.run(plan, Choices(), by: UserGesture(), .init(pauseAt: RunPoint(call: 1)))
        while await !stage.queue.isBeforeHold, await stage.queue.isBusy() { await Task.yield() }
        while await stage.queue.isBusy() { await Task.yield() }
        _ = await stage.queue.pause()
        _ = await stage.queue.cancel()
        let result = try await task.value
        #expect(result.items.allSatisfy { $0.state == .cancelled })
        #expect(stage.all == ["left", "left/a", "left/b", "left/c", "right", "usb"])
        #expect(!(await stage.queue.isBusy()))
    }

    @Test("A folder on another disk is cancelled in the middle")
    func cancelInFolder() async throws {
        let stage = Stage(onEvent: { event, stage in
            if case .call(let call) = event, call.path.name == "2" { Task { _ = await stage.queue.cancel() } }
        })
        for index in 0..<200 { stage.write("left/f/\(index)") }
        let result = try await stage.run(Request(.move, [path("left/f")], to: path("usb")))
        #expect(result.items[0].state == .cancelled || result.items[0].state == .done)
        #expect((0..<200).allSatisfy { stage.exists("left/f/\($0)") || stage.exists("usb/f/\($0)") })
    }

    @Test("US-6/AC16: which items changed while the ghost files are open")
    func changedSteps() throws {
        let stage = Stage()
        stage.write("left/a", "left/b", "left/c", "left/d", "right/a")
        let planner = stage.planner
        let plan = try planner.plan(Request(.copy, ["a", "b", "c", "d"].map { path("left/\($0)") }, to: path("right")))
        #expect(planner.changedSteps(plan).isEmpty)
        try stage.fs.write(path("left/b"), Data("other".utf8))
        try stage.fs.delete(path("left/c"))
        #expect(planner.changedSteps(plan) == [2, 3])
        // The one in the target changed, or came.
        try stage.fs.write(path("right/a"), Data("other".utf8))
        stage.write("right/d")
        #expect(planner.changedSteps(plan) == [1, 2, 3, 4])
        // A name in other capitals meets the item itself, and that is no change.
        let rename = try planner.plan(Request(.rename, [path("left/a")], name: "A"))
        #expect(planner.changedSteps(rename).isEmpty)
    }

    @Test func hiddenSecondPane() {
        var window = WindowState(left: path("a"), right: path("b"))
        #expect(window.showsSidebar && window.showsPlaces && window.showsSecondPane && !window.showsHidden)
        window.showsSecondPane = false
        window.showsPlaces = false
        var document = DataDocument(.window)
        window.write(to: &document, now: now)
        var again = WindowState(left: path("a"), right: path("b"))
        again.read(document)
        #expect(!again.showsSecondPane && !again.showsPlaces && again.showsSidebar)
    }
}

@Suite("O1: the folders that macOS asks about")
struct AskedFoldersTests {
    let home = ItemPath(absolute: "/Users/sam")!
    func at(_ text: String) -> ItemPath { ItemPath(absolute: text)! }
    var asked: AskedFolders {
        AskedFolders(isAsking: true, home: home, mounts: [at("/private/var/usb")], clouds: [at("/Users/sam/Proton")])
    }

    @Test("US-61/AC3, AC4: what is known again at the next start")
    func remembered() throws {
        var first = asked
        for place in ["/Users/sam/Downloads/a", "/Volumes/usb/x", "/private/var/usb", "/Users/sam/Proton", "/Users/sam/mine"] { _ = first.open(at(place)) }
        // Not another disk: one with the same name can come later.
        let kept = first.remembered(home: home)
        #expect(kept == [at("/users/sam/downloads"), at("/users/sam/proton")])
        let text = try WerfJSON.encode(kept)
        var next = AskedFolders(isAsking: true, home: home, mounts: [], clouds: [at("/Users/sam/Proton")], opened: Set(try WerfJSON.decode([ItemPath].self, from: text)))
        #expect(next.mayTouch(at("/Users/sam/Downloads/b")) && !next.mayTouch(at("/Users/sam/Documents")) && !next.mayTouch(at("/Volumes/usb")))
        #expect(next.close(at("/Users/sam/Downloads/b")) && !next.close(at("/Users/sam/Downloads")) && !next.close(at("/Users/sam/mine")))
        #expect(!next.mayTouch(at("/Users/sam/Downloads")))
    }

    @Test("Before the user opened one", arguments: [
        ("/", true), ("/Users/sam", true), ("/Users/sam/mine", true), ("/Users/sam/Documents2", true), ("/Applications", true), ("/Volumes", true),
        ("/Users/sam/Documents", false), ("/users/SAM/documents/x", false), ("/Users/sam/Downloads/a/b", false), ("/Users/sam/Library", false),
        ("/Users/sam/Library/Mobile Documents/com~apple~CloudDocs", false), ("/Users/sam/Proton/x", false), ("/Volumes/usb", false),
        ("/var/usb/x", false), ("/private/var/usb", false), ("/var/other", true),
        // The media libraries (run 6): their folders may open, but for Music, and the libraries may not.
        ("/Users/sam/Music", false), ("/Users/sam/Movies", true), ("/Users/sam/Movies/TV/Media", false), ("/Users/sam/Movies/a.mov", true),
        ("/Users/sam/Pictures", true), ("/Users/sam/Pictures/a.jpg", true), ("/Users/sam/Pictures/Mine.photoslibrary/database", false),
        ("/Users/sam/old/Songs.MusicLibrary", false),
    ])
    func touch(_ place: String, _ may: Bool) {
        #expect(asked.mayTouch(at(place)) == may)
        #expect(AskedFolders(isAsking: false, home: home, mounts: [], clouds: []).mayTouch(at(place)))
    }

    @Test("The folder itself, for the icon of a link to it", arguments: [
        ("/Users/sam/Library/CloudStorage/Dropbox", true), ("/users/SAM/documents", true), ("/Users/sam/Documents/x", false),
        ("/Users/sam", false), ("/Volumes/usb", true), ("/Users/sam/mine", false),
    ])
    func itself(_ place: String, _ isIt: Bool) { #expect(asked.isAsked(at(place)) == isIt) }

    @Test("Opening one opens nothing else")
    func opening() {
        var asked = asked
        let isNew = ["Documents/work", "Documents", "", "Library", "Library/CloudStorage/Box/x"].map { asked.open(at("/Users/sam/\($0)")) }
        #expect(isNew == [true, false, false, true, true] && asked.openedFolders.count == 3)
        let may = ["Documents/other", "Desktop", "Library/Mail", "Library/CloudStorage/Box", "Library/CloudStorage/Drive"].map {
            asked.mayTouch(at("/Users/sam/\($0)"))
        }
        #expect(may == [true, false, true, true, false])
    }

    @Test("A size reads all that is in a folder, so a folder above an asked one is not counted")
    func sizes() {
        var asked = asked
        for place in ["/", "/Users", "/Users/sam", "/Users/sam/Library", "/Users/sam/Documents", "/Volumes", "/private/var",
                      "/Users/sam/Music", "/Users/sam/Movies", "/Users/sam/Pictures"] {
            #expect(!asked.mayReadAll(of: at(place)), "\(place)")
        }
        #expect(asked.mayReadAll(of: at("/Users/sam/mine")) && asked.mayReadAll(of: at("/Applications")))
        #expect(asked.mayReadAll(of: at("/Users/sam/Pictures/Holiday")))
        _ = asked.open(at("/Users/sam/Documents"))
        _ = asked.open(at("/Users/sam/Library"))
        #expect(asked.mayReadAll(of: at("/Users/sam/Documents/work")) && !asked.mayReadAll(of: at("/Users/sam/Library/Containers")))
        #expect(AskedFolders(isAsking: false, home: home, mounts: [], clouds: []).mayReadAll(of: .root))
    }
}

@Suite("The files of all subfolders in one list")
struct FlatListTests {
    private let top = ItemPath.root.appending("Top")

    /// The folders by their path; a name that ends in `/` is a folder.
    private func browse(_ folders: [String: [String]]) -> (ItemPath) throws -> [FolderEntry] {
        { folder in
            guard let names = folders[folder.text] else { throw WerfError(.noAccess, path: folder) }
            return names.map { name in
                var entry = FolderEntry(name: name.hasSuffix("/") ? String(name.dropLast()) : name, kind: name.hasSuffix("/") ? .folder : .file)
                entry.isPackage = name.hasSuffix(".app/")
                return entry
            }
        }
    }

    @Test("US-63/AC1, AC2: every file once, the nearest first, and files with one name stay two items")
    func all() throws {
        let list = try FlatList(
            top, showsHidden: false, browse: browse(["Top": ["a.txt", "B/", "Tool.app/"], "Top/B": ["a.txt", "C/"], "Top/B/C": ["c.txt"]]))
        #expect(list.entries.map(\.id) == ["Top/a.txt", "Top/Tool.app", "Top/B/a.txt", "Top/B/C/c.txt"])
        #expect(!list.isCut && list.unread == 0)
        #expect(list.entries.map { FlatList.words($0.place!, in: top) } == [nil, nil, "B", "B / C"])
    }

    @Test("US-63/AC6, AC7: a folder that cannot be read, may not be read or is only online is counted, and the rest is there")
    func unread() throws {
        let read = browse(["Top": ["Closed/", "Asked/", "Cloud/", "D/"], "Top/Asked": ["x"], "Top/Cloud": ["y"], "Top/D": ["d.txt"]])
        let list = try FlatList(top, showsHidden: false, mayRead: { $0.name != "Asked" }) { folder in
            try read(folder).map { entry in
                var entry = entry
                entry.hasOnlineList = entry.name == "Cloud"
                return entry
            }
        }
        #expect(list.entries.map(\.name) == ["d.txt"] && list.unread == 3)
        #expect(throws: WerfError.self) { try FlatList(top, showsHidden: false, browse: browse([:])) }
    }

    @Test("US-63/AC5: hidden folders only when hidden files are shown")
    func hidden() throws {
        let read = browse(["Top": [".git/", ".env", "a"], "Top/.git": ["config"]])
        #expect(try FlatList(top, showsHidden: false, browse: read).entries.map(\.name) == [".env", "a"])
        #expect(try FlatList(top, showsHidden: true, browse: read).entries.map(\.name) == [".env", "a", "config"])
    }

    @Test("US-63/AC8: the list stops at its limit and says so")
    func limit() throws {
        let read = browse(["Top": ["a", "b", "C/"], "Top/C": ["c"]])
        #expect(try FlatList(top, most: 3, showsHidden: false, browse: read).isCut == false)
        let cut = try FlatList(top, most: 2, showsHidden: false, browse: read)
        #expect(cut.isCut && cut.entries.map(\.name) == ["a", "b"])
    }

    @Test("A link is not followed, so a circle of folders ends")
    func links() throws {
        let list = try FlatList(top, showsHidden: false) { folder in
            #expect(folder == top)
            return [FolderEntry(name: "back", kind: .link)]
        }
        #expect(list.entries.map(\.name) == ["back"])
    }
}

@Suite("Small comforts of the list")
struct ListComfortTests {
    private func item(_ name: String, kind: String = "", source: String? = nil) -> FolderEntry {
        var entry = FolderEntry(name: name, kind: .file)
        (entry.kindName, entry.source) = (kind, source)
        return entry
    }

    @Test("US-65/AC1, AC2, AC3: a long name takes the room of others in order, and never more than there is")
    func squeeze() {
        func widths(_ lack: Double) -> [Column: Double] {
            Column.squeezed([.kind: 110, .changed: 132, .size: 74], by: lack, order: [.tags, .kind, .changed]) { $0 == .kind ? 70 : 100 }
        }
        #expect(widths(-10) == [.kind: 110, .changed: 132, .size: 74])
        #expect(widths(30) == [.kind: 80, .changed: 132, .size: 74])
        #expect(widths(50) == [.kind: 70, .changed: 122, .size: 74])
        #expect(widths(900) == [.kind: 70, .changed: 100, .size: 74])
    }

    @Test("US-66/AC1, AC2: the same kind, all folders as one, and two kinds when two are selected")
    func sameKind() {
        let rows = [item("a", kind: "PDF"), item("b", kind: "PDF"), item("c", kind: "Text"), FolderEntry(name: "D", kind: .folder), FolderEntry(name: "E", kind: .folder)]
        #expect(Listing.sameKind(rows, as: ["a"]) == ["a", "b"])
        #expect(Listing.sameKind(rows, as: ["D"]) == ["D", "E"])
        #expect(Listing.sameKind(rows, as: ["a", "c"]) == ["a", "b", "c"] && Listing.sameKind(rows, as: []).isEmpty)
    }

    @Test(
        "US-67/AC1, AC2: one word for where a file came from",
        arguments: [
            (["https://cdn.store.net/x.pdf", "https://www.Amazon.com/orders"], "amazon.com"), (["https://example.org/a.zip"], "example.org"),
            (["https://example.org/a.zip", ""], "example.org"), (["Ada <ada@example.org>", "Hello", "message://x"], "ada@example.org"),
            (["file:///etc/passwd"], nil), (["nonsense"], nil), ([], nil),
        ] as [([String], String?)])
    func site(_ noted: [String], _ expected: String?) { #expect(DownloadSite.name(noted) == expected) }

    @Test("US-67/AC3, AC4: the filter finds the site, and the groups go by it")
    func sources() {
        let items = [item("Invoice 1.pdf", source: "amazon.com"), item("Invoice 2.pdf", source: "bol.com"), item("amazon notes.txt")]
        func names(_ text: String) -> [String] { Listing.filtered(items, text: text, showsHidden: false).map(\.name) }
        #expect(names("invoice amazon") == ["Invoice 1.pdf"])
        #expect(names("amazon") == ["Invoice 1.pdf", "amazon notes.txt"] && names("invoice") == ["Invoice 1.pdf", "Invoice 2.pdf"])
        #expect(names("invoice ebay").isEmpty)
        let groups = Groups.make(items, by: .source, order: SortOrder(), now: now, Texts([:])).groups
        #expect(groups.map(\.rows.count) == [1, 1, 1] && groups.prefix(2).map(\.title) == ["amazon.com", "bol.com"])
    }
}
