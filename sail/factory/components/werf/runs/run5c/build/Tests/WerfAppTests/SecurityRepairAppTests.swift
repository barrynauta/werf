import AppKit
import Darwin
import Foundation
import Testing
import WerfCore
import WerfSystem

@testable import WerfTest

/// Run 5c: the repairs of the security review of 29 Dec 2026 on the model of the app (US-44, US-45).
@Suite(.serialized)
final class SecurityRepairAppTests {
    /// This test program itself stands for a session, for its process lives.
    private var key: ProcessKey { Processes.facts(getpid())!.key }

    private func withKey(_ body: () throws -> Void) throws {
        let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, characters: "\r",
            charactersIgnoringModifiers: "\r", isARepeat: false, keyCode: 36)!
        try Presses.during(event) { Result(catching: body) }.get()
    }

    /// Claude on, and the session in a tab of Werf, so that it is allowed.
    private func ready(_ rig: Rig) throws {
        try withKey { rig.app.setGuarded(.claudeOn, true) }
        #expect(rig.app.claude.isOn(.claudeOn))
    }

    private func call(_ rig: Rig, _ tool: String, _ input: JSONValue) async throws -> LinkReply {
        let answer = Answer()
        rig.app.serve(tool, input, Caller(key: key, kind: .claude, isInTab: true), nil, answer)
        for _ in 0..<80 {
            if let reply = answer.wait(.milliseconds(1)) { return reply }
            try await Task.sleep(for: .milliseconds(50))
        }
        throw CancellationError()
    }

    /// The text of a refusal without the number of the step.
    private func reason(_ reply: LinkReply) -> String { (reply.text ?? "").replacing(/\d+/, with: "#") }

    @Test("US-44/AC8: open_folder, add_to_stack and show_plan stay out of a folder that macOS asks about")
    func protectedFolders() async throws {
        try await withRig(["home/Documents/secret.txt", "home/work/a.txt"], facts: ["asks": true, "realInput": true]) { rig in
            try ready(rig)
            let secret = rig.path("home/Documents/secret.txt").absolute
            let open = try await call(rig, "open_folder", .object(["folder": .string(rig.path("home/Documents").absolute)]))
            #expect(open.isError == true && open.text?.contains(Rig.texts["reason.notReachable"]) == true, "\(open)")
            let stack = try await call(rig, "add_to_stack", .object(["paths": .array([.string(secret)])]))
            #expect(stack.isError == true && rig.app.boat.items.isEmpty)
            let plan = try await call(
                rig, "show_plan",
                .object([
                    "title": .string("t"),
                    "steps": .array([.object(["kind": .string("move"), "from": .string(secret), "to": .string(rig.path("home/work/s.txt").absolute)])]),
                ]))
            #expect(plan.isError == true && plan.text?.contains(Rig.texts["reason.notReachable"]) == true, "\(plan)")
            #expect(rig.has("home/Documents/secret.txt") && !rig.has("home/work/s.txt"))
            // An item in a folder that macOS does not ask about still goes on the stack.
            let fine = try await call(rig, "add_to_stack", .object(["paths": .array([.string(rig.path("home/work/a.txt").absolute)])]))
            #expect(fine.isError != true, "\(fine)")
        }
    }

    @Test("US-44/AC9, AC10: through a link it is refused too, and a protected file looks like one that is not there")
    func linksAndExistence() async throws {
        try await withRig(["home/Documents/secret.txt", "home/work/a.txt"], facts: ["asks": true, "realInput": true]) { rig in
            try ready(rig)
            symlink(rig.path("home/Documents").absolute, rig.path("home/work/docs").absolute)
            let through = try await call(rig, "open_folder", .object(["folder": .string(rig.path("home/work/docs").absolute)]))
            #expect(through.isError == true && through.text?.contains(Rig.texts["reason.notReachable"]) == true, "\(through)")
            let protected = try await call(rig, "add_to_stack", .object(["paths": .array([.string(rig.path("home/work/docs/secret.txt").absolute)])]))
            let missing = try await call(rig, "add_to_stack", .object(["paths": .array([.string(rig.path("home/work/none.txt").absolute)])]))
            #expect(protected.isError == true && missing.isError == true && reason(protected) == reason(missing), "\(protected) \(missing)")
        }
    }

    @Test("US-44/AC2: a start report of a folder that the process is not in gives no start folder, and is logged")
    func madeUpStart() async throws {
        try await withRig(["home/work/a.txt"], facts: ["realInput": true]) { rig in
            try ready(rig)
            let elsewhere = rig.path("home/work").absolute
            let report = HookReport(hook: Data(#"{"hook_event_name":"SessionStart","session_id":"s","source":"startup","cwd":"\#(elsewhere)"}"#.utf8))!
            _ = rig.app.take(report, Caller(key: key, kind: .claude, isInTab: false))
            #expect(rig.app.claude.book.sessions[key]?.startFolder == nil)
            try await rig.wait("the log line") {
                let log = (try? String(contentsOfFile: "\(rig.folder)/state/log/\(Self.today()).jsonl", encoding: .utf8)) ?? Self.anyLog(rig)
                return log.contains("startRefused")
            }
        }
    }

    @Test("US-44/AC3: a start report of the folder that the process is in counts")
    func realStart() async throws {
        try await withRig(["home/work/a.txt"], facts: ["realInput": true]) { rig in
            try ready(rig)
            let here = try #require(Processes.folder(getpid()))
            let report = HookReport(hook: Data(#"{"hook_event_name":"SessionStart","session_id":"s","source":"startup","cwd":"\#(here.absolute)"}"#.utf8))!
            _ = rig.app.take(report, Caller(key: key, kind: .claude, isInTab: false))
            #expect(rig.app.claude.book.sessions[key]?.startFolder == here)
        }
    }

    @Test("US-44/AC11: an unknown program is named with its whole path, without Always allow")
    func unknownProgram() async throws {
        try await withRig(facts: ["realInput": true]) { rig in
            rig.app.askAbout(Caller(key: key, kind: .unknown("claude")))
            let notice = try #require(rig.app.notices.first)
            #expect(notice.message.key == "allow.askUnknown")
            #expect(notice.message.values["process"]?.hasPrefix("/") == true, "\(notice.message.values)")
            #expect(!notice.buttons.map(\.label.key).contains("allow.always"))
        }
    }

    @Test("US-45/AC9: a named pipe has no preview, and reading it does not wait")
    func namedPipe() async throws {
        try await withRig(["home/work/a.txt"]) { rig in
            let pipe = rig.path("home/work/notes.txt")
            #expect(mkfifo(pipe.absolute, 0o600) == 0)
            let reader = PreviewReader(files: rig.app.files, asked: rig.app.asked)
            let entry = FolderEntry(name: "notes.txt", kind: .other)
            let start = ContinuousClock.now
            // Off the main thread, as the preview reads.
            let content: PreviewContent? = await Task.detached { reader.read(pipe, entry, isPlain: true) }.value
            #expect(ContinuousClock.now - start < .seconds(1))
            if case .cannot? = content {} else { Issue.record("\(String(describing: content))") }
        }
    }

    private static func today() -> String { Date().formatted(.iso8601.year().month().day()) }
    private static func anyLog(_ rig: Rig) -> String {
        let folder = "\(rig.folder)/state/log"
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []
        return names.compactMap { try? String(contentsOfFile: "\(folder)/\($0)", encoding: .utf8) }.joined()
    }
}
