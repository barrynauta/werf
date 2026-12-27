import CoreServices
import Foundation

/// Tells which folders changed, joined for 0.2 seconds (6.3).
public final class FolderWatcher: @unchecked Sendable {
    // The stream is only used on the queue.
    private var stream: FSEventStreamRef?
    private var watched: Set<String> = []
    private let queue = DispatchQueue(label: "be.nauta.werf.events", qos: .userInitiated)
    private let onChange: @Sendable ([String]) -> Void

    public init(onChange: @escaping @Sendable ([String]) -> Void) { self.onChange = onChange }

    deinit { if let stream { Self.end(stream) } }

    /// The moment now in the events of macOS. Take it before a folder is read, so that no change
    /// falls between the reading and the watching.
    public static var moment: UInt64 { FSEventsGetCurrentEventId() }

    /// Watches these folders, with everything below them, in place of the ones before. What
    /// changed after `moment` is told too.
    public func watch(_ folders: Set<String>, since moment: UInt64? = nil) {
        let start = min(moment ?? .max, Self.moment)
        queue.async { [self] in
            if folders == watched, moment == nil { return }
            watched = folders
            if let old = stream.map(Old.init) {
                // It still holds back what happened in the last moment, so it goes on for a while.
                queue.asyncAfter(deadline: .now() + 1) { [self] in withExtendedLifetime(self) { Self.end(old.stream) } }
            }
            stream = nil
            guard !folders.isEmpty else { return }
            var context = FSEventStreamContext()
            context.info = Unmanaged.passUnretained(self).toOpaque()
            let callback: FSEventStreamCallback = { _, info, count, paths, flags, _ in
                guard let info else { return }
                let watcher = Unmanaged<FolderWatcher>.fromOpaque(info).takeUnretainedValue()
                let names = unsafeBitCast(paths, to: NSArray.self) as? [String] ?? []
                // One event only says that the past is told.
                let real = names.prefix(count).enumerated().filter { flags[$0.offset] & UInt32(kFSEventStreamEventFlagHistoryDone) == 0 }
                guard !real.isEmpty else { return }
                watcher.onChange(real.map { $0.element.count > 1 && $0.element.hasSuffix("/") ? String($0.element.dropLast()) : $0.element })
            }
            let flags = kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagWatchRoot
            guard
                let new = FSEventStreamCreate(
                    nil, callback, &context, folders.sorted() as CFArray,
                    start, 0.2, FSEventStreamCreateFlags(flags))
            else { return }
            FSEventStreamSetDispatchQueue(new, queue)
            FSEventStreamStart(new)
            stream = new
        }
    }

    private struct Old: @unchecked Sendable { let stream: FSEventStreamRef }

    private static func end(_ stream: FSEventStreamRef) {
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
    }
}
