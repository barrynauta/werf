import AppKit
import WerfCore
import WerfSystem

/// An item that another application makes only when it is dropped, such as a mail attachment.
protocol Promise: Sendable {
    var names: [String] { get }
    /// Writes the item in the folder; throws when it does not come.
    func deliver(into folder: URL) async throws
}

/// What a drag brings, from Werf itself or from another application (6.12).
struct DropPayload {
    var files: [ItemPath] = []
    var promises: [any Promise] = []
    var hasAddress = false
    var from = Request.Sender.werf
    /// The other application, for the messages.
    var app = ""
    var isEmpty: Bool { files.isEmpty && promises.isEmpty && !hasAddress }
}

enum DropTarget: Equatable {
    case folder(ItemPath)
    case line(DropLine)
}

extension AppModel {
    /// Takes a drop. Returns when the ghost files show, the run is in the queue, or Werf refused.
    func receive(_ payload: DropPayload, onto target: DropTarget, key: Request.Key = .none) async {
        if let first = payload.files.first, zip(of: first) != nil, case .line = target { return say("zip.readOnly") }
        switch target {
        case .line(let line):
            for (offset, item) in payload.files.enumerated() { await add(item, line, offset) }
            if payload.files.isEmpty { say(line.refusal) }
        case .folder(let folder):
            if isInZip(folder) { return say("zip.readOnly") }
            if !payload.promises.isEmpty {
                await receive(payload.promises, from: payload.app, into: folder)
            } else if !payload.files.isEmpty {
                await drop(payload.files, on: folder, key: key, from: payload.from, app: payload.from == .other ? payload.app : nil)
            } else if payload.hasAddress {
                say("msg.notAFile")
            }
        }
    }

    private func add(_ item: ItemPath, _ line: DropLine, _ offset: Int) async {
        switch line {
        case .places(let index): await addPlace(item, at: index + offset)
        case .favorites(let index): await addFavorite(item, at: index + offset)
        case .workspaces, .pins: break
        }
    }

    private func receive(_ promises: [any Promise], from app: String, into folder: ItemPath) async {
        await recovery?.value
        guard mayStart() else { return }
        guard folder != .trashList else { return say("trash.noNew") }
        let missing = Counter()
        do {
            let delivery = try await queue.receive(
                promises.flatMap(\.names), from: app, into: folder, by: UserGesture()
            ) { place in
                await missing.add(Self.deliver(promises, into: place))
            }
            await drop(delivery.items, on: folder, from: .other, app: app, delivery: delivery)
            if missing.count > 0 { notice("msg.nothingArrived", ["app": app]) }
        } catch let error as WerfError where error.code == .nothingReceived {
            notice("msg.nothingArrived", ["app": app])
        } catch {
            report(error, about: promises.first?.names.first ?? app)
        }
    }

    private final class Counter {
        var count = 0
        func add(_ more: Int) { count += more }
    }

    /// Answers how many did not come.
    private static func deliver(_ promises: [any Promise], into place: ItemPath) async -> Int {
        var missing = 0
        for promise in promises {
            do { try await promise.deliver(into: place.url) } catch { missing += 1 }
        }
        return missing
    }

    // MARK: Dragging out

    /// The other application has the files now. An online only file comes in while it reads it, and
    /// Werf shows that; whatever the application reports, Werf deletes and lists nothing (6.12).
    func draggedOut(_ items: [ItemPath]) {
        let files = files
        for item in items {
            Task { if await offMain({ files.isOnlineOnly(item) }) { _ = await bringIn(item) } }
        }
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            for tab in frontTabs { reload(tab) }
        }
    }

    func bringIn(_ item: ItemPath) async -> Bool {
        let name = ItemName.visible(item.name)
        let about = "download-\(item.text)"
        notice("msg.downloading", ["name": name], about: about)
        defer { for tab in frontTabs { reload(tab) } }
        do {
            try await files.download(item, check: {})
            closeNotice(about: about)
            return true
        } catch {
            notice("msg.downloadFailed", ["name": name], about: about)
            return false
        }
    }
}

extension DropLine {
    var refusal: Message {
        switch self {
        case .places: Message("places.onlyFolders")
        case .favorites: Message("side.favoriteOnlyFolders")
        case .workspaces, .pins: Message("")
        }
    }
}
