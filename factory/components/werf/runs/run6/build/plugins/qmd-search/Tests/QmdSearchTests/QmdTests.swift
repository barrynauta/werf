import Foundation
import Testing
import PluginKit
import PluginTestHost
@testable import QmdSearch

private let built = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../build/qmd-search").standardized

@Test func readsWhatQmdSays() {
    let root = { (name: String) -> String? in name == "notes" ? "/n" : nil }
    #expect(hits(##"[{"docid":"#a1","score":0.9,"file":"qmd://notes/x/a.md","title":"A"},{"file":"/b.md"},{"file":"/b.md"},{"file":"qmd://other/c.md"}]"##, root: root)
        == [.init(path: "/n/x/a.md", title: "A"), .init(path: "/b.md", title: nil)])
    #expect(hits(#"{"results":["/a.md"]}"#, root: root) == [.init(path: "/a.md", title: nil)])
    #expect(hits("/a, b.md\n#a1,0.9,qmd://notes/c.md,\"text\"\n\nNo more\n", root: root) == [.init(path: "/a, b.md", title: nil), .init(path: "/n/c.md", title: nil)])
    #expect(hits("No results found.", root: root).isEmpty)
}

/// The stand-in is a script, for an open plugin may start programs. The real qmd is never used.
private func host(_ script: String?) throws -> TestHost {
    let host = try TestHost(built)
    var programs: [String: Any] = [:]
    if let script {
        let file = host.files.appending(path: "qmd")
        try Data("#!/bin/sh\n\(script)\n".utf8).write(to: file)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
        programs["qmd"] = file.path
    }
    try JSONSerialization.data(withJSONObject: ["programs": programs]).write(to: host.files.appending(path: "test.json"))
    host.environment = ["WERF_TEST_FOLDER": host.files.path]
    return host
}

@Test func searchesWithTheStandIn() throws {
    let host = try host(#"printf '%s\n' "$@" > "$WERF_PLUGIN_DATA/words"; echo '[{"file":"/a/b.md","title":"B"}]'"#)
    let answer = try host.source("search", "two words; $(touch x)")
    #expect((answer["items"] as? [[String: Any]])?.first?["path"] as? String == "/a/b.md")
    #expect(try String(contentsOf: host.own.appending(path: "words"), encoding: .utf8) == "search\ntwo words; $(touch x)\n--json\n-n\n50\n")
    _ = try host.source("search", "-x")
    #expect(try String(contentsOf: host.own.appending(path: "words"), encoding: .utf8).hasSuffix("--\n-x\n"))
    #expect((try host.source("search")["items"] as? [Any])?.isEmpty == true)
}

@Test func findsTheFolderOfACollection() throws {
    let host = try host(#"if [ "$1" = collection ]; then echo "Path: $(dirname "$0")"; else echo '[{"file":"qmd://notes/a.md"}]'; fi"#)
    let answer = try host.source("search", "x")
    #expect(((answer["items"] as? [[String: Any]])?.first?["path"] as? String)?.hasSuffix("/\(host.folder.lastPathComponent)/files/a.md") == true)
}

@Test func saysWhatIsWrong() throws {
    #expect(try host(nil).source("search", "x")["reason"] as? String == "qmd is not installed")
    #expect(try host("exit 3").source("search", "x")["reason"] as? String == "qmd stopped with an error")
}

@Test func isOpenAndNamesItsFolder() throws {
    let manifest = try TestHost(built).manifest
    #expect(manifest["level"] as? String == "open")
    #expect((manifest["writes"] as? [String])?.map { $0.hasSuffix("/.cache/qmd") } == [true])
}
