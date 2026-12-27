import Darwin
import Foundation
import WerfCore

/// The one reader of the session files of Claude Code (5.7, AD-10). It reads nothing else there.
public struct SessionFolder: Sendable {
    private let folder: String
    /// Names of apps by process id, before the rule of 5.7.
    public var apps: [Int32: String] = [:]

    public init(_ folder: String) { self.folder = folder }

    public typealias Found = (file: SessionFile, key: ProcessKey, app: String?)
    private static let largest = 1_000_000

    /// The sessions of living processes. Nothing when the folder may not be read; a folder that is
    /// not there is an empty list. `isClaude` finds a session that runs inside another one.
    public func read(isClaude: (Int32) -> Bool) -> [Found]? {
        guard let stream = opendir(folder) else { return errno == ENOENT ? [] : nil }
        defer { closedir(stream) }
        var found: [Found] = []
        // What started Werf itself is around everything here, and says nothing about one session.
        let around = Set(Processes.above(getpid()).map(\.pid) + [getpid()])
        while let entry = readdir(stream) {
            let length = Int(entry.pointee.d_namlen)
            let name = withUnsafeBytes(of: &entry.pointee.d_name) { String(decoding: $0.prefix(length), as: UTF8.self) }
            // Never the `.key` files next to them.
            guard name.hasSuffix(".json"), let pid = Int32(name.dropLast(5)), let facts = Processes.facts(pid) else { continue }
            let file = Darwin.open(folder + "/" + name, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
            guard file >= 0 else { continue }
            let handle = FileHandle(fileDescriptor: file, closeOnDealloc: true)
            let data = (try? handle.read(upToCount: Self.largest)) ?? Data()
            guard let session = SessionFile(name: name, data) else { continue }
            if Processes.above(pid).prefix(while: { !around.contains($0.pid) }).contains(where: { isClaude($0.pid) }) { continue }
            found.append((session, facts.key, apps[pid] ?? Processes.appName(pid)))
        }
        return found
    }
}
