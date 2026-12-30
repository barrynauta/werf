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

    /// The same without blocking the caller. The thread ends by itself when nobody waits any more.
    public static func search(_ query: String, in folder: String?) async -> [String]? {
        await withCheckedContinuation { continuation in
            Thread.detachNewThread { continuation.resume(returning: find(query, in: folder)) }
        }
    }
}
