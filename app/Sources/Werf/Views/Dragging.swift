import AppKit
import UniformTypeIdentifiers
import WerfCore

/// Reads what a drag brings, and tells where it came from (6.12).
enum DropReader {
    static let place = NSPasteboard.PasteboardType("be.nauta.werf.place")
    static let favorite = NSPasteboard.PasteboardType("be.nauta.werf.favorite")
    static let workspace = NSPasteboard.PasteboardType("be.nauta.werf.workspace")
    /// A tab of the lower area, and one of a pane, on their way to another place in the row.
    static let lowerTab = NSPasteboard.PasteboardType("be.nauta.werf.lowerTab")
    static let paneTab = NSPasteboard.PasteboardType("be.nauta.werf.paneTab")
    /// An item in a zip that is open in a pane. Only Werf understands it.
    static let zip = NSPasteboard.PasteboardType("be.nauta.werf.zip.drag")
    private static let finder = NSPasteboard.PasteboardType("com.apple.finder.node")

    static var types: [NSPasteboard.PasteboardType] {
        [.fileURL, .URL, zip] + NSFilePromiseReceiver.readableDraggedTypes.map { NSPasteboard.PasteboardType($0) }
    }

    static func item(_ path: ItemPath) -> NSPasteboardItem {
        let item = NSPasteboardItem()
        item.setString(path.absolute, forType: zip)
        return item
    }

    /// A tab that is dragged, with its own picture under the pointer.
    static func tab(_ id: String, _ type: NSPasteboard.PasteboardType, _ button: Press) -> NSDraggingItem {
        let writer = NSPasteboardItem()
        writer.setString(id, forType: type)
        let item = NSDraggingItem(pasteboardWriter: writer)
        item.setDraggingFrame(button.frame, contents: button.picture)
        return item
    }

    static func files(_ board: NSPasteboard) -> [ItemPath] {
        let options: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
        let urls = board.readObjects(forClasses: [NSURL.self], options: options) as? [URL] ?? []
        return urls.compactMap { ItemPath($0.standardizedFileURL) }
    }

    static func sender(_ drag: any NSDraggingInfo) -> Request.Sender {
        if drag.draggingSource is ListView { return .werf }
        let types = drag.draggingPasteboard.types ?? []
        return types.contains(finder) ? .finder : .other
    }

    static func payload(_ drag: any NSDraggingInfo) -> DropPayload {
        let board = drag.draggingPasteboard
        var payload = DropPayload(from: sender(drag))
        if payload.from != .werf { payload.app = NSWorkspace.shared.frontmostApplication?.localizedName ?? "" }
        if let list = drag.draggingSource as? ListView {
            payload.files = list.dragged
            return payload
        }
        payload.files = files(board)
        if !payload.files.isEmpty { return payload }
        let promises = board.readObjects(forClasses: [NSFilePromiseReceiver.self]) as? [NSFilePromiseReceiver] ?? []
        payload.promises = promises.map(MacPromise.init)
        payload.hasAddress = promises.isEmpty && board.canReadObject(forClasses: [NSURL.self])
        return payload
    }

    /// Whether there are files in it now, not only a promise of some.
    static func hasFiles(_ drag: any NSDraggingInfo) -> Bool {
        if let list = drag.draggingSource as? ListView { return !list.dragged.isEmpty }
        return drag.draggingPasteboard.canReadObject(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true])
    }

    /// Where only the place of an item is taken, and the item stays.
    static func link(_ drag: any NSDraggingInfo) -> NSDragOperation {
        [.link, .copy, .generic, .move].first(where: drag.draggingSourceOperationMask.contains) ?? []
    }

    static var key: Request.Key {
        let flags = NSEvent.modifierFlags
        return flags.contains(.option) ? .option : flags.contains(.command) ? .command : .none
    }

    /// The answer to a drag that is over a place where it can land. The pointer shows a plus for a
    /// copy. macOS limits the answers with the keys, so another one is given when it must.
    static func operation(_ drag: any NSDraggingInfo, onto folder: ItemPath, _ app: AppModel) -> NSDragOperation {
        let mask = drag.draggingSourceOperationMask
        let sender = sender(drag)
        var wanted = NSDragOperation.copy
        let isFromZip = (drag.draggingSource as? ListView)?.dragged.first.flatMap(app.zip(of:)) != nil
        if isFromZip {
            wanted = .copy
        } else if folder == .trashList {
            wanted = .move
        } else if sender != .other {
            let items = (drag.draggingSource as? ListView)?.dragged ?? files(drag.draggingPasteboard)
            if app.isMove(items, to: folder, key: key, from: sender) { wanted = .move }
        }
        if mask.contains(wanted) { return wanted }
        return [.copy, .move, .generic, .link].first(where: mask.contains) ?? []
    }
}

/// An item that another application writes when Werf asks for it.
final class MacPromise: Promise {
    private let receiver: NSFilePromiseReceiver
    private static let queue = Foundation.OperationQueue()
    private nonisolated static let patience = 30.0

    init(_ receiver: NSFilePromiseReceiver) { self.receiver = receiver }

    var names: [String] {
        if !receiver.fileNames.isEmpty { return receiver.fileNames }
        return receiver.fileTypes.map { type in "file.\(UTType(type)?.preferredFilenameExtension ?? "dat")" }
    }

    /// Waits until every file is there. An application that writes nothing for 30 seconds gave up.
    func deliver(into folder: URL) async throws {
        let expected = max(receiver.fileTypes.count, 1)
        let (news, feed) = AsyncStream.makeStream(of: Bool.self)
        receiver.receivePromisedFiles(atDestination: folder, options: [:], operationQueue: Self.queue) { @Sendable _, error in
            feed.yield(error == nil)
        }
        let watching = Task.detached {
            var size: Int64 = -1
            var last = ContinuousClock.now
            while !Task.isCancelled {
                try await Task.sleep(for: .milliseconds(500))
                let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.fileSizeKey])) ?? []
                let new = files.reduce(Int64(files.count)) { total, file in
                    total + Int64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
                }
                if new != size {
                    size = new
                    last = .now
                }
                if ContinuousClock.now - last > .seconds(Self.patience) { feed.yield(false) }
            }
        }
        defer { watching.cancel() }
        var arrived = 0
        for await came in news {
            guard came else { throw WerfError(.nothingReceived) }
            arrived += 1
            if arrived == expected { return }
        }
    }
}
