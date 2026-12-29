import CoreServices
import Foundation
import Synchronization
import WerfCore

/// Asks Spotlight, which searches on this Mac only (WRF-R86, S12).
public enum Spotlight {
    /// Whether macOS keeps an index of the disk with this mount point.
    @concurrent
    public static func indexes(_ mount: String) async -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/mdutil")
        process.arguments = ["-s", mount]
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return true }
        let text = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        return text.contains("Indexing enabled")
    }

    /// The places that fit the query. Blocks its thread until Spotlight has an answer.
    static func find(_ query: String, in folder: String?) -> [String]? {
        guard let search = MDQueryCreate(kCFAllocatorDefault, query as CFString, nil, nil) else { return nil }
        let scope: [Any] = [folder ?? kMDQueryScopeComputer as String]
        MDQuerySetSearchScope(search, scope as CFArray, 0)
        guard MDQueryExecute(search, CFOptionFlags(kMDQuerySynchronous.rawValue)) else { return nil }
        return (0..<MDQueryGetResultCount(search)).compactMap { index in
            guard let raw = MDQueryGetResultAtIndex(search, index) else { return nil }
            let item = Unmanaged<MDItem>.fromOpaque(raw).takeUnretainedValue()
            return MDItemCopyAttribute(item, kMDItemPath) as? String
        }
    }

    /// What Spotlight knows of a file, by its own names. It answers from its index and opens no file.
    public static func metadata(_ path: String) -> [(name: String, label: String, value: Any)] {
        guard let item = MDItemCreate(kCFAllocatorDefault, path as CFString), let names = MDItemCopyAttributeNames(item) as? [String]
        else { return [] }
        return names.sorted().compactMap { name in
            guard let value = MDItemCopyAttribute(item, name as CFString) else { return nil }
            return (name, label(name), value)
        }
    }

    /// The name of a value as macOS says it.
    public static func label(_ name: String) -> String {
        (MDSchemaCopyDisplayNameForAttribute(name as CFString) as String?) ?? name
    }

    /// The same without blocking the caller. The thread ends by itself when nobody waits any more.
    public static func search(_ query: String, in folder: String?) async -> [String]? {
        await withCheckedContinuation { continuation in
            Thread.detachNewThread { continuation.resume(returning: find(query, in: folder)) }
        }
    }
}
