import Foundation
import Testing

@testable import WerfCore

private let now = Date(timeIntervalSince1970: 1_766_500_000)

private func change(
    _ kind: Change.Kind, _ place: String, at seconds: Double = 0, old: String? = nil, version: String? = nil, size: Int64 = 1,
    by session: String = "s", _ certainty: Change.Certainty = .reported, trashed: String? = nil, file: String? = nil
) -> Change {
    Change(
        id: "\(place)-\(seconds)", session: session, name: session, folder: nil, time: now + seconds, kind: kind, certainty: certainty,
        path: path(place), old: old.map(path), version: version.map { Version(id: $0, name: "x", size: size, file: file) }, trashed: trashed.map(path))
}

@Suite("The list of changes (6.6)")
struct ChangeBookTests {
    @Test("US-21/AC9: a change without a version says why")
    func missing() {
        #expect(change(.changed, "a").why == .noVersion && change(.changed, "a").state == .listedOnly)
        #expect(change(.changed, "a", version: "v").why == nil && change(.made, "a").why == nil && change(.moved, "b", old: "a").why == nil)
    }

    @Test("US-21/AC13: above the space the oldest versions go first, and their lines stay")
    func space() {
        var limits = ChangeBook.Limits()
        limits.space = 100
        var book = ChangeBook()
        book.add([change(.changed, "a", at: 1, version: "1", size: 60), change(.changed, "b", at: 2, version: "2", size: 40)], limits: limits)
        #expect(book.versions == ["1", "2"])
        book.add([change(.changed, "c", at: 3, version: "3", size: 1)], limits: limits)
        #expect(book.versions == ["2", "3"] && book.changes.count == 3 && book.changes[0].why == .space && book.changes[0].state == .listedOnly)
        // Two changes that share a version count once.
        book.add([change(.changed, "d", at: 4, version: "2", size: 40)], limits: limits)
        #expect(book.versions == ["2", "3"])
    }

    @Test("US-21/AC12, AC22: after its days a change is gone, with its version")
    func age() {
        var book = ChangeBook([change(.changed, "a", version: "1"), change(.changed, "b", at: 86_400, version: "2")])
        book.expire(now: now + 7 * 86_400, .init())
        #expect(book.changes.count == 2)
        book.expire(now: now + 7 * 86_400 + 1, .init())
        #expect(book.versions == ["2"] && book.changes.count == 1)
    }

    @Test("US-21/AC14, AC21: what was deleted for good has no earlier version, wherever it was")
    func forget() {
        var book = ChangeBook([
            change(.changed, "f/a", at: 1, version: "1"), change(.changed, "b", at: 2, version: "2"),
            change(.trashed, "b", at: 3, old: "b", trashed: "Trash/b"), change(.changed, "c", at: 4, version: "3", file: "id9"),
            change(.changed, "keep", at: 5, version: "4"),
        ])
        book.forget([(path("f"), nil)])
        #expect(book.versions == ["2", "3", "4"])
        book.forget([(path("Trash/b"), nil)])
        #expect(book.versions == ["3", "4"] && book.changes[2].why == .trash)
        book.forget([(path("elsewhere"), "id9"), (path("none"), "")])
        #expect(book.versions == ["4"])
    }

    @Test("US-21/AC1, AC6: one line for each item, with the version from before the first time")
    func rows() {
        let book = ChangeBook([
            change(.changed, "a", at: 1, version: "1"), change(.changed, "a", at: 2, version: "2", .probably), change(.made, "n", at: 3),
            change(.changed, "n", at: 4, version: "3"), change(.moved, "right/a", at: 5, old: "a"), change(.changed, "other", at: 6, version: "9", by: "t"),
        ])
        let rows = book.rows(of: "s")
        #expect(rows.map(\.path) == [path("right/a"), path("n")] && rows.map(\.kind) == [.moved, .made])
        #expect(rows[0].old == path("a") && rows[0].version?.id == "1" && rows[0].certainty == .probably && rows[0].changes.count == 3)
        #expect(book.sessions == ["t", "s"] && book.last(of: "s")?.path == path("right/a"))
    }

    @Test("Chains of changes to one item")
    func chains() {
        func row(_ changes: Change...) -> ChangeRow? { ChangeBook(changes).rows(of: "s").first }
        let madeAndGone = row(change(.made, "a", at: 1), change(.deleted, "a", at: 2, version: "1"))
        #expect(madeAndGone == nil)
        let again = row(change(.deleted, "a", at: 1, version: "1"), change(.made, "a", at: 2))
        #expect(again?.kind == .changed && again?.version?.id == "1")
        let renamed = row(change(.renamed, "b", at: 1, old: "a"), change(.changed, "b", at: 2, version: "2"))
        #expect(renamed?.kind == .renamed && renamed?.version?.id == "2" && renamed?.home == path("a"))
        let madeAndMoved = row(change(.made, "a", at: 1), change(.moved, "right/a", at: 2, old: "a"))
        #expect(madeAndMoved?.kind == .made && madeAndMoved?.home == path("right/a"))
        let trashed = row(change(.changed, "a", at: 1, version: "1"), change(.trashed, "a", at: 2, old: "a", trashed: "Trash/a"))
        #expect(trashed?.kind == .trashed && trashed?.trashed == path("Trash/a") && trashed?.version?.id == "1")
        let gone = row(change(.changed, "a", at: 1, version: "1"), change(.deleted, "a", at: 2, version: "2"))
        #expect(gone?.kind == .deleted && gone?.version?.id == "1" && gone?.canGoBack == true)
    }

    @Test("US-21/AC11: a line that went back, and its undo")
    func back() {
        var book = ChangeBook([change(.changed, "a", version: "1")])
        let run = RunID()
        book.markBack(["a-0.0"], run: run)
        #expect(book.rows(of: "s")[0].isBack && !book.rows(of: "s")[0].canGoBack)
        book.markNotBack(run: RunID())
        #expect(book.rows(of: "s")[0].isBack)
        book.markNotBack(run: run)
        #expect(book.rows(of: "s")[0].canGoBack)
    }

    @Test("US-21/AC15: the list comes back from its lines, without a broken one")
    func lines() throws {
        let book = ChangeBook([change(.changed, "a", version: "1"), change(.made, "b", at: 1)])
        #expect(ChangeBook(lines: try book.changes.map { try WerfJSON.encode(ChangeLine($0)) } + [Data("{".utf8)]) == book)
    }
}

@Suite("What a command did (6.6)")
struct InventoryTests {
    private func mark(_ file: String, _ size: Int64 = 1, _ time: Int64 = 1, _ kind: ItemKind = .file) -> Inventory.Mark {
        .init(kind: kind, size: size, modified: time, file: file)
    }

    @Test("US-21/AC5, AC17, AC19: changed, made, gone and moved")
    func differences() {
        let old = Inventory(["a": mark("1"), "b": mark("2"), "c": mark("3"), "d": mark("4"), ".DS_Store": mark("9")])
        let new = Inventory(["a": mark("1", 2), "x/c": mark("3"), "x": mark("6", 0, 9, .folder), "n": mark("7"), "d": mark("4")])
        #expect(old.differences(to: new) == [.changed("a"), .deleted("b"), .made("n"), .made("x"), .moved(from: "c", to: "x/c")])
        #expect(old.differences(to: old).isEmpty)
    }

    @Test("A folder that came, went or moved is one line, with what changed in it")
    func folders() {
        let folder = mark("f", 0, 1, .folder)
        let old = Inventory(["f": folder, "f/a": mark("1"), "f/b": mark("2"), "g": mark("g", 0, 1, .folder), "g/x": mark("5")])
        let moved = Inventory(["h": mark("f", 0, 8, .folder), "h/a": mark("1", 5), "h/b": mark("2")])
        #expect(old.differences(to: moved) == [.deleted("g"), .moved(from: "f", to: "h"), .changed("h/a")])
        #expect(Inventory().differences(to: old) == [.made("f"), .made("g")])
    }

    @Test("US-21/AC7, AC16: where nothing can be kept for commands")
    func noKeep() {
        let home = path("Users/x"), mount = ItemPath.root
        func reason(_ folder: ItemPath, own: Bool = true, isOn: Bool = true, mount: ItemPath = mount) -> NoKeep? {
            .reason(for: folder, home: home, mount: mount, isOwnDisk: own, clouds: [path("Users/x/Cloud")], isOn: isOn)
        }
        #expect(reason(home) == .home && reason(path("Users")) == .home && reason(.root) == .disk && reason(path("Users/x/a")) == nil)
        #expect(reason(path("Volumes/u"), mount: path("Volumes/u")) == .disk && reason(path("Volumes/u/a"), own: false, mount: path("Volumes/u")) == .otherDisk)
        #expect(reason(path("Users/x/Cloud/a")) == .cloud && reason(path("Users/x/a"), isOn: false) == .off)
        for one in [NoKeep.home, .disk, .large, .cloud, .otherDisk, .off] { #expect(appTexts.has(one.textKey), "\(one.textKey)") }
    }
}

@Suite("Where a command works (D47)")
struct WorkFolderTests {
    @Test("US-21/AC24: the folder that a command starts in, or first goes to")
    func folders() {
        func work(_ command: String, _ start: String = "/a/b") -> String {
            var report = HookReport(.preToolUse, session: "s", folder: ItemPath(absolute: start))
            report.command = command
            return report.workFolder(.root).absolute
        }
        #expect(work("rm x") == "/a/b" && work("cd c && rm x") == "/a/b/c" && work("cd /d/e; ls") == "/d/e" && work("cd ../f/./g\nls") == "/a/f/g")
        #expect(work("  cd c") == "/a/b/c" && work("cd \"my repo\" && ls") == "/a/b/my repo" && work("cd 'x $y'&&ls") == "/a/b/x $y")
        // What only the shell can work out, or what is no plain `cd`.
        for odd in ["cd $HOME && ls", "cd ~/x && ls", "cd \"$X\" && ls", "cd a* && ls", "cd - && ls", "cd a b", "cd 'open", "cd c | ls", "cd c || ls", "cdx c", "cd c & ls"] {
            #expect(work(odd) == "/a/b", "\(odd)")
        }
        #expect(HookReport(.preToolUse, session: "s").workFolder(path("q")).absolute == "/q")
        #expect(appTexts.has("low.keepsRepository"))
    }
}

@Suite("Putting back (US-21)")
struct PutBackTests {
    let stage = Stage(usbTrash: false)
    private func place(_ version: Version) -> ItemPath { path("kept/\(version.id)/x") }

    init() throws { try stage.fs.addFolder(path("kept")) }

    private func keep(_ id: String, _ text: String) throws {
        try stage.fs.addFolder(path("kept/\(id)"))
        try stage.fs.write(path("kept/\(id)/x"), Data(text.utf8))
    }
    private func seen(_ place: String) throws -> Fingerprint { try stage.fs.read(path(place)).fingerprint }
    private func draft(_ changes: Change..., usesOld: Bool = false) -> Planner.BackDraft {
        stage.planner.putBack(ChangeBook(changes).rows(of: "s"), usesOld: usesOld, place: place)
    }

    @Test("AC3, AC4, AC11: old text back, the new file in the Trash, the moved one home; an undo reverses it")
    func all() async throws {
        try keep("1", "old")
        stage.write("left/a", "left/n", "right/m")
        var changed = change(.changed, "left/a", at: 1, version: "1"), made = change(.made, "left/n", at: 2), moved = change(.moved, "right/m", at: 3, old: "left/m")
        changed.after = try seen("left/a")
        made.after = try seen("left/n")
        moved.after = try seen("right/m")
        let draft = draft(changed, made, moved)
        #expect(draft.plan.origin == .putBack && draft.plan.showGhosts && draft.left.isEmpty && draft.both.isEmpty && draft.rows.count == 3)
        #expect(stage.content("left/a") == "content of left/a")
        try await stage.run(draft.plan)
        #expect(stage.content("left/a") == "old" && !stage.exists("left/n") && stage.exists("left/m") && !stage.exists("right/m") && stage.trashed.count == 2)
        try await stage.undo()
        #expect(stage.content("left/a") == "content of left/a" && stage.exists("left/n") && stage.exists("right/m"))
    }

    @Test("AC4: a folder that the session made goes last, after the items in it went home")
    func madeFolder() async throws {
        stage.write("right/new/a", "right/new/mine")
        var made = change(.made, "right/new", at: 1), moved = change(.moved, "right/new/a", at: 2, old: "left/deep/er/a")
        try stage.fs.addFolder(path("left/deep"))
        try stage.fs.addFolder(path("left/deep/er"))
        made.isFolder = true
        made.after = try seen("right/new")
        moved.after = try seen("right/new/a")
        // The user's own file in it: the folder stays.
        try await stage.run(draft(made, moved).plan)
        #expect(stage.exists("left/deep/er/a") && stage.exists("right/new/mine"))
        try await stage.undo()
        try stage.fs.delete(path("right/new/mine"))
        try await stage.run(draft(made, moved).plan)
        #expect(stage.exists("left/deep/er/a") && !stage.exists("right/new"))
    }

    @Test("AC5, AC19: a deleted file comes back; what a move left at the new place goes to the Trash")
    func commands() async throws {
        try keep("1", "gone")
        try keep("2", "from")
        stage.write("right/to")
        var moved = change(.moved, "right/to", at: 2, old: "left/from", version: "2", .probably)
        moved.after = try seen("right/to")
        let draft = draft(change(.deleted, "left/gone", at: 1, version: "1", .probably), moved)
        #expect(draft.left.isEmpty)
        try await stage.run(draft.plan)
        #expect(stage.content("left/gone") == "gone" && stage.content("left/from") == "from" && !stage.exists("right/to"))
    }

    @Test("AC8: an item that the user changed too is a question, until the user picks the old one")
    func both() async throws {
        try keep("1", "old")
        stage.write("left/a")
        var changed = change(.changed, "left/a", version: "1")
        changed.after = try seen("left/a")
        try stage.fs.write(path("left/a"), Data("mine".utf8))
        let first = draft(changed)
        #expect(first.both == [1] && first.plan.steps[0].choice == nil)
        await expectRefusal(.nameClash) { try await stage.run(first.plan) }
        #expect(stage.content("left/a") == "mine")
        let second = draft(changed, usesOld: true)
        #expect(second.both.isEmpty)
        try await stage.run(second.plan)
        #expect(stage.content("left/a") == "old" && stage.trashed.count == 1)
    }

    @Test("AC10: what cannot go back is named apart")
    func left() throws {
        try keep("1", "old")
        stage.write("left/a")
        let draft = draft(change(.changed, "left/b", at: 1), change(.changed, "left/a", at: 2, version: "1"), change(.changed, "left/c", at: 3, version: "missing"))
        #expect(Set(draft.left.map(\.path)) == [path("left/b"), path("left/c")] && draft.plan.steps.count == 1)
    }

    @Test("AC20: on a disk without a Trash nothing is replaced and nothing is put away")
    func noTrash() async throws {
        try keep("1", "old")
        stage.write("usb/a", "usb/n")
        var changed = change(.changed, "usb/a", at: 1, version: "1"), made = change(.made, "usb/n", at: 2)
        changed.after = try seen("usb/a")
        made.after = try seen("usb/n")
        let draft = draft(changed, made)
        #expect(draft.plan.steps.map(\.refused) == [.noTrash, .noTrash] && draft.plan.warnings.count == 1)
        let result = try await stage.run(draft.plan)
        #expect(result.items.allSatisfy { $0.reason == .noTrash } && stage.exists("usb/n") && stage.content("usb/a") == "content of usb/a")
    }

    @Test("AC15, AC21: what a plan put in the Trash comes back from there")
    func fromTrash() async throws {
        stage.write("left/t")
        try await stage.run(Request(.trash, [path("left/t")]))
        let inTrash = try #require(stage.trashed.first)
        try await stage.run(draft(change(.trashed, "left/t", old: "left/t", trashed: inTrash)).plan)
        #expect(stage.exists("left/t") && stage.trashed.isEmpty)
    }
}
