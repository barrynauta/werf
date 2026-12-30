#if WERF_TEST
import AppKit
import WerfCore
import WerfSystem

/// Measures inside the app from the key or click to the drawn result (5.9).
enum Probe {
    enum What: String { case ready, folderShown, selected, barShown, filterShown, ghostsShown, previewShown, viewShown, grouped, scrollGap, compared, zipShown }
    static var witness: Witness?
    private static var started: [What: TimeInterval] = [:]
    private static var applied: Set<What> = []
    private static var wasReady = false

    private static var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    static func begin(_ what: What) {
        // An opening counts from its own press. The one before it can have been of the other kind, and never ended here.
        if started[what] != nil, !applied.contains(what), ![.folderShown, .zipShown, .compared].contains(what) { return }
        var start = now
        if let event = NSApp.currentEvent, [.keyDown, .leftMouseDown, .leftMouseUp].contains(event.type), now - event.timestamp < 1 {
            start = event.timestamp
        }
        started[what] = start
        applied.remove(what)
    }

    /// Did not come, as the time of a zip when a folder on the disk opened.
    static func dropped(_ what: What) {
        started[what] = nil
        applied.remove(what)
    }

    static func applied(_ what: What) { if started[what] != nil { applied.insert(what) } }

    /// Something was drawn: a list, or the one bar.
    static func drawn(_ isReady: Bool = true, bar: Bool = false) {
        let end = now
        for what in applied where (what == .barShown) == bar && (isReady || what != .folderShown) {
            if let start = started.removeValue(forKey: what) { note(what, end - start) }
            applied.remove(what)
        }
        if isReady, !bar, !wasReady {
            wasReady = true
            note(.ready, Date.now.timeIntervalSince(processStart))
        }
    }

    /// Something that no list draws, such as a preview, stands on the screen.
    static func ended(_ what: What) {
        if let start = started.removeValue(forKey: what) { note(what, now - start) }
        applied.remove(what)
    }

    // MARK: Scrolling

    private static var beat: Timer?
    private static var lastFrame: TimeInterval = 0
    private static var lastMove: TimeInterval = 0
    private static var longest: TimeInterval = 0

    /// A list moved. All drawing is on this thread, so a beat that comes late is a frame that came late.
    static func scrolled() {
        lastMove = now
        guard beat == nil else { return }
        lastFrame = now
        longest = 0
        let timer = Timer(timeInterval: 1.0 / 120, repeats: true) { _ in
            MainActor.assumeIsolated {
                longest = max(longest, now - lastFrame)
                lastFrame = now
                guard now - lastMove > 0.25 else { return }
                beat?.invalidate()
                beat = nil
                note(.scrollGap, longest)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        beat = timer
    }

    private static func note(_ what: What, _ seconds: TimeInterval) {
        witness?.note("time", ["what": what.rawValue, "ms": Int((seconds * 1000).rounded())])
    }

    private static var processStart: Date {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var name = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        guard sysctl(&name, 4, &info, &size, nil, 0) == 0 else { return .now }
        let start = info.kp_proc.p_starttime
        return Date(timeIntervalSince1970: Double(start.tv_sec) + Double(start.tv_usec) / 1e6)
    }
}

/// An item that the "other application" of the test delivers, or not.
private struct TestPromise: Promise {
    var name: String
    var content: String?
    var names: [String] { [name] }

    func deliver(into folder: URL) async throws {
        guard let content else { throw WerfError(.nothingReceived) }
        // Only the last part of a name counts, as with macOS itself.
        let last = name.split(separator: "/").last.map(String.init) ?? name
        try Data(content.utf8).write(to: folder.appending(path: last))
    }
}

/// Does what the lines of `do.jsonl` ask, through the same code as the real thing.
final class TestDriver {
    private let app: AppModel
    private let world: TestWorld

    init?(_ app: AppModel) {
        guard let world = app.world as? TestWorld else { return nil }
        self.app = app
        self.world = world
        Probe.witness = world.witness
        world.onCommand = { [weak self] command in self?.act(command) }
    }

    private struct Unknown: Error { var why: String }

    private func act(_ command: [String: Any]) {
        let id = command["id"] ?? NSNull()
        // The model is read here, for a dictionary cannot go to another task.
        do {
            switch command["do"] as? String {
            case "drop":
                let (payload, target) = try drop(command)
                answer(id) { [app] in await app.receive(payload, onto: target) }
            case "dragOut": try dragOut(command, id)
            case "logOut":
                world.witness.note("done", ["id": id])
                logOut()
            case "sleep", "wake":
                world.sleep(command["do"] as? String == "sleep")
                world.witness.note("done", ["id": id])
            case "killAtSave":
                guard let file = command["file"] as? String else { throw Unknown(why: "file is missing") }
                world.killAtSave(file, command["point"] as? String == "after" ? .after : .before)
                world.witness.note("done", ["id": id])
            case "state":
                // What the host holds is asked first, for it works apart from the window.
                let state = state
                let text = "\(id)"
                let isText = id is String
                let number = (id as? NSNumber)?.intValue
                nonisolated(unsafe) let known = state
                Task { [app, world] in
                    var state = known
                    state["plugins"] = await Self.plugins(app)
                    world.witness.note("done", ["id": isText ? text : number.map { $0 as Any } ?? NSNull(), "state": state])
                }
            default: throw Unknown(why: "unknown command")
            }
        } catch {
            world.witness.note("error", ["id": id, "why": (error as? Unknown)?.why ?? "\(error)"])
        }
    }

    private func answer(_ id: Any, _ work: @escaping () async -> Void) {
        let text = "\(id)"
        let isText = id is String
        let number = (id as? NSNumber)?.intValue
        Task { [world] in
            await work()
            world.witness.note("done", ["id": isText ? text : number.map { $0 as Any } ?? NSNull()])
        }
    }

    // MARK: Drops

    private func drop(_ command: [String: Any]) throws -> (DropPayload, DropTarget) {
        var payload = DropPayload(from: command["from"] as? String == "finder" ? .finder : .other)
        payload.app = command["app"] as? String ?? (payload.from == .finder ? "Finder" : "")
        for item in command["items"] as? [[String: Any]] ?? [] {
            if let file = item["file"] as? String {
                guard let path = ItemPath(absolute: file) else { throw Unknown(why: "not a full path: \(file)") }
                payload.files.append(path)
            } else if let name = item["promise"] as? String {
                let content = item["delivers"] as? Bool == false ? nil : item["content"] as? String ?? ""
                payload.promises.append(TestPromise(name: name, content: content))
            } else if item["url"] != nil {
                payload.hasAddress = true
            } else {
                throw Unknown(why: "unknown item")
            }
        }
        let onto = command["onto"] as? [String: Any] ?? [:]
        if let side = (onto["pane"] as? String).flatMap(Side.init) {
            return (payload, .folder(app.panes[side]!.tab.folder))
        }
        if let name = onto["place"] as? String {
            guard let place = app.places.first(where: { $0.name == name }) else { throw Unknown(why: "no place \(name)") }
            return (payload, .folder(place.folder))
        }
        guard let folder = (onto["folder"] as? String).flatMap({ ItemPath(absolute: $0) }) else { throw Unknown(why: "onto is missing") }
        return (payload, .folder(folder))
    }

    /// Reads what a drag of the selected items offers, as another application does.
    private func dragOut(_ command: [String: Any], _ id: Any) throws {
        guard let into = command["into"] as? String else { throw Unknown(why: "into is missing") }
        let items = app.tab.selectedPaths
        if items.isEmpty { throw Unknown(why: "nothing is selected") }
        let board = NSPasteboard.withUniqueName()
        // An item in a zip is offered to no other application.
        let isInZip = app.tab.zip != nil
        board.writeObjects(items.map { isInZip ? DropReader.item($0) as any NSPasteboardWriting : $0.url as NSURL })
        if isInZip { app.say("zip.readOnly") }
        let offered = DropReader.files(board)
        board.releaseGlobally()
        let reports = command["reports"] as? String ?? "copy"
        answer(id) { [app] in
            var isMissing = false
            for item in offered {
                if app.files.isOnlineOnly(item), await !app.bringIn(item) {
                    isMissing = true
                    continue
                }
                let target = "\(into)/\(item.name)"
                try? FileManager.default.copyItem(atPath: item.absolute, toPath: target)
            }
            if reports != "none", !isMissing { app.draggedOut(offered) }
        }
    }

    // MARK: Log out

    private func logOut() {
        RunLoop.main.perform(inModes: [.common]) {
            MainActor.assumeIsolated {
                guard let director = NSApp.delegate as? Director else { return }
                // The way of a log out; without the wait of macOS, which only it can start.
                _ = director.askToEnd(isLogOut: false)
            }
        }
    }

    // MARK: The state

    private var state: [String: Any] {
        let window = app.window
        var line: Any = NSNull()
        switch app.dropLine {
        case .places(let index): line = ["in": "places", "before": index + 1]
        case .favorites(let index): line = ["in": "favorites", "before": index + 1]
        case .workspaces(let index): line = ["in": "workspaces", "before": index + 1]
        case .pins(let id, let index):
            let number = (app.workspaces.firstIndex { $0.id == id } ?? 0) + 1
            line = ["in": "workspaces:\(number)", "before": index + 1]
        case nil: break
        }
        let root = app.mainWindow?.root
        return [
            "panes": ["left": pane(.left), "right": pane(.right)],
            "window": [
                "width": Int(app.mainWindow?.frame.width ?? 0), "sidebar": window.showsSidebar,
                "sidebarWidth": window.showsSidebar ? Int(root?.sidebar.frame.width ?? 0) : 0, "places": window.showsPlaces,
                "dropLine": line,
            ],
            "boat": [
                "items": app.boat.items.map {
                    ["path": $0.path.absolute, "byClaude": $0.isByClaude, "missing": app.boat.missing.contains($0.path)] as [String: Any]
                },
                "bytes": app.boat.bytes, "step": app.boat.depth.rawValue,
            ],
            "lower": lower,
            "sessions": app.claude.book.list.map { session in
                [
                    "name": session.title, "folder": session.folder?.absolute ?? NSNull(), "app": session.app ?? NSNull(),
                    "state": session.state.rawValue,
                ] as [String: Any]
            },
            "preview": preview, "quickLook": quickLook ?? NSNull(), "quickLookPanel": LookModel.inPanel ?? NSNull(), "theme": theme,
            "info": ["path": app.info.path?.absolute ?? NSNull(), "size": app.info.size ?? NSNull(), "counting": app.info.isCounting] as [String: Any],
            "compare": compare ?? NSNull(), "sync": sync ?? NSNull(),
            "lens": app.lens.name.map { ["name": $0.rawValue, "stays": app.lens.stays] as [String: Any] } ?? NSNull(),
            "git": [
                "branch": app.tab.git?.branch ?? NSNull(), "deleted": app.tab.git?.deleted ?? 0, "why": app.tab.gitSilence?.rawValue ?? NSNull(),
            ] as [String: Any],
            "duck": ducks,
            "folded": app.allSections.filter(app.isFolded).map(\.rawValue),
            "rowHeight": app.preferences.rowHeight.points,
        ]
    }

    private static func plugins(_ app: AppModel) async -> [String: Any] {
        let host = app.plugins.host
        var list: [[String: Any]] = []
        for info in app.plugins.list {
            let running = await host?.running(info.id)
            list.append([
                "id": info.id, "state": info.state.rawValue, "why": info.why?.rawValue ?? NSNull(), "reason": info.broken?.rawValue ?? NSNull(),
                "level": info.manifest?.level.rawValue ?? NSNull(), "contents": info.manifest?.contents ?? false, "running": running != nil,
                "pid": running.map { Int($0.pid) } ?? NSNull(), "memoryMB": running.map { Int($0.memory / 1_000_000) } ?? NSNull(), "faults": info.faults,
            ])
        }
        return [
            "on": app.claude.isOn(.pluginsOn), "sandbox": await host?.hasSandbox() ?? false, "timers": await host?.timers ?? 0, "watches": 0,
            "list": list,
        ]
    }

    // MARK: Compare, sync and the duck

    private var compare: [String: Any]? {
        guard app.comparing != nil || app.looksAlike != nil else { return nil }
        return [
            "offered": app.looksAlike != nil, "on": app.comparing != nil, "hidden": app.comparing?.comparison?.hidden ?? 0,
            "marks": (app.mainWindow?.root.compare.state ?? []).map { mark in
                ["name": mark.name, "what": mark.what, "y": Int(mark.y), "line": mark.hasLine] as [String: Any]
            },
        ]
    }

    private var sync: [String: Any]? {
        guard let ghost = app.ghosts?.ghost, let sync = ghost.plan.sync else { return nil }
        let counts = ghost.counts
        return [
            "from": sync.from.absolute, "to": sync.to.absolute, "extras": sync.extras, "new": counts.new, "changed": counts.updates,
            "extra": counts.extras, "newer": counts.newer, "hidden": counts.hidden, "unread": sync.unread.map(\.absolute),
        ]
    }

    private var ducks: [String] {
        let root = app.mainWindow?.root
        let isAtCopy = app.lastingRun?.hasDuck == true
        return Side.allCases.filter { app.isShown($0) && root?.panes[$0]?.showsDuck == true }.map(\.rawValue)
            + (isAtCopy && app.panel == .queue ? ["queue"] : []) + (isAtCopy ? ["status"] : [])
    }

    /// Every row in view, with what the marks and the lens say about it.
    private func marks(_ side: Side) -> [[String: Any]] {
        let tab = app.panes[side]!.tab
        guard let list = app.mainWindow?.root.panes[side]?.list, tab.view == .list else { return [] }
        let largest = app.largest(tab)
        return list.inView.map { entry, _ in
            let facts = app.facts(entry, in: tab, largest: largest)
            let isChanging = tab.marks.isChanging(entry.name)
            var cells: [String: Any] = [:]
            for shown in app.pluginColumns(tab) {
                switch app.cell(shown.part, entry, in: tab) {
                case .waiting: cells["\(shown.part.plugin).\(shown.part.name)"] = "waiting"
                case .value(let value?): cells["\(shown.part.plugin).\(shown.part.name)"] = Self.plain(value)
                case nil, .value(nil): cells["\(shown.part.plugin).\(shown.part.name)"] = NSNull()
                }
            }
            let strength = facts.age == nil ? 1 : app.strength(fading: facts.fading)
            return [
                "name": entry.name, "changed": tab.marks.strength(entry.name, at: app.now, reducesMotion: app.world.reducesMotion) > 0,
                "now": isChanging, "claude": isChanging && tab.marks.byClaude, "git": app.gitWord(entry, in: tab)?.rawValue ?? NSNull(),
                "bar": facts.bar ?? NSNull(), "age": facts.age ?? NSNull(), "strength": Int((strength * 100).rounded()), "plugin": cells,
            ]
        }
    }

    private static func plain(_ value: PluginValue) -> Any {
        switch value {
        case .text(let text): text
        case .number(let number): number
        case .date(let date): date.formatted(.iso8601)
        case .bool(let isOn): isOn
        }
    }

    // MARK: Previews and the theme

    private var preview: [String: Any] {
        // The part of the lower area with the preview in front.
        let half = app.lower.area.isShown ? app.lower.halves.firstIndex { $0.tab?.kind == .preview } : nil
        let width = half.flatMap { app.mainWindow?.root.lowerSizes.widths[$0] }
        var state = look(app.preview, isShown: width != nil)
        state["area"] = width != nil
        state["width"] = Int(width ?? 0)
        var pair: Any = NSNull()
        if case .compare = app.panel {
            let paths = app.compared.compactMap { $0.shown?.subject.path.absolute }
            if paths.count == 2 { pair = paths }
        }
        state["compare"] = pair
        return state
    }

    /// The floating window: Werf's own, or the one of macOS.
    private var quickLook: [String: Any]? {
        guard let look = app.look, let path = look.path else { return nil }
        var state = self.look(look.preview, isShown: true)
        state["path"] = path.absolute
        if look.ofMacOS == path { state["shows"] = PreviewShows.quickLook.rawValue }
        (state["area"], state["width"], state["compare"]) = (false, 0, NSNull())
        return state
    }

    private func look(_ model: PreviewModel, isShown: Bool) -> [String: Any] {
        guard isShown else {
            return [
                "path": NSNull(), "shows": PreviewShows.none.rawValue, "selected": 0, "playing": false,
                "filmstrip": ["names": [String](), "marked": NSNull(), "drawn": [String]()] as [String: Any],
            ]
        }
        let shown = model.shown
        var state: [String: Any] = [
            "path": shown?.subject.path.absolute ?? NSNull(), "shows": model.shows.rawValue, "selected": shown?.subject.count ?? 0,
            "playing": model.isPlaying,
            "filmstrip": [
                "names": model.film.map(\.name),
                "marked": model.wanted.flatMap { wanted in model.film.first { $0.id == wanted.entry.id }?.name } ?? NSNull(),
                "drawn": model.film.map { Thumbnails.shared.isKnown($0, at: app.tab.path($0)) ? "thumbnail" : "icon" },
            ] as [String: Any],
        ]
        var isCut = false
        var blocks: [String] = []
        var pictures: [[String: Any]] = []
        var colours: Any = NSNull()
        switch shown?.content {
        case .page(let page):
            blocks = page.blocks.map(\.rawValue)
            pictures = page.pictures.map { ["name": $0.name, "drawn": $0.image != nil] }
        case .code(_, _, let isTooLarge):
            if !isTooLarge, model.colours != nil {
                let tokens = ThemeStore.shared.values
                colours = ["keyword": tokens.codeKeyword.text, "text": tokens.codeText.text, "comment": tokens.codeComment.text]
            }
        case .text(_, let cut, _): isCut = cut
        case .table: break
        default: return state
        }
        state["text"] = app.mainWindow?.text(of: model) ?? ""
        (state["blocks"], state["pictures"], state["colours"]) = (blocks, pictures, colours)
        (state["plain"], state["cut"]) = (model.isPlain, isCut)
        return state
    }

    private var theme: [String: Any] {
        let values = ThemeStore.shared.values
        let contrast = app.mainWindow.map { Ruler.contrast(of: $0, and: [$0.settings]) } ?? 0
        return [
            "name": values.name.rawValue, "dark": values.isDark, "ownPicture": values.hasOwnPicture, "contrast": contrast,
            "tokens": values.tokens,
        ]
    }

    private var lower: [String: Any] {
        let isShown = app.lower.area.isShown
        let views = app.mainWindow?.root.lowerSizes
        return [
            "shown": isShown, "height": isShown ? Int(views?.height ?? 0) : 0,
            "halves": app.lower.halves.enumerated().map { number, half in
                [
                    "width": isShown ? Int(views?.widths[number] ?? 0) : 0,
                    "tabs": half.tabs.enumerated().map { index, tab in
                        var one = lowerTab(tab, isFront: index == half.front)
                        one["call"] = app.call(of: tab)?.rawValue ?? NSNull()
                        let glows = app.mainWindow?.root.lowerGlows[number] ?? []
                        one["glowMoves"] = glows.indices.contains(index) ? glows[index] ?? NSNull() : NSNull()
                        return one
                    },
                ] as [String: Any]
            },
        ]
    }

    private func lowerTab(_ tab: TermTab, isFront: Bool) -> [String: Any] {
        app.refreshProgram(tab)
        func lines(_ text: String?) -> [String] {
            (text ?? "").split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        }
        let state: String? = tab.kind == .terminal ? nil : tab.isLive ? app.state(of: tab)?.rawValue : "ended"
        let follows = tab.kind == .terminal && !tab.stays && Following.shells.contains(app.shellName)
        guard tab.kind.hasProgram else {
            var quiet: [String: Any] = [
                "kind": tab.kind.rawValue, "folder": NSNull(), "follows": false, "front": isFront, "program": NSNull(), "pid": NSNull(),
                "state": NSNull(), "screen": [String](), "text": [String](),
            ]
            if tab.kind == .preview {
                let isShown = isFront && app.lower.area.isShown
                quiet["path"] = isShown ? app.preview.shown?.subject.path.absolute ?? NSNull() : NSNull()
                quiet["shows"] = isShown ? app.preview.shows.rawValue : PreviewShows.none.rawValue
            }
            return quiet
        }
        return [
            "kind": tab.kind.rawValue, "folder": tab.folder.absolute, "follows": follows, "front": isFront,
            "title": app.title(of: tab), "program": tab.program ?? NSNull(), "pid": tab.process.map { Int($0.pid) } ?? NSNull(), "state": state ?? NSNull(),
            "screen": lines(tab.screen?.visibleText), "text": lines(tab.screen?.lastText(200)),
        ]
    }

    private func pane(_ side: Side) -> [String: Any] {
        guard app.isShown(side) else { return ["shown": false] }
        let pane = app.panes[side]!
        let tab = pane.tab
        let view = app.mainWindow?.root.panes[side]
        let isActive = app.active == side
        return [
            "zip": tab.zip?.absolute ?? NSNull(), "changedCount": tab.marks.since == nil ? 0 : tab.marks.visit.count ?? tab.marks.visit.names.count,
            "marks": marks(side), "shown": true, "active": isActive, "folder": tab.isTrash ? "Trash" : tab.folder.absolute,
            "tabs": pane.tabs.enumerated().map { index, tab in
                [
                    "folder": tab.isTrash ? "Trash" : tab.folder.absolute, "front": index == pane.front, "id": tab.id,
                    "owner": tab.owner == nil ? "user" : "claude",
                    "sort": ["column": tab.order.column.rawValue, "ascending": tab.order.ascending], "selected": tab.selected.map(\.name),
                ] as [String: Any]
            },
            "width": Int(view?.frame.width ?? 0), "strength": Int(((view?.list.strength ?? 1) * 100).rounded()),
            "titleBold": isActive, "headerColoured": isActive, "pathHighlight": view?.pathCount ?? 0,
            "columns": app.shownColumns(tab).map(\.rawValue),
            "sort": ["column": tab.order.column.rawValue, "ascending": tab.order.ascending],
            "rows": tab.state == .ready ? tab.count : 0, "selected": tab.selected.map(\.name),
            "view": tab.view.rawValue, "group": tab.group.rawValue,
            "groups": tab.groups.map { group in ["title": group.title, "names": tab.rows[group.rows].map(\.name)] as [String: Any] },
            "iconSize": app.preferences.iconSize,
            "columnsOpen": tab.view == .columns ? tab.columnTabs.map(\.folder.absolute) : [],
        ]
    }
}
#endif
