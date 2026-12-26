import Darwin
import Foundation
import Testing

@testable import WerfCore

/// The test program from the outside (5.8), on real disks.
@Suite struct ToolTests {
    private func move(_ items: String, to: String, _ more: String = "") -> String {
        #"{"origin":"user","action":"move","items":[\#(items)],"to":"\#(to)"\#(more)}"#
    }

    @Test("Exit codes, and nothing written outside the root")
    func exitCodes() throws {
        let tool = try Tool(disks: Disks())
        try tool.write("a/x.txt", "new")
        try tool.write("b/x.txt", "old")
        let plan = try tool.plan(move(#""a/x.txt""#, to: "b"))
        let choices = try tool.input(#"{"all":"replace"}"#)

        let clash = try tool.run("run", plan)
        #expect(clash.code == 1 && clash.lines.last?.reason == "nameClash" && clash.error.contains("nameClash"))
        #expect(try tool.run("run", plan, "--choices", choices, "--stop-after", "999").code == 2)
        #expect(tool.text("a/x.txt") == "new" && tool.text("b/x.txt") == "old")

        for request in [
            move(#""../x""#, to: "b"), move(#""a/x.txt""#, to: "/tmp"), move(#""/etc/hosts""#, to: "b"),
        ] {
            let answer = try tool.run("plan", tool.input(request))
            #expect(answer.code == 1 && answer.lines.first?.reason == "noAccess", "\(request)")
        }
        try FileManager.default.createSymbolicLink(
            atPath: tool.root.path + "/out", withDestinationPath: FileManager.default.temporaryDirectory.path)
        #expect(try tool.run("plan", tool.input(move(#""a/x.txt""#, to: "out"))).lines.first?.detail == "outsideRoot")

        for wrong in [["bogus"], ["run"], ["plan", "/none"], ["plan", try tool.input("{")], ["recover", "--stop-after", "x"], ["--now", "x", "recover"]] {
            let process = tool.process(wrong)
            process.standardError = FileHandle.nullDevice
            process.standardOutput = FileHandle.nullDevice
            try process.run()
            process.waitUntilExit()
            #expect(process.terminationStatus == 2, "\(wrong)")
        }

        let done = try tool.run("run", plan, "--choices", choices, "--trace", sandboxed: true)
        #expect(done.code == 0 && done.result?.state == "finished", "\(done.text) \(done.error)")
        #expect(done.lines.filter { $0.call != nil }.map(\.n) == (0..<done.lines.count { $0.call != nil }).map { $0 + 1 })
        #expect(tool.text("b/x.txt") == "new" && tool.text(".werf-test-trash/x.txt") == "old" && tool.names("a").isEmpty)
        // The same plan again finds nothing to move, and leaves what is there alone.
        let again = try tool.run("run", plan, "--choices", choices)
        #expect(again.code == 0 && again.result?.results?.first?.reason == "gone" && tool.text("b/x.txt") == "new")
    }

    @Test(
        "US-7/AC3, AC21: a real KILL at every call, then recover",
        arguments: [["APFS"], ["ExFAT"], ["APFS", "--no-safe-rename", "usb"], ["APFS", "--no-trash", "usb"]])
    func killEverywhere(_ setup: [String]) throws {
        let tool = try Tool(disks: Disks([("usb", setup[0], "20m")]), options: Array(setup.dropFirst()))
        let choices = try tool.input(#"{"all":"replace"}"#)
        let request = move(#""a/x","a/f""#, to: "usb/b")
        var number = 0
        while true {
            tool.remove("a", "usb/b", "state")
            try tool.write("a/x", "new x")
            try tool.write("a/f/inside", "inside")
            try tool.write("a/f/empty", "")
            try tool.write("usb/b/x", "old x")
            // Every third point stands inside the first copy.
            let isInside = number % 3 == 2
            let answer = try tool.run(
                "run", tool.plan(request), "--choices", choices, "--stop-after", isInside ? "3+2" : "\(number)")
            if answer.code == 2 { break }
            try #require(answer.code == 137, "\(number): \(answer.text) \(answer.error)")
            // Recovery itself is stopped too, now and then.
            if number % 2 == 1 {
                let stopped = try tool.run("recover", "--stop-after", "2")
                #expect([137, 2].contains(stopped.code))
            }
            let recovered = try tool.run("recover")
            #expect(recovered.code == 0 && recovered.result != nil, "\(number): \(recovered.text) \(recovered.error)")
            #expect(try tool.run("recover").lines.count == 1)

            let there = tool.names("usb/b").filter { !$0.hasPrefix("._") }
            #expect(!there.contains { $0.hasPrefix(".werf-") }, "\(number): \(there)")
            let new = tool.text("usb/b/x")
            #expect(new == "new x" || (new == "old x" && tool.text("a/x") == "new x"), "\(number): \(String(describing: new))")
            for (name, text) in [("inside", "inside"), ("empty", "")] {
                #expect(tool.text("a/f/\(name)") == text || tool.text("usb/b/f/\(name)") == text, "\(number): \(name)")
            }
            #expect(try tool.run("data", "check").lines.last?.unfinishedRuns == 0)
            number += 1
        }
        #expect(number > 20)
    }

    @Test("A session: undo, redo, put back, hold, and a file changed during the hold")
    func session() throws {
        let tool = try Tool(disks: Disks([("usb", "APFS", "20m")]))
        try tool.write("a/x", "x")
        try tool.write("a/y", "y")
        try tool.write("usb/b/other", "")
        let session = try ToolSession(tool)

        try session.send(#"{"do":"run","plan":\#(session.plan(move(#""a/x""#, to: "usb/b")))}"#)
        let first = try session.next { $0.type == "result" }.line
        #expect(first.state == "finished" && tool.text("usb/b/x") == "x")
        try session.send(#"{"do":"undo"}"#)
        #expect(try session.next { $0.type == "result" }.line.state == "finished")
        #expect(tool.text("a/x") == "x" && tool.text("usb/b/x") == nil)

        // US-9/AC3, on two disks: the old item comes back when the moved one is home.
        try tool.write("usb/b/x", "old x")
        try session.send(#"{"do":"run","plan":\#(session.plan(move(#""a/x""#, to: "usb/b"))),"choices":{"all":"replace"}}"#)
        #expect(try session.next { $0.type == "result" }.line.state == "finished" && tool.text("usb/b/x") == "x")
        try session.send(#"{"do":"undo"}"#)
        #expect(try session.next { $0.type == "result" }.line.results?.first?.state == "done")
        #expect(tool.text("a/x") == "x" && tool.text("usb/b/x") == "old x")
        tool.remove("usb/b/x")

        // US-7/AC8: another program saves the file while the copy is held.
        try session.send(#"{"do":"run","plan":\#(session.plan(move(#""a/y""#, to: "usb/b"))),"pauseAt":"4"}"#)
        #expect(try session.next { $0.type == "held" }.line.at == "4")
        try tool.write("a/y", "a new version of y")
        try session.send(#"{"do":"continue"}"#)
        let changed = try session.next { $0.type == "result" }.line
        #expect(changed.results?.first?.reason == "changedSince" && tool.text("a/y") == "a new version of y")

        // Lines that mean nothing do not end the session, but its exit code tells.
        try session.send("nonsense")
        #expect(try session.next { $0.type == "error" }.line.reason == "notUnderstood")
        try session.send(#"{"do":"run","plan":\#(session.plan(move(#""a/x""#, to: "usb/b")))}"#)
        let last = try #require(try session.next { $0.type == "result" }.line.run)
        try session.send(#"{"do":"putBack","id":"\#(last)-1"}"#)
        #expect(try session.next { $0.type == "result" }.line.state == "finished" && tool.text("a/x") == "x")
        try session.send(#"{"do":"quit"}"#)
        #expect(try session.end() == 2)
        #expect(tool.names("state/journal").isEmpty)
        #expect(try tool.run("moves", "list").lines.count >= 3)
    }

    @Test("US-8/AC2, AC3: every pause is told, also after a hold and when resume follows at once", arguments: [true, false])
    func pause(waits: Bool) throws {
        let tool = try Tool(disks: Disks([("usb", "APFS", "40m")]))
        try tool.write("a/x", String(repeating: "x", count: 8_000_000))
        let session = try ToolSession(tool)
        try session.send(#"{"do":"run","plan":\#(session.plan(move(#""a/x""#, to: "usb"))),"pauseAt":"3+4000000"}"#)
        if waits { try session.next { $0.type == "held" } }
        try session.send(#"{"do":"pause"}"#)
        if waits { try session.next { $0.state == "paused" } }
        try session.send(#"{"do":"resume"}"#)
        if !waits { try session.next { $0.state == "paused" } }
        #expect(try session.next { $0.type == "result" }.line.state == "finished")
        #expect(try session.end() == 0)
    }

    @Test("FD3: a recovery with nothing to do leaves every file as it was, to its dates")
    func nothingToRecover() throws {
        let tool = try Tool(disks: Disks())
        try tool.write("left/a.txt", "a")
        try tool.write("left/b.txt", "b")
        try tool.write("right/other", "")
        let answer = try tool.run("run", tool.plan(move(#""left/b.txt""#, to: "right")))
        #expect(answer.code == 0, "\(answer.text) \(answer.error)")
        func marks() -> [String] {
            ["left", "left/a.txt", "right", "right/b.txt"].map { name in
                var info = stat()
                lstat(tool.root.path + "/" + name, &info)
                return "\(name) \(info.st_ino) \(info.st_mode) \(info.st_size) \(info.st_mtimespec) \(info.st_ctimespec)"
            }
        }
        let before = marks()
        for options in [[], ["--trace"]] {
            let process = tool.process(["recover"] + options)
            process.standardOutput = FileHandle.nullDevice
            try process.run()
            process.waitUntilExit()
            #expect(process.terminationStatus == 0)
        }
        #expect(marks() == before && tool.text("left/a.txt") == "a")
    }

    @Test("O2: a damaged journal is set aside, and recover ends well", arguments: ["garbage\n{}\n", "{\"type\":\"plan\",\"version\":2}\n"])
    func damagedJournal(_ text: String) throws {
        let tool = try Tool(disks: Disks())
        try tool.write("left/a.txt", "a")
        try tool.write("right/other", "")
        let stopped = tool.process(["run", try tool.plan(move(#""left/a.txt""#, to: "right")), "--stop-after", "2"])
        stopped.standardOutput = FileHandle.nullDevice
        try stopped.run()
        stopped.waitUntilExit()
        let all = try #require(FileManager.default.enumerator(atPath: tool.root.path)?.allObjects as? [String])
        let journal = try #require(all.first { $0.hasSuffix(".jsonl") && $0.contains("journal/") })
        let folder = tool.root.appending(path: (journal as NSString).deletingLastPathComponent)
        let bad = "00000000-0000-4000-8000-000000000001.jsonl"
        try Data(text.utf8).write(to: folder.appending(path: bad))
        let answer = try tool.run("recover")
        #expect(answer.code == 0 && answer.lines.count { $0.type == "result" } == 1, "\(answer.text) \(answer.error)")
        #expect(answer.error.contains("\(bad).broken-") && tool.text("left/a.txt") == "a")
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        #expect(names.count == 1 && names[0].hasPrefix("\(bad).broken-"))
        #expect(try String(contentsOf: folder.appending(path: names[0]), encoding: .utf8) == text)
        let again = try tool.run("recover")
        #expect(again.code == 0 && again.error.isEmpty)
    }

    @Test("US-7/AC20: a disk that is pulled out during a move, and comes back", arguments: ["APFS", "ExFAT"])
    func pulledOut(_ type: String) throws {
        let tool = try Tool(disks: Disks([("usb", type, "20m")]))
        try tool.write("a/x", String(repeating: "x", count: 2_000_000))
        try tool.write("a/y", "")
        try tool.write("usb/b/other", "")
        let session = try ToolSession(tool)
        try session.send(#"{"do":"run","plan":\#(session.plan(move(#""a/x","a/y""#, to: "usb/b"))),"pauseAt":"3+1000000"}"#)
        try session.next { $0.type == "held" }
        try tool.disks.detach("usb")
        try session.send(#"{"do":"continue"}"#)
        let result = try session.next { $0.type == "result" }.line
        #expect(result.results?.allSatisfy { $0.state == "failed" && $0.detail == "driveGone" } == true, "\(result)")
        #expect(try session.end() == 0)
        #expect(tool.names("a") == ["x", "y"])

        let without = try tool.run("recover")
        #expect(without.code == 0)
        try tool.disks.attach("usb")
        let with = try tool.run("recover")
        #expect(with.code == 0)
        #expect(tool.names("usb/b").filter { !$0.hasPrefix("._") } == ["other"], "\(with.text)")
        #expect(tool.names("state/journal").isEmpty)
    }

    @Test("US-7/AC20: a stop, a disk that is away at recover, and that comes back", arguments: ["APFS", "ExFAT"])
    func remounted(_ type: String) throws {
        let tool = try Tool(disks: Disks([("usb", type, "20m")]))
        try tool.write("usb/a/x", "x")
        try tool.write("usb/a/empty", "")
        try tool.write("b/other", "")
        let plan = try tool.plan(move(#""usb/a""#, to: "b"))
        // Stop when the copy has its name and the original is still there.
        let trace = try tool.run("run", plan, "--stop-after", "11", "--trace")
        #expect(trace.code == 137)
        try tool.disks.detach("usb")
        let away = try tool.run("recover")
        #expect(away.code == 0 && away.result?.results?.first?.reason == "driveUnavailable", "\(away.text)")
        #expect(!tool.names("state/journal").isEmpty)
        try tool.disks.attach("usb")
        #expect(try tool.run("recover").code == 0)
        #expect(tool.names("state/journal").isEmpty && !tool.names("b").contains { $0.hasPrefix(".werf-") })
        for (name, text) in [("x", "x"), ("empty", "")] {
            #expect(tool.text("usb/a/\(name)") == text || tool.text("b/a/\(name)") == text)
        }
    }

    @Test("US-10/AC12: the mark of a download stays, also on a copy to another disk", arguments: ["APFS", "ExFAT"])
    func quarantine(_ type: String) throws {
        let tool = try Tool(disks: Disks([("usb", type, "20m")]))
        try tool.write("a/app/run", "#!/bin/sh")
        try tool.write("usb/b/other", "")
        let mark = Array("0083;66000000;Safari;".utf8)
        func marks(_ path: String) -> Bool {
            var value = [UInt8](repeating: 0, count: 200)
            let count = getxattr(tool.root.path + "/" + path, "com.apple.quarantine", &value, 200, 0, 0)
            return count > 0 && String(decoding: value[..<count], as: UTF8.self).contains("Safari")
        }
        for path in ["a/app", "a/app/run"] {
            #expect(setxattr(tool.root.path + "/" + path, "com.apple.quarantine", mark, mark.count, 0, 0) == 0)
        }
        #expect(try tool.run("run", tool.plan(#"{"origin":"user","action":"copy","items":["a/app"],"to":"usb/b"}"#)).code == 0)
        #expect(marks("usb/b/app") && marks("usb/b/app/run"))
        #expect(try tool.run("run", tool.plan(#"{"origin":"user","action":"duplicate","items":["a/app"]}"#)).code == 0)
        #expect(marks("a/app copy") && marks("a/app copy/run"))
        #expect(try tool.run("run", tool.plan(move(#""a/app""#, to: "usb"))).code == 0 && marks("usb/app/run"))
    }

    @Test("Recent moves with a set clock, and the question before the Trash is emptied")
    func movesAndTrash() throws {
        var tool = try Tool(disks: Disks())
        tool.options = ["--now", "2026-01-01T12:00:00Z"]
        try tool.write("a/x", "x")
        try tool.write("a/y", "yy")
        try tool.write("b/other", "")
        #expect(try tool.run("run", tool.plan(move(#""a/x""#, to: "b"))).code == 0)
        let id = try #require(try tool.run("moves", "list").lines.first?.id)
        let back = try tool.run("moves", "put-back", id)
        #expect(try back.lines.first?.type == "plan" && tool.run("run", tool.input(back.text)).code == 0)
        #expect(tool.text("a/x") == "x")
        tool.options = ["--now", "2026-02-15T12:00:00Z"]
        #expect(try tool.run("moves", "list").lines.isEmpty)

        #expect(try tool.run("run", tool.plan(#"{"origin":"user","action":"trash","items":["a/x"]}"#)).code == 0)
        let question = try tool.run("trash", "empty")
        #expect(question.code == 1 && question.lines.first?.count == 1 && question.lines.first?.bytes == 1)
        #expect(try tool.run("run", tool.plan(#"{"origin":"user","action":"trash","items":["a/y"]}"#)).code == 0)
        #expect(try tool.run("trash", "empty", "--confirm").code == 0)
        #expect(tool.names(".werf-test-trash") == ["y"])
        #expect(try tool.run("moves", "clear").code == 0)
    }

    @Test("US-7/AC1, AC2: a copy of 100 MB that is killed after 50 MB")
    func hundredMegabytes() throws {
        let tool = try Tool(disks: Disks([("usb", "APFS", "150m")]))
        try FileManager.default.createDirectory(at: tool.root.appending(path: "a"), withIntermediateDirectories: true)
        let source = tool.root.appending(path: "a/big")
        var content = Data(capacity: 100_000_000)
        for block in 0..<100 { content.append(Data(repeating: UInt8(block), count: 1_000_000)) }
        try content.write(to: source)
        let plan = try tool.plan(#"{"origin":"user","action":"copy","items":["a/big"],"to":"usb"}"#)
        #expect(try tool.run("run", plan, "--stop-after", "3+50000000").code == 137)
        #expect(try tool.names("usb").contains { $0.hasSuffix(".partial") } && Data(contentsOf: source) == content)
        #expect(tool.text("usb/big") == nil)
        let recovered = try tool.run("recover")
        #expect(recovered.code == 0 && recovered.result?.results?.first?.state == "interrupted")
        #expect(!tool.names("usb").contains { $0.hasPrefix(".werf-") && $0.hasSuffix(".partial") })
        // The same copy, whole this time.
        #expect(try tool.run("run", tool.plan(#"{"origin":"user","action":"copy","items":["a/big"],"to":"usb"}"#)).code == 0)
        #expect(try Data(contentsOf: tool.root.appending(path: "usb/big")) == content)
    }

    @Test("US-11/AC14: a file goes out of the Trash; US-7/AC17: plans that were changed by hand")
    func outOfTrash() throws {
        let tool = try Tool(disks: Disks())
        try tool.write("a/x", "x")
        try tool.write("b/f/y", "y")
        try tool.run("run", tool.plan(#"{"origin":"user","action":"trash","items":["a/x"]}"#))
        let plan = try tool.plan(#"{"origin":"user","action":"drop","items":[".werf-test-trash/x"],"to":"b"}"#)
        #expect(try tool.run("run", plan).code == 0 && tool.text("b/x") == "x" && tool.names(".werf-test-trash").isEmpty)

        try FileManager.default.createSymbolicLink(atPath: tool.root.path + "/link", withDestinationPath: tool.root.path + "/b")
        let good = try String(contentsOfFile: tool.plan(move(#""b/x""#, to: "a")), encoding: .utf8)
        for target in ["link/x", "../x"] {
            let bad = try tool.input(good.replacing(#""target":"a/x""#, with: #""target":"\#(target)""#))
            #expect(try tool.run("run", bad, "--choices", tool.input(#"{"all":"replace"}"#)).code == 1, "\(target)")
        }
        let folder = try String(contentsOfFile: tool.plan(move(#""b/f""#, to: "a")), encoding: .utf8)
        let inside = try tool.input(folder.replacing(#""target":"a/f""#, with: #""target":"b/f/f""#))
        #expect(try tool.run("run", inside).code == 1)
        #expect(tool.text("b/x") == "x" && tool.text("b/f/y") == "y" && tool.names("a").isEmpty)
    }

    @Test("2,000 files in one move, on one disk and to another", arguments: ["b", "usb"])
    func largeSet(_ target: String) throws {
        let tool = try Tool(disks: Disks(target == "usb" ? [("usb", "APFS", "60m")] : []))
        for n in 1...2000 { try tool.write("a/\(n)", "file \(n)") }
        try tool.write("b/other", "")
        let names = (1...2000).map { "\"a/\($0)\"" }.joined(separator: ",")
        #expect(try tool.run("run", tool.plan(move(names, to: target))).code == 0)
        #expect(tool.text("\(target)/1999") == "file 1999" && tool.names("a").isEmpty)
    }
}
