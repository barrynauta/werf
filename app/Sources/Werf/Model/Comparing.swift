import AppKit
import WerfCore
import WerfSystem

// Comparing the two folders, and making one like the other (US-35, US-36). The rules are in the core; here
// is when they are asked, and what a click on a mark does.

/// The comparison that is in view, with what the panes showed before.
struct ComparingFolders {
    /// How a pane was before; it goes back to that unless the user went on in it.
    struct Before {
        var tab: TabModel
        var folder: ItemPath
        var view: PaneViewKind
        var columnsFrom: ItemPath?
        var filter: String
    }
    var before: [Side: Before]
    /// Nothing until the two lists were compared for the first time.
    var comparison: Comparison?
    /// The marks in the order of the lists.
    var marks: [Comparison.Mark] = []
    /// A click right after the button, as the second one of a double click, is for no mark.
    var began = ContinuousClock.now

    func has(_ side: Side, _ tab: TabModel) -> Bool {
        before[side].map { $0.tab === tab && $0.folder == tab.folder } ?? false
    }
}

extension AppModel {
    /// The two folders by their names, with the folder around them when the names are the same.
    func names(_ left: ItemPath, _ right: ItemPath) -> (left: String, right: String) {
        let own = (name(of: left), name(of: right))
        guard own.0 == own.1 else { return own }
        func long(_ folder: ItemPath) -> String {
            folder.isRoot || folder.parent.isRoot ? ItemName.visible(folder.absolute) : "\(name(of: folder.parent)) / \(name(of: folder))"
        }
        return (long(left), long(right))
    }

    // MARK: Compare

    /// The Trash and a zip cannot be compared: nothing can be copied into them.
    var compareObstacle: Message? {
        let tabs = Side.allCases.map { panes[$0]!.tab }
        if comparing != nil { return nil }
        if tabs.contains(where: \.isTrash) { return Message("trash.noNew") }
        if tabs.contains(where: \.isFlat) { return Message("flat.noCompare") }
        return tabs.contains { $0.zip != nil } ? Message("zip.readOnly") : nil
    }

    /// The button on the divider and the command. The second time takes the marks away.
    func compareFolders() {
        if comparing != nil { return stopComparing() }
        Task {
            guard await bothPanes() else { return }
            let tabs = [Side.left: panes[.left]!.tab, .right: panes[.right]!.tab]
            if tabs[.left]!.real == tabs[.right]!.real { return say("cmp.sameFolder") }
            #if WERF_TEST
            Probe.begin(.compared)
            #endif
            comparing = ComparingFolders(
                before: tabs.mapValues { .init(tab: $0, folder: $0.folder, view: $0.view, columnsFrom: $0.columnsFrom, filter: $0.filter) })
            if bar != nil { closeBar() }
            for tab in tabs.values {
                if !tab.filter.isEmpty { tab.filter = "" }
                if tab.view == .list { tab.arrange(listRules) } else { setView(.list, of: tab, isOfUser: false) }
            }
            markInHand = nil
            compareAgain()
            write(LogLine(time: now, kind: "compare", result: .done))
        }
    }

    /// The hidden pane comes back with its folder (AC26). Answers whether both can be compared.
    private func bothPanes() async -> Bool {
        if !window.showsSecondPane { toggleSecondPane() }
        let tabs = Side.allCases.map { panes[$0]!.tab }
        for _ in 0..<500 where tabs.contains(where: { $0.state == .new || $0.state == .loading || $0.openings > 0 }) {
            try? await Task.sleep(for: .milliseconds(10))
        }
        return tabs.allSatisfy { $0.state == .ready }
    }

    func stopComparing() {
        guard let old = comparing else { return }
        comparing = nil
        markInHand = nil
        if area == .compare { area = Area(active) }
        for (side, before) in old.before {
            let tab = before.tab
            // Where the user went on, that counts.
            guard panes[side]!.tab === tab, tab.folder == before.folder, tab.view == .list, tab.filter.isEmpty else { continue }
            tab.filter = before.filter
            if before.view == .list { tab.arrange(listRules) } else { setView(before.view, of: tab, isOfUser: false) }
            if before.view == .columns, let from = before.columnsFrom, from != tab.folder {
                tab.columnsFrom = from
                chooseView(of: tab, tab.folder, tab.entries, FolderMemory(), .reload)
            }
        }
    }

    /// Follows the two lists: whether they look alike, and the marks while they are in view (AC1, AC16).
    func followCompare() {
        let tabs = [panes[.left]!.tab, panes[.right]!.tab]
        let isBoth = window.showsSecondPane
        _ = (tabs.map(\.folder), tabs.map(\.entries), tabs.map(\.state), tabs.map(\.view), tabs.map(\.filter), tabs.map(\.order))
        _ = (window.showsHidden, preferences.compareButton)
        if let comparing {
            let isSame = isBoth && comparing.has(.left, tabs[0]) && comparing.has(.right, tabs[1])
            if !isSame || tabs.contains(where: { $0.view != .list || !$0.filter.isEmpty }) { return stopComparing() }
        }
        compareAgain()
    }

    private struct Answer: Sendable {
        var alike: Int?
        var comparison: Comparison?
        var marks: [Comparison.Mark] = []
    }

    private func compareAgain() {
        lanes["compare"].run { [weak self] () -> (Answer, [ItemPath])? in
            guard let self else { return nil }
            let tabs = [panes[.left]!.tab, panes[.right]!.tab]
            let isOn = comparing != nil
            guard window.showsSecondPane, tabs.allSatisfy({ $0.state == .ready && !$0.isTrash && !$0.isFlat && !$0.showsFlat && $0.zip == nil }), tabs[0].real != tabs[1].real,
                isOn || preferences.compareButton
            else { return (Answer(), tabs.map(\.folder)) }
            let (left, right, order) = (tabs[0].entries, tabs[1].entries, tabs[0].order)
            let (showsHidden, offers) = (window.showsHidden, preferences.compareButton)
            // Either side can get the copy, so one disk that does not tell capitals apart is enough.
            let tellsCapitals = tabs.allSatisfy { $0.disk?.tellsCapitals == true }
            let answer = await offMain {
                var answer = Answer()
                if offers { answer.alike = Comparison.sameNames(left, right, tellsCapitals: tellsCapitals, showsHidden: showsHidden) }
                guard isOn else { return answer }
                let comparison = Comparison(left, right, tellsCapitals: tellsCapitals, showsHidden: showsHidden)
                answer.comparison = comparison
                let marks = comparison.marks.filter { $0.what != .unread }
                let known = Dictionary(marks.map { ($0.id, $0) }) { first, _ in first }
                // The keys go through the marks in the order of the rows.
                let entries = marks.map { mark in
                    var entry = mark.left ?? mark.right!
                    entry.place = ItemPath.root.appending(mark.id.replacing("/", with: ":"))
                    return (entry, mark.id)
                }
                let ids = Dictionary(entries.map { ($0.0.id, $0.1) }) { first, _ in first }
                answer.marks = Listing.sorted(entries.map(\.0), by: order).compactMap { ids[$0.id].flatMap { known[$0] } }
                return answer
            }
            return (answer, tabs.map(\.folder))
        } then: { [weak self] found in
            guard let self, let (answer, folders) = found, folders == [panes[.left]!.tab.folder, panes[.right]!.tab.folder] else { return }
            if looksAlike != answer.alike { looksAlike = answer.alike }
            guard comparing != nil, let comparison = answer.comparison else { return }
            if comparing?.comparison != comparison { comparing?.comparison = comparison }
            if comparing?.marks != answer.marks { comparing?.marks = answer.marks }
            if let markInHand, !answer.marks.contains(where: { $0.id == markInHand }) { self.markInHand = nil }
            if area == .compare, answer.marks.isEmpty { area = Area(active) }
            #if WERF_TEST
            Probe.applied(.compared)
            #endif
        }
    }

    /// The line at the bottom about the comparison.
    var compareLine: [Message] {
        guard let comparison = comparing?.comparison else { return [] }
        var parts: [Message] = []
        if comparison.isSame {
            parts.append(Message("cmp.same"))
        } else {
            parts.append(Message("cmp.result", ["n": texts.number(comparison.onlyHere), "m": texts.number(comparison.differing)]))
            parts.append(Message("cmp.names"))
        }
        if comparison.hidden > 0 { parts.append(Message(texts.key("cmp.hidden", comparison.hidden), ["n": texts.number(comparison.hidden)])) }
        for mark in comparison.marks where mark.what == .unread {
            parts.append(Message("cmp.unread", ["name": ItemName.visible(mark.name), "reason": texts["reason.noAccess"]]))
        }
        return parts
    }

    // MARK: The marks

    /// What a mark says when it is in hand (SC2).
    func text(of mark: Comparison.Mark) -> Message {
        let folders = names(panes[.left]!.tab.folder, panes[.right]!.tab.folder)
        let name = ItemName.visible(mark.name)
        if mark.what != .differs {
            let isLeft = mark.what == .onlyLeft
            return Message("cmp.only", ["name": name, "folder": isLeft ? folders.left : folders.right, "other": isLeft ? folders.right : folders.left])
        }
        let isLeft = active == .left
        let (here, there) = isLeft ? (mark.left, mark.right) : (mark.right, mark.left)
        var details: [String] = []
        if here?.kind != there?.kind {
            details.append([here, there].compactMap { $0?.kindName }.joined(separator: ", "))
        } else if here?.size != there?.size {
            details.append(texts["cmp.size", ["size": texts.size(here?.size ?? 0), "otherSize": texts.size(there?.size ?? 0)]])
        }
        if let newer = mark.newer, newer != .same {
            details.append(texts["cmp.newer", ["folder": newer == .left ? folders.left : folders.right]])
        }
        return Message(
            "cmp.differs",
            ["name": name, "details": details.joined(separator: ", "), "folder": isLeft ? folders.left : folders.right,
             "other": isLeft ? folders.right : folders.left])
    }

    /// A click, or Enter. An item that the other side misses goes there at once; one that differs shows
    /// ghost files, from the active pane to the other one.
    func press(_ mark: Comparison.Mark) {
        // The button "Compare" goes down when the marks come, so the second click of a double click could land on a mark.
        let isSecondClick = NSApp.currentEvent.map { $0.type == .leftMouseUp && $0.clickCount > 1 } ?? false
        guard let comparing, !isSecondClick || ContinuousClock.now - comparing.began > .seconds(NSEvent.doubleClickInterval), mayStart() else { return }
        let from: Side = mark.what == .onlyLeft ? .left : mark.what == .onlyRight ? .right : active
        guard let entry = from == .left ? mark.left : mark.right else { return }
        let (source, target) = (panes[from]!.tab, panes[from.other]!.tab)
        let folder = target.folder
        let note = RunNote(
            action: "action.copy", kind: .copy, names: [entry.name], folder: folder,
            done: Message("msg.copied", ["what": texts.what([entry.name]), "folder": name(of: folder)]))
        Task { await perform(Request(.copy, [source.path(entry)], to: folder, origin: .divider), note) }
    }

    /// Up and Down through the marks; the row comes into view.
    func moveMark(_ distance: Int) {
        guard let marks = comparing?.marks, !marks.isEmpty else { return }
        let here = marks.firstIndex { $0.id == markInHand }
        let next = here.map { min(max($0 + distance, 0), marks.count - 1) } ?? (distance > 0 ? 0 : marks.count - 1)
        showsHand = true
        markInHand = marks[next].id
        if marks[next].left != nil { panes[.left]!.tab.reveal = marks[next].left?.id }
        if marks[next].right != nil { panes[.right]!.tab.reveal = marks[next].right?.id }
    }

    func pressMarkInHand() {
        guard let mark = comparing?.marks.first(where: { $0.id == markInHand }) else { return }
        press(mark)
    }

    // MARK: Make the same (US-36)

    /// Asks which folder is right. The active one is chosen beforehand (SCREENS 9.7).
    func makeSame() {
        guard mayStart() else { return }
        Task {
            guard await bothPanes() else { return }
            let (left, right) = (panes[.left]!.tab, panes[.right]!.tab)
            if left.real == right.real { return say("cmp.sameFolder") }
            let folders = (left.folder, right.folder)
            if left.real.isInside(right.real) { return notice("sync.inside", ["folder": name(of: folders.0)]) }
            if right.real.isInside(left.real) { return notice("sync.inside", ["folder": name(of: folders.1)]) }
            askDirection(names(folders.0, folders.1), toRight: active == .left) { [weak self] toRight in
                self?.sync(from: toRight ? folders.0 : folders.1, to: toRight ? folders.1 : folders.0)
            }
        }
    }

    private func sync(from: ItemPath, to: ItemPath) {
        let note = RunNote(
            action: "action.sync", kind: .copy, names: [to.name], folder: to, done: Message("sync.done", ["folder": name(of: to)]), isSync: true)
        Task { await perform(.sync(from: from, to: to), note) }
    }

    /// Why no plan of a sync was made. Answers whether there were words for it.
    func tellSync(_ error: WerfError, _ request: Request) -> Bool {
        guard request.action == .sync, let from = request.source, let to = request.to else { return false }
        switch (error.code, error.detail) {
        case (.refusedSource, .intoItself): notice("sync.inside", ["folder": error.path.map(name) ?? name(of: to)])
        case (.refusedSource, .alreadyThere): say("cmp.sameFolder")
        case (.gone, _) where error.path == from: notice("sync.sourceGone", ["folder": name(of: from)])
        default: return false
        }
        return true
    }

    /// The same for a plan that was in view: its folder went away before Enter (US-36/AC22).
    func tellSync(_ error: any Error, _ sync: SyncFacts?) -> Bool {
        guard let sync, (error as? WerfError)?.detail == .sourceGone else { return false }
        notice("sync.sourceGone", ["folder": name(of: sync.from)])
        return true
    }

    /// The switch in the ghost line. It is about this plan only, and off in every new one.
    func toggleExtras() { ghosts?.ghost.movesExtras.toggle() }
}
