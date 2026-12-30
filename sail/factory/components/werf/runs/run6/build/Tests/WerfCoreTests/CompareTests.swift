import Foundation
import Testing

@testable import WerfCore

private let now = Date(timeIntervalSince1970: 1_766_500_000)

private func item(_ name: String, _ kind: ItemKind = .file, size: Int64? = 1, at seconds: Double = 0) -> FolderEntry {
    FolderEntry(name: name, kind: kind, size: kind == .folder ? nil : size, changed: now + seconds, created: now, added: nil)
}

@Suite("Comparing two folders (US-35)")
struct CompareTests {
    private func compare(_ left: [FolderEntry], _ right: [FolderEntry], capitals: Bool = true, hidden: Bool = false) -> Comparison {
        Comparison(left, right, tellsCapitals: capitals, showsHidden: hidden)
    }

    @Test("US-35/AC1, AC2, AC23: three names in both, and half of the smaller folder", arguments: [(6, 8, 3, true), (6, 8, 2, false), (4, 8, 2, false), (8, 8, 4, true), (8, 9, 3, false), (3, 90, 3, true)])
    func alike(_ left: Int, _ right: Int, _ same: Int, _ expected: Bool) {
        let one = (0..<left).map { item($0 < same ? "both \($0)" : "left \($0)") }
        let other = (0..<right).map { item($0 < same ? "both \($0)" : "right \($0)") }
        #expect(Comparison.looksAlike(one, other, tellsCapitals: true, showsHidden: false) == expected)
        #expect(Comparison.looksAlike(other, one, tellsCapitals: true, showsHidden: false) == expected)
        #expect(Comparison.sameNames(one, other, tellsCapitals: true, showsHidden: false) == (expected ? same : nil))
    }

    @Test("US-35/AC3, AC6: a mark for what is only here and for what differs, none for the same")
    func marks() {
        let found = compare([item("a"), item("b", size: 2), item("c")], [item("b", size: 3), item("c"), item("d")])
        #expect(found.marks.map(\.what) == [.onlyLeft, .differs, .onlyRight] && found.marks.map(\.name) == ["a", "b", "d"])
        #expect(found.onlyHere == 2 && found.differing == 1 && !found.isSame && !found.hasSameFolders)
        #expect(compare([item("a")], [item("a")]).isSame)
        #expect(compare([item("x"), item("y")], [item("z")]).marks.map(\.what) == [.onlyLeft, .onlyLeft, .onlyRight])
        // A file and a folder with one name differ.
        #expect(compare([item("a")], [item("a", .folder)]).marks.map(\.what) == [.differs])
    }

    @Test("US-35/AC12: two seconds apart is the same, three are not", arguments: [(0.0, false), (2, false), (-2, false), (2.4, true), (3, true), (-3, true)])
    func dates(_ apart: Double, _ differs: Bool) {
        let found = compare([item("a", at: apart)], [item("a")])
        #expect(found.marks.isEmpty != differs)
        #expect(found.marks.first?.newer == (differs ? apart > 0 ? .left : .right : nil))
    }

    @Test("US-35/AC13, AC14, AC25: folders by name only, files that cannot be read, and hidden ones")
    func corners() {
        let found = compare(
            [item("Drafts", .folder, at: 0), item("locked", size: nil), item(".one"), item("a")],
            [item("Drafts", .folder, at: 900), item("locked"), item(".one", size: 9), item(".two"), item("b")])
        #expect(found.hasSameFolders && found.hidden == 3)
        #expect(found.marks.map(\.what) == [.onlyLeft, .onlyRight, .unread] && found.marks.last?.name == "locked")
        #expect(compare([item(".one")], [item(".one", size: 9)], hidden: true).differing == 1)
    }

    @Test("US-35/AC24: a disk that does not tell capitals apart has one name for both, and accents are one name everywhere")
    func names() {
        #expect(compare([item("a.txt")], [item("A.txt")], capitals: false).isSame)
        #expect(compare([item("a.txt")], [item("A.txt")]).onlyHere == 2)
        #expect(compare([item("e\u{301}")], [item("\u{e9}")]).isSame)
        // Two names on one side cannot both be the one of the other side.
        #expect(compare([item("a"), item("A")], [item("a")], capitals: false).marks.map(\.what) == [.onlyLeft])
    }

    @Test("US-35/AC19: two folders of 10,000 items are compared in much less than a second")
    func large() {
        let left = (0..<10_000).map { item("item \($0)") }
        let right = (5_000..<15_000).map { item("item \($0)") }
        // The time of this thread alone: other work on the Mac says nothing about the rule.
        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        let found = compare(left, right, capitals: false)
        #expect(found.onlyHere == 10_000 && clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start < 1_000_000_000)
    }
}

@Suite("What git says (US-39)")
struct GitTests {
    private func status(_ fields: String..., prefix: String = "") -> GitStatus {
        GitStatus(Data((["# branch.oid 0", "# branch.head main"] + fields).joined(separator: "\0").utf8) + [0], prefix: prefix)!
    }
    private static let ids = "N... 100644 100644 100644 aaaa bbbb"

    @Test("US-39/AC1, AC4, AC14: the words, the branch and what was deleted")
    func words() {
        let found = status(
            "# branch.oid abc", "# branch.head main", "1 .M \(Self.ids) changed", "1 A. \(Self.ids) added", "2 R. \(Self.ids) R100 now", "before",
            "u UU N... 1 2 3 4 a b c fight", "? new file", "1 .D \(Self.ids) gone", "1 D. \(Self.ids) gone too", "1 AM \(Self.ids) both", "! ignored")
        #expect(found.branch == "main" && found.deleted == 2)
        #expect(found.words == ["changed": .changed, "added": .added, "now": .renamed, "fight": .conflict, "new file": .new, "both": .changed])
        #expect(found.word("nothing") == nil && found.word("ignored") == nil)
        #expect(status("# branch.head (detached)").branch == nil)
    }

    @Test("US-39/AC3, AC15: a folder has the most important word inside it, and only what lies in the folder counts")
    func folders() {
        let found = status("1 .M \(Self.ids) sub/one/a", "? sub/one/b", "? sub/two/", "1 .D \(Self.ids) sub/three/x", "1 .M \(Self.ids) other/a", prefix: "sub/")
        #expect(found.words == ["one": .changed, "two": .new, "three": .changed] && found.deleted == 1)
        // The folder lies in one that git does not know.
        let new = status("? sub/", prefix: "sub/deep/")
        #expect(new.word("anything") == .new && new.word(".git") == nil)
    }

    @Test("US-39/AC12: odd names: spaces, accents, line breaks, and a character that joins the slash")
    func oddNames() {
        let found = status("1 .M \(Self.ids) a b\nc é", "? \u{301}x", "? e\u{301}/y", prefix: "")
        #expect(found.word("a b\nc é") == .changed && found.word("\u{301}x") == .new && found.word("\u{e9}") == .new)
    }

    @Test("NAT-18, US-39/AC9: lines that are no answer of git, and one line of nonsense among good ones", arguments: [
        "", "nonsense", "true", "# branch.head main\0nonsense", "# branch.head main\u{0}1 .M short", "# branch.head main\u{0}1 xy a b c d e f g",
        "# branch.head main\u{0}2 R. N... 1 2 3 a b R100 now", "# branch.head main\0?", "1 .M \(GitTests.ids) no branch",
    ])
    func nonsense(_ text: String) { #expect(GitStatus(Data(text.utf8), prefix: "") == nil) }

    @Test("US-39/AC10, AC11: every call has what keeps git quiet, and every filter is switched off")
    func quiet() {
        let filters = Data("filter.lfs.clean\0filter.lfs.process\0filter.a.b.smudge\0filter.x=y.clean\0filter.clean\0".utf8)
        for call in [GitCall.filters(in: "/x"), GitCall.place(of: "/x"), GitCall.status(in: "/x", filters: filters)] {
            #expect(call.prefix(2) == ["-C", "/x"])
            for safe in ["--no-optional-locks", "--no-pager", "--literal-pathspecs", "core.fsmonitor=false", "core.hooksPath=/dev/null"] {
                #expect(call.contains(safe), "\(safe) is missing in \(call)")
            }
        }
        let status = GitCall.status(in: "/x", filters: filters)
        for name in ["lfs", "a.b"] {
            for off in ["clean=", "process=", "smudge=", "required=false"] { #expect(status.contains("filter.\(name).\(off)")) }
        }
        #expect(!status.contains { $0.hasPrefix("filter.x=y") } && status.contains("--ignore-submodules=all"))
        let environment = GitCall.environment(["GIT_DIR": "/evil", "GIT_EXTERNAL_DIFF": "x", "HOME": "/h"], filters: filters)
        #expect(environment["GIT_DIR"] == nil && environment["GIT_EXTERNAL_DIFF"] == nil && environment["HOME"] == "/h")
        #expect(environment["GIT_CONFIG_KEY_0"] == "filter.x=y.clean" && environment["GIT_CONFIG_VALUE_0"] == "" && environment["GIT_CONFIG_COUNT"] == "4")
        #expect(environment["GIT_TERMINAL_PROMPT"] == "0" && environment["GIT_OPTIONAL_LOCKS"] == "0")
        #expect(environment["GIT_NO_LAZY_FETCH"] == "1" && environment["GIT_ALLOW_PROTOCOL"] == "")
        #expect(GitSilence.none.textKey == "git.none" && GitWord.new.textKey == "git.new" && GitWord.conflict > .changed)
    }
}

@Suite("Lenses, marks and the duck (US-40 to US-42)")
struct LookTests {
    private func changed(_ name: String, _ seconds: Double, added: Double? = nil) -> FolderEntry {
        FolderEntry(name: name, kind: .file, size: 1, changed: now + seconds, created: nil, added: added.map { now + $0 })
    }

    @Test("US-41/AC1, AC3, AC7: what changed or came since the last visit, and a number when it is most of it")
    func sinceVisit() {
        let quiet = (0..<8).map { changed("old \($0)", -50) }
        let some = VisitMarks(quiet + [changed("edited", 5), changed("moved in", -900, added: 5)], since: now, own: [], now: now + 60)
        #expect(some.names == ["edited", "moved in"] && some.count == nil)
        let many = VisitMarks(quiet.prefix(4) + (0..<6).map { changed("new \($0)", 5) }, since: now, own: [], now: now + 60)
        #expect(many.names.isEmpty && many.count == 6)
        // Exactly half still has marks.
        #expect(VisitMarks([changed("a", -1), changed("b", 1)], since: now, own: [], now: now + 60).names == ["b"])
        // A date in the future says nothing, but the day on which the item came does.
        #expect(VisitMarks([changed("a", 1_000_000), changed("b", 1_000_000, added: 1), changed("c", -1)], since: now, own: [], now: now + 60).names == ["b"])
        #expect(VisitMarks([changed("a", 1)], since: nil, own: [], now: now + 60) == VisitMarks())
    }

    @Test("US-41/AC11: what Werf changed itself is no news, until somebody else changes it")
    func ownChanges() {
        let own = [OwnChange(name: "a", date: now + 5)]
        #expect(VisitMarks([changed("a", 5), changed("b", -5)], since: now, own: own, now: now + 60).names.isEmpty)
        #expect(VisitMarks([changed("a", 6), changed("b", -5)], since: now, own: own, now: now + 60).names == ["a"])
    }

    @Test("US-41/AC2, AC9: a mark is there for ten seconds and fades in the last two")
    func fading() {
        #expect([0.0, 8, 9, 10, 99].map { VisitMarks.strength(after: $0, reducesMotion: false) } == [1, 1, 0.5, 0, 0])
        #expect([0.0, 9.9, 10].map { VisitMarks.strength(after: $0, reducesMotion: true) } == [1, 1, 0])
    }

    @Test("US-41/AC8, AC11, AC14: the last visit is remembered, with what Werf did itself and no list of the folder")
    func memory() {
        var folders = DataDocument(.folders)
        let folder = path("a")
        FolderMemory.addOwn([OwnChange(name: "x", date: now)], to: folder, in: &folders, now: now)
        #expect(folders.entries.isEmpty)
        FolderMemory.look(folder, in: &folders, now: now)
        var memory = FolderMemory(folders, folder)
        // Werf opened it by itself: there is a visit to compare with, but the folder counts as new for its view.
        #expect(memory.lastVisit == now && !memory.wasOpened && FolderMemory.recent(folders, count: 5).isEmpty)
        FolderMemory.addOwn([OwnChange(name: "x", date: now + 1)], to: folder, in: &folders, now: now)
        #expect(FolderMemory(folders, folder).own.map(\.name) == ["x"])
        FolderMemory.visit(folder, in: &folders, now: now + 7.25)
        memory = FolderMemory(folders, folder)
        #expect(memory.lastVisit == now + 7.25 && memory.wasOpened && memory.own.isEmpty)
        FolderMemory.look(folder, in: &folders, now: now + 9)
        #expect(FolderMemory(folders, folder).lastVisit == now + 9)
        FolderMemory.addOwn((0..<300).map { OwnChange(name: "\($0)", date: now) }, to: folder, in: &folders, now: now)
        #expect(FolderMemory(folders, folder).own.count == OwnChange.most)
    }

    @Test("US-40/AC2, AC10: ages in words, and nothing of the future fades")
    func ages() throws {
        let zone = try #require(TimeZone(identifier: "Europe/Amsterdam"))
        let noon = try Date("2026-03-10T11:00:00Z", strategy: .iso8601)
        func days(_ text: String) throws -> Int { LensRule.days(try Date(text, strategy: .iso8601), now: noon, zone: zone) }
        // Days of the calendar: late yesterday is a day ago, also over the change of the clock.
        #expect(try days("2026-03-10T00:00:00Z") == 0 && days("2026-03-09T22:59:00Z") == 1 && days("2026-03-10T12:00:00Z") == -1)
        #expect(try days("2025-03-10T11:00:00Z") == 365)
        let words = [-1, 0, 1, 2, 59, 60, 729, 730, 1100].map { LensRule.age($0) }
        #expect(words.map(\.key) == ["age.future", "age.today", "age.days.one", "age.days", "age.days", "age.months", "age.months", "age.years", "age.years"])
        #expect(words.map(\.count) == [0, 0, 1, 2, 59, 1, 23, 2, 3])
        #expect([-1, 0, 365, 900].map(LensRule.fading) == [0, 0, 1, 1] && LensRule.fading(73) == 0.2)
    }

    @Test("US-40/AC1, AC9: bars in proportion to the largest item")
    func bars() {
        #expect([100, 50, 0].map { LensRule.bar($0, largest: 100) } == [1, 0.5, 0])
        #expect(LensRule.bar(nil, largest: 100) == nil && LensRule.bar(0, largest: 0) == 0)
    }

    @Test("US-40/AC13: the most faded row can be read in all themes, on every ground a row has")
    func contrast() {
        for name in ThemeName.allCases {
            for look in [false, true] {
                let theme = ThemeValues(name, MacLook(isDark: look), hasOwnPicture: false)
                for back in [theme.window, theme.selection, theme.hover] {
                    let ground = back.over(theme.window)
                    let least = theme.text.leastStrength(on: ground, contrast: ThemeValues.least)
                    #expect(theme.text.over(ground, strength: least).contrast(with: ground) >= ThemeValues.least)
                    #expect(least < 1, "\(name): nothing can fade")
                }
            }
        }
    }

    @Test("US-42/AC1, AC5, AC8: where the duck stands, and when it comes to a copy")
    func duck() {
        #expect(Duck.isInPane(items: 0, hasFilter: false, isTrash: false, height: 260))
        #expect(!Duck.isInPane(items: 0, hasFilter: true, isTrash: false, height: 900) && !Duck.isInPane(items: 0, hasFilter: false, isTrash: true, height: 900))
        #expect(!Duck.isInPane(items: 1, hasFilter: false, isTrash: false, height: 900) && !Duck.isInPane(items: 0, hasFilter: false, isTrash: false, height: 259))
        #expect(!Duck.isAtCopy(seconds: 9.9) && Duck.isAtCopy(seconds: 10))
    }

    @Test("US-43/AC5, AC8: the three new settings are on until the user switches them off")
    func settings() {
        var document = DataDocument(.settings)
        let start = Preferences(document)
        #expect(start.compareButton && start.changeMarks && start.zipInWerf)
        for name in ["compareButton", "changeMarks", "zipInWerf"] { document.set(DataEntry(id: name, ["value": .bool(false)]), now: now) }
        let off = Preferences(document)
        #expect(!off.compareButton && !off.changeMarks && !off.zipInWerf)
    }

    @Test("US-37/AC28: a tab that showed a zip comes back in its folder, with the zip selected")
    func zipTab() {
        var window = WindowState(left: path("home"), right: path("home"))
        window.left = .init(tabs: [.init(folder: path("home"), selected: "z.zip")])
        var document = DataDocument(.window)
        window.write(to: &document, now: now)
        var again = WindowState(left: path("x"), right: path("x"))
        again.read(document)
        #expect(again.left.tabs.map(\.selected) == ["z.zip"])
    }

    @Test("SCREENS 9: the new commands have a text, and none has a key at the start")
    func commands() throws {
        let place = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Sources/Werf/Resources/texts.json")
        let texts = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: place))
        let new: [Command] = [.compare, .makeSame, .zip, .unzip, .lensSize, .lensAge, .lensGit, .boatZip]
        for command in new {
            #expect(texts[command.textKey] != nil, "\(command)")
            #expect(KeyMap(changes: [:])[command] == nil, "\(command)")
        }
    }
}
