import Foundation
import Testing

@testable import WerfCore

@Suite struct PlannerTests {
    let stage = Stage()

    func plan(_ request: Request) throws -> Plan { try stage.planner.plan(request) }

    @Test("US-6/AC1, AC2: small copies and moves run without ghost files")
    func smallTransfer() throws {
        stage.write("left/a.txt", "left/f/b.txt")
        let copy = try plan(Request(.copy, [path("left/a.txt")], to: path("right")))
        #expect(copy.steps.map(\.kind) == [.copy])
        #expect(copy.steps[0].target == path("right/a.txt"))
        #expect(copy.steps[0].fingerprint != nil && copy.steps[0].clash == nil)
        #expect(!copy.showGhosts)
        #expect(try plan(Request(.move, [path("left/f")], to: path("right"))).steps.map(\.kind) == [.move])
    }

    @Test(
        "US-1/AC2 to AC4, US-6/AC3, AC4, AC24, AC25, US-10/AC3, AC4: drag moves or copies",
        arguments: [
            ("right", Request.Key.none, Request.Sender.werf, StepKind.move), ("usb", .none, .werf, .copy),
            ("right", .option, .werf, .copy), ("usb", .command, .werf, .move),
            ("right", .none, .finder, .move), ("usb", .none, .finder, .copy),
            ("right", .none, .other, .copy), ("right", .command, .other, .copy),
        ])
    func drop(to: String, key: Request.Key, from: Request.Sender, kind: StepKind) throws {
        stage.write("left/a.txt")
        let plan = try plan(Request(.drop, [path("left/a.txt")], to: path(to), key: key, from: from))
        #expect(plan.steps.map(\.kind) == [kind])
    }

    @Test("US-10/AC14, US-13/AC12, AC18: paste copies; only a cut in Werf moves")
    func paste() throws {
        stage.write("left/a.txt")
        func kind(cut: Bool, from: Request.Sender, to: String = "right") throws -> StepKind {
            try plan(Request(.paste, [path("left/a.txt")], to: path(to), from: from, cut: cut)).steps[0].kind
        }
        #expect(try kind(cut: false, from: .werf) == .copy)
        #expect(try kind(cut: true, from: .werf) == .move)
        #expect(try kind(cut: true, from: .werf, to: "usb") == .move)
        #expect(try kind(cut: true, from: .finder) == .copy)
    }

    @Test("US-1/AC6, US-6/AC5: ghost files from 11 items on, a setting")
    func ghostsByNumber() throws {
        let items = (1...11).map { "left/\($0).txt" }
        for item in items { stage.write(item) }
        #expect(try plan(Request(.copy, items.map(path), to: path("right"))).showGhosts)
        #expect(try !plan(Request(.copy, items.dropLast().map(path), to: path("right"))).showGhosts)
        var settings = Settings()
        settings.ghostItems = 11
        let planner = Planner(fs: stage.fs, settings: settings)
        #expect(try !planner.plan(Request(.copy, items.map(path), to: path("right"))).showGhosts)
        // The same item twice counts once.
        #expect(try plan(Request(.copy, [path("left/1.txt"), path("left/1.txt")], to: path("right"))).steps.count == 1)
    }

    @Test("US-6/AC14 and US-1/AC2: a hidden pane shows ghost files for F6, not for a drop")
    func hiddenPane() throws {
        stage.write("left/a.txt")
        #expect(try plan(Request(.move, [path("left/a.txt")], to: path("right"), targetShown: false)).showGhosts)
        #expect(try !plan(Request(.drop, [path("left/a.txt")], to: path("right"), targetShown: false)).showGhosts)
    }

    @Test("US-1/AC5, US-6/AC8, AC13, AC19, US-10/AC10: a clash with its choices and facts")
    func clash() throws {
        stage.write("right/a.txt", "left/a.txt", "usb/a.txt")
        let plan = try plan(Request(.copy, [path("left/a.txt")], to: path("right")))
        #expect(plan.showGhosts && plan.warnings.isEmpty)
        #expect(plan.steps[0].clash?.with == .file)
        #expect(plan.steps[0].clash?.offers == [.replace, .skip, .keepBoth])
        #expect(plan.steps[0].targetFingerprint != nil)
        #expect(plan.steps[0].clash?.facts?.newer == .same)  // one second apart
        #expect(plan.steps[0].clash?.facts?.target.folder == path("right"))
        stage.write("left/x")
        stage.write("left/x")
        stage.write("left/a.txt")
        #expect(
            try self.plan(Request(.copy, [path("left/a.txt")], to: path("right"))).steps[0].clash?.facts?.newer == .source)
        #expect(
            try self.plan(Request(.copy, [path("right/a.txt")], to: path("left"))).steps[0].clash?.facts?.newer == .target)
    }

    @Test("US-6/AC13, AC28: without a Trash a file can be replaced after a warning, a folder cannot")
    func noTrash() throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/a.txt", "left/f/x", "left/g", "usb/a.txt", "usb/f/y", "usb/g/z")
        let plan = try stage.planner.plan(
            Request(.copy, [path("left/a.txt"), path("left/f"), path("left/g")], to: path("usb")))
        #expect(plan.warnings == [Warning(.noTrash, disk: path("usb"))])
        let top = plan.steps.filter { $0.parent == nil }
        #expect(top[0].clash?.offers == [.replace, .skip, .keepBoth])
        #expect(top[1].clash?.offers == [.skip, .keepBoth, .merge])
        #expect(top[1].clash?.replaceRefused == .noTrash)
        #expect(top[2].clash?.offers == [.skip, .keepBoth])
        #expect(top[2].clash?.with == .folder)
    }

    @Test("A folder is never merged when nobody chose that")
    func noSilentMerge() async throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/f/x", "usb/f/x")
        let plan = try stage.planner.plan(Request(.move, [path("left/f")], to: path("usb")))
        await expectRefusal(.noTrash) { try stage.planner.accept(plan, Choices(all: .replace)) }
        await expectRefusal(.nameClash) { try stage.planner.accept(plan, Choices()) }
        // Below a merge, a pair of files still needs a choice of its own.
        await expectRefusal(.nameClash) { try stage.planner.accept(plan, Choices([1: .merge])) }
    }

    @Test("The warning for a disk without a Trash comes with a clash only")
    func trashWarning() throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/a.txt", "left/b.txt", "usb/a.txt")
        func warnings(_ item: String) throws -> [ErrorCode] {
            try stage.planner.plan(Request(.copy, [path(item)], to: path("usb"))).warnings.map(\.code)
        }
        #expect(try warnings("left/a.txt") == [.noTrash] && warnings("left/b.txt") == [])
    }

    @Test("US-6/AC17: another capital is the same name on a disk that does not tell them apart")
    func capitals() throws {
        stage.write("usb/Photo.jpg", "left/photo.jpg")
        let plan = try plan(Request(.copy, [path("left/photo.jpg")], to: path("usb")))
        #expect(plan.steps[0].clash != nil)
        try stage.fs.addDisk(path("cs"), id: "cs", isCaseSensitive: true)
        stage.write("cs/Photo.jpg")
        #expect(try self.plan(Request(.copy, [path("left/photo.jpg")], to: path("cs"))).steps[0].clash == nil)
        #expect(try self.plan(Request(.copy, [path("LEFT/PHOTO.JPG")], to: path("right"))).steps[0].source == path("left/photo.jpg"))
    }

    @Test("US-6/AC29: an item inside the one that it would replace")
    func sourceInside() throws {
        stage.write("left/a/a/x", "left/a/b/y", "left/c/c/c/z")
        let plan = try plan(Request(.move, [path("left/a/a")], to: path("left")))
        #expect(plan.steps[0].clash?.offers == [.skip, .keepBoth, .merge])
        #expect(plan.steps[0].clash?.replaceRefused == .refusedSource)
        #expect(plan.warnings == [Warning(.refusedSource, item: path("left/a"))])
        // Here a merge would need the place of the source itself.
        let other = try self.plan(Request(.move, [path("left/c/c")], to: path("left")))
        #expect(other.steps[0].clash?.offers == [.skip, .keepBoth])
    }

    @Test("US-1/AC11, AC13, US-6/AC20: refusals that no choice can change")
    func refusals() async throws {
        stage.write("left/a.txt", "left/f/sub/x")
        try stage.fs.addLink(path("link"), to: path("left"))
        try stage.fs.addLink(path("out"), to: nil)
        await expectRefusal(.refusedSource, .alreadyThere) { try plan(Request(.copy, [path("left/a.txt")], to: path("left"))) }
        await expectRefusal(.refusedSource, .alreadyThere) { try plan(Request(.drop, [path("left/a.txt")], to: path("link"))) }
        await expectRefusal(.refusedSource, .intoItself) { try plan(Request(.move, [path("left/f")], to: path("left/f/sub"))) }
        await expectRefusal(.refusedSource, .intoItself) { try plan(Request(.copy, [path("left/f")], to: path("left/f"))) }
        await expectRefusal(.gone) { try plan(Request(.copy, [path("left/none")], to: path("right"))) }
        await expectRefusal(.gone) { try plan(Request(.copy, [path("left/a.txt")], to: path("nowhere"))) }
        await expectRefusal(.gone) { try plan(Request(.copy, [path("left/a.txt")], to: path("left/a.txt"))) }
        await expectRefusal(.gone) { try plan(Request(.copy, [path("left/a.txt")], to: path("out"))) }
        await expectRefusal(.notUnderstood) { try plan(Request(.copy, [], to: path("right"))) }
        await expectRefusal(.notUnderstood) { try plan(Request(.copy, [path("left/a.txt")])) }
    }

    @Test("6.10: nothing goes into Werf's own folders or the Trash, and disks do not move")
    func ownFolders() async throws {
        stage.write("left/a.txt", "state/x", "config/y", ".trash-in-memory/old")
        for folder in ["state", "config", ".trash-in-memory"] {
            await expectRefusal(.notPermittedAction, .ownFolder) {
                try plan(Request(.move, [path("left/a.txt")], to: path(folder)))
            }
        }
        for item in ["state", "config/y", ".trash-in-memory", "usb"] {
            await expectRefusal(.notPermittedAction) { try plan(Request(.move, [path(item)], to: path("right"))) }
            await expectRefusal(.notPermittedAction) { try plan(Request(.deleteNow, [path(item)], confirm: true)) }
        }
        for item in ["state", "config/y", ".trash-in-memory", "usb"] {
            await expectRefusal(.notPermittedAction, .ownFolder) { try plan(Request(.rename, [path(item)], name: "new")) }
        }
        await expectRefusal(.notPermittedAction) { try plan(Request(.trash, [.root])) }
        // US-11/AC14: an item may leave the Trash.
        #expect(try plan(Request(.drop, [path(".trash-in-memory/old")], to: path("right"))).steps[0].kind == .move)
        await expectRefusal(.refusedSource) { try plan(Request(.trash, [path(".trash-in-memory/old")])) }
    }

    @Test("Two items with one name in one plan: the second never replaces the first")
    func twoWithOneName() async throws {
        stage.write("left/a.txt", "left/f/A.txt")
        let plan = try plan(Request(.copy, [path("left/a.txt"), path("left/f/A.txt")], to: path("right")))
        #expect(plan.steps[0].clash == nil)
        #expect(plan.steps[1].clash?.offers == [.skip, .keepBoth])
        await expectRefusal(.refusedSource) { try await stage.run(plan, Choices([2: .replace])) }
        try await stage.run(plan, Choices([2: .keepBoth]))
        #expect(stage.content("right/a.txt") == "content of left/a.txt")
        #expect(stage.content("right/A copy.txt") == "content of left/f/A.txt")
    }

    @Test("US-13/AC7, AC14: rename")
    func rename() async throws {
        stage.write("left/a.txt", "left/b.txt")
        func rename(_ name: String) throws -> Plan { try plan(Request(.rename, [path("left/a.txt")], name: name)) }
        await expectRefusal(.nameClash) { try rename("b.txt") }
        await expectRefusal(.nameClash) { try rename("B.txt") }
        await expectRefusal(.refusedSource) { try rename("a.txt") }
        for name in ["x/y", "", ".", "..", "a\0b", String(repeating: "é", count: 128)] {
            await expectRefusal(.nameInvalid) { try rename(name) }
        }
        #expect(try rename("A.txt").steps[0].target == path("left/A.txt"))
        #expect(try rename("line\nbreak").steps[0].target == path("left/line\nbreak"))
        await expectRefusal(.notUnderstood) { try plan(Request(.rename, [path("left/a.txt")])) }
        await expectRefusal(.notUnderstood) {
            try plan(Request(.rename, [path("left/a.txt"), path("left/b.txt")], name: "c"))
        }
    }

    @Test("US-13/AC1, AC2, AC8: names that Werf makes up")
    func freeNames() async throws {
        stage.write("left/New file.txt", "left/a.txt", "left/a copy.txt", "left/f/x")
        #expect(try plan(Request(.makeFolder, to: path("left"))).steps[0].target == path("left/New folder"))
        #expect(try plan(Request(.makeFile, to: path("left"))).steps[0].target == path("left/New file 2.txt"))
        let copies = try plan(Request(.duplicate, [path("left/a.txt"), path("left/f")]))
        #expect(copies.steps.map(\.target) == [path("left/a copy 2.txt"), path("left/f copy")])
        #expect(!copies.showGhosts)
        await expectRefusal(.nameClash) { try plan(Request(.makeFile, to: path("left"), name: "a.txt")) }
        await expectRefusal(.nameInvalid) { try plan(Request(.makeFolder, to: path("left"), name: "a/b")) }
        #expect(ItemName.variant(of: ".hidden", 1, style: .copy, isFolder: false) == ".hidden copy")
        #expect(ItemName.variant(of: "v1.2", 1, style: .copy, isFolder: true) == "v1.2 copy")
        #expect(ItemName.variant(of: String(repeating: "x", count: 255), 1, style: .copy, isFolder: false).utf8.count == 255)
    }

    @Test("US-11/AC2, AC4: delete")
    func removal() async throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/a.txt", "usb/b.txt")
        await expectRefusal(.declined) { try stage.planner.plan(Request(.deleteNow, [path("left/a.txt")])) }
        await expectRefusal(.noTrash) { try stage.planner.plan(Request(.trash, [path("usb/b.txt")])) }
        let plan = try stage.planner.plan(Request(.deleteNow, [path("usb/b.txt")], confirm: true))
        #expect(plan.warnings.map(\.code) == [.noTrash] && plan.confirm == true)
        await expectRefusal(.notUnderstood) { try stage.planner.plan(Request(.trash, [])) }
    }

    @Test("AD-04, V1: plans from Claude have no words for some steps, and always show")
    func claude() async throws {
        let stage = Stage(usbTrash: false)
        stage.write("left/a.txt", "usb/a.txt")
        await expectRefusal(.notPermittedAction) {
            try stage.planner.plan(Request(.deleteNow, [path("left/a.txt")], origin: .session, confirm: true))
        }
        let plan = try stage.planner.plan(Request(.copy, [path("left/a.txt")], to: path("usb"), origin: .request))
        #expect(plan.showGhosts && plan.steps[0].clash?.offers == [.skip, .keepBoth])
        var step = Step(n: 1, kind: .deleteNow, source: path("left/a.txt"))
        step.fingerprint = try stage.fs.read(path("left/a.txt")).fingerprint
        await expectRefusal(.notPermittedAction) {
            try stage.planner.accept(Plan(origin: .session, steps: [step], confirm: true))
        }
        await expectRefusal(.declined) { try stage.planner.accept(Plan(origin: .user, steps: [step])) }
    }

    @Test("A plan comes from outside: what is wrong in it is refused")
    func untrustedPlans() async throws {
        stage.write("left/a.txt", "left/f/x", "right/a.txt", "state/x")
        try stage.fs.addLink(path("link"), to: path("left"))
        func accept(_ steps: [Step], _ choices: Choices = Choices()) throws -> Plan {
            try stage.planner.accept(Plan(origin: .user, steps: steps), choices)
        }
        func step(_ source: String?, _ target: String?, _ choice: Choice? = nil) -> Step {
            var step = Step(n: 1, kind: .move, source: source.map(path), target: target.map(path))
            if choice != nil { step.clash = Clash(with: .file, offers: [.replace, .merge]) }
            step.choice = choice
            return step
        }
        // US-7/AC17
        await expectRefusal(.refusedSource) { try accept([step("left/a.txt", "link/a.txt", .replace)]) }
        await expectRefusal(.refusedSource) { try accept([step("left/f", "left/f/f")]) }
        await expectRefusal(.changedSince) { try accept([step("left/a.txt", "right/a.txt", .merge)]) }
        await expectRefusal(.notPermittedAction) { try accept([step("left/a.txt", "state/a.txt")]) }
        await expectRefusal(.notPermittedAction) { try accept([step("left/a.txt", ".")]) }
        await expectRefusal(.notUnderstood) { try accept([]) }
        await expectRefusal(.notUnderstood) { try accept([step("left/a.txt", nil)]) }
        await expectRefusal(.notUnderstood) { try accept([step(nil, "right/b")]) }
        await expectRefusal(.notUnderstood) { try accept([step("left/a.txt", "right/b"), step("left/f", "right/f")]) }
        await expectRefusal(.notUnderstood) { try accept([step("left/a.txt", "right/b")], Choices([2: .skip])) }
        await expectRefusal(.notUnderstood) { try accept([step("left/a.txt", "right/b")], Choices([1: .replace])) }
        var child = step("left/a.txt", "right/b")
        child.parent = 1
        await expectRefusal(.notUnderstood) { try accept([child]) }
        // The real place counts, and a missing fingerprint is filled in.
        let accepted = try accept([step("link/a.txt", "right/b")])
        #expect(accepted.steps[0].source == path("left/a.txt") && accepted.steps[0].fingerprint != nil)
        // A replace that is not allowed here, whatever the plan says.
        let bare = Stage(usbTrash: false)
        bare.write("left/f/x", "usb/f/y")
        var replace = Step(n: 1, kind: .copy, source: path("left/f"), target: path("usb/f"))
        replace.clash = Clash(with: .folder, offers: [.replace])
        await expectRefusal(.noTrash) {
            try bare.planner.accept(Plan(origin: .user, steps: [replace]), Choices(all: .replace))
        }
    }

    @Test("US-6/AC8, AC11: every clash needs a choice that is offered")
    func choices() async throws {
        stage.write("left/a.txt", "left/b.txt", "right/a.txt", "right/b.txt")
        let plan = try plan(Request(.copy, [path("left/a.txt"), path("left/b.txt")], to: path("right")))
        await expectRefusal(.nameClash) { try stage.planner.accept(plan) }
        await expectRefusal(.nameClash) { try stage.planner.accept(plan, Choices([1: .skip])) }
        await expectRefusal(.nameClash) { try stage.planner.accept(plan, Choices(all: .merge)) }
        #expect(try stage.planner.accept(plan, Choices(all: .skip)).steps.map(\.choice) == [.skip, .skip])
        #expect(try stage.planner.accept(plan, Choices(all: .skip, [2: .replace])).steps.map(\.choice) == [.skip, .replace])
    }
}

@Suite struct ValueTests {
    @Test("Paths never leave the root")
    func paths() async {
        for text in ["/etc", "..", "a/../b", "a/.."] {
            await expectRefusal(.noAccess, .outsideRoot) { try ItemPath(text) }
        }
        #expect(path("./a//b/").text == "a/b" && path("").isRoot && path(".").text == ".")
        #expect(path("a/b").isInside(path("a")) && !path("ab").isInside(path("a")) && !path("a").isInside(path("a")))
        // A combining character after the slash does not hide the slash.
        #expect(path("a/\u{301}b").parts.count == 2)
        await expectRefusal(.nameInvalid) { try ItemPath("a\0") }
    }

    @Test("Requests, plans and choices as JSON")
    func json() async throws {
        let request = try WerfJSON.decode(
            Request.self,
            from: Data(#"{"origin":"user","action":"drop","items":["left/a.txt"],"to":"right","key":"option","from":"other","cut":true,"targetShown":false,"confirm":true}"#.utf8))
        #expect(request.key == .option && request.from == .other && request.cut && !request.targetShown && request.confirm)
        let small = try WerfJSON.decode(Request.self, from: Data(#"{"action":"trash","items":["a"]}"#.utf8))
        #expect(small.origin == .user && small.targetShown && !small.confirm && small.key == .none)
        #expect(try WerfJSON.decode(Choices.self, from: Data(#"{"1":"skip","all":"replace"}"#.utf8)) == Choices(all: .replace, [1: .skip]))
        await expectRefusal(.notUnderstood) { try WerfJSON.decode(Choices.self, from: Data(#"{"x":"skip"}"#.utf8)) }
        await expectRefusal(.noAccess) { try WerfJSON.decode(Request.self, from: Data(#"{"action":"trash","items":["../a"]}"#.utf8)) }
        // The example of 5.8, without fingerprints.
        let plan = try WerfJSON.decode(
            Plan.self,
            from: Data(#"{"type":"plan","id":"6F1C0D1E-2f0a-4a53-9d5e-0a5b7f0c1a11","origin":"user","showGhosts":true,"steps":[{"n":1,"kind":"move","source":"left/a.txt","target":"right/a.txt","clash":{"with":"file","offers":["replace","skip","keepBoth"]},"choice":null}],"warnings":[{"code":"noTrash","disk":"usb"}]}"#.utf8))
        #expect(plan.id.description == "6f1c0d1e-2f0a-4a53-9d5e-0a5b7f0c1a11")
        let text = String(decoding: try WerfJSON.encode(plan), as: UTF8.self)
        #expect(text.contains(#""choice":null"#) && text.contains(#""targetFingerprint":null"#))
        #expect(try WerfJSON.decode(Plan.self, from: Data(text.utf8)) == plan)
        await expectRefusal(.notUnderstood) { try RunID("../../etc") }
    }

    @Test("Points")
    func points() async throws {
        #expect(try RunPoint("3") == RunPoint(call: 3) && RunPoint("3+50").bytes == 50 && RunPoint("0").call == 0)
        for text in ["", "+3", "3+", "a", "-1", "1+2+3", "0+5", "٣"] { await expectRefusal(.notUnderstood) { try RunPoint(text) } }
        #expect(try WerfJSON.decode([RunPoint].self, from: Data(#"[4,"4+1"]"#.utf8)) == [RunPoint(call: 4), RunPoint(call: 4, bytes: 1)])
    }

    @Test("Settings: defaults, ranges, unknown values; and the check of a data file (NAT-16)")
    func dataFiles() {
        func file(_ entries: String, version: Int = 1) -> Data {
            Data(#"{"format":"werf.settings","version":\#(version),"entries":[\#(entries)]}"#.utf8)
        }
        let changed = #""changed":"2026-12-23T14:05:00Z""#
        let good = file(#"{"id":"ghostItems",\#(changed),"value":3},{"id":"movesDays",\#(changed),"value":400},{"id":"theme",\#(changed),"value":{"a":1}}"#)
        #expect(DataFiles.settings(good).ghostItems == 3 && DataFiles.settings(good).movesDays == 30)
        #expect(DataFiles.settings(Data("{".utf8)) == Settings())
        #expect(DataFiles.settings(file(#"{"id":"movesDays",\#(changed),"value":7}"#, version: 2)).movesDays == 7)
        #expect(DataFiles.check("settings.json", good) == .init(file: "settings.json", state: .ok, entries: 3))
        #expect(DataFiles.check("settings.json", file("", version: 2)).state == .newer)
        #expect(DataFiles.check("settings.json", file("", version: 0)).state == .broken)
        #expect(DataFiles.check("places.json", good).state == .broken)
        #expect(DataFiles.check("settings 2.json", good).state == .conflictCopy)
        #expect(DataFiles.check("settings.json.conflict-20261223", good).state == .conflictCopy)
        #expect(DataFiles.check("settings.json.broken-20261223", Data()).state == .setAside)
        #expect(DataFiles.check("other.json", good).state == .unknown)
        #expect(DataFiles.check("settings.json", file(#"{"id":"x"}"#)).state == .broken)
    }
}
