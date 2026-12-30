import Foundation

/// The files of Werf's data folder, as far as this build reads them (5.3): the settings, and a check
/// of every file against the grammar. Nothing here writes.
public enum DataFiles {
    public enum Kind: String, CaseIterable, Sendable {
        case settings, places, favorites, workspaces, recipes, stack, folders, window, permissions
        /// In the state folder, not in the data folder, so it is not one of `allCases` (5.10).
        case plugins

        /// The files of the data folder.
        public static let allCases: [Kind] = [.settings, .places, .favorites, .workspaces, .recipes, .stack, .folders, .window, .permissions]
    }

    public enum FileState: String, Codable, Sendable {
        case ok
        /// Made by a newer Werf: read only.
        case newer
        case broken
        /// A copy that a sync app or Werf made when two sides changed (NAT-07).
        case conflictCopy
        /// A broken file that was set aside.
        case setAside
        case unknown
    }

    public struct Report: Encodable, Equatable, Sendable {
        public private(set) var type = "file"
        public var file: String
        public var state: FileState
        public var entries: Int
    }

    public static let version = 1

    private struct Envelope: Decodable {
        struct Entry: Decodable {
            var id: String
            var changed: Date
        }
        var format: String
        var version: Int
        var entries: [Entry]
    }

    private struct SettingsFile: Decodable {
        struct Entry: Decodable {
            var id: String
            var value: Int?

            enum CodingKeys: CodingKey { case id, value }

            init(from decoder: any Decoder) throws {
                let values = try decoder.container(keyedBy: CodingKeys.self)
                id = try values.decode(String.self, forKey: .id)
                // The value of a setting that this version does not know may be anything.
                value = try? values.decode(Int.self, forKey: .value)
            }
        }
        var entries: [Entry]
    }

    /// Looks at one file of the data folder by its name and contents.
    public static func check(_ name: String, _ data: Data) -> Report {
        if name.contains(".broken-") { return Report(file: name, state: .setAside, entries: 0) }
        guard let kind = Kind.allCases.first(where: { name.hasPrefix($0.rawValue) }) else {
            return Report(file: name, state: .unknown, entries: 0)
        }
        guard let file = try? WerfJSON.decode(Envelope.self, from: data), file.format == "werf.\(kind)",
            file.version >= 1
        else { return Report(file: name, state: .broken, entries: 0) }
        let state: FileState =
            if name != "\(kind).json" { .conflictCopy } else if file.version > version { .newer } else { .ok }
        return Report(file: name, state: state, entries: file.entries.count)
    }

    /// The settings in a file. A value that is missing or out of range keeps its default, and so
    /// does everything when the file is broken.
    public static func settings(_ data: Data) -> Settings {
        var settings = Settings()
        guard [.ok, .newer].contains(check("settings.json", data).state),
            let file = try? WerfJSON.decode(SettingsFile.self, from: data)
        else { return settings }
        for entry in file.entries {
            guard let value = entry.value else { continue }
            switch entry.id {
            case "ghostItems" where Settings.ghostItemsRange.contains(value): settings.ghostItems = value
            case "movesDays" where Settings.movesDaysRange.contains(value): settings.movesDays = value
            default: break
            }
        }
        return settings
    }
}
