import AppKit
import SwiftUI
import WerfCore

/// The design tokens of THEME.md, the only place with literal colours and sizes (NAT-19).
enum Theme {
    // Every colour belongs to the theme that is on now. Who reads one in `follow`, `draw` or a view of
    // SwiftUI gets the new one after a change (US-32).
    private static var now: Palette { ThemeStore.shared.palette }
    static var window: NSColor { now.window }
    static var text: NSColor { now.text }
    static var textDim: NSColor { now.textDim }
    static var line: NSColor { now.line }
    static var accent: NSColor { now.accent }
    static var onAccent: NSColor { now.onAccent }
    static var selection: NSColor { now.selection }
    static var control: NSColor { now.control }
    static var hover: NSColor { now.hover }
    enum Sidebar {
        static var text: NSColor { now.sidebarText }
        static var textDim: NSColor { now.sidebarTextDim }
        static var top: NSColor { now.sidebarTop }
        static var middle: NSColor { now.sidebarMiddle }
        static var bottom: NSColor { now.sidebarBottom }
        /// Not every theme has waves.
        static var wave: NSColor? { now.sidebarWave }
        static var veil: NSColor { now.sidebarVeil }
        static var chosen: NSColor { now.sidebarChosen }
        static var hover: NSColor { now.sidebarHover }
        static var folder: NSColor { now.sidebarFolder }
        /// The user's own picture in place of the water.
        static var picture: NSImage? { ThemeStore.shared.picture }
    }
    /// Old and new lines of a file (SC13).
    enum Lines {
        static var old: NSColor { now.lineOld }
        static var new: NSColor { now.lineNew }
    }
    /// The three colours of code in a preview.
    enum Code {
        static var keyword: NSColor { now.codeKeyword }
        static var text: NSColor { now.codeText }
        static var comment: NSColor { now.codeComment }
    }
    /// The seven colours that Finder gives to tags, as macOS draws them now.
    static func tag(_ number: Int) -> NSColor {
        [.secondaryLabelColor, .systemGray, .systemGreen, .systemPurple, .systemBlue, .systemYellow, .systemRed, .systemOrange][number]
    }
    static var messageBack: NSColor { now.messageBack }
    static var messageText: NSColor { now.messageText }
    static var terminalColors: [NSColor] { now.terminal }
    /// The second words of a line in a menu, which macOS draws in its own colours.
    static var menuDim: NSColor { .secondaryLabelColor }
    /// What the controls and dialogs of macOS look like around it.
    static var appearance: NSAppearance? { NSAppearance(named: ThemeStore.shared.values.isDark ? .darkAqua : .aqua) }

    enum Strength {
        static var leaving: Double { ThemeStore.shared.values.leaving }
        static var ghost: Double { ThemeStore.shared.values.ghost }
        static let disabled = 0.45
        /// With more contrast asked for, the inactive pane is not dimmed (P6).
        static var inactive: Double {
            NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast ? 1 : ThemeStore.shared.values.inactive
        }
    }

    // Type follows the text styles of macOS.
    static var body: NSFont { .preferredFont(forTextStyle: .body) }
    static var bodyBold: NSFont { .systemFont(ofSize: body.pointSize, weight: .bold) }
    static var bodyMedium: NSFont { .systemFont(ofSize: body.pointSize, weight: .medium) }
    static var large: NSFont { .systemFont(ofSize: body.pointSize * 1.8, weight: .semibold) }
    static var small: NSFont { .preferredFont(forTextStyle: .subheadline) }
    static var smallBold: NSFont { .systemFont(ofSize: small.pointSize, weight: .semibold) }
    static var terminal: NSFont { .monospacedSystemFont(ofSize: body.pointSize - 1, weight: .regular) }
    static var code: NSFont { .monospacedSystemFont(ofSize: small.pointSize, weight: .regular) }
    static var header: NSFont { .systemFont(ofSize: small.pointSize + 0.5, weight: .medium) }
    static var oneBar: NSFont { .systemFont(ofSize: body.pointSize + 4) }

    enum Size {
        /// The height of a row in a list: 26 or 34 points, and more with larger text.
        static func row(_ height: RowHeight) -> CGFloat { max(CGFloat(height.points), Theme.body.pointSize * 2) }
        static let icon: CGFloat = 16
        static let iconPlace: CGFloat = 18
        /// The small buttons in a tab, such as the one that closes it.
        static let tabButton: CGFloat = 18
        static let newTab: CGFloat = 24
        static let paneLine: CGFloat = 28
        static let lowerLine: CGFloat = 30
        static let lowerTabWidest: CGFloat = 200
        static let headerLine: CGFloat = 22
        static let quietLine: CGFloat = 22
        static let shadow: CGFloat = 18
        static let barField: CGFloat = 40
        static let barLines: CGFloat = 380
        /// The widths of the panels.
        static let queuePanel: CGFloat = 460
        static let movesPanel = NSSize(width: 860, height: 560)
        static let widePanel: CGFloat = 620
        static let boatPanel: CGFloat = 520
        static let changesPanel = NSSize(width: 1040, height: 620)
        static let changesList: CGFloat = 400
        static let panelEmpty: CGFloat = 160
        static let panelRow: CGFloat = 34
        static let boatRow: CGFloat = 40
        static let changeRow: CGFloat = 44
        static let filterField: CGFloat = 200
        static let progress: CGFloat = 80
        static let ghostLabel: CGFloat = 38
        static let ghostLine: CGFloat = 20
        static let toast = NSSize(width: 500, height: 120)
        static let toastText: CGFloat = 460
        static let emptyText = NSSize(width: 420, height: 120)
        static let toolbarSearch: CGFloat = 380
        /// The least room for a name under an icon.
        static let iconName: CGFloat = 76
        static let column: CGFloat = 200
        static let columnLeast: CGFloat = 120
        static let columnTags: CGFloat = 120
        static let group: CGFloat = 24
        static let film: CGFloat = 56
        static let tagDot: CGFloat = 9
        static let pin: CGFloat = 40
        static let dialog: CGFloat = 280
        static let tagsPanel: CGFloat = 300
        static let tagsList: CGFloat = 320
        static let chip: CGFloat = 22
        static let previewIcon: CGFloat = 128
        static let look = NSSize(width: 640, height: 480)
        static let infoLabel: CGFloat = 92
        static let compared: CGFloat = 200
        static let compareLabel: CGFloat = 64
        static let settings = NSSize(width: 660, height: 520)
        static let settingsHigh: CGFloat = 700
        static let pluginName: CGFloat = 170
        static let numberField = NSSize(width: 70, height: 24)
        static let searchField: CGFloat = 240
        static let keyColumn: CGFloat = 190
        /// Below this width of the window the toolbar has fewer controls.
        static let narrowWindow: CGFloat = 1000
        static let narrowerWindow: CGFloat = 900
        static let slider: CGFloat = 90
        /// How far an arrow key goes through a preview.
        static let scrollStep: CGFloat = 60
        static let themePicture = NSSize(width: 124, height: 78)
        static let sidebarRow: CGFloat = 27
        /// The line for the note under a pinned item.
        static let sidebarNote: CGFloat = 14
        static let divider: CGFloat = 52
        /// The same with the marks of "Compare" on it.
        static let dividerMarks: CGFloat = 28
        static let columnGit: CGFloat = 70
        static let columnSource: CGFloat = 130
        /// The two pictures of the duck (US-42).
        static let duckInPane: CGFloat = 160
        static let duckAtCopy: CGFloat = 40
        static let changeDot: CGFloat = 6
        /// The status line while the duck stands in it.
        static let statusWithDuck: CGFloat = 46
        /// One of the two buttons of D16.
        static let direction = NSSize(width: 300, height: 44)
        /// A mark on the divider, and the text next to it.
        static let mark: CGFloat = 22
        static let markText: CGFloat = 400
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
        static let large: CGFloat = 20
    }
    enum Radius {
        static let row: CGFloat = 6
        static let chip: CGFloat = 11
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
        case third = "rectangle.inset.bottomright.filled"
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
        case icons = "square.grid.2x2"
        case list = "list.bullet"
        case columns = "rectangle.split.3x1"
        case arrange = "square.grid.3x1.below.line.grid.1x2"
        case preview = "sidebar.right"
        case info = "info.circle"
        case kept = "checkmark.icloud"
        case tag
        case workspace = "square.stack.3d.up"
        case webPage = "globe"
        case terminal
        case conversation = "text.bubble"
        case app = "app"
        case file = "doc"
        case unfolded = "chevron.down"
        case copy = "doc.on.doc"
        case zip = "doc.zipper"
        case toRight = "arrow.right"
        case toLeft = "arrow.left"
        case differs = "notequal"

        func image(_ size: CGFloat, _ color: NSColor) -> NSImage? {
            NSImage(systemSymbolName: rawValue, accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(pointSize: size, weight: .medium).applying(.init(paletteColors: [color])))
        }
    }

    /// A picture of the bundle.
    static func picture(_ name: String) -> NSImage? {
        (resources?.appending(path: "\(name).png")).flatMap(NSImage.init(contentsOf:))
    }

    /// The picture at the width that it is shown with, for one that is drawn again and again. It is read and
    /// decoded once; from the file itself every drawing would do that anew.
    static func picture(_ name: String, width: CGFloat) -> NSImage? {
        let key = "\(name) \(width)"
        if let known = drawn[key] { return known }
        guard let whole = picture(name)?.cgImage(forProposedRect: nil, context: nil, hints: nil), whole.width > 0 else { return nil }
        let size = NSSize(width: width, height: (width * CGFloat(whole.height) / CGFloat(whole.width)).rounded())
        // Twice as many pixels, for the screens of a Mac have double resolution.
        guard
            let room = CGContext(
                data: nil, width: Int(size.width * 2), height: Int(size.height * 2), bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        room.interpolationQuality = .high
        room.draw(whole, in: CGRect(x: 0, y: 0, width: room.width, height: room.height))
        guard let small = room.makeImage() else { return nil }
        let image = NSImage(cgImage: small, size: size)
        drawn[key] = image
        return image
    }
    private static var drawn: [String: NSImage] = [:]

    /// Where the pictures are; a test without a bundle says it.
    static var resources = Bundle.main.resourceURL
}

extension Color {
    static var theme: ThemeColors { ThemeColors() }
}

/// The same tokens for SwiftUI.
struct ThemeColors {
    var window: Color { Color(nsColor: Theme.window) }
    var text: Color { Color(nsColor: Theme.text) }
    var textDim: Color { Color(nsColor: Theme.textDim) }
    var line: Color { Color(nsColor: Theme.line) }
    var accent: Color { Color(nsColor: Theme.accent) }
    var onAccent: Color { Color(nsColor: Theme.onAccent) }
    var selection: Color { Color(nsColor: Theme.selection) }
    var control: Color { Color(nsColor: Theme.control) }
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

    /// How strong text is drawn from now on, until the next call.
    private(set) static var strength = 1.0
    static func setStrength(_ new: Double) {
        strength = new
        NSGraphicsContext.current?.cgContext.setAlpha(new)
    }

    func width(_ text: String) -> CGFloat { ceil((text as NSString).size(withAttributes: attributes()).width) }

    /// Draws one line in the middle of the height.
    func draw(_ text: String, in rect: NSRect) {
        let height = ceil(font.ascender - font.descender + font.leading)
        let line = NSRect(x: rect.minX, y: rect.midY - height / 2, width: rect.width, height: height)
        #if WERF_TEST
        if Ruler.takes(text, color, line, width(text)) { return }
        #endif
        (text as NSString).draw(
            with: line, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], attributes: attributes())
    }

    /// Draws as many lines as it takes.
    func drawLines(_ text: String, in rect: NSRect) {
        #if WERF_TEST
        if Ruler.takes(text, color, rect, rect.width) { return }
        #endif
        (text as NSString).draw(with: rect, options: .usesLineFragmentOrigin, attributes: attributes())
    }
}

/// The colours of one theme as AppKit draws them.
struct Palette {
    let window, text, textDim, line, accent, onAccent, selection, control, hover: NSColor
    let sidebarText, sidebarTextDim, sidebarTop, sidebarMiddle, sidebarBottom, sidebarVeil, sidebarChosen, sidebarHover, sidebarFolder: NSColor
    let sidebarWave: NSColor?
    let lineOld, lineNew, messageBack, messageText, codeKeyword, codeText, codeComment: NSColor
    let terminal: [NSColor]

    init(_ values: ThemeValues) {
        window = NSColor(values.window)
        text = NSColor(values.text)
        textDim = NSColor(values.textDim)
        line = NSColor(values.line)
        accent = NSColor(values.accent)
        onAccent = NSColor(values.onAccent)
        selection = NSColor(values.selection)
        control = NSColor(values.control)
        hover = NSColor(values.hover)
        sidebarText = NSColor(values.sidebarText)
        sidebarTextDim = NSColor(values.sidebarTextDim)
        sidebarTop = NSColor(values.sidebarTop)
        sidebarMiddle = NSColor(values.sidebarMiddle)
        sidebarBottom = NSColor(values.sidebarBottom)
        sidebarVeil = NSColor(values.sidebarVeil)
        sidebarChosen = NSColor(values.sidebarChosen)
        sidebarHover = NSColor(values.sidebarHover)
        sidebarFolder = NSColor(values.sidebarFolder)
        sidebarWave = values.sidebarWave.map(NSColor.init)
        lineOld = NSColor(values.lineOld)
        lineNew = NSColor(values.lineNew)
        messageBack = NSColor(values.messageBack)
        messageText = NSColor(values.messageText)
        codeKeyword = NSColor(values.codeKeyword)
        codeText = NSColor(values.codeText)
        codeComment = NSColor(values.codeComment)
        terminal = values.terminal.map(NSColor.init)
    }
}

/// The theme that is on now. Changing it here changes every window (US-32).
@Observable
final class ThemeStore {
    static let shared = ThemeStore()
    private(set) var values = ThemeValues()
    private(set) var palette = Palette(ThemeValues())
    /// The user's own picture for behind the sidebar.
    private(set) var picture: NSImage?

    func use(_ new: ThemeValues) {
        guard new != values else { return }
        values = new
        palette = Palette(new)
    }

    func use(picture new: NSImage?) { picture = new }
}

extension NSColor {
    convenience init(_ color: ThemeColor) {
        self.init(srgbRed: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
    }
}
