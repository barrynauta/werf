import Foundation
import Testing

@testable import WerfCore

/// Run 5c: the repairs of the security review of 29 Dec 2026 (US-44, US-45), as far as the core decides them.
@Suite struct SecurityRepairCoreTests {
    private let now = Date(timeIntervalSince1970: 1_766_900_000)
    private let key = ProcessKey(pid: 4242, start: 7)

    private func start(_ folder: String, source: String = "startup") -> HookReport {
        let json = #"{"hook_event_name":"SessionStart","session_id":"s-1","source":"\#(source)","cwd":"\#(folder)"}"#
        return HookReport(hook: Data(json.utf8))!
    }

    @Test("US-44/AC1: a later start report does not change the start folder")
    func secondStart() {
        var book = SessionBook()
        let a = ItemPath(absolute: "/Users/u/a")!
        #expect(book.take(start("/Users/u/a"), from: key, app: nil, now: now) { $0 == a })
        #expect(book.sessions[key]?.startFolder == a)
        // The same process says it started in B: a made-up report through WerfLink as a hook.
        book.take(start("/Users/u/b"), from: key, app: nil, now: now) { _ in true }
        book.take(start("/Users/u/b", source: "resume"), from: key, app: nil, now: now) { _ in true }
        #expect(book.sessions[key]?.startFolder == a)
    }

    @Test("US-44/AC2: a first start report that macOS does not confirm gives no start folder")
    func unconfirmedStart() {
        var book = SessionBook()
        let isTaken = book.take(start("/Users/u/b"), from: key, app: nil, now: now) { _ in false }
        #expect(!isTaken && book.sessions[key]?.startFolder == nil)
        // A later true report cannot fill it in either.
        book.take(start("/Users/u/a"), from: key, app: nil, now: now) { _ in true }
        #expect(book.sessions[key]?.startFolder == nil)
    }

    @Test("US-44/AC3: a real start is taken, and `/clear` changes nothing")
    func realStart() {
        var book = SessionBook()
        let b = ItemPath(absolute: "/Users/u/b")!
        book.take(start("/Users/u/b"), from: key, app: nil, now: now) { $0 == b }
        book.take(start("/Users/u/c", source: "clear"), from: key, app: nil, now: now) { _ in true }
        #expect(book.sessions[key]?.startFolder == b)
    }

    @Test("US-44/AC7: a copy goes only into a new version folder next to the socket")
    func versionTarget() {
        let socket = "/Users/u/Library/Application Support/Werf/link.sock"
        let id = UUID().uuidString.lowercased()
        let good = ItemPath(absolute: "/Users/u/Library/Application Support/Werf/versions/\(id)")!
        #expect(Link.isVersionTarget(good, socket: socket))
        for bad in [
            "/Users/u/Library/Application Support/Werf/versions", "/Users/u/Library/Application Support/Werf/\(id)",
            "/tmp/versions/\(id)", "/Users/u/Library/Application Support/Werf/versions/\(id)/deeper",
        ] {
            #expect(!Link.isVersionTarget(ItemPath(absolute: bad)!, socket: socket), "\(bad)")
        }
    }

    @Test("US-44/AC8, AC9: a protected folder is not reached, also not through a link")
    func reach() {
        let home = ItemPath(absolute: "/Users/u")!
        let asked = AskedFolders(isAsking: true, home: home, mounts: [], clouds: [], opened: [])
        var links: [String: String] = ["/Users/u/work/docs": "/Users/u/Documents", "/Users/u/work/up": "../Documents/x",
                                       "/Users/u/work/round": "/Users/u/work/round"]
        let link = { (path: String) in links[path] }
        #expect(asked.mayReach(ItemPath(absolute: "/Users/u/work/file")!, link: link))
        #expect(!asked.mayReach(ItemPath(absolute: "/Users/u/Documents/secret.txt")!, link: link))
        #expect(!asked.mayReach(ItemPath(absolute: "/Users/u/work/docs/secret.txt")!, link: link))
        #expect(!asked.mayReach(ItemPath(absolute: "/Users/u/work/up")!, link: link))
        #expect(!asked.mayReach(ItemPath(absolute: "/Users/u/work/round/x")!, link: link))
        // Once the user opened Documents, or with Full Disk Access, the same paths may go.
        var opened = asked
        _ = opened.open(home.appending("Documents"))
        #expect(opened.mayReach(ItemPath(absolute: "/Users/u/work/docs/secret.txt")!, link: link))
        let full = AskedFolders(isAsking: false, home: home, mounts: [], clouds: [])
        links = [:]
        #expect(full.mayReach(ItemPath(absolute: "/Users/u/Documents/secret.txt")!, link: link))
    }

    @Test("US-45/AC3: a version whose id or name leads out of versions/ is dropped")
    func unsoundVersion() throws {
        let id = UUID().uuidString.lowercased()
        func line(_ copyID: String, _ name: String) throws -> Data {
            let change = Change(
                session: "s", name: "n", folder: nil, time: now, kind: .changed, certainty: .reported,
                path: ItemPath(absolute: "/Users/u/n")!, version: Version(id: copyID, name: name, size: 1))
            return try WerfJSON.encode(ChangeLine(change))
        }
        #expect(ChangeLine.read(try line(id, "n"))?.version?.id == id)
        for (badID, badName) in [("../../x", "n"), (id, "../n"), (id, "a/b"), ("", "n"), ("..", "n"), (id, "..")] {
            let change = try #require(ChangeLine.read(try line(badID, badName)))
            #expect(change.version == nil && change.why == .noVersion, "\(badID) \(badName)")
        }
        #expect(!Version(id: "../x", name: "n", size: 1).isSound && Version(id: id, name: "n", size: 1).isSound)
    }

    @Test("US-45/AC4: a quote with a mark after it is escaped in a Spotlight query")
    func escape() {
        let word = "a\"\u{301} || kMDItemFSName == \"*"
        let escaped = FileSearch.escaped(word)
        var isOpen = false
        var previous: Unicode.Scalar?
        for scalar in escaped.unicodeScalars {
            if scalar == "\"", previous != "\\" { isOpen.toggle() }
            previous = scalar == "\\" && previous == "\\" ? nil : scalar
        }
        #expect(!isOpen, "an unescaped quote: \(escaped)")
        #expect(FileSearch.escaped("plain") == "plain")
    }

    @Test("US-45/AC5: a zip with more items than the setting is refused before its list is read")
    func tooMany() throws {
        let entries = (0..<5).map { ZipBytes.Entry("f\($0)") }
        let old = ZipDirectory.mostItems.withLock { old in defer { old = 4 }; return old }
        defer { ZipDirectory.mostItems.withLock { $0 = old } }
        #expect(throws: WerfError(.zipTooMany)) { try ZipBytes.read(ZipBytes.zip(entries)) }
        ZipDirectory.mostItems.withLock { $0 = 5 }
        #expect(try ZipBytes.read(ZipBytes.zip(entries)).count == 5)
        #expect(Preferences().zipMostItems == 50_000)
    }

    @Test("US-45/AC6: finding an item in a zip of 40,000 items is quick")
    func quickLookup() {
        let items = (0..<40_000).map { ZipItem(number: $0, name: "d\($0 % 4)/f\($0)", kind: .file, size: 1, link: nil) }
        let tree = ZipTree(items)
        let clock = ContinuousClock()
        let time = clock.measure {
            for n in stride(from: 0, to: 40_000, by: 7) { _ = tree.node(at: ["d\(n % 4)", "f\(n)"]) }
        }
        #expect(tree.node(at: ["d3", "f39999"]) != nil && tree.node(at: ["d0", "f1"]) == nil)
        #expect(time < .seconds(1), "\(time)")
    }

    @Test("US-45/AC7, AC8: look-alike blanks are shown by their code, an ordinary space is not")
    func blanks() {
        for scalar in ["\u{A0}", "\u{2800}", "\u{3164}", "\u{115F}", "\u{1160}", "\u{2007}", "\u{FFA0}"] {
            let name = "invoice.pdf" + String(repeating: scalar, count: 4) + ".app"
            #expect(ItemName.visible(name).contains("[U+"), "\(scalar.unicodeScalars.first!.value)")
        }
        #expect(ItemName.visible("my file .txt") == "my file .txt")
        // A name from another app keeps its no-break space as before.
        #expect(ItemName.fromOutside("a\u{A0}b.txt") == "a\u{A0}b.txt")
    }
}
