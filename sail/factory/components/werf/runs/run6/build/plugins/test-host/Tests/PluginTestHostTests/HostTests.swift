import Foundation
import Testing
import PluginTestHost

/// Small plugins in the shell are no option: a contained one may not start programs. So these tests judge
/// what the host does without a good answer; the tests of each plugin show the good ones.
private func plugin(_ program: String, _ change: [String: Any] = [:]) throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(path: "host-test-\(UUID().uuidString.prefix(8))/odd")
    try FileManager.default.createDirectory(at: folder.appending(path: "bin"), withIntermediateDirectories: true)
    try FileManager.default.copyItem(atPath: program, toPath: folder.appending(path: "bin/odd").path)
    let manifest: [String: Any] = [
        "format": "werf.plugin", "version": 1, "id": "odd", "name": "Odd", "pluginVersion": "1", "program": "bin/odd", "arguments": [String](), "runtime": NSNull(),
        "level": "contained", "contents": false, "writes": [String](), "about": "", "kinds": [["kind": "source", "name": "a", "title": "A", "asks": NSNull()] as [String: Any]],
    ]
    try JSONSerialization.data(withJSONObject: manifest.merging(change) { $1 }).write(to: folder.appending(path: "plugin.json"))
    return folder
}

private func reason(_ body: () throws -> Void) -> String {
    do { try body() } catch { return "\(error)" }
    return "nothing was wrong"
}

@Test func refusesAWrongManifest() throws {
    #expect(reason { _ = try TestHost(plugin("/bin/cat", ["level": "wide"])) }.contains("none of"))
    #expect(reason { _ = try TestHost(plugin("/bin/cat", ["id": "other"])) }.contains("name of the plugin"))
}

@Test func seesAnEndAndAWrongAnswer() throws {
    let ends = try TestHost(plugin("/usr/bin/true"))
    #expect(reason { _ = try ends.source("a") }.contains("it "))
    #expect(reason { _ = try ends.source("b") }.contains("has no source"))
}
