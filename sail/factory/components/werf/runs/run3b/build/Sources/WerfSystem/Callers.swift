import Darwin
import Foundation
import WerfCore

/// Finds out who calls Werf (6.4).
public struct CallerCheck: Sendable {
    /// The processes that Werf started in its tabs.
    public var tabs: Set<Int32> = []
    /// Names that count as Claude Code in the test build only.
    public var testNames: Set<String> = []
    /// Where the helper stands in a build without a signature; only a test sets it.
    public var helperPath: String?

    public init() {}

    public func isClaude(_ pid: Int32) -> Bool {
        if !testNames.isEmpty, let name = Processes.name(pid), testNames.contains(name) { return true }
        return Signatures.isClaudeCode(pid)
    }

    /// The program that started the helper, or nothing when the call is refused at once.
    public func caller(_ peer: (pid: Int32, user: uid_t, token: Data)) -> Caller? {
        guard peer.user == getuid(), isHelper(peer), let helper = Processes.facts(peer.pid),
            let above = Processes.facts(helper.parent), above.pid > 1, above.user == getuid()
        else { return nil }
        let kind: Caller.Kind = isClaude(above.pid) ? .claude : .unknown(Processes.name(above.pid) ?? "?")
        return Caller(key: above.key, kind: kind, isInTab: isInTab(above.pid))
    }

    private func isHelper(_ peer: (pid: Int32, user: uid_t, token: Data)) -> Bool {
        if Signatures.isHelper(peer.token) { return true }
        guard let helperPath, !Signatures.isSigned else { return false }
        return Processes.path(peer.pid) == helperPath
    }

    /// Whether the user opened it in a tab: up to the shell of the tab there is no other Claude.
    public func isInTab(_ pid: Int32) -> Bool {
        if tabs.contains(pid) { return true }
        for facts in Processes.above(pid) {
            if tabs.contains(facts.pid) { return true }
            if isClaude(facts.pid) { return false }
        }
        return false
    }
}
