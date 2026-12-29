import AppKit
import QuartzCore
import WerfCore

/// The boat at the bottom of the sidebar, with what is on board and "Launch" (SC10).
final class BoatView: NSView {
    private let app: AppModel
    private let image = PicturePress()
    private let load = TextPress()
    private let launch = TextPress()
    private var isTarget = false { didSet { if isTarget != oldValue { needsDisplay = true } } }
    private var rocks = 0
    /// In a low window the picture goes (7.2).
    var isLow = false { didSet { if isLow != oldValue { needsLayout = true } } }

    static func height(isLow: Bool) -> CGFloat { isLow ? 34 : Theme.Size.boat.height + 58 }

    init(_ app: AppModel) {
        self.app = app
        super.init(frame: .zero)
        clipsToBounds = true
        registerForDraggedTypes(DropReader.types)
        image.setAccessibilityIdentifier("boat.picture")
        image.onPress = { app.togglePanel(.boat) }
        load.setAccessibilityIdentifier("boat.load")
        load.onPress = { app.togglePanel(.boat) }
        launch.radius = Theme.Space.edge
        launch.setAccessibilityIdentifier("boat.launch")
        launch.onPress = { [weak self] in self?.showLaunchMenu() }
        for view in [image, load, launch] { addSubview(view) }
        rocks = app.boat.rocks
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityIdentifier("boat")
        follow { [weak self] in self?.update() }
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    private func update() {
        let texts = app.texts
        let isLoaded = !app.boat.items.isEmpty
        image.show(app.boat.depth)
        image.name = texts[app.boatLine]
        load.name = texts[app.boatLine]
        load.ink = Ink(font: Theme.small, color: Theme.Sidebar.text, alignment: .center, breaks: .byTruncatingTail)
        load.hoverBack = Theme.Sidebar.hover
        launch.back = Theme.accent
        launch.ink = Ink(font: Theme.smallBold, color: Theme.onAccent, alignment: .center)
        launch.name = texts["boat.launch"]
        launch.isHidden = !isLoaded
        let controls = [load, launch].filter { !$0.isHidden }.map { button in
            ControlRef(id: button.accessibilityIdentifier(), press: { [weak button] in button?.onPress() })
        }
        if app.controls[.boat] != controls { app.controls[.boat] = controls }
        let hand = app.area == .boat && app.showsHand ? min(app.hand, controls.count - 1) : nil
        load.isInHand = hand == 0
        launch.isInHand = hand == 1
        setAccessibilityLabel(texts["boat.aria"])
        setAccessibilityValue(texts[app.boatLine])
        if app.boat.rocks != rocks {
            rocks = app.boat.rocks
            image.rock()
        }
        load.needsDisplay = true
        launch.needsDisplay = true
        needsLayout = true
    }

    override func layout() {
        super.layout()
        image.isHidden = isLow
        let button = launch.fittingWidth + 14
        if isLow {
            launch.frame = NSRect(x: bounds.width - button - 10, y: 5, width: button, height: 24)
            load.frame = NSRect(x: 6, y: 5, width: max((launch.isHidden ? bounds.width : launch.frame.minX) - 12, 0), height: 24)
            load.ink.alignment = .left
            return
        }
        let size = Theme.Size.boat
        let width = min(size.width, bounds.width - 12)
        image.frame = NSRect(x: (bounds.width - width) / 2, y: 0, width: width, height: size.height)
        load.frame = NSRect(x: 6, y: size.height + 2, width: bounds.width - 12, height: 22)
        launch.frame = NSRect(x: (bounds.width - button) / 2, y: size.height + 27, width: button, height: 24)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard isTarget else { return }
        Theme.accent.setStroke()
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 4, dy: 2), xRadius: Theme.Radius.row, yRadius: Theme.Radius.row)
        path.lineWidth = Theme.Outline.focus
        path.setLineDash([4, 3], count: 2, phase: 0)
        path.stroke()
    }

    func showLaunchMenu() {
        let menu = Menus.launch(app)
        // The menu goes up when there is no room below.
        menu.open(at: NSPoint(x: launch.frame.minX, y: launch.frame.maxY + 2), in: self)
    }

    override func menu(for event: NSEvent) -> NSMenu? { app.boat.items.isEmpty ? nil : Menus.launch(app) }

    override func accessibilityChildren() -> [Any]? { [image, load, launch].filter { !$0.isHidden } }

    // MARK: Drops

    override func draggingEntered(_ drag: any NSDraggingInfo) -> NSDragOperation {
        guard DropReader.hasFiles(drag) else { return [] }
        isTarget = true
        return DropReader.link(drag)
    }
    override func draggingUpdated(_ drag: any NSDraggingInfo) -> NSDragOperation { isTarget ? DropReader.link(drag) : [] }
    override func draggingExited(_ drag: (any NSDraggingInfo)?) { isTarget = false }
    override func draggingEnded(_ drag: any NSDraggingInfo) { isTarget = false }
    override func performDragOperation(_ drag: any NSDraggingInfo) -> Bool {
        let items = DropReader.payload(drag).files
        guard !items.isEmpty else { return false }
        app.isDropInside = true
        app.putOnBoat(items)
        return true
    }
}

/// One of the six pictures. The next one fades in, and the boat rocks when something comes on board.
private final class PicturePress: Press {
    private var depth: BoatDepth?
    private let image = CALayer()

    private static let pictures = Dictionary(uniqueKeysWithValues: BoatDepth.allCases.map { ($0, Theme.picture($0.picture)) })
    private var isStill: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        image.contentsGravity = .resizeAspect
        layer?.addSublayer(image)
        role = .image
    }

    required init?(coder: NSCoder) { nil }

    func show(_ new: BoatDepth) {
        guard new != depth else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if depth != nil, !isStill {
            let fade = CATransition()
            fade.type = .fade
            fade.duration = 0.4
            image.add(fade, forKey: "fade")
        }
        depth = new
        let scale = window?.backingScaleFactor ?? 2
        image.contentsScale = scale
        image.contents = Self.pictures[new]??.layerContents(forContentsScale: scale)
        CATransaction.commit()
    }

    func rock() {
        guard !isStill else { return }
        let rocking = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        rocking.values = [0, 0.05, -0.04, 0.02, 0]
        rocking.duration = 0.9
        image.add(rocking, forKey: "rock")
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        image.frame = bounds
        CATransaction.commit()
    }

    override func draw(_ dirtyRect: NSRect) {}
}

extension BoatDepth {
    var picture: String {
        switch self {
        case .empty: "boat-empty"
        case .upTo10MB: "boat-10mb"
        case .upTo100MB: "boat-100mb"
        case .upTo1GB: "boat-1gb"
        case .upTo10GB: "boat-10gb"
        case .more: "boat-more"
        }
    }
}
