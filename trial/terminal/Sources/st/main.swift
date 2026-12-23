// Throwaway: one SwiftTerm window that runs a command, for phase 0 of Werf.
import AppKit
import SwiftTerm

final class D: NSObject, NSApplicationDelegate, LocalProcessTerminalViewDelegate {
    var w: NSWindow!, t: LocalProcessTerminalView!
    func applicationDidFinishLaunching(_ n: Notification) {
        let a = CommandLine.arguments
        t = LocalProcessTerminalView(frame: NSRect(x: 0, y: 0, width: 1000, height: 640))
        w = NSWindow(contentRect: t.frame, styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        w.title = "SwiftTerm trial"; w.contentView = t; t.processDelegate = self
        var env = ProcessInfo.processInfo.environment.filter { !$0.key.hasPrefix("CLAUDE") }
        env["TERM"] = "xterm-256color"; env["COLORTERM"] = "truecolor"; env["LANG"] = "en_US.UTF-8"
        t.startProcess(executable: "/bin/zsh", args: ["-f", "-c", "cd \"$0\" && exec \(a[2])", a[1]], environment: env.map { "\($0)=\($1)" })
        w.orderFrontRegardless()
        // Commands from a file: "text:..." pastes, "send:..." sends keys, "shot:path" writes the window as a picture, "dump:path" the text.
        let f = a[3]; FileManager.default.createFile(atPath: f, contents: nil)
        var done = 0
        Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { _ in
            let l = ((try? String(contentsOfFile: f, encoding: .utf8)) ?? "").split(separator: "\n").map(String.init)
            while done < l.count { self.run(l[done]); done += 1 }
        }
    }
    func run(_ l: String) {
        let v = String(l.drop { $0 != ":" }.dropFirst())
        if l.hasPrefix("text:") {
            t.send(txt: "\u{1b}[200~" + v.replacingOccurrences(of: "\\n", with: "\n") + "\u{1b}[201~")
        } else if l.hasPrefix("send:") {
            t.send(txt: v.replacingOccurrences(of: "\\r", with: "\r").replacingOccurrences(of: "\\e", with: "\u{1b}").replacingOccurrences(of: "\\c", with: "\u{3}"))
        } else if l.hasPrefix("shot:") {
            let r = t.bitmapImageRepForCachingDisplay(in: t.bounds)!; t.cacheDisplay(in: t.bounds, to: r)
            try? r.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: v))
        } else if l.hasPrefix("dump:") {
            try? t.getTerminal().getBufferAsData().write(to: URL(fileURLWithPath: v))
        } else if l.hasPrefix("size:") {
            let s = v.split(separator: "x").map { Double($0)! }; w.setContentSize(NSSize(width: s[0], height: s[1]))
        } else if l.hasPrefix("ax:") {
            let s = "role=\(t.accessibilityRole()?.rawValue ?? "none") value=\(String(describing: t.accessibilityValue()).prefix(300))"
            try? s.write(toFile: v, atomically: true, encoding: .utf8)
        } else if l.hasPrefix("quit:") { NSApp.terminate(nil) }
    }
    func sizeChanged(source: LocalProcessTerminalView, newCols: Int, newRows: Int) {}
    func setTerminalTitle(source: LocalProcessTerminalView, title: String) {}
    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
    func processTerminated(source: TerminalView, exitCode: Int32?) {}
}
let app = NSApplication.shared, d = D()
app.delegate = d; app.setActivationPolicy(.accessory); app.run()
