import Foundation

// What a plugin says about itself (5.10). Everything here is read from a file that anybody can have
// written, so what does not fit is refused and nothing is guessed.

public enum PluginKind: String, CaseIterable, Codable, Sendable { case action, column, preview, source }

/// Why a plugin cannot be used at all.
public enum PluginBroken: String, Codable, Error, Sendable {
    case noManifest, badManifest, noProgram, badKind, sameId, newer, badWrites
}

public enum PluginLevel: String, Codable, Sendable { case contained, open }

/// The name of a part: `<id>.<name>` with its kind, as in the ids of 5.9 and the tools of 5.10.
public struct PluginPart: Hashable, Codable, Sendable {
    public var plugin: String
    public var kind: PluginKind
    public var name: String

    public init(_ plugin: String, _ kind: PluginKind, _ name: String) { (self.plugin, self.kind, self.name) = (plugin, kind, name) }

    public var tool: String { "werf.\(kind.rawValue).\(name)" }
    /// The same part in a setting, a file or an accessibility id.
    public var key: String { "plugin:\(plugin).\(name)" }

    /// An id never has a dot, so the first one ends it.
    public init?(key: String, _ kind: PluginKind) {
        guard key.hasPrefix("plugin:"), let dot = key.firstIndex(of: ".") else { return nil }
        let id = String(key[key.index(key.startIndex, offsetBy: 7)..<dot])
        let name = String(key[key.index(after: dot)...])
        guard PluginManifest.isID(id), !name.isEmpty else { return nil }
        self.init(id, kind, name)
    }

    public init?(plugin: String, tool: String) {
        let parts = tool.split(separator: ".", maxSplits: 2, omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 3, parts[0] == "werf", let kind = PluginKind(rawValue: parts[1]), !parts[2].isEmpty else { return nil }
        self.init(plugin, kind, parts[2])
    }
}

public struct PluginManifest: Equatable, Sendable {
    public struct Runtime: Equatable, Sendable {
        public var program: String
        public var folder: String
    }
    public enum Answer: String, Codable, Sendable { case plan, files, text }
    public enum ValueType: String, Codable, Sendable { case text, number, date, bool }

    /// One thing that the plugin adds.
    public struct Entry: Equatable, Sendable {
        public var kind: PluginKind
        public var name: String
        /// Of a preview this is empty.
        public var title = ""
        public var types: [String] = []
        /// The folder of the other pane is sent along.
        public var target = false
        /// The label of one line of text.
        public var asks: String?
        public var answers: Set<Answer> = []
        public var value = ValueType.text

        public func takes(_ name: String, _ kind: ItemKind) -> Bool {
            if types == ["*"] { return true }
            if kind == .folder { return types.contains("folder") }
            let name = name.lowercased()
            return types.contains { $0 != "folder" && name.hasSuffix(".\($0)") && name.utf8.count > $0.utf8.count + 1 }
        }
    }

    public static let format = "werf.plugin"
    public static let version = 1
    /// Larger files than this are no manifest.
    public static let largest = 1_000_000

    public var id: String
    public var name: String
    public var pluginVersion: String
    /// Relative to the folder of the plugin.
    public var program: String
    public var arguments: [String]
    public var runtime: Runtime?
    public var level: PluginLevel
    /// What the file says; `readsContents` is what it means.
    public var contents: Bool
    public var writes: [String]
    public var about: String
    public var kinds: [Entry]

    /// An open plugin reads as the user does, so `contents` says nothing there.
    public var readsContents: Bool { level == .contained && contents }

    public static func isID(_ text: String) -> Bool {
        (1...40).contains(text.utf8.count) && text.utf8.allSatisfy { (97...122).contains($0) || (48...57).contains($0) || $0 == 45 }
    }

    public func entry(_ kind: PluginKind, _ name: String) -> Entry? { kinds.first { $0.kind == kind && $0.name == name } }
    public func parts(_ kind: PluginKind) -> [(part: PluginPart, entry: Entry)] {
        kinds.filter { $0.kind == kind }.map { (PluginPart(id, kind, $0.name), $0) }
    }

    // MARK: Reading

    public init(_ data: Data) throws(PluginBroken) {
        guard data.count <= Self.largest, case .object(let fields)? = try? WerfJSON.decode(JSONValue.self, from: data),
            fields["format"]?.text == Self.format, let version = fields["version"]?.int, version >= 1
        else { throw .badManifest }
        // A newer form can hold anything, so nothing else of it is looked at.
        guard version <= Self.version else { throw .newer }
        func isEmpty(_ name: String) -> Bool { fields[name] == nil || fields[name] == .null }
        func text(_ name: String, _ most: Int, least: Int = 1) throws(PluginBroken) -> String {
            guard let text = fields[name]?.text, (least...most).contains(text.unicodeScalars.count) else { throw .badManifest }
            return text
        }
        func texts(_ name: String) throws(PluginBroken) -> [String] {
            if isEmpty(name) { return [] }
            guard let list = fields[name]?.list else { throw .badManifest }
            let texts = list.compactMap(\.text)
            guard texts.count == list.count, texts.allSatisfy({ !$0.utf8.contains(0) }) else { throw .badManifest }
            return texts
        }
        func flag(_ name: String) throws(PluginBroken) -> Bool {
            if isEmpty(name) { return false }
            guard let flag = fields[name]?.bool else { throw .badManifest }
            return flag
        }
        id = try text("id", 40)
        guard Self.isID(id) else { throw .badManifest }
        name = try text("name", 60)
        pluginVersion = try text("pluginVersion", 20)
        about = isEmpty("about") ? "" : try text("about", 300, least: 0)
        program = try text("program", 1000)
        guard !program.hasPrefix("/"), (try? ItemPath(program))?.isRoot == false else { throw .badManifest }
        arguments = try texts("arguments")
        level = .contained
        if !isEmpty("level") {
            guard let level = fields["level"]?.text.flatMap(PluginLevel.init) else { throw .badManifest }
            self.level = level
        }
        contents = try flag("contents")
        writes = try texts("writes")
        if !isEmpty("runtime") {
            guard case .object(let given)? = fields["runtime"], let program = given["program"]?.text, let folder = given["folder"]?.text
            else { throw .badManifest }
            runtime = Runtime(program: program, folder: folder)
        }
        guard let list = fields["kinds"]?.list, (1...10).contains(list.count) else { throw .badManifest }
        kinds = []
        for value in list {
            let entry = try Entry(value)
            guard self.entry(entry.kind, entry.name) == nil else { throw .badManifest }
            kinds.append(entry)
        }
        if writes.count > 10 || (level == .contained && !writes.isEmpty) { throw .badWrites }
    }

    // MARK: Places that it names

    /// What no plugin may have as its runtime or write in. All places are absolute, with links resolved.
    public struct Guarded: Sendable {
        /// The home folder of the user, in all its forms.
        public var homes: [ItemPath]
        /// The folders of Werf itself: its data, its state and the app.
        public var own: [ItemPath]
        public var isDiskTop: @Sendable (ItemPath) -> Bool

        public init(homes: [ItemPath], own: [ItemPath], isDiskTop: @escaping @Sendable (ItemPath) -> Bool = { $0.isRoot }) {
            (self.homes, self.own, self.isDiskTop) = (homes, own, isDiskTop)
        }

        /// The folders of Claude Code (6.10).
        public var claude: [ItemPath] { homes.map { $0.appending(".claude") } }

        private func isTooWide(_ folder: ItemPath) -> Bool { folder.isRoot || homes.contains(folder) || isDiskTop(folder) }

        public func allowsRuntime(_ folder: ItemPath) -> Bool { !isTooWide(folder) && !own.contains { $0.isSameOrInside(folder) } }

        public func allowsWriting(_ folder: ItemPath) -> Bool {
            !isTooWide(folder) && !(own + claude).contains { Self.touches($0, folder) }
        }

        /// The disk may tell no capitals, so `~/.Claude` is the same place.
        private static func touches(_ one: ItemPath, _ other: ItemPath) -> Bool {
            let (one, other) = (one.lowercased, other.lowercased)
            return one.isSameOrInside(other) || other.isInside(one)
        }
    }
}

extension ItemPath {
    var lowercased: ItemPath { ItemPath.root.appending(parts: parts.map { $0.lowercased() }) }
}

extension PluginManifest.Entry {
    init(_ value: JSONValue) throws(PluginBroken) {
        guard case .object(let fields) = value, let word = fields["kind"]?.text else { throw .badManifest }
        guard let kind = PluginKind(rawValue: word) else { throw .badKind }
        self.kind = kind
        guard let name = fields["name"]?.text, (1...64).contains(name.utf8.count),
            name.utf8.allSatisfy({ (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || $0 == 45 || $0 == 95 })
        else { throw .badManifest }
        self.name = name
        if kind != .preview {
            guard let title = fields["title"]?.text, (1...40).contains(title.unicodeScalars.count) else { throw .badManifest }
            self.title = title
        }
        if kind != .source { types = try Self.types(fields["types"]) }
        if kind == .action || kind == .source, let asks = fields["asks"], asks != .null {
            guard let label = asks.text, (1...100).contains(label.unicodeScalars.count) else { throw .badManifest }
            self.asks = label
        }
        if kind == .action {
            if let target = fields["target"], target != .null {
                guard let flag = target.bool else { throw .badManifest }
                self.target = flag
            }
            let list = fields["answers"]?.list ?? []
            let answers = list.compactMap { $0.text.flatMap(PluginManifest.Answer.init) }
            guard !answers.isEmpty, answers.count == list.count else { throw .badManifest }
            self.answers = Set(answers)
        }
        if kind == .column {
            guard let value = fields["value"]?.text.flatMap(PluginManifest.ValueType.init) else { throw .badManifest }
            self.value = value
        }
    }

    private static func types(_ value: JSONValue?) throws(PluginBroken) -> [String] {
        guard let list = value?.list, !list.isEmpty, list.count <= 100 else { throw .badManifest }
        let types = list.compactMap(\.text)
        guard types.count == list.count else { throw .badManifest }
        if types == ["*"] { return types }
        guard types.allSatisfy({ !$0.isEmpty && $0.count <= 40 && $0 == $0.lowercased() && !$0.hasPrefix(".") && !$0.contains("/") && !$0.contains("*") })
        else { throw .badManifest }
        return types
    }
}

/// The marks of the files of a plugin (WRF-R103).
public struct PluginPrints: Equatable, Sendable {
    public var manifest: String
    public var program: String
    public var runtime: String?

    public init(manifest: String, program: String, runtime: String? = nil) {
        (self.manifest, self.program, self.runtime) = (manifest, program, runtime)
    }
}

/// A folder in the plugins folder, as PluginHost read it.
public struct FoundPlugin: Equatable, Sendable {
    /// The real files of a plugin that can start.
    public struct Files: Equatable, Sendable {
        public var folder: String
        public var program: String
        /// The runtime program as the manifest names it, and where it really is.
        public var runtime: String?
        public var runtimeProgram: String?
        public var runtimeFolder: String?
        public var writes: [String]
        public var prints: PluginPrints

        public init(
            folder: String, program: String, runtime: String? = nil, runtimeProgram: String? = nil, runtimeFolder: String? = nil,
            writes: [String] = [], prints: PluginPrints
        ) {
            (self.folder, self.program, self.runtime, self.runtimeProgram) = (folder, program, runtime, runtimeProgram)
            (self.runtimeFolder, self.writes, self.prints) = (runtimeFolder, writes, prints)
        }
    }

    /// The name of its folder.
    public var name: String
    public var manifest: PluginManifest?
    public var files: Files?
    public var broken: PluginBroken?

    public init(name: String, manifest: PluginManifest? = nil, files: Files? = nil, broken: PluginBroken? = nil) {
        (self.name, self.manifest, self.files, self.broken) = (name, manifest, files, broken)
    }
}
