import AppKit
import SwiftUI
import WerfCore

/// The lower area with its one, two or three parts (SC11).
final class LowerView: NSView {
    private let app: AppModel
    private let halves: [HalfView]
    private let divider = Edge()
    private let thirdEdge = Edge()

    init(_ app: AppModel) {
        self.app = app
        halves = (0..<LowerArea.mostHalves).map { HalfView(app, $0) }
        super.init(frame: .zero)
        clipsToBounds = true
        divider.name = app.texts["low.divider.aria"]
        divider.setAccessibilityIdentifier("lower.divider")
        divider.onDrag = { [weak self] in self?.drag(to: $0 + 3) }
        divider.onReset = {
            app.lower.area.leftShare = 0.5
            app.windowChanged()
        }
        divider.onStep = { [weak self] in
            guard let self else { return }
            drag(to: halves[0].frame.width + $0 * bounds.width)
        }
        thirdEdge.name = app.texts["low.thirdEdge.aria"]
        thirdEdge.setAccessibilityIdentifier("lower.thirdEdge")
        thirdEdge.onDrag = { [weak self] in self?.drag(third: $0 + 3) }
        thirdEdge.onReset = {
            app.lower.area.thirdShare = LowerArea.thirdAtStart
            app.windowChanged()
        }
        thirdEdge.onStep = { [weak self] in
            guard let self else { return }
            drag(third: halves[2].frame.minX + $0 * bounds.width)
        }
        for half in halves { addSubview(half) }
        addSubview(divider)
        addSubview(thirdEdge)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityIdentifier("lower")
        setAccessibilityLabel(app.texts["tool.lower.aria"])
        follow { [weak self] in self?.update() }
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    private func update() {
        _ = (app.lower.area.leftShare, app.lower.area.thirdShare)
        let count = app.lower.halves.count
        for (number, half) in halves.enumerated() { half.isHidden = number >= count }
        divider.isHidden = count < 2
        thirdEdge.isHidden = count < 3
        needsLayout = true
    }

    var widths: [CGFloat] { halves.map(\.frame.width) }
    /// What a test asks: whether the light of each tab moves.
    var glows: [[Bool?]] { halves.map(\.glows) }
    private static let line = 1.0

    private func drag(to x: CGFloat) {
        app.lower.area.halves = app.lower.halves.map { _ in .init() }
        app.lower.area.drag(divider: x, in: bounds.width, divider: Self.line)
        app.windowChanged()
    }

    private func drag(third x: CGFloat) {
        app.lower.area.halves = app.lower.halves.map { _ in .init() }
        app.lower.area.drag(third: x, in: bounds.width, divider: Self.line)
        app.windowChanged()
    }

    override func layout() {
        super.layout()
        var area = app.lower.area
        area.halves = app.lower.halves.map { _ in .init() }
        let left = area.leftWidth(in: bounds.width, divider: Self.line)
        halves[0].frame = NSRect(x: 0, y: 0, width: left, height: bounds.height)
        guard app.lower.halves.count > 1 else { return }
        let third = area.thirdWidth(in: bounds.width, divider: Self.line)
        let end = third > 0 ? bounds.width - third - Self.line : bounds.width
        halves[1].frame = NSRect(x: left + Self.line, y: 0, width: max(end - left - Self.line, 0), height: bounds.height)
        divider.frame = NSRect(x: left - 3, y: 0, width: 7, height: bounds.height)
        divider.share = area.leftShare
        guard app.lower.halves.count > 2 else { return }
        halves[2].frame = NSRect(x: end + Self.line, y: 0, width: third, height: bounds.height)
        thirdEdge.frame = NSRect(x: end - 3, y: 0, width: 7, height: bounds.height)
        thirdEdge.share = 1 - area.thirdShare
    }

    override func accessibilityChildren() -> [Any]? { subviews.filter { !$0.isHidden } }
}

/// One half: its tabs, the quiet line, and the screen of the tab in front.
final class HalfView: NSView, NSDraggingSource {
    private let app: AppModel
    private let number: Int
    private let content: LowerContent
    private var tabPool = Pool<String, LowerTabPress>()
    private var partPool = Pool<String, TextPress>()
    private var tabs: [LowerTabPress] = []
    private var pins: [Int: TextPress] = [:]
    private var closers: [TextPress] = []
    private var nameField: TabNameField?
    /// Where a dragged tab would land.
    private var tabGap: Int? { didSet { if tabGap != oldValue { needsDisplay = true } } }
    private let newTab = TextPress()
    private let split = TextPress()
    /// The button of the third part, at the right end of the last one (D45).
    private let third = TextPress()
    private let changes = TextPress()
    private let quiet = NSTextField(labelWithString: "")
    private let quietButton = TextPress()
    private let quietClose = TextPress()
    private let continuing = Wrap()
    /// The button at the right end splits the area, or closes this half.
    private let closing = Wrap()

    init(_ app: AppModel, _ number: Int) {
        self.app = app
        self.number = number
        content = LowerContent(app, number)
        super.init(frame: .zero)
        clipsToBounds = true
        let texts = app.texts
        func set(_ button: TextPress, _ name: String, _ icon: Theme.Icon? = nil, _ act: @escaping () -> Void) {
            button.icon = icon
            button.setAccessibilityIdentifier(id(name))
            button.onPress = act
        }
        set(newTab, "new", .add) { [weak self] in self?.showNewMenu() }
        newTab.name = texts["low.new.aria"]
        set(split, "split") { app.lower.halves.count > 1 ? app.closeHalf(number) : app.splitLower() }
        set(third, "tool.third", .third) { app.run(.thirdPart) }
        third.name = texts["tool.third.aria"]
        set(changes, "changes") { [weak self] in if let tab = self?.half?.tab { app.openChanges(of: tab) } }
        changes.name = texts["low.changes"]
        set(quietButton, "quiet:button") { [weak self] in if let tab = self?.half?.tab { app.pressQuietLine(tab) } }
        set(quietClose, "quiet:close", .close) { [weak self] in if let tab = self?.half?.tab { app.closeQuietLine(tab) } }
        quietClose.name = texts["common.close"]
        for button in [changes, quietButton] {
            button.radius = Theme.Radius.chip
        }
        quiet.font = Theme.small
        quiet.lineBreakMode = .byTruncatingTail
        quiet.setAccessibilityIdentifier(id("quiet"))
        continuing.setAccessibilityIdentifier(id("continue"))
        continuing.button = quietButton
        closing.setAccessibilityIdentifier(id("cmd.closeHalf"))
        closing.setAccessibilityLabel(texts["cmd.closeHalf"])
        closing.button = split
        for view in [content, newTab, closing, third, changes, quiet, continuing, quietClose] { addSubview(view) }
        registerForDraggedTypes(DropReader.types + [DropReader.lowerTab])
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityIdentifier("lower:\(side)")
        setAccessibilityLabel(texts["low.\(side).aria"])
        follow { [weak self] in self?.update() }
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    private var side: String { Area.halfNames[number] }
    private func id(_ part: String) -> String { "lower:\(side):\(part)" }
    private var half: LowerHalf? { app.lower.halves.indices.contains(number) ? app.lower.halves[number] : nil }
    private var isActive: Bool { app.area == Area(half: number) }
    var glows: [Bool?] { tabs.map(\.glowMoves) }

    // MARK: Contents

    private func update() {
        guard let half else { return }
        let texts = app.texts
        for button in [changes, quietButton] {
            button.back = Theme.control
            button.ink = Ink(font: Theme.small, color: Theme.text, alignment: .center)
        }
        quietClose.iconColor = Theme.textDim
        quiet.textColor = Theme.textDim
        tabPool.start()
        partPool.start()
        tabs = []
        pins = [:]
        closers = []
        for (index, tab) in half.tabs.enumerated() {
            let isFront = index == half.front
            let title = app.title(of: tab)
            let call = app.call(of: tab)
            let button = tabPool.take(tab.id, in: self) { LowerTabPress() }
            button.text = title
            button.name =
                switch call {
                case .asks, .asksHere: texts["low.claudeTab.asks.aria", ["folder": app.name(of: tab)]]
                case .ready: texts["low.claudeTab.ready.aria", ["folder": app.name(of: tab)]]
                case nil: title
                }
            button.isFront = isFront
            button.call = call
            button.glow(call == .asks, isStill: app.world.reducesMotion)
            button.isTarget = tab.isDropTarget
            button.role = .radioButton
            button.stateText = texts[isFront ? "state.on" : "state.off"]
            button.toolTip = tab.kind.hasProgram ? ItemName.visible(tab.folder.absolute) : nil
            button.setAccessibilityIdentifier(id("tab:\(index + 1)"))
            button.onPress = { [app] in app.showLowerTab(tab, takesKeyboard: true) }
            button.onDouble = { [app] in app.startRenaming(tab) }
            button.onDrag = { [weak self, weak button] event in
                guard let self, let button else { return }
                beginDraggingSession(with: [DropReader.tab(tab.id, DropReader.lowerTab, button)], event: event, source: self)
            }
            button.onMenu = tab.kind.hasProgram ? { [app] _ in Self.menu(of: tab, app) } : nil
            button.needsDisplay = true
            tabs.append(button)
            if tab.kind == .terminal {
                let pin = partPool.take("\(tab.id):pin", in: self) { TextPress() }
                pin.icon = tab.stays ? .pinned : .pin
                pin.iconColor = tab.stays ? Theme.accent : Theme.textDim
                pin.name = texts["low.pin.aria"]
                pin.toolTip = texts["cmd.stayHere"]
                pin.stateText = texts[tab.stays ? "state.on" : "state.off"]
                pin.setAccessibilityIdentifier(id("tab:\(index + 1):pin"))
                pin.onPress = { [app] in app.toggleStay(tab) }
                pin.needsDisplay = true
                pins[index] = pin
            }
            let closer = partPool.take("\(tab.id):close", in: self) { TextPress() }
            closer.icon = .close
            closer.iconColor = Theme.textDim
            closer.name = texts["low.closeTab.aria", ["name": title]]
            closer.setAccessibilityIdentifier(id("tab:\(index + 1):close"))
            closer.onPress = { [app] in app.closeLowerTab(tab) }
            closer.needsDisplay = true
            closers.append(closer)
        }
        tabPool.finish()
        partPool.finish()
        // The marks of a tab stand on it.
        for view in Array(pins.values) + closers { addSubview(view) }
        updateNameField(half)
        let isSplit = app.lower.halves.count > 1
        closing.isNamed = isSplit
        split.icon = isSplit ? .closeHalf : .secondPane
        split.name = texts[isSplit ? "cmd.closeHalf" : "low.split.aria"]
        split.toolTip = texts[isSplit ? "cmd.closeHalf" : "cmd.split"]
        split.needsDisplay = true
        let count = app.lower.halves.count
        let isOpen = count == LowerArea.mostHalves
        third.isHidden = count < 2 || number != count - 1
        third.back = isOpen ? Theme.accent : nil
        third.iconColor = isOpen ? Theme.onAccent : Theme.text
        third.stateText = texts[isOpen ? "state.on" : "state.off"]
        third.toolTip = [third.name, app.keys[.thirdPart]?.symbols].compactMap(\.self).joined(separator: " ")
        third.needsDisplay = true
        let front = half.tab
        changes.isHidden = front?.kind != .claude
        updateQuiet(front)
        let controls = shownControls(front)
        // The preview and the facts tell their own.
        if front?.kind.hasProgram != false, app.controls[Area(half: number)] != controls { app.controls[Area(half: number)] = controls }
        let hand = front?.kind.hasProgram != false && isActive && app.showsHand && controls.indices.contains(app.hand) ? controls[app.hand].id : nil
        for button in [quietButton, changes, newTab, split, third] { button.isInHand = button.accessibilityIdentifier() == hand }
        content.show(front)
        needsLayout = true
        needsDisplay = true
    }

    private static func menu(of tab: TermTab, _ app: AppModel) -> NSMenu {
        let menu = NSMenu()
        menu.add(app.title(.renameTab), "context:cmd.renameTab") { app.startRenaming(tab) }
        if tab.kind == .terminal {
            menu.add(app.title(.stayHere), "context:cmd.stayHere") { app.toggleStay(tab) }.state = tab.stays ? .on : .off
        }
        if tab.kind.hasProgram, !app.workspaces.isEmpty {
            menu.addLine()
            for (index, workspace) in app.workspaces.enumerated() {
                let isKept = app.isKept(tab, in: workspace)
                menu.add(app.texts["low.keepIn", ["name": ItemName.visible(workspace.name)]], "context:low.keepIn:\(index + 1)") {
                    isKept ? app.letGo(tab, from: workspace) : app.keep(tab, in: workspace)
                }.state = isKept ? .on : .off
            }
        }
        return menu
    }

    /// The field stands on the tab whose name is typed.
    private func updateNameField(_ half: LowerHalf) {
        let tab = half.tabs.first(where: \.isRenaming)
        if nameField?.tab !== tab {
            nameField?.close()
            nameField = nil
        }
        guard let tab, nameField == nil else { return }
        let field = TabNameField(tab, app)
        nameField = field
        addSubview(field)
        layout()
        field.start()
    }

    private func updateQuiet(_ tab: TermTab?) {
        let line = tab?.line
        quiet.isHidden = line == nil
        quietClose.isHidden = line?.isClosable != true
        continuing.isHidden = line?.button == nil
        continuing.isNamed = line?.kind == .stopped || line?.kind == .ended
        guard let line else { return }
        quiet.stringValue = app.texts[line.message]
        quiet.toolTip = quiet.stringValue
        guard let button = line.button else { return }
        quietButton.name = app.texts[button]
        continuing.setAccessibilityLabel(quietButton.name)
        quietButton.needsDisplay = true
    }

    /// While nothing runs, Tab goes over the controls. A program has all keys for itself.
    private func shownControls(_ tab: TermTab?) -> [ControlRef] {
        guard let tab, !tab.isLive else { return [] }
        return [quietButton, changes, newTab, split, third].filter { !($0 === quietButton ? continuing : $0).isHidden }.map { button in
            ControlRef(id: button.accessibilityIdentifier(), press: { [weak button] in button?.onPress() })
        }
    }

    private func showNewMenu() {
        app.lower.activeHalf = number
        let menu = NSMenu()
        for command in [Command.newTerminal, .newClaude, .newPreviewTab, .newInfoTab] {
            menu.add(app.title(command), "context:\(command.textKey)") { [app, number] in
                app.lower.activeHalf = number
                app.run(command)
            }
            .show(app.keys[command])
        }
        menu.open(at: NSPoint(x: newTab.frame.minX, y: newTab.frame.maxY), in: self)
    }

    // MARK: Layout

    private static let line = Theme.Size.lowerLine

    override func layout() {
        super.layout()
        let line = Self.line
        var right = bounds.width - Theme.Space.small
        if !third.isHidden {
            third.frame = NSRect(x: right - 28, y: 4, width: 28, height: line - 6)
            right -= 34
        }
        closing.frame = NSRect(x: right - 26, y: 4, width: 24, height: line - 6)
        right -= 32
        if !changes.isHidden {
            let width = changes.fittingWidth + 6
            changes.frame = NSRect(x: right - width, y: 5, width: width, height: line - 8)
            right -= width + 6
        }
        let room = max(right - 34, 40)
        let width = min(room / CGFloat(max(tabs.count, 1)), Theme.Size.lowerTabWidest)
        for (index, tab) in tabs.enumerated() {
            let x = Theme.Space.small + CGFloat(index) * width
            tab.frame = NSRect(x: x, y: 5, width: max(width - 2, 0), height: line - 7)
            var end = x + width - 4
            // In a narrow tab the name goes first.
            closers[index].isHidden = width < 44
            if !closers[index].isHidden {
                closers[index].frame = NSRect(x: end - 18, y: 8, width: Theme.Size.tabButton, height: line - 13)
                end -= 19
            }
            if let pin = pins[index] {
                pin.isHidden = width < 70
                pin.frame = NSRect(x: end - 18, y: 8, width: Theme.Size.tabButton, height: line - 13)
                if !pin.isHidden { end -= 19 }
            }
            tab.room = max(end - x, 0)
        }
        if let field = nameField, let index = half?.tabs.firstIndex(where: { $0 === field.tab }), tabs.indices.contains(index) {
            field.frame = tabs[index].frame.insetBy(dx: 2, dy: 1)
        }
        newTab.frame = NSRect(x: Theme.Space.small + CGFloat(tabs.count) * width + 2, y: 5, width: 24, height: line - 7)
        var y = line + 2
        if !quiet.isHidden {
            var end = bounds.width - Theme.Space.small
            if !quietClose.isHidden {
                quietClose.frame = NSRect(x: end - 20, y: y + 2, width: Theme.Size.tabButton, height: Theme.Size.tabButton)
                end -= 24
            }
            if !continuing.isHidden {
                let width = min(quietButton.fittingWidth + 6, bounds.width / 2)
                continuing.frame = NSRect(x: end - width, y: y, width: width, height: Theme.Size.quietLine)
                end -= width + 6
            }
            quiet.frame = NSRect(x: Theme.Space.normal, y: y + 4, width: max(end - Theme.Space.normal, 0), height: 15)
            y += 25
        }
        content.frame = NSRect(x: 0, y: y, width: bounds.width, height: max(bounds.height - y, 0))
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.window.setFill()
        dirtyRect.fill()
        (isActive ? Theme.accent : Theme.line).setFill()
        NSRect(x: 0, y: 0, width: bounds.width, height: isActive ? 2 : 1).fill()
        if let tabGap {
            let x = tabs.indices.contains(tabGap) ? tabs[tabGap].frame.minX - 2 : tabs.last?.frame.maxX ?? Theme.Space.small
            Theme.accent.setFill()
            NSRect(x: x, y: 4, width: 2, height: Self.line - 5).fill()
        }
    }

    override func mouseDown(with event: NSEvent) { app.takeLower(number) }

    override func accessibilityChildren() -> [Any]? {
        let marks = tabs.indices.flatMap { index in [tabs[index], pins[index], closers[index]].compactMap { $0 as NSView? } }
        return (marks + [nameField].compactMap { $0 } + [newTab, changes, closing, third, quiet, continuing, quietClose, content]).filter { !$0.isHidden }
    }

    // MARK: Drops

    private func target(_ drag: any NSDraggingInfo) -> TermTab? {
        guard let half else { return nil }
        let point = convert(drag.draggingLocation, from: nil)
        if let index = tabs.firstIndex(where: { $0.frame.contains(point) }), half.tabs.indices.contains(index) { return half.tabs[index] }
        return half.tab
    }

    override func draggingEntered(_ drag: any NSDraggingInfo) -> NSDragOperation { draggingUpdated(drag) }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .withinApplication ? .move : []
    }

    /// The tab that is dragged, when it is one.
    private func moving(_ drag: any NSDraggingInfo) -> TermTab? {
        guard drag.draggingSource is HalfView, let id = drag.draggingPasteboard.string(forType: DropReader.lowerTab) else { return nil }
        return app.lower.tabs.first { $0.id == id }
    }

    /// Below the tabs it lands behind the last one.
    private func gap(_ drag: any NSDraggingInfo) -> Int {
        let point = convert(drag.draggingLocation, from: nil)
        return point.y > Self.line ? tabs.count : TabOrder.gap(at: point.x, middles: tabs.map { Double($0.frame.midX) })
    }

    override func draggingUpdated(_ drag: any NSDraggingInfo) -> NSDragOperation {
        if moving(drag) != nil {
            tabGap = gap(drag)
            return .move
        }
        let tab = target(drag)
        let canLand = tab?.isLive == true && DropReader.hasFiles(drag)
        for one in half?.tabs ?? [] where one.isDropTarget != (one === tab && canLand) { one.isDropTarget.toggle() }
        return canLand ? DropReader.link(drag) : []
    }

    override func draggingExited(_ drag: (any NSDraggingInfo)?) { clearDrop() }
    override func draggingEnded(_ drag: any NSDraggingInfo) { clearDrop() }
    private func clearDrop() {
        tabGap = nil
        for tab in half?.tabs ?? [] where tab.isDropTarget { tab.isDropTarget = false }
    }

    override func performDragOperation(_ drag: any NSDraggingInfo) -> Bool {
        if let tab = moving(drag) {
            let gap = gap(drag)
            clearDrop()
            app.moveLowerTab(tab, to: number, gap: gap)
            return true
        }
        let tab = target(drag)
        clearDrop()
        let items = DropReader.payload(drag).files
        guard let tab, tab.isLive, !items.isEmpty else { return false }
        app.isDropInside = true
        app.drop(items, on: tab)
        return true
    }
}

/// The title of a tab. When Claude asks something there it has a yellow dot and glows; when Claude is
/// ready and nobody looked yet it has a white dot.
final class LowerTabPress: Press {
    var text = ""
    var isFront = false
    var call: TabCall?
    private var light: Glow?
    var isTarget = false
    var onDouble: () -> Void = {}
    /// How much of the tab the title may use.
    var room: CGFloat = 0

    /// Whether the light moves; nothing without a light.
    var glowMoves: Bool? { light?.isMoving }

    func glow(_ isOn: Bool, isStill: Bool) {
        guard isOn else {
            light?.removeFromSuperview()
            light = nil
            return
        }
        let light = light ?? Glow(frame: bounds)
        if light.superview == nil {
            light.autoresizingMask = [.width, .height]
            addSubview(light)
            self.light = light
        }
        light.isStill = isStill
        light.dress()
    }

    /// The first click showed the tab already.
    override func mouseUp(with event: NSEvent) {
        super.mouseUp(with: event)
        if event.clickCount == 2, bounds.contains(convert(event.locationInWindow, from: nil)) { onDouble() }
    }

    override func draw(_ dirtyRect: NSRect) {
        let shape = NSBezierPath(roundedRect: bounds, xRadius: Theme.Radius.row, yRadius: Theme.Radius.row)
        if isFront || isUnderPointer {
            (isFront ? Theme.control : Theme.hover).setFill()
            shape.fill()
        }
        var box = NSRect(x: 8, y: 0, width: max(room - 10, 0), height: bounds.height)
        if let call {
            (call == .ready ? Theme.text : Theme.accent).setFill()
            NSBezierPath(ovalIn: NSRect(x: box.maxX - 8, y: bounds.midY - 4, width: 8, height: 8)).fill()
            box.size.width -= 12
        }
        Ink(font: isFront ? Theme.bodyMedium : Theme.body, color: isFront || call != nil ? Theme.text : Theme.textDim).draw(text, in: box)
        if isTarget {
            Theme.accent.setStroke()
            shape.lineWidth = Theme.Outline.focus
            shape.stroke()
        }
        drawHand()
    }
}

/// A yellow light over a tab that comes and goes. macOS moves it, so Werf itself does nothing meanwhile.
private final class Glow: NSView {
    var isStill = false
    /// From dim to bright, and the same time back.
    private static let half = 1.2

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { nil }
    // The click is for the tab.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func isAccessibilityElement() -> Bool { false }

    /// Also after the window was away, for then macOS has dropped the movement.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        dress()
    }

    func dress() {
        guard let layer else { return }
        layer.backgroundColor = Theme.accent.withAlphaComponent(0.22).cgColor
        layer.borderColor = Theme.accent.cgColor
        layer.borderWidth = Theme.Outline.focus
        layer.cornerRadius = Theme.Radius.row
        guard !isStill else { return layer.removeAnimation(forKey: "glow") }
        guard layer.animation(forKey: "glow") == nil else { return }
        let move = CABasicAnimation(keyPath: "opacity")
        move.fromValue = 0.15
        move.toValue = 1
        move.duration = Self.half
        move.autoreverses = true
        move.repeatCount = .infinity
        move.isRemovedOnCompletion = false
        move.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(move, forKey: "glow")
    }

    var isMoving: Bool { layer?.animation(forKey: "glow") != nil }
}

/// The name of a tab while it is typed. Return and a click somewhere else keep it, Esc does not.
final class TabNameField: NSTextField, NSTextFieldDelegate {
    private(set) weak var tab: TermTab?
    private let app: AppModel
    private var isDone = false

    init(_ tab: TermTab, _ app: AppModel) {
        self.tab = tab
        self.app = app
        super.init(frame: .zero)
        stringValue = app.title(of: tab)
        font = Theme.body
        textColor = Theme.text
        backgroundColor = Theme.control
        isBordered = false
        drawsBackground = true
        focusRingType = .none
        usesSingleLineMode = true
        cell?.isScrollable = true
        delegate = self
        wantsLayer = true
        layer?.borderWidth = Theme.Outline.focus
        layer?.borderColor = Theme.accent.cgColor
        setAccessibilityIdentifier("lower.rename.field")
        setAccessibilityLabel(app.texts["rename.field.aria", ["name": app.title(of: tab)]])
    }

    required init?(coder: NSCoder) { nil }

    func start() {
        window?.makeFirstResponder(self)
        currentEditor()?.selectAll(nil)
    }

    func close() {
        isDone = true
        if currentEditor() != nil { window?.makeFirstResponder(nil) }
        removeFromSuperview()
        // The program of the tab has the keyboard again.
        app.mainWindow?.settle()
    }

    func controlTextDidEndEditing(_ note: Notification) {
        guard !isDone, let tab else { return }
        isDone = true
        app.rename(tab, to: stringValue)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        guard selector == #selector(cancelOperation(_:)) else { return false }
        isDone = true
        tab?.isRenaming = false
        return true
    }
}

/// Around a button that has two names, such as "Continue", a part of the quiet line and of the tab.
private final class Wrap: NSView {
    var button: TextPress? {
        didSet {
            oldValue?.removeFromSuperview()
            if let button { addSubview(button) }
        }
    }
    /// Whether the second name counts now.
    var isNamed = false
    override var isFlipped: Bool { true }
    override func layout() {
        super.layout()
        button?.frame = bounds
    }
    override func isAccessibilityElement() -> Bool { isNamed }
    override func accessibilityRole() -> NSAccessibility.Role? { .button }
    override func accessibilityChildren() -> [Any]? { button.map { [$0] } }
    override func accessibilityPerformPress() -> Bool { button?.accessibilityPerformPress() ?? false }
}

/// The place of the screen. For VoiceOver it is one text.
final class LowerContent: NSView {
    private let app: AppModel
    private let number: Int
    private weak var tab: TermTab?
    /// The contents of a tab without a program; it goes when another tab is in front.
    private var quiet: (kind: LowerTab.Kind, view: NSView)?

    init(_ app: AppModel, _ number: Int) {
        self.app = app
        self.number = number
        super.init(frame: .zero)
        clipsToBounds = true
        setAccessibilityIdentifier("lower:\(Area.halfNames[number]):content")
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    func show(_ tab: TermTab?) {
        self.tab = tab
        _ = tab?.life
        _ = tab?.isDropTarget
        if quiet?.kind != tab?.kind || tab == nil { quiet = nil }
        if quiet == nil, let kind = tab?.kind, !kind.hasProgram { quiet = (kind, make(kind)) }
        let screen: NSView? = quiet?.view ?? tab?.screen
        for view in subviews where view !== screen { view.removeFromSuperview() }
        if let screen, screen.superview !== self {
            screen.frame = place
            addSubview(screen)
        }
        needsLayout = true
        needsDisplay = true
    }

    private func make(_ kind: LowerTab.Kind) -> NSView {
        let area = Area(half: number)
        if kind == .preview {
            return PreviewView(app, app.preview, prefix: "lower:\(Area.halfNames[number]):") { [app] in app.lower.area.isShown } area: { area }
        }
        let host = NSHostingView(rootView: InfoView(app: app, area: area))
        host.sizingOptions = []
        return host
    }

    private var place: NSRect { quiet != nil ? bounds : bounds.insetBy(dx: Theme.Space.normal, dy: Theme.Space.small) }

    override func layout() {
        super.layout()
        // A window that is too low for text would tell the program that it has no lines.
        guard place.width > 40, place.height > 20 else { return }
        for view in subviews where view.frame != place { view.frame = place }
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.window.setFill()
        dirtyRect.fill()
        guard tab?.isDropTarget == true else { return }
        Theme.accent.setStroke()
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 2), xRadius: Theme.Radius.row, yRadius: Theme.Radius.row)
        path.lineWidth = Theme.Outline.ghost
        path.setLineDash([4, 3], count: 2, phase: 0)
        path.stroke()
    }

    override func mouseDown(with event: NSEvent) { app.takeLower(number) }

    // MARK: VoiceOver

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { quiet == nil ? .textArea : .group }
    override func accessibilityLabel() -> String? { tab.map(app.title) }
    override func accessibilityValue() -> Any? { quiet == nil ? tab?.screen?.visibleText ?? "" : nil }
    override func accessibilityChildren() -> [Any]? { quiet.map { [$0.view] } ?? [] }
    override func isAccessibilityFocused() -> Bool { app.area == Area(half: number) }
    override func setAccessibilityFocused(_ isFocused: Bool) { if isFocused { app.takeLower(number) } }
    override func accessibilityPerformPress() -> Bool {
        app.takeLower(number)
        return true
    }
}
