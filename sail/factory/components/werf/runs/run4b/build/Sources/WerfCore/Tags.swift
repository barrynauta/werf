import Foundation

// Finder tags (US-31): names with a colour, kept on the file itself by macOS.

/// One tag of a file, or of Finder's list.
public struct FileTag: Hashable, Codable, Sendable {
    public var name: String
    /// Finder's number: 0 none, 1 grey, 2 green, 3 purple, 4 blue, 5 yellow, 6 red, 7 orange.
    public var color: Int

    public init(_ name: String, color: Int = 0) {
        self.name = name
        self.color = (0...7).contains(color) ? color : 0
    }

    /// The form in which macOS keeps it on a file: the name, a line break, the colour.
    public init(stored text: String) {
        let parts = text.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
        self.init(String(parts.first ?? ""), color: parts.count == 2 ? Int(parts[1]) ?? 0 : 0)
    }

    public var stored: String { "\(name)\n\(color)" }

    /// Two names are one tag when only their capitals differ, as in Finder.
    public func isSame(as other: String) -> Bool { name.lowercased() == other.lowercased() }

    /// The seven of macOS, for when Finder's own list cannot be read.
    public static let ofMacOS = [
        FileTag("Red", color: 6), FileTag("Orange", color: 7), FileTag("Yellow", color: 5), FileTag("Green", color: 2),
        FileTag("Blue", color: 4), FileTag("Purple", color: 3), FileTag("Grey", color: 1),
    ]

    /// Finder's list with the tags of the items after it, each name once.
    public static func known(_ list: [FileTag], seen: some Sequence<FileTag>) -> [FileTag] {
        var names = Set(list.map { $0.name.lowercased() })
        var extra: [FileTag] = []
        for tag in seen where names.insert(tag.name.lowercased()).inserted { extra.append(tag) }
        return list + extra.sorted { TextKey.plain($0.name) < TextKey.plain($1.name) }
    }

    /// Each name once, in the order that they have.
    public static func known(_ list: [FileTag], unsorted: [FileTag]) -> [FileTag] {
        var names = Set(list.map { $0.name.lowercased() })
        return list + unsorted.filter { names.insert($0.name.lowercased()).inserted }
    }

    /// A name that a person typed; nothing when it cannot be a tag.
    public static func typed(_ text: String, known: [FileTag]) -> FileTag? {
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= 100, !name.contains(where: \.isNewline) else { return nil }
        return known.first { $0.isSame(as: name) } ?? FileTag(name)
    }

    /// Whether all, some or none of the items have a tag.
    public enum Share: Equatable, Sendable { case none, some, all }

    public static func share(of name: String, in items: [[FileTag]]) -> Share {
        let count = items.count { $0.contains { $0.isSame(as: name) } }
        return count == 0 ? .none : count == items.count ? .all : .some
    }
}

/// What the user does with one tag on the selected items.
public struct TagChange: Hashable, Codable, Sendable {
    public var tag: FileTag
    public var isSet: Bool

    public init(_ tag: FileTag, isSet: Bool) {
        self.tag = tag
        self.isSet = isSet
    }

    /// The tags of an item after the change; the others stay as they are.
    public func applied(to tags: [FileTag]) -> [FileTag] {
        guard isSet else { return tags.filter { !$0.isSame(as: tag.name) } }
        return tags.contains { $0.isSame(as: tag.name) } ? tags : tags + [tag]
    }
}
