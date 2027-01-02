import AppKit
import WerfCore

/// One pane: its tabs, its path, the headers and the list (SC2).
final class PaneView: NSView, NSDraggingSource {
    private let app: AppModel
    private let side: Side
    /// The list or the icons. The columns have a list each.
    let plain: ListView
    private let columns: ColumnsView
    /// The list that has the selection now.
    /// Whether the duck is drawn in the empty folder.
    var showsDuck: Bool { list.showsDuck }
    var list: ListView { pane.tab.view == .columns ? columns.working ?? plain : plain }
    private let scroll = NSScrollView()
    private var tabs: [TextPress] = []
    private var tabPool = Pool<String, TextPress>()
    private var partPool = Pool<Int, TextPress>()
    private var headerPool = Pool<Column, HeaderPress>()
    private var closers: [TextPress] = []
    /// Where a dragged tab would land.
    private var tabGap: Int? { didSet { if tabGap != oldValue { needsDisplay = true } } }
    private let newTab = TextPress()
    private var parts: [TextPress] = []
    private let more = TextPress()
    private let chip = TextPress()
    private let clearChip = TextPress()
    private var headers: [(column: Column, press: HeaderPress)] = []
    /// Behind the zip in the path: it is read only (SC2, 9.3).
    private let lock = TextPress()
    private var lockIndex: Int?
    private var folded: [ItemPath] = []

    init(_ app: AppModel, _ side: Side) {
        self.app = app
        self.side = side
        plain = ListView(app, side)
        columns = ColumnsView(app, side)
        super.init(frame: .zero)
        clipsToBounds = true
        scroll.documentView = plain
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.drawsBackground = false
        scroll.contentView.postsBoundsChangedNotifications = true
        scroll.setAccessibilityElement(false)
        addSubview(scroll)
        addSubview(columns)
        newTab.icon = .add
        newTab.name = app.texts["pane.newTab.aria"]
        newTab.setAccessibilityIdentifier("\(side.rawValue):pane.newTab")
        newTab.onPress = { app.openTab(app.panes[side]!.tab.folder, in: side); app.activate(side) }
        more.icon = .more
        more.name = app.texts["pane.pathMore.aria"]
        more.setAccessibilityIdentifier("\(side.rawValue):pane.pathMore")
        more.onPress = { [weak self] in self?.showMore() }
        chip.isPressEnabled = false
        chip.role = .staticText
        chip.radius = Theme.Radius.chip
        chip.setAccessibilityIdentifier("\(side.rawValue):pane.filter")
        clearChip.icon = .close
        clearChip.name = app.texts["pane.clearFilter.aria"]
        clearChip.setAccessibilityIdentifier("\(side.rawValue):pane.clearFilter")
        clearChip.onPress = { app.clearFilter(in: side) }
        lock.icon = .noAccess
        lock.iconSize = 9
        lock.isPressEnabled = true
        lock.role = .staticText
        lock.setAccessibilityIdentifier("\(side.rawValue):zip.inside")
        for view in [newTab, more, chip, clearChip, lock] { addSubview(view) }
        registerForDraggedTypes([DropReader.paneTab])
        setAccessibilityElement(false)
        follow { [weak self] in self?.update() }
        follow { [weak self] in self?.updateList() }
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    private var pane: PaneModel { app.panes[side]! }
    private static let line = Theme.Size.paneLine

    // MARK: Contents

    private func update() {
        let isActive = app.active == side
        updateTabs()
        updatePath(isActive)
        let tab = pane.tab
        chip.back = Theme.control
        chip.name = app.texts["pane.filter", ["text": tab.filter]]
        chip.isHidden = tab.filter.isEmpty
        clearChip.isHidden = tab.filter.isEmpty
        updateHeaders(tab)
        // The titles go along when a longer name comes.
        _ = tab.widestName
        needsLayout = true
        needsDisplay = true
    }

    private func updateList() {
        let isColumns = pane.tab.view == .columns
        scroll.isHidden = isColumns
        columns.isHidden = !isColumns
        isColumns ? columns.update() : plain.update()
    }

    private func updateTabs() {
        tabPool.start()
        defer { tabPool.finish() }
        tabs = []
        closers = []
        newTab.isHidden = pane.tabs.count < 2
        guard pane.tabs.count > 1 else { return }
        for (index, tab) in pane.tabs.enumerated() {
            let name = app.name(of: tab.folder)
            let button = tabPool.take(tab.id, in: self) { TextPress() }
            // A tab that a session opened says so (SC2).
            let isOfClaude = tab.owner != nil || tab.isOfPlan
            button.name = isOfClaude ? "\(app.texts["plan.tab"]) \(name)" : name
            button.text = name
            button.mark = isOfClaude ? app.texts["plan.tab"] : nil
            button.ink = Ink(
                font: index == pane.front ? Theme.bodyMedium : Theme.body, color: index == pane.front ? Theme.text : Theme.textDim)
            button.back = index == pane.front ? Theme.control : nil
            button.role = .radioButton
            button.stateText = app.texts[index == pane.front ? "state.on" : "state.off"]
            button.setAccessibilityIdentifier("\(side.rawValue):tab:\(index + 1)")
            button.onPress = { [app, side] in
                app.activate(side)
                app.showTab(index, in: side)
            }
            button.onDrag = { [weak self, weak button] event in
                guard let self, let button else { return }
                beginDraggingSession(with: [DropReader.tab(tab.id, DropReader.paneTab, button)], event: event, source: self)
            }
            let closer = tabPool.take("\(tab.id):close", in: self) { TextPress() }
            closer.icon = .close
            closer.iconColor = Theme.textDim
            closer.name = app.texts["pane.closeTab.aria", ["folder": name]]
            closer.setAccessibilityIdentifier("\(side.rawValue):pane.closeTab:\(index + 1)")
            closer.onPress = { [app, side] in app.closeTab(index, in: side) }
            tabs.append(button)
            closers.append(closer)
            button.needsDisplay = true
            closer.needsDisplay = true
        }
    }

    private func updatePath(_ isActive: Bool) {
        partPool.start()
        parts = []
        let folder = pane.tab.folder
        let folders: [ItemPath]
        if folder == .trashList {
            folders = [folder]
        } else {
            _ = app.disks
            let mount = pane.tab.disk?.mount ?? .root
            // The mount point can be reached by another path than the one that is open.
            let own = app.disks.contains { $0.mount == mount } && folder.isSameOrInside(mount) ? mount : .root
            folders = Folders.parts(of: folder, mount: own)
        }
        lockIndex = pane.tab.zip.flatMap { folders.firstIndex(of: $0) }
        lock.isHidden = lockIndex == nil
        lock.iconColor = Theme.textDim
        if let zip = pane.tab.zip { lock.name = app.texts["zip.inside.aria", ["name": ItemName.visible(zip.name)]] }
        for (index, part) in folders.enumerated() {
            let isLast = index == folders.count - 1
            let button = partPool.take(index, in: self) { TextPress() }
            button.name = part.isRoot || app.disks.contains { $0.mount == part } ? app.diskName(part) : part == .trashList ? app.name(of: part) : ItemName.visible(part.name)
            button.ink = Ink(
                font: isLast ? (isActive ? Theme.bodyBold : Theme.bodyMedium) : Theme.body,
                color: isLast ? Theme.text : Theme.textDim)
            button.inset = 5
            button.sign = index == lockIndex ? .zip : nil
            button.setAccessibilityIdentifier("\(side.rawValue):path:\(index + 1)")
            button.onPress = { [app, side] in
                app.activate(side)
                app.go(to: part, in: side)
            }
            parts.append(button)
            button.needsDisplay = true
        }
        partPool.finish()
    }

    private func showMore() {
        let menu = NSMenu()
        for folder in folded {
            menu.add(folder.isRoot ? app.diskName(folder) : ItemName.visible(folder.name), "\(side.rawValue):pathMore") { [app, side] in
                app.activate(side)
                app.go(to: folder, in: side)
            }
        }
        menu.open(at: NSPoint(x: more.frame.minX, y: more.frame.maxY), in: self)
    }

    private func updateHeaders(_ tab: TabModel) {
        headerPool.start()
        defer { headerPool.finish() }
        headers = (Column.allCases + app.pluginColumns(tab).map { .plugin($0.part) }).map { column in
            let button = headerPool.take(column, in: self) { HeaderPress() }
            let name = app.title(column)
            button.text = name
            button.isSorted = tab.order.column == column
            button.isUp = tab.order.ascending
            button.name =
                button.isSorted
                ? app.texts[tab.order.ascending ? "col.sorted.aria" : "col.sortedDown.aria", ["column": name]] : name
            button.isRight = column == .size || app.isNumber(column)
            button.setAccessibilityIdentifier("\(side.rawValue):column:\(column.rawValue)")
            button.onPress = { [app, side] in
                app.activate(side)
                app.sort(by: column, in: side)
            }
            button.onMenu = { [app, side] _ in Menus.columns(app, side) }
            button.needsDisplay = true
            return (column, button)
        }
    }

    // MARK: Layout

    override func layout() {
        super.layout()
        let line = Self.line
        var y: CGFloat = 3
        if !tabs.isEmpty {
            let width = min(max((bounds.width - 40) / CGFloat(tabs.count), 60), 180)
            for (index, tab) in tabs.enumerated() {
                let x = Theme.Space.small + CGFloat(index) * width
                tab.frame = NSRect(x: x, y: y + 2, width: width - 2, height: line - 4)
                closers[index].frame = NSRect(x: x + width - 24, y: y + 5, width: Theme.Size.tabButton, height: line - 10)
            }
            newTab.frame = NSRect(x: Theme.Space.small + CGFloat(tabs.count) * width, y: y + 2, width: Theme.Size.newTab, height: line - 4)
            y += line
        }
        layoutPath(y, line)
        y += line
        // Only a list has columns with a title.
        let hasHeaders = pane.tab.view == .list
        let line2 = PaneColumns(app.shownColumns(pane.tab), width: bounds.width, name: pane.tab.widestName)
        let frames = hasHeaders ? line2.frames(in: NSRect(x: 0, y: y, width: bounds.width, height: Theme.Size.headerLine)) : [:]
        for (column, header) in headers {
            header.isHidden = frames[column] == nil
            if let frame = frames[column] { header.frame = frame }
        }
        y += hasHeaders ? 24 : Theme.Space.small
        scroll.frame = NSRect(x: 0, y: y, width: bounds.width, height: max(bounds.height - y, 0))
        columns.frame = scroll.frame
        updateList()
    }

    private func layoutPath(_ y: CGFloat, _ line: CGFloat) {
        var right = bounds.width - Theme.Space.small
        if !chip.isHidden {
            clearChip.frame = NSRect(x: right - 20, y: y + 4, width: Theme.Size.tabButton, height: line - 8)
            let width = min(chip.fittingWidth, bounds.width / 2)
            chip.frame = NSRect(x: right - 24 - width, y: y + 3, width: width, height: line - 6)
            right -= width + 28
        }
        let gap: CGFloat = 10
        var widths = parts.map { $0.fittingWidth }
        // The lock goes along with the zip.
        if lockIndex != nil { right -= 18 }
        var shown = Array(parts.indices)
        func total() -> CGFloat { shown.reduce(0) { $0 + widths[$1] + gap } + (shown.count < parts.count ? 24 + gap : 0) }
        // What does not fit goes behind the button with three dots, from the second part on.
        while shown.count > 2, total() > right { shown.remove(at: 1) }
        if shown.count == 2, total() > right, parts.count > 2 { shown.remove(at: 0) }
        if total() > right, let last = shown.last { widths[last] = max(widths[last] - (total() - right), 40) }
        folded = pathFolders.enumerated().filter { !shown.contains($0.offset) }.map(\.element)
        more.isHidden = shown.count == parts.count
        var x = Theme.Space.small
        separators = []
        func place(_ view: NSView, _ width: CGFloat) {
            view.frame = NSRect(x: x, y: y + 2, width: width, height: line - 4)
            x += width
            separators.append(NSPoint(x: x, y: y))
            x += gap
        }
        if !shown.contains(0), !more.isHidden { place(more, 24) }
        for (index, part) in parts.enumerated() {
            part.isHidden = !shown.contains(index)
            if shown.contains(index) { place(part, widths[index]) }
            if index == lockIndex {
                lock.isHidden = !shown.contains(index)
                lock.frame = NSRect(x: x - gap - 1, y: y + 2, width: 16, height: line - 4)
                if shown.contains(index) {
                    x += 14
                    separators[separators.count - 1].x += 14
                }
            }
            if index == 0, shown.contains(0), !more.isHidden { place(more, 24) }
        }
        separators.removeLast(separators.isEmpty ? 0 : 1)
        needsDisplay = true
    }

    private var separators: [NSPoint] = []
    private var pathFolders: [ItemPath] {
        let folder = pane.tab.folder
        if folder == .trashList { return [folder] }
        return Array(
            sequence(first: folder) { $0.isRoot ? nil : $0.parent }.prefix(parts.count)
        ).reversed()
    }

    /// The number of the last part of the path, which is highlighted.
    var pathCount: Int { parts.count }

    override func draw(_ dirtyRect: NSRect) {
        Theme.window.setFill()
        dirtyRect.fill()
        let ink = Ink(font: Theme.body, color: Theme.textDim)
        for point in separators { ink.draw("›", in: NSRect(x: point.x + 2, y: point.y, width: 10, height: Self.line)) }
        if app.active == side {
            Theme.accent.setFill()
            NSRect(x: 0, y: 0, width: bounds.width, height: 2).fill()
        }
        Theme.line.setFill()
        NSRect(x: 0, y: scroll.frame.minY - 1, width: bounds.width, height: 1).fill()
        if let tabGap, let last = tabs.last {
            Theme.accent.setFill()
            NSRect(x: tabs.indices.contains(tabGap) ? tabs[tabGap].frame.minX - 2 : last.frame.maxX, y: last.frame.minY, width: 2, height: last.frame.height).fill()
        }
    }

    // MARK: Dragging a tab within its row (US-58)

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .withinApplication ? .move : []
    }

    override func draggingEntered(_ drag: any NSDraggingInfo) -> NSDragOperation { draggingUpdated(drag) }

    override func draggingUpdated(_ drag: any NSDraggingInfo) -> NSDragOperation {
        let point = convert(drag.draggingLocation, from: nil)
        guard drag.draggingSource as? PaneView === self, let last = tabs.last, point.y <= last.frame.maxY + Theme.Space.normal else {
            tabGap = nil
            return []
        }
        tabGap = TabOrder.gap(at: point.x, middles: tabs.map { Double($0.frame.midX) })
        return .move
    }

    override func draggingExited(_ drag: (any NSDraggingInfo)?) { tabGap = nil }
    override func draggingEnded(_ drag: any NSDraggingInfo) { tabGap = nil }

    override func performDragOperation(_ drag: any NSDraggingInfo) -> Bool {
        guard let gap = tabGap, let id = drag.draggingPasteboard.string(forType: DropReader.paneTab) else { return false }
        tabGap = nil
        app.moveTab(id, to: gap, in: side)
        return true
    }

    override func mouseDown(with event: NSEvent) { app.activate(side) }
}

/// The items of one column. They scroll up and down here; sideways it is the row of columns that moves.
private final class ColumnScroll: NSScrollView {
    private var isSideways: Bool?

    override func scrollWheel(with event: NSEvent) {
        let across = event.scrollingDeltaX
        let down = event.scrollingDeltaY
        let isWheel = event.phase.isEmpty && event.momentumPhase.isEmpty
        // Fingers on a trackpad stay with the direction they started in.
        if isWheel || !event.phase.isDisjoint(with: [.mayBegin, .began]) { isSideways = nil }
        if isSideways == nil, across != 0 || down != 0 {
            isSideways = abs(across) > abs(down) || isWheel && event.modifierFlags.contains(.shift)
        }
        guard isSideways == true, let row = superview?.enclosingScrollView else { return super.scrollWheel(with: event) }
        let step = (across != 0 ? across : down) * (event.hasPreciseScrollingDeltas ? 1 : row.horizontalLineScroll)
        let most = max((row.documentView?.frame.width ?? 0) - row.contentView.bounds.width, 0)
        row.contentView.scroll(to: NSPoint(x: min(max(row.contentView.bounds.minX - step, 0), most), y: 0))
        row.reflectScrolledClipView(row.contentView)
    }
}

/// The columns next to each other. The last two are always in view, the others by scrolling (US-29).
final class ColumnsView: NSView {
    private let app: AppModel
    private let side: Side
    private let scroll = NSScrollView()
    private let ground = FlippedView()
    private var lists: [(scroll: NSScrollView, list: ListView)] = []
    private var edges: [Edge] = []
    /// What the user made of the widths, by number.
    private var widths: [Int: CGFloat] = [:]
    private var lastCount = 0

    init(_ app: AppModel, _ side: Side) {
        self.app = app
        self.side = side
        super.init(frame: .zero)
        clipsToBounds = true
        scroll.documentView = ground
        scroll.hasHorizontalScroller = true
        scroll.autohidesScrollers = true
        scroll.drawsBackground = false
        scroll.setAccessibilityElement(false)
        addSubview(scroll)
        registerForDraggedTypes(DropReader.types)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityIdentifier("\(side.rawValue):list")
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    private var tab: TabModel { app.panes[side]!.tab }
    var working: ListView? { lists.indices.contains(tab.parents.count) ? lists[tab.parents.count].list : nil }

    func update() {
        let count = tab.columnTabs.count
        while lists.count < count { add() }
        for (index, one) in lists.enumerated() { one.scroll.isHidden = index >= count }
        for (index, edge) in edges.enumerated() { edge.isHidden = index >= count }
        place(count)
        for one in lists.prefix(count) { one.list.update() }
        needsDisplay = true
    }

    private func add() {
        let number = lists.count
        let list = ListView(app, side, column: number)
        let place = ColumnScroll()
        place.documentView = list
        place.hasVerticalScroller = true
        place.autohidesScrollers = true
        place.drawsBackground = false
        place.setAccessibilityElement(false)
        let edge = Edge()
        edge.name = app.texts["pane.divider.aria"]
        edge.setAccessibilityIdentifier("\(side.rawValue):column:\(number + 1).edge")
        edge.onDrag = { [weak self] in self?.widen(number, to: $0 + 3) }
        edge.onReset = { [weak self] in
            self?.widths[number] = nil
            self?.update()
        }
        edge.onStep = { [weak self] in if let self { widen(number, to: lists[number].scroll.frame.maxX + $0 * bounds.width) } }
        ground.addSubview(place)
        ground.addSubview(edge)
        lists.append((place, list))
        edges.append(edge)
    }

    private func widen(_ number: Int, to x: CGFloat) {
        widths[number] = max(x - lists[number].scroll.frame.minX, Theme.Size.columnLeast)
        update()
    }

    private func place(_ count: Int) {
        guard bounds.width > 0 else { return }
        var wide = (0..<count).map { widths[$0] ?? Theme.Size.column }
        // Two must fit next to each other, also in the narrowest pane.
        let last = wide.suffix(2)
        let both = last.reduce(0, +)
        if both > bounds.width {
            for index in last.indices { wide[index] = (wide[index] * bounds.width / both).rounded(.down) }
        }
        var x: CGFloat = 0
        for index in 0..<count {
            let box = NSRect(x: x, y: 0, width: wide[index] - 1, height: bounds.height)
            if lists[index].scroll.frame != box { lists[index].scroll.frame = box }
            x += wide[index]
            edges[index].frame = NSRect(x: x - 5, y: 0, width: 7, height: bounds.height)
        }
        let size = NSSize(width: max(x, bounds.width), height: bounds.height)
        if ground.frame.size != size { ground.setFrameSize(size) }
        guard count != lastCount else { return }
        lastCount = count
        ground.scroll(NSPoint(x: max(x - bounds.width, 0), y: 0))
    }

    override func layout() {
        super.layout()
        // Another width shows the last two again; else what the user scrolled to stays.
        if scroll.frame.width != bounds.width { lastCount = 0 }
        scroll.frame = bounds
        if !isHidden { update() }
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.window.setFill()
        dirtyRect.fill()
    }

    override func mouseDown(with event: NSEvent) {
        app.closeBarForClick()
        app.activate(side)
        tab.selection = []
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        app.activate(side)
        tab.selection = []
        return Menus.emptySpace(app)
    }

    override func accessibilityLabel() -> String? { app.texts["pane.\(side.rawValue).aria", ["folder": app.name(of: tab.folder)]] }
    override func accessibilityValue() -> Any? { app.active == side ? app.texts["pane.active.aria"] : nil }
    override func accessibilityChildren() -> [Any]? {
        let count = tab.columnTabs.count
        return NSAccessibility.unignoredChildren(from: lists.prefix(count).map { $0.list as Any } + edges.prefix(count).map { $0 as Any } + bar)
    }
    /// The way to the columns out of view, for who does not scroll with a wheel.
    private var bar: [Any] {
        guard ground.frame.width > scroll.contentView.bounds.width, let bar = scroll.horizontalScroller else { return [] }
        return [bar]
    }

    // MARK: The room right of the last column is the folder of the pane

    override func draggingEntered(_ drag: any NSDraggingInfo) -> NSDragOperation { draggingUpdated(drag) }
    override func draggingUpdated(_ drag: any NSDraggingInfo) -> NSDragOperation {
        tab.state == .ready ? DropReader.operation(drag, onto: tab.folder, app) : []
    }
    override func performDragOperation(_ drag: any NSDraggingInfo) -> Bool {
        guard tab.state == .ready else { return false }
        app.isDropInside = true
        let payload = DropReader.payload(drag)
        let key = DropReader.key
        guard !payload.isEmpty else { return false }
        Task { [app, folder = tab.folder] in await app.receive(payload, onto: .folder(folder), key: key) }
        return true
    }
}

/// A column header with an arrow for the order.
final class HeaderPress: Press {
    var text = ""
    var isSorted = false
    var isUp = true
    var isRight = false

    override func draw(_ dirtyRect: NSRect) {
        if isUnderPointer {
            Theme.hover.setFill()
            NSBezierPath(roundedRect: bounds, xRadius: Theme.Radius.row, yRadius: Theme.Radius.row).fill()
        }
        var ink = Ink(font: Theme.header, color: isSorted ? Theme.text : Theme.textDim, breaks: .byTruncatingTail)
        if isRight { ink.alignment = .right }
        let mark = isSorted ? (isUp ? " ▴" : " ▾") : ""
        ink.draw(text + mark, in: bounds.insetBy(dx: Theme.Space.normal, dy: 0))
    }
}
