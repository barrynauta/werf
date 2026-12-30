import Darwin
import Foundation
import Synchronization
import Testing
import WerfCore

@testable import WerfSystem

/// A folder with a short path, for the path of a socket has at most 103 bytes.
final class ShortFolder: Sendable {
    let path: String
    init() throws {
        path = "/tmp/werf-\(UUID().uuidString.prefix(8))"
        try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: false)
    }
    deinit { try? FileManager.default.removeItem(atPath: path) }
    func item(_ name: String) -> ItemPath { ItemPath(absolute: "/private\(path)/\(name)")! }
    func write(_ name: String, _ text: String = "x") throws {
        let place = URL(filePath: "\(path)/\(name)")
        try FileManager.default.createDirectory(at: place.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: place)
    }
    func text(_ name: String) -> String? { FileManager.default.contents(atPath: "\(path)/\(name)").map { String(decoding: $0, as: UTF8.self) } }
}

private let helper = TerminalTests.helper

/// Runs the helper of the test build as a hook, with a report on its input.
private func hook(_ folder: ShortFolder?, _ report: String) async throws -> (code: Int32, output: String, seconds: Double) {
    let process = Process(), input = Pipe(), output = Pipe()
    process.executableURL = URL(filePath: helper)
    process.arguments = ["hook"]
    process.environment = ["LLVM_PROFILE_FILE": "/dev/null"].merging(folder.map { ["WERF_TEST_FOLDER": $0.path] } ?? [:]) { $1 }
    process.standardInput = input
    process.standardOutput = output
    process.standardError = output
    let start = ContinuousClock.now
    // A wait on another thread than the one of the start can miss the end.
    let (ends, end) = AsyncStream<Void>.makeStream()
    process.terminationHandler = { _ in end.finish() }
    try process.run()
    input.fileHandleForWriting.write(Data(report.utf8))
    try input.fileHandleForWriting.close()
    for await _ in ends {}
    let text = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    return (process.terminationStatus, text, (ContinuousClock.now - start) / .seconds(1))
}

@Suite("The socket (5.5, 6.4)")
struct SocketTests {
    @Test("Whole lines go both ways, only the user may open it, and closing takes it away")
    func lines() throws {
        let folder = try ShortFolder()
        let place = "\(folder.path)/link.sock"
        #expect(LinkConnection.connect(to: place) == nil)
        // A socket that a crash left behind is in nobody's way.
        try folder.write("link.sock")
        let peer = Mutex(Int32(0))
        let server = try LinkServer(at: place) { connection in
            peer.withLock { $0 = connection.peer?.pid ?? 0 }
            while let message = connection.read(LinkMessage.self) { connection.send(LinkReply(text: message.tool)) }
        }
        var info = stat()
        #expect(lstat(place, &info) == 0 && info.st_mode & 0o777 == 0o600 && info.st_mode & S_IFMT == S_IFSOCK)
        let one = try #require(LinkConnection.connect(to: place)), two = try #require(LinkConnection.connect(to: place))
        for (connection, name) in [(one, String(repeating: "é", count: 200_000)), (two, "b"), (one, "c")] {
            var message = LinkMessage(.call)
            message.tool = name
            #expect(connection.send(message) && connection.read(LinkReply.self, patience: 5000)?.text == name)
        }
        #expect(peer.withLock { $0 } == getpid() && !one.isHungUp)
        server.close()
        #expect(LinkConnection.connect(to: place) == nil && !FileManager.default.fileExists(atPath: place))
        #expect(throws: WerfError.self) { try LinkServer(at: "/tmp/" + String(repeating: "x", count: 200)) { _ in } }
    }

    @Test("A line that is too long is not read, and a silent end does not hold for ever")
    func limits() throws {
        let folder = try ShortFolder()
        let answer = Mutex<Data?>(Data())
        let isDone = DispatchSemaphore(value: 0)
        let server = try LinkServer(at: "\(folder.path)/s") { connection in
            let line = connection.readLine()
            answer.withLock { $0 = line }
            isDone.signal()
        }
        defer { server.close() }
        let connection = try #require(LinkConnection.connect(to: "\(folder.path)/s"))
        #expect(connection.readLine(patience: 50) == nil)
        _ = connection.send(String(repeating: "x", count: Link.longest + 100_000))
        #expect(isDone.wait(timeout: .now() + 10) == .success && answer.withLock { $0 } == nil)
    }

    @Test("Only a program that started the helper counts, and never the helper of another build")
    func callers() async throws {
        let folder = try ShortFolder()
        let found = Mutex<[Caller?]>([])
        let server = try LinkServer(at: "\(folder.path)/s") { connection in
            guard let peer = connection.peer else { return }
            var check = CallerCheck()
            // This program is not the helper.
            found.withLock { $0.append(check.caller(peer)) }
            check.helperPath = Processes.path(getpid())
            let caller = check.caller(peer)
            check.tabs = [getppid()]
            found.withLock { $0 += [caller, check.caller(peer)] }
            connection.send(LinkReply(text: "x"))
        }
        defer { server.close() }
        let connection = try #require(LinkConnection.connect(to: "\(folder.path)/s"))
        _ = connection.readLine(patience: 5000)
        let callers = found.withLock { $0 }
        #expect(callers.count == 3 && callers[0] == nil)
        // The tests are signed by no certificate, so the path decides; who is above them is no Claude Code.
        if !Signatures.isSigned, getppid() > 1 {
            #expect(callers[1]?.key.pid == getppid() && callers[1]?.isInTab == false && callers[2]?.isInTab == true)
            if case .unknown? = callers[1]?.kind {} else { Issue.record("\(String(describing: callers[1]))") }
        }
    }
}

@Suite("The hook of Claude Code (5.5)")
struct HookTests {
    private let edit = #"{"hook_event_name":"PreToolUse","session_id":"s","tool_name":"Edit","tool_input":{"file_path":"FILE"}}"#

    @Test("US-21/AC18: without Werf, or with a Werf that does not answer, it ends by itself with code 0 and no word")
    func silent() async throws {
        let folder = try ShortFolder()
        try FileManager.default.createDirectory(atPath: "\(folder.path)/state", withIntermediateDirectories: true)
        for (place, report) in [(nil, edit), (folder, edit), (folder, "no JSON"), (folder, "")] as [(ShortFolder?, String)] {
            let end = try await hook(place, report)
            #expect(end.code == 0 && end.output.isEmpty)
        }
        let server = try LinkServer(at: "\(folder.path)/state/link.sock") { connection in _ = connection.readLine(); Thread.sleep(forTimeInterval: 4) }
        defer { server.close() }
        async let long = hook(folder, edit)
        async let after = hook(folder, edit.replacingOccurrences(of: "PreToolUse", with: "PostToolUse"))
        async let last = hook(folder, #"{"hook_event_name":"SessionEnd","session_id":"s"}"#)
        let ends = try await (long, last, after)
        // The start of the program itself counts too, so there is a little room.
        #expect(ends.0.code == 0 && ends.0.output.isEmpty && ends.0.seconds > 1.2 && ends.0.seconds < 2.5)
        #expect(ends.1.code == 0 && ends.1.seconds < 2)
        #expect(ends.2.code == 0 && ends.2.output.isEmpty && ends.2.seconds < 1.5)
    }

    @Test("6.6: it makes the copy that Werf asks for, and waits until Werf has it")
    func copies() async throws {
        let folder = try ShortFolder()
        try folder.write("a.txt", "before")
        try FileManager.default.createDirectory(atPath: "\(folder.path)/state/versions", withIntermediateDirectories: true)
        let outcome = Mutex<CopyOutcome?>(nil)
        let order = CopyOrder(id: "v", source: folder.item("a.txt"), isFolder: false, target: folder.item("state/versions/v"), most: 100)
        let server = try LinkServer(at: "\(folder.path)/state/link.sock") { connection in
            guard let first = connection.read(LinkMessage.self), first.type == .before, first.report?.file == order.source else { return }
            connection.send(LinkReply(copy: order))
            let copied = connection.read(LinkMessage.self)?.copied
            outcome.withLock { $0 = copied }
            connection.send(LinkReply())
        }
        defer { server.close() }
        #expect(try await hook(folder, edit.replacing("FILE", with: order.source.absolute)).code == 0)
        #expect(outcome.withLock { $0?.end } == .done && folder.text("state/versions/v/a.txt") == "before")
    }
}

@Suite("Copies from before a change (6.6)")
struct CopyTests {
    private func order(_ folder: ShortFolder, _ source: String, isFolder: Bool = false, most: Int64 = 100) -> CopyOrder {
        CopyOrder(id: "v", source: folder.item(source), isFolder: isFolder, target: folder.item("v"), most: most)
    }

    @Test("US-21/AC9: a file, one that is too large, one that is not there, and a folder where a file was said")
    func files() throws {
        let folder = try ShortFolder()
        try folder.write("a", "text")
        #expect(CopyMaker.make(order(folder, "a", most: 3)).end == .tooLarge)
        #expect(CopyMaker.make(order(folder, "none")).end == .notThere && CopyMaker.make(order(folder, "a", isFolder: true)).end == .failed)
        #expect(!FileManager.default.fileExists(atPath: "\(folder.path)/v"))
        let done = CopyMaker.make(order(folder, "a"))
        #expect(done.end == .done && done.size == 4 && folder.text("v/a") == "text")
        // The place of a version is never used twice.
        #expect(CopyMaker.make(order(folder, "a")).end == .failed && folder.text("v/a") == "text")
    }

    @Test("US-21/AC5: a folder with its list; a link is not followed")
    func folders() throws {
        let folder = try ShortFolder()
        try folder.write("f/a", "1")
        try folder.write("f/sub/b", "2")
        try folder.write("out/secret")
        symlink("\(folder.path)/out", "\(folder.path)/f/link")
        #expect(CopyMaker.make(order(folder, "f", isFolder: true)).end == .done && folder.text("v/f/sub/b") == "2")
        let versions = try VersionFolder(state: URL(filePath: "/private\(folder.path)/st"))
        let list = try #require(Inventory.read(folder.item("f")))
        #expect(Set(list.items.keys) == ["a", "sub", "sub/b", "link"] && list.items["link"]?.kind == .link)
        #expect(Inventory.read(folder.item("f"), most: 3) == nil && Inventory.read(folder.item("none"))?.items.isEmpty != false)
        try FileManager.default.moveItem(atPath: "\(folder.path)/v", toPath: "\(folder.path)/st/versions/v")
        #expect(versions.inventory(of: "v") == list && versions.inventory(of: "w") == nil)
        // One item gets a version of its own; the rest goes.
        let kept = versions.keep("sub", of: "v", named: "f", most: 100)
        let version = try #require(kept.version)
        #expect(version.name == "sub" && version.size == 1 && folder.text("st/versions/\(version.id)/sub/b") == "2")
        #expect(versions.keep("a", of: "v", named: "f", most: 0).tooLarge && versions.keep("zz", of: "v", named: "f", most: 9).version == nil)
        let change = Change(session: "s", name: "s", folder: nil, time: .now, kind: .deleted, certainty: .probably, path: folder.item("f/sub"), version: version)
        let book = ChangeBook([change])
        try versions.write(book)
        #expect(versions.read().versions == [version.id] && versions.read().changes.count == 1)
        versions.clean(book, inUse: ["v"])
        #expect(FileManager.default.fileExists(atPath: "\(folder.path)/st/versions/v"))
        versions.clean(book)
        #expect(!FileManager.default.fileExists(atPath: "\(folder.path)/st/versions/v") && folder.text("st/versions/\(version.id)/sub/b") == "2")
    }

    /// Two changes, each with a kept copy.
    private func store(_ folder: ShortFolder) throws -> (VersionFolder, [Change]) {
        let versions = try VersionFolder(state: URL(filePath: "/private\(folder.path)/st"))
        let changes = try ["one", "two"].map { name in
            try folder.write("st/versions/\(name)/a", name)
            return Change(
                session: "s", name: "s", folder: nil, time: Date(timeIntervalSince1970: 1_800_000_000), kind: .changed, certainty: .reported,
                path: folder.item(name), version: Version(id: name, name: "a", size: 3))
        }
        try versions.write(ChangeBook(changes))
        return (versions, changes)
    }

    @Test("6.6: a damaged line takes no copy with it, and is read again when that is possible")
    func damagedLine() throws {
        let folder = try ShortFolder()
        let (versions, _) = try store(folder)
        let list = "\(folder.path)/st/versions/changes.jsonl"
        let whole = try Data(contentsOf: URL(filePath: list))
        try whole.dropLast(20).write(to: URL(filePath: list))
        // Also when it was not set aside, for a full disk has no room for that.
        versions.clean(ChangeBook())
        let book = versions.read()
        #expect(book.changes.count == 1)
        try versions.write(book)
        versions.clean(book)
        #expect(folder.text("st/versions/one/a") == "one" && folder.text("st/versions/two/a") == "two")
        // The next start knows it too, although the list itself is whole again.
        versions.clean(versions.read())
        #expect(folder.text("st/versions/one/a") == "one" && folder.text("st/versions/two/a") == "two")
        #expect(try FileManager.default.contentsOfDirectory(atPath: "\(folder.path)/st/versions").filter { $0.hasPrefix("unread-") }.count == 1)
        // Past the age of a version nothing is kept for it any more.
        versions.clean(book, now: .now.addingTimeInterval(8 * 86_400))
        let left = try FileManager.default.contentsOfDirectory(atPath: "\(folder.path)/st/versions")
        #expect(Set(left) == Set(["changes.jsonl"] + book.versions))
    }

    @Test("NAT-16: each line has its version; an old line is read, and a newer one is set aside")
    func lineVersions() throws {
        let folder = try ShortFolder()
        let (versions, changes) = try store(folder)
        let list = "\(folder.path)/st/versions/changes.jsonl"
        let lines = try String(contentsOfFile: list, encoding: .utf8).split(separator: "\n").map(String.init)
        for line in lines {
            let fields = try #require(JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])
            #expect(fields["version"] as? Int == 1 && (fields["copy"] as? [String: Any])?["name"] as? String == "a")
        }
        // Before, `version` was the copy itself.
        let old = lines[0].replacing(#""version":1"#, with: "").replacing(#""copy":"#, with: #""version":"#)
            .replacing(",,", with: ",").replacing(",}", with: "}").replacing("{,", with: "{")
        let newer = lines[1].replacing(#""version":1"#, with: #""version":2"#)
        try Data("\(old)\n\(newer)\n".utf8).write(to: URL(filePath: list))
        let book = versions.read()
        #expect(book.changes == [changes[0]] && ChangeBook(lines: [Data(old.utf8), Data(newer.utf8)]).changes == [changes[0]])
        versions.clean(book)
        #expect(folder.text("st/versions/two/a") == "two")
        let aside = try FileManager.default.contentsOfDirectory(atPath: "\(folder.path)/st/versions").filter { $0.hasPrefix("unread-") }
        #expect(aside.count == 1 && folder.text("st/versions/\(aside[0])")?.contains(changes[1].id) == true)
        #expect(folder.text("st/versions/changes.jsonl")?.contains(#""version":1"#) == true)
        // The list of what was in a folder has one too.
        let inside = Inventory(["a": .init(kind: .file, size: 1, modified: 2, file: "3")])
        let text = String(decoding: try WerfJSON.encode(inside), as: UTF8.self)
        #expect(text.hasSuffix(#","version":1}"#))
        for (tail, reads) in [(#","version":1}"#, true), ("}", true), (#","version":2}"#, false)] {
            let one = Data(text.replacing(#","version":1}"#, with: tail).utf8)
            #expect((try? WerfJSON.decode(Inventory.self, from: one)) == (reads ? inside : nil))
        }
    }

    @Test("6.6: a list that cannot be read is no empty list")
    func unreadableList() throws {
        let folder = try ShortFolder()
        let (versions, changes) = try store(folder)
        let list = "\(folder.path)/st/versions/changes.jsonl"
        chmod(list, 0)
        let book = versions.read()
        #expect(book.changes.isEmpty)
        try versions.write(book)
        versions.clean(book)
        #expect(folder.text("st/versions/one/a") == "one" && folder.text("st/versions/two/a") == "two")
        // Once it can be read again, its changes are back.
        for name in try FileManager.default.contentsOfDirectory(atPath: "\(folder.path)/st/versions") where name.hasSuffix(".jsonl") {
            chmod("\(folder.path)/st/versions/\(name)", 0o600)
        }
        #expect(Set(versions.read().changes.map(\.id)) == Set(changes.map(\.id)))
        // Without a list at all there is nothing to keep.
        let empty = try ShortFolder()
        let fresh = try VersionFolder(state: URL(filePath: "/private\(empty.path)/st"))
        try empty.write("st/versions/left/a")
        fresh.clean(fresh.read())
        #expect(empty.text("st/versions/left/a") == nil)
    }
}

@Suite("Programs around Werf")
struct ProcessTests {
    @Test("A process is known by its number and its start")
    func keys() throws {
        let own = try #require(Processes.facts(getpid()))
        #expect(own.parent == getppid() && own.user == getuid() && Processes.isAlive(own.key))
        #expect(!Processes.isAlive(ProcessKey(pid: own.pid, start: own.key.start - 1)) && Processes.facts(-1) == nil && Processes.facts(99_999_999) == nil)
        #expect(Processes.above(getpid()).first?.pid == getppid() && Processes.path(getpid()) != nil && !Processes.arguments(getpid()).isEmpty)
        #expect(Processes.folder(getpid())?.absolute == FileManager.default.currentDirectoryPath || Processes.folder(getpid()) != nil)
        let path = try #require(ProcessInfo.processInfo.environment["PATH"])
        #expect(Processes.value("PATH", of: getpid()) == path)
        #expect(Processes.value("PAT", of: getpid()) == nil && Processes.value("PATH", of: -1) == nil)
    }

    @Test("6.4: a program without the signature of Anthropic is no Claude Code, whatever its name is")
    func signature() { #expect(!Signatures.isClaudeCode(getpid()) && !CallerCheck().isClaude(getpid()) && !Signatures.isHelper(Data())) }

    @Test("US-18/AC1, AC7: session files of living processes; never the key files")
    func sessions() throws {
        let folder = try ShortFolder()
        #expect(SessionFolder("\(folder.path)/none").read { _ in false }?.isEmpty == true)
        let own = getpid()
        try folder.write("s/\(own).json", #"{"kind":"interactive","status":"busy","cwd":"/a","sessionId":"x"}"#)
        try folder.write("s/99999999.json", "{}")
        try folder.write("s/\(own).key", "secret")
        symlink("\(folder.path)/s/\(own).json", "\(folder.path)/s/\(getppid()).json")
        var reader = SessionFolder("\(folder.path)/s")
        reader.apps = [own: "Warp"]
        let found = try #require(reader.read { _ in false })
        #expect(found.map(\.file.pid) == [own] && found[0].app == "Warp" && found[0].file.state == .working)
        chmod("\(folder.path)/s", 0)
        #expect(reader.read { _ in false } == nil)
        chmod("\(folder.path)/s", 0o700)
    }

    @Test("A program that says nothing is stopped in time")
    func programs() {
        func run(_ program: String, _ words: String..., patience: Duration = .seconds(5)) -> (end: Programs.End, output: String) {
            Programs.run(program, words, environment: ["A": "b c"], folder: "/usr", patience: patience)
        }
        let echo = run("/bin/sh", "-c", "echo $A; pwd; exit 4")
        #expect(echo.end == .code(4) && echo.output == "b c\n/usr\n")
        #expect(run("/bin/sleep", "20", patience: .milliseconds(100)).end == .noAnswer && run("/no/such").end == .notStarted)
    }
}

@Suite("Shells in a tab (6.7, A3)")
struct ShellTests {
    /// The process that macOS asks for permissions on behalf of another one.
    private func responsible(for pid: Int32) throws -> Int32 {
        typealias Ask = @convention(c) (Int32) -> Int32
        let symbol = try #require(dlsym(UnsafeMutableRawPointer(bitPattern: -2), "responsibility_get_pid_responsible_for_pid"))
        return unsafeBitCast(symbol, to: Ask.self)(pid)
    }

    private func start(_ words: [String], _ environment: [String: String] = [:], folder: String = "/") throws -> (TerminalProcess, Heard) {
        let heard = Heard()
        let all = ["PATH": "/bin:/usr/bin", "TERM": "xterm-256color", "LLVM_PROFILE_FILE": "/dev/null"].merging(environment) { $1 }
        return (try TerminalProcess(helper, ["shell"] + words, environment: all, folder: folder, columns: 200, rows: 30, isShell: false, output: { data, _ in heard.add(data) }, ended: heard.end), heard)
    }

    @Test("US-16: a shell answers for itself to macOS when the setting is off, and gets Werf's access only when it is on")
    func access() async throws {
        let (alone, one) = try start(["/bin/sh", "-c", "echo ready; read x"])
        let (with, two) = try start(["--access", "/bin/sh", "-c", "echo ready; read x"])
        #expect(await one.waits { one.text.contains("ready") })
        #expect(await two.waits { two.text.contains("ready") })
        #expect(try responsible(for: alone.pid) == alone.pid)
        // Where nobody is logged in at the screen, macOS lets every process answer for itself, also a plain child.
        // Then the switch cannot be seen, and only the first half counts.
        let plain = Process()
        plain.executableURL = URL(filePath: "/bin/sleep")
        plain.arguments = ["20"]
        try plain.run()
        defer { plain.terminate() }
        if try responsible(for: plain.processIdentifier) == responsible(for: getpid()) {
            #expect(try responsible(for: with.pid) == responsible(for: getpid()) && responsible(for: with.pid) != with.pid)
        } else {
            print("not checked here: this session hands no access on to a child")
        }
        alone.hangUp()
        with.hangUp()
    }

    @Test("US-16/AC3, AC5, AC16: zsh with the user's own files follows over the channel, and runs nothing")
    func follows() async throws {
        let folder = try ShortFolder()
        let odd = "$(touch x)"
        try folder.write("home/.zshrc", "PS1='ready> '\necho own files\n")
        try folder.write("home/\(odd)/a")
        let channel = "\(folder.path)/follow"
        #expect(mkfifo(channel, 0o600) == 0)
        let resources = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Sources/Werf/Resources/zsh").standardizedFileURL.path
        let home = folder.item("home").absolute
        let (process, heard) = try start(["/bin/zsh", "-i"], ["HOME": home, "ZDOTDIR": resources, "WERF_FOLLOW": channel], folder: home)
        #expect(await heard.waits { heard.text.contains("own files") && heard.text.contains("ready> ") })
        #expect(await heard.waits { FileManager.default.fileExists(atPath: channel) })
        func go(_ place: String) { let file = open(channel, O_RDWR); _ = write(file, place + "\0", place.utf8.count + 1); close(file) }
        go("\(home)/\(odd)")
        #expect(await heard.waits { Processes.folder(process.pid)?.name == odd })
        #expect(!FileManager.default.fileExists(atPath: "\(home)/x") && !FileManager.default.fileExists(atPath: "\(home)/\(odd)/x"))
        // Half a command on the line: the shell stays, and the text too.
        process.write(Data("echo half".utf8))
        #expect(await heard.waits { heard.text.contains("half") })
        go(home)
        try await Task.sleep(for: .milliseconds(300))
        #expect(Processes.folder(process.pid)?.name == odd)
        process.write(Data(" and more; echo \"<$ZDOTDIR$WERF_FOLLOW>\"\r".utf8))
        #expect(await heard.waits { heard.text.contains("half and more\r\n<>") })
        process.hangUp()
    }
}
