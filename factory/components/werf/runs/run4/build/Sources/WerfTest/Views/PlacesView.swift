import AppKit
import WerfCore

/// The row of buttons for the places (SC1). A folder can land on a button or between two.
final class PlacesView: NSView, NSDraggingSource {
    private let app: AppModel
    private var buttons: [TextPress] = []
    private var pool = Pool<String, TextPress>()
    private let more = TextPress()
    private var firstHidden = 0
    private var target: Int? { didSet { if target != oldValue { needsDisplay = true } } }

    init(_ app: AppModel) {
        self.app = app
        super.init(frame: .zero)
        clipsToBounds = true
        registerForDraggedTypes(DropReader.types + [DropReader.place])
        more.icon = .more
        more.name = app.texts["pane.pathMore.aria"]
        more.setAccessibilityIdentifier("places:more")
        more.onPress = { [weak self] in self?.showMore() }
        addSubview(more)
        setAccessibilityIdentifier("places")
        follow { [weak self] in self?.update() }
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    private func update() {
        pool.start()
        let hand = app.area == .places && app.showsHand ? app.hand : nil
        let open = app.tab.folder
        _ = app.dropLine
        buttons = app.places.enumerated().map { index, place in
            let button = pool.take(place.id, in: self) { TextPress() }
            let isMissing = app.missing.contains(place.folder)
            let name = ItemName.visible(place.name)
            button.text = isMissing ? "⚠ \(name)" : name
            button.name = isMissing ? app.texts["places.missing.aria", ["name": name]] : name
            button.toolTip = isMissing ? app.texts["places.missing.help", ["name": name]] : nil
            let isOpen = place.folder == open
            button.ink = Ink(font: isOpen ? Theme.bodyMedium : Theme.body, color: isMissing ? Theme.textDim : Theme.text)
            button.ink.isStruck = isMissing
            button.back = isOpen ? Theme.selection : Theme.control
            button.radius = Theme.Size.place / 2
            button.inset = Theme.Space.edge
            button.stateText = isOpen ? app.texts["state.on"] : nil
            button.isInHand = hand == index
            button.setAccessibilityIdentifier("places:\(index + 1)")
            button.onPress = { [app] in app.open(place) }
            button.onMenu = { [app] _ in Menus.place(app, place, index) }
            button.onDrag = { [weak self, weak button] in if let button { self?.startDrag(place, button, $0) } }
            button.needsDisplay = true
            return button
        }
        pool.finish()
        needsLayout = true
        needsDisplay = true
    }

    override func layout() {
        super.layout()
        var x = Theme.Space.edge
        let y = (bounds.height - Theme.Size.place) / 2
        firstHidden = buttons.count
        for (index, button) in buttons.enumerated() {
            let width = min(button.fittingWidth, 220)
            let isLast = index == buttons.count - 1
            if firstHidden == buttons.count, x + width > bounds.width - (isLast ? 8 : 44) { firstHidden = index }
            button.isHidden = index >= firstHidden
            button.frame = NSRect(x: x, y: y, width: width, height: Theme.Size.place)
            if !button.isHidden { x += width + Theme.Space.normal }
        }
        more.isHidden = firstHidden == buttons.count
        more.frame = NSRect(x: x, y: y, width: 28, height: Theme.Size.place)
    }

    private func showMore() {
        let menu = NSMenu()
        for (index, place) in app.places.enumerated().dropFirst(firstHidden) {
            menu.add(ItemName.visible(place.name), "places:\(index + 1)") { [app] in app.open(place) }
        }
        menu.open(at: NSPoint(x: more.frame.minX, y: more.frame.maxY), in: self)
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.window.setFill()
        dirtyRect.fill()
        Theme.line.setFill()
        NSRect(x: 0, y: bounds.height - 1, width: bounds.width, height: 1).fill()
        if case .places(let index) = app.dropLine {
            let x = buttons.indices.contains(index) ? buttons[index].frame.minX - 5 : (buttons.last { !$0.isHidden }?.frame.maxX ?? 6) + 3
            Theme.accent.setFill()
            NSRect(x: x, y: 5, width: 2, height: bounds.height - 10).fill()
            NSBezierPath(ovalIn: NSRect(x: x - 2, y: 2, width: 6, height: 6)).fill()
        }
        if let target, buttons.indices.contains(target) {
            Theme.accent.setStroke()
            let path = NSBezierPath(roundedRect: buttons[target].frame.insetBy(dx: -2, dy: -2), xRadius: 14, yRadius: 14)
            path.lineWidth = Theme.Outline.focus
            path.setLineDash([4, 3], count: 2, phase: 0)
            path.stroke()
        }
    }

    // MARK: Drag and drop (P8)

    private func startDrag(_ place: SavedFolder, _ button: TextPress, _ event: NSEvent) {
        let writer = NSPasteboardItem()
        writer.setString(place.id, forType: DropReader.place)
        let item = NSDraggingItem(pasteboardWriter: writer)
        item.setDraggingFrame(button.frame, contents: button.picture)
        beginDraggingSession(with: [item], event: event, source: self)
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .withinApplication ? .move : []
    }

    private enum Spot { case on(Int), gap(Int) }

    /// The outer 30% of a button means between two; its middle means into that folder.
    private func spot(_ drag: any NSDraggingInfo) -> Spot {
        let x = convert(drag.draggingLocation, from: nil).x
        let isPlace = drag.draggingPasteboard.types?.contains(DropReader.place) == true
        for (index, button) in buttons.enumerated() where !button.isHidden {
            if x < button.frame.minX { return .gap(index) }
            guard x <= button.frame.maxX else { continue }
            let part = (x - button.frame.minX) / button.frame.width
            if isPlace { return .gap(part < 0.5 ? index : index + 1) }
            return part < 0.3 ? .gap(index) : part > 0.7 ? .gap(index + 1) : .on(index)
        }
        return .gap(firstHidden)
    }

    override func draggingEntered(_ drag: any NSDraggingInfo) -> NSDragOperation { draggingUpdated(drag) }

    override func draggingUpdated(_ drag: any NSDraggingInfo) -> NSDragOperation {
        switch spot(drag) {
        case .on(let index):
            target = index
            if app.dropLine != nil { app.dropLine = nil }
            return DropReader.operation(drag, onto: app.places[index].folder, app)
        case .gap(let index):
            target = nil
            if app.dropLine != .places(index) { app.dropLine = .places(index) }
            let mask = drag.draggingSourceOperationMask
            return [.move, .copy, .generic, .link].first(where: mask.contains) ?? []
        }
    }

    override func draggingExited(_ drag: (any NSDraggingInfo)?) { clear() }
    override func draggingEnded(_ drag: any NSDraggingInfo) { clear() }
    private func clear() {
        target = nil
        if app.dropLine != nil { app.dropLine = nil }
    }

    override func performDragOperation(_ drag: any NSDraggingInfo) -> Bool {
        let spot = spot(drag)
        clear()
        app.isDropInside = true
        if let id = drag.draggingPasteboard.string(forType: DropReader.place) {
            if case .gap(let index) = spot { app.movePlace(id, before: index) }
            return true
        }
        let payload = DropReader.payload(drag)
        let key = DropReader.key
        guard !payload.isEmpty else { return false }
        let target: DropTarget =
            switch spot {
            case .on(let index): .folder(app.places[index].folder)
            case .gap(let index): .line(.places(index))
            }
        Task { [app] in await app.receive(payload, onto: target, key: key) }
        return true
    }

    // MARK: VoiceOver

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .group }
    override func accessibilityLabel() -> String? { app.texts["places.row.aria"] }
    override func accessibilityChildren() -> [Any]? { buttons.filter { !$0.isHidden } + (more.isHidden ? [] : [more]) }
}

extension NSView {
    /// How it looks now, for the picture under a drag.
    var picture: NSImage? {
        guard let bitmap = bitmapImageRepForCachingDisplay(in: bounds) else { return nil }
        cacheDisplay(in: bounds, to: bitmap)
        let image = NSImage(size: bounds.size)
        image.addRepresentation(bitmap)
        return image
    }
}
