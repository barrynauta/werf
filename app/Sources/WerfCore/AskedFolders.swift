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
    /// Folders that hold a library of Photos or TV. They open without a question, and the libraries do not.
    private let withLibraries: Set<ItemPath>
    private var opened: Set<ItemPath>

    /// `mounts` are the top folders of the other disks, `clouds` the folders of the cloud drives.
    public init(isAsking: Bool, home: ItemPath, mounts: [ItemPath], clouds: [ItemPath], opened: Set<ItemPath> = []) {
        self.isAsking = isAsking
        self.opened = opened
        let library = home.appending("Library")
        let own = ["Desktop", "Documents", "Downloads", "Music", "Dropbox", "OneDrive", "Google Drive", "pCloud Drive"].map(home.appending)
        withLibraries = Set(["Movies", "Pictures"].map(home.appending).map(Self.key))
        folders = Set((own + [library, home.appending("Movies").appending("TV")] + mounts + clouds).map(Self.key))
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
            if folders.contains(place) || parents.contains(place.parent) || Self.isLibrary(place.name) { return place }
            place = place.parent
        }
        return nil
    }

    /// A library of Photos, Music or TV, wherever it is. The user can give one any name.
    private static func isLibrary(_ name: String) -> Bool {
        [".photoslibrary", ".musiclibrary", ".tvlibrary"].contains(where: name.lowercased().hasSuffix)
    }

    /// Whether this is an asked folder itself. Then it is known by name alone that it is a folder.
    public func isAsked(_ path: ItemPath) -> Bool { root(of: path) == Self.key(path) }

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
        // The same goes for a folder with libraries, for a library can have any name.
        return mayTouch(folder) && !parents.union(withLibraries).contains { $0.isSameOrInside(place) }
            && !folders.contains { $0.isInside(place) && !opened.contains($0) }
    }

    /// The user opened this folder, and macOS let Werf in. Answers whether that is new.
    public mutating func open(_ path: ItemPath) -> Bool {
        guard let root = root(of: path) else { return false }
        return opened.insert(root).inserted
    }

    public var openedFolders: Set<ItemPath> { opened }

    /// The opened ones that Werf may know again at the next start (D48). Only those in the home folder: another
    /// disk can get the name of one that the user allowed.
    public func remembered(home: ItemPath) -> [ItemPath] {
        opened.filter { $0.isInside(Self.key(home)) }.sorted { $0.text < $1.text }
    }

    /// macOS did not let Werf in after all.
    public mutating func close(_ path: ItemPath) -> Bool { root(of: path).map { opened.remove($0) != nil } ?? false }

    /// Whether Werf may go to a path that a session gave, also through links on the way (C3). Each part is checked
    /// by name before anything of it is read, and only links are read, in folders that Werf may touch.
    /// `link` reads a link, and answers nothing for what is no link.
    public func mayReach(_ path: ItemPath, link: (String) -> String?) -> Bool {
        guard isAsking else { return true }
        var parts = path.parts
        var done: [String] = []
        var links = 0
        while !parts.isEmpty {
            let part = parts.removeFirst()
            if part == "." || part.isEmpty { continue }
            if part == ".." {
                if !done.isEmpty { done.removeLast() }
                continue
            }
            let next = ItemPath.root.appending(parts: done + [part])
            guard mayTouch(next) else { return false }
            if let text = link(next.absolute) {
                links += 1
                guard links <= 32 else { return false }
                let target = text.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
                parts = target + parts
                if text.hasPrefix("/") { done = [] }
                continue
            }
            done.append(part)
        }
        return mayTouch(ItemPath.root.appending(parts: done))
    }
}

extension ItemPath {
    /// The same place without the link that macOS has for it, so that two spellings can be compared.
    public var withoutPrivate: ItemPath {
        guard parts.count > 1, parts[0] == "private", ["var", "tmp", "etc"].contains(parts[1]) else { return self }
        return .root.appending(parts: Array(parts.dropFirst()))
    }
}
