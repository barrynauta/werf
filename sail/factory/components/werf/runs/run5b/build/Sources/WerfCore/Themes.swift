import Foundation

// The four themes of THEME.md with their colours, and the contrast rule (US-32, WRF-R79).

/// A colour of a theme: the three parts in sRGB from 0 to 1, and how much it covers.
public struct ThemeColor: Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        (self.red, self.green, self.blue, self.alpha) = (red, green, blue, alpha)
    }

    public init(_ hex: UInt32, _ alpha: Double = 1) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, alpha: alpha)
    }

    /// From "#0A63D8".
    public init?(text: String) {
        guard text.first == "#", text.utf8.count == 7, let hex = UInt32(text.dropFirst(), radix: 16) else { return nil }
        self.init(hex)
    }

    /// "#17222F", with the cover behind it when that is not all: "#FFFFFF at 7%".
    public var text: String {
        func part(_ value: Double) -> Int { Int((min(max(value, 0), 1) * 255).rounded()) }
        let hex = String(part(red) << 16 | part(green) << 8 | part(blue), radix: 16, uppercase: true)
        let whole = "#" + String(repeating: "0", count: 6 - hex.count) + hex
        guard alpha < 1 else { return whole }
        let percent = (alpha * 1000).rounded() / 10
        return "\(whole) at \(percent == percent.rounded() ? String(Int(percent)) : String(percent))%"
    }

    /// This colour over another one, at a strength.
    public func over(_ back: ThemeColor, strength: Double = 1) -> ThemeColor {
        let part = alpha * strength
        func mix(_ one: Double, _ other: Double) -> Double { one * part + other * (1 - part) }
        return ThemeColor(red: mix(red, back.red), green: mix(green, back.green), blue: mix(blue, back.blue))
    }

    /// The relative luminance of WCAG 2.1.
    public var luminance: Double {
        func line(_ value: Double) -> Double { value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4) }
        return 0.2126 * line(red) + 0.7152 * line(green) + 0.0722 * line(blue)
    }

    public func contrast(with other: ThemeColor) -> Double {
        let (one, two) = (luminance, other.luminance)
        return (max(one, two) + 0.05) / (min(one, two) + 0.05)
    }

    /// How strong this colour must at least be drawn on another one to be read (WRF-R79).
    public func leastStrength(on back: ThemeColor, contrast: Double) -> Double {
        var (low, high) = (0.0, 1.0)
        for _ in 0..<20 {
            let middle = (low + high) / 2
            if over(back, strength: middle).contrast(with: back) >= contrast { high = middle } else { low = middle }
        }
        return high
    }

    /// One step darker or lighter, of 5%.
    func stepped(lighter: Bool) -> ThemeColor {
        let to = lighter ? ThemeColor(0xFFFFFF, 0.05) : ThemeColor(0x000000, 0.05)
        return to.over(self)
    }

    public static let white = ThemeColor(0xFFFFFF)
    public static let black = ThemeColor(0x000000)
}

public enum ThemeName: String, CaseIterable, Codable, Sendable { case harbour, system, night, drydock }

/// What macOS says about its look: what the theme System follows.
public struct MacLook: Equatable, Sendable {
    public var isDark: Bool
    /// Nothing for the start value of macOS, blue.
    public var accent: ThemeColor?

    public init(isDark: Bool, accent: ThemeColor? = nil) {
        self.isDark = isDark
        self.accent = accent
    }
}

/// Every token of THEME.md that a theme changes. Shapes, sizes and icons are the same in all.
public struct ThemeValues: Equatable, Sendable {
    public static let least = 4.5

    public var name = ThemeName.harbour
    public var isDark = true
    public var hasOwnPicture = false

    public var window = ThemeColor(0x17222F)
    public var text = ThemeColor(0xEEF4FA)
    public var textDim = ThemeColor(0xA9BACB)
    public var line = ThemeColor(0x2B3A4B)
    public var accent = ThemeColor(0xFFCC33)
    public var onAccent = ThemeColor(0x2A1D00)
    public var selection = ThemeColor(0x2B4A69)
    public var control = ThemeColor(0x253446)
    public var hover = ThemeColor(0xFFFFFF, 0.07)
    public var sidebarText = ThemeColor.white
    public var sidebarTextDim = ThemeColor(0xD3E4F3)
    public var sidebarTop = ThemeColor(0x0C2F55)
    public var sidebarMiddle = ThemeColor(0x1F6EA8)
    public var sidebarBottom = ThemeColor(0x58B0DC)
    public var sidebarWave: ThemeColor? = ThemeColor(0xBFE6FF, 0.35)
    public var sidebarVeil = ThemeColor(0x0B2B4A, 0.70)
    public var sidebarChosen = ThemeColor(0xFFFFFF, 0.20)
    public var sidebarHover = ThemeColor(0xFFFFFF, 0.12)
    /// The folders of the sidebar, and the back of old and new lines: not in THEME.md, see DEVIATIONS.md.
    public var sidebarFolder = ThemeColor(0x9FD8FF)
    public var lineOld = ThemeColor(0x4F2F36)
    public var lineNew = ThemeColor(0x274A44)
    public var messageBack = ThemeColor(0xEEF4FA)
    public var messageText = ThemeColor(0x17222F)
    public var inactive = 0.70
    public var leaving = 0.70
    public var ghost = 0.75

    public init() {}

    /// The theme as it is drawn now.
    public init(_ name: ThemeName, _ mac: MacLook, hasOwnPicture: Bool = false) {
        self.init()
        switch name {
        case .harbour: break
        case .system: mac.isDark ? useSystemDark() : useSystemLight()
        case .night: useNight()
        case .drydock: useDrydock()
        }
        self.name = name
        self.hasOwnPicture = hasOwnPicture
        if name == .system, let accent = mac.accent { use(accent: accent) }
        // A picture of the user can have white and black side by side, so its veil is thicker.
        if hasOwnPicture { sidebarVeil.alpha = max(sidebarVeil.alpha, [.harbour, .system].contains(name) ? 0.80 : 0.75) }
    }

    private mutating func useSystemLight() {
        isDark = false
        window = .white
        text = ThemeColor(0x1B1C1F)
        textDim = ThemeColor(0x4F525A)
        line = ThemeColor(0xDFE1E6)
        accent = ThemeColor(0x0A63D8)
        onAccent = .white
        selection = ThemeColor(0xD5E6FD)
        control = ThemeColor(0xEEF0F3)
        hover = ThemeColor(0x000000, 0.05)
        sidebarText = ThemeColor(0x1B1C1F)
        sidebarTextDim = ThemeColor(0x474B53)
        sidebarTop = ThemeColor(0xDCE6F0)
        sidebarMiddle = ThemeColor(0xC9D8E8)
        sidebarBottom = ThemeColor(0xB5CADF)
        sidebarWave = nil
        sidebarVeil = ThemeColor(0xF1F4F8, 0.88)
        sidebarChosen = ThemeColor(0xFFFFFF, 0.55)
        sidebarHover = ThemeColor(0x000000, 0.05)
        useLightRest()
        messageBack = ThemeColor(0x1B1C1F)
        messageText = .white
    }

    private mutating func useSystemDark() {
        window = ThemeColor(0x1F2023)
        text = ThemeColor(0xF1F1F3)
        textDim = ThemeColor(0xAEB1B8)
        line = ThemeColor(0x36383D)
        accent = ThemeColor(0x4C9DFF)
        onAccent = ThemeColor(0x06182E)
        selection = ThemeColor(0x1F4470)
        control = ThemeColor(0x2E3035)
        hover = ThemeColor(0xFFFFFF, 0.07)
        sidebarText = ThemeColor(0xF3F3F5)
        sidebarTextDim = ThemeColor(0xC6C9D0)
        sidebarTop = ThemeColor(0x2A2D33)
        sidebarMiddle = ThemeColor(0x34383F)
        sidebarBottom = ThemeColor(0x3E434B)
        sidebarWave = nil
        sidebarVeil = ThemeColor(0x25282D, 0.90)
        sidebarChosen = ThemeColor(0xFFFFFF, 0.14)
        sidebarHover = ThemeColor(0xFFFFFF, 0.08)
        messageBack = ThemeColor(0xF1F1F3)
        messageText = ThemeColor(0x1F2023)
        (inactive, leaving, ghost) = (0.75, 0.75, 0.75)
    }

    private mutating func useNight() {
        window = ThemeColor(0x131315)
        text = ThemeColor(0xEFECE8)
        textDim = ThemeColor(0xABA59D)
        line = ThemeColor(0x2A2927)
        accent = ThemeColor(0xFF9D4D)
        onAccent = ThemeColor(0x2B1300)
        selection = ThemeColor(0x49301D)
        control = ThemeColor(0x262523)
        hover = ThemeColor(0xFFFFFF, 0.063)
        sidebarText = ThemeColor(0xF7F1EA)
        sidebarTextDim = ThemeColor(0xC9BFB5)
        sidebarTop = ThemeColor(0x17130F)
        sidebarMiddle = ThemeColor(0x3A2414)
        sidebarBottom = ThemeColor(0x6B3A18)
        sidebarWave = ThemeColor(0xFF9D4D, 0.25)
        sidebarVeil = ThemeColor(0x0E0C0B, 0.70)
        sidebarChosen = ThemeColor(0xFFFFFF, 0.14)
        sidebarHover = ThemeColor(0xFFFFFF, 0.08)
        sidebarFolder = ThemeColor(0xFFC08A)
        messageBack = ThemeColor(0xEFECE8)
        messageText = ThemeColor(0x131315)
        (inactive, leaving, ghost) = (0.75, 0.75, 0.75)
    }

    private mutating func useDrydock() {
        isDark = false
        window = ThemeColor(0xFFFDF9)
        text = ThemeColor(0x23201B)
        textDim = ThemeColor(0x574F44)
        line = ThemeColor(0xE6DDCF)
        accent = ThemeColor(0x1D3A5F)
        onAccent = .white
        selection = ThemeColor(0xD9E3EF)
        control = ThemeColor(0xF1E9DC)
        hover = ThemeColor(0x000000, 0.043)
        sidebarText = ThemeColor(0x2A2118)
        sidebarTextDim = ThemeColor(0x4E3F2E)
        sidebarTop = ThemeColor(0xE2C9A3)
        sidebarMiddle = ThemeColor(0xCFAE80)
        sidebarBottom = ThemeColor(0xB99A73)
        sidebarWave = ThemeColor(0xFFFDF9, 0.45)
        sidebarVeil = ThemeColor(0xF6EAD7, 0.80)
        sidebarChosen = ThemeColor(0xFFFFFF, 0.55)
        sidebarHover = ThemeColor(0x000000, 0.05)
        useLightRest()
        messageBack = ThemeColor(0x23201B)
        messageText = ThemeColor(0xFFFDF9)
    }

    private mutating func useLightRest() {
        sidebarFolder = ThemeColor(0x2F6FA8)
        lineOld = ThemeColor(0xF7DCD9)
        lineNew = ThemeColor(0xD6EFDD)
        (inactive, leaving, ghost) = (0.85, 0.80, 0.80)
    }

    /// The accent of macOS. Where it is too weak, it gets darker or lighter in steps of 5%, and its text
    /// is black or white (THEME.md).
    mutating func use(accent new: ThemeColor) {
        accent = new
        for _ in 0..<60 where accent.contrast(with: window) < Self.least { accent = accent.stepped(lighter: isDark) }
        if accent.contrast(with: onAccent) < Self.least {
            onAccent = accent.contrast(with: .white) >= accent.contrast(with: .black) ? .white : .black
        }
    }

    // MARK: Text of a terminal and of code

    /// The 16 colours of a terminal, the eight plain ones first.
    public var terminal: [ThemeColor] {
        (isDark
            ? [
                0x4A5666, 0xFF8A80, 0x7FD99A, 0xFFD866, 0x8AB8FF, 0xE0A3F5, 0x7ADCE6, 0xE6EBF0,
                0x8796A6, 0xFFA79F, 0xA3E8B7, 0xFFE48F, 0xB0CFFF, 0xECC2FA, 0xA6EBF2, 0xFFFFFF,
            ]
            : [
                0x1B1C1F, 0xB3261E, 0x1B6E34, 0x7A5300, 0x1D4FB8, 0x8A2A9E, 0x0B6470, 0x5A5D64,
                0x4F525A, 0xC0281F, 0x1F7038, 0x825900, 0x2459C9, 0x9A34AE, 0x0F6A77, 0x3A3D44,
            ]).map { ThemeColor($0) }
    }
    public var codeKeyword: ThemeColor { ThemeColor(isDark ? 0xE0A3F5 : 0x8A2A9E) }
    public var codeText: ThemeColor { ThemeColor(isDark ? 0x7FD99A : 0x1B6E34) }
    public var codeComment: ThemeColor { ThemeColor(isDark ? 0xA9B3BE : 0x5A5D64) }

    /// The names of THEME.md without `color.`, with what counts now.
    public var tokens: [String: String] {
        var all: [String: String] = [
            "window": window.text, "text": text.text, "textDim": textDim.text, "line": line.text, "accent": accent.text,
            "onAccent": onAccent.text, "selection": selection.text, "control": control.text, "hover": hover.text,
            "sidebar.text": sidebarText.text, "sidebar.textDim": sidebarTextDim.text, "sidebar.top": sidebarTop.text,
            "sidebar.middle": sidebarMiddle.text, "sidebar.bottom": sidebarBottom.text, "sidebar.veil": sidebarVeil.text,
            "sidebar.chosen": sidebarChosen.text, "sidebar.hover": sidebarHover.text,
            "message.back": messageBack.text, "message.text": messageText.text,
            "code.keyword": codeKeyword.text, "code.text": codeText.text, "code.comment": codeComment.text,
        ]
        if let sidebarWave { all["sidebar.wave"] = sidebarWave.text }
        let names = ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"]
        for (index, color) in terminal.enumerated() {
            all["terminal.\(names[index % 8])\(index < 8 ? "" : ".bright")"] = color.text
        }
        return all
    }
}

/// The rule for an own picture behind the sidebar.
public enum OwnPicture {
    public static let mostWide = 2000
}
