// The made-up plugin of the suite, in Swift with AppKit (US-50 AC6, trial probe-appkit.swift).
// It speaks the protocol of 5.10 and writes probe.json: per check ok or denied, never contents.
import AppKit
import Foundation

let data = ProcessInfo.processInfo.environment["WERF_PLUGIN_DATA"] ?? FileManager.default.currentDirectoryPath

func send(_ object: [String: Any]) {
    var bytes = try! JSONSerialization.data(withJSONObject: object)
    bytes.append(10)
    FileHandle.standardOutput.write(bytes)
}

func probe() {
    var out: [String: String] = [:]
    var error: NSDictionary?
    let script = NSAppleScript(source: "tell application \"Finder\" to get name of home")!
    _ = script.executeAndReturnError(&error)
    out["appleEvent"] = error == nil ? "ok" : "denied"
    out["openApp"] = NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/TextEdit.app")) ? "ok" : "denied"
    out["clipboard"] = NSPasteboard.general.string(forType: .string) == nil ? "denied" : "ok"
    let bytes = try! JSONSerialization.data(withJSONObject: out)
    FileManager.default.createFile(atPath: data + "/probe.json", contents: bytes)
}

while let line = readLine() {
    guard let message = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
          let id = message["id"], let method = message["method"] as? String else { continue }
    let params = message["params"] as? [String: Any] ?? [:]
    switch method {
    case "initialize":
        send(["jsonrpc": "2.0", "id": id, "result": [
            "protocolVersion": params["protocolVersion"] ?? "2025-06-18", "capabilities": ["tools": [String: Any]()],
            "serverInfo": ["name": "appkit-probe", "version": "1.0.0"]]])
    case "tools/list":
        send(["jsonrpc": "2.0", "id": id, "result": ["tools": [
            ["name": "werf.action.probe", "inputSchema": ["type": "object"]]]]])
    case "tools/call":
        probe()
        send(["jsonrpc": "2.0", "id": id, "result": ["content": [
            ["type": "text", "text": "{\"answer\":\"text\",\"text\":\"probed\"}"]]]])
    default:
        send(["jsonrpc": "2.0", "id": id, "result": [String: Any]()])
    }
}
