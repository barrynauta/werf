import Darwin
import Foundation
import Synchronization
import Testing
import WerfCore

@testable import WerfSystem

/// Collects what a program writes and how it ends.
final class Heard: Sendable {
    private let facts = Mutex((data: Data(), code: Int32?.none))
    var text: String { facts.withLock { String(decoding: $0.data, as: UTF8.self) } }
    var code: Int32? { facts.withLock { $0.code } }
    func add(_ data: Data) { facts.withLock { $0.data += data } }
    func end(_ code: Int32) { facts.withLock { $0.code = code } }

    func waits(_ seconds: Double = 5, _ test: () -> Bool) async -> Bool {
        let end = Date.now + seconds
        while !test() {
            if Date.now > end { return false }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return true
    }
}

@Suite struct TerminalTests {
    /// The helper of the test build stands beside the tests.
    static let helper = Tool.program.deletingLastPathComponent().appending(path: "WerfLinkTest").path

    private func start(_ program: String, _ words: [String], _ environment: [String: String] = [:], folder: String = "/") throws
        -> (TerminalProcess, Heard)
    {
        let heard = Heard()
        let process = try TerminalProcess(
            Self.helper, ["shell", program] + words, environment: environment.merging(["LLVM_PROFILE_FILE": "/dev/null"]) { $1 }, folder: folder, columns: 90, rows: 30, output: heard.add, ended: heard.end)
        return (process, heard)
    }

    @Test func aProgramHasItsOwnTerminalAndItsExitCode() async throws {
        let (process, heard) = try start("/bin/sh", ["-c", "stty size; tty; pwd; read line; echo got $line; exit 3"], folder: "/usr")
        #expect(await heard.waits { heard.text.contains("/usr") })
        #expect(heard.text.contains("30 90"))
        #expect(heard.text.contains("/dev/ttys"))
        #expect(process.isRunning)
        process.write(Data("word\r".utf8))
        #expect(await heard.waits { heard.code == 3 })
        #expect(heard.text.contains("got word"))
        #expect(!process.isRunning)
    }

    /// macOS can refuse to read a protected folder such as Downloads. The shell then cannot find out where it is.
    @Test func aProgramKnowsItsFolderAlsoWhenItMayNotReadIt() async throws {
        let folder = try ShortFolder()
        try folder.write("closed/work/a")
        let place = try #require(realpath("\(folder.path)/closed/work", nil).map { String(cString: $0) })
        let rule = "(version 1)(allow default)(deny file-read-data (subpath \"\((place as NSString).deletingLastPathComponent)\"))"
        let (process, heard) = try start("/usr/bin/sandbox-exec", ["-p", rule, "/bin/zsh", "-f", "-c", "echo \"at:$PWD:\"; read x"], folder: place)
        defer { process.hangUp() }
        #expect(await heard.waits { heard.text.contains("at:") && heard.text.contains("\r\n") })
        #expect(heard.text.replacing("\r\n", with: "").contains("at:\(place):"))
    }

    /// The value of the program that started Werf says nothing about this folder.
    @Test func theFolderOfTheTabWinsOverAnInheritedOne() async throws {
        let (process, heard) = try start("/usr/bin/perl", ["-e", "print qq(PWD=$ENV{PWD}\\n); <STDIN>"], ["PWD": "/tmp"], folder: "/usr")
        defer { process.hangUp() }
        #expect(await heard.waits { heard.text.contains("\r\n") })
        #expect(heard.text.contains("PWD=/usr\r\n"))
    }

    @Test func theProgramInFrontOfAShellIsKnown() async throws {
        let (process, heard) = try start("/bin/zsh", ["-f", "-i"], ["PATH": "/bin:/usr/bin", "TERM": "xterm-256color"])
        #expect(await heard.waits { heard.text.contains("%") })
        #expect(process.front == nil)
        process.write(Data("sleep 30\r".utf8))
        #expect(await heard.waits { process.front != nil })
        let sleep = try #require(process.front)
        process.hangUp()
        #expect(await heard.waits { heard.code != nil })
        #expect(await heard.waits { kill(sleep, 0) != 0 })
    }

    @Test func aFolderThatIsNotThereGivesNoProgram() {
        #expect(throws: WerfError.self) { try start("/bin/sh", [], folder: "/no/such/folder") }
    }

    @Test func muchOutputComesWholeAndInOrder() async throws {
        let (_process, heard) = try start("/usr/bin/seq", ["1", "100000"])
        #expect(await heard.waits(10) { heard.code == 0 })
        let lines = heard.text.split(whereSeparator: \.isNewline)
        #expect(lines.count == 100_000)
        #expect(zip(lines, 1...).allSatisfy { $0 == String($1) })
        _ = _process
    }
}
