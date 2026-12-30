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
            Self.helper, ["shell", program] + words, environment: environment.merging(["LLVM_PROFILE_FILE": "/dev/null"]) { $1 }, folder: folder, columns: 90, rows: 30, isShell: false, output: { data, _ in heard.add(data) }, ended: heard.end)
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

    /// What `cat` shows may ask the terminal something; only a program that takes the keys itself gets the answer.
    /// What a command wrote may still wait to be read when the shell is at its prompt again. Here Werf reads slowly.
    @Test(arguments: [["/bin/bash", "--norc", "--noprofile", "-i"], ["/bin/zsh", "-f", "-i"]])
    func whatACommandWroteIsNoQuestionOfTheShell(_ words: [String]) async throws {
        let said = Mutex<[(text: String, readsKeys: Bool)]>([])
        let isSlow = Mutex(false)
        let process = try TerminalProcess(
            words[0], Array(words.dropFirst()), environment: ["PATH": "/bin:/usr/bin", "TERM": "xterm", "PS1": "ready ", "HOME": "/var/empty"],
            folder: "/", columns: 200, rows: 24, isShell: true,
            output: { data, readsKeys in
                said.withLock { $0.append((String(decoding: data, as: UTF8.self), readsKeys)) }
                if isSlow.withLock({ $0 }) { usleep(150_000) }
            }, ended: { _ in })
        defer { process.end() }
        func wait(_ text: String) async throws {
            for _ in 0..<500 where !said.withLock({ $0.map(\.text).joined().contains(text) }) { try await Task.sleep(for: .milliseconds(20)) }
        }
        try await wait("ready ")
        isSlow.withLock { $0 = true }
        for n in 0..<8 {
            process.write(Data("/bin/echo fi''le\(n); /bin/echo e''nd\(n)\r".utf8))
            try await wait("end\(n)")
            try await Task.sleep(for: .milliseconds(200 + n * 20))
        }
        let wrong = said.withLock { $0.filter { $0.readsKeys && ($0.text.contains("file") || $0.text.contains("end")) }.map(\.text) }
        #expect(wrong == [])
        // The shell itself is asked again later: a key gives an echo that it wrote itself.
        said.withLock { $0 = [] }
        process.write(Data("q".utf8))
        try await wait("q")
        #expect(said.withLock { $0.first?.readsKeys } == true)
    }

    @Test func itIsKnownWhoReadsTheKeys() async throws {
        let said = Mutex<[(text: String, readsKeys: Bool)]>([])
        let process = try TerminalProcess(
            "/bin/sh", ["-c", "echo one; sleep 0.3; stty raw; echo two; sleep 0.3; stty sane; echo three"],
            environment: ["PATH": "/bin:/usr/bin"], folder: "/", columns: 80, rows: 24, isShell: false,
            output: { data, readsKeys in said.withLock { $0.append((String(decoding: data, as: UTF8.self), readsKeys)) } }, ended: { _ in })
        defer { process.hangUp() }
        for _ in 0..<200 where !said.withLock({ $0.contains { $0.text.contains("three") } }) { try await Task.sleep(for: .milliseconds(20)) }
        let keys = ["one", "two", "three"].map { word in said.withLock { $0.first { $0.text.contains(word) }?.readsKeys } }
        #expect(keys == [false, true, false])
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
