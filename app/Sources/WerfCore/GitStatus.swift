import Foundation

/// The word of git at an item, the most important one last (US-39).
public enum GitWord: String, Codable, Sendable, Comparable, CaseIterable {
    case new, added, renamed, changed, conflict

    public var textKey: String { "git.\(rawValue)" }
    public static func < (one: GitWord, other: GitWord) -> Bool {
        allCases.firstIndex(of: one)! < allCases.firstIndex(of: other)!
    }
}

/// Why there is nothing to show of git.
public enum GitSilence: String, Codable, Sendable {
    case none, missing, slow, failed, cloud
    public var textKey: String { "git.\(rawValue)" }
}

/// What git says about one folder.
public struct GitStatus: Equatable, Sendable {
    /// Nothing without a branch, as in the middle of a rebase.
    public var branch: String?
    /// Where git keeps what it knows of this repository, to hear when that changes.
    public var repository: String?
    /// How many files below the folder were deleted.
    public var deleted = 0
    /// The words by the name in the folder. A folder has the most important word inside it.
    public var words: [String: GitWord] = [:]

    /// Reads the answer of `git status --porcelain=v2 --branch -z`. Its names count from the top of
    /// the repository, and `prefix` is the place of the folder in it, with a `/` at its end. Nothing when
    /// this is no such answer: whatever stands there as git is not trusted (NAT-18).
    public init?(_ output: Data, prefix: String) {
        var isAnswer = false
        var fields = output.split(separator: 0, omittingEmptySubsequences: false)[...]
        while let field = fields.popFirst() {
            guard let kind = field.first else { continue }
            // Bytes, for an accent at the start of a name joins the space before it in a text.
            let line = String(decoding: field.prefix(200), as: UTF8.self)
            switch kind {
            case UInt8(ascii: "#"):
                // Git always names the branch, also when there is no commit yet.
                if line.hasPrefix("# branch.head ") {
                    isAnswer = true
                    let name = Self.name(field, after: 2)
                    branch = name == "(detached)" ? nil : name
                }
            case UInt8(ascii: "1"):
                guard Self.isItem(field, 9) else { return nil }
                add(Self.name(field, after: 8), Self.word(line), prefix)
            case UInt8(ascii: "2"):
                // After it comes the name that the file had.
                guard Self.isItem(field, 10), fields.popFirst()?.isEmpty == false else { return nil }
                add(Self.name(field, after: 9), Self.word(line), prefix)
            case UInt8(ascii: "u"):
                guard Self.isItem(field, 11) else { return nil }
                add(Self.name(field, after: 10), .conflict, prefix)
            case UInt8(ascii: "?"):
                guard field.count > 2, field.starts(with: Data("? ".utf8)) else { return nil }
                add(Self.name(field, after: 1), .new, prefix)
            case UInt8(ascii: "!"): break
            default: return nil
            }
        }
        guard isAnswer else { return nil }
    }

    /// Whether a line has all its fields, with the two letters of git in the second one.
    private static func isItem(_ line: Data, _ count: Int) -> Bool {
        let fields = line.split(separator: UInt8(ascii: " "), maxSplits: count - 1, omittingEmptySubsequences: false)
        return fields.count == count && fields[0].count == 1 && fields[1].count == 2 && fields[1].allSatisfy(Data(".MTADRCU".utf8).contains)
            && !fields[count - 1].isEmpty
    }

    /// The name is the last field and can have spaces in it itself.
    private static func name(_ line: Data, after count: Int) -> String {
        line.split(separator: UInt8(ascii: " "), maxSplits: count, omittingEmptySubsequences: false).last.map { String(decoding: $0, as: UTF8.self) } ?? ""
    }

    /// Two letters: what is ready for the next commit, and what is in the folder. Nothing means that
    /// the file is deleted.
    private static func word(_ line: String) -> GitWord? {
        let letters = Array(line.dropFirst(2).prefix(2))
        guard letters.count == 2 else { return .changed }
        if letters[1] == "D" || letters[0] == "D" && letters[1] == "." { return nil }
        // With more than one the most important word counts.
        if letters.contains("M") || letters.contains("T") { return .changed }
        if letters.contains("R") || letters.contains("C") { return .renamed }
        return letters.contains("A") ? .added : .changed
    }

    private mutating func add(_ path: String, _ word: GitWord?, _ prefix: String) {
        // Bytes, for a character that joins the slash would hide it. The parts are compared as texts, for
        // git and the disk can keep an accent in another form.
        func parts(_ text: String) -> [String] { text.utf8.split(separator: UInt8(ascii: "/")).map { String(Substring($0)) } }
        let (all, top) = (parts(path), parts(prefix))
        if all.count <= top.count {
            // The folder itself, or one around it, is new, so everything in it is.
            if word == .new, top.starts(with: all) { isAllNew = true }
            return
        }
        guard all.starts(with: top) else { return }
        let below = all.dropFirst(top.count)
        if word == nil { deleted += 1 }
        // A deleted file is not in the list itself, but the folder that held it changed.
        guard word != nil || below.count > 1 else { return }
        let name = below[below.startIndex]
        var found = word ?? .changed
        if let old = words[name] {
            // New and changed files together say that the folder changed (AC15).
            found = max(old, found)
        }
        words[name] = found
    }

    /// The folder lies in one that git does not know at all.
    public private(set) var isAllNew = false

    public func word(_ name: String) -> GitWord? { words[name] ?? (isAllNew && name != ".git" ? .new : nil) }
}

/// How Werf asks git, in one place, so that no call can forget what keeps it quiet (6.10). What a
/// repository says in its own settings is not trusted: it can name programs that git would start.
public enum GitCall {
    /// Before every command: no lock is taken, no page of a pager, and no program of the repository runs.
    static let safe = [
        "--no-optional-locks", "--no-pager", "--literal-pathspecs", "-c", "core.fsmonitor=false", "-c", "core.hooksPath=/dev/null",
        "-c", "status.renames=true",
    ]

    /// Reads which filters the settings name. This runs nothing.
    public static func filters(in folder: String) -> [String] {
        ["-C", folder] + safe + ["config", "--name-only", "--includes", "-z", "--get-regexp", "^filter\\."]
    }

    /// The top of the repository and the place of the folder in it.
    public static func place(of folder: String) -> [String] {
        ["-C", folder] + safe + ["rev-parse", "--show-prefix", "--is-inside-work-tree"]
    }

    /// Every filter that the settings name gets nothing to run. Submodules are left out, for each has
    /// settings of its own.
    public static func status(in folder: String, filters output: Data) -> [String] {
        ["-C", folder] + safe + switchedOff(output)
            + ["status", "--porcelain=v2", "--branch", "-z", "--untracked-files=normal", "--ignore-submodules=all", "--", "."]
    }

    static func switchedOff(_ output: Data) -> [String] {
        let names = filterNames(output)
        return names.filter { !$0.contains("=") }.flatMap { name in off.flatMap { ["-c", "filter.\(name).\($0.key)=\($0.value)"] } }
    }

    private static func filterNames(_ output: Data) -> [String] {
        var names: [String] = []
        for key in output.split(separator: 0) {
            let key = String(decoding: key, as: UTF8.self)
            // The name of a filter can have dots itself: filter.<name>.clean
            guard key.lowercased().hasPrefix("filter."), let dot = key.lastIndex(of: "."), key.index(key.startIndex, offsetBy: 7) <= dot else { continue }
            let name = String(key[key.index(key.startIndex, offsetBy: 7)..<dot])
            if !names.contains(name) { names.append(name) }
        }
        return names
    }

    private static let off: [(key: String, value: String)] = [("clean", ""), ("process", ""), ("smudge", ""), ("required", "false")]

    /// Settings of the shell that would send git to another place or let it ask something.
    public static func environment(_ own: [String: String], filters output: Data = Data()) -> [String: String] {
        var clean = own.filter { !$0.key.hasPrefix("GIT_") }
        // The option `-c` ends the name of a setting at the first "=", so a filter with one in its name
        // is switched off by the way that takes every name.
        let settings = filterNames(output).filter { $0.contains("=") }.flatMap { name in off.map { ("filter.\(name).\($0.key)", $0.value) } }
        if !settings.isEmpty { clean["GIT_CONFIG_COUNT"] = String(settings.count) }
        for (index, setting) in settings.enumerated() {
            clean["GIT_CONFIG_KEY_\(index)"] = setting.0
            clean["GIT_CONFIG_VALUE_\(index)"] = setting.1
        }
        clean["GIT_TERMINAL_PROMPT"] = "0"
        clean["GIT_OPTIONAL_LOCKS"] = "0"
        // A repository can say that parts of it are elsewhere. Git would then fetch them with a program
        // that the repository names. Nothing is fetched, and no way to another place is open: the second
        // line also holds for a git that does not know the first.
        clean["GIT_NO_LAZY_FETCH"] = "1"
        clean["GIT_ALLOW_PROTOCOL"] = ""
        clean["LC_ALL"] = "C"
        return clean
    }

    /// Longer than this nobody waits (AC9).
    public static let limit = 10.0
}
