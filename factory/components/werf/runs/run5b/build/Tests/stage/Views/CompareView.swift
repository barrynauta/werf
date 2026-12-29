import AppKit
import WerfCore

/// The marks between the two panes (US-35, SCREENS 9.2). It lies over both panes, but takes only the clicks on
/// its marks and its button; everything else goes to what is below it.
final class CompareView: NSView {
    private let app: AppModel
    private let panes: [Side: PaneView]
    private let button = TextPress()
    private let bubble = Bubble()
    private var pool = Pool<String, MarkPress>()
    private var shown: [MarkPress] = []
    /// Where the divider is, in this view.
    var strip = NSRect.zero { didSet { if strip != oldValue { needsLayout = true; needsDisplay = true } } }
    /// A drag that began on a mark moves the divider (US-35/AC12).
    var onDrag: (CGFloat) -> Void = { _ in }

    init(_ app: AppModel, _ panes: [Side: PaneView]) {
        self.app = app
        self.panes = panes
        super.init(frame: .zero)
        setAccessibilityRole(.group)
        setAccessibilityIdentifier("compare")
        button.setAccessibilityIdentifier("compare.button")
        button.radius = 12
        button.onPress = { app.compareFolders() }
        bubble.setAccessibilityIdentifier("compare.text")
        addSubview(button)
        addSubview(bubble)
        for pane in panes.values {
            pane.plain.onPlaces = { [weak self] in self?.needsLayout = true }
            if let clip = pane.plain.enclosingScrollView?.contentView {
                NotificationCenter.default.addObserver(self, selector: #selector(moved), name: NSView.boundsDidChangeNotification, object: clip)
                clip.postsFrameChangedNotifications = true
                NotificationCenter.default.addObserver(self, selector: #selector(moved), name: NSView.frameDidChangeNotification, object: clip)
            }
        }
        follow { [weak self] in self?.update() }
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        return hit === self || hit === bubble ? nil : hit
    }

    @objc private func moved() { if app.comparing != nil { needsLayout = true } }

    private func update() {
        let isOn = app.comparing != nil
        _ = (app.comparing?.marks, app.markInHand, app.area, app.active, app.showsHand)
        isHidden = !app.window.showsSecondPane || !isOn && app.looksAlike == nil
        setAccessibilityLabel(isOn ? app.texts["cmp.area.aria"] : "")
        button.text = app.texts["cmp.button"]
        button.name = app.texts[isOn ? "cmp.off.aria" : "cmp.button.aria", ["n": app.texts.number(app.looksAlike ?? 0)]]
        button.toolTip = button.name
        button.back = isOn ? Theme.accent : Theme.control
        button.ink = Ink(font: Theme.bodyMedium, color: isOn ? Theme.onAccent : Theme.text, alignment: .center)
        button.needsDisplay = true
        needsLayout = true
        needsDisplay = true
    }

    // MARK: Where the marks stand

    /// The middle of the rows that are in view, by the name in the list.
    private func rows(_ side: Side) -> [String: CGFloat] {
        guard let list = panes[side]?.list else { return [:] }
        let seen = list.visibleRect
        return Dictionary(
            list.inView.compactMap { entry, rect in
                rect.midY >= seen.minY && rect.midY <= seen.maxY ? (entry.name, convert(NSPoint(x: 0, y: rect.midY), from: list).y) : nil
            }) { first, _ in first }
    }

    override func layout() {
        super.layout()
        let width = button.fittingWidth + 8
        let isOn = app.comparing != nil
        // Halfway while it offers, and below the marks while they are in view.
        button.frame = NSRect(
            x: strip.midX - width / 2, y: isOn ? strip.maxY - 24 - Theme.Space.edge : strip.midY - 12, width: width, height: 24).integral
        pool.start()
        shown = []
        if let comparing = app.comparing {
            let places = [Side.left: rows(.left), .right: rows(.right)]
            let size = Theme.Size.mark
            for mark in comparing.marks {
                let left = mark.left.flatMap { places[.left]![$0.name] }
                let right = mark.right.flatMap { places[.right]![$0.name] }
                guard let y = left ?? right, y + size / 2 < button.frame.minY else { continue }
                let one = pool.take(mark.id, in: self) { MarkPress() }
                one.use(mark, app, (left, right))
                one.onPress = { [app] in app.press(mark) }
                one.onDrag = nil
                one.onMove = { [weak self] in self?.onDrag($0) }
                one.onPointer = { [weak self] in self?.pointerChanged() }
                one.isInHand = app.area == .compare && app.markInHand == mark.id
                one.frame = NSRect(x: strip.midX - size / 2, y: (y - size / 2).rounded(), width: size, height: size)
                shown.append(one)
            }
            // Two marks at one height stand next to each other, each at its own side.
            let byHeight = shown.sorted { $0.frame.minY < $1.frame.minY }
            for (one, next) in zip(byHeight, byHeight.dropFirst()) where next.frame.minY - one.frame.minY < size - 4 {
                for mark in [one, next] {
                    let half = strip.width / 2
                    mark.frame.origin.x = mark.isLeft ? strip.minX : strip.midX
                    mark.frame.size.width = half
                }
            }
        }
        pool.finish()
        layoutBubble()
        needsDisplay = true
    }

    private var pointed: MarkPress? { shown.first(where: \.isUnderPointer) ?? shown.first(where: \.isInHand) }

    private func pointerChanged() {
        layoutBubble()
        needsDisplay = true
    }

    private func layoutBubble() {
        guard let mark = pointed, let what = mark.mark else { return bubble.isHidden = true }
        let message = app.text(of: what)
        bubble.text = app.texts[message]
        bubble.isHidden = false
        let size = bubble.size(within: min(Theme.Size.markText, bounds.width - 2 * Theme.Space.edge))
        let x = min(max(strip.midX - size.width / 2, Theme.Space.edge), bounds.width - size.width - Theme.Space.edge)
        let below = mark.frame.maxY + Theme.Space.normal
        // Under the mark, or above it where no room is left.
        let y = below + size.height < button.frame.minY ? below : mark.frame.minY - Theme.Space.normal - size.height
        bubble.frame = NSRect(x: x, y: max(y, 0), width: size.width, height: size.height).integral
        addSubview(bubble, positioned: .above, relativeTo: nil)
    }

    // MARK: Drawing

    override func draw(_ dirtyRect: NSRect) {
        guard app.comparing != nil else { return }
        Theme.control.withAlphaComponent(0.5).setFill()
        strip.fill()
        if let one = pointed {
            Theme.accent.setStroke()
            let path = NSBezierPath()
            path.lineWidth = Theme.Outline.focus
            let y = one.frame.midY
            if let left = one.rows.left {
                path.move(to: NSPoint(x: strip.minX - Theme.Space.normal, y: left))
                path.line(to: NSPoint(x: one.frame.minX, y: y))
            }
            if let right = one.rows.right {
                path.move(to: NSPoint(x: strip.maxX + Theme.Space.normal, y: right))
                path.line(to: NSPoint(x: one.frame.maxX, y: y))
            }
            path.stroke()
        }
        #if WERF_TEST
        if app.comparing?.comparison != nil { Probe.drawn() }
        #endif
    }

    /// What a test asks: the middle of a mark in points from the top of the window.
    var state: [(name: String, what: String, y: CGFloat, hasLine: Bool)] {
        layoutSubtreeIfNeeded()
        return shown.map { one in
            (one.mark?.name ?? "", one.mark?.what.rawValue ?? "", convert(NSPoint(x: 0, y: one.frame.midY), to: superview).y, one === pointed)
        }
    }
}

/// One mark: an arrow to the side that misses the item, or "not equal".
private final class MarkPress: Press {
    private(set) var mark: Comparison.Mark?
    private(set) var rows: (left: CGFloat?, right: CGFloat?) = (nil, nil)
    private var icon = Theme.Icon.differs
    var onMove: (CGFloat) -> Void = { _ in }
    var onPointer: () -> Void = {}
    private var from: NSPoint?
    private var moves = false
    /// The mark belongs to a row at the left.
    var isLeft: Bool { mark?.left != nil }

    func use(_ mark: Comparison.Mark, _ app: AppModel, _ rows: (CGFloat?, CGFloat?)) {
        self.rows = rows
        let text = app.texts[app.text(of: mark)]
        guard self.mark != mark || name != text else { return }
        self.mark = mark
        icon = mark.what == .onlyLeft ? .toRight : mark.what == .onlyRight ? .toLeft : .differs
        name = text
        setAccessibilityIdentifier("compare.mark:\(mark.name)")
        needsDisplay = true
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        onPointer()
    }
    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        onPointer()
    }

    override func mouseDown(with event: NSEvent) {
        super.mouseDown(with: event)
        (from, moves) = (event.locationInWindow, false)
    }

    /// A drag is for the divider and never copies (US-35/AC12).
    override func mouseDragged(with event: NSEvent) {
        guard let from else { return }
        if abs(event.locationInWindow.x - from.x) > 3 { moves = true }
        if moves { onMove(event.locationInWindow.x) }
    }

    override func mouseUp(with event: NSEvent) {
        from = nil
        if !moves { super.mouseUp(with: event) }
    }

    override func draw(_ dirtyRect: NSRect) {
        let isPointed = isUnderPointer || isInHand
        let box = bounds.insetBy(dx: 1, dy: 1)
        let shape = NSBezierPath(roundedRect: box, xRadius: 5, yRadius: 5)
        Theme.control.setFill()
        shape.fill()
        if isPointed {
            Theme.accent.setStroke()
            shape.lineWidth = isInHand ? Theme.Outline.focus : 1
            shape.stroke()
        }
        let size: CGFloat = bounds.width < Theme.Size.mark ? 9 : 11
        guard let image = icon.image(size, isPointed || icon == .differs ? Theme.accent : Theme.text) else { return }
        image.draw(
            in: NSRect(
                x: bounds.midX - image.size.width / 2, y: bounds.midY - image.size.height / 2, width: image.size.width, height: image.size.height),
            from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
}

/// The text at a mark, in the colours of a message.
private final class Bubble: NSView {
    private let label = NSTextField(wrappingLabelWithString: "")
    var text = "" { didSet { if text != oldValue { label.stringValue = text } } }

    init() {
        super.init(frame: .zero)
        label.isSelectable = false
        label.setAccessibilityElement(false)
        addSubview(label)
        isHidden = true
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    func size(within width: CGFloat) -> NSSize {
        label.font = Theme.body
        label.textColor = Theme.messageText
        let inset = Theme.Space.edge
        label.preferredMaxLayoutWidth = width - 2 * inset
        let need = label.sizeThatFits(NSSize(width: width - 2 * inset, height: 400))
        label.frame = NSRect(x: inset, y: Theme.Space.normal, width: ceil(need.width), height: ceil(need.height))
        return NSSize(width: ceil(need.width) + 2 * inset, height: ceil(need.height) + 2 * Theme.Space.normal)
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.messageBack.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: Theme.Radius.row * 2, yRadius: Theme.Radius.row * 2).fill()
    }

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .staticText }
    override func accessibilityValue() -> Any? { text }
}
