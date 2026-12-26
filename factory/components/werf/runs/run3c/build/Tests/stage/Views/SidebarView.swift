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
        let water = NSGradient(colorsAndLocations: (Theme.Sidebar.top, 0), (Theme.Sidebar.middle, 0.6), (Theme.Sidebar.bottom, 1))
        water?.draw(in: bounds, angle: 90)
        Theme.Sidebar.wave.setStroke()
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
        Theme.Sidebar.veil.setFill()
        bounds.fill(using: .sourceOver)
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
    private var titles: [(SideSection, SidePress)] = []
    private var pool = Pool<String, SidePress>()
    private var ejectPool = Pool<String, TextPress>()
    private var notePool = Pool<String, NSTextField>()
    private var lines: [SidePress] = []
    private var ejects: [TextPress] = []
    private var notes: [NSTextField] = []
    private var order: [NSView] = []
    private var target: SidePress? { didSet { if target !== oldValue { needsDisplay = true } } }
    private var least = NSSize.zero

    init(_ app: AppModel) {
        self.app = app
        super.init(frame: .zero)
        clipsToBounds = true
        registerForDraggedTypes(DropReader.types + [DropReader.favorite])
        follow { [weak self] in self?.update() }
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    var shownParts: [Any] { order.filter { !$0.isHidden } }

    private func update() {
        pool.start()
        ejectPool.start()
        notePool.start()
        titles = []
        lines = []
        ejects = []
        notes = []
        order = []
        let hand = app.area == .sidebar && app.showsHand ? app.hand : nil
        let open = app.tab.folder
        _ = app.dropLine
        for section in app.sections {
            let title = pool.take(section.rawValue, in: self) { SidePress() }
            title.name = app.texts[section.textKey]
            title.isTitle = true
            title.role = .staticText
            title.setAccessibilityIdentifier("sidebar:\(section.rawValue)")
            title.onMenu = { [app] _ in Menus.sections(app, section) }
            titles.append((section, title))
            order.append(title)
            if let note = app.note(section) {
                let label = notePool.take(section.rawValue, in: self) { NSTextField(wrappingLabelWithString: "") }
                label.stringValue = app.texts[note]
                label.font = Theme.small
                label.textColor = Theme.Sidebar.textDim
                label.isSelectable = false
                label.setAccessibilityIdentifier(note.key)
                notes.append(label)
                order.append(label)
            }
            for line in app.lines(section) {
                let button = pool.take(line.id, in: self) { SidePress() }
                button.line = line
                button.name = ItemName.visible(line.title)
                button.isChosen = line.folder == open && !line.isDocument
                button.isInHand = hand == lines.count
                button.stateText = button.isChosen ? app.texts["state.on"] : line.suffix
                button.toolTip = line.suffix == nil ? nil : app.texts["side.driveUnavailable.help", ["drive": line.title]]
                button.session = nil
                if let session = line.session { dress(button, session) }
                button.onDrag = nil
                button.eject = nil
                button.needsDisplay = true
                button.setAccessibilityIdentifier(line.id)
                button.onPress = { [app] in app.open(line) }
                button.onMenu = { [app] _ in Menus.line(app, line) }
                if line.favorite?.isOwn == true { button.onDrag = { [weak self] in self?.startDrag(line, $0) } }
                lines.append(button)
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
        // An eject button stands on its line.
        for eject in ejects { addSubview(eject) }
        fit(least)
        needsDisplay = true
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
            guard let press = view as? SidePress else { continue }
            if press.isTitle { y += 8 }
            let height = press.isTitle ? 20 : Theme.Size.sidebarRow
            press.frame = NSRect(x: 6, y: y, width: size.width - 12, height: height)
            press.eject?.frame = NSRect(x: size.width - 34, y: y + 3, width: 22, height: height - 6)
            y += height
        }
        setFrameSize(NSSize(width: size.width, height: max(y + 8, size.height)))
    }

    override func menu(for event: NSEvent) -> NSMenu? { Menus.sections(app, nil) }

    func showContextMenu() {
        guard lines.indices.contains(app.hand), let line = lines[app.hand].line, let menu = Menus.line(app, line) else { return }
        menu.open(at: NSPoint(x: 20, y: lines[app.hand].frame.maxY), in: self)
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.accent.setFill()
        if case .favorites(let index) = app.dropLine {
            let y = lineY(index)
            NSRect(x: 12, y: y - 1, width: bounds.width - 24, height: 2).fill()
            NSBezierPath(ovalIn: NSRect(x: 9, y: y - 3, width: 6, height: 6)).fill()
        }
        if let target {
            Theme.accent.setStroke()
            let path = NSBezierPath(roundedRect: target.frame.insetBy(dx: 1, dy: 1), xRadius: 6, yRadius: 6)
            path.lineWidth = Theme.Outline.focus
            path.setLineDash([4, 3], count: 2, phase: 0)
            path.stroke()
        }
    }

    private var favorites: [SidePress] { lines.filter { $0.line?.section == .favorites } }

    private func lineY(_ index: Int) -> CGFloat {
        let all = favorites
        if all.indices.contains(index) { return all[index].frame.minY }
        return all.last?.frame.maxY ?? titles.first { $0.0 == .favorites }?.1.frame.maxY ?? 0
    }

    // MARK: Drag and drop

    private func startDrag(_ line: SideLine, _ event: NSEvent) {
        guard let favorite = line.favorite, let press = lines.first(where: { $0.line?.id == line.id }) else { return }
        let writer = NSPasteboardItem()
        writer.setString(favorite.id, forType: DropReader.favorite)
        let item = NSDraggingItem(pasteboardWriter: writer)
        item.setDraggingFrame(press.frame, contents: press.picture)
        beginDraggingSession(with: [item], event: event, source: self)
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .withinApplication ? .move : []
    }

    private enum Spot { case on(SidePress), gap(Int), none }

    private func spot(_ drag: any NSDraggingInfo) -> Spot {
        let point = convert(drag.draggingLocation, from: nil)
        let isFavorite = drag.draggingPasteboard.types?.contains(DropReader.favorite) == true
        if let title = titles.first(where: { $0.1.frame.contains(point) }) { return title.0 == .favorites ? .gap(0) : .none }
        for (index, press) in favorites.enumerated() where press.frame.minY <= point.y && point.y < press.frame.maxY {
            let part = (point.y - press.frame.minY) / press.frame.height
            if isFavorite { return .gap(part < 0.5 ? index : index + 1) }
            return part < 0.3 ? .gap(index) : part > 0.7 ? .gap(index + 1) : .on(press)
        }
        if isFavorite { return .none }
        if let press = lines.first(where: { $0.frame.contains(point) }) {
            if let session = press.line?.session { return session.ended == nil && DropReader.hasFiles(drag) ? .on(press) : .none }
            return press.line?.isDocument == true || press.line?.suffix != nil || press.line?.folder == nil ? .none : .on(press)
        }
        // The space below the whole list belongs to the favorites too.
        let end = order.map(\.frame.maxY).max() ?? 0
        return point.y > end && app.sections.contains(.favorites) ? .gap(favorites.count) : .none
    }

    override func draggingEntered(_ drag: any NSDraggingInfo) -> NSDragOperation { draggingUpdated(drag) }

    override func draggingUpdated(_ drag: any NSDraggingInfo) -> NSDragOperation {
        switch spot(drag) {
        case .none:
            clear()
            return []
        case .on(let press):
            target = press
            if app.dropLine != nil { app.dropLine = nil }
            if press.line?.session != nil { return DropReader.link(drag) }
            return DropReader.operation(drag, onto: press.line!.folder!, app)
        case .gap(let index):
            target = nil
            if app.dropLine != .favorites(index) { app.dropLine = .favorites(index) }
            return [.move, .copy, .generic, .link].first(where: drag.draggingSourceOperationMask.contains) ?? []
        }
    }

    override func draggingExited(_ drag: (any NSDraggingInfo)?) { clear() }
    override func draggingEnded(_ drag: any NSDraggingInfo) { clear() }
    private func clear() {
        target = nil
        if app.dropLine != nil { app.dropLine = nil }
    }

    override func performDragOperation(_ drag: any NSDraggingInfo) -> Bool {
        let spot = spot(drag)
        clear()
        app.isDropInside = true
        let target: DropTarget
        switch spot {
        case .none: return false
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
    var session: (text: String, state: SessionState, folder: String)?
    weak var eject: TextPress?

    override func draw(_ dirtyRect: NSRect) {
        if isTitle {
            return Ink(font: Theme.smallBold, color: Theme.Sidebar.textDim).draw(name, in: bounds.insetBy(dx: 8, dy: 0))
        }
        guard let line else { return }
        if isChosen || isUnderPointer {
            (isChosen ? Theme.Sidebar.chosen : Theme.Sidebar.hover).setFill()
            NSBezierPath(roundedRect: bounds, xRadius: Theme.Radius.row, yRadius: Theme.Radius.row).fill()
        }
        if let session { return draw(session, line.title) }
        let isOff = line.suffix != nil
        let color = isOff ? Theme.Sidebar.textDim : Theme.Sidebar.text
        if line.isDocument {
            let entry = FolderEntry(name: line.title, kind: .file)
            Icons.shared.icon(for: entry, at: .root).draw(
                in: NSRect(x: 8, y: bounds.midY - 8, width: 16, height: 16), from: .zero, operation: .sourceOver, fraction: 1,
                respectFlipped: true, hints: nil)
        } else if let image = line.icon.image(13, line.icon == .folder ? Theme.Sidebar.folder : color) {
            image.draw(
                in: NSRect(x: 16 - image.size.width / 2, y: bounds.midY - image.size.height / 2, width: image.size.width, height: image.size.height),
                from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        }
        var box = bounds.insetBy(dx: 0, dy: 0)
        box.origin.x += 30
        box.size.width -= 34 + (eject == nil ? 0 : 26)
        if let suffix = line.suffix {
            let ink = Ink(font: Theme.small, color: Theme.Sidebar.textDim, alignment: .right)
            let width = ink.width(suffix)
            ink.draw(suffix, in: NSRect(x: box.maxX - width, y: 0, width: width, height: bounds.height))
            box.size.width -= width + 6
        }
        Ink(font: Theme.body, color: color).draw(name, in: box)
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
            NSBezierPath(roundedRect: place, xRadius: 9, yRadius: 9).fill()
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
        empty.back = Theme.Sidebar.hover
        empty.hoverBack = Theme.Sidebar.chosen
        empty.radius = 12
        empty.ink = Ink(font: Theme.small, color: Theme.Sidebar.text, alignment: .center)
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
            let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 4, dy: 4), xRadius: 6, yRadius: 6)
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
