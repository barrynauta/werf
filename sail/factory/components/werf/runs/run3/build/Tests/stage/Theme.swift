import AppKit
import SwiftUI

/// The design tokens of THEME.md, the only place with literal colours and sizes (NAT-19).
enum Theme {
    static func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(
            srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }

    // Colours of Harbour, the same in light and dark mode.
    static let window = color(0x17222F)
    static let text = color(0xEEF4FA)
    static let textDim = color(0xA9BACB)
    static let line = color(0x2B3A4B)
    static let accent = color(0xFFCC33)
    static let onAccent = color(0x2A1D00)
    static let selection = color(0x2B4A69)
    static let control = color(0x253446)
    static let hover = color(0xFFFFFF, 0.07)
    enum Sidebar {
        static let text = color(0xFFFFFF)
        static let textDim = color(0xD3E4F3)
        static let top = color(0x0C2F55)
        static let middle = color(0x1F6EA8)
        static let bottom = color(0x58B0DC)
        static let wave = color(0xBFE6FF, 0.35)
        static let veil = color(0x0B2B4A, 0.70)
        static let chosen = color(0xFFFFFF, 0.20)
        static let hover = color(0xFFFFFF, 0.12)
        static let folder = color(0x9FD8FF)
    }
    /// Old and new lines of a file (SC13).
    enum Lines {
        static let old = color(0x4F2F36)
        static let new = color(0x274A44)
    }
    static let messageBack = color(0xEEF4FA)
    static let messageText = color(0x17222F)

    enum Strength {
        static let leaving = 0.70
        static let ghost = 0.75
        static let disabled = 0.45
        /// With more contrast asked for, the inactive pane is not dimmed (P6).
        static var inactive: Double {
            NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast ? 1 : 0.70
        }
    }

    // Type follows the text styles of macOS.
    static var body: NSFont { .preferredFont(forTextStyle: .body) }
    static var bodyBold: NSFont { .systemFont(ofSize: body.pointSize, weight: .bold) }
    static var bodyMedium: NSFont { .systemFont(ofSize: body.pointSize, weight: .medium) }
    static var small: NSFont { .preferredFont(forTextStyle: .subheadline) }
    static var smallBold: NSFont { .systemFont(ofSize: small.pointSize, weight: .semibold) }
    static var terminal: NSFont { .monospacedSystemFont(ofSize: body.pointSize - 1, weight: .regular) }
    static var code: NSFont { .monospacedSystemFont(ofSize: small.pointSize, weight: .regular) }
    static var header: NSFont { .systemFont(ofSize: small.pointSize + 0.5, weight: .medium) }
    static var oneBar: NSFont { .systemFont(ofSize: body.pointSize + 4) }

    enum Size {
        static var row: CGFloat { max(26, Theme.body.pointSize * 2) }
        static let sidebarRow: CGFloat = 27
        static let divider: CGFloat = 52
        static let columnSize: CGFloat = 74
        static let columnDate: CGFloat = 132
        static let columnKind: CGFloat = 110
        static let columnName: CGFloat = 130
        static let toolbarButton: CGFloat = 28
        static let place: CGFloat = 26
        static let status: CGFloat = 34
        static let toolbar: CGFloat = 48
        static let places: CGFloat = 36
        static let window = NSSize(width: 1280, height: 800)
        static let windowLeast = NSSize(width: 780, height: 480)
        static let oneBar: CGFloat = 560
        static let lights: CGFloat = 84
        static let trash: CGFloat = 40
        static let duck: CGFloat = 96
        static let boat = NSSize(width: 180, height: 100)
        /// Below this height of the window the picture of the boat goes.
        static let lowWindow: CGFloat = 600
    }
    enum Space {
        static let small: CGFloat = 4
        static let normal: CGFloat = 8
        static let edge: CGFloat = 12
    }
    enum Radius {
        static let row: CGFloat = 6
        static let panel: CGFloat = 16
        static let oneBar: CGFloat = 18
    }
    enum Outline {
        static let focus: CGFloat = 2
        static let current: CGFloat = 1
        static let ghost: CGFloat = 1.5
    }

    enum Icon: String {
        case back = "chevron.left"
        case forward = "chevron.right"
        case quickLook = "eye"
        case hidden = "square.dashed"
        case sidebar = "sidebar.left"
        case places = "rectangle.topthird.inset.filled"
        case secondPane = "rectangle.split.2x1"
        case lowerArea = "rectangle.bottomthird.inset.filled"
        case closeHalf = "rectangle"
        case pin
        case pinned = "pin.fill"
        case claude = "circle.fill"
        case onlineOnly = "icloud.and.arrow.down"
        case noAccess = "lock.fill"
        case warning = "exclamationmark.triangle.fill"
        case eject = "eject.fill"
        case trash
        case recentMoves = "clock.arrow.circlepath"
        case pause = "pause.fill"
        case goOn = "play.fill"
        case close = "xmark"
        case add = "plus"
        case more = "ellipsis"
        case folder = "folder.fill"
        case disk = "internaldrive"
        case externalDisk = "externaldrive"
        case shared = "externaldrive.connected.to.line.below"
        case cloud = "cloud"
        case home = "house.fill"
        case search = "magnifyingglass"
        case command = "chevron.right.square"

        func image(_ size: CGFloat, _ color: NSColor) -> NSImage? {
            NSImage(systemSymbolName: rawValue, accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(pointSize: size, weight: .medium).applying(.init(paletteColors: [color])))
        }
    }

    /// A picture of the bundle.
    static func picture(_ name: String) -> NSImage? {
        (resources?.appending(path: "\(name).png")).flatMap(NSImage.init(contentsOf:))
    }

    /// Where the pictures are; a test without a bundle says it.
    static var resources = Bundle.main.resourceURL
}

extension Color {
    static let theme = ThemeColors()
}

/// The same tokens for SwiftUI.
struct ThemeColors {
    let window = Color(nsColor: Theme.window)
    let text = Color(nsColor: Theme.text)
    let textDim = Color(nsColor: Theme.textDim)
    let line = Color(nsColor: Theme.line)
    let accent = Color(nsColor: Theme.accent)
    let onAccent = Color(nsColor: Theme.onAccent)
    let selection = Color(nsColor: Theme.selection)
    let control = Color(nsColor: Theme.control)
}

/// Text in a view that draws itself.
struct Ink {
    var font: NSFont
    var color: NSColor
    var alignment = NSTextAlignment.left
    var breaks = NSLineBreakMode.byTruncatingMiddle
    var isStruck = false

    func attributes() -> [NSAttributedString.Key: Any] {
        let style = NSMutableParagraphStyle()
        style.alignment = alignment
        style.lineBreakMode = breaks
        var result: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .paragraphStyle: style]
        if isStruck { result[.strikethroughStyle] = NSUnderlineStyle.single.rawValue }
        return result
    }

    func width(_ text: String) -> CGFloat { ceil((text as NSString).size(withAttributes: attributes()).width) }

    /// Draws one line in the middle of the height.
    func draw(_ text: String, in rect: NSRect) {
        let height = ceil(font.ascender - font.descender + font.leading)
        let line = NSRect(x: rect.minX, y: rect.midY - height / 2, width: rect.width, height: height)
        (text as NSString).draw(
            with: line, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], attributes: attributes())
    }
}
