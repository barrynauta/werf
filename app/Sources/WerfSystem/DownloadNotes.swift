import Foundation
import Synchronization
import WerfCore

/// What macOS noted on a file about its download. Only that note is read, never the file, and nothing connects.
enum DownloadNotes {
    static let attribute = "com.apple.metadata:kMDItemWhereFroms"
    private static let mostBytes = 65_536

    static func read(_ path: String) -> [String] {
        let size = getxattr(path, attribute, nil, 0, 0, XATTR_NOFOLLOW)
        // Most files have none, and a larger one than this is no note of macOS.
        guard size > 0, size <= mostBytes else { return [] }
        var data = Data(count: size)
        let read = data.withUnsafeMutableBytes { getxattr(path, attribute, $0.baseAddress, size, 0, XATTR_NOFOLLOW) }
        guard read > 0 else { return [] }
        return (try? PropertyListSerialization.propertyList(from: data.prefix(read), format: nil)) as? [String] ?? []
    }

    /// The sites of many files at once, by their place in the list.
    static func sites(_ paths: [String]) -> [Int: String] {
        let size = 256
        let found = Mutex<[Int: String]>([:])
        DispatchQueue.concurrentPerform(iterations: (paths.count + size - 1) / size) { part in
            for index in part * size..<min((part + 1) * size, paths.count) {
                if let site = DownloadSite.name(read(paths[index])) { found.withLock { $0[index] = site } }
            }
        }
        return found.withLock { $0 }
    }
}
