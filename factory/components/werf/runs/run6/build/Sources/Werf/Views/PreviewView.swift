import AppKit
import AVFoundation
import QuickLookUI
import WerfCore

/// Draws what a `PreviewModel` shows: the area at the right, the tab in the lower area, the floating
/// window and each side of "compare" (SC14, SC8, D5).
final class PreviewView: NSView {
    private let app: AppModel
    let model: PreviewModel
    private let prefix: String
    /// The part of the window that it is, when the keyboard can go there.
    private let area: () -> Area?
    private let plain = TextPress()
    private var content: NSView?
    private var drawnNumber: Int?
    private var drawnColours: [CodeColours.Span]?
    private var drawnTheme: ThemeValues?
    private var notes: [NSTextField] = []
    private var buttonPool = Pool<String, TextPress>()
    private var buttons: [TextPress] = []
    private let name = NSTextField(labelWithString: "")
    private let facts = NSTextField(labelWithString: "")
    private let film: FilmView
    private var noted: Int?
    /// Whether anybody sees it. While it is hidden it holds nothing.
    private let isOn: () -> Bool
    /// Smaller contents without a caption, as "compare" has the facts itself.
    private let isBare: Bool
    static let least: CGFloat = 40

    init(_ app: AppModel, _ model: PreviewModel, prefix: String = "", isBare: Bool = false, isOn: @escaping () -> Bool = { true }, area: @escaping () -> Area? = { nil }) {
        self.app = app
        self.model = model
        self.prefix = prefix
        self.area = area
        self.isBare = isBare
        self.isOn = isOn
        film = FilmView(app, model, prefix)
        super.init(frame: .zero)
        clipsToBounds = true
        plain.radius = Theme.Radius.chip
        plain.role = .checkBox
        plain.setAccessibilityIdentifier("\(prefix)preview:look.plain")
        plain.onPress = { model.togglePlain() }
        for label in [name, facts] {
            label.alignment = .center
            label.lineBreakMode = .byTruncatingMiddle
            addSubview(label)
        }
        name.setAccessibilityIdentifier("\(prefix)preview.name")
        facts.setAccessibilityIdentifier("\(prefix)preview.facts")
        addSubview(plain)
        addSubview(film)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(app.texts["look.tab"])
        if model.role != .look { setAccessibilityIdentifier("\(prefix)preview") }
        follow { [weak self] in self?.update() }
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    // MARK: What it shows

    private func update() {
        let texts = app.texts
        let shown = isOn() ? model.shown : nil
        plain.back = model.isPlain ? Theme.accent : Theme.control
        plain.ink = Ink(font: Theme.small, color: model.isPlain ? Theme.onAccent : Theme.text, alignment: .center)
        plain.name = texts["look.plain"]
        plain.stateText = texts[model.isPlain ? "state.on" : "state.off"]
        plain.isHidden = shown.map { PreviewWay(name: $0.subject.entry.name) != .markdown || $0.subject.entry.standsAbove } ?? true || model.shows == .facts
        plain.needsDisplay = true
        updateContent(shown)
        updateNotes(shown)
        updateButtons()
        if let shown {
            let entry = shown.subject.entry
            name.stringValue = shown.subject.count > 1
                ? texts["look.severalShown", ["n": texts.number(shown.subject.count), "name": ItemName.visible(entry.name)]] : ItemName.visible(entry.name)
            facts.stringValue = [entry.standsAbove ? nil : entry.size.map(texts.size), entry.changed.map { texts.date($0, now: app.now) }]
                .compactMap(\.self).joined(separator: "  ")
        }
        name.isHidden = shown == nil || isBare
        facts.isHidden = name.isHidden
        name.font = Theme.bodyMedium
        name.textColor = Theme.text
        name.toolTip = name.stringValue
        facts.font = Theme.small
        facts.textColor = Theme.textDim
        film.isHidden = model.film.isEmpty || isBare
        if !film.isHidden { film.update() }
        updateControls()
        needsLayout = true
        needsDisplay = true
        if let shown, noted != shown.number { note(shown) }
    }

    private func updateContent(_ shown: PreviewModel.Shown?) {
        let theme = ThemeStore.shared.values
        guard drawnNumber != shown?.number || drawnColours != model.colours || drawnTheme != theme || (model.player != nil) != (content is FilmPlayer) else {
            (content as? FilmPlayer)?.update(isPlaying: model.isPlaying)
            return
        }
        let isSameFile = drawnNumber == shown?.number
        drawnNumber = shown?.number
        drawnColours = model.colours
        drawnTheme = theme
        if isSameFile, let text = content as? PreviewText, case .code(let string, _, _) = shown?.content {
            return text.colour(string, model.colours)
        }
        let old = content
        let scroll = (old as? PreviewText)?.place
        content = shown.flatMap(make)
        // A file that a program saves again stays where the user was reading.
        if let scroll, let text = content as? PreviewText, isSameFile || text.name == (old as? PreviewText)?.name { text.place = scroll }
        guard old !== content else { return }
        (old as? QLPreviewView)?.close()
        old?.removeFromSuperview()
        model.onScroll = []
        guard let content else { return }
        if !(content is PreviewText) { content.setAccessibilityIdentifier("\(prefix)preview.content") }
        addSubview(content, positioned: .below, relativeTo: plain)
        if let text = content as? PreviewText { model.onScroll = [{ [weak text] in text?.go($0) }] }
    }

    private func make(_ shown: PreviewModel.Shown) -> NSView? {
        let subject = shown.subject
        switch shown.content {
        case .picture(let image):
            let view = PictureView(image)
            view.setAccessibilityLabel(ItemName.visible(subject.entry.name))
            return view
        case .page(let page):
            let text = text(subject)
            text.show(page.drawn { app.texts["look.picture", ["text": $0]] })
            return text
        case .code(let string, _, let isTooLarge):
            let text = text(subject)
            text.colour(string, isTooLarge ? nil : model.colours)
            return text
        case .text(let string, _, _):
            let text = text(subject)
            text.colour(string, nil)
            return text
        case .table(let columns, let rows):
            let text = text(subject)
            text.show(Self.table(columns, rows))
            return text
        case .film:
            guard let player = model.player else { return nil }
            let view = FilmPlayer(player, Icons.shared.icon(for: subject.entry, at: subject.path))
            view.button.setAccessibilityIdentifier("\(prefix)preview:look.play")
            view.button.onPress = { [model] in model.togglePlay() }
            view.names = (app.texts["look.play.aria"], app.texts["look.pause.aria"])
            view.update(isPlaying: model.isPlaying)
            return view
        case .quickLook(let file):
            guard let view = QLPreviewView(frame: .zero, style: .normal) else { return nil }
            view.autostarts = false
            view.shouldCloseWithWindow = false
            view.previewItem = file as NSURL
            return view
        case .folder, .online, .none, .cannot, .tooLarge:
            let icon = NSImageView(image: Icons.shared.icon(for: subject.entry, at: subject.path))
            icon.imageScaling = .scaleProportionallyUpOrDown
            icon.setAccessibilityLabel(ItemName.visible(subject.entry.name))
            return icon
        case .gone: return nil
        }
    }

    /// A plain list: the headers, a line, and the rows with each column as wide as it needs (10.5).
    static func table(_ columns: [String], _ rows: [[String]]) -> NSAttributedString {
        let gap = Theme.Space.large
        var x: CGFloat = 0
        let stops = columns.indices.map { index -> NSTextTab in
            let ink = Ink(font: Theme.body, color: Theme.text)
            let widest = rows.prefix(500).reduce(Ink(font: Theme.bodyBold, color: Theme.text).width(columns[index])) {
                max($0, $1.indices.contains(index) ? ink.width(ItemName.visible($1[index])) : 0)
            }
            x += min(widest, 260) + gap
            return NSTextTab(textAlignment: .left, location: x)
        }
        let style = NSMutableParagraphStyle()
        style.tabStops = stops
        style.lineBreakMode = .byTruncatingTail
        style.paragraphSpacing = Theme.Space.small
        func line(_ cells: [String], _ font: NSFont) -> NSAttributedString {
            NSAttributedString(
                string: cells.map(ItemName.visible).joined(separator: "\t"), attributes: [.font: font, .foregroundColor: Theme.text, .paragraphStyle: style])
        }
        let list = NSMutableAttributedString(attributedString: line(columns, Theme.bodyBold))
        for row in rows {
            list.append(NSAttributedString(string: "\n"))
            list.append(line(row, Theme.body))
        }
        return list
    }

    private func text(_ subject: PreviewModel.Subject) -> PreviewText {
        let text = PreviewText(subject.path)
        text.text.setAccessibilityIdentifier(model.role == .look ? "quicklook.text" : "\(prefix)preview.content")
        text.text.setAccessibilityLabel(ItemName.visible(subject.entry.name))
        text.text.onTake = { [weak self] in self?.take() }
        text.text.onLink = { [app] target in app.openFromPreview(target) }
        text.text.names = (app.texts["cmd.copy"], app.texts["cmd.selectAll"])
        return text
    }

    /// What is said about the file, in the order of the screen.
    private var messages: [Message] {
        ofContent + (model.shown?.by.map { [Message("plug.preview.by", ["name": $0])] } ?? [])
    }

    private var ofContent: [Message] {
        guard let shown = model.shown else { return model.role == .pane && model.wanted == nil ? [Message("look.nothing")] : [] }
        let texts = app.texts
        switch shown.content {
        case .code(_, _, isTooLarge: true): return [Message("look.tooLargeForColour")]
        case .text(_, let isCut, let isMadeSafe): return (isMadeSafe ? [Message("look.asText")] : []) + (isCut ? [Message("look.cut")] : [])
        case .folder(let count): return [Message(texts.key("look.folder", count), ["n": texts.number(count)])]
        case .cannot: return [Message("look.cannot")]
        case .tooLarge: return [Message("zip.tooLarge")]
        case .none: return [Message("look.none")]
        case .online:
            switch model.download {
            case .loading: return [Message("look.downloading")]
            case .asks(let bytes): return [Message("look.isOnline"), Message("look.askMore", ["size": texts.size(bytes)])]
            case .stopped: return [Message("look.isOnline"), Message("look.stopped")]
            case .noNetwork: return [Message("look.noNetwork")]
            case .failed(let reason): return [Message("look.downloadFailed", ["reason": texts[reason]])]
            case .never: return [Message("look.onlineOnly")]
            default: return [Message("look.isOnline")]
            }
        default: return []
        }
    }

    private func updateNotes(_ shown: PreviewModel.Shown?) {
        let messages = messages
        while notes.count > messages.count { notes.removeLast().removeFromSuperview() }
        while notes.count < messages.count {
            let label = NSTextField(wrappingLabelWithString: "")
            label.isSelectable = false
            label.alignment = .center
            addSubview(label)
            notes.append(label)
        }
        for (label, message) in zip(notes, messages) {
            label.stringValue = app.texts[message]
            label.font = Theme.small
            label.textColor = Theme.textDim
            label.setAccessibilityIdentifier(message.key == "plug.preview.by" ? "\(prefix)preview.by" : model.role == .look ? message.key : "\(prefix)preview:\(message.key)")
        }
    }

    private func updateButtons() {
        buttonPool.start()
        buttons = []
        func add(_ key: String, _ values: [String: String] = [:], _ act: @escaping () -> Void) {
            let button = buttonPool.take(key, in: self) { TextPress() }
            button.name = app.texts[key, values]
            button.ink = Ink(font: Theme.body, color: Theme.text, alignment: .center)
            button.back = Theme.control
            button.radius = Theme.Radius.chip
            button.setAccessibilityIdentifier("\(prefix)preview:\(key)")
            button.onPress = act
            buttons.append(button)
        }
        if let shown = model.shown, case .online = shown.content {
            switch model.download {
            case .offered, .failed, .noNetwork:
                add("look.download", ["size": app.texts.size(shown.subject.entry.size ?? 0)]) { [model] in model.load() }
                buttons.last?.isPressEnabled = model.download != .noNetwork
            case .asks:
                add("look.askMore.yes") { [model] in model.answerMore(true) }
                add("look.askMore.no") { [model] in model.answerMore(false) }
            default: break
            }
        }
        buttonPool.finish()
    }

    /// The controls for the keyboard.
    private func updateControls() {
        guard let area = area(), model.role == .pane else { return }
        var all = [plain] + buttons
        if let player = content as? FilmPlayer { all.append(player.button) }
        all.removeAll { $0.isHidden || !$0.isPressEnabled }
        let controls = all.map { button in ControlRef(id: button.accessibilityIdentifier(), press: { [weak button] in button?.onPress() }) }
        if app.controls[area] != controls { app.controls[area] = controls }
        let hand = app.area == area && app.showsHand && all.indices.contains(app.hand) ? all[app.hand] : nil
        for button in all { button.isInHand = button === hand }
    }

    /// Tells the test that this file stands on the screen now.
    private func note(_ shown: PreviewModel.Shown) {
        noted = shown.number
        #if WERF_TEST
        switch shown.content {
        case .online, .none, .cannot, .gone, .folder, .tooLarge: break
        default:
            let by = if case .quickLook = shown.content { "quickLook" } else { "werf" }
            let isPane = model.role == .pane
            CATransaction.begin()
            CATransaction.setCompletionBlock { [app] in
                MainActor.assumeIsolated {
                    (app.world as? TestWorld)?.witness.note("previewed", ["path": shown.subject.path.absolute, "by": by])
                    if isPane { Probe.ended(.previewShown) }
                }
            }
            displayIfNeeded()
            CATransaction.commit()
        }
        #endif
    }

    // MARK: Layout

    override func layout() {
        super.layout()
        let gap = Theme.Space.normal
        let width = bounds.width - 2 * gap
        guard width > Self.least, bounds.height > Self.least else { return }
        var top = gap
        if !plain.isHidden {
            let size = plain.fittingWidth
            plain.frame = NSRect(x: bounds.width - gap - size, y: top, width: size, height: Theme.Size.chip)
            top += Theme.Size.chip + gap
        }
        var bottom = bounds.height - Theme.Space.small
        if !film.isHidden {
            film.frame = NSRect(x: 0, y: bottom - Theme.Size.film, width: bounds.width, height: Theme.Size.film)
            bottom -= Theme.Size.film + gap
        }
        if !name.isHidden {
            facts.frame = NSRect(x: gap, y: bottom - facts.intrinsicContentSize.height, width: width, height: facts.intrinsicContentSize.height)
            bottom = facts.frame.minY
            name.frame = NSRect(x: gap, y: bottom - name.intrinsicContentSize.height, width: width, height: name.intrinsicContentSize.height)
            bottom = name.frame.minY - gap
        }
        if !buttons.isEmpty {
            let widths = buttons.map { $0.fittingWidth + gap }
            var x = (bounds.width - widths.reduce(0, +) - gap * CGFloat(buttons.count - 1)) / 2
            for (button, size) in zip(buttons, widths) {
                button.frame = NSRect(x: x, y: bottom - Theme.Size.toolbarButton, width: size, height: Theme.Size.toolbarButton)
                x += size + gap
            }
            bottom -= Theme.Size.toolbarButton + gap
        }
        for label in notes.reversed() {
            let height = label.sizeThatFits(NSSize(width: width, height: bounds.height)).height
            // Without a file the line stands in the middle.
            let y = content == nil ? bounds.midY - height : bottom - height
            label.frame = NSRect(x: gap, y: y, width: width, height: height)
            bottom = y - gap
        }
        let room = NSRect(x: gap, y: top, width: width, height: max(bottom - top, 0))
        if content is NSImageView {
            let side = min(Theme.Size.previewIcon, room.width, room.height)
            content?.frame = NSRect(x: room.midX - side / 2, y: room.midY - side / 2, width: side, height: side)
        } else {
            content?.frame = room
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        Theme.window.setFill()
        dirtyRect.fill()
        guard let area = area(), app.area == area, area == .preview else { return }
        Theme.accent.setFill()
        NSRect(x: 0, y: 0, width: bounds.width, height: Theme.Outline.focus).fill()
    }

    /// A click gives the keyboard to the preview.
    private func take() {
        guard let area = area() else { return }
        if let half = area.half { return app.takeLower(half) }
        app.closeBarForClick()
        app.area = area
        app.hand = 0
        app.showsHand = false
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { take() }

    // MARK: The text

    private var page: PreviewText? { content as? PreviewText }
    /// What the user reads. The view follows the model a moment later, so it catches up first.
    var text: String? {
        update()
        return page?.text.string
    }
    func copyText() { page?.text.copyText() }
    func selectText() { page?.text.selectAll(nil) }

    // MARK: VoiceOver

    override func accessibilityChildren() -> [Any]? {
        var all: [NSView] = [plain]
        if let content { all.append(content) }
        all += notes + buttons + [name, facts, film]
        return NSAccessibility.unignoredChildren(from: all.filter { !$0.isHidden })
    }
}

/// A picture, as large as fits and never larger than it is.
private final class PictureView: NSView {
    private let image: NSImage
    init(_ image: NSImage) {
        self.image = image
        super.init(frame: .zero)
        setAccessibilityElement(true)
        setAccessibilityRole(.image)
    }
    required init?(coder: NSCoder) { nil }

    override func setFrameSize(_ size: NSSize) {
        super.setFrameSize(size)
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return }
        let scale = min(bounds.width / size.width, bounds.height / size.height, 1)
        let part = NSSize(width: size.width * scale, height: size.height * scale)
        NSGraphicsContext.current?.imageInterpolation = .high
        image.draw(in: NSRect(x: bounds.midX - part.width / 2, y: bounds.midY - part.height / 2, width: part.width, height: part.height))
    }
}

/// A film or a sound with one button. It never starts by itself.
private final class FilmPlayer: NSView {
    let button = TextPress()
    var names = (play: "", pause: "")
    private let screen: AVPlayerLayer
    private let icon: NSImageView

    init(_ player: AVPlayer, _ picture: NSImage) {
        screen = AVPlayerLayer(player: player)
        icon = NSImageView(image: picture)
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(screen)
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.setAccessibilityElement(false)
        addSubview(icon)
        addSubview(button)
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        Task { [weak self] in
            let film = player.currentItem?.asset
            let hasPicture = try? await film?.loadTracks(withMediaType: .video).isEmpty == false
            self?.icon.isHidden = hasPicture == true
        }
    }
    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }

    func update(isPlaying: Bool) {
        button.icon = isPlaying ? .pause : .goOn
        button.name = isPlaying ? names.pause : names.play
        button.back = Theme.control
        button.radius = Theme.Size.toolbarButton / 2
        button.needsDisplay = true
    }

    override func layout() {
        super.layout()
        let line = Theme.Size.toolbarButton
        let room = NSRect(x: 0, y: 0, width: bounds.width, height: max(bounds.height - line - Theme.Space.normal, 0))
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        screen.frame = room
        CATransaction.commit()
        let side = min(Theme.Size.previewIcon, room.width, room.height)
        icon.frame = NSRect(x: room.midX - side / 2, y: room.midY - side / 2, width: side, height: side)
        button.frame = NSRect(x: bounds.midX - line, y: room.maxY + Theme.Space.normal, width: 2 * line, height: line)
    }
    override func accessibilityChildren() -> [Any]? { [button] }
}

/// The text of a file, which can be selected and copied, and never changed.
final class PreviewText: NSView {
    let text: ReadText
    private let scroll = NSScrollView()
    let name: ItemPath

    init(_ name: ItemPath) {
        self.name = name
        // Large files need the layout of only what is in view.
        let storage = NSTextStorage()
        let manager = NSLayoutManager()
        manager.allowsNonContiguousLayout = true
        storage.addLayoutManager(manager)
        let container = NSTextContainer(size: NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        manager.addTextContainer(container)
        text = ReadText(frame: .zero, textContainer: container)
        super.init(frame: .zero)
        text.isEditable = false
        text.isSelectable = true
        text.isRichText = true
        text.isVerticallyResizable = true
        text.isHorizontallyResizable = false
        text.autoresizingMask = [.width]
        text.minSize = .zero
        text.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        text.textContainerInset = NSSize(width: Theme.Space.small, height: Theme.Space.small)
        text.isAutomaticLinkDetectionEnabled = false
        text.isAutomaticDataDetectionEnabled = false
        text.linkTextAttributes = [:]
        scroll.documentView = text
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.drawsBackground = false
        scroll.setAccessibilityElement(false)
        addSubview(scroll)
        setAccessibilityElement(false)
    }

    required init?(coder: NSCoder) { nil }

    override func layout() {
        super.layout()
        scroll.frame = bounds
        // A click under a short text is for the text too.
        text.minSize = NSSize(width: 0, height: scroll.contentSize.height)
        text.setFrameSize(NSSize(width: scroll.contentSize.width, height: max(text.frame.height, scroll.contentSize.height)))
        text.sizeToFit()
    }

    var place: CGFloat {
        get { scroll.contentView.bounds.minY }
        set {
            layoutSubtreeIfNeeded()
            text.scroll(NSPoint(x: 0, y: newValue))
        }
    }

    func go(_ distance: CGFloat) {
        let most = max(text.frame.height - scroll.contentSize.height, 0)
        text.scroll(NSPoint(x: 0, y: min(max(place + distance, 0), most)))
    }

    func show(_ page: NSAttributedString) {
        text.backgroundColor = Theme.window
        text.selectedTextAttributes = [.backgroundColor: Theme.selection, .foregroundColor: Theme.text]
        text.textStorage?.setAttributedString(page)
    }

    /// Plain letters, and the three colours of code when they are known.
    func colour(_ string: String, _ spans: [CodeColours.Span]?) {
        text.backgroundColor = Theme.window
        text.selectedTextAttributes = [.backgroundColor: Theme.selection, .foregroundColor: Theme.text]
        guard let storage = text.textStorage else { return }
        storage.beginEditing()
        if storage.string != string {
            storage.setAttributedString(NSAttributedString(string: string, attributes: [.font: Theme.code, .foregroundColor: Theme.text]))
        } else {
            storage.addAttribute(.foregroundColor, value: Theme.text, range: NSRange(location: 0, length: storage.length))
        }
        for span in spans ?? [] where NSMaxRange(span.range) <= storage.length {
            let color = switch span.kind {
            case .keyword: Theme.Code.keyword
            case .text: Theme.Code.text
            case .comment: Theme.Code.comment
            }
            storage.addAttribute(.foregroundColor, value: color, range: span.range)
        }
        storage.endEditing()
    }
}

/// Copies through the clipboard of Werf, and leaves the links to the app.
final class ReadText: NSTextView {
    /// Only the part in view, so that VoiceOver points at what a person sees.
    override func accessibilityFrame() -> NSRect {
        guard let window, !visibleRect.isEmpty else { return super.accessibilityFrame() }
        return window.convertToScreen(convert(visibleRect, to: nil))
    }

    var onTake: () -> Void = {}
    var onLink: (URL) -> Void = { _ in }
    var names = (copy: "", all: "")

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        onTake()
        super.mouseDown(with: event)
    }

    override func clicked(onLink link: Any, at index: Int) {
        if let url = link as? URL ?? (link as? String).flatMap(URL.init(string:)) { onLink(url) }
    }

    func copyText() {
        let range = selectedRange()
        guard range.length > 0 else { return }
        Clipboard.write(text: (string as NSString).substring(with: range))
    }
    override func copy(_ sender: Any?) { copyText() }

    /// Only what does not leave the Mac: no look up, no search on the web.
    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        menu.add(names.copy, "context:cmd.copy") { [weak self] in self?.copyText() }.isEnabled = selectedRange().length > 0
        menu.add(names.all, "context:cmd.selectAll") { [weak self] in self?.selectAll(nil) }
        return menu
    }
}

/// The pictures of the folder in one row (WRF-R59). It draws only those in view.
private final class FilmView: NSView {
    private let app: AppModel
    private let model: PreviewModel
    private let scroll = NSScrollView()
    private let strip: Strip

    init(_ app: AppModel, _ model: PreviewModel, _ prefix: String) {
        self.app = app
        self.model = model
        strip = Strip(app, model, prefix)
        super.init(frame: .zero)
        scroll.documentView = strip
        scroll.hasHorizontalScroller = false
        scroll.drawsBackground = false
        scroll.setAccessibilityElement(false)
        addSubview(scroll)
        setAccessibilityElement(true)
        setAccessibilityRole(.list)
        setAccessibilityLabel(app.texts["look.film.aria"])
        setAccessibilityIdentifier("\(prefix)preview.film")
    }
    required init?(coder: NSCoder) { nil }

    func update() { strip.update() }
    override func layout() {
        super.layout()
        scroll.frame = bounds
        strip.update()
    }
    override func accessibilityChildren() -> [Any]? { strip.shown }

    final class Strip: NSView {
        private let app: AppModel
        private let model: PreviewModel
        private let prefix: String
        private var film: [FolderEntry] = []
        private var elements: [Int: RowElement] = [:]
        private static let step = Theme.Size.film + Theme.Space.small

        init(_ app: AppModel, _ model: PreviewModel, _ prefix: String) {
            self.app = app
            self.model = model
            self.prefix = prefix
            super.init(frame: .zero)
            Thumbnails.shared.listen(self) { [weak self] path in self?.arrived(path) }
        }
        required init?(coder: NSCoder) { nil }
        deinit { let id = ObjectIdentifier(self); Task { @MainActor in Thumbnails.shared.stop(id) } }
        override var isFlipped: Bool { true }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        func update() {
            film = model.film
            let least = enclosingScrollView?.contentSize ?? .zero
            let size = NSSize(width: max(CGFloat(film.count) * Self.step, least.width), height: Theme.Size.film)
            if frame.size != size { setFrameSize(size) }
            if let marked, !visibleRect.contains(rect(marked)) { scrollToVisible(rect(marked).insetBy(dx: -Self.step, dy: 0)) }
            needsDisplay = true
        }

        private var marked: Int? { model.wanted.flatMap { wanted in film.firstIndex { $0.id == wanted.entry.id } } }
        private func rect(_ index: Int) -> NSRect {
            NSRect(x: CGFloat(index) * Self.step + Theme.Space.small / 2, y: 0, width: Theme.Size.film, height: Theme.Size.film)
        }
        private var inView: Range<Int> {
            let first = max(Int(visibleRect.minX / Self.step), 0)
            let last = min(Int(visibleRect.maxX / Self.step) + 1, film.count)
            return first..<max(last, first)
        }

        private func arrived(_ path: ItemPath) {
            guard !isHiddenOrHasHiddenAncestor, window != nil else { return }
            for index in inView where app.tab.path(film[index]) == path { setNeedsDisplay(rect(index)) }
        }

        override func draw(_ dirtyRect: NSRect) {
            for index in inView where rect(index).intersects(dirtyRect) {
                let entry = film[index]
                let path = app.tab.path(entry)
                let box = rect(index).insetBy(dx: Theme.Outline.focus + 1, dy: Theme.Outline.focus + 1)
                let image = Thumbnails.shared.image(for: entry, at: path, side: box.width) ?? Icons.shared.icon(for: entry, at: path)
                image.drawFitting(box)
                guard index == marked else { continue }
                Theme.accent.setStroke()
                let line = NSBezierPath(
                    roundedRect: rect(index).insetBy(dx: Theme.Outline.focus / 2, dy: Theme.Outline.focus / 2), xRadius: Theme.Radius.row,
                    yRadius: Theme.Radius.row)
                line.lineWidth = Theme.Outline.focus
                line.stroke()
            }
        }

        override func mouseDown(with event: NSEvent) {
            let index = Int(convert(event.locationInWindow, from: nil).x / Self.step)
            if film.indices.contains(index) { app.selectInFilm(film[index]) }
        }

        var shown: [Any] {
            inView.map { index in
                let entry = film[index]
                let element = elements[index] ?? RowElement()
                elements[index] = element
                element.setAccessibilityRole(.button)
                element.setAccessibilityEnabled(true)
                element.setAccessibilityParent(self.superview)
                element.setAccessibilityIdentifier("\(prefix)preview.film:\(entry.name)")
                element.setAccessibilityLabel(ItemName.visible(entry.name))
                element.setAccessibilitySelected(index == marked)
                element.setAccessibilityFrame(window?.convertToScreen(convert(rect(index).intersection(visibleRect), to: nil)) ?? .zero)
                element.press = { [app] in app.selectInFilm(entry) }
                return element
            }
        }
    }
}

extension NSImage {
    /// As large as fits in the middle of a box, with its own shape.
    func drawFitting(_ box: NSRect, strength: Double = 1) {
        guard size.width > 0, size.height > 0 else { return }
        let scale = min(box.width / size.width, box.height / size.height)
        let part = NSSize(width: size.width * scale, height: size.height * scale)
        draw(
            in: NSRect(x: box.midX - part.width / 2, y: box.midY - part.height / 2, width: part.width, height: part.height), from: .zero,
            operation: .sourceOver, fraction: strength, respectFlipped: true, hints: nil)
    }
}

extension AppModel {
    /// A link in a page. The browser gets one of the web, and a file is only shown: opening it could
    /// start something (US-25).
    func openFromPreview(_ target: URL) {
        if let web = WebAddress(target.absoluteString) { return world.open(web) }
        guard target.isFileURL, let path = ItemPath(target.standardizedFileURL) else { return }
        let files = files
        Task {
            guard await offMain({ files.exists(path) || files.isClosed(path) }) else {
                return notice("one.fileGone", ["name": ItemName.visible(path.name)], about: "link")
            }
            go(to: path.parent, select: [path.name])
        }
    }
}
