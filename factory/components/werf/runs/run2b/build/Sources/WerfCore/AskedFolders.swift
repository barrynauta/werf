/// The folders for which macOS asks the user before it lets Werf in, when Werf has no Full Disk
/// Access. Until the user opened one, Werf does not open, read or watch anything in it.
///
/// Only names are compared here. Nothing asks the disk, for that could be the question itself.
public struct AskedFolders: Equatable, Sendable {
    /// Whether macOS asks at all. With Full Disk Access it does not.
    public var isAsking: Bool
    /// The folders by name; the longest one that a path is in decides.
    private let folders: Set<ItemPath>
    /// Each folder in one of these is one of its own.
    private let parents: Set<ItemPath>
    private var opened: Set<ItemPath>

    /// `mounts` are the top folders of the other disks, `clouds` the folders of the cloud drives.
    public init(isAsking: Bool, home: ItemPath, mounts: [ItemPath], clouds: [ItemPath], opened: Set<ItemPath> = []) {
        self.isAsking = isAsking
        self.opened = opened
        let library = home.appending("Library")
        let own = ["Desktop", "Documents", "Downloads", "Dropbox", "OneDrive", "Google Drive", "pCloud Drive"].map(home.appending)
        folders = Set((own + [library] + mounts + clouds).map(Self.key))
        parents = Set(
            ([.root.appending("Volumes")] + ["Mobile Documents", "CloudStorage", "Containers", "Group Containers"].map(library.appending))
                .map(Self.key))
    }

    /// One spelling per place: the disk makes no difference between capitals, and `/var`, `/tmp` and
    /// `/etc` are links into `/private`.
    private static func key(_ path: ItemPath) -> ItemPath {
        ItemPath.root.appending(parts: path.withoutPrivate.parts.map { $0.lowercased() })
    }

    /// The asked folder that a path is in, or nothing when macOS does not ask about it.
    public func root(of path: ItemPath) -> ItemPath? {
        var place = Self.key(path)
        while !place.isRoot {
            if folders.contains(place) || parents.contains(place.parent) { return place }
            place = place.parent
        }
        return nil
    }

    /// Whether Werf may open, read or watch this by itself.
    public func mayTouch(_ path: ItemPath) -> Bool {
        guard isAsking, let root = root(of: path) else { return true }
        return opened.contains(root)
    }

    /// Whether Werf may read all that is in this folder, however deep.
    public func mayReadAll(of folder: ItemPath) -> Bool {
        guard isAsking else { return true }
        let place = Self.key(folder)
        // What is in the parents is not known by name, so nothing above or at one is read through.
        return mayTouch(folder) && !parents.contains { $0.isSameOrInside(place) }
            && !folders.contains { $0.isInside(place) && !opened.contains($0) }
    }

    /// The user opened this folder, and macOS let Werf in. Answers whether that is new.
    public mutating func open(_ path: ItemPath) -> Bool {
        guard let root = root(of: path) else { return false }
        return opened.insert(root).inserted
    }

    public var openedFolders: Set<ItemPath> { opened }
}

extension ItemPath {
    /// The same place without the link that macOS has for it, so that two spellings can be compared.
    public var withoutPrivate: ItemPath {
        guard parts.count > 1, parts[0] == "private", ["var", "tmp", "etc"].contains(parts[1]) else { return self }
        return .root.appending(parts: Array(parts.dropFirst()))
    }
}
