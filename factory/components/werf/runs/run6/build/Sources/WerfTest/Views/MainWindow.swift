import AppKit
import QuickLookUI
import SwiftUI
import UniformTypeIdentifiers
import WerfCore

/// The one window of Werf (SC1). Closing it only hides it.
final class MainWindow: NSWindow, NSWindowDelegate {
    private let app: AppModel
    let root: RootView
    private(set) var settings: NSWindow?

    init(_ app: AppModel) {
        self.app = app
        root = RootView(app)
        let most = NSScreen.main?.visibleFrame.size ?? Theme.Size.window
        let least = Theme.Size.windowLeast
        let size = NSSize(
            width: max(min(app.window.size.width, most.width), least.width),
            height: max(min(app.window.size.height, most.height), least.height))
        super.init(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        title = "Werf"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isReleasedWhenClosed = false
        isRestorable = false
        tabbingMode = .disallowed
        collectionBehavior = [.fullScreenPrimary]
        contentMinSize = least
        contentView = root
        delegate = self
        center()
        follow { [weak self] in self?.dress() }
    }

    /// The colours of the theme, in every window that is open. Nothing moves (US-32).
    private func dress() {
        for window in [self, settings].compactMap({ $0 }) {
            window.backgroundColor = Theme.window
            window.appearance = Theme.appearance
        }
        attachedSheet?.appearance = Theme.appearance
        _ = Theme.Sidebar.picture
        func redraw(_ view: NSView) {
            view.needsDisplay = true
            for part in view.subviews { redraw(part) }
        }
        redraw(root)
    }

    // MARK: Showing and closing (6.11)

    func show() {
        // The plain call only works when macOS thinks that the user asked for it.
        NSApp.activate(ignoringOtherApps: true)
        if isMiniaturized { deminiaturize(nil) }
        makeKeyAndOrderFront(nil)
    }

    func hide() {
        app.closeLook()
        orderOut(nil)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        hide()
        return false
    }

    func windowDidResize(_ notification: Notification) {
        guard !styleMask.contains(.fullScreen), isVisible else { return }
        let size = contentLayoutRect.width > 0 ? root.frame.size : frame.size
        app.window.size = (size.width, size.height)
        app.windowChanged()
    }

    // MARK: Keys and clicks

    /// The fields that the model asked for are there before the next key.
    func settle() { root.settle() }

    /// Before the view under the pointer gets a click: what is typed elsewhere ends.
    func willClick(_ event: NSEvent) {
        guard let hit = root.hitTest(root.superview?.convert(event.locationInWindow, from: nil) ?? event.locationInWindow) else { return }
        if hit.isDescendant(of: root.bar) { return }
        // A list ends the bar and the name field itself.
        if !(hit is ListView), !isInField(hit) {
            app.closeBarForClick()
            for pane in root.panes.values { pane.list.finishRename() }
            if firstResponder is NSText { makeFirstResponder(nil) }
        } else if hit is ListView, firstResponder is NSText, app.bar == nil, app.tab.renaming == nil {
            makeFirstResponder(nil)
        }
    }

    private func isInField(_ view: NSView) -> Bool {
        sequence(first: view, next: \.superview).contains { $0 is NSTextField || $0 is NSTextView || $0 is RenameField }
    }

    // MARK: Quick Look (SC8)

    nonisolated override func acceptsPreviewPanelControl(_ panel: QLPreviewPanel!) -> Bool {
        MainActor.assumeIsolated { app.look != nil }
    }
    nonisolated override func beginPreviewPanelControl(_ panel: QLPreviewPanel!) {
        MainActor.assumeIsolated {
            let panel = QLPreviewPanel.shared()
            panel?.dataSource = app.look
            panel?.delegate = app.look
        }
    }
    nonisolated override func endPreviewPanelControl(_ panel: QLPreviewPanel!) {
        MainActor.assumeIsolated { app.look?.wasClosed() }
    }

    // MARK: Menus that a key or the one bar opens

    private var activePane: PaneView { root.panes[app.active]! }

    func showContextMenu() {
        switch app.area {
        case .left, .right: activePane.list.showContextMenu()
        case .sidebar: root.sidebar.showContextMenu()
        case .boat: if !app.boat.items.isEmpty { root.sidebar.showLaunchMenu() }
        case .places:
            if let place = app.placeInHand {
                Menus.place(app, place, app.hand).open(at: NSPoint(x: 20, y: root.places.bounds.maxY), in: root.places)
            }
        default: break
        }
    }

    func showOpenWith() { activePane.list.openAtHand(Menus.openWith(app, "context")) }

    func showMenu(_ command: Command) {
        switch command {
        case .columns: activePane.list.openAtHand(Menus.columns(app, app.active))
        case .sortBy: activePane.list.openAtHand(Menus.order(app, app.active))
        case .launch:
            if app.window.showsSidebar { root.sidebar.showLaunchMenu() } else { Menus.launch(app).open(at: NSPoint(x: 20, y: 60), in: root) }
        case .changes: Menus.sessionsWithChanges(app).open(at: NSPoint(x: root.bounds.midX, y: 120), in: root)
        case .arrangeBy: activePane.list.openAtHand(Menus.arrange(app))
        case .sections: Menus.sections(app, nil).open(at: NSPoint(x: 20, y: 60), in: root)
        default: break
        }
    }

    // MARK: The text of the preview

    var previews: [PreviewView] {
        func all(_ view: NSView) -> [PreviewView] {
            if view.isHidden { return [] }
            return (view as? PreviewView).map { [$0] } ?? view.subviews.flatMap(all)
        }
        return all(root)
    }
    /// The text that is drawn for a preview, wherever it stands.
    func text(of model: PreviewModel) -> String? {
        if model.role == .look { return app.look?.text }
        return previews.first { $0.model === model }?.text
    }
    func copyPreviewText() { for one in previews { one.copyText() } }
    func selectPreviewText() { for one in previews { one.selectText() } }

    func showShare(_ items: [ItemPath]) {
        let list = activePane.list
        app.world.share(items, from: list, at: list.placeInHand)
    }

    // MARK: Windows of macOS

    func chooseApp(_ items: [ItemPath]) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(filePath: "/Applications")
        panel.message = app.texts["cmd.openWith"]
        panel.beginSheetModal(for: self) { [app] answer in
            guard answer == .OK, let url = panel.url else { return }
            for item in items { app.openFile(item, with: url) }
        }
    }

    func choosePlace() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.directoryURL = app.home.url
        panel.message = app.texts["set.placeAdd"]
        panel.prompt = app.texts["cmd.addPlace"]
        let window = settings?.isVisible == true ? settings! : self
        panel.beginSheetModal(for: window) { [app] answer in
            if answer == .OK, let folder = panel.url.flatMap({ ItemPath($0) }) { Task { await app.addPlace(folder) } }
        }
    }

    /// The picture behind the sidebar. Werf keeps a small copy (US-32).
    func choosePicture() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.directoryURL = app.home.appending("Pictures").url
        panel.message = app.texts["set.picture"]
        let window = settings?.isVisible == true ? settings! : self
        panel.beginSheetModal(for: window) { [app] answer in if answer == .OK, let file = panel.url { app.usePicture(file) } }
    }

    func showShareLog() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "Werf log.jsonl"
        panel.directoryURL = app.home.url
        panel.message = app.texts["log.about"]
        panel.beginSheetModal(for: self) { [app] answer in
            guard answer == .OK, let url = panel.url else { return }
            do {
                try app.log.contents().write(to: url, options: .atomic)
            } catch {
                app.notice("log.failed", ["reason": app.texts[Reasons.message(.noAccess, nil, .init())]])
            }
        }
    }

    func showSettings(_ tab: SettingsTab? = nil) {
        if let tab { app.settingsTab = tab }
        // The view stays while its window is closed, so the tab is told that it opens again (WRF-R102).
        if settings != nil, app.settingsTab == .plugins { Task { [app] in await app.readPlugins() } }
        let window = settings ?? makeSettings()
        settings = window
        app.checkNotifications()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    private func makeSettings() -> NSWindow {
        let window = SettingsWindow(
            contentRect: NSRect(origin: .zero, size: Theme.Size.settings), styleMask: [.titled, .closable], backing: .buffered,
            defer: false)
        window.title = app.texts["set.title"]
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.appearance = Theme.appearance
        window.backgroundColor = Theme.window
        window.setAccessibilityIdentifier("settings")
        // A closing window that fades would take the next click.
        window.animationBehavior = .none
        window.contentView = NSHostingView(rootView: SettingsView(app: app))
        window.onClose = { [app] in app.stopRecording() }
        window.center()
        return window
    }
}

final class SettingsWindow: NSWindow {
    var onClose: () -> Void = {}
    override func close() {
        makeFirstResponder(nil)
        onClose()
        super.close()
    }
    override func cancelOperation(_ sender: Any?) { close() }
}

/// Where each part of the window stands. The widths come from the core.
final class RootView: NSView {
    private let app: AppModel
    let panes: [Side: PaneView]
    let places: PlacesView
    let sidebar: SidebarView
    let bar: BarView
    private let toolbar: NSHostingView<ToolbarView>
    private var bottom: NSHostingView<BottomView>
    private let toast: PassingHost<ToastView>
    private let panel: PassingHost<PanelView>
    private let divider = Edge()
    let compare: CompareView
    private let sideEdge = Edge()
    private let lower: LowerView
    private let lowerEdge = Edge(isLevel: true)
    private let preview: PreviewView
    private let previewEdge = Edge()
    private var bottomHeight = Theme.Size.status

    init(_ app: AppModel) {
        self.app = app
        panes = [.left: PaneView(app, .left), .right: PaneView(app, .right)]
        compare = CompareView(app, panes)
        places = PlacesView(app)
        sidebar = SidebarView(app)
        bar = BarView(app)
        lower = LowerView(app)
        preview = PreviewView(app, app.preview, isOn: { app.previewIsDrawn }) { .preview }
        toolbar = NSHostingView(rootView: ToolbarView(app: app))
        bottom = NSHostingView(rootView: BottomView(app: app) { _ in })
        toast = PassingHost(rootView: ToastView(app: app))
        panel = PassingHost(rootView: PanelView(app: app))
        super.init(frame: .zero)
        clipsToBounds = true
        for host in [toolbar, bottom, toast, panel] as [NSView] {
            (host as? any Sized)?.stopSizing()
        }
        bottom.rootView = BottomView(app: app) { [weak self] height in
            guard let self, height != bottomHeight, height > 0 else { return }
            bottomHeight = height
            needsLayout = true
        }
        let texts = app.texts
        divider.name = texts["pane.divider.aria"]
        divider.setAccessibilityIdentifier("divider")
        divider.onDrag = { [weak self] in self?.dragDivider(to: $0) }
        compare.onDrag = { [weak self] in if let self { dragDivider(to: $0 - dividerWidth / 2) } }
        divider.onReset = { app.run(.equalPanes) }
        divider.onStep = { [weak self] step in
            guard let self else { return }
            dragDivider(to: panes[.left]!.frame.maxX + step * (room - sidebarWidth - dividerWidth))
        }
        sideEdge.name = texts["side.edge.aria"]
        sideEdge.setAccessibilityIdentifier("sidebar.edge")
        sideEdge.onDrag = { [weak self] in self?.dragSidebar(to: $0 + 3) }
        sideEdge.onReset = { [weak self] in self?.dragSidebar(to: WindowLayout.sidebarAtStart) }
        sideEdge.onStep = { [weak self] in
            guard let self else { return }
            dragSidebar(to: sidebarWidth + $0 * bounds.width)
        }
        lowerEdge.name = texts["low.edge.aria"]
        lowerEdge.setAccessibilityIdentifier("lower.edge")
        lowerEdge.onDrag = { [weak self] in self?.dragLower(to: $0 + 3) }
        lowerEdge.onReset = {
            app.lower.area.height = nil
            app.windowChanged()
        }
        lowerEdge.onStep = { [weak self] in
            guard let self else { return }
            dragLower(to: lower.frame.minY - $0 * lowerRoom)
        }
        previewEdge.name = texts["look.edge.aria"]
        previewEdge.setAccessibilityIdentifier("preview.edge")
        previewEdge.onDrag = { [weak self] in if let self { dragPreview(to: bounds.width - $0 - 3) } }
        previewEdge.onReset = { [weak self] in self?.dragPreview(to: WindowLayout.previewAtStart) }
        previewEdge.onStep = { [weak self] in if let self { dragPreview(to: preview.frame.width - $0 * bounds.width) } }
        for view in [
            toolbar, places, sidebar, panes[.left]!, panes[.right]!, divider, compare, preview, previewEdge, sideEdge, lower, lowerEdge, bottom, toast, panel, bar,
        ] as [NSView] {
            addSubview(view)
        }
        follow { [weak self] in self?.update() }
        follow { [weak self] in self?.giveKeyboard() }
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    private func update() {
        _ = app.window.layout
        _ = (app.lower.area.height, app.comparing != nil)
        lower.isHidden = !app.lower.area.isShown
        lowerEdge.isHidden = !app.lower.area.isShown
        sidebar.isHidden = !app.window.showsSidebar
        sideEdge.isHidden = !app.window.showsSidebar
        places.isHidden = !app.window.showsPlaces
        panes[.right]!.isHidden = !app.window.showsSecondPane
        divider.isHidden = !app.window.showsSecondPane
        preview.isHidden = !app.previewIsDrawn
        previewEdge.isHidden = !app.previewIsDrawn
        _ = app.window.showsPreview
        toast.isHidden = app.toast == nil
        panel.isHidden = app.panel == nil
        needsLayout = true
    }

    func settle() {
        bar.sync()
        for pane in panes.values { pane.list.settle() }
        giveKeyboard()
    }

    /// A program that has the keyboard also gets what macOS makes of the keys, such as accents.
    private func giveKeyboard() {
        let screen = app.lowerTabInHand.flatMap { $0.isLive ? $0.screen : nil }
        let isFree = app.bar == nil && app.panel == nil && !app.isEditingText
        guard let window else { return }
        if let screen, isFree, screen.window === window {
            if window.firstResponder !== screen { window.makeFirstResponder(screen) }
        } else if screen == nil, window.firstResponder is TerminalScreen {
            window.makeFirstResponder(nil)
        }
    }

    // MARK: Layout

    /// Narrower while the marks of "Compare" stand on it.
    private var dividerWidth: CGFloat { app.comparing == nil ? Theme.Size.divider : Theme.Size.dividerMarks }
    private var sidebarWidth: CGFloat { sidebar.isHidden ? 0 : sidebar.frame.width }

    override func layout() {
        super.layout()
        placeLights()
        let state = app.window
        // In a window that is too narrow for all, the preview waits until there is room.
        let looking = state.showsPreview
            ? state.layout.previewWidth(
                total: bounds.width, divider: dividerWidth, showsSidebar: state.showsSidebar, showsBoth: state.showsSecondPane) : nil
        if app.previewIsDrawn != (looking != nil) {
            app.previewIsDrawn = looking != nil
            if looking == nil, app.area == .preview { app.area = Area(app.active) }
        }
        room = bounds.width - (looking ?? 0)
        let widths = state.layout.widths(
            total: room, divider: dividerWidth, showsSidebar: state.showsSidebar, showsBoth: state.showsSecondPane)
        let side = widths.sidebar
        let rest = bounds.width - side
        sidebar.frame = NSRect(x: 0, y: 0, width: side, height: bounds.height)
        sideEdge.frame = NSRect(x: side - 3, y: 0, width: 6, height: bounds.height)
        toolbar.frame = NSRect(x: side, y: 0, width: rest, height: Theme.Size.toolbar)
        var top = Theme.Size.toolbar
        if state.showsPlaces {
            places.frame = NSRect(x: side, y: top, width: rest, height: Theme.Size.places)
            top += Theme.Size.places
        }
        let floor = max(bounds.height - bottomHeight, top + 100)
        lowerRoom = floor - top
        var end = floor
        if app.lower.area.isShown {
            let height = app.lower.area.height(in: lowerRoom)
            end -= height
            lower.frame = NSRect(x: side, y: end, width: rest, height: height)
            lowerEdge.frame = NSRect(x: side, y: end - 3, width: rest, height: 6)
            lowerEdge.share = lowerRoom > 0 ? height / lowerRoom : 0
        }
        panes[.left]!.frame = NSRect(x: side, y: top, width: widths.left, height: end - top)
        divider.frame = NSRect(x: side + widths.left, y: top, width: dividerWidth, height: end - top)
        panes[.right]!.frame = NSRect(x: divider.frame.maxX, y: top, width: widths.right, height: end - top)
        compare.frame = NSRect(x: side, y: top, width: room - side, height: end - top)
        compare.strip = NSRect(x: widths.left, y: 0, width: dividerWidth, height: end - top)
        if let looking {
            preview.frame = NSRect(x: room, y: top, width: looking, height: end - top)
            previewEdge.frame = NSRect(x: room - 3, y: top, width: 6, height: end - top)
            previewEdge.share = bounds.width > 0 ? looking / bounds.width : 0
        }
        // The bottom may grow, so it has room above it that lets clicks through.
        bottom.frame = NSRect(x: side, y: bounds.height - bottomHeight, width: rest, height: bottomHeight)
        let over = NSRect(x: side, y: Theme.Size.toolbar, width: rest, height: floor - Theme.Size.toolbar)
        panel.frame = over
        toast.frame = NSRect(x: max(side, bounds.width - Theme.Size.toast.width), y: floor - Theme.Size.toast.height, width: min(Theme.Size.toast.width, rest), height: Theme.Size.toast.height)
        let width = min(Theme.Size.oneBar, rest - 24)
        bar.frame = NSRect(
            x: side + (rest - width) / 2, y: Theme.Size.toolbar - 6, width: width,
            height: min(BarView.fieldHeight + bar.listHeight, bounds.height - Theme.Size.toolbar))
        divider.share = state.layout.leftShare
        sideEdge.share = bounds.width > 0 ? side / bounds.width : 0
    }

    /// The three buttons of the window stand in the middle of the height of the toolbar.
    private func placeLights() {
        guard let window, !window.styleMask.contains(.fullScreen) else { return }
        let buttons = [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton].compactMap(window.standardWindowButton)
        guard let bar = buttons.first?.superview, let box = bar.superview, let frame = box.superview else { return }
        let height = Theme.Size.toolbar
        box.frame = NSRect(x: 0, y: frame.bounds.height - height, width: frame.bounds.width, height: height)
        bar.frame = box.bounds
        for (index, button) in buttons.enumerated() {
            button.setFrameOrigin(NSPoint(x: 14 + CGFloat(index) * 20, y: (height - button.frame.height) / 2))
        }
    }

    private func dragDivider(to x: CGFloat) {
        let both = room - sidebarWidth - dividerWidth
        app.window.layout.dragDivider(toLeftWidth: x - sidebarWidth, both: both)
        app.windowChanged()
    }

    /// The width without the preview.
    private var room: CGFloat = 0
    /// The width of the preview; nothing while it is not drawn.
    var previewWidth: CGFloat? { app.previewIsDrawn ? preview.frame.width : nil }

    private func dragPreview(to width: CGFloat) {
        app.window.layout.dragPreview(
            to: width, total: bounds.width, divider: dividerWidth, showsSidebar: app.window.showsSidebar, showsBoth: app.window.showsSecondPane)
        app.windowChanged()
    }

    private var lowerRoom: CGFloat = 0
    /// The height of the lower area, and the width of each half.
    var lowerSizes: (height: CGFloat, widths: [CGFloat]) { (lower.frame.height, lower.widths) }

    private func dragLower(to y: CGFloat) {
        app.lower.area.drag(top: lower.frame.maxY - y, in: lowerRoom)
        app.windowChanged()
    }

    private func dragSidebar(to width: CGFloat) {
        app.window.layout.dragSidebar(
            to: width, total: room, divider: dividerWidth, showsBoth: app.window.showsSecondPane)
        app.windowChanged()
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.window.setFill()
        dirtyRect.fill()
    }
}

private protocol Sized { func stopSizing() }
extension NSHostingView: Sized {
    /// The window decides the sizes, not the contents.
    fileprivate func stopSizing() {
        sizingOptions = []
        safeAreaRegions = []
    }
}

/// A view over the panes that only takes the clicks on what it shows.
final class PassingHost<Content: View>: NSHostingView<Content> {
    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        return hit === self ? (isOverContent(point) ? hit : nil) : hit
    }

    private func isOverContent(_ point: NSPoint) -> Bool { subviews.contains { $0.frame.contains(convert(point, from: superview)) } }
}
