#if WERF_TEST
import AppKit
import WerfCore
import WerfSystem

/// Measures inside the app from the key or click to the drawn result (5.9).
enum Probe {
    enum What: String { case ready, folderShown, selected, barShown, filterShown, ghostsShown }
    static var witness: Witness?
    private static var started: [What: TimeInterval] = [:]
    private static var applied: Set<What> = []
    private static var wasReady = false

    private static var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    static func begin(_ what: What) {
        if started[what] != nil, !applied.contains(what), what != .folderShown { return }
        var start = now
        if let event = NSApp.currentEvent, [.keyDown, .leftMouseDown, .leftMouseUp].contains(event.type), now - event.timestamp < 1 {
            start = event.timestamp
        }
        started[what] = start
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
            case "state": world.witness.note("done", ["id": id, "state": state])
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
        board.writeObjects(items.map { $0.url as NSURL })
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
                    "tabs": half.tabs.enumerated().map { index, tab in lowerTab(tab, isFront: index == half.front) },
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
        return [
            "kind": tab.kind.rawValue, "folder": tab.folder.absolute, "follows": follows, "front": isFront,
            "program": tab.program ?? NSNull(), "pid": tab.process.map { Int($0.pid) } ?? NSNull(), "state": state ?? NSNull(),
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
            "shown": true, "active": isActive, "folder": tab.isTrash ? "Trash" : tab.folder.absolute,
            "tabs": pane.tabs.enumerated().map { index, tab in
                [
                    "folder": tab.isTrash ? "Trash" : tab.folder.absolute, "front": index == pane.front, "id": tab.id,
                    "owner": tab.owner == nil ? "user" : "claude",
                    "sort": ["column": tab.order.column.rawValue, "ascending": tab.order.ascending], "selected": tab.selected.map(\.name),
                ] as [String: Any]
            },
            "width": Int(view?.frame.width ?? 0), "strength": Int(((view?.list.strength ?? 1) * 100).rounded()),
            "titleBold": isActive, "headerColoured": isActive, "pathHighlight": view?.pathCount ?? 0,
            "columns": tab.columns.map(\.rawValue),
            "sort": ["column": tab.order.column.rawValue, "ascending": tab.order.ascending],
            "rows": tab.state == .ready ? tab.rows.count : 0, "selected": tab.selected.map(\.name),
        ]
    }
}
#endif
