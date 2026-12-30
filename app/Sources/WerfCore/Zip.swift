import Foundation
import Synchronization

// Zip files (US-37, US-38, ARCHITECTURE 6.8). What a zip says about itself is not trusted: the
// rules for names, links, sizes and protected items are all here, before any package is asked.

/// One item as the directory of a zip lists it.
public struct ZipItem: Equatable, Sendable {
    /// Its place in the directory of the zip. Two items can have one name, but never one number.
    public var number: Int
    /// The whole name in the zip, with `/` between the folders, exactly as it stands there.
    public var name: String
    public var kind: ItemKind
    /// The size that the zip names. Unpacking stops there.
    public var size: Int64
    public var modified: Date?
    /// The rights, when the zip was made on a system that has them.
    public var rights: Int?
    /// Where a link leads.
    public var link: String?

    public init(
        number: Int, name: String, kind: ItemKind, size: Int64 = 0, modified: Date? = nil, rights: Int? = nil, link: String? = nil
    ) {
        self.number = number
        self.name = name
        self.kind = kind
        self.size = size
        self.modified = modified
        self.rights = rights
        self.link = link
    }
}

/// Reads the directory at the end of a zip. The package that unpacks leaves out protected items
/// without a word and ends its list at a broken one, so Werf reads the directory itself.
public enum ZipDirectory {
    /// The most items that Werf opens, from the setting (S24, F5).
    public static let mostItems = Mutex(50_000)

    /// `read` gives bytes of the file from a place on, fewer at its end. `most` is for a test, which must not
    /// change the setting for the tests next to it.
    public static func items(size: Int64, zone: TimeZone, most: Int? = nil, read: (Int64, Int) throws -> Data) throws -> [ZipItem] {
        let end = try End(size: size, read)
        guard end.start >= 0, end.length >= 0, end.length <= size, end.start <= size - end.length,
            // An entry has 46 bytes at least, so a number that cannot be true is seen before the list is made.
            end.count <= end.length / 46
        else { throw WerfError(.zipDamaged) }
        // Before anything is read: a small zip can name millions of empty items (F5).
        guard end.count <= most ?? mostItems.withLock({ $0 }) else { throw WerfError(.zipTooMany) }
        let bytes = try read(end.start, Int(end.length))
        guard bytes.count == Int(end.length) else { throw WerfError(.zipDamaged) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        var items: [ZipItem] = []
        items.reserveCapacity(Int(end.count))
        var isProtected = false
        try bytes.withUnsafeBytes { raw in
            let reader = Reader(raw)
            var place = 0
            for number in 0..<Int(end.count) {
                guard place + 46 <= raw.count, reader.long(place) == 0x0201_4B50 else { throw WerfError(.zipDamaged) }
                let (nameLength, extraLength, commentLength) = (reader.short(place + 28), reader.short(place + 30), reader.short(place + 32))
                let next = place + 46 + nameLength + extraLength + commentLength
                guard next <= raw.count else { throw WerfError(.zipDamaged) }
                let flags = reader.short(place + 8)
                // Bit 0: the contents are protected. Bit 13: the directory itself is.
                if flags & 1 != 0 || flags & 0x2000 != 0 { isProtected = true }
                let name = Self.name(Data(raw[(place + 46)..<(place + 46 + nameLength)]), isUTF8: flags & 0x800 != 0)
                var size = Int64(reader.long(place + 24))
                if size == 0xFFFF_FFFF {
                    size = reader.largeSize(from: place + 46 + nameLength, to: place + 46 + nameLength + extraLength) ?? size
                }
                guard size >= 0 else { throw WerfError(.zipDamaged) }
                let attributes = reader.long(place + 38)
                // Only these systems keep the rights in the upper half.
                let mode = [3, 19].contains(Int(raw[place + 5])) ? Int(attributes >> 16) : 0
                let isFolder = name.hasSuffix("/") || mode & 0o170000 == 0o040000 || mode == 0 && attributes & 0x10 != 0
                items.append(
                    ZipItem(
                        number: number, name: name, kind: isFolder ? .folder : mode & 0o170000 == 0o120000 ? .link : .file,
                        size: isFolder ? 0 : size,
                        modified: date(reader.short(place + 14), reader.short(place + 12), calendar),
                        rights: mode & 0o777 == 0 ? nil : mode & 0o777))
                place = next
            }
        }
        if isProtected { throw WerfError(.zipProtected) }
        return items
    }

    /// The record at the end that says where the directory is, also in its form for large files.
    private struct End {
        var count: Int64
        var length: Int64
        var start: Int64

        init(size: Int64, _ read: (Int64, Int) throws -> Data) throws {
            // The record has 22 bytes and a comment of at most 65,535.
            let tail = min(size, 22 + 65_535)
            guard tail >= 22 else { throw WerfError(.zipDamaged) }
            let bytes = try read(size - tail, Int(tail))
            guard bytes.count == Int(tail) else { throw WerfError(.zipDamaged) }
            let found = bytes.withUnsafeBytes { raw -> (Int, Int64, Int64, Int64)? in
                let reader = Reader(raw)
                var place = raw.count - 22
                while place >= 0 {
                    if reader.long(place) == 0x0605_4B50, place + 22 + reader.short(place + 20) <= raw.count {
                        return (place, Int64(reader.short(place + 10)), Int64(reader.long(place + 12)), Int64(reader.long(place + 16)))
                    }
                    place -= 1
                }
                return nil
            }
            guard let found else { throw WerfError(.zipDamaged) }
            (count, length, start) = (found.1, found.2, found.3)
            guard count == 0xFFFF || length == 0xFFFF_FFFF || start == 0xFFFF_FFFF else { return }
            // A large zip: the record before it names the place of a longer one.
            let locator = size - tail + Int64(found.0) - 20
            guard locator >= 0 else { return }
            let pointer = try read(locator, 20)
            guard pointer.count == 20, pointer.withUnsafeBytes({ Reader($0).long(0) }) == 0x0706_4B50 else { return }
            let place = pointer.withUnsafeBytes { Reader($0).huge(8) }
            guard place >= 0, place <= size - 56 else { throw WerfError(.zipDamaged) }
            let record = try read(place, 56)
            guard record.count == 56 else { throw WerfError(.zipDamaged) }
            try record.withUnsafeBytes { raw in
                let reader = Reader(raw)
                guard reader.long(0) == 0x0606_4B50 else { throw WerfError(.zipDamaged) }
                (count, length, start) = (reader.huge(32), reader.huge(40), reader.huge(48))
            }
            guard count >= 0 else { throw WerfError(.zipDamaged) }
        }
    }

    // MARK: The exact date of an item

    /// A new zip gets names with room behind them, and `writeDates` puts the date there. The package that
    /// packs has no way to add a field of its own.
    public static let roomForDate = String(repeating: "_", count: 12)

    /// Gives each item its moment besides the time on the clock, in the field that the tools of macOS use.
    /// `ditto` reads a time on the clock as if there were no summer time, so without the field a date of the summer
    /// is one hour wrong in the winter (US-38/AC3). Each name in the zip must end with `roomForDate`.
    public static func writeDates(
        _ dates: [Date], size: Int64, read: (Int64, Int) throws -> Data, write: (Int64, Data) throws -> Void
    ) throws {
        let end = try End(size: size, read)
        guard end.count == dates.count, end.start >= 0, end.length >= 0, end.length <= size, end.start <= size - end.length
        else { throw WerfError(.zipDamaged) }
        var list = try read(end.start, Int(end.length))
        guard list.count == Int(end.length) else { throw WerfError(.zipDamaged) }
        let room = roomForDate.utf8.count
        /// The field takes the last bytes of the name: the name gets shorter and the extra part longer.
        func field(_ date: Date) -> Data {
            // The field ends in 2038. A date that does not fit leaves the time on the clock, and a field that says nothing.
            let seconds = Int32(exactly: date.timeIntervalSince1970.rounded(.down)).flatMap { $0 >= 0 ? $0 : nil }
            let time = Self.bytes(seconds ?? 0, 4)
            return Self.bytes(seconds == nil ? 0xD935 : 0x5855, 2) + Self.bytes(8, 2) + time + time
        }
        func lengths(_ name: Int, _ extra: Int) -> Data { Self.bytes(name - room, 2) + Self.bytes(extra + room, 2) }
        var place = 0
        for date in dates {
            let (name, extra, comment, start) = try list.withUnsafeBytes { raw in
                let reader = Reader(raw)
                guard place + 46 <= raw.count, reader.long(place) == 0x0201_4B50 else { throw WerfError(.zipDamaged) }
                let (name, extra) = (reader.short(place + 28), reader.short(place + 30))
                guard name > room, extra + room <= 0xFFFF, place + 46 + name + extra <= raw.count else { throw WerfError(.zipDamaged) }
                return (name, extra, reader.short(place + 32), reader.start(place, extra: place + 46 + name, to: place + 46 + name + extra))
            }
            guard let start, start >= 0, start <= size - 30 else { throw WerfError(.zipDamaged) }
            let head = try read(start, 30)
            let isSame = head.count == 30 && head.withUnsafeBytes { Reader($0).long(0) == 0x0403_4B50 && Reader($0).short(26) == name }
            guard isSame else { throw WerfError(.zipDamaged) }
            let field = field(date)
            try write(start + 30 + Int64(name - room), field)
            try write(start + 26, lengths(name, head.withUnsafeBytes { Reader($0).short(28) }))
            list.replaceSubrange((place + 28)..<(place + 32), with: lengths(name, extra))
            list.replaceSubrange((place + 46 + name - room)..<(place + 46 + name), with: field)
            place += 46 + name + extra + comment
        }
        try write(end.start, list)
    }

    private static func bytes(_ value: some BinaryInteger, _ count: Int) -> Data {
        Data((0..<count).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) })
    }

    /// Numbers of a zip, the lowest byte first.
    private struct Reader {
        let raw: UnsafeRawBufferPointer
        init(_ raw: UnsafeRawBufferPointer) { self.raw = raw }
        func short(_ place: Int) -> Int { Int(UInt16(littleEndian: raw.loadUnaligned(fromByteOffset: place, as: UInt16.self))) }
        func long(_ place: Int) -> UInt32 { UInt32(littleEndian: raw.loadUnaligned(fromByteOffset: place, as: UInt32.self)) }
        func huge(_ place: Int) -> Int64 {
            Int64(bitPattern: UInt64(littleEndian: raw.loadUnaligned(fromByteOffset: place, as: UInt64.self)))
        }

        /// Where an item starts. Behind 4 GB the place is in the extra field with number 1, after the sizes
        /// that did not fit either.
        func start(_ entry: Int, extra start: Int, to end: Int) -> Int64? {
            let short32 = long(entry + 42)
            guard short32 == 0xFFFF_FFFF else { return Int64(short32) }
            let before = [24, 20].count { long(entry + $0) == 0xFFFF_FFFF } * 8
            var place = start
            while place + 4 <= end {
                let length = short(place + 2)
                if short(place) == 1 { return length >= before + 8 && place + 4 + before + 8 <= end ? huge(place + 4 + before) : nil }
                place += 4 + length
            }
            return nil
        }

        /// The size of an item above 4 GB stands first in the extra field with number 1.
        func largeSize(from start: Int, to end: Int) -> Int64? {
            var place = start
            while place + 4 <= end {
                let length = short(place + 2)
                if short(place) == 1 { return length >= 8 && place + 12 <= end ? huge(place + 4) : nil }
                place += 4 + length
            }
            return nil
        }
    }

    /// An old zip has its names in code page 437. Many programs, also those of macOS, write UTF-8
    /// without saying so; a name in the old code is almost never valid UTF-8 by chance.
    private static func name(_ bytes: Data, isUTF8: Bool) -> String {
        if let text = String(data: bytes, encoding: .utf8) { return text }
        if isUTF8 { return String(decoding: bytes, as: UTF8.self) }
        return String(String.UnicodeScalarView(bytes.map { $0 < 0x80 ? Unicode.Scalar($0) : oldCode[Int($0) - 0x80] }))
    }

    /// The upper half of code page 437.
    private static let oldCode = Array(
        ("ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜ¢£¥₧ƒáíóúñÑªº¿⌐¬½¼¡«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀"
            + "αßΓπΣσµτΦΘΩδ∞φε∩≡±≥≤⌠⌡÷≈°∙·√ⁿ²■\u{A0}").unicodeScalars)

    /// A zip holds the time on the clock of the Mac that made it, in steps of 2 seconds.
    private static func date(_ day: Int, _ time: Int, _ calendar: Calendar) -> Date? {
        let parts = DateComponents(
            year: 1980 + (day >> 9), month: (day >> 5) & 15, day: day & 31, hour: time >> 11, minute: (time >> 5) & 63,
            second: (time & 31) * 2)
        guard (1...12).contains(parts.month!), (1...31).contains(parts.day!), parts.hour! < 24, parts.minute! < 60 else { return nil }
        return calendar.date(from: parts)
    }

    /// The moment that a package which knows only UTC must be given, so that the zip holds the
    /// time on the clock of this Mac.
    public static func clockTime(_ date: Date, zone: TimeZone) -> Date {
        date.addingTimeInterval(Double(zone.secondsFromGMT(for: date)))
    }
}

/// A zip as a folder with folders in it, without what macOS adds for itself and without names that
/// lead out of it.
public struct ZipTree: Equatable, Sendable {
    public struct Node: Equatable, Sendable {
        /// The name that is shown and that arrives. A second item with one name has a number.
        public var name: String
        public var kind: ItemKind
        /// Nothing for a folder that the zip only names inside the path of another item.
        public var item: ZipItem?
        public fileprivate(set) var children: [Int] = []
    }

    /// The first one is the zip itself.
    public private(set) var nodes = [Node(name: "", kind: .folder)]
    /// The names that point out of the zip, or that no item can have.
    public private(set) var refused: [String] = []
    /// The children of each node by name, so that finding one does not go through a long list (F5).
    private var named: [[String: Int]] = [[:]]

    /// Deeper than this no folder of a Mac can go.
    private static let deepest = 200

    public init(_ items: [ZipItem]) {
        /// The folders by the key of their name, and all names that are taken, both per folder.
        var folders: [[String: Int]] = [[:]]
        var taken: [Set<String>] = [[]]
        /// The last number that a name was given, per folder.
        var numbered: [[String: Int]] = [[:]]

        func add(_ name: String, _ kind: ItemKind, _ item: ZipItem?, to parent: Int) -> Int {
            var free = name
            let key = name.lowercased()
            var count = 0
            // Capitals make no other name on most disks of a Mac.
            while !taken[parent].insert(free.lowercased()).inserted {
                // On from the last number, for a zip can have thousands of items with one name.
                count = max(count, numbered[parent][key] ?? 0) + 1
                numbered[parent][key] = count
                free = ItemName.variant(of: name, count, style: .number, isFolder: kind == .folder)
            }
            nodes.append(Node(name: free, kind: kind, item: item))
            nodes[parent].children.append(nodes.count - 1)
            folders.append([:])
            taken.append([])
            numbered.append([:])
            if kind == .folder { folders[parent][key] = nodes.count - 1 }
            return nodes.count - 1
        }

        for item in items {
            guard let parts = Self.parts(item.name) else {
                refused.append(item.name)
                continue
            }
            guard let last = parts.last, parts.first != "__MACOSX", !parts.contains(where: { $0.hasPrefix("._") }) else { continue }
            var place = 0
            for part in parts.dropLast() { place = folders[place][part.lowercased()] ?? add(part, .folder, nil, to: place) }
            if item.kind == .folder, let known = folders[place][last.lowercased()] {
                nodes[known].item = nodes[known].item ?? item
            } else {
                _ = add(last, item.kind, item, to: place)
            }
        }
        named = nodes.map { node in Dictionary(node.children.map { (nodes[$0].name, $0) }, uniquingKeysWith: { first, _ in first }) }
    }

    /// The folders and the name of an item, or nothing when it would land outside.
    static func parts(_ name: String) -> [String]? {
        guard name.utf8.first != UInt8(ascii: "/") else { return nil }
        var parts: [String] = []
        for part in name.utf8.split(separator: UInt8(ascii: "/")) {
            let part = String(Substring(part))
            if part == "." { continue }
            guard (try? ItemName.validate(part)) != nil else { return nil }
            parts.append(part)
        }
        return parts.count <= deepest ? parts : nil
    }

    /// The item at a place in the zip, by the names that are shown.
    public func node(at parts: [String]) -> Int? {
        var place = 0
        for part in parts {
            guard let next = named[place][part] else { return nil }
            place = next
        }
        return place
    }

    /// The length of everything at a place, as the zip names it.
    public func size(of node: Int) -> Int64 {
        var total: Int64 = 0
        var open = [node]
        while let next = open.popLast() {
            let (sum, isTooLarge) = total.addingReportingOverflow(nodes[next].item?.size ?? 0)
            total = isTooLarge ? .max : sum
            open += nodes[next].children
        }
        return total
    }

    /// The names of the links at or below a place that lead out of the folder that they would arrive in.
    func linksOutside(_ node: Int) -> [String] {
        var names: [String] = []
        var open = [(node: node, depth: node == 0 ? -1 : 0)]
        while let next = open.popLast() {
            let one = nodes[next.node]
            if one.kind == .link, let item = one.item, !Self.staysInside(item.link, depth: next.depth) { names.append(item.name) }
            for child in one.children.reversed() { open.append((child, next.depth + 1)) }
        }
        return names
    }

    /// Whether a link at a place stays inside the folder that it arrives in. `depth` is how many
    /// folders stand between them. A step up is only allowed at the start of the target: behind a
    /// name it could go up from wherever another link leads.
    static func staysInside(_ link: String?, depth: Int) -> Bool {
        guard let link, !link.isEmpty, link.utf8.first != UInt8(ascii: "/"), !link.utf8.contains(0) else { return false }
        let parts = link.utf8.split(separator: UInt8(ascii: "/")).map { String(Substring($0)) }.filter { $0 != "." }
        let up = parts.prefix { $0 == ".." }.count
        return up <= depth && !parts.dropFirst(up).contains("..")
    }
}

/// One item that goes into a zip, with the name that it has there.
public struct ZipSource: Equatable, Sendable {
    public var item: Item
    public var name: String

    public init(_ item: Item, name: String) {
        self.item = item
        self.name = name
    }
}

extension FileSystem {
    /// Everything that a zip of these items holds, each folder before what is in it. Links stay
    /// links. What macOS keeps for itself stays out, and doubles get a number.
    func zipSources(_ items: [Item]) throws -> [ZipSource] {
        var sources: [ZipSource] = []
        func add(_ item: Item, _ name: String) throws {
            sources.append(ZipSource(item, name: name))
            guard item.kind == .folder else { return }
            for child in try list(item.path) where child.path.name != ".DS_Store" {
                try add(child, "\(name)/\(child.path.name)")
            }
        }
        var taken = Set<String>()
        let wanted = items.filter { $0.path.name != ".DS_Store" }
        for item in wanted.isEmpty ? items : wanted {
            var name = item.path.name
            var count = 0
            while !taken.insert(name.lowercased()).inserted {
                count += 1
                name = ItemName.variant(of: item.path.name, count, style: .number, isFolder: item.kind == .folder)
            }
            try add(item, name)
        }
        return sources
    }
}
