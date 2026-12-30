import AppKit
import Observation

/// Runs `body` now, and again after anything that it read has changed.
func follow(_ body: @escaping @MainActor @Sendable () -> Void) {
    withObservationTracking(body) { Task { @MainActor in follow(body) } }
}

/// Buttons that stay while what they show changes, so a click is never lost between its two halves.
struct Pool<Key: Hashable, Button: NSView> {
    private var all: [Key: Button] = [:]
    private var used: Set<Key> = []

    mutating func start() { used = [] }

    mutating func take(_ key: Key, in view: NSView, _ make: () -> Button) -> Button {
        used.insert(key)
        if let old = all[key] { return old }
        let new = make()
        all[key] = new
        view.addSubview(new)
        return new
    }

    /// Takes away what was not asked for again.
    mutating func finish() {
        for (key, button) in all where !used.contains(key) {
            button.removeFromSuperview()
            all[key] = nil
        }
    }
}

/// A button that draws itself, with its name and state for VoiceOver.
class Press: NSView {
    var onPress: () -> Void = {}
    var onMenu: ((NSEvent?) -> NSMenu?)?
    /// Starts a drag of this button; without it a drag does nothing.
    var onDrag: ((NSEvent) -> Void)?
    var name = "" { didSet { if name != oldValue { needsDisplay = true } } }
    var isPressEnabled = true { didSet { if isPressEnabled != oldValue { needsDisplay = true } } }
    var stateText: String?
    var isInHand = false { didSet { if isInHand != oldValue { needsDisplay = true } } }
    private(set) var isUnderPointer = false { didSet { if isUnderPointer != oldValue { needsDisplay = true } } }
    var role = NSAccessibility.Role.button
    private var downAt: NSPoint?

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        for area in trackingAreas { removeTrackingArea(area) }
        addTrackingArea(
            NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeInKeyWindow], owner: self))
        super.updateTrackingAreas()
    }

    override func mouseEntered(with event: NSEvent) { isUnderPointer = true }
    override func mouseExited(with event: NSEvent) { isUnderPointer = false }

    override func mouseDown(with event: NSEvent) { downAt = event.locationInWindow }

    override func mouseDragged(with event: NSEvent) {
        guard let from = downAt, let onDrag else { return }
        if hypot(event.locationInWindow.x - from.x, event.locationInWindow.y - from.y) > 4 {
            downAt = nil
            onDrag(event)
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard downAt != nil else { return }
        downAt = nil
        if isPressEnabled, bounds.contains(convert(event.locationInWindow, from: nil)) { onPress() }
    }

    override func menu(for event: NSEvent) -> NSMenu? { onMenu?(event) }

    /// The outline of the control that has the keyboard (P7).
    func drawHand(radius: CGFloat = Theme.Radius.row) {
        guard isInHand else { return }
        Theme.accent.setStroke()
        let inset = Theme.Outline.focus / 2
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: inset, dy: inset), xRadius: radius, yRadius: radius)
        path.lineWidth = Theme.Outline.focus
        path.stroke()
    }

    // MARK: VoiceOver

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { role }
    override func accessibilityLabel() -> String? { name }
    override func accessibilityValue() -> Any? { stateText }
    override func isAccessibilityEnabled() -> Bool { isPressEnabled }
    override func accessibilityPerformPress() -> Bool {
        guard isPressEnabled else { return false }
        onPress()
        return true
    }
    override func accessibilityPerformShowMenu() -> Bool {
        guard let menu = onMenu?(nil) else { return false }
        menu.open(at: NSPoint(x: 0, y: bounds.maxY), in: self)
        return true
    }
}

/// A button with one line of text or a symbol.
final class TextPress: Press {
    var ink = Ink(font: Theme.body, color: Theme.text)
    var icon: Theme.Icon?
    var iconColor = Theme.text
    /// The text on the screen, when it is not the name for VoiceOver.
    var text: String? { didSet { if text != oldValue { needsDisplay = true } } }
    var back: NSColor?
    var hoverBack: NSColor? = Theme.hover
    var radius = Theme.Radius.row
    var inset = Theme.Space.normal

    var fittingWidth: CGFloat {
        let label = icon == nil ? ink.width(text ?? name) : 14
        return label + 2 * inset
    }

    override func draw(_ dirtyRect: NSRect) {
        let shape = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)
        if let back {
            back.setFill()
            shape.fill()
        }
        if isUnderPointer, isPressEnabled, let hoverBack {
            hoverBack.setFill()
            shape.fill()
        }
        NSGraphicsContext.current?.cgContext.setAlpha(isPressEnabled ? 1 : Theme.Strength.disabled)
        if let icon {
            if let image = icon.image(11, iconColor) {
                image.draw(
                    in: NSRect(
                        x: bounds.midX - image.size.width / 2, y: bounds.midY - image.size.height / 2,
                        width: image.size.width, height: image.size.height),
                    from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            }
        } else {
            ink.draw(text ?? name, in: bounds.insetBy(dx: inset, dy: 0))
        }
        NSGraphicsContext.current?.cgContext.setAlpha(1)
        drawHand(radius: radius)
    }
}

/// The edge between two areas, which is dragged, or moved in steps of 5% by VoiceOver.
final class Edge: NSView {
    var onDrag: (CGFloat) -> Void = { _ in }
    var onReset: () -> Void = {}
    var onStep: (Double) -> Void = { _ in }
    var name = ""
    var share: Double = 0
    private var grip: CGFloat = 0

    override var isFlipped: Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .resizeLeftRight) }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 { return onReset() }
        grip = convert(event.locationInWindow, from: nil).x
    }

    /// Tells where the left side of this edge must go.
    override func mouseDragged(with event: NSEvent) {
        guard event.clickCount < 2, let superview else { return }
        onDrag(superview.convert(event.locationInWindow, from: nil).x - grip)
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.line.setFill()
        NSRect(x: (bounds.midX).rounded(), y: 0, width: 1, height: bounds.height).fill()
    }

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .splitter }
    override func accessibilityLabel() -> String? { name }
    override func accessibilityValue() -> Any? { "\(Int((share * 100).rounded()))%" }
    override func accessibilityPerformIncrement() -> Bool {
        onStep(0.05)
        return true
    }
    override func accessibilityPerformDecrement() -> Bool {
        onStep(-0.05)
        return true
    }
}
