import Darwin
import Foundation
import Synchronization
import Testing

@testable import WerfCore
@testable import WerfSystem

extension ItemPath {
    func sub(_ names: String...) -> ItemPath { names.reduce(self) { $0.appending($1) } }
}

func path(_ text: String) -> ItemPath { try! ItemPath(text) }

/// A temporary root with small disk images mounted inside it (E1).
struct Disks: Sendable {
    let root: URL
    private var images: URL { root.appendingPathExtension("images") }

    /// The root for the contract suite. Each test works in folders of its own there.
    static let shared = try! Disks([("usb", "APFS", "60m"), ("exfat", "ExFAT", "60m"), ("small", "APFS", "16m")])

    /// The mounted disks and the folders to delete when the tests end.
    private static let places = Mutex<(disks: Set<String>, folders: [URL])>(([], []))
    private static let cleaning: Void = { _ = atexit { Disks.removeAll() } }()

    init(_ disks: [(name: String, type: String, size: String)] = []) throws {
        _ = Self.cleaning
        // `resolvingSymlinksInPath` would leave out `/private`.
        let real = realpath(FileManager.default.temporaryDirectory.path, nil)!
        defer { free(real) }
        root = URL(fileURLWithPath: String(cString: real)).appending(path: "werf-tests-\(UUID().uuidString)")
        Self.places.withLock { [root, images] in $0.folders += [root, images] }
        try FileManager.default.createDirectory(at: images, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        for disk in disks {
            let layout = disk.type == "ExFAT" ? ["-layout", "NONE"] : []
            try Self.hdiutil(
                ["create", "-size", disk.size, "-fs", disk.type, "-volname", disk.name] + layout + [image(disk.name)])
            try attach(disk.name)
        }
    }

    private func image(_ name: String) -> String { images.appending(path: "\(name).dmg").path }

    func attach(_ name: String) throws {
        let mount = root.appending(path: name)
        try FileManager.default.createDirectory(at: mount, withIntermediateDirectories: true)
        try Self.hdiutil(["attach", "-nobrowse", "-mountpoint", mount.path, image(name)])
        Self.places.withLock { _ = $0.disks.insert(mount.path) }
    }

    /// As when the user pulls the disk out.
    func detach(_ name: String) throws { try Self.detach(root.appending(path: name).path) }

    private static func detach(_ mount: String) throws {
        try hdiutil(["detach", "-force", mount])
        places.withLock { _ = $0.disks.remove(mount) }
    }

    private static func removeAll() {
        for disk in places.withLock({ $0.disks }) { try? detach(disk) }
        // Never delete below a disk that is still there.
        guard places.withLock({ $0.disks.isEmpty }) else { return }
        for folder in places.withLock({ $0.folders }) { try? FileManager.default.removeItem(at: folder) }
    }

    private struct DiskError: Error { var message: String }
    /// One at a time: many images at once make hdiutil fail with "resource busy".
    private static let turn = Mutex(())

    private static func hdiutil(_ arguments: [String]) throws {
        try turn.withLock { _ in
            var message = ""
            for _ in 1...3 {
                let process = Process()
                let errors = Pipe()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
                process.arguments = arguments
                process.standardOutput = FileHandle.nullDevice
                process.standardError = errors
                try process.run()
                let data = try errors.fileHandleForReading.readToEnd() ?? Data()
                process.waitUntilExit()
                if process.terminationStatus == 0 { return }
                message = "hdiutil \(arguments.joined(separator: " ")): \(String(decoding: data, as: UTF8.self))"
                Thread.sleep(forTimeInterval: 0.5)
            }
            throw DiskError(message: message)
        }
    }
}

let tagName = "com.apple.metadata:_kMDItemUserTags"
let redTag = try! PropertyListSerialization.data(fromPropertyList: ["Red\n6"], format: .binary, options: 0)

/// A backend with two disks, and what other programs do on it.
protocol Backend: Sendable {
    var fs: any FileSystem { get }
    /// A folder on the start disk and one on the second disk, for one test only.
    var here: ItemPath { get }
    var there: ItemPath { get }
    var trashName: String { get }
    func write(_ path: ItemPath, _ content: Data, tagged: Bool, rights: Int) throws
    func content(_ path: ItemPath) throws -> Data
    func link(_ path: ItemPath, to: ItemPath) throws
    func isTagged(_ path: ItemPath) throws -> Bool
    func rights(_ path: ItemPath) throws -> Int
    func setRights(_ path: ItemPath, _ rights: Int) throws
    /// Leaves no room on the second disk.
    func fill() throws
}

extension Backend {
    func write(_ path: ItemPath, _ text: String) throws { try write(path, Data(text.utf8), tagged: false, rights: 0o644) }
    func text(_ path: ItemPath) throws -> String { String(decoding: try content(path), as: UTF8.self) }
    func exists(_ path: ItemPath) -> Bool { (try? fs.read(path)) != nil }
}

struct MemoryBackend: Backend {
    let memory: MemoryFileSystem
    var fs: any FileSystem { memory }
    let here = path("here")
    let there = path("usb/there")
    let trashName = MemoryFileSystem.trashName

    init(hasTrash: Bool, cannotKeep: Set<Property>) throws {
        memory = MemoryFileSystem()
        try memory.addFolder(here)
        try memory.addDisk(path("usb"), id: "usb", hasTrash: hasTrash, cannotKeep: cannotKeep)
        try memory.addFolder(there)
    }

    func write(_ path: ItemPath, _ content: Data, tagged: Bool, rights: Int) throws {
        try memory.write(path, content, tags: tagged ? ["Red"] : [], rights: rights)
    }
    func content(_ path: ItemPath) throws -> Data { try #require(memory.content(path)) }
    func link(_ path: ItemPath, to target: ItemPath) throws { try memory.addLink(path, to: target) }
    func isTagged(_ path: ItemPath) throws -> Bool { try !memory.tagsAndRights(path).tags.isEmpty }
    func rights(_ path: ItemPath) throws -> Int { try memory.tagsAndRights(path).rights }
    func setRights(_ path: ItemPath, _ rights: Int) throws { try memory.addFolder(path, rights: rights) }
    func fill() { memory.setFree(0, on: "usb") }
}

struct RealBackend: Backend {
    let root = Disks.shared.root
    let fs: any FileSystem
    let here: ItemPath
    let there: ItemPath
    let trashName = ".werf-test-trash"

    init(disk: String, hasTrash: Bool, hasSafeRename: Bool, cannotKeep: Set<Property>) throws {
        var limits = RealFileSystem.Limits()
        limits.hasTrash = hasTrash
        limits.hasSafeRename = hasSafeRename
        limits.cannotKeep = cannotKeep
        var start = limits
        start.hasTrash = true
        start.cannotKeep = []
        fs = try RealFileSystem(root: root.path, trashName: trashName, limits: [.root: start, path(disk): limits])
        let name = "test-\(UUID().uuidString.prefix(8))"
        here = path(name)
        there = path("\(disk)/\(name)")
        try fs.makeFolder(here)
        try fs.makeFolder(there)
    }

    func url(_ path: ItemPath) -> URL { URL(fileURLWithPath: root.path + "/" + path.text) }

    func write(_ path: ItemPath, _ content: Data, tagged: Bool, rights: Int) throws {
        try content.write(to: url(path))
        if tagged { setxattr(url(path).path, tagName, [UInt8](redTag), redTag.count, 0, 0) }
        chmod(url(path).path, mode_t(rights))
    }
    func content(_ path: ItemPath) throws -> Data { try Data(contentsOf: url(path)) }
    func link(_ path: ItemPath, to target: ItemPath) throws {
        try FileManager.default.createSymbolicLink(at: url(path), withDestinationURL: url(target))
    }
    func isTagged(_ path: ItemPath) throws -> Bool { getxattr(url(path).path, tagName, nil, 0, 0, XATTR_NOFOLLOW) > 0 }
    func rights(_ path: ItemPath) throws -> Int {
        var info = stat()
        #expect(lstat(url(path).path, &info) == 0)
        return Int(info.st_mode & 0o777)
    }
    func setRights(_ path: ItemPath, _ rights: Int) throws { chmod(url(path).path, mode_t(rights)) }
    func fill() throws {
        let file = open(url(there.appending("filler")).path, O_WRONLY | O_CREAT, 0o600)
        defer { close(file) }
        for size in [1 << 20, 1 << 12] {
            let block = [UInt8](repeating: 1, count: size)
            while Darwin.write(file, block, size) == size {}
        }
        fsync(file)
    }
}

/// Every backend of the file system protocol (NAT-05).
enum BackendKind: String, CaseIterable, Sendable {
    case memory, apfs, exfat, withoutSafeRename

    func make(hasTrash: Bool = true, cannotKeep: Set<Property> = [], isSmall: Bool = false) throws -> any Backend {
        switch self {
        case .memory: try MemoryBackend(hasTrash: hasTrash, cannotKeep: cannotKeep)
        case .apfs: try RealBackend(disk: isSmall ? "small" : "usb", hasTrash: hasTrash, hasSafeRename: true, cannotKeep: cannotKeep)
        case .exfat: try RealBackend(disk: "exfat", hasTrash: hasTrash, hasSafeRename: true, cannotKeep: cannotKeep)
        case .withoutSafeRename: try RealBackend(disk: "usb", hasTrash: hasTrash, hasSafeRename: false, cannotKeep: cannotKeep)
        }
    }
}
