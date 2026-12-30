import CryptoKit
import Darwin
import Foundation
import WerfCore

// The folders of the plugins on this Mac (5.10), and what is in them.

/// Places on the disk as the kernel names them.
enum RealPlace {
    /// The real place of something that exists.
    static func of(_ path: String) -> String? {
        guard let real = realpath(path, nil) else { return nil }
        defer { free(real) }
        return String(cString: real)
    }

    /// The same, also for a folder that is not made yet: what exists of it is resolved.
    static func wanted(_ path: String) -> String {
        var known = path
        var rest: [String] = []
        while !known.isEmpty, known != "/" {
            if let real = of(known) { return ([real == "/" ? "" : real] + rest).joined(separator: "/") }
            rest.insert((known as NSString).lastPathComponent, at: 0)
            known = (known as NSString).deletingLastPathComponent
        }
        return "/" + rest.joined(separator: "/")
    }

    static func isDiskTop(_ path: ItemPath) -> Bool {
        var facts = statfs()
        guard statfs(path.absolute, &facts) == 0 else { return false }
        let mount = withUnsafeBytes(of: &facts.f_mntonname) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        return mount == path.absolute || path.absolute == "/System/Volumes/Data"
    }
}

/// `plugins`, `plugin-data`, `plugin-fresh` and `plugin-profiles` in the state folder.
public struct PluginFolders: Sendable {
    /// The state folder at its real place, for a profile knows no other.
    public let state: String
    private let guarded: PluginManifest.Guarded

    /// `homes` are the home folders of the user, `own` the other folders of Werf: its data and its app.
    public init(state: URL, homes: [URL], own: [URL]) throws {
        try FileManager.default.createDirectory(at: state, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        self.state = RealPlace.of(state.path) ?? state.path
        let homes = homes.map { RealPlace.wanted($0.path) }
        let own = own.map { RealPlace.wanted($0.path) } + [self.state]
        guarded = PluginManifest.Guarded(
            homes: homes.compactMap(ItemPath.init(absolute:)), own: own.compactMap(ItemPath.init(absolute:)), isDiskTop: RealPlace.isDiskTop)
        for name in [PluginPlace.plugins, PluginPlace.data, PluginPlace.fresh, PluginPlace.profiles] { try make(folder(name)) }
    }

    func folder(_ name: String) -> String { state + "/" + name }
    public func data(_ id: String) -> String { folder(PluginPlace.data) + "/" + id }
    public func fresh(_ call: String) -> String { folder(PluginPlace.fresh) + "/" + call }
    func profile(_ call: String) -> String { folder(PluginPlace.profiles) + "/\(call).sb" }

    func make(_ path: String) throws {
        try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        // A link in its place would lead a plugin out of its box.
        var facts = stat()
        guard lstat(path, &facts) == 0, facts.st_mode & S_IFMT == S_IFDIR else { throw WerfError(.noAccess) }
        chmod(path, 0o700)
    }

    /// Everything of one name in the state folder goes.
    func empty(_ name: String) {
        for entry in (try? names(name)) ?? [] { try? FileManager.default.removeItem(atPath: folder(name) + "/" + entry) }
    }

    /// What is in it. A folder that is not there holds nothing; one that cannot be read throws, for that says nothing
    /// about what it holds.
    func names(_ name: String) throws -> [String] {
        do { return try FileManager.default.contentsOfDirectory(atPath: folder(name)).sorted() } catch {
            var facts = stat()
            if lstat(folder(name), &facts) != 0, errno == ENOENT { return [] }
            throw WerfError(.noAccess)
        }
    }

    /// The bytes in a folder, by what they take or by what they say, whichever is more.
    static func size(_ folder: String) -> Int64 {
        var words: [UnsafeMutablePointer<CChar>?] = [strdup(folder), nil]
        defer { free(words[0]) }
        guard let tree = fts_open(&words, FTS_PHYSICAL | FTS_NOCHDIR | FTS_XDEV, nil) else { return 0 }
        defer { fts_close(tree) }
        var total: Int64 = 0
        while let entry = fts_read(tree) {
            guard entry.pointee.fts_info == UInt16(FTS_F), let facts = entry.pointee.fts_statp?.pointee else { continue }
            total += max(Int64(facts.st_blocks) * 512, facts.st_size)
        }
        return total
    }

    // MARK: Reading the plugins

    public func read() throws -> [FoundPlugin] { try names(PluginPlace.plugins).compactMap(read) }

    /// One plugin, or nothing when there is no folder with this name. Throws when that cannot be known.
    public func read(_ name: String) throws -> FoundPlugin? {
        let place = folder(PluginPlace.plugins) + "/" + name
        var facts = stat()
        guard !name.hasPrefix("."), !name.contains("/") else { return nil }
        guard lstat(place, &facts) == 0 else {
            if [ENOENT, ENOTDIR].contains(errno) { return nil }
            throw WerfError(.noAccess)
        }
        guard facts.st_mode & S_IFMT == S_IFDIR else { return nil }
        guard let data = Self.contents(place + "/plugin.json", most: PluginManifest.largest) else { return FoundPlugin(name: name, broken: .noManifest) }
        let manifest: PluginManifest
        do { manifest = try PluginManifest(data) } catch { return FoundPlugin(name: name, broken: error) }
        guard manifest.id == name else {
            let isSecond = lstat(folder(PluginPlace.plugins) + "/" + manifest.id, &facts) == 0
            return FoundPlugin(name: name, manifest: manifest, broken: isSecond ? .sameId : .badManifest)
        }
        do {
            return FoundPlugin(name: name, manifest: manifest, files: try files(manifest, place, data))
        } catch { return FoundPlugin(name: name, manifest: manifest, broken: error) }
    }

    private func files(_ manifest: PluginManifest, _ place: String, _ data: Data) throws(PluginBroken) -> FoundPlugin.Files {
        guard let program = RealPlace.of(place + "/" + manifest.program), program.hasPrefix(place + "/"), Self.isFile(program),
            let mark = Self.mark(program)
        else { throw .noProgram }
        var files = FoundPlugin.Files(folder: place, program: program, prints: PluginPrints(manifest: Self.mark(data), program: mark))
        if let runtime = manifest.runtime {
            guard let named = ItemPath(absolute: runtime.program), let around = ItemPath(absolute: runtime.folder), named.isInside(around),
                let folder = RealPlace.of(runtime.folder), let wanted = ItemPath(absolute: folder), guarded.allowsRuntime(wanted)
            else { throw .badManifest }
            guard let real = RealPlace.of(runtime.program), Self.isFile(real), let mark = Self.mark(real) else { throw .noProgram }
            guard real.hasPrefix(folder + "/") else { throw .badManifest }
            (files.runtime, files.runtimeProgram, files.runtimeFolder) = (named.absolute, real, folder)
            files.prints.runtime = mark
        } else if access(program, X_OK) != 0 {
            throw .noProgram
        }
        for folder in manifest.writes {
            guard ItemPath(absolute: folder) != nil, let real = ItemPath(absolute: RealPlace.wanted(folder)), guarded.allowsWriting(real)
            else { throw .badWrites }
            files.writes.append(real.absolute)
        }
        return files
    }

    private static func isFile(_ path: String) -> Bool {
        var facts = stat()
        return lstat(path, &facts) == 0 && facts.st_mode & S_IFMT == S_IFREG
    }

    private static func contents(_ path: String, most: Int) -> Data? {
        let file = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC)
        guard file >= 0 else { return nil }
        let handle = FileHandle(fileDescriptor: file, closeOnDealloc: true)
        var facts = stat()
        guard fstat(file, &facts) == 0, facts.st_mode & S_IFMT == S_IFREG else { return nil }
        return try? handle.read(upToCount: most + 1) ?? Data()
    }

    private static func text(_ digest: SHA256.Digest) -> String { "sha256:" + digest.map { ($0 < 16 ? "0" : "") + String($0, radix: 16) }.joined() }
    private static func mark(_ data: Data) -> String { text(SHA256.hash(data: data)) }

    /// The fingerprint of a file, read in blocks.
    private static func mark(_ path: String) -> String? {
        let file = open(path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC)
        guard file >= 0 else { return nil }
        let handle = FileHandle(fileDescriptor: file, closeOnDealloc: true)
        var hash = SHA256()
        while true {
            guard let block = try? handle.read(upToCount: 1 << 20) else {
                // `read` answers nothing at the end; an error looks the same, so the size decides.
                var facts = stat()
                guard fstat(file, &facts) == 0, lseek(file, 0, SEEK_CUR) >= facts.st_size else { return nil }
                return text(hash.finalize())
            }
            if block.isEmpty { return text(hash.finalize()) }
            hash.update(data: block)
        }
    }
}
