import Darwin
import Foundation
import Testing
import WerfCore

@testable import WerfSystem

/// Run 5c: the repairs of the security review of 29 Dec 2026 that live in WerfSystem.
@Suite("Security repair (run 5c)")
struct SecurityRepairSystemTests {
    @Test("US-45/AC1: the earlier version of a link is the link, not the file it leads to")
    func linkVersion() throws {
        let folder = try ShortFolder()
        try folder.write("outside/secret.txt", "a secret")
        try folder.write("session/plain.txt", "plain")
        symlink("\(folder.path)/outside/secret.txt", "\(folder.path)/session/notes.txt")
        mkdir("\(folder.path)/versions", 0o700)
        let id = UUID().uuidString.lowercased()
        let order = CopyOrder(id: id, source: folder.item("session/notes.txt"), isFolder: false, target: folder.item("versions/\(id)"), most: 1 << 30)
        let outcome = CopyMaker.make(order)
        #expect(outcome.end == .done)
        let copy = "\(folder.path)/versions/\(id)/notes.txt"
        var info = stat()
        #expect(lstat(copy, &info) == 0 && info.st_mode & S_IFMT == S_IFLNK)
        #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: copy)) == "\(folder.path)/outside/secret.txt")
        // An ordinary file is still copied whole.
        let other = UUID().uuidString.lowercased()
        let plain = CopyMaker.make(CopyOrder(id: other, source: folder.item("session/plain.txt"), isFolder: false, target: folder.item("versions/\(other)"), most: 1 << 30))
        #expect(plain.end == .done && folder.text("versions/\(other)/plain.txt") == "plain")
    }

    @Test("US-44/AC5: when versions/ is a link to elsewhere, no copy is made there")
    func versionsAsLink() throws {
        let folder = try ShortFolder()
        try folder.write("session/a.txt", "a")
        mkdir("\(folder.path)/loot", 0o700)
        symlink("\(folder.path)/loot", "\(folder.path)/versions")
        let id = UUID().uuidString.lowercased()
        let outcome = CopyMaker.make(CopyOrder(id: id, source: folder.item("session/a.txt"), isFolder: false, target: folder.item("versions/\(id)"), most: 1 << 30))
        #expect(outcome.end == .failed)
        #expect((try? FileManager.default.contentsOfDirectory(atPath: "\(folder.path)/loot")) == [])
    }

    @Test("US-45/AC2: the copy of a folder keeps a link to a large folder as a link")
    func folderLinkVersion() throws {
        let folder = try ShortFolder()
        try folder.write("big/one.bin", String(repeating: "x", count: 100_000))
        try folder.write("session/a.txt", "a")
        symlink("\(folder.path)/big", "\(folder.path)/session/big")
        mkdir("\(folder.path)/versions", 0o700)
        let id = UUID().uuidString.lowercased()
        let outcome = CopyMaker.make(CopyOrder(id: id, source: folder.item("session"), isFolder: true, target: folder.item("versions/\(id)"), most: 1 << 30))
        #expect(outcome.end == .done)
        var info = stat()
        #expect(lstat("\(folder.path)/versions/\(id)/session/big", &info) == 0 && info.st_mode & S_IFMT == S_IFLNK)
        #expect(!FileManager.default.fileExists(atPath: "\(folder.path)/versions/\(id)/session/big/one.bin") || info.st_mode & S_IFMT == S_IFLNK)
    }

    @Test("US-45/AC3: removing a version never leaves versions/")
    func removeStaysInside() throws {
        let folder = try ShortFolder()
        try folder.write("keep/me.txt", "stay")
        let versions = try VersionFolder(state: URL(filePath: "/private\(folder.path)/state"))
        for name in ["../../keep", "..", "a/../../../keep", ""] { versions.remove(name) }
        #expect(folder.text("keep/me.txt") == "stay")
    }

    @Test("US-45/AC10: a tag attribute larger than 64 kB is not read")
    func largeTags() throws {
        let folder = try ShortFolder()
        try folder.write("small.txt")
        try folder.write("large.txt")
        let small = try PropertyListSerialization.data(fromPropertyList: ["Red\n6"], format: .binary, options: 0)
        let large = try PropertyListSerialization.data(fromPropertyList: (0..<20_000).map { "tag \($0)" }, format: .binary, options: 0)
        #expect(large.count > FinderTags.mostBytes)
        for (name, data) in [("small.txt", small), ("large.txt", large)] {
            _ = data.withUnsafeBytes { setxattr("\(folder.path)/\(name)", FinderTags.attribute, $0.baseAddress, data.count, 0, 0) }
        }
        #expect(FinderTags.read("\(folder.path)/small.txt").map(\.name) == ["Red"])
        #expect(FinderTags.read("\(folder.path)/large.txt").isEmpty)
    }

    @Test("US-44/AC12: the shell of a tab does not get the Full Disk Access of the program that starts it")
    func shellWithoutAccess() throws {
        // Only says something where this test itself has Full Disk Access.
        let mail = FileManager.default.homeDirectoryForCurrentUser.appending(path: "Library/Mail").path
        guard (try? FileManager.default.contentsOfDirectory(atPath: mail)) != nil else { return }
        func run(_ words: [String]) throws -> Int32 {
            let process = Process()
            process.executableURL = URL(filePath: TerminalTests.helper)
            process.arguments = ["shell"] + words + ["/bin/ls", mail]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus
        }
        #expect(try run(["--access"]) == 0)
        // A virtual Mac of GitHub gives every program access, so there this cannot be seen. On a real Mac it counts.
        if ProcessInfo.processInfo.environment["WERF_VIRTUAL"] == "1" {
            let code = try run([])
            withKnownIssue("every program has access here", isIntermittent: true) { #expect(code != 0) }
        } else {
            #expect(try run([]) != 0)
        }
    }
}
