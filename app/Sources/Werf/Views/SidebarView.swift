import AppKit
import WerfCore

/// Places that Finder and the Mac already know, and the Trash (SC3).
final class SidebarView: NSView {
    private let app: AppModel
    private let scroll = NSScrollView()
    private let list: SideList
    private let trash: TrashView
    private let boat: BoatView

    init(_ app: AppModel) {
        self.app = app
        list = SideList(app)
        trash = TrashView(app)
        boat = BoatView(app)
        super.init(frame: .zero)
        clipsToBounds = true
        scroll.documentView = list
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.setAccessibilityElement(false)
        addSubview(scroll)
        addSubview(boat)
        addSubview(trash)
        setAccessibilityIdentifier("sidebar")
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    override func layout() {
        super.layout()
        let height: CGFloat = 60
        boat.isLow = bounds.height < Theme.Size.lowWindow
        let deck = BoatView.height(isLow: boat.isLow)
        scroll.frame = NSRect(x: 0, y: 40, width: bounds.width, height: max(bounds.height - 40 - height - deck, 0))
        boat.frame = NSRect(x: 0, y: bounds.height - height - deck, width: bounds.width, height: deck)
        trash.frame = NSRect(x: 0, y: bounds.height - height, width: bounds.width, height: height)
        list.fit(scroll.contentSize)
    }

    /// The water with its waves, and a veil over it that keeps the text readable.
    override func draw(_ dirtyRect: NSRect) {
        if let picture = Theme.Sidebar.picture, picture.size.width > 0, picture.size.height > 0 {
            // As large as it takes to fill the sidebar.
            let scale = max(bounds.width / picture.size.width, bounds.height / picture.size.height)
            let part = NSSize(width: bounds.width / scale, height: bounds.height / scale)
            let from = NSRect(
                x: (picture.size.width - part.width) / 2, y: (picture.size.height - part.height) / 2, width: part.width, height: part.height)
            picture.draw(in: bounds, from: from, operation: .copy, fraction: 1, respectFlipped: true, hints: nil)
        } else {
            drawWater()
        }
        Theme.Sidebar.veil.setFill()
        bounds.fill(using: .sourceOver)
    }

    private func drawWater() {
        let water = NSGradient(colorsAndLocations: (Theme.Sidebar.top, 0), (Theme.Sidebar.middle, 0.6), (Theme.Sidebar.bottom, 1))
        water?.draw(in: bounds, angle: 90)
        guard let wave = Theme.Sidebar.wave else { return }
        wave.setStroke()
        for line in 0..<7 {
            let y = bounds.height * (0.45 + CGFloat(line) * 0.08)
            let path = NSBezierPath()
            path.move(to: NSPoint(x: 0, y: y))
            var x: CGFloat = 0
            while x < bounds.width {
                path.curve(
                    to: NSPoint(x: x + 40, y: y), controlPoint1: NSPoint(x: x + 13, y: y - 5),
                    controlPoint2: NSPoint(x: x + 27, y: y + 5))
                x += 40
            }
            path.lineWidth = 1
            path.stroke()
        }
    }

    override func menu(for event: NSEvent) -> NSMenu? { Menus.sections(app, nil) }

    func showContextMenu() { list.showContextMenu() }
    func showLaunchMenu() { boat.showLaunchMenu() }

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .group }
    override func accessibilityLabel() -> String? { app.texts["side.aria"] }
    override func accessibilityChildren() -> [Any]? { NSAccessibility.unignoredChildren(from: list.shownParts) + [boat, trash] }
    override func accessibilityPerformShowMenu() -> Bool {
        Menus.sections(app, nil).open(at: NSPoint(x: 20, y: 60), in: self)
        return true
    }
}

/// The sections with their lines.
private final class SideList: NSView, NSDraggingSource {
    private let app: AppModel
    private var titles: [(section: SideSection, press: SidePress)] = []
    private var pool = Pool<String, SidePress>()
    private var ejectPool = Pool<String, TextPress>()
    private var foldPool = Pool<String, FoldPress>()
    private var notePool = Pool<String, NSTextField>()
    private var againPool = Pool<String, TextPress>()
    private var fieldPool = Pool<String, SideField>()
    /// All titles and lines, as the arrows go through them.
    private var stops: [Press] = []
    private var lines: [SidePress] = []
    /// Opens a folded section when a drag stays on its title.
    private var unfolding: (section: SideSection, task: Task<Void, Never>)?
    private var ejects: [TextPress] = []
    private var notes: [NSTextField] = []
    private var order: [NSView] = []
    private var target: SidePress? { didSet { if target !== oldValue { needsDisplay = true } } }
    private var least = NSSize.zero

    init(_ app: AppModel) {
        self.app = app
        super.init(frame: .zero)
        clipsToBounds = true
        registerForDraggedTypes(DropReader.types + [DropReader.favorite, DropReader.workspace])
        follow { [weak self] in self?.update() }
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    var shownParts: [Any] { order.filter { !$0.isHidden } }

    private func update() {
        pool.start()
        ejectPool.start()
        notePool.start()
        foldPool.start()
        againPool.start()
        fieldPool.start()
        titles = []
        stops = []
        lines = []
        ejects = []
        notes = []
        order = []
        let hand = app.area == .sidebar && app.showsHand ? app.hand : nil
        let open = app.tab.folder
        _ = app.dropLine
        for section in app.sections {
            let title = pool.take(section.rawValue, in: self) { SidePress() }
            title.name = app.title(section)
            title.isTitle = true
            title.fold = dressTitle(title, section, isInHand: app.hasFold(section) && hand == stops.count)
            if app.hasFold(section) { stops.append(title.fold!) }
            title.role = .staticText
            title.setAccessibilityIdentifier("sidebar:\(section.rawValue)")
            title.onMenu = { [app] _ in Menus.sections(app, section) }
            titles.append((section, title))
            order.append(title)
            if app.isFolded(section) { continue }
            func addNote() {
                guard let note = app.note(section) else { return }
                let label = notePool.take(section.rawValue, in: self) { NSTextField(wrappingLabelWithString: "") }
                label.stringValue = app.texts[note]
                label.font = Theme.small
                label.textColor = Theme.Sidebar.textDim
                label.isSelectable = false
                label.setAccessibilityIdentifier(note.key)
                notes.append(label)
                order.append(label)
            }
            let all = app.lines(section)
            // Under the title, and of a plugin under its field.
            if all.first?.extra == nil { addNote() }
            for (index, line) in all.enumerated() {
                if let extra = line.extra, let part = section.part {
                    let isInHand = hand == stops.count
                    let control = extra == .again ? again(title, line, part, isInHand) : field(line, part, isInHand)
                    stops.append(control)
                    if extra == .field { order.append(control) }
                    if index + 1 == all.count || all[index + 1].extra == nil { addNote() }
                    continue
                }
                let button = pool.take(line.id, in: self) { SidePress() }
                button.line = line
                button.name = ItemName.visible(line.title)
                button.isChosen = line.folder == open && !line.isDocument
                button.isInHand = hand == stops.count
                button.stateText = button.isChosen ? app.texts["state.on"] : line.suffix
                button.toolTip = line.suffix == nil ? nil : app.texts["side.driveUnavailable.help", ["drive": line.title]]
                button.session = nil
                button.onDouble = nil
                button.fold = nil
                if let session = line.session { dress(button, session) }
                button.onDrag = nil
                button.eject = nil
                button.needsDisplay = true
                button.setAccessibilityIdentifier(line.id)
                button.onPress = { [app] in app.open(line) }
                button.onMenu = { [app] _ in Menus.line(app, line) }
                if let workspace = line.workspace { dress(button, line, workspace) }
                if line.isFinished { addFold(button, line, isFolded: !app.showsFinished) { [app] in app.foldFinished($0) } }
                if line.favorite?.isOwn == true || line.workspace != nil { button.onDrag = { [weak self] in self?.startDrag(line, $0) } }
                lines.append(button)
                stops.append(button)
                order.append(button)
                if let disk = line.disk, disk.canEject {
                    let eject = ejectPool.take(line.id, in: self) { TextPress() }
                    eject.icon = .eject
                    eject.iconColor = Theme.Sidebar.text
                    eject.name = app.texts["side.eject.aria", ["disk": disk.name]]
                    eject.setAccessibilityIdentifier("\(line.id):eject")
                    eject.onPress = { [app] in app.eject(disk) }
                    button.eject = eject
                    ejects.append(eject)
                    order.append(eject)
                }
            }
        }
        pool.finish()
        ejectPool.finish()
        notePool.finish()
        foldPool.finish()
        againPool.finish()
        fieldPool.finish()
        // An eject button stands on its line.
        for eject in ejects { addSubview(eject) }
        fit(least)
        needsDisplay = true
    }

    /// "Ask Again" at the right of the title of a plugin's section. It shows itself when the pointer is on the
    /// title or the keyboard is there (10.5).
    private func again(_ title: SidePress, _ line: SideLine, _ part: PluginPart, _ isInHand: Bool) -> TextPress {
        let button = againPool.take(line.id, in: title) { TextPress() }
        button.name = line.title
        button.ink = Ink(font: Theme.small, color: Theme.Sidebar.text, alignment: .right)
        button.isInHand = isInHand
        button.setAccessibilityIdentifier(line.id)
        button.onPress = { [app] in app.askSource(part) }
        button.onMenu = title.onMenu
        title.fold?.again = button
        title.fold?.showAgain()
        button.needsDisplay = true
        return button
    }

    private func field(_ line: SideLine, _ part: PluginPart, _ isInHand: Bool) -> SideField {
        let plugin = app.plugins.sources.first { $0.part == part }?.plugin ?? ""
        let field = fieldPool.take(line.id, in: self) { SideField(app, part) }
        field.show(
            app.plugins.source(part).text, hint: line.title, name: app.texts["plug.source.field.aria", ["label": line.title, "name": plugin]],
            id: line.id)
        if isInHand, !field.isInHand || app.plugins.wantsField == part { field.takeKeyboard() }
        if app.plugins.wantsField == part { Task { [app] in app.plugins.wantsField = nil } }
        field.isInHand = isInHand
        return field
    }

    /// The title of a section. A click folds it or opens it again (US-28).
    private func dressTitle(_ title: SidePress, _ section: SideSection, isInHand: Bool) -> FoldPress {
        let texts = app.texts
        let isFolded = app.isFolded(section)
        let fold = foldPool.take(section.rawValue, in: title) { FoldPress() }
        let waiting = section == .sessions && isFolded ? app.claude.book.waiting : 0
        fold.isFolded = isFolded
        fold.text = title.name
        fold.name = texts[isFolded ? "side.fold.aria" : "side.unfold.aria", ["section": title.name]]
        fold.waiting = waiting == 0 ? nil : texts[texts.key("side.waiting", waiting), ["n": texts.number(waiting)]]
        fold.stateText = fold.waiting
        fold.isInHand = isInHand
        fold.setAccessibilityIdentifier("sidebar:\(section.rawValue):title")
        fold.onPress = { [app] in app.fold(section, !app.isFolded(section)) }
        fold.onMenu = title.onMenu
        if section == .workspaces {
            let plus = fold.plus ?? TextPress()
            plus.icon = .add
            plus.iconColor = Theme.Sidebar.text
            plus.name = texts["side.newWorkspace.aria"]
            plus.toolTip = plus.name
            plus.isPressEnabled = app.obstacle(.saveWorkspace) == nil
            plus.setAccessibilityIdentifier("side.newWorkspace.aria")
            plus.onPress = { [app] in app.saveWorkspace() }
            if fold.plus == nil { title.addSubview(plus) }
            fold.plus = plus
        }
        fold.needsDisplay = true
        return fold
    }

    /// A workspace with its arrow, or an item that is pinned in it (US-34).
    private func dress(_ button: SidePress, _ line: SideLine, _ workspace: Workspace) {
        guard let pin = line.pin else {
            return addFold(button, line, isFolded: !app.window.unfolded.contains(workspace.id)) { [app] in app.fold(workspace, $0) }
        }
        button.stateText = [line.isMissing ? app.texts["ws.missing"] : nil, pin.note.nonEmpty].compactMap { $0 }.joined(separator: ", ").nonEmpty
        button.toolTip = ItemName.visible(pin.tab?.folder.absolute ?? pin.target.text)
        button.missingText = app.texts["ws.missing"]
        if case .item = pin.target, !line.isMissing { button.onDouble = { [app] in app.openPins([pin], of: workspace) } }
    }

    /// The small arrow of a line that has others under it.
    private func addFold(_ button: SidePress, _ line: SideLine, isFolded: Bool, _ act: @escaping (Bool) -> Void) {
        let fold = foldPool.take(line.id, in: button) { FoldPress() }
        fold.isFolded = isFolded
        fold.isSmall = true
        fold.name = app.texts[isFolded ? "side.fold.aria" : "side.unfold.aria", ["section": button.name]]
        fold.setAccessibilityIdentifier("\(line.id):fold")
        fold.onPress = { act(!isFolded) }
        fold.onMenu = button.onMenu
        fold.needsDisplay = true
        button.fold = fold
    }

    /// A session: its name, its folder when that differs, and what it does.
    private func dress(_ button: SidePress, _ session: Session) {
        let texts = app.texts
        let state = texts["sess.\(session.state.rawValue)"]
        let folder = session.folder.map(app.name) ?? ""
        button.isChosen = false
        button.session = (state, session.state, folder == button.name ? "" : folder)
        button.name = texts["sess.row.aria", ["session": session.title, "state": state, "folder": folder, "app": session.app ?? "?"]]
        button.stateText = state
        button.toolTip = [session.folder.map { ItemName.visible($0.absolute) }, session.app].compactMap { $0 }.joined(separator: "\n")
    }

    func fit(_ size: NSSize) {
        least = size
        guard size.width > 0 else { return }
        var y: CGFloat = 4
        for view in order {
            if ejects.contains(where: { $0 === view }) { continue }
            if let label = view as? NSTextField {
                let height = label.sizeThatFits(NSSize(width: size.width - 28, height: 200)).height
                label.frame = NSRect(x: 14, y: y, width: size.width - 28, height: height)
                y += height + 4
                continue
            }
            if let field = view as? SideField {
                field.frame = NSRect(x: 14, y: y + 2, width: size.width - 28, height: Theme.Size.sidebarRow - 4)
                y += Theme.Size.sidebarRow
                continue
            }
            guard let press = view as? SidePress else { continue }
            if press.isTitle { y += 8 }
            let hasNote = press.line?.pin?.note.isEmpty == false
            let height = press.isTitle ? 20 : Theme.Size.sidebarRow + (hasNote ? Theme.Size.sidebarNote : 0)
            press.frame = NSRect(x: 6, y: y, width: size.width - 12, height: height)
            if let fold = press.fold {
                fold.frame = press.isTitle ? press.bounds : NSRect(x: 0, y: 0, width: press.line?.isFinished == true ? 30 : 16, height: height)
                fold.plus?.frame = NSRect(x: press.bounds.maxX - 26, y: 0, width: 22, height: height)
                if let again = fold.again {
                    let width = min(again.fittingWidth, press.bounds.width / 2)
                    again.frame = NSRect(x: press.bounds.maxX - width, y: 0, width: width, height: height)
                }
            }
            press.eject?.frame = NSRect(x: size.width - 34, y: y + 3, width: 22, height: height - 6)
            y += height
        }
        setFrameSize(NSSize(width: size.width, height: max(y + 8, size.height)))
    }

    override func menu(for event: NSEvent) -> NSMenu? { Menus.sections(app, nil) }

    func showContextMenu() {
        let all = app.sideStops
        guard stops.indices.contains(app.hand), all.indices.contains(app.hand), let menu = Menus.line(app, all[app.hand]) else { return }
        let stop = stops[app.hand]
        menu.open(at: convert(NSPoint(x: 14, y: stop.bounds.maxY), from: stop), in: self)
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.accent.setFill()
        if let y = dropLineY {
            NSRect(x: 12, y: y - 1, width: bounds.width - 24, height: 2).fill()
            NSBezierPath(ovalIn: NSRect(x: 9, y: y - 3, width: 6, height: 6)).fill()
        }
        if let target {
            Theme.accent.setStroke()
            let path = NSBezierPath(roundedRect: target.frame.insetBy(dx: 1, dy: 1), xRadius: Theme.Radius.row, yRadius: Theme.Radius.row)
            path.lineWidth = Theme.Outline.focus
            path.setLineDash([4, 3], count: 2, phase: 0)
            path.stroke()
        }
    }

    private var dropLineY: CGFloat? {
        switch app.dropLine {
        case .favorites(let index): lineY(index)
        case .workspaces(let index): edge(index, of: workspaceLines)
        case .pins(let id, let index): edge(index, of: pinLines(id))
        case .places, nil: nil
        }
    }

    private func edge(_ index: Int, of all: [SidePress]) -> CGFloat? {
        all.indices.contains(index) ? all[index].frame.minY : all.last?.frame.maxY
    }

    private var workspaceLines: [SidePress] { lines.filter { $0.line?.workspace != nil && $0.line?.pin == nil } }
    private func pinLines(_ id: String) -> [SidePress] { lines.filter { $0.line?.workspace?.id == id && $0.line?.pin != nil } }
    private var favorites: [SidePress] { lines.filter { $0.line?.section == .favorites } }

    private func lineY(_ index: Int) -> CGFloat {
        let all = favorites
        if all.indices.contains(index) { return all[index].frame.minY }
        return all.last?.frame.maxY ?? titles.first { $0.0 == .favorites }?.1.frame.maxY ?? 0
    }

    // MARK: Drag and drop

    private func startDrag(_ line: SideLine, _ event: NSEvent) {
        guard let press = lines.first(where: { $0.line?.id == line.id }) else { return }
        let writer = NSPasteboardItem()
        if let workspace = line.workspace {
            writer.setString(([workspace.id] + (line.pin.map { [$0.id] } ?? [])).joined(separator: "\n"), forType: DropReader.workspace)
        } else if let favorite = line.favorite {
            writer.setString(favorite.id, forType: DropReader.favorite)
        }
        let item = NSDraggingItem(pasteboardWriter: writer)
        item.setDraggingFrame(press.frame, contents: press.picture)
        beginDraggingSession(with: [item], event: event, source: self)
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .withinApplication ? .move : []
    }

    private enum Spot { case on(SidePress), gap(Int), title(SideSection), order(DropLine), none }

    /// The workspace that is dragged, and the item when it is one.
    private func dragged(_ drag: any NSDraggingInfo) -> (workspace: String, pin: String?)? {
        guard let parts = drag.draggingPasteboard.string(forType: DropReader.workspace)?.split(separator: "\n").map(String.init), let id = parts.first
        else { return nil }
        return (id, parts.count > 1 ? parts[1] : nil)
    }

    private func spot(_ drag: any NSDraggingInfo) -> Spot {
        let point = convert(drag.draggingLocation, from: nil)
        if let dragged = dragged(drag) {
            let all = dragged.pin == nil ? workspaceLines : pinLines(dragged.workspace)
            guard let first = all.first, let last = all.last, first.frame.minY <= point.y, point.y <= last.frame.maxY + Theme.Size.sidebarRow / 2
            else { return .none }
            let index = all.firstIndex { point.y < $0.frame.midY } ?? all.count
            return .order(dragged.pin == nil ? .workspaces(index) : .pins(dragged.workspace, index))
        }
        let isFavorite = drag.draggingPasteboard.types?.contains(DropReader.favorite) == true
        if let title = titles.first(where: { $0.press.frame.contains(point) }) {
            if app.isFolded(title.section) { return .title(title.section) }
            return title.section == .favorites ? .gap(0) : .none
        }
        for (index, press) in favorites.enumerated() where press.frame.minY <= point.y && point.y < press.frame.maxY {
            let part = (point.y - press.frame.minY) / press.frame.height
            if isFavorite { return .gap(part < 0.5 ? index : index + 1) }
            return part < 0.3 ? .gap(index) : part > 0.7 ? .gap(index + 1) : .on(press)
        }
        if isFavorite { return .none }
        if let press = lines.first(where: { $0.frame.contains(point) }) {
            if let session = press.line?.session { return session.ended == nil && DropReader.hasFiles(drag) ? .on(press) : .none }
            if press.line?.workspace != nil { return DropReader.hasFiles(drag) ? .on(press) : .none }
            return press.line?.isDocument == true || press.line?.suffix != nil || press.line?.folder == nil ? .none : .on(press)
        }
        // The space below the whole list belongs to the favorites too.
        let end = order.map(\.frame.maxY).max() ?? 0
        return point.y > end && app.sections.contains(.favorites) ? .gap(favorites.count) : .none
    }

    override func draggingEntered(_ drag: any NSDraggingInfo) -> NSDragOperation { draggingUpdated(drag) }

    override func draggingUpdated(_ drag: any NSDraggingInfo) -> NSDragOperation {
        let spot = spot(drag)
        if case .title(let section) = spot { waitToUnfold(section) } else { stopWaiting() }
        switch spot {
        case .none:
            clear()
            return []
        case .title(let section):
            target = titles.first { $0.section == section }?.press
            if app.dropLine != nil { app.dropLine = nil }
            return section == .favorites ? DropReader.link(drag) : []
        case .order(let line):
            target = nil
            if app.dropLine != line { app.dropLine = line }
            return .move
        case .on(let press):
            target = press
            if app.dropLine != nil { app.dropLine = nil }
            if press.line?.session != nil || press.line?.workspace != nil { return DropReader.link(drag) }
            return DropReader.operation(drag, onto: press.line!.folder!, app)
        case .gap(let index):
            target = nil
            if app.dropLine != .favorites(index) { app.dropLine = .favorites(index) }
            return [.move, .copy, .generic, .link].first(where: drag.draggingSourceOperationMask.contains) ?? []
        }
    }

    override func draggingExited(_ drag: (any NSDraggingInfo)?) { clear() }
    override func draggingEnded(_ drag: any NSDraggingInfo) { clear() }
    /// A second on a folded title opens the section, for the drag to go on.
    private func waitToUnfold(_ section: SideSection) {
        guard unfolding?.section != section else { return }
        stopWaiting()
        unfolding = (section, Task { [weak self] in
            guard (try? await Task.sleep(for: .seconds(1))) != nil, let self else { return }
            clear()
            app.fold(section, false)
        })
    }

    private func stopWaiting() {
        unfolding?.task.cancel()
        unfolding = nil
    }

    private func clear() {
        stopWaiting()
        target = nil
        if app.dropLine != nil { app.dropLine = nil }
    }

    override func performDragOperation(_ drag: any NSDraggingInfo) -> Bool {
        let spot = spot(drag)
        let dragged = dragged(drag)
        clear()
        app.isDropInside = true
        let target: DropTarget
        switch spot {
        case .none: return false
        case .order(let line):
            guard let dragged else { return false }
            switch line {
            case .workspaces(let index): app.moveWorkspace(dragged.workspace, before: index)
            case .pins(let id, let index):
                guard let pin = dragged.pin, let workspace = app.workspaces.first(where: { $0.id == id }) else { return false }
                app.movePin(pin, of: workspace, before: index)
            default: return false
            }
            return true
        case .title(let section):
            guard section == .favorites else { return false }
            app.fold(section, false)
            if let id = drag.draggingPasteboard.string(forType: DropReader.favorite) {
                app.moveFavorite(id, before: 0)
                return true
            }
            target = .line(.favorites(app.favorites.count))
        case .gap(let index):
            if let id = drag.draggingPasteboard.string(forType: DropReader.favorite) {
                app.moveFavorite(id, before: index)
                return true
            }
            target = .line(.favorites(index))
        case .on(let press):
            if let session = press.line?.session {
                app.drop(DropReader.payload(drag).files, on: session)
                return true
            }
            if let workspace = press.line?.workspace {
                app.drop(DropReader.payload(drag), on: workspace)
                return true
            }
            guard let folder = press.line?.folder else { return false }
            target = .folder(folder)
        }
        let payload = DropReader.payload(drag)
        let key = DropReader.key
        guard !payload.isEmpty else { return false }
        Task { [app] in await app.receive(payload, onto: target, key: key) }
        return true
    }
}

/// A title or a line of the sidebar.
final class SidePress: Press {
    var line: SideLine?
    var isTitle = false
    var isChosen = false
    var missingText: String?
    var session: (text: String, state: SessionState, folder: String)?
    weak var eject: TextPress?
    /// The arrow of a workspace, or the whole title of a section.
    weak var fold: FoldPress?
    var onDouble: (() -> Void)?

    override func mouseUp(with event: NSEvent) {
        if event.clickCount == 2, let onDouble { return onDouble() }
        super.mouseUp(with: event)
    }

    override func accessibilityChildren() -> [Any]? { [fold, fold?.plus, fold?.again].compactMap { $0 } }

    override func draw(_ dirtyRect: NSRect) {
        // The part that folds draws the title.
        if isTitle { return }
        guard let line else { return }
        if isChosen || isUnderPointer {
            (isChosen ? Theme.Sidebar.chosen : Theme.Sidebar.hover).setFill()
            NSBezierPath(roundedRect: bounds, xRadius: Theme.Radius.row, yRadius: Theme.Radius.row).fill()
        }
        if let session { return draw(session, line.title) }
        if let pin = line.pin { return draw(pin, line) }
        // Its arrow stands where the sessions have their dot.
        if line.isFinished {
            Ink(font: Theme.body, color: Theme.Sidebar.textDim).draw(name, in: NSRect(x: 30, y: 0, width: bounds.width - 36, height: bounds.height))
            return drawHand()
        }
        let isOff = line.suffix != nil
        let color = isOff ? Theme.Sidebar.textDim : Theme.Sidebar.text
        // A workspace has room for its arrow.
        let step = line.workspace == nil ? 0 : Theme.Space.normal
        if let tag = line.tag {
            TagDots.draw([tag], at: NSPoint(x: 16 - Theme.Size.tagDot / 2, y: bounds.midY))
        } else if line.isDocument {
            let entry = FolderEntry(name: line.title, kind: .file)
            Icons.shared.icon(for: entry, at: .root).draw(
                in: NSRect(x: 8, y: bounds.midY - 8, width: 16, height: 16), from: .zero, operation: .sourceOver, fraction: 1,
                respectFlipped: true, hints: nil)
        } else if let image = line.icon.image(13, line.icon == .folder ? Theme.Sidebar.folder : color) {
            image.draw(
                in: NSRect(x: 16 + step - image.size.width / 2, y: bounds.midY - image.size.height / 2, width: image.size.width, height: image.size.height),
                from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        }
        var box = bounds.insetBy(dx: 0, dy: 0)
        box.origin.x += 30 + step
        box.size.width -= 34 + step + (eject == nil ? 0 : 26)
        if let suffix = line.suffix {
            let ink = Ink(font: Theme.small, color: Theme.Sidebar.textDim, alignment: .right)
            let width = ink.width(suffix)
            ink.draw(suffix, in: NSRect(x: box.maxX - width, y: 0, width: width, height: bounds.height))
            box.size.width -= width + 6
        }
        Ink(font: Theme.body, color: color).draw(name, in: box)
        drawHand()
    }

    /// A pinned item: its own icon, its name, and its note small under it. One that is gone is struck through.
    private func draw(_ pin: PinnedItem, _ line: SideLine) {
        let row = Theme.Size.sidebarRow
        let x = 2 * Theme.Space.edge
        let place = NSRect(x: x, y: (row - Theme.Size.icon) / 2, width: Theme.Size.icon, height: Theme.Size.icon)
        if case .item(let path) = pin.target, !line.isMissing {
            let entry = FolderEntry(name: path.name, kind: .file)
            Icons.shared.icon(for: entry, at: path.parent).draw(
                in: place, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        } else if let image = line.icon.image(13, line.isMissing ? Theme.Sidebar.textDim : Theme.Sidebar.text) {
            image.draw(
                in: NSRect(
                    x: place.midX - image.size.width / 2, y: place.midY - image.size.height / 2, width: image.size.width, height: image.size.height),
                from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        }
        var box = NSRect(x: place.maxX + Theme.Space.normal, y: 0, width: 0, height: row)
        box.size.width = max(bounds.width - box.minX - Theme.Space.normal, 0)
        if let word = line.isMissing ? missingText : nil {
            let ink = Ink(font: Theme.small, color: Theme.Sidebar.textDim, alignment: .right)
            let width = ink.width(word)
            ink.draw(word, in: NSRect(x: box.maxX - width, y: 0, width: width, height: row))
            box.size.width -= width + Theme.Space.normal
        }
        var ink = Ink(font: Theme.body, color: line.isMissing ? Theme.Sidebar.textDim : Theme.Sidebar.text)
        ink.isStruck = line.isMissing
        ink.draw(name, in: box)
        if !pin.note.isEmpty {
            Ink(font: Theme.small, color: Theme.Sidebar.textDim, breaks: .byTruncatingTail)
                .draw(pin.note, in: NSRect(x: box.minX, y: row - Theme.Space.small, width: bounds.width - box.minX - Theme.Space.normal, height: Theme.Size.sidebarNote))
        }
        drawHand()
    }

    /// Who needs the user has a yellow label; the other states are plain words.
    private func draw(_ session: (text: String, state: SessionState, folder: String), _ title: String) {
        let asks = session.state == .asks
        (asks ? Theme.accent : session.state == .working ? Theme.Sidebar.folder : Theme.Sidebar.textDim).setFill()
        NSBezierPath(ovalIn: NSRect(x: 13, y: bounds.midY - 3.5, width: 7, height: 7)).fill()
        var label = Ink(font: Theme.small, color: asks ? Theme.onAccent : Theme.Sidebar.text, alignment: .center)
        let width = label.width(session.text) + (asks ? 14 : 2)
        let place = NSRect(x: bounds.width - width - 6, y: bounds.midY - 9, width: width, height: 18)
        if asks {
            Theme.accent.setFill()
            NSBezierPath(roundedRect: place, xRadius: place.height / 2, yRadius: place.height / 2).fill()
        }
        label.breaks = .byClipping
        label.draw(session.text, in: place)
        let room = max(place.minX - 36, 0)
        let ink = Ink(font: Theme.body, color: Theme.Sidebar.text)
        let name = min(ink.width(ItemName.visible(title)), room)
        ink.draw(ItemName.visible(title), in: NSRect(x: 30, y: 0, width: name, height: bounds.height))
        if !session.folder.isEmpty, room - name > 30 {
            Ink(font: Theme.small, color: Theme.Sidebar.textDim)
                .draw(session.folder, in: NSRect(x: 36 + name, y: 0, width: room - name - 6, height: bounds.height))
        }
        drawHand()
    }
}

/// What folds: the title of a section over its whole width, or the small arrow of a workspace.
final class FoldPress: Press {
    var isFolded = false
    var isSmall = false
    var text = ""
    /// How many sessions wait for the user, while they are folded.
    var waiting: String?
    weak var plus: TextPress?
    /// Of a section of a plugin: asks it again.
    weak var again: TextPress?

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        showAgain()
    }
    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        showAgain()
    }
    func showAgain() { if let again { again.alphaValue = isUnderPointer || isInHand || again.isInHand ? 1 : 0 } }

    override func draw(_ dirtyRect: NSRect) {
        let color = isUnderPointer ? Theme.Sidebar.text : Theme.Sidebar.textDim
        let icon = isFolded ? Theme.Icon.forward : .unfolded
        if isSmall {
            if let image = icon.image(9, color) { put(image, NSPoint(x: bounds.midX - 1, y: bounds.midY)) }
            return
        }
        let ink = Ink(font: Theme.smallBold, color: color)
        let width = ink.width(text)
        ink.draw(text, in: NSRect(x: 8, y: 0, width: bounds.width - 16, height: bounds.height))
        if let image = icon.image(9, color) { put(image, NSPoint(x: 8 + width + 10, y: bounds.midY)) }
        if let waiting {
            var label = Ink(font: Theme.small, color: Theme.onAccent, alignment: .center)
            label.breaks = .byClipping
            let place = NSRect(x: bounds.maxX - label.width(waiting) - 20, y: 1, width: label.width(waiting) + 14, height: bounds.height - 2)
            Theme.accent.setFill()
            NSBezierPath(roundedRect: place, xRadius: place.height / 2, yRadius: place.height / 2).fill()
            label.draw(waiting, in: place)
        }
        drawHand()
    }

    private func put(_ image: NSImage, _ middle: NSPoint) {
        image.draw(
            in: NSRect(x: middle.x - image.size.width / 2, y: middle.y - image.size.height / 2, width: image.size.width, height: image.size.height),
            from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
}

/// The field in the section of a plugin that asks for a text. Enter asks the plugin (NAVIGATION 8).
final class SideField: Press, NSTextFieldDelegate {
    private let app: AppModel
    private let part: PluginPart
    private let field = NSTextField()

    init(_ app: AppModel, _ part: PluginPart) {
        (self.app, self.part) = (app, part)
        super.init(frame: .zero)
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.delegate = self
        addSubview(field)
        onPress = { [weak self] in self?.takeKeyboard() }
    }

    required init?(coder: NSCoder) { nil }

    func show(_ text: String, hint: String, name: String, id: String) {
        if field.stringValue != text { field.stringValue = text }
        field.font = Theme.body
        field.textColor = Theme.text
        field.placeholderAttributedString = NSAttributedString(string: hint, attributes: [.font: Theme.body, .foregroundColor: Theme.textDim])
        field.setAccessibilityIdentifier(id)
        field.setAccessibilityLabel(name)
        needsDisplay = true
    }

    func takeKeyboard() {
        Task { [weak self] in
            guard let self, let window, field.currentEditor() == nil else { return }
            window.makeFirstResponder(field)
        }
    }

    override func layout() {
        super.layout()
        let height = field.intrinsicContentSize.height
        field.frame = NSRect(x: Theme.Space.small, y: (bounds.height - height) / 2, width: bounds.width - 2 * Theme.Space.small, height: height)
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.control.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: Theme.Radius.row, yRadius: Theme.Radius.row).fill()
        drawHand()
    }

    func controlTextDidBeginEditing(_ notification: Notification) { hold() }

    func controlTextDidChange(_ notification: Notification) {
        hold()
        app.plugins.sections[part, default: PluginSource()].text = field.stringValue
    }

    /// The keyboard is in the sidebar while a text is typed here.
    private func hold() {
        app.closeBarForClick()
        guard let index = app.sideStops.firstIndex(where: { $0.section == .plugin(part) && $0.extra == .field }) else { return }
        if app.area != .sidebar { app.area = .sidebar }
        if app.hand != index { app.hand = index }
        if !app.showsHand { app.showsHand = true }
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.insertNewline(_:)):
            app.plugins.sections[part, default: PluginSource()].text = field.stringValue
            app.askSource(part)
        case #selector(NSResponder.cancelOperation(_:)):
            if field.stringValue.isEmpty {
                hold()
                window?.makeFirstResponder(nil)
            } else {
                field.stringValue = ""
                app.plugins.sections[part, default: PluginSource()].text = ""
            }
        case #selector(NSResponder.insertTab(_:)), #selector(NSResponder.insertBacktab(_:)):
            hold()
            window?.makeFirstResponder(nil)
            app.leaveField(selector == #selector(NSResponder.insertTab(_:)) ? 1 : -1)
        default: return false
        }
        return true
    }

    // The field itself is what VoiceOver reads.
    override func isAccessibilityElement() -> Bool { false }
    override func accessibilityChildren() -> [Any]? { [field] }
}

/// The Trash at the bottom: a barrel, how much is in it, and "Empty" (D19).
private final class TrashView: Press {
    private let app: AppModel
    private let empty = TextPress()
    private let closed = Theme.picture("trash-barrel-closed")
    private let open = Theme.picture("trash-barrel-open")
    private var isTarget = false { didSet { needsDisplay = true } }

    init(_ app: AppModel) {
        self.app = app
        super.init(frame: .zero)
        clipsToBounds = true
        registerForDraggedTypes(DropReader.types)
        setAccessibilityIdentifier("sidebar:trash")
        onPress = { app.go(to: .trashList) }
        empty.radius = 12
        empty.setAccessibilityIdentifier("trash.emptyButton")
        empty.onPress = { app.askToEmptyTrash() }
        addSubview(empty)
        follow { [weak self] in self?.update() }
    }

    required init?(coder: NSCoder) { nil }

    private var state: Message {
        switch app.trash.reading {
        case .counting: return Message("trash.counting")
        case .unreadable: return Message("trash.unreadable")
        case .known:
            let count = app.trash.entries.count
            if count == 0 { return Message("trash.empty") }
            return Message(app.texts.key("trash.size", count), ["n": app.texts.number(count), "size": app.texts.size(app.trash.size)])
        }
    }

    private func update() {
        name = app.texts["trash.name"]
        stateText = app.texts[state]
        empty.back = Theme.Sidebar.hover
        empty.hoverBack = Theme.Sidebar.chosen
        empty.ink = Ink(font: Theme.small, color: Theme.Sidebar.text, alignment: .center)
        empty.text = app.texts["trash.emptyButton"]
        empty.name = app.texts["trash.emptyButton.aria"]
        empty.isPressEnabled = app.trash.canEmpty
        empty.toolTip = app.trash.canEmpty ? nil : app.texts[state]
        isInHand = app.area == .trash && app.showsHand
        needsDisplay = true
        needsLayout = true
    }

    override func layout() {
        super.layout()
        let width = empty.fittingWidth + 8
        empty.frame = NSRect(x: bounds.width - width - 10, y: bounds.midY - 12, width: width, height: 24)
    }

    override func draw(_ dirtyRect: NSRect) {
        if app.tab.isTrash || isUnderPointer {
            (app.tab.isTrash ? Theme.Sidebar.chosen : Theme.Sidebar.hover).setFill()
            NSBezierPath(roundedRect: bounds.insetBy(dx: 4, dy: 4), xRadius: Theme.Radius.row, yRadius: Theme.Radius.row).fill()
        }
        if let picture = app.trash.isEmpty ? closed : open {
            let height = Theme.Size.trash
            picture.draw(
                in: NSRect(x: 10, y: bounds.midY - height / 2, width: height * picture.size.width / picture.size.height, height: height),
                from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        }
        let box = NSRect(x: 52, y: 10, width: max(empty.frame.minX - 56, 0), height: 20)
        Ink(font: Theme.bodyMedium, color: Theme.Sidebar.text).draw(name, in: box)
        let dim = Ink(font: Theme.small, color: isUnderPointer || app.tab.isTrash ? Theme.Sidebar.text : Theme.Sidebar.textDim, breaks: .byTruncatingTail)
        dim.draw(stateText ?? "", in: box.offsetBy(dx: 0, dy: 20))
        if isTarget {
            Theme.accent.setStroke()
            let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 4, dy: 4), xRadius: Theme.Radius.row, yRadius: Theme.Radius.row)
            path.lineWidth = Theme.Outline.focus
            path.setLineDash([4, 3], count: 2, phase: 0)
            path.stroke()
        }
        drawHand()
    }

    private let sizeElement = NSAccessibilityElement()

    override func accessibilityChildren() -> [Any]? {
        let size = sizeElement
        size.setAccessibilityRole(.staticText)
        size.setAccessibilityEnabled(true)
        size.setAccessibilityIdentifier(state.key)
        size.setAccessibilityLabel(stateText)
        size.setAccessibilityValue(stateText)
        size.setAccessibilityParent(self)
        size.setAccessibilityFrame(window?.convertToScreen(convert(NSRect(x: 52, y: 30, width: 120, height: 20), to: nil)) ?? .zero)
        return [size, empty]
    }

    override func draggingEntered(_ drag: any NSDraggingInfo) -> NSDragOperation {
        isTarget = true
        return DropReader.operation(drag, onto: .trashList, app)
    }
    override func draggingExited(_ drag: (any NSDraggingInfo)?) { isTarget = false }
    override func draggingEnded(_ drag: any NSDraggingInfo) { isTarget = false }
    override func performDragOperation(_ drag: any NSDraggingInfo) -> Bool {
        app.isDropInside = true
        let payload = DropReader.payload(drag)
        Task { [app] in await app.receive(payload, onto: .folder(.trashList)) }
        return !payload.isEmpty
    }
}
