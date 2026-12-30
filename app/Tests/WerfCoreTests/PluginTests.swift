import Foundation
import Synchronization
import Testing

@testable import WerfCore

/// The manifest of a made-up plugin; `change` replaces fields.
func manifest(_ change: [String: JSONValue?] = [:]) -> Data {
    var fields: [String: JSONValue] = [
        "format": "werf.plugin", "version": .int(1), "id": "mu", "name": "Made up", "pluginVersion": "1.0", "program": "bin/mu",
        "kinds": .array([action()]),
    ]
    for (name, value) in change { fields[name] = value }
    return try! WerfJSON.encode(JSONValue.object(fields))
}
func action(_ change: [String: JSONValue?] = [:]) -> JSONValue {
    var fields: [String: JSONValue] = [
        "kind": "action", "name": "go", "title": "Go", "types": .array(["*"]), "answers": .array(["plan", "files", "text"]),
    ]
    for (name, value) in change { fields[name] = value }
    return .object(fields)
}
/// What does not fit a schema of `plugins/protocol`, which the tests of the plugins use as well.
private func faults(_ name: String, _ json: Data) throws -> [String] {
    try Schema(URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../plugins/protocol/schemas/\(name).json").standardized).faults(json)
}
private func column(_ value: JSONValue) -> JSONValue {
    .object(["kind": "column", "name": "c", "title": "C", "types": .array(["md"]), "value": value])
}

struct PluginManifestTests {
    private func broken(_ change: [String: JSONValue?]) -> PluginBroken? {
        do {
            _ = try PluginManifest(manifest(change))
            return nil
        } catch { return error }
    }

    @Test func leavesOutWhatMayBeLeftOut() throws {
        let plain = try PluginManifest(manifest())
        #expect(plain.level == .contained && !plain.contents && plain.writes.isEmpty && plain.runtime == nil && plain.arguments.isEmpty)
        #expect(plain.kinds[0].asks == nil && !plain.kinds[0].target)
    }

    @Test(arguments: [
        ("format", "werf.places"), ("version", .int(0)), ("id", ""), ("id", "Mu"), ("id", "a.b"), ("id", .string(String(repeating: "a", count: 41))),
        ("name", .string(String(repeating: "a", count: 61))), ("pluginVersion", .string(String(repeating: "1", count: 21))),
        ("about", .string(String(repeating: "a", count: 301))), ("program", "/bin/ls"), ("program", "../mu"), ("arguments", "x"),
        ("arguments", .array([.int(1)])), ("level", "wide"), ("contents", "yes"), ("kinds", .array([])), ("runtime", "python"),
        ("kinds", .array([JSONValue](repeating: action(), count: 11))), ("kinds", .array([action(), action()])),
        ("kinds", .array([action(["title": .string(String(repeating: "a", count: 41))])])), ("kinds", .array([action(["types": .array([])])])),
        ("kinds", .array([action(["types": .array(["PDF"])])])), ("kinds", .array([action(["types": .array([".pdf"])])])),
        ("kinds", .array([action(["answers": .array(["deleteNow"])])])), ("kinds", .array([action(["name": "a b"])])), ("kinds", .array([column("colour")])),
    ] as [(String, JSONValue)])
    func isBadWithout(field: String, value: JSONValue) { #expect(broken([field: value]) == .badManifest) }

    @Test func namesTheOtherReasons() {
        #expect(broken(["version": .int(2), "kinds": nil]) == .newer)
        #expect(broken(["kinds": .array([action(["kind": "theme"])])]) == .badKind)
        #expect(broken(["writes": .array(["/tmp/x"])]) == .badWrites)
        #expect(broken(["level": "open", "writes": .array((1...11).map { .string("/x/\($0)") })]) == .badWrites)
        #expect(throws: PluginBroken.badManifest) { try PluginManifest(Data("{".utf8)) }
    }

    @Test func contentsCountOnlyForAContainedPlugin() throws {
        #expect(try PluginManifest(manifest(["contents": .bool(true)])).readsContents)
        #expect(try !PluginManifest(manifest(["contents": .bool(true), "level": "open"])).readsContents)
    }

    @Test func typesAreEndingsInAnyCapitals() throws {
        let entry = try PluginManifest(manifest(["kinds": .array([action(["types": .array(["pdf", "tar.gz"])])])])).kinds[0]
        #expect(entry.takes("A.PDF", .file) && entry.takes("x.tar.gz", .file))
        #expect(!entry.takes("a.txt", .file) && !entry.takes("pdf", .file) && !entry.takes(".pdf", .file) && !entry.takes("a.pdf", .folder))
        let folders = try PluginManifest(manifest(["kinds": .array([action(["types": .array(["folder"])])])])).kinds[0]
        #expect(folders.takes("x", .folder) && !folders.takes("a.folder", .file))
    }

    @Test func placesThatNoPluginGets() {
        let guarded = PluginManifest.Guarded(homes: [path("Users/a")], own: [path("Users/a/Library/Werf"), path("Users/a/state")])
        for folder in ["Users/a", "", "Users/a/state", "Users/a/STATE/x", "Users/a/Library", "Users/a/.claude", "Users/a/.claude/x", "Users"] {
            #expect(!guarded.allowsWriting(path(folder)), "\(folder)")
        }
        #expect(guarded.allowsWriting(path("Users/a/.cache/qmd")) && guarded.allowsRuntime(path("opt/homebrew")))
        for folder in ["Users/a", "", "Users/a/Library"] { #expect(!guarded.allowsRuntime(path(folder))) }
        // The top of another disk holds nothing of Werf, and is still too much.
        let usb = PluginManifest.Guarded(homes: [], own: []) { $0 == path("Volumes/usb") }
        #expect(!usb.allowsWriting(path("Volumes/usb")) && !usb.allowsRuntime(path("Volumes/usb")) && usb.allowsWriting(path("Volumes/usb/x")))
    }

    @Test func aPartHasOneNameEverywhere() {
        let part = PluginPart("mu", .column, "due.date")
        #expect(part.tool == "werf.column.due.date" && part.key == "plugin:mu.due.date")
        #expect(PluginPart(key: part.key, .column) == part && PluginPart(plugin: "mu", tool: part.tool) == part)
        #expect(PluginPart(plugin: "mu", tool: "werf.theme.x") == nil && PluginPart(key: "size", .column) == nil)
    }
}

struct SecretFileTests {
    @Test(arguments: [".env", ".env.local", "server.pem", "A.KEY", "id_rsa", "x.kdbx", "credentials.json", ".hidden", ".ssh/config", ".claude/a.json"])
    func areNeverRead(name: String) { #expect(SecretFiles().guards(path("home/" + name), isHidden: false)) }

    @Test func othersAre() {
        #expect(!SecretFiles().guards(path("home/notes/a.md"), isHidden: false))
        #expect(SecretFiles().guards(path("home/notes/a.md"), isHidden: true))
        #expect(SecretFiles(more: ["*.md"]).guards(path("home/notes/a.md"), isHidden: false))
        #expect(SecretFiles(more: ["*.md"]).guards(path("home/id_rsa"), isHidden: false))
    }
}

struct PluginAnswerTests {
    private func fault(_ answer: String, _ kind: JSONValue = action()) throws -> ErrorCode? {
        let entry = try PluginManifest(manifest(["kinds": .array([kind])])).kinds[0]
        do {
            _ = try PluginAnswer(Data(answer.utf8), for: entry)
            return nil
        } catch { return error.code }
    }
    private static func long(_ count: Int) -> String { String(repeating: "a", count: count) }

    @Test(arguments: [
        "no", "[]", "{}", #"{"answer":"yes"}"#, #"{"answer":"text"}"#, #"{"answer":"text","text":7}"#, #"{"answer":"text","text":"\#(long(2001))"}"#,
        #"{"answer":"cannot"}"#, #"{"answer":"cannot","reason":"\#(long(301))"}"#, #"{"answer":"cannot","reason":"x","access":"all"}"#,
        #"{"answer":"plan","title":"x","steps":[]}"#, #"{"answer":"plan","steps":[{"kind":"trash","from":"/a"}]}"#,
        #"{"answer":"plan","title":"\#(long(101))","steps":[{"kind":"trash","from":"/a"}]}"#,
        #"{"answer":"plan","title":"x","steps":[{"kind":"deleteNow","from":"/a"}]}"#, #"{"answer":"plan","title":"x","steps":[{"kind":"place","from":"/a","to":"/b"}]}"#,
        #"{"answer":"plan","title":"x","steps":[{"kind":"move","from":"a","to":"/b"}]}"#, #"{"answer":"plan","title":"x","steps":[{"kind":"move","from":"/a"}]}"#,
        #"{"answer":"files","files":[{"file":"a"}]}"#, #"{"answer":"files","files":[]}"#,
    ])
    func anActionInAnotherForm(answer: String) throws {
        #expect(try fault(answer) == .pluginForm)
        #expect(try !faults("action.answer", Data(answer.utf8)).isEmpty)
    }

    @Test(arguments: [
        ("action", #"{"answer":"plan","title":"x","steps":[{"kind":"move","from":"/a","to":"/b"},{"kind":"makeFolder","to":"/c"},{"kind":"trash","from":"/a"}]}"#),
        ("action", #"{"answer":"files","files":[{"file":"a","name":"b"}]}"#), ("action", #"{"answer":"cannot","reason":"x","access":"files"}"#),
        ("column", #"{"values":[{"path":"/a","value":"x"},{"path":"/b","value":null}]}"#), ("preview", #"{"shows":"table","columns":["a"],"rows":[["1"]]}"#),
        ("preview", #"{"shows":"cannot","reason":"x"}"#), ("source", #"{"items":[{"path":"/a","title":null},{"path":"/b"}]}"#), ("source", #"{"answer":"cannot","reason":"x"}"#),
    ])
    func theSchemasSayTheSame(kind: String, answer: String) throws {
        #expect(try faults("\(kind).answer", Data(answer.utf8)) == [])
        let kinds: [String: JSONValue] = ["action": action(), "column": column("text"), "preview": .object(["kind": "preview", "name": "p", "types": .array(["xyz"])]),
            "source": .object(["kind": "source", "name": "s", "title": "S"])]
        #expect(try fault(answer, #require(kinds[kind])) == nil)
    }

    @Test func onlyAnswersOfTheManifest() throws {
        let only = action(["answers": .array(["text"])])
        #expect(try fault(#"{"answer":"files","files":[{"file":"a","name":"a"}]}"#, only) == .pluginForm)
        #expect(try fault(#"{"answer":"text","text":"x"}"#, only) == nil)
        #expect(try fault(#"{"answer":"cannot","reason":"x","access":"fullDisk","more":1}"#, only) == nil)
    }

    @Test func aLargeAnswer() throws {
        #expect(try fault(#"{"answer":"text","text":"\#(Self.long(4_000_000))"}"#) == .pluginLarge)
    }

    @Test(arguments: [
        ("number", #""7""#, false), ("number", "7", true), ("number", "7.5", true), ("bool", "1", false), ("bool", "true", true), ("text", "7", false),
        ("text", #""x""#, true), ("date", #""soon""#, false), ("date", #""2026-12-29T10:00:00Z""#, true), ("date", #""2026-12-29T10:00:00.5Z""#, true),
        ("date", "null", true),
    ])
    func aValueHasTheTypeOfItsColumn(type: String, value: String, fits: Bool) throws {
        #expect(try fault(#"{"values":[{"path":"/a.md","value":\#(value)}]}"#, column(.string(type))) == (fits ? nil : .pluginForm))
    }

    @Test(arguments: [
        (#"{"shows":"text","text":"x"}"#, true), (#"{"shows":"markdown","text":"x"}"#, true), (#"{"shows":"html","text":"x"}"#, false),
        (#"{"shows":"png","data":"iVBORw0KGgo="}"#, true), (#"{"shows":"png","data":"R0lGODlh"}"#, false), (#"{"shows":"png","data":"%"}"#, false),
        (#"{"shows":"table","columns":["a","b"],"rows":[["1","2"],["3"]]}"#, true), (#"{"shows":"table","columns":["a"],"rows":[["1","2"]]}"#, false),
        (#"{"shows":"table","columns":["a"],"rows":[[1]]}"#, false), (#"{"shows":"cannot","reason":"x"}"#, true),
    ])
    func aPreviewHasOneOfItsForms(answer: String, fits: Bool) throws {
        let preview = JSONValue.object(["kind": "preview", "name": "p", "types": .array(["xyz"])])
        #expect(try fault(answer, preview) == (fits ? nil : .pluginForm))
    }

    @Test func aTableHasLimits() throws {
        let preview = JSONValue.object(["kind": "preview", "name": "p", "types": .array(["xyz"])])
        func table(_ columns: Int, _ rows: Int) -> String {
            let names = [String](repeating: #""c""#, count: columns).joined(separator: ",")
            return #"{"shows":"table","columns":[\#(names)],"rows":[\#([String](repeating: #"["x"]"#, count: rows).joined(separator: ","))]}"#
        }
        #expect(try fault(table(50, 2000), preview) == nil)
        #expect(try fault(table(51, 1), preview) == .pluginForm)
        #expect(try fault(table(1, 2001), preview) == .pluginForm)
    }
}

/// What a plugin may propose (US-48).
struct PluginPlanTests {
    private let stage = Stage()
    private let fresh = path("state/plugin-fresh/one")

    private func check(
        _ answer: String, items: [String] = ["left/a.txt"], other: String? = "right", input kind: JSONValue = action(), folder: String = "left"
    ) throws -> PluginResult {
        let plugin = try PluginManifest(manifest(["kinds": .array([kind])]))
        let sent = try items.map { PluginItem(try stage.fs.read(path($0))) }
        let rules = PluginRules(planner: stage.planner, guarded: [path("home/.claude")])
        let request: PluginRequest =
            switch plugin.kinds[0].kind {
            case .action: .action(sent, folder: path(folder), otherFolder: other.map(path), input: nil)
            case .column: .column(sent)
            case .preview: .preview(sent[0])
            case .source: .source(input: nil)
            }
        let book = PluginBook(store: MemoryUserStore(), clock: stage.clock, records: [:])
        return try book.check(Data(answer.utf8), plugin.kinds[0], for: request, fresh: fresh, by: plugin, rules)
    }
    private func steps(_ steps: String) -> String { #"{"answer":"plan","title":"T","steps":[\#(steps)]}"# }
    private func plan(_ given: String, items: [String] = ["left/a.txt"], other: String? = "right") throws -> Plan {
        guard case .plan(let plan) = try check(steps(given), items: items, other: other) else { throw Stopped() }
        return plan
    }
    private func files(_ files: String) throws -> Plan {
        guard case .plan(let plan) = try check(#"{"answer":"files","files":[\#(files)]}"#) else { throw Stopped() }
        return plan
    }

    @Test func aPlanWaitsAndRunsAndGoesBack() async throws {
        stage.write("left/a.txt", "left/b.txt")
        let plan = try plan(
            #"{"kind":"rename","from":"/left/a.txt","to":"/left/A 1.txt"},{"kind":"makeFolder","to":"/right/New"},{"kind":"move","from":"/left/b.txt","to":"/right/New/b.txt"}"#,
            items: ["left/a.txt", "left/b.txt"])
        #expect(plan.origin == .plugin && plan.showGhosts && plan.plugin == PluginMark(id: "mu", name: "Made up", title: "Go"))
        #expect(try await stage.run(plan).succeeded)
        #expect(stage.content("right/New/b.txt") == "content of left/b.txt" && stage.exists("left/A 1.txt"))
        #expect(try stage.moves.list().allSatisfy { $0.plugin?.name == "Made up" })
        #expect(try await stage.undo().succeeded)
        #expect(stage.exists("left/a.txt") && stage.exists("left/b.txt") && !stage.exists("right/New"))
    }

    @Test(arguments: [
        #"{"kind":"trash","from":"/left/b.txt"}"#, #"{"kind":"move","from":"/left/a.txt","to":"/usb/a.txt"}"#,
        #"{"kind":"move","from":"/left/a.txt","to":"/state/a.txt"}"#, #"{"kind":"move","from":"/left/a.txt","to":"/config/a.txt"}"#,
        #"{"kind":"move","from":"/left/a.txt","to":"/home/.claude/a.txt"}"#, #"{"kind":"move","from":"/left/a.txt","to":"/left/../usb/a.txt"}"#,
        #"{"kind":"rename","from":"/left/a.txt","to":"/right/a.txt"}"#, #"{"kind":"makeFolder","to":"/usb/New"}"#,
        #"{"kind":"makeFolder","to":"/right/N"},{"kind":"makeFolder","to":"/right/N/M"},{"kind":"move","from":"/left/a.txt","to":"/right/N/M/a.txt"}"#,
        #"{"kind":"move","from":"/left/a.txt","to":"/right/New/a.txt"},{"kind":"makeFolder","to":"/right/New"}"#,
        #"{"kind":"move","from":"/left/a.txt","to":"/link/a.txt"}"#,
    ])
    func aStepThatBreaksARule(steps: String) throws {
        stage.write("left/a.txt", "left/b.txt")
        try stage.fs.addFolder(path("home/.claude"))
        try stage.fs.addLink(path("link"), to: path("usb"))
        #expect { try plan(steps) } throws: { ($0 as? PluginFault)?.code == .pluginRule }
        #expect(stage.exists("left/a.txt"))
    }

    /// Also when the pane shows such a folder, so that its items were sent and it is a folder in view.
    @Test(arguments: [
        ("home/.claude", "home/.claude/a.txt", #"{"kind":"rename","from":"/home/.claude/a.txt","to":"/home/.claude/b.txt"}"#),
        ("home/.claude", "home/.claude/a.txt", #"{"kind":"trash","from":"/home/.claude/a.txt"}"#),
        ("home", "home/.claude", #"{"kind":"trash","from":"/home/.claude"}"#),
        ("", "home", #"{"kind":"move","from":"/home","to":"/right/home"}"#),
        ("state", "state/x", #"{"kind":"trash","from":"/state/x"}"#),
    ])
    func noPlanTouchesTheFoldersOfOthers(folder: String, item: String, step: String) throws {
        stage.write("home/.claude/a.txt", "state/x", "state/plugin-fresh/one/1.pdf")
        #expect { try check(steps(step), items: [item], folder: folder) } throws: { ($0 as? PluginFault)?.code == .pluginRule }
        guard folder == "home/.claude" || folder == "state" else { return }
        #expect { try check(#"{"answer":"files","files":[{"file":"1.pdf","name":"x.pdf"}]}"#, items: [item], folder: folder) } throws: {
            ($0 as? PluginFault)?.code == .pluginRule
        }
    }

    /// The app sends the real places. A plugin can still answer with another way to the same folder.
    @Test func anAnswerThroughALink() throws {
        stage.write("left/a.txt")
        try stage.fs.addLink(path("way"), to: path("left"))
        #expect(try plan(#"{"kind":"rename","from":"/way/a.txt","to":"/way/b.txt"}"#).steps[0].target == path("left/b.txt"))
    }

    @Test func aHiddenPaneIsNoTarget() throws {
        stage.write("left/a.txt")
        let step = #"{"kind":"copy","from":"/left/a.txt","to":"/right/a.txt"}"#
        #expect(try plan(step).steps.count == 1)
        #expect { try plan(step, other: nil) } throws: { ($0 as? PluginFault)?.code == .pluginRule }
    }

    @Test func aPlanHasLimits() throws {
        stage.write("left/a.txt")
        let many = [String](repeating: #"{"kind":"trash","from":"/left/a.txt"}"#, count: 2001).joined(separator: ",")
        #expect { try plan(many) } throws: { ($0 as? PluginFault)?.code == .pluginRule }
        let folders = (1...31).map { #"{"kind":"makeFolder","to":"/left/\#($0)"},{"kind":"copy","from":"/left/a.txt","to":"/left/\#($0)/a.txt"}"# }
        #expect { try plan(folders.joined(separator: ",")) } throws: { ($0 as? PluginFault)?.code == .pluginRule }
        #expect(try plan(folders.prefix(28).joined(separator: ",")).steps.count == 56)
        // Folders that stay empty count as well.
        let empty = (1...31).map { #"{"kind":"makeFolder","to":"/left/\#($0)"}"# }
        #expect { try plan(empty.joined(separator: ",")) } throws: { ($0 as? PluginFault)?.code == .pluginRule }
        #expect(try plan(empty.prefix(30).joined(separator: ",")).steps.count == 30)
    }

    @Test func whatChangedMeanwhileIsNoFault() async throws {
        stage.write("left/a.txt", "left/b.txt", "right/x")
        // The item goes between the call and its answer.
        let answer = Data(steps(#"{"kind":"trash","from":"/left/a.txt"}"#).utf8)
        let plugin = try PluginManifest(manifest())
        let request = PluginRequest.action([PluginItem(path("left/a.txt"))], folder: path("left"), otherFolder: nil, input: nil)
        try stage.fs.delete(path("left/a.txt"))
        await expectRefusal(.gone) {
            try PluginRules(planner: stage.planner, guarded: []).check(
                PluginAnswer(answer, for: plugin.kinds[0]), for: request, fresh: nil, mark: PluginMark(id: "mu", name: "", title: ""))
        }
    }

    @Test func aClashWaitsAndNoTrashKeeps() async throws {
        stage.write("left/a.txt", "left/b.txt")
        let clash = try plan(#"{"kind":"rename","from":"/left/a.txt","to":"/left/b.txt"}"#)
        #expect(clash.steps[0].clash?.offers == [.replace, .skip, .keepBoth])
        await expectRefusal(.nameClash) { try await stage.run(clash) }
        let bare = Stage(hasTrash: false)
        bare.write("left/a.txt")
        let steps = [PluginAnswer.PlanStep(kind: .trash, from: "/left/a.txt", to: nil)]
        let kept = try bare.planner.plan(plugin: steps, items: [path("left/a.txt")], bases: [path("left")], guarded: [], PluginPaths())
        #expect(kept.steps[0].refused == .noTrash && kept.warnings.first?.code == .noTrash)
        _ = try await bare.run(kept)
        #expect(bare.exists("left/a.txt"))
    }

    @Test func newFilesGoInTheFolderOfThePane() async throws {
        stage.write("left/a.txt", "left/Two.pdf", "state/plugin-fresh/one/1.pdf", "state/plugin-fresh/one/2.pdf")
        let plan = try files(#"{"file":"1.pdf","name":"One.pdf"},{"file":"2.pdf","name":"Two.pdf"}"#)
        #expect(plan.steps.map(\.kind) == [.place, .place] && plan.steps[0].clash == nil && plan.steps[1].clash != nil)
        #expect(try await stage.run(plan, Choices(all: .keepBoth)).succeeded)
        #expect(stage.content("left/One.pdf") == "content of state/plugin-fresh/one/1.pdf" && stage.content("left/Two.pdf") == "content of left/Two.pdf")
        #expect(!stage.exists("state/plugin-fresh/one/1.pdf"))
        #expect(try await stage.undo().succeeded)
        #expect(!stage.exists("left/One.pdf") && stage.trashed.count == 2)
    }

    @Test(arguments: [
        #"{"file":"../two/x.pdf","name":"x.pdf"}"#, #"{"file":"none.pdf","name":"x.pdf"}"#, #"{"file":"folder","name":"x"}"#, #"{"file":"link","name":"x"}"#,
        #"{"file":"1.pdf","name":"a/b.pdf"}"#, #"{"file":"1.pdf","name":".."}"#, #"{"file":"1.pdf","name":""}"#,
        #"{"file":"1.pdf","name":"a"},{"file":"1.pdf","name":"b"}"#, #"{"file":"/left/a.txt","name":"a"}"#,
    ])
    func aNewFileThatIsNoneOfThem(file: String) throws {
        stage.write("left/a.txt", "state/plugin-fresh/one/1.pdf", "state/plugin-fresh/two/x.pdf")
        try stage.fs.addFolder(path("state/plugin-fresh/one/folder"))
        try stage.fs.addLink(path("state/plugin-fresh/one/link"), to: path("left/a.txt"))
        #expect { try files(file) } throws: { ($0 as? PluginFault)?.code == .pluginRule }
    }

    @Test func aPlaceIsOnlyForAPluginAndItsFolder() async throws {
        stage.write("left/a.txt", "state/journal-x")
        var step = Step(n: 1, kind: .place, source: path("left/a.txt"), target: path("right/a.txt"))
        step.fingerprint = try stage.fs.read(path("left/a.txt")).fingerprint
        for origin in [Origin.plugin, .user, .session] {
            await expectRefusal(.notPermittedAction) { try await stage.run(Plan(origin: origin, showGhosts: true, steps: [step], warnings: [])) }
        }
        step.source = path("state/journal-x")
        step.fingerprint = try stage.fs.read(path("state/journal-x")).fingerprint
        await expectRefusal(.notPermittedAction) { try await stage.run(Plan(origin: .plugin, showGhosts: true, steps: [step], warnings: [])) }
    }

    @Test func valuesAreForItemsThatWereSent() throws {
        stage.write("left/a.md", "left/b.md")
        let kind = JSONValue.object(["kind": "column", "name": "c", "title": "C", "types": .array(["md"]), "value": "number"])
        let result = try check(#"{"values":[{"path":"/left/a.md","value":3}]}"#, items: ["left/a.md", "left/b.md"], input: kind)
        #expect(result == .values([path("left/a.md"): .number(3)]))
        #expect { try check(#"{"values":[{"path":"/left/b.md","value":3}]}"#, items: ["left/a.md"], input: kind) } throws: {
            ($0 as? PluginFault)?.code == .pluginRule
        }
    }

    @Test func aSourceShowsWhatIsThere() throws {
        stage.write("left/a.txt", "left/a.md", "state/x", "home/.claude/y")
        let kind = JSONValue.object(["kind": "source", "name": "s", "title": "S"])
        let result = try check(
            #"{"items":[{"path":"/left/a.md","title":"A"},{"path":"/gone"},{"path":"/state/x"},{"path":"/config"},{"path":"/home/.claude/y"},{"path":"/"},{"path":"/left"}]}"#,
            input: kind)
        #expect(result == .places([PluginHit(path("left/a.md"), title: "A"), PluginHit(path("left"))]))
        let many = [String](repeating: #"{"path":"/left"}"#, count: 5001).joined(separator: ",")
        for answer in [#"{"items":[{"path":"left"}]}"#, #"{"items":[\#(many)]}"#] {
            #expect { try check(answer, input: kind) } throws: { ($0 as? PluginFault)?.code == .pluginRule }
        }
    }

    @Test func placesHaveTheFormOfTheDisk() {
        let paths = PluginPaths(tops: [path("private/tmp/r"), path("tmp/r")])
        #expect(paths.text(path("left/a")) == "/private/tmp/r/left/a")
        #expect(paths.path("/tmp/r/left") == path("left") && paths.path("/private/tmp/r/left") == path("left"))
        #expect(paths.path("/etc/passwd") == nil && paths.path("left") == nil && paths.path("/tmp/r/../x") == nil)
    }

    @Test func aPluginGetsNamesAndOnlyWhatItsManifestSays() throws {
        let request = PluginRequest.action([PluginItem(path("left/a.txt"), size: 3)], folder: path("left"), otherFolder: path("right"), input: "x")
        let plain = try PluginManifest(manifest(["kinds": .array([action(["answers": .array(["plan"])])])])).kinds[0]
        guard case .object(let fields) = request.arguments(plain, fresh: "/f", PluginPaths()) else { throw Stopped() }
        #expect(fields["otherFolder"] == .null && fields["fresh"] == .null && fields["input"] == "x" && fields["folder"] == "/left")
        #expect(
            fields["items"]?.list == [.object(["path": "/left/a.txt", "name": "a.txt", "size": .int(3), "modified": .null, "kind": "file"])])
        let wide = try PluginManifest(manifest(["kinds": .array([action(["target": .bool(true)])])])).kinds[0]
        guard case .object(let more) = request.arguments(wide, fresh: "/f", PluginPaths()) else { throw Stopped() }
        #expect(more["otherFolder"] == "/right" && more["fresh"] == "/f")
        for arguments in [request.arguments(plain, fresh: "/f", PluginPaths()), request.arguments(wide, fresh: "/f", PluginPaths())] {
            #expect(try faults("action.call", WerfJSON.encode(arguments)) == [])
        }
    }
}

/// The states of 6.14, the yes and the faults.
struct PluginBookTests {
    private let clock = FakeClock()
    private let store = MemoryUserStore()
    private let part = PluginPart("mu", .action, "go")

    private func found(_ id: String = "mu", program: String = "p1", runtime: String? = nil) -> FoundPlugin {
        var fields: [String: JSONValue?] = ["id": .string(id)]
        if runtime != nil { fields["runtime"] = .object(["program": "/r/p", "folder": "/r"]) }
        return FoundPlugin(
            name: id, manifest: try! PluginManifest(manifest(fields)),
            files: .init(folder: "/p", program: "/p/mu", prints: PluginPrints(manifest: "m1", program: program, runtime: runtime)))
    }
    private func book(_ found: [FoundPlugin]? = nil, records: [String: String] = [:]) async -> PluginBook {
        let book = PluginBook(store: store, clock: clock, records: records)
        try! await book.take(found ?? [self.found()], hasSandbox: true)
        return book
    }
    private func approved() async throws -> PluginBook {
        let book = await book()
        _ = try await book.approve("mu", seen: found().files!.prints, runtimeVersion: nil)
        return book
    }
    private func state(_ book: PluginBook, _ id: String = "mu") async -> PluginState? { await book.info(id)?.state }

    @Test func aPluginWaitsForAYesAndKeepsIt() async throws {
        let book = await book()
        #expect(await state(book) == .waiting)
        await expectRefusal(.declined) { try await book.permit(part, now: found(), items: 1) }
        _ = try await book.approve("mu", seen: found().files!.prints, runtimeVersion: nil)
        #expect(await state(book) == .on)
        #expect(try await book.permit(part, now: found(), items: 5000).files.program == "/p/mu")
        await expectRefusal(.tooManyItems) { try await book.permit(part, now: found(), items: 5001) }
        await expectRefusal(.notUnderstood) { try await book.permit(PluginPart("mu", .column, "go"), now: found(), items: 1) }
        // A later start of Werf.
        #expect(await state(await self.book(records: await book.records)) == .on)
        #expect(await state(await self.book(records: [:])) == .waiting)
    }

    @Test func aYesIsForTheFilesThatTheUserSaw() async throws {
        let book = await book()
        await expectRefusal(.pluginChanged) { try await book.approve("mu", seen: PluginPrints(manifest: "m0", program: "p1"), runtimeVersion: nil) }
        #expect(await state(book) == .waiting)
    }

    @Test func aChangedFileNeedsANewYes() async throws {
        let book = try await approved()
        await expectRefusal(.pluginChanged) { try await book.permit(part, now: found(program: "p2"), items: 1) }
        #expect(await state(book) == .changed)
        #expect(await book.info("mu")?.why == .pluginChanged)
        #expect(await book.active().isEmpty)
        await expectRefusal(.pluginChanged) { try await book.set("mu", isOn: true) }
        _ = try await book.approve("mu", seen: found(program: "p2").files!.prints, runtimeVersion: nil)
        #expect(await state(book) == .on)
    }

    @Test func anotherVersionOfTheRuntimeIsAChange() async throws {
        let book = await book([found(runtime: "r1")])
        await expectRefusal(.pluginTime) { try await book.approve("mu", seen: found(runtime: "r1").files!.prints, runtimeVersion: nil) }
        _ = try await book.approve("mu", seen: found(runtime: "r1").files!.prints, runtimeVersion: "Python 3")
        #expect(try await book.permit(part, now: found(runtime: "r1"), items: 0).runtimeVersion == "Python 3")
        _ = await book.runtimeChanged("mu")
        #expect(await state(book) == .changed)
    }

    @Test func aFolderThatGoesTakesItsYes() async throws {
        let book = try await approved()
        try await book.take([], hasSandbox: true)
        #expect(await book.records.isEmpty)
        try await book.take([found()], hasSandbox: true)
        #expect(await state(book) == .waiting)
    }

    /// S35: a program that writes in `plugins.json` gives no yes, and switches nothing on.
    @Test func aYesOfAnotherProgramIsNone() async throws {
        let book = try await approved()
        _ = try await book.set("mu", isOn: false)
        let text = String(decoding: store.load("plugins.json")!, as: UTF8.self)
        try store.save("plugins.json", Data(text.replacingOccurrences(of: #""state":"off""#, with: #""state":"on""#).utf8))
        try await book.take([found()], hasSandbox: true)
        #expect(await book.info("mu")?.state == .waiting)
    }

    @Test func theThirdFaultInTenMinutesSuspends() async throws {
        let book = try await approved()
        #expect(await !book.fault("mu", .pluginCrash))
        clock.pass(60)
        #expect(await !book.fault("mu", .pluginCrash))
        clock.pass(500)
        #expect(await book.fault("mu", .pluginTime))
        #expect(await state(book) == .suspended)
        #expect(await book.info("mu")?.suspendedBy == .pluginTime)
        await expectRefusal(.pluginSuspended) { try await book.permit(part, now: found(), items: 1) }
        let later = await self.book(records: await book.records)
        #expect(await state(later) == .suspended)
        _ = try await later.set("mu", isOn: true)
        #expect(await state(later) == .on)
        #expect(await later.info("mu")?.faults == 0)
    }

    @Test func faultsOfLongAgoDoNotCount() async throws {
        let book = try await approved()
        _ = await book.fault("mu", .pluginCrash)
        _ = await book.fault("mu", .pluginCrash)
        clock.pass(600)
        #expect(await !book.fault("mu", .pluginCrash))
        #expect(await book.info("mu")?.faults == 1)
    }

    @Test func theOtherStates() async throws {
        let book = try await approved()
        await book.setEnabled(false)
        #expect(await book.active().isEmpty)
        #expect(await state(book) == .on)
        await expectRefusal(.declined) { try await book.permit(part, now: found(), items: 1) }
        await book.setEnabled(true)
        try await book.take([found(), FoundPlugin(name: "x", broken: .noManifest)], hasSandbox: false)
        #expect(await state(book) == .noSandbox)
        #expect(await state(book, "x") == .broken)
        await expectRefusal(.noSandbox) { try await book.permit(part, now: found(), items: 1) }
        await expectRefusal(.pluginBroken) { try await book.approve("x", seen: found().files!.prints, runtimeVersion: nil) }
        try await book.take([found()], hasSandbox: true)
        _ = try await book.takeBack("mu")
        #expect(await state(book) == .waiting)
        #expect(await book.records.isEmpty)
        await expectRefusal(.gone) { try await book.set("none", isOn: true) }
    }

    @Test func aBrokenFileIsKeptAndGivesNoYes() async throws {
        let first = try await approved()
        try store.save("plugins.json", Data("{".utf8))
        let book = PluginBook(store: store, clock: clock, records: await first.records)
        let notices = try await book.take([found()], hasSandbox: true)
        #expect(await state(book) == .waiting)
        #expect(notices.count == 1)
        #expect(store.names().contains { $0.hasPrefix("plugins.json.broken-") })
    }

    /// A list that cannot be read is not an empty list (US-46/AC21).
    @Test func aListThatCannotBeReadKeepsEveryYes() async throws {
        let first = try await approved()
        let before = store.load("plugins.json")
        let (records, closed) = (await first.records, ClosedStore(inside: store))
        for book in [first, PluginBook(store: closed, clock: clock, records: records)] {
            let isLater = book !== first
            if isLater { await #expect(throws: WerfError.self) { try try await book.take([found()], hasSandbox: true) } }
            #expect(await book.records == records)
            #expect(store.load("plugins.json") == before)
        }
        // A new yes would write a list without the others.
        let later = PluginBook(store: closed, clock: clock, records: records)
        _ = try? await later.take([found(), found("other")], hasSandbox: true)
        await #expect(throws: WerfError.self) { try await later.approve("other", seen: found().files!.prints, runtimeVersion: nil) }
        #expect(await later.records == records)
        closed.isOpen.withLock { $0 = true }
        try await later.take([found()], hasSandbox: true)
        #expect(await state(later) == .on)
        // What takes something away works without the list, and stays so.
        closed.isOpen.withLock { $0 = false }
        #expect(try await later.set("mu", isOn: false) == [.notSaved(.plugins, .noAccess)])
        #expect(await state(later) == .off)
        #expect(try await later.takeBack("mu") == [.notSaved(.plugins, .noAccess)])
        #expect(await later.records.isEmpty)
        closed.isOpen.withLock { $0 = true }
        try await later.take([found()], hasSandbox: true)
        #expect(await state(later) == .waiting)
    }

    /// It counts while Werf runs, also when the list cannot be read or saved.
    @Test func faultsCountWithoutTheList() async throws {
        let closed = ClosedStore(inside: store)
        closed.isOpen.withLock { $0 = true }
        let book = PluginBook(store: closed, clock: clock, records: [:])
        try try await book.take([found()], hasSandbox: true)
        _ = try await book.approve("mu", seen: found().files!.prints, runtimeVersion: nil)
        closed.isOpen.withLock { $0 = false }
        #expect(await !book.fault("mu", .pluginCrash))
        #expect(await !book.fault("mu", .pluginCrash))
        #expect(await book.fault("mu", .pluginCrash))
        #expect(await state(book) == .suspended)
    }

    @Test func aDataCheckKnowsNoPluginsFile() { #expect(DataFiles.check("plugins.json", Data("{}".utf8)).state == .unknown) }
}

/// A folder whose files are there and cannot be read.
private final class ClosedStore: UserDataStore {
    let isOpen = Mutex(false)
    private let inside: MemoryUserStore
    init(inside: MemoryUserStore) { self.inside = inside }
    private func check() throws { guard isOpen.withLock({ $0 }) else { throw WerfError(.noAccess) } }
    func load(_ file: String) throws -> Data? { try check(); return inside.load(file) }
    func save(_ file: String, _ data: Data) throws { try check(); try inside.save(file, data) }
    func setAside(_ file: String, as name: String) throws { try check(); try inside.setAside(file, as: name) }
    func names() throws -> [String] { try check(); return inside.names() }
}

struct PluginColumnTests {
    private let part = PluginPart("mu", .column, "c")
    private func items(_ range: Range<Int>, size: Int64 = 1) -> [PluginItem] { range.map { PluginItem(path("f/\($0).md"), size: size) } }

    @Test func asksOnlyOnceAndInGroups() {
        var columns = PluginColumns()
        #expect(columns.next(part, items(0..<300), in: path("f")).count == 200)
        columns.keep(part, items(0..<200), [path("f/1.md"): .number(4)])
        #expect(columns.next(part, items(0..<300), in: path("f")).count == 100)
        let known = columns.known(part, items(0..<300))
        #expect(known.count == 200 && known[path("f/1.md")] == .number(4) && known[path("f/2.md")] == .some(nil))
        #expect(columns.next(part, items(1..<2, size: 2), in: path("f")).count == 1)
    }

    @Test func aFolderThatFailedWaitsUntilItOpensAgain() {
        var columns = PluginColumns()
        columns.failed(part, in: path("f"))
        #expect(columns.next(part, items(0..<3), in: path("f")).isEmpty && columns.next(part, items(0..<3), in: path("g")).count == 3)
        columns.opened(path("f"))
        #expect(columns.next(part, items(0..<3), in: path("f")).count == 3)
    }

    @Test func forgetsTheOldestAndThoseOfAPluginThatIsOff() {
        var columns = PluginColumns(most: 100)
        columns.keep(part, items(0..<90), [:])
        _ = columns.known(part, items(0..<40))
        columns.keep(part, items(90..<120), [:])
        #expect(columns.known(part, items(0..<40)).count == 40 && columns.known(part, items(0..<120)).count <= 100)
        columns.forget("mu")
        #expect(columns.known(part, items(0..<120)).isEmpty)
    }
}
