#if WERF_TEST
import AppKit
import SwiftUI
import WerfCore

/// Measures how strong all text in a window is against the pixels behind it (5.9, US-32). It draws the
/// window once in memory. Text of Werf's own drawing is not drawn then, but told with what stands behind it.
/// Text of macOS and SwiftUI is drawn, and what most of its place looks like is behind it.
enum Ruler {
    private static var isMeasuring = false
    private static var lowest = 100.0
    private static var weakest = ""
    private static var last: (theme: ThemeValues, time: TimeInterval, value: Double)?

    static func contrast(of window: NSWindow, and others: [NSWindow?]) -> Double {
        let theme = ThemeStore.shared.values
        let now = ProcessInfo.processInfo.systemUptime
        if let last, last.theme == theme, now - last.time < 0.5 { return last.value }
        lowest = 100
        for window in [window] + others.compactMap(\.self) where window.isVisible {
            if let view = window.contentView { measure(view) }
        }
        let value = (lowest * 100).rounded(.down) / 100
        last = (theme, ProcessInfo.processInfo.systemUptime, value)
        if value < ThemeValues.least { FileHandle.standardError.write(Data("weak text \(value): \(weakest)\n".utf8)) }
        return value
    }

    private static func measure(_ view: NSView) {
        let size = view.bounds.size
        guard size.width > 0, size.height > 0,
            let plain = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height), bitsPerSample: 8, samplesPerPixel: 4,
                hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
            let picture = plain.retagging(with: .sRGB)
        else { return }
        isMeasuring = true
        view.cacheDisplay(in: view.bounds, to: picture)
        isMeasuring = false
        guard let context = NSGraphicsContext(bitmapImageRep: picture)?.cgContext, let pixels = Pixels(context) else { return }
        func walk(_ part: NSView) {
            guard !part.isHidden, part.alphaValue > 0.1, !(part is TerminalScreen), !(part is PreviewText) else { return }
            var color: NSColor?
            var words = ""
            if let mark = part as? InkMark.Mark {
                color = mark.color
                words = mark.words
            } else if let field = part as? NSTextField, !field.stringValue.isEmpty, field.isEnabled {
                color = field.textColor
                words = field.stringValue
            }
            if let color {
                let place = part.convert(part.bounds.intersection(part.visibleRect), to: view)
                // What stands over it hides it.
                let middle = NSPoint(x: place.midX, y: place.midY)
                let above = view.hitTest(view.superview?.convert(middle, from: view) ?? middle)
                if place.width > 2, place.height > 2, isFamily(above, part) {
                    let up = view.isFlipped ? place : NSRect(x: place.minX, y: size.height - place.maxY, width: place.width, height: place.height)
                    if let behind = pixels.most(in: up) { note(color, 1, behind, words) }
                }
            }
            for next in part.subviews { walk(next) }
        }
        walk(view)
    }

    private static func isFamily(_ one: NSView?, _ other: NSView) -> Bool {
        guard let one else { return false }
        return one.isDescendant(of: other) || other.isDescendant(of: one) || host(one) === host(other) && host(one) != nil
    }

    private static func host(_ view: NSView) -> NSView? {
        var next: NSView? = view
        while let here = next, !String(describing: type(of: here)).contains("HostingView") { next = here.superview }
        return next
    }

    /// Werf draws a text. Answers whether it is only measured now.
    static func takes(_ text: String, _ color: NSColor, _ rect: NSRect, _ width: CGFloat) -> Bool {
        guard isMeasuring, let context = NSGraphicsContext.current?.cgContext, let pixels = Pixels(context) else { return false }
        let strength = Ink.strength
        guard strength > Theme.Strength.disabled, !text.isEmpty else { return true }
        var ink = rect
        ink.size.width = min(ink.width, max(width, 1))
        let place = ink.applying(context.ctm).intersection(context.boundingBoxOfClipPath.applying(context.ctm))
        guard !place.isNull, place.width > 2, place.height > 2 else { return true }
        let up = NSRect(x: place.minX, y: CGFloat(pixels.height) - place.maxY, width: place.width, height: place.height)
        for behind in pixels.all(in: up) { note(color, strength, behind, text) }
        return true
    }

    private static func note(_ color: NSColor, _ strength: Double, _ behind: ThemeColor, _ text: String) {
        guard let color = color.usingColorSpace(.sRGB) else { return }
        let ink = ThemeColor(
            red: color.redComponent, green: color.greenComponent, blue: color.blueComponent, alpha: color.alphaComponent * strength)
        let value = ink.over(behind).contrast(with: behind)
        if value < lowest {
            lowest = value
            weakest = text
        }
    }

    /// The memory of a drawing.
    private struct Pixels {
        let width, height, row: Int
        let data: UnsafeMutablePointer<UInt8>

        init?(_ context: CGContext) {
            guard let data = context.data, context.bitsPerPixel == 32 else { return nil }
            (width, height, row) = (context.width, context.height, context.bytesPerRow)
            self.data = data.assumingMemoryBound(to: UInt8.self)
        }

        /// Each colour in a part, once. The first row is the top one.
        func count(in rect: NSRect) -> [UInt32: Int] {
            var found: [UInt32: Int] = [:]
            let across = max(Int(rect.minX), 0)..<max(min(Int(rect.maxX), width), max(Int(rect.minX), 0))
            for y in max(Int(rect.minY), 0)..<max(min(Int(rect.maxY), height), max(Int(rect.minY), 0)) {
                for x in across {
                    let at = y * row + x * 4
                    if data[at + 3] < 250 { continue }
                    found[UInt32(data[at]) << 16 | UInt32(data[at + 1]) << 8 | UInt32(data[at + 2]), default: 0] += 1
                }
            }
            return found
        }
        func all(in rect: NSRect) -> [ThemeColor] { count(in: rect).keys.map { ThemeColor($0) } }
        func most(in rect: NSRect) -> ThemeColor? { count(in: rect).max { $0.value < $1.value }.map { ThemeColor($0.key) } }
    }
}

/// Says where a text of SwiftUI stands, and in which colour.
struct InkMark: NSViewRepresentable {
    let color: NSColor
    let words: String
    final class Mark: NSView {
        var color = NSColor.black
        var words = ""
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        override func isAccessibilityElement() -> Bool { false }
    }
    func makeNSView(context: Context) -> Mark { Mark() }
    func updateNSView(_ view: Mark, context: Context) { (view.color, view.words) = (color, words) }
}
#endif
