import Dispatch
import WerfCore

/// Hears of macOS when a process ends, or starts another, so that nobody has to look again and again.
public final class ProcessWatch {
    private let source: any DispatchSourceProcess

    /// `changed` is called on the main queue, also when the process was gone already.
    public init(_ pid: Int32, _ events: DispatchSource.ProcessEvent, changed: @escaping @MainActor @Sendable () -> Void) {
        source = DispatchSource.makeProcessSource(identifier: pid, eventMask: events, queue: .main)
        source.setEventHandler { MainActor.assumeIsolated { changed() } }
        source.resume()
    }

    deinit { source.cancel() }
}
