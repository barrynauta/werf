import Foundation

/// The `plugin.json` of a plugin (ARCHITECTURE 5.10). The program writes its own, so its texts stand in one place.
public struct Manifest: Encodable, Sendable {
    public enum Level: String, Encodable, Sendable { case contained, open }

    let format = "werf.plugin"
    let version = 1
    public var id: String
    public var name: String
    public var pluginVersion: String
    public var program: String
    let arguments: [String] = []
    let runtime: String? = nil
    public var level: Level
    public var contents: Bool
    public var writes: [String]
    public var about: String
    public var kinds: [Kind]

    public init(id: String, name: String, version: String, level: Level = .contained, contents: Bool = false, writes: [String] = [], about: String, kinds: [Kind]) {
        (self.id, self.name, pluginVersion, program) = (id, name, version, "bin/\(id)")
        (self.level, self.contents, self.writes, self.about, self.kinds) = (level, contents, writes, about, kinds)
    }

    private enum CodingKeys: CodingKey { case format, version, id, name, pluginVersion, program, arguments, runtime, level, contents, writes, about, kinds }

    public func encode(to encoder: any Encoder) throws {
        var fields = encoder.container(keyedBy: CodingKeys.self)
        try fields.encode(format, forKey: .format)
        try fields.encode(version, forKey: .version)
        try fields.encode(id, forKey: .id)
        try fields.encode(name, forKey: .name)
        try fields.encode(pluginVersion, forKey: .pluginVersion)
        try fields.encode(program, forKey: .program)
        try fields.encode(arguments, forKey: .arguments)
        try fields.encodeNil(forKey: .runtime)
        try fields.encode(level, forKey: .level)
        try fields.encode(contents, forKey: .contents)
        try fields.encode(writes, forKey: .writes)
        try fields.encode(about, forKey: .about)
        try fields.encode(kinds, forKey: .kinds)
    }

    public var json: Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        // Only texts, numbers and lists: nothing in it can fail.
        return (try? encoder.encode(self)) ?? Data()
    }

    /// One thing that the plugin adds to Werf.
    public enum Kind: Encodable, Sendable {
        public enum Answer: String, Encodable, Sendable { case plan, files, text }
        public enum Value: String, Encodable, Sendable { case text, number, date, bool }
        case action(name: String, title: String, types: [String], target: Bool = false, asks: String? = nil, answers: [Answer])
        case column(name: String, title: String, types: [String], value: Value)
        case preview(name: String, types: [String])
        case source(name: String, title: String, asks: String? = nil)

        private enum CodingKeys: CodingKey { case kind, name, title, types, target, asks, answers, value }

        /// The name of its tool in the protocol.
        public var tool: String {
            switch self {
            case .action(let name, _, _, _, _, _): "werf.action.\(name)"
            case .column(let name, _, _, _): "werf.column.\(name)"
            case .preview(let name, _): "werf.preview.\(name)"
            case .source(let name, _, _): "werf.source.\(name)"
            }
        }

        public func encode(to encoder: any Encoder) throws {
            var fields = encoder.container(keyedBy: CodingKeys.self)
            switch self {
            case .action(let name, let title, let types, let target, let asks, let answers):
                try fields.encode("action", forKey: .kind)
                try fields.encode(name, forKey: .name)
                try fields.encode(title, forKey: .title)
                try fields.encode(types, forKey: .types)
                try fields.encode(target, forKey: .target)
                try fields.encode(asks, forKey: .asks)
                try fields.encode(answers, forKey: .answers)
            case .column(let name, let title, let types, let value):
                try fields.encode("column", forKey: .kind)
                try fields.encode(name, forKey: .name)
                try fields.encode(title, forKey: .title)
                try fields.encode(types, forKey: .types)
                try fields.encode(value, forKey: .value)
            case .preview(let name, let types):
                try fields.encode("preview", forKey: .kind)
                try fields.encode(name, forKey: .name)
                try fields.encode(types, forKey: .types)
            case .source(let name, let title, let asks):
                try fields.encode("source", forKey: .kind)
                try fields.encode(name, forKey: .name)
                try fields.encode(title, forKey: .title)
                try fields.encode(asks, forKey: .asks)
            }
        }
    }
}
