import AppKit
import WerfCore

// Finder tags (US-31). Setting one is a change like all others, so it can be undone.

extension AppModel {
    /// Finder's tags, and after them those that Werf sees in the folders that are open.
    var knownTags: [FileTag] { FileTag.known(finderTags, seen: frontTabs.lazy.flatMap(\.columnTabs).flatMap(\.entries).flatMap(\.tags)) }

    func readFinderTags() {
        let world = world
        lanes["tags"].run { await world.finderTags() } then: { [weak self] in if self?.finderTags != $0 { self?.finderTags = $0 } }
    }

    /// The tag on all, some or none of the selected items.
    func share(of tag: FileTag) -> FileTag.Share { FileTag.share(of: tag.name, in: tab.selected.map(\.tags)) }

    /// A click sets the tag on every item; only when all have it, it goes.
    func toggle(_ tag: FileTag) {
        let isSet = share(of: tag) != .all
        let tab = tab
        let entries = tab.selected.filter { entry in entry.tags.contains { $0.isSame(as: tag.name) } != isSet }
        guard !entries.isEmpty, mayStart() else { return }
        let names = tab.selected.map(\.name)
        var request = Request(.setTags, entries.map(tab.path))
        request.tag = TagChange(tag, isSet: isSet)
        var note = RunNote(action: "action.tags", kind: .setTags, names: names, folder: tab.folder)
        note.done = Message(isSet ? "tags.set" : "tags.taken", ["what": texts.what(names), "tag": tag.name])
        Task { [request, note] in await perform(request, note) }
    }

    /// Answers whether the text could be a tag.
    func addTag(_ text: String) -> Bool {
        guard let tag = FileTag.typed(text, known: knownTags) else { return false }
        if share(of: tag) != .all { toggle(tag) }
        return true
    }

    func openTags() {
        readFinderTags()
        togglePanel(.tags)
    }

    /// A click on a tag in the sidebar: the results of a search on the whole Mac (US-31/AC8).
    func find(_ tag: FileTag) {
        closePanel()
        closeBar()
        tab.renaming = nil
        bar = BarModel(self, tag: tag)
    }

    // MARK: Themes (US-32)

    private var pictureFile: URL { world.configFolder.appending(path: "pictures/sidebar.jpg") }

    func useTheme() {
        let hasPicture = preferences.ownPicture && ThemeStore.shared.picture != nil
        ThemeStore.shared.use(ThemeValues(preferences.theme, world.look, hasOwnPicture: hasPicture))
    }

    func readOwnPicture() {
        guard preferences.ownPicture else {
            ThemeStore.shared.use(picture: nil)
            return useTheme()
        }
        let file = pictureFile
        nonisolated struct Loaded: @unchecked Sendable { var image: NSImage? }
        lanes["picture"].run {
            await offMain { Loaded(image: (try? Data(contentsOf: file)).flatMap(NSImage.init(data:))) }
        } then: { [weak self] loaded in
            guard let self, preferences.ownPicture else { return }
            ThemeStore.shared.use(picture: loaded.image)
            useTheme()
        }
    }

    /// Keeps a small copy, so the photo itself may go (US-32/AC7).
    func usePicture(_ file: URL) {
        let target = pictureFile
        Task {
            let isDone = await offMain { () -> Bool in
                guard let data = Pictures.small(file, wide: OwnPicture.mostWide) else { return false }
                let folder = target.deletingLastPathComponent()
                try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                return (try? data.write(to: target, options: .atomic)) != nil
            }
            guard isDone else { return notice("set.picture.wrong", ["name": ItemName.visible(file.lastPathComponent)], about: "picture") }
            closeNotice(about: "picture")
            set("ownPicture", .bool(true))
            readOwnPicture()
        }
    }

    func removePicture() {
        set("ownPicture", .bool(false))
        let file = pictureFile
        Task { await offMain { try? FileManager.default.removeItem(at: file) } }
    }
}
