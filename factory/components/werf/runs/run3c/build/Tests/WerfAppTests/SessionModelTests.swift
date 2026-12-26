import AppKit
import Foundation
import Testing
import WerfCore
import WerfSystem

@testable import WerfTest

/// The boat, the permission of sessions and their plans, on the model alone.
@Suite(.serialized)
final class SessionModelTests {
    /// This test program itself stands for a session, for its process lives.
    private var key: ProcessKey { Processes.facts(getpid())!.key }

    /// Off the main thread, as the desk does it.
    private func plan(_ rig: Rig, _ steps: SessionStep...) async throws -> Plan {
        let planner = rig.app.planner, texts = Rig.texts
        return try await Task.detached { try planner.plan(session: steps, guarded: [], texts) }.value
    }

    /// Acts as in the handling of a key, which counts as real when the facts say so.
    private func withKey(_ body: () throws -> Void) throws {
        let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, characters: "\r",
            charactersIgnoringModifiers: "\r", isARepeat: false, keyCode: 36)!
        try Presses.during(event) { Result(catching: body) }.get()
    }

    private func press(_ rig: Rig, _ key: String) throws {
        let found = rig.app.notices.lazy.compactMap { notice in notice.buttons.first { $0.label.key == key }.map { (notice.id, $0) } }.first
        let (id, button) = try #require(found)
        button.act(id)
    }

    @Test func aSentPressGivesNoAccess() async throws {
        try await withRig(facts: ["realInput": false]) { rig in
            let app = rig.app
            app.askAbout(Caller(key: key, kind: .claude))
            try press(rig, "allow.yes")
            try withKey { try press(rig, "allow.yes") }
            #expect(app.claude.gate.given[key] != .allowed && rig.notices.contains("allow.notReal"))
            for setting in [GuardedSetting.terminalAccess, .remoteInput] {
                app.setGuarded(setting, true)
                #expect(!app.isOn(guarded: setting))
            }
            #expect(rig.notices.contains("set.realClick"))
            // Less access never needs a real press.
            app.setGuarded(.claudeOn, false)
            #expect(!app.isOn(guarded: .claudeOn))
            app.setGuarded(.claudeOn, true)
            #expect(!app.isOn(guarded: .claudeOn))
        }
    }

    @Test func aRealPressAllowsAndANoStands() async throws {
        try await withRig(facts: ["realInput": true]) { rig in
            let app = rig.app
            app.askAbout(Caller(key: key, kind: .claude))
            #expect(rig.notices == ["allow.ask"])
            // An access tool presses without a key or a click.
            try press(rig, "allow.yes")
            #expect(app.claude.gate.given[key] == nil && rig.notices.contains("allow.notReal"))
            try withKey { try press(rig, "allow.yes") }
            #expect(app.claude.gate.given[key] == .allowed && app.allowedSessions == [key] && rig.notices.isEmpty)
            app.takeBack(key)
            #expect(app.claude.gate.given[key] == .refused && app.allowedSessions.isEmpty)
            app.askAbout(Caller(key: key, kind: .unknown("odd\nname")))
            #expect(rig.notices == ["allow.askUnknown"])
            #expect(app.notices[0].buttons.map(\.label.key) == ["allow.yes", "allow.no"])
        }
    }

    @Test func aPlanOfASessionWaitsForARealEnter() async throws {
        try await withRig(["home/a.txt"], facts: ["realInput": false]) { rig in
            let app = rig.app, answer = Answer()
            let steps = try await plan(rig, SessionStep(.move, from: rig.path("home/a.txt"), to: rig.path("home/Documents/a.txt")))
            app.propose(steps, "Sort", from: key, answer)
            #expect(rig.notices == ["plan.notice.one"] && rig.has("home/a.txt"))
            app.look(atPlan: try #require(answer.id))
            try await rig.wait("ghost files") { app.ghosts != nil }
            app.acceptGhosts()
            #expect(app.ghosts != nil && rig.notices.contains("plan.notReal"))
            try rig.use(["realInput": true])
            try await rig.wait("a real key") {
                try? withKey { app.acceptGhosts() }
                return app.ghosts == nil
            }
            try await rig.wait("the move") { rig.has("home/Documents/a.txt") }
            #expect(!rig.has("home/a.txt"))
            let told = try #require(answer.wait(.seconds(1))?.text)
            #expect(told.contains("accepted"))
            try await rig.idle()
        }
    }

    @Test func plansHaveALimitAndEndWithTheirSession() async throws {
        try await withRig(["home/a.txt"]) { rig in
            let app = rig.app
            let steps = try await plan(rig, SessionStep(.trash, from: rig.path("home/a.txt")))
            var answers: [Answer] = []
            for _ in 0..<ToolCall.mostWaitingPerSession {
                #expect(app.planLimit(key) == nil)
                answers.append(Answer())
                app.propose(steps, "", from: key, answers.last!)
            }
            #expect(app.planLimit(key)?.message.key == "ans.waitOwn")
            let other = ProcessKey(pid: 1, start: 1)
            #expect(app.planLimit(other) == nil)
            for n in 0..<7 { app.propose(steps, "", from: ProcessKey(pid: 2, start: Int64(n / 3)), Answer()) }
            #expect(app.planLimit(other)?.message.key == "ans.waitAll")
            app.withdraw(plansOf: key)
            #expect(answers.allSatisfy { $0.wait(.zero)?.text?.contains("cancelled") == true } && rig.notices.count == 7 && rig.has("home/a.txt"))
            app.cancelPlans()
            #expect(rig.notices.isEmpty)
        }
    }

    @Test func theBoatHoldsPathsAndStaysAfterARestart() async throws {
        let rig = try await Rig(["home/a.txt", "home/b.txt"])
        rig.app.putOnBoat([rig.path("home/a.txt"), rig.path("home/b.txt")])
        try await rig.wait("the load") { rig.app.boat.items.count == 2 }
        try await rig.wait("the file") { rig.text("config/stack.json")?.contains("b.txt") == true }
        #expect(rig.has("home/a.txt"))
        rig.stop()
        let again = try await Rig(in: rig.folder)
        #expect(again.app.boat.items.map(\.path.name) == ["a.txt", "b.txt"])
        try await again.go(.left, "home/Documents")
        again.app.run(.boatMove)
        try await again.wait("the move") { again.has("home/Documents/a.txt") && again.has("home/Documents/b.txt") }
        try await again.wait("an empty boat") { again.app.boat.items.isEmpty }
        again.end()
    }

    @Test func everyKindOfSessionStateHasAText() {
        for state in SessionState.allCases { #expect(Rig.texts.has("sess.\(state.rawValue)"), "sess.\(state.rawValue)") }
    }
}

extension AppModel { fileprivate func isOn(guarded setting: GuardedSetting) -> Bool { claude.isOn(setting) } }
