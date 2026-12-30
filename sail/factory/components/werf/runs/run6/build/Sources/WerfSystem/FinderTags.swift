import Foundation
import WerfCore

/// The Finder tags on a file, as macOS keeps them (US-31).
public enum FinderTags {
    static let attribute = "com.apple.metadata:_kMDItemUserTags"
    static let mostBytes = 65_536

    /// The tags of one item. It asks the disk for the attribute alone, for a folder can have 10,000 items.
    public static func read(_ path: String) -> [FileTag] {
        withUnsafeTemporaryAllocation(byteCount: 4096, alignment: 16) { buffer in
            let count = getxattr(path, attribute, buffer.baseAddress, buffer.count, 0, XATTR_NOFOLLOW)
            if count > 0 { return decode(Data(bytes: buffer.baseAddress!, count: count)) }
            guard count < 0, errno == ERANGE else { return [] }
            let size = getxattr(path, attribute, nil, 0, 0, XATTR_NOFOLLOW)
            // Real tags fit in a few kB; a larger attribute is not read at all (F7).
            guard size > 0, size <= mostBytes else { return [] }
            var large = Data(count: size)
            let read = large.withUnsafeMutableBytes { getxattr(path, attribute, $0.baseAddress, size, 0, XATTR_NOFOLLOW) }
            return read > 0 ? decode(large.prefix(read)) : []
        }
    }

    /// The tags of many items at once.
    static func read(_ paths: [String]) -> [[FileTag]] {
        let size = 256
        let result = Results(count: paths.count)
        DispatchQueue.concurrentPerform(iterations: (paths.count + size - 1) / size) { part in
            let range = part * size..<min((part + 1) * size, paths.count)
            result.set(range.compactMap { index in
                let tags = read(paths[index])
                return tags.isEmpty ? nil : (index, tags)
            })
        }
        return result.values
    }

    private final class Results: @unchecked Sendable {
        private let lock = NSLock()
        private(set) var values: [[FileTag]]
        init(count: Int) { values = Array(repeating: [], count: count) }
        func set(_ found: [(Int, [FileTag])]) {
            guard !found.isEmpty else { return }
            lock.withLock { for (index, tags) in found { values[index] = tags } }
        }
    }

    private static func decode(_ data: Data) -> [FileTag] {
        ((try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String] ?? [])
            .map(FileTag.init(stored:)).filter { !$0.name.isEmpty }
    }

    /// macOS writes the names, for it also keeps the older colour mark of Finder in step. It gives them the
    /// colours that it knows itself, so tags with another colour are written once more, as they were.
    static func write(_ tags: [FileTag], _ path: String) throws(CocoaError) {
        do {
            try (URL(fileURLWithPath: path) as NSURL).setResourceValue(tags.map(\.name), forKey: .tagNamesKey)
            guard read(path) != tags else { return }
            let data = try PropertyListSerialization.data(fromPropertyList: tags.map(\.stored), format: .binary, options: 0)
            _ = data.withUnsafeBytes { setxattr(path, attribute, $0.baseAddress, data.count, 0, XATTR_NOFOLLOW) }
        } catch { throw error as? CocoaError ?? CocoaError(.fileWriteUnknown) }
    }
}
