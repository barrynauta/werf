import AppKit
import QuickLookUI
import WerfCore

/// Looks at the selected file without opening it (SC8). What could load something from the web, pages and
/// code stand in a window of Werf; the rest in the one of macOS.
final class LookModel: NSObject, QLPreviewPanelDataSource, QLPreviewPanelDelegate {
    private unowned let app: AppModel
    private(set) var path: ItemPath?
    let preview: PreviewModel
    private var own: NSPanel?
    private var ownView: PreviewView?
    private var usesQuickLook = false
    private var drawn: Int?
    private var isOpen = true
    /// What the window of macOS shows now.
    private(set) var ofMacOS: ItemPath?

    init(_ app: AppModel) {
        self.app = app
        preview = PreviewModel(app, .look)
        super.init()
        follow { [weak self] in self?.update() }
    }

    func show() {
        let tab = app.tab
        guard let entry = tab.selected.first ?? tab.rows.first(where: { $0.id == tab.hand }) else { return close() }
        let new = tab.path(entry)
        if new == path { return }
        path = new
        preview.show(.init(path: new, entry: entry, count: max(tab.selection.count, 1), zip: tab.zip))
    }

    func selectionChanged() { show() }
    /// The text that is drawn now.
    var text: String? { ownView?.text }

    private func update() {
        guard isOpen, let shown = preview.shown, shown.subject.path == path, drawn != shown.number else { return }
        drawn = shown.number
        if shown.by != nil { return showOwn(pageView()) }
        switch shown.content {
        case .online: showOwn(facts(shown.subject.entry, "look.onlineOnly"))
        case .tooLarge: showOwn(facts(shown.subject.entry, "zip.tooLarge"))
        case .none: showOwn(facts(shown.subject.entry, "look.none"))
        case .cannot: showOwn(facts(shown.subject.entry, "look.cannot"))
        case .gone: break
        case .quickLook, .film, .folder: showQuickLook()
        case .text(_, _, isMadeSafe: false) where PreviewWay(name: shown.subject.entry.name) == .byKind: showQuickLook()
        case .picture, .page, .code, .text, .table: showOwn(pageView())
        }
    }

    func close() {
        path = nil
        isOpen = false
        ofMacOS = nil
        preview.clear()
        own?.orderOut(nil)
        own?.contentView = nil
        own = nil
        ownView = nil
        if usesQuickLook, QLPreviewPanel.sharedPreviewPanelExists() { QLPreviewPanel.shared().orderOut(nil) }
        usesQuickLook = false
    }

    // MARK: The window of macOS

    private func showQuickLook() {
        own?.orderOut(nil)
        own = nil
        ownView = nil
        guard let panel = QLPreviewPanel.shared() else { return }
        ofMacOS = preview.shown?.file ?? path
        #if WERF_TEST
        if let path { (app.world as? TestWorld)?.witness.note("previewed", ["path": path.absolute, "by": "quickLook"]) }
        #endif
        panel.setAccessibilityIdentifier("quicklook")
        panel.animationBehavior = .none
        if usesQuickLook {
            panel.reloadData()
            return
        }
        usesQuickLook = true
        // The keyboard stays in the pane, so that the arrows go to the next file.
        panel.orderFront(nil)
        panel.updateController()
        panel.reloadData()
    }

    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int { ofMacOS == nil ? 0 : 1 }
    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> (any QLPreviewItem)! { ofMacOS?.url as NSURL? }

    func previewPanel(_ panel: QLPreviewPanel!, handle event: NSEvent!) -> Bool {
        guard event.type == .keyDown else { return false }
        return app.take(event)
    }

    /// The window of macOS stopped with what it showed. The user closed it with its own button, or this is the
    /// end of the look before this one: macOS tells that up to 0.2 seconds late, when the next file can be open.
    func panelEnded() {
        guard usesQuickLook, let panel = QLPreviewPanel.shared() else { return }
        if panel.dataSource === self { return app.closeLook() }
        // macOS is still busy with the end; after it the window is free for this file.
        Task { [weak self] in self?.takePanel() }
    }

    private func takePanel() {
        guard isOpen, usesQuickLook, let panel = QLPreviewPanel.shared() else { return }
        panel.orderFront(nil)
        panel.updateController()
        if panel.dataSource !== self {
            panel.dataSource = self
            panel.delegate = self
        }
        panel.reloadData()
    }

    #if WERF_TEST
    /// The file that the window of macOS really has, or nothing when it is not on the screen.
    static var inPanel: String? {
        guard QLPreviewPanel.sharedPreviewPanelExists(), let panel = QLPreviewPanel.shared(), panel.isVisible,
            let source = panel.dataSource as? LookModel, source.isOpen
        else { return nil }
        return (panel.currentPreviewItem as? NSURL)?.path
    }
    #endif

    // MARK: Werf's own window

    private func pageView() -> NSView {
        let view = ownView ?? PreviewView(app, preview, isBare: true)
        ownView = view
        return view
    }

    private func facts(_ entry: FolderEntry, _ key: String) -> NSView {
        let icon = NSImageView(image: Icons.shared.icon(for: entry, at: path ?? .root))
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.widthAnchor.constraint(equalToConstant: Theme.Size.previewIcon).isActive = true
        icon.heightAnchor.constraint(equalToConstant: Theme.Size.previewIcon).isActive = true
        icon.setAccessibilityElement(false)
        let texts = app.texts
        let name = NSTextField(labelWithString: ItemName.visible(entry.name))
        name.font = Theme.bodyBold
        name.setAccessibilityIdentifier("quicklook.name")
        let size = NSTextField(labelWithString: texts.size(entry.size ?? 0))
        size.setAccessibilityIdentifier("size")
        let changed = NSTextField(labelWithString: entry.changed.map { texts.date($0, now: app.now) } ?? "")
        changed.setAccessibilityIdentifier("changed")
        for label in [name, size, changed] { label.textColor = Theme.text }
        let note = NSTextField(wrappingLabelWithString: texts[key])
        note.textColor = Theme.textDim
        note.setAccessibilityIdentifier(key)
        let stack = NSStackView(views: [icon, name, size, changed, note])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = Theme.Space.normal
        let edge = Theme.Space.edge
        stack.edgeInsets = NSEdgeInsets(top: edge, left: edge, bottom: edge, right: edge)
        return stack
    }

    private func showOwn(_ content: NSView) {
        ofMacOS = nil
        if usesQuickLook {
            usesQuickLook = false
            QLPreviewPanel.shared().orderOut(nil)
        }
        let size = Theme.Size.look
        let panel =
            own
            ?? NSPanel(
                contentRect: NSRect(origin: .zero, size: size),
                styleMask: [.titled, .closable, .resizable, .utilityWindow, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.isRestorable = false
        panel.title = path?.name ?? ""
        panel.appearance = Theme.appearance
        panel.backgroundColor = Theme.window
        panel.setAccessibilityIdentifier("quicklook")
        if panel.contentView !== content { panel.contentView = content }
        panel.setContentSize(size)
        panel.delegate = self
        if own == nil { panel.center() }
        own = panel
        panel.orderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        if notification.object as? NSPanel === own, own != nil { app.closeLook() }
    }
}

extension AppModel {
    func toggleLook() { look != nil ? closeLook() : openLook() }

    func openLook() {
        guard look == nil else { return look!.show() }
        let new = LookModel(self)
        look = new
        new.show()
    }

    func closeLook() {
        let old = look
        look = nil
        old?.close()
    }
}

/// The icons that macOS gives to items, one per kind.
@Observable
final class Icons {
    static let shared = Icons()
    /// Counts up when an icon came from the disk, so that the lists draw it.
    private(set) var loaded = 0
    @ObservationIgnored private var known: [String: NSImage] = [:]
    @ObservationIgnored private var wanted: [(key: String, path: ItemPath)] = []
    @ObservationIgnored private var isLoading = false
    /// The folders that macOS asks about, for a link that leads into one.
    @ObservationIgnored var rule: () -> AskedFolders? = { nil }

    func icon(for entry: FolderEntry, at path: ItemPath) -> NSImage {
        let ending = entry.name.contains(".") ? entry.name.split(separator: ".").last.map { $0.lowercased() } ?? "" : ""
        // An app and an alias have an icon of their own; asking for it reads no contents.
        let isOwn = !entry.isOnlineOnly && (entry.isPackage && ending == "app" || entry.kind == .link)
        let key = isOwn ? path.text : "\(entry.standsAbove)/\(ending)"
        if let icon = known[key] { return icon }
        let icon: NSImage
        if isOwn {
            // The disk is asked apart from the drawing. Until it answers, the icon of the kind is there.
            icon = NSWorkspace.shared.icon(for: entry.kind == .link ? .symbolicLink : .application)
            wanted.append((key, path))
            load()
        } else if entry.standsAbove {
            icon = NSWorkspace.shared.icon(for: .folder)
        } else {
            icon = NSWorkspace.shared.icon(for: .init(filenameExtension: ending) ?? .data)
        }
        if known.count > 2000 { known = [:] }
        known[key] = icon
        return icon
    }

    /// A folder with the arrow of a link, for a link into a folder that Werf may not look at. macOS has no name for
    /// this icon, but `/etc` is such a link on every Mac.
    nonisolated private static var linkToFolder: NSImage { NSWorkspace.shared.icon(forFile: "/etc") }

    /// An image that was made on another thread and is only used here.
    nonisolated private struct Loaded: @unchecked Sendable { var image: NSImage? }

    private func load() {
        guard !isLoading, !wanted.isEmpty else { return }
        isLoading = true
        let (key, path) = wanted.removeFirst()
        let asked = rule()
        Task {
            let icon = await offMain {
                guard asked?.mayFollow(path) == false else { return Loaded(image: NSWorkspace.shared.icon(forFile: path.absolute)) }
                return Loaded(image: asked?.leadsToAsked(path) == true ? Self.linkToFolder : nil)
            }
            if let image = icon.image {
                known[key] = image
                loaded += 1
            }
            isLoading = false
            load()
        }
    }
}
