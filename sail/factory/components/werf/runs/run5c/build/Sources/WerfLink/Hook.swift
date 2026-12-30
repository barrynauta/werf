import Darwin
import Foundation
import WerfCore
import WerfSystem

/// A hook of Claude Code. Whatever happens, it ends with code 0, prints nothing and is quick, so that
/// Claude goes on also when Werf is away, slow or broken (5.5).
enum Hook {
    static func run() -> Never {
        let start = ContinuousClock.now
        end(after: Link.patienceBefore)
        // The report has the whole text of an edit in it, so it may be long, but not endless.
        guard let data = try? FileHandle.standardInput.read(upToCount: 64_000_000), let report = HookReport(hook: data) else { exit(0) }
        switch report.event {
        case .preToolUse: break
        case .sessionEnd: end(after: Link.patienceAtEnd - (.now - start))
        default: end(after: Link.patienceAfter - (.now - start))
        }
        guard let werf = Place.connect() else { exit(0) }
        var message = LinkMessage(kind(report))
        message.report = report
        message.session = report.session
        guard werf.send(message), let reply = werf.read(LinkReply.self), let order = reply.copy else { exit(0) }
        // Only into Werf's own folder of versions, whoever asks (C2).
        guard Place.isVersionFolder(order.target) else {
            var refused = LinkMessage(.copied)
            refused.copied = CopyOutcome(id: order.id, end: .failed)
            werf.send(refused)
            exit(0)
        }
        var copied = LinkMessage(.copied)
        copied.copied = CopyMaker.make(order)
        werf.send(copied)
        // Werf answers when it has it in its list. Only then may the tool go on.
        _ = werf.readLine()
        exit(0)
    }

    private static func kind(_ report: HookReport) -> LinkMessage.Kind {
        let isKept = report.editsFile || report.runsCommand
        switch report.event {
        case .preToolUse where isKept: return .before
        case .postToolUse where isKept, .postToolUseFailure where isKept: return .after
        default: return .state
        }
    }

    /// Ends at once when the time is over. Werf then sees that the copy did not come, and removes it.
    private static func end(after time: Duration) {
        Thread.detachNewThread {
            usleep(UInt32(max(time / .microseconds(1), 0)))
            _exit(0)
        }
    }
}
