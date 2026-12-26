import AppKit
import WerfCore

/// One pane: its tabs, its path, the headers and the list (SC2).
final class PaneView: NSView {
    private let app: AppModel
    private let side: Side
    let list: ListView
    private let scroll = NSScrollView()
    private var tabs: [TextPress] = []
    private var tabPool = Pool<String, TextPress>()
    private var partPool = Pool<Int, TextPress>()
    private var headerPool = Pool<Column, HeaderPress>()
    private var closers: [TextPress] = []
    private let newTab = TextPress()
    private var parts: [TextPress] = []
    private let more = TextPress()
    private let chip = TextPress()
    private let clearChip = TextPress()
    private var headers: [HeaderPress] = []
    private var folded: [ItemPath] = []

    init(_ app: AppModel, _ side: Side) {
        self.app = app
        self.side = side
        list = ListView(app, side)
        super.init(frame: .zero)
        clipsToBounds = true
        scroll.documentView = list
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.drawsBackground = false
        scroll.contentView.postsBoundsChangedNotifications = true
        scroll.setAccessibilityElement(false)
        addSubview(scroll)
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
        chip.back = Theme.control
        chip.radius = 11
        chip.setAccessibilityIdentifier("\(side.rawValue):pane.filter")
        clearChip.icon = .close
        clearChip.name = app.texts["pane.clearFilter.aria"]
        clearChip.setAccessibilityIdentifier("\(side.rawValue):pane.clearFilter")
        clearChip.onPress = { app.clearFilter(in: side) }
        for view in [newTab, more, chip, clearChip] { addSubview(view) }
        setAccessibilityElement(false)
        follow { [weak self] in self?.update() }
        follow { [weak self] in self?.list.update() }
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    private var pane: PaneModel { app.panes[side]! }
    private static let line: CGFloat = 28

    // MARK: Contents

    private func update() {
        let isActive = app.active == side
        updateTabs()
        updatePath(isActive)
        let tab = pane.tab
        chip.name = app.texts["pane.filter", ["text": tab.filter]]
        chip.isHidden = tab.filter.isEmpty
        clearChip.isHidden = tab.filter.isEmpty
        updateHeaders(tab)
        needsLayout = true
        needsDisplay = true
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
        for (index, part) in folders.enumerated() {
            let isLast = index == folders.count - 1
            let button = partPool.take(index, in: self) { TextPress() }
            button.name = part.isRoot || app.disks.contains { $0.mount == part } ? app.diskName(part) : part == .trashList ? app.name(of: part) : ItemName.visible(part.name)
            button.ink = Ink(
                font: isLast ? (isActive ? Theme.bodyBold : Theme.bodyMedium) : Theme.body,
                color: isLast ? Theme.text : Theme.textDim)
            button.inset = 5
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
        headers = Column.allCases.map { column in
            let button = headerPool.take(column, in: self) { HeaderPress() }
            let name = app.texts["col.\(column.rawValue)"]
            button.text = name
            button.isSorted = tab.order.column == column
            button.isUp = tab.order.ascending
            button.name =
                button.isSorted
                ? app.texts[tab.order.ascending ? "col.sorted.aria" : "col.sortedDown.aria", ["column": name]] : name
            button.isRight = column == .size
            button.setAccessibilityIdentifier("\(side.rawValue):column:\(column.rawValue)")
            button.onPress = { [app, side] in
                app.activate(side)
                app.sort(by: column, in: side)
            }
            button.onMenu = { [app, side] _ in Menus.columns(app, side) }
            button.needsDisplay = true
            return button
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
                closers[index].frame = NSRect(x: x + width - 24, y: y + 5, width: 18, height: line - 10)
            }
            newTab.frame = NSRect(x: Theme.Space.small + CGFloat(tabs.count) * width, y: y + 2, width: 24, height: line - 4)
            y += line
        }
        layoutPath(y, line)
        y += line
        let columns = PaneColumns(pane.tab.columns, width: bounds.width)
        let frames = columns.frames(in: NSRect(x: 0, y: y, width: bounds.width, height: 22))
        for (column, header) in zip(Column.allCases, headers) {
            header.isHidden = frames[column] == nil
            if let frame = frames[column] { header.frame = frame }
        }
        y += 24
        scroll.frame = NSRect(x: 0, y: y, width: bounds.width, height: max(bounds.height - y, 0))
        list.update()
    }

    private func layoutPath(_ y: CGFloat, _ line: CGFloat) {
        var right = bounds.width - Theme.Space.small
        if !chip.isHidden {
            clearChip.frame = NSRect(x: right - 20, y: y + 4, width: 18, height: line - 8)
            let width = min(chip.fittingWidth, bounds.width / 2)
            chip.frame = NSRect(x: right - 24 - width, y: y + 3, width: width, height: line - 6)
            right -= width + 28
        }
        let gap: CGFloat = 10
        var widths = parts.map { $0.fittingWidth }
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
    }

    override func mouseDown(with event: NSEvent) { app.activate(side) }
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
