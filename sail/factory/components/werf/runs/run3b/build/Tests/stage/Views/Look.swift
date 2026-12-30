import AppKit
import QuickLookUI
import UniformTypeIdentifiers
import WerfCore

/// Looks at the selected file without opening it (SC8).
final class LookModel: NSObject, QLPreviewPanelDataSource, QLPreviewPanelDelegate {
    private unowned let app: AppModel
    private(set) var path: ItemPath?
    private var entry: FolderEntry?
    private var own: NSPanel?
    private var usesQuickLook = false

    init(_ app: AppModel) { self.app = app }

    /// Files that Quick Look may load from the web, so Werf shows their text (6.8).
    nonisolated private static let asText: Set<String> = [
        "html", "htm", "xhtml", "webarchive", "mht", "mhtml", "eml", "emlx", "svg", "webloc", "url",
    ]
    nonisolated private static let mostText = 1_000_000

    func show() {
        let tab = app.tab
        guard let entry = tab.selected.first ?? tab.rows.first(where: { $0.id == tab.hand }) else { return close() }
        let new = tab.path(entry)
        if new == path { return }
        path = new
        self.entry = entry
        let files = app.files
        Task {
            let way = await Self.way(to: new, entry, files)
            // Another file was selected in the meantime, or the window was closed.
            guard path == new else { return }
            switch way {
            case .onlineOnly: showOwn(facts(entry, "look.onlineOnly"))
            case .text(let data, let name): showOwn(text(data, name))
            case .unknown: showOwn(facts(entry, "look.none"))
            case .quickLook: showQuickLook()
            }
        }
    }

    nonisolated private enum Way: Sendable { case onlineOnly, text(Data, name: String), unknown, quickLook }

    /// How to show a file. A link shows what it leads to, so that decides.
    nonisolated private static func way(to path: ItemPath, _ entry: FolderEntry, _ files: any AppFiles) async -> Way {
        await offMain {
            let real = files.real(path)
            if entry.isOnlineOnly || files.isOnlineOnly(real) { return .onlineOnly }
            if asText.contains(real.url.pathExtension.lowercased()) {
                let file = FileHandle(forReadingAtPath: real.absolute)
                defer { try? file?.close() }
                return .text((try? file?.read(upToCount: mostText + 1)) ?? Data(), name: real.name)
            }
            return isUnknown(real) ? .unknown : .quickLook
        }
    }

    /// Whether no app told macOS what this kind of file is, so that there is nothing to draw.
    nonisolated private static func isUnknown(_ path: ItemPath) -> Bool {
        guard let type = try? path.url.resourceValues(forKeys: [.contentTypeKey]).contentType else { return true }
        return type.isDynamic || [.data, .item, .unixExecutable].contains(type)
    }

    func selectionChanged() { show() }

    func close() {
        path = nil
        own?.orderOut(nil)
        own = nil
        if usesQuickLook, QLPreviewPanel.sharedPreviewPanelExists() { QLPreviewPanel.shared().orderOut(nil) }
        usesQuickLook = false
    }

    // MARK: The window of macOS

    private func showQuickLook() {
        own?.orderOut(nil)
        own = nil
        guard let panel = QLPreviewPanel.shared() else { return }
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

    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int { path == nil ? 0 : 1 }
    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> (any QLPreviewItem)! { path?.url as NSURL? }

    func previewPanel(_ panel: QLPreviewPanel!, handle event: NSEvent!) -> Bool {
        guard event.type == .keyDown else { return false }
        return app.take(event)
    }

    /// The user closed the window with its own button.
    func wasClosed() { if usesQuickLook { app.closeLook() } }

    // MARK: Werf's own window

    private func text(_ data: Data, _ name: String) -> NSView {
        let isCut = data.count > Self.mostText
        let content = String(decoding: data.prefix(Self.mostText), as: UTF8.self)
        let scroll = NSTextView.scrollableTextView()
        if let view = scroll.documentView as? NSTextView {
            view.isEditable = false
            view.isRichText = false
            view.string = content
            view.font = .monospacedSystemFont(ofSize: Theme.body.pointSize, weight: .regular)
            view.textColor = Theme.text
            view.backgroundColor = Theme.window
            view.textContainerInset = NSSize(width: Theme.Space.normal, height: Theme.Space.normal)
            view.setAccessibilityIdentifier("quicklook.text")
            view.setAccessibilityLabel(name)
        }
        return column([scroll, note("look.asText")] + (isCut ? [note("look.cut")] : []))
    }

    private func facts(_ entry: FolderEntry, _ key: String) -> NSView {
        let icon = NSImageView(image: Icons.shared.icon(for: entry, at: path ?? .root))
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.widthAnchor.constraint(equalToConstant: 128).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 128).isActive = true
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
        let view = column([icon, name, size, changed, note(key)])
        (view as? NSStackView)?.alignment = .centerX
        return view
    }

    private func note(_ key: String) -> NSTextField {
        let label = NSTextField(wrappingLabelWithString: app.texts[key])
        label.textColor = Theme.textDim
        label.setAccessibilityIdentifier(key)
        return label
    }

    private func column(_ views: [NSView]) -> NSView {
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = Theme.Space.normal
        stack.edgeInsets = NSEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        return stack
    }

    private func showOwn(_ content: NSView) {
        if usesQuickLook {
            usesQuickLook = false
            QLPreviewPanel.shared().orderOut(nil)
        }
        let panel =
            own
            ?? NSPanel(
                contentRect: NSRect(x: 0, y: 0, width: 640, height: 480),
                styleMask: [.titled, .closable, .resizable, .utilityWindow, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        panel.isRestorable = false
        panel.title = path?.name ?? ""
        panel.appearance = NSAppearance(named: .darkAqua)
        panel.backgroundColor = Theme.window
        panel.setAccessibilityIdentifier("quicklook")
        panel.contentView = content
        panel.setContentSize(NSSize(width: 640, height: 480))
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
    func toggleLook() {
        if look != nil { return closeLook() }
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

    /// An image that was made on another thread and is only used here.
    nonisolated private struct Loaded: @unchecked Sendable { var image: NSImage? }

    private func load() {
        guard !isLoading, !wanted.isEmpty else { return }
        isLoading = true
        let (key, path) = wanted.removeFirst()
        let asked = rule()
        Task {
            let icon = await offMain {
                Loaded(image: asked?.mayFollow(path) == false ? nil : NSWorkspace.shared.icon(forFile: path.absolute))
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
