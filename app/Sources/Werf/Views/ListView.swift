import AppKit
import WerfCore

/// The items of one folder, as a list, as icons, or as one of the columns. It draws only what is in view,
/// so its cost does not grow with the folder (AD-02, WRF-R46).
final class ListView: NSView, NSDraggingSource {
    struct Row {
        var entry: FolderEntry
        var ghost: GhostPlan.Row?
    }

    private let app: AppModel
    private let side: Side
    /// Which of the columns this is, from 0; nothing for the list and the icons.
    private let column: Int?
    /// Where each item stands, and the titles between them.
    private var places = ItemPlaces()
    private var groups: [ItemGroup] = []
    private let sticky = GroupTitle()
    private var lastFolder: ItemPath?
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
    /// Tells that the rows stand in other places.
    var onPlaces: (() -> Void)?
    /// The size that a whole bar of the lens stands for, and the room that the names leave for it.
    private var largest: Int64 = 0
    private var barStart: CGFloat = 0
    private var filling: Task<Void, Never>?

    init(_ app: AppModel, _ side: Side, column: Int? = nil) {
        self.app = app
        self.side = side
        self.column = column
        super.init(frame: .zero)
        clipsToBounds = true
        registerForDraggedTypes(DropReader.types)
        sticky.isHidden = true
        addSubview(sticky)
        setAccessibilityIdentifier(column.map { "\(side.rawValue):column:\($0 + 1)" } ?? "\(side.rawValue):list")
        Thumbnails.shared.listen(self) { [weak self] path in self?.arrived(path) }
    }

    deinit { let id = ObjectIdentifier(self); Task { @MainActor in Thumbnails.shared.stop(id) } }

    required init?(coder: NSCoder) { nil }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    private var pane: PaneModel { app.panes[side]! }
    private static let nothing = TabModel(.root)
    private var tab: TabModel {
        guard let column else { return pane.tab }
        let all = pane.tab.columnTabs
        return all.indices.contains(column) ? all[column] : Self.nothing
    }
    /// Whether the selection of the pane is in this list.
    private var isWorking: Bool { tab === pane.tab }
    private var height: CGFloat { Theme.Size.row(app.preferences.rowHeight) }
    private var isIcons: Bool { column == nil && tab.view == .icons }

    /// The list takes over the selection when it is another column than the one that has it.
    private func work() {
        app.activate(side)
        guard !isWorking else { return }
        app.work(in: tab, of: pane.tab)
        update()
    }

    // MARK: What is shown

    /// The name field is there, or gone, before the next key.
    func settle() { if (tab.renaming != nil) != (renameField != nil) { update() } }

    /// Takes over the state of the tab. Everything that is read here starts an update when it changes.
    func update() {
        let tab = tab
        let isOther = lastTab !== tab || lastFolder != tab.folder
        (lastTab, lastFolder) = (tab, tab.folder)
        let anchor = isOther ? nil : anchor
        (rows, groups) = displayed(tab)
        _ = Icons.shared.loaded
        _ = (tab.cells, tab.cellsWanted, app.plugins.columns)
        _ = (tab.selection, tab.hand, tab.sizes, tab.counting, tab.columns, tab.state, tab.order, tab.dropRow, tab.widestName)
        _ = (app.lens, tab.marks, tab.git, app.world.reducesMotion)
        largest = app.lens.name == .size ? app.largest(tab) : 0
        barStart = app.lens.name == .size ? longestName : 0
        _ = (tab.isDropTarget, app.keptFiles, app.active, app.area, app.showsHand, app.timeTick, app.texts.timeZone, app.runs.isEmpty)
        let least = enclosingScrollView?.contentSize ?? .zero
        let old = places
        places = ItemPlaces(
            count: rows.count, groups: groups, width: least.width,
            cell: isIcons ? .icon(CGFloat(app.preferences.iconSize)) : .row(height))
        if isIcons, isWorking { tab.across = places.across }
        let size = NSSize(width: least.width, height: max(places.height + Theme.Space.normal, least.height))
        if frame.size != size { setFrameSize(size) }
        if isOther {
            scroll(NSPoint(x: 0, y: tab.scroll))
        } else if let anchor, old.cell != places.cell || old.across != places.across, rows.indices.contains(anchor.index) {
            // What was in view stays there while the size changes.
            scroll(NSPoint(x: 0, y: min(max(rect(anchor.index).minY - anchor.offset, 0), max(size.height - least.height, 0))))
        }
        if let wanted = tab.reveal, let index = index(of: wanted) {
            // With a title that stays on top the item must come out from under it.
            var box = rect(index).insetBy(dx: 0, dy: isIcons ? -Theme.Space.normal : -height / 2)
            if !groups.isEmpty {
                box.origin.y -= Theme.Size.group
                box.size.height += Theme.Size.group
            }
            scrollToVisible(box)
            Task { tab.reveal = nil }
        }
        placeSticky()
        updateRename()
        updateGhosts()
        fillCells()
        needsDisplay = true
        onPlaces?()
    }

    /// The cells of plugin columns are asked for the rows in view, once those stand still (WRF-R109).
    private func fillCells() {
        filling?.cancel()
        guard column == nil, tab.view == .list, !app.pluginColumns(tab).isEmpty else { return }
        filling = Task { [weak self] in
            guard (try? await Task.sleep(for: .milliseconds(80))) != nil, let self, column == nil, tab.view == .list else { return }
            app.fillCells(tab, inView.map(\.entry))
        }
    }

    /// The bars of the lens Size stand in one column behind the names (SC2).
    private var longestName: CGFloat {
        let ink = Ink(font: Theme.body, color: Theme.text)
        return places.indices(in: visibleRect).filter(rows.indices.contains).reduce(0) { max($0, ink.width(ItemName.visible(rows[$1].entry.name))) }
    }

    /// The items with the ghost files between them, each at its place in the order.
    private func displayed(_ tab: TabModel) -> ([Row], [ItemGroup]) {
        let sections = app.ghosts.map { $0.ghost.folder == tab.real && column == nil ? $0.ghost.sections : [] } ?? []
        guard let ghosts = app.ghosts?.ghost.rows(in: tab.real), !ghosts.isEmpty || !sections.isEmpty else {
            return (tab.rows.map { Row(entry: $0) }, tab.groups)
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
        // An item with two tags stands twice in the rows, and once in the order.
        if tab.group == .tag {
            var seen: Set<String> = []
            entries = entries.filter { seen.insert($0.id).inserted }
        }
        let sorted = Listing.sorted(entries, by: tab.order, values: tab.values(tab.order.column.part))
        let arranged = Groups.make(
            sorted, by: tab.view == .columns ? .none : tab.group, order: tab.order, sizes: tab.sizes, values: tab.values(tab.group.part), now: app.now, app.texts)
        var rows = arranged.rows.map { Row(entry: $0, ghost: shown[$0.id]) }
        guard !sections.isEmpty else { return (rows, arranged.groups) }
        // What a sync does in subfolders stands under a title with their path (US-36/AC7).
        var groups = arranged.groups.isEmpty ? [ItemGroup(title: "", rows: 0..<rows.count)] : arranged.groups
        for section in sections {
            let start = rows.count
            rows += section.rows.map { row in
                var entry = FolderEntry(name: row.name, kind: app.isFolderInPlan(row) ? .folder : .file)
                entry.place = marker.appending("\(row.n)")
                return Row(entry: entry, ghost: row)
            }
            groups.append(ItemGroup(title: ItemName.visible(section.path).replacing("/", with: " / "), rows: start..<rows.count))
        }
        return (rows, groups)
    }

    /// The first item in view, or the one in hand when that is in view, and how far it is from the top.
    private var anchor: (index: Int, offset: CGFloat)? {
        guard !rows.isEmpty, visibleRect.height > 0 else { return nil }
        if let hand = tab.hand, let index = index(of: hand), index < places.count, visibleRect.contains(rect(index)) {
            return (index, rect(index).minY - visibleRect.minY)
        }
        guard let first = places.indices(in: visibleRect).first(where: { rect($0).minY >= visibleRect.minY }) else { return nil }
        return (first, rect(first).minY - visibleRect.minY)
    }

    /// An item with two tags stands in two places; the one in hand counts.
    private func index(of id: String) -> Int? {
        if tab.hand == id, let index = tab.handIndex, rows.indices.contains(index), rows[index].entry.id == id { return index }
        return rows.firstIndex { $0.entry.id == id && $0.ghost == nil }
    }

    // MARK: Scrolling and the titles of the groups

    override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        NotificationCenter.default.removeObserver(self, name: NSView.boundsDidChangeNotification, object: nil)
        guard let clip = superview as? NSClipView else { return }
        clip.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(scrolled), name: NSView.boundsDidChangeNotification, object: clip)
    }

    @objc private func scrolled() {
        #if WERF_TEST
        Probe.scrolled()
        #endif
        if lastTab === tab { tab.scroll = visibleRect.minY }
        placeSticky()
        fillCells()
    }

    /// The title of the group at the top stays in view until the next one pushes it away.
    private func placeSticky() {
        let top = visibleRect.minY
        guard !groups.isEmpty, showsRows, let number = places.group(at: top), groups.indices.contains(number), !groups[number].title.isEmpty,
            places.title(number).minY < top
        else {
            if !sticky.isHidden { sticky.isHidden = true }
            return
        }
        let line = Theme.Size.group
        let next = number + 1 < groups.count ? places.title(number + 1).minY : .greatestFiniteMagnitude
        sticky.show(groups[number], app.texts, strength)
        sticky.frame = NSRect(x: 0, y: min(top, next - line), width: bounds.width, height: line)
        sticky.isHidden = false
    }

    /// Only what is in view asks for thumbnails, so one that came is there, or was scrolled past.
    private func arrived(_ path: ItemPath) {
        guard isIcons, window != nil else { return }
        for index in places.indices(in: visibleRect) where rows.indices.contains(index) && tab.path(rows[index].entry) == path {
            setNeedsDisplay(rect(index))
        }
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

    /// The duck above the text of an empty folder (US-42). It is only drawn, so clicks and drops go to the list.
    private var duckBox: NSRect? {
        guard emptyText?.key == "pane.empty", column == nil || isWorking,
            Duck.isInPane(items: rows.count, hasFilter: !tab.filter.isEmpty, isTrash: tab.isTrash, height: paneHeight),
            let size = Theme.picture("duck-empty-folder", width: Theme.Size.duckInPane)?.size, size.width > 0
        else { return nil }
        let height = (Theme.Size.duckInPane * size.height / size.width).rounded()
        let all = height + Theme.Space.normal + 24
        let top = min(max((visibleRect.height - all) / 2, 0), 60)
        return NSRect(x: visibleRect.midX - Theme.Size.duckInPane / 2, y: visibleRect.minY + top, width: Theme.Size.duckInPane, height: height)
    }
    var showsDuck: Bool { duckBox != nil }
    private var paneHeight: CGFloat {
        sequence(first: self as NSView) { $0.superview }.first { $0 is PaneView }?.frame.height ?? visibleRect.height
    }
    private var emptyTop: CGFloat { duckBox.map { $0.maxY + Theme.Space.normal } ?? visibleRect.minY + 60 }

    func rect(_ index: Int) -> NSRect { places.rect(index) }

    private func row(at point: NSPoint) -> Int? {
        guard showsRows, sticky.isHidden || !sticky.frame.contains(point), let index = places.index(at: point), rows.indices.contains(index) else {
            return nil
        }
        return index
    }

    // MARK: Drawing

    var strength: Double { app.active == side ? 1 : Theme.Strength.inactive }

    override func draw(_ dirtyRect: NSRect) {
        Theme.window.setFill()
        dirtyRect.fill()
        if let (_, text) = emptyText {
            let ink = Ink(font: Theme.body, color: Theme.textDim, alignment: .center, breaks: .byWordWrapping)
            let width = min(visibleRect.width - 40, Theme.Size.emptyText.width)
            if let duck = duckBox {
                Theme.picture("duck-empty-folder", width: Theme.Size.duckInPane)?.draw(
                    in: duck, from: .zero, operation: .sourceOver, fraction: strength, respectFlipped: true, hints: nil)
            }
            let box = NSRect(x: visibleRect.midX - width / 2, y: emptyTop, width: width, height: Theme.Size.emptyText.height)
            ink.drawLines(text, in: box)
        }
        if showsRows, !rows.isEmpty {
            let columns = PaneColumns(app.shownColumns(tab), width: bounds.width, name: tab.widestName)
            let leaving = app.leaving
            for number in groups.indices where !groups[number].title.isEmpty && places.title(number).intersects(dirtyRect) {
                Ink.setStrength(strength)
                GroupTitle.draw(groups[number], app.texts, in: places.title(number))
                Ink.setStrength(1)
            }
            for index in places.indices(in: dirtyRect) where index < rows.count {
                isIcons ? drawIcon(index, leaving) : draw(index, columns, leaving)
            }
        }
        if tab.isDropTarget { outline(visibleRect.insetBy(dx: 2, dy: 2), Theme.accent, Theme.Outline.ghost, isDashed: true) }
        #if WERF_TEST
        if isWorking { Probe.drawn(tab.state == .ready) }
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
        let isLeaving = row.ghost?.state == .goes || row.ghost == nil && !leaving.isEmpty && leaving.contains(app.realPath(entry, in: tab))
        let isUnderPointer = pointerRow == index
        let facts = row.ghost == nil && column == nil ? app.facts(entry, in: tab, largest: largest) : RowFacts()
        // Ghost files and items that go keep only their own strength.
        var strength = isLeaving ? Theme.Strength.leaving : row.ghost != nil ? ghostPhase : strength
        Ink.setStrength(strength)
        if isSelected {
            Theme.selection.setFill()
            NSBezierPath(roundedRect: box, xRadius: Theme.Radius.row, yRadius: Theme.Radius.row).fill()
        } else if isUnderPointer {
            Theme.hover.setFill()
            NSBezierPath(roundedRect: box, xRadius: Theme.Radius.row, yRadius: Theme.Radius.row).fill()
        }
        if facts.age != nil {
            // The age counts for the row and not for what stands behind it, and never makes it too weak to read.
            let values = ThemeStore.shared.values
            let back = isSelected ? values.selection : isUnderPointer ? values.hover : values.window
            strength = max(strength * app.strength(fading: facts.fading, on: back), app.strength(fading: 1, on: back))
            Ink.setStrength(strength)
        }
        let dim = isSelected || isUnderPointer || facts.age != nil ? Theme.text : Theme.textDim
        let frames = column == nil ? columns.frames(in: rect) : [:]
        let nameRect = frames[.name] ?? rect.insetBy(dx: Theme.Space.normal, dy: 0)
        let icon = Icons.shared.icon(for: entry, at: row.ghost == nil ? tab.path(entry) : .root)
        let iconRect = NSRect(x: nameRect.minX, y: rect.midY - 8, width: 16, height: 16)
        icon.draw(in: iconRect, from: .zero, operation: .sourceOver, fraction: strength, respectFlipped: true, hints: nil)
        var nameBox = nameRect
        nameBox.origin.x += 22
        nameBox.size.width -= 22 + Theme.Space.small
        if row.ghost == nil { drawDot(entry, at: NSPoint(x: iconRect.maxX + 3, y: rect.midY), strength) }
        if column != nil, entry.standsAbove, let image = Theme.Icon.forward.image(9, dim) {
            nameBox.size.width -= 12
            image.draw(
                in: NSRect(x: nameBox.maxX + 4, y: rect.midY - image.size.height / 2, width: image.size.width, height: image.size.height),
                from: .zero, operation: .sourceOver, fraction: strength, respectFlipped: true, hints: nil)
        }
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
            let name = ItemName.visible(entry.name)
            if let bar = facts.bar {
                let start = min(barStart + Theme.Space.normal, nameBox.width / 2)
                let room = NSRect(x: nameBox.minX + start, y: rect.minY + 4, width: nameBox.width - start, height: rect.height - 8)
                Theme.accent.withAlphaComponent(0.3).setFill()
                NSBezierPath(roundedRect: NSRect(x: room.minX, y: room.minY, width: max(room.width * bar, 2), height: room.height), xRadius: 3, yRadius: 3).fill()
            }
            for (word, color) in behind(entry, facts, columns, dim) {
                let small = Ink(font: Theme.small, color: color)
                let width = min(small.width(word), nameBox.width / 2)
                nameBox.size.width -= width + Theme.Space.normal
                let x = nameBox.minX + min(ink.width(name), nameBox.width) + Theme.Space.normal
                small.draw(word, in: NSRect(x: x, y: rect.minY, width: width, height: rect.height))
            }
            let dots = Array(entry.tags.prefix(Self.mostDots))
            if !dots.isEmpty {
                nameBox.size.width -= TagDots.width(dots.count) + Theme.Space.small
                TagDots.draw(dots, at: NSPoint(x: nameBox.minX + min(ink.width(name), nameBox.width) + Theme.Space.small, y: rect.midY))
            }
            ink.draw(name, in: nameBox)
        }
        for column in self.column == nil ? columns.shown : [] where column != .name {
            guard let box = frames[column] else { continue }
            var ink = Ink(font: Theme.body, color: dim, breaks: .byTruncatingTail)
            if column == .size || app.isNumber(column) { ink.alignment = .right }
            if column == .git, let word = row.ghost == nil ? app.gitWord(entry, in: tab) : nil { ink.color = color(word, dim) }
            ink.isStruck = isLeaving && column != .size
            var place = box.insetBy(dx: Theme.Space.normal, dy: 0)
            let words = column == .changed ? facts.age ?? text(row, column, isLeaving, box.width) : text(row, column, isLeaving, box.width)
            if column == .size, isLeaving || row.ghost != nil {
                // What happens to an item may be longer than a size, so it also gets the free space behind the name.
                let end = nameBox.minX + Ink(font: Theme.body, color: dim).width(ItemName.visible(entry.name)) + Theme.Space.normal
                let start = max(place.maxX - ink.width(words) - 1, end)
                if start < place.minX { (place.size.width, place.origin.x) = (place.maxX - start, start) }
            }
            ink.draw(words, in: place)
        }
        Ink.setStrength(1)
        drawFrame(index, box)
    }

    private static let mostDots = 3

    /// The folder of a file in the list of all subfolders, which says which one it is (US-63).
    private func folderWords(_ entry: FolderEntry) -> String? {
        tab.showsFlat ? entry.place.flatMap { FlatList.words($0, in: tab.folder) } : nil
    }

    /// The words behind a name: what a lens says when no column has it, and who writes in the file now.
    private func behind(_ entry: FolderEntry, _ facts: RowFacts, _ columns: PaneColumns, _ dim: NSColor) -> [(String, NSColor)] {
        guard column == nil, entry.place == nil || tab.isTrash || tab.showsFlat else { return [] }
        var words: [(String, NSColor)] = folderWords(entry).map { [($0, dim)] } ?? []
        if let git = facts.git { words.append((app.texts[git.textKey], color(git, dim))) }
        if let age = facts.age, !columns.shown.contains(.changed) { words.append((age, dim)) }
        if facts.isCounting, !columns.shown.contains(.size) { words.append((app.texts["item.counting"], dim)) }
        if tab.marks.byClaude, tab.marks.isChanging(entry.name) { words.append((app.texts["mark.claude"], dim)) }
        return words
    }

    /// A conflict warns; what is new stands back a little. The word itself says it in every case.
    private func color(_ word: GitWord, _ dim: NSColor) -> NSColor {
        word == .conflict ? Theme.accent : [.new, .added].contains(word) ? dim : Theme.text
    }

    /// The dot of an item that changed since the last visit, or that changes now (SC2, 9.4).
    private func drawDot(_ entry: FolderEntry, at middle: NSPoint, _ strength: Double) {
        let marks = tab.marks
        guard !marks.isEmpty else { return }
        let isStill = app.world.reducesMotion
        var size = Theme.Size.changeDot
        var alpha = 1.0
        if marks.isChanging(entry.name) {
            if !isStill { size *= 0.6 + 0.4 * (1 + sin(ProcessInfo.processInfo.systemUptime * 2 * .pi)) / 2 }
        } else {
            alpha = marks.strength(entry.name, at: app.now, reducesMotion: isStill)
        }
        guard alpha > 0 else { return }
        Theme.accent.withAlphaComponent(alpha).setFill()
        NSBezierPath(ovalIn: NSRect(x: middle.x - size / 2, y: middle.y - size / 2, width: size, height: size)).fill()
    }

    /// What a mark says to a screen reader.
    private func markText(_ entry: FolderEntry) -> String? {
        let marks = tab.marks
        if marks.isChanging(entry.name) {
            return marks.byClaude ? "\(app.texts["mark.now.aria"]), \(app.texts["mark.claude"])" : app.texts["mark.now.aria"]
        }
        return marks.strength(entry.name, at: app.now, reducesMotion: true) > 0 ? app.texts["mark.changed.aria"] : nil
    }

    /// The rows in view with their marks and lenses, for the tests, and with their place for "Compare".
    var inView: [(entry: FolderEntry, rect: NSRect)] {
        guard showsRows, window != nil else { return [] }
        return places.indices(in: visibleRect).filter { $0 < rows.count && rows[$0].ghost == nil }.map { (rows[$0].entry, rect($0)) }
    }

    /// The outlines of an item: a ghost file, a folder that a drop would go into, and the one in hand.
    private func drawFrame(_ index: Int, _ box: NSRect) {
        let row = rows[index]
        let entry = row.entry
        if row.ghost != nil, row.ghost?.state != .goes { outline(box.insetBy(dx: 1, dy: 1), Theme.textDim, Theme.Outline.ghost, isDashed: true) }
        if tab.dropRow == entry.id { outline(box.insetBy(dx: 1, dy: 1), Theme.accent, Theme.Outline.focus, isDashed: true) }
        if tab.hand == entry.id, isWorking, row.ghost == nil, self.index(of: entry.id) == index, app.area == Area(side) || app.active == side {
            let hasKeyboard = app.area == Area(side) && app.showsHand
            outline(box.insetBy(dx: 1, dy: 1), Theme.accent, hasKeyboard ? Theme.Outline.focus : Theme.Outline.current)
        }
    }

    /// An item with its picture above its name.
    private func drawIcon(_ index: Int, _ leaving: Set<ItemPath>) {
        let row = rows[index]
        let entry = row.entry
        let box = rect(index).insetBy(dx: Theme.Space.small / 2, dy: Theme.Space.small / 2)
        let path = tab.path(entry)
        let isSelected = tab.selection.contains(entry.id)
        let isLeaving = row.ghost == nil && !leaving.isEmpty && leaving.contains(app.realPath(entry, in: tab))
        let strength = row.ghost != nil ? ghostPhase : isLeaving ? Theme.Strength.leaving : strength
        Ink.setStrength(strength)
        if isSelected || pointerRow == index {
            (isSelected ? Theme.selection : Theme.hover).setFill()
            NSBezierPath(roundedRect: box, xRadius: Theme.Radius.row, yRadius: Theme.Radius.row).fill()
        }
        let side = places.iconSide
        let picture = NSRect(x: box.midX - side / 2, y: box.minY + Theme.Space.small, width: side, height: side)
        let thumbnail = row.ghost == nil ? Thumbnails.shared.image(for: entry, at: path, side: side) : nil
        (thumbnail ?? Icons.shared.icon(for: entry, at: row.ghost == nil ? path : .root)).drawFitting(picture, strength: strength)
        // The marks stand on a ground of their own, so that they can be read on every picture.
        let dots = Array(entry.tags.prefix(Self.mostDots))
        let images = marks(entry).compactMap { $0.image(10, Theme.text) }
        if !dots.isEmpty || !images.isEmpty {
            let gap = Theme.Space.small
            let width = images.reduce(gap) { $0 + $1.size.width + gap } + (dots.isEmpty ? 0 : TagDots.width(dots.count) + gap)
            let ground = NSRect(x: picture.maxX - width, y: picture.maxY - Theme.Size.icon, width: width, height: Theme.Size.icon)
            Theme.window.setFill()
            NSBezierPath(roundedRect: ground, xRadius: ground.height / 2, yRadius: ground.height / 2).fill()
            var x = ground.minX + gap
            for image in images {
                image.draw(
                    in: NSRect(x: x, y: ground.midY - image.size.height / 2, width: image.size.width, height: image.size.height), from: .zero,
                    operation: .sourceOver, fraction: strength, respectFlipped: true, hints: nil)
                x += image.size.width + gap
            }
            TagDots.draw(dots, at: NSPoint(x: x, y: ground.midY))
        }
        if tab.renaming?.id != entry.id || row.ghost != nil {
            var ink = Ink(font: Theme.small, color: Theme.text, alignment: .center)
            ink.isStruck = isLeaving
            var line = nameBox(index)
            line.size.height /= 2
            if row.ghost == nil { drawDot(entry, at: NSPoint(x: box.minX + Theme.Space.normal, y: picture.maxY - Theme.Space.small), strength) }
            for part in ink.twoLines(ItemName.visible(entry.name), width: line.width) {
                ink.draw(part, in: line)
                line.origin.y = line.maxY
            }
            if let ghost = row.ghost {
                // The word of its state stands in place of the size in a list.
                Ink(font: Theme.small, color: Theme.textDim, alignment: .center, breaks: .byTruncatingTail)
                    .draw(app.texts[ghost.state.textKey], in: NSRect(x: box.minX, y: picture.minY, width: box.width, height: line.height))
            }
        }
        Ink.setStrength(1)
        drawFrame(index, box)
    }

    /// The two lines of the name under a picture.
    private func nameBox(_ index: Int) -> NSRect {
        let box = rect(index).insetBy(dx: Theme.Space.small, dy: Theme.Space.small)
        return NSRect(x: box.minX, y: box.minY + places.iconSide + Theme.Space.small, width: box.width, height: ItemPlaces.nameHeight)
    }

    /// What is special about this folder, for the ghost files of a session (6.10).
    private var planMarks: String {
        guard let folders = app.ghosts?.folders else { return "" }
        let marks = folders.first { $0.isTarget && ($0.folder == tab.folder || $0.folder == tab.real) }?.marks ?? []
        return marks.map { app.texts[$0.textKey] }.joined(separator: ", ")
    }

    private func marks(_ entry: FolderEntry) -> [Theme.Icon] {
        (entry.isOnlineOnly ? [.onlineOnly] : []) + (isKept(entry) ? [.kept] : []) + (entry.isLocked ? [.noAccess] : [])
    }

    private func isKept(_ entry: FolderEntry) -> Bool { !app.keptFiles.isEmpty && app.isKept(tab.path(entry)) }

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
            if isLeaving { return texts[leavingKey] }
            guard entry.kind == .folder else { return entry.size.map(texts.size) ?? "" }
            if tab.counting.contains(entry.id), tab.sizes[entry.id] == nil { return texts["item.counting"] }
            return tab.sizes[entry.id].map(texts.size) ?? ""
        case .changed: return date(entry.changed)
        case .created: return date(entry.created)
        case .added: return date(entry.added)
        case .kind: return entry.kindName
        case .tags: return entry.tags.map(\.name).joined(separator: ", ")
        case .git: return app.gitWord(entry, in: tab).map { texts[$0.textKey] } ?? ""
        case .source: return entry.source.map(ItemName.visible) ?? ""
        case .plugin(let part):
            let cell = app.cell(part, entry, in: tab)
            if case .value(.date(let day)?) = cell { return date(day) }
            return app.cellText(cell)
        }
    }

    /// An extra item of a sync goes to the Trash; another item goes to its new place.
    private var leavingKey: String { app.ghosts?.ghost.plan.sync == nil ? "ghost.row.leaving" : "ghost.row.goes" }

    /// Ghost files come up slowly, and stand still with "Reduce motion" (THEME, strength.ghost).
    private func updateGhosts() {
        // A mark of a change grows and shrinks, and fades at its end (US-41).
        let isMoving = (rows.contains { $0.ghost != nil } || !tab.marks.isEmpty) && !app.world.reducesMotion
        if !isMoving {
            timer?.invalidate()
            timer = nil
            ghostPhase = 1
            updateTip()
        } else if timer == nil {
            let start = Date.now
            let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    let wave = (1 + sin(Date.now.timeIntervalSince(start) * 1.6 - .pi / 2)) / 2
                    self?.ghostPhase = Theme.Strength.ghost + (1 - Theme.Strength.ghost) * wave
                    self?.redrawMoving()
                }
            }
            RunLoop.main.add(timer, forMode: .common)
            self.timer = timer
        }
    }

    /// Only what moves is drawn again, so a mark in a long list costs one row.
    private func redrawMoving() {
        updateTip()
        if app.ghosts != nil { return needsDisplay = true }
        for index in places.indices(in: visibleRect) where rows.indices.contains(index) {
            let name = rows[index].entry.name
            if tab.marks.now[name] != nil || tab.marks.visit.names.contains(name) { setNeedsDisplay(rect(index)) }
        }
    }

    // MARK: Pointer

    override func updateTrackingAreas() {
        // Only its own: macOS keeps one here for the tooltip.
        for area in trackingAreas where area.owner === self { removeTrackingArea(area) }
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
        updateTip()
    }

    /// The whole name, and the date with seconds (P9). For a row with a dot first what the dot means (US-41).
    private func updateTip() {
        let tip = tip
        if toolTip != tip { toolTip = tip }
    }

    /// What the tooltip says of the row under the pointer.
    var tip: String? {
        guard let index = pointerRow, rows.indices.contains(index) else { return nil }
        let entry = rows[index].entry
        let tags = entry.tags.isEmpty ? nil : entry.tags.map(\.name).joined(separator: ", ")
        return [markTip(entry), ItemName.visible(entry.name), folderWords(entry), entry.changed.map { app.texts.fullDate($0) }, tags].compactMap { $0 }.joined(separator: "\n")
    }

    private func markTip(_ entry: FolderEntry) -> String? {
        let marks = tab.marks
        if marks.isChanging(entry.name) {
            return marks.byClaude ? "\(app.texts["mark.now.help"]), \(app.texts["mark.claude"])" : app.texts["mark.now.help"]
        }
        return marks.strength(entry.name, at: app.now, reducesMotion: true) > 0 ? app.texts["mark.changed.help"] : nil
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
        if app.active != side || app.area != Area(side) || tab.state != .ready || !isWorking { work() }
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
        defer { if tab.hand == id { tab.handIndex = app.ghosts == nil ? index : nil } }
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
        work()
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

    private var rowInHand: Int? { tab.hand.flatMap(index) }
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
            // An item in a zip is no file yet, so no other application is offered one (US-37/AC29).
            let item = NSDraggingItem(
                pasteboardWriter: tab.zip == nil ? tab.path(row.element.entry).url as NSURL : DropReader.item(tab.path(row.element.entry)))
            let icon = Icons.shared.icon(for: row.element.entry, at: tab.path(row.element.entry))
            let offset = CGFloat(min(number, 4)) * 4
            item.setDraggingFrame(NSRect(x: point.x - 16 + offset, y: point.y - 16 + offset, width: 32, height: 32), contents: icon)
            return item
        }
        let session = beginDraggingSession(with: items, event: event, source: self)
        session.animatesToStartingPositionsOnCancelOrFail = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        app.isDropInside = false
        dragsFromZip = tab.zip != nil
    }

    private var dragsFromZip = false

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        dragsFromZip ? [.copy, .generic] : [.copy, .move, .generic]
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        let items = dragged
        dragged = []
        if dragsFromZip {
            if !app.isDropInside, window?.frame.contains(screenPoint) != true { app.say("zip.readOnly") }
        } else if operation != [], !app.isDropInside {
            app.draggedOut(items)
        }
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
        if tab.dropRow != target?.row { tab.dropRow = target?.row }
        let isWhole = target != nil && target?.row == nil
        if tab.isDropTarget != isWhole { tab.isDropTarget = isWhole }
        guard let target else { return [] }
        return DropReader.operation(drag, onto: target.folder, app)
    }

    override func draggingExited(_ drag: (any NSDraggingInfo)?) { clearDrop() }
    override func draggingEnded(_ drag: any NSDraggingInfo) { clearDrop() }

    private func clearDrop() {
        if tab.dropRow != nil { tab.dropRow = nil }
        if tab.isDropTarget { tab.isDropTarget = false }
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
        guard let renaming = tab.renaming, let index = index(of: renaming.id)
        else {
            renameField?.close()
            renameField = nil
            return
        }
        var box: NSRect
        if isIcons {
            box = nameBox(index)
            box.size.height = Theme.Size.row(.compact)
        } else {
            let frames = column == nil ? PaneColumns(app.shownColumns(tab), width: bounds.width, name: tab.widestName).frames(in: rect(index)) : [:]
            box = frames[.name] ?? rect(index).insetBy(dx: Theme.Space.normal, dy: 0)
            box.origin.x += 20
            box.size.width -= 22
        }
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
    override func accessibilityValue() -> Any? { app.active == side && isWorking ? app.texts["pane.active.aria"] : nil }
    /// The menu of the empty space below the rows.
    override func accessibilityPerformShowMenu() -> Bool {
        finishRename()
        work()
        contextMenu(for: nil).map(openAtHand)
        return true
    }
    /// The reader only points at these, so the list keeps them.
    private var elements: [String: RowElement] = [:]
    private var newElements: [String: RowElement] = [:]
    private var parts: [String: NSAccessibilityElement] = [:]
    private var newParts: [String: NSAccessibilityElement] = [:]

    override func accessibilityChildren() -> [Any]? {
        // Right after a change of the view the list can still have its old place in the pane.
        window?.contentView?.layoutSubtreeIfNeeded()
        defer {
            (elements, parts) = (newElements, newParts)
            (newElements, newParts) = ([:], [:])
        }
        var children: [Any] = []
        if let (key, text) = emptyText {
            children.append(part(key, text, NSRect(x: 20, y: emptyTop, width: bounds.width - 40, height: 40), self))
        }
        if showsRows, !rows.isEmpty {
            let columns = PaneColumns(app.shownColumns(tab), width: bounds.width, name: tab.widestName)
            for number in visibleRect.isEmpty ? 0..<0 : groups.indices {
                let isOnTop = !sticky.isHidden && places.group(at: visibleRect.minY) == number
                let box = isOnTop ? sticky.frame : places.title(number)
                guard box.intersects(visibleRect), !groups[number].title.isEmpty else { continue }
                let title = part("\(side.rawValue):group:\(number + 1)", groups[number].title, box, self)
                title.setAccessibilityValue(app.texts.number(groups[number].rows.count))
                children.append(title)
            }
            let view = visibleRect.insetBy(dx: 0, dy: 0.5)
            children += places.indices(in: view).filter { $0 < rows.count }.map { element($0, columns) }
        }
        if let renameField { children += NSAccessibility.unignoredChildren(from: renameField.accessibilityParts) }
        return children
    }

    private func screen(_ rect: NSRect) -> NSRect {
        guard let window else { return rect }
        return window.convertToScreen(convert(rect.intersection(visibleRect), to: nil))
    }

    private func spoken(_ entry: FolderEntry, _ facts: RowFacts) -> String? {
        let texts = app.texts
        // Icons have no parts, so there the folder of the file is said here.
        guard column == nil, !isIcons else { return isIcons ? folderWords(entry) : nil }
        switch app.lens.name {
        case .size:
            if facts.isCounting { return texts["item.counting"] }
            return (entry.kind == .folder ? tab.sizes[entry.id] : entry.size).map(texts.size)
        case .age: return facts.age
        case .git: return facts.git.map { texts[$0.textKey] }
        case nil: return nil
        }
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
        var key = (row.ghost == nil ? "row:" : "ghost:") + entry.id
        // An item with two tags stands twice.
        if newElements[key] != nil { key += ":\(index)" }
        let element = elements[key] ?? RowElement()
        newElements[key] = element
        let name = ItemName.visible(entry.name)
        element.setAccessibilityRole(.row)
        element.setAccessibilityEnabled(true)
        element.setAccessibilityParent(self)
        element.setAccessibilityFrame(screen(rect))
        let isLeaving = row.ghost?.state == .goes || row.ghost == nil && app.leaving.contains(app.realPath(entry, in: tab))
        let facts = row.ghost == nil && column == nil ? app.facts(entry, in: tab, largest: largest) : RowFacts()
        if let ghost = row.ghost {
            let state = texts[ghost.state.textKey]
            element.setAccessibilityIdentifier("\(side.rawValue):ghost:\(entry.name)")
            element.setAccessibilityLabel([texts["ghost.row.aria", ["name": name, "state": state]], planMarks.nonEmpty].compactMap { $0 }.joined(separator: ", "))
            element.setAccessibilityValue(state)
            element.press = { [weak self] in self?.showChoices(ghost, at: NSPoint(x: rect.midX, y: rect.maxY)) }
        } else {
            let place = column.map { "column:\($0 + 1):item" } ?? (isIcons ? "item" : "row")
            element.setAccessibilityIdentifier("\(side.rawValue):\(place):\(entry.name)")
            element.setAccessibilityLabel(name)
            element.setAccessibilityTitle(name)
            element.setAccessibilitySelected(tab.selection.contains(entry.id))
            // What the lens shows, or why the row looks as it does.
            element.setAccessibilityValue(isLeaving ? texts[leavingKey] : spoken(entry, facts))
            element.press = { [weak self] in
                guard let self else { return }
                #if WERF_TEST
                Probe.begin(.selected)
                #endif
                work()
                app.selectOnly(entry.id, in: tab)
                tab.handIndex = app.ghosts == nil ? index : nil
                app.look?.selectionChanged()
                #if WERF_TEST
                Probe.applied(.selected)
                #endif
            }
            element.menu = { [weak self] in
                guard let self, let menu = contextMenu(for: index) else { return }
                menu.open(at: NSPoint(x: rect.minX + 40, y: rect.maxY), in: self)
            }
        }
        let isRow = column == nil && !isIcons
        let frames = isRow ? columns.frames(in: rect) : [:]
        var parts = (isRow ? columns.shown : []).compactMap { column -> NSAccessibilityElement? in
            guard column != .name, let box = frames[column] else { return nil }
            let words = column == .changed ? facts.age ?? text(row, column, isLeaving, box.width) : text(row, column, isLeaving, box.width)
            let cell = part(column.rawValue, words, box, element)
            // Three dots say nothing to who listens.
            if let shown = column.part.flatMap(app.plugins.column), row.ghost == nil, app.cell(shown.part, entry, in: tab) == .waiting {
                cell.setAccessibilityLabel(texts["plug.cell.waiting.aria", ["name": shown.plugin]])
            }
            return cell
        }
        let markBox = NSRect(x: (frames[.name]?.maxX ?? 40) - 20, y: rect.minY, width: 18, height: rect.height)
        if row.ghost == nil, let mark = markText(entry) { parts.append(part("mark", mark, markBox, element)) }
        if isRow, row.ghost == nil, let folder = folderWords(entry) { parts.append(part("flat.folder", folder, markBox, element)) }
        if let git = facts.git, !columns.shown.contains(.git) { parts.append(part("git", texts[git.textKey], markBox, element)) }
        if entry.isOnlineOnly { parts.append(part("onlineOnly", texts["item.onlineOnly.aria"], markBox, element)) }
        if isKept(entry) { parts.append(part("kept", texts["item.kept.aria"], markBox, element)) }
        if !entry.tags.isEmpty {
            parts.append(part("tagMarks", texts["tags.mark.aria", ["tags": entry.tags.map(\.name).joined(separator: ", ")]], markBox, element))
        }
        if entry.isLocked { parts.append(part("item.locked", texts["item.locked.aria"], markBox, element)) }
        element.setAccessibilityChildren(parts)
        return element
    }
}

/// Where the items stand: one under the other, or as icons next to each other, with a title above each group.
struct ItemPlaces {
    enum Cell: Equatable {
        case row(CGFloat)
        case icon(CGFloat)
    }
    private(set) var count = 0
    private(set) var cell = Cell.row(26)
    private(set) var across = 1
    private(set) var height: CGFloat = 0
    private var width: CGFloat = 0
    private var size = NSSize(width: 1, height: 26)
    private var sections: [(rows: Range<Int>, top: CGFloat, start: CGFloat)] = []

    static var nameHeight: CGFloat { 2 * ceil(Theme.small.ascender - Theme.small.descender + Theme.small.leading) }
    var iconSide: CGFloat { if case .icon(let side) = cell { side } else { Theme.Size.icon } }

    init() {}

    init(count: Int, groups: [ItemGroup], width: CGFloat, cell: Cell) {
        self.count = count
        self.cell = cell
        self.width = width
        switch cell {
        case .row(let height): size = NSSize(width: max(width, 1), height: height)
        case .icon(let side):
            let least = max(side, Theme.Size.iconName) + 2 * Theme.Space.normal
            across = max(Int((width - Theme.Space.normal) / least), 1)
            // The room that is left goes between them.
            size = NSSize(
                width: max((width - Theme.Space.normal) / CGFloat(across), 1), height: side + Self.nameHeight + 4 * Theme.Space.small)
        }
        var y: CGFloat = 0
        for (rows, hasTitle) in groups.isEmpty ? [(0..<count, false)] : groups.map({ ($0.rows, !$0.title.isEmpty) }) {
            let start = y + (hasTitle ? Theme.Size.group : 0)
            sections.append((rows, y, start))
            y = start + CGFloat((rows.count + across - 1) / across) * size.height
        }
        height = y
    }

    /// The group at a height, with its title.
    func group(at y: CGFloat) -> Int? {
        var (low, high) = (0, sections.count)
        while low < high {
            let middle = (low + high) / 2
            if sections[middle].top <= y { low = middle + 1 } else { high = middle }
        }
        return low > 0 ? low - 1 : sections.isEmpty ? nil : 0
    }

    func title(_ number: Int) -> NSRect {
        sections.indices.contains(number) ? NSRect(x: 0, y: sections[number].top, width: width, height: sections[number].start - sections[number].top) : .zero
    }

    func rect(_ index: Int) -> NSRect {
        var (low, high) = (0, sections.count - 1)
        while low < high {
            let middle = (low + high) / 2
            if sections[middle].rows.upperBound <= index { low = middle + 1 } else { high = middle }
        }
        guard sections.indices.contains(low) else { return .zero }
        let section = sections[low]
        let place = index - section.rows.lowerBound
        let edge = across > 1 || cell != .row(size.height) ? Theme.Space.normal / 2 : 0
        return NSRect(
            x: edge + CGFloat(place % across) * size.width, y: section.start + CGFloat(place / across) * size.height, width: size.width,
            height: size.height)
    }

    func index(at point: NSPoint) -> Int? {
        guard point.y >= 0, let number = group(at: point.y), point.y >= sections[number].start else { return nil }
        let section = sections[number]
        let column = min(max(Int(point.x / size.width), 0), across - 1)
        let index = section.rows.lowerBound + Int((point.y - section.start) / size.height) * across + column
        return section.rows.contains(index) ? index : nil
    }

    /// The items that touch a rectangle. They stand in one range, also over several groups.
    func indices(in rect: NSRect) -> Range<Int> {
        // A list that is scrolled out of view shows nothing.
        guard count > 0, !rect.isEmpty, let first = group(at: rect.minY), let last = group(at: rect.maxY) else { return 0..<0 }
        let from = sections[first]
        let to = sections[last]
        let low = from.rows.lowerBound + max(Int((rect.minY - from.start) / size.height), 0) * across
        let high = rect.maxY < to.start ? to.rows.lowerBound : to.rows.lowerBound + (Int((rect.maxY - to.start) / size.height) + 1) * across
        let end = min(high, to.rows.upperBound)
        return min(low, end)..<end
    }
}

/// The title of a group, in small letters with the number behind it.
final class GroupTitle: NSView {
    private var group = ItemGroup(title: "", rows: 0..<0)
    private var texts: Texts?
    private var strength = 1.0
    override var isFlipped: Bool { true }

    func show(_ group: ItemGroup, _ texts: Texts, _ strength: Double) {
        guard self.group != group || self.strength != strength || self.texts?.locale != texts.locale else { return }
        (self.group, self.texts, self.strength) = (group, texts, strength)
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.window.setFill()
        bounds.fill()
        Ink.setStrength(strength)
        if let texts { Self.draw(group, texts, in: bounds) }
        Ink.setStrength(1)
        Theme.line.setFill()
        NSRect(x: 0, y: bounds.maxY - 1, width: bounds.width, height: 1).fill()
    }

    static func draw(_ group: ItemGroup, _ texts: Texts, in rect: NSRect) {
        let ink = Ink(font: Theme.smallBold, color: Theme.textDim, breaks: .byTruncatingTail)
        let box = rect.insetBy(dx: Theme.Space.edge, dy: 0)
        let width = min(ink.width(group.title), box.width)
        ink.draw(group.title, in: NSRect(x: box.minX, y: box.minY, width: width, height: box.height))
        let room = NSRect(x: box.minX + width + Theme.Space.normal, y: box.minY, width: max(box.width - width - Theme.Space.normal, 0), height: box.height)
        Ink(font: Theme.small, color: Theme.textDim).draw(texts.number(group.rows.count), in: room)
    }

    override func isAccessibilityElement() -> Bool { false }
}

/// The colours of the tags of an item, behind its name.
enum TagDots {
    static func width(_ count: Int) -> CGFloat { CGFloat(count) * (Theme.Size.tagDot - 1) + 1 }

    /// `point` is the left end, in the middle of the height.
    static func draw(_ tags: [FileTag], at point: NSPoint) {
        var x = point.x
        for tag in tags {
            let size = Theme.Size.tagDot - 2
            let dot = NSBezierPath(ovalIn: NSRect(x: x + 0.5, y: point.y - size / 2, width: size, height: size))
            Theme.tag(tag.color).set()
            tag.color == 0 ? dot.stroke() : dot.fill()
            x += Theme.Size.tagDot - 1
        }
    }
}

extension Ink {
    /// A name in at most two lines. In the second one the middle goes when it is longer.
    func twoLines(_ text: String, width: CGFloat) -> [String] {
        if self.width(text) <= width { return [text] }
        let setter = CTTypesetterCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
        var length = CTTypesetterSuggestLineBreak(setter, 0, width)
        // One long word breaks anywhere.
        if length == 0 || CGFloat(length) < CGFloat((text as NSString).length) / 6 { length = CTTypesetterSuggestClusterBreak(setter, 0, width) }
        guard length > 0, length < (text as NSString).length else { return [text] }
        let first = (text as NSString).substring(to: length).trimmingCharacters(in: .whitespaces)
        return [first, (text as NSString).substring(from: length)]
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

    /// What gives way to a long name, in this order. A date loses its time last. Sizes and git stay as they are.
    private static let squeezing: [Column] = [.source, .tags, .kind, .created, .added, .changed]
    private static func least(_ column: Column) -> CGFloat {
        switch column {
        case .changed, .added, .created: 100
        default: 70
        }
    }

    /// `name` is what the longest name of the list needs (US-65).
    init(_ chosen: [Column], width: CGFloat, name: CGFloat = 0) {
        func need(_ column: Column) -> CGFloat {
            switch column {
            case .name: Theme.Size.columnName
            case .size: Theme.Size.columnSize
            case .changed, .added, .created: Theme.Size.columnDate
            case .kind: Theme.Size.columnKind
            case .tags: Theme.Size.columnTags
            case .git: Theme.Size.columnGit
            case .source: Theme.Size.columnSource
            case .plugin: Theme.Size.columnDate
            }
        }
        shown = Column.fitting(chosen, in: width - 2 * Theme.Space.normal) { need($0) }
        let room = width - 2 * Theme.Space.normal
        let asked = Dictionary(uniqueKeysWithValues: shown.filter { $0 != .name }.map { ($0, Double(need($0))) })
        let lack = Double(name) - (Double(room) - asked.values.reduce(0, +))
        let given = Column.squeezed(asked, by: lack, order: Self.squeezing) { Double(Self.least($0)) }
        widths = given.mapValues { CGFloat($0).rounded() }
        widths[.name] = room - widths.values.reduce(0, +)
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
