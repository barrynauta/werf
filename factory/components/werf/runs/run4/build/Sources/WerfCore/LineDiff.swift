import Foundation

/// The differences of a text file line by line (6.6, SC13).
public struct LineDiff: Equatable, Sendable {
    public enum Mark: Equatable, Sendable { case same, old, new, gap }
    public struct Line: Equatable, Sendable, Identifiable {
        public var id: Int
        public var mark: Mark
        public var text: String
    }

    public static let largest = 1_000_000
    /// Unchanged lines that are shown around a change.
    static let around = 3
    /// Above this work the middle part is shown as all old and then all new.
    static let mostWork = 4_000_000

    public private(set) var lines: [Line] = []

    public init(old: String, new: String) {
        let old = old.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let new = new.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        var start = 0
        while start < old.count, start < new.count, old[start] == new[start] { start += 1 }
        var end = 0
        while end < old.count - start, end < new.count - start, old[old.count - 1 - end] == new[new.count - 1 - end] { end += 1 }
        var all: [(Mark, String)] = old[..<start].map { (.same, $0) }
        all += Self.middle(Array(old[start..<(old.count - end)]), Array(new[start..<(new.count - end)]))
        all += old[(old.count - end)...].map { (.same, $0) }
        lines = Self.shortened(all)
    }

    /// The text of a file, or nothing when it is no text.
    public static func text(_ data: Data) -> String? {
        data.contains(0) ? nil : String(data: data, encoding: .utf8)
    }

    private static func middle(_ old: [String], _ new: [String]) -> [(Mark, String)] {
        guard !old.isEmpty, !new.isEmpty, old.count * new.count <= mostWork else {
            return old.map { (.old, $0) } + new.map { (.new, $0) }
        }
        // The longest common part, from the end so that it reads forward.
        let width = new.count + 1
        var table = [Int32](repeating: 0, count: (old.count + 1) * width)
        for i in old.indices.reversed() {
            for j in new.indices.reversed() {
                table[i * width + j] =
                    old[i] == new[j] ? table[(i + 1) * width + j + 1] + 1 : max(table[(i + 1) * width + j], table[i * width + j + 1])
            }
        }
        var answer: [(Mark, String)] = []
        var (i, j) = (0, 0)
        while i < old.count || j < new.count {
            if i < old.count, j < new.count, old[i] == new[j] {
                answer.append((.same, old[i]))
                i += 1
                j += 1
            } else if i < old.count, j == new.count || table[(i + 1) * width + j] >= table[i * width + j + 1] {
                answer.append((.old, old[i]))
                i += 1
            } else {
                answer.append((.new, new[j]))
                j += 1
            }
        }
        return answer
    }

    private static func shortened(_ all: [(Mark, String)]) -> [Line] {
        let changes = all.indices.filter { all[$0].0 != .same }
        guard !changes.isEmpty else { return [] }
        var shown = Set<Int>()
        for index in changes { shown.formUnion(max(index - around, 0)...min(index + around, all.count - 1)) }
        var lines: [Line] = []
        var last = -1
        for index in shown.sorted() {
            if index != last + 1 { lines.append(Line(id: lines.count, mark: .gap, text: "")) }
            lines.append(Line(id: lines.count, mark: all[index].0, text: all[index].1))
            last = index
        }
        return lines
    }
}
