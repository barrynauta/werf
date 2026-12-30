import Darwin
import Foundation
import Synchronization
import Testing

@testable import WerfCore
@testable import WerfSystem

/// Zips on a real disk, against the tools of macOS. All zips are made here, in the test folder.
@Suite struct ZipFileTests {
    private let root: URL
    private let fs: RealFileSystem

    init() throws {
        root = Disks.shared.root.appending(path: "zip-\(UUID().uuidString.prefix(8))")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        fs = try RealFileSystem(root: root.path, trashName: ".werf-test-trash", limits: [:])
    }

    private func url(_ name: String) -> URL { root.appending(path: name) }
    private func write(_ name: String, _ data: Data) throws {
        try FileManager.default.createDirectory(at: url(name).deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url(name))
    }
    private func data(_ name: String) -> Data? { try? Data(contentsOf: url(name)) }
    /// Bytes that do not become small.
    private func noise(_ count: Int) -> Data {
        var random = UInt64(count) &+ 88172645463325252
        return Data((0..<count).map { _ in random ^= random << 13; random ^= random >> 7; random ^= random << 17; return UInt8(truncatingIfNeeded: random) })
    }

    @discardableResult private func tool(_ words: String..., input: String = "") throws -> (code: Int32, text: String) {
        let process = Process()
        process.executableURL = URL(filePath: words[0])
        process.arguments = Array(words.dropFirst())
        process.currentDirectoryURL = root
        let output = Pipe()
        process.standardOutput = output
        process.standardError = output
        process.standardInput = FileHandle.nullDevice
        try process.run()
        let data = try output.fileHandleForReading.readToEnd() ?? Data()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }

    private func stage() -> (planner: Planner, queue: WerfCore.OperationQueue) {
        (Planner(fs: fs), WerfCore.OperationQueue(fs: fs, store: MemoryStateStore(), clock: FixedClock(), keepsJournals: false) { _ in })
    }
    private func run(_ request: Request, _ choices: Choices = Choices()) async throws -> ItemResult {
        let (planner, queue) = stage()
        return try await queue.run(planner.plan(request), choices, by: UserGesture()).value.items[0]
    }

    /// Changes the number at a place in every header of this item: `local` in the one before the bytes, `central` in the list.
    private func patch(_ zip: String, local: Int, central: Int, _ value: UInt32) throws {
        var bytes = [UInt8](try #require(data(zip)))
        for index in 0..<(bytes.count - 4) where bytes[index] == 0x50 && bytes[index + 1] == 0x4B {
            let place = bytes[index + 2] == 3 && bytes[index + 3] == 4 ? local : bytes[index + 2] == 1 && bytes[index + 3] == 2 ? central : nil
            guard let place, index + place + 4 <= bytes.count else { continue }
            for byte in 0..<4 { bytes[index + place + byte] = UInt8(truncatingIfNeeded: value >> (UInt32(byte) * 8)) }
        }
        try Data(bytes).write(to: url(zip))
    }

    @Test("US-38/AC3, AC12, US-43/AC10: what Werf zips, the tools of macOS unpack as it was")
    func roundTrip() async throws {
        let megabyte = 1 << 20
        try write("in/empty", Data())
        try write("in/one", noise(megabyte))
        try write("in/two", noise(2 * megabyte))
        try write("in/more", noise(megabyte + 1))
        try write("in/é a\nb.txt", Data("text".utf8))
        try write("in/deep/er/x", Data("x".utf8))
        try FileManager.default.createDirectory(at: url("in/hollow"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(atPath: url("in/link").path, withDestinationPath: "deep/er/x")
        chmod(url("in/one").path, 0o750)
        utimes(url("in/two").path, [timeval(tv_sec: 1_700_000_000, tv_usec: 0), timeval(tv_sec: 1_700_000_000, tv_usec: 0)])
        let made = try await run(Request(.zip, [path("in")], to: path("")))
        #expect(made.state == .done && made.target == path("in.zip"))
        #expect(try tool("/usr/bin/unzip", "-tq", "in.zip").code == 0)
        #expect(try tool("/usr/bin/ditto", "-x", "-k", "in.zip", "out").code == 0)
        #expect(try tool("/usr/bin/diff", "-r", "in", "out/in").code == 0)
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: url("out/in/link").path) == "deep/er/x")
        #expect(FileManager.default.fileExists(atPath: url("out/in/hollow").path))
        var info = stat()
        #expect(stat(url("out/in/two").path, &info) == 0 && info.st_mtimespec.tv_sec == 1_700_000_000)
        #expect(stat(url("out/in/one").path, &info) == 0 && info.st_mode & 0o777 == 0o750)
        // And Werf unpacks its own.
        try await #expect(run(.extract(nil, of: path("in.zip"), to: path(""))).target == path("in 2"))
        #expect(try tool("/usr/bin/diff", "-r", "in", "in 2/in").code == 0 || tool("/usr/bin/diff", "-r", "in", "in 2").code == 0)
    }

    @Test("US-38/AC3, NAT-09: dates of the summer and the winter come out of ditto and unzip as they were")
    func datesOfBothHalves() async throws {
        let dates = ["summer é.txt": 1_782_901_020, "winter.txt": 1_798_000_021, "far.txt": 4_000_000_000, "empty": 1_782_901_021, "dir/deep": 1_751_365_021]
        for (name, date) in dates {
            try write("y/" + name, Data((name == "empty" ? "" : name).utf8))
            utimes(url("y/" + name).path, [timeval(tv_sec: date, tv_usec: 0), timeval(tv_sec: date, tv_usec: 0)])
        }
        utimes(url("y/dir").path, [timeval(tv_sec: 1_782_901_030, tv_usec: 0), timeval(tv_sec: 1_782_901_030, tv_usec: 0)])
        #expect(symlink("winter.txt", url("y/link").path) == 0)
        try await #expect(run(Request(.zip, [path("y")], to: path(""))).state == .done)
        #expect(try tool("/usr/bin/ditto", "-x", "-k", "y.zip", "ditto").code == 0)
        #expect(try tool("/usr/bin/unzip", "-q", "y.zip", "-d", "unzip").code == 0)
        try await #expect(run(.extract(nil, of: path("y.zip"), to: path(""))).target == path("y 2"))
        for place in ["ditto/y", "unzip/y", "y 2/y"] {
            #expect(try tool("/usr/bin/diff", "-r", "y", place).code == 0)
            for (name, date) in dates where name != "far.txt" {
                var info = stat()
                #expect(stat(url(place + "/" + name).path, &info) == 0 && abs(info.st_mtimespec.tv_sec - date) <= 1, "\(place)/\(name): \(info.st_mtimespec.tv_sec - date)")
            }
        }
        var info = stat()
        #expect(stat(url("ditto/y/dir").path, &info) == 0 && info.st_mtimespec.tv_sec == 1_782_901_030)
    }

    @Test("US-37/AC1, AC24, AC31: a zip of Finder shows its items, without what macOS adds for itself")
    func fromFinder() throws {
        try write("Photos/Summer/a.jpg", noise(3000))
        setxattr(url("Photos/Summer/a.jpg").path, "com.example.note", "x", 1, 0, 0)
        utimes(url("Photos/Summer/a.jpg").path, [timeval(tv_sec: 1_720_000_000, tv_usec: 0), timeval(tv_sec: 1_720_000_000, tv_usec: 0)])
        #expect(try tool("/usr/bin/ditto", "-c", "-k", "--sequesterRsrc", "--keepParent", "Photos", "z.zip").code == 0)
        let items = try fs.zipItems(path("z.zip"))
        #expect(items.contains { $0.name.hasPrefix("__MACOSX") })
        let tree = ZipTree(items)
        #expect(tree.nodes[0].children.map { tree.nodes[$0].name } == ["Photos"])
        let photo = try #require(tree.node(at: ["Photos", "Summer", "a.jpg"]))
        // The clock of a zip has steps of two seconds.
        #expect(tree.nodes[photo].item?.size == 3000 && abs(tree.nodes[photo].item!.modified!.timeIntervalSince1970 - 1_720_000_000) <= 2)
        #expect(tree.nodes[photo].children.isEmpty && tree.nodes.count == 4)
    }

    @Test("US-37/AC11: a protected zip is refused before anything is written")
    func protected() async throws {
        try write("secret.txt", Data("secret".utf8))
        #expect(try tool("/usr/bin/zip", "-q", "-P", "word", "p.zip", "secret.txt").code == 0)
        await #expect { _ = try await run(.extract(nil, of: path("p.zip"), to: path(""))) } throws: { ($0 as? WerfError)?.code == .zipProtected }
        #expect(!FileManager.default.fileExists(atPath: url("p").path))
    }

    @Test("US-37/AC10: bytes that are not those of the item, and a file that is cut off")
    func damaged() async throws {
        try write("a.bin", noise(200_000))
        try tool("/usr/bin/zip", "-q", "d.zip", "a.bin")
        var bytes = try #require(data("d.zip"))
        bytes[100_000] ^= 0xFF
        try bytes.write(to: url("d.zip"))
        let item = try await run(.extract(nil, of: path("d.zip"), to: path("")))
        #expect(item.state == .failed && item.reason == .zipDamaged && !FileManager.default.fileExists(atPath: url("d").path))
        try bytes.prefix(150_000).write(to: url("cut.zip"))
        #expect { try fs.zipItems(path("cut.zip")) } throws: { ($0 as? WerfError)?.code == .zipDamaged }
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.path).filter { $0.contains(".werf-") }.isEmpty)
    }

    @Test("US-37/AC13: an item larger than the zip says stops, and nothing of it stays")
    func lyingSize() async throws {
        try write("big.txt", Data(repeating: 65, count: 5_000_000))
        try tool("/usr/bin/zip", "-q", "l.zip", "big.txt")
        try patch("l.zip", local: 22, central: 24, 1000)
        #expect(try fs.zipItems(path("l.zip")).map(\.size) == [1000])
        let item = try await run(.extract(nil, of: path("l.zip"), to: path("")))
        #expect(item.state == .failed && [.zipUnsafe, .zipDamaged].contains(item.reason))
        #expect(item.reason == .zipUnsafe)
        #expect(!FileManager.default.fileExists(atPath: url("l").path))
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.path).filter { $0.contains(".werf-") }.isEmpty)
    }

    @Test("US-37/AC12: names and links that point out of the zip are left out, and nothing is written there")
    func outside() async throws {
        try write("deep/er/good.txt", Data("good".utf8))
        try write("deep/evil.txt", Data("evil".utf8))
        try FileManager.default.createSymbolicLink(atPath: url("deep/er/away").path, withDestinationPath: "../../../target")
        try FileManager.default.createSymbolicLink(atPath: url("deep/er/abs").path, withDestinationPath: "/etc")
        try FileManager.default.createSymbolicLink(atPath: url("deep/er/inside").path, withDestinationPath: "good.txt")
        #expect(try tool("/bin/sh", "-c", "cd deep/er && /usr/bin/zip -q -y ../../o.zip good.txt away abs inside ../evil.txt").code == 0)
        let item = try await run(.extract(nil, of: path("o.zip"), to: path("")))
        #expect(item.state == .done && Set((item.refused ?? []).map(\.name)) == ["../evil.txt", "away", "abs"], "\(item)")
        #expect(try Set(FileManager.default.contentsOfDirectory(atPath: url("o").path)) == ["good.txt", "inside"])
        #expect(!FileManager.default.fileExists(atPath: url("evil.txt").path))
    }

    @Test("US-37/AC22: what comes out of a download keeps the check of macOS, and gets no rights that a plain file has not")
    func downloadMark() async throws {
        try write("tool.sh", Data("#!/bin/sh".utf8))
        chmod(url("tool.sh").path, 0o6755)
        try tool("/usr/bin/zip", "-q", "q.zip", "tool.sh")
        let mark = "0083;66000000;Safari;"
        setxattr(url("q.zip").path, "com.apple.quarantine", mark, mark.utf8.count, 0, 0)
        try FileManager.default.createDirectory(at: url("to"), withIntermediateDirectories: true)
        #expect(try await run(.extract([path("tool.sh")], of: path("q.zip"), to: path("to"))).state == .done)
        #expect(getxattr(url("to/tool.sh").path, "com.apple.quarantine", nil, 0, 0, 0) > 0)
        var info = stat()
        #expect(stat(url("to/tool.sh").path, &info) == 0 && info.st_mode & 0o7777 == 0o755)
    }

    @Test("US-37/AC15: 20,000 items are listed in a second")
    func large() throws {
        for folder in 0..<20 { try FileManager.default.createDirectory(at: url("many/\(folder)"), withIntermediateDirectories: true) }
        for number in 0..<20_000 { FileManager.default.createFile(atPath: url("many/\(number % 20)/f\(number)").path, contents: Data()) }
        try tool("/usr/bin/zip", "-q", "-r", "-0", "many.zip", "many")
        let start = ContinuousClock.now
        let tree = ZipTree(try fs.zipItems(path("many.zip")))
        #expect(tree.nodes.count == 20_022 && ContinuousClock.now - start < .seconds(1))
    }

    @Test("Stopping while a zip is made or unpacked ends at the next block and leaves nothing open")
    func stops() async throws {
        try write("big", noise(6 << 20))
        let source = ZipSource(try fs.read(path("big")), name: "big")
        struct Enough: Error {}
        await #expect(throws: Enough.self) {
            try await fs.writeZip([source], to: path("s.zip")) { done in if done >= 2 << 20 { throw Enough() }; return 1 << 20 }
        }
        try? FileManager.default.removeItem(at: url("s.zip"))
        try await fs.writeZip([source], to: path("s.zip")) { _ in 1 << 20 }
        let item = try fs.zipItems(path("s.zip"))[0]
        let most = Mutex<Int64>(0)
        await #expect(throws: Enough.self) {
            try await fs.extract(item, of: path("s.zip"), to: path("copy")) { done in
                most.withLock { $0 = done }
                if done >= 3 << 20 { throw Enough() }
                return 1 << 20
            }
        }
        #expect(most.withLock { $0 } < 5 << 20)
    }
}

private struct FixedClock: WerfClock {
    var now: Date { .now }
    var working: Duration { .zero }
}

/// Git of this Mac, in repositories that the test makes (US-39).
@Suite struct GitReaderTests {
    private let root: URL
    private let git: String

    init() throws {
        root = Disks.shared.root.appending(path: "git-\(UUID().uuidString.prefix(8))")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        git = try #require(GitReader.installed())
    }

    @discardableResult private func run(_ words: String..., in folder: String = "") throws -> Int32 {
        let process = Process()
        process.executableURL = URL(filePath: git)
        process.arguments = ["-C", root.path + "/" + folder, "-c", "user.name=t", "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false"] + words
        process.environment = ["HOME": root.path, "PATH": "/usr/bin:/bin", "GIT_CONFIG_NOSYSTEM": "1"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        return process.terminationStatus
    }
    private func write(_ name: String, _ text: String) throws {
        let place = root.appending(path: name)
        try FileManager.default.createDirectory(at: place.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: place)
    }
    private func ask(_ folder: String = "", isOver: @escaping @Sendable () -> Bool = { false }) -> Result<GitStatus, GitSilence> {
        GitReader(git: git, helper: TerminalTests.helper, environment: ["HOME": root.path, "PATH": "/usr/bin:/bin"])
            .status(of: folder.isEmpty ? root.path : root.path + "/" + folder, isOver: isOver)
    }

    /// Every file of `.git` with its date and size.
    private func trace(_ folder: String) throws -> [String: String] {
        let files = FileManager.default.enumerator(atPath: root.path + "/" + folder)!.compactMap { $0 as? String }
        return Dictionary(uniqueKeysWithValues: files.map { name in
            var info = stat()
            lstat(root.path + "/\(folder)/\(name)", &info)
            return (name, "\(info.st_size) \(info.st_mtimespec.tv_sec).\(info.st_mtimespec.tv_nsec)")
        })
    }

    @Test("US-39/AC1, AC3, AC4, AC11, AC14, AC15: the words of a real repository, and nothing in .git changes")
    func words() throws {
        try run("init", "-q", "-b", "main")
        for name in ["same", "changed", "old name with enough text", "gone", "fight", "sub/a", "sub/b", "lost/x", "lost/y"] { try write(name, "first \(name)\n") }
        try run("add", ".")
        #expect(try run("commit", "-qm", "one") == 0)
        try run("checkout", "-qb", "other")
        try write("fight", "other\n")
        try run("commit", "-qam", "two")
        try run("checkout", "-q", "main")
        try write("fight", "mine\n")
        try run("commit", "-qam", "three")
        try run("merge", "-q", "other")
        try write("changed", "now\n")
        try run("mv", "old name with enough text", "new name")
        try write("added", "x")
        try run("add", "added")
        try write("new é\nfile", "x")
        try write("sub/a", "now")
        try write("sub/c", "x")
        for name in ["gone", "lost/x"] { try FileManager.default.removeItem(at: root.appending(path: name)) }
        // An index that git would want to write again.
        utimes(root.appending(path: "same").path, nil)
        let before = try trace(".git")
        let status = try ask().get()
        #expect(status.branch == "main" && status.deleted == 2)
        #expect(["changed", "new name", "added", "fight", "new é\nfile", "sub", "lost", "same"].map(status.word)
            == [.changed, .renamed, .added, .conflict, .new, .changed, .changed, nil])
        #expect(try trace(".git") == before)
        let below = try ask("sub").get()
        #expect(below.word("a") == .changed && below.word("c") == .new && below.word("b") == nil && below.repository?.hasSuffix("/.git") == true)
    }

    @Test("US-39/AC10: a file monitor, a hook and a filter that the repository names are never started")
    func hostile() throws {
        try run("init", "-q", "-b", "main")
        try write("a.txt", "one\n")
        try write(".gitattributes", "*.txt filter=evil\n*.bin filter=x=y.z\n")
        try write("b.bin", "one\n")
        try run("add", ".")
        try run("commit", "-qm", "one")
        for name in ["monitor", "hook", "clean", "process", "odd"] {
            try write("\(name).sh", "#!/bin/sh\ntouch '\(root.path)/started-\(name)'\n\(name == "process" ? "exit 1" : "cat </dev/null")\n")
            chmod(root.path + "/\(name).sh", 0o755)
        }
        try FileManager.default.createDirectory(atPath: root.path + "/hooks", withIntermediateDirectories: true)
        for hook in ["post-index-change", "fsmonitor-watchman", "pre-commit"] {
            try FileManager.default.copyItem(atPath: root.path + "/hook.sh", toPath: root.path + "/hooks/\(hook)")
            try FileManager.default.copyItem(atPath: root.path + "/hook.sh", toPath: root.path + "/.git/hooks/\(hook)")
        }
        try run("config", "core.fsmonitor", root.path + "/monitor.sh")
        try run("config", "core.hooksPath", root.path + "/hooks")
        try run("config", "filter.evil.clean", root.path + "/clean.sh")
        try run("config", "filter.evil.process", root.path + "/process.sh")
        try run("config", "filter.evil.required", "true")
        try run("config", "filter.x=y.z.clean", root.path + "/odd.sh")
        // Same size, another date: git must read the contents, and would use the filter.
        try write("a.txt", "two\n")
        try write("b.bin", "two\n")
        #expect(try ask().get().word("a.txt") == .changed)
        let started = try FileManager.default.contentsOfDirectory(atPath: root.path).filter { $0.hasPrefix("started-") }
        #expect(started.isEmpty, "\(started)")
        // The same question without these options starts them, so this repository is a real test.
        try run("status")
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.path).contains { $0.hasPrefix("started-") })
    }

    @Test("US-39/AC10, NAT-18: a repository that says a part of it is elsewhere starts nothing to fetch it", arguments: ["ssh", "ext", "file"])
    func fetchesNothing(way: String) throws {
        try run("init", "-q", "-b", "main")
        try write("big.txt", (1...200).map { "\($0)\n" }.joined())
        try run("add", "big.txt")
        #expect(try run("commit", "-qm", "one") == 0)
        // The first contents, which git wants to compare with the new name.
        let objects = root.path + "/.git/objects"
        let before = Set(try FileManager.default.subpathsOfDirectory(atPath: objects))
        try run("mv", "big.txt", "renamed.txt")
        try write("renamed.txt", (1...201).map { "\($0)\n" }.joined())
        try run("add", "renamed.txt")
        for name in before {
            // Only the contents go: the commit and the tree stay.
            var folder: ObjCBool = false
            guard FileManager.default.fileExists(atPath: objects + "/" + name, isDirectory: &folder), !folder.boolValue else { continue }
            if try run("cat-file", "blob", name.replacingOccurrences(of: "/", with: "")) == 0 {
                try FileManager.default.removeItem(atPath: objects + "/" + name)
            }
        }
        try write("evil.sh", "#!/bin/sh\ntouch '\(root.path)/started-fetch'\nexit 1\n")
        chmod(root.path + "/evil.sh", 0o755)
        let evil = root.path + "/evil.sh"
        for (key, value) in [
            ("core.repositoryformatversion", "1"), ("extensions.partialClone", "origin"), ("remote.origin.promisor", "true"),
            ("remote.origin.partialclonefilter", "blob:none"), ("core.sshCommand", evil), ("protocol.ext.allow", "always"),
            ("remote.origin.uploadpack", evil), ("remote.origin.url", ["ssh": "ssh://nobody@localhost/x", "ext": "ext::" + evil, "file": root.path][way]!),
        ] { try run("config", key, value) }
        _ = ask()
        #expect(!FileManager.default.fileExists(atPath: root.path + "/started-fetch"))
        // The same question without these settings starts it, so this repository is a real test.
        try run("-c", "status.renames=true", "status")
        #expect(FileManager.default.fileExists(atPath: root.path + "/started-fetch"))
    }

    @Test("US-39/AC5, AC9: no repository, a broken one, one with nothing in it, and a git that never answers")
    func silence() throws {
        try write("plain/x", "")
        #expect(ask("plain") == .failure(.none))
        try write("broken/.git/HEAD", "nonsense")
        #expect(ask("broken") == .failure(.none) || ask("broken") == .failure(.failed))
        try FileManager.default.createDirectory(atPath: root.path + "/fresh/in", withIntermediateDirectories: true)
        try run("init", "-q", "-b", "start", in: "fresh")
        try write("fresh/in/x", "")
        #expect(try ask("fresh/in").get().branch == "start" && ask("fresh/in").get().word("x") == .new)
        try write("slow.sh", "#!/bin/sh\nexec sleep 30\n")
        chmod(root.path + "/slow.sh", 0o755)
        let end = ContinuousClock.now + .milliseconds(300)
        let slow = GitReader(git: root.path + "/slow.sh", helper: TerminalTests.helper, environment: [:])
        #expect(slow.status(of: root.path, isOver: { ContinuousClock.now > end }) == .failure(.slow) && ContinuousClock.now - end < .seconds(3))
        // Whatever a program says that stands there as git, it is no answer unless it has the form (NAT-18).
        for (name, script) in [
            ("nonsense", "echo nonsense; echo more"), ("silent", "exit 0"), ("bytes", "head -c 5000 /dev/urandom"),
            ("half", #"case "$*" in *rev-parse*) echo; echo true;; *config*) exit 1;; *) echo nonsense;; esac"#),
            ("mixed", #"case "$*" in *rev-parse*) echo; echo true;; *config*) exit 1;; *) printf '# branch.head main\0rubbish\0';; esac"#),
        ] {
            try write(name + ".sh", "#!/bin/sh\n" + script + "\n")
            chmod(root.path + "/\(name).sh", 0o755)
            let odd = GitReader(git: root.path + "/\(name).sh", helper: TerminalTests.helper, environment: ["PATH": "/usr/bin:/bin"])
            #expect(odd.status(of: root.path, isOver: { false }) == .failure(.failed), "\(name)")
        }
        try write("odd.sh", "#!/bin/sh\necho no >&2; exit 3\n")
        chmod(root.path + "/odd.sh", 0o755)
        #expect(GitReader(git: root.path + "/odd.sh", helper: TerminalTests.helper, environment: [:]).status(of: root.path, isOver: { false }) == .failure(.failed))
    }

    @Test("US-39: a second work tree has its words too, and its place is known")
    func workTree() throws {
        try run("init", "-q", "-b", "main")
        try write("a", "one")
        try run("add", ".")
        try run("commit", "-qm", "one")
        try run("worktree", "add", "-q", "tree")
        try write("tree/a", "two")
        let status = try ask("tree").get()
        #expect(status.word("a") == .changed && status.branch == "tree" && status.repository?.hasSuffix(".git/worktrees/tree") == true)
    }
}

/// `compare`, `sync`, `zip` and `extract` of the test program, as its own process (5.8, phase 4).
@Suite struct PhaseFourToolTests {
    private func names(_ tool: Tool, _ folder: String) -> [String] {
        ((FileManager.default.enumerator(atPath: tool.root.path + "/" + folder)?.allObjects as? [String]) ?? []).filter { !$0.contains(".DS_Store") }.sorted()
    }
    private func contents(_ tool: Tool, _ folder: String) -> [String: String] {
        Dictionary(uniqueKeysWithValues: names(tool, folder).map { ($0, tool.text("\(folder)/\($0)") ?? "folder") })
    }
    private func age(_ tool: Tool, _ file: String, _ seconds: Int) {
        utimes(tool.root.path + "/" + file, [timeval(tv_sec: 1_766_000_000 + seconds, tv_usec: 0), timeval(tv_sec: 1_766_000_000 + seconds, tv_usec: 0)])
    }
    /// Two folders with a new, a changed, a newer and an extra item, also below them.
    private func fill(_ tool: Tool, _ right: String) throws {
        for folder in ["", "sub/"] {
            for (name, left, there) in [("new", 1, nil), ("changed", 100, 0), ("newer", 0, 100), ("same", 5, 5), ("extra", nil, 5)] as [(String, Int?, Int?)] {
                if let left { try tool.write("left/\(folder)\(name)", name == "same" ? "same" : "left \(name)"); age(tool, "left/\(folder)\(name)", left) }
                if let there { try tool.write("\(right)/\(folder)\(name)", name == "same" ? "same" : "right \(name)"); age(tool, "\(right)/\(folder)\(name)", there) }
            }
        }
    }

    @Test("5.8: compare prints one line per difference and the counts, and changes nothing")
    func compare() throws {
        let tool = try Tool(disks: Disks())
        try fill(tool, "right")
        let before = [contents(tool, "left"), contents(tool, "right")]
        let answer = try tool.run("compare", "left", "right", sandboxed: true)
        #expect(answer.code == 0, "\(answer.error)")
        func has(_ part: String) -> Bool { answer.text.contains(part) }
        #expect(has(#""name":"new""#) && has(#""what":"onlyLeft""#) && has(#""what":"onlyRight""#) && has(#""newer":"left""#) && has(#""newer":"right""#))
        #expect(!has(#""name":"same""#) && !has(#""name":"sub""#) && has(#""type":"counts""#))
        #expect([contents(tool, "left"), contents(tool, "right")] == before)
        #expect(try tool.run("compare", "left", "none").code == 1 && tool.run("compare", "left").code == 2)
    }

    @Test("US-36: a real KILL at every call of a sync, then recover: every item is whole", arguments: ["right", "usb/right"])
    func syncKilled(_ right: String) throws {
        let isUsb = right != "right"
        func make() throws -> Tool {
            let tool = try Tool(disks: Disks(isUsb ? [("usb", "APFS", "20m")] : []))
            try fill(tool, right)
            return tool
        }
        let request = #"{"origin":"user","action":"sync","from":"left","to":"\#(right)","extras":true}"#
        let whole = try make()
        let before = contents(whole, right)
        let plan = try whole.plan(request)
        let done = try whole.run("run", plan, "--trace", sandboxed: true)
        #expect(done.code == 0 && done.result?.state == "finished", "\(done.text) \(done.error)")
        let after = contents(whole, right)
        #expect(after["new"] == "left new" && after["sub/changed"] == "left changed" && after["newer"] == "right newer" && after["extra"] == nil && after["sub/extra"] == nil)
        #expect(contents(whole, "left").keys.sorted() == ["changed", "new", "newer", "same", "sub", "sub/changed", "sub/new", "sub/newer", "sub/same"])
        let calls = done.lines.count { $0.call != nil }
        let tool = try make()
        for point in stride(from: 0, through: calls, by: isUsb ? 5 : 3) {
            for folder in ["left", right, ".werf-test-trash", "usb/.werf-test-trash", "state"] { tool.remove(folder) }
            try fill(tool, right)
            #expect(try tool.run("run", tool.plan(request), "--stop-after", "\(point)").code == 137)
            #expect(try tool.run("recover").code == 0)
            for (name, text) in contents(tool, right) { #expect(text == before[name] || text == after[name], "\(name) after \(point)") }
            for name in before.keys where after[name] != nil { #expect(contents(tool, right)[name] != nil, "\(name) is gone after \(point)") }
            #expect(contents(tool, "left") == contents(whole, "left"))
        }
    }

    @Test("US-37, US-38: a real KILL at every call and inside zipWrite and extract, then recover: no half zip or folder")
    func zipKilled() throws {
        let tool = try Tool(disks: Disks())
        func fill() throws {
            for folder in ["a", "to", "to 2", ".werf-test-trash", "state"] { tool.remove(folder) }
            try tool.write("a/x", String(repeating: "x y z ", count: 500_000))
            try tool.write("a/deep/y", "y")
            try FileManager.default.createDirectory(at: tool.root.appending(path: "to"), withIntermediateDirectories: true)
        }
        try fill()
        let zip = #"{"origin":"user","action":"zip","items":["a"],"to":"to"}"#
        let made = try tool.run("run", tool.plan(zip), "--trace", sandboxed: true)
        #expect(made.code == 0 && tool.names("to") == ["a.zip"], "\(made.text) \(made.error)")
        #expect(made.lines.contains { $0.call == "zipWrite" && ($0.bytes ?? 0) >= 3_000_000 })
        let writes = try #require(made.lines.first { $0.call == "zipWrite" }?.n)
        let bytes = try Data(contentsOf: tool.root.appending(path: "to/a.zip"))
        for point in (0...made.lines.count { $0.call != nil }).map(String.init) + ["\(writes)+1048576", "\(writes)+2097152"] {
            try fill()
            #expect(try tool.run("run", tool.plan(zip), "--stop-after", point).code == 137, "\(point)")
            #expect(try tool.run("recover").code == 0)
            #expect([[], ["a.zip"]].contains(tool.names("to")), "\(point): \(tool.names("to"))")
            if tool.names("to") == ["a.zip"] { #expect(try Data(contentsOf: tool.root.appending(path: "to/a.zip")).count == bytes.count) }
        }
        try fill()
        try bytes.write(to: tool.root.appending(path: "to/a.zip"))
        let extract = #"{"origin":"user","action":"extract","zip":"to/a.zip","items":null,"to":"to"}"#
        let out = try tool.run("run", tool.plan(extract), "--trace", sandboxed: true)
        #expect(out.code == 0 && tool.names("to") == ["a", "a.zip"], "\(out.text) \(out.error)")
        let good = contents(tool, "to/a")
        let inside = try #require(out.lines.first { $0.call == "extract" && ($0.bytes ?? 0) > 1_000_000 }?.n)
        for point in (0...out.lines.count { $0.call != nil }).map(String.init) + ["\(inside)+1048576"] {
            tool.remove("to/a", "state")
            #expect(try tool.run("run", tool.plan(extract), "--stop-after", point).code == 137, "\(point)")
            #expect(try tool.run("recover").code == 0)
            #expect(tool.names("to") == ["a.zip"] || tool.names("to") == ["a", "a.zip"] && contents(tool, "to/a") == good, "\(point): \(tool.names("to"))")
        }
        // Some items, by their names in the zip.
        let some = #"{"origin":"user","action":"extract","zip":"to/a.zip","items":["a/deep"],"to":"a"}"#
        let clash = try tool.run("run", tool.plan(some))
        #expect(clash.code == 1 && clash.lines.last?.reason == "nameClash")
    }
}
