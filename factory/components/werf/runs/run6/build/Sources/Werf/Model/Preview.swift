import AppKit
import AVFoundation
import Observation
import WerfCore

// What the preview shows, and when (US-24, US-25, US-27). The area at the right and the tab in the lower
// area share one model; the floating window and "compare" have their own.

/// The picture, page or text of one file at a time.
@Observable
final class PreviewModel {
    enum Role { case pane, look, compare }

    struct Subject: Equatable {
        var path: ItemPath
        var entry: FolderEntry
        /// How many items are selected.
        var count = 1
        /// The zip that it is in.
        var zip: ItemPath?

        /// Whether the file has to be read again.
        func isSame(as other: Subject) -> Bool {
            path == other.path && entry.size == other.entry.size && entry.changed == other.entry.changed
                && entry.isOnlineOnly == other.entry.isOnlineOnly && entry.kind == other.entry.kind
        }
    }

    /// What is with a file that is only online.
    enum Download: Equatable {
        /// It comes by itself after a moment.
        case soon
        case loading
        /// Only after a click.
        case offered
        /// So much came in for this folder already.
        case asks(Int64)
        case stopped
        case noNetwork
        case failed(Message)
        /// This place never downloads.
        case never
    }

    /// One file as it is drawn. The old one stays until the next one is ready.
    struct Shown {
        var subject: Subject
        var content: PreviewContent
        var number: Int
        /// The file that is read: for an item in a zip an unpacked one.
        var file: ItemPath
        /// The plugin that drew it.
        var by: String?
    }

    @ObservationIgnored private unowned let app: AppModel
    let role: Role
    private(set) var shown: Shown?
    private(set) var download: Download?
    /// A page as it is written. The next file starts as a page.
    private(set) var isPlain = false
    private(set) var colours: [CodeColours.Span]?
    /// The pictures of the folder, when it is one with mostly pictures (WRF-R59).
    private(set) var film: [FolderEntry] = []
    private(set) var player: AVPlayer?
    private(set) var isPlaying = false

    /// What is asked for now; it is shown once it is read.
    @ObservationIgnored private(set) var wanted: Subject?
    @ObservationIgnored private var number = 0
    @ObservationIgnored private var waiting: Task<Void, Never>?
    @ObservationIgnored private var settling: Task<Void, Never>?
    @ObservationIgnored private var fading: Task<Void, Never>?
    @ObservationIgnored private var asking: Task<Void, Never>?
    @ObservationIgnored private var watching: NSKeyValueObservation?
    @ObservationIgnored private var ending: (any NSObjectProtocol)?
    /// Scrolls the text, for the keys Up and Down.
    @ObservationIgnored var onScroll: [(CGFloat) -> Void] = []

    init(_ app: AppModel, _ role: Role) {
        self.app = app
        self.role = role
    }

    // MARK: Which file

    func show(_ new: Subject?, film: [FolderEntry] = []) {
        if self.film != film { self.film = film }
        let old = wanted
        guard let new else { return clear() }
        wanted = new
        if let old, old.isSame(as: new) {
            // Only the number of selected items changed.
            if shown?.subject.path == new.path, shown?.subject != new { shown?.subject = new }
            return
        }
        settling?.cancel()
        waiting?.cancel()
        asking?.cancel()
        if old?.path == new.path {
            // A program can save a file in several steps.
            settling = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(PreviewLimits.settles)) } catch { return }
                self?.read()
            }
            return
        }
        if isPlain { isPlain = false }
        stopFilm()
        #if WERF_TEST
        if role == .pane { Probe.begin(.previewShown) }
        #endif
        fading?.cancel()
        fading = Task { [weak self] in
            // A slow file must not stand under the name of the last one.
            do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
            guard let self, let shown, shown.subject.path != wanted?.path else { return }
            self.shown = nil
        }
        read()
    }

    /// Nothing is selected, or nobody looks: all memory of it goes.
    func clear() {
        for task in [waiting, settling, fading, asking] { task?.cancel() }
        wanted = nil
        number += 1
        stopFilm()
        if shown != nil { shown = nil }
        if download != nil { download = nil }
        if colours != nil { colours = nil }
        if !film.isEmpty { film = [] }
        if isPlain { isPlain = false }
    }

    func read() {
        guard let subject = wanted else { return }
        number += 1
        let number = number
        var reader = PreviewReader(files: app.files, asked: app.asked)
        reader.usesMacOS = role == .look
        let isPlain = isPlain
        app.lanes["preview \(ObjectIdentifier(self))"].run { [reader, app] () -> (PreviewContent, ItemPath) in
            var file = subject.path
            if let zip = subject.zip {
                guard subject.entry.kind == .file else { return (await Self.look(subject, in: zip, reader.files), file) }
                if subject.entry.size ?? 0 > PreviewLimits.zip { return (.tooLarge, file) }
                do { file = try await app.unpack(subject, of: zip) } catch { return (.cannot, file) }
            }
            let content = await offMain { [file] in reader.read(file, subject.entry, isPlain: isPlain) }
            guard case .film(let url) = content else { return (content, file) }
            // It must not fetch anything that a file points to, and a damaged one is no film.
            let film = AVURLAsset(url: url, options: Self.onlyItself)
            return ((try? await film.load(.isPlayable)) == true ? content : PreviewContent.cannot, file)
        } then: { [weak self] content, file in
            guard let self, self.number == number else { return }
            guard subject.zip == nil, let plugin = app.previewPlugin(subject.entry) else { return use(content, file, of: subject) }
            ask(plugin, content, file, reader, of: subject)
        }
    }

    /// A plugin draws what Werf itself does not. Without an answer the file is shown as before (WRF-R111).
    private func ask(_ plugin: ShownPart, _ content: PreviewContent, _ file: ItemPath, _ reader: PreviewReader, of subject: Subject) {
        let number = number
        let (app, entry) = (app, subject.entry)
        asking = Task { [weak self] in
            let (isFree, real) = await offMain { (reader.isFree(content, file), reader.files.real(file)) }
            var drawn: PreviewContent?
            if isFree {
                let item = PluginItem(
                    real, size: entry.size ?? 0, modified: entry.changed, kind: entry.kind, isHidden: entry.isHidden, isOnlineOnly: entry.isOnlineOnly)
                if let answer = await app.askPreview(plugin, item) {
                    drawn = await offMain { PreviewReader.content(answer, file, files: reader.files) }
                }
            }
            guard let self, self.number == number, !Task.isCancelled else { return }
            use(drawn ?? content, file, of: subject, by: drawn == nil ? nil : plugin.plugin)
        }
    }

    /// A folder in a zip says how many items it has; a link there leads nowhere yet.
    private static func look(_ subject: Subject, in zip: ItemPath, _ files: any AppFiles) async -> PreviewContent {
        guard subject.entry.kind == .folder else { return .none }
        return await offMain {
            guard let tree = try? ZipShelf.shared.tree(zip, files), let node = tree.node(at: Array(subject.path.parts.dropFirst(zip.parts.count)))
            else { return .none }
            return .folder(tree.nodes[node].children.count)
        }
    }

    private func use(_ content: PreviewContent, _ file: ItemPath, of subject: Subject, by plugin: String? = nil) {
        fading?.cancel()
        colours = nil
        if case .gone = content {
            shown = nil
            download = nil
            return
        }
        if shown?.subject.path != subject.path || player != nil { stopFilm() }
        shown = Shown(subject: wanted ?? subject, content: content, number: number, file: file, by: plugin)
        switch content {
        case .online: decide(subject)
        case .film(let url): prepare(url)
        case .code(let text, let language, isTooLarge: false):
            download = nil
            colour(text, language)
        case .cannot:
            download = nil
            app.write(LogLine(time: app.now, kind: "preview", result: .failed, count: 1))
        default: download = nil
        }
    }

    private func colour(_ text: String, _ language: String) {
        let number = number
        let places = [Theme.resources, Bundle.main.resourceURL].compactMap(\.self)
        Task { [weak self] in
            let spans = await CodeColours.spans(text, language: language, from: places)
            guard let self, self.number == number, let spans else { return }
            colours = spans
        }
    }

    func togglePlain() {
        isPlain.toggle()
        read()
    }

    /// The words of `shows` in the state of 5.9.
    var shows: PreviewShows {
        switch shown?.content {
        case .picture: .picture
        case .page: .page
        case .code(_, _, let isTooLarge): isTooLarge ? .text : .code
        case .text, .table: .text
        case .film, .quickLook: .quickLook
        case .folder: .folder
        case .online, .tooLarge: .facts
        case .cannot: .cannot
        case PreviewContent.none?, .gone, nil: .none
        }
    }

    // MARK: Films and sounds

    nonisolated private static let onlyItself: [String: any Sendable] = [
        AVURLAssetReferenceRestrictionsKey: AVAssetReferenceRestrictions.forbidAll.rawValue
    ]

    /// It waits for a click, always (US-24/AC16).
    private func prepare(_ file: URL) {
        download = nil
        let player = AVPlayer(playerItem: AVPlayerItem(asset: AVURLAsset(url: file, options: Self.onlyItself)))
        player.allowsExternalPlayback = false
        player.preventsDisplaySleepDuringVideoPlayback = true
        watching = player.observe(\.rate) { [weak self] player, _ in
            let isPlaying = player.rate != 0
            Task { @MainActor in if self?.isPlaying != isPlaying { self?.isPlaying = isPlaying } }
        }
        ending = NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: player.currentItem, queue: .main) {
            [weak player] _ in
            MainActor.assumeIsolated { _ = player?.seek(to: .zero) }
        }
        self.player = player
    }

    func togglePlay() {
        guard let player else { return }
        player.rate == 0 ? player.play() : player.pause()
    }

    private func stopFilm() {
        guard let player else { return }
        player.pause()
        watching = nil
        if let ending { NotificationCenter.default.removeObserver(ending) }
        ending = nil
        self.player = nil
        if isPlaying { isPlaying = false }
    }

    // MARK: Files that are only online (WRF-R19)

    private func decide(_ subject: Subject) {
        waiting?.cancel()
        guard role == .pane else { return download = .never }
        if app.previewsLoading.contains(subject.path) { return download = .loading }
        // Asking again at every event would try without end.
        if case .failed = download, shown?.number == number, failed == subject.path { return }
        failed = nil
        guard !app.world.isOffline else { return download = .noNetwork }
        let limits = app.preferences.previewLimits
        switch app.previewDownloads.answer(size: subject.entry.size ?? 0, in: subject.path.parent, limits) {
        case .click: download = .offered
        case .ask(let bytes): download = .asks(bytes)
        case .stopped: download = .stopped
        case .load:
            download = .soon
            waiting = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(limits.wait)) } catch { return }
                self?.load()
            }
        }
    }

    @ObservationIgnored private var failed: ItemPath?

    /// The click on the button, or the end of the wait.
    func load() {
        guard let subject = wanted, role == .pane else { return }
        guard !app.world.isOffline else { return download = .noNetwork }
        download = .loading
        app.loadForPreview(subject)
    }

    func answerMore(_ goesOn: Bool) {
        guard let subject = wanted else { return }
        let folder = subject.path.parent
        if goesOn { app.previewDownloads.goOn(folder) } else { app.previewDownloads.stop(folder) }
        decide(subject)
    }

    /// A download ended, for this file or for one that the user left.
    func loaded(_ path: ItemPath, _ problem: Message?) {
        guard wanted?.path == path else { return }
        if let problem {
            failed = path
            download = app.world.isOffline ? .noNetwork : .failed(problem)
        } else {
            wanted?.entry.isOnlineOnly = false
            read()
        }
    }

    /// The network is back or gone, or a limit changed.
    func lookAgain() {
        guard let subject = wanted, let download, download != .loading, download != .never else { return }
        if case .failed = download { failed = nil }
        decide(subject)
    }
}

extension AppModel {
    // MARK: Following the selection

    /// Whether the user sees a preview: the area, or the tab in front of a half.
    var showsAPreview: Bool { previewIsDrawn || lowerShows(.preview) }

    func lowerShows(_ kind: LowerTab.Kind) -> Bool { lower.area.isShown && lower.halves.contains { $0.tab?.kind == kind } }

    /// The file that counts when several are selected: the last one that the user took.
    private var selectedLast: FolderEntry? {
        let tab = tab
        guard tab.state == .ready, !tab.selection.isEmpty else { return nil }
        if let index = tab.handRow, tab.selection.contains(tab.rows[index].id) { return tab.rows[index] }
        return tab.rows.last { tab.selection.contains($0.id) }
    }

    private var previewSubject: PreviewModel.Subject? {
        selectedLast.map { .init(path: tab.path($0), entry: $0, count: tab.selection.count, zip: tab.zip) }
    }

    /// Goes along with the selection of the active pane, and is empty while nobody looks.
    func updatePreview() {
        guard showsAPreview else {
            if preview.wanted != nil || preview.shown != nil {
                preview.clear()
                Thumbnails.shared.forget(isShown: frontTabs.contains { $0.view == .icons })
            }
            return
        }
        let subject = previewSubject
        let tab = tab
        let hasFilm = subject?.entry.isPicture == true && PictureRule.holds(tab.entries)
        preview.show(subject, film: hasFilm ? filmOf(tab) : [])
    }

    /// An item with two tags stands once in the strip.
    private func filmOf(_ tab: TabModel) -> [FolderEntry] {
        let pictures = tab.rows.filter { $0.isPicture && !$0.standsAbove }
        guard tab.group == .tag else { return pictures }
        var seen: Set<String> = []
        return pictures.filter { seen.insert($0.id).inserted }
    }

    /// A click on a thumbnail, or an arrow in the strip.
    func selectInFilm(_ entry: FolderEntry) {
        let tab = tab
        guard tab.rows.contains(where: { $0.id == entry.id }) else { return }
        selectOnly(entry.id, in: tab)
        tab.handIndex = nil
        tab.reveal = entry.id
        look?.selectionChanged()
    }

    func moveInFilm(_ distance: Int) {
        let film = preview.film
        // The preview follows the selection a moment later, so with quick keys the selection counts.
        guard let id = tab.selection.count == 1 ? tab.selection.first : preview.wanted?.entry.id,
            let index = film.firstIndex(where: { $0.id == id })
        else { return }
        let next = min(max(index + distance, 0), film.count - 1)
        if next != index { selectInFilm(film[next]) }
    }

    func togglePreview() {
        window.showsPreview.toggle()
        if !window.showsPreview, area == .preview { area = Area(active) }
        windowChanged()
    }

    // MARK: Downloads for a preview

    /// One at a time for each file. It goes on when the user selects another file, for it was asked for.
    func loadForPreview(_ subject: PreviewModel.Subject) {
        let path = subject.path
        guard previewsLoading.insert(path).inserted else { return }
        let files = files
        let start = ContinuousClock.now
        Task {
            var problem: Message?
            do {
                try await files.download(path, check: {})
                previewDownloads.add(subject.entry.size ?? 0, in: path.parent)
            } catch {
                let error = error as? WerfError ?? WerfError(.downloadFailed)
                problem = Reasons.message(error.code, error.detail, .init())
            }
            previewsLoading.remove(path)
            let ms = Int((ContinuousClock.now - start).inSeconds * 1000)
            write(
                LogLine(time: now, kind: "preview", result: problem == nil ? .done : .failed, count: 1, code: problem == nil ? nil : .downloadFailed, ms: ms))
            if problem == nil { reloadTabs(with: path) }
            preview.loaded(path, problem)
        }
    }

    /// The panes that show the folder of an item read it again.
    func reloadTabs(with path: ItemPath) {
        for tab in shownFolders where path.parent == tab.folder || path.parent == tab.real { reload(tab) }
    }
}
