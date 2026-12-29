import Darwin
import Foundation
import Synchronization
import WerfCore

/// A line of output, as JSON or as text.
protocol OutputLine: Encodable {
    var text: String { get }
}

/// Writes whole lines to stdout at once, so that a line is out before a stop or a hold.
final class Output: Sendable {
    let isJSON: Bool
    private let lock = Mutex(())

    init(isJSON: Bool) { self.isJSON = isJSON }

    func print(_ line: some OutputLine) {
        guard isJSON else { return write(line.text) }
        if let data = try? WerfJSON.encode(line) { write(String(decoding: data, as: UTF8.self)) }
    }

    func print(_ event: RunEvent) {
        switch event {
        case .state(let line): print(line)
        case .downloading: break  // no disk of this program has online only files
        case .item(let run, let item): print(ItemLine(run: run, item: item))
        case .progress(let line): print(line)
        case .call(let line): print(line)
        case .held(let line): print(line)
        case .result(let line): print(line)
        }
    }

    private func write(_ text: String) {
        lock.withLock { _ in Self.write(text + "\n", to: STDOUT_FILENO) }
    }

    static func error(_ text: String) { write(text + "\n", to: STDERR_FILENO) }

    private static func write(_ text: String, to file: Int32) {
        var rest = Array(text.utf8)[...]
        while !rest.isEmpty {
            let count = rest.withUnsafeBytes { Darwin.write(file, $0.baseAddress, $0.count) }
            if count <= 0 { return }
            rest = rest.dropFirst(count)
        }
    }

    // MARK: Lines that only this program has

    /// A change of state of one item: the fields of the item with the type and the run.
    struct ItemLine: OutputLine {
        var run: RunID?
        var item: ItemResult

        private enum CodingKeys: CodingKey { case type, run }

        func encode(to encoder: any Encoder) throws {
            try item.encode(to: encoder)
            var values = encoder.container(keyedBy: CodingKeys.self)
            try values.encode("state", forKey: .type)
            try values.encode(run, forKey: .run)
        }

        var text: String { item.text }
    }

    struct Refused: OutputLine {
        var type = "refused"
        var `do`: String?
        var run: RunID?
        var reason: ErrorCode
        var detail: ErrorDetail?
        var item: ItemPath?
        /// How much room is needed, when that is known.
        var bytes: Int64?

        init(_ error: WerfError, do command: String? = nil, run: RunID? = nil) {
            self.do = command
            self.run = run
            reason = error.code
            detail = error.detail
            item = error.path
            bytes = error.bytes
        }

        var text: String { "refused: \(reason.rawValue)" + (item.map { " \($0.visible)" } ?? "") }
    }

    struct NotUnderstood: OutputLine {
        var type = "error"
        var reason = ErrorCode.notUnderstood
        var message: String
        var text: String { message }
    }

    /// One name that is not the same in the two folders of `compare`.
    struct Difference: OutputLine {
        var type = "difference"
        var name: String
        var what: Comparison.What
        var newer: Comparison.Newer?

        init(name: String, what: Comparison.What, newer: Comparison.Newer?) { (self.name, self.what, self.newer) = (name, what, newer) }

        var text: String { "\(what.rawValue): \(ItemPath.root.appending(name).visible)" + (newer.map { " (newer: \($0.rawValue))" } ?? "") }
    }

    struct Counts: OutputLine {
        var type = "counts"
        var onlyLeft: Int
        var onlyRight: Int
        var differs: Int
        var unread: Int
        var hidden: Int

        init(_ comparison: Comparison) {
            (onlyLeft, onlyRight) = (comparison.count(.onlyLeft), comparison.count(.onlyRight))
            (differs, unread, hidden) = (comparison.count(.differs), comparison.count(.unread), comparison.hidden)
        }

        var text: String {
            "only left: \(onlyLeft), only right: \(onlyRight), different: \(differs), not compared: \(unread), hidden: \(hidden)"
        }
    }

    /// An entry of the list of recent moves.
    struct Move: OutputLine {
        var entry: MoveEntry

        private enum CodingKeys: CodingKey { case type, name }

        func encode(to encoder: any Encoder) throws {
            try entry.encode(to: encoder)
            var values = encoder.container(keyedBy: CodingKeys.self)
            try values.encode("move", forKey: .type)
            try values.encode(entry.source.name, forKey: .name)
        }

        var text: String {
            let places = "\(entry.source.visible) -> \(entry.target.visible)"
            return "\(entry.id)  \(entry.time.formatted(.iso8601))  \(entry.kind.rawValue)  \(places)"
        }
    }

    struct Cleared: OutputLine {
        var type = "cleared"
        var text: String { "The list is empty." }
    }

    struct TrashItem: OutputLine {
        var type = "trashItem"
        var disk: ItemPath
        var name: String
        var path: ItemPath
        var kind: ItemKind
        var size: Int64

        init(_ entry: TrashKeeper.Entry) {
            disk = entry.disk
            name = entry.name
            path = entry.path
            kind = entry.kind
            size = entry.size
        }

        var text: String { "\(path.visible)  \(size) bytes" }
    }

    /// The number of items and their size, of one disk or of all.
    struct TrashTotal: OutputLine {
        var type: String
        var disk: ItemPath?
        var items: Int
        var bytes: Int64

        init(disk: ItemPath?, _ entries: [TrashKeeper.Entry]) {
            type = disk == nil ? "trashTotal" : "trashDisk"
            self.disk = disk
            items = entries.count
            bytes = entries.reduce(0) { $0 + $1.size }
        }

        var text: String { "\(disk.map { "disk \($0.visible)" } ?? "all disks"): \(items) items, \(bytes) bytes" }
    }

    struct Question: OutputLine {
        var type = "question"
        var items: Int
        var bytes: Int64
        var text: String { "Delete \(items) items (\(bytes) bytes) for good? This cannot be undone. Use --confirm." }
    }

    struct StateReport: OutputLine {
        var type = "state"
        var unfinishedRuns: Int
        var moves: Int
        var text: String { "unfinished runs: \(unfinishedRuns), recent moves: \(moves)" }
    }
}

/// Control and direction characters are shown by their code (NAT-18).
private func shown(_ text: String) -> String {
    text.unicodeScalars.map { scalar in
        switch scalar.properties.generalCategory {
        case .control, .format, .lineSeparator, .paragraphSeparator: "\\u{\(String(scalar.value, radix: 16))}"
        default: String(scalar)
        }
    }.joined()
}

extension ItemPath {
    var visible: String { shown(text) }
}

extension Plan: OutputLine {
    var text: String {
        let lines = steps.map { step in
            var line = "\(step.n)  \(step.kind.rawValue)  "
            line += [step.source, step.target].compactMap { $0?.visible }.joined(separator: " -> ")
            if let clash = step.clash {
                line += "  clash with \(clash.with.rawValue): \(clash.offers.map(\.rawValue).joined(separator: ", "))"
            }
            return line
        }
        let notes = warnings.map { "warning: \($0.code.rawValue) \(($0.disk ?? $0.item)?.visible ?? $0.name.map(shown) ?? "")" }
            + (sync?.staying ?? []).compactMap(\.source).map { "extra, stays: \($0.visible)" }
        return (["plan \(id)" + (showGhosts ? ", shown first" : "")] + lines + notes).joined(separator: "\n")
    }
}

extension ItemResult {
    var text: String {
        var line = "\(n)  \(state.rawValue)  "
        line += [source, target ?? trashedTo].compactMap { $0?.visible }.joined(separator: " -> ")
        if let reason { line += "  \(reason.rawValue)" }
        if let detail { line += " (\(detail.rawValue))" }
        if let found { line += "  \(found.rawValue)" }
        if !notKept.isEmpty { line += "  not kept: \(notKept.map(\.rawValue).joined(separator: ", "))" }
        if let keptAs { line += "  kept as \(keptAs.visible)" }
        if let refused { line += "  refused: \(refused.map { "\(shown($0.name)) (\($0.reason.rawValue))" }.joined(separator: ", "))" }
        if let left { line += "  left: \(left.map(\.visible).joined(separator: ", "))" }
        return line
    }
}

extension RunResult: OutputLine {
    var text: String {
        let failed = items.filter { $0.state != .done }.map(\.text)
        let done = items.count { $0.state == .done }
        return (["\(state.rawValue): \(done) of \(items.count) items done, \(bytes) bytes"] + failed)
            .joined(separator: "\n")
    }
}

extension Call: OutputLine {
    var text: String { "call \(n)  \(call.rawValue)  \(path.visible)" + (bytes.map { "  \($0) bytes" } ?? "") }
}

extension RunEvent.State: OutputLine {
    var text: String { "run \(state.rawValue)" + (reason.map { ": \($0.rawValue)" } ?? "") }
}

extension RunEvent.Progress: OutputLine {
    var text: String { "\(done) of \(of) items, \(bytes) bytes" }
}

extension RunEvent.Held: OutputLine {
    var text: String { "held at \(at)" }
}

extension DataFiles.Report: OutputLine {
    var text: String { "\(file): \(state.rawValue), \(entries) entries" }
}
