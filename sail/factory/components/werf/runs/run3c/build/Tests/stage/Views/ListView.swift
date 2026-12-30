import AppKit
import WerfCore

/// The items of one folder. It draws only the rows in view, so its cost does not grow with the
/// folder (AD-02, WRF-R46).
final class ListView: NSView, NSDraggingSource {
    struct Row {
        var entry: FolderEntry
        var ghost: GhostPlan.Row?
    }

    private let app: AppModel
    private let side: Side
    private(set) var rows: [Row] = []
    /// The items of the drag that started here.
    private(set) var dragged: [ItemPath] = []
    private var downAt: NSPoint?
    private var downRow: Int?
    private var selectsAtUp = false
    private var togglesAtUp = false
    private var pointerRow: Int?
    private var ghostPhase = 1.0
    private var timer: Timer?
    private var renameField: RenameField?
    private var lastTab: TabModel?

    init(_ app: AppModel, _ side: Side) {
        self.app = app
        self.side = side
        super.init(frame: .zero)
        clipsToBounds = true
        registerForDraggedTypes(DropReader.types)
        setAccessibilityIdentifier("\(side.rawValue):list")
    }

    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    private var pane: PaneModel { app.panes[side]! }
    private var tab: TabModel { pane.tab }
    private var height: CGFloat { Theme.Size.row }

    // MARK: What is shown

    /// The name field is there, or gone, before the next key.
    func settle() { if (tab.renaming != nil) != (renameField != nil) { update() } }

    /// Takes over the state of the tab. Everything that is read here starts an update when it changes.
    func update() {
        let tab = tab
        if let lastTab, lastTab !== tab { lastTab.scroll = visibleRect.minY }
        let isOther = lastTab !== tab
        lastTab = tab
        rows = displayed(tab)
        _ = Icons.shared.loaded
        _ = (tab.selection, tab.hand, tab.sizes, tab.counting, tab.columns, tab.state, tab.order, pane.dropRow)
        _ = (pane.isDropTarget, app.active, app.area, app.showsHand, app.timeTick, app.texts.timeZone, app.runs.isEmpty)
        let least = enclosingScrollView?.contentSize ?? .zero
        let size = NSSize(width: least.width, height: max(CGFloat(rows.count) * height + Theme.Space.normal, least.height))
        if frame.size != size { setFrameSize(size) }
        if isOther { scroll(NSPoint(x: 0, y: tab.scroll)) }
        if let wanted = tab.reveal, let index = rows.firstIndex(where: { $0.entry.id == wanted }) {
            scrollToVisible(rect(index).insetBy(dx: 0, dy: -height / 2))
            Task { tab.reveal = nil }
        }
        updateRename()
        updateGhosts()
        needsDisplay = true
    }

    /// The items with the ghost files between them, each at its place in the order.
    private func displayed(_ tab: TabModel) -> [Row] {
        guard let ghosts = app.ghosts?.ghost.rows(in: tab.real), !ghosts.isEmpty else {
            return tab.rows.map { Row(entry: $0) }
        }
        let marker = ItemPath.root.appending("\u{1}Ghost")
        var entries = tab.rows
        var shown: [String: GhostPlan.Row] = [:]
        let folders = Set(tab.rows.filter(\.standsAbove).map(\.name))
        for row in ghosts {
            var entry = FolderEntry(name: row.name, kind: .file)
            if app.isFolderInPlan(row) || folders.contains(row.name) && row.state != .new { entry.kind = .folder }
            entry.place = marker.appending("\(row.n)")
            shown[entry.id] = row
            entries.append(entry)
        }
        return Listing.sorted(entries, by: tab.order).map { Row(entry: $0, ghost: shown[$0.id]) }
    }

    /// The message in place of the rows.
    private var emptyText: (key: String, text: String)? {
        let texts = app.texts
        switch tab.state {
        case .loading: return ("common.loading", texts["common.loading"])
        case .closed(let message): return (message.key, texts[message])
        case .new: return nil
        case .ready: break
        }
        guard rows.isEmpty else { return nil }
        if !tab.filter.isEmpty { return ("pane.noMatch", texts["pane.noMatch", ["text": tab.filter]]) }
        if tab.isTrash { return ("trash.paneEmpty", texts["trash.paneEmpty"]) }
        let hidden = tab.hiddenCount
        if hidden > 0 { return ("pane.hiddenOnly", texts[texts.key("pane.hiddenOnly", hidden), ["n": texts.number(hidden)]]) }
        return ("pane.empty", texts["pane.empty"])
    }

    private var showsRows: Bool { tab.state == .ready }

    func rect(_ index: Int) -> NSRect { NSRect(x: 0, y: CGFloat(index) * height, width: bounds.width, height: height) }

    private func row(at point: NSPoint) -> Int? {
        let index = Int(point.y / height)
        return point.y >= 0 && showsRows && rows.indices.contains(index) ? index : nil
    }

    // MARK: Drawing

    var strength: Double { app.active == side ? 1 : Theme.Strength.inactive }

    override func draw(_ dirtyRect: NSRect) {
        Theme.window.setFill()
        dirtyRect.fill()
        if let (_, text) = emptyText {
            let ink = Ink(font: Theme.body, color: Theme.textDim, alignment: .center, breaks: .byWordWrapping)
            let width = min(visibleRect.width - 40, 420)
            let box = NSRect(x: visibleRect.midX - width / 2, y: visibleRect.minY + 60, width: width, height: 120)
            (text as NSString).draw(with: box, options: .usesLineFragmentOrigin, attributes: ink.attributes())
        }
        if showsRows, !rows.isEmpty {
            let columns = PaneColumns(tab.columns, width: bounds.width)
            let leaving = app.leaving
            let first = max(Int(dirtyRect.minY / height), 0)
            let last = min(Int(dirtyRect.maxY / height), rows.count - 1)
            if first <= last { for index in first...last { draw(index, columns, leaving) } }
        }
        if pane.isDropTarget { outline(visibleRect.insetBy(dx: 2, dy: 2), Theme.accent, Theme.Outline.ghost, isDashed: true) }
        #if WERF_TEST
        Probe.drawn(tab.state == .ready)
        #endif
    }

    private func outline(_ rect: NSRect, _ color: NSColor, _ width: CGFloat, isDashed: Bool = false) {
        color.setStroke()
        let path = NSBezierPath(roundedRect: rect, xRadius: Theme.Radius.row, yRadius: Theme.Radius.row)
        path.lineWidth = width
        if isDashed { path.setLineDash([4, 3], count: 2, phase: 0) }
        path.stroke()
    }

    private func draw(_ index: Int, _ columns: PaneColumns, _ leaving: Set<ItemPath>) {
        let row = rows[index]
        let entry = row.entry
        let rect = rect(index)
        let box = rect.insetBy(dx: Theme.Space.small, dy: 0.5)
        let isSelected = tab.selection.contains(entry.id)
        let isLeaving = row.ghost == nil && !leaving.isEmpty && leaving.contains(app.realPath(entry, in: tab))
        let isUnderPointer = pointerRow == index
        let context = NSGraphicsContext.current?.cgContext
        // Ghost files and items that go keep only their own strength.
        let strength = row.ghost != nil ? ghostPhase : isLeaving ? Theme.Strength.leaving : strength
        context?.setAlpha(strength)
        if isSelected {
            Theme.selection.setFill()
            NSBezierPath(roundedRect: box, xRadius: Theme.Radius.row, yRadius: Theme.Radius.row).fill()
        } else if isUnderPointer {
            Theme.hover.setFill()
            NSBezierPath(roundedRect: box, xRadius: Theme.Radius.row, yRadius: Theme.Radius.row).fill()
        }
        let dim = isSelected || isUnderPointer ? Theme.text : Theme.textDim
        let frames = columns.frames(in: rect)
        let nameRect = frames[.name] ?? rect
        let icon = Icons.shared.icon(for: entry, at: row.ghost == nil ? tab.path(entry) : .root)
        let iconRect = NSRect(x: nameRect.minX, y: rect.midY - 8, width: 16, height: 16)
        icon.draw(in: iconRect, from: .zero, operation: .sourceOver, fraction: strength, respectFlipped: true, hints: nil)
        var nameBox = nameRect
        nameBox.origin.x += 22
        nameBox.size.width -= 22 + Theme.Space.small
        for mark in marks(entry) {
            if let image = mark.image(10, dim) {
                nameBox.size.width -= 18
                let place = NSRect(
                    x: nameBox.maxX + 2, y: rect.midY - image.size.height / 2, width: image.size.width, height: image.size.height)
                image.draw(in: place, from: .zero, operation: .sourceOver, fraction: strength, respectFlipped: true, hints: nil)
            }
        }
        if tab.renaming?.id != entry.id || row.ghost != nil {
            var ink = Ink(font: Theme.body, color: Theme.text)
            ink.isStruck = isLeaving
            ink.draw(ItemName.visible(entry.name), in: nameBox)
        }
        for column in columns.shown where column != .name {
            guard let box = frames[column] else { continue }
            var ink = Ink(font: Theme.body, color: dim, breaks: .byTruncatingTail)
            if column == .size { ink.alignment = .right }
            ink.isStruck = isLeaving && column != .size
            ink.draw(text(row, column, isLeaving, box.width), in: box.insetBy(dx: Theme.Space.normal, dy: 0))
        }
        context?.setAlpha(1)
        if row.ghost != nil { outline(box.insetBy(dx: 1, dy: 1), Theme.textDim, Theme.Outline.ghost, isDashed: true) }
        if pane.dropRow == entry.id { outline(box.insetBy(dx: 1, dy: 1), Theme.accent, Theme.Outline.focus, isDashed: true) }
        if tab.hand == entry.id, app.area == Area(side) || app.active == side {
            let hasKeyboard = app.area == Area(side) && app.showsHand
            outline(box.insetBy(dx: 1, dy: 1), Theme.accent, hasKeyboard ? Theme.Outline.focus : Theme.Outline.current)
        }
    }

    /// What is special about this folder, for the ghost files of a session (6.10).
    private var planMarks: String {
        guard let folders = app.ghosts?.folders else { return "" }
        let marks = folders.first { $0.isTarget && ($0.folder == tab.folder || $0.folder == tab.real) }?.marks ?? []
        return marks.map { app.texts[$0.textKey] }.joined(separator: ", ")
    }

    private func marks(_ entry: FolderEntry) -> [Theme.Icon] {
        (entry.isOnlineOnly ? [.onlineOnly] : []) + (entry.isLocked ? [.noAccess] : [])
    }

    private func text(_ row: Row, _ column: Column, _ isLeaving: Bool, _ width: CGFloat) -> String {
        let entry = row.entry
        let texts = app.texts
        if let ghost = row.ghost { return column == .size ? texts[ghost.state.textKey] : column == .changed ? planMarks : "" }
        func date(_ date: Date?) -> String {
            date.map { texts.date($0, now: app.now, isNarrow: width < Theme.Size.columnDate) } ?? ""
        }
        switch column {
        case .name: return ItemName.visible(entry.name)
        case .size:
            if isLeaving { return texts["ghost.row.leaving"] }
            guard entry.kind == .folder else { return entry.size.map(texts.size) ?? "" }
            if tab.counting.contains(entry.id), tab.sizes[entry.id] == nil { return texts["item.counting"] }
            return tab.sizes[entry.id].map(texts.size) ?? ""
        case .changed: return date(entry.changed)
        case .created: return date(entry.created)
        case .added: return date(entry.added)
        case .kind: return entry.kindName
        }
    }

    /// Ghost files come up slowly, and stand still with "Reduce motion" (THEME, strength.ghost).
    private func updateGhosts() {
        let isMoving = rows.contains { $0.ghost != nil } && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if !isMoving {
            timer?.invalidate()
            timer = nil
            ghostPhase = 1
        } else if timer == nil {
            let start = Date.now
            let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    let wave = (1 + sin(Date.now.timeIntervalSince(start) * 1.6 - .pi / 2)) / 2
                    self?.ghostPhase = Theme.Strength.ghost + (1 - Theme.Strength.ghost) * wave
                    self?.needsDisplay = true
                }
            }
            RunLoop.main.add(timer, forMode: .common)
            self.timer = timer
        }
    }

    // MARK: Pointer

    override func updateTrackingAreas() {
        for area in trackingAreas { removeTrackingArea(area) }
        let options: NSTrackingArea.Options = [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect]
        addTrackingArea(NSTrackingArea(rect: .zero, options: options, owner: self))
        super.updateTrackingAreas()
    }

    override func mouseMoved(with event: NSEvent) { point(at: row(at: convert(event.locationInWindow, from: nil))) }
    override func mouseExited(with event: NSEvent) { point(at: nil) }

    private func point(at index: Int?) {
        guard index != pointerRow else { return }
        for old in [pointerRow, index].compactMap({ $0 }) { setNeedsDisplay(rect(old)) }
        pointerRow = index
        // The whole name, and the date with seconds (P9).
        guard let index, rows.indices.contains(index) else { return toolTip = nil }
        let entry = rows[index].entry
        toolTip = [ItemName.visible(entry.name), entry.changed.map(app.texts.fullDate)].compactMap { $0 }.joined(separator: "\n")
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        app.closeBarForClick()
        finishRename()
        downAt = point
        downRow = row(at: point)
        selectsAtUp = false
        togglesAtUp = false
        #if WERF_TEST
        Probe.begin(.selected)
        defer { Probe.applied(.selected) }
        #endif
        if app.active != side || app.area != Area(side) || tab.state != .ready { app.activate(side) }
        guard let index = downRow else {
            if !event.modifierFlags.contains(.command), !event.modifierFlags.contains(.shift) { tab.selection = [] }
            return
        }
        let row = rows[index]
        if let ghost = row.ghost {
            downRow = nil
            return showChoices(ghost, at: point)
        }
        let id = row.entry.id
        if event.clickCount == 2 {
            downRow = nil
            app.selectOnly(id, in: tab)
            return app.open(row.entry)
        }
        if event.modifierFlags.contains(.command), tab.selection.contains(id) {
            // It may be the start of a drag that moves, so it is taken out when the button goes up.
            togglesAtUp = true
            tab.hand = id
        } else if event.modifierFlags.contains(.command) {
            app.toggleSelection(id, in: tab)
        } else if event.modifierFlags.contains(.shift) {
            app.extendSelection(to: id, in: tab)
        } else if tab.selection.contains(id) {
            // It may be the start of a drag of all selected items.
            selectsAtUp = tab.selection.count > 1
            tab.hand = id
        } else {
            app.selectOnly(id, in: tab)
        }
        app.look?.selectionChanged()
    }

    override func mouseDragged(with event: NSEvent) {
        guard let from = downAt, downRow != nil else { return }
        let point = convert(event.locationInWindow, from: nil)
        guard hypot(point.x - from.x, point.y - from.y) > 4 else { return }
        downAt = nil
        startDrag(event, from)
    }

    override func mouseUp(with event: NSEvent) {
        if downAt != nil, let index = downRow, rows.indices.contains(index) {
            if selectsAtUp { app.selectOnly(rows[index].entry.id, in: tab) }
            if togglesAtUp { app.toggleSelection(rows[index].entry.id, in: tab) }
        }
        downAt = nil
        downRow = nil
        selectsAtUp = false
        togglesAtUp = false
    }

    private func showChoices(_ ghost: GhostPlan.Row, at point: NSPoint) {
        guard let step = app.ghosts?.ghost.plan.steps.first(where: { $0.n == ghost.n }), let clash = step.clash else { return }
        app.ghosts?.ghost.select(ghost.n)
        let menu = NSMenu()
        for choice in clash.offers {
            menu.add(app.texts[choice.textKey], "ghost.\(choice.rawValue):\(ghost.name)") { [app] in
                app.ghosts?.ghost.choose(choice, for: ghost.n)
            }
        }
        menu.open(at: point, in: self)
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        finishRename()
        app.activate(side)
        let index = row(at: convert(event.locationInWindow, from: nil))
        return contextMenu(for: index)
    }

    private func contextMenu(for index: Int?) -> NSMenu? {
        guard let index, rows[index].ghost == nil else {
            tab.selection = []
            return Menus.emptySpace(app)
        }
        let id = rows[index].entry.id
        if !tab.selection.contains(id) { app.selectOnly(id, in: tab) }
        return Menus.items(app)
    }

    private var rowInHand: Int? { rows.firstIndex { $0.entry.id == tab.hand && $0.ghost == nil } }
    var placeInHand: NSRect { rowInHand.map(rect) ?? NSRect(x: 0, y: visibleRect.minY, width: bounds.width, height: height) }

    /// The right-click menu from the keyboard, at the row in hand.
    func showContextMenu() { contextMenu(for: rowInHand).map(openAtHand) }

    func openAtHand(_ menu: NSMenu) {
        let place = placeInHand
        menu.open(at: NSPoint(x: place.minX + 40, y: place.maxY), in: self)
    }

    // MARK: Dragging out

    private func startDrag(_ event: NSEvent, _ point: NSPoint) {
        let selected = rows.enumerated().filter { $0.element.ghost == nil && tab.selection.contains($0.element.entry.id) }
        guard !selected.isEmpty else { return }
        dragged = selected.map { tab.path($0.element.entry) }
        let items = selected.enumerated().map { number, row in
            let item = NSDraggingItem(pasteboardWriter: tab.path(row.element.entry).url as NSURL)
            let icon = Icons.shared.icon(for: row.element.entry, at: tab.path(row.element.entry))
            let offset = CGFloat(min(number, 4)) * 4
            item.setDraggingFrame(NSRect(x: point.x - 16 + offset, y: point.y - 16 + offset, width: 32, height: 32), contents: icon)
            return item
        }
        let session = beginDraggingSession(with: items, event: event, source: self)
        session.animatesToStartingPositionsOnCancelOrFail = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        app.isDropInside = false
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        [.copy, .move, .generic]
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        let items = dragged
        dragged = []
        if operation != [], !app.isDropInside { app.draggedOut(items) }
        app.isDropInside = false
    }

    // MARK: Drops

    /// The folder under the pointer: one in the list, else the folder of the pane.
    private func target(_ drag: any NSDraggingInfo) -> (folder: ItemPath, row: String?)? {
        guard showsRows else { return nil }
        let index = row(at: convert(drag.draggingLocation, from: nil))
        if let index, rows[index].ghost == nil, rows[index].entry.standsAbove, !tab.isTrash {
            let path = tab.path(rows[index].entry)
            if !dragged.contains(path) { return (path, rows[index].entry.id) }
        }
        // Back on the list that it came from is no drop.
        if drag.draggingSource as? ListView === self { return nil }
        return (tab.folder, nil)
    }

    override func draggingEntered(_ drag: any NSDraggingInfo) -> NSDragOperation { draggingUpdated(drag) }

    override func draggingUpdated(_ drag: any NSDraggingInfo) -> NSDragOperation {
        let target = target(drag)
        if pane.dropRow != target?.row { pane.dropRow = target?.row }
        let isWhole = target != nil && target?.row == nil
        if pane.isDropTarget != isWhole { pane.isDropTarget = isWhole }
        guard let target else { return [] }
        return DropReader.operation(drag, onto: target.folder, app)
    }

    override func draggingExited(_ drag: (any NSDraggingInfo)?) { clearDrop() }
    override func draggingEnded(_ drag: any NSDraggingInfo) { clearDrop() }

    private func clearDrop() {
        if pane.dropRow != nil { pane.dropRow = nil }
        if pane.isDropTarget { pane.isDropTarget = false }
    }

    override func performDragOperation(_ drag: any NSDraggingInfo) -> Bool {
        guard let target = target(drag) else { return false }
        app.isDropInside = true
        let payload = DropReader.payload(drag)
        let key = DropReader.key
        guard !payload.isEmpty else { return false }
        Task { [app] in await app.receive(payload, onto: .folder(target.folder), key: key) }
        return true
    }

    // MARK: The name field

    private func updateRename() {
        guard let renaming = tab.renaming, let index = rows.firstIndex(where: { $0.entry.id == renaming.id && $0.ghost == nil })
        else {
            renameField?.close()
            renameField = nil
            return
        }
        let columns = PaneColumns(tab.columns, width: bounds.width)
        var box = columns.frames(in: rect(index))[.name] ?? rect(index)
        box.origin.x += 20
        box.size.width -= 22
        if renameField == nil {
            let entry = rows[index].entry
            let tab = tab
            scrollToVisible(rect(index))
            let field = RenameField(entry, app) { [app] name in app.rename(entry.id, to: name, in: tab) } cancel: {
                tab.renaming = nil
            }
            renameField = field
            addSubview(field)
            field.frame = box
            field.layoutSubtreeIfNeeded()
            field.start()
        }
        renameField?.frame = box
        renameField?.show(renaming.refused.map { app.texts[$0] }, key: renaming.refused?.key)
    }

    /// A click somewhere else takes the typed name over, as in Finder.
    func finishRename() { renameField?.finish() }

    // MARK: VoiceOver

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .list }
    override func accessibilityLabel() -> String? {
        app.texts["pane.\(side.rawValue).aria", ["folder": app.name(of: tab.folder)]]
    }
    override func accessibilityValue() -> Any? { app.active == side ? app.texts["pane.active.aria"] : nil }
    /// The menu of the empty space below the rows.
    override func accessibilityPerformShowMenu() -> Bool {
        finishRename()
        app.activate(side)
        contextMenu(for: nil).map(openAtHand)
        return true
    }
    /// The reader only points at these, so the list keeps them.
    private var elements: [String: RowElement] = [:]
    private var newElements: [String: RowElement] = [:]
    private var parts: [String: NSAccessibilityElement] = [:]
    private var newParts: [String: NSAccessibilityElement] = [:]

    override func accessibilityChildren() -> [Any]? {
        defer {
            (elements, parts) = (newElements, newParts)
            (newElements, newParts) = ([:], [:])
        }
        var children: [Any] = []
        if let (key, text) = emptyText {
            children.append(part(key, text, NSRect(x: 20, y: visibleRect.minY + 60, width: bounds.width - 40, height: 40), self))
        }
        if showsRows, !rows.isEmpty {
            let columns = PaneColumns(tab.columns, width: bounds.width)
            let first = max(Int(visibleRect.minY / height), 0)
            let last = min(Int((visibleRect.maxY - 1) / height), rows.count - 1)
            if first <= last { children += (first...last).map { element($0, columns) } }
        }
        if let renameField { children += NSAccessibility.unignoredChildren(from: renameField.accessibilityParts) }
        return children
    }

    private func screen(_ rect: NSRect) -> NSRect {
        guard let window else { return rect }
        return window.convertToScreen(convert(rect.intersection(visibleRect), to: nil))
    }

    private func part(_ id: String, _ text: String, _ rect: NSRect, _ parent: Any) -> NSAccessibilityElement {
        let key = ((parent as? RowElement)?.accessibilityIdentifier() ?? "") + "/" + id
        let part = parts[key] ?? NSAccessibilityElement()
        newParts[key] = part
        part.setAccessibilityRole(.staticText)
        part.setAccessibilityEnabled(true)
        part.setAccessibilityIdentifier(id)
        part.setAccessibilityLabel(text)
        part.setAccessibilityValue(text)
        part.setAccessibilityFrame(screen(rect))
        part.setAccessibilityParent(parent)
        return part
    }

    private func element(_ index: Int, _ columns: PaneColumns) -> NSAccessibilityElement {
        let row = rows[index]
        let entry = row.entry
        let texts = app.texts
        let rect = rect(index)
        let key = (row.ghost == nil ? "row:" : "ghost:") + entry.id
        let element = elements[key] ?? RowElement()
        newElements[key] = element
        let name = ItemName.visible(entry.name)
        element.setAccessibilityRole(.row)
        element.setAccessibilityEnabled(true)
        element.setAccessibilityParent(self)
        element.setAccessibilityFrame(screen(rect))
        let isLeaving = row.ghost == nil && app.leaving.contains(app.realPath(entry, in: tab))
        if let ghost = row.ghost {
            let state = texts[ghost.state.textKey]
            element.setAccessibilityIdentifier("\(side.rawValue):ghost:\(entry.name)")
            element.setAccessibilityLabel([texts["ghost.row.aria", ["name": name, "state": state]], planMarks.nonEmpty].compactMap { $0 }.joined(separator: ", "))
            element.setAccessibilityValue(state)
            element.press = { [weak self] in self?.showChoices(ghost, at: NSPoint(x: rect.midX, y: rect.maxY)) }
        } else {
            element.setAccessibilityIdentifier("\(side.rawValue):row:\(entry.name)")
            element.setAccessibilityLabel(name)
            element.setAccessibilityTitle(name)
            element.setAccessibilitySelected(tab.selection.contains(entry.id))
            if isLeaving { element.setAccessibilityValue(texts["ghost.row.leaving"]) }
            element.press = { [app, side] in
                #if WERF_TEST
                Probe.begin(.selected)
                #endif
                app.activate(side)
                app.selectOnly(entry.id, in: app.panes[side]!.tab)
                #if WERF_TEST
                Probe.applied(.selected)
                #endif
            }
            element.menu = { [weak self] in
                guard let self, let menu = contextMenu(for: index) else { return }
                menu.open(at: NSPoint(x: rect.minX + 40, y: rect.maxY), in: self)
            }
        }
        let frames = columns.frames(in: rect)
        var parts = columns.shown.compactMap { column -> NSAccessibilityElement? in
            guard column != .name, let box = frames[column] else { return nil }
            return part(column.rawValue, text(row, column, isLeaving, box.width), box, element)
        }
        let markBox = NSRect(x: (frames[.name]?.maxX ?? 40) - 20, y: rect.minY, width: 18, height: rect.height)
        if entry.isOnlineOnly { parts.append(part("onlineOnly", texts["item.onlineOnly.aria"], markBox, element)) }
        if entry.isLocked { parts.append(part("item.locked", texts["item.locked.aria"], markBox, element)) }
        element.setAccessibilityChildren(parts)
        return element
    }
}

/// A row for VoiceOver, which can be pressed and has a menu.
nonisolated final class RowElement: NSAccessibilityElement {
    @MainActor var press: () -> Void = {}
    @MainActor var menu: (() -> Void)?

    override func accessibilityPerformPress() -> Bool {
        nonisolated(unsafe) let row = self
        MainActor.assumeIsolated { row.press() }
        return true
    }
    override func accessibilityPerformShowMenu() -> Bool {
        nonisolated(unsafe) let row = self
        return MainActor.assumeIsolated {
            row.menu?()
            return row.menu != nil
        }
    }
}

extension Choice {
    var textKey: String { "ghost.\(rawValue)" }
}

/// Where the columns of a list are. They give way from the right; the name keeps the rest.
struct PaneColumns {
    var shown: [Column]
    private var widths: [Column: CGFloat]

    init(_ chosen: [Column], width: CGFloat) {
        func need(_ column: Column) -> CGFloat {
            switch column {
            case .name: Theme.Size.columnName
            case .size: Theme.Size.columnSize
            case .changed, .added, .created: Theme.Size.columnDate
            case .kind: Theme.Size.columnKind
            }
        }
        shown = Column.fitting(chosen, in: width - 2 * Theme.Space.normal) { need($0) }
        let others = shown.filter { $0 != .name }.reduce(0) { $0 + need($1) }
        widths = Dictionary(uniqueKeysWithValues: shown.map { ($0, need($0)) })
        widths[.name] = width - 2 * Theme.Space.normal - others
    }

    func frames(in rect: NSRect) -> [Column: NSRect] {
        var x = rect.minX + Theme.Space.normal
        var frames: [Column: NSRect] = [:]
        for column in shown {
            let width = widths[column] ?? 0
            frames[column] = NSRect(x: x, y: rect.minY, width: width, height: rect.height)
            x += width
        }
        return frames
    }
}

/// The field in a row in which a name is typed; the part before the extension is selected.
final class RenameField: NSView, NSTextFieldDelegate {
    private let field = NSTextField()
    private let reason = NSTextField(wrappingLabelWithString: "")
    private let take: (String) -> Void
    private let cancel: () -> Void
    private let entry: FolderEntry
    private var isDone = false

    init(_ entry: FolderEntry, _ app: AppModel, take: @escaping (String) -> Void, cancel: @escaping () -> Void) {
        self.entry = entry
        self.take = take
        self.cancel = cancel
        super.init(frame: .zero)
        field.stringValue = entry.name
        field.font = Theme.body
        field.textColor = Theme.text
        field.backgroundColor = Theme.control
        field.isBordered = false
        field.drawsBackground = true
        field.focusRingType = .none
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.delegate = self
        field.setAccessibilityIdentifier("rename.field")
        field.setAccessibilityLabel(app.texts["rename.field.aria", ["name": ItemName.visible(entry.name)]])
        reason.font = Theme.small
        reason.textColor = Theme.messageText
        reason.backgroundColor = Theme.messageBack
        reason.drawsBackground = true
        reason.isHidden = true
        addSubview(field)
        addSubview(reason)
        field.wantsLayer = true
        clipsToBounds = false
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    override func layout() {
        super.layout()
        field.frame = NSRect(x: 0, y: 2, width: bounds.width, height: bounds.height - 4)
        field.layer?.borderWidth = Theme.Outline.focus
        field.layer?.borderColor = Theme.accent.cgColor
        let size = reason.sizeThatFits(NSSize(width: max(bounds.width, 220), height: 80))
        reason.frame = NSRect(x: 0, y: bounds.height, width: max(bounds.width, 220), height: size.height)
    }

    func start() {
        window?.makeFirstResponder(field)
        let name = entry.name as NSString
        let hasEnding = !entry.standsAbove && name.pathExtension.count > 0 && !entry.name.hasPrefix(".")
        let length = hasEnding ? (name.deletingPathExtension as NSString).length : name.length
        field.currentEditor()?.selectedRange = NSRange(location: 0, length: length)
    }

    func show(_ text: String?, key: String?) {
        reason.stringValue = text ?? ""
        reason.isHidden = text == nil
        reason.setAccessibilityIdentifier(key)
        needsLayout = true
        if text != nil, field.currentEditor() == nil { window?.makeFirstResponder(field) }
    }

    func finish() {
        guard !isDone, window != nil else { return }
        // What cannot be a name is dropped when the user goes on with something else.
        if (try? ItemName.validate(field.stringValue)) == nil || !reason.isHidden { return cancel() }
        take(field.stringValue)
    }

    func close() {
        isDone = true
        if field.currentEditor() != nil { window?.makeFirstResponder(nil) }
        removeFromSuperview()
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.insertNewline(_:)):
            take(field.stringValue)
            return true
        case #selector(NSResponder.cancelOperation(_:)):
            cancel()
            return true
        case #selector(NSResponder.insertTab(_:)), #selector(NSResponder.insertBacktab(_:)): return true
        default: return false
        }
    }

    var accessibilityParts: [Any] { reason.isHidden ? [field] : [field, reason] }
}
