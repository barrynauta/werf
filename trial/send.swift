// Sends an Enter and a click on "Run" to the trial app only, as another program would do.
// Usage: send <process id of the trial app>
import AppKit
import ApplicationServices

let pid = pid_t(CommandLine.arguments[1])!
guard NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == "be.nauta.werf-trial" else { print("not the trial app"); exit(1) }
guard AXIsProcessTrusted() else { print("no accessibility permission"); exit(1) }

for (name, state) in [("hid", CGEventSourceStateID.hidSystemState), ("session", .combinedSessionState), ("private", .privateState)] {
    let s = CGEventSource(stateID: state)
    for down in [true, false] { CGEvent(keyboardEventSource: s, virtualKey: 36, keyDown: down)?.postToPid(pid) }
    print("enter sent with source", name)
    usleep(300_000)
}
// without any source, and with the process field set to 0, as a program that hides itself would do
let bare = CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: true)
bare?.postToPid(pid)
usleep(300_000)
let hidden = CGEvent(keyboardEventSource: nil, virtualKey: 36, keyDown: true)
hidden?.setIntegerValueField(.eventSourceUnixProcessID, value: 0)
hidden?.postToPid(pid)
print("enter sent without source, and with the process hidden")
usleep(300_000)

// presses "Run" the way an access tool does
func find(_ e: AXUIElement, _ depth: Int = 0) -> AXUIElement? {
    var t: CFTypeRef?, r: CFTypeRef?, c: CFTypeRef?
    AXUIElementCopyAttributeValue(e, kAXTitleAttribute as CFString, &t)
    AXUIElementCopyAttributeValue(e, kAXRoleAttribute as CFString, &r)
    if t as? String == "Run", r as? String == kAXButtonRole { return e }
    guard depth < 8 else { return nil }
    AXUIElementCopyAttributeValue(e, kAXChildrenAttribute as CFString, &c)
    for x in c as? [AXUIElement] ?? [] { if let f = find(x, depth + 1) { return f } }
    return nil
}
if let b = find(AXUIElementCreateApplication(pid)) {
    print("press through accessibility:", AXUIElementPerformAction(b, kAXPressAction as CFString) == .success ? "accepted" : "refused")
} else { print("button not found") }
