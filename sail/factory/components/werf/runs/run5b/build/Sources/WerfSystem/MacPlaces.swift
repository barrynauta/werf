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
    /// The disks from the table of macOS. No disk is asked for it, so one that hangs holds up nothing,
    /// and macOS asks the user nothing.
    public static func disks() -> [DiskInfo] {
        mounts().compactMap { mount, flags in
            if mount.isRoot { return DiskInfo(name: startName, mount: .root, kind: .start) }
            guard flags & UInt32(MNT_DONTBROWSE) == 0, !mount.name.hasPrefix(".") else { return nil }
            return DiskInfo(
                name: mount.name.replacing(":", with: "/"), mount: mount,
                kind: flags & UInt32(MNT_LOCAL) == 0 ? .network : .external)
        }
    }

    private static func mounts() -> [(place: ItemPath, flags: UInt32)] {
        var table: UnsafeMutablePointer<statfs>?
        let count = getmntinfo_r_np(&table, MNT_NOWAIT)
        defer { free(table) }
        guard count > 0, let table else { return [] }
        return UnsafeBufferPointer(start: table, count: Int(count)).compactMap { disk in
            let place = withUnsafeBytes(of: disk.f_mntonname) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
            return ItemPath(absolute: place).map { ($0, disk.f_flags) }
        }
    }

    private static var startName: String {
        let values = try? URL(fileURLWithPath: "/").resourceValues(forKeys: [.volumeLocalizedNameKey])
        return values?.volumeLocalizedName ?? "Macintosh HD"
    }

    /// The folders of cloud drives: File Provider apps, iCloud Drive, and older apps with a folder
    /// or a disk of their own, such as pCloud Drive. Only names are read, so macOS asks nothing.
    public static func cloudDrives(home: ItemPath) -> [CloudDrive] {
        let files = FileManager.default
        var drives: [CloudDrive] = []
        // A drive that is a disk is known without asking the disk, which can hang.
        let mounts = Set(mounts().map(\.place))
        func add(_ name: String, _ folder: ItemPath) {
            var isFolder: ObjCBool = false
            guard mounts.contains(folder) || files.fileExists(atPath: folder.absolute, isDirectory: &isFolder) && isFolder.boolValue,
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
    /// What Werf may not touch is taken from the list as it is, without a look at the disk.
    public static func finderFavorites(home: ItemPath, mayTouch: (ItemPath) -> Bool = { _ in true }) -> [ItemPath]? {
        read(list("FavoriteItems", home: home), mayTouch).map { $0.filter { !mayTouch($0) || isFolder($0) } }
    }

    public static func recentDocuments(home: ItemPath, mayTouch: (ItemPath) -> Bool = { _ in true }) -> [ItemPath]? {
        read(list("RecentDocuments", home: home), mayTouch)
    }

    private static func isFolder(_ path: ItemPath) -> Bool {
        var info = stat()
        return stat(path.absolute, &info) == 0 && info.st_mode & S_IFMT == S_IFDIR
    }

    /// The list is an archive of macOS with a bookmark per item. Its form is not documented, so
    /// anything unexpected counts as not readable.
    static func read(_ place: String, _ mayTouch: (ItemPath) -> Bool = { _ in true }) -> [ItemPath]? {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: place)), data.count < 16_000_000 else { return nil }
        let classes = [NSDictionary.self, NSArray.self, NSString.self, NSData.self, NSNumber.self, NSUUID.self, NSDate.self, NSNull.self, NSURL.self]
        guard let root = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: classes, from: data) as? [String: Any],
            let items = root["items"] as? [[String: Any]]
        else { return nil }
        return items.compactMap { item in
            guard let bookmark = item["Bookmark"] as? Data else { return nil }
            // The bookmark itself holds the path that it was made for. Reading that asks no disk.
            let known = URL.resourceValues(forKeys: [.pathKey], fromBookmarkData: bookmark)?.path.flatMap(ItemPath.init(absolute:))
            if let known, !mayTouch(known) { return known }
            var isStale = false
            let place = try? URL(
                resolvingBookmarkData: bookmark, options: [.withoutUI, .withoutMounting], relativeTo: nil,
                bookmarkDataIsStale: &isStale)
            guard let place, place.isFileURL else { return nil }
            return ItemPath(absolute: place.path)
        }
    }
}
