import AppKit
import Foundation
import WerfCore

/// A disk or shared location as the sidebar shows it.
public struct DiskInfo: Equatable, Sendable, Identifiable {
    public enum Kind: String, Sendable { case start, external, shared, network }

    public var name: String
    public var mount: ItemPath
    public var kind: Kind
    public var isIndexed: Bool?
    public var id: ItemPath { mount }
    public var canEject: Bool { kind != .start }
    /// macOS gives no events for what other computers do there.
    public var hasEvents: Bool { kind == .start || kind == .external }

    public init(name: String, mount: ItemPath, kind: Kind, isIndexed: Bool? = nil) {
        self.name = name
        self.mount = mount
        self.kind = kind
        self.isIndexed = isIndexed
    }
}

public struct CloudDrive: Equatable, Sendable, Identifiable {
    public var name: String
    public var folder: ItemPath
    public var isAvailable: Bool
    public var id: ItemPath { folder }

    public init(name: String, folder: ItemPath, isAvailable: Bool) {
        self.name = name
        self.folder = folder
        self.isAvailable = isAvailable
    }
}

/// What macOS, Finder and the apps of cloud drives know, read only (I7).
public enum MacPlaces {
    public static func disks() -> [DiskInfo] {
        let keys: [URLResourceKey] = [
            .volumeLocalizedNameKey, .volumeIsLocalKey, .volumeIsRootFileSystemKey, .volumeIsBrowsableKey,
        ]
        let places = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: keys, options: .skipHiddenVolumes) ?? []
        return places.compactMap { place in
            guard let values = try? place.resourceValues(forKeys: Set(keys)), values.volumeIsBrowsable != false,
                let mount = ItemPath(absolute: place.path)
            else { return nil }
            let isStart = values.volumeIsRootFileSystem == true
            return DiskInfo(
                name: values.volumeLocalizedName ?? mount.name, mount: isStart ? .root : mount,
                kind: isStart ? .start : values.volumeIsLocal == false ? .network : .external)
        }
    }

    /// The folders of cloud drives: File Provider apps, iCloud Drive, and older apps with a folder
    /// or a disk of their own, such as pCloud Drive. Only names are read, so macOS asks nothing.
    public static func cloudDrives(home: ItemPath) -> [CloudDrive] {
        let files = FileManager.default
        var drives: [CloudDrive] = []
        func add(_ name: String, _ folder: ItemPath) {
            var isFolder: ObjCBool = false
            guard files.fileExists(atPath: folder.absolute, isDirectory: &isFolder), isFolder.boolValue,
                !drives.contains(where: { $0.name == name })
            else { return }
            drives.append(CloudDrive(name: name, folder: folder, isAvailable: true))
        }
        let library = home.appending("Library")
        add("iCloud Drive", library.appending("Mobile Documents").appending("com~apple~CloudDocs"))
        let providers = library.appending("CloudStorage")
        for folder in ((try? files.contentsOfDirectory(atPath: providers.absolute)) ?? []).sorted()
        where !folder.hasPrefix(".") {
            add(driveName(folder), providers.appending(folder))
        }
        for name in ["pCloud Drive", "Dropbox", "OneDrive", "Google Drive"] {
            add(name, home.appending(name))
            add(name, ItemPath.root.appending("Volumes").appending(name))
        }
        return drives
    }

    /// "GoogleDrive-sam@example.com" is "Google Drive" to a person.
    static func driveName(_ folder: String) -> String {
        let base = String(folder.prefix { $0 != "-" })
        return ["GoogleDrive": "Google Drive", "ProtonDrive": "Proton Drive"][base] ?? base
    }

    /// macOS answers this without a question to the user.
    public static func hasFullAccess(home: ItemPath) -> Bool {
        let place = home.absolute + "/Library/Application Support/com.apple.TCC/TCC.db"
        let file = open(place, O_RDONLY)
        guard file >= 0 else { return false }
        close(file)
        return true
    }

    private static func list(_ name: String, home: ItemPath) -> String {
        "\(home.absolute)/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.\(name).sfl4"
    }

    public static func finderListFolder(home: ItemPath) -> String {
        "\(home.absolute)/Library/Application Support/com.apple.sharedfilelist"
    }

    /// Finder's favorites in its order; nothing when they cannot be read.
    public static func finderFavorites(home: ItemPath) -> [ItemPath]? {
        read(list("FavoriteItems", home: home)).map { $0.filter(isFolder) }
    }

    public static func recentDocuments(home: ItemPath) -> [ItemPath]? {
        read(list("RecentDocuments", home: home))
    }

    private static func isFolder(_ path: ItemPath) -> Bool {
        var info = stat()
        return stat(path.absolute, &info) == 0 && info.st_mode & S_IFMT == S_IFDIR
    }

    /// The list is an archive of macOS with a bookmark per item. Its form is not documented, so
    /// anything unexpected counts as not readable.
    static func read(_ place: String) -> [ItemPath]? {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: place)), data.count < 16_000_000 else { return nil }
        let classes = [NSDictionary.self, NSArray.self, NSString.self, NSData.self, NSNumber.self, NSUUID.self, NSDate.self, NSNull.self, NSURL.self]
        guard let root = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: classes, from: data) as? [String: Any],
            let items = root["items"] as? [[String: Any]]
        else { return nil }
        return items.compactMap { item in
            guard let bookmark = item["Bookmark"] as? Data else { return nil }
            var isStale = false
            let place = try? URL(
                resolvingBookmarkData: bookmark, options: [.withoutUI, .withoutMounting], relativeTo: nil,
                bookmarkDataIsStale: &isStale)
            guard let place, place.isFileURL else { return nil }
            return ItemPath(absolute: place.path)
        }
    }
}
