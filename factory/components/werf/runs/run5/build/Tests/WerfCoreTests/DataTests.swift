import Foundation
import Synchronization
import Testing

@testable import WerfCore

private let now = Date(timeIntervalSince1970: 1_766_500_000)
private let early = "2025-01-01T00:00:00Z"

private func file(_ kind: DataFiles.Kind, _ entries: String, version: Int = 1, more: String = "") -> Data {
    Data(#"{"format":"werf.\#(kind)","version":\#(version)\#(more),"entries":[\#(entries)]}"#.utf8)
}

private func entry(_ id: String, _ value: String, changed: String = early) -> String {
    #"{"id":"\#(id)","changed":"\#(changed)","value":\#(value)}"#
}

/// A data folder in which the data files can be written, but no other name.
private final class OneNameFails: UserDataStore {
    let files: MemoryUserStore
    let fails = Mutex(false)
    let unreadable = Mutex(false)

    init(files: MemoryUserStore) { self.files = files }

    func load(_ file: String) throws -> Data? {
        if unreadable.withLock({ $0 }) { throw WerfError(.noAccess) }
        return files.load(file)
    }
    func save(_ file: String, _ data: Data) throws {
        if fails.withLock({ $0 }), !DataFiles.Kind.allCases.contains(where: { "\($0).json" == file }) {
            throw WerfError(.diskFull)
        }
        try files.save(file, data)
    }
    func setAside(_ file: String, as name: String) throws {
        if fails.withLock({ $0 }) { throw WerfError(.noAccess) }
        try files.setAside(file, as: name)
    }
    func names() -> [String] { files.names() }
}

@Suite("The user's data: reading, merging and saving")
struct UserDataTests {
    let store = MemoryUserStore()
    let clock = FakeClock()
    var data: UserData { UserData(store: store, clock: clock) }

    @Test("A change is saved with its time, and read back")
    func roundTrip() throws {
        let data = data
        #expect(data.readAll().isEmpty)
        #expect(data.change(.settings) { $0.set(DataEntry(id: "ghostItems", ["value": .int(3)]), now: $1) }.isEmpty)
        let saved = try #require(store.load("settings.json"))
        let again = self.data
        #expect(again.read(.settings).isEmpty)
        #expect(Preferences(again[.settings]).ghostItems == 3)
        #expect(again[.settings]["ghostItems"]?["changed"]?.text == clock.now.formatted(.iso8601))
        // The same value again writes nothing.
        clock.pass(60)
        data.change(.settings) { $0.set(DataEntry(id: "ghostItems", ["value": .int(3)]), now: $1) }
        #expect(store.load("settings.json") == saved)
    }

    @Test("NAT-16: what this version does not know is written back")
    func keepsUnknown() throws {
        try store.save("settings.json", file(.settings, entry("later", #"{"deep":[1,2.5,null,true,"x"]}"#), more: #","extra":"kept""#))
        let data = data
        _ = data.readAll()
        data.change(.settings) { $0.set(DataEntry(id: "notify", ["value": .bool(false)]), now: $1) }
        let text = String(decoding: try #require(store.load("settings.json")), as: UTF8.self)
        #expect(text.contains(#""extra":"kept""#) && text.contains(#""deep":[1,2.5,null,true,"x"]"#))
        #expect(!Preferences(data[.settings]).notify)
    }

    @Test("US-14/AC14: a change that waits and a change from outside are both kept")
    func mergesById() throws {
        try store.save("places.json", file(.places, entry("a", "1") + "," + entry("b", "1")))
        let data = data
        _ = data.readAll()
        data.isHeld = { _ in true }
        data.change(.places) {
            $0.set(DataEntry(id: "mine", ["value": .int(1)]), now: $1)
            $0.remove("b")
        }
        #expect(data[.places].hasChanges)
        try store.save("places.json", file(.places, entry("a", "2") + "," + entry("b", "1") + "," + entry("c", "1")))
        data.isHeld = { _ in false }
        #expect(data.save(.places).isEmpty)
        #expect(data[.places].entries.map(\.id) == ["a", "c", "mine"])
        #expect(data[.places]["a"]?["value"]?.int == 2)
        #expect(store.names() == ["places.json"])
    }

    @Test("An entry that went outside goes, unless Werf changed it")
    func removedOutside() throws {
        try store.save("places.json", file(.places, entry("a", "1") + "," + entry("b", "1")))
        let data = data
        _ = data.readAll()
        data.change(.places, saving: false) { $0.set(DataEntry(id: "b", ["value": .int(9)]), now: $1) }
        try store.save("places.json", file(.places, ""))
        #expect(data.read(.places).isEmpty)
        #expect(data[.places].entries.map(\.id) == ["b"])
    }

    @Test("The same entry changed on two sides: Werf's stays, the other is kept in a file")
    func conflict() throws {
        try store.save("places.json", file(.places, entry("a", "1")))
        let data = data
        _ = data.readAll()
        data.change(.places, saving: false) { $0.set(DataEntry(id: "a", ["value": .int(2)]), now: $1) }
        let theirs = file(.places, entry("a", "3"))
        try store.save("places.json", theirs)
        let notices = data.read(.places)
        guard case .conflict(.places, let name)? = notices.first, notices.count == 1 else {
            Issue.record("no conflict: \(notices)")
            return
        }
        #expect(name.hasPrefix("places.json.conflict-") && store.load(name) == theirs)
        #expect(data[.places]["a"]?["value"]?.int == 2 && !data[.places].hasChanges)
        // It is told once.
        #expect(data.readAll().isEmpty)
    }

    @Test("US-5/AC17: a broken file is kept under another name", arguments: [
        "no json", "[]", "{}", #"{"format":"werf.settings","version":1,"entries":[]}"#,
        #"{"format":"werf.places","version":0,"entries":[]}"#, #"{"format":"werf.places","version":1,"entries":[{"id":"a"}]}"#,
        #"{"format":"werf.places","version":1,"entries":[{"id":"a","changed":"soon"}]}"#,
    ])
    func broken(_ text: String) throws {
        for count in 1...2 {
            try store.save("places.json", Data(text.utf8))
            let notices = data.read(.places)
            guard case .broken(.places, let name)? = notices.first else {
                Issue.record("not broken: \(notices)")
                return
            }
            #expect(store.load("places.json") == nil && store.load(name) == Data(text.utf8))
            #expect(store.names().count == count)
        }
    }

    @Test("A file of a newer Werf is read and never changed")
    func newer() throws {
        let theirs = file(.places, entry("a", "1"), version: 2)
        try store.save("places.json", theirs)
        let data = data
        #expect(data.readAll() == [.newer(file: "places.json")])
        #expect(data[.places].entries.count == 1)
        data.change(.places) { document, _ in document.remove("a") }
        #expect(store.load("places.json") == theirs)
    }

    @Test("Copies of a sync app are named, other files are not", arguments: [
        ("places 2.json", DataFiles.Kind.places), ("settings (conflicted copy 2026-01-01).json", .settings),
        ("window.sync-conflict-20260101-120000-ABC.json", .window), ("places.json", nil), ("notes.txt", nil),
        ("places.json.broken-20260101", nil), ("placesold.json", nil),
    ])
    func syncCopies(_ name: String, _ kind: DataFiles.Kind?) throws {
        try store.save(name, file(.places, ""))
        let notices = data.readAll().filter { if case .conflict = $0 { true } else { false } }
        #expect(notices == (kind.map { [.conflict($0, file: name)] } ?? []))
    }

    @Test("A save that fails is told, and tried again at the next change")
    func notSaved() {
        store.fail(with: .diskFull)
        let data = data
        #expect(data.change(.settings) { $0.set(DataEntry(id: "x"), now: $1) } == [.notSaved(.settings, .diskFull)])
        store.fail(with: nil)
        #expect(data.saveAll().isEmpty)
        #expect(store.load("settings.json") != nil)
    }

    @Test("O3, NAT-07: the file is not overwritten while the other side of a conflict cannot be kept")
    func conflictNotKept() throws {
        try store.save("places.json", file(.places, entry("a", "1")))
        let store = OneNameFails(files: store)
        let data = UserData(store: store, clock: clock)
        _ = data.readAll()
        data.change(.places, saving: false) { $0.set(DataEntry(id: "a", ["value": .int(2)]), now: $1) }
        let theirs = file(.places, entry("a", "3"))
        try store.save("places.json", theirs)
        store.fails.withLock { $0 = true }
        // By a read, by a save, and at the end: nothing is lost, and no copy is named that is not there.
        for notices in [data.read(.places), data.save(.places), data.saveAll()] {
            #expect(notices == [.notSaved(.places, .diskFull)])
            #expect(self.store.load("places.json") == theirs && self.store.names() == ["places.json"])
        }
        #expect(data[.places]["a"]?["value"]?.int == 2 && data[.places].hasChanges)
        // It is tried again, and then both are there.
        store.fails.withLock { $0 = false }
        let notices = data.save(.places)
        guard case .conflict(.places, let name)? = notices.first, notices.count == 1 else {
            Issue.record("no conflict: \(notices)")
            return
        }
        #expect(self.store.load(name) == theirs && !data[.places].hasChanges)
        #expect(String(decoding: try #require(self.store.load("places.json")), as: UTF8.self).contains(#""value":2"#))
    }

    @Test("O3: a file that cannot be read, or not be set aside, is not overwritten")
    func notReadable() throws {
        let store = OneNameFails(files: store)
        let data = UserData(store: store, clock: clock)
        try store.save("places.json", Data("no json".utf8))
        store.fails.withLock { $0 = true }
        let change = { data.change(.places) { $0.set(DataEntry(id: "a", ["value": .int(2)]), now: $1) } }
        #expect(change() == [.notSaved(.places, .noAccess)])
        store.unreadable.withLock { $0 = true }
        #expect(data.save(.places) == [.notSaved(.places, .noAccess)])
        #expect(self.store.load("places.json") == Data("no json".utf8))
    }
}

@Suite("Settings, places, favorites and the window")
struct PreferencesTests {
    private func document(_ kind: DataFiles.Kind, _ entries: [(String, [String: JSONValue])]) -> DataDocument {
        var document = DataDocument(kind)
        for (id, fields) in entries { document.set(DataEntry(id: id, fields), now: now) }
        return document
    }

    @Test("A value that cannot be is not taken")
    func preferences() {
        let odd = Preferences(document(.settings, [
            ("ghostItems", ["value": .int(-1)]), ("movesDays", ["value": .string("many")]), ("recentCount", ["value": .int(51)]),
            ("notify", ["value": .bool(false)]), ("folderSizes", ["value": .bool(false)]),
            ("columns", ["value": .array([.string("name"), .string("odd"), .string("added")])]),
            ("key:open", ["value": .string("cmd+u")]),
        ]))
        #expect(odd.ghostItems == 10 && odd.movesDays == 30 && odd.recentCount == 10)
        #expect(!odd.notify && !odd.folderSizes && odd.columns == [.name, .added] && odd.keys == ["open": "cmd+u"])
        #expect(odd.settings(ownFolders: [path("own")]).ownFolders == [path("own")])
    }

    @Test("US-5/AC2, AC5: places keep the order of the user, and a folder is there once")
    func places() {
        var places = DataDocument(.places)
        for name in ["a", "b", "c"] {
            #expect(places.add(SavedFolder(id: name, name: name, folder: path(name)), at: nil, now: now) == true)
        }
        #expect(places.add(SavedFolder(name: "again", folder: path("a")), at: 0, now: now) == false)
        #expect(places.add(SavedFolder(id: "d", name: "d", folder: path("d")), at: 1, now: now) == true)
        #expect(places.savedFolders.map(\.id) == ["a", "d", "b", "c"])
        places.moveFolder("c", before: 0)
        #expect(places.savedFolders.map(\.id) == ["c", "a", "d", "b"])
        places.moveFolder("c", before: 4)
        places.moveFolder("nobody", before: 0)
        #expect(places.savedFolders.map(\.id) == ["a", "d", "b", "c"])
        // An entry of a later version keeps its place and is not shown.
        places.set(DataEntry(id: "odd", ["folder": .string("not a full path")]), now: now)
        #expect(places.savedFolders.count == 4 && places.entries.count == 5)
    }

    @Test("US-5/AC8, AC9: own favorites stay between those of Finder")
    func favorites() {
        let finder = [path("A"), path("B")]
        var document = DataDocument(.favorites)
        #expect(Favorites.add(path("own"), at: 1, finder: finder, to: &document, now: now))
        #expect(Favorites.add(path("first"), at: 0, finder: finder, to: &document, now: now))
        #expect(!Favorites.add(path("A"), at: 0, finder: finder, to: &document, now: now))
        func names(_ finder: [ItemPath]) -> [String] { Favorites.merged(finder: finder, document).map(\.name) }
        #expect(names(finder) == ["first", "A", "own", "B"])
        // Finder's list changes: what it has itself is shown once, and an anchor that went puts a line at the end.
        #expect(names([path("A"), path("C"), path("B")]) == ["first", "A", "own", "C", "B"])
        #expect(names([path("own"), path("B")]) == ["first", "own", "B"])
        #expect(names([path("B")]) == ["first", "B", "own"])
        let own = Favorites.merged(finder: finder, document)[2]
        Favorites.move(own.id, before: 4, finder: finder, in: &document, now: now)
        #expect(names(finder) == ["first", "A", "B", "own"])
        Favorites.move("finder:A", before: 0, finder: finder, in: &document, now: now)
        #expect(names(finder) == ["first", "A", "B", "own"])
        Favorites.remove(own.id, finder: finder, from: &document, now: now)
        #expect(names(finder) == ["first", "A", "B"])
    }

    @Test("US-5/AC13, US-3/AC7, AC9: what a folder remembers, and the last ones")
    func folderMemory() {
        var folders = DataDocument(.folders)
        var memory = FolderMemory()
        memory.columns = [.name, .added]
        memory.order = SortOrder(.size, ascending: false)
        memory.write(to: &folders, path("a"), now: now)
        #expect(FolderMemory(folders, path("a")) == memory)
        #expect(FolderMemory(folders, path("b")) == FolderMemory())
        #expect(FolderMemory.recent(folders, count: 9).isEmpty)
        for name in ["a", "b", "c", "a"] { FolderMemory.visit(path(name), in: &folders, now: now) }
        #expect(FolderMemory.recent(folders, count: 2) == [path("a"), path("c")])
        memory.lastVisit = FolderMemory(folders, path("a")).lastVisit
        #expect(FolderMemory(folders, path("a")).wasOpened)
        #expect(FolderMemory(folders, path("a")) == memory)
        for index in 0...FolderMemory.most { FolderMemory.visit(path("n\(index)"), in: &folders, now: now) }
        #expect(folders.entries.count == FolderMemory.most && folders["/a"] == nil)
    }

    @Test("US-4/AC8, AC9: the window comes back as it was")
    func windowState() {
        var window = WindowState(left: path("home"), right: path("Downloads"))
        window.left = .init(tabs: ["a", "b", "c"].map { .init(folder: path($0)) }, front: 1)
        window.layout = WindowLayout(leftShare: 0.7, sidebar: 300)
        window.showsSidebar = false
        window.showsHidden = true
        window.isRightActive = true
        window.hiddenSections = ["recent"]
        window.size = (1000, 600)
        var document = DataDocument(.window)
        window.write(to: &document, now: now)
        var again = WindowState(left: path("x"), right: path("y"))
        #expect(again != window)
        again.read(document)
        #expect(again == window)
        // A closed tab goes from the file.
        window.left = .init(tabs: [window.left.tabs[0]], front: 5)
        window.write(to: &document, now: now)
        again.read(document)
        #expect(again.left.tabs.map(\.folder) == [path("a")] && again.left.front == 0)
        var empty = WindowState(left: path("x"), right: path("y"))
        empty.read(DataDocument(.window))
        #expect(empty.left.tabs.map(\.folder) == [path("x")])
    }

    @Test("US-4/AC9, US-24/AC13, US-28/AC3: each thing that the window remembers is a change, and comes back")
    func everyField() {
        let start = WindowState(left: path("home"), right: path("Downloads"))
        let changes: [(inout WindowState) -> Void] = [
            { $0.showsSidebar.toggle() }, { $0.showsPlaces.toggle() }, { $0.showsSecondPane.toggle() }, { $0.showsHidden.toggle() },
            { $0.isRightActive.toggle() }, { $0.hiddenSections = [] }, { $0.showsPreview.toggle() }, { $0.folded = ["devices"] },
            { $0.unfolded = ["w"] }, { $0.size = (900, 700) }, { $0.layout.leftShare = 0.7 },
            { $0.right = .init(tabs: [.init(folder: path("x"))]) }, { $0.left = .init(tabs: [.init(folder: path("x"))]) },
        ]
        for change in changes {
            var window = start
            change(&window)
            #expect(window != start)
            var document = DataDocument(.window)
            window.write(to: &document, now: now)
            var again = start
            again.read(document)
            #expect(again == window)
        }
    }

    @Test("US-4/AC4, AC11: the widths")
    func layout() {
        var layout = WindowLayout(leftShare: 2, sidebar: 9)
        #expect(layout.leftShare == 0.95 && layout.sidebar == 160)
        layout = WindowLayout(sidebar: 300)
        let wide = layout.widths(total: 1400, divider: 1, showsSidebar: true, showsBoth: true)
        #expect(wide.sidebar == 300 && wide.left + wide.right == 1099)
        let narrow = layout.widths(total: 721, divider: 1, showsSidebar: true, showsBoth: true)
        #expect(narrow == (160, 280, 280))
        #expect(layout.widths(total: 500, divider: 1, showsSidebar: false, showsBoth: false).left == 500)
        layout.dragDivider(toLeftWidth: 5000, both: 1000)
        #expect((layout.leftShare * 1000).rounded() == 720)
        layout.dragDivider(toLeftWidth: 100, both: 500)
        #expect((layout.leftShare * 1000).rounded() == 720)
        layout.dragSidebar(to: 900, total: 2000, divider: 1, showsBoth: true)
        #expect(layout.sidebar == 360)
        layout.dragSidebar(to: 900, total: 761, divider: 1, showsBoth: true)
        #expect(layout.sidebar == 200)
    }
}

@Suite("Keys and actions")
struct CommandTests {
    @Test("Keys are read, written and shown", arguments: [
        ("cmd+shift+n", "shift+cmd+n", "⇧⌘N"), ("cmd++", "cmd++", "⌘+"), ("f5", "f5", "F5"), ("ctrl+opt+return", "ctrl+opt+return", "⌃⌥↩"),
        ("cmd+\\", "cmd+\\", "⌘\\"),
    ])
    func shortcuts(_ text: String, _ normal: String, _ symbols: String) throws {
        let key = try #require(Shortcut(text: text))
        #expect(key.text == normal && key.symbols == symbols && Shortcut(text: normal) == key)
    }

    @Test("What is no key", arguments: ["", "cmd", "hyper+a", "f21", "cmd+ab"])
    func noShortcut(_ text: String) { #expect(Shortcut(text: text) == nil) }

    @Test("Every start key is free, allowed and there once")
    func defaults() {
        let map = KeyMap()
        for command in Command.allCases {
            #expect(map[command] == command.defaultKey, "\(command)")
            if let key = command.defaultKey, key.refusal != nil {
                Issue.record("\(command) has a key that a user could not choose: \(key.text)")
            }
        }
        #expect(map[Shortcut("f5")] == .copyAcross && Command.copyAcross2.textKey == "cmd.copyAcross")
        #expect(Command.open.scope == .pane && Command.undo.scope == .window)
        #expect(Command.allCases.filter(\.isSecondKey).count == 2)
    }

    @Test("US-14/AC1, AC2: changing a key")
    func changes() throws {
        let map = KeyMap(changes: ["secondPane": "cmd+u", "duplicate": "", "up": "cmd+u", "queue": "odd key"])
        let key = try #require(Shortcut(text: "cmd+u"))
        #expect(map[key] == .up || map[key] == .secondPane)
        #expect(map[.duplicate] == nil && map[Shortcut("\\", .command)] == nil)
        #expect(map.refusal(of: Shortcut("k", .command), for: .duplicate) == .taken(.oneBar))
        #expect(map.refusal(of: Shortcut("k", .command), for: .oneBar) == nil)
        #expect(map.refusal(of: Shortcut("q", .command), for: .open) == .ofMacOS)
        #expect(map.refusal(of: Shortcut("a", .shift), for: .open) == .letterAlone)
    }
}

@Suite("Texts, sizes and dates")
struct TextsTests {
    let texts = Texts(
        ["common.items": "{n} items", "common.items.one": "1 item", "a": "{x} and {y}", "m.many": "many", "item.today": "Today, {time}",
         "item.yesterday": "Yesterday, {time}"],
        locale: Locale(identifier: "en_GB"), timeZone: TimeZone(identifier: "UTC")!)

    @Test func filling() {
        #expect(texts["a", ["x": "{y}", "y": "2"]] == "{y} and 2")
        #expect(texts["a", ["x": "1"]] == "1 and {y}" && texts["nothing"] == "nothing" && texts.has("a"))
        #expect(texts[Message("a", ["x": "1", "y": "2"])] == "1 and 2")
        #expect(texts.items(1) == "1 item" && texts.items(1200) == "1,200 items")
        #expect(texts.key("m", 2) == "m.many" && texts.key("m", 1) == "m")
        #expect(texts.what(["a.txt"]) == "a.txt" && texts.what(["a", "b"]) == "2 items")
    }

    @Test("P9: sizes", arguments: [
        (0, "0 bytes"), (1, "1 byte"), (999, "999 bytes"), (1000, "1 KB"), (999_499, "999 KB"), (999_500, "1.0 MB"),
        (4_000_000, "4.0 MB"), (999_950_000, "1.0 GB"), (2_500_000_000_000, "2.5 TB"), (9_000_000_000_000_000_000, "9,000.0 PB"),
    ] as [(Int64, String)])
    func sizes(_ bytes: Int64, _ text: String) { #expect(texts.size(bytes) == text) }

    @Test("US-14/AC12: dates in the zone of the Mac")
    func dates() throws {
        let noon = try Date("2026-05-01T12:00:00Z", strategy: .iso8601)
        #expect(texts.date(noon - 3600, now: noon) == "Today, 11:00")
        #expect(texts.date(noon - 13 * 3600, now: noon) == "Yesterday, 23:00")
        #expect(texts.date(noon - 13 * 3600, now: noon, isNarrow: true) == "Yesterday")
        #expect(texts.date(noon - 40 * 86400, now: noon) == "22 Mar 2026, 12:00")
        #expect(texts.date(noon - 40 * 86400, now: noon, isNarrow: true) == "22 Mar 2026")
        var there = texts
        there.timeZone = TimeZone(identifier: "Asia/Karachi")!
        #expect(there.date(noon - 13 * 3600, now: noon) == "Today, 04:00")
        #expect(texts.fullDate(noon).contains("12:00:00"))
        #expect(texts.duration(4) == "10 seconds" && texts.duration(95) == "2 minutes" && texts.duration(3700).hasPrefix("1 hour"))
    }

    @Test("P4: the reason in words")
    func reasons() {
        var context = Reasons.Context()
        context.disk = "Stick"
        func key(_ code: ErrorCode?, _ detail: ErrorDetail? = nil) -> String {
            String(Reasons.message(code, detail, context).key.dropFirst("reason.".count))
        }
        let plain: [(ErrorCode?, ErrorDetail?, String)] = [
            (nil, nil, "skipped"), (.noAccess, nil, "noAccess"), (.gone, nil, "gone"), (.nameClash, nil, "nameTaken"),
            (.diskFull, nil, "diskFull"), (.cannotKeep, nil, "linkNotKept"), (.driveUnavailable, nil, "diskGone"),
            (.noTrash, nil, "noTrash"), (.changedSince, nil, "changed"), (.downloadFailed, nil, "notDownloaded"),
            (.noAccess, .blocked, "blocked"), (.undoImpossible, .placeTaken, "placeTaken"), (.undoImpossible, .itemChanged, "changed"),
            (.undoImpossible, .itemGone, "gone"), (.undoImpossible, .driveGone, "diskGone"), (.undoImpossible, .noTrash, "noTrash"),
            (.notUnderstood, nil, "unknown"),
        ]
        for (code, detail, word) in plain { #expect(key(code, detail) == word) }
        #expect(Reasons.message(.noTrash, nil, context).values == ["disk": "Stick"])
        #expect(Reasons.message(.notUnderstood, nil, context).values["code"] != nil)
        context.targetIsReadOnly = true
        #expect(key(.noAccess) == "noAccessTarget")
        context.isLocked = true
        #expect(key(.noAccess) == "locked")
        context.isUndo = true
        #expect(key(.nameClash) == "placeTaken")
        context.trashWasEmptied = true
        #expect(key(.gone) == "trashEmptied" && key(.undoImpossible, .itemGone) == "trashEmptied")
        context.wasDeletedNow = true
        #expect(key(.gone) == "deletedNow" && key(.undoImpossible, .itemGone) == "deletedNow")
        // Tags are no links, so the words about links do not fit (US-31/AC11).
        context.kind = .setTags
        #expect(key(.cannotKeep) == "unknown")
    }

    @Test("D6: what the recovery did, in words")
    func recovered() {
        func key(_ kind: StepKind, _ state: ItemState = .failed, _ found: Found? = nil, _ reason: ErrorCode? = nil, kept: String? = nil) -> String {
            var item = ItemResult(Step(n: 1, kind: kind, source: path("a/x"), target: path("b/x")), state: state)
            item.reason = reason
            item.found = found
            item.keptAs = kept.map(path)
            return String(Reasons.recovered(item, kind, app: "Mail").key.dropFirst("recover.state.".count))
        }
        #expect(key(.copy, .failed, .cleaned) == "notCopied" && key(.move, .failed, .cleaned) == "notMoved")
        #expect(key(.copy, .done, .completed) == "finished" && key(.copy, .failed, .putBack) == "putBack")
        #expect(key(.move, .failed, .bothKept) == "both" && key(.move, .failed, .bothKept, kept: "b/old") == "twoItems")
        #expect(key(.copy, .pending) == "notCopied" && key(.trash, .pending) == "notMoved")
        #expect(key(.copy, .failed, .untouched, .gone) == "unknown")
        #expect(key(.copy, .failed, nil, .nothingReceived) == "notArrived")
    }
}
