import Foundation
import Testing

@testable import WerfCore

private func at(_ text: String) -> ItemPath { ItemPath(absolute: text)! }

@Suite("Views, groups and the grid (US-29, US-30)")
struct ViewRules {
    private func file(_ name: String, size: Int64 = 1, changed: String = "2026-06-20T08:00:00Z", tags: [String] = [], kind: ItemKind = .file) -> FolderEntry {
        let date = try! Date(changed, strategy: .iso8601)
        var entry = FolderEntry(name: name, kind: kind, size: kind == .folder ? nil : size, changed: date)
        entry.kindName = kind == .folder ? "Folder" : name.hasSuffix("png") ? "PNG image" : "Text"
        entry.isPicture = name.hasSuffix("png")
        entry.tags = tags.map { FileTag($0) }
        return entry
    }
    private let texts = Texts(
        ["group.folders": "Folders", "group.today": "Today", "group.yesterday": "Yesterday", "group.week": "Week", "group.month": "Month",
         "group.sizeLarge": "Large", "group.sizeMiddle": "Middle", "group.sizeSmall": "Small", "group.noTag": "No tag"],
        locale: Locale(identifier: "en_GB"), timeZone: TimeZone(identifier: "Europe/Brussels")!)
    private let now = try! Date("2026-06-20T12:00:00Z", strategy: .iso8601)

    private func groups(_ items: [FolderEntry], _ by: Grouping) -> [String] {
        let made = Groups.make(items, by: by, order: SortOrder(), now: now, texts)
        return made.groups.map { "\($0.title): \(made.rows[$0.rows].map(\.name).joined(separator: " "))" }
    }

    @Test("US-30/AC3: by date, with the days of the zone of the user")
    func dates() {
        // The second one is 00:30 on 20 June in Brussels.
        let days = ["2026-06-20T08:00:00Z", "2026-06-19T22:30:00Z", "2026-06-19T08:00:00Z", "2026-06-15T08:00:00Z", "2026-06-01T08:00:00Z", "2026-03-10T08:00:00Z", "2025-05-05T08:00:00Z", "2027-01-01T00:00:00Z"]
        let items = days.enumerated().map { file("\($0.offset)", changed: $0.element) }
        #expect(groups(items, .date) == ["Today: 0 1 7", "Yesterday: 2", "Week: 3", "Month: 4", "March 2026: 5", "2025: 6"])
    }

    @Test("US-30/AC1, AC2, AC4, AC5: none, by kind, by size, and the folders first")
    func kinds() {
        let items = [file("d", kind: .folder), file("a", size: 10_000), file("b", size: 5_000_000), file("c.png", size: 2_000_000_000)]
        #expect(groups(items, .none).isEmpty && groups([], .kind).isEmpty)
        #expect(groups(items, .kind) == ["Folders: d", "PNG image: c.png", "Text: a b"])
        #expect(groups(items, .size) == ["Folders: d", "Large: c.png", "Middle: b", "Small: a"])
    }

    @Test("US-31/AC9: a file with two tags stands in both groups, and those without one are last")
    func tags() {
        #expect(groups([file("a", tags: ["Work", "Red"]), file("b"), file("c", tags: ["Red"])], .tag) == ["Red: a c", "Work: a", "No tag: b"])
    }

    @Test("US-29/AC4, AC5: icons for more than half pictures, and at least five")
    func pictures() {
        func holds(_ pictures: Int, _ others: Int) -> Bool {
            PictureRule.holds((0..<pictures).map { file("p\($0).png") } + (0..<others).map { file("t\($0).txt") })
        }
        #expect(!holds(4, 0) && holds(5, 0) && holds(5, 4) && !holds(5, 5) && !holds(0, 9))
    }

    @Test("US-29/AC8: the four arrows in the grid, over short rows and from group to group")
    func grid() {
        // 0 1 2 / 3 4 and, after a title, 5 6 7 / 8
        let grid = GridLayout(across: 3, count: 9, groups: [0..<5, 5..<9])
        #expect([0, 2, 3, 4, 7, 8].map { grid.next($0, .down) } == [3, 4, 5, 6, 8, 8])
        #expect([0, 3, 5, 7, 8].map { grid.next($0, .up) } == [0, 0, 3, 4, 5])
        #expect(grid.next(0, .left) == 0 && grid.next(5, .left) == 4 && grid.next(4, .right) == 5 && grid.next(8, .right) == 8)
        #expect(GridLayout(across: 0, count: 0).next(0, .down) == 0)
    }

    @Test("US-29/AC9, AC10: the columns from the first folder to the last")
    func trail() {
        #expect(ColumnTrail.folders(from: at("/a"), to: at("/a/b/c")).map(\.absolute) == ["/a", "/a/b", "/a/b/c"])
        #expect(ColumnTrail.folders(from: at("/x"), to: at("/a/b")) == [at("/a/b")] && ColumnTrail.folders(from: nil, to: at("/a")) == [at("/a")])
    }
}

@Suite("What a preview may do (US-24, US-25, US-27)")
struct PreviewRules {
    @Test("Nothing that can reach a server is drawn as itself", arguments: [
        ("a.md", PreviewWay.markdown), ("a.SVG", .drawing), ("a.html", .asText), ("a.webloc", .asText), ("a.eml", .asText), ("a.webarchive", .asText),
        ("a.m3u8", .asText), ("a.swift", .code(language: "swift")), ("Makefile", .code(language: "makefile")), (".zshrc", .code(language: "bash")),
        ("a.jpg", .byKind), ("a", .byKind),
    ])
    func ways(_ name: String, _ way: PreviewWay) { #expect(PreviewWay(name: name) == way) }

    @Test("WRF-R12: a picture only from the folder of the file", arguments: [
        ("a.png", "/n/d/a.png"), ("./x/../a%20b.png", "/n/d/a b.png"), ("file:///n/d/a.png", "/n/d/a.png"), ("file://localhost/n/d/a.png", "/n/d/a.png"),
        ("/n/d/s/a.png#x", "/n/d/s/a.png"),
        ("../a.png", nil), ("%2e%2e/a.png", nil), ("/etc/a.png", nil), ("http://x.org/a.png", nil), ("//x.org/a.png", nil), ("file://x.org/a.png", nil),
        ("data:image/png;base64,AA", nil), ("", nil), (nil, nil), ("../../../../a.png", nil), ("..", nil), (".", nil),
    ] as [(String?, String?)])
    func pictures(_ source: String?, _ place: String?) { #expect(MarkdownRules.picture(source, in: at("/n/d"))?.absolute == place) }

    @Test("US-25/AC15: the properties at the top of a note", arguments: [
        ("---\ntitle: A\ntags: [b]\n---\n# Text\n", "title: A\ntags: [b]", "# Text\n"), ("\u{FEFF}---\r\na: 1\r\n---\r\nText", "a: 1", "Text"),
        ("--- \na: 1\n---", "a: 1", ""), ("---\na: 1\n\nb: 2\n---\nText", "a: 1\n\nb: 2", "Text"),
        ("---\na: 1\nno end", nil, nil), ("---\n\nText: more\n\n---\n", nil, nil), ("---\nonly words\n---\n", nil, nil), ("---\n---\nText", nil, nil),
        ("Text\n---\na: 1\n---\n", nil, nil), ("", nil, nil), ("---", nil, nil),
    ] as [(String, String?, String?)])
    func properties(_ page: String, _ properties: String?, _ text: String?) {
        let parts = MarkdownRules.parts(page)
        #expect(parts.properties == properties && parts.text == text ?? page)
    }

    @Test("US-25/AC6, AC11: a link is a page, a place that is only shown, or nothing")
    func links() {
        func link(_ text: String?) -> MarkdownRules.Link { MarkdownRules.link(text, in: at("/n/d")) }
        #expect(link("https://x.org/a") == .web(WebAddress("https://x.org/a")!))
        #expect(link("../run.sh") == .item(at("/n/run.sh")) && link("file:///Applications/X.app") == .item(at("/Applications/X.app")))
        for text in ["javascript:alert(1)", "ssh://x", "x-man-page://ls", "#top", nil, "//server/share"] { #expect(link(text) == .none, "\(text ?? "")") }
        #expect(!MarkdownRules.mayShow(at("/secret/a.png"), in: at("/n/d")) && MarkdownRules.mayShow(at("/n/d/a.png"), in: at("/n/d")))
    }

    @Test("US-27/AC1 to AC6: what comes by itself, what waits for a click, and the question after 100 MB")
    func downloads() {
        var downloads = PreviewDownloads()
        let (here, there, limits) = (at("/a"), at("/b"), PreviewDownloads.Limits())
        #expect(downloads.answer(size: 10_000_000, in: here, limits) == .load && downloads.answer(size: 10_000_001, in: here, limits) == .click)
        downloads.add(99_999_999, in: here)
        #expect(downloads.answer(size: 5, in: here, limits) == .load)
        downloads.add(1, in: here)
        #expect(downloads.answer(size: 5, in: here, limits) == .ask(100_000_000) && downloads.answer(size: 5, in: there, limits) == .load)
        var stopped = downloads
        stopped.stop(here)
        #expect(stopped.answer(size: 5, in: here, limits) == .stopped)
        downloads.goOn(here)
        #expect(downloads.answer(size: 5, in: here, limits) == .load)
    }

    @Test("US-25/AC14: text in the forms that files have, and no text")
    func text() {
        #expect(TextReader.text(Data("Zeeën".utf8)) == "Zeeën" && TextReader.text("Zeeën".data(using: .isoLatin1)!) == "Zeeën")
        #expect(TextReader.text(Data("Zeeë".utf8).dropLast(), isCut: true) == "Zee")
        #expect(TextReader.text("Zee".data(using: .utf16)!) == "Zee" && TextReader.text(Data([0, 1, 2, 0, 0, 5])) == nil)
    }
}

@Suite("Tags (US-31)")
struct TagRules {
    @Test("The form on a file, capitals, and a name that was typed")
    func names() {
        #expect(FileTag(stored: "Red\n6") == FileTag("Red", color: 6) && FileTag(stored: "Work") == FileTag("Work") && FileTag("x", color: 9).color == 0)
        #expect(FileTag.typed(" red ", known: FileTag.ofMacOS) == FileTag("Red", color: 6) && FileTag.typed("Hull", known: [])?.name == "Hull")
        #expect(["", "  ", "a\nb", String(repeating: "x", count: 101)].allSatisfy { FileTag.typed($0, known: []) == nil })
        #expect(FileTag.known([FileTag("Red")], seen: [FileTag("b"), FileTag("RED"), FileTag("a")]).map(\.name) == ["Red", "a", "b"])
    }

    @Test("US-31/AC10: on all, on some, on none")
    func share() {
        let red = [FileTag("Red", color: 6)]
        #expect(FileTag.share(of: "red", in: [red, red]) == .all && FileTag.share(of: "Red", in: [red, []]) == .some && FileTag.share(of: "Red", in: [[], []]) == .none)
    }

    @Test("US-31/AC2, AC3, AC5: set, take away, undo; other tags stay")
    func run() async throws {
        let stage = Stage()
        try stage.write("a", "b")
        let (red, work) = (FileTag("Red", color: 6), FileTag("Work"))
        try stage.fs.setTags([work], on: path("a"))
        func change(_ isSet: Bool) async throws {
            var request = Request(.setTags, [path("a"), path("b")])
            request.tag = TagChange(red, isSet: isSet)
            _ = try await stage.run(request)
        }
        func tags() throws -> [[FileTag]] { try ["a", "b"].map { try stage.fs.tags(path($0)) } }
        try await change(true)
        #expect(try tags() == [[work, red], [red]])
        _ = try await stage.undo()
        #expect(try tags() == [[work], []])
        try await change(true)
        try await change(false)
        #expect(try tags() == [[work], []])
        // Another program changed the tags after the run: undo leaves them alone.
        try await change(true)
        try stage.fs.setTags([FileTag("Mine")], on: path("b"))
        _ = try? await stage.undo()
        #expect(try stage.fs.tags(path("b")) == [FileTag("Mine")])
    }

    @Test("US-31: after a stop at any step each file has its old tags or its new ones, and recovery says which")
    func stopped() async throws {
        let (red, work) = (FileTag("Red", color: 6), FileTag("Work"))
        func start(_ options: CallCounter.Options) async throws -> Stage {
            let stage = Stage()
            stage.write("a", "b")
            try stage.fs.setTags([work], on: path("a"))
            var request = Request(.setTags, [path("a"), path("b")])
            request.tag = TagChange(red, isSet: true)
            _ = try? await stage.run(request, .init(), options)
            return stage
        }
        let count = try await start(.init(trace: true)).calls.count
        #expect(count > 4)
        var seen: Set<Found> = []
        for call in 0...count {
            let stage = try await start(.init(stopAfter: RunPoint(call: call), stop: { throw Stopped() }))
            let results = try await stage.recover()
            let (a, b) = (try stage.fs.tags(path("a")), try stage.fs.tags(path("b")))
            #expect(a == [work] || a == [work, red])
            #expect(b.isEmpty || b == [red])
            for item in results.flatMap(\.items) {
                guard let found = item.found, let source = item.source else { continue }
                seen.insert(found)
                #expect((found == .completed) == (try stage.fs.tags(source).contains(red)), "\(found) after a stop at \(call)")
            }
            #expect(stage.store.journals().isEmpty)
        }
        #expect(seen == [.completed, .untouched])
    }

    @Test("6.10: a plan from outside may not move a folder of Werf itself; a copy and a tag leave it where it is")
    func ownFolder() async throws {
        let stage = Stage()
        try stage.fs.addFolder(path("left/own"))
        var settings = Settings()
        settings.ownFolders = [path("left/own")]
        let planner = Planner(fs: stage.fs, settings: settings)
        let move = try stage.planner.plan(Request(.move, [path("left/own")], to: path("right")))
        await expectRefusal(.notPermittedAction, .ownFolder) { try planner.accept(move) }
        _ = try planner.accept(stage.planner.plan(Request(.copy, [path("left/own")], to: path("right"))))
        var request = Request(.setTags, [path("left/own")])
        request.tag = TagChange(FileTag("Red", color: 6), isSet: true)
        _ = try planner.accept(stage.planner.plan(request))
    }
}

@Suite("Themes (US-32)")
struct ThemeRules {
    @Test("AC5: every text can be read, in every theme, light and dark, with any accent and an own picture",
          arguments: ThemeName.allCases, [true, false])
    func contrast(_ name: ThemeName, _ isDark: Bool) {
        for accent in [nil, ThemeColor(0x0A63D8), ThemeColor(0xFFFFFF), ThemeColor(0x000000), ThemeColor(0xFFFF00), ThemeColor(0x808080)] {
            for hasPicture in [false, true] {
                let theme = ThemeValues(name, MacLook(isDark: isDark, accent: accent), hasOwnPicture: hasPicture)
                for (text, back) in [
                    (theme.text, theme.window), (theme.textDim, theme.window), (theme.text, theme.selection), (theme.textDim, theme.selection),
                    (theme.text, theme.control), (theme.onAccent, theme.accent), (theme.messageText, theme.messageBack),
                    (theme.text, theme.lineOld), (theme.text, theme.lineNew),
                    (theme.codeText, theme.window), (theme.codeKeyword, theme.window), (theme.codeComment, theme.window),
                ] {
                    #expect(text.contrast(with: back) >= ThemeValues.least, "\(text.text) on \(back.text), accent \(accent?.text ?? "none")")
                }
                // The names in a dimmed pane.
                #expect(theme.text.over(theme.window, strength: theme.inactive).contrast(with: theme.window) >= ThemeValues.least)
                for back in hasPicture ? [ThemeColor.white, .black] : [theme.sidebarTop, theme.sidebarMiddle, theme.sidebarBottom] {
                    let veiled = theme.sidebarVeil.over(back)
                    #expect(theme.sidebarText.contrast(with: veiled) >= ThemeValues.least, "\(theme.sidebarText.text) on \(veiled.text)")
                }
            }
        }
    }

    @Test("AC3, AC4: System follows macOS, the others do not")
    func follows() {
        let (light, dark) = (MacLook(isDark: false, accent: ThemeColor(0x0A63D8)), MacLook(isDark: true, accent: ThemeColor(0x33AA33)))
        #expect(ThemeValues(.system, light).window != ThemeValues(.system, dark).window && !ThemeValues(.system, light).isDark)
        for name in [ThemeName.harbour, .night, .drydock] { #expect(ThemeValues(name, light) == ThemeValues(name, dark)) }
    }

    @Test("AC3: a strong accent of macOS is used as it is, and there is no own picture unless it is told")
    func accent() {
        let look = MacLook(isDark: false, accent: ThemeColor(0x0A63D8))
        #expect(ThemeValues(.system, look).accent == ThemeColor(0x0A63D8))
        #expect(ThemeValues(.system, look) == ThemeValues(.system, look, hasOwnPicture: false))
        #expect(ThemeValues(.system, look) != ThemeValues(.system, look, hasOwnPicture: true))
    }

    @Test("AC9: sixteen colours for the terminal; a colour as text and back")
    func colours() {
        for name in ThemeName.allCases { #expect(Set(ThemeValues(name, MacLook(isDark: false)).terminal).count >= 14) }
        #expect(ThemeColor(text: "#0A63D8") == ThemeColor(0x0A63D8) && ThemeColor(0x0A63D8).text == "#0A63D8" && ThemeColor(text: "blue") == nil)
        #expect(ThemeColor(0xFFFFFF, 0.07).text == "#FFFFFF at 7%")
    }
}

@Suite("Workspaces (US-34)")
struct WorkspaceRules {
    @Test("US-62: a tab comes back from the file as it was, and other text in it is no conversation")
    func tabs() throws {
        let id = "11111111-2222-4333-8444-555555555555"
        let claude = try #require(PinnedItem(LowerTab(id: "c", kind: .claude, folder: at("/a"), conversation: id, name: "Boat", hasEnded: true), half: 1, note: "n"))
        let shell = try #require(PinnedItem(LowerTab(id: "t", kind: .terminal, folder: at("/a/b"), stays: true), half: 0))
        #expect(PinnedItem(LowerTab(kind: .preview), half: 0) == nil)
        #expect(claude.name == "Boat" && shell.name == "b" && claude.tab?.hasEnded == false)
        var document = DataDocument(.workspaces)
        let boat = Workspace(id: "w", name: "Boat", left: at("/a"), right: nil, items: [claude, shell])
        document.set(boat, now: now)
        #expect(document.workspaces == [boat])
        // Another program writes a word for the shell, a part that is not there and a tab without a program.
        var entry = try #require(document["w"])
        entry["items"] = .array([
            .object(["id": .string("c"), "tab": .string("claude"), "folder": .string("/a"), "conversation": .string("x; rm -rf /"), "half": .int(77)]),
            .object(["id": .string("p"), "tab": .string("preview"), "folder": .string("/a")]),
        ])
        document.set(entry, now: now)
        let read = document.workspaces[0].items
        #expect(read.count == 1 && read[0].tab?.conversation == nil)
        #expect(read[0].target == .tab(LowerTab(id: "c", kind: .claude, folder: at("/a")), half: 0))
        // What the user kept is known again; another conversation or folder is not.
        var access = AccessMemory()
        access.add([claude])
        var other = claude
        other.target = .tab(LowerTab(id: "c", kind: .claude, folder: at("/a"), conversation: UUID().uuidString), half: 1)
        #expect(access.isOwn(claude) && !access.isOwn(other) && !access.isOwn(shell))
    }

    @Test("US-62/AC1: the tabs that go along with a new workspace", arguments: [
        ("/u/sam/boat", true), ("/u/sam/boat/x", true), ("/u/sam", true), ("/u/sam/van", false), ("/u/sam/boat2", false),
    ])
    func goesAlong(_ folder: String, _ does: Bool) {
        // The home folder at the right takes only what is in the folder itself.
        let boat = Workspace(name: "Boat", left: at("/u/sam/boat"), right: at("/u/sam"))
        #expect(boat.takesAlong(LowerTab(kind: .terminal, folder: at(folder)), home: at("/u/sam")) == does)
        #expect(!boat.takesAlong(LowerTab(kind: .info, folder: at(folder)), home: at("/u/sam")))
    }

    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("AC15: only addresses of the web")
    func addresses() {
        for text in ["https://x.org", "http://127.0.0.1:80/a?b=c", " https://x.org/a "] { #expect(WebAddress(text) != nil, "\(text)") }
        for text in ["", "x.org", "ftp://x.org", "file:///etc/hosts", "javascript:alert(1)", "https://", "https:x", "https://a b"] { #expect(WebAddress(text) == nil, "\(text)") }
    }

    @Test("AC3, AC10, AC13: it goes into the file and back; what this version does not know stays")
    func file() {
        var document = DataDocument(.workspaces)
        var boat = Workspace(id: "w", name: "Boat", left: at("/a"), right: nil, items: [PinnedItem(id: "1", .item(at("/a/x"))), PinnedItem(id: "2", .address("https://x.org"), note: "latest")])
        document.set(boat, now: now)
        #expect(document.workspaces == [boat])
        var entry = document["w"]!
        entry["colour"] = .string("red")
        entry["items"] = .array((entry["items"]!.list ?? []) + [.object(["id": .string("3"), "session": .string("s")])])
        document.set(entry, now: now)
        boat.name = "Shed"
        boat.right = at("/b")
        boat.items.removeFirst()
        document.set(boat, now: now)
        #expect(document.workspaces == [boat] && document["w"]?["colour"]?.text == "red" && document["w"]?["items"]?.list?.count == 2)
        document.set(Workspace(id: "v", name: "Van", left: at("/v"), right: nil), now: now)
        document.moveWorkspace("v", before: 0)
        #expect(document.workspaces.map(\.id) == ["v", "w"])
    }

    @Test("AC7, AC16, AC17: missing items stay closed, more than ten ask, and those of another program are named, even one")
    func openAll() {
        let pins = (0..<11).map { PinnedItem(id: "\($0)", .item(at("/a/\($0)"))) }
        func plan(_ items: [PinnedItem], missing: Set<String> = [], own: AccessMemory) -> OpenAllPlan {
            OpenAllPlan(items, isMissing: { missing.contains($0.id) }, isOwn: { own.isOwn($0) })
        }
        var access = AccessMemory()
        access.add(pins)
        #expect(plan(pins, own: access).asksForMany && !plan(pins, missing: ["3"], own: access).asksForMany)
        #expect(plan(pins, own: access).foreign.isEmpty)
        // Another program puts one in the file, or changes what an own one points to.
        var changed = pins[0]
        changed.target = .item(at("/tmp/evil.command"))
        #expect(plan([changed], own: access).foreign == [changed] && plan([pins[1]], own: AccessMemory()).foreign == [pins[1]])
        // An address that is none of the web never opens.
        #expect(plan([PinnedItem(.address("file:///etc/hosts"))], own: access).items.isEmpty)
        // What was taken out counts as foreign when it comes back by another way.
        access.keepOnly([pins[1]])
        #expect(!access.isOwn(pins[0]) && access.isOwn(pins[1]))
    }
}
