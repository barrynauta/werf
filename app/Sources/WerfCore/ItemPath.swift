/// The place of an item, relative to the root of a `FileSystem`, with `/` between the parts.
///
/// A path can never leave the root: an absolute path and `..` are refused when it is made.
/// The parts are split on bytes, because a combining character after a slash would hide the slash
/// from Swift's own `Character`.
public struct ItemPath: Hashable, Sendable {
    public let parts: [String]

    public static let root = ItemPath(parts: [])

    private init(parts: [String]) { self.parts = parts }

    public init(_ text: String) throws(WerfError) {
        if text.utf8.first == UInt8(ascii: "/") {
            throw WerfError(.noAccess, detail: .outsideRoot)
        }
        var parts: [String] = []
        for part in text.utf8.split(separator: UInt8(ascii: "/")) {
            let name = String(Substring(part))
            if name == "." { continue }
            if name == ".." { throw WerfError(.noAccess, detail: .outsideRoot) }
            if name.utf8.contains(0) { throw WerfError(.nameInvalid) }
            parts.append(name)
        }
        self.parts = parts
    }

    public var isRoot: Bool { parts.isEmpty }
    public var name: String { parts.last ?? "." }
    public var parent: ItemPath { ItemPath(parts: Array(parts.dropLast())) }
    /// The text as it is written in plans, journals and output.
    public var text: String { isRoot ? "." : parts.joined(separator: "/") }

    /// The place of an item with this name in this folder. The name must be a valid one.
    public func appending(_ name: String) -> ItemPath { ItemPath(parts: parts + [name]) }
    public func appending(parts more: [String]) -> ItemPath { ItemPath(parts: parts + more) }
    public func sibling(_ name: String) -> ItemPath { parent.appending(name) }

    /// Whether this place lies below `folder`. A folder does not lie inside itself.
    public func isInside(_ folder: ItemPath) -> Bool {
        parts.count > folder.parts.count && parts.starts(with: folder.parts)
    }

    public func isSameOrInside(_ folder: ItemPath) -> Bool { self == folder || isInside(folder) }
}

extension ItemPath: Codable {
    public init(from decoder: any Decoder) throws {
        try self.init(decoder.singleValueContainer().decode(String.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }
}

/// The rules for a name that a user types, and for a name that Werf makes up.
public enum ItemName {
    static let longest = 255

    /// Throws `nameInvalid` for a name that no item can have.
    public static func validate(_ name: String) throws(WerfError) {
        let bytes = name.utf8
        if bytes.isEmpty || name == "." || name == ".." || bytes.count > longest
            || bytes.contains(UInt8(ascii: "/")) || bytes.contains(0)
        {
            throw WerfError(.nameInvalid)
        }
    }

    /// The name for an item from another application: only the last part of what it gave, without
    /// characters that cannot be seen (6.12).
    public static func fromOutside(_ text: String) -> String {
        let last = text.utf8.split(separator: UInt8(ascii: "/")).last.map { String(Substring($0)) } ?? ""
        var name = String(String.UnicodeScalarView(last.unicodeScalars.filter { !isUnseen($0) }))
        while name.utf8.count > longest { name.removeLast() }
        return (try? validate(name)) == nil ? "file" : name
    }

    /// Control and direction characters, which a name can hide behind (NAT-18).
    static func isUnseen(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.properties.generalCategory {
        case .control, .format, .lineSeparator, .paragraphSeparator: true
        default: false
        }
    }

    /// What is shown as its code: the characters above, and blanks that look like nothing or like a space
    /// without being one (F6). The ordinary space stays as it is.
    static func isShownAsCode(_ scalar: Unicode.Scalar) -> Bool {
        if isUnseen(scalar) { return true }
        if scalar == " " { return false }
        return [0x2800, 0x3164, 0x115F, 0x1160, 0xFFA0].contains(scalar.value) || scalar.properties.generalCategory == .spaceSeparator
    }

    /// The name as a person may see it: a character that is not seen shows its code.
    public static func visible(_ name: String) -> String {
        guard name.unicodeScalars.contains(where: isShownAsCode) else { return name }
        return name.unicodeScalars.map { isShownAsCode($0) ? "[U+\(String($0.value, radix: 16, uppercase: true))]" : String($0) }
            .joined()
    }

    public enum Style: Sendable { case copy, number }

    /// The n-th other name: "a copy.txt", "a copy 2.txt" for a copy; "New folder 2" for a new item.
    public static func variant(of name: String, _ count: Int, style: Style, isFolder: Bool) -> String {
        var stem = name
        var ending = ""
        if !isFolder, let dot = name.lastIndex(of: "."), dot != name.startIndex {
            stem = String(name[..<dot])
            ending = String(name[dot...])
        }
        let addition =
            switch style {
            case .copy: count == 1 ? " copy" : " copy \(count)"
            case .number: " \(count + 1)"
            }
        while (stem + addition + ending).utf8.count > longest, !stem.isEmpty { stem.removeLast() }
        return stem + addition + ending
    }
}
