import Foundation
import Testing

@testable import WerfCore

@Suite("What a session may say (5.4)")
struct ToolTests {
    private func call(_ tool: String, _ input: String = "{}") throws -> ToolCall {
        try ToolCall(tool, WerfJSON.decode(JSONValue.self, from: Data(input.utf8)), appTexts)
    }
    private func refusal(_ tool: String, _ input: String = "{}") -> String? {
        do { _ = try call(tool, input) } catch let error as ToolRefusal { return error.message.key } catch { return "\(error)" }
        return nil
    }

    @Test("US-20/AC11: seven tools, and no other word", arguments: ["empty_trash", "delete_now", "run", "Look", "list_folder", ""])
    func names(_ tool: String) {
        #expect(refusal(tool) == "ans.noTool" && ToolCall.names.count == 7)
    }

    @Test("Each tool with what it needs")
    func inputs() throws {
        #expect(try call("look") == .look)
        #expect(try call("open_folder", #"{"folder":"/a"}"#) == .openFolder(path("a")))
        #expect(try call("select_items", #"{"tab":"t","paths":["/a"]}"#) == .selectItems(tab: "t", [path("a")]))
        #expect(try call("set_view", #"{"tab":"t","sort":{"column":"size","ascending":false}}"#) == .setView(tab: "t", view: nil, sort: SortOrder(.size, ascending: false)))
        #expect(try call("set_view", #"{"tab":"t","view":"list"}"#) == .setView(tab: "t", view: .list, sort: nil))
        #expect(try call("set_view", #"{"tab":"t","view":"icons"}"#) == .setView(tab: "t", view: .icons, sort: nil))
        #expect(try call("add_to_stack", #"{"paths":["/a","/b"]}"#) == .addToStack([path("a"), path("b")]))
        #expect(try call("plan_result", #"{"plan":"p"}"#) == .planResult("p"))
    }

    @Test("What does not fit is refused", arguments: [
        ("open_folder", "{}"), ("open_folder", #"{"folder":"a"}"#), ("open_folder", #"{"folder":5}"#), ("select_items", #"{"paths":["/a"]}"#),
        ("add_to_stack", #"{"paths":[]}"#), ("add_to_stack", #"{"paths":["/a","b"]}"#), ("set_view", #"{"tab":"t","view":"grid"}"#),
        ("set_view", #"{"tab":"t","sort":{"column":"x"}}"#), ("show_plan", #"{"title":"x"}"#), ("show_plan", #"{"steps":[3]}"#),
        ("show_plan", #"{"steps":[{"kind":"move","from":"/a"}]}"#), ("show_plan", #"{"steps":[{"kind":"rename","from":"/a/b","to":"/c/b"}]}"#),
        ("show_plan", #"{"steps":[{"kind":"trash","from":"/"}]}"#), ("plan_result", "[]"),
    ])
    func refused(_ tool: String, _ input: String) { #expect(refusal(tool, input) == "ans.badStep") }

    @Test("AD-04: a plan of a session has no word for what only the user does", arguments: ["deleteNow", "delete", "replace", "setTags", "emptyTrash", "makeFile"])
    func kinds(_ kind: String) {
        #expect(SessionStep.Kind(rawValue: kind) == nil && refusal("show_plan", #"{"steps":[{"kind":"\#(kind)","from":"/a","to":"/b"}]}"#) == "ans.badStep")
    }

    @Test("A plan with all kinds, and one that is too long")
    func plans() throws {
        let steps = #"{"title":"t","steps":[{"kind":"copy","from":"/a","to":"/b"},{"kind":"trash","from":"/a"},{"kind":"makeFolder","to":"/c"},{"kind":"rename","from":"/x/a","to":"/x/b"}]}"#
        let wanted = [
            SessionStep(.copy, from: path("a"), to: path("b")), SessionStep(.trash, from: path("a")), SessionStep(.makeFolder, to: path("c")),
            SessionStep(.rename, from: path("x/a"), to: path("x/b")),
        ]
        #expect(try call("show_plan", steps) == .showPlan(title: "t", wanted))
        let many = Array(repeating: #"{"kind":"trash","from":"/a"}"#, count: ToolCall.mostSteps + 1).joined(separator: ",")
        #expect(refusal("show_plan", "{\"steps\":[\(many)]}") == "ans.tooLong")
    }
}

@Suite("The plan of a session (4.4)")
struct SessionPlanTests {
    let stage = Stage(usbTrash: false)

    private func plan(_ steps: SessionStep..., guarded: [ItemPath] = []) throws -> Plan { try stage.planner.plan(session: steps, guarded: guarded, appTexts) }
    private func refusal(_ steps: SessionStep..., guarded: [ItemPath] = []) -> String? {
        do { _ = try stage.planner.plan(session: steps, guarded: guarded, appTexts) } catch { return error.message.key }
        return nil
    }

    @Test("US-20/AC1, AC4, AC5: nothing changes before the user's yes; after it the plan runs, and one undo brings all back")
    func run() async throws {
        stage.write("left/a", "left/b")
        let plan = try plan(
            SessionStep(.makeFolder, to: path("right/new")), SessionStep(.move, from: path("left/a"), to: path("right/new/a")),
            SessionStep(.trash, from: path("left/b")))
        #expect(plan.origin == .session && plan.showGhosts && stage.exists("left/a") && !stage.exists("right/new"))
        let result = try await stage.run(plan)
        #expect(result.items.map(\.state) == [.done, .done, .done] && stage.exists("right/new/a") && !stage.exists("left/b"))
        try await stage.undo()
        #expect(stage.exists("left/a") && stage.exists("left/b") && !stage.exists("right/new"))
    }

    @Test("US-9: a new folder that the user put something in stays at an undo")
    func undoKeeps() async throws {
        stage.write("left/a")
        try await stage.run(plan(SessionStep(.makeFolder, to: path("right/new")), SessionStep(.move, from: path("left/a"), to: path("right/new/a"))))
        stage.write("right/new/mine")
        let result = try await stage.undo()
        #expect(stage.exists("left/a") && stage.exists("right/new/mine") && result.items.map(\.detail) == [nil, .itemChanged])
    }

    @Test("US-20/AC15: Werf's own data and the files of Claude are out of bounds, from either side", arguments: ["config/a", "state/log/x", "claude/x"])
    func ownData(_ place: String) throws {
        for folder in ["config", "state", "state/log", "claude"] { try stage.fs.addFolder(path(folder)) }
        stage.write("left/a", place)
        let planner = Planner(fs: stage.fs, settings: { var settings = Settings(); settings.ownFolders = [path("config"), path("state")]; return settings }())
        func refusal(_ step: SessionStep) -> String? {
            do { _ = try planner.plan(session: [step], guarded: [path("claude")], appTexts) } catch { return error.message.key }
            return nil
        }
        #expect(refusal(SessionStep(.move, from: path("left/a"), to: path(place + "2"))) == "ans.ownData")
        #expect(refusal(SessionStep(.copy, from: path(place), to: path("left/x"))) == "ans.ownData")
        #expect(refusal(SessionStep(.trash, from: path(place).parent)) == "ans.ownData")
        #expect(refusal(SessionStep(.trash, from: path("left/a"))) == nil)
    }

    @Test("US-20/AC23: on a disk without a Trash nothing is put away and nothing is replaced")
    func noTrash() async throws {
        stage.write("usb/old", "usb/gone", "left/old")
        let plan = try plan(SessionStep(.trash, from: path("usb/gone")), SessionStep(.copy, from: path("left/old"), to: path("usb/old")))
        #expect(plan.steps.map(\.refused) == [.noTrash, .noTrash] && plan.steps.allSatisfy { $0.clash == nil } && plan.warnings.count == 1)
        let result = try await stage.run(plan)
        #expect(result.items.map(\.reason) == [.noTrash, .noTrash] && stage.content("usb/old") == "content of usb/old" && stage.exists("usb/gone"))
    }

    @Test("US-20/AC18: a name that is taken is a clash without a merge; two steps to one name too")
    func clashes() async throws {
        stage.write("left/a", "left/b", "right/a")
        let plan = try plan(SessionStep(.move, from: path("left/a"), to: path("right/a")), SessionStep(.copy, from: path("left/b"), to: path("right/c")), SessionStep(.copy, from: path("left/a"), to: path("right/c")))
        #expect(plan.steps[0].clash?.offers == [.replace, .skip, .keepBoth] && plan.steps[2].clash?.offers == [.skip, .keepBoth])
        await expectRefusal(.nameClash) { try await stage.run(plan) }
        #expect(stage.exists("left/a"))
    }

    @Test("US-20/AC12: an item that changed meanwhile is skipped")
    func changed() async throws {
        stage.write("left/a", "left/b")
        let plan = try plan(SessionStep(.move, from: path("left/a"), to: path("right/a")), SessionStep(.move, from: path("left/b"), to: path("right/b")))
        try stage.fs.write(path("left/a"), Data("another".utf8))
        let result = try await stage.run(plan)
        #expect(result.items.map(\.state) == [.skipped, .done] && stage.content("left/a") == "another")
    }

    @Test("What cannot be done is refused at once, with the number of its step")
    func steps() throws {
        stage.write("left/a", "right/f")
        #expect(refusal(SessionStep(.move, from: path("left/zz"), to: path("right/a"))) == "ans.badStep")
        #expect(refusal(SessionStep(.move, from: path("left"), to: path("left/in"))) == "ans.badStep")
        #expect(refusal(SessionStep(.move, from: path("left/a"), to: path("left/a"))) == "ans.badStep")
        #expect(refusal(SessionStep(.move, from: path("left/a"), to: path("nowhere/a"))) == "ans.badStep")
        #expect(refusal(SessionStep(.makeFolder, to: path("right/f"))) == "ans.badStep")
        do { _ = try stage.planner.plan(session: [SessionStep(.trash, from: path("left/a")), SessionStep(.trash, from: path("zz"))], guarded: [], appTexts) } catch {
            #expect(error.message.values["n"] == "2")
        }
        for n in 0..<16 { try stage.fs.addFolder(path("t\(n)")); try stage.fs.write(path("t\(n)/f"), Data()); try stage.fs.addFolder(path("u\(n)")) }
        let wide = (0..<16).map { SessionStep(.move, from: path("t\($0)/f"), to: path("u\($0)/f")) }
        #expect(throws: ToolRefusal("ans.tooManyFolders")) { try stage.planner.plan(session: wide, guarded: [], appTexts) }
        #expect(throws: ToolRefusal("ans.tooLong")) {
            try stage.planner.plan(session: Array(repeating: SessionStep(.trash, from: path("left/a")), count: 2001), guarded: [], appTexts)
        }
    }

    @Test("US-20/AC16: which folders are named, and with which mark")
    func folders() throws {
        stage.write("left/a")
        let plan = try plan(SessionStep(.makeFolder, to: path("right/n")), SessionStep(.copy, from: path("left/a"), to: path("right/n/a")))
        #expect(Planner.folders(of: plan.steps) == [path("left"), path("right"), path("right/n")])
        let home = path("Users/x"), clouds = [path("Users/x/Cloud")]
        func marks(_ folder: String, target: Bool = true) -> [FolderMarks] { FolderMarks.of(path(folder), home: home, clouds: clouds, isTarget: target) }
        #expect(marks("Users/x/Cloud/a") == [.leavesMac] && marks("Users/x/Cloud", target: false) == [])
        #expect(marks("Users/x/.ssh") == [.hidden] && marks("Users/x/Library/a") == [.system] && marks("Users/x/a") == [])
        #expect([FolderMarks.leavesMac, .hidden, .system].allSatisfy { appTexts.has($0.textKey) })
    }
}

@Suite("The address of a tab in another terminal (US-18/AC14)")
struct TabAddressTests {
    @Test func onlyTheExactFormOfWarp() {
        let id = "7c3c9261e11e4710a71c1e01ec644fce"
        #expect(TabAddress.inWarp("warp://session/" + id)?.absoluteString == "warp://session/" + id)
        for wrong in [
            nil, "", "warp://session/", "warp://session/" + id + "0", "warp://session/" + id.dropLast() + "/", "warp://session/" + id + "?x=1",
            "warp://action/new_tab?path=/", "https://session/" + id, "file:///Applications", " warp://session/" + id,
            "warp://session/" + id.dropLast() + "é",
        ] { #expect(TabAddress.inWarp(wrong) == nil, "\(wrong ?? "nothing")") }
    }
}
