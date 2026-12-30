import AppKit
import QuickLookUI

struct Failure: Error { var why: String }

/// An element as a screen reader would meet it: a view, a part of SwiftUI or a line of a menu.
struct Element {
    let object: NSObject

    func ask(_ name: String) -> Any? {
        object.responds(to: Selector((name))) ? object.value(forKey: name) : nil
    }

    private func flag(_ name: String) -> Bool? {
        object.responds(to: Selector((name))) ? object.value(forKey: name) as? Bool : nil
    }

    /// Does an act of the element, such as `accessibilityPerformPress`.
    func act(_ name: String) {
        if object.responds(to: Selector((name))) { object.perform(Selector((name))) }
    }

    var item: NSMenuItem? { object as? NSMenuItem }
    /// A text field is told by its cell, but has the name itself.
    var id: String {
        let own = ask("accessibilityIdentifier") as? String ?? ""
        return own.isEmpty ? (object as? NSCell)?.controlView?.accessibilityIdentifier() ?? "" : own
    }
    var role: String { (ask("accessibilityRole") as? String ?? "?").replacing("AX", with: "") }
    var frame: NSRect { (ask("accessibilityFrame") as? NSValue)?.rectValue ?? .zero }

    var words: String {
        if let item {
            return ([item.title] + (item.isEnabled ? [] : ["(grey)"]) + (item.state == .on ? ["(on)"] : [])).joined(separator: " | ")
        }
        var words: [String] = []
        for name in ["accessibilityLabel", "accessibilityTitle", "accessibilityValue"] {
            let one = ask(name)
            let text = one as? String ?? (one as? NSAttributedString)?.string ?? (one as? NSNumber)?.stringValue ?? ""
            if !text.isEmpty, !words.contains(text) { words.append(text) }
        }
        if flag("isAccessibilityEnabled") == false, !(object is NSWindow) { words.append("(grey)") }
        if flag("isAccessibilitySelected") == true { words.append("(selected)") }
        return words.joined(separator: " | ")
    }

    var children: [Element] {
        if let item { return item.submenu.map(Self.lines) ?? [] }
        let all = ask("accessibilityChildren") as? [Any] ?? []
        return NSAccessibility.unignoredChildren(from: all).compactMap { ($0 as? NSObject).map(Element.init) }
    }

    static func lines(_ menu: NSMenu) -> [Element] {
        menu.update()
        return menu.items.map(Element.init)
    }
}

/// The steps of Tests/drive. They are read on a thread of their own, and each look and act is on the main one.
nonisolated final class Steps: @unchecked Sendable {
    /// Only used on the main thread.
    private var openMenu: NSMenu?

    init() {
        for (name, isOpen) in [(NSMenu.didBeginTrackingNotification, true), (NSMenu.didEndTrackingNotification, false)] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [self] note in
                let menu = note.object as? NSMenu
                if menu?.supermenu == nil { openMenu = isOpen ? menu : nil }
            }
        }
        MainActor.assumeIsolated { StageDrag.installMenus { [self] in openMenu = $0 } }
    }

    func readAll() {
        while let line = readLine() {
            do { try act(line) } catch { print("FAIL at: \(line)\n  \((error as? Failure)?.why ?? "\(error)")") }
            print(".")
        }
        exit(0)
    }

    private func main<T: Sendable>(_ body: @MainActor () throws -> T) rethrows -> T {
        try DispatchQueue.main.sync { try MainActor.assumeIsolated(body) }
    }

    // MARK: Looking

    @MainActor private func roots(_ wanted: String) -> [Element] {
        if wanted.hasPrefix("menu:") { return NSApp.mainMenu.map(Element.lines) ?? [] }
        // Behind a locked screen macOS does not take the window of Quick Look away, so Werf says if it is open.
        let windows = NSApp.windows.filter { $0.isVisible && $0.canBecomeKey && (!($0 is QLPreviewPanel) || model.look != nil) }
        return (openMenu.map(Element.lines) ?? []) + windows.map(Element.init) + windows.compactMap(\.attachedSheet).map(Element.init)
    }

    @MainActor private func visit(_ wanted: String, _ body: (Element) -> Bool) {
        var queue = roots(wanted)
        var next = 0
        while next < queue.count {
            if !body(queue[next]) { return }
            queue += queue[next].children
            next += 1
        }
    }

    @MainActor private func find(_ wanted: String) -> Element? {
        var found: Element?
        visit(wanted) { element in
            if element.id == wanted { found = element }
            return found == nil
        }
        return found
    }

    /// Waits for an element and gives what the body makes of it.
    @discardableResult
    private func with<T: Sendable>(
        _ wanted: String, _ seconds: Double = 5, holds text: String = "", _ body: @MainActor (Element) throws -> T
    ) throws -> T {
        let end = Date.now + seconds
        var last = ""
        repeat {
            let found: T? = try main {
                guard let element = find(wanted) else { return nil }
                last = element.words
                return try last.contains(text) || text.isEmpty ? body(element) : nil
            }
            if let found { return found }
            usleep(20_000)
        } while Date.now < end
        throw Failure(why: "\(wanted) is not there \(last)")
    }

    /// Draws the window that holds an element into a file. The part of macOS around it is not in the picture.
    @MainActor private func picture(_ wanted: String) throws -> NSBitmapImageRep {
        let point = try find(wanted).map { NSPoint(x: $0.frame.midX, y: $0.frame.midY) } ?? { throw Failure(why: "\(wanted) is not there") }()
        let windows = [NSApp.keyWindow?.sheetParent == nil ? nil : NSApp.keyWindow].compactMap(\.self) + NSApp.orderedWindows
        guard let view = windows.first(where: { $0.isVisible && $0.frame.contains(point) })?.contentView,
            let image = view.bitmapImageRepForCachingDisplay(in: view.bounds)
        else { throw Failure(why: "no picture of \(wanted)") }
        view.cacheDisplay(in: view.bounds, to: image)
        // A dialog of macOS has no ground of its own in such a picture.
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
        Theme.window.setFill()
        view.bounds.fill(using: .destinationOver)
        NSGraphicsContext.restoreGraphicsState()
        // The view of a terminal stays black in such a picture, so it draws itself once more.
        func screens(_ view: NSView) -> [TerminalScreen] { [view as? TerminalScreen].compactMap(\.self) + view.subviews.flatMap(screens) }
        for screen in screens(view) where !screen.isHiddenOrHasHiddenAncestor {
            guard let part = screen.bitmapImageRepForCachingDisplay(in: screen.bounds), let context = NSGraphicsContext(bitmapImageRep: part) else { continue }
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            screen.draw(screen.bounds)
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
            let place = screen.convert(screen.bounds, to: view)
            let fromBelow = view.isFlipped ? NSRect(x: place.minX, y: view.bounds.height - place.maxY, width: place.width, height: place.height) : place
            Theme.window.setFill()
            fromBelow.fill()
            part.draw(in: fromBelow, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: false, hints: nil)
            NSGraphicsContext.restoreGraphicsState()
        }
        return image
    }

    @MainActor private func picture(_ wanted: String, to file: String) throws {
        try picture(wanted).representation(using: .png, properties: [:])?.write(to: URL(filePath: file))
    }

    /// Says how a window differs from its reference. The edges of letters and a blinking caret may.
    @MainActor private func compare(_ wanted: String, with file: String) throws {
        let new = try picture(wanted).representation(using: .png, properties: [:]).flatMap(NSBitmapImageRep.init(data:))
        guard let new, let old = NSBitmapImageRep(data: try Data(contentsOf: URL(filePath: file))) else { throw Failure(why: "no picture") }
        guard new.pixelsWide == old.pixelsWide, new.pixelsHigh == old.pixelsHigh, new.bytesPerRow == old.bytesPerRow, new.samplesPerPixel == old.samplesPerPixel,
            let one = new.bitmapData, let two = old.bitmapData
        else { throw Failure(why: "another size: \(new.pixelsWide) x \(new.pixelsHigh), not \(old.pixelsWide) x \(old.pixelsHigh)") }
        var (count, left, top, right, bottom) = (0, Int.max, Int.max, 0, 0)
        for y in 0..<new.pixelsHigh {
            for x in 0..<new.pixelsWide {
                let at = y * new.bytesPerRow + x * new.samplesPerPixel
                guard (0..<3).contains(where: { abs(Int(one[at + $0]) - Int(two[at + $0])) > 24 }) else { continue }
                count += 1
                (left, top, right, bottom) = (min(left, x), min(top, y), max(right, x), max(bottom, y))
            }
        }
        if count > 150 { throw Failure(why: "\(count) pixels differ, in \(left),\(top) to \(right),\(bottom)") }
    }

    // MARK: Events

    private static let codes: [String: UInt16] = [
        "return": 36, "tab": 48, "space": 49, "delete": 51, "esc": 53, "up": 126, "down": 125, "left": 123, "right": 124,
        "f5": 96, "f6": 97, "1": 18, "2": 19, "3": 20, "a": 0, "b": 11, "c": 8, "d": 2, "e": 14, "f": 3, "g": 5, "h": 4, "i": 34, "j": 38, "k": 40,
        "l": 37, "m": 46, "n": 45, "o": 31, "p": 35, "q": 12, "r": 15, "s": 1, "t": 17, "u": 32, "v": 9, "w": 13, "x": 7,
        "y": 16, "z": 6, ",": 43, ".": 47, "[": 33, "]": 30, "\\": 42,
    ]
    private static let letters: [String: Int] = [
        "return": 13, "tab": 9, "space": 32, "delete": 127, "esc": 27, "up": NSUpArrowFunctionKey, "down": NSDownArrowFunctionKey,
        "left": NSLeftArrowFunctionKey, "right": NSRightArrowFunctionKey, "f5": NSF5FunctionKey, "f6": NSF6FunctionKey,
    ]

    @MainActor private func send(_ text: String, plain: String, _ flags: NSEvent.ModifierFlags, _ code: UInt16, _ types: [NSEvent.EventType] = [.keyDown, .keyUp]) {
        for type in types {
            let event = NSEvent.keyEvent(
                with: type, location: .zero, modifierFlags: flags, timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: NSApp.keyWindow?.windowNumber ?? 0, context: nil, characters: text, charactersIgnoringModifiers: plain,
                isARepeat: false, keyCode: code)
            if let event { NSApp.postEvent(event, atStart: false) }
        }
    }

    private func key(_ text: String, _ types: [NSEvent.EventType] = [.keyDown, .keyUp]) throws {
        var parts = text.split(separator: "+").map(String.init)
        let last = parts.removeLast()
        var flags: NSEvent.ModifierFlags = []
        for part in parts {
            switch part {
            case "cmd": flags.insert(.command)
            case "shift": flags.insert(.shift)
            case "opt": flags.insert(.option)
            case "ctrl": flags.insert(.control)
            default: throw Failure(why: "unknown key \(text)")
            }
        }
        // Esc ends a drag, as macOS does.
        if last == "esc", main({ StageDrag.current?.cancel() != nil }) { return }
        if last == "esc", main({ openMenu.map { $0.cancelTracking(); openMenu = nil } != nil }) { return }
        guard let code = Self.codes[last] else { throw Failure(why: "unknown key \(text)") }
        let letter = Self.letters[last].flatMap(UnicodeScalar.init).map(String.init) ?? last
        if Self.letters[last] ?? 0 > 0xF000 { flags.insert(.function) }
        main { send(letter, plain: flags.contains(.shift) ? letter.uppercased() : letter, flags, code, types) }
        usleep(20_000)
    }

    private func type(_ text: String) {
        for letter in text.map(String.init) {
            main { send(letter, plain: letter, letter == letter.lowercased() ? [] : .shift, Self.codes[letter.lowercased()] ?? 0) }
            usleep(4_000)
        }
        usleep(20_000)
    }

    private func click(_ wanted: String, _ x: Double, _ flags: NSEvent.ModifierFlags = [], isRight: Bool = false, times: Int = 1) throws {
        // What just came may still move to its place.
        var before = try with(wanted) { $0.frame }
        for _ in 0..<40 {
            usleep(25_000)
            let now = try with(wanted) { $0.frame }
            if now == before { break }
            before = now
        }
        let (window, place): (NSWindow, NSPoint) = try with(wanted) { element in
            let rect = element.frame
            let point = NSPoint(x: rect.minX + rect.width * x, y: rect.midY)
            // The window that has the keyboard lies above all others, also when macOS does not bring it to the front.
            let windows = [NSApp.keyWindow].compactMap(\.self) + NSApp.orderedWindows
            guard !rect.isEmpty, let window = windows.first(where: { $0.isVisible && $0.canBecomeKey && $0.frame.contains(point) }) else {
                throw Failure(why: "\(wanted) is not in a window: \(rect)")
            }
            return (window, window.convertPoint(fromScreen: point))
        }
        // One by one, as a hand does it: the app draws between two clicks.
        for count in 1...times {
            for type in isRight ? [NSEvent.EventType.rightMouseDown, .rightMouseUp] : [.leftMouseDown, .leftMouseUp] {
                main {
                    let event = NSEvent.mouseEvent(
                        with: type, location: place, modifierFlags: flags,
                        timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
                        eventNumber: 0, clickCount: count, pressure: 1)
                    if let event { NSApp.postEvent(event, atStart: false) }
                }
                usleep(15_000)
            }
        }
        usleep(40_000)
    }

    /// What the pointer lies on, without a click.
    private weak var pointed: NSView?

    private func point(_ wanted: String) throws {
        try with(wanted) { element in
            let point = NSPoint(x: element.frame.midX, y: element.frame.midY)
            guard let window = NSApp.orderedWindows.first(where: { $0.isVisible && $0.canBecomeKey && $0.frame.contains(point) }),
                let root = window.contentView?.superview
            else { throw Failure(why: "\(wanted) is not in a window") }
            let place = window.convertPoint(fromScreen: point)
            func event(_ type: NSEvent.EventType) -> NSEvent? {
                NSEvent.enterExitEvent(
                    with: type, location: place, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: window.windowNumber, context: nil, eventNumber: 0, trackingNumber: 0, userData: nil)
            }
            let hit = root.hitTest(root.convert(place, from: nil))
            guard hit !== pointed else { return }
            if let old = pointed, let event = event(.mouseExited) { old.mouseExited(with: event) }
            pointed = hit
            if let event = event(.mouseEntered) { hit?.mouseEntered(with: event) }
        }
        usleep(40_000)
    }

    /// Where the pointer is while a button is held.
    private var held: (window: NSWindow, place: NSPoint)?

    @MainActor private func mouse(_ type: NSEvent.EventType, _ window: NSWindow, _ place: NSPoint) {
        let event = NSEvent.mouseEvent(
            with: type, location: place, modifierFlags: StageDrag.flags, timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)
        if let event { NSApp.sendEvent(event) }
    }

    /// From the start of one element to a place in another; the button stays down. `y` is from above, as in Tests/drive.
    private func drag(_ from: String, _ to: String, _ x: Double, _ y: Double, _ flags: NSEvent.ModifierFlags) throws {
        let start = try with(from) { NSPoint(x: $0.frame.minX + $0.frame.width * 0.3, y: $0.frame.midY) }
        let end = try with(to) { NSPoint(x: $0.frame.minX + $0.frame.width * x, y: $0.frame.maxY - $0.frame.height * y) }
        try main {
            guard let window = NSApp.orderedWindows.first(where: { $0.isVisible && $0.canBecomeKey && $0.frame.contains(start) }) else {
                throw Failure(why: "\(from) is not in a window")
            }
            StageDrag.flags = flags
            let (from, to) = (window.convertPoint(fromScreen: start), window.convertPoint(fromScreen: end))
            mouse(.leftMouseDown, window, from)
            for step in 1...12 {
                let part = Double(step) / 12
                let place = NSPoint(x: from.x + (to.x - from.x) * part, y: from.y + (to.y - from.y) * part)
                if let drag = StageDrag.current { drag.move(to: place) } else { mouse(.leftMouseDragged, window, place) }
            }
            StageDrag.current?.move(to: to)
            held = (window, to)
        }
        usleep(60_000)
    }

    @MainActor private func drop() {
        if let drag = StageDrag.current { drag.drop() } else if let held { mouse(.leftMouseUp, held.window, held.place) }
        held = nil
        StageDrag.flags = []
    }

    private func press(_ wanted: String, _ text: String) throws {
        // An act may open a menu or a question, which only returns when it is closed.
        try with(wanted, holds: text) { element in
            nonisolated(unsafe) let object = element.object
            RunLoop.main.perform(inModes: [.common]) {
                MainActor.assumeIsolated {
                    if let item = object as? NSMenuItem, let menu = item.menu {
                        self.openMenu?.cancelTracking()
                        self.openMenu = nil
                        menu.performActionForItem(at: menu.index(of: item))
                    } else {
                        Element(object: object).act("accessibilityPerformPress")
                    }
                }
            }
        }
        usleep(40_000)
        // A menu that is closing still takes the next click.
        for _ in 0..<50 where main({ openMenu != nil && element(wanted, isIn: openMenu) }) { usleep(20_000) }
    }

    @MainActor private func element(_ wanted: String, isIn menu: NSMenu?) -> Bool {
        menu?.items.contains { $0.accessibilityIdentifier() == wanted || element(wanted, isIn: $0.submenu) } ?? false
    }

    private func perform(_ wanted: String, _ body: @escaping @MainActor (Element) -> Void) throws {
        try with(wanted) { element in
            nonisolated(unsafe) let object = element.object
            RunLoop.main.perform(inModes: [.common]) { MainActor.assumeIsolated { body(Element(object: object)) } }
        }
        usleep(40_000)
    }

    // MARK: Steps

    private func act(_ line: String) throws {
        // Parts between quotes may have spaces.
        var parts: [String] = []
        for (index, piece) in line.split(separator: "\"", omittingEmptySubsequences: false).enumerated() {
            parts += index % 2 == 1 ? [String(piece)] : piece.split(separator: " ").map(String.init)
        }
        guard let verb = parts.first else { return }
        let one = parts.count > 1 ? parts[1] : ""
        let two = parts.count > 2 ? parts[2] : ""
        switch verb {
        case "#", "corner", "alone": break
        case "front": try with(one, 10) { _ in }
        case "wait": try with(one, Double(two) ?? 5) { _ in }
        case "expect": try with(one, holds: two) { _ in }
        case "is": print("\(one): \(try with(one) { $0.words })")
        case "row": print(try with(one) { row in ([row.words] + row.children.map { "\($0.id)=\($0.words)" }).joined(separator: "; ") })
        case "ids":
            let found = main {
                var found: [String] = []
                visit(one) { element in
                    if element.id.hasPrefix(one) { found.append("\(element.id)\t\(element.words)") }
                    return true
                }
                return found
            }
            for name in found { print(name) }
        case "frame":
            let rect = try with(one) { $0.frame }
            print("\(rect.minX) \(rect.minY) \(rect.width) \(rect.height)")
        case "gone":
            let end = Date.now + (Double(two) ?? 5)
            while main({ find(one) != nil }) { if Date.now > end { throw Failure(why: "\(one) is still there") } else { usleep(20_000) } }
        case "press": try press(one, two)
        case "menu": try perform(one) { $0.act("accessibilityPerformShowMenu") }
        case "choose":
            // The list of SwiftUI opens a menu that follows the pointer; this one closes at once and is used then.
            nonisolated(unsafe) var token: (any NSObjectProtocol)?
            main {
                token = NotificationCenter.default.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: nil) { note in
                    nonisolated(unsafe) let object = note.object
                    MainActor.assumeIsolated {
                        guard let menu = object as? NSMenu, let index = menu.items.firstIndex(where: { $0.title == two }) else { return }
                        menu.performActionForItem(at: index)
                        menu.cancelTrackingWithoutAnimation()
                    }
                }
            }
            try press(one, "")
            usleep(300_000)
            main { token.map(NotificationCenter.default.removeObserver) }
        case "help": print(try with(one) { ($0.item.map { $0.accessibilityHelp() } ?? $0.ask("accessibilityHelp") as? String) ?? "" })
        case "wheel":
            // The view under the middle of the element gets the wheel, as macOS gives it.
            try with(one) { element in
                guard let window = NSApp.windows.first(where: { $0.isVisible && $0.frame.contains(NSPoint(x: element.frame.midX, y: element.frame.midY)) }),
                    let root = window.contentView?.superview
                else { return }
                let point = window.convertPoint(fromScreen: NSPoint(x: element.frame.midX, y: element.frame.midY))
                for _ in 0..<12 {
                    guard let wheel = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 2, wheel1: 0, wheel2: Int32(two) ?? 1, wheel3: 0),
                        let event = NSEvent(cgEvent: wheel)
                    else { return }
                    root.hitTest(root.convert(point, from: nil))?.scrollWheel(with: event)
                }
            }
        case "scrolltop":
            try with(one) { _ in }
            main {
                @MainActor func screens(_ view: NSView) -> [TerminalScreen] {
                    ((view as? TerminalScreen).map { [$0] } ?? []) + view.subviews.flatMap(screens)
                }
                for screen in NSApp.windows.compactMap(\.contentView).flatMap(screens) where !screen.isHiddenOrHasHiddenAncestor { screen.scrollTo(row: 0) }
            }
        case "scroll":  // the largest scrolling view of the window, by so many points, so many times
            let (points, times) = (Double(one) ?? 0, Int(two) ?? 1)
            for _ in 0..<times {
                main {
                    @MainActor func all(_ view: NSView) -> [NSScrollView] { ((view as? NSScrollView).map { [$0] } ?? []) + view.subviews.flatMap(all) }
                    let views = NSApp.windows.compactMap(\.contentView).flatMap(all).filter { !$0.isHiddenOrHasHiddenAncestor }
                    guard let view = views.max(by: { ($0.documentView?.frame.height ?? 0) < ($1.documentView?.frame.height ?? 0) }) else { return }
                    let origin = view.contentView.bounds.origin
                    view.contentView.scroll(to: NSPoint(x: origin.x, y: origin.y + points))
                    view.reflectScrolledClipView(view.contentView)
                }
                usleep(8_000)
            }
        case "reopen": main { _ = NSApp.delegate?.applicationShouldHandleReopen?(NSApp, hasVisibleWindows: false) }
        case "set": try perform(one) { $0.object.setValue(two, forKey: "accessibilityValue") }
        case "more": try perform(one) { $0.act("accessibilityPerformIncrement") }
        case "less": try perform(one) { $0.act("accessibilityPerformDecrement") }
        case "key": try key(one)
        case "keydown": try key(one, [.keyDown])
        case "keyup": try key(one, [.keyUp])
        case "point": try point(one)
        case "type": type(one)
        case "click": try click(one, Double(two) ?? 0.5)
        case "cmdclick": try click(one, Double(two) ?? 0.5, .command)
        case "shiftclick": try click(one, Double(two) ?? 0.5, .shift)
        case "double": try click(one, 0.5, times: 2)
        case "right": try click(one, 0.5, isRight: true)
        case "tree":
            let lines = main {
                var lines: [String] = []
                @MainActor func add(_ element: Element, _ depth: Int) {
                    let box = element.frame.integral
                    lines.append(String(repeating: "  ", count: depth) + "\(element.role) [\(element.id)] \(element.words) {\(box)}")
                    if depth < Int(two) ?? 12 { for child in element.children { add(child, depth + 1) } }
                }
                for root in one.isEmpty ? roots("") : find(one).map({ [$0] }) ?? [] { add(root, 0) }
                return lines
            }
            for line in lines { print(line) }
        case "windows":
            for text in main({ (NSApp.orderedWindows + NSApp.windows.filter { !NSApp.orderedWindows.contains($0) }).map { "\($0.className) \($0.isVisible) \($0.canBecomeKey) \($0.isKeyWindow) \($0.frame) \($0.title)" } }) { print(text) }
        case "picture": try main { try picture(one, to: two) }
        case "compare": try main { try compare(one, with: two) }
        case "closelook": main { QLPreviewPanel.shared()?.performClose(nil) }
        case "sleep": usleep(UInt32((Double(one) ?? 0) * 1_000_000))
        case "say": print(line.dropFirst(4))
        case "drag", "hold", "optdrag", "cmddrag":
            func share(_ index: Int) -> Double { parts.count > index ? Double(parts[index]) ?? 0.5 : 0.5 }
            try drag(one, two, share(3), share(4), verb == "optdrag" ? .option : verb == "cmddrag" ? .command : [])
            if verb != "hold" { main { drop() } }
        case "drop": main { drop() }
        default: throw Failure(why: "unknown step: \(line)")
        }
    }
}
