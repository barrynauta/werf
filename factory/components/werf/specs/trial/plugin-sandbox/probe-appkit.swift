import AppKit
import Foundation
var err: NSDictionary?
let s = NSAppleScript(source: "tell application \"Finder\" to get name of home")!
let r = s.executeAndReturnError(&err)
print(err == nil ? "Apple Event in process => ok" : "Apple Event in process => denied \(err!["NSAppleScriptErrorNumber"] ?? "")")
let url = URL(fileURLWithPath: "/System/Applications/TextEdit.app")
print(NSWorkspace.shared.open(url) ? "NSWorkspace open => ok" : "NSWorkspace open => denied")
let pb = NSPasteboard.general.string(forType: .string)
print(pb == nil ? "read clipboard => denied or empty" : "read clipboard => ok")
