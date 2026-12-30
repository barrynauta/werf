import Foundation
import WerfCore
import WerfSystem

// Which cloud files stay on this Mac (US-27). macOS does the work; a drive that does not offer
// something makes the command grey, with the reason.

extension AppModel {
    enum CloudAction { case keep, remove }

    /// Whether an item is in a cloud drive, by its place.
    func isInCloud(_ path: ItemPath) -> Bool { drive(of: path) != nil }
    func drive(of path: ItemPath) -> CloudDrive? { clouds.first { path.isInside($0.folder) } }

    /// The selected files of a cloud drive.
    var selectionIsInCloud: Bool { tab.selected.contains { isInCloud(tab.path($0)) } }

    func isKept(_ path: ItemPath) -> Bool { !keptFiles.isEmpty && keptFiles.contains(path) }

    func readKept() {
        let kept = FolderMemory.keptOffline(data[.folders])
        if kept != keptFiles { keptFiles = kept }
    }

    /// Asks macOS what it can do with the selected files. Nothing is downloaded for that.
    func readCloudFacts() {
        let tab = tab
        let paths = tab.selected.filter { !$0.standsAbove }.map(tab.path).filter(isInCloud)
        guard !paths.isEmpty else {
            if !cloudFacts.isEmpty { cloudFacts = [:] }
            return
        }
        let world = world
        lanes["cloud facts"].run {
            await world.cloudFacts(paths)
        } then: { [weak self] in if self?.cloudFacts != $0 { self?.cloudFacts = $0 } }
    }

    /// Why an action cannot be done with a file. An answer that is not there yet is no reason.
    private func why(_ action: CloudAction, _ entry: FolderEntry, _ path: ItemPath, _ facts: CloudFacts?) -> Message? {
        guard let drive = drive(of: path), !entry.standsAbove else { return Message("cloud.why.notCloud") }
        guard let facts else { return action == .remove && entry.isOnlineOnly ? Message("cloud.why.already") : nil }
        switch action {
        case .keep: return facts.offersKeep ? nil : Message("cloud.why.drive", ["drive": drive.name])
        case .remove:
            if !facts.offersRemove { return Message("cloud.why.drive", ["drive": drive.name]) }
            if facts.isOnlineOnly { return Message("cloud.why.already") }
            return facts.isUploaded ? nil : Message("cloud.why.notUploaded")
        }
    }

    /// Grey only when nothing in the selection can be done (P2).
    func cloudObstacle(_ action: CloudAction) -> Message? {
        let tab = tab
        let selected = tab.selected
        guard !selected.isEmpty else { return Message("msg.selectFirst") }
        var first: Message?
        for entry in selected {
            let path = tab.path(entry)
            guard let why = why(action, entry, path, cloudFacts[path]) else { return nil }
            first = first ?? why
        }
        return first
    }

    func keepOffline() { change(.keep) }
    func removeDownload() { change(.remove) }

    func stopKeeping() {
        let paths = tab.selectedPaths.filter(isKept)
        change(.folders) { document, now in for path in paths { FolderMemory.keep(path, false, in: &document, now: now) } }
    }

    private func change(_ action: CloudAction) {
        let tab = tab
        let items = tab.selected.map { ($0, tab.path($0)) }
        guard !items.isEmpty else { return }
        Task {
            // What macOS says now counts, not what it said when the menu opened.
            let facts = await world.cloudFacts(items.filter { !$0.0.standsAbove && isInCloud($0.1) }.map(\.1))
            var done: [ItemPath] = []
            var left: [Report.Row] = []
            for (entry, path) in items {
                var reason = why(action, entry, path, facts[path])
                if reason == nil { reason = action == .keep ? await keep(path, facts[path]) : await remove(path) }
                if let reason {
                    left.append(Report.Row(name: ItemName.visible(entry.name), place: path, text: texts[reason]))
                } else {
                    done.append(path)
                }
            }
            write(LogLine(time: now, kind: "cloud", result: .done, count: done.count))
            if !left.isEmpty { write(LogLine(time: now, kind: "cloud", result: .failed, count: left.count)) }
            for path in done { reloadTabs(with: path) }
            readCloudFacts()
            guard left.isEmpty else {
                panel = .report(
                    Report(title: Message("cloud.partFailed", ["n": texts.number(done.count), "m": texts.number(left.count)]), rows: left))
                return
            }
            say(action == .keep ? "cloud.kept" : "cloud.removed", ["what": texts.what(done.map(\.name))])
        }
    }

    private func keep(_ path: ItemPath, _ facts: CloudFacts?) async -> Message? {
        if facts?.isOnlineOnly == true {
            if world.isOffline { return Message("cloud.why.noNetwork") }
            guard await fetch(path) else { return Message("reason.notDownloaded") }
        }
        change(.folders) { FolderMemory.keep(path, true, in: &$0, now: $1) }
        return nil
    }

    private func remove(_ path: ItemPath) async -> Message? {
        do {
            try await world.removeDownload(path)
        } catch {
            // It may have changed since the check; else the reason is the error of macOS itself.
            if await world.cloudFacts([path])[path]?.isUploaded == false { return Message("cloud.why.notUploaded") }
            let code = (error as? WerfError)?.code.rawValue ?? "\((error as NSError).domain) \((error as NSError).code)"
            return Message("reason.unknown", ["code": code])
        }
        if isKept(path) { change(.folders) { FolderMemory.keep(path, false, in: &$0, now: $1) } }
        return nil
    }

    /// Downloads a file, and says so when that takes a while.
    private func fetch(_ path: ItemPath) async -> Bool {
        let about = "download-\(path.text)"
        let telling = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(1)) } catch { return }
            self?.notice("msg.downloading", ["name": ItemName.visible(path.name)], about: about)
        }
        defer {
            telling.cancel()
            closeNotice(about: about)
        }
        return (try? await files.download(path, check: {})) != nil
    }

    /// macOS took away the download of a file that must stay: it comes back while its folder is in view.
    func bringBackKept(_ tab: TabModel) {
        guard !keptFiles.isEmpty, !world.isOffline else { return }
        for entry in tab.entries where entry.isOnlineOnly {
            let path = tab.path(entry)
            guard isKept(path), bringingBack.insert(path).inserted else { continue }
            Task {
                let isBack = await fetch(path)
                write(LogLine(time: now, kind: "cloud", result: isBack ? .done : .failed, count: 1))
                // One that failed waits for the next time that the network comes, or for a new start.
                guard isBack else { return }
                bringingBack.remove(path)
                reloadTabs(with: path)
            }
        }
    }

    func networkChanged() {
        preview.lookAgain()
        guard !world.isOffline else { return }
        bringingBack = []
        for tab in shownFolders { bringBackKept(tab) }
    }
}
