import Foundation
import Testing

@testable import WerfCore

private let now = Date(timeIntervalSince1970: 1_766_500_000)

@Suite("The boat (US-15)")
struct BoatTests {
    @Test("AC2, AC12: each item once; what the user puts there is the user's own")
    func load() {
        var file = DataDocument(.stack)
        #expect(file.load([path("a"), path("b"), path("a"), .root], byClaude: true, now: now) == [path("a"), path("b")])
        #expect(file.load([path("a"), path("c")], byClaude: false, now: now) == [path("c")])
        #expect(file.boat == [BoatItem(path: path("a")), BoatItem(path: path("b"), isByClaude: true), BoatItem(path: path("c"))])
        // A session does not take over what is the user's.
        #expect(file.load([path("c")], byClaude: true, now: now).isEmpty && !file.boat[2].isByClaude)
        file.unload([path("a"), path("zz")])
        #expect(file.boat.map(\.path) == [path("b"), path("c")])
    }

    @Test("Entries that are no path do not count")
    func odd() {
        let file = document(.stack, DataEntry(id: "x"), DataEntry(id: "/a"), DataEntry(id: "y", ["path": "/a"]), DataEntry(id: "/"))
        #expect(file.boat.map(\.path) == [path("a")])
    }

    @Test("AC11: six pictures, by the total size", arguments: [
        (0, 0, BoatDepth.empty), (1, 0, .upTo10MB), (1, 10_000_000, .upTo10MB), (1, 10_000_001, .upTo100MB),
        (2, 100_000_001, .upTo1GB), (1, 1_000_000_001, .upTo10GB), (1, 10_000_000_001, .more),
    ] as [(Int, Int64, BoatDepth)])
    func depth(_ count: Int, _ bytes: Int64, _ depth: BoatDepth) { #expect(BoatDepth(count: count, bytes: bytes) == depth) }

    @Test("Every depth has a picture of its own")
    func pictures() {
        let folder = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Sources/Werf/Resources")
        for depth in BoatDepth.allCases { #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(depth.picture).png").path)) }
        #expect(Set(BoatDepth.allCases.map(\.picture)).count == 6)
    }
}

@Suite("Paths at a prompt (6.7)")
struct PlacingTests {
    @Test("US-17/AC5: absolute, in single quotes, one space between them")
    func quotes() {
        #expect(PathText.quoted([path("a b"), path("it's")]) == "'/a b' '/it'\\''s'")
        #expect(PathText.quoted([path("$(touch x)")]) == "'/$(touch x)'")
        #expect(PathText.markedPaste("x") == "\u{1B}[200~x\u{1B}[201~")
    }

    @Test("NAT-18: a paste cannot end itself; tabs and line ends stay", arguments: ["\u{1B}", "\u{9B}", "\u{03}", "\u{1B}\u{1B}", "\u{7F}"])
    func paste(_ odd: String) {
        #expect(PathText.pasted("a\(odd)[201~\r\nb\tc\nd", isMarked: true) == "\u{1B}[200~a[201~\rb\tc\rd\u{1B}[201~")
        #expect(PathText.pasted("a\(odd)é\n", isMarked: false) == "aé\r")
        #expect(PathText.markedPaste("a\(odd)[201~") == "\u{1B}[200~a[201~\u{1B}[201~")
    }

    @Test("US-17/AC12: a name that could act as a key is never placed", arguments: ["a\nb", "a\rb", "a\u{1B}b", "a\u{7F}", "a\u{2028}b", "a\u{85}"])
    func keys(_ name: String) {
        #expect(PathText.couldActAsKey(path(name)))
        #expect(Placement.atClaude([path("ok"), path(name)], state: .turn, marksPaste: true) == .copiedForName(name))
        #expect(Placement.atShell([path(name)], program: nil) == .copiedForName(name))
    }

    @Test("US-17/AC6, AC14, AC16: only where no question can be open")
    func states() {
        func at(_ state: SessionState, _ marks: Bool = true) -> Placement { .atClaude([path("a")], state: state, marksPaste: marks) }
        #expect(at(.turn) == .place && at(.working) == .place && at(.asks) == .copiedForQuestion)
        #expect(at(.unknown) == .copiedUnsure && at(.finished) == .copiedUnsure && at(.turn, false) == .copiedUnsure)
        #expect(Placement.atShell([path("a")], program: nil) == .place && Placement.atShell([path("a")], program: "vim") == .copiedForProgram("vim"))
    }

    @Test("Each way has its message")
    func messages() {
        let ways: [Placement] = [.copiedForName("a\nb"), .copiedForQuestion, .copiedUnsure, .copiedForProgram("vim")]
        #expect(ways.compactMap { $0.message(appTexts, count: 1, session: "s")?.key } == ["low.nameCopied.one", "low.asksCopied.one", "low.unsureCopied.one", "low.programCopied.one"])
        #expect(ways.compactMap { $0.message(appTexts, count: 3, session: "s")?.key } == ["low.nameCopied", "low.asksCopied", "low.unsureCopied", "low.programCopied"])
        #expect(Placement.place.message(appTexts, count: 1, session: "s") == nil)
    }
}

@Suite("The lower area (US-16)")
struct LowerAreaTests {
    @Test("AC1, AC9, AC21: hidden at the first start; tabs, halves and sizes come back")
    func restart() {
        var area = LowerArea()
        var file = DataDocument(.window)
        area.read(file)
        #expect(!area.isShown && area.height == nil)
        area.isShown = true
        area.halves = [
            .init(tabs: [LowerTab(id: "1", kind: .terminal, folder: path("a"), stays: true), LowerTab(id: "2", kind: .terminal, folder: path("b"))], front: 1),
            .init(tabs: [LowerTab(id: "3", kind: .claude, folder: path("c"), conversation: "x")]),
        ]
        area.drag(top: 300, in: 900)
        area.drag(divider: 400, in: 1005, divider: 5)
        area.write(to: &file, now: now)
        var back = LowerArea()
        back.read(file)
        #expect(back == area && back.leftWidth(in: 1005, divider: 5) == 400)
        back.halves[0].tabs.removeFirst()
        back.write(to: &file, now: now)
        #expect(file["1"] == nil && file["2"] != nil)
        // A half without a tab is no half, and without any tab nothing is shown.
        back.halves = [.init(), .init(tabs: [LowerTab(id: "3", kind: .claude, folder: path("c"))])]
        back.write(to: &file, now: now)
        area.read(file)
        #expect(area.halves.count == 1 && area.isShown)
        area.halves = [.init()]
        area.write(to: &file, now: now)
        area.read(file)
        #expect(!area.isShown)
    }

    @Test("US-57/AC3: that a session ended comes back, and a file of an older Werf says nothing about it")
    func ended() {
        var file = DataDocument(.window)
        var area = LowerArea()
        area.isShown = true
        area.halves = [.init(tabs: [LowerTab(id: "1", kind: .claude, folder: path("a"), hasEnded: true), LowerTab(id: "2", kind: .claude, folder: path("b"))])]
        area.write(to: &file, now: now)
        #expect(file["2"]?["ended"] == nil)
        var back = LowerArea()
        back.read(file)
        #expect(back.halves[0].tabs.map(\.hasEnded) == [true, false])
        back.halves[0].tabs[0].hasEnded = false
        back.write(to: &file, now: now)
        area.read(file)
        #expect(!area.halves[0].tabs[0].hasEnded)
    }

    @Test("US-58: where a dragged tab lands")
    func order() {
        let middles = [50.0, 150, 250]
        #expect([0, 60, 151, 400].map { TabOrder.gap(at: $0, middles: middles) } == [0, 1, 2, 3])
        #expect([0, 1, 2, 3].map { TabOrder.place(of: 1, into: $0) } == [0, nil, nil, 2])
    }

    @Test("US-54/AC3: the own name and the last session name of a tab come back, and go when they are taken away")
    func names() {
        var file = DataDocument(.window)
        var area = LowerArea()
        area.isShown = true
        area.halves = [.init(tabs: [LowerTab(id: "1", kind: .claude, folder: path("a"), name: "Kade", sessionName: "Status"), LowerTab(id: "2", kind: .terminal, folder: path("b"))])]
        area.write(to: &file, now: now)
        var back = LowerArea()
        back.read(file)
        #expect(back.halves[0].tabs.map(\.name) == ["Kade", nil] && back.halves[0].tabs.map(\.sessionName) == ["Status", nil])
        back.halves[0].tabs[0].name = nil
        back.write(to: &file, now: now)
        area.read(file)
        #expect(area.halves[0].tabs[0].name == nil && area.halves[0].tabs[0].sessionName == "Status")
    }

    @Test("US-54/AC4, AC7: a name is one line without control characters, and spaces alone are no name", arguments: [
        ("  Kade ", "Kade"), ("", nil), (" \t\n", nil), ("a\nb", "a b"), ("a\u{1B}b", "a b"), (String(repeating: "x", count: 90), String(repeating: "x", count: 80)),
    ] as [(String, String?)])
    func cleaned(_ typed: String, _ name: String?) { #expect(LowerTab.cleaned(typed) == name) }

    @Test("Odd values in the file")
    func odd() {
        var area = LowerArea()
        area.read(document(.window, DataEntry(id: "lower", ["shown": .bool(true), "height": .int(3), "leftShare": .number(7), "halves": .int(9)]),
            DataEntry(id: "t", ["half": .int(0), "kind": "other", "folder": "/a"])))
        #expect(area.height == nil && area.leftShare == 0.5 && area.halves.count == 1 && !area.isShown)
    }

    @Test("AC22: a third of the height, within limits")
    func sizes() {
        var area = LowerArea()
        #expect(area.height(in: 900) == 300 && area.height(in: 300) == 120 && area.height(in: 200) == 40)
        area.drag(top: 5000, in: 900)
        #expect(area.height(in: 900) == 740)
        area.drag(top: 1, in: 900)
        #expect(area.height(in: 900) == LowerArea.leastHeight && area.leftWidth(in: 700, divider: 5) == 700)
        area.halves.append(.init())
        area.drag(divider: 0, in: 1005, divider: 5)
        #expect(area.leftWidth(in: 1005, divider: 5) == LowerArea.leastWidth)
    }

    @Test("US-60/AC5: the third part keeps its width, and none gets too narrow")
    func thirdPart() {
        var area = LowerArea()
        area.isShown = true
        area.halves = ["1", "2", "3"].map { .init(tabs: [LowerTab(id: $0, kind: .info)]) }
        #expect(area.thirdWidth(in: 1602, divider: 1) == 401 && area.leftWidth(in: 1602, divider: 1) == 600)
        area.drag(third: 1102, in: 1602, divider: 1)
        #expect(area.thirdWidth(in: 1602, divider: 1) == 500)
        area.drag(divider: 700, in: 1602, divider: 1)
        #expect(area.leftWidth(in: 1602, divider: 1) == 700 && area.thirdWidth(in: 1602, divider: 1) == 500)
        area.drag(third: 0, in: 1602, divider: 1)
        #expect(area.thirdWidth(in: 1602, divider: 1) == 1120 && area.leftWidth(in: 1602, divider: 1) == LowerArea.leastWidth)
        area.drag(third: 5000, in: 1602, divider: 1)
        #expect(area.thirdWidth(in: 1602, divider: 1) == LowerArea.leastWidth)
        var file = DataDocument(.window)
        area.write(to: &file, now: now)
        var back = LowerArea()
        back.read(file)
        #expect(back == area)
        back.halves.removeLast()
        #expect(back.thirdWidth(in: 1602, divider: 1) == 0)
    }

    @Test("AC3, AC6, AC18: only an unpinned terminal with zsh goes along, and never to the Trash")
    func following() {
        let tab = LowerTab(kind: .terminal, folder: path("a"))
        #expect(Following.target(path("b"), isTrash: false, tab: tab, shell: "zsh") == path("b"))
        #expect(Following.target(path("b"), isTrash: false, tab: tab, shell: "bash") == nil)
        #expect(Following.target(path("b"), isTrash: true, tab: tab, shell: "zsh") == nil)
        var other = tab
        other.stays = true
        #expect(Following.target(path("b"), isTrash: false, tab: other, shell: "zsh") == nil)
        other = LowerTab(kind: .claude, folder: path("a"))
        #expect(Following.target(path("b"), isTrash: false, tab: other, shell: "zsh") == nil)
    }
}

@Suite("Keys while a program has the keyboard (NAVIGATION 5)")
struct TerminalKeyTests {
    private func key(_ text: String, _ map: KeyMap = KeyMap()) -> TerminalKey { TerminalKey(Shortcut(text: text)!, map) }

    @Test("The program gets every key without Cmd", arguments: ["esc", "tab", "return", "f5", "f6", "space", "ctrl+c", "ctrl+z", "opt+b", "shift+tab", "delete", "a", "ctrl+cmd+up"])
    func program(_ text: String) {
        #expect((key(text) == .program) == !text.contains("cmd"))
    }

    @Test("Cmd-C, Cmd-V and Cmd-A are for the text there")
    func text() { #expect(key("cmd+c") == .copyText && key("cmd+v") == .pasteText && key("cmd+a") == .selectText) }

    @Test("P7: no key changes a file from there", arguments: ["cmd+z", "cmd+x", "cmd+d", "cmd+b", "cmd+delete", "opt+cmd+delete", "shift+cmd+delete", "shift+cmd+n", "ctrl+cmd+c", "ctrl+cmd+m"])
    func nothing(_ text: String) { #expect(key(text) == .nothing) }

    @Test("Also when the user gave these actions another key")
    func moved() {
        let map = KeyMap(changes: ["trash": "cmd+u", "duplicate": "cmd+j"])
        #expect(key("cmd+u", map) == .nothing && key("cmd+d", map) == .nothing)
        for command in TerminalKey.dead { if let key = command.defaultKey, key.modifiers.contains(.command) { #expect(TerminalKey(key, KeyMap()) != .werf(command)) } }
    }

    @Test("Werf keeps its own keys", arguments: [
        ("cmd+k", Command.oneBar), ("cmd+j", .lowerArea), ("opt+cmd+j", .newClaude), ("cmd+t", .newTab), ("cmd+w", .closeTab),
        ("ctrl+tab", .nextTab), ("ctrl+shift+tab", .previousTab), ("ctrl+cmd+up", .previousArea), ("ctrl+cmd+down", .nextArea),
    ])
    func werf(_ text: String, _ command: Command) { #expect(key(text) == .werf(command)) }

    @Test("Keys of macOS stay with macOS")
    func macOS() { #expect(key("cmd+q") != .program && key("cmd+q") != .nothing) }
}

@Suite("Every command has its texts and its place")
struct CommandTextTests {
    @Test("A title for each command", arguments: Command.allCases)
    func title(_ command: Command) { #expect(appTexts.has(command.textKey), "\(command.textKey)") }

    @Test("Cmd-B, Cmd-J and Option-Cmd-J stand once")
    func keys() {
        for text in ["cmd+b", "cmd+j", "opt+cmd+j"] {
            #expect(Command.allCases.filter { $0.defaultKey == Shortcut(text: text) }.count == 1)
        }
    }
}

@Suite("The differences of a text (6.6)")
struct LineDiffTests {
    private func marks(_ old: String, _ new: String) -> String {
        LineDiff(old: old, new: new).lines.map { line in
            let mark = switch line.mark { case .same: " "; case .old: "-"; case .new: "+"; case .gap: "…" }
            return mark + line.text
        }.joined(separator: "|")
    }

    @Test("US-21/AC2: the old and the new lines, with a little around them")
    func changed() {
        #expect(marks("1\n2\n3", "1\ntwo\n3") == " 1|-2|+two| 3")
        #expect(marks("a", "a") == "" && marks("a\nb", "a") == " a|-b")
        let old = (1...20).map(String.init).joined(separator: "\n")
        #expect(marks(old, old.replacing("10\n", with: "x\n")) == "…| 7| 8| 9|-10|+x| 11| 12| 13")
        #expect(marks("a\nb\nc\nd", "a\nc\nx\nd") == " a|-b| c|+x| d")
    }

    @Test("A large change is shown as all old and then all new")
    func large() {
        let old = (0..<2100).map { "a\($0)" }.joined(separator: "\n"), new = (0..<2100).map { "b\($0)" }.joined(separator: "\n")
        let lines = LineDiff(old: old, new: new).lines
        #expect(lines.count == 4200 && lines[0].mark == .old && lines[4199].mark == .new)
        #expect(LineDiff.text(Data([65, 0])) == nil && LineDiff.text(Data([0xFF, 0xFE, 0x41])) == nil && LineDiff.text(Data("é".utf8)) == "é")
    }
}
