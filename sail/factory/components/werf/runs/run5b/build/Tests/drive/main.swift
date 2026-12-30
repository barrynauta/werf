// Drives an app through the macOS accessibility interface, with real keys and clicks. The smoke
// test uses it, and a person who wants to look at one thing by hand:
//   werf-drive <pid> < steps
// One step per line; the first that fails ends it with code 1. See docs/TESTING.md.
import AppKit
import ApplicationServices

struct Failure: Error { var why: String }

func value(_ element: AXUIElement, _ name: String) -> AnyObject? {
    var result: CFTypeRef?
    return AXUIElementCopyAttributeValue(element, name as CFString, &result) == .success ? result : nil
}

func frame(_ element: AXUIElement) -> CGRect {
    var rect = CGRect.zero
    if let box = value(element, "AXFrame") { AXValueGetValue(box as! AXValue, .cgRect, &rect) }
    return rect
}

func children(_ element: AXUIElement) -> [AXUIElement] { value(element, "AXChildren") as? [AXUIElement] ?? [] }
func id(_ element: AXUIElement) -> String { value(element, "AXIdentifier") as? String ?? "" }

/// What a screen reader says: label, title, value and state.
func words(_ element: AXUIElement) -> String {
    var words: [String] = []
    for name in ["AXDescription", "AXTitle", "AXValue"] {
        guard let one = value(element, name) else { continue }
        let text = one as? String ?? (one as? NSNumber)?.stringValue ?? ""
        if !text.isEmpty, !words.contains(text) { words.append(text) }
    }
    if value(element, "AXEnabled") as? Bool == false { words.append("(grey)") }
    if value(element, "AXSelected") as? Bool == true { words.append("(selected)") }
    if value(element, "AXMenuItemMarkChar") as? String != nil { words.append("(on)") }
    return words.joined(separator: " | ")
}

final class Driver {
    let pid: pid_t
    let app: AXUIElement

    init(_ pid: pid_t) {
        self.pid = pid
        app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 5)
    }

    private var roots: [AXUIElement] {
        var all = value(app, "AXWindows") as? [AXUIElement] ?? []
        if let menu = value(app, "AXMenuBar") { all.append(menu as! AXUIElement) }
        // An open menu hangs under the app itself.
        all += children(app).filter { value($0, "AXRole") as? String == "AXMenu" }
        // Behind a locked screen macOS gives the app itself as its window.
        return all.filter { value($0, "AXRole") as? String != "AXApplication" }
    }

    func find(_ wanted: String, everywhere: Bool = false) -> AXUIElement? {
        var queue = wanted.hasPrefix("menu:") ? Array(roots.reversed()) : roots
        var next = 0
        while next < queue.count {
            let element = queue[next]
            next += 1
            if id(element) == wanted { return element }
            if value(element, "AXRole") as? String == "AXMenuBar", !wanted.hasPrefix("menu:"), !everywhere { continue }
            queue += children(element)
        }
        return nil
    }

    func wait(_ wanted: String, _ seconds: Double = 5, _ test: (AXUIElement) -> Bool = { _ in true }) throws -> AXUIElement {
        let end = Date.now + seconds
        repeat {
            if let element = find(wanted), test(element) { return element }
            usleep(30_000)
        } while Date.now < end
        throw Failure(why: "\(wanted) is not there" + (find(wanted).map { ": \(words($0))" } ?? ""))
    }

    func tree(_ element: AXUIElement, _ depth: Int, _ most: Int) {
        let rect = frame(element)
        let role = (value(element, "AXRole") as? String ?? "?").replacingOccurrences(of: "AX", with: "")
        let box = "\(Int(rect.minX)),\(Int(rect.minY)) \(Int(rect.width))x\(Int(rect.height))"
        print(String(repeating: "  ", count: depth) + "\(role) [\(id(element))] \(words(element)) {\(box)}")
        if depth < most { for child in children(element) { tree(child, depth + 1, most) } }
    }

    // MARK: Keys

    static let codes: [String: CGKeyCode] = [
        "return": 36, "tab": 48, "space": 49, "delete": 51, "esc": 53, "up": 126, "down": 125, "left": 123, "right": 124,
        "f5": 96, "f6": 97, "1": 18, "2": 19, "3": 20, "a": 0, "b": 11, "c": 8, "d": 2, "e": 14, "f": 3, "g": 5, "h": 4, "i": 34, "j": 38, "k": 40,
        "l": 37, "m": 46, "n": 45, "o": 31, "p": 35, "q": 12, "r": 15, "s": 1, "t": 17, "u": 32, "v": 9, "w": 13, "x": 7,
        "y": 16, "z": 6, ",": 43, ".": 47, "[": 33, "]": 30, "\\": 42,
    ]

    func key(_ text: String, _ halves: [Bool] = [true, false]) throws {
        var flags: CGEventFlags = []
        var parts = text.split(separator: "+").map(String.init)
        let last = parts.removeLast()
        for part in parts {
            switch part {
            case "cmd": flags.insert(.maskCommand)
            case "shift": flags.insert(.maskShift)
            case "opt": flags.insert(.maskAlternate)
            case "ctrl": flags.insert(.maskControl)
            default: throw Failure(why: "unknown key \(text)")
            }
        }
        guard let code = Self.codes[last] else { throw Failure(why: "unknown key \(text)") }
        if last.hasPrefix("f"), last.count > 1 { flags.insert(.maskSecondaryFn) }
        for isDown in halves {
            let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: isDown)
            event?.flags = flags
            event?.postToPid(pid)
        }
    }

    func type(_ text: String) {
        for letter in text {
            let units = Array(String(letter).utf16)
            let code = Self.codes[letter.lowercased()] ?? 0
            for isDown in [true, false] {
                let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: isDown)
                event?.flags = []
                event?.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
                event?.postToPid(pid)
            }
            usleep(8_000)
        }
    }

    // MARK: Pointer

    /// The middle of an element, when the app itself is there on the screen and nothing over it.
    func place(_ wanted: String, _ x: CGFloat = 0.5, _ y: CGFloat = 0.5) throws -> CGPoint {
        let end = Date.now + 2
        var other: pid_t = 0
        repeat {
            let rect = frame(try wait(wanted))
            let point = CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y)
            var hit: AXUIElement?
            var owner: pid_t = 0
            AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(point.x), Float(point.y), &hit)
            if let hit { AXUIElementGetPid(hit, &owner) }
            if owner == pid { return point }
            other = owner
            usleep(50_000)
        } while Date.now < end
        throw Failure(why: "\(wanted) is covered by another app: \(NSRunningApplication(processIdentifier: other)?.localizedName ?? "\(other)")")
    }

    /// Where the pointer must be. When it is elsewhere, a person took it, and the test stops.
    var pointer: CGPoint?

    func check() throws {
        guard let pointer, var now = CGEvent(source: nil)?.location else { return }
        // A slow Mac shows the last move a little later.
        for _ in 0..<20 where hypot(now.x - pointer.x, now.y - pointer.y) > 3 {
            usleep(10_000)
            now = CGEvent(source: nil)?.location ?? now
        }
        if hypot(now.x - pointer.x, now.y - pointer.y) <= 3 { return }
        self.pointer = nil
        // Esc ends a drag before the button goes up, so nothing lands in another window.
        try key("esc")
        for isDown in [true, false] where NSWorkspace.shared.frontmostApplication?.processIdentifier == pid {
            CGEvent(keyboardEventSource: nil, virtualKey: 53, keyDown: isDown)?.post(tap: .cghidEventTap)
        }
        usleep(100_000)
        mouse(.leftMouseUp, now)
        throw Failure(why: "somebody moved the pointer")
    }

    func mouse(_ type: CGEventType, _ point: CGPoint, _ clicks: Int64 = 1, _ flags: CGEventFlags = []) {
        let button: CGMouseButton = type == .rightMouseDown || type == .rightMouseUp ? .right : .left
        let event = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: button)
        event?.setIntegerValueField(.mouseEventClickState, value: clicks)
        event?.flags = flags
        event?.post(tap: .cghidEventTap)
        usleep(15_000)
    }

    func drag(_ from: CGPoint, _ to: CGPoint, _ flags: CGEventFlags, drops: Bool) throws {
        mouse(.mouseMoved, from)
        mouse(.leftMouseDown, from, 1, flags)
        for step in 1...20 {
            pointer = CGPoint(x: from.x + (to.x - from.x) * CGFloat(step - 1) / 20, y: from.y + (to.y - from.y) * CGFloat(step - 1) / 20)
            try check()
            let part = CGFloat(step) / 20
            mouse(.leftMouseDragged, CGPoint(x: from.x + (to.x - from.x) * part, y: from.y + (to.y - from.y) * part), 1, flags)
        }
        pointer = to
        usleep(200_000)
        if !drops { return }
        try check()
        mouse(.leftMouseUp, to, 1, flags)
        pointer = nil
    }

    // MARK: Steps

    func act(_ line: String) throws {
        // Parts between quotes may have spaces.
        var parts: [String] = []
        for (index, piece) in line.split(separator: "\"", omittingEmptySubsequences: false).enumerated() {
            parts += index % 2 == 1 ? [String(piece)] : piece.split(separator: " ").map(String.init)
        }
        guard let verb = parts.first else { return }
        let one = parts.count > 1 ? parts[1] : ""
        let two = parts.count > 2 ? parts[2] : ""
        switch verb {
        case "#": break
        case "front":
            NSRunningApplication(processIdentifier: pid)?.activate()
            _ = try wait(one, 10)
        case "corner":
            // The lower left corner of the screen, away from questions of macOS in the middle.
            var size = CGSize.zero
            guard let window = roots.first(where: { value($0, "AXRole") as? String == "AXWindow" }) else { throw Failure(why: "no window") }
            if let found = value(window, kAXSizeAttribute) { AXValueGetValue(found as! AXValue, .cgSize, &size) }
            // Above the Dock, which would take the clicks.
            let dock = NSScreen.main?.visibleFrame.minY ?? 0
            var place = CGPoint(x: 90, y: CGDisplayBounds(CGMainDisplayID()).height - size.height - max(dock, 20))
            AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &place)!)
        case "wait": _ = try wait(one, Double(two) ?? 5)
        case "ids":
            // All identifiers that begin so, with their words.
            var found: [String] = []
            func visit(_ element: AXUIElement) {
                let name = id(element)
                if name.hasPrefix(one) { found.append("\(name)\t\(words(element))") }
                for child in children(element) { visit(child) }
            }
            for root in roots where one.hasPrefix("menu:") || value(root, "AXRole") as? String != "AXMenuBar" { visit(root) }
            for name in found { print(name) }
        case "frame":
            let rect = frame(try wait(one))
            print("\(rect.minX) \(rect.minY) \(rect.width) \(rect.height)")
        case "row":
            // The words of a row and of the parts in it.
            let row = try wait(one)
            print(([words(row)] + children(row).map { "\(id($0))=\(words($0))" }).joined(separator: "; "))
        case "gone":
            let end = Date.now + (Double(two) ?? 5)
            while find(one) != nil { if Date.now > end { throw Failure(why: "\(one) is still there") } else { usleep(30_000) } }
        case "expect": _ = try wait(one) { words($0).contains(two) }
        case "is": print("\(one): \(words(try wait(one)))")
        case "press":
            let answer = AXUIElementPerformAction(try wait(one) { two.isEmpty || words($0).contains(two) }, kAXPressAction as CFString)
            guard answer == .success || answer == .cannotComplete else { throw Failure(why: "cannot press \(one): \(answer.rawValue)") }
        case "menu": AXUIElementPerformAction(try wait(one), kAXShowMenuAction as CFString)
        case "choose":
            AXUIElementPerformAction(try wait(one), kAXPressAction as CFString)
            usleep(300_000)
            type(two)
            try key("return")
        case "help": print(value(try wait(one), "AXHelp") as? String ?? "")
        case "wheel":  // over an element, so many lines to the left (or, below zero, to the right)
            mouse(.mouseMoved, try place(one))
            for _ in 0..<12 {
                CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 2, wheel1: 0, wheel2: Int32(two) ?? 1, wheel3: 0)?.post(tap: .cghidEventTap)
                usleep(20_000)
            }
        case "scroll":  // the list of the left pane, by so many points, so many times
            // The list itself can be much higher than the window, so its middle is not always in view.
            let head = try place("left:column:name")
            mouse(.mouseMoved, CGPoint(x: head.x, y: head.y + 80))
            for _ in 0..<(Int(two) ?? 1) {
                CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: -(Int32(one) ?? 0), wheel2: 0, wheel3: 0)?.post(tap: .cghidEventTap)
                usleep(8_000)
            }
        case "scrolltop":
            mouse(.mouseMoved, try place(one))
            for _ in 0..<60 {
                CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: 2000, wheel2: 0, wheel3: 0)?.post(tap: .cghidEventTap)
                usleep(5000)
            }
        case "reopen":
            if let bundle = NSRunningApplication(processIdentifier: pid)?.bundleURL {
                NSWorkspace.shared.openApplication(at: bundle, configuration: .init())
            }
        case "set": AXUIElementSetAttributeValue(try wait(one), kAXValueAttribute as CFString, two as CFString)
        case "more", "less":
            AXUIElementPerformAction(try wait(one), (verb == "more" ? kAXIncrementAction : kAXDecrementAction) as CFString)
        case "key": try key(one)
        case "keydown": try key(one, [true])
        case "keyup": try key(one, [false])
        case "point":
            mouse(.mouseMoved, try place(one))
            usleep(200_000)
        case "type": type(one)
        case "click", "cmdclick", "shiftclick":
            let flags: CGEventFlags = verb == "cmdclick" ? .maskCommand : verb == "shiftclick" ? .maskShift : []
            let point = try place(one, CGFloat(Double(two) ?? 0.5))
            mouse(.mouseMoved, point)
            mouse(.leftMouseDown, point, 1, flags)
            mouse(.leftMouseUp, point, 1, flags)
        case "double":
            let point = try place(one)
            for clicks in [1, 2] as [Int64] {
                mouse(.leftMouseDown, point, clicks)
                mouse(.leftMouseUp, point, clicks)
            }
        case "right":
            let point = try place(one)
            mouse(.rightMouseDown, point)
            mouse(.rightMouseUp, point)
        case "drag", "hold", "optdrag", "cmddrag":
            let flags: CGEventFlags = verb == "optdrag" ? .maskAlternate : verb == "cmddrag" ? .maskCommand : []
            let x = parts.count > 3 ? CGFloat(Double(parts[3]) ?? 0.5) : 0.5
            let y = parts.count > 4 ? CGFloat(Double(parts[4]) ?? 0.5) : 0.5
            try drag(try place(one, 0.3), try place(two, x, y), flags, drops: verb != "hold")
        case "drop":
            try check()
            mouse(.leftMouseUp, pointer ?? CGEvent(source: nil)!.location)
            pointer = nil
        case "tree":
            if one.isEmpty { for root in roots.dropLast() { tree(root, 0, 12) } } else { tree(try wait(one), 0, Int(two) ?? 12) }
        case "alone": try check()
        case "sleep": usleep(UInt32((Double(one) ?? 0) * 1_000_000))
        case "say": print(line.dropFirst(4))
        default: throw Failure(why: "unknown step: \(line)")
        }
    }
}

setvbuf(stdout, nil, _IOLBF, 0)
guard CommandLine.arguments.count > 1, let pid = pid_t(CommandLine.arguments[1]) else {
    print("usage: werf-drive <pid> [-k] < steps")
    exit(2)
}
guard AXIsProcessTrusted() else {
    print("This terminal may not use Accessibility. Allow it in System Settings, Privacy & Security.")
    exit(3)
}
let driver = Driver(pid)
/// With `-k` it goes on after a failure and ends each answer with a line that has only a dot.
let goesOn = CommandLine.arguments.contains("-k")
while let line = readLine() {
    do {
        try driver.act(line)
    } catch {
        print("FAIL at: \(line)\n  \((error as? Failure)?.why ?? "\(error)")")
        if !goesOn { exit(1) }
    }
    if goesOn { print(".") }
}
