import AppKit
import Observation
import SwiftUI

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
    /// Of one that is chosen or not.
    var isOn: Bool?
    var isInHand = false { didSet { if isInHand != oldValue { needsDisplay = true } } }
    private(set) var isUnderPointer = false { didSet { if isUnderPointer != oldValue { needsDisplay = true } } }
    var role = NSAccessibility.Role.button
    private var downAt: NSPoint?

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        // Only its own: macOS keeps one here for the tooltip.
        for area in trackingAreas where area.owner === self { removeTrackingArea(area) }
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
    override func accessibilityValue() -> Any? { isOn.map { NSNumber(value: $0) } ?? stateText }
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
    /// Without an own one the text has the plain colour of the theme.
    var ink: Ink {
        get { ownInk ?? Ink(font: Theme.body, color: Theme.text) }
        set { ownInk = newValue }
    }
    private var ownInk: Ink?
    var icon: Theme.Icon?
    /// A symbol before the text.
    var sign: Theme.Icon?
    var iconSize: CGFloat = 11
    var iconColor: NSColor?
    /// The text on the screen, when it is not the name for VoiceOver.
    var text: String? { didSet { if text != oldValue { needsDisplay = true } } }
    /// A word before the text, in yellow.
    var mark: String?
    var back: NSColor?
    var hoverBack: NSColor?
    var radius = Theme.Radius.row
    var inset = Theme.Space.normal

    var fittingWidth: CGFloat {
        let label = icon == nil ? ink.width(text ?? name) : 14
        return label + 2 * inset + (sign == nil ? 0 : 16)
    }

    override func draw(_ dirtyRect: NSRect) {
        let shape = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)
        if let back {
            back.setFill()
            shape.fill()
        }
        if isUnderPointer, isPressEnabled {
            (hoverBack ?? Theme.hover).setFill()
            shape.fill()
        }
        Ink.setStrength(isPressEnabled ? 1 : Theme.Strength.disabled)
        if let icon {
            if let image = icon.image(iconSize, iconColor ?? Theme.text) {
                image.draw(
                    in: NSRect(
                        x: bounds.midX - image.size.width / 2, y: bounds.midY - image.size.height / 2,
                        width: image.size.width, height: image.size.height),
                    from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            }
        } else {
            var box = bounds.insetBy(dx: inset, dy: 0)
            if let image = sign?.image(iconSize, ink.color) {
                image.draw(
                    in: NSRect(x: box.minX, y: box.midY - image.size.height / 2, width: image.size.width, height: image.size.height),
                    from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
                box = NSRect(x: box.minX + 16, y: 0, width: max(box.width - 16, 0), height: box.height)
            }
            if let mark {
                let small = Ink(font: Theme.smallBold, color: Theme.accent)
                let width = min(small.width(mark), box.width)
                small.draw(mark, in: NSRect(x: box.minX, y: 0, width: width, height: bounds.height))
                box = NSRect(x: box.minX + width + 5, y: 0, width: max(box.width - width - 5, 0), height: box.height)
            }
            ink.draw(text ?? name, in: box)
        }
        Ink.setStrength(1)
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
    /// Goes up and down instead of left and right.
    private let isLevel: Bool
    private var grip: CGFloat = 0

    init(isLevel: Bool = false) {
        self.isLevel = isLevel
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: isLevel ? .resizeUpDown : .resizeLeftRight) }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    private func along(_ point: NSPoint) -> CGFloat { isLevel ? point.y : point.x }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 { return onReset() }
        grip = along(convert(event.locationInWindow, from: nil))
    }

    /// Tells where the left or top side of this edge must go.
    override func mouseDragged(with event: NSEvent) {
        guard event.clickCount < 2, let superview else { return }
        onDrag(along(superview.convert(event.locationInWindow, from: nil)) - grip)
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.line.setFill()
        let line = isLevel
            ? NSRect(x: 0, y: bounds.midY.rounded(), width: bounds.width, height: 1)
            : NSRect(x: bounds.midX.rounded(), y: 0, width: 1, height: bounds.height)
        line.fill()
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

/// Takes the clicks on the words of a row in a panel. A tap of SwiftUI comes only once it is sure that no
/// second one follows, and its buttons cannot stand inside each other.
struct ClickArea: NSViewRepresentable {
    let act: @MainActor () -> Void

    final class Area: NSView {
        var act: @MainActor () -> Void = {}
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func mouseDown(with event: NSEvent) { act() }
    }

    func makeNSView(context: Context) -> Area {
        let area = Area()
        area.setAccessibilityElement(false)
        return area
    }
    func updateNSView(_ area: Area, context: Context) { area.act = act }
}

/// Tells when the mouse button goes down on it and when it is let go, wherever the pointer is then. A gesture
/// of SwiftUI can end without a word.
struct HoldArea: NSViewRepresentable {
    let act: @MainActor (Bool) -> Void

    final class Area: NSView {
        var act: @MainActor (Bool) -> Void = { _ in }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func mouseDown(with event: NSEvent) { act(true) }
        override func mouseUp(with event: NSEvent) { act(false) }
    }

    func makeNSView(context: Context) -> Area {
        let area = Area()
        area.setAccessibilityElement(false)
        return area
    }
    func updateNSView(_ area: Area, context: Context) { area.act = act }
}
