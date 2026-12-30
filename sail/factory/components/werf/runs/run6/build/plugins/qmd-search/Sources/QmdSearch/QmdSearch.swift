import Foundation
import PluginKit

/// Its texts: `qmd.*` of the texts of Werf (D33).
enum Texts {
    static let name = "qmd Search"
    static let about = "Searches your qmd index and lists the notes it finds."
    static let title = "qmd"
    static let label = "Search"
    static let missing = "qmd is not installed"
    static let failed = "qmd stopped with an error"
}

/// With a test folder everything is about that folder: also the home of the manifest, and the only qmd is
/// the stand-in of the test.
private let test = ProcessInfo.processInfo.environment["WERF_TEST_FOLDER"].map { URL(filePath: $0) }
private let home = test?.appending(path: "home").path ?? NSHomeDirectory()

public let plugin = Plugin(
    Manifest(
        // qmd keeps its index in this folder, and SQLite makes files next to the index also when it only reads (README.md).
        id: "qmd-search", name: Texts.name, version: "1.0.0", level: .open, writes: ["\(home)/.cache/qmd"], about: Texts.about,
        kinds: [.source(name: "search", title: Texts.title, asks: Texts.label)])
) { _, call in
    let words = (call.input ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    guard !words.isEmpty else { return .hits([]) }
    guard let qmd = test.map({ standIn($0) }) ?? installed(home) else { return .cannot(Texts.missing) }
    return search(words, with: qmd)
}

/// `programs.qmd` of the `test.json` of a test, and nothing else.
func standIn(_ folder: URL) -> String? {
    guard let data = try? Data(contentsOf: folder.appending(path: "test.json")), let facts = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
        let path = (facts["programs"] as? [String: Any])?["qmd"] as? String, FileManager.default.isExecutableFile(atPath: path)
    else { return nil }
    return path
}

/// Where Homebrew, npm and bun put programs.
private func places(_ home: String) -> [String] { ["/opt/homebrew/bin", "/usr/local/bin", "\(home)/.bun/bin", "\(home)/.local/bin", "\(home)/.npm-global/bin"] }

func installed(_ home: String) -> String? {
    places(home).map { "\($0)/qmd" }.first { FileManager.default.isExecutableFile(atPath: $0) }
}

/// The words go as one argument, never through a shell.
func search(_ words: String, with qmd: String) -> Answer {
    let given = words.hasPrefix("-") ? ["search", "--json", "-n", "50", "--", words] : ["search", words, "--json", "-n", "50"]
    guard let (output, code) = run(qmd, given) else { return .cannot(Texts.missing) }
    var roots: [String: String?] = [:]
    func root(_ collection: String) -> String? {
        if let known = roots[collection] { return known }
        let found = run(qmd, ["collection", "show", collection]).flatMap { folder($0.output) }
        roots[collection] = found
        return found
    }
    let hits = hits(output, root: root)
    return code != 0 && hits.isEmpty ? .cannot(Texts.failed) : .hits(hits)
}

/// The hits in what qmd says: JSON with a path in each hit, or a path on each line. A path of the form
/// `qmd://collection/a.md` gets the folder of its collection. The same file stands once.
func hits(_ output: String, root: (String) -> String?) -> [Answer.Hit] {
    var hits: [Answer.Hit] = []
    var seen: Set<String> = []
    func add(_ path: String, _ title: String?) {
        guard let real = real(path, root), seen.insert(real).inserted, hits.count < 5_000 else { return }
        hits.append(.init(path: real, title: title.flatMap { $0.isEmpty ? nil : String($0.prefix(200)) }))
    }
    if let json = try? JSONSerialization.jsonObject(with: Data(output.utf8)) {
        let fields = json as? [String: Any]
        for hit in json as? [Any] ?? fields?["results"] as? [Any] ?? fields?["items"] as? [Any] ?? [] {
            if let path = hit as? String { add(path, nil) }
            guard let hit = hit as? [String: Any], let path = ["path", "file", "filepath"].lazy.compactMap({ hit[$0] as? String }).first else { continue }
            add(path, hit["title"] as? String)
        }
        return hits
    }
    for line in output.split(whereSeparator: \.isNewline) {
        let line = line.trimmingCharacters(in: .whitespaces)
        // The whole line is a path, or one of its fields is.
        if line.hasPrefix("/") || line.hasPrefix("qmd://") { add(line, nil) }
        else if let field = line.split(separator: ",").map({ $0.trimmingCharacters(in: .init(charactersIn: " \"")) }).first(where: { $0.hasPrefix("/") || $0.hasPrefix("qmd://") }) { add(field, nil) }
    }
    return hits
}

private func real(_ path: String, _ root: (String) -> String?) -> String? {
    if path.hasPrefix("/") { return path }
    guard path.hasPrefix("qmd://") else { return nil }
    let parts = path.dropFirst("qmd://".count).split(separator: "/", maxSplits: 1).map(String.init)
    guard parts.count == 2, let folder = root(parts[0]) else { return nil }
    return "\(folder)/\(parts[1])"
}

/// The folder in what qmd says of a collection: the first path that is a folder.
private func folder(_ output: String) -> String? {
    for line in output.split(whereSeparator: \.isNewline) {
        guard let start = line.firstIndex(of: "/") else { continue }
        let path = line[start...].trimmingCharacters(in: .init(charactersIn: " /\"'")).isEmpty ? "/" : "/" + line[start...].trimmingCharacters(in: .init(charactersIn: " /\"'"))
        var isFolder: ObjCBool = false
        if FileManager.default.fileExists(atPath: path, isDirectory: &isFolder), isFolder.boolValue { return path }
    }
    return nil
}

/// Runs qmd and gives what it writes. It stays in the group of the plugin, so Werf ends both.
private func run(_ program: String, _ arguments: [String]) -> (output: String, code: Int32)? {
    let process = Process()
    process.executableURL = URL(filePath: program)
    process.arguments = arguments
    var environment = ProcessInfo.processInfo.environment
    // qmd is a script: its own folder comes first, for the program that runs it stands there as well.
    environment["PATH"] = ([(program as NSString).deletingLastPathComponent] + places(home) + ["/usr/bin", "/bin"]).joined(separator: ":")
    process.environment = environment
    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = FileHandle.nullDevice
    process.standardInput = FileHandle.nullDevice
    guard (try? process.run()) != nil else { return nil }
    let data = (try? pipe.fileHandleForReading.readToEnd()) ?? Data()
    process.waitUntilExit()
    return (String(decoding: data, as: UTF8.self), process.terminationStatus)
}
